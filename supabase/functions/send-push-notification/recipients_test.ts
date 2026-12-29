// Run: `deno test supabase/functions/send-push-notification/recipients_test.ts`, or with Node
// (a copy of recipients.ts + this file in a folder whose package.json has
// {"type":"module"}): `node --test recipients_test.ts`.
import assert from "node:assert/strict";
import { test } from "node:test";
import { chooseRecipients, NEW_SIGN_IN_KIND } from "./recipients.ts";

const SIGNED_IN = "2026-12-27T10:00:00+00:00";
const NOW = Date.parse("2026-12-27T10:00:03Z");
const BEFORE = "2026-12-01T10:00:00+00:00";
const AFTER = "2026-12-27T10:00:01+00:00";

const token = (
  id: string,
  installation_id: string | null,
  created_at = BEFORE,
  device_platform = "android",
) => ({ id, installation_id, created_at, device_platform });
const signIn = (
  installation_id: string | null,
  platform: string | null = "android",
  signed_in_at = SIGNED_IN,
) => ({ installation_id, platform, signed_in_at });
const ids = (
  rows: ReturnType<typeof token>[],
  s: ReturnType<typeof signIn> | null,
  kind: string | undefined = NEW_SIGN_IN_KIND,
) => chooseRecipients(rows, kind, s, NOW).map((r) => r.id);

test("the signing-in installation is skipped, even with an old token", () => {
  assert.deepEqual(ids([token("own", "a"), token("other", "b")], signIn("a")), ["other"]);
});

test("another installation is kept, even when registered after the sign-in", () => {
  assert.deepEqual(ids([token("other", "b", AFTER)], signIn("a")), ["other"]);
});

test("no device left gives an empty list", () => {
  assert.deepEqual(ids([token("own", "a")], signIn("a")), []);
});

test("sign-in without an installation id: tokens registered since are skipped", () => {
  const rows = [token("old", "b"), token("new", "a", AFTER), token("same-instant", "c", SIGNED_IN)];
  assert.deepEqual(ids(rows, signIn(null, null)), ["old"]);
});

test("token without an installation id: same fallback, legacy ids count as missing", () => {
  const rows = [
    token("old-legacy", "legacy:android"),
    token("new-legacy", "legacy:android", AFTER),
    token("new-null", null, AFTER),
    token("new-legacy-ios", "legacy:iOS", AFTER, "iOS"),
  ];
  assert.deepEqual(ids(rows, signIn("a")), ["old-legacy", "new-legacy-ios"]);
});

test("the fallback is off for a sign-in that is not fresh", () => {
  const rows = [token("own", "a"), token("legacy", "legacy:android", AFTER)];
  assert.deepEqual(ids(rows, signIn("a", "android", "2026-10-01T10:00:00Z")), ["legacy"]);
});

test("an unreadable time keeps the device", () => {
  assert.deepEqual(ids([token("x", null, "?")], signIn("a")), ["x"]);
  assert.deepEqual(ids([token("x", null, AFTER)], signIn("a", null, "?")), ["x"]);
});

test("a failed lookup sends to every device", () => {
  assert.deepEqual(ids([token("own", "a", AFTER), token("other", "b")], null), ["own", "other"]);
});

test("other notification kinds are unchanged", () => {
  const rows = [token("own", "a", AFTER), token("other", "b")];
  for (const kind of ["game.invite", "security.password_changed", ""]) {
    assert.equal(chooseRecipients(rows, kind, signIn("a"), NOW), rows, kind);
  }
  assert.equal(chooseRecipients(rows, undefined, signIn("a"), NOW), rows);
});
