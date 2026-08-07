-- ============================================================================
-- LaundryPro AI — Customer portal: data scoping + ordering
-- ============================================================================
-- 0013_platform_reports.sql ke baad chalayein. Idempotent hai.
--
-- ⚠️ SECURITY FIX
-- 0001 ki orders policy branch ke hisab se thi:
--     business_id = current_business_id()
--     and (can_see_whole_business() or branch_id is null
--          or branch_id = current_branch_id())
--
-- Customer ke liye `can_see_whole_business()` false hota hai, magar us ka
-- `branch_id` aksar null hota hai — is liye `branch_id is null` wali shart
-- poori ho jati thi aur logged-in customer BAAQI SAB customers ke orders
-- (naam, phone, raqam) parh sakta tha. `customers` table bhi poore business
-- ke liye khuli thi.
--
-- Ab customer sirf apna data dekhta hai. Staff par koi farq nahi parta.
-- ============================================================================


-- ────────────────────────────────────────────────────────────────────────────
-- 1. Logged-in customer kaun hai
-- ────────────────────────────────────────────────────────────────────────────
create or replace function public.current_customer_id()
returns uuid
language sql stable security definer set search_path = public
as $$
  select id from public.customers where auth_uid = auth.uid() limit 1;
$$;

-- Purane customers jo POS se bane thay aur baad mein sign up kiya —
-- unhein email/phone se link kar dete hain taake portal khali na lage.
update public.customers c
set auth_uid = u.auth_uid
from public.users u
where c.auth_uid is null
  and u.role = 'customer'
  and u.auth_uid is not null
  and c.business_id = u.business_id
  and (
    (c.email is not null and c.email <> '' and lower(c.email) = lower(u.email))
    or (c.phone is not null and c.phone <> '' and c.phone = u.phone)
  );

create index if not exists customers_auth_uid_idx on public.customers (auth_uid);


-- ────────────────────────────────────────────────────────────────────────────
-- 2. Ek hi jagah tay hota hai ke kaun sa order kis ko dikhe
-- ────────────────────────────────────────────────────────────────────────────
-- orders, order_garments aur order_payments teeno isi function se guzarte
-- hain, warna teen jagah alag alag mantiq reh jati aur koi na koi bhool jata.
create or replace function public.can_access_order(p_order_id uuid)
returns boolean
language plpgsql stable security definer set search_path = public
as $$
declare
  o        public.orders%rowtype;
  role_key text;
begin
  select * into o from public.orders where id = p_order_id;
  if not found then
    return false;
  end if;

  if o.business_id is distinct from public.current_business_id() then
    return false;
  end if;

  role_key := public.current_role_key();

  if role_key = 'customer' then
    return o.customer_id = public.current_customer_id();
  end if;

  if public.can_see_whole_business() then
    return true;
  end if;

  return o.branch_id is null or o.branch_id = public.current_branch_id();
end;
$$;


-- ────────────────────────────────────────────────────────────────────────────
-- 3. ORDERS
-- ────────────────────────────────────────────────────────────────────────────
drop policy if exists orders_rw on public.orders;
create policy orders_rw on public.orders for all to authenticated
  using (
    business_id = public.current_business_id()
    and case
          when public.current_role_key() = 'customer'
            then customer_id = public.current_customer_id()
          when public.can_see_whole_business()
            then true
          else branch_id is null or branch_id = public.current_branch_id()
        end
  )
  with check (
    business_id = public.current_business_id()
    -- Customer apne naam ke alawa kisi ka order nahi bana sakta.
    and (
      public.current_role_key() <> 'customer'
      or customer_id = public.current_customer_id()
    )
  );


-- ────────────────────────────────────────────────────────────────────────────
-- 4. ORDER CHILDREN
-- ────────────────────────────────────────────────────────────────────────────
drop policy if exists order_garments_rw on public.order_garments;
create policy order_garments_rw on public.order_garments for all to authenticated
  using (public.can_access_order(order_id))
  with check (public.can_access_order(order_id));

drop policy if exists order_payments_rw on public.order_payments;
create policy order_payments_rw on public.order_payments for all to authenticated
  using (public.can_access_order(order_id))
  with check (public.can_access_order(order_id));


-- ────────────────────────────────────────────────────────────────────────────
-- 5. CUSTOMERS — apni hi profile
-- ────────────────────────────────────────────────────────────────────────────
drop policy if exists customers_rw on public.customers;
create policy customers_rw on public.customers for all to authenticated
  using (
    business_id = public.current_business_id()
    and (
      public.current_role_key() <> 'customer'
      or auth_uid = auth.uid()
    )
  )
  with check (
    business_id = public.current_business_id()
    and (
      public.current_role_key() <> 'customer'
      or auth_uid = auth.uid()
    )
  );


-- ────────────────────────────────────────────────────────────────────────────
-- 6. Customer ko services aur branches dikhni chahiyen
-- ────────────────────────────────────────────────────────────────────────────
-- Ye pehle se business-wide readable hain (0001), magar online order ke liye
-- customer ko sirf padhne ki ijazat honi chahiye — likhne ki nahi.
drop policy if exists services_rw on public.services;
create policy services_rw on public.services for all to authenticated
  using (business_id = public.current_business_id())
  with check (
    business_id = public.current_business_id()
    and public.current_role_key() <> 'customer'
  );

drop policy if exists branches_rw on public.branches;
create policy branches_rw on public.branches for all to authenticated
  using (business_id = public.current_business_id())
  with check (
    business_id = public.current_business_id()
    and public.current_role_key() <> 'customer'
  );


-- ────────────────────────────────────────────────────────────────────────────
-- 7. Order pe customer ki tafseelat
-- ────────────────────────────────────────────────────────────────────────────
alter table public.orders
  add column if not exists pickup_address     text,
  add column if not exists delivery_address   text,
  add column if not exists pickup_slot        text,
  add column if not exists is_online_order    boolean not null default false,
  add column if not exists customer_rating    integer
                             check (customer_rating between 1 and 5),
  add column if not exists customer_review    text,
  add column if not exists rated_at           timestamptz;


-- ────────────────────────────────────────────────────────────────────────────
-- 8. Customer khud order banaye — order number aur branch mehfooz rahen
-- ────────────────────────────────────────────────────────────────────────────
-- Customer ko orders table pe seedha insert dene ke bajaye ek function se
-- guzarte hain: yahan qeematein server par ginti jati hain, taake koi
-- client se apna hi total na bhej de.
create or replace function public.place_online_order(
  p_branch_id     uuid,
  p_service_type  text,
  p_items         jsonb,          -- [{category, service_type, quantity, unit_price}]
  p_pickup_date   timestamptz,
  p_pickup_slot   text,
  p_delivery_date timestamptz,
  p_address       text,
  p_notes         text
)
returns uuid
language plpgsql
security definer set search_path = public
as $$
declare
  v_customer   public.customers%rowtype;
  v_business   public.businesses%rowtype;
  v_order_id   uuid;
  v_item       jsonb;
  v_subtotal   numeric(12,2) := 0;
  v_discount   numeric(12,2) := 0;
  v_tax        numeric(12,2) := 0;
  v_total      numeric(12,2) := 0;
  v_tier_pct   numeric(5,2)  := 0;
begin
  select * into v_customer
  from public.customers where auth_uid = auth.uid() limit 1;

  if not found then
    raise exception 'Customer profile nahi mili';
  end if;

  select * into v_business
  from public.businesses where id = v_customer.business_id;

  -- Qeemat server par ginte hain — client se aaya hua total qabool nahi.
  for v_item in select * from jsonb_array_elements(p_items)
  loop
    v_subtotal := v_subtotal
      + (coalesce((v_item->>'quantity')::numeric, 0)
         * coalesce((v_item->>'unit_price')::numeric, 0));
  end loop;

  if v_subtotal <= 0 then
    raise exception 'Order khali hai';
  end if;

  v_tier_pct := case lower(coalesce(v_customer.membership_tier, 'silver'))
                  when 'gold'     then coalesce(v_business.discount_gold, 0)
                  when 'platinum' then coalesce(v_business.discount_platinum, 0)
                  else coalesce(v_business.discount_silver, 0)
                end;

  v_discount := round(v_subtotal * (v_tier_pct / 100), 2);
  v_tax      := round((v_subtotal - v_discount)
                      * (coalesce(v_business.tax_percent, 0) / 100), 2);
  v_total    := v_subtotal - v_discount + v_tax;

  insert into public.orders (
    business_id, branch_id, customer_id, customer_name, customer_phone,
    status, priority, service_type,
    subtotal, discount, membership_discount, tax, tax_percent,
    total_amount, paid_amount, outstanding_amount,
    pickup_date, pickup_slot, delivery_date,
    pickup_address, delivery_address,
    notes, is_online_order,
    qr_code, barcode_data, status_history
  ) values (
    v_customer.business_id, p_branch_id, v_customer.id,
    v_customer.name, v_customer.phone,
    'pending', 'normal', coalesce(p_service_type, 'Laundry'),
    v_subtotal, v_discount, v_discount, v_tax,
    coalesce(v_business.tax_percent, 0),
    v_total, 0, v_total,
    p_pickup_date, p_pickup_slot, p_delivery_date,
    p_address, p_address,
    p_notes, true,
    extract(epoch from now())::bigint::text,
    lpad((extract(epoch from now())::bigint % 1000000000000)::text, 12, '0'),
    '[]'::jsonb
  )
  returning id into v_order_id;

  insert into public.order_garments
    (order_id, category, service_type, quantity, unit_price, total_price)
  select
    v_order_id,
    item->>'category',
    item->>'service_type',
    coalesce((item->>'quantity')::numeric, 1),
    coalesce((item->>'unit_price')::numeric, 0),
    coalesce((item->>'quantity')::numeric, 1)
      * coalesce((item->>'unit_price')::numeric, 0)
  from jsonb_array_elements(p_items) as item;

  return v_order_id;
end;
$$;


-- ────────────────────────────────────────────────────────────────────────────
-- 9. Customer apne order ko rating de
-- ────────────────────────────────────────────────────────────────────────────
create or replace function public.rate_order(
  p_order_id uuid,
  p_rating   integer,
  p_review   text
)
returns boolean
language plpgsql
security definer set search_path = public
as $$
declare
  v_customer_id uuid;
begin
  if p_rating < 1 or p_rating > 5 then
    raise exception 'Rating 1 se 5 ke darmiyan honi chahiye';
  end if;

  v_customer_id := public.current_customer_id();

  -- Sirf apne, aur sirf delivered order ki rating.
  update public.orders
  set customer_rating = p_rating,
      customer_review = p_review,
      rated_at        = now()
  where id = p_order_id
    and customer_id = v_customer_id
    and status = 'delivered';

  return found;
end;
$$;


-- ============================================================================
-- DONE.
--
-- Verify (customer ban kar login karne ke baad):
--   select public.current_customer_id();          -- apni id aani chahiye
--   select count(*) from public.orders;           -- sirf apne orders
--   select count(*) from public.customers;        -- 1 aana chahiye
-- ============================================================================
