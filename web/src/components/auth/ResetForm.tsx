"use client";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { PasswordField } from "./PasswordField";
import { loginHref } from "@/lib/auth";
import {
  cleanOtp, isEmail, isOtp, MIN_PASSWORD, passwordError, RESEND_SECONDS, sendError, updateError, verifyError,
} from "@/lib/reset";
import { recoveryClient } from "@/lib/supabase/recovery";

type Step = "email" | "otp" | "password";

const titles: Record<Step, string> = { email: "Lupa kata sandi", otp: "Masukkan kode", password: "Kata sandi baru" };
const NEUTRAL = "Jika email tersebut terdaftar, kode OTP telah dikirim ke kotak masuk atau folder Spam.";
const field = "mt-1 w-full rounded-lg border border-line bg-lift p-3 text-ink";

export function ResetForm({ next }: { next: string }) {
  const router = useRouter();
  // Satu instance selama halaman terbuka: di sinilah sesi pemulihan disimpan.
  const [sb] = useState(recoveryClient);
  const [step, setStep] = useState<Step>("email");
  const [email, setEmail] = useState("");
  const [code, setCode] = useState("");
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [wait, setWait] = useState(0);
  const sent = useRef({ email: "", until: 0 });

  const remaining = () => Math.max(0, Math.ceil((sent.current.until - Date.now()) / 1000));

  // Dihitung dari waktu tujuan, jadi tetap benar setelah tab ditinggal.
  useEffect(() => {
    if (!wait) return;
    const timer = setTimeout(() => setWait(remaining()), 1000);
    return () => clearTimeout(timer);
  }, [wait]);

  function go(to: Step, note = "") {
    setStep(to);
    setMessage(note);
    setCode("");
  }

  async function send(address: string) {
    if (!sb) return setMessage("Akun belum tersedia di server ini.");
    setBusy(true);
    setMessage("");
    const { error } = await sb.auth.resetPasswordForEmail(address);
    setBusy(false);
    const failed = sendError(error);
    if (failed) return setMessage(failed);
    sent.current = { email: address, until: Date.now() + RESEND_SECONDS * 1000 };
    setWait(RESEND_SECONDS);
    go("otp", NEUTRAL);
  }

  function submitEmail(e: React.FormEvent) {
    e.preventDefault();
    const address = email.trim();
    if (!isEmail(address)) return setMessage("Format email tidak valid.");
    setEmail(address);
    // Email yang sama dalam jeda: jangan kirim lagi, kode sebelumnya masih berlaku.
    if (address === sent.current.email && remaining()) return go("otp", NEUTRAL);
    send(address);
  }

  async function submitCode(e: React.FormEvent) {
    e.preventDefault();
    if (!isOtp(code)) return setMessage("Masukkan kode angka dari email (6 sampai 10 digit).");
    setBusy(true);
    setMessage("");
    const { error } = await sb!.auth.verifyOtp({ email, token: code, type: "recovery" });
    setBusy(false);
    if (error) return setMessage(verifyError(error));
    go("password");
  }

  async function submitPassword(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const data = new FormData(e.currentTarget);
    const password = String(data.get("password"));
    const invalid = passwordError(password, String(data.get("repeat")));
    if (invalid) return setMessage(invalid);
    setBusy(true);
    setMessage("");
    const { error } = await sb!.auth.updateUser({ password });
    if (error) {
      setBusy(false);
      const { message: text, expired } = updateError(error);
      return expired ? go("email", text) : setMessage(text);
    }
    // Cabut semua sesi: perangkat lain yang mungkin dipakai orang lain ikut keluar.
    await sb!.auth.signOut({ scope: "global" });
    router.replace(`${loginHref(next)}&reset=berhasil`);
  }

  return (
    <section className="panel mx-auto mt-4 max-w-sm">
      <p className="text-xs font-bold text-cyan">Langkah {step === "email" ? 1 : step === "otp" ? 2 : 3} dari 3</p>
      <h1 className="mb-4 font-head text-2xl font-extrabold">{titles[step]}</h1>

      <div key={step} className="enter">
        {step === "email" && (
          <form onSubmit={submitEmail} noValidate className="space-y-3">
            <label className="block text-sm text-mute">
              Email terdaftar
              <input type="email" value={email} onChange={(e) => setEmail(e.target.value)} autoComplete="email" autoFocus className={field} />
            </label>
            <button className="btn w-full" disabled={busy}>{busy ? "Mengirim..." : "Kirim kode"}</button>
          </form>
        )}

        {step === "otp" && (
          <form onSubmit={submitCode} noValidate className="space-y-3">
            <p className="flex flex-wrap items-center justify-between gap-x-3 text-sm">
              <b className="min-w-0 break-all">{email}</b>
              <button type="button" onClick={() => go("email")} className="py-1 font-bold text-cyan">Ganti email</button>
            </p>
            <label className="block text-sm text-mute">
              Kode OTP
              <input value={code} onChange={(e) => setCode(cleanOtp(e.target.value))} inputMode="numeric"
                autoComplete="one-time-code" autoFocus className={`${field} text-center text-xl font-bold tracking-[0.3em]`} />
            </label>
            <button className="btn w-full" disabled={busy}>{busy ? "Memeriksa..." : "Verifikasi"}</button>
            <button type="button" disabled={busy || wait > 0} onClick={() => send(email)}
              className="w-full rounded-lg border border-line px-4 py-3 text-sm font-bold disabled:text-dim">
              {wait > 0 ? `Kirim ulang kode (${wait} dtk)` : "Kirim ulang kode"}
            </button>
          </form>
        )}

        {step === "password" && (
          <form onSubmit={submitPassword} noValidate className="space-y-3">
            {/* Agar pengelola sandi menyimpan sandi baru pada akun yang benar. */}
            <input type="email" name="username" value={email} autoComplete="username" readOnly hidden />
            <PasswordField label="Kata sandi baru" name="password" minLength={MIN_PASSWORD} autoComplete="new-password" autoFocus />
            <PasswordField label="Ulangi kata sandi baru" name="repeat" minLength={MIN_PASSWORD} autoComplete="new-password" />
            <button className="btn w-full" disabled={busy}>{busy ? "Menyimpan..." : "Simpan kata sandi"}</button>
          </form>
        )}
      </div>

      <p role="status" className="mt-3 text-sm text-mute">{message}</p>
      <Link href={loginHref(next)} className="mt-2 inline-block py-1 text-sm font-bold text-cyan">Kembali ke Masuk</Link>
    </section>
  );
}
