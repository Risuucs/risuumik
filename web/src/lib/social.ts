/** Aturan murni ikuti/teman dan alamat profil. */

export interface Member {
  id: string;
  username: string;
  handle: string;
  tag_code: string;
  avatar_url: string | null;
  level: number;
  is_developer: boolean;
  i_follow: boolean;
  follows_me: boolean;
}

export function followState(iFollow: boolean, followsMe: boolean) {
  if (iFollow) return { label: followsMe ? "Teman" : "Mengikuti", primary: false };
  return { label: followsMe ? "Ikuti Balik" : "Ikuti", primary: true };
}

/** `/u/[nomor]`: bilangan bulat positif tanpa nol di depan. */
export const tagNumber = (text: string) => (/^[1-9]\d{0,8}$/.test(text) ? Number(text) : null);

export function profileHref(tag: string | null | undefined) {
  const n = tagNumber(tag?.startsWith("#") ? tag.slice(1) : "");
  return n === null ? null : `/u/${n}`;
}
