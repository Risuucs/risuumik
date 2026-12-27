"use client";
import { useRouter } from "next/navigation";
import { useTransition } from "react";

export function ErrorState({ message }: { message: string }) {
  const router = useRouter();
  const [busy, start] = useTransition();
  return (
    <div role="alert" className="panel text-center">
      <p className="mb-3 text-mute">{message}</p>
      <button type="button" className="btn" disabled={busy} onClick={() => start(() => router.refresh())}>
        {busy ? "Memuat..." : "Coba Lagi"}
      </button>
    </div>
  );
}
