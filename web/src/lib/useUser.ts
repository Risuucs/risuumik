"use client";
import type { User } from "@supabase/supabase-js";
import { useEffect, useState } from "react";
import { supabase } from "./supabase/client";

/** undefined = sedang dicek, null = tamu. */
export function useUser() {
  const [user, setUser] = useState<User | null | undefined>(undefined);
  useEffect(() => {
    const sb = supabase();
    if (!sb) return setUser(null);
    const { data } = sb.auth.onAuthStateChange((_event, session) =>
      // Objek lama dipertahankan agar penyegaran token tidak memicu muat ulang data.
      setUser((old) => (old && old.id === session?.user.id ? old : (session?.user ?? null))),
    );
    return () => data.subscription.unsubscribe();
  }, []);
  return user;
}
