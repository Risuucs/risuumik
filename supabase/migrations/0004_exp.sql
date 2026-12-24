-- 0004: EXP, level, streak
create table private.exp_events (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  source_id text not null,
  comic_slug text not null,
  chapter_slug text not null,
  created_at timestamptz not null default now(),
  unique (user_id, source_id, comic_slug, chapter_slug)
);
create index exp_events_user_waktu on private.exp_events (user_id, created_at desc);
alter table private.exp_events enable row level security;
revoke all on private.exp_events from public, anon, authenticated;

create function public.award_chapter_exp(p_source_id text, p_comic_slug text, p_chapter_slug text)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  c_exp constant int := 10;          -- EXP per chapter
  c_jeda constant interval := '60 seconds';
  c_batas constant int := 50;        -- chapter berhadiah per hari (WIB)
  c_per_level constant int := 500;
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
  select * into v_p from public.profiles where id = v_uid for update;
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
    level = (exp + c_exp) / c_per_level + 1,
    pet_exp = pet_exp + c_exp,
    pet_level = (pet_exp + c_exp) / c_per_level + 1,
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

revoke execute on function public.award_chapter_exp(text, text, text) from public, anon;
grant execute on function public.award_chapter_exp(text, text, text) to authenticated;
