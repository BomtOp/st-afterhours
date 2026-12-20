-- St. AFTERHOURS schema: profiles, events, squads, chat, quests, connections,
-- memories and progression. Row level security on every table.

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------- people

create table public.profiles (
  id text primary key,                      -- auth.users.id (as text) for real people; seed ids for demo students
  name text not null,
  course text not null default '',
  year int not null default 1,
  interests text[] not null default '{}',
  energy text not null default 'meetNew',   -- SocialEnergy enum name
  availability text[] not null default '{}',-- Slot enum names
  zone int not null default 0,
  budget int not null default 1500,
  reputation real not null default 0.6,
  is_demo boolean not null default false,   -- seeded demo students
  created_at timestamptz not null default now()
);

-- Contact handles live apart from profiles: only you, and people you have a
-- mutual exchange with, can read yours.
create table public.contacts (
  user_id text primary key references public.profiles(id) on delete cascade,
  handle text not null
);

-- auth.uid() as text: profile ids are text so seeded demo students can keep
-- readable ids next to real accounts.
create or replace function public.uid() returns text language sql stable as $$
  select auth.uid()::text;
$$;

-- Graph nodes that are not people, events or interests (clubs, past events).
create table public.graph_nodes (
  id text primary key,
  kind text not null,        -- NodeKind enum name
  label text not null
);

-- Ties in the social graph: history (friends, clubs, past events) and new
-- ones made in the app (quested with, connected).
create table public.ties (
  a text not null,
  b text not null,
  kind text not null,        -- EdgeKind enum name
  created_at timestamptz not null default now(),
  primary key (a, b, kind)
);

-- ---------------------------------------------------------------- events

create table public.events (
  id text primary key,
  title text not null,
  category text not null,
  tags text[] not null default '{}',
  venue text not null,
  slot text not null,
  starts_at timestamptz not null,
  price int not null default 0,
  description text not null default '',
  activities jsonb not null default '[]',   -- [{name, area}]
  capacity int not null default 200,
  follow_up_id text references public.events(id),
  locked boolean not null default false      -- unlocked per squad by a quest
);

create table public.attendance (
  user_id text references public.profiles(id) on delete cascade,
  event_id text references public.events(id) on delete cascade,
  solo boolean not null default false,
  looking boolean not null default false,
  checked_in_at timestamptz,
  created_at timestamptz not null default now(),
  primary key (user_id, event_id)
);

-- Anonymous interest signals. Identity is revealed only when both waved.
create table public.waves (
  from_id text references public.profiles(id) on delete cascade,
  to_id text references public.profiles(id) on delete cascade,
  event_id text references public.events(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (from_id, to_id, event_id)
);

-- ---------------------------------------------------------------- squads

create table public.squads (
  id uuid primary key default gen_random_uuid(),
  event_id text not null references public.events(id) on delete cascade,
  name text not null,
  cohesion real not null default 0,
  shared text[] not null default '{}',
  meetup_point text not null default 'Main Gate',
  meetup_code text not null default upper(substr(md5(random()::text), 1, 6)),
  created_by text references public.profiles(id),
  created_at timestamptz not null default now()
);

create table public.squad_members (
  squad_id uuid references public.squads(id) on delete cascade,
  user_id text references public.profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  arrived_at timestamptz,
  sharing_location boolean not null default false,
  primary key (squad_id, user_id)
);

create table public.messages (
  id bigint generated always as identity primary key,
  squad_id uuid not null references public.squads(id) on delete cascade,
  sender_id text references public.profiles(id),  -- null for the copilot
  kind text not null default 'user',               -- user | copilot
  text text not null,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------- quests

create table public.quests (
  id text primary key,
  event_id text not null references public.events(id) on delete cascade,
  title text not null,
  blurb text not null,
  xp int not null,
  achievement_id text not null,
  collectible text not null,
  steps jsonb not null       -- [{id,title,hint,kind,area,question,options,answer}]
);

create table public.quest_progress (
  squad_id uuid references public.squads(id) on delete cascade,
  quest_id text references public.quests(id) on delete cascade,
  step_id text not null,
  done_by text references public.profiles(id),
  done_at timestamptz not null default now(),
  primary key (squad_id, quest_id, step_id)
);

-- ---------------------------------------------------------------- after

-- One row per direction. Both directions = mutual = contacts revealed.
create table public.exchanges (
  from_id text references public.profiles(id) on delete cascade,
  to_id text references public.profiles(id) on delete cascade,
  event_id text references public.events(id),
  declined boolean not null default false,
  created_at timestamptz not null default now(),
  primary key (from_id, to_id)
);

create table public.memories (
  id bigint generated always as identity primary key,
  squad_id uuid references public.squads(id) on delete cascade,
  by_id text references public.profiles(id),
  text text not null default '',
  kind text not null default 'note',       -- note | photo | highlight
  photo_path text,
  created_at timestamptz not null default now()
);

create table public.xp_log (
  id bigint generated always as identity primary key,
  user_id text not null references public.profiles(id) on delete cascade,
  source text not null,
  xp int not null,
  detail text not null default '',
  created_at timestamptz not null default now()
);

create table public.achievements (
  user_id text references public.profiles(id) on delete cascade,
  achievement_id text not null,
  unlocked_at timestamptz not null default now(),
  primary key (user_id, achievement_id)
);

create table public.stamps (
  user_id text references public.profiles(id) on delete cascade,
  event_id text references public.events(id),
  squad_name text,
  people_met text[] not null default '{}',
  collectible text,
  memories int not null default 0,
  created_at timestamptz not null default now(),
  primary key (user_id, event_id)
);

-- ---------------------------------------------------------------- helpers

create or replace function public.is_squad_member(s uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from squad_members where squad_id = s and user_id = public.uid());
$$;

create or replace function public.is_mutual(a text, b text)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from exchanges where from_id = a and to_id = b and not declined)
     and exists (select 1 from exchanges where from_id = b and to_id = a and not declined);
$$;

create or replace function public.has_waved(a text, b text, ev text)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from waves where from_id = a and to_id = b and event_id = ev);
$$;

-- How many people have waved at me at an event, without saying who.
create or replace function public.incoming_waves(ev text)
returns int language sql stable security definer set search_path = public as $$
  select count(*)::int from waves w
  where w.to_id = public.uid() and w.event_id = ev
    and not exists (select 1 from waves r where r.from_id = public.uid() and r.to_id = w.from_id and r.event_id = ev);
$$;

-- Mutual connections across everyone, for the social graph. Pairs only.
create or replace function public.social_edges()
returns table (a text, b text) language sql stable security definer set search_path = public as $$
  select e.from_id, e.to_id from exchanges e
  where e.from_id < e.to_id and not e.declined
    and exists (select 1 from exchanges r where r.from_id = e.to_id and r.to_id = e.from_id and not r.declined);
$$;

-- Organiser Intelligence: live aggregates for one event.
create or replace function public.organiser_stats(ev text)
returns json language sql stable security definer set search_path = public as $$
  select json_build_object(
    'registered', (select count(*) from attendance where event_id = ev),
    'solo', (select count(*) from attendance where event_id = ev and solo),
    'checked_in', (select count(*) from attendance where event_id = ev and checked_in_at is not null),
    'squads', (select count(*) from squads where event_id = ev),
    'in_squads', (select count(distinct m.user_id) from squad_members m join squads s on s.id = m.squad_id where s.event_id = ev),
    'solo_in_squads', (select count(distinct m.user_id) from squad_members m join squads s on s.id = m.squad_id
                        join attendance a on a.user_id = m.user_id and a.event_id = ev and a.solo where s.event_id = ev),
    'arrived', (select count(*) from squad_members m join squads s on s.id = m.squad_id where s.event_id = ev and m.arrived_at is not null),
    'quests_started', (select count(distinct p.squad_id) from quest_progress p join squads s on s.id = p.squad_id where s.event_id = ev),
    'quests_finished', (select count(*) from (
        select p.squad_id from quest_progress p join squads s on s.id = p.squad_id join quests q on q.id = p.quest_id
        where s.event_id = ev group by p.squad_id, q.steps having count(*) >= jsonb_array_length(q.steps)) f),
    'step_counts', (select coalesce(json_object_agg(step_id, n), '{}'::json) from (
        select p.step_id, count(*) n from quest_progress p join squads s on s.id = p.squad_id where s.event_id = ev group by p.step_id) x),
    'mutual_waves', (select count(*) from waves w where w.event_id = ev and w.from_id < w.to_id
        and exists (select 1 from waves r where r.from_id = w.to_id and r.to_id = w.from_id and r.event_id = ev)),
    'connections', (select count(*) from exchanges e where e.event_id = ev and e.from_id < e.to_id and not e.declined
        and exists (select 1 from exchanges r where r.from_id = e.to_id and r.to_id = e.from_id and not r.declined)),
    'memories', (select count(*) from memories m join squads s on s.id = m.squad_id where s.event_id = ev),
    'messages', (select count(*) from messages m join squads s on s.id = m.squad_id where s.event_id = ev)
  );
$$;

-- ---------------------------------------------------------------- demo bots
-- Seeded demo students answer like people would, so one phone can still run
-- the whole story. Real people are never auto-answered.

create or replace function public.demo_wave_back() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if (select is_demo from profiles where id = new.to_id)
     and (select reputation from profiles where id = new.to_id) >= 0.7 then
    insert into waves (from_id, to_id, event_id) values (new.to_id, new.from_id, new.event_id)
    on conflict do nothing;
  end if;
  return new;
end $$;
create trigger waves_demo after insert on waves for each row execute function demo_wave_back();

create or replace function public.demo_exchange_back() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if (select is_demo from profiles where id = new.to_id) and not new.declined then
    insert into exchanges (from_id, to_id, event_id, declined)
    values (new.to_id, new.from_id, new.event_id, (select reputation from profiles where id = new.to_id) < 0.72)
    on conflict do nothing;
  end if;
  return new;
end $$;
create trigger exchanges_demo after insert on exchanges for each row execute function demo_exchange_back();

-- When a real member checks in, demo members of that squad arrive too.
create or replace function public.demo_arrive() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.arrived_at is not null and old.arrived_at is null
     and not (select is_demo from profiles where id = new.user_id) then
    update squad_members m set arrived_at = now(), sharing_location = true
    from profiles p where m.squad_id = new.squad_id and p.id = m.user_id and p.is_demo and m.arrived_at is null;
  end if;
  return new;
end $$;
create trigger members_demo after update on squad_members for each row execute function demo_arrive();

-- Keep attendance check-in in step with arriving at the squad meetup.
create or replace function public.sync_checkin() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.arrived_at is not null then
    update attendance a set checked_in_at = coalesce(a.checked_in_at, new.arrived_at)
    from squads s where s.id = new.squad_id and a.event_id = s.event_id and a.user_id = new.user_id;
  end if;
  return new;
end $$;
create trigger members_checkin after insert or update on squad_members for each row execute function sync_checkin();

-- Squad check-in by QR: the code must match the squad's meetup code.
create or replace function public.check_in(s uuid, code text)
returns boolean language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from squads where id = s and meetup_code = upper(trim(code))) then
    return false;
  end if;
  update squad_members set arrived_at = coalesce(arrived_at, now()), sharing_location = true
  where squad_id = s and user_id = public.uid();
  return found;
end $$;

-- ---------------------------------------------------------------- RLS

alter table profiles enable row level security;
alter table contacts enable row level security;
alter table events enable row level security;
alter table attendance enable row level security;
alter table waves enable row level security;
alter table squads enable row level security;
alter table squad_members enable row level security;
alter table messages enable row level security;
alter table quests enable row level security;
alter table quest_progress enable row level security;
alter table exchanges enable row level security;
alter table memories enable row level security;
alter table xp_log enable row level security;
alter table achievements enable row level security;
alter table stamps enable row level security;
alter table graph_nodes enable row level security;
alter table ties enable row level security;

create policy "profiles readable" on profiles for select to authenticated using (true);
create policy "own profile insert" on profiles for insert to authenticated with check (id = public.uid());
create policy "own profile update" on profiles for update to authenticated using (id = public.uid());

create policy "own or mutual contact" on contacts for select to authenticated
  using (user_id = public.uid() or is_mutual(public.uid(), user_id));
create policy "own contact write" on contacts for all to authenticated
  using (user_id = public.uid()) with check (user_id = public.uid());

create policy "nodes readable" on graph_nodes for select to authenticated using (true);
create policy "ties readable" on ties for select to authenticated using (true);
create policy "ties add own" on ties for insert to authenticated with check (a = public.uid());

create policy "events readable" on events for select to authenticated using (true);
create policy "quests readable" on quests for select to authenticated using (true);

create policy "attendance readable" on attendance for select to authenticated using (true);
create policy "own attendance" on attendance for all to authenticated
  using (user_id = public.uid()) with check (user_id = public.uid());

-- You see your own waves, and waves at you only once you've waved back.
create policy "waves visible" on waves for select to authenticated using (
  from_id = public.uid() or (to_id = public.uid() and has_waved(public.uid(), from_id, event_id)));
create policy "own waves" on waves for insert to authenticated with check (from_id = public.uid());

create policy "squads readable" on squads for select to authenticated using (true);
create policy "squads create" on squads for insert to authenticated with check (created_by = public.uid());

create policy "members readable" on squad_members for select to authenticated using (true);
create policy "members add" on squad_members for insert to authenticated with check (
  user_id = public.uid() or is_squad_member(squad_id)
  or exists (select 1 from squads s where s.id = squad_id and s.created_by = public.uid()));
create policy "members update self" on squad_members for update to authenticated using (user_id = public.uid());

create policy "messages members" on messages for select to authenticated using (is_squad_member(squad_id));
create policy "messages send" on messages for insert to authenticated
  with check (is_squad_member(squad_id) and sender_id = public.uid() and kind = 'user');

create policy "progress members read" on quest_progress for select to authenticated using (true);
create policy "progress members write" on quest_progress for insert to authenticated
  with check (is_squad_member(squad_id) and done_by = public.uid());

create policy "exchanges own" on exchanges for select to authenticated using (from_id = public.uid() or to_id = public.uid());
create policy "exchanges send" on exchanges for insert to authenticated with check (from_id = public.uid());

create policy "memories members" on memories for select to authenticated using (is_squad_member(squad_id));
create policy "memories add" on memories for insert to authenticated with check (is_squad_member(squad_id) and by_id = public.uid());

create policy "xp own" on xp_log for all to authenticated using (user_id = public.uid()) with check (user_id = public.uid());
create policy "achievements own" on achievements for all to authenticated using (user_id = public.uid()) with check (user_id = public.uid());
create policy "stamps own" on stamps for all to authenticated using (user_id = public.uid()) with check (user_id = public.uid());

-- ---------------------------------------------------------------- realtime

alter publication supabase_realtime add table
  messages, squad_members, squads, quest_progress, waves, exchanges, memories, attendance, ties;

-- ---------------------------------------------------------------- storage

insert into storage.buckets (id, name, public) values ('memories', 'memories', true)
on conflict (id) do nothing;

create policy "memory photos upload" on storage.objects for insert to authenticated
  with check (bucket_id = 'memories' and (storage.foldername(name))[1] = public.uid());
create policy "memory photos read" on storage.objects for select using (bucket_id = 'memories');
