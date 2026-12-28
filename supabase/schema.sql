-- ShareTools Supabase Schema
-- Run this entire script in the Supabase SQL Editor.

create extension if not exists pgcrypto;

-- 1. Helper: normalize neighborhood names so "Maple Heights" == " maple heights "
create or replace function public.normalize_neighborhood(raw text)
returns text
language sql
immutable
as $$
  select lower(trim(regexp_replace(coalesce(raw, ''), '\s+', ' ', 'g')));
$$;

-- 2. Helper: auto-update updated_at columns
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- 3. Profiles table
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null check (char_length(trim(full_name)) >= 2),
  neighborhood text not null check (char_length(trim(neighborhood)) >= 2),
  neighborhood_normalized text generated always as (public.normalize_neighborhood(neighborhood)) stored,
  contact_note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_profiles_neighborhood_norm
  on public.profiles (neighborhood_normalized);

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- Helper function to read current user's normalized neighborhood without RLS recursion
create or replace function public.current_user_neighborhood()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select neighborhood_normalized
  from public.profiles
  where id = auth.uid();
$$;

-- 4. Tools table
create table if not exists public.tools (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles (id) on delete cascade,
  title text not null check (char_length(trim(title)) >= 2),
  description text not null check (char_length(trim(description)) >= 5),
  category text not null default 'Other',
  condition text not null default 'Good' check (condition in ('Excellent', 'Good', 'Fair')),
  max_borrow_days integer not null default 7 check (max_borrow_days between 1 and 60),
  neighborhood text not null,
  neighborhood_normalized text generated always as (public.normalize_neighborhood(neighborhood)) stored,
  image_url text,
  image_path text,
  is_available boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_tools_neighborhood_norm
  on public.tools (neighborhood_normalized);
create index if not exists idx_tools_owner_id
  on public.tools (owner_id);
create index if not exists idx_tools_created_at
  on public.tools (created_at desc);

drop trigger if exists trg_tools_updated_at on public.tools;
create trigger trg_tools_updated_at
  before update on public.tools
  for each row execute function public.set_updated_at();

-- Keep tools.neighborhood synced from owner profile on insert
create or replace function public.sync_tool_neighborhood_on_insert()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  owner_hood text;
begin
  select neighborhood into owner_hood
  from public.profiles
  where id = new.owner_id;

  if owner_hood is null then
    raise exception 'Profile not found for tool owner';
  end if;

  new.neighborhood := owner_hood;
  return new;
end;
$$;

drop trigger if exists trg_tools_sync_neighborhood on public.tools;
create trigger trg_tools_sync_neighborhood
  before insert on public.tools
  for each row execute function public.sync_tool_neighborhood_on_insert();

-- If a user updates their neighborhood, move their listed tools with them
create or replace function public.propagate_profile_neighborhood_to_tools()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.neighborhood is distinct from old.neighborhood then
    update public.tools
    set neighborhood = new.neighborhood
    where owner_id = new.id;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_profiles_propagate_neighborhood on public.profiles;
create trigger trg_profiles_propagate_neighborhood
  after update of neighborhood on public.profiles
  for each row execute function public.propagate_profile_neighborhood_to_tools();

-- 5. Borrow requests table
create table if not exists public.borrow_requests (
  id uuid primary key default gen_random_uuid(),
  tool_id uuid not null references public.tools (id) on delete cascade,
  borrower_id uuid not null references public.profiles (id) on delete cascade,
  owner_id uuid not null references public.profiles (id) on delete cascade,
  requested_days integer not null check (requested_days between 1 and 60),
  due_date timestamptz,
  note text,
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'declined', 'returned', 'cancelled')),
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  returned_at timestamptz,
  updated_at timestamptz not null default now()
);

create index if not exists idx_borrow_requests_tool_id
  on public.borrow_requests (tool_id);
create index if not exists idx_borrow_requests_borrower_id
  on public.borrow_requests (borrower_id);
create index if not exists idx_borrow_requests_owner_id
  on public.borrow_requests (owner_id);
create index if not exists idx_borrow_requests_status
  on public.borrow_requests (status);

-- Prevent more than one approved (active) loan per tool at a time
create unique index if not exists idx_unique_active_loan_per_tool
  on public.borrow_requests (tool_id)
  where status = 'approved';

-- Prevent duplicate pending request by the same borrower for the same tool
create unique index if not exists idx_unique_pending_request_per_borrower_tool
  on public.borrow_requests (tool_id, borrower_id)
  where status = 'pending';

drop trigger if exists trg_borrow_requests_updated_at on public.borrow_requests;
create trigger trg_borrow_requests_updated_at
  before update on public.borrow_requests
  for each row execute function public.set_updated_at();

-- 6. Auto-create profile when a new user signs up via Supabase Auth
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_name text;
  v_hood text;
begin
  v_name := nullif(trim(coalesce(new.raw_user_meta_data ->> 'full_name', '')), '');
  v_hood := nullif(trim(coalesce(new.raw_user_meta_data ->> 'neighborhood', '')), '');

  insert into public.profiles (id, full_name, neighborhood)
  values (
    new.id,
    coalesce(v_name, 'Neighbor'),
    coalesce(v_hood, 'Default Neighborhood')
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 7. Enable Row Level Security (RLS)
alter table public.profiles enable row level security;
alter table public.tools enable row level security;
alter table public.borrow_requests enable row level security;

-- Profiles policies
drop policy if exists "profiles_select_same_neighborhood_or_related" on public.profiles;
create policy "profiles_select_same_neighborhood_or_related"
  on public.profiles for select
  to authenticated
  using (
    id = auth.uid()
    or neighborhood_normalized = public.current_user_neighborhood()
    or exists (
      select 1 from public.borrow_requests br
      where (br.owner_id = auth.uid() and br.borrower_id = profiles.id)
         or (br.borrower_id = auth.uid() and br.owner_id = profiles.id)
    )
  );

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own"
  on public.profiles for insert
  to authenticated
  with check (id = auth.uid());

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
  on public.profiles for update
  to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- Tools policies
drop policy if exists "tools_select_same_neighborhood_or_owner" on public.tools;
create policy "tools_select_same_neighborhood_or_owner"
  on public.tools for select
  to authenticated
  using (
    owner_id = auth.uid()
    or neighborhood_normalized = public.current_user_neighborhood()
    or exists (
      select 1 from public.borrow_requests br
      where br.tool_id = tools.id
        and br.borrower_id = auth.uid()
    )
  );

drop policy if exists "tools_insert_own" on public.tools;
create policy "tools_insert_own"
  on public.tools for insert
  to authenticated
  with check (owner_id = auth.uid());

drop policy if exists "tools_update_own" on public.tools;
create policy "tools_update_own"
  on public.tools for update
  to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid());

drop policy if exists "tools_delete_own" on public.tools;
create policy "tools_delete_own"
  on public.tools for delete
  to authenticated
  using (owner_id = auth.uid());

-- Borrow requests policies
-- Reads allowed only for owner or borrower. Mutations go through validated RPCs below.
drop policy if exists "borrow_requests_select_participant" on public.borrow_requests;
create policy "borrow_requests_select_participant"
  on public.borrow_requests for select
  to authenticated
  using (owner_id = auth.uid() or borrower_id = auth.uid());

-- 8. Atomic RPC functions for borrow lifecycle

-- Public-safe list of unique neighborhood names for registration / profile picker.
-- Exposes only deduplicated neighborhood labels (no personal user data).
create or replace function public.list_neighborhoods()
returns table (neighborhood text)
language sql
stable
security definer
set search_path = public
as $$
  select distinct on (p.neighborhood_normalized) p.neighborhood
  from public.profiles p
  where char_length(trim(coalesce(p.neighborhood, ''))) >= 2
    and p.neighborhood_normalized <> 'default neighborhood'
  order by p.neighborhood_normalized, p.created_at asc;
$$;

revoke all on function public.list_neighborhoods() from public;
grant execute on function public.list_neighborhoods() to anon, authenticated;

create or replace function public.create_borrow_request(
  p_tool_id uuid,
  p_requested_days integer,
  p_note text default null
)
returns public.borrow_requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_tool public.tools%rowtype;
  v_user_hood text;
  v_result public.borrow_requests%rowtype;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select * into v_tool
  from public.tools
  where id = p_tool_id
  for update;

  if not found then
    raise exception 'Tool not found';
  end if;

  if v_tool.owner_id = v_uid then
    raise exception 'You cannot borrow your own tool';
  end if;

  select neighborhood_normalized into v_user_hood
  from public.profiles
  where id = v_uid;

  if v_user_hood is null or v_user_hood <> v_tool.neighborhood_normalized then
    raise exception 'You can only borrow tools from your neighborhood';
  end if;

  if not v_tool.is_available then
    raise exception 'This tool is currently borrowed or unavailable';
  end if;

  if p_requested_days < 1 or p_requested_days > v_tool.max_borrow_days then
    raise exception 'Borrow duration must be between 1 and % days', v_tool.max_borrow_days;
  end if;

  if exists (
    select 1 from public.borrow_requests
    where tool_id = p_tool_id
      and borrower_id = v_uid
      and status in ('pending', 'approved')
  ) then
    raise exception 'You already have an active request for this tool';
  end if;

  insert into public.borrow_requests (
    tool_id, borrower_id, owner_id, requested_days, note, status
  ) values (
    v_tool.id,
    v_uid,
    v_tool.owner_id,
    p_requested_days,
    nullif(trim(coalesce(p_note, '')), ''),
    'pending'
  )
  returning * into v_result;

  return v_result;
end;
$$;

create or replace function public.approve_borrow_request(p_request_id uuid)
returns public.borrow_requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_req public.borrow_requests%rowtype;
  v_tool public.tools%rowtype;
  v_result public.borrow_requests%rowtype;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select * into v_req
  from public.borrow_requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'Request not found';
  end if;

  if v_req.owner_id <> v_uid then
    raise exception 'Only the tool owner can approve this request';
  end if;

  if v_req.status <> 'pending' then
    raise exception 'Only pending requests can be approved';
  end if;

  select * into v_tool
  from public.tools
  where id = v_req.tool_id
  for update;

  if not v_tool.is_available then
    raise exception 'This tool is currently out on loan';
  end if;

  update public.borrow_requests
  set status = 'approved',
      responded_at = now(),
      due_date = now() + make_interval(days => v_req.requested_days)
  where id = p_request_id
  returning * into v_result;

  update public.tools
  set is_available = false
  where id = v_req.tool_id;

  -- Automatically decline other pending requests for the same tool
  update public.borrow_requests
  set status = 'declined',
      responded_at = now()
  where tool_id = v_req.tool_id
    and id <> p_request_id
    and status = 'pending';

  return v_result;
end;
$$;

create or replace function public.decline_borrow_request(p_request_id uuid)
returns public.borrow_requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_req public.borrow_requests%rowtype;
  v_result public.borrow_requests%rowtype;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select * into v_req
  from public.borrow_requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'Request not found';
  end if;

  if v_req.owner_id <> v_uid then
    raise exception 'Only the tool owner can decline this request';
  end if;

  if v_req.status <> 'pending' then
    raise exception 'Only pending requests can be declined';
  end if;

  update public.borrow_requests
  set status = 'declined',
      responded_at = now()
  where id = p_request_id
  returning * into v_result;

  return v_result;
end;
$$;

create or replace function public.cancel_borrow_request(p_request_id uuid)
returns public.borrow_requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_req public.borrow_requests%rowtype;
  v_result public.borrow_requests%rowtype;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select * into v_req
  from public.borrow_requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'Request not found';
  end if;

  if v_req.borrower_id <> v_uid then
    raise exception 'Only the borrower can cancel this request';
  end if;

  if v_req.status <> 'pending' then
    raise exception 'Only pending requests can be cancelled';
  end if;

  update public.borrow_requests
  set status = 'cancelled',
      responded_at = now()
  where id = p_request_id
  returning * into v_result;

  return v_result;
end;
$$;

create or replace function public.mark_tool_returned(p_request_id uuid)
returns public.borrow_requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_req public.borrow_requests%rowtype;
  v_result public.borrow_requests%rowtype;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select * into v_req
  from public.borrow_requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'Request not found';
  end if;

  if v_req.owner_id <> v_uid then
    raise exception 'Only the tool owner can confirm return';
  end if;

  if v_req.status <> 'approved' then
    raise exception 'Only approved active loans can be marked as returned';
  end if;

  update public.borrow_requests
  set status = 'returned',
      returned_at = now()
  where id = p_request_id
  returning * into v_result;

  update public.tools
  set is_available = true
  where id = v_req.tool_id;

  return v_result;
end;
$$;

-- Restrict RPC execution to authenticated users
revoke all on function public.create_borrow_request(uuid, integer, text) from public;
grant execute on function public.create_borrow_request(uuid, integer, text) to authenticated;

revoke all on function public.approve_borrow_request(uuid) from public;
grant execute on function public.approve_borrow_request(uuid) to authenticated;

revoke all on function public.decline_borrow_request(uuid) from public;
grant execute on function public.decline_borrow_request(uuid) to authenticated;

revoke all on function public.cancel_borrow_request(uuid) from public;
grant execute on function public.cancel_borrow_request(uuid) to authenticated;

revoke all on function public.mark_tool_returned(uuid) from public;
grant execute on function public.mark_tool_returned(uuid) to authenticated;

-- 9. Storage bucket for tool images
insert into storage.buckets (id, name, public)
values ('tool-images', 'tool-images', true)
on conflict (id) do nothing;

drop policy if exists "tool_images_public_read" on storage.objects;
create policy "tool_images_public_read"
  on storage.objects for select
  to public
  using (bucket_id = 'tool-images');

drop policy if exists "tool_images_authenticated_insert" on storage.objects;
create policy "tool_images_authenticated_insert"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'tool-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "tool_images_owner_update" on storage.objects;
create policy "tool_images_owner_update"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'tool-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "tool_images_owner_delete" on storage.objects;
create policy "tool_images_owner_delete"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'tool-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
