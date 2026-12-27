"use client";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { supabase } from "@/lib/supabase/client";

export function SignOut() {
  const router = useRouter();
  const [busy, setBusy] = useState(false);
  async function out() {
    setBusy(true);
    // "local": hanya perangkat ini; sesi di aplikasi Android tetap masuk.
    await supabase()?.auth.signOut({ scope: "local" });
    router.refresh();
    setBusy(false);
  }
  return (
    <button type="button" onClick={out} disabled={busy} className="w-full rounded-lg border border-line bg-card px-4 py-3 font-bold">
      Keluar
    </button>
  );
}
