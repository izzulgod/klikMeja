create extension if not exists pgcrypto;

create table if not exists public.menu_items (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  name text not null check (length(btrim(name)) between 1 and 120),
  category text not null default 'Makanan',
  price bigint not null check (price > 0),
  description text not null default '',
  photo_url text,
  available boolean not null default true,
  archived_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists menu_items_restaurant_idx
  on public.menu_items(restaurant_id) where archived_at is null;

create table if not exists public.restaurant_menu_categories (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  name text not null check (length(btrim(name)) between 1 and 60),
  created_at timestamptz not null default now(),
  unique (restaurant_id, name)
);

create table if not exists public.restaurant_tables (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  name text not null check (length(btrim(name)) between 1 and 80),
  qr_token uuid not null unique default gen_random_uuid(),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (restaurant_id, name)
);

create table if not exists public.employee_details (
  member_id uuid primary key references public.restaurant_members(id) on delete cascade,
  full_name text not null default '',
  email text,
  phone text,
  job_title text not null default '',
  shift text not null default '',
  updated_at timestamptz not null default now()
);

create table if not exists public.restaurant_invitations (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  email text not null check (email = lower(btrim(email))),
  role text not null check (role in ('manager', 'cashier', 'kitchen', 'waiter')),
  full_name text not null default '',
  phone text,
  job_title text not null default '',
  shift text not null default '',
  invited_by uuid not null references auth.users(id),
  accepted_by uuid references auth.users(id),
  accepted_at timestamptz,
  revoked_at timestamptz,
  created_at timestamptz not null default now()
);
create unique index if not exists restaurant_invitations_pending_idx
  on public.restaurant_invitations(restaurant_id, email)
  where accepted_at is null and revoked_at is null;

create table if not exists public.restaurant_orders (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  table_id uuid references public.restaurant_tables(id) on delete set null,
  order_number bigint generated always as identity,
  customer_name text not null default 'Pelanggan',
  payment_method text not null default 'Tunai',
  status text not null default 'awaiting_payment'
    check (status in ('awaiting_payment', 'waiting_queue', 'processing', 'ready', 'delivered', 'cancelled')),
  total bigint not null default 0 check (total >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists restaurant_orders_restaurant_created_idx
  on public.restaurant_orders(restaurant_id, created_at desc);

create table if not exists public.restaurant_order_lines (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.restaurant_orders(id) on delete cascade,
  menu_item_id uuid references public.menu_items(id) on delete set null,
  item_name text not null,
  quantity integer not null check (quantity > 0),
  unit_price bigint not null check (unit_price >= 0)
);
create index if not exists restaurant_order_lines_order_idx
  on public.restaurant_order_lines(order_id);

create or replace function public.restaurant_role(p_restaurant_id uuid)
returns text
language sql stable security definer
set search_path = ''
as $$
  select member.role from public.restaurant_members member
  where member.restaurant_id = p_restaurant_id
    and member.user_id = auth.uid() and member.active
  limit 1
$$;

create or replace function public.can_manage_restaurant(p_restaurant_id uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select coalesce(public.restaurant_role(p_restaurant_id) in ('owner', 'manager'), false)
$$;

create or replace function public.can_work_orders(p_restaurant_id uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select coalesce(public.restaurant_role(p_restaurant_id) in
    ('owner', 'manager', 'cashier', 'kitchen', 'waiter'), false)
$$;

revoke all on function public.restaurant_role(uuid) from public, anon, authenticated;
revoke all on function public.can_manage_restaurant(uuid) from public, anon, authenticated;
revoke all on function public.can_work_orders(uuid) from public, anon, authenticated;
grant execute on function public.restaurant_role(uuid),
  public.can_manage_restaurant(uuid), public.can_work_orders(uuid) to authenticated;

create or replace function public.invite_restaurant_employee(
  p_restaurant_id uuid, p_email text, p_full_name text, p_phone text,
  p_role text, p_job_title text, p_shift text
)
returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare v_invitation uuid;
begin
  if not public.can_manage_restaurant(p_restaurant_id) then
    raise exception 'Only an owner or manager can invite employees';
  end if;
  if p_role not in ('manager', 'cashier', 'kitchen', 'waiter') then
    raise exception 'Invalid employee role';
  end if;
  if p_role = 'manager' and public.restaurant_role(p_restaurant_id) <> 'owner' then
    raise exception 'Only an owner can grant manager access';
  end if;
  if nullif(lower(btrim(p_email)), '') is null then
    raise exception 'Email is required';
  end if;
  insert into public.restaurant_invitations
    (restaurant_id, email, full_name, phone, role, job_title, shift, invited_by)
  values
    (p_restaurant_id, lower(btrim(p_email)), btrim(p_full_name), nullif(btrim(p_phone), ''),
     p_role, btrim(p_job_title), btrim(p_shift), auth.uid())
  on conflict (restaurant_id, email)
    where accepted_at is null and revoked_at is null
  do update set full_name = excluded.full_name, phone = excluded.phone,
    role = excluded.role, job_title = excluded.job_title, shift = excluded.shift,
    invited_by = excluded.invited_by, created_at = now()
  returning id into v_invitation;
  return v_invitation;
end;
$$;

create or replace function public.accept_restaurant_invitations()
returns integer
language plpgsql security definer
set search_path = ''
as $$
declare v_count integer;
v_email text;
begin
  select lower(email) into v_email from auth.users
  where id = auth.uid() and email_confirmed_at is not null;
  if v_email is null then raise exception 'A verified signed-in email is required'; end if;
  with pending as (
    select * from public.restaurant_invitations
    where email = v_email
      and accepted_at is null and revoked_at is null
    for update
  ), memberships as (
    insert into public.restaurant_members(restaurant_id, user_id, role, active)
    select restaurant_id, auth.uid(), role, true from pending
    on conflict (restaurant_id, user_id) do update
      set role = excluded.role, active = true
    returning id, restaurant_id
  ), details as (
    insert into public.employee_details(member_id, full_name, email, phone, job_title, shift)
    select m.id, p.full_name, p.email, p.phone, p.job_title, p.shift
    from memberships m join pending p using (restaurant_id)
    on conflict (member_id) do update set
      full_name = excluded.full_name, email = excluded.email, phone = excluded.phone,
      job_title = excluded.job_title, shift = excluded.shift,
      updated_at = now()
  )
  update public.restaurant_invitations i set accepted_by = auth.uid(),
    accepted_at = now()
  where i.id in (select id from pending);
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

create or replace function public.change_order_status(p_order_id uuid, p_status text)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare v_restaurant uuid; v_previous text;
begin
  select restaurant_id, status into v_restaurant, v_previous
  from public.restaurant_orders where id = p_order_id for update;
  if v_restaurant is null or not public.can_work_orders(v_restaurant) then
    raise exception 'Order not found or access denied';
  end if;
  if p_status not in ('awaiting_payment', 'waiting_queue', 'processing', 'ready', 'delivered', 'cancelled') then
    raise exception 'Invalid order status';
  end if;
  if p_status <> v_previous and not (
    (v_previous = 'awaiting_payment' and p_status = 'waiting_queue') or
    (v_previous = 'waiting_queue' and p_status = 'processing') or
    (v_previous = 'processing' and p_status = 'ready') or
    (v_previous = 'ready' and p_status = 'delivered') or
    (p_status = 'cancelled' and v_previous not in ('delivered', 'cancelled'))
  ) then raise exception 'Invalid order status transition'; end if;
  update public.restaurant_orders set status = p_status, updated_at = now()
  where id = p_order_id;
end;
$$;

create or replace function public.manage_restaurant_member(
  p_member_id uuid, p_action text, p_role text default null,
  p_full_name text default null, p_phone text default null,
  p_job_title text default null, p_shift text default null
)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare v_restaurant uuid; v_target_role text;
begin
  select restaurant_id, role into v_restaurant, v_target_role
  from public.restaurant_members where id = p_member_id;
  if v_restaurant is null or not public.can_manage_restaurant(v_restaurant) then
    raise exception 'Employee not found or access denied';
  end if;
  if v_target_role = 'owner' then raise exception 'Owner access cannot be changed here'; end if;
  if v_target_role = 'manager' and public.restaurant_role(v_restaurant) <> 'owner' then
    raise exception 'Only an owner can manage manager access';
  end if;
  if p_action = 'remove' then
    delete from public.restaurant_members where id = p_member_id;
    return;
  elsif p_action in ('deactivate', 'reactivate') then
    update public.restaurant_members set active = (p_action = 'reactivate')
    where id = p_member_id;
  elsif p_action = 'update' then
    if p_role not in ('manager', 'cashier', 'kitchen', 'waiter') then
      raise exception 'Invalid employee role';
    end if;
    if p_role = 'manager' and public.restaurant_role(v_restaurant) <> 'owner' then
      raise exception 'Only an owner can grant manager access';
    end if;
    update public.restaurant_members set role = p_role where id = p_member_id;
  else
    raise exception 'Invalid employee action';
  end if;
  if p_action = 'update' then
    insert into public.employee_details(member_id, full_name, email, phone, job_title, shift)
    values (p_member_id, coalesce(p_full_name, ''),
      (select email from public.restaurant_members m
        join auth.users u on u.id = m.user_id where m.id = p_member_id),
      p_phone,
      coalesce(p_job_title, ''), coalesce(p_shift, ''))
    on conflict (member_id) do update set
      full_name = excluded.full_name, email = excluded.email, phone = excluded.phone,
      job_title = excluded.job_title, shift = excluded.shift, updated_at = now();
  end if;
end;
$$;

create or replace function public.revoke_restaurant_invitation(p_invitation_id uuid)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare v_restaurant uuid;
begin
  select restaurant_id into v_restaurant from public.restaurant_invitations
  where id = p_invitation_id and accepted_at is null and revoked_at is null;
  if v_restaurant is null or not public.can_manage_restaurant(v_restaurant) then
    raise exception 'Invitation not found or access denied';
  end if;
  update public.restaurant_invitations set revoked_at = now()
  where id = p_invitation_id;
end;
$$;

create or replace function public.restaurant_report(p_since timestamptz)
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare v_restaurant uuid; v_data jsonb;
begin
  select restaurant_id into v_restaurant from public.restaurant_members
  where user_id = auth.uid() and active and role in ('owner', 'manager')
  order by created_at limit 1;
  if v_restaurant is null then raise exception 'Owner or manager access required'; end if;
  select jsonb_build_object(
    'sales', coalesce(sum(total) filter (
      where status in ('waiting_queue', 'processing', 'ready', 'delivered')
    ), 0),
    'orders', count(*) filter (where status <> 'cancelled'),
    'top_items', coalesce((
      select jsonb_agg(jsonb_build_object('name', ranked.item_name, 'quantity', ranked.quantity))
      from (
        select line.item_name, sum(line.quantity)::bigint quantity
        from public.restaurant_order_lines line
        join public.restaurant_orders ord on ord.id = line.order_id
        where ord.restaurant_id = v_restaurant and ord.created_at >= p_since
          and ord.status in ('waiting_queue', 'processing', 'ready', 'delivered')
        group by line.item_name order by sum(line.quantity) desc limit 5
      ) ranked
    ), '[]'::jsonb)
  ) into v_data
  from public.restaurant_orders
  where restaurant_id = v_restaurant and created_at >= p_since;
  return v_data;
end;
$$;

revoke all on function public.invite_restaurant_employee(uuid,text,text,text,text,text,text)
  from public, anon, authenticated;
revoke all on function public.accept_restaurant_invitations() from public, anon, authenticated;
revoke all on function public.change_order_status(uuid,text) from public, anon, authenticated;
revoke all on function public.manage_restaurant_member(uuid,text,text,text,text,text,text)
  from public, anon, authenticated;
revoke all on function public.revoke_restaurant_invitation(uuid) from public, anon, authenticated;
revoke all on function public.restaurant_report(timestamptz) from public, anon, authenticated;
grant execute on function public.invite_restaurant_employee(uuid,text,text,text,text,text,text),
  public.accept_restaurant_invitations(), public.change_order_status(uuid,text),
  public.manage_restaurant_member(uuid,text,text,text,text,text,text),
  public.revoke_restaurant_invitation(uuid),
  public.restaurant_report(timestamptz) to authenticated;

alter table public.menu_items enable row level security;
alter table public.restaurant_menu_categories enable row level security;
alter table public.restaurant_tables enable row level security;
alter table public.employee_details enable row level security;
alter table public.restaurant_invitations enable row level security;
alter table public.restaurant_orders enable row level security;
alter table public.restaurant_order_lines enable row level security;

revoke all on public.menu_items, public.restaurant_tables, public.employee_details,
  public.restaurant_invitations, public.restaurant_orders, public.restaurant_order_lines,
  public.restaurant_menu_categories
  from anon, authenticated;
grant select, insert, update, delete on public.menu_items, public.restaurant_tables to authenticated;
grant select, insert, update, delete on public.restaurant_menu_categories to authenticated;
grant select on public.employee_details to authenticated;
grant select on public.restaurant_orders to authenticated;
grant select on public.restaurant_order_lines to authenticated;

create policy "Members read active menu" on public.menu_items for select to authenticated
  using (public.is_active_restaurant_member(restaurant_id));
create policy "Managers manage menu" on public.menu_items for all to authenticated
  using (public.can_manage_restaurant(restaurant_id))
  with check (public.can_manage_restaurant(restaurant_id));
create policy "Members read menu categories" on public.restaurant_menu_categories
  for select to authenticated
  using (public.is_active_restaurant_member(restaurant_id));
create policy "Managers manage menu categories" on public.restaurant_menu_categories
  for all to authenticated
  using (public.can_manage_restaurant(restaurant_id))
  with check (public.can_manage_restaurant(restaurant_id));
create policy "Members read restaurant tables" on public.restaurant_tables for select to authenticated
  using (public.is_active_restaurant_member(restaurant_id));
create policy "Managers manage restaurant tables" on public.restaurant_tables for all to authenticated
  using (public.can_manage_restaurant(restaurant_id))
  with check (public.can_manage_restaurant(restaurant_id));
create policy "Members read employee details" on public.employee_details for select to authenticated
  using (exists (select 1 from public.restaurant_members m
    where m.id = member_id and public.is_active_restaurant_member(m.restaurant_id)));
grant select on public.restaurant_invitations to authenticated;
create policy "Managers read invitations" on public.restaurant_invitations for select to authenticated
  using (public.can_manage_restaurant(restaurant_id));
create policy "Owners and managers update restaurant profile"
  on public.restaurants for update to authenticated
  using (public.can_manage_restaurant(id))
  with check (public.can_manage_restaurant(id));
create policy "Members read orders" on public.restaurant_orders for select to authenticated
  using (public.can_work_orders(restaurant_id));
create policy "Members insert orders" on public.restaurant_orders for insert to authenticated
  with check (public.can_work_orders(restaurant_id));
create policy "Members update orders" on public.restaurant_orders for update to authenticated
  using (public.can_work_orders(restaurant_id)) with check (public.can_work_orders(restaurant_id));
create policy "Members read order lines" on public.restaurant_order_lines for select to authenticated
  using (exists (select 1 from public.restaurant_orders o
    where o.id = order_id and public.can_work_orders(o.restaurant_id)));

insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
values ('restaurant-media', 'restaurant-media', true, 2097152, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public = true, file_size_limit = 2097152,
  allowed_mime_types = array['image/jpeg','image/png','image/webp'];
create policy "Restaurant media public read" on storage.objects for select to public
  using (bucket_id = 'restaurant-media');
create policy "Managers upload restaurant media" on storage.objects for insert to authenticated
  with check (bucket_id = 'restaurant-media' and
    public.can_manage_restaurant((storage.foldername(name))[1]::uuid));
create policy "Managers update restaurant media" on storage.objects for update to authenticated
  using (bucket_id = 'restaurant-media' and
    public.can_manage_restaurant((storage.foldername(name))[1]::uuid))
  with check (bucket_id = 'restaurant-media' and
    public.can_manage_restaurant((storage.foldername(name))[1]::uuid));
create policy "Managers delete restaurant media" on storage.objects for delete to authenticated
  using (bucket_id = 'restaurant-media' and
    public.can_manage_restaurant((storage.foldername(name))[1]::uuid));

do $$
begin
  if not exists (select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public'
      and tablename = 'restaurant_orders') then
    alter publication supabase_realtime add table public.restaurant_orders;
  end if;
  if not exists (select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public'
      and tablename = 'restaurant_order_lines') then
    alter publication supabase_realtime add table public.restaurant_order_lines;
  end if;
end $$;
