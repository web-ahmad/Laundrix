-- 0009_saas_features.sql

-- 1. Create Subscription Plans table
CREATE TABLE IF NOT EXISTS public.subscription_plans (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  price numeric NOT NULL,
  billing_cycle text DEFAULT 'monthly',
  features jsonb DEFAULT '[]',
  is_active boolean DEFAULT true,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- RLS for subscription_plans
ALTER TABLE public.subscription_plans ENABLE ROW LEVEL SECURITY;

CREATE POLICY plans_select ON public.subscription_plans 
FOR SELECT USING (true); -- Anyone can see plans

CREATE POLICY plans_insert ON public.subscription_plans 
FOR INSERT WITH CHECK (public.current_role_key() = 'super_admin');

CREATE POLICY plans_update ON public.subscription_plans 
FOR UPDATE USING (public.current_role_key() = 'super_admin');

CREATE POLICY plans_delete ON public.subscription_plans 
FOR DELETE USING (public.current_role_key() = 'super_admin');


-- 2. Create Global Settings table (Singleton pattern)
CREATE TABLE IF NOT EXISTS public.global_settings (
  id int PRIMARY KEY DEFAULT 1,
  app_name text,
  theme_color text,
  logo_url text,
  stripe_secret_key text,
  stripe_publishable_key text,
  jazzcash_merchant_id text,
  jazzcash_password text,
  smtp_host text,
  smtp_port text,
  smtp_user text,
  smtp_pass text,
  updated_at timestamptz DEFAULT now()
);

-- Insert default row
INSERT INTO public.global_settings (id, app_name) 
VALUES (1, 'LaundryPro AI') 
ON CONFLICT DO NOTHING;

-- RLS for global_settings
ALTER TABLE public.global_settings ENABLE ROW LEVEL SECURITY;

CREATE POLICY settings_select ON public.global_settings 
FOR SELECT USING (true); -- Public/authenticated can view settings like app_name, theme_color, etc.

CREATE POLICY settings_update ON public.global_settings 
FOR UPDATE USING (public.current_role_key() = 'super_admin');


-- 3. Create public_assets storage bucket if it doesn't exist
INSERT INTO storage.buckets (id, name, public) 
VALUES ('public_assets', 'public_assets', true)
ON CONFLICT (id) DO NOTHING;

-- Storage policies for public_assets
CREATE POLICY "Public Access" 
ON storage.objects FOR SELECT 
USING (bucket_id = 'public_assets');

CREATE POLICY "Super Admin Insert" 
ON storage.objects FOR INSERT 
WITH CHECK (
  bucket_id = 'public_assets' AND 
  EXISTS (
    SELECT 1 FROM public.users 
    WHERE auth_uid = auth.uid() AND role = 'super_admin'
  )
);

CREATE POLICY "Super Admin Update" 
ON storage.objects FOR UPDATE 
USING (
  bucket_id = 'public_assets' AND 
  EXISTS (
    SELECT 1 FROM public.users 
    WHERE auth_uid = auth.uid() AND role = 'super_admin'
  )
);

CREATE POLICY "Super Admin Delete" 
ON storage.objects FOR DELETE 
USING (
  bucket_id = 'public_assets' AND 
  EXISTS (
    SELECT 1 FROM public.users 
    WHERE auth_uid = auth.uid() AND role = 'super_admin'
  )
);
