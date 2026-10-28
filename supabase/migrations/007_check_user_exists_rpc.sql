-- Migration: 007_check_user_exists_rpc.sql
-- Description: RPC function to securely verify if an email or username exists in public.profiles

CREATE OR REPLACE FUNCTION public.check_user_exists(p_identifier TEXT)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.profiles 
        WHERE LOWER(email) = LOWER(TRIM(p_identifier))
           OR LOWER(username) = LOWER(TRIM(p_identifier))
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

GRANT EXECUTE ON FUNCTION public.check_user_exists(TEXT) TO anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.get_email_by_identifier(p_identifier TEXT)
RETURNS TEXT AS $$
DECLARE
    v_email TEXT;
BEGIN
    SELECT email INTO v_email
    FROM public.profiles
    WHERE LOWER(email) = LOWER(TRIM(p_identifier))
       OR LOWER(username) = LOWER(TRIM(p_identifier))
    LIMIT 1;

    RETURN v_email;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

GRANT EXECUTE ON FUNCTION public.get_email_by_identifier(TEXT) TO anon, authenticated, service_role;
