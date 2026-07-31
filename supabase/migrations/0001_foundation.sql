-- ============================================================================
-- LaundryPro AI — Phase 1: Foundation
-- ============================================================================
-- Ye migration Supabase SQL Editor mein paste kar ke run karein.
-- Idempotent hai: dobara chalane se kuch kharab nahi hota.
--
-- Kya karta hai:
--   1. businesses table banata hai (abhi mojood nahi thi)
--   2. Har table pe business_id / branch_id ko proper FK banata hai
--   3. Order number ko DB sequence pe le jata hai (duplicate rokta hai)
--   4. Missing columns add karta hai (branch GPS, customer branch, order dates)
--   5. RLS ON karta hai + policies lagata hai  <-- SABSE AHEM
-- ============================================================================


-- ────────────────────────────────────────────────────────────────────────────
-- 0. Helper: updated_at auto-touch
-- ────────────────────────────────────────────────────────────────────────────
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;


-- ────────────────────────────────────────────────────────────────────────────
-- 1. BUSINESSES  (parent tenant — abhi tak mojood hi nahi thi)
-- ────────────────────────────────────────────────────────────────────────────
create table if not exists public.businesses (
  id            uuid primary key default gen_random_uuid(),
  name          text not null,
  legal_name    text,
  phone         text,
  email         text,
  address       text,
  logo_url      text,
  currency      text not null default 'PKR',
  tax_percent   numeric(5,2) not null default 0,
  owner_id      uuid,
  is_active     boolean not null default true,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

-- Purana hardcoded 'biz_1' — ek real row bana kar usay migrate karte hain.
insert into public.businesses (id, name, currency)
values ('00000000-0000-0000-0000-000000000001', 'My Laundry', 'PKR')
on conflict (id) do nothing;


-- ────────────────────────────────────────────────────────────────────────────
-- 2. BRANCHES  (missing columns add karte hain)
-- ────────────────────────────────────────────────────────────────────────────
create table if not exists public.branches (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now()
);

alter table public.branches
  add column if not exists business_id     uuid,
  add column if not exists name            text,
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

-- Default branch (purana 'br_1')
insert into public.branches (id, business_id, name, branch_code, address, phone)
values (
  '00000000-0000-0000-0000-000000000101',
  '00000000-0000-0000-0000-000000000001',
  'Main Branch', 'BR-001', '-', '-'
)
on conflict (id) do nothing;


-- ────────────────────────────────────────────────────────────────────────────
-- 3. business_id / branch_id ko text se uuid pe migrate karna
--    (abhi 'biz_1' / 'br_1' jaisi text values pari hain)
-- ────────────────────────────────────────────────────────────────────────────
do $$
declare
  t          text;
  col        text;
  coltype    text;
  default_id uuid;
begin
  foreach t in array array['users','orders','customers','employees','services','inventory','expenses','branches']
  loop
    if to_regclass('public.' || t) is null then
      continue;
    end if;

    foreach col in array array['business_id','branch_id']
    loop
      -- branches table ka apna branch_id nahi hota.
      if t = 'branches' and col = 'branch_id' then
        continue;
      end if;

      select data_type into coltype
      from information_schema.columns
      where table_schema = 'public' and table_name = t and column_name = col;

      if coltype is null then
        -- column hi nahi hai -> bana do
        execute format('alter table public.%I add column %I uuid', t, col);
        coltype := 'uuid';
      end if;

      default_id := case when col = 'business_id'
                    then '00000000-0000-0000-0000-000000000001'::uuid
                    else '00000000-0000-0000-0000-000000000101'::uuid end;

      if coltype <> 'uuid' then
        -- Purana DEFAULT (jaise 'biz_1') text hai; Postgres us ko khud uuid
        -- mein cast nahi kar sakta, is liye type badalne se pehle hata dete hain.
        execute format('alter table public.%I alter column %I drop default', t, col);

        -- Jo values uuid nahi lagtin ('biz_1', 'br_1') unhein default uuid se
        -- badal do. null ki jagah asal value is liye ke column NOT NULL ho
        -- sakta hai — tab null set karna fail kar deta.
        execute format(
          'update public.%I set %I = %L where %I is null or %I !~ ''^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$''',
          t, col, default_id::text, col, col);

        execute format(
          'alter table public.%I alter column %I type uuid using %I::uuid', t, col, col);
      end if;

      -- Column pehle se uuid ho magar default text chhod gaya ho — wo bhi saaf.
      execute format('alter table public.%I alter column %I drop default', t, col);

      -- khali values ko default pe set kar do
      execute format('update public.%I set %I = %L where %I is null', t, col, default_id, col);
    end loop;
  end loop;
end $$;

-- Foreign keys
alter table public.branches  drop constraint if exists branches_business_fk;
alter table public.branches  add  constraint branches_business_fk
  foreign key (business_id) references public.businesses(id) on delete cascade;

do $$
declare t text;
begin
  foreach t in array array['users','orders','customers','employees','services','inventory','expenses']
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


-- ────────────────────────────────────────────────────────────────────────────
-- 4. ORDERS — missing columns + order number sequence
-- ────────────────────────────────────────────────────────────────────────────
alter table public.orders
  add column if not exists pickup_date            timestamptz,
  add column if not exists special_instructions   text,
  add column if not exists estimated_completion   timestamptz,
  add column if not exists customer_signature_url text,
  add column if not exists created_by             uuid;

-- Order number ab DB generate karega -> do device ek hi number nahi de sakte
create sequence if not exists public.order_number_seq start with 1242;

create or replace function public.set_order_number()
returns trigger
language plpgsql
as $$
begin
  if new.order_number is null or new.order_number = '' then
    new.order_number := 'LPR-' || lpad(nextval('public.order_number_seq')::text, 6, '0');
  end if;
  return new;
end;
$$;

drop trigger if exists orders_set_number on public.orders;
create trigger orders_set_number
  before insert on public.orders
  for each row execute function public.set_order_number();

-- Purane orders se sequence ko aage badha do (taake clash na ho)
select setval(
  'public.order_number_seq',
  greatest(
    coalesce((select max(nullif(regexp_replace(order_number, '\D', '', 'g'), ''))::bigint
              from public.orders), 1241),
    1241
  )
);

drop trigger if exists orders_touch on public.orders;
create trigger orders_touch before update on public.orders
  for each row execute function public.touch_updated_at();

create unique index if not exists orders_number_uniq on public.orders (order_number);


-- ────────────────────────────────────────────────────────────────────────────
-- 5. CUSTOMERS — missing columns (Dart entity mein hain, DB mein nahi thay)
-- ────────────────────────────────────────────────────────────────────────────
alter table public.customers
  add column if not exists default_branch_id  uuid references public.branches(id) on delete set null,
  add column if not exists current_latitude   double precision,
  add column if not exists current_longitude  double precision,
  add column if not exists auth_uid           uuid,
  add column if not exists updated_at         timestamptz not null default now();

drop trigger if exists customers_touch on public.customers;
create trigger customers_touch before update on public.customers
  for each row execute function public.touch_updated_at();


-- ────────────────────────────────────────────────────────────────────────────
-- 6. ROW LEVEL SECURITY  ⚠️ SABSE AHEM HISSA
-- ────────────────────────────────────────────────────────────────────────────
-- Abhi RLS band hai. Publishable key (jo APK ke andar hoti hai) se koi bhi
-- aap ke saare users ke email/phone aur customers ka data padh sakta hai.
-- Ye policies har row ko us ke business/branch tak mehdood kar deti hain.

-- Helper: logged-in user ka business
create or replace function public.current_business_id()
returns uuid
language sql stable security definer set search_path = public
as $$
  select business_id from public.users where auth_uid = auth.uid() limit 1;
$$;

-- Helper: logged-in user ka branch
create or replace function public.current_branch_id()
returns uuid
language sql stable security definer set search_path = public
as $$
  select branch_id from public.users where auth_uid = auth.uid() limit 1;
$$;

-- Helper: logged-in user ka role
create or replace function public.current_role_key()
returns text
language sql stable security definer set search_path = public
as $$
  select role from public.users where auth_uid = auth.uid() limit 1;
$$;

-- Helper: kya ye user pura business dekh sakta hai? (owner/admin/manager)
create or replace function public.can_see_whole_business()
returns boolean
language sql stable security definer set search_path = public
as $$
  select coalesce(public.current_role_key() in
    ('super_admin', 'business_owner', 'branch_manager'), false);
$$;

-- ── users ───────────────────────────────────────────────────────────────────
alter table public.users enable row level security;

drop policy if exists users_select on public.users;
create policy users_select on public.users for select to authenticated
  using (
    auth_uid = auth.uid()                                  -- apni row hamesha
    or (business_id = public.current_business_id()          -- ya same business
        and public.can_see_whole_business())
  );

drop policy if exists users_insert on public.users;
create policy users_insert on public.users for insert to authenticated
  with check (auth_uid = auth.uid() or public.can_see_whole_business());

drop policy if exists users_update on public.users;
create policy users_update on public.users for update to authenticated
  using (auth_uid = auth.uid()
         or (business_id = public.current_business_id() and public.can_see_whole_business()));

drop policy if exists users_delete on public.users;
create policy users_delete on public.users for delete to authenticated
  using (business_id = public.current_business_id() and public.can_see_whole_business());

-- ── business-scoped tables (branch-aware) ───────────────────────────────────
-- orders / customers / services / inventory / expenses / employees / branches
do $$
declare
  t             text;
  has_branch    boolean;
  branch_scoped boolean;
  using_expr    text;
begin
  foreach t in array array['orders','customers','services','inventory','expenses','employees','branches']
  loop
    if to_regclass('public.' || t) is null then continue; end if;

    -- Har table pe branch_id nahi hota (jaise branches khud), is liye policy
    -- likhne se pehle column ki mojoodgi check karte hain.
    select exists (
      select 1 from information_schema.columns
      where table_schema = 'public' and table_name = t and column_name = 'branch_id'
    ) into has_branch;

    -- orders / inventory / expenses branch-wise alag hone chahiye;
    -- customers / services / branches business-wide shared hain.
    branch_scoped := has_branch and t in ('orders', 'inventory', 'expenses');

    if branch_scoped then
      using_expr := 'business_id = public.current_business_id() and ('
        || ' public.can_see_whole_business()'
        || ' or branch_id is null'
        || ' or branch_id = public.current_branch_id()'
        || ')';
    else
      using_expr := 'business_id = public.current_business_id()';
    end if;

    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists %I on public.%I', t || '_rw', t);
    execute format(
      'create policy %I on public.%I for all to authenticated
         using (%s)
         with check (business_id = public.current_business_id())',
      t || '_rw', t, using_expr);
  end loop;
end $$;

-- ── order_garments (parent order ke through scope hota hai) ─────────────────
alter table public.order_garments enable row level security;

drop policy if exists order_garments_rw on public.order_garments;
create policy order_garments_rw on public.order_garments for all to authenticated
  using (
    exists (
      select 1 from public.orders o
      where o.id = order_garments.order_id
        and o.business_id = public.current_business_id()
    )
  )
  with check (
    exists (
      select 1 from public.orders o
      where o.id = order_garments.order_id
        and o.business_id = public.current_business_id()
    )
  );

-- ── businesses ──────────────────────────────────────────────────────────────
alter table public.businesses enable row level security;

drop policy if exists businesses_select on public.businesses;
create policy businesses_select on public.businesses for select to authenticated
  using (id = public.current_business_id() or public.current_role_key() = 'super_admin');

drop policy if exists businesses_update on public.businesses;
create policy businesses_update on public.businesses for update to authenticated
  using (
    (id = public.current_business_id() and public.current_role_key() in ('business_owner','super_admin'))
    or public.current_role_key() = 'super_admin'
  );


-- ============================================================================
-- DONE.
--
-- Verify karne ke liye ye chalayein — har table pe rowsecurity = true hona chahiye:
--
--   select tablename, rowsecurity from pg_tables
--   where schemaname = 'public' order by tablename;
--
-- ⚠️ NOTE: RLS ON hone ke baad signup flow tab tak block rahega jab tak
-- naye user ki users-row na bane. Isi liye users_insert policy mein
-- "auth_uid = auth.uid()" rakha hai — apni row khud bana sakta hai.
-- ============================================================================
