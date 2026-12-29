/** Aturan Nama (`username`) dan @username (`handle`). Sama dengan `0016_profil_id_urut.sql`. */

export const NAME_MAX = 30;
export const HANDLE_MAX = 24;
export const HANDLE_PATTERN = "[a-z0-9._]{3,24}";

export function identityError(name: string, handle: string): string | null {
  const length = name.trim().length;
  if (length < 1 || length > NAME_MAX) return `Nama harus 1 sampai ${NAME_MAX} karakter.`;
  if (!new RegExp(`^${HANDLE_PATTERN}$`).test(handle)) {
    return "Username harus 3 sampai 24 karakter: huruf kecil, angka, titik, atau garis bawah.";
  }
  return null;
}

export const handleTag = (handle: string, tag: string) => `@${handle} ${tag}`;
