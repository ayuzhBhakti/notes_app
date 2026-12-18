// The account a phone-login sign-in reaches: the existing one for the number, or a new one. Shared
// by "verify" (a right code) and "number" (the number alone, phone_login_number.ts), so either
// path reaches the same account: the account IS the number (auth.users.phone, '91' + 10 digits).
// The store is injected (phone-login/index.ts wires it to the database and Supabase's admin API).

export interface Account {
  user_id: string;
  blocked: boolean;
  /** False for an account Supabase made when a code was asked for but never typed. */
  confirmed?: boolean;
}

export interface AccountStore {
  /** The account for [phone] (public.phone_login_account), or null. */
  lookup(phone: string): Promise<Account | null>;
  /** Creates the account without signing in. An error code when it could not. */
  create(phone: string): Promise<{ userId: string } | { error: string }>;
  /** Confirms the phone and replaces any password on an account never signed into. */
  secure(userId: string): Promise<void>;
}

export type AccountResult = { userId: string; isNew: boolean } | "blocked";

/** "blocked" for a banned or deleted account. Throws "create_user <code>" when none can be made. */
export async function findOrCreateAccount(store: AccountStore, phone: string): Promise<AccountResult> {
  const existing = await store.lookup(phone);
  if (existing) {
    if (existing.blocked) return "blocked";
    // Made by Supabase when a code was asked for but never typed: this is its first sign-in.
    const isNew = existing.confirmed === false;
    if (isNew) await store.secure(existing.user_id);
    return { userId: existing.user_id, isNew };
  }
  // Creating a user is not a sign-in: Supabase counts monthly active users by sign-ins and refreshes.
  const created = await store.create(phone);
  if ("userId" in created) return { userId: created.userId, isNew: true };
  // Created at the same moment by another request: read it back.
  const again = await store.lookup(phone);
  if (again) return again.blocked ? "blocked" : { userId: again.user_id, isNew: false };
  throw new Error(`create_user ${created.error}`);
}
