#!/usr/bin/env python3
"""Offline checks of the iOS release logic (KAN-568). No network, no credentials, no PyJWT needed."""
import io
import json
import os
import tempfile
import sys
import unittest
from contextlib import redirect_stdout

sys.path.insert(0, os.path.dirname(__file__))
import asc_release as r  # noqa: E402
import prepare_manual_signing as p  # noqa: E402
import fetch_profiles as fp  # noqa: E402

PBXPROJ = os.path.join(os.path.dirname(__file__), "..", "..", "ios", "Runner.xcodeproj", "project.pbxproj")


class FakeClient:
    """Answers the few GETs the commands make; records every write."""

    def __init__(self, builds, versions, beta=None, locs=()):
        self.builds, self.versions, self.beta, self.writes = builds, versions, beta, []
        self.locs, self.bodies = list(locs), []
        self.review_detail = None

    def get(self, path, params=None):
        if path == "/v1/apps":
            return {"data": [{"id": "APP1"}]}
        if path == "/v1/builds":
            return self.builds
        if path.endswith("/buildBetaDetail"):
            return {"data": {"attributes": self.beta}} if self.beta else {"data": None}
        if path.endswith("/appStoreVersions"):
            return {"data": self.versions}
        if path.endswith("/appStoreVersionLocalizations"):
            return {"data": self.locs}
        if path.endswith("/appStoreReviewDetail"):
            return {"data": self.review_detail}
        raise AssertionError("unexpected GET " + path)

    def request(self, method, path, params=None, body=None):
        self.writes.append((method, path))
        self.bodies.append(body)
        return {"data": {"id": "SUB1"}}


def builds_payload(*rows):
    return {"data": [{"id": "B%s" % n, "attributes": {"version": str(n), "processingState": st, "expired": False,
                                                       "uploadedDate": "2026-10-18"},
                      "relationships": {"preReleaseVersion": {"data": {"id": "PV" + v}}}}
                     for n, st, v in rows],
            "included": [{"type": "preReleaseVersions", "id": "PV" + v, "attributes": {"version": v}}
                         for v in sorted({v for _, _, v in rows})]}


class BuildNumberGuard(unittest.TestCase):
    def test_new_higher_number_is_ok(self):
        self.assertTrue(r.check_build_number(176, ["174", "175"])[0])

    def test_duplicate_refused(self):
        ok, why = r.check_build_number(175, ["174", "175"])
        self.assertFalse(ok)
        self.assertIn("already uploaded", why)

    def test_lower_refused(self):
        self.assertFalse(r.check_build_number(10, ["174"])[0])

    def test_first_build_ok(self):
        self.assertTrue(r.check_build_number(1, [])[0])

    def test_next_number(self):
        self.assertEqual(r.next_build_number(["174", "175", "x"]), 176)
        self.assertEqual(r.next_build_number([]), 1)

    def test_build_number_must_be_a_positive_integer(self):
        for bad in ("", "0", "-1", "1.5", "abc", "1 2"):
            with self.assertRaises(ValueError):
                r.build_number_value(bad)
        self.assertEqual(r.build_number_value(" 42 "), 42)


class Stages(unittest.TestCase):
    def build(self, state="VALID"):
        return r.parse_builds(builds_payload((176, state, "1.7.9")))[0]

    def test_not_uploaded(self):
        rep = r.stage_report(None, None, [], None)
        self.assertFalse(rep["uploaded"])
        self.assertEqual(rep["available"], "unconfirmed")

    def test_processing_vs_testflight_are_distinct(self):
        rep = r.stage_report(self.build("PROCESSING"), None, [], None)
        self.assertEqual((rep["uploaded"], rep["processing"], rep["testflight"]), (True, "PROCESSING", None))
        rep = r.stage_report(self.build("VALID"), {"internalBuildState": "IN_BETA_TESTING"}, [], None)
        self.assertEqual((rep["processing"], rep["testflight"]), ("VALID", "IN_BETA_TESTING"))
        self.assertEqual(rep["review"], "none")
        self.assertEqual(rep["available"], "unconfirmed")

    def test_compliance_blocker_is_reported(self):
        rep = r.stage_report(self.build(), {"internalBuildState": "MISSING_EXPORT_COMPLIANCE"}, [], None)
        self.assertEqual(rep["testflightBlocker"], "MISSING_EXPORT_COMPLIANCE")

    def version(self, state, name="1.7.9"):
        return {"id": "V1", "attributes": {"versionString": name, "appVersionState": state}}

    def test_review_stages(self):
        for state, review in (("PREPARE_FOR_SUBMISSION", "not-submitted"), ("WAITING_FOR_REVIEW", "waiting-for-review"),
                              ("IN_REVIEW", "in-review"), ("REJECTED", "rejected"), ("UNRESOLVED_ISSUES", "rejected"),
                              ("PENDING_DEVELOPER_RELEASE", "approved"), ("READY_FOR_SALE", "approved")):
            rep = r.stage_report(self.build(), None, [self.version(state)], None)
            self.assertEqual(rep["review"], review, state)
            self.assertEqual(rep["submission"], state)

    def test_available_needs_an_independent_signal(self):
        v = [self.version("READY_FOR_SALE")]
        self.assertEqual(r.stage_report(self.build(), None, v, None)["available"], "unconfirmed")
        self.assertEqual(r.stage_report(self.build(), None, v, "1.7.8")["available"], "unconfirmed")
        self.assertEqual(r.stage_report(self.build(), None, v, "1.7.9")["available"], "confirmed")
        # approved but not on sale yet is never "available"
        self.assertEqual(r.stage_report(self.build(), None, [self.version("PENDING_DEVELOPER_RELEASE")], "1.7.9")["available"], "unconfirmed")

    def test_other_version_does_not_leak_in(self):
        rep = r.stage_report(self.build(), None, [self.version("READY_FOR_SALE", name="1.7.8")], "1.7.8")
        self.assertEqual(rep["submission"], None)
        self.assertEqual(rep["available"], "unconfirmed")


class Commands(unittest.TestCase):
    def run_cmd(self, argv, client):
        out = io.StringIO()
        with redirect_stdout(out):
            code = r.main(argv + ["--key-file", "/nonexistent.p8", "--key-id", "KID", "--issuer-id", "ISS"], client=client)
        return code, json.loads(out.getvalue().strip().splitlines()[0] if out.getvalue().startswith("{\"") else out.getvalue())

    def test_check_refuses_duplicate(self):
        c = FakeClient(builds_payload((175, "VALID", "1.7.9")), [])
        code, rep = self.run_cmd(["check", "--bundle-id", "app.dabbler.pro", "--build-number", "175"], c)
        self.assertEqual(code, 1)
        self.assertFalse(rep["ok"])

    def test_check_accepts_new(self):
        c = FakeClient(builds_payload((175, "VALID", "1.7.9")), [])
        self.assertEqual(self.run_cmd(["check", "--bundle-id", "app.dabbler.pro", "--build-number", "176"], c)[0], 0)

    def test_next(self):
        c = FakeClient(builds_payload((175, "VALID", "1.7.9")), [])
        code, rep = self.run_cmd(["next", "--bundle-id", "app.dabbler.pro"], c)
        self.assertEqual((code, rep["nextBuildNumber"]), (0, 176))

    def test_submit_is_a_dry_run_without_confirm_and_never_writes(self):
        versions = [{"id": "V1", "attributes": {"versionString": "1.7.9", "appVersionState": "PREPARE_FOR_SUBMISSION"}}]
        c = FakeClient(builds_payload((176, "VALID", "1.7.9")), versions)
        code, rep = self.run_cmd(["submit", "--bundle-id", "app.dabbler.pro", "--version-name", "1.7.9",
                                  "--build-number", "176"], c)
        self.assertEqual(code, 0)
        self.assertTrue(rep["dryRun"])
        self.assertEqual(c.writes, [])

    def test_submit_refuses_unprocessed_build_and_wrong_state(self):
        versions = [{"id": "V1", "attributes": {"versionString": "1.7.9", "appVersionState": "PREPARE_FOR_SUBMISSION"}}]
        c = FakeClient(builds_payload((176, "PROCESSING", "1.7.9")), versions)
        self.assertEqual(self.run_cmd(["submit", "--bundle-id", "b", "--version-name", "1.7.9", "--build-number", "176"], c)[0], 1)
        versions[0]["attributes"]["appVersionState"] = "WAITING_FOR_REVIEW"
        c = FakeClient(builds_payload((176, "VALID", "1.7.9")), versions)
        self.assertEqual(self.run_cmd(["submit", "--bundle-id", "b", "--version-name", "1.7.9", "--build-number", "176"], c)[0], 1)
        self.assertEqual(c.writes, [])

    def test_submit_with_confirm_writes_in_the_documented_order(self):
        versions = [{"id": "V1", "attributes": {"versionString": "1.7.9", "appVersionState": "PREPARE_FOR_SUBMISSION"}}]
        c = FakeClient(builds_payload((176, "VALID", "1.7.9")), versions)
        code, _ = self.run_cmd(["submit", "--bundle-id", "b", "--version-name", "1.7.9", "--build-number", "176", "--confirm"], c)
        self.assertEqual(code, 0)
        self.assertEqual([w[0] for w in c.writes], ["PATCH", "POST", "POST", "PATCH"])


class SubmitTextAndReleaseType(unittest.TestCase):
    run_cmd = Commands.run_cmd

    ARGS = ["submit", "--bundle-id", "b", "--version-name", "1.7.9", "--build-number", "176"]

    def client(self, **notes):
        versions = [{"id": "V1", "attributes": {"versionString": "1.7.9", "releaseType": "MANUAL",
                                                "appVersionState": "PREPARE_FOR_SUBMISSION"}}]
        return FakeClient(builds_payload((176, "VALID", "1.7.9")), versions, locs=[
            {"id": "L-" + k, "attributes": {"locale": k.replace("_", "-"), "whatsNew": v}} for k, v in notes.items()])

    def text_dir(self, d, **notes):
        for k, v in notes.items():
            path = os.path.join(d, k.replace("_", "-"), "text")
            os.makedirs(path)
            with open(os.path.join(path, "whats_new.txt"), "w", encoding="utf-8") as fh:
                fh.write(v)
        return ["--text-dir", d]

    def test_empty_notes_are_filled_and_existing_ones_kept(self):
        with tempfile.TemporaryDirectory() as d:
            extra = self.text_dir(d, en_GB="Ours", ar_SA="نص")
            c = self.client(en_GB="Typed by hand", ar_SA=None)
            code, rep = self.run_cmd(self.ARGS + extra + ["--confirm", "--release-type", "AFTER_APPROVAL"], c)
        self.assertEqual((code, rep["whatsNew"]), (0, {"ar-SA": "empty", "en-GB": "differs"}))
        self.assertEqual(c.writes[:2], [("PATCH", "/v1/appStoreVersionLocalizations/L-ar_SA"),
                                        ("PATCH", "/v1/appStoreVersions/V1")])
        self.assertEqual(c.bodies[0]["data"]["attributes"], {"whatsNew": "نص"})
        self.assertEqual(c.bodies[1]["data"]["attributes"], {"releaseType": "AFTER_APPROVAL"})

    def test_different_notes_are_shown_and_replaced_only_when_asked(self):
        with tempfile.TemporaryDirectory() as d:
            extra = self.text_dir(d, en_GB="Ours")
            c = self.client(en_GB="Old")
            _, rep = self.run_cmd(self.ARGS + extra, c)
            self.assertEqual((rep["liveWhatsNew"], c.writes), ({"en-GB": "Old"}, []))
            self.run_cmd(self.ARGS + extra + ["--confirm", "--replace-notes"], c)
        self.assertEqual(c.writes[0], ("PATCH", "/v1/appStoreVersionLocalizations/L-en_GB"))
        self.assertEqual(c.bodies[0]["data"]["attributes"], {"whatsNew": "Ours"})

    def test_empty_notes_without_a_text_file_are_refused(self):
        with tempfile.TemporaryDirectory() as d:
            c = self.client(ar_SA=None)
            code, _ = self.run_cmd(self.ARGS + ["--text-dir", d, "--confirm"], c)
        self.assertEqual((code, c.writes), (1, []))

    def test_the_review_contact_is_replaced_only_when_it_differs_and_never_printed(self):
        for live, state, writes in (("old@x.com", "differs", 1), ("contact@dabbler.pro", "matches", 0)):
            with tempfile.TemporaryDirectory() as d:
                path = os.path.join(d, "email.txt")
                with open(path, "w", encoding="utf-8") as fh:
                    fh.write("contact@dabbler.pro\n")
                c = self.client()
                c.review_detail = {"id": "R1", "attributes": {"contactEmail": live, "contactPhone": "+1"}}
                code, rep = self.run_cmd(self.ARGS + ["--contact-file", path, "--confirm"], c)
            self.assertEqual((code, rep["reviewContactEmail"]), (0, state))
            self.assertNotIn("old@x.com", str(rep))
            hits = [b for w, b in zip(c.writes, c.bodies) if w == ("PATCH", "/v1/appStoreReviewDetails/R1")]
            self.assertEqual([h["data"]["attributes"] for h in hits], [{"contactEmail": "contact@dabbler.pro"}] * writes)

    def test_a_dry_run_writes_nothing(self):
        c = self.client(ar_SA=None, en_GB=None)
        code, rep = self.run_cmd(self.ARGS + ["--release-type", "AFTER_APPROVAL"], c)
        self.assertEqual((code, c.writes), (0, []))
        self.assertEqual(rep["releaseType"], {"current": "MANUAL", "wanted": "AFTER_APPROVAL"})


class AvailClient:
    """Fakes App Availability v2: two pages of territories; PATCHes change the state."""

    def __init__(self, state, new_flag=True, refuse=()):
        self.state, self.new_flag, self.refuse, self.writes = dict(state), new_flag, set(refuse), []

    def get(self, path, params=None):
        if path == "/v1/apps":
            return {"data": [{"id": "APP1"}]}
        if path == "/v1/apps/APP1/appAvailabilityV2":
            return {"data": {"id": "AV1", "attributes": {"availableInNewTerritories": self.new_flag}}}
        if path == "/v2/appAvailabilities/AV1/territoryAvailabilities":
            codes = sorted(self.state)
            half = len(codes) // 2
            first = (params or {}).get("cursor") is None
            chunk = codes[:half] if first else codes[half:]
            page = {"data": [{"id": "TA-" + c, "attributes": {"available": self.state[c]},
                              "relationships": {"territory": {"data": {"type": "territories", "id": c}}}} for c in chunk]}
            if first:
                page["links"] = {"next": "https://api.appstoreconnect.apple.com/v2/appAvailabilities/AV1/territoryAvailabilities?cursor=X&limit=200"}
            return page
        raise AssertionError("unexpected GET " + path)

    def request(self, method, path, params=None, body=None):
        self.writes.append((method, path))
        if method == "PATCH":
            code = path.rsplit("TA-", 1)[1]
            if code in self.refuse:
                raise SystemExit(json.dumps({"ok": False, "reason": "HTTP 409"}))
            self.state[code] = body["data"]["attributes"]["available"]
        elif method == "POST" and path == "/v2/appAvailabilities":
            self.new_flag = body["data"]["attributes"]["availableInNewTerritories"]
        return {}


def run_avail(client, *extra):
    buf = io.StringIO()
    with redirect_stdout(buf):
        rc = r.main(["availability", "--bundle-id", "b", "--key-file", "x", "--key-id", "k", "--issuer-id", "i",
                     "--exclude", "CHN AUT FRA"] + list(extra), client=client)
    return rc, json.loads(buf.getvalue())


class Availability(unittest.TestCase):
    STATE = {"ARE": True, "SAU": True, "USA": False, "GBR": False, "CHN": False, "AUT": True, "FRA": False}

    def rows(self):
        return [("TA-" + c, c, a) for c, a in self.STATE.items()]

    def test_plan_turns_on_non_excluded_and_off_excluded(self):
        plan = r.plan_availability(self.rows(), ["chn", "AUT", "FRA", "XXX"])
        self.assertEqual([c for c, _ in plan["turnOn"]], ["GBR", "USA"])
        self.assertEqual([c for c, _ in plan["turnOff"]], ["AUT"])
        self.assertEqual(plan["unknownExcluded"], ["XXX"])

    def test_plan_is_empty_when_already_done(self):
        rows = [("TA-" + c, c, c not in ("CHN", "AUT")) for c in ("CHN", "AUT", "USA")]
        plan = r.plan_availability(rows, ["CHN", "AUT"])
        self.assertEqual((plan["turnOn"], plan["turnOff"]), ([], []))

    def test_dry_run_writes_nothing_and_reads_every_page(self):
        c = AvailClient(self.STATE)
        rc, out = run_avail(c)
        self.assertEqual(rc, 0)
        self.assertEqual(c.writes, [])
        self.assertTrue(out["dryRun"])
        self.assertEqual(out["before"]["territories"], 7)
        self.assertEqual(out["plan"]["turnOn"], ["GBR", "USA"])
        self.assertEqual(out["plan"]["turnOff"], ["AUT"])
        self.assertTrue(out["plan"]["setAvailableInNewTerritoriesFalse"])

    def test_confirm_applies_and_reports_after(self):
        c = AvailClient(self.STATE)
        rc, out = run_avail(c, "--confirm")
        self.assertEqual(rc, 0, out)
        self.assertEqual(out["after"]["availableCount"], 4)
        self.assertEqual(out["after"]["excludedAvailable"], [])
        self.assertFalse(out["after"]["availableInNewTerritories"])
        self.assertIn(("POST", "/v2/appAvailabilities"), c.writes)

    def test_refused_territory_is_reported_and_fails_the_run(self):
        c = AvailClient(self.STATE, new_flag=False, refuse={"USA"})
        rc, out = run_avail(c, "--confirm")
        self.assertEqual(rc, 1)
        self.assertEqual([f["territory"] for f in out["failed"]], ["USA"])
        self.assertNotIn(("POST", "/v2/appAvailabilities"), c.writes)


class AssetClient:
    """Fakes App Store versions, localizations and asset-library placements."""

    def __init__(self, with_target=False, apple_copies_locs=False, refuse_image=None):
        self.versions = [{"id": "V17", "attributes": {"versionString": "1.7.20", "appStoreState": "READY_FOR_DISTRIBUTION"}}]
        self.locs = {"V17": [{"id": "L17-en", "attributes": {"locale": "en-GB", "description": "D", "keywords": "k",
                                                             "whatsNew": "old"}},
                             {"id": "L17-ar", "attributes": {"locale": "ar-SA", "description": "AR"}}]}
        self.placements, self.writes, self.bodies = {}, [], []
        self.apple_copies_locs, self.refuse_image = apple_copies_locs, refuse_image
        if with_target:
            self._add_version("V18")

    def _add_version(self, vid):
        self.versions.append({"id": vid, "attributes": {"versionString": "1.8.0", "appStoreState": "PREPARE_FOR_SUBMISSION"}})
        self.locs[vid] = [{"id": vid + "-en", "attributes": {"locale": "en-GB"}}]
        if self.apple_copies_locs:
            self.locs[vid].append({"id": vid + "-ar", "attributes": {"locale": "ar-SA"}})

    def get(self, path, params=None):
        if path == "/v1/apps":
            return {"data": [{"id": "APP1"}]}
        if path == "/v1/apps/APP1/appStoreVersions":
            return {"data": self.versions}
        if path.endswith("/appStoreVersionLocalizations"):
            return {"data": self.locs[path.split("/")[3]]}
        if path.endswith("/placements"):
            lid = path.split("/")[3]
            return {"data": [{"id": "P%d" % n, "attributes": {"placementType": t},
                              "relationships": {"image": {"data": {"type": "appAssetLibraryImages", "id": i}}}}
                             for n, (t, i) in enumerate(self.placements.get(lid, []))]}
        raise AssertionError("unexpected GET " + path)

    def request(self, method, path, params=None, body=None):
        self.writes.append((method, path))
        self.bodies.append(body)
        d = body["data"]
        if path == "/v1/appStoreVersions":
            self._add_version("V18")
            return {"data": {"id": "V18"}}
        if path == "/v1/appStoreVersionLocalizations":
            vid = d["relationships"]["appStoreVersion"]["data"]["id"]
            self.locs[vid].append({"id": "%s-%s" % (vid, d["attributes"]["locale"][:2]), "attributes": d["attributes"]})
            return {"data": {}}
        if path == "/v1/appAssetLibraryPlacements":
            img = d["relationships"]["image"]["data"]["id"]
            if img == self.refuse_image:
                raise SystemExit(json.dumps({"ok": False, "reason": "App Store Connect API HTTP 409 ENTITY_ERROR: x: y"}))
            lid = d["relationships"]["appStoreVersionLocalization"]["data"]["id"]
            self.placements.setdefault(lid, []).append((d["attributes"]["placementType"], img))
            return {"data": {}}
        raise AssertionError("unexpected write " + path)


def run_assets(client, *extra):
    buf = io.StringIO()
    with redirect_stdout(buf):
        rc = r.main(["assets", "--bundle-id", "b", "--key-file", "x", "--key-id", "k", "--issuer-id", "i",
                     "--version-name", "1.8.0"] + list(extra), client=client)
    return rc, json.loads(buf.getvalue())


class Assets(unittest.TestCase):
    def test_parse_placements(self):
        rows = r.parse_placements(r.DEFAULT_PLACEMENTS)
        self.assertEqual(len(rows), 4)
        self.assertEqual(rows[0], ("en-GB", "PRODUCT_PAGE_HEADER_ASSET", "28c00019-4168-824a-8030-edd9e3d452b4"))
        self.assertEqual(rows[3][1], "APP_STORE_SEARCH_RESULTS_ASSET")
        with self.assertRaises(ValueError):
            r.parse_placements("en-GB:banner:X")

    def test_dry_run_without_version_writes_nothing(self):
        c = AssetClient()
        rc, out = run_assets(c)
        self.assertEqual(rc, 0, out)
        self.assertEqual(c.writes, [])
        self.assertTrue(out["dryRun"])
        self.assertEqual(out["plan"]["createVersion"]["releaseType"], "MANUAL")
        self.assertEqual(len(out["plan"]["createPlacements"]), 4)

    def test_dry_run_with_version_writes_nothing(self):
        c = AssetClient(with_target=True)
        rc, out = run_assets(c)
        self.assertEqual(rc, 0, out)
        self.assertEqual(c.writes, [])
        self.assertEqual(out["plan"]["copyLocalizations"], ["ar-SA"])

    def test_creates_version_copies_locale_and_places(self):
        c = AssetClient()
        rc, out = run_assets(c, "--confirm")
        self.assertEqual(rc, 0, out)
        self.assertEqual(c.writes[0], ("POST", "/v1/appStoreVersions"))
        v = c.bodies[0]["data"]["attributes"]
        self.assertEqual((v["platform"], v["versionString"], v["releaseType"]), ("IOS", "1.8.0", "MANUAL"))
        self.assertEqual(out["copiedLocalizations"], ["ar-SA"])
        copied = c.bodies[1]["data"]["attributes"]
        self.assertEqual(copied, {"locale": "ar-SA", "description": "AR"})
        self.assertEqual(c.writes.count(("POST", "/v1/appAssetLibraryPlacements")), 4)
        self.assertNotIn("PATCH", [w[0] for w in c.writes])  # no build attached, nothing submitted
        self.assertEqual(sum(len(v) for v in out["after"]["placements"].values()), 4)
        self.assertEqual(out["failed"], [])

    def test_apple_copied_locales_are_not_copied_again(self):
        c = AssetClient(apple_copies_locs=True)
        rc, out = run_assets(c, "--confirm")
        self.assertEqual(rc, 0, out)
        self.assertNotIn(("POST", "/v1/appStoreVersionLocalizations"), c.writes)

    def test_rerun_is_idempotent(self):
        c = AssetClient()
        run_assets(c, "--confirm")
        n = len(c.writes)
        rc, out = run_assets(c, "--confirm")
        self.assertEqual(rc, 0, out)
        self.assertEqual(len(c.writes), n)
        self.assertEqual(len(out["plan"]["alreadyPlaced"]), 4)
        self.assertEqual(out["plan"]["createPlacements"], [])

    def test_refused_placement_is_reported_verbatim(self):
        c = AssetClient(with_target=True, refuse_image="d4800019-4168-824a-802c-656731a07fb2")
        rc, out = run_assets(c, "--confirm")
        self.assertEqual(rc, 1)
        self.assertEqual(len(out["failed"]), 1)
        self.assertIn("ENTITY_ERROR: x: y", out["failed"][0]["reason"])

    def test_version_in_review_is_refused(self):
        c = AssetClient(with_target=True)
        c.versions[1]["attributes"]["appStoreState"] = "WAITING_FOR_REVIEW"
        rc, out = run_assets(c, "--confirm")
        self.assertEqual(rc, 1)
        self.assertEqual(c.writes, [])


class Token(unittest.TestCase):
    def test_claims_are_short_lived_and_scoped(self):
        c = r.jwt_claims("ISSUER", 1000)
        self.assertEqual((c["iss"], c["aud"], c["exp"] - c["iat"]), ("ISSUER", "appstoreconnect-v1", 600))
        self.assertLessEqual(c["exp"] - c["iat"], 1200)  # Apple's 20 minute ceiling

    def test_no_secret_in_source(self):
        with open(r.__file__, encoding="utf-8") as fh:
            src = fh.read()
        for needle in ("BEGIN PRIVATE KEY", "BEGIN EC PRIVATE KEY", "AuthKey_"):
            self.assertNotIn(needle, src)


class ManualSigning(unittest.TestCase):
    def setUp(self):
        with open(PBXPROJ, encoding="utf-8") as fh:
            self.text = fh.read()

    def test_only_runner_release_and_profile_change(self):
        new, patched = p.patch(self.text, "app.dabbler.pro", "Dabbler App Store")
        self.assertEqual(sorted(patched), ["Profile", "Release"])
        self.assertEqual(new.count("CODE_SIGN_STYLE = Manual;"), 2)
        self.assertEqual(new.count('PROVISIONING_PROFILE_SPECIFIER = "Dabbler App Store";'), 2)
        self.assertEqual(new.count('"CODE_SIGN_IDENTITY[sdk=iphoneos*]" = "Apple Distribution";'), 2)
        # Debug (Runner) and the RunnerTests targets keep automatic signing.
        self.assertEqual(self.text.count("CODE_SIGN_STYLE = Automatic;") - new.count("CODE_SIGN_STYLE = Automatic;"), 2)
        self.assertIn("app.dabbler.pro.RunnerTests", new)

    def test_second_run_refuses(self):
        new, _ = p.patch(self.text, "app.dabbler.pro", "Dabbler App Store")
        with self.assertRaises(SystemExit):  # already manual: refuse rather than patch twice
            p.patch(new, "app.dabbler.pro", "Dabbler App Store")

    def test_unknown_bundle_patches_nothing(self):
        _, patched = p.patch(self.text, "com.example.other", "X")
        self.assertEqual(patched, [])


class ExportOptions(unittest.TestCase):
    def test_export_options_match_the_project(self):
        import plistlib
        path = os.path.join(os.path.dirname(__file__), "..", "..", "ios", "ExportOptions-AppStore.plist")
        with open(path, "rb") as fh:
            d = plistlib.load(fh)
        self.assertEqual(d["method"], "app-store-connect")
        self.assertEqual(d["signingStyle"], "manual")
        self.assertEqual(d["teamID"], "J5636UH8V8")
        self.assertEqual(d["provisioningProfiles"], {
            "app.dabbler.pro": "Dabbler App Store Live Activities",
            "app.dabbler.pro.DabblerLiveActivity": "Dabbler Live Activity App Store"})
        self.assertEqual(d["destination"], "export")  # export only: the workflow uploads explicitly


class ManualSigningBothTargets(unittest.TestCase):
    def setUp(self):
        with open(PBXPROJ, encoding="utf-8") as fh:
            self.text = fh.read()

    def test_app_and_extension_release_and_profile(self):
        targets = p.parse_targets(["app.dabbler.pro=Dabbler App Store Live Activities",
                                   "app.dabbler.pro.DabblerLiveActivity=Dabbler Live Activity App Store"])
        new = p.patch_all(self.text, targets)
        self.assertEqual(new.count("CODE_SIGN_STYLE = Manual;"), 4)
        self.assertEqual(new.count('PROVISIONING_PROFILE_SPECIFIER = "Dabbler App Store Live Activities";'), 2)
        self.assertEqual(new.count('PROVISIONING_PROFILE_SPECIFIER = "Dabbler Live Activity App Store";'), 2)
        self.assertEqual(new.count('"CODE_SIGN_IDENTITY[sdk=iphoneos*]" = "Apple Distribution";'), 4)
        # Debug of both targets and the three RunnerTests configurations stay automatic.
        self.assertEqual(self.text.count("CODE_SIGN_STYLE = Automatic;") - new.count("CODE_SIGN_STYLE = Automatic;"), 4)
        # Every manual block keeps DEVELOPMENT_TEAM (the team is already set per target).
        for m in p.CONFIG_BLOCK.finditer(new):
            if "CODE_SIGN_STYLE = Manual;" in m.group(1):
                self.assertIn("DEVELOPMENT_TEAM = J5636UH8V8;", m.group(1))

    def test_legacy_two_arg_form(self):
        self.assertEqual(p.parse_targets(["app.dabbler.pro", "X"]), [("app.dabbler.pro", "X")])

    def test_unknown_bundle_fails(self):
        with self.assertRaises(SystemExit):
            p.patch_all(self.text, [("com.example.other", "X")])


def profile_row(pid, name, bundle_ref, cert_refs, state="ACTIVE", ptype="IOS_APP_STORE", expires="2027-10-11T00:00:00.000+00:00"):
    return {"type": "profiles", "id": pid,
            "attributes": {"name": name, "uuid": "uuid-" + pid, "profileState": state, "profileType": ptype,
                           "expirationDate": expires, "profileContent": "cHJvZmlsZQ=="},
            "relationships": {"bundleId": {"data": {"type": "bundleIds", "id": bundle_ref}},
                              "certificates": {"data": [{"type": "certificates", "id": c} for c in cert_refs]}}}


INCLUDED = [
    {"type": "bundleIds", "id": "BAPP", "attributes": {"identifier": "app.dabbler.pro"}},
    {"type": "bundleIds", "id": "BEXT", "attributes": {"identifier": "app.dabbler.pro.DabblerLiveActivity"}},
    {"type": "certificates", "id": "695H6GH8K4", "attributes": {"serialNumber": "0A1B2C3D"}},
    {"type": "certificates", "id": "L74ZN94NPH", "attributes": {"serialNumber": "77EE"}},
]


def profiles_payload(*rows):
    return {"data": list(rows), "included": INCLUDED}


class ProfileSelection(unittest.TestCase):
    def live(self):
        return fp.parse_profiles(profiles_payload(
            profile_row("WATP5T88TN", "Dabbler App Store Live Activities", "BAPP", ["695H6GH8K4"]),
            profile_row("XSD7V464AH", "Dabbler Live Activity App Store", "BEXT", ["695H6GH8K4"]),
            profile_row("W866N48D79", "Dabbler App Store", "BAPP", ["695H6GH8K4", "L74ZN94NPH"], state="INVALID"),
            profile_row("DEV1", "Dabbler Dev", "BAPP", ["695H6GH8K4"], ptype="IOS_APP_DEVELOPMENT")))

    def test_serial_normalisation(self):
        for raw in ("serial=0A1B2C3D", "0a:1b:2c:3d", "A1B2C3D", " 00a1b2c3d "):
            self.assertEqual(fp.normalize_serial(raw), "A1B2C3D")

    def test_parse_resolves_bundle_and_serials(self):
        rows = {r["id"]: r for r in self.live()}
        self.assertEqual(rows["XSD7V464AH"]["bundleId"], "app.dabbler.pro.DabblerLiveActivity")
        self.assertEqual(rows["W866N48D79"]["certSerials"], ["A1B2C3D", "77EE"])

    def test_picks_active_app_store_profile_with_matching_cert(self):
        live = self.live()
        app = fp.select_profile(live, "app.dabbler.pro", "serial=0A1B2C3D")
        ext = fp.select_profile(live, "app.dabbler.pro.DabblerLiveActivity", "0A1B2C3D")
        self.assertEqual((app["id"], app["uuid"]), ("WATP5T88TN", "uuid-WATP5T88TN"))
        self.assertEqual(ext["name"], "Dabbler Live Activity App Store")

    def test_invalid_and_development_profiles_are_never_picked(self):
        # The L74Z cert is only in the INVALID profile: that must fail, not fall back to it.
        with self.assertRaises(fp.SelectionError) as cm:
            fp.select_profile(self.live(), "app.dabbler.pro", "77EE")
        self.assertIn("77EE", str(cm.exception))
        self.assertIn("Dabbler App Store Live Activities", str(cm.exception))

    def test_no_profile_for_bundle(self):
        with self.assertRaises(fp.SelectionError):
            fp.select_profile(self.live(), "app.dabbler.pro.Other", "0A1B2C3D")

    def test_newest_of_several_matches(self):
        live = fp.parse_profiles(profiles_payload(
            profile_row("OLD", "Old", "BAPP", ["695H6GH8K4"], expires="2027-01-01T00:00:00.000+00:00"),
            profile_row("NEW", "New", "BAPP", ["695H6GH8K4"], expires="2027-10-11T00:00:00.000+00:00")))
        self.assertEqual(fp.select_profile(live, "app.dabbler.pro", "A1B2C3D")["id"], "NEW")

    def test_install_writes_profiles_and_github_env(self):
        import tempfile

        class C:
            def __init__(s, payload):
                s.payload, s.calls = payload, []

            def get(s, path, params=None):
                s.calls.append((path, params))
                return s.payload

        payload = profiles_payload(
            profile_row("WATP5T88TN", "Dabbler App Store Live Activities", "BAPP", ["695H6GH8K4"]),
            profile_row("XSD7V464AH", "Dabbler Live Activity App Store", "BEXT", ["695H6GH8K4"]))
        with tempfile.TemporaryDirectory() as d:
            env = os.path.join(d, "env")
            client = C(payload)
            with redirect_stdout(io.StringIO()):
                rc = fp.main(["install", "--cert-serial", "0A1B2C3D", "--key-file", "x", "--key-id", "k",
                              "--issuer-id", "i", "--profiles-dir", d, "--github-env", env], client=client)
            self.assertEqual(rc, 0)
            self.assertEqual(client.calls[0][0], "/v1/profiles")
            self.assertEqual(client.calls[0][1]["filter[profileState]"], "ACTIVE")
            self.assertEqual(client.calls[0][1]["filter[profileType]"], "IOS_APP_STORE")
            with open(os.path.join(d, "uuid-WATP5T88TN.mobileprovision"), "rb") as fh:
                self.assertEqual(fh.read(), b"profile")
            self.assertTrue(os.path.exists(os.path.join(d, "uuid-XSD7V464AH.mobileprovision")))
            with open(env, encoding="utf-8") as fh:
                lines = fh.read().splitlines()
            self.assertIn("IOS_APP_PROFILE_NAME=Dabbler App Store Live Activities", lines)
            self.assertIn("IOS_EXT_PROFILE_NAME=Dabbler Live Activity App Store", lines)
            self.assertIn("IOS_EXT_PROFILE_UUID=uuid-XSD7V464AH", lines)

    def test_install_fails_when_cert_in_no_profile(self):
        class C:
            def get(s, path, params=None):
                return profiles_payload(profile_row("A", "A", "BAPP", ["L74ZN94NPH"]),
                                        profile_row("B", "B", "BEXT", ["L74ZN94NPH"]))
        out = io.StringIO()
        with redirect_stdout(out):
            rc = fp.main(["install", "--cert-serial", "0A1B2C3D", "--key-file", "x", "--key-id", "k",
                          "--issuer-id", "i", "--profiles-dir", "/nonexistent", "--github-env", ""], client=C())
        self.assertEqual(rc, 1)
        self.assertIn("::error::", out.getvalue())

    def test_export_options_rewrites_profiles(self):
        import plistlib
        import tempfile
        tpl = os.path.join(os.path.dirname(__file__), "..", "..", "ios", "ExportOptions-AppStore.plist")
        with tempfile.TemporaryDirectory() as d:
            out = os.path.join(d, "eo.plist")
            with redirect_stdout(io.StringIO()):
                fp.main(["export-options", "--template", tpl, "--out", out, "app.dabbler.pro=P1",
                         "app.dabbler.pro.DabblerLiveActivity=P2"])
            with open(out, "rb") as fh:
                d2 = plistlib.load(fh)
        self.assertEqual(d2["provisioningProfiles"], {"app.dabbler.pro": "P1", "app.dabbler.pro.DabblerLiveActivity": "P2"})
        self.assertEqual(d2["method"], "app-store-connect")


# ---- screenshots ------------------------------------------------------------------------

import struct  # noqa: E402
import tempfile  # noqa: E402
import zlib  # noqa: E402


def png_bytes(w, h, color_type=2, trns=False):
    def chunk(t, b):
        return struct.pack(">I", len(b)) + t + b + struct.pack(">I", zlib.crc32(t + b) & 0xFFFFFFFF)
    ihdr = struct.pack(">IIBBBBB", w, h, 8, color_type, 0, 0, 0)
    out = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr)
    if trns:
        out += chunk(b"tRNS", b"\x00\x00\x00\x00\x00\x00")
    return out + chunk(b"IDAT", zlib.compress(b"")) + chunk(b"IEND", b"")


def write_pngs(d, specs):
    for name, args in specs.items():
        with open(os.path.join(d, name), "wb") as fh:
            fh.write(png_bytes(*args))


class ShotClient:
    def __init__(self, existing=2, has_set=True, state="PREPARE_FOR_SUBMISSION"):
        self.existing, self.has_set, self.state, self.writes, self.uploads = existing, has_set, state, [], []

    def get(self, path, params=None):
        if path == "/v1/apps":
            return {"data": [{"id": "APP1"}]}
        if path.endswith("/appStoreVersions"):
            return {"data": [{"id": "V1", "attributes": {"versionString": "1.8.0", "appStoreState": self.state}}]}
        if path.endswith("/appStoreVersionLocalizations"):
            return {"data": [{"id": "L-" + l, "attributes": {"locale": l}} for l in ("en-GB", "ar-SA")]}
        if path.endswith("/appScreenshotSets"):
            return {"data": [{"id": "S-" + path.split("/")[3], "attributes": {
                "screenshotDisplayType": "APP_IPAD_PRO_3GEN_129"}}] if self.has_set else []}
        if path.endswith("/appScreenshots"):
            return {"data": [{"id": "OLD%d" % i} for i in range(self.existing)]}
        if path.startswith("/v1/appScreenshots/"):
            return {"data": {"attributes": {"assetDeliveryState": {"state": "COMPLETE"}}}}
        raise AssertionError("unexpected GET " + path)

    def request(self, method, path, params=None, body=None):
        self.writes.append((method, path))
        if method == "POST" and path == "/v1/appScreenshots":
            n = sum(1 for m, p in self.writes if m == "POST" and p == path)
            return {"data": {"id": "NEW%d" % n, "attributes": {"uploadOperations": [
                {"method": "PUT", "url": "https://upload.example/x", "offset": 0, "length": 10, "requestHeaders": []}]}}}
        if method == "POST":
            return {"data": {"id": "SNEW"}}
        return {}

    def upload(self, op, chunk):
        self.uploads.append(len(chunk))


class ScreenshotTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.d = self.tmp.name

    def tearDown(self):
        self.tmp.cleanup()

    def run_cmd(self, client, sets, confirm=False):
        argv = ["screenshots", "--bundle-id", "b", "--key-file", "k", "--key-id", "i", "--issuer-id", "s",
                "--version-name", "1.8.0", "--sets", sets] + (["--confirm"] if confirm else [])
        buf = io.StringIO()
        with redirect_stdout(buf):
            rc = r.main(argv, client=client)
        return rc, json.loads(buf.getvalue())

    def test_parse_sets(self):
        got = r.parse_screenshot_sets("en-GB:APP_IPAD_PRO_3GEN_129:store/a  ar-SA:APP_IPHONE_67:store/b")
        self.assertEqual(got, [("en-GB", "APP_IPAD_PRO_3GEN_129", "store/a"), ("ar-SA", "APP_IPHONE_67", "store/b")])
        for bad in ("", "en-GB:APP_IPAD_PRO_3GEN_129", "en-GB:APP_WATCH:dir", "::x"):
            with self.assertRaises(SystemExit):
                r.parse_screenshot_sets(bad)

    def test_valid_dir_sorted(self):
        write_pngs(self.d, {"02.png": (2048, 2732), "01.png": (2064, 2752)})
        files, problems = r.check_screenshot_dir(self.d, "APP_IPAD_PRO_3GEN_129")
        self.assertEqual(problems, [])
        self.assertEqual([f["fileName"] for f in files], ["01.png", "02.png"])

    def test_refuses_alpha(self):
        write_pngs(self.d, {"01.png": (2064, 2752, 6), "02.png": (2064, 2752, 2, True)})
        _, problems = r.check_screenshot_dir(self.d, "APP_IPAD_PRO_3GEN_129")
        self.assertEqual(len([p for p in problems if "alpha" in p]), 2)

    def test_refuses_wrong_size(self):
        write_pngs(self.d, {"01.png": (1320, 2868)})
        _, problems = r.check_screenshot_dir(self.d, "APP_IPAD_PRO_3GEN_129")
        self.assertTrue(any("1320x2868" in p for p in problems))
        self.assertEqual(r.check_screenshot_dir(self.d, "APP_IPHONE_67")[1], [])

    def test_refuses_too_many(self):
        write_pngs(self.d, {"%02d.png" % i: (2064, 2752) for i in range(1, 12)})
        _, problems = r.check_screenshot_dir(self.d, "APP_IPAD_PRO_3GEN_129")
        self.assertTrue(any("at most 10" in p for p in problems))

    def test_bad_files_stop_before_any_api_call(self):
        write_pngs(self.d, {"01.png": (100, 100)})
        client = ShotClient()
        client.get = None  # any API call would raise
        rc, out = self.run_cmd(client, "en-GB:APP_IPAD_PRO_3GEN_129:" + self.d, confirm=True)
        self.assertEqual(rc, 1)
        self.assertEqual(out["failed"][0]["step"], "validate files")

    def test_dry_run_plan_writes_nothing(self):
        write_pngs(self.d, {"01.png": (2064, 2752), "02.png": (2064, 2752)})
        client = ShotClient(existing=3)
        rc, out = self.run_cmd(client, "en-GB:APP_IPAD_PRO_3GEN_129:%s ar-SA:APP_IPAD_PRO_3GEN_129:%s" % (self.d, self.d))
        self.assertEqual(rc, 0)
        self.assertTrue(out["dryRun"])
        self.assertEqual(client.writes, [])
        self.assertEqual([s["existingCount"] for s in out["sets"]], [3, 3])
        self.assertEqual([f["fileName"] for f in out["sets"][0]["newFiles"]], ["01.png", "02.png"])

    def test_dry_run_reports_missing_set(self):
        write_pngs(self.d, {"01.png": (2064, 2752)})
        rc, out = self.run_cmd(ShotClient(has_set=False), "en-GB:APP_IPAD_PRO_3GEN_129:" + self.d)
        self.assertEqual(rc, 0)
        self.assertTrue(out["sets"][0]["createSet"])
        self.assertEqual(out["sets"][0]["existingCount"], 0)

    def test_confirm_replaces_and_orders(self):
        write_pngs(self.d, {"01.png": (2064, 2752), "02.png": (2064, 2752)})
        client = ShotClient(existing=2)
        rc, out = self.run_cmd(client, "en-GB:APP_IPAD_PRO_3GEN_129:" + self.d, confirm=True)
        self.assertEqual(rc, 0, out)
        w = client.writes
        self.assertEqual(w[:2], [("DELETE", "/v1/appScreenshots/OLD0"), ("DELETE", "/v1/appScreenshots/OLD1")])
        self.assertIn(("PATCH", "/v1/appScreenshots/NEW1"), w)
        self.assertEqual(w[-1], ("PATCH", "/v1/appScreenshotSets/S-L-en-GB/relationships/appScreenshots"))
        self.assertEqual([u["state"] for u in out["sets"][0]["uploaded"]], ["COMPLETE", "COMPLETE"])

    def test_refuses_non_editable_version(self):
        write_pngs(self.d, {"01.png": (2064, 2752)})
        rc, out = self.run_cmd(ShotClient(state="READY_FOR_SALE"), "en-GB:APP_IPAD_PRO_3GEN_129:" + self.d, confirm=True)
        self.assertEqual(rc, 1)

    def test_wait_delivery_bounded(self):
        class C:
            def get(self, path, params=None):
                return {"data": {"attributes": {"assetDeliveryState": {"state": "UPLOAD_COMPLETE"}}}}
        t = [0]
        states = r.wait_delivery(C(), ["A"], timeout=30, interval=10,
                                 sleep=lambda s: t.__setitem__(0, t[0] + s), now=lambda: t[0])
        self.assertEqual(states, {"A": "UPLOAD_COMPLETE"})
        self.assertEqual(t[0], 30)


if __name__ == "__main__":
    unittest.main()
