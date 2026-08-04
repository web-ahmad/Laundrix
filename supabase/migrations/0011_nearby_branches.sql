-- Postgres function for calculating Haversine distance and returning nearby branches
CREATE OR REPLACE FUNCTION public.nearby_branches(
    p_lat double precision,
    p_lng double precision,
    p_radius_km double precision DEFAULT 10
)
RETURNS TABLE (
    id uuid,
    business_id uuid,
    name text,
    branch_code text,
    address text,
    city text,
    state text,
    postal_code text,
    phone text,
    whatsapp text,
    email text,
    latitude double precision,
    longitude double precision,
    distance_km double precision
) 
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  RETURN QUERY
  SELECT
    b.id,
    b.business_id,
    b.name,
    b.branch_code,
    b.address,
    b.city,
    b.state,
    b.postal_code,
    b.phone,
    b.whatsapp,
    b.email,
    b.latitude,
    b.longitude,
    -- Haversine formula in KM
    (6371 * acos(
      cos(radians(p_lat)) * cos(radians(b.latitude)) * 
      cos(radians(b.longitude) - radians(p_lng)) + 
      sin(radians(p_lat)) * sin(radians(b.latitude))
    )) AS distance_km
  FROM
    public.branches b
  WHERE
    b.latitude IS NOT NULL 
    AND b.longitude IS NOT NULL
    AND b.status = 'active'
    AND (6371 * acos(
      cos(radians(p_lat)) * cos(radians(b.latitude)) * 
      cos(radians(b.longitude) - radians(p_lng)) + 
      sin(radians(p_lat)) * sin(radians(b.latitude))
    )) <= p_radius_km
  ORDER BY
    distance_km ASC;
END;
$$;
