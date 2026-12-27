"use client";
import { usePathname, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState } from "react";

function Bar() {
  const path = usePathname();
  const query = useSearchParams().toString();
  const [state, setState] = useState<"idle" | "busy" | "done">("idle");

  useEffect(() => {
    const start = () => setState("busy");
    window.addEventListener("risuu:navigate", start);
    return () => window.removeEventListener("risuu:navigate", start);
  }, []);

  // Alamat berubah = halaman baru sudah tampil.
  useEffect(() => setState((s) => (s === "busy" ? "done" : s)), [path, query]);

  useEffect(() => {
    if (state === "idle") return;
    // "busy" juga dibatasi agar bar tidak menggantung bila navigasi batal.
    const timer = setTimeout(() => setState("idle"), state === "done" ? 300 : 15_000);
    return () => clearTimeout(timer);
  }, [state]);

  return state === "idle" ? null : <div aria-hidden className={`nav-bar ${state === "done" ? "nav-bar-done" : ""}`} />;
}

export const NavProgress = () => (
  <Suspense>
    <Bar />
  </Suspense>
);
