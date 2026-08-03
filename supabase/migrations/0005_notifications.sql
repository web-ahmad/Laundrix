-- ============================================================================
-- LaundryPro AI — Phase 4: Notifications
-- ============================================================================
-- 0004_workforce_payroll.sql ke baad chalayein. Idempotent hai.
--
--   1. notifications       — in-app + push notifications store
--   2. device_tokens       — FCM push ke liye (Firebase baad mein)
--   3. notification_settings — per-user channel toggles
--   4. Auto-triggers:
--        a. Order status change  (6 statuses)
--        b. Low stock alert
--        c. Payroll paid
--   5. RLS policies
-- ============================================================================


-- ────────────────────────────────────────────────────────────────────────────
-- 1. NOTIFICATION TYPE ENUM
-- ────────────────────────────────────────────────────────────────────────────
do $$ begin
  create type public.notification_type as enum (
    'order_received',
    'washing_started',
    'ironing_started',
    'ready_for_pickup',
    'out_for_delivery',
    'delivered',
    'payment_reminder',
    'low_stock',
    'payroll_paid',
    'birthday_greet',
    'system'
  );
exception when duplicate_object then null; end $$;


-- ────────────────────────────────────────────────────────────────────────────
-- 2. NOTIFICATIONS TABLE
-- ────────────────────────────────────────────────────────────────────────────
create table if not exists public.notifications (
  id              uuid primary key default gen_random_uuid(),
  business_id     uuid not null references public.businesses(id) on delete cascade,
  -- Recipient: staff ya customer user ID (users.id)
  recipient_id    uuid not null references public.users(id) on delete cascade,
  type            public.notification_type not null default 'system',
  title           text not null,
  body            text not null,
  -- Extra context: order_id, item_id etc. JSON mein
  data            jsonb not null default '{}',
  is_read         boolean not null default false,
  read_at         timestamptz,
  created_at      timestamptz not null default now()
);

-- Indexes
create index if not exists notifications_recipient_unread_idx
  on public.notifications (recipient_id, is_read, created_at desc);

create index if not exists notifications_business_idx
  on public.notifications (business_id, created_at desc);


-- ────────────────────────────────────────────────────────────────────────────
-- 3. DEVICE TOKENS (FCM push ke liye — Firebase baad mein add hoga)
-- ────────────────────────────────────────────────────────────────────────────
create table if not exists public.device_tokens (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references public.users(id) on delete cascade,
  fcm_token   text not null,
  platform    text not null default 'android' check (platform in ('android', 'ios', 'web')),
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- Ek user ke ek platform pe ek hi active token
create unique index if not exists device_tokens_user_platform_uniq
  on public.device_tokens (user_id, platform) where is_active = true;


-- ────────────────────────────────────────────────────────────────────────────
-- 4. NOTIFICATION SETTINGS (per-user channel toggles)
-- ────────────────────────────────────────────────────────────────────────────
create table if not exists public.notification_settings (
  id                      uuid primary key default gen_random_uuid(),
  user_id                 uuid not null references public.users(id) on delete cascade,
  business_id             uuid not null references public.businesses(id) on delete cascade,

  -- Channel toggles
  push_enabled            boolean not null default true,
  sms_enabled             boolean not null default false,
  whatsapp_enabled        boolean not null default true,

  -- Per-trigger toggles
  order_status_enabled    boolean not null default true,
  payment_reminder_enabled boolean not null default true,
  low_stock_enabled       boolean not null default true,
  payroll_enabled         boolean not null default true,
  birthday_enabled        boolean not null default true,

  -- WhatsApp/SMS template (editable)
  order_ready_template    text not null default
    'Hi {{customer_name}}, aap ka order ({{order_number}}) ready hai! 👕✨ Total: Rs. {{total_amount}}. LaundryPro se shukriya!',

  updated_at              timestamptz not null default now(),
  created_at              timestamptz not null default now(),

  unique (user_id, business_id)
);


-- ────────────────────────────────────────────────────────────────────────────
-- 5. HELPER: notification insert karne wala function
-- ────────────────────────────────────────────────────────────────────────────
create or replace function public.create_notification(
  p_business_id   uuid,
  p_recipient_id  uuid,
  p_type          public.notification_type,
  p_title         text,
  p_body          text,
  p_data          jsonb default '{}'
) returns uuid
language plpgsql
security definer
as $$
declare
  v_id uuid;
begin
  -- Check: recipient is_active hona chahiye
  if not exists (
    select 1 from public.users
    where id = p_recipient_id and is_active = true
  ) then
    return null;
  end if;

  insert into public.notifications
    (business_id, recipient_id, type, title, body, data)
  values
    (p_business_id, p_recipient_id, p_type, p_title, p_body, p_data)
  returning id into v_id;

  return v_id;
end;
$$;


-- ────────────────────────────────────────────────────────────────────────────
-- 6. ORDER STATUS CHANGE TRIGGER
--    Status badlne pe customer ko notification jati hai
-- ────────────────────────────────────────────────────────────────────────────
create or replace function public.notify_order_status_change()
returns trigger
language plpgsql
security definer
as $$
declare
  v_customer_user_id  uuid;
  v_notif_type        public.notification_type;
  v_title             text;
  v_body              text;
  v_order_num         text;
begin
  -- Status same raha to kuch nahi karna
  if old.status = new.status then
    return new;
  end if;

  -- Customer ka user ID dhundo (agar POS customer hai, may be null)
  select u.id into v_customer_user_id
  from public.customers c
  join public.users u on u.auth_uid = c.auth_uid
  where c.id = new.customer_id
  limit 1;

  -- Koi user nahi mila to skip
  if v_customer_user_id is null then
    return new;
  end if;

  v_order_num := new.order_number;

  -- Status ke mutabiq notification type aur message
  case new.status
    when 'pending' then
      v_notif_type := 'order_received';
      v_title := 'Order Mila! 🎉';
      v_body  := 'Aap ka order ' || v_order_num || ' receive ho gaya. Jald shuru hoga!';
    when 'washing' then
      v_notif_type := 'washing_started';
      v_title := 'Washing Shuru ✨';
      v_body  := 'Order ' || v_order_num || ' ki washing shuru ho gayi hai.';
    when 'ironing' then
      v_notif_type := 'ironing_started';
      v_title := 'Ironing Ho Rahi Hai 👔';
      v_body  := 'Order ' || v_order_num || ' ab ironing stage pe hai.';
    when 'ready' then
      v_notif_type := 'ready_for_pickup';
      v_title := 'Order Ready! 🎊';
      v_body  := 'Aap ka order ' || v_order_num || ' ready hai. Please aakar le jayein ya delivery wait karein!';
    when 'out_for_delivery' then
      v_notif_type := 'out_for_delivery';
      v_title := 'Delivery Pe Nikal Gaya 🚴';
      v_body  := 'Order ' || v_order_num || ' delivery ke liye nikal chuka hai. Thodi der mein pahonch jayega!';
    when 'delivered' then
      v_notif_type := 'delivered';
      v_title := 'Delivered! ✅';
      v_body  := 'Order ' || v_order_num || ' deliver ho gaya. Aap ki service ke liye shukriya!';
    else
      return new; -- drying, packing, cancelled — customer ko notify nahi
  end case;

  perform public.create_notification(
    new.business_id,
    v_customer_user_id,
    v_notif_type,
    v_title,
    v_body,
    jsonb_build_object(
      'order_id',     new.id,
      'order_number', v_order_num,
      'status',       new.status
    )
  );

  return new;
end;
$$;

drop trigger if exists trg_notify_order_status on public.orders;
create trigger trg_notify_order_status
  after update on public.orders
  for each row execute function public.notify_order_status_change();


-- ────────────────────────────────────────────────────────────────────────────
-- 7. LOW STOCK TRIGGER
--    Inventory item reorder_level se neeche jaaye to owner ko notification
-- ────────────────────────────────────────────────────────────────────────────
create or replace function public.notify_low_stock()
returns trigger
language plpgsql
security definer
as $$
declare
  v_owner_id    uuid;
  v_reorder_lvl numeric;
begin
  -- Sirf tab jab stock giri ho
  if new.stock >= old.stock then
    return new;
  end if;

  -- Business owner ka user ID
  select id into v_owner_id
  from public.users
  where business_id = new.business_id
    and role = 'business_owner'
    and is_active = true
  limit 1;

  if v_owner_id is null then return new; end if;

  -- Reorder level — low_stock_threshold column
  v_reorder_lvl := coalesce(new.low_stock_threshold, 5);

  if new.stock <= v_reorder_lvl then
    perform public.create_notification(
      new.business_id,
      v_owner_id,
      'low_stock',
      'Low Stock Alert ⚠️',
      new.name || ' sirf ' || new.stock::text || ' ' || coalesce(new.unit, 'units') || ' reh gaye hain!',
      jsonb_build_object(
        'item_id',      new.id,
        'item_name',    new.name,
        'quantity',     new.stock,
        'reorder_level', v_reorder_lvl
      )
    );
  end if;

  return new;
end;
$$;

drop trigger if exists trg_notify_low_stock on public.inventory;
create trigger trg_notify_low_stock
  after update on public.inventory
  for each row execute function public.notify_low_stock();


-- ────────────────────────────────────────────────────────────────────────────
-- 8. PAYROLL PAID TRIGGER
--    Payslip mark_as_paid hone pe employee ko notification
-- ────────────────────────────────────────────────────────────────────────────
create or replace function public.notify_payroll_paid()
returns trigger
language plpgsql
security definer
as $$
declare
  v_net_pay   numeric;
begin
  -- Sirf tab jab status 'paid' hua ho (draft/approved se paid)
  if not (old.status <> 'paid' and new.status = 'paid') then
    return new;
  end if;

  v_net_pay := coalesce(new.net_payable, new.base_salary + new.piece_earnings, 0);

  perform public.create_notification(
    new.business_id,
    new.employee_id,
    'payroll_paid',
    'Salary Mili! 💰',
    'Aap ki ' || to_char(new.period_start, 'Month YYYY') || ' ki salary Rs. ' ||
      to_char(v_net_pay, 'FM999,999,999') || ' receive ho gayi!',
    jsonb_build_object(
      'payslip_id',    new.id,
      'period_start',  new.period_start,
      'net_payable',   v_net_pay
    )
  );

  return new;
end;
$$;

drop trigger if exists trg_notify_payroll_paid on public.payslips;
create trigger trg_notify_payroll_paid
  after update on public.payslips
  for each row execute function public.notify_payroll_paid();


-- ────────────────────────────────────────────────────────────────────────────
-- 9. MARK ALL READ FUNCTION (Flutter se call hogi)
-- ────────────────────────────────────────────────────────────────────────────
create or replace function public.mark_all_notifications_read(p_recipient_id uuid)
returns void
language plpgsql
security definer
as $$
begin
  update public.notifications
  set is_read = true, read_at = now()
  where recipient_id = p_recipient_id
    and is_read = false;
end;
$$;


-- ────────────────────────────────────────────────────────────────────────────
-- 10. RLS
-- ────────────────────────────────────────────────────────────────────────────
alter table public.notifications enable row level security;
alter table public.device_tokens enable row level security;
alter table public.notification_settings enable row level security;

-- Notifications: sirf apni notifications
drop policy if exists notifications_select on public.notifications;
create policy notifications_select on public.notifications
  for select using (
    recipient_id = (
      select id from public.users where auth_uid = auth.uid() limit 1
    )
  );

drop policy if exists notifications_update on public.notifications;
create policy notifications_update on public.notifications
  for update using (
    recipient_id = (
      select id from public.users where auth_uid = auth.uid() limit 1
    )
  );

-- Management sirf apne business ki notifications dekh sakti hai (admin view)
drop policy if exists notifications_mgmt_select on public.notifications;
create policy notifications_mgmt_select on public.notifications
  for select using (
    business_id in (
      select business_id from public.users
      where auth_uid = auth.uid()
        and role in ('super_admin', 'business_owner', 'branch_manager')
    )
  );

-- Device tokens: sirf apna
drop policy if exists device_tokens_all on public.device_tokens;
create policy device_tokens_all on public.device_tokens
  for all using (
    user_id = (
      select id from public.users where auth_uid = auth.uid() limit 1
    )
  );

-- Notification settings: sirf apna
drop policy if exists notif_settings_all on public.notification_settings;
create policy notif_settings_all on public.notification_settings
  for all using (
    user_id = (
      select id from public.users where auth_uid = auth.uid() limit 1
    )
  );
