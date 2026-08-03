-- 0008_super_admin_stats.sql

-- Allow Super Admin to see all users
DROP POLICY IF EXISTS users_select ON public.users;
CREATE POLICY users_select ON public.users FOR SELECT TO authenticated
  USING (
    auth_uid = auth.uid()
    OR (business_id = public.current_business_id() AND public.can_see_whole_business())
    OR public.current_role_key() = 'super_admin'
  );

-- Create an RPC to fetch global stats for Super Admin efficiently
CREATE OR REPLACE FUNCTION public.get_super_admin_stats()
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_total_businesses int;
  v_total_users int;
  v_total_orders int;
  v_monthly_revenue numeric;
BEGIN
  -- Verify super admin
  IF NOT EXISTS (
    SELECT 1 FROM public.users 
    WHERE auth_uid = auth.uid() AND role = 'super_admin'
  ) THEN
    RAISE EXCEPTION 'Only Super Admins can perform this action';
  END IF;

  SELECT count(*) INTO v_total_businesses FROM public.businesses;
  SELECT count(*) INTO v_total_users FROM public.users;
  SELECT count(*) INTO v_total_orders FROM public.orders;
  
  SELECT coalesce(sum(total_amount), 0) INTO v_monthly_revenue 
  FROM public.orders 
  WHERE created_at >= date_trunc('month', current_date);

  RETURN json_build_object(
    'total_businesses', v_total_businesses,
    'total_users', v_total_users,
    'total_orders', v_total_orders,
    'monthly_revenue', v_monthly_revenue
  );
END;
$$;
