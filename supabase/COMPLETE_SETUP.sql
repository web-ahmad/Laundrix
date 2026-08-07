-- ============================================================================
--  LaundryPro AI — COMPLETE DATABASE SETUP  (ek hi file)
-- ============================================================================
--
--  Ye file 0001 se 0014 tak ki saari migrations ka FINAL nateeja hai, ek jagah.
--  Alag alag migrations chalane ki zaroorat nahi — sirf ye chala dein.
--
--  ✔ Khali database pe bhi chalti hai
--  ✔ Aap ke mojooda database pe bhi (kuch kharab nahi karti)
--  ✔ Dobara chalane se bhi kuch nahi bigarta (idempotent)
--
--  Aakhir mein ek Super Admin aur ek Business Owner ka account bhi ban jata hai.
--
--  ⚠️  DEFAULT PASSWORDS — pehle login ke baad FAURAN badal dein:
--        Super Admin :  superadmin@laundrypro.com  /  Admin@12345
--        Owner       :  owner@laundrypro.com       /  Owner@12345
--
--  Chalane ka tareeqa:
--    Supabase Dashboard → SQL Editor → New query → poori file paste → Run
-- ============================================================================


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 0 — EXTENSIONS
-- ════════════════════════════════════════════════════════════════════════════

-- Supabase apni extensions `extensions` schema mein rakhta hai. Agar pgcrypto
-- pehle se kahin bhi mojood ho to `if not exists` is line ko chhorh deta hai.
create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 1 — CORE TABLES  (tenancy ki buniyad)
-- ════════════════════════════════════════════════════════════════════════════

-- ── businesses ──────────────────────────────────────────────────────────────
create table if not exists public.businesses (
  id                 uuid primary key default gen_random_uuid(),
  name               text not null,
  legal_name         text,
  phone              text,
  email              text,
  address            text,
  logo_url           text,
  currency           text not null default 'PKR',
  tax_percent        numeric(5,2) not null default 0,
  tax_label          text not null default 'Tax',
  tax_inclusive      boolean not null default false,
  discount_silver    numeric(5,2) not null default 0,
  discount_gold      numeric(5,2) not null default 5,
  discount_platinum  numeric(5,2) not null default 10,
  invoice_footer     text,
  receipt_footer     text,
  owner_id           uuid,
  is_active          boolean not null default true,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

-- Purane database ke liye jin mein ye columns na hon
alter table public.businesses
  add column if not exists tax_label         text not null default 'Tax',
  add column if not exists tax_inclusive     boolean not null default false,
  add column if not exists discount_silver   numeric(5,2) not null default 0,
  add column if not exists discount_gold     numeric(5,2) not null default 5,
  add column if not exists discount_platinum numeric(5,2) not null default 10,
  add column if not exists invoice_footer    text,
  add column if not exists receipt_footer    text,
  add column if not exists is_active         boolean not null default true;


-- ── branches ────────────────────────────────────────────────────────────────
create table if not exists public.branches (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now()
);

alter table public.branches
  add column if not exists business_id      uuid,
  add column if not exists name             text,
  add column if not exists branch_code      text,
  add column if not exists address          text,
  add column if not exists city             text,
  add column if not exists state            text,
  add column if not exists postal_code      text,
  add column if not exists phone            text,
  add column if not exists whatsapp         text,
  add column if not exists email            text,
  add column if not exists is_franchise     boolean not null default false,
  add column if not exists manager_id       uuid,
  add column if not exists status           text not null default 'active',
  add column if not exists business_hours   jsonb,
  add column if not exists images           text[] not null default '{}',
  add column if not exists latitude         double precision,
  add column if not exists longitude        double precision,
  add column if not exists google_place_id  text,
  add column if not exists updated_at       timestamptz not null default now();


-- ── users  (staff + customers ka login profile) ─────────────────────────────
create table if not exists public.users (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now()
);

alter table public.users
  add column if not exists auth_uid          uuid,
  add column if not exists email             text,
  add column if not exists name              text,
  add column if not exists phone             text,
  add column if not exists avatar_url        text,
  add column if not exists role              text not null default 'customer',
  add column if not exists business_id       uuid,
  add column if not exists branch_id         uuid,
  add column if not exists is_active         boolean not null default true,
  add column if not exists employment_type   text not null default 'salary',
  add column if not exists monthly_salary    numeric(12,2) not null default 0,
  add column if not exists joining_date      date,
  add column if not exists cnic              text,
  add column if not exists emergency_contact text,
  add column if not exists bank_account      text;

create unique index if not exists users_auth_uid_uniq
  on public.users (auth_uid) where auth_uid is not null;


-- ── customers ───────────────────────────────────────────────────────────────
create table if not exists public.customers (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now()
);

alter table public.customers
  add column if not exists business_id           uuid,
  add column if not exists default_branch_id     uuid,
  add column if not exists auth_uid              uuid,
  add column if not exists name                  text,
  add column if not exists phone                 text,
  add column if not exists whatsapp              text,
  add column if not exists email                 text,
  add column if not exists address               text,
  add column if not exists google_maps_location  text,
  add column if not exists current_latitude      double precision,
  add column if not exists current_longitude     double precision,
  add column if not exists avatar_url            text,
  add column if not exists notes                 text,
  add column if not exists preferred_services    text[] default '{}',
  add column if not exists loyalty_points        integer not null default 0,
  add column if not exists membership_tier       text not null default 'silver',
  add column if not exists total_spending        numeric(12,2) not null default 0,
  add column if not exists outstanding_balance   numeric(12,2) not null default 0,
  add column if not exists referral_code         text,
  add column if not exists total_orders          integer not null default 0,
  add column if not exists last_order_date       timestamptz,
  add column if not exists source                text default 'walk_in',
  add column if not exists created_by            uuid,
  add column if not exists updated_at            timestamptz not null default now();

create index if not exists customers_auth_uid_idx on public.customers (auth_uid);


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 2 — business_id / branch_id ko UUID banana
--  (purane database mein ye 'biz_1' jaisi text values ho sakti hain)
-- ════════════════════════════════════════════════════════════════════════════

-- Default tenant rows — purani text values inhi pe migrate hoti hain
insert into public.businesses (id, name, currency)
values ('00000000-0000-0000-0000-000000000001', 'My Laundry', 'PKR')
on conflict (id) do nothing;

insert into public.branches (id, business_id, name, branch_code, address, phone)
values ('00000000-0000-0000-0000-000000000101',
        '00000000-0000-0000-0000-000000000001',
        'Main Branch', 'BR-001', '-', '-')
on conflict (id) do nothing;

do $$
declare
  t          text;
  col        text;
  coltype    text;
  default_id uuid;
begin
  foreach t in array array['users','orders','customers','employees','services',
                           'inventory','expenses','branches']
  loop
    if to_regclass('public.' || t) is null then continue; end if;

    foreach col in array array['business_id','branch_id']
    loop
      -- branches ka apna branch_id nahi hota
      if t = 'branches' and col = 'branch_id' then continue; end if;

      select data_type into coltype
      from information_schema.columns
      where table_schema = 'public' and table_name = t and column_name = col;

      if coltype is null then
        execute format('alter table public.%I add column %I uuid', t, col);
        coltype := 'uuid';
      end if;

      default_id := case when col = 'business_id'
                    then '00000000-0000-0000-0000-000000000001'::uuid
                    else '00000000-0000-0000-0000-000000000101'::uuid end;

      if coltype <> 'uuid' then
        -- DEFAULT text hai; Postgres usay khud uuid mein cast nahi kar sakta
        execute format('alter table public.%I alter column %I drop default', t, col);

        execute format(
          'update public.%I set %I = %L where %I is null or %I !~ '
          '''^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$''',
          t, col, default_id::text, col, col);

        execute format(
          'alter table public.%I alter column %I type uuid using %I::uuid', t, col, col);
      end if;

      execute format('alter table public.%I alter column %I drop default', t, col);
      execute format('update public.%I set %I = %L where %I is null',
                     t, col, default_id, col);
    end loop;
  end loop;
end $$;


-- Foreign keys
alter table public.branches drop constraint if exists branches_business_fk;
alter table public.branches add constraint branches_business_fk
  foreign key (business_id) references public.businesses(id) on delete cascade;

do $$
declare t text;
begin
  foreach t in array array['users','customers','services','inventory','expenses']
  loop
    if to_regclass('public.' || t) is null then continue; end if;
    execute format('alter table public.%I drop constraint if exists %I', t, t || '_business_fk');
    execute format('alter table public.%I add constraint %I foreign key (business_id)
                    references public.businesses(id) on delete cascade', t, t || '_business_fk');
    execute format('alter table public.%I drop constraint if exists %I', t, t || '_branch_fk');
    execute format('alter table public.%I add constraint %I foreign key (branch_id)
                    references public.branches(id) on delete set null', t, t || '_branch_fk');
    execute format('create index if not exists %I on public.%I (business_id)', t || '_business_idx', t);
    execute format('create index if not exists %I on public.%I (branch_id)',   t || '_branch_idx',   t);
  end loop;
end $$;


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 3 — HELPER FUNCTIONS
--  (RLS policies inhi par khari hain — tables ke baad, policies se pehle)
-- ════════════════════════════════════════════════════════════════════════════

create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create or replace function public.current_business_id()
returns uuid language sql stable security definer set search_path = public as $$
  select business_id from public.users where auth_uid = auth.uid() limit 1;
$$;

create or replace function public.current_branch_id()
returns uuid language sql stable security definer set search_path = public as $$
  select branch_id from public.users where auth_uid = auth.uid() limit 1;
$$;

create or replace function public.current_role_key()
returns text language sql stable security definer set search_path = public as $$
  select role from public.users where auth_uid = auth.uid() limit 1;
$$;

create or replace function public.can_see_whole_business()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(public.current_role_key() in
    ('super_admin', 'business_owner', 'branch_manager'), false);
$$;

create or replace function public.current_customer_id()
returns uuid language sql stable security definer set search_path = public as $$
  select id from public.customers where auth_uid = auth.uid() limit 1;
$$;


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 4 — ORDERS
-- ════════════════════════════════════════════════════════════════════════════

create table if not exists public.orders (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now()
);

alter table public.orders
  add column if not exists order_number           text,
  add column if not exists business_id            uuid,
  add column if not exists branch_id              uuid,
  add column if not exists customer_id            uuid,
  add column if not exists customer_name          text,
  add column if not exists customer_phone         text,
  add column if not exists status                 text not null default 'pending',
  add column if not exists priority               text not null default 'normal',
  add column if not exists service_type           text,
  add column if not exists subtotal               numeric(12,2) not null default 0,
  add column if not exists discount               numeric(12,2) not null default 0,
  add column if not exists manual_discount        numeric(12,2) not null default 0,
  add column if not exists coupon_discount        numeric(12,2) not null default 0,
  add column if not exists membership_discount    numeric(12,2) not null default 0,
  add column if not exists coupon_code            text,
  add column if not exists coupon_id              uuid,
  add column if not exists tax                    numeric(12,2) not null default 0,
  add column if not exists tax_percent            numeric(5,2)  not null default 0,
  add column if not exists total_amount           numeric(12,2) not null default 0,
  add column if not exists paid_amount            numeric(12,2) not null default 0,
  add column if not exists outstanding_amount     numeric(12,2) not null default 0,
  add column if not exists notes                  text,
  add column if not exists special_instructions   text,
  add column if not exists pickup_date            timestamptz,
  add column if not exists pickup_slot            text,
  add column if not exists pickup_address         text,
  add column if not exists delivery_date          timestamptz,
  add column if not exists delivery_time          text,
  add column if not exists delivery_address       text,
  add column if not exists estimated_completion   timestamptz,
  add column if not exists assigned_staff_id      uuid,
  add column if not exists assigned_staff_name    text,
  add column if not exists qr_code                text,
  add column if not exists barcode_data           text,
  add column if not exists customer_signature_url text,
  add column if not exists status_history         jsonb not null default '[]',
  add column if not exists is_online_order        boolean not null default false,
  add column if not exists customer_rating        integer,
  add column if not exists customer_review        text,
  add column if not exists rated_at               timestamptz,
  add column if not exists created_by             uuid,
  add column if not exists updated_at             timestamptz not null default now();

create index if not exists orders_business_idx on public.orders (business_id);
create index if not exists orders_branch_idx   on public.orders (branch_id);
create index if not exists orders_customer_idx on public.orders (customer_id);

-- Orders SECTION 2 ke uuid-migration ke baad banti hai (fresh DB par), is liye
-- us ke foreign keys yahan lagte hain.
do $$
begin
  update public.orders
  set business_id = '00000000-0000-0000-0000-000000000001'
  where business_id is null;

  alter table public.orders drop constraint if exists orders_business_fk;
  alter table public.orders add constraint orders_business_fk
    foreign key (business_id) references public.businesses(id) on delete cascade;

  alter table public.orders drop constraint if exists orders_branch_fk;
  alter table public.orders add constraint orders_branch_fk
    foreign key (branch_id) references public.branches(id) on delete set null;

  alter table public.orders drop constraint if exists orders_customer_fk;
  alter table public.orders add constraint orders_customer_fk
    foreign key (customer_id) references public.customers(id) on delete set null;
exception when others then
  raise notice 'Orders foreign keys skip: %', sqlerrm;
end $$;


create table if not exists public.order_garments (
  id                uuid primary key default gen_random_uuid(),
  order_id          uuid not null references public.orders(id) on delete cascade,
  category          text,
  service_type      text,
  quantity          numeric(10,2) not null default 1,
  unit_price        numeric(12,2) not null default 0,
  total_price       numeric(12,2) not null default 0,
  before_photo_url  text,
  after_photo_url   text,
  damage_notes      text,
  has_damage        boolean not null default false,
  created_at        timestamptz not null default now()
);

create index if not exists order_garments_order_idx
  on public.order_garments (order_id);


create table if not exists public.order_payments (
  id          uuid primary key default gen_random_uuid(),
  order_id    uuid not null references public.orders(id) on delete cascade,
  business_id uuid references public.businesses(id) on delete cascade,
  branch_id   uuid references public.branches(id) on delete set null,
  method      text not null,
  amount      numeric(12,2) not null,
  reference   text,
  received_by uuid references public.users(id) on delete set null,
  paid_at     timestamptz not null default now(),
  created_at  timestamptz not null default now()
);

create index if not exists order_payments_order_idx
  on public.order_payments (order_id);


-- ── Coupons ─────────────────────────────────────────────────────────────────
create table if not exists public.coupons (
  id                 uuid primary key default gen_random_uuid(),
  business_id        uuid not null references public.businesses(id) on delete cascade,
  branch_id          uuid references public.branches(id) on delete cascade,
  code               text not null,
  description        text,
  discount_type      text not null default 'percent'
                       check (discount_type in ('percent', 'fixed')),
  value              numeric(10,2) not null default 0,
  min_order_total    numeric(10,2) not null default 0,
  max_discount       numeric(10,2),
  valid_from         timestamptz,
  valid_until        timestamptz,
  usage_limit        integer,
  used_count         integer not null default 0,
  per_customer_limit integer,
  is_active          boolean not null default true,
  created_at         timestamptz not null default now()
);

create unique index if not exists coupons_business_code_uniq
  on public.coupons (business_id, upper(code));

create table if not exists public.coupon_redemptions (
  id          uuid primary key default gen_random_uuid(),
  coupon_id   uuid not null references public.coupons(id) on delete cascade,
  order_id    uuid references public.orders(id) on delete set null,
  customer_id uuid references public.customers(id) on delete set null,
  amount      numeric(10,2) not null default 0,
  created_at  timestamptz not null default now()
);

alter table public.orders drop constraint if exists orders_coupon_fk;
alter table public.orders add constraint orders_coupon_fk
  foreign key (coupon_id) references public.coupons(id) on delete set null;


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 5 — CATALOGUE  (services aur pricing)
-- ════════════════════════════════════════════════════════════════════════════

create table if not exists public.services (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now()
);

alter table public.services
  add column if not exists business_id uuid,
  add column if not exists branch_id   uuid references public.branches(id) on delete cascade,
  add column if not exists name        text,
  add column if not exists category    text,
  add column if not exists price       numeric(12,2) not null default 0,
  add column if not exists is_active   boolean not null default true;

create index if not exists services_branch_idx on public.services (branch_id);


create table if not exists public.service_categories (
  id          uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  name        text not null,
  icon        text,
  sort_order  int default 0,
  is_active   boolean default true,
  created_at  timestamptz not null default now()
);

create table if not exists public.items (
  id          uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  name        text not null,
  unit        text default 'piece' check (unit in ('piece', 'kg')),
  image_url   text,
  is_active   boolean default true,
  created_at  timestamptz not null default now()
);

-- Item ek garment hai (Shirt, Pant) jo kisi service category se juda hota hai.
alter table public.items
  add column if not exists category_id uuid references public.service_categories(id) on delete cascade,
  add column if not exists icon        text;

create index if not exists items_category_idx on public.items (category_id);


create table if not exists public.branch_prices (
  id               uuid primary key default gen_random_uuid(),
  branch_id        uuid not null references public.branches(id) on delete cascade,
  category_id      uuid references public.service_categories(id) on delete cascade,
  item_id          uuid not null references public.items(id) on delete cascade,
  price            numeric(10,2) not null default 0,
  express_price    numeric(10,2) default 0,
  turnaround_hours int default 48,
  is_available     boolean default true,
  created_at       timestamptz not null default now()
);

-- category_id ab item se derive hoti hai, is liye NOT NULL nahi rehni chahiye.
alter table public.branch_prices alter column category_id drop not null;

-- Ek branch mein ek item ki ek hi qeemat.
drop index if exists public.branch_prices_branch_category_item_key;
create unique index if not exists branch_prices_branch_item_uniq
  on public.branch_prices (branch_id, item_id);


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 6 — INVENTORY, SUPPLIERS, PURCHASE ORDERS
-- ════════════════════════════════════════════════════════════════════════════

create table if not exists public.suppliers (
  id              uuid primary key default gen_random_uuid(),
  business_id     uuid not null references public.businesses(id) on delete cascade,
  name            text not null,
  contact_person  text,
  phone           text,
  whatsapp        text,
  email           text,
  address         text,
  payment_terms   text,
  opening_balance numeric(12,2) not null default 0,
  notes           text,
  supplier_type   text not null default 'material'
                    check (supplier_type in ('material', 'service')),
  is_active       boolean not null default true,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

alter table public.suppliers
  add column if not exists supplier_type text not null default 'material';


create table if not exists public.inventory (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now()
);

alter table public.inventory
  add column if not exists business_id         uuid,
  add column if not exists branch_id           uuid,
  add column if not exists name                text,
  add column if not exists category            text not null default 'Chemicals',
  add column if not exists unit                text not null default 'Pcs',
  add column if not exists stock               numeric(12,2) not null default 0,
  add column if not exists low_stock_threshold numeric(12,2) not null default 0,
  add column if not exists unit_cost           numeric(12,2) not null default 0,
  add column if not exists supplier_id         uuid,
  add column if not exists image_url           text,
  add column if not exists notes               text,
  add column if not exists is_active           boolean not null default true,
  add column if not exists updated_at          timestamptz not null default now();

alter table public.inventory drop constraint if exists inventory_supplier_fk;
alter table public.inventory add constraint inventory_supplier_fk
  foreign key (supplier_id) references public.suppliers(id) on delete set null;


-- Stock ka ledger — stock kabhi seedha update nahi hota, ye rows se banta hai
create table if not exists public.inventory_transactions (
  id             uuid primary key default gen_random_uuid(),
  business_id    uuid,
  branch_id      uuid,
  item_id        uuid not null references public.inventory(id) on delete cascade,
  type           text not null default 'adjust'
                   check (type in ('purchase','consume','waste','adjust','return')),
  quantity_delta numeric(12,2) not null,
  unit_cost      numeric(12,2) not null default 0,
  reference      text,
  note           text,
  created_by     uuid references public.users(id) on delete set null,
  created_at     timestamptz not null default now()
);

create index if not exists inventory_tx_item_idx
  on public.inventory_transactions (item_id, created_at desc);


create table if not exists public.purchase_orders (
  id            uuid primary key default gen_random_uuid(),
  business_id   uuid not null references public.businesses(id) on delete cascade,
  branch_id     uuid references public.branches(id) on delete set null,
  supplier_id   uuid references public.suppliers(id) on delete set null,
  po_number     text,
  status        text not null default 'draft'
                  check (status in ('draft','ordered','received','cancelled')),
  order_date    timestamptz not null default now(),
  expected_date timestamptz,
  received_date timestamptz,
  subtotal      numeric(12,2) not null default 0,
  tax           numeric(12,2) not null default 0,
  total         numeric(12,2) not null default 0,
  notes         text,
  created_by    uuid references public.users(id) on delete set null,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create table if not exists public.purchase_order_items (
  id         uuid primary key default gen_random_uuid(),
  po_id      uuid not null references public.purchase_orders(id) on delete cascade,
  item_id    uuid references public.inventory(id) on delete set null,
  name       text not null,
  quantity   numeric(12,2) not null default 1,
  unit_cost  numeric(12,2) not null default 0,
  total      numeric(12,2) not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.supplier_payments (
  id          uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  supplier_id uuid not null references public.suppliers(id) on delete cascade,
  po_id       uuid references public.purchase_orders(id) on delete set null,
  amount      numeric(12,2) not null,
  method      text not null default 'Cash',
  reference   text,
  note        text,
  paid_at     timestamptz not null default now(),
  created_by  uuid references public.users(id) on delete set null,
  created_at  timestamptz not null default now()
);


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 7 — FINANCE
-- ════════════════════════════════════════════════════════════════════════════

create table if not exists public.expenses (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now()
);

alter table public.expenses
  add column if not exists business_id    uuid,
  add column if not exists branch_id      uuid,
  add column if not exists title          text,
  add column if not exists description    text,
  add column if not exists category       text not null default 'Other',
  add column if not exists amount         numeric(12,2) not null default 0,
  add column if not exists expense_date   timestamptz not null default now(),
  add column if not exists payment_method text not null default 'Cash',
  add column if not exists supplier_id    uuid references public.suppliers(id) on delete set null,
  add column if not exists receipt_url    text,
  add column if not exists created_by     uuid references public.users(id) on delete set null;

create index if not exists expenses_business_date_idx
  on public.expenses (business_id, expense_date desc);


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 8 — WORKFORCE & PAYROLL
-- ════════════════════════════════════════════════════════════════════════════

create table if not exists public.piece_rates (
  id               uuid primary key default gen_random_uuid(),
  business_id      uuid not null references public.businesses(id) on delete cascade,
  employee_id      uuid references public.users(id) on delete cascade,
  garment_category text not null,
  work_type        text not null default 'iron',
  rate             numeric(10,2) not null default 0,
  is_active        boolean not null default true,
  created_at       timestamptz not null default now()
);

create unique index if not exists piece_rates_uniq
  on public.piece_rates (
    business_id,
    coalesce(employee_id, '00000000-0000-0000-0000-000000000000'::uuid),
    garment_category, work_type
  );


create table if not exists public.attendance (
  id             uuid primary key default gen_random_uuid(),
  business_id    uuid not null references public.businesses(id) on delete cascade,
  branch_id      uuid references public.branches(id) on delete set null,
  employee_id    uuid not null references public.users(id) on delete cascade,
  date           date not null default current_date,
  status         text not null default 'present'
                   check (status in ('present','absent','leave','half_day','holiday')),
  check_in       timestamptz,
  check_out      timestamptz,
  overtime_hours numeric(6,2) not null default 0,
  note           text,
  marked_by      uuid references public.users(id) on delete set null,
  created_at     timestamptz not null default now()
);

create unique index if not exists attendance_employee_date_uniq
  on public.attendance (employee_id, date);


create table if not exists public.leave_requests (
  id          uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  employee_id uuid not null references public.users(id) on delete cascade,
  from_date   date not null,
  to_date     date not null,
  leave_type  text not null default 'casual'
                check (leave_type in ('casual','sick','annual','unpaid','emergency')),
  reason      text,
  status      text not null default 'pending'
                check (status in ('pending','approved','rejected')),
  reviewed_by uuid references public.users(id) on delete set null,
  reviewed_at timestamptz,
  created_at  timestamptz not null default now()
);


create table if not exists public.vendor_rates (
  id               uuid primary key default gen_random_uuid(),
  business_id      uuid not null references public.businesses(id) on delete cascade,
  supplier_id      uuid not null references public.suppliers(id) on delete cascade,
  garment_category text not null,
  work_type        text not null default 'wash',
  rate             numeric(10,2) not null default 0,
  is_active        boolean not null default true,
  created_at       timestamptz not null default now()
);

create unique index if not exists vendor_rates_uniq
  on public.vendor_rates (supplier_id, garment_category, work_type);


create table if not exists public.vendor_work_slips (
  id              uuid primary key default gen_random_uuid(),
  business_id     uuid not null references public.businesses(id) on delete cascade,
  branch_id       uuid references public.branches(id) on delete set null,
  supplier_id     uuid not null references public.suppliers(id) on delete cascade,
  slip_number     text,
  status          text not null default 'sent'
                    check (status in ('sent','partial','returned','cancelled')),
  sent_at         timestamptz not null default now(),
  expected_return timestamptz,
  returned_at     timestamptz,
  total_amount    numeric(12,2) not null default 0,
  notes           text,
  created_by      uuid references public.users(id) on delete set null,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

create table if not exists public.vendor_work_slip_items (
  id                uuid primary key default gen_random_uuid(),
  slip_id           uuid not null references public.vendor_work_slips(id) on delete cascade,
  order_id          uuid references public.orders(id) on delete set null,
  garment_category  text not null,
  work_type         text not null default 'wash',
  quantity          numeric(10,2) not null default 1,
  rate              numeric(10,2) not null default 0,
  total             numeric(12,2) not null default 0,
  returned_quantity numeric(10,2) not null default 0,
  created_at        timestamptz not null default now()
);


create table if not exists public.work_assignments (
  id                  uuid primary key default gen_random_uuid(),
  business_id         uuid not null references public.businesses(id) on delete cascade,
  branch_id           uuid references public.branches(id) on delete set null,
  order_id            uuid references public.orders(id) on delete set null,
  employee_id         uuid references public.users(id) on delete set null,
  supplier_id         uuid references public.suppliers(id) on delete set null,
  assigned_by         uuid references public.users(id) on delete set null,
  garment_category    text not null,
  work_type           text not null default 'iron',
  quantity            numeric(10,2) not null default 1,
  rate                numeric(10,2) not null default 0,
  earning             numeric(12,2) not null default 0,
  status              text not null default 'assigned'
                        check (status in ('assigned','in_progress','completed','rejected','cancelled')),
  expected_completion timestamptz,
  started_at          timestamptz,
  completed_at        timestamptz,
  rejected_quantity   numeric(10,2) not null default 0,
  damage_reported     boolean not null default false,
  remarks             text,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now(),
  constraint work_assignment_has_worker
    check (employee_id is not null or supplier_id is not null)
);

create index if not exists work_assignments_employee_idx
  on public.work_assignments (employee_id, completed_at desc);


create table if not exists public.salary_advances (
  id          uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  employee_id uuid not null references public.users(id) on delete cascade,
  amount      numeric(12,2) not null,
  note        text,
  given_at    timestamptz not null default now(),
  settled_in  uuid,
  created_by  uuid references public.users(id) on delete set null,
  created_at  timestamptz not null default now()
);


create table if not exists public.payslips (
  id                 uuid primary key default gen_random_uuid(),
  business_id        uuid not null references public.businesses(id) on delete cascade,
  branch_id          uuid references public.branches(id) on delete set null,
  employee_id        uuid not null references public.users(id) on delete cascade,
  period_start       date not null,
  period_end         date not null,
  base_salary        numeric(12,2) not null default 0,
  piece_earnings     numeric(12,2) not null default 0,
  overtime_amount    numeric(12,2) not null default 0,
  bonus              numeric(12,2) not null default 0,
  deductions         numeric(12,2) not null default 0,
  advance_deducted   numeric(12,2) not null default 0,
  net_payable        numeric(12,2) not null default 0,
  present_days       integer not null default 0,
  absent_days        integer not null default 0,
  leave_days         integer not null default 0,
  overtime_hours     numeric(6,2) not null default 0,
  garments_completed numeric(12,2) not null default 0,
  status             text not null default 'draft'
                       check (status in ('draft','approved','paid')),
  paid_at            timestamptz,
  payment_method     text,
  notes              text,
  created_by         uuid references public.users(id) on delete set null,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

create unique index if not exists payslips_employee_period_uniq
  on public.payslips (employee_id, period_start, period_end);


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 9 — NOTIFICATIONS
-- ════════════════════════════════════════════════════════════════════════════

do $$ begin
  create type public.notification_type as enum (
    'order_received','washing_started','ironing_started','ready_for_pickup',
    'out_for_delivery','delivered','payment_reminder','low_stock',
    'payroll_paid','birthday_greet','system'
  );
exception when duplicate_object then null; end $$;

create table if not exists public.notifications (
  id           uuid primary key default gen_random_uuid(),
  business_id  uuid not null references public.businesses(id) on delete cascade,
  recipient_id uuid not null references public.users(id) on delete cascade,
  type         public.notification_type not null default 'system',
  title        text not null,
  body         text not null,
  data         jsonb not null default '{}',
  is_read      boolean not null default false,
  read_at      timestamptz,
  created_at   timestamptz not null default now()
);

create index if not exists notifications_recipient_unread_idx
  on public.notifications (recipient_id, is_read, created_at desc);

create table if not exists public.device_tokens (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.users(id) on delete cascade,
  fcm_token  text not null,
  platform   text not null default 'android'
               check (platform in ('android','ios','web')),
  is_active  boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists device_tokens_user_platform_uniq
  on public.device_tokens (user_id, platform) where is_active = true;

create table if not exists public.notification_settings (
  id                       uuid primary key default gen_random_uuid(),
  user_id                  uuid not null references public.users(id) on delete cascade,
  business_id              uuid not null references public.businesses(id) on delete cascade,
  push_enabled             boolean not null default true,
  sms_enabled              boolean not null default false,
  whatsapp_enabled         boolean not null default true,
  order_status_enabled     boolean not null default true,
  payment_reminder_enabled boolean not null default true,
  low_stock_enabled        boolean not null default true,
  payroll_enabled          boolean not null default true,
  birthday_enabled         boolean not null default true,
  order_ready_template     text not null default
    'Hi {{customer_name}}, aap ka order ({{order_number}}) ready hai! Total: Rs. {{total_amount}}.',
  updated_at               timestamptz not null default now(),
  created_at               timestamptz not null default now(),
  unique (user_id, business_id)
);


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 10 — SaaS / PLATFORM
-- ════════════════════════════════════════════════════════════════════════════

create table if not exists public.subscription_plans (
  id            uuid primary key default gen_random_uuid(),
  name          text not null,
  price         numeric not null,
  billing_cycle text default 'monthly',
  features      jsonb default '[]',
  is_active     boolean default true,
  created_at    timestamptz default now(),
  updated_at    timestamptz default now()
);

create table if not exists public.global_settings (
  id                     int primary key default 1,
  app_name               text,
  theme_color            text,
  logo_url               text,
  stripe_secret_key      text,
  stripe_publishable_key text,
  jazzcash_merchant_id   text,
  jazzcash_password      text,
  smtp_host              text,
  smtp_port              text,
  smtp_user              text,
  smtp_pass              text,
  updated_at             timestamptz default now()
);

insert into public.global_settings (id, app_name)
values (1, 'LaundryPro AI') on conflict (id) do nothing;

create table if not exists public.business_settings (
  business_id                  uuid primary key references public.businesses(id) on delete cascade,
  whatsapp_template_new_order  text,
  whatsapp_template_ready      text,
  tax_percent                  numeric(5,2) default 0.00,
  allow_partial_payment        boolean default true,
  auto_generate_customer_login boolean default true
);


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 11 — SEQUENCES & TRIGGERS
-- ════════════════════════════════════════════════════════════════════════════

-- ── Order number: DB deta hai, client nahi (warna duplicate ban jate hain) ──
create sequence if not exists public.order_number_seq start with 1;

create or replace function public.set_order_number()
returns trigger language plpgsql as $$
begin
  if new.order_number is null or new.order_number = '' then
    new.order_number := 'LPR-' || lpad(nextval('public.order_number_seq')::text, 6, '0');
  end if;
  return new;
end;
$$;

drop trigger if exists orders_set_number on public.orders;
create trigger orders_set_number before insert on public.orders
  for each row execute function public.set_order_number();

-- Purane orders se sequence aage badhao
select setval('public.order_number_seq', greatest(
  coalesce((select max(nullif(regexp_replace(order_number, '\D', '', 'g'), ''))::bigint
            from public.orders), 1), 1));

create unique index if not exists orders_number_uniq on public.orders (order_number);

drop trigger if exists orders_touch on public.orders;
create trigger orders_touch before update on public.orders
  for each row execute function public.touch_updated_at();

drop trigger if exists customers_touch on public.customers;
create trigger customers_touch before update on public.customers
  for each row execute function public.touch_updated_at();

drop trigger if exists inventory_touch on public.inventory;
create trigger inventory_touch before update on public.inventory
  for each row execute function public.touch_updated_at();


-- ── Payments se paid/outstanding khud sync hote hain ────────────────────────
create or replace function public.sync_order_paid_amount()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  target_order uuid;
  total_paid   numeric(12,2);
begin
  target_order := coalesce(new.order_id, old.order_id);

  select coalesce(sum(amount), 0) into total_paid
  from public.order_payments where order_id = target_order;

  update public.orders
  set paid_amount        = total_paid,
      outstanding_amount = greatest(total_amount - total_paid, 0)
  where id = target_order;

  return null;
end;
$$;

drop trigger if exists order_payments_sync on public.order_payments;
create trigger order_payments_sync
  after insert or update or delete on public.order_payments
  for each row execute function public.sync_order_paid_amount();


-- ── Stock ledger se stock khud banta hai ────────────────────────────────────
create or replace function public.sync_inventory_stock()
returns trigger language plpgsql security definer set search_path = public as $$
declare target uuid;
begin
  target := coalesce(new.item_id, old.item_id);
  update public.inventory
  set stock = coalesce((select sum(quantity_delta)
                        from public.inventory_transactions
                        where item_id = target), 0)
  where id = target;
  return null;
end;
$$;

drop trigger if exists inventory_tx_sync on public.inventory_transactions;
create trigger inventory_tx_sync
  after insert or update or delete on public.inventory_transactions
  for each row execute function public.sync_inventory_stock();


-- ── PO aur work slip numbers ────────────────────────────────────────────────
create sequence if not exists public.po_number_seq start with 1;

create or replace function public.set_po_number()
returns trigger language plpgsql as $$
begin
  if new.po_number is null or new.po_number = '' then
    new.po_number := 'PO-' || lpad(nextval('public.po_number_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

drop trigger if exists purchase_orders_set_number on public.purchase_orders;
create trigger purchase_orders_set_number before insert on public.purchase_orders
  for each row execute function public.set_po_number();

create sequence if not exists public.slip_number_seq start with 1;

create or replace function public.set_slip_number()
returns trigger language plpgsql as $$
begin
  if new.slip_number is null or new.slip_number = '' then
    new.slip_number := 'WS-' || lpad(nextval('public.slip_number_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

drop trigger if exists vendor_work_slips_set_number on public.vendor_work_slips;
create trigger vendor_work_slips_set_number before insert on public.vendor_work_slips
  for each row execute function public.set_slip_number();


-- ── Piece-rate kamai: rejected pieces ki kamai nahi banti ───────────────────
create or replace function public.calc_assignment_earning()
returns trigger language plpgsql as $$
begin
  new.earning := greatest(new.quantity - new.rejected_quantity, 0) * new.rate;
  return new;
end;
$$;

drop trigger if exists work_assignments_earning on public.work_assignments;
create trigger work_assignments_earning
  before insert or update on public.work_assignments
  for each row execute function public.calc_assignment_earning();


-- ── Payslip 'paid' hote hi salary expense ban jati hai ──────────────────────
create or replace function public.payslip_to_expense()
returns trigger language plpgsql security definer set search_path = public as $$
declare emp_name text;
begin
  if new.status = 'paid' and (old.status is distinct from 'paid') then
    select name into emp_name from public.users where id = new.employee_id;

    insert into public.expenses
      (business_id, branch_id, title, category, amount, expense_date, payment_method, created_by)
    values
      (new.business_id, new.branch_id,
       'Salary — ' || coalesce(emp_name, 'Employee'), 'Salary', new.net_payable,
       coalesce(new.paid_at, now()), coalesce(new.payment_method, 'Cash'), new.created_by);

    update public.salary_advances
    set settled_in = new.id
    where employee_id = new.employee_id and settled_in is null;
  end if;
  return new;
end;
$$;

drop trigger if exists payslips_expense on public.payslips;
create trigger payslips_expense after update on public.payslips
  for each row execute function public.payslip_to_expense();


-- ── Notification helper + auto triggers ─────────────────────────────────────
create or replace function public.create_notification(
  p_business_id uuid, p_recipient_id uuid, p_type public.notification_type,
  p_title text, p_body text, p_data jsonb default '{}'
) returns uuid language plpgsql security definer as $$
declare v_id uuid;
begin
  if not exists (select 1 from public.users
                 where id = p_recipient_id and is_active = true) then
    return null;
  end if;

  insert into public.notifications
    (business_id, recipient_id, type, title, body, data)
  values (p_business_id, p_recipient_id, p_type, p_title, p_body, p_data)
  returning id into v_id;

  return v_id;
end;
$$;

create or replace function public.notify_order_status_change()
returns trigger language plpgsql security definer as $$
declare
  v_user_id    uuid;
  v_type       public.notification_type;
  v_title      text;
  v_body       text;
begin
  if old.status = new.status then return new; end if;

  select u.id into v_user_id
  from public.customers c
  join public.users u on u.auth_uid = c.auth_uid
  where c.id = new.customer_id limit 1;

  if v_user_id is null then return new; end if;

  case new.status
    when 'pending' then
      v_type := 'order_received';
      v_title := 'Order mil gaya';
      v_body := 'Aap ka order ' || new.order_number || ' receive ho gaya hai.';
    when 'washing' then
      v_type := 'washing_started';
      v_title := 'Washing shuru';
      v_body := 'Order ' || new.order_number || ' ki dhulai shuru ho gayi hai.';
    when 'ironing' then
      v_type := 'ironing_started';
      v_title := 'Istri ho rahi hai';
      v_body := 'Order ' || new.order_number || ' ab ironing pe hai.';
    when 'ready' then
      v_type := 'ready_for_pickup';
      v_title := 'Order taiyar hai';
      v_body := 'Aap ka order ' || new.order_number || ' taiyar hai.';
    when 'out_for_delivery' then
      v_type := 'out_for_delivery';
      v_title := 'Raaste mein hai';
      v_body := 'Order ' || new.order_number || ' delivery ke liye nikal chuka hai.';
    when 'delivered' then
      v_type := 'delivered';
      v_title := 'Deliver ho gaya';
      v_body := 'Order ' || new.order_number || ' pohanch gaya. Shukriya!';
    else return new;
  end case;

  perform public.create_notification(
    new.business_id, v_user_id, v_type, v_title, v_body,
    jsonb_build_object('order_id', new.id, 'order_number', new.order_number,
                       'status', new.status));
  return new;
end;
$$;

drop trigger if exists trg_notify_order_status on public.orders;
create trigger trg_notify_order_status after update on public.orders
  for each row execute function public.notify_order_status_change();


create or replace function public.notify_low_stock()
returns trigger language plpgsql security definer as $$
declare v_owner_id uuid;
begin
  if new.stock >= old.stock then return new; end if;

  select id into v_owner_id from public.users
  where business_id = new.business_id and role = 'business_owner'
    and is_active = true limit 1;

  if v_owner_id is null then return new; end if;

  if new.stock <= coalesce(new.low_stock_threshold, 5) then
    perform public.create_notification(
      new.business_id, v_owner_id, 'low_stock', 'Stock kam ho gaya',
      new.name || ' sirf ' || new.stock::text || ' ' ||
        coalesce(new.unit, 'units') || ' reh gaye hain.',
      jsonb_build_object('item_id', new.id, 'item_name', new.name,
                         'quantity', new.stock));
  end if;
  return new;
end;
$$;

drop trigger if exists trg_notify_low_stock on public.inventory;
create trigger trg_notify_low_stock after update on public.inventory
  for each row execute function public.notify_low_stock();


create or replace function public.notify_payroll_paid()
returns trigger language plpgsql security definer as $$
begin
  if not (old.status <> 'paid' and new.status = 'paid') then return new; end if;

  perform public.create_notification(
    new.business_id, new.employee_id, 'payroll_paid', 'Salary mil gayi',
    'Aap ki ' || to_char(new.period_start, 'Month YYYY') || ' ki salary Rs. ' ||
      to_char(new.net_payable, 'FM999,999,999') || ' adaa kar di gayi hai.',
    jsonb_build_object('payslip_id', new.id, 'net_payable', new.net_payable));
  return new;
end;
$$;

drop trigger if exists trg_notify_payroll_paid on public.payslips;
create trigger trg_notify_payroll_paid after update on public.payslips
  for each row execute function public.notify_payroll_paid();


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 12 — VIEWS
-- ════════════════════════════════════════════════════════════════════════════

create or replace view public.supplier_balances as
select
  s.id as supplier_id, s.business_id, s.name,
  s.opening_balance + coalesce(po.total_ordered, 0)
    + coalesce(ws.total_slips, 0) - coalesce(pay.total_paid, 0) as balance,
  coalesce(po.total_ordered, 0) + coalesce(ws.total_slips, 0)   as total_purchased,
  coalesce(pay.total_paid, 0)                                   as total_paid
from public.suppliers s
left join (select supplier_id, sum(total) as total_ordered
           from public.purchase_orders where status = 'received'
           group by supplier_id) po on po.supplier_id = s.id
left join (select supplier_id, sum(total_amount) as total_slips
           from public.vendor_work_slips where status in ('returned','partial')
           group by supplier_id) ws on ws.supplier_id = s.id
left join (select supplier_id, sum(amount) as total_paid
           from public.supplier_payments
           group by supplier_id) pay on pay.supplier_id = s.id;


create or replace view public.worker_performance as
select
  w.employee_id, w.business_id,
  count(*)                                       as total_assignments,
  coalesce(sum(w.quantity), 0)                   as total_quantity,
  coalesce(sum(w.rejected_quantity), 0)          as rejected_quantity,
  count(*) filter (where w.damage_reported)      as damage_reports,
  count(*) filter (where w.status = 'completed') as completed_count,
  count(*) filter (where w.status = 'completed'
                     and w.expected_completion is not null
                     and w.completed_at > w.expected_completion) as delayed_count,
  coalesce(sum(w.earning), 0)                    as total_earning,
  avg(case when w.completed_at is not null and w.started_at is not null
      then extract(epoch from (w.completed_at - w.started_at)) / 3600 end) as avg_hours
from public.work_assignments w
where w.employee_id is not null
group by w.employee_id, w.business_id;


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 13 — RPC FUNCTIONS
-- ════════════════════════════════════════════════════════════════════════════

-- ── Order kis ko dikhe — ek hi jagah tay hota hai ───────────────────────────
create or replace function public.can_access_order(p_order_id uuid)
returns boolean language plpgsql stable security definer set search_path = public as $$
declare
  o        public.orders%rowtype;
  role_key text;
begin
  select * into o from public.orders where id = p_order_id;
  if not found then return false; end if;
  if o.business_id is distinct from public.current_business_id() then return false; end if;

  role_key := public.current_role_key();

  if role_key = 'customer' then
    return o.customer_id = public.current_customer_id();
  end if;

  if public.can_see_whole_business() then return true; end if;

  return o.branch_id is null or o.branch_id = public.current_branch_id();
end;
$$;


-- ── Coupon redeem (atomic — do cashier ek hi aakhri coupon na laga sakein) ──
create or replace function public.redeem_coupon(
  p_coupon_id uuid, p_order_id uuid, p_customer_id uuid, p_amount numeric
) returns boolean language plpgsql security definer set search_path = public as $$
declare
  c public.coupons%rowtype;
  used_by_customer integer;
begin
  select * into c from public.coupons where id = p_coupon_id for update;
  if not found or not c.is_active then return false; end if;
  if c.usage_limit is not null and c.used_count >= c.usage_limit then return false; end if;

  if c.per_customer_limit is not null and p_customer_id is not null then
    select count(*) into used_by_customer
    from public.coupon_redemptions
    where coupon_id = p_coupon_id and customer_id = p_customer_id;
    if used_by_customer >= c.per_customer_limit then return false; end if;
  end if;

  update public.coupons set used_count = used_count + 1 where id = p_coupon_id;

  insert into public.coupon_redemptions (coupon_id, order_id, customer_id, amount)
  values (p_coupon_id, p_order_id, p_customer_id, p_amount);

  return true;
end;
$$;


-- ── PO receive → stock barh jata hai ────────────────────────────────────────
create or replace function public.receive_purchase_order(p_po_id uuid)
returns boolean language plpgsql security definer set search_path = public as $$
declare
  po public.purchase_orders%rowtype;
  it public.purchase_order_items%rowtype;
begin
  select * into po from public.purchase_orders where id = p_po_id for update;
  if not found or po.status in ('received','cancelled') then return false; end if;

  for it in select * from public.purchase_order_items where po_id = p_po_id
  loop
    if it.item_id is not null then
      insert into public.inventory_transactions
        (business_id, branch_id, item_id, type, quantity_delta, unit_cost, reference)
      values (po.business_id, po.branch_id, it.item_id, 'purchase',
              it.quantity, it.unit_cost, po.po_number);

      update public.inventory set unit_cost = it.unit_cost where id = it.item_id;
    end if;
  end loop;

  update public.purchase_orders
  set status = 'received', received_date = now() where id = p_po_id;

  return true;
end;
$$;


-- ── Payroll ka hisab ────────────────────────────────────────────────────────
create or replace function public.calculate_payroll(
  p_employee_id uuid, p_from date, p_to date
)
returns table (
  base_salary numeric, piece_earnings numeric, overtime_hours numeric,
  overtime_amount numeric, present_days integer, absent_days integer,
  leave_days integer, half_days integer, garments_completed numeric,
  advance_outstanding numeric, absent_deduction numeric
)
language plpgsql stable security definer set search_path = public as $$
declare
  emp          public.users%rowtype;
  working_days integer;
  per_day      numeric;
  hourly       numeric;
begin
  select * into emp from public.users where id = p_employee_id;
  if not found then return; end if;

  working_days := greatest((p_to - p_from) + 1, 1);
  per_day := case when emp.employment_type = 'salary'
                  then emp.monthly_salary / working_days else 0 end;
  hourly := case when per_day > 0 then (per_day / 8) * 1.5 else 0 end;

  select
    coalesce(count(*) filter (where a.status = 'present'), 0),
    coalesce(count(*) filter (where a.status = 'absent'), 0),
    coalesce(count(*) filter (where a.status = 'leave'), 0),
    coalesce(count(*) filter (where a.status = 'half_day'), 0),
    coalesce(sum(a.overtime_hours), 0)
  into present_days, absent_days, leave_days, half_days, overtime_hours
  from public.attendance a
  where a.employee_id = p_employee_id and a.date between p_from and p_to;

  select coalesce(sum(w.earning), 0),
         coalesce(sum(greatest(w.quantity - w.rejected_quantity, 0)), 0)
  into piece_earnings, garments_completed
  from public.work_assignments w
  where w.employee_id = p_employee_id and w.status = 'completed'
    and w.completed_at::date between p_from and p_to;

  select coalesce(sum(amount), 0) into advance_outstanding
  from public.salary_advances
  where employee_id = p_employee_id and settled_in is null;

  base_salary      := case when emp.employment_type = 'salary'
                           then emp.monthly_salary else 0 end;
  overtime_amount  := overtime_hours * hourly;
  absent_deduction := (absent_days * per_day) + (half_days * per_day * 0.5);

  return next;
end;
$$;


-- ── Nearby branches (Haversine) ─────────────────────────────────────────────
create or replace function public.nearby_branches(
  p_lat double precision, p_lng double precision, p_radius_km double precision default 10
)
returns table (
  id uuid, business_id uuid, name text, branch_code text, address text,
  city text, state text, postal_code text, phone text, whatsapp text,
  email text, latitude double precision, longitude double precision,
  distance_km double precision
) language plpgsql security definer as $$
begin
  return query
  select b.id, b.business_id, b.name, b.branch_code, b.address, b.city,
         b.state, b.postal_code, b.phone, b.whatsapp, b.email,
         b.latitude, b.longitude,
         (6371 * acos(cos(radians(p_lat)) * cos(radians(b.latitude)) *
          cos(radians(b.longitude) - radians(p_lng)) +
          sin(radians(p_lat)) * sin(radians(b.latitude)))) as distance_km
  from public.branches b
  where b.latitude is not null and b.longitude is not null
    and b.status = 'active'
    and (6371 * acos(cos(radians(p_lat)) * cos(radians(b.latitude)) *
         cos(radians(b.longitude) - radians(p_lng)) +
         sin(radians(p_lat)) * sin(radians(b.latitude)))) <= p_radius_km
  order by distance_km asc;
end;
$$;


-- ── Super Admin: platform stats + per-business report ───────────────────────
create or replace function public.get_super_admin_stats()
returns json language plpgsql security definer as $$
declare
  v_businesses int; v_users int; v_orders int; v_revenue numeric;
begin
  if not exists (select 1 from public.users
                 where auth_uid = auth.uid() and role = 'super_admin') then
    raise exception 'Only Super Admins can perform this action';
  end if;

  select count(*) into v_businesses from public.businesses;
  select count(*) into v_users from public.users;
  select count(*) into v_orders from public.orders;
  select coalesce(sum(total_amount), 0) into v_revenue
  from public.orders where created_at >= date_trunc('month', current_date);

  return json_build_object(
    'total_businesses', v_businesses, 'total_users', v_users,
    'total_orders', v_orders, 'monthly_revenue', v_revenue);
end;
$$;


create or replace function public.get_platform_report(
  p_from timestamptz, p_to timestamptz
)
returns table (
  business_id uuid, business_name text, is_active boolean,
  users_count bigint, orders_count bigint, gross_sales numeric,
  collected numeric, outstanding numeric
)
language plpgsql stable security definer set search_path = public as $$
begin
  if not exists (select 1 from public.users
                 where auth_uid = auth.uid() and role = 'super_admin') then
    raise exception 'Only Super Admins can perform this action';
  end if;

  return query
  select b.id, b.name, coalesce(b.is_active, true),
         coalesce(u.cnt, 0), coalesce(o.cnt, 0),
         coalesce(o.gross, 0), coalesce(o.paid, 0), coalesce(o.due, 0)
  from public.businesses b
  left join (select business_id, count(*) as cnt from public.users
             group by business_id) u on u.business_id = b.id
  left join (select business_id, count(*) as cnt, sum(total_amount) as gross,
                    sum(paid_amount) as paid, sum(outstanding_amount) as due
             from public.orders where created_at between p_from and p_to
             group by business_id) o on o.business_id = b.id
  order by coalesce(o.gross, 0) desc;
end;
$$;


-- ── Auth user banane ka helper (Super Admin aur seed dono use karte hain) ───
--
-- auth.users ke saath auth.identities bhi banti hai — GoTrue ke naye versions
-- mein identity ke baghair email login kaam nahi karta.
create or replace function public.ensure_auth_user(
  p_email       text,
  p_password    text,
  p_name        text,
  p_role        text,
  p_business_id uuid,
  p_branch_id   uuid default null
)
-- search_path mein `extensions` bhi chahiye: Supabase pgcrypto ko wahan
-- install karta hai, `public` mein nahi. Is ke baghair crypt()/gen_salt()
-- nahi milte aur user banta hi nahi.
returns uuid language plpgsql security definer
set search_path = public, auth, extensions as $$
declare
  v_uid uuid;
begin
  select id into v_uid from auth.users where lower(email) = lower(p_email) limit 1;

  if v_uid is null then
    v_uid := gen_random_uuid();

    insert into auth.users (
      id, instance_id, aud, role, email, encrypted_password,
      email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
      created_at, updated_at,
      confirmation_token, email_change, email_change_token_new, recovery_token
    ) values (
      v_uid, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
      lower(p_email), crypt(p_password, gen_salt('bf')),
      now(),
      '{"provider":"email","providers":["email"]}'::jsonb,
      jsonb_build_object('name', p_name, 'role', p_role),
      now(), now(), '', '', '', ''
    );

    -- Identity — kuch Supabase versions mein columns thore alag hain,
    -- is liye nakami par rukte nahi.
    begin
      insert into auth.identities (
        id, user_id, identity_data, provider, provider_id,
        last_sign_in_at, created_at, updated_at
      ) values (
        gen_random_uuid(), v_uid,
        jsonb_build_object('sub', v_uid::text, 'email', lower(p_email)),
        'email', v_uid::text, now(), now(), now()
      );
    exception when others then
      begin
        insert into auth.identities (
          id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at
        ) values (
          gen_random_uuid(), v_uid,
          jsonb_build_object('sub', v_uid::text, 'email', lower(p_email)),
          'email', now(), now(), now()
        );
      exception when others then null;
      end;
    end;
  end if;

  -- public.users ki row
  if exists (select 1 from public.users where auth_uid = v_uid) then
    update public.users
    set name = coalesce(name, p_name), role = p_role,
        business_id = p_business_id, branch_id = coalesce(branch_id, p_branch_id),
        is_active = true
    where auth_uid = v_uid;
  else
    insert into public.users
      (auth_uid, email, name, role, business_id, branch_id, is_active)
    values
      (v_uid, lower(p_email), p_name, p_role, p_business_id, p_branch_id, true);
  end if;

  return v_uid;
end;
$$;


-- ── Super Admin naya business + owner banata hai ────────────────────────────
create or replace function public.create_business_and_owner(
  p_business_name text, p_owner_name text, p_owner_email text,
  p_owner_phone text, p_owner_password text
) returns json language plpgsql security definer set search_path = public as $$
declare
  v_business_id uuid;
  v_branch_id   uuid;
  v_uid         uuid;
begin
  if not exists (select 1 from public.users
                 where auth_uid = auth.uid() and role = 'super_admin') then
    raise exception 'Only Super Admins can perform this action';
  end if;

  insert into public.businesses (name, email, phone)
  values (p_business_name, p_owner_email, p_owner_phone)
  returning id into v_business_id;

  insert into public.branches (business_id, name, branch_code, address, phone)
  values (v_business_id, 'Main Branch', 'BR-001', '-', coalesce(p_owner_phone, '-'))
  returning id into v_branch_id;

  -- Purani version mein sirf UPDATE hota tha, aur public.users ki row kabhi
  -- banti hi nahi thi — is liye naya owner login to karta magar profile
  -- na milne ki wajah se andar nahi aa pata tha.
  v_uid := public.ensure_auth_user(
    p_owner_email, p_owner_password, p_owner_name,
    'business_owner', v_business_id, v_branch_id);

  update public.users set phone = p_owner_phone where auth_uid = v_uid;

  insert into public.business_settings (business_id) values (v_business_id)
  on conflict (business_id) do nothing;

  return json_build_object('business_id', v_business_id, 'owner_id', v_uid);
end;
$$;


-- ── Customer khud online order deta hai (qeemat server par ginti hai) ───────
create or replace function public.place_online_order(
  p_branch_id uuid, p_service_type text, p_items jsonb,
  p_pickup_date timestamptz, p_pickup_slot text, p_delivery_date timestamptz,
  p_address text, p_notes text
) returns uuid language plpgsql security definer set search_path = public as $$
declare
  v_customer public.customers%rowtype;
  v_business public.businesses%rowtype;
  v_order_id uuid;
  v_item     jsonb;
  v_subtotal numeric(12,2) := 0;
  v_discount numeric(12,2) := 0;
  v_tax      numeric(12,2) := 0;
  v_total    numeric(12,2) := 0;
  v_tier_pct numeric(5,2)  := 0;
begin
  select * into v_customer from public.customers where auth_uid = auth.uid() limit 1;
  if not found then raise exception 'Customer profile nahi mili'; end if;

  select * into v_business from public.businesses where id = v_customer.business_id;

  for v_item in select * from jsonb_array_elements(p_items)
  loop
    v_subtotal := v_subtotal + (coalesce((v_item->>'quantity')::numeric, 0)
                              * coalesce((v_item->>'unit_price')::numeric, 0));
  end loop;

  if v_subtotal <= 0 then raise exception 'Order khali hai'; end if;

  v_tier_pct := case lower(coalesce(v_customer.membership_tier, 'silver'))
                  when 'gold' then coalesce(v_business.discount_gold, 0)
                  when 'platinum' then coalesce(v_business.discount_platinum, 0)
                  else coalesce(v_business.discount_silver, 0) end;

  v_discount := round(v_subtotal * (v_tier_pct / 100), 2);
  v_tax      := round((v_subtotal - v_discount) * (coalesce(v_business.tax_percent, 0) / 100), 2);
  v_total    := v_subtotal - v_discount + v_tax;

  insert into public.orders (
    business_id, branch_id, customer_id, customer_name, customer_phone,
    status, priority, service_type,
    subtotal, discount, membership_discount, tax, tax_percent,
    total_amount, paid_amount, outstanding_amount,
    pickup_date, pickup_slot, delivery_date, pickup_address, delivery_address,
    notes, is_online_order, qr_code, barcode_data, status_history
  ) values (
    v_customer.business_id, p_branch_id, v_customer.id,
    v_customer.name, v_customer.phone,
    'pending', 'normal', coalesce(p_service_type, 'Laundry'),
    v_subtotal, v_discount, v_discount, v_tax, coalesce(v_business.tax_percent, 0),
    v_total, 0, v_total,
    p_pickup_date, p_pickup_slot, p_delivery_date, p_address, p_address,
    p_notes, true,
    extract(epoch from now())::bigint::text,
    lpad((extract(epoch from now())::bigint % 1000000000000)::text, 12, '0'),
    '[]'::jsonb
  ) returning id into v_order_id;

  insert into public.order_garments
    (order_id, category, service_type, quantity, unit_price, total_price)
  select v_order_id, item->>'category', item->>'service_type',
         coalesce((item->>'quantity')::numeric, 1),
         coalesce((item->>'unit_price')::numeric, 0),
         coalesce((item->>'quantity')::numeric, 1) * coalesce((item->>'unit_price')::numeric, 0)
  from jsonb_array_elements(p_items) as item;

  return v_order_id;
end;
$$;


-- ── Customer apne delivered order ko rating deta hai ────────────────────────
create or replace function public.rate_order(
  p_order_id uuid, p_rating integer, p_review text
) returns boolean language plpgsql security definer set search_path = public as $$
begin
  if p_rating < 1 or p_rating > 5 then
    raise exception 'Rating 1 se 5 ke darmiyan honi chahiye';
  end if;

  update public.orders
  set customer_rating = p_rating, customer_review = p_review, rated_at = now()
  where id = p_order_id
    and customer_id = public.current_customer_id()
    and status = 'delivered';

  return found;
end;
$$;


create or replace function public.mark_all_notifications_read(p_recipient_id uuid)
returns void language plpgsql security definer as $$
begin
  update public.notifications
  set is_read = true, read_at = now()
  where recipient_id = p_recipient_id and is_read = false;
end;
$$;


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 14 — ROW LEVEL SECURITY
--  ⚠️ Is ke baghair app ki publishable key se koi bhi poora database parh
--     sakta hai. Ye sab se ahem hissa hai.
-- ════════════════════════════════════════════════════════════════════════════

-- ── users ───────────────────────────────────────────────────────────────────
alter table public.users enable row level security;

drop policy if exists users_select on public.users;
create policy users_select on public.users for select to authenticated
  using (
    auth_uid = auth.uid()
    or (business_id = public.current_business_id() and public.can_see_whole_business())
    or public.current_role_key() = 'super_admin'
  );

drop policy if exists users_insert on public.users;
create policy users_insert on public.users for insert to authenticated
  with check (auth_uid = auth.uid() or public.can_see_whole_business());

drop policy if exists users_update on public.users;
create policy users_update on public.users for update to authenticated
  using (
    auth_uid = auth.uid()
    or (business_id = public.current_business_id() and public.can_see_whole_business())
    or public.current_role_key() = 'super_admin'
  );

drop policy if exists users_delete on public.users;
create policy users_delete on public.users for delete to authenticated
  using (
    (business_id = public.current_business_id() and public.can_see_whole_business())
    or public.current_role_key() = 'super_admin'
  );


-- ── businesses ──────────────────────────────────────────────────────────────
alter table public.businesses enable row level security;

drop policy if exists businesses_select on public.businesses;
create policy businesses_select on public.businesses for select to authenticated
  using (id = public.current_business_id() or public.current_role_key() = 'super_admin');

drop policy if exists businesses_insert on public.businesses;
create policy businesses_insert on public.businesses for insert to authenticated
  with check (public.current_role_key() = 'super_admin');

drop policy if exists businesses_update on public.businesses;
create policy businesses_update on public.businesses for update to authenticated
  using (
    (id = public.current_business_id()
     and public.current_role_key() in ('business_owner','super_admin'))
    or public.current_role_key() = 'super_admin'
  );


-- ── orders  (customer sirf apne, staff apne branch ke) ──────────────────────
alter table public.orders enable row level security;

drop policy if exists orders_rw on public.orders;
create policy orders_rw on public.orders for all to authenticated
  using (
    business_id = public.current_business_id()
    and case
          when public.current_role_key() = 'customer'
            then customer_id = public.current_customer_id()
          when public.can_see_whole_business() then true
          else branch_id is null or branch_id = public.current_branch_id()
        end
  )
  with check (
    business_id = public.current_business_id()
    and (public.current_role_key() <> 'customer'
         or customer_id = public.current_customer_id())
  );

alter table public.order_garments enable row level security;
drop policy if exists order_garments_rw on public.order_garments;
create policy order_garments_rw on public.order_garments for all to authenticated
  using (public.can_access_order(order_id))
  with check (public.can_access_order(order_id));

alter table public.order_payments enable row level security;
drop policy if exists order_payments_rw on public.order_payments;
create policy order_payments_rw on public.order_payments for all to authenticated
  using (public.can_access_order(order_id))
  with check (public.can_access_order(order_id));


-- ── customers  (customer sirf apni profile) ─────────────────────────────────
alter table public.customers enable row level security;

drop policy if exists customers_rw on public.customers;
create policy customers_rw on public.customers for all to authenticated
  using (
    business_id = public.current_business_id()
    and (public.current_role_key() <> 'customer' or auth_uid = auth.uid())
  )
  with check (
    business_id = public.current_business_id()
    and (public.current_role_key() <> 'customer' or auth_uid = auth.uid())
  );


-- ── services / branches  (customer parh sakta hai, likh nahi sakta) ─────────
alter table public.services enable row level security;

-- Purani policies hata dete hain (0006 mein role keys ghalat thin —
-- 'owner'/'manager' likha tha jab ke asal keys 'business_owner'/'branch_manager'
-- hain, is liye owner apni hi rate list edit nahi kar pata tha).
drop policy if exists services_select on public.services;
drop policy if exists services_insert on public.services;
drop policy if exists services_update on public.services;
drop policy if exists services_delete on public.services;
drop policy if exists services_rw on public.services;

create policy services_rw on public.services for all to authenticated
  using (business_id = public.current_business_id())
  with check (
    business_id = public.current_business_id()
    and public.current_role_key() <> 'customer'
  );

alter table public.branches enable row level security;
drop policy if exists branches_rw on public.branches;
create policy branches_rw on public.branches for all to authenticated
  using (business_id = public.current_business_id())
  with check (
    business_id = public.current_business_id()
    and public.current_role_key() <> 'customer'
  );


-- ── inventory / expenses  (branch-wise) ─────────────────────────────────────
do $$
declare t text;
begin
  foreach t in array array['inventory','expenses']
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists %I on public.%I', t || '_rw', t);
    execute format(
      'create policy %I on public.%I for all to authenticated
         using (business_id = public.current_business_id()
                and (public.can_see_whole_business()
                     or branch_id is null
                     or branch_id = public.current_branch_id()))
         with check (business_id = public.current_business_id())',
      t || '_rw', t);
  end loop;
end $$;


-- ── business-wide tables ────────────────────────────────────────────────────
do $$
declare t text;
begin
  foreach t in array array[
    'coupons','suppliers','purchase_orders','supplier_payments',
    'piece_rates','attendance','leave_requests','vendor_rates',
    'vendor_work_slips','work_assignments','salary_advances','payslips',
    'service_categories','items'
  ]
  loop
    if to_regclass('public.' || t) is null then continue; end if;
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists %I on public.%I', t || '_rw', t);
    execute format(
      'create policy %I on public.%I for all to authenticated
         using (business_id = public.current_business_id())
         with check (business_id = public.current_business_id())',
      t || '_rw', t);
  end loop;
end $$;


-- ── child tables  (parent ke through scope hote hain) ───────────────────────
alter table public.coupon_redemptions enable row level security;
drop policy if exists coupon_redemptions_rw on public.coupon_redemptions;
create policy coupon_redemptions_rw on public.coupon_redemptions for all to authenticated
  using (exists (select 1 from public.coupons c
                 where c.id = coupon_redemptions.coupon_id
                   and c.business_id = public.current_business_id()))
  with check (exists (select 1 from public.coupons c
                      where c.id = coupon_redemptions.coupon_id
                        and c.business_id = public.current_business_id()));

alter table public.inventory_transactions enable row level security;
drop policy if exists inventory_tx_rw on public.inventory_transactions;
create policy inventory_tx_rw on public.inventory_transactions for all to authenticated
  using (exists (select 1 from public.inventory i
                 where i.id = inventory_transactions.item_id
                   and i.business_id = public.current_business_id()))
  with check (exists (select 1 from public.inventory i
                      where i.id = inventory_transactions.item_id
                        and i.business_id = public.current_business_id()));

alter table public.purchase_order_items enable row level security;
drop policy if exists purchase_order_items_rw on public.purchase_order_items;
create policy purchase_order_items_rw on public.purchase_order_items for all to authenticated
  using (exists (select 1 from public.purchase_orders po
                 where po.id = purchase_order_items.po_id
                   and po.business_id = public.current_business_id()))
  with check (exists (select 1 from public.purchase_orders po
                      where po.id = purchase_order_items.po_id
                        and po.business_id = public.current_business_id()));

alter table public.vendor_work_slip_items enable row level security;
drop policy if exists vendor_work_slip_items_rw on public.vendor_work_slip_items;
create policy vendor_work_slip_items_rw on public.vendor_work_slip_items for all to authenticated
  using (exists (select 1 from public.vendor_work_slips s
                 where s.id = vendor_work_slip_items.slip_id
                   and s.business_id = public.current_business_id()))
  with check (exists (select 1 from public.vendor_work_slips s
                      where s.id = vendor_work_slip_items.slip_id
                        and s.business_id = public.current_business_id()));

alter table public.branch_prices enable row level security;
drop policy if exists branch_prices_rw on public.branch_prices;
create policy branch_prices_rw on public.branch_prices for all to authenticated
  using (branch_id in (select id from public.branches
                       where business_id = public.current_business_id()))
  with check (branch_id in (select id from public.branches
                            where business_id = public.current_business_id()));


-- ── notifications ───────────────────────────────────────────────────────────
alter table public.notifications enable row level security;

drop policy if exists notifications_select on public.notifications;
create policy notifications_select on public.notifications for select to authenticated
  using (
    recipient_id = (select id from public.users where auth_uid = auth.uid() limit 1)
    or (business_id = public.current_business_id() and public.can_see_whole_business())
  );

drop policy if exists notifications_mgmt_select on public.notifications;

drop policy if exists notifications_update on public.notifications;
create policy notifications_update on public.notifications for update to authenticated
  using (recipient_id = (select id from public.users where auth_uid = auth.uid() limit 1));

drop policy if exists notifications_insert on public.notifications;
create policy notifications_insert on public.notifications for insert to authenticated
  with check (business_id = public.current_business_id());

alter table public.device_tokens enable row level security;
drop policy if exists device_tokens_all on public.device_tokens;
create policy device_tokens_all on public.device_tokens for all to authenticated
  using (user_id = (select id from public.users where auth_uid = auth.uid() limit 1))
  with check (user_id = (select id from public.users where auth_uid = auth.uid() limit 1));

alter table public.notification_settings enable row level security;
drop policy if exists notif_settings_all on public.notification_settings;
create policy notif_settings_all on public.notification_settings for all to authenticated
  using (user_id = (select id from public.users where auth_uid = auth.uid() limit 1))
  with check (user_id = (select id from public.users where auth_uid = auth.uid() limit 1));


-- ── SaaS tables ─────────────────────────────────────────────────────────────
alter table public.subscription_plans enable row level security;
drop policy if exists plans_select on public.subscription_plans;
create policy plans_select on public.subscription_plans for select to authenticated using (true);
drop policy if exists plans_insert on public.subscription_plans;
create policy plans_insert on public.subscription_plans for insert to authenticated
  with check (public.current_role_key() = 'super_admin');
drop policy if exists plans_update on public.subscription_plans;
create policy plans_update on public.subscription_plans for update to authenticated
  using (public.current_role_key() = 'super_admin');
drop policy if exists plans_delete on public.subscription_plans;
create policy plans_delete on public.subscription_plans for delete to authenticated
  using (public.current_role_key() = 'super_admin');

alter table public.global_settings enable row level security;
drop policy if exists settings_select on public.global_settings;
create policy settings_select on public.global_settings for select to authenticated using (true);
drop policy if exists settings_update on public.global_settings;
create policy settings_update on public.global_settings for update to authenticated
  using (public.current_role_key() = 'super_admin');

alter table public.business_settings enable row level security;
drop policy if exists business_settings_isolation on public.business_settings;
create policy business_settings_isolation on public.business_settings for all to authenticated
  using (business_id = public.current_business_id())
  with check (business_id = public.current_business_id());


-- ── App jin functions ko call karti hai, un pe execute ki ijazat ───────────
-- Postgres mein functions bydefault PUBLIC ko milti hain, magar sarih grant
-- rehne se baad mein koi revoke sab kuch tor nahi deta.
do $$
declare fn text;
begin
  foreach fn in array array[
    'public.current_business_id()',
    'public.current_branch_id()',
    'public.current_role_key()',
    'public.can_see_whole_business()',
    'public.current_customer_id()',
    'public.can_access_order(uuid)',
    'public.redeem_coupon(uuid, uuid, uuid, numeric)',
    'public.receive_purchase_order(uuid)',
    'public.calculate_payroll(uuid, date, date)',
    'public.nearby_branches(double precision, double precision, double precision)',
    'public.get_super_admin_stats()',
    'public.get_platform_report(timestamptz, timestamptz)',
    'public.create_business_and_owner(text, text, text, text, text)',
    'public.place_online_order(uuid, text, jsonb, timestamptz, text, timestamptz, text, text)',
    'public.rate_order(uuid, integer, text)',
    'public.mark_all_notifications_read(uuid)'
  ]
  loop
    begin
      execute format('grant execute on function %s to authenticated', fn);
    exception when others then
      raise notice 'Grant skip %: %', fn, sqlerrm;
    end;
  end loop;
end $$;


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 15 — STORAGE  (logo aur tasaweer ke liye)
-- ════════════════════════════════════════════════════════════════════════════

insert into storage.buckets (id, name, public)
values ('public_assets', 'public_assets', true)
on conflict (id) do nothing;

drop policy if exists "public_assets_read" on storage.objects;
create policy "public_assets_read" on storage.objects for select
  using (bucket_id = 'public_assets');

drop policy if exists "public_assets_write" on storage.objects;
create policy "public_assets_write" on storage.objects for insert to authenticated
  with check (bucket_id = 'public_assets');

drop policy if exists "public_assets_update" on storage.objects;
create policy "public_assets_update" on storage.objects for update to authenticated
  using (bucket_id = 'public_assets');

drop policy if exists "public_assets_delete" on storage.objects;
create policy "public_assets_delete" on storage.objects for delete to authenticated
  using (bucket_id = 'public_assets'
         and public.current_role_key() in ('super_admin','business_owner'));


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 15b — PURANE SCHEMA KE SAATH COMPATIBILITY
-- ════════════════════════════════════════════════════════════════════════════
--
--  Aap ke database mein pehle se kuch columns ho sakte hain jo is app ke
--  purane version ne banaye thay — jaise `inventory.item_name` jo NOT NULL
--  hai, jab ke ab `name` istemal hota hai. Aisa har column har insert ko rok
--  deta hai.
--
--  Yahan sirf UN columns ki NOT NULL pabandi hataayi jati hai jo ye app ab
--  likhti hi nahi. Jo columns app waqai bharti hai (jaise `branches.name`,
--  `customers.name`) wo NOT NULL hi rehte hain.
--
--  Koi column delete nahi hota, koi data zaya nahi hota.

do $$
declare
  r      record;
  spec   record;
  legacy text;
begin
  for spec in
    select * from (values
      ('businesses', array['id','name','legal_name','phone','email','address',
                           'logo_url','currency','tax_percent','tax_label',
                           'tax_inclusive','discount_silver','discount_gold',
                           'discount_platinum','invoice_footer','receipt_footer',
                           'owner_id','is_active','created_at','updated_at']),
      ('branches',   array['id','business_id','name','branch_code','address','city',
                           'state','postal_code','phone','whatsapp','email',
                           'is_franchise','manager_id','status','business_hours',
                           'images','latitude','longitude','google_place_id',
                           'created_at','updated_at']),
      ('users',      array['id','auth_uid','email','name','phone','avatar_url','role',
                           'business_id','branch_id','is_active','employment_type',
                           'monthly_salary','joining_date','cnic','emergency_contact',
                           'bank_account','created_at']),
      ('services',   array['id','business_id','branch_id','name','category','price',
                           'is_active','created_at']),
      ('inventory',  array['id','business_id','branch_id','name','category','unit',
                           'stock','low_stock_threshold','unit_cost','supplier_id',
                           'image_url','notes','is_active','created_at','updated_at']),
      ('coupons',    array['id','business_id','branch_id','code','description',
                           'discount_type','value','min_order_total','max_discount',
                           'valid_from','valid_until','usage_limit','used_count',
                           'per_customer_limit','is_active','created_at']),
      ('piece_rates', array['id','business_id','employee_id','garment_category',
                            'work_type','rate','is_active','created_at'])
    ) as t(tbl, cols)
  loop
    if to_regclass('public.' || spec.tbl) is null then continue; end if;

    for r in
      select column_name
      from information_schema.columns
      where table_schema = 'public'
        and table_name   = spec.tbl
        and is_nullable  = 'NO'
        and column_default is null
        and not (column_name = any (spec.cols))
    loop
      execute format('alter table public.%I alter column %I drop not null',
                     spec.tbl, r.column_name);
      raise notice 'Purana column relax kiya: %.%', spec.tbl, r.column_name;
    end loop;
  end loop;
end $$;


-- Purane `item_name` aur naye `name` ko aapas mein sync kar dete hain, taake
-- dono naam wale columns khali na rahen.
do $$
begin
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'inventory'
      and column_name = 'item_name'
  ) then
    execute 'update public.inventory set name = item_name
             where name is null and item_name is not null';
    execute 'update public.inventory set item_name = name
             where item_name is null and name is not null';
  end if;
end $$;


-- ════════════════════════════════════════════════════════════════════════════
--  SECTION 16 — SEED DATA
-- ════════════════════════════════════════════════════════════════════════════

do $$
declare
  v_business_id uuid := '00000000-0000-0000-0000-000000000001';
  v_branch_id   uuid := '00000000-0000-0000-0000-000000000101';
  v_admin_uid   uuid;
  v_owner_uid   uuid;
begin
  -- ── Business settings ────────────────────────────────────────────────────
  update public.businesses
  set name        = coalesce(nullif(name, ''), 'My Laundry'),
      currency    = coalesce(currency, 'PKR'),
      tax_label   = coalesce(tax_label, 'Tax'),
      is_active   = true
  where id = v_business_id;

  insert into public.business_settings (business_id)
  values (v_business_id) on conflict (business_id) do nothing;

  -- ── Users ────────────────────────────────────────────────────────────────
  v_admin_uid := public.ensure_auth_user(
    'superadmin@laundrypro.com', 'Admin@12345', 'Super Admin',
    'super_admin', v_business_id, v_branch_id);

  v_owner_uid := public.ensure_auth_user(
    'owner@laundrypro.com', 'Owner@12345', 'Business Owner',
    'business_owner', v_business_id, v_branch_id);

  update public.businesses set owner_id = v_owner_uid where id = v_business_id;

  -- ── Subscription plans ───────────────────────────────────────────────────
  insert into public.subscription_plans (name, price, billing_cycle, features)
  select * from (values
    ('Starter', 0::numeric,    'monthly', '["1 branch","500 orders/month","Basic reports"]'::jsonb),
    ('Growth',  2500::numeric, 'monthly', '["3 branches","Unlimited orders","All reports","Payroll"]'::jsonb),
    ('Pro',     6000::numeric, 'monthly', '["Unlimited branches","Franchise management","Priority support"]'::jsonb)
  ) as t(name, price, billing_cycle, features)
  where not exists (select 1 from public.subscription_plans);

  -- ── Rate list ────────────────────────────────────────────────────────────
  insert into public.services (business_id, name, category, price, is_active)
  select v_business_id, t.name, t.category, t.price, true
  from (values
    ('Shirt',            'Wash & Iron', 100::numeric),
    ('Pant',             'Wash & Iron', 120::numeric),
    ('Shalwar Kameez',   'Wash & Iron', 150::numeric),
    ('Bedsheet',         'Wash & Iron', 200::numeric),
    ('Shirt',            'Iron Only',    40::numeric),
    ('Pant',             'Iron Only',    50::numeric),
    ('Coat',             'Dry Clean',   300::numeric),
    ('Suit (2 pc)',      'Dry Clean',   500::numeric),
    ('Blanket (Single)', 'Dry Clean',   500::numeric),
    ('Blanket (Double)', 'Dry Clean',   800::numeric),
    ('Curtain',          'Dry Clean',   350::numeric)
  ) as t(name, category, price)
  where not exists (
    select 1 from public.services s
    where s.business_id = v_business_id and s.name = t.name and s.category = t.category
  );

  -- ── Catalog: services → items → per-branch qeemat ────────────────────────
  -- POS, customer app aur Services & Pricing screen — teeno yehi parhte hain.
  insert into public.service_categories (business_id, name, sort_order)
  select v_business_id, t.name, t.ord
  from (values ('Wash & Iron', 1), ('Iron Only', 2), ('Dry Clean', 3)) as t(name, ord)
  where not exists (
    select 1 from public.service_categories c
    where c.business_id = v_business_id and c.name = t.name
  );

  insert into public.items (business_id, category_id, name, unit)
  select v_business_id, c.id, t.item, 'piece'
  from (values
    ('Wash & Iron', 'Shirt'),          ('Wash & Iron', 'Pant'),
    ('Wash & Iron', 'Shalwar Kameez'), ('Wash & Iron', 'Bedsheet'),
    ('Iron Only',   'Shirt'),          ('Iron Only',   'Pant'),
    ('Dry Clean',   'Coat'),           ('Dry Clean',   'Suit (2 pc)'),
    ('Dry Clean',   'Blanket'),        ('Dry Clean',   'Curtain')
  ) as t(cat, item)
  join public.service_categories c
    on c.business_id = v_business_id and c.name = t.cat
  where not exists (
    select 1 from public.items i
    where i.business_id = v_business_id and i.category_id = c.id and i.name = t.item
  );

  -- Har mojooda branch ke liye qeematein
  insert into public.branch_prices
    (branch_id, category_id, item_id, price, turnaround_hours, is_available)
  select b.id, i.category_id, i.id, t.price, 48, true
  from (values
    ('Wash & Iron', 'Shirt',          100::numeric),
    ('Wash & Iron', 'Pant',           120::numeric),
    ('Wash & Iron', 'Shalwar Kameez', 150::numeric),
    ('Wash & Iron', 'Bedsheet',       200::numeric),
    ('Iron Only',   'Shirt',           40::numeric),
    ('Iron Only',   'Pant',            50::numeric),
    ('Dry Clean',   'Coat',           300::numeric),
    ('Dry Clean',   'Suit (2 pc)',    500::numeric),
    ('Dry Clean',   'Blanket',        500::numeric),
    ('Dry Clean',   'Curtain',        350::numeric)
  ) as t(cat, item, price)
  join public.service_categories c
    on c.business_id = v_business_id and c.name = t.cat
  join public.items i
    on i.business_id = v_business_id and i.category_id = c.id and i.name = t.item
  join public.branches b
    on b.business_id = v_business_id
  where not exists (
    select 1 from public.branch_prices p
    where p.branch_id = b.id and p.item_id = i.id
  );

  -- ── Piece rates (workers ki kamai inhi se banti hai) ─────────────────────
  insert into public.piece_rates (business_id, garment_category, work_type, rate)
  select v_business_id, t.garment, t.work, t.rate
  from (values
    ('Shirt',   'iron', 20::numeric),
    ('Pant',    'iron', 25::numeric),
    ('Suit',    'iron', 80::numeric),
    ('Coat',    'iron', 100::numeric),
    ('Blanket', 'iron', 150::numeric),
    ('Shirt',   'wash', 15::numeric),
    ('Pant',    'wash', 18::numeric)
  ) as t(garment, work, rate)
  on conflict do nothing;

  -- ── Inventory ────────────────────────────────────────────────────────────
  insert into public.inventory
    (business_id, branch_id, name, category, unit, low_stock_threshold, unit_cost)
  select v_business_id, v_branch_id, t.name, t.category, t.unit, t.threshold, t.cost
  from (values
    ('Detergent Powder', 'Detergents',       'Kg',      10::numeric, 250::numeric),
    ('Fabric Softener',  'Softeners',        'Liters',   5::numeric, 400::numeric),
    ('Stain Remover',    'Chemicals',        'Bottles',  5::numeric, 350::numeric),
    ('Wire Hangers',     'Hangers',          'Pcs',    100::numeric,  15::numeric),
    ('Packing Bags',     'Packing Material', 'Pcs',    200::numeric,   8::numeric)
  ) as t(name, category, unit, threshold, cost)
  where not exists (
    select 1 from public.inventory i
    where i.business_id = v_business_id and i.name = t.name
  );

  -- ── Welcome coupon ───────────────────────────────────────────────────────
  insert into public.coupons
    (business_id, code, description, discount_type, value, max_discount, min_order_total)
  values
    (v_business_id, 'WELCOME10', 'Pehle order pe 10% off', 'percent', 10, 500, 500)
  on conflict do nothing;

  raise notice 'Seed mukammal. Super Admin: superadmin@laundrypro.com / Admin@12345';
  raise notice 'Owner: owner@laundrypro.com / Owner@12345 — passwords fauran badlein!';
end $$;


-- ════════════════════════════════════════════════════════════════════════════
--  DONE — verify karne ke liye
-- ════════════════════════════════════════════════════════════════════════════
--
--  1. RLS har table pe on hai?
--       select tablename, rowsecurity from pg_tables
--       where schemaname = 'public' order by tablename;
--     -- sab pe true hona chahiye
--
--  2. Users ban gaye?
--       select email, role, is_active from public.users order by role;
--
--  3. Rate list aa gayi?
--       select category, name, price from public.services order by category, name;
--
--  ⚠️ Login karte hi dono passwords badal dein.
-- ============================================================================
