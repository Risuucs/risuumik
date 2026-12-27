-- 0013: perbaiki HTTP 403 saat pengguna mengubah profil sendiri.
-- Jalankan seluruh file di SQL Editor setelah 0012.
--
-- private.set_level() berjalan sebagai pengguna pemicu (bukan security definer),
-- sedangkan `authenticated` tidak boleh mengakses private.level_for_exp().
-- Level kini dihitung langsung di trigger. Rumusnya harus tetap sama dengan
-- private.level_for_exp() dan `levelFor` di web/src/lib/level.ts.
begin;

create or replace function private.set_level() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.level := least(1000, greatest(coalesce(new.exp, 0), 0) / 100 + 1);
  return new;
end $$;
revoke execute on function private.set_level() from public, anon, authenticated;

commit;
