-- Gear and materials members trade, lend, or give away.
-- Run once in the Supabase SQL Editor, after the earlier migrations.
begin;

create table public.listings (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  hobby_id text not null references public.hobbies(id),
  title text not null check (char_length(trim(title)) between 1 and 80),
  description text not null default '' check (char_length(description) <= 1000),
  kind text not null check (kind in ('Trade', 'Lend', 'Give away')),
  status text not null default 'available' check (status in ('available', 'claimed')),
  photo_path text,
  created_at timestamptz not null default now()
);
create index listings_date on public.listings(created_at desc);

alter table public.listings enable row level security;
revoke all on public.listings from anon, authenticated;
grant select, delete on public.listings to authenticated;
grant insert (owner_id, hobby_id, title, description, kind, photo_path)
  on public.listings to authenticated;
grant update (title, description, kind, status, photo_path)
  on public.listings to authenticated;

create policy "Members can browse gear" on public.listings
  for select to authenticated using (true);
create policy "Members list their own gear" on public.listings
  for insert to authenticated with check (owner_id = (select auth.uid()));
create policy "Owners update their listings" on public.listings
  for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));
create policy "Owners remove their listings" on public.listings
  for delete to authenticated using (owner_id = (select auth.uid()));

commit;
