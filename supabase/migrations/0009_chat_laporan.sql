-- 0009: pembatas spam Global Chat dan tabel Lapor Kendala.
-- Jalankan seluruh file di SQL Editor setelah 0001-0008.
begin;

-- Catatan kirim terpisah dari pesan, agar hapus pesan tidak mengulang batas.
create table private.send_events (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  kind text not null check (kind in ('chat', 'laporan')),
  created_at timestamptz not null default clock_timestamp()
);
create index send_events_user_waktu on private.send_events (user_id, kind, created_at desc);
alter table private.send_events enable row level security;
revoke all on private.send_events from public, anon, authenticated;

create table public.bug_reports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles(id) on delete set null,
  category text not null check (category in ('bug', 'akun', 'chat', 'lainnya')),
  description text not null
    check (length(btrim(description, E' \t\r\n')) between 10 and 1000),
  app_version text not null check (length(app_version) <= 20),
  created_at timestamptz not null default now()
);
create index bug_reports_terbaru on public.bug_reports (created_at desc);
create index bug_reports_user on public.bug_reports (user_id);
alter table public.bug_reports enable row level security;
revoke all on public.bug_reports from anon, authenticated;
-- id dan created_at tidak bisa diisi klien; klien tidak bisa membaca
grant insert (user_id, category, description, app_version) on public.bug_reports to authenticated;
grant select, insert, update, delete on public.bug_reports to service_role;
create policy laporan_tulis on public.bug_reports
  for insert to authenticated with check ((select auth.uid()) = user_id);

create function private.limit_send() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_kind text := tg_argv[0];
  v_now timestamptz;
begin
  -- Hanya kiriman atas nama sendiri yang dihitung. Selain itu ditolak RLS
  -- (klien), atau memang dari server/SQL Editor.
  if new.user_id is null or new.user_id is distinct from auth.uid() then
    return new;
  end if;

  -- IF bertingkat: bug_reports tidak punya kolom content, dan satu ekspresi
  -- gabungan tetap membaca new.content.
  if v_kind = 'chat' then
    if new.content !~ '[^[:space:]]' then
      raise exception 'pesan_kosong';
    end if;
  end if;

  -- kiriman serentak dari akun yang sama antre sampai transaksi selesai
  perform pg_advisory_xact_lock(hashtextextended(new.user_id::text || v_kind, 0));
  v_now := clock_timestamp();

  delete from private.send_events
  where user_id = new.user_id and created_at < v_now - interval '1 day';

  if v_kind = 'chat' then
    if exists (select 1 from private.send_events
               where user_id = new.user_id and kind = v_kind
                 and created_at > v_now - interval '3 seconds') then
      raise exception 'chat_terlalu_cepat';
    end if;
    if (select count(*) from private.send_events
        where user_id = new.user_id and kind = v_kind
          and created_at > v_now - interval '60 seconds') >= 20 then
      raise exception 'chat_batas_menit';
    end if;
  elsif (select count(*) from private.send_events
         where user_id = new.user_id and kind = v_kind
           and created_at > v_now - interval '1 hour') >= 3 then
    raise exception 'laporan_batas_jam';
  end if;

  insert into private.send_events (user_id, kind, created_at)
  values (new.user_id, v_kind, v_now);
  return new;
end $$;
revoke execute on function private.limit_send() from public, anon, authenticated;

create trigger global_messages_batas before insert on public.global_messages
  for each row execute function private.limit_send('chat');
create trigger bug_reports_batas before insert on public.bug_reports
  for each row execute function private.limit_send('laporan');

commit;
