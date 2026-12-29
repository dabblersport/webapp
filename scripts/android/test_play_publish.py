#!/usr/bin/env python3
"""Offline tests for the pure logic in play_publish.py (KAN-493). No network, no credentials.

    python3 scripts/android/test_play_publish.py
"""
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import play_publish as pp  # noqa: E402


def track(name, *releases):
    return {"track": name, "releases": list(releases)}


def rel(status, *codes, **extra):
    return dict({"status": status, "versionCodes": [str(c) for c in codes]}, **extra)


class VersionCodeCheck(unittest.TestCase):
    def test_a_new_higher_code_is_accepted(self):
        self.assertTrue(pp.check_version_code(175, [173, 174])[0])
        self.assertTrue(pp.check_version_code(1, [])[0])

    def test_a_duplicate_is_refused(self):
        ok, why = pp.check_version_code(174, [173, 174])
        self.assertFalse(ok)
        self.assertIn("already uploaded", why)

    def test_a_lower_code_is_refused(self):
        ok, why = pp.check_version_code(170, [173, 174])
        self.assertFalse(ok)
        self.assertIn("lower than the highest", why)


class Stages(unittest.TestCase):
    def test_not_uploaded(self):
        r = pp.stage_report(175, [174], [track("internal", rel("completed", 174))])
        self.assertEqual(r["state"], "not-uploaded")
        self.assertFalse(r["uploaded"])
        self.assertEqual(r["available"], "unconfirmed")

    def test_uploaded_but_not_released(self):
        r = pp.stage_report(175, [174, 175], [track("internal", rel("completed", 174))])
        self.assertEqual(r["state"], "uploaded-not-released")
        self.assertTrue(r["uploaded"] and r["processed"])
        self.assertEqual(r["onTrack"], [])

    def test_internal_completed_is_available_without_review(self):
        r = pp.stage_report(175, [175], [track("internal", rel("completed", 175))])
        self.assertEqual(r["state"], "available")
        self.assertEqual(r["available"], "confirmed")
        self.assertEqual(r["review"], "not-exposed-by-api")

    def test_production_completed_is_not_available_until_the_store_page_shows_it(self):
        tr = [track("production", rel("completed", 175))]
        self.assertEqual(pp.stage_report(175, [175], tr, None)["available"], "unconfirmed")
        self.assertEqual(pp.stage_report(175, [175], tr, False)["state"],
                         "submitted-awaiting-availability")
        self.assertEqual(pp.stage_report(175, [175], tr, True)["state"], "available")

    def test_draft_and_halted_are_reported_as_such(self):
        self.assertEqual(
            pp.stage_report(175, [175], [track("production", rel("draft", 175))])["state"],
            "draft-on-track")
        self.assertEqual(
            pp.stage_report(175, [175], [track("production", rel("halted", 175))])["state"],
            "halted")

    def test_other_versions_on_the_track_are_ignored(self):
        r = pp.stage_report(175, [174, 175],
                            [track("production", rel("completed", 174), rel("draft", 175))])
        self.assertEqual([x["status"] for x in r["onTrack"]], ["draft"])


class Cli(unittest.TestCase):
    def test_upload_requires_a_known_track(self):
        with self.assertRaises(SystemExit):
            pp.main(["upload", "--package", "p", "--version-code", "1", "--credentials", "x",
                     "--aab", "a.aab", "--track", "alpha"])

    def test_the_script_never_prints_the_credentials_path_contents(self):
        src = open(pp.__file__, encoding="utf-8").read()
        self.assertNotIn("private_key", src)


class SigningFingerprints(unittest.TestCase):
    """KAN-571: public certificate fingerprints only."""

    def test_colon_fingerprint_formats_hex(self):
        self.assertEqual(pp.colon_fingerprint("0ee1b2e9"), "0E:E1:B2:E9")
        self.assertEqual(pp.colon_fingerprint("0E:E1:b2:e9"), "0E:E1:B2:E9")
        self.assertIsNone(pp.colon_fingerprint(""))
        self.assertIsNone(pp.colon_fingerprint(None))
        self.assertIsNone(pp.colon_fingerprint("abc"))  # odd length is not a fingerprint

    def test_keytool_output_is_parsed(self):
        text = "Signer #1:\n\nCertificate:\nOwner: CN=x\nCertificate fingerprints:\n\t SHA1: 0E:E1:B2:E9\n\t SHA256: AA:BB:CC:DD\n"
        self.assertEqual(pp.parse_keytool_fingerprints(text), {"sha1": "0E:E1:B2:E9", "sha256": "AA:BB:CC:DD"})
        self.assertEqual(pp.parse_keytool_fingerprints("no certificate"), {})

    def test_a_failing_api_is_reported_not_raised(self):
        class Boom:
            def generatedapks(self):
                raise RuntimeError("secret detail must not appear")
        r = pp.signing_report(Boom(), "com.example", "1")
        self.assertFalse(r["checked"])
        self.assertEqual(r["reason"], "list-failed:RuntimeError")
        self.assertNotIn("secret", str(r))



    def test_apk_signing_block_cert_hashes(self):
        import hashlib, struct, tempfile
        der = b"FAKE-CERT-DER-BYTES"
        def item(b):
            return struct.pack("<I", len(b)) + b
        signed_data = item(item(b"digest")) + item(item(der)) + item(b"")
        signer = item(signed_data) + item(b"sigs") + item(b"pubkey")
        v2 = item(item(signer))
        pair = struct.pack("<I", pp._V2_ID) + v2
        pairs = struct.pack("<Q", len(pair)) + pair
        size = len(pairs) + 24
        block = struct.pack("<Q", size) + pairs + struct.pack("<Q", size) + pp._SIG_BLOCK_MAGIC
        local = b"PK\x03\x04" + b"x" * 20
        cd = b"PK\x01\x02" + b"y" * 42
        eocd = b"PK\x05\x06" + b"\0" * 8 + struct.pack("<II", len(cd), len(local) + len(block)) + b"\0\0"
        with tempfile.NamedTemporaryFile(suffix=".apk", delete=False) as fh:
            fh.write(local + block + cd + eocd)
        got = pp.apk_signing_cert_hashes(fh.name)
        os.unlink(fh.name)
        self.assertEqual(got["sha1"], pp.colon_fingerprint(hashlib.sha1(der).hexdigest()))
        self.assertEqual(got["sha256"], pp.colon_fingerprint(hashlib.sha256(der).hexdigest()))

    def test_an_apk_without_a_signing_block_raises(self):
        import tempfile
        with tempfile.NamedTemporaryFile(suffix=".apk", delete=False) as fh:
            fh.write(b"PK\x05\x06" + b"\0" * 18)
        with self.assertRaises(ValueError):
            pp.apk_signing_cert_hashes(fh.name)
        os.unlink(fh.name)


def _png(path, w, h):
    import struct as st
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as fh:
        fh.write(pp.PNG_MAGIC + st.pack(">I", 13) + b"IHDR" + st.pack(">II", w, h) + b"\x08\x06\0\0\0")


class ReleaseNotes(unittest.TestCase):
    def notes(self, files, code=200):
        with tempfile.TemporaryDirectory() as d:
            for rel, text in files.items():
                path = os.path.join(d, rel)
                os.makedirs(os.path.dirname(path), exist_ok=True)
                with open(path, "w", encoding="utf-8") as fh:
                    fh.write(text)
            return pp.release_notes(d, code)

    def test_each_language_note_for_this_version_is_read(self):
        self.assertEqual(
            self.notes({"ar/changelogs/200.txt": "جديد\n", "en-US/changelogs/200.txt": "New",
                        "en-US/changelogs/199.txt": "Old"}),
            [{"language": "ar", "text": "جديد"}, {"language": "en-US", "text": "New"}])

    def test_empty_or_too_long_is_refused(self):
        for text in ("  ", "x" * 501):
            with self.assertRaises(ValueError):
                self.notes({"ar/changelogs/200.txt": text})

    def test_production_without_notes_is_refused_before_any_api_call(self):
        with tempfile.TemporaryDirectory() as d:
            self.assertEqual(pp.main(["upload", "--package", "p", "--version-code", "1", "--credentials", "x",
                                      "--aab", "a", "--track", "production", "--notes-dir", d]), 1)


class ListingImages(unittest.TestCase):
    def setUp(self):
        import tempfile
        self.root = tempfile.mkdtemp()

    def tearDown(self):
        import shutil
        shutil.rmtree(self.root)

    def shots(self, lang, n, size=(1080, 1920)):
        for i in range(1, n + 1):
            _png(os.path.join(self.root, lang, "images", "phoneScreenshots", "%02d.png" % i), *size)

    def feature(self, lang, size=(1024, 500)):
        _png(os.path.join(self.root, lang, "images", "featureGraphic.png"), *size)

    def test_valid_two_languages(self):
        for lang in ("en-US", "ar"):
            self.shots(lang, 3)
            self.feature(lang)
        plan, errors = pp.listing_plan(self.root)
        self.assertEqual(errors, [])
        self.assertEqual(sorted(plan), ["ar", "en-US"])
        self.assertEqual([os.path.basename(p) for p in plan["ar"]["phoneScreenshots"]],
                         ["01.png", "02.png", "03.png"])

    def test_wrong_screenshot_size_is_refused(self):
        self.shots("en-US", 2, size=(1080, 2400))
        self.assertTrue(any("need 1080x1920" in e for e in pp.listing_plan(self.root)[1]))

    def test_wrong_feature_size_is_refused(self):
        self.shots("en-US", 2)
        self.feature("en-US", size=(1024, 512))
        self.assertTrue(any("need 1024x500" in e for e in pp.listing_plan(self.root)[1]))

    def test_too_few_and_too_many_screenshots(self):
        self.shots("en-US", 1)
        self.shots("ar", 9)
        errors = pp.listing_plan(self.root)[1]
        self.assertTrue(any(e.startswith("en-US: 1 phone") for e in errors))
        self.assertTrue(any(e.startswith("ar: 9 phone") for e in errors))

    def test_non_png_is_refused(self):
        path = os.path.join(self.root, "en-US", "images", "phoneScreenshots", "01.png")
        os.makedirs(os.path.dirname(path))
        with open(path, "wb") as fh:
            fh.write(b"\xff\xd8\xff" + b"\0" * 30)
        self.shots("en-US", 0)
        _png(path.replace("01", "02"), 1080, 1920)
        self.assertTrue(any("not a PNG" in e for e in pp.listing_plan(self.root)[1]))

    def test_missing_images_and_missing_dir(self):
        self.assertIn("no listing images found", pp.listing_plan(self.root)[1][0])
        self.assertIn("is not a directory", pp.listing_plan(os.path.join(self.root, "nope"))[1][0])

    def test_dry_run_opens_no_edit(self):
        self.shots("en-US", 2)
        self.feature("en-US")
        pp.service = lambda *_: self.fail("dry run must not call the API")
        self.assertEqual(pp.main(["listing-images", "--package", "x", "--dir", self.root, "--dry-run"]), 0)


class _Call:
    def __init__(self, result=None):
        self.result = result or {}

    def execute(self):
        return self.result


class FakeDetailsApi:
    """edits() with insert/details/commit/delete, recording every write."""

    def __init__(self, email):
        self.email, self.writes = email, []

    def edits(self):
        return self

    def details(self):
        return self

    def insert(self, **_):
        return _Call({"id": "e1"})

    def get(self, **_):
        return _Call({"contactEmail": self.email, "contactWebsite": "w"})

    def patch(self, **kw):
        self.writes.append(("patch", kw["body"]))
        return _Call()

    def commit(self, **_):
        self.writes.append(("commit", None))
        return _Call()

    def delete(self, **_):
        self.writes.append(("delete", None))
        return _Call()


class CountryReport(unittest.TestCase):
    def test_lists_the_countries_and_leaves_no_edit_open(self):
        api = FakeDetailsApi("x")
        api.countryavailability = lambda: api
        api.get = lambda **_: _Call({"countries": [{"countryCode": "US"}, {"countryCode": "AE"}], "restOfWorld": False})
        self.assertEqual(pp.country_report(api, "x"),
                         {"track": "production", "count": 2, "restOfWorld": False, "countries": "AE US"})
        self.assertEqual(api.writes, [("delete", None)])


class ContactEmail(unittest.TestCase):
    ARGS = ["contact-email", "--package", "x", "--credentials", "c", "--file"]

    def run_with(self, live, text="contact@dabbler.pro\n"):
        api, real = FakeDetailsApi(live), pp.service
        self.addCleanup(setattr, pp, "service", real)
        pp.service = lambda *_: api
        with tempfile.TemporaryDirectory() as d:
            path = os.path.join(d, "email.txt")
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(text)
            self.assertEqual(pp.main(self.ARGS + [path]), 0)
        return api.writes

    def test_only_the_email_is_patched_then_committed(self):
        self.assertEqual(self.run_with("old@x.com"),
                         [("patch", {"contactEmail": "contact@dabbler.pro"}), ("commit", None)])

    def test_the_same_email_changes_nothing(self):
        self.assertEqual(self.run_with("contact@dabbler.pro"), [("delete", None)])

    def test_a_file_without_one_address_is_refused(self):
        with self.assertRaises(ValueError):
            self.run_with("old@x.com", "a@b.co c@d.co")


if __name__ == "__main__":
    unittest.main()
