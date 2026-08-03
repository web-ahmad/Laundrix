-- 0007_admin_create_owner.sql

-- Enable pgcrypto if not already enabled
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Create an RPC to allow Super Admin to create a Business and an Owner user
-- without requiring an Edge Function or logging out of the client app.

CREATE OR REPLACE FUNCTION public.create_business_and_owner(
  p_business_name text,
  p_owner_name text,
  p_owner_email text,
  p_owner_phone text,
  p_owner_password text
) RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER -- Runs with privileges of the function creator (postgres role)
AS $$
DECLARE
  v_business_id uuid;
  v_branch_id uuid;
  v_user_id uuid;
  v_encrypted_pw text;
BEGIN
  -- 1. Check if caller is super_admin
  IF NOT EXISTS (
    SELECT 1 FROM public.users 
    WHERE auth_uid = auth.uid() AND role = 'super_admin'
  ) THEN
    RAISE EXCEPTION 'Only Super Admins can perform this action';
  END IF;

  -- 2. Create the Business
  INSERT INTO public.businesses (name, email, phone)
  VALUES (p_business_name, p_owner_email, p_owner_phone)
  RETURNING id INTO v_business_id;

  -- 3. Create the Main Branch
  INSERT INTO public.branches (business_id, name)
  VALUES (v_business_id, 'Main Branch')
  RETURNING id INTO v_branch_id;

  -- 4. Create the Auth User (in auth.users)
  -- Generate a random UUID for the new user
  v_user_id := gen_random_uuid();
  
  -- Encrypt password
  v_encrypted_pw := crypt(p_owner_password, gen_salt('bf'));
  
  -- Insert into auth.users
  INSERT INTO auth.users (
    id, instance_id, aud, role, email, encrypted_password, 
    email_confirmed_at, recovery_sent_at, last_sign_in_at, 
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at, 
    confirmation_token, email_change, email_change_token_new, recovery_token
  ) VALUES (
    v_user_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', p_owner_email, v_encrypted_pw, 
    now(), NULL, NULL, 
    '{"provider":"email","providers":["email"]}', 
    json_build_object('name', p_owner_name, 'role', 'business_owner'), 
    now(), now(), 
    '', '', '', ''
  );

  -- 5. Create the Public User Profile
  -- (The trigger on auth.users might fail if we don't have the role set up, but we can just insert it)
  -- Actually, the handle_new_user() trigger from foundation.sql will fire automatically!
  -- Let's update the public user profile that was created by the trigger to set the business_id and role.
  
  UPDATE public.users 
  SET 
    role = 'business_owner',
    business_id = v_business_id,
    phone = p_owner_phone,
    name = p_owner_name
  WHERE id = v_user_id;

  RETURN json_build_object(
    'business_id', v_business_id,
    'owner_id', v_user_id
  );
END;
$$;
