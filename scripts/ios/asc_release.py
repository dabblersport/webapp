#!/usr/bin/env python3
"""App Store Connect / TestFlight tooling for the iOS release workflow (KAN-568).

Uses the App Store Connect API with a team API key. Credentials arrive as FILES and values the
workflow supplies: --key-file (the AuthKey .p8), --key-id, --issuer-id. Nothing secret is ever
printed. Every command prints one JSON object.

Commands
  check   --bundle-id B --build-number N
      Refuse a duplicate or older build number: N must be higher than every build number
      already uploaded for this app (App Store Connect rejects a duplicate for the same
      version anyway; requiring a strictly higher number also keeps the sequence monotonic).
  next    --bundle-id B
      Print the next unused build number (highest uploaded + 1). Read-only.
  wait    --bundle-id B --version-name V --build-number N [--timeout-minutes 45]
      Poll until Apple finished processing the build (VALID) or it failed (FAILED/INVALID).
  status  --bundle-id B [--version-name V] [--build-number N]
      Read-only. Reports the distinct stages below.
  submit  --bundle-id B --version-name V --build-number N [--confirm]
      Attach the build to the App Store version and submit it for App Review. WITHOUT
      --confirm it is a dry run that only reports what it would do. Public release is the
      CEO's explicit, immutable-ref decision: the workflow never passes --confirm unless the
      production approval string matched.
  availability  --bundle-id B --exclude "CHN AUT ..." [--confirm]
      Territory availability (App Availability v2). Every territory is set available except
      the excluded ones (set unavailable), and availableInNewTerritories is set false. WITHOUT
      --confirm it is a dry run that only prints the plan. Prints the state before and after.
  assets  --bundle-id B --version-name V [--placements "en-GB:header:ID ..."] [--confirm]
      Place asset-library images (custom product page Header / Search Results) on the
      App Store version V's localizations. Creates version V (IOS, releaseType MANUAL) if it
      does not exist, and copies any missing en-GB / ar-SA localization from the live version.
      Never attaches a build, never submits. Idempotent: placements already there are skipped.
      WITHOUT --confirm it is a dry run that writes nothing.
  screenshots  --bundle-id B --version-name V --sets "<locale>:<displayType>:<dir> ..." [--confirm]
      Replace the screenshots of each set on App Store version V. The PNGs in <dir> are read
      sorted by name; any file with alpha, of the wrong size for the display type, or more than
      10 files is refused before anything is written. Creates a missing screenshot set. With
      --confirm: deletes the set's screenshots, uploads each file (reserve, PUT the parts,
      commit with MD5), sets the order, then polls assetDeliveryState (about 5 minutes).
      WITHOUT --confirm it is a dry run that writes nothing.

Stages, kept distinct on purpose:
  uploaded    the build exists in App Store Connect
  processing  Apple's processing state: PROCESSING | VALID | FAILED | INVALID
  testflight  the internal TestFlight state: READY_FOR_BETA_TESTING | IN_BETA_TESTING | ...
              (MISSING_EXPORT_COMPLIANCE and PROCESSING_EXCEPTION are blockers, reported as such)
  submission  the App Store version / review submission state for the versionName
  review      WAITING_FOR_REVIEW | IN_REVIEW | REJECTED (UNRESOLVED_ISSUES) | approved states
  available   "confirmed" only on an independent signal: the App Store version is
              READY_FOR_SALE AND the public iTunes lookup shows that versionName.
              Otherwise "unconfirmed". Never announce "ready to update" on "unconfirmed".
"""
import argparse
import hashlib
import os
import struct
import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

API = "https://api.appstoreconnect.apple.com"
TOKEN_SECONDS = 600
TERMINAL_BAD = ("FAILED", "INVALID")
BLOCKING_TESTFLIGHT = ("MISSING_EXPORT_COMPLIANCE", "PROCESSING_EXCEPTION", "IN_EXPORT_COMPLIANCE_REVIEW")
REJECTED_STATES = ("REJECTED", "UNRESOLVED_ISSUES", "METADATA_REJECTED", "INVALID_BINARY", "DEVELOPER_REJECTED")
APPROVED_STATES = ("PENDING_DEVELOPER_RELEASE", "PENDING_APPLE_RELEASE", "PROCESSING_FOR_APP_STORE",
                   "PROCESSING_FOR_DISTRIBUTION", "READY_FOR_DISTRIBUTION", "READY_FOR_SALE", "ACCEPTED")
REVIEW_STATES = ("WAITING_FOR_REVIEW", "IN_REVIEW", "READY_FOR_REVIEW", "COMPLETING")


# ---- pure logic (unit-tested offline) --------------------------------------------------

def build_number_value(raw):
    """Build numbers must be plain integers here; anything else is refused loudly."""
    s = str(raw).strip()
    if not s.isdigit() or int(s) < 1:
        raise ValueError("build number must be a positive integer, got %r" % (raw,))
    return int(s)


def check_build_number(new_number, uploaded_numbers):
    """Return (ok, reason). Strictly higher than every build already in App Store Connect."""
    nums = sorted({int(n) for n in uploaded_numbers if str(n).strip().isdigit()})
    if new_number in nums:
        return False, "build number %d is already uploaded" % new_number
    if nums and new_number < nums[-1]:
        return False, "build number %d is lower than the highest uploaded (%d)" % (new_number, nums[-1])
    return True, "build number %d is new (highest uploaded: %s)" % (new_number, nums[-1] if nums else "none")


def next_build_number(uploaded_numbers):
    nums = [int(n) for n in uploaded_numbers if str(n).strip().isdigit()]
    return (max(nums) if nums else 0) + 1


def parse_builds(payload):
    """Flatten a /v1/builds response (with included preReleaseVersions) into plain dicts."""
    versions = {}
    for inc in payload.get("included", []) or []:
        if inc.get("type") == "preReleaseVersions":
            versions[inc["id"]] = (inc.get("attributes") or {}).get("version")
    out = []
    for b in payload.get("data", []) or []:
        a = b.get("attributes") or {}
        rel = ((b.get("relationships") or {}).get("preReleaseVersion") or {}).get("data") or {}
        out.append({
            "id": b["id"],
            "buildNumber": str(a.get("version", "")),
            "versionName": versions.get(rel.get("id")),
            "processingState": a.get("processingState"),
            "expired": bool(a.get("expired")),
            "uploadedDate": a.get("uploadedDate"),
            "usesNonExemptEncryption": a.get("usesNonExemptEncryption"),
        })
    return out


def find_build(builds, build_number, version_name=None):
    for b in builds:
        if b["buildNumber"] == str(build_number) and (not version_name or b["versionName"] in (None, version_name)):
            return b
    return None


def version_state(v):
    a = v.get("attributes") or {}
    return a.get("appVersionState") or a.get("appStoreState")


def classify_review(state):
    """Map an App Store version / review-submission state to a distinct review stage."""
    if state is None:
        return "none"
    if state in REJECTED_STATES:
        return "rejected"
    if state in REVIEW_STATES:
        return "in-review" if state == "IN_REVIEW" else "waiting-for-review"
    if state in APPROVED_STATES:
        return "approved"
    return "not-submitted"


def stage_report(build, beta, versions, public_version):
    """Build the distinct-stage report. `build` None means not uploaded (yet)."""
    rep = {
        "uploaded": build is not None,
        "processing": build["processingState"] if build else None,
        "testflight": None,
        "testflightBlocker": None,
        "submission": None,
        "review": "none",
        "available": "unconfirmed",
        "availableReason": "no independent availability signal yet",
    }
    if build:
        rep["buildExpired"] = build["expired"]
    if beta:
        ib = beta.get("internalBuildState")
        rep["testflight"] = ib
        if ib in BLOCKING_TESTFLIGHT:
            rep["testflightBlocker"] = ib
    vname = build["versionName"] if build else None
    match = [v for v in versions if (v.get("attributes") or {}).get("versionString") == vname] if vname else []
    if match:
        st = version_state(match[0])
        rep["submission"] = st
        rep["review"] = classify_review(st)
        if st == "READY_FOR_SALE" and public_version == vname:
            rep["available"] = "confirmed"
            rep["availableReason"] = "App Store version is READY_FOR_SALE and the public lookup shows %s" % vname
        elif st == "READY_FOR_SALE":
            rep["availableReason"] = "READY_FOR_SALE but the public lookup does not show the version yet"
    return rep


def parse_territory_availabilities(pages):
    """[(territoryAvailabilityId, territoryCode, available)] from paged API responses."""
    rows = []
    for page in pages:
        for item in page.get("data", []):
            code = (((item.get("relationships") or {}).get("territory") or {}).get("data") or {}).get("id")
            rows.append((item["id"], code, bool((item.get("attributes") or {}).get("available"))))
    return rows


def plan_availability(rows, exclude):
    """Which territory availabilities to turn on and off. rows: [(id, code, available)]."""
    excl = {c.strip().upper() for c in exclude if c.strip()}
    turn_on = sorted((code, tid) for tid, code, avail in rows if code not in excl and not avail)
    turn_off = sorted((code, tid) for tid, code, avail in rows if code in excl and avail)
    known = {code for _, code, _ in rows}
    return {"turnOn": turn_on, "turnOff": turn_off, "unknownExcluded": sorted(excl - known)}


def availability_summary(rows, available_in_new, exclude):
    excl = {c.strip().upper() for c in exclude if c.strip()}
    avail = sorted(code for _, code, a in rows if a)
    return {"territories": len(rows), "availableCount": len(avail),
            "availableInNewTerritories": available_in_new,
            "excludedAvailable": sorted(c for c in avail if c in excl),
            "excludedUnavailable": sorted(c for _, c, a in rows if c in excl and not a)}


# Asset-library placements, per Apple's App Store Connect OpenAPI spec 4.6.1
# (developer.apple.com/sample-code/app-store-connect/app-store-connect-openapi-specification.zip):
# GET /v1/appStoreVersionLocalizations/{id}/placements lists them, POST /v1/appAssetLibraryPlacements
# creates one with relationships image + appStoreVersionLocalization.
PLACEMENT_TYPES = {"header": "PRODUCT_PAGE_HEADER_ASSET", "search": "APP_STORE_SEARCH_RESULTS_ASSET",
                   "PRODUCT_PAGE_HEADER_ASSET": "PRODUCT_PAGE_HEADER_ASSET",
                   "APP_STORE_SEARCH_RESULTS_ASSET": "APP_STORE_SEARCH_RESULTS_ASSET"}
PLACEMENT_RES = "appAssetLibraryPlacements"
PLACEMENT_LIST_REL = "placements"
PLACEMENT_IMAGE_REL, PLACEMENT_IMAGE_TYPE = "image", "appAssetLibraryImages"
PLACEMENT_LOC_REL = "appStoreVersionLocalization"
DEFAULT_PLACEMENTS = ("en-GB:header:28c00019-4168-824a-8030-edd9e3d452b4 "
                      "en-GB:search:d4800019-4168-824a-802c-656731a07fb2 "
                      "ar-SA:header:5b400019-4168-824a-8020-33b29a8d546b "
                      "ar-SA:search:df800019-4168-824a-8002-c33a548951cb")
EDITABLE_STATES = ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY")
LIVE_STATES = ("READY_FOR_DISTRIBUTION", "READY_FOR_SALE")
LOC_COPY_FIELDS = ("description", "keywords", "marketingUrl", "promotionalText", "supportUrl")


def parse_placements(raw):
    """'locale:type:imageId ...' -> [(locale, PLACEMENT_TYPE, imageId)]. Refuses anything malformed."""
    out = []
    for tok in raw.replace(",", " ").split():
        parts = tok.split(":")
        if len(parts) != 3 or not all(parts) or parts[1] not in PLACEMENT_TYPES:
            raise ValueError("placement must be locale:header|search:imageId, got %r" % tok)
        out.append((parts[0], PLACEMENT_TYPES[parts[1]], parts[2]))
    return out


def parse_existing_placements(payload):
    """[(placementId, placementType, imageId)] from a placements list response."""
    rows = []
    for item in payload.get("data", []) or []:
        img = (((item.get("relationships") or {}).get(PLACEMENT_IMAGE_REL) or {}).get("data") or {}).get("id")
        rows.append((item.get("id"), (item.get("attributes") or {}).get("placementType"), img))
    return rows


def plan_placements(wanted, existing):
    """wanted [(locale,type,image)]; existing {locale: [(pid,type,image)]}.
    Returns (create, skip, conflict): a type already placed with another image is a conflict, not replaced."""
    create, skip, conflict = [], [], []
    for loc, ptype, img in wanted:
        same_type = [e for e in existing.get(loc, []) if e[1] == ptype]
        if any(e[2] == img for e in same_type):
            skip.append((loc, ptype, img))
        elif same_type:
            conflict.append((loc, ptype, img, same_type[0][2]))
        else:
            create.append((loc, ptype, img))
    return create, skip, conflict


def jwt_claims(issuer_id, now):
    return {"iss": issuer_id, "iat": int(now), "exp": int(now) + TOKEN_SECONDS, "aud": "appstoreconnect-v1"}


# ---- API plumbing -----------------------------------------------------------------------

def make_token(key_file, key_id, issuer_id, now=None):
    import jwt  # PyJWT, installed from requirements.txt by the workflow
    with open(key_file, "r", encoding="utf-8") as fh:
        key = fh.read()
    return jwt.encode(jwt_claims(issuer_id, now or time.time()), key, algorithm="ES256",
                      headers={"kid": key_id, "typ": "JWT"})


class Client:
    def __init__(self, key_file, key_id, issuer_id, opener=None):
        self.key_file, self.key_id, self.issuer_id = key_file, key_id, issuer_id
        self._opener = opener or urllib.request.urlopen

    def request(self, method, path, params=None, body=None):
        url = API + path + ("?" + urllib.parse.urlencode(params, safe="[],") if params else "")
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(url, data=data, method=method, headers={
            "Authorization": "Bearer " + make_token(self.key_file, self.key_id, self.issuer_id),
            "Content-Type": "application/json"})
        try:
            with self._opener(req, timeout=60) as resp:
                raw = resp.read().decode()
                return json.loads(raw) if raw else {}
        except urllib.error.HTTPError as err:
            detail = ""
            try:
                # Apple's own words, verbatim: code, title and detail of every error.
                detail = " | ".join("%s: %s: %s" % (e.get("code", "?"), e.get("title", ""), e.get("detail", ""))
                                    for e in json.loads(err.read().decode()).get("errors", []))
            except Exception:  # noqa: BLE001
                pass
            raise SystemExit(json.dumps({"ok": False, "reason": "App Store Connect API HTTP %d %s" % (err.code, detail)}))

    def get(self, path, params=None):
        return self.request("GET", path, params)

    def upload(self, op, chunk):
        """PUT one uploadOperations part to Apple's asset host (no API token: the URL is signed)."""
        headers = {h["name"]: h["value"] for h in op.get("requestHeaders") or []}
        req = urllib.request.Request(op["url"], data=chunk, method=op.get("method", "PUT"), headers=headers)
        try:
            with self._opener(req, timeout=120) as resp:
                resp.read()
        except urllib.error.HTTPError as err:
            raise SystemExit(json.dumps({"ok": False, "reason": "screenshot upload part HTTP %d" % err.code}))


def find_app(client, bundle_id):
    res = client.get("/v1/apps", {"filter[bundleId]": bundle_id, "limit": "2"})
    data = res.get("data", [])
    if len(data) != 1:
        raise SystemExit(json.dumps({"ok": False, "reason": "expected exactly one app for bundle id %s, found %d" % (bundle_id, len(data))}))
    return data[0]["id"]


def list_builds(client, app_id):
    builds, params = [], {
        "filter[app]": app_id, "limit": "200", "sort": "-uploadedDate", "include": "preReleaseVersion",
        "fields[builds]": "version,uploadedDate,processingState,expired,usesNonExemptEncryption,preReleaseVersion",
        "fields[preReleaseVersions]": "version"}
    res = client.get("/v1/builds", params)
    builds += parse_builds(res)
    return builds


def beta_detail(client, build_id):
    try:
        res = client.get("/v1/builds/%s/buildBetaDetail" % build_id)
    except SystemExit:
        return None
    return (res.get("data") or {}).get("attributes")


def app_store_versions(client, app_id):
    res = client.get("/v1/apps/%s/appStoreVersions" % app_id, {"filter[platform]": "IOS", "limit": "20"})
    return res.get("data", [])


def public_lookup_version(bundle_id):
    """Best effort: the version the public App Store lists. None if unreachable."""
    url = "https://itunes.apple.com/lookup?bundleId=" + urllib.parse.quote(bundle_id)
    try:
        with urllib.request.urlopen(url, timeout=20) as resp:
            res = json.loads(resp.read().decode())
        return (res.get("results") or [{}])[0].get("version")
    except Exception:  # noqa: BLE001 - any failure means "no signal"
        return None


def get_all(client, path, params):
    pages = [client.get(path, params)]
    while ((pages[-1].get("links") or {}).get("next")):
        nxt = urllib.parse.urlsplit(pages[-1]["links"]["next"])
        pages.append(client.get(nxt.path, dict(urllib.parse.parse_qsl(nxt.query))))
    return pages


def read_availability(client, app_id):
    av = client.get("/v1/apps/%s/appAvailabilityV2" % app_id).get("data") or {}
    pages = get_all(client, "/v2/appAvailabilities/%s/territoryAvailabilities" % av.get("id"),
                    {"include": "territory", "limit": "200"})
    return av, parse_territory_availabilities(pages)


# ---- commands ---------------------------------------------------------------------------

def cmd_check(args, client):
    n = build_number_value(args.build_number)
    app_id = find_app(client, args.bundle_id)
    ok, reason = check_build_number(n, [b["buildNumber"] for b in list_builds(client, app_id)])
    print(json.dumps({"command": "check", "ok": ok, "reason": reason}))
    return 0 if ok else 1


def cmd_next(args, client):
    app_id = find_app(client, args.bundle_id)
    nxt = next_build_number([b["buildNumber"] for b in list_builds(client, app_id)])
    print(json.dumps({"command": "next", "ok": True, "nextBuildNumber": nxt}))
    return 0


def read_report(client, args):
    app_id = find_app(client, args.bundle_id)
    builds = list_builds(client, app_id)
    build = find_build(builds, args.build_number, args.version_name) if args.build_number else None
    beta = beta_detail(client, build["id"]) if build else None
    versions = app_store_versions(client, app_id)
    public = public_lookup_version(args.bundle_id) if args.version_name else None
    rep = stage_report(build, beta, versions, public)
    rep.update({"bundleId": args.bundle_id, "versionName": args.version_name, "buildNumber": args.build_number})
    return rep


def cmd_status(args, client):
    rep = read_report(client, args)
    rep.update({"command": "status", "ok": bool(rep["uploaded"])})
    print(json.dumps(rep, indent=2))
    return 0 if rep["uploaded"] else 1


def cmd_wait(args, client):
    deadline = time.time() + float(args.timeout_minutes) * 60
    rep = None
    while True:
        rep = read_report(client, args)
        if rep["processing"] == "VALID":
            rep.update({"command": "wait", "ok": rep["testflightBlocker"] is None})
            break
        if rep["processing"] in TERMINAL_BAD:
            rep.update({"command": "wait", "ok": False})
            break
        if time.time() > deadline:
            rep.update({"command": "wait", "ok": False, "reason": "timed out waiting for processing"})
            break
        time.sleep(30)
    print(json.dumps(rep, indent=2))
    return 0 if rep["ok"] else 1


def whats_new_plan(locs, text_dir, replace=False):
    """({locale: text to write}, {locale: same|differs|empty|no-file}). Empty text is filled in.
    Text already in App Store Connect that differs is only reported, unless `replace`."""
    fill, report = {}, {}
    for loc in sorted(locs):
        live = ((locs[loc].get("attributes") or {}).get("whatsNew") or "").strip()
        path = os.path.join(text_dir, loc, "text", "whats_new.txt")
        ours = ""
        if os.path.isfile(path):
            with open(path, encoding="utf-8") as fh:
                ours = fh.read().strip()
        if not live:
            fill[loc] = ours
            report[loc] = "empty"
        elif not ours:
            report[loc] = "no-file"
        else:
            report[loc] = "same" if live == ours else "differs"
            if replace and live != ours:
                fill[loc] = ours
    return fill, report


def review_contact_plan(client, version_id, path):
    """(detail id to patch or None, email, state). Only states are printed: the record also holds a person's name
    and phone, and these logs are public."""
    if not path or not os.path.isfile(path):
        return None, None, "no file"
    with open(path, encoding="utf-8") as fh:
        email = fh.read().strip()
    data = client.get("/v1/appStoreVersions/%s/appStoreReviewDetail" % version_id).get("data")
    if not data:
        return None, email, "missing"
    same = (data.get("attributes") or {}).get("contactEmail") == email
    return (None if same else data["id"]), email, "matches" if same else "differs"


def cmd_submit(args, client):
    rep = read_report(client, args)
    plan = {"command": "submit", "dryRun": not args.confirm, "ok": False}
    if not rep["uploaded"] or rep["processing"] != "VALID":
        plan["reason"] = "build %s is not uploaded and VALID (processing: %s)" % (args.build_number, rep["processing"])
        print(json.dumps(plan))
        return 1
    app_id = find_app(client, args.bundle_id)
    versions = [v for v in app_store_versions(client, app_id) if (v.get("attributes") or {}).get("versionString") == args.version_name]
    if len(versions) != 1:
        plan["reason"] = "expected exactly one App Store version %s in App Store Connect (create it, with honest release notes and metadata, first); found %d" % (args.version_name, len(versions))
        print(json.dumps(plan))
        return 1
    if version_state(versions[0]) != "PREPARE_FOR_SUBMISSION":
        plan["reason"] = "App Store version %s is in state %s, not PREPARE_FOR_SUBMISSION" % (args.version_name, version_state(versions[0]))
        print(json.dumps(plan))
        return 1
    vid = versions[0]["id"]
    empty_notes, plan["whatsNew"] = whats_new_plan(version_localizations(client, vid), args.text_dir, args.replace_notes)
    # Store copy, public by nature: shown so that a difference can be judged before submitting.
    plan["liveWhatsNew"] = {loc: (l.get("attributes") or {}).get("whatsNew")
                            for loc, l in version_localizations(client, vid).items()
                            if plan["whatsNew"].get(loc) == "differs"}
    current_type = (versions[0].get("attributes") or {}).get("releaseType")
    plan["releaseType"] = {"current": current_type, "wanted": args.release_type or current_type}
    unfilled = [loc for loc, text in empty_notes.items() if not text]
    if unfilled:
        plan["reason"] = "What's New is empty for %s and there is no text for it under %s" % (", ".join(unfilled), args.text_dir)
        print(json.dumps(plan))
        return 1
    contact_id, contact_email, plan["reviewContactEmail"] = review_contact_plan(client, vid, args.contact_file)
    plan["supportUrl"] = {loc: (l.get("attributes") or {}).get("supportUrl")
                          for loc, l in version_localizations(client, vid).items()}
    plan.update({"ok": True, "wouldAttachBuild": args.build_number, "wouldSubmitVersion": args.version_name})
    if not args.confirm:
        plan["note"] = "dry run: nothing was changed"
        print(json.dumps(plan))
        return 0
    locs = version_localizations(client, vid)
    for loc, text in empty_notes.items():
        client.request("PATCH", "/v1/appStoreVersionLocalizations/%s" % locs[loc]["id"], body={"data": {
            "type": "appStoreVersionLocalizations", "id": locs[loc]["id"], "attributes": {"whatsNew": text}}})
    if args.release_type and args.release_type != current_type:
        client.request("PATCH", "/v1/appStoreVersions/%s" % vid, body={"data": {
            "type": "appStoreVersions", "id": vid, "attributes": {"releaseType": args.release_type}}})
    if contact_id:
        client.request("PATCH", "/v1/appStoreReviewDetails/%s" % contact_id, body={"data": {
            "type": "appStoreReviewDetails", "id": contact_id, "attributes": {"contactEmail": contact_email}}})
    builds = list_builds(client, app_id)
    build = find_build(builds, args.build_number, args.version_name)
    client.request("PATCH", "/v1/appStoreVersions/%s/relationships/build" % versions[0]["id"],
                   body={"data": {"type": "builds", "id": build["id"]}})
    sub = client.request("POST", "/v1/reviewSubmissions", body={"data": {
        "type": "reviewSubmissions", "attributes": {"platform": "IOS"},
        "relationships": {"app": {"data": {"type": "apps", "id": app_id}}}}})
    sub_id = sub["data"]["id"]
    client.request("POST", "/v1/reviewSubmissionItems", body={"data": {
        "type": "reviewSubmissionItems", "relationships": {
            "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": sub_id}},
            "appStoreVersion": {"data": {"type": "appStoreVersions", "id": versions[0]["id"]}}}}})
    client.request("PATCH", "/v1/reviewSubmissions/%s" % sub_id, body={"data": {
        "type": "reviewSubmissions", "id": sub_id, "attributes": {"submitted": True}}})
    plan["note"] = "submitted for App Review; follow it with the status command (review is asynchronous, no duration is promised)"
    print(json.dumps(plan))
    return 0


def cmd_availability(args, client):
    exclude = args.exclude.replace(",", " ").split()
    app_id = find_app(client, args.bundle_id)
    av, rows = read_availability(client, app_id)
    new_flag = bool((av.get("attributes") or {}).get("availableInNewTerritories"))
    plan = plan_availability(rows, exclude)
    out = {"command": "availability", "dryRun": not args.confirm, "excluded": sorted({c.upper() for c in exclude}),
           "before": availability_summary(rows, new_flag, exclude),
           "plan": {"turnOn": [c for c, _ in plan["turnOn"]], "turnOff": [c for c, _ in plan["turnOff"]],
                    "setAvailableInNewTerritoriesFalse": new_flag,
                    "unknownExcluded": plan["unknownExcluded"]},
           "failed": [], "ok": True}
    if not args.confirm:
        out["note"] = "dry run: nothing was changed"
        print(json.dumps(out, indent=2))
        return 0
    for want, items in ((True, plan["turnOn"]), (False, plan["turnOff"])):
        for code, tid in items:
            try:
                client.request("PATCH", "/v1/territoryAvailabilities/%s" % tid, body={"data": {
                    "type": "territoryAvailabilities", "id": tid, "attributes": {"available": want}}})
            except SystemExit as err:
                out["failed"].append({"territory": code, "available": want, "reason": str(err)})
    if new_flag:
        # App Availability v2 has no PATCH; availableInNewTerritories is set by POSTing the full set.
        _, cur = read_availability(client, app_id)
        incl = [{"type": "territoryAvailabilities", "id": "${t%d}" % i, "attributes": {"available": a},
                 "relationships": {"territory": {"data": {"type": "territories", "id": code}}}}
                for i, (_, code, a) in enumerate(cur)]
        try:
            client.request("POST", "/v2/appAvailabilities", body={"data": {
                "type": "appAvailabilities", "attributes": {"availableInNewTerritories": False},
                "relationships": {"app": {"data": {"type": "apps", "id": app_id}},
                                  "territoryAvailabilities": {"data": [{"type": t["type"], "id": t["id"]} for t in incl]}}},
                "included": incl})
        except SystemExit as err:
            out["failed"].append({"territory": "availableInNewTerritories", "reason": str(err)})
    av2, rows2 = read_availability(client, app_id)
    out["after"] = availability_summary(rows2, bool((av2.get("attributes") or {}).get("availableInNewTerritories")), exclude)
    out["ok"] = not out["failed"] and not out["after"]["excludedAvailable"] and not out["after"]["availableInNewTerritories"] \
        and out["after"]["availableCount"] == out["after"]["territories"] - len(out["after"]["excludedUnavailable"])
    print(json.dumps(out, indent=2))
    return 0 if out["ok"] else 1


def version_localizations(client, version_id):
    res = client.get("/v1/appStoreVersions/%s/appStoreVersionLocalizations" % version_id, {"limit": "50"})
    return {(l.get("attributes") or {}).get("locale"): l for l in res.get("data", [])}


def read_placements(client, locs, locales, failed):
    """{locale: [(pid,type,image)]} for the locales that have a localization."""
    existing = {}
    for loc in locales:
        if loc not in locs:
            continue
        try:
            res = client.get("/v1/appStoreVersionLocalizations/%s/%s" % (locs[loc]["id"], PLACEMENT_LIST_REL),
                             {"include": PLACEMENT_IMAGE_REL})
            existing[loc] = parse_existing_placements(res)
        except SystemExit as err:
            failed.append({"step": "list placements", "locale": loc, "reason": str(err)})
    return existing


def placements_report(existing):
    return {loc: [{"id": p, "placementType": t, "imageId": i} for p, t, i in rows] for loc, rows in existing.items()}


def cmd_assets(args, client):
    wanted = parse_placements(args.placements)
    locales = sorted({w[0] for w in wanted})
    out = {"command": "assets", "dryRun": not args.confirm, "versionName": args.version_name,
           "wanted": [{"locale": l, "placementType": t, "imageId": i} for l, t, i in wanted], "failed": [], "ok": False}
    app_id = find_app(client, args.bundle_id)
    versions = app_store_versions(client, app_id)
    live = [v for v in versions if version_state(v) in LIVE_STATES]
    target = [v for v in versions if (v.get("attributes") or {}).get("versionString") == args.version_name]
    out["liveVersion"] = (live[0].get("attributes") or {}).get("versionString") if live else None
    if target and version_state(target[0]) not in EDITABLE_STATES:
        out["reason"] = "App Store version %s is in state %s, which does not take placements" % (
            args.version_name, version_state(target[0]))
        print(json.dumps(out, indent=2))
        return 1
    live_locs = version_localizations(client, live[0]["id"]) if live else {}
    if not target:
        out["before"] = {"version": None, "placements": {}}
        out["plan"] = {"createVersion": {"platform": "IOS", "versionString": args.version_name, "releaseType": "MANUAL"},
                       "copyLocalizationsIfMissing": [l for l in locales if l in live_locs],
                       "createPlacements": out["wanted"]}
        if not args.confirm:
            out.update({"ok": True, "note": "dry run: nothing was changed (version %s does not exist yet)" % args.version_name})
            print(json.dumps(out, indent=2))
            return 0
        try:
            res = client.request("POST", "/v1/appStoreVersions", body={"data": {
                "type": "appStoreVersions",
                "attributes": {"platform": "IOS", "versionString": args.version_name, "releaseType": "MANUAL"},
                "relationships": {"app": {"data": {"type": "apps", "id": app_id}}}}})
        except SystemExit as err:
            out["failed"].append({"step": "create version", "reason": str(err)})
            print(json.dumps(out, indent=2))
            return 1
        version = res["data"]
        out["createdVersion"] = version.get("id")
    else:
        version = target[0]
    vid = version["id"]
    locs = version_localizations(client, vid)
    missing = [l for l in locales if l not in locs]
    if target:
        out["before"] = {"version": {"id": vid, "state": version_state(version)},
                         "localizations": sorted(locs),
                         "placements": placements_report(read_placements(client, locs, locales, out["failed"]))}
    if missing and args.confirm:
        out["copiedLocalizations"] = []
        for loc in missing:
            src = live_locs.get(loc)
            if not src:
                out["failed"].append({"step": "copy localization", "locale": loc,
                                      "reason": "no %s localization on the live version to copy" % loc})
                continue
            attrs = {k: v for k, v in (src.get("attributes") or {}).items() if k in LOC_COPY_FIELDS and v}
            attrs["locale"] = loc
            try:
                client.request("POST", "/v1/appStoreVersionLocalizations", body={"data": {
                    "type": "appStoreVersionLocalizations", "attributes": attrs,
                    "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": vid}}}}})
                out["copiedLocalizations"].append(loc)
            except SystemExit as err:
                out["failed"].append({"step": "copy localization", "locale": loc, "reason": str(err)})
        locs = version_localizations(client, vid)
    existing = read_placements(client, locs, locales, out["failed"] if args.confirm else [])
    create, skip, conflict = plan_placements(wanted, existing)
    out["plan"] = {"copyLocalizations": missing,
                   "createPlacements": [{"locale": l, "placementType": t, "imageId": i} for l, t, i in create],
                   "alreadyPlaced": [{"locale": l, "placementType": t, "imageId": i} for l, t, i in skip],
                   "conflicts": [{"locale": l, "placementType": t, "wantedImageId": i, "placedImageId": o}
                                 for l, t, i, o in conflict]}
    if not args.confirm:
        out.update({"ok": not conflict, "note": "dry run: nothing was changed"})
        print(json.dumps(out, indent=2))
        return 0 if out["ok"] else 1
    for loc, ptype, img in create:
        if loc not in locs:
            out["failed"].append({"step": "create placement", "locale": loc, "placementType": ptype,
                                  "reason": "version %s has no %s localization" % (args.version_name, loc)})
            continue
        try:
            client.request("POST", "/v1/" + PLACEMENT_RES, body={"data": {
                "type": PLACEMENT_RES, "attributes": {"placementType": ptype},
                "relationships": {
                    PLACEMENT_IMAGE_REL: {"data": {"type": PLACEMENT_IMAGE_TYPE, "id": img}},
                    PLACEMENT_LOC_REL: {"data": {"type": "appStoreVersionLocalizations", "id": locs[loc]["id"]}}}}})
        except SystemExit as err:
            out["failed"].append({"step": "create placement", "locale": loc, "placementType": ptype,
                                  "imageId": img, "reason": str(err)})
    after_failed = []
    after = read_placements(client, locs, locales, after_failed)
    out["after"] = {"version": {"id": vid}, "localizations": sorted(locs), "placements": placements_report(after)}
    out["failed"] += after_failed
    placed = {(l, t, i) for l, rows in after.items() for _, t, i in rows}
    out["ok"] = not out["failed"] and not conflict and all(w in placed for w in wanted)
    print(json.dumps(out, indent=2))
    return 0 if out["ok"] else 1


# ---- screenshots ------------------------------------------------------------------------

SCREENSHOT_SIZES = {
    "APP_IPAD_PRO_3GEN_129": ((2064, 2752), (2048, 2732)),
    "APP_IPHONE_67": ((1320, 2868), (1290, 2796)),
}
MAX_SCREENSHOTS = 10
POLL_SECONDS = 300
POLL_INTERVAL = 10


def parse_screenshot_sets(raw):
    """'<locale>:<displayType>:<dir> ...' -> [(locale, displayType, dir)]."""
    out = []
    for tok in (raw or "").split():
        parts = tok.split(":", 2)
        if len(parts) != 3 or not all(parts):
            raise SystemExit(json.dumps({"ok": False, "reason": "bad screenshot set %r, want locale:displayType:dir" % tok}))
        if parts[1] not in SCREENSHOT_SIZES:
            raise SystemExit(json.dumps({"ok": False, "reason": "unknown display type %s (known: %s)" % (
                parts[1], ", ".join(sorted(SCREENSHOT_SIZES)))}))
        out.append(tuple(parts))
    if not out:
        raise SystemExit(json.dumps({"ok": False, "reason": "no screenshot sets given"}))
    return out


def png_info(data):
    """(width, height, has_alpha) from PNG bytes; has_alpha covers RGBA/GA color types and tRNS."""
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("not a PNG")
    pos, width, height, alpha = 8, None, None, False
    while pos + 8 <= len(data):
        length, ctype = struct.unpack(">I4s", data[pos:pos + 8])
        body = data[pos + 8:pos + 8 + length]
        if ctype == b"IHDR":
            width, height = struct.unpack(">II", body[:8])
            alpha = body[9] in (4, 6)
        elif ctype == b"tRNS":
            alpha = True
        elif ctype == b"IDAT":
            break
        pos += 12 + length
    if width is None:
        raise ValueError("no IHDR chunk")
    return width, height, alpha


def check_screenshot_dir(directory, display_type):
    """([{fileName,path,fileSize,md5,width,height}], [problems]) for the PNGs in directory."""
    problems, files = [], []
    if not os.path.isdir(directory):
        return [], ["%s is not a directory" % directory]
    names = sorted(n for n in os.listdir(directory) if n.lower().endswith(".png"))
    if not names:
        problems.append("%s has no PNG files" % directory)
    if len(names) > MAX_SCREENSHOTS:
        problems.append("%s has %d PNG files, at most %d are allowed" % (directory, len(names), MAX_SCREENSHOTS))
    allowed = SCREENSHOT_SIZES[display_type]
    for name in names:
        path = os.path.join(directory, name)
        with open(path, "rb") as fh:
            data = fh.read()
        try:
            w, h, alpha = png_info(data)
        except ValueError as err:
            problems.append("%s: %s" % (name, err))
            continue
        if alpha:
            problems.append("%s has an alpha channel" % name)
        if (w, h) not in allowed:
            problems.append("%s is %dx%d, %s needs %s" % (name, w, h, display_type,
                                                          " or ".join("%dx%d" % s for s in allowed)))
        files.append({"fileName": name, "path": path, "fileSize": len(data),
                      "md5": hashlib.md5(data).hexdigest(), "width": w, "height": h})  # noqa: S324 - Apple's checksum
    return files, problems


def screenshot_sets_of(client, loc_id):
    res = client.get("/v1/appStoreVersionLocalizations/%s/appScreenshotSets" % loc_id, {"limit": "50"})
    return {(s.get("attributes") or {}).get("screenshotDisplayType"): s for s in res.get("data", [])}


def screenshots_of(client, set_id):
    return client.get("/v1/appScreenshotSets/%s/appScreenshots" % set_id, {"limit": "50"}).get("data", [])


def delivery_state(shot):
    return ((shot.get("attributes") or {}).get("assetDeliveryState") or {}).get("state")


def upload_screenshot(client, set_id, f):
    with open(f["path"], "rb") as fh:
        data = fh.read()
    res = client.request("POST", "/v1/appScreenshots", body={"data": {
        "type": "appScreenshots", "attributes": {"fileName": f["fileName"], "fileSize": f["fileSize"]},
        "relationships": {"appScreenshotSet": {"data": {"type": "appScreenshotSets", "id": set_id}}}}})
    shot = res["data"]
    for op in (shot.get("attributes") or {}).get("uploadOperations") or []:
        off, ln = int(op.get("offset", 0)), int(op.get("length", len(data)))
        client.upload(op, data[off:off + ln])
    client.request("PATCH", "/v1/appScreenshots/%s" % shot["id"], body={"data": {
        "type": "appScreenshots", "id": shot["id"],
        "attributes": {"uploaded": True, "sourceFileChecksum": f["md5"]}}})
    return shot["id"]


def wait_delivery(client, ids, timeout=POLL_SECONDS, interval=POLL_INTERVAL, sleep=time.sleep, now=time.time):
    states, deadline = {i: None for i in ids}, now() + timeout
    while True:
        for i in ids:
            if states[i] not in ("COMPLETE", "FAILED"):
                try:
                    states[i] = delivery_state(client.get("/v1/appScreenshots/%s" % i).get("data") or {})
                except SystemExit:
                    states[i] = states[i] or "UNKNOWN"
        if all(s in ("COMPLETE", "FAILED") for s in states.values()) or now() >= deadline:
            return states
        sleep(interval)


def cmd_screenshots(args, client, sleep=time.sleep):
    sets = parse_screenshot_sets(args.sets)
    out = {"command": "screenshots", "dryRun": not args.confirm, "versionName": args.version_name,
           "sets": [], "failed": [], "ok": False}
    checked = []
    for loc, dtype, directory in sets:
        files, problems = check_screenshot_dir(directory, dtype)
        checked.append((loc, dtype, directory, files))
        for p in problems:
            out["failed"].append({"step": "validate files", "locale": loc, "displayType": dtype, "reason": p})
    if out["failed"]:
        out["reason"] = "screenshot files refused; nothing was changed"
        print(json.dumps(out, indent=2))
        return 1
    app_id = find_app(client, args.bundle_id)
    target = [v for v in app_store_versions(client, app_id)
              if (v.get("attributes") or {}).get("versionString") == args.version_name]
    if not target:
        out["reason"] = "App Store version %s (IOS) does not exist" % args.version_name
        print(json.dumps(out, indent=2))
        return 1
    vid = target[0]["id"]
    out["version"] = {"id": vid, "state": version_state(target[0])}
    if version_state(target[0]) not in EDITABLE_STATES:
        out["reason"] = "App Store version %s is in state %s, which does not take screenshots" % (
            args.version_name, version_state(target[0]))
        print(json.dumps(out, indent=2))
        return 1
    locs = version_localizations(client, vid)
    for loc, dtype, directory, files in checked:
        entry = {"locale": loc, "displayType": dtype, "dir": directory,
                 "newFiles": [{"fileName": f["fileName"], "fileSize": f["fileSize"],
                               "size": "%dx%d" % (f["width"], f["height"])} for f in files]}
        out["sets"].append(entry)
        if loc not in locs:
            out["failed"].append({"step": "find localization", "locale": loc,
                                  "reason": "version %s has no %s localization" % (args.version_name, loc)})
            continue
        sset = screenshot_sets_of(client, locs[loc]["id"]).get(dtype)
        existing = screenshots_of(client, sset["id"]) if sset else []
        entry.update({"setId": sset["id"] if sset else None, "createSet": sset is None,
                      "existingCount": len(existing)})
        if not args.confirm:
            continue
        try:
            if sset is None:
                sset = client.request("POST", "/v1/appScreenshotSets", body={"data": {
                    "type": "appScreenshotSets", "attributes": {"screenshotDisplayType": dtype},
                    "relationships": {"appStoreVersionLocalization": {"data": {
                        "type": "appStoreVersionLocalizations", "id": locs[loc]["id"]}}}}})["data"]
                entry["setId"] = sset["id"]
            for shot in existing:
                client.request("DELETE", "/v1/appScreenshots/%s" % shot["id"])
            entry["deleted"] = len(existing)
            ids = []
            for f in files:
                ids.append(upload_screenshot(client, sset["id"], f))
            client.request("PATCH", "/v1/appScreenshotSets/%s/relationships/appScreenshots" % sset["id"],
                           body={"data": [{"type": "appScreenshots", "id": i} for i in ids]})
        except SystemExit as err:
            out["failed"].append({"step": "replace screenshots", "locale": loc, "displayType": dtype, "reason": str(err)})
            continue
        states = wait_delivery(client, ids, sleep=sleep)
        entry["uploaded"] = [{"fileName": f["fileName"], "id": i, "state": states[i]} for f, i in zip(files, ids)]
        for f, i in zip(files, ids):
            if states[i] != "COMPLETE":
                out["failed"].append({"step": "asset delivery", "locale": loc, "displayType": dtype,
                                      "fileName": f["fileName"], "reason": "state %s" % states[i]})
    out["ok"] = not out["failed"]
    if not args.confirm:
        out["note"] = "dry run: nothing was changed"
    print(json.dumps(out, indent=2))
    return 0 if out["ok"] else 1


def main(argv=None, client=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="command", required=True)
    for name in ("check", "next", "wait", "status", "submit", "availability", "assets", "screenshots"):
        p = sub.add_parser(name)
        p.add_argument("--bundle-id", required=True)
        p.add_argument("--key-file", required=True, help="path to the AuthKey .p8 file")
        p.add_argument("--key-id", required=True)
        p.add_argument("--issuer-id", required=True)
        if name in ("check", "wait", "status", "submit"):
            p.add_argument("--build-number", required=(name != "status"))
        if name in ("wait", "status", "submit", "assets", "screenshots"):
            p.add_argument("--version-name", required=(name != "status"))
        if name == "wait":
            p.add_argument("--timeout-minutes", default="45")
        if name in ("submit", "availability", "assets", "screenshots"):
            p.add_argument("--confirm", action="store_true")
        if name == "submit":
            p.add_argument("--release-type", choices=("MANUAL", "AFTER_APPROVAL"),
                           help="when Apple's approval releases the version; omit to keep the current setting")
            p.add_argument("--replace-notes", action="store_true",
                           help="replace What's New text that differs from ours (default: only fill empty text)")
            p.add_argument("--text-dir", default="store/ios", help="<dir>/<locale>/text/whats_new.txt")
            p.add_argument("--contact-file", default="store/contact_email.txt",
                           help="App Review contact email; the version's own is replaced when it differs")
        if name == "availability":
            p.add_argument("--exclude", required=True, help="space- or comma-separated territory codes to keep unavailable")
        if name == "assets":
            p.add_argument("--placements", default=DEFAULT_PLACEMENTS, help="locale:header|search:imageId, space-separated")
        if name == "screenshots":
            p.add_argument("--sets", required=True, help="locale:displayType:dir, space-separated")
    args = ap.parse_args(argv)
    client = client or Client(args.key_file, args.key_id, args.issuer_id)
    return {"check": cmd_check, "next": cmd_next, "wait": cmd_wait, "status": cmd_status,
            "submit": cmd_submit, "availability": cmd_availability, "assets": cmd_assets,
            "screenshots": cmd_screenshots}[args.command](args, client)


if __name__ == "__main__":
    sys.exit(main())
