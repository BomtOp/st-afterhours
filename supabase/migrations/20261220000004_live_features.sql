-- Live backing for the features that used to run only on the phone:
-- Time Capsule, Swipe Nights, Offline Hub (mesh chat, broadcasts, pass scans,
-- wallet, st. Coins) and Pixel Venue (avatar, bookmarks).

-- Time Capsule: personal memories outside a squad, tied to an event.
alter table public.memories add column if not exists event_id text references public.events(id) on delete set null;
drop policy if exists "memories members" on memories;
drop policy if exists "memories add" on memories;
create policy "memories members" on memories for select to authenticated
  using (by_id = public.uid() or (squad_id is not null and is_squad_member(squad_id)));
create policy "memories add" on memories for insert to authenticated
  with check (by_id = public.uid() and (squad_id is null or is_squad_member(squad_id)));

-- Swipe Nights: every swipe, so the deck remembers you across devices.
create table if not exists public.swipes (
  user_id text not null default public.uid() references public.profiles(id) on delete cascade,
  event_id text not null references public.events(id) on delete cascade,
  dir text not null check (dir in ('left', 'right', 'save')),
  created_at timestamptz not null default now(),
  primary key (user_id, event_id)
);
alter table swipes enable row level security;
create policy "own swipes" on swipes for all to authenticated
  using (user_id = public.uid()) with check (user_id = public.uid());

-- Organiser broadcasts: reach every phone at the event in real time.
create table if not exists public.announcements (
  id uuid primary key default gen_random_uuid(),
  event_id text not null references public.events(id) on delete cascade,
  author_id text not null default public.uid() references public.profiles(id) on delete cascade,
  title text not null,
  body text not null,
  channel text not null default 'Local Wi-Fi',
  created_at timestamptz not null default now()
);
alter table announcements enable row level security;
create policy "announcements read" on announcements for select to authenticated using (true);
create policy "announcements post" on announcements for insert to authenticated with check (author_id = public.uid());

-- Nearby (mesh) chat for everyone at an event.
create table if not exists public.mesh_messages (
  id uuid primary key default gen_random_uuid(),
  event_id text not null references public.events(id) on delete cascade,
  sender_id text not null default public.uid() references public.profiles(id) on delete cascade,
  sender_name text not null,
  text text not null check (length(text) between 1 and 500),
  created_at timestamptz not null default now()
);
alter table mesh_messages enable row level security;
create policy "mesh read" on mesh_messages for select to authenticated using (true);
create policy "mesh send" on mesh_messages for insert to authenticated with check (sender_id = public.uid());

-- Offline QR pass scans at the gate. A valid scan checks the holder in.
create table if not exists public.pass_scans (
  id uuid primary key default gen_random_uuid(),
  scanned_by text not null default public.uid() references public.profiles(id) on delete cascade,
  user_id text not null references public.profiles(id) on delete cascade,
  event_id text not null references public.events(id) on delete cascade,
  squad_code text not null default '',
  created_at timestamptz not null default now(),
  unique (user_id, event_id)
);
alter table pass_scans enable row level security;
create policy "scans read" on pass_scans for select to authenticated using (scanned_by = public.uid() or user_id = public.uid());
create policy "scans add" on pass_scans for insert to authenticated with check (scanned_by = public.uid());

create or replace function public.pass_scan_checkin() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into attendance (user_id, event_id, solo, looking, checked_in_at)
  values (new.user_id, new.event_id, true, false, now())
  on conflict (user_id, event_id) do update set checked_in_at = coalesce(attendance.checked_in_at, now());
  return new;
end $$;
drop trigger if exists pass_scan_checkin on pass_scans;
create trigger pass_scan_checkin after insert on pass_scans for each row execute function public.pass_scan_checkin();

-- Campus wallet ledger and st. Coins. amount is signed rupees, coins signed.
create table if not exists public.wallet_txns (
  id uuid primary key default gen_random_uuid(),
  user_id text not null default public.uid() references public.profiles(id) on delete cascade,
  kind text not null check (kind in ('topup', 'pay', 'split', 'redeem')),
  rail text not null default '',
  merchant text not null default '',
  amount int not null default 0,
  coins int not null default 0,
  created_at timestamptz not null default now()
);
alter table wallet_txns enable row level security;
create policy "own wallet" on wallet_txns for select to authenticated using (user_id = public.uid());
create policy "own wallet add" on wallet_txns for insert to authenticated with check (user_id = public.uid());

-- Pixel Venue: saved avatar and bookmarked stalls.
alter table public.profiles add column if not exists avatar jsonb;
create table if not exists public.venue_bookmarks (
  user_id text not null default public.uid() references public.profiles(id) on delete cascade,
  stall_id text not null,
  created_at timestamptz not null default now(),
  primary key (user_id, stall_id)
);
alter table venue_bookmarks enable row level security;
create policy "own bookmarks" on venue_bookmarks for all to authenticated
  using (user_id = public.uid()) with check (user_id = public.uid());

alter publication supabase_realtime add table announcements, mesh_messages, pass_scans, wallet_txns;
