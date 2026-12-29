alter table public.restaurants
  add column if not exists demo_seeded_at timestamptz;

create or replace function public.seed_demo_restaurant_data(p_restaurant_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_seeded_at timestamptz;
  v_table_01 uuid;
  v_table_02 uuid;
  v_table_04 uuid;
  v_table_05 uuid;
  v_table_07 uuid;
  v_nasi_goreng uuid;
  v_ayam_bakar uuid;
  v_soto_ayam uuid;
  v_es_teh uuid;
  v_kopi_susu uuid;
  v_pisang_goreng uuid;
  v_order_id uuid;
begin
  if not public.can_manage_restaurant(p_restaurant_id)
     or public.restaurant_role(p_restaurant_id) <> 'owner' then
    raise exception 'Only the restaurant owner can load demo data';
  end if;

  select demo_seeded_at into v_seeded_at
  from public.restaurants
  where id = p_restaurant_id;

  if v_seeded_at is not null then
    return jsonb_build_object('already_seeded', true);
  end if;

  insert into public.restaurant_menu_categories (restaurant_id, name)
  values
    (p_restaurant_id, 'Makanan'),
    (p_restaurant_id, 'Minuman'),
    (p_restaurant_id, 'Camilan')
  on conflict (restaurant_id, name) do nothing;

  select id into v_nasi_goreng from public.menu_items
  where restaurant_id = p_restaurant_id and name = 'Nasi Goreng Kampung'
    and archived_at is null order by created_at desc limit 1;
  if v_nasi_goreng is null then
    insert into public.menu_items
      (restaurant_id, name, category, price, description, photo_url)
    values
      (p_restaurant_id, 'Nasi Goreng Kampung', 'Makanan', 28000,
       'Nasi goreng dengan telur, ayam, dan sambal khas.', 'assets/images/nasi-goreng.jpg')
    returning id into v_nasi_goreng;
  end if;

  select id into v_ayam_bakar from public.menu_items
  where restaurant_id = p_restaurant_id and name = 'Ayam Bakar Madu'
    and archived_at is null order by created_at desc limit 1;
  if v_ayam_bakar is null then
    insert into public.menu_items
      (restaurant_id, name, category, price, description, photo_url)
    values
      (p_restaurant_id, 'Ayam Bakar Madu', 'Makanan', 36000,
       'Ayam bakar empuk dengan olesan madu.', 'assets/images/ayam-bakar.jpg')
    returning id into v_ayam_bakar;
  end if;

  select id into v_soto_ayam from public.menu_items
  where restaurant_id = p_restaurant_id and name = 'Soto Ayam Lamongan'
    and archived_at is null order by created_at desc limit 1;
  if v_soto_ayam is null then
    insert into public.menu_items
      (restaurant_id, name, category, price, description, photo_url)
    values
      (p_restaurant_id, 'Soto Ayam Lamongan', 'Makanan', 30000,
       'Soto ayam hangat dengan koya gurih.', 'assets/images/soto-ayam.jpg')
    returning id into v_soto_ayam;
  end if;

  select id into v_es_teh from public.menu_items
  where restaurant_id = p_restaurant_id and name = 'Es Teh Manis'
    and archived_at is null order by created_at desc limit 1;
  if v_es_teh is null then
    insert into public.menu_items
      (restaurant_id, name, category, price, description, photo_url)
    values
      (p_restaurant_id, 'Es Teh Manis', 'Minuman', 6000,
       'Teh pilihan disajikan dingin.', 'assets/images/es-teh.jpg')
    returning id into v_es_teh;
  end if;

  select id into v_kopi_susu from public.menu_items
  where restaurant_id = p_restaurant_id and name = 'Kopi Susu Gula Aren'
    and archived_at is null order by created_at desc limit 1;
  if v_kopi_susu is null then
    insert into public.menu_items
      (restaurant_id, name, category, price, description, photo_url)
    values
      (p_restaurant_id, 'Kopi Susu Gula Aren', 'Minuman', 16000,
       'Kopi susu dengan gula aren asli.', 'assets/images/kopi-susu.jpg')
    returning id into v_kopi_susu;
  end if;

  select id into v_pisang_goreng from public.menu_items
  where restaurant_id = p_restaurant_id and name = 'Pisang Goreng Keju'
    and archived_at is null order by created_at desc limit 1;
  if v_pisang_goreng is null then
    insert into public.menu_items
      (restaurant_id, name, category, price, description, photo_url)
    values
      (p_restaurant_id, 'Pisang Goreng Keju', 'Camilan', 22000,
       'Pisang goreng renyah dengan topping keju.', 'assets/images/pisang-goreng.jpg')
    returning id into v_pisang_goreng;
  end if;

  insert into public.restaurant_tables (restaurant_id, name)
  values (p_restaurant_id, 'Meja 01')
  on conflict (restaurant_id, name) do nothing;
  select id into v_table_01 from public.restaurant_tables
  where restaurant_id = p_restaurant_id and name = 'Meja 01';

  insert into public.restaurant_tables (restaurant_id, name)
  values (p_restaurant_id, 'Meja 02')
  on conflict (restaurant_id, name) do nothing;
  select id into v_table_02 from public.restaurant_tables
  where restaurant_id = p_restaurant_id and name = 'Meja 02';

  insert into public.restaurant_tables (restaurant_id, name)
  values (p_restaurant_id, 'Meja 03')
  on conflict (restaurant_id, name) do nothing;
  insert into public.restaurant_tables (restaurant_id, name)
  values (p_restaurant_id, 'Meja 04')
  on conflict (restaurant_id, name) do nothing;
  select id into v_table_04 from public.restaurant_tables
  where restaurant_id = p_restaurant_id and name = 'Meja 04';

  insert into public.restaurant_tables (restaurant_id, name)
  values (p_restaurant_id, 'Meja 05')
  on conflict (restaurant_id, name) do nothing;
  select id into v_table_05 from public.restaurant_tables
  where restaurant_id = p_restaurant_id and name = 'Meja 05';

  insert into public.restaurant_tables (restaurant_id, name)
  values (p_restaurant_id, 'Meja 06')
  on conflict (restaurant_id, name) do nothing;
  insert into public.restaurant_tables (restaurant_id, name)
  values (p_restaurant_id, 'Meja 07')
  on conflict (restaurant_id, name) do nothing;
  select id into v_table_07 from public.restaurant_tables
  where restaurant_id = p_restaurant_id and name = 'Meja 07';

  insert into public.restaurant_orders
    (restaurant_id, table_id, customer_name, payment_method, status, total, created_at)
  values
    (p_restaurant_id, v_table_04, 'Nadia Putri', 'Tunai', 'awaiting_payment', 44000, now() - interval '3 minutes')
  returning id into v_order_id;
  insert into public.restaurant_order_lines
    (order_id, menu_item_id, item_name, quantity, unit_price)
  values
    (v_order_id, v_nasi_goreng, 'Nasi Goreng Kampung', 1, 28000),
    (v_order_id, v_es_teh, 'Es Teh Manis', 2, 8000);

  insert into public.restaurant_orders
    (restaurant_id, table_id, customer_name, payment_method, status, total, created_at)
  values
    (p_restaurant_id, v_table_02, 'Rizky Pratama', 'QRIS', 'processing', 52000, now() - interval '9 minutes')
  returning id into v_order_id;
  insert into public.restaurant_order_lines
    (order_id, menu_item_id, item_name, quantity, unit_price)
  values
    (v_order_id, v_ayam_bakar, 'Ayam Bakar Madu', 1, 36000),
    (v_order_id, v_es_teh, 'Es Teh Manis', 2, 8000);

  insert into public.restaurant_orders
    (restaurant_id, table_id, customer_name, payment_method, status, total, created_at)
  values
    (p_restaurant_id, v_table_07, 'Dewi Anggraini', 'Tunai', 'ready', 36000, now() - interval '18 minutes')
  returning id into v_order_id;
  insert into public.restaurant_order_lines
    (order_id, menu_item_id, item_name, quantity, unit_price)
  values
    (v_order_id, v_soto_ayam, 'Soto Ayam Lamongan', 1, 30000),
    (v_order_id, v_es_teh, 'Es Teh Manis', 1, 6000);

  insert into public.restaurant_orders
    (restaurant_id, table_id, customer_name, payment_method, status, total, created_at)
  values
    (p_restaurant_id, v_table_01, 'Bima Saputra', 'QRIS', 'delivered', 52000, now() - interval '31 minutes')
  returning id into v_order_id;
  insert into public.restaurant_order_lines
    (order_id, menu_item_id, item_name, quantity, unit_price)
  values
    (v_order_id, v_ayam_bakar, 'Ayam Bakar Madu', 1, 36000),
    (v_order_id, v_kopi_susu, 'Kopi Susu Gula Aren', 1, 16000);

  insert into public.restaurant_orders
    (restaurant_id, table_id, customer_name, payment_method, status, total, created_at)
  values
    (p_restaurant_id, v_table_05, 'Andi Wijaya', 'Tunai', 'delivered', 34000, now() - interval '46 minutes')
  returning id into v_order_id;
  insert into public.restaurant_order_lines
    (order_id, menu_item_id, item_name, quantity, unit_price)
  values
    (v_order_id, v_pisang_goreng, 'Pisang Goreng Keju', 1, 22000),
    (v_order_id, v_es_teh, 'Es Teh Manis', 2, 6000);

  insert into public.restaurant_invitations
    (restaurant_id, email, role, full_name, job_title, shift, invited_by)
  values
    (p_restaurant_id, 'dimas@example.test', 'cashier', 'Dimas Pratama', 'Kasir', 'Pagi', auth.uid()),
    (p_restaurant_id, 'sari@example.test', 'waiter', 'Sari Wulandari', 'Waitress', 'Siang', auth.uid()),
    (p_restaurant_id, 'budi@example.test', 'kitchen', 'Budi Santoso', 'Kitchen', 'Malam', auth.uid())
  on conflict (restaurant_id, email)
    where accepted_at is null and revoked_at is null
    do nothing;

  update public.restaurants
  set demo_seeded_at = now()
  where id = p_restaurant_id;

  return jsonb_build_object(
    'already_seeded', false,
    'menu_items', 6,
    'tables', 7,
    'orders', 5,
    'pending_employee_invites', 3
  );
end;
$$;

revoke all on function public.seed_demo_restaurant_data(uuid)
  from public, anon, authenticated;
grant execute on function public.seed_demo_restaurant_data(uuid) to authenticated;
