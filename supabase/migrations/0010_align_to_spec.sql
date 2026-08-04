-- =========================================================================
-- Phase 1: Database Schema Alignment to Architecture Spec
-- =========================================================================

-- 1. TENANCY & BUSINESS SETTINGS
CREATE TABLE IF NOT EXISTS public.business_settings (
  business_id uuid PRIMARY KEY REFERENCES public.businesses(id) ON DELETE CASCADE,
  whatsapp_template_new_order text,
  whatsapp_template_ready text,
  tax_percent numeric(5,2) DEFAULT 0.00,
  allow_partial_payment boolean DEFAULT true,
  auto_generate_customer_login boolean DEFAULT true
);

-- Ensure RLS on business_settings
ALTER TABLE public.business_settings ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS business_settings_isolation ON public.business_settings;
CREATE POLICY business_settings_isolation ON public.business_settings 
  FOR ALL USING (business_id = public.current_business_id());

-- 2. SERVICES & PRICING
CREATE TABLE IF NOT EXISTS public.service_categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  name text NOT NULL,
  icon text,
  sort_order int DEFAULT 0,
  is_active boolean DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.service_categories ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS service_categories_isolation ON public.service_categories;
CREATE POLICY service_categories_isolation ON public.service_categories 
  FOR ALL USING (business_id = public.current_business_id());

CREATE TABLE IF NOT EXISTS public.items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  name text NOT NULL,
  unit text DEFAULT 'piece' CHECK (unit IN ('piece', 'kg')),
  image_url text,
  is_active boolean DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.items ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS items_isolation ON public.items;
CREATE POLICY items_isolation ON public.items 
  FOR ALL USING (business_id = public.current_business_id());

CREATE TABLE IF NOT EXISTS public.branch_prices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES public.branches(id) ON DELETE CASCADE,
  category_id uuid NOT NULL REFERENCES public.service_categories(id) ON DELETE CASCADE,
  item_id uuid NOT NULL REFERENCES public.items(id) ON DELETE CASCADE,
  price numeric(10,2) NOT NULL DEFAULT 0,
  express_price numeric(10,2) DEFAULT 0,
  turnaround_hours int DEFAULT 48,
  is_available boolean DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(branch_id, category_id, item_id)
);
ALTER TABLE public.branch_prices ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS branch_prices_isolation ON public.branch_prices;
CREATE POLICY branch_prices_isolation ON public.branch_prices 
  FOR ALL USING (branch_id IN (SELECT id FROM public.branches WHERE business_id = public.current_business_id()));

-- 3. UPDATE CUSTOMERS TABLE
ALTER TABLE public.customers
  ADD COLUMN IF NOT EXISTS username text,
  ADD COLUMN IF NOT EXISTS password_hash text,
  ADD COLUMN IF NOT EXISTS must_change_password boolean DEFAULT true,
  ADD COLUMN IF NOT EXISTS total_orders int DEFAULT 0,
  ADD COLUMN IF NOT EXISTS total_spent numeric(12,2) DEFAULT 0.00,
  ADD COLUMN IF NOT EXISTS outstanding_balance numeric(12,2) DEFAULT 0.00,
  ADD COLUMN IF NOT EXISTS source text DEFAULT 'walk_in',
  ADD COLUMN IF NOT EXISTS created_by uuid REFERENCES public.users(id);

-- 4. UPDATE ORDERS TABLE
ALTER TABLE public.orders
  ADD COLUMN IF NOT EXISTS source text DEFAULT 'counter',
  ADD COLUMN IF NOT EXISTS order_type text DEFAULT 'dropoff',
  ADD COLUMN IF NOT EXISTS delivery_type text DEFAULT 'self_collect',
  ADD COLUMN IF NOT EXISTS priority text DEFAULT 'normal',
  ADD COLUMN IF NOT EXISTS promised_at timestamptz,
  ADD COLUMN IF NOT EXISTS delivered_at timestamptz,
  ADD COLUMN IF NOT EXISTS subtotal numeric(12,2) DEFAULT 0.00,
  ADD COLUMN IF NOT EXISTS discount numeric(12,2) DEFAULT 0.00,
  ADD COLUMN IF NOT EXISTS tax numeric(12,2) DEFAULT 0.00,
  ADD COLUMN IF NOT EXISTS delivery_fee numeric(12,2) DEFAULT 0.00,
  ADD COLUMN IF NOT EXISTS paid_amount numeric(12,2) DEFAULT 0.00,
  ADD COLUMN IF NOT EXISTS due_amount numeric(12,2) DEFAULT 0.00,
  ADD COLUMN IF NOT EXISTS payment_status text DEFAULT 'unpaid',
  ADD COLUMN IF NOT EXISTS payment_method text,
  ADD COLUMN IF NOT EXISTS cancelled_reason text,
  ADD COLUMN IF NOT EXISTS created_by uuid REFERENCES public.users(id);

-- 5. ORDER TRACKING & STAFF ASSIGNMENTS
CREATE TABLE IF NOT EXISTS public.order_status_history (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  from_status text,
  to_status text NOT NULL,
  changed_by uuid REFERENCES public.users(id),
  note text,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.order_status_history ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS order_status_history_isolation ON public.order_status_history;
CREATE POLICY order_status_history_isolation ON public.order_status_history 
  FOR ALL USING (order_id IN (SELECT id FROM public.orders WHERE business_id = public.current_business_id()));

CREATE TABLE IF NOT EXISTS public.order_assignments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  order_item_id uuid, -- Nullable for whole order
  staff_id uuid NOT NULL REFERENCES public.users(id),
  stage text NOT NULL,
  assigned_qty int DEFAULT 1,
  piece_rate_snapshot numeric(10,2) DEFAULT 0.00,
  earning numeric(10,2) DEFAULT 0.00,
  status text DEFAULT 'pending',
  assigned_by uuid REFERENCES public.users(id),
  assigned_at timestamptz DEFAULT now(),
  started_at timestamptz,
  completed_at timestamptz
);
ALTER TABLE public.order_assignments ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS order_assignments_isolation ON public.order_assignments;
CREATE POLICY order_assignments_isolation ON public.order_assignments 
  FOR ALL USING (order_id IN (SELECT id FROM public.orders WHERE business_id = public.current_business_id()));
