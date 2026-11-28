-- Azm (عزم): the matches page reads this table. It lives in the alc-ios project
-- (the free plan's two project slots are taken), so every object is prefixed azm_.
-- Run once in the Supabase SQL editor (or as a migration). The app reads with the public
-- anon key, so the table is read-only for everyone and written only from the dashboard,
-- the service role, or a scheduled sync function.

create table if not exists public.azm_matches (
  id          bigint generated always as identity primary key,
  league      text        not null check (league in ('rsl', 'ucl', 'epl', 'laliga')),
  home_team   text        not null,
  away_team   text        not null,
  home_logo   text,
  away_logo   text,
  kickoff     timestamptz not null,
  status      text        not null default 'scheduled'
              check (status in ('scheduled', 'live', 'halftime', 'finished', 'postponed')),
  home_score  int,
  away_score  int,
  minute      int,
  round       text,
  venue       text,
  external_id text unique,          -- for a sync job to upsert by the source's id
  updated_at  timestamptz not null default now()
);

create index if not exists azm_matches_kickoff_idx on public.azm_matches (kickoff);

alter table public.azm_matches enable row level security;

drop policy if exists "matches are public to read" on public.azm_matches;
create policy "matches are public to read"
  on public.azm_matches for select
  to anon, authenticated
  using (true);

create or replace function public.azm_touch_matches_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end $$;

drop trigger if exists azm_matches_touch on public.azm_matches;
create trigger azm_matches_touch before update on public.azm_matches
  for each row execute function public.azm_touch_matches_updated_at();

-- The app reads with the public key, so the Data API needs an explicit grant (read only).
revoke all on public.azm_matches from anon, authenticated;
grant select on public.azm_matches to anon, authenticated;

-- Example rows (times in Riyadh, +03):
-- insert into public.azm_matches (league, home_team, away_team, kickoff) values
--   ('rsl', 'الاتفاق', 'الهلال', '2026-11-28 17:20+03'),
--   ('laliga', 'ريال مدريد', 'ألافيس', '2026-11-28 23:00+03');
--
-- A match going live:
-- update public.azm_matches set status = 'live', home_score = 1, away_score = 0, minute = 23 where id = 1;
