// KAN-1114: which of the user's devices get a push. Kept free of Deno globals so it can be
// unit-tested without the edge runtime (see recipients_test.ts).
//
// Only the "new sign-in" alert is narrowed: it goes to the account's OTHER devices, never to the
// one that is signing in. Every other kind goes to every device. When in doubt the device is kept:
// a security alert must never be lost.

export const NEW_SIGN_IN_KIND = "security.new_signin";

/**
 * The registration-time fallback applies only while the sign-in is this fresh. A session from an
 * older app build is bound to its installation (and announced) weeks after `signed_in_at`; by then
 * "registered since the sign-in" says nothing about which device is signing in.
 */
export const FALLBACK_WINDOW_MS = 10 * 60 * 1000;

/** The part of a security_sign_ins row the choice needs. */
export interface SignInRow {
  installation_id: string | null;
  platform: string | null;
  signed_in_at: string;
}

/** The part of a fcm_tokens row the choice needs. */
export interface RecipientRow {
  installation_id: string | null;
  device_platform: string;
  /** First registration: a refresh or an app start updates updated_at / last_seen_at, not this. */
  created_at: string;
}

/** The installation id, or null when unknown. `legacy:<platform>` is a placeholder for old builds. */
function realInstallation(id: string | null | undefined): string | null {
  return id && !id.startsWith("legacy:") ? id : null;
}

function isSigningInDevice(row: RecipientRow, signIn: SignInRow, nowMs: number): boolean {
  const signInInstallation = realInstallation(signIn.installation_id);
  const rowInstallation = realInstallation(row.installation_id);
  if (signInInstallation && rowInstallation) return signInInstallation === rowInstallation;

  // One side has no id: a token first registered at or after a fresh sign-in, on the same platform
  // when the sign-in's platform is known. An unreadable time compares false, so the row is kept.
  if (signIn.platform && signIn.platform !== row.device_platform) return false;
  const signedInMs = Date.parse(signIn.signed_in_at);
  return nowMs - signedInMs <= FALLBACK_WINDOW_MS && Date.parse(row.created_at) >= signedInMs;
}

/** The rows to send to. `signIn` is null when the lookup failed: then every device is kept. */
export function chooseRecipients<T extends RecipientRow>(
  rows: T[],
  kindKey: string | undefined,
  signIn: SignInRow | null,
  nowMs: number,
): T[] {
  if (kindKey !== NEW_SIGN_IN_KIND || !signIn) return rows;
  return rows.filter((row) => !isSigningInDevice(row, signIn, nowMs));
}
