create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null default '',
  phone text,
  created_at timestamptz not null default now()
);

create table if not exists public.restaurants (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(btrim(name)) between 1 and 120),
  slug text not null unique,
  phone text,
  address text,
  logo_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.restaurant_members (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  role text not null check (role in ('owner', 'manager', 'cashier', 'kitchen', 'waiter')),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (restaurant_id, user_id)
);

create index if not exists restaurant_members_user_active_idx
  on public.restaurant_members (user_id, active);

create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name)
  values (
    new.id,
    coalesce(nullif(btrim(new.raw_user_meta_data ->> 'full_name'), ''), '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_auth_user();

create or replace function public.is_active_restaurant_member(p_restaurant_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.restaurant_members as member
    where member.restaurant_id = p_restaurant_id
      and member.user_id = auth.uid()
      and member.active
  );
$$;

create or replace function public.is_restaurant_owner(p_restaurant_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.restaurant_members as member
    where member.restaurant_id = p_restaurant_id
      and member.user_id = auth.uid()
      and member.role = 'owner'
      and member.active
  );
$$;

create or replace function public.create_restaurant_for_current_user(
  p_name text,
  p_phone text default null,
  p_address text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text := nullif(btrim(p_name), '');
  v_restaurant_id uuid;
begin
  if auth.uid() is null then
    raise exception 'Authentication is required';
  end if;

  if v_name is null or length(v_name) > 120 then
    raise exception 'Restaurant name must be between 1 and 120 characters';
  end if;

  insert into public.restaurants (name, slug, phone, address)
  values (
    v_name,
    lower(regexp_replace(v_name, '[^a-zA-Z0-9]+', '-', 'g'))
      || '-' || substr(gen_random_uuid()::text, 1, 8),
    nullif(btrim(p_phone), ''),
    nullif(btrim(p_address), '')
  )
  returning id into v_restaurant_id;

  insert into public.restaurant_members (restaurant_id, user_id, role)
  values (v_restaurant_id, auth.uid(), 'owner');

  return v_restaurant_id;
end;
$$;

revoke all on function public.handle_new_auth_user() from public, anon, authenticated;
revoke all on function public.is_active_restaurant_member(uuid) from public, anon, authenticated;
revoke all on function public.is_restaurant_owner(uuid) from public, anon, authenticated;
revoke all on function public.create_restaurant_for_current_user(text, text, text)
  from public, anon, authenticated;
grant execute on function public.is_active_restaurant_member(uuid) to authenticated;
grant execute on function public.is_restaurant_owner(uuid) to authenticated;
grant execute on function public.create_restaurant_for_current_user(text, text, text)
  to authenticated;

alter table public.profiles enable row level security;
alter table public.restaurants enable row level security;
alter table public.restaurant_members enable row level security;

revoke all on public.profiles, public.restaurants, public.restaurant_members
  from anon, authenticated;
grant select, update on public.profiles to authenticated;
grant select, update on public.restaurants to authenticated;
grant select on public.restaurant_members to authenticated;

drop policy if exists "Users can view their own profile" on public.profiles;
create policy "Users can view their own profile"
  on public.profiles for select to authenticated
  using (id = auth.uid());

drop policy if exists "Users can update their own profile" on public.profiles;
create policy "Users can update their own profile"
  on public.profiles for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

drop policy if exists "Members can view their restaurants" on public.restaurants;
create policy "Members can view their restaurants"
  on public.restaurants for select to authenticated
  using (public.is_active_restaurant_member(id));

drop policy if exists "Owners can update their restaurants" on public.restaurants;
create policy "Owners can update their restaurants"
  on public.restaurants for update to authenticated
  using (public.is_restaurant_owner(id))
  with check (public.is_restaurant_owner(id));

drop policy if exists "Members can view restaurant memberships" on public.restaurant_members;
create policy "Members can view restaurant memberships"
  on public.restaurant_members for select to authenticated
  using (
    user_id = auth.uid()
    or public.is_active_restaurant_member(restaurant_id)
  );
