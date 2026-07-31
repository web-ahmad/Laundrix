-- ============================================================================
-- LaundryPro AI — Phase 2: POS & Billing
-- ============================================================================
-- 0001_foundation.sql ke baad chalayein. Idempotent hai.
--
--   1. Tax settings + membership discount rates (businesses pe)
--   2. coupons table (validation + usage tracking ke saath)
--   3. order_payments table (split / partial payment)
--   4. orders pe discount breakdown columns
--   5. RLS policies
-- ============================================================================


-- ────────────────────────────────────────────────────────────────────────────
-- 1. BUSINESS SETTINGS — tax aur membership discounts
-- ────────────────────────────────────────────────────────────────────────────
alter table public.businesses
  add column if not exists tax_label            text not null default 'Tax',
  add column if not exists tax_inclusive        boolean not null default false,
  add column if not exists discount_silver      numeric(5,2) not null default 0,
  add column if not exists discount_gold        numeric(5,2) not null default 5,
  add column if not exists discount_platinum    numeric(5,2) not null default 10,
  add column if not exists invoice_footer       text,
  add column if not exists receipt_footer       text;

-- tax_percent 0001 mein add ho chuka tha; agar kisi wajah se na ho to:
alter table public.businesses
  add column if not exists tax_percent numeric(5,2) not null default 0;


-- ────────────────────────────────────────────────────────────────────────────
-- 2. COUPONS
-- ────────────────────────────────────────────────────────────────────────────
create table if not exists public.coupons (
  id              uuid primary key default gen_random_uuid(),
  business_id     uuid not null references public.businesses(id) on delete cascade,
  branch_id       uuid references public.branches(id) on delete cascade,
  code            text not null,
  description     text,
  -- 'percent' => value 10 ka matlab 10%
  -- 'fixed'   => value 200 ka matlab Rs. 200 off
  discount_type   text not null default 'percent'
                    check (discount_type in ('percent', 'fixed')),
  value           numeric(10,2) not null default 0,
  min_order_total numeric(10,2) not null default 0,
  max_discount    numeric(10,2),           -- percent coupons pe cap
  valid_from      timestamptz,
  valid_until     timestamptz,
  usage_limit     integer,                 -- null = unlimited
  used_count      integer not null default 0,
  per_customer_limit integer,              -- null = unlimited
  is_active       boolean not null default true,
  created_at      timestamptz not null default now()
);

-- Ek business mein ek hi code (case-insensitive)
create unique index if not exists coupons_business_code_uniq
  on public.coupons (business_id, upper(code));

create index if not exists coupons_business_idx on public.coupons (business_id);

-- Kis customer ne kaunsa coupon kitni baar use kiya
create table if not exists public.coupon_redemptions (
  id          uuid primary key default gen_random_uuid(),
  coupon_id   uuid not null references public.coupons(id) on delete cascade,
  order_id    uuid references public.orders(id) on delete set null,
  customer_id uuid references public.customers(id) on delete set null,
  amount      numeric(10,2) not null default 0,
  created_at  timestamptz not null default now()
);

create index if not exists coupon_redemptions_coupon_idx
  on public.coupon_redemptions (coupon_id);
create index if not exists coupon_redemptions_customer_idx
  on public.coupon_redemptions (customer_id);


-- ────────────────────────────────────────────────────────────────────────────
-- 3. ORDER PAYMENTS — split / partial payment
-- ────────────────────────────────────────────────────────────────────────────
-- Pehle order pe sirf ek paid_amount tha, is liye "aadha cash aadha card"
-- record hi nahi ho sakta tha.
create table if not exists public.order_payments (
  id          uuid primary key default gen_random_uuid(),
  order_id    uuid not null references public.orders(id) on delete cascade,
  business_id uuid references public.businesses(id) on delete cascade,
  branch_id   uuid references public.branches(id) on delete set null,
  method      text not null,               -- Cash / Card / JazzCash / EasyPaisa / ...
  amount      numeric(10,2) not null,
  reference   text,                        -- transaction id, last 4 digits, etc.
  received_by uuid references public.users(id) on delete set null,
  paid_at     timestamptz not null default now(),
  created_at  timestamptz not null default now()
);

create index if not exists order_payments_order_idx
  on public.order_payments (order_id);
create index if not exists order_payments_business_idx
  on public.order_payments (business_id);

-- paid_amount / outstanding_amount ko payments se sync rakhne wala trigger
create or replace function public.sync_order_paid_amount()
returns trigger
language plpgsql
security definer set search_path = public
as $$
declare
  target_order uuid;
  total_paid   numeric(10,2);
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


-- ────────────────────────────────────────────────────────────────────────────
-- 4. ORDERS — discount breakdown
-- ────────────────────────────────────────────────────────────────────────────
-- 'discount' ab kul discount rehta hai; ye columns batate hain wo aaya kahan se
-- (reporting ke liye zaroori — konsa coupon kitna kharcha kara raha hai).
alter table public.orders
  add column if not exists manual_discount      numeric(10,2) not null default 0,
  add column if not exists coupon_discount      numeric(10,2) not null default 0,
  add column if not exists membership_discount  numeric(10,2) not null default 0,
  add column if not exists tax_percent          numeric(5,2)  not null default 0,
  add column if not exists coupon_id            uuid references public.coupons(id) on delete set null;

-- Purane orders ka manual_discount backfill
update public.orders
set manual_discount = discount
where manual_discount = 0 and discount > 0;


-- ────────────────────────────────────────────────────────────────────────────
-- 5. COUPON REDEEM — atomic validation + usage increment
-- ────────────────────────────────────────────────────────────────────────────
-- Client-side check race condition ka shikar hota hai (do cashier ek hi waqt
-- aakhri coupon use kar lete hain). Is liye increment DB mein atomic hai.
create or replace function public.redeem_coupon(
  p_coupon_id   uuid,
  p_order_id    uuid,
  p_customer_id uuid,
  p_amount      numeric
)
returns boolean
language plpgsql
security definer set search_path = public
as $$
declare
  c public.coupons%rowtype;
  used_by_customer integer;
begin
  select * into c from public.coupons where id = p_coupon_id for update;

  if not found or not c.is_active then
    return false;
  end if;

  if c.usage_limit is not null and c.used_count >= c.usage_limit then
    return false;
  end if;

  if c.per_customer_limit is not null and p_customer_id is not null then
    select count(*) into used_by_customer
    from public.coupon_redemptions
    where coupon_id = p_coupon_id and customer_id = p_customer_id;

    if used_by_customer >= c.per_customer_limit then
      return false;
    end if;
  end if;

  update public.coupons set used_count = used_count + 1 where id = p_coupon_id;

  insert into public.coupon_redemptions (coupon_id, order_id, customer_id, amount)
  values (p_coupon_id, p_order_id, p_customer_id, p_amount);

  return true;
end;
$$;


-- ────────────────────────────────────────────────────────────────────────────
-- 6. RLS
-- ────────────────────────────────────────────────────────────────────────────
alter table public.coupons enable row level security;

drop policy if exists coupons_read on public.coupons;
create policy coupons_read on public.coupons for select to authenticated
  using (business_id = public.current_business_id());

-- Coupon banana/badalna sirf management ka kaam hai.
drop policy if exists coupons_write on public.coupons;
create policy coupons_write on public.coupons for insert to authenticated
  with check (business_id = public.current_business_id()
              and public.can_see_whole_business());

drop policy if exists coupons_update on public.coupons;
create policy coupons_update on public.coupons for update to authenticated
  using (business_id = public.current_business_id());

drop policy if exists coupons_delete on public.coupons;
create policy coupons_delete on public.coupons for delete to authenticated
  using (business_id = public.current_business_id()
         and public.can_see_whole_business());

alter table public.coupon_redemptions enable row level security;

drop policy if exists coupon_redemptions_rw on public.coupon_redemptions;
create policy coupon_redemptions_rw on public.coupon_redemptions for all to authenticated
  using (exists (select 1 from public.coupons c
                 where c.id = coupon_redemptions.coupon_id
                   and c.business_id = public.current_business_id()))
  with check (exists (select 1 from public.coupons c
                      where c.id = coupon_redemptions.coupon_id
                        and c.business_id = public.current_business_id()));

alter table public.order_payments enable row level security;

drop policy if exists order_payments_rw on public.order_payments;
create policy order_payments_rw on public.order_payments for all to authenticated
  using (exists (select 1 from public.orders o
                 where o.id = order_payments.order_id
                   and o.business_id = public.current_business_id()))
  with check (exists (select 1 from public.orders o
                      where o.id = order_payments.order_id
                        and o.business_id = public.current_business_id()));


-- ============================================================================
-- DONE.
--
-- Test coupon banane ke liye (business_id apna daal kar):
--
--   insert into public.coupons (business_id, code, discount_type, value, max_discount)
--   values (public.current_business_id(), 'WELCOME10', 'percent', 10, 500);
-- ============================================================================
