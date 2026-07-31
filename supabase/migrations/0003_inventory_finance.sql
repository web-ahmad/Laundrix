-- ============================================================================
-- LaundryPro AI — Phase 3: Inventory & Finance
-- ============================================================================
-- 0002_pos_billing.sql ke baad chalayein. Idempotent hai.
--
--   1. inventory (proper columns) + stock transactions ledger
--   2. suppliers + purchase orders + supplier payments
--   3. expenses (proper columns)
--   4. Finance ke liye reporting views
--   5. RLS
-- ============================================================================


-- ────────────────────────────────────────────────────────────────────────────
-- 1. INVENTORY
-- ────────────────────────────────────────────────────────────────────────────
create table if not exists public.inventory (
  id         uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now()
);

alter table public.inventory
  add column if not exists business_id          uuid,
  add column if not exists branch_id            uuid,
  add column if not exists name                 text,
  add column if not exists category             text not null default 'Chemicals',
  add column if not exists unit                 text not null default 'Pcs',
  add column if not exists stock                numeric(12,2) not null default 0,
  add column if not exists low_stock_threshold  numeric(12,2) not null default 0,
  add column if not exists unit_cost            numeric(12,2) not null default 0,
  add column if not exists supplier_id          uuid,
  add column if not exists image_url            text,
  add column if not exists notes                text,
  add column if not exists is_active            boolean not null default true,
  add column if not exists updated_at           timestamptz not null default now();

create index if not exists inventory_business_branch_idx
  on public.inventory (business_id, branch_id);

drop trigger if exists inventory_touch on public.inventory;
create trigger inventory_touch before update on public.inventory
  for each row execute function public.touch_updated_at();


-- Stock ka ledger — har aamad/kharch ki alag row.
--
-- Stock ko seedha update karne ke bajaye ledger rakhna zaroori hai: warna
-- "detergent kahan gaya" ka jawab kabhi nahi milta.
create table if not exists public.inventory_transactions (
  id             uuid primary key default gen_random_uuid(),
  business_id    uuid,
  branch_id      uuid,
  item_id        uuid not null references public.inventory(id) on delete cascade,
  -- purchase = stock aaya, consume = istemal hua,
  -- waste = zaya hua, adjust = ginti theek ki
  type           text not null default 'adjust'
                   check (type in ('purchase', 'consume', 'waste', 'adjust', 'return')),
  quantity_delta numeric(12,2) not null,   -- + ya − dono ho sakta hai
  unit_cost      numeric(12,2) not null default 0,
  reference      text,                     -- PO number, order number, etc.
  note           text,
  created_by     uuid references public.users(id) on delete set null,
  created_at     timestamptz not null default now()
);

create index if not exists inventory_tx_item_idx
  on public.inventory_transactions (item_id, created_at desc);

-- Ledger ki har row ke baad item ka stock dobara jama karo.
create or replace function public.sync_inventory_stock()
returns trigger
language plpgsql
security definer set search_path = public
as $$
declare
  target uuid;
begin
  target := coalesce(new.item_id, old.item_id);

  update public.inventory
  set stock = coalesce(
        (select sum(quantity_delta)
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


-- ────────────────────────────────────────────────────────────────────────────
-- 2. SUPPLIERS
-- ────────────────────────────────────────────────────────────────────────────
create table if not exists public.suppliers (
  id              uuid primary key default gen_random_uuid(),
  business_id     uuid not null references public.businesses(id) on delete cascade,
  name            text not null,
  contact_person  text,
  phone           text,
  whatsapp        text,
  email           text,
  address         text,
  payment_terms   text,               -- 'Cash', '15 days', '30 days', ...
  opening_balance numeric(12,2) not null default 0,
  notes           text,
  is_active       boolean not null default true,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

create index if not exists suppliers_business_idx on public.suppliers (business_id);

alter table public.inventory drop constraint if exists inventory_supplier_fk;
alter table public.inventory add constraint inventory_supplier_fk
  foreign key (supplier_id) references public.suppliers(id) on delete set null;


-- ────────────────────────────────────────────────────────────────────────────
-- 3. PURCHASE ORDERS
-- ────────────────────────────────────────────────────────────────────────────
create table if not exists public.purchase_orders (
  id            uuid primary key default gen_random_uuid(),
  business_id   uuid not null references public.businesses(id) on delete cascade,
  branch_id     uuid references public.branches(id) on delete set null,
  supplier_id   uuid references public.suppliers(id) on delete set null,
  po_number     text,
  status        text not null default 'draft'
                  check (status in ('draft', 'ordered', 'received', 'cancelled')),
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

create index if not exists purchase_orders_business_idx
  on public.purchase_orders (business_id, status);

create sequence if not exists public.po_number_seq start with 1;

create or replace function public.set_po_number()
returns trigger
language plpgsql
as $$
begin
  if new.po_number is null or new.po_number = '' then
    new.po_number := 'PO-' || lpad(nextval('public.po_number_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

drop trigger if exists purchase_orders_set_number on public.purchase_orders;
create trigger purchase_orders_set_number
  before insert on public.purchase_orders
  for each row execute function public.set_po_number();

drop trigger if exists purchase_orders_touch on public.purchase_orders;
create trigger purchase_orders_touch before update on public.purchase_orders
  for each row execute function public.touch_updated_at();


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

create index if not exists purchase_order_items_po_idx
  on public.purchase_order_items (po_id);


-- PO 'received' hote hi uski saari items ka stock khud barh jaye.
create or replace function public.receive_purchase_order(p_po_id uuid)
returns boolean
language plpgsql
security definer set search_path = public
as $$
declare
  po public.purchase_orders%rowtype;
  it public.purchase_order_items%rowtype;
begin
  select * into po from public.purchase_orders where id = p_po_id for update;

  if not found or po.status = 'received' or po.status = 'cancelled' then
    return false;
  end if;

  for it in
    select * from public.purchase_order_items where po_id = p_po_id
  loop
    if it.item_id is not null then
      insert into public.inventory_transactions
        (business_id, branch_id, item_id, type, quantity_delta, unit_cost, reference)
      values
        (po.business_id, po.branch_id, it.item_id, 'purchase',
         it.quantity, it.unit_cost, po.po_number);

      -- Aakhri khareed ki qeemat item pe rakh do.
      update public.inventory
      set unit_cost = it.unit_cost
      where id = it.item_id;
    end if;
  end loop;

  update public.purchase_orders
  set status = 'received', received_date = now()
  where id = p_po_id;

  return true;
end;
$$;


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

create index if not exists supplier_payments_supplier_idx
  on public.supplier_payments (supplier_id);


-- Kis vendor ka kitna baqi hai.
create or replace view public.supplier_balances as
select
  s.id           as supplier_id,
  s.business_id,
  s.name,
  s.opening_balance
    + coalesce(po.total_ordered, 0)
    - coalesce(pay.total_paid, 0) as balance,
  coalesce(po.total_ordered, 0)   as total_purchased,
  coalesce(pay.total_paid, 0)     as total_paid
from public.suppliers s
left join (
  select supplier_id, sum(total) as total_ordered
  from public.purchase_orders
  where status = 'received'
  group by supplier_id
) po on po.supplier_id = s.id
left join (
  select supplier_id, sum(amount) as total_paid
  from public.supplier_payments
  group by supplier_id
) pay on pay.supplier_id = s.id;


-- ────────────────────────────────────────────────────────────────────────────
-- 4. EXPENSES
-- ────────────────────────────────────────────────────────────────────────────
create table if not exists public.expenses (
  id         uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now()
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


-- ────────────────────────────────────────────────────────────────────────────
-- 5. FINANCE REPORTING
-- ────────────────────────────────────────────────────────────────────────────
-- Rozana ki aamdani (jo waqai wasool hui — orders ka total nahi).
create or replace view public.daily_revenue as
select
  o.business_id,
  o.branch_id,
  date_trunc('day', p.paid_at) as day,
  sum(p.amount)                as revenue,
  count(distinct o.id)         as orders_count
from public.order_payments p
join public.orders o on o.id = p.order_id
group by o.business_id, o.branch_id, date_trunc('day', p.paid_at);

create or replace view public.daily_expenses as
select
  business_id,
  branch_id,
  date_trunc('day', expense_date) as day,
  sum(amount)                     as expenses
from public.expenses
group by business_id, branch_id, date_trunc('day', expense_date);


-- ────────────────────────────────────────────────────────────────────────────
-- 6. RLS
-- ────────────────────────────────────────────────────────────────────────────
-- inventory / expenses pe policies 0001 mein lag chuki hain (branch-scoped),
-- yahan sirf naye tables.

do $$
declare t text;
begin
  foreach t in array array['suppliers', 'purchase_orders', 'supplier_payments']
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists %I on public.%I', t || '_rw', t);
    execute format($f$
      create policy %I on public.%I for all to authenticated
      using (business_id = public.current_business_id())
      with check (business_id = public.current_business_id())
    $f$, t || '_rw', t);
  end loop;
end $$;

-- Child tables parent ke through scope hote hain.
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


-- ============================================================================
-- DONE.
--
-- Note: inventory.stock ko seedha update na karein — hamesha
-- inventory_transactions mein row daalein, trigger stock khud jama karta hai.
-- ============================================================================
