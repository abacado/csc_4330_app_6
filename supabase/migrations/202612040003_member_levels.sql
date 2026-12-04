-- Lets members say how experienced they are in each community they join,
-- and lets members see who belongs to a community (and at what level).
-- Run once in the Supabase SQL Editor, after the earlier migrations.
begin;

alter table public.memberships
  add column level text not null default 'beginner'
    check (level in ('interested', 'beginner', 'novice', 'experienced', 'mentor'));

-- Members could previously only see their own memberships.
create policy "Members can see who belongs" on public.memberships
  for select to authenticated using (true);

commit;
