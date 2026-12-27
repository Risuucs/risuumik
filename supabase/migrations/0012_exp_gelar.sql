-- 0012: level 1-1000, gelar Developer, EXP komentar dan ulasan web.
-- Jalankan seluruh file sekali di SQL Editor setelah 0011.
begin;

-- Level: 100 EXP per level, mentok 1000. EXP tetap dicatat walau level mentok.
-- Sama dengan `levelFor` di web/src/lib/level.ts.
create function private.level_for_exp(p_exp int) returns int
language sql immutable set search_path = '' as $$
  select least(1000, greatest(coalesce(p_exp, 0), 0) / 100 + 1);
$$;

-- Kolom level selalu dihitung database, siapa pun yang menulis.
create function private.set_level() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.level := private.level_for_exp(new.exp);
  return new;
end $$;
revoke execute on function private.level_for_exp(int), private.set_level()
  from public, anon, authenticated;

create trigger profiles_level before insert or update on public.profiles
  for each row execute function private.set_level();

-- Gelar Developer. Klien boleh membaca, tidak boleh menulis (grant update
-- hanya untuk username, avatar_url, pet_name; lihat 0001).
alter table public.profiles add column is_developer boolean not null default false;

-- Akun yang ada sebelum 0001 memakai tanggal migrasi; kembalikan tanggal aslinya.
update public.profiles p set created_at = u.created_at
from auth.users u
where u.id = p.id and u.created_at < p.created_at;

-- Hitung ulang level lama (dulu 500 EXP per level). EXP tidak berubah.
update public.profiles set level = private.level_for_exp(exp);
alter table public.profiles add constraint profiles_level_maks check (level <= 1000);

-- Catatan hadiah selain baca bab. Terpisah dari private.exp_events karena
-- tabel itu dipakai menghitung jumlah bab. Tidak ikut terhapus saat komentar
-- atau ulasan dihapus, jadi hadiah tidak bisa dipanen ulang.
create table private.exp_bonus (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  event_type text not null check (event_type in ('komentar', 'rating_web')),
  created_at timestamptz not null default clock_timestamp()
);
create index exp_bonus_user_waktu on private.exp_bonus (user_id, event_type, created_at desc);
-- hadiah rating: sekali seumur hidup per akun
create unique index exp_bonus_rating_sekali on private.exp_bonus (user_id)
  where event_type = 'rating_web';
alter table private.exp_bonus enable row level security;
revoke all on private.exp_bonus from public, anon, authenticated;

-- Baca bab: 20 EXP. Aturan lain sama dengan 0004 (sekali per bab, jeda 60
-- detik, 50 bab per hari WIB, streak). Pet tetap naik tiap 500 EXP.
create or replace function public.award_chapter_exp(p_source_id text, p_comic_slug text, p_chapter_slug text)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  c_exp constant int := 20;
  c_jeda constant interval := '60 seconds';
  c_batas constant int := 50;
  c_pet_per_level constant int := 500;
  v_uid uuid := (select auth.uid());
  v_hari date := (now() at time zone 'Asia/Jakarta')::date;
  v_jumlah int;
  v_terakhir timestamptz;
  v_hari_terakhir date;
  v_p public.profiles;
begin
  if v_uid is null then
    raise exception 'harus login' using errcode = '42501';
  end if;
  if coalesce(length(p_source_id), 0) not between 1 and 100
     or coalesce(length(p_comic_slug), 0) not between 1 and 300
     or coalesce(length(p_chapter_slug), 0) not between 1 and 300 then
    raise exception 'parameter tidak valid' using errcode = '22023';
  end if;

  -- kunci baris profil agar panggilan paralel antre
  select * into v_p from public.profiles where id = v_uid for no key update;
  if not found then
    raise exception 'profil tidak ditemukan';
  end if;

  if exists (select 1 from private.exp_events
             where user_id = v_uid and source_id = p_source_id
               and comic_slug = p_comic_slug and chapter_slug = p_chapter_slug) then
    return jsonb_build_object('awarded', false, 'reason', 'duplicate');
  end if;

  select count(*) into v_jumlah from private.exp_events
  where user_id = v_uid
    and created_at >= (v_hari::timestamp at time zone 'Asia/Jakarta');
  if v_jumlah >= c_batas then
    return jsonb_build_object('awarded', false, 'reason', 'daily_limit');
  end if;

  select max(created_at) into v_terakhir from private.exp_events where user_id = v_uid;
  if v_terakhir > now() - c_jeda then
    return jsonb_build_object('awarded', false, 'reason', 'cooldown');
  end if;
  v_hari_terakhir := (v_terakhir at time zone 'Asia/Jakarta')::date;

  insert into private.exp_events (user_id, source_id, comic_slug, chapter_slug)
  values (v_uid, p_source_id, p_comic_slug, p_chapter_slug);

  update public.profiles set
    exp = exp + c_exp,
    pet_exp = pet_exp + c_exp,
    pet_level = (pet_exp + c_exp) / c_pet_per_level + 1,
    streak_days = case
      when v_hari_terakhir = v_hari then streak_days
      when v_hari_terakhir = v_hari - 1 then streak_days + 1
      else 1
    end
  where id = v_uid
  returning * into v_p;

  return jsonb_build_object('awarded', true, 'exp', v_p.exp, 'level', v_p.level,
    'pet_exp', v_p.pet_exp, 'pet_level', v_p.pet_level, 'streak_days', v_p.streak_days);
end $$;

-- Komentar chapter/seri: 5 EXP, jeda 30 detik, 10 komentar berhadiah per hari
-- WIB. Obrolan global tidak memberi EXP. Komentar tetap tersimpan walau tidak
-- berhadiah.
create function private.award_comment_exp() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  c_exp constant int := 5;
  c_jeda constant interval := '30 seconds';
  c_batas constant int := 10;
  v_now timestamptz;
begin
  -- hanya komentar atas nama sendiri; tulisan server/SQL Editor dilewati
  if new.user_id is distinct from auth.uid() or new.content !~ '[^[:space:]]' then
    return null;
  end if;

  perform 1 from public.profiles where id = new.user_id for no key update;
  v_now := clock_timestamp();

  if exists (select 1 from private.exp_bonus
             where user_id = new.user_id and event_type = 'komentar'
               and created_at > v_now - c_jeda) then
    return null;
  end if;
  if (select count(*) from private.exp_bonus
      where user_id = new.user_id and event_type = 'komentar'
        and created_at >= (date_trunc('day', v_now at time zone 'Asia/Jakarta')
                           at time zone 'Asia/Jakarta')) >= c_batas then
    return null;
  end if;

  insert into private.exp_bonus (user_id, event_type, created_at)
  values (new.user_id, 'komentar', v_now);
  update public.profiles set exp = exp + c_exp where id = new.user_id;
  return null;
end $$;
revoke execute on function private.award_comment_exp() from public, anon, authenticated;

create trigger chapter_comments_exp after insert on public.chapter_comments
  for each row execute function private.award_comment_exp();

-- Ulasan dari web: simpan seperti submit_app_review, lalu 1000 EXP sekali
-- seumur hidup. Aplikasi Android tetap memakai submit_app_review.
create function public.submit_web_review(p_rating int, p_comment text default null)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  c_exp constant int := 1000;
  v_uid uuid := auth.uid();
  n int;
begin
  if v_uid is null then
    raise exception 'harus_login' using errcode = '42501';
  end if;
  perform public.submit_app_review(p_rating, p_comment);

  insert into private.exp_bonus (user_id, event_type) values (v_uid, 'rating_web')
  on conflict (user_id) where event_type = 'rating_web' do nothing;
  get diagnostics n = row_count;
  if n = 1 then
    update public.profiles set exp = exp + c_exp where id = v_uid;
  end if;
  return jsonb_build_object('awarded', n = 1);
end $$;
revoke execute on function public.submit_web_review(int, text) from public, anon, authenticated;
grant execute on function public.submit_web_review(int, text) to authenticated;

commit;
