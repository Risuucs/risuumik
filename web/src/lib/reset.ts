/** Aturan formulir lupa kata sandi. */

/** Sama dengan halaman Daftar. */
export const MIN_PASSWORD = 6;
export const RESEND_SECONDS = 60;
/** Panjang OTP diatur di dashboard Supabase (6 sampai 10 digit). */
export const OTP_MIN = 6;
export const OTP_MAX = 10;

/** Buang spasi, strip, dan karakter lain hasil tempel dari email. */
export const cleanOtp = (raw: string) => raw.replace(/\D/g, "").slice(0, OTP_MAX);
export const isOtp = (code: string) => new RegExp(`^\\d{${OTP_MIN},${OTP_MAX}}$`).test(code);
export const isEmail = (email: string) => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);

export function passwordError(password: string, repeat: string): string | null {
  if (password.length < MIN_PASSWORD) return `Kata sandi minimal ${MIN_PASSWORD} karakter.`;
  if (password !== repeat) return "Kedua kata sandi tidak sama.";
  return null;
}

type AuthError = { code?: string; status?: number; name?: string } | null;

const offline = (e: AuthError) => !!e && (e.name === "AuthRetryableFetchError" || e.status === 0);
const OFFLINE = "Gagal terhubung. Periksa koneksi lalu coba lagi.";
const TOO_MANY = "Terlalu sering mencoba. Tunggu beberapa menit.";

/**
 * Hasil permintaan kode. Hanya kegagalan yang berlaku untuk email apa pun yang
 * ditampilkan. Galat lain (jeda per akun, gagal kirim) hanya terjadi pada email
 * terdaftar, jadi diperlakukan seperti berhasil agar akun tidak bisa ditebak.
 */
export function sendError(e: AuthError): string | null {
  if (offline(e)) return OFFLINE;
  return e?.code === "over_request_rate_limit" ? TOO_MANY : null;
}

export function verifyError(e: AuthError): string {
  if (offline(e)) return OFFLINE;
  if (e?.status === 429) return TOO_MANY;
  return "Kode salah atau sudah kedaluwarsa. Periksa lagi atau kirim ulang kode.";
}

/** `expired`: sesi pemulihan hilang, ulangi dari langkah email. */
export function updateError(e: AuthError): { message: string; expired?: boolean } {
  if (offline(e)) return { message: OFFLINE };
  if (e?.code === "same_password") return { message: "Kata sandi baru harus berbeda dari yang lama." };
  if (e?.code === "weak_password") return { message: "Kata sandi terlalu lemah. Pakai yang lebih panjang atau beragam." };
  if (e?.status === 429) return { message: TOO_MANY };
  if (e?.status === 401 || e?.status === 403 || e?.name === "AuthSessionMissingError")
    return { message: "Sesi verifikasi berakhir. Minta kode baru.", expired: true };
  return { message: "Kata sandi gagal disimpan. Coba lagi." };
}
