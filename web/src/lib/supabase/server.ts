import "server-only";
import { createServerClient } from "@supabase/ssr";
import { cookies } from "next/headers";

/** Klien server memakai sesi pengunjung, jadi RLS tetap berlaku. */
export async function session() {
  const store = await cookies();
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY;
  if (!url || !key) return { sb: null, user: null };
  const sb = createServerClient(url, key, {
    cookies: {
      getAll: () => store.getAll(),
      setAll: (list) => {
        try {
          for (const c of list) store.set(c.name, c.value, c.options);
        } catch {
          // Server Component tidak boleh menulis cookie; proxy.ts yang menyegarkan sesi.
        }
      },
    },
  });
  const { data } = await sb.auth.getUser();
  return { sb, user: data.user };
}
