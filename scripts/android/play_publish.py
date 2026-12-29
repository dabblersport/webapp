#!/usr/bin/env python3
"""Google Play publishing for the Android release workflow (KAN-493).

Uses the Google Play Android Developer API with the app-scoped service account.
Credentials: the service-account JSON FILE named by --credentials (the workflow writes the
GOOGLE_PLAY_SERVICE_ACCOUNT_JSON secret to a temp file). Nothing secret is ever printed.

Commands (each prints one JSON object; exit code 0 = the stated condition holds):

  check   --package P --version-code N
      Refuse a duplicate or older versionCode: N must be higher than every versionCode
      already uploaded to Play for this app.
  upload  --package P --aab FILE --track internal|production --version-code N
          [--status completed|draft] [--user-fraction 0.1]
      Upload the bundle, put it on the track, commit the edit, then READ BACK to verify.
  status  --package P --version-code N [--version-name V] [--track T]
      Read-only. Reports the distinct stages below; never writes.
  contact-email --package P --credentials F [--file store/contact_email.txt]
      Set the listing's public contact email; nothing else on the listing changes.
  listing-images --package P --credentials F [--dir store/play] [--dry-run]
      Replace the store-listing phone screenshots and feature graphic for every language
      folder under --dir (<lang>/images/phoneScreenshots/*.png, <lang>/images/featureGraphic.png).
      Validates everything first and uploads nothing if any file is invalid.

Release stages, kept distinct on purpose (Play does NOT expose "in review" through the API):
  uploaded     the bundle is in Play's bundle list (Play accepted it; processing is done
               once it is listed)
  processed    same as uploaded for this API: a bundle is only listed after processing
  on_track     a release containing the versionCode exists on the track, with its status
               (draft | inProgress | completed | halted)
  review       NOT OBSERVABLE through the API: always reported as "not-exposed-by-api"
  available    "confirmed" only when an independent signal says so:
                 internal track: the release is `completed` (internal testing has no review;
                                 testers still need to be on the tester list/opt in)
                 production:     the public store page shows the versionName (best effort)
               otherwise "unconfirmed". Never announce "ready to update" on "unconfirmed".
"""
import argparse
import json
import hashlib
import io
import os
import struct
import re
import subprocess
import sys
import tempfile
import urllib.request

SCOPE = "https://www.googleapis.com/auth/androidpublisher"
TRACKS = ("internal", "production")
RELEASE_STATUSES = ("completed", "draft", "inProgress", "halted")


# ---- pure logic (unit-tested offline) --------------------------------------------------

def check_version_code(new_code, uploaded_codes):
    """Return (ok, reason). New code must be strictly higher than any code already in Play."""
    codes = sorted({int(c) for c in uploaded_codes})
    if new_code in codes:
        return False, "versionCode %d is already uploaded to Play" % new_code
    if codes and new_code < codes[-1]:
        return False, "versionCode %d is lower than the highest uploaded (%d)" % (
            new_code, codes[-1])
    return True, "versionCode %d is new (highest uploaded: %s)" % (
        new_code, codes[-1] if codes else "none")


def releases_for(tracks, version_code):
    """[(track, release_dict)] for every track release that contains `version_code`."""
    found = []
    for t in tracks:
        for r in t.get("releases", []) or []:
            if str(version_code) in [str(c) for c in (r.get("versionCodes") or [])]:
                found.append((t.get("track"), r))
    return found


def stage_report(version_code, bundle_codes, tracks, store_page_has_version=None):
    """The distinct stages for one versionCode. `store_page_has_version` is the best-effort
    public-listing signal (True/False/None)."""
    uploaded = int(version_code) in {int(c) for c in bundle_codes}
    on = releases_for(tracks, version_code)
    on_track = [{"track": t, "status": r.get("status"), "userFraction": r.get("userFraction"),
                 "name": r.get("name"),
                 "notesLanguages": [n.get("language") for n in r.get("releaseNotes") or []]}
                for t, r in on]
    available, why = "unconfirmed", "no independent availability signal yet"
    for t, r in on:
        if t == "internal" and r.get("status") == "completed":
            available, why = "confirmed", "internal testing release is completed (no review step)"
        if t == "production" and r.get("status") == "completed" and store_page_has_version:
            available, why = "confirmed", "public store page shows the version"
    if not uploaded:
        state = "not-uploaded"
    elif not on_track:
        state = "uploaded-not-released"
    elif any(x["status"] == "halted" for x in on_track):
        state = "halted"
    elif available == "confirmed":
        state = "available"
    elif any(x["status"] == "draft" for x in on_track):
        state = "draft-on-track"
    else:
        state = "submitted-awaiting-availability"
    return {
        "versionCode": int(version_code),
        "state": state,
        "uploaded": uploaded,
        "processed": uploaded,
        "onTrack": on_track,
        "review": "not-exposed-by-api",
        "available": available,
        "availableReason": why,
    }


NOTES_MAX = 500  # Play's limit per language


def release_notes(root, version_code):
    """Play `releaseNotes` from <root>/<lang>/changelogs/<versionCode>.txt; ValueError if a note
    is empty or too long. No files means no notes ([])."""
    notes = []
    for lang in sorted(os.listdir(root)) if os.path.isdir(root) else []:
        path = os.path.join(root, lang, "changelogs", "%s.txt" % version_code)
        if not os.path.isfile(path):
            continue
        with open(path, encoding="utf-8") as fh:
            text = fh.read().strip()
        if not 0 < len(text) <= NOTES_MAX:
            raise ValueError("%s: %d characters, need 1-%d" % (path, len(text), NOTES_MAX))
        notes.append({"language": lang, "text": text})
    return notes


# ---- listing images (validation is pure and unit-tested offline) ---------------------

PNG_MAGIC = b"\x89PNG\r\n\x1a\n"
PHONE_SIZE = (1080, 1920)
FEATURE_SIZE = (1024, 500)
MIN_SCREENSHOTS, MAX_SCREENSHOTS = 2, 8


def png_size(path):
    """(width, height) from a PNG's IHDR chunk; ValueError if the file is not a PNG."""
    with open(path, "rb") as fh:
        head = fh.read(24)
    if len(head) < 24 or head[:8] != PNG_MAGIC or head[12:16] != b"IHDR":
        raise ValueError("not a PNG")
    return struct.unpack(">II", head[16:24])


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def listing_plan(root):
    """(plan, errors). plan = {lang: {"phoneScreenshots": [paths], "featureGraphic": [path]}}
    for every language folder under `root` that has any listing image. Paths are in filename order."""
    plan, errors = {}, []
    if not os.path.isdir(root):
        return plan, ["%s is not a directory" % root]
    for lang in sorted(os.listdir(root)):
        images = os.path.join(root, lang, "images")
        if not os.path.isdir(images):
            continue
        entry = {}
        shots_dir = os.path.join(images, "phoneScreenshots")
        shots = sorted(os.path.join(shots_dir, f) for f in os.listdir(shots_dir)
                       if f.lower().endswith(".png")) if os.path.isdir(shots_dir) else []
        if shots:
            entry["phoneScreenshots"] = shots
        feature = os.path.join(images, "featureGraphic.png")
        if os.path.isfile(feature):
            entry["featureGraphic"] = [feature]
        if not entry:
            continue
        plan[lang] = entry
        errors.extend(validate_listing_lang(lang, entry))
    if not plan:
        errors.append("no listing images found under %s" % root)
    return plan, errors


def validate_listing_lang(lang, entry):
    """Errors for one language's images: PNG, exact sizes, 2-8 phone screenshots."""
    errors = []
    shots = entry.get("phoneScreenshots", [])
    if shots and not MIN_SCREENSHOTS <= len(shots) <= MAX_SCREENSHOTS:
        errors.append("%s: %d phone screenshots, need %d-%d" % (
            lang, len(shots), MIN_SCREENSHOTS, MAX_SCREENSHOTS))
    for kind, want in (("phoneScreenshots", PHONE_SIZE), ("featureGraphic", FEATURE_SIZE)):
        for path in entry.get(kind, []):
            try:
                size = png_size(path)
            except (OSError, ValueError) as e:
                errors.append("%s: %s: %s" % (lang, path, e))
                continue
            if tuple(size) != want:
                errors.append("%s: %s is %dx%d, need %dx%d" % (lang, path, size[0], size[1], want[0], want[1]))
    return errors


def cmd_listing_images(args):
    plan, errors = listing_plan(args.dir)
    summary = {lang: {kind: [{"file": os.path.basename(p), "sha256": sha256_file(p)} for p in paths]
                      for kind, paths in entry.items()} for lang, entry in plan.items()}
    if errors or args.dry_run:
        print(json.dumps({"command": "listing-images", "ok": not errors, "dryRun": bool(args.dry_run),
                          "errors": errors, "plan": summary}, indent=2))
        return 1 if errors else 0
    from googleapiclient.http import MediaFileUpload
    api = service(args.credentials)
    report = {}
    for lang, entry in plan.items():
        edit_id = api.edits().insert(packageName=args.package, body={}).execute()["id"]
        committed = False
        try:
            counts = {}
            for kind, paths in entry.items():
                api.edits().images().deleteall(packageName=args.package, editId=edit_id,
                                               language=lang, imageType=kind).execute()
                for path in paths:
                    api.edits().images().upload(packageName=args.package, editId=edit_id, language=lang,
                                                imageType=kind,
                                                media_body=MediaFileUpload(path, mimetype="image/png")).execute()
                counts[kind] = len(paths)
            api.edits().commit(packageName=args.package, editId=edit_id).execute()
            committed = True
        finally:
            if not committed:
                discard_edit(api, args.package, edit_id)
        report[lang] = {"uploaded": counts, "files": summary[lang]}
    print(json.dumps({"command": "listing-images", "ok": True, "package": args.package,
                      "languages": report}, indent=2))
    return 0


# ---- listing contact email --------------------------------------------------------------

EMAIL_RE = re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+")


def read_contact_email(path):
    with open(path, encoding="utf-8") as fh:
        email = fh.read().strip()
    if not EMAIL_RE.fullmatch(email):
        raise ValueError("%s does not hold one email address" % path)
    return email


def cmd_contact_email(args):
    """Only contactEmail changes: patch leaves the website, phone and default language as they are."""
    email = read_contact_email(args.file)
    api = service(args.credentials)
    edit_id = api.edits().insert(packageName=args.package, body={}).execute()["id"]
    committed = False
    try:
        before = api.edits().details().get(packageName=args.package, editId=edit_id).execute().get("contactEmail")
        if before != email:
            api.edits().details().patch(packageName=args.package, editId=edit_id,
                                        body={"contactEmail": email}).execute()
            api.edits().commit(packageName=args.package, editId=edit_id).execute()
            committed = True
    finally:
        if not committed:
            discard_edit(api, args.package, edit_id)
    print(json.dumps({"command": "contact-email", "ok": True, "before": before, "after": email,
                      "changed": committed}, indent=2))
    return 0


# ---- API access -------------------------------------------------------------------------

def colon_fingerprint(hex_or_colon):
    """AA:BB:... (upper-case, colon-separated) from a hex string; None if it is not hex."""
    h = re.sub(r"[^0-9A-Fa-f]", "", hex_or_colon or "").upper()
    if not h or len(h) % 2:
        return None
    return ":".join(h[i:i + 2] for i in range(0, len(h), 2))


def parse_keytool_fingerprints(text):
    """{'sha1': 'AA:..', 'sha256': 'AA:..'} from `keytool -printcert` output (public fingerprints only)."""
    out = {}
    for key, label in (("sha1", "SHA1"), ("sha256", "SHA256")):
        m = re.search(r"^\s*%s:\s*([0-9A-Fa-f:]+)\s*$" % label, text or "", re.M)
        if m:
            out[key] = colon_fingerprint(m.group(1))
    return out


_SIG_BLOCK_MAGIC = b"APK Sig Block 42"
_V2_ID, _V3_ID = 0x7109871A, 0xF05368C0


def _u32_items(buf):
    """Split a sequence of u32-length-prefixed items."""
    items, i = [], 0
    while i + 4 <= len(buf):
        (n,) = struct.unpack_from("<I", buf, i)
        items.append(buf[i + 4:i + 4 + n])
        i += 4 + n
    return items


def apk_signing_cert_hashes(path):
    """Public SHA-1 and SHA-256 (AA:BB:..) of the first signer certificate in an APK's v2/v3 signing block
    (KAN-571). Needed because the Android OAuth client is registered by SHA-1 and Play only returns SHA-256.
    Raises ValueError if there is no readable signing block."""
    with open(path, "rb") as fh:
        data = fh.read()
    eocd = data.rfind(b"PK\x05\x06")
    if eocd < 0:
        raise ValueError("no EOCD")
    (cd_off,) = struct.unpack_from("<I", data, eocd + 16)
    if data[cd_off - 16:cd_off] != _SIG_BLOCK_MAGIC:
        raise ValueError("no signing block")
    (size,) = struct.unpack_from("<Q", data, cd_off - 24)
    start = cd_off - size - 8
    pos, end = start + 8, cd_off - 24
    while pos + 12 <= end:
        (n,) = struct.unpack_from("<Q", data, pos)
        (pid,) = struct.unpack_from("<I", data, pos + 8)
        value = data[pos + 12:pos + 8 + n]
        pos += 8 + n
        if pid not in (_V2_ID, _V3_ID):
            continue
        signers = _u32_items(_u32_items(value)[0])
        signed_data = _u32_items(signers[0])[0]
        parts = _u32_items(signed_data)  # digests, certificates, ...
        certs = _u32_items(parts[1])
        der = certs[0]
        return {"sha1": colon_fingerprint(hashlib.sha1(der).hexdigest()),
                "sha256": colon_fingerprint(hashlib.sha256(der).hexdigest())}
    raise ValueError("no v2/v3 signer")


def signing_report(api, package, version_code):
    """Read-only (KAN-571): the certificate Google Play signs this version with (the APP SIGNING key that
    users' devices see, not the upload key). Public fingerprints only; any failure is reported as a reason
    class, never raised, so `status` keeps working."""
    try:
        resp = api.generatedapks().list(packageName=package, versionCode=int(version_code)).execute()
    except Exception as e:  # noqa: BLE001 - report the class, never the message
        return {"checked": False, "reason": "list-failed:" + type(e).__name__}
    apks = resp.get("generatedApks") or []
    sha256 = sorted({colon_fingerprint(a.get("certificateSha256Hash")) for a in apks
                     if colon_fingerprint(a.get("certificateSha256Hash"))})
    report = {"checked": True, "generatedApkCount": len(apks), "certificateSha256": sha256}
    download_id = next(((a.get("generatedUniversalApk") or {}).get("downloadId") for a in apks
                        if (a.get("generatedUniversalApk") or {}).get("downloadId")), None)
    if not download_id:
        report["sha1"] = None
        report["sha1Reason"] = "no-universal-apk"
        return report
    path = None
    try:
        from googleapiclient.http import MediaIoBaseDownload
        with tempfile.NamedTemporaryFile(suffix=".apk", delete=False) as fh:
            path = fh.name
            req = api.generatedapks().download_media(
                packageName=package, versionCode=int(version_code), downloadId=download_id)
            dl = MediaIoBaseDownload(fh, req)
            done = False
            while not done:
                _, done = dl.next_chunk()
        found = apk_signing_cert_hashes(path)
        report["sha1"] = found.get("sha1")
        report["certificateSha256FromApk"] = found.get("sha256")
    except Exception as e:  # noqa: BLE001
        report["sha1"] = None
        report["sha1Reason"] = "download-failed:" + type(e).__name__
    finally:
        if path:
            try:
                os.unlink(path)
            except OSError:
                pass
    return report


def service(credentials_path):
    from google.oauth2 import service_account
    from googleapiclient.discovery import build
    creds = service_account.Credentials.from_service_account_file(credentials_path, scopes=[SCOPE])
    return build("androidpublisher", "v3", credentials=creds, cache_discovery=False)


def list_bundle_codes(api, package, edit_id):
    res = api.edits().bundles().list(packageName=package, editId=edit_id).execute()
    return [b["versionCode"] for b in res.get("bundles", [])]


def list_tracks(api, package, edit_id):
    res = api.edits().tracks().list(packageName=package, editId=edit_id).execute()
    return res.get("tracks", [])


def store_page_has_version(package, version_name):
    """Best effort: does the public Play page mention this versionName? None if unreachable."""
    if not version_name:
        return None
    url = "https://play.google.com/store/apps/details?id=%s&hl=en&gl=US" % package
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=20) as resp:
            html = resp.read().decode("utf-8", "replace")
    except Exception:  # noqa: BLE001 - any failure means "no signal"
        return None
    return bool(re.search(r'"%s"' % re.escape(version_name), html))


def read_only_edit(api, package):
    edit = api.edits().insert(packageName=package, body={}).execute()
    return edit["id"]


def discard_edit(api, package, edit_id):
    try:
        api.edits().delete(packageName=package, editId=edit_id).execute()
    except Exception:  # noqa: BLE001 - an abandoned read-only edit expires by itself
        pass


# ---- commands ---------------------------------------------------------------------------

def cmd_check(args):
    api = service(args.credentials)
    edit_id = read_only_edit(api, args.package)
    try:
        codes = list_bundle_codes(api, args.package, edit_id)
        track_codes = [c for t in list_tracks(api, args.package, edit_id)
                       for r in t.get("releases", []) or [] for c in r.get("versionCodes", []) or []]
    finally:
        discard_edit(api, args.package, edit_id)
    ok, reason = check_version_code(int(args.version_code), list(codes) + list(track_codes))
    print(json.dumps({"command": "check", "ok": ok, "reason": reason,
                      "highestUploaded": max([int(c) for c in list(codes) + list(track_codes)] or [0])}))
    return 0 if ok else 1


def cmd_upload(args):
    code = int(args.version_code)
    notes = release_notes(args.notes_dir, code)
    if args.track == "production" and not notes:
        print(json.dumps({"command": "upload", "ok": False, "reason":
                          "no release notes for versionCode %d under %s" % (code, args.notes_dir)}))
        return 1
    from googleapiclient.http import MediaFileUpload
    api = service(args.credentials)
    edit = api.edits().insert(packageName=args.package, body={}).execute()
    edit_id = edit["id"]
    committed = False
    try:
        codes = list_bundle_codes(api, args.package, edit_id)
        ok, reason = check_version_code(code, codes)
        if not ok:
            print(json.dumps({"command": "upload", "ok": False, "reason": reason}))
            return 1
        media = MediaFileUpload(args.aab, mimetype="application/octet-stream", resumable=True)
        up = api.edits().bundles().upload(packageName=args.package, editId=edit_id,
                                          media_body=media).execute()
        if int(up["versionCode"]) != code:
            print(json.dumps({"command": "upload", "ok": False,
                              "reason": "uploaded bundle has versionCode %s, expected %d"
                                        % (up["versionCode"], code)}))
            return 1
        release = {"versionCodes": [str(code)], "status": args.status}
        if args.release_name:
            release["name"] = args.release_name
        if notes:
            release["releaseNotes"] = notes
        if args.user_fraction:
            release["status"] = "inProgress"
            release["userFraction"] = float(args.user_fraction)
        api.edits().tracks().update(packageName=args.package, editId=edit_id, track=args.track,
                                    body={"track": args.track, "releases": [release]}).execute()
        api.edits().commit(packageName=args.package, editId=edit_id).execute()
        committed = True
    finally:
        if not committed:
            discard_edit(api, args.package, edit_id)
    # Read back with a fresh edit: the committed state, not what we sent.
    return read_back(api, args, expect_track=args.track)


def read_back(api, args, expect_track=None, extra=None):
    edit_id = read_only_edit(api, args.package)
    try:
        codes = list_bundle_codes(api, args.package, edit_id)
        tracks = list_tracks(api, args.package, edit_id)
    finally:
        discard_edit(api, args.package, edit_id)
    page = None
    if expect_track in (None, "production") and getattr(args, "version_name", None):
        page = store_page_has_version(args.package, args.version_name)
    report = stage_report(args.version_code, codes, tracks, page)
    verified = report["uploaded"] and (
        expect_track is None or any(x["track"] == expect_track for x in report["onTrack"]))
    report.update({"command": args.command, "ok": bool(verified), "package": args.package})
    if extra:
        report.update(extra)
    print(json.dumps(report, indent=2))
    return 0 if verified else 1


def country_report(api, package, track="production"):
    """Countries the track is offered in. Read-only: the Publisher API has no way to change them."""
    edit_id = api.edits().insert(packageName=package, body={}).execute()["id"]
    try:
        res = api.edits().countryavailability().get(packageName=package, editId=edit_id, track=track).execute()
    except Exception as err:  # noqa: BLE001 - extra information; it must not fail the status report
        return {"track": track, "error": str(err)[:200]}
    finally:
        discard_edit(api, package, edit_id)
    codes = sorted(c.get("countryCode", "") for c in res.get("countries") or [])
    return {"track": track, "count": len(codes), "restOfWorld": bool(res.get("restOfWorld")), "countries": " ".join(codes)}


def cmd_status(args):
    api = service(args.credentials)
    return read_back(api, args, expect_track=args.track,
                     extra={"playSigning": signing_report(api, args.package, args.version_code),
                            "countryAvailability": country_report(api, args.package)})


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="command", required=True)
    for name in ("check", "upload", "status"):
        p = sub.add_parser(name)
        p.add_argument("--package", required=True)
        p.add_argument("--version-code", required=True)
        p.add_argument("--credentials", required=True, help="path to the service-account JSON file")
        if name in ("upload", "status"):
            p.add_argument("--version-name")
        if name == "upload":
            p.add_argument("--aab", required=True)
            p.add_argument("--track", required=True, choices=TRACKS)
            p.add_argument("--status", default="completed", choices=("completed", "draft"))
            p.add_argument("--user-fraction", default="")
            p.add_argument("--release-name", default="")
            p.add_argument("--notes-dir", default="store/play",
                           help="release notes: <dir>/<lang>/changelogs/<versionCode>.txt")
        if name == "status":
            p.add_argument("--track", choices=TRACKS)
    p = sub.add_parser("listing-images")
    p.add_argument("--package", required=True)
    p.add_argument("--credentials", help="path to the service-account JSON file (not needed with --dry-run)")
    p.add_argument("--dir", default="store/play")
    p.add_argument("--dry-run", action="store_true")
    p = sub.add_parser("contact-email")
    p.add_argument("--package", required=True)
    p.add_argument("--credentials", required=True, help="path to the service-account JSON file")
    p.add_argument("--file", default="store/contact_email.txt")
    args = ap.parse_args(argv)
    if args.command == "listing-images" and not args.dry_run and not args.credentials:
        ap.error("--credentials is required unless --dry-run")
    return {"check": cmd_check, "upload": cmd_upload, "status": cmd_status,
            "listing-images": cmd_listing_images, "contact-email": cmd_contact_email}[args.command](args)


if __name__ == "__main__":
    sys.exit(main())
