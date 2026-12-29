"use client";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { supabase } from "@/lib/supabase/client";

const messages: Record<string, string> = {
  invalid_credentials: "Email atau kata sandi salah.",
  email_not_confirmed: "Email belum dikonfirmasi. Cek kotak masukmu.",
  user_already_exists: "Email sudah terdaftar. Silakan masuk.",
  weak_password: "Kata sandi terlalu lemah.",
  over_email_send_rate_limit: "Terlalu banyak email terkirim. Coba lagi nanti.",
  over_request_rate_limit: "Terlalu sering mencoba. Tunggu sebentar.",
};

type Props = { next: string; register: boolean; failed: boolean; reset: boolean };

export function AuthForm({ next, register, failed, reset }: Props) {
  const router = useRouter();
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState(
    failed ? "Tautan konfirmasi tidak bisa dipakai di browser ini. Coba masuk dengan email dan kata sandi." : "",
  );

  async function submit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const sb = supabase();
    if (!sb) return setMessage("Akun belum tersedia di server ini.");
    const data = new FormData(e.currentTarget);
    const email = String(data.get("email")).trim();
    const password = String(data.get("password"));
    setBusy(true);
    setMessage("");
    const { data: result, error } = register
      ? await sb.auth.signUp({
          email,
          password,
          options: {
            data: { username: String(data.get("username")).trim() },
            emailRedirectTo: `${location.origin}/auth/callback?next=${encodeURIComponent(next)}`,
          },
        })
      : await sb.auth.signInWithPassword({ email, password });
    if (error) setMessage(messages[error.code ?? ""] ?? "Gagal. Periksa koneksi lalu coba lagi.");
    else if (result.session) {
      router.replace(next);
      router.refresh();
      return;
    } else setMessage("Cek email untuk konfirmasi, lalu masuk.");
    setBusy(false);
  }

  const field = "mt-1 w-full rounded-xl border border-line bg-lift p-3 text-ink";
  const other = `/masuk?next=${encodeURIComponent(next)}${register ? "" : "&mode=daftar"}`;
  return (
    <section className="panel mx-auto mt-4 max-w-sm">
      <h1 className="mb-4 font-head text-2xl font-extrabold">{register ? "Daftar" : "Masuk"}</h1>
      {reset && (
        <p role="status" className="pop mb-3 rounded-xl border border-cyan/40 bg-lift p-3 text-sm">
          Kata sandi berhasil diubah. Silakan masuk dengan kata sandi baru.
        </p>
      )}
      <form onSubmit={submit} className="space-y-3">
        {register && (
          <label className="block text-sm text-mute">
            Nama
            <input name="username" required maxLength={30} pattern=".*\S.*" autoComplete="nickname" className={field} />
            <span className="mt-1 block text-xs text-dim">@username dibuat otomatis dan bisa diganti di Profil.</span>
          </label>
        )}
        <label className="block text-sm text-mute">
          Email
          <input name="email" type="email" required autoComplete="email" className={field} />
        </label>
        <label className="block text-sm text-mute">
          Kata sandi
          <input name="password" type="password" required minLength={register ? 6 : undefined}
            autoComplete={register ? "new-password" : "current-password"} className={field} />
        </label>
        {!register && (
          <p className="!mt-0 text-right">
            <Link href={`/lupa-sandi?next=${encodeURIComponent(next)}`} className="inline-block py-2 text-sm font-bold text-cyan">
              Lupa kata sandi?
            </Link>
          </p>
        )}
        <button className="btn w-full" disabled={busy}>{busy ? "Memproses..." : register ? "Daftar" : "Masuk"}</button>
      </form>
      <p role="status" className="mt-3 text-sm text-mute">{message}</p>
      <p className="mt-2 text-sm text-mute">
        {register ? "Sudah punya akun? " : "Belum punya akun? "}
        <Link href={other} replace className="font-bold text-cyan">{register ? "Masuk" : "Daftar"}</Link>
      </p>
      <p className="mt-2 text-xs text-dim">Akun yang sama dengan aplikasi RisuuMik.</p>
    </section>
  );
}
