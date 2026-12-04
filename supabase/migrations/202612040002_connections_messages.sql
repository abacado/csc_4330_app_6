-- Connection requests and private messages between connected members.
-- Run once in the Supabase SQL Editor, after the earlier migrations.
begin;

create table public.connections (
  id uuid primary key default gen_random_uuid(),
  requester_id uuid not null references public.profiles(id) on delete cascade,
  addressee_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending', 'accepted')),
  created_at timestamptz not null default now(),
  check (requester_id <> addressee_id)
);
-- One connection per pair of members, whichever direction it was requested.
create unique index connections_pair on public.connections (
  least(requester_id, addressee_id), greatest(requester_id, addressee_id)
);

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles(id) on delete cascade,
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(trim(body)) between 1 and 2000),
  created_at timestamptz not null default now()
);
create index messages_pair on public.messages (sender_id, recipient_id, created_at);

alter table public.connections enable row level security;
alter table public.messages enable row level security;

revoke all on public.connections, public.messages from anon, authenticated;
grant select, insert, delete on public.connections to authenticated;
grant update (status) on public.connections to authenticated;
grant select, insert on public.messages to authenticated;

-- Members only ever see connections and messages they are part of.
create policy "Members see their connections" on public.connections
  for select to authenticated using (
    (select auth.uid()) in (requester_id, addressee_id)
  );
create policy "Members send connection requests" on public.connections
  for insert to authenticated with check (
    requester_id = (select auth.uid()) and status = 'pending'
  );
create policy "Addressees accept requests" on public.connections
  for update to authenticated
  using (addressee_id = (select auth.uid()))
  with check (addressee_id = (select auth.uid()) and status = 'accepted');
create policy "Either member can remove a connection" on public.connections
  for delete to authenticated using (
    (select auth.uid()) in (requester_id, addressee_id)
  );

create policy "Members read their messages" on public.messages
  for select to authenticated using (
    (select auth.uid()) in (sender_id, recipient_id)
  );
create policy "Connected members can message" on public.messages
  for insert to authenticated with check (
    sender_id = (select auth.uid()) and exists (
      select 1 from public.connections c
      where c.status = 'accepted'
        and least(c.requester_id, c.addressee_id) = least(sender_id, recipient_id)
        and greatest(c.requester_id, c.addressee_id) = greatest(sender_id, recipient_id)
    )
  );
commit;
