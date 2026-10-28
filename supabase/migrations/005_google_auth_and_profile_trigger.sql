-- Migration: 005_google_auth_and_profile_trigger.sql
-- Deskripsi: Meningkatkan fungsi trigger handle_new_user() agar kompatibel penuh dengan Google OAuth,
-- menghasilkan username unik secara otomatis jika terjadi duplikasi,
-- serta mengunci role default ke 'PETUGAS' untuk mencegah eskalasi role dari metadata client.

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
    v_nama TEXT;
    v_raw_username TEXT;
    v_clean_username TEXT;
    v_final_username TEXT;
    v_counter INT := 0;
BEGIN
    -- 1. Ambil nama dari metadata (Google OAuth menyediakan full_name atau name) atau prefix email
    v_nama := COALESCE(
        NULLIF(TRIM(NEW.raw_user_meta_data->>'nama'), ''),
        NULLIF(TRIM(NEW.raw_user_meta_data->>'full_name'), ''),
        NULLIF(TRIM(NEW.raw_user_meta_data->>'name'), ''),
        split_part(NEW.email, '@', 1)
    );

    -- 2. Ambil username awal dari metadata (pendaftaran email) atau prefix email (Google OAuth)
    v_raw_username := COALESCE(
        NULLIF(TRIM(NEW.raw_user_meta_data->>'username'), ''),
        split_part(NEW.email, '@', 1)
    );

    -- 3. Sanitasi username: huruf kecil, ganti karakter selain alphanumeric/underscore dengan underscore
    v_clean_username := lower(regexp_replace(v_raw_username, '[^a-zA-Z0-9_]', '_', 'g'));
    IF length(v_clean_username) < 3 THEN
        v_clean_username := 'user_' || substr(md5(NEW.id::text), 1, 6);
    END IF;

    -- 4. Pastikan username unik di public.profiles. Jika bentrok, tambahkan sufiks angka otomatis
    v_final_username := v_clean_username;
    WHILE EXISTS (SELECT 1 FROM public.profiles WHERE username = v_final_username AND id != NEW.id) LOOP
        v_counter := v_counter + 1;
        v_final_username := v_clean_username || '_' || v_counter::text;
    END LOOP;

    -- 5. Masukkan ke public.profiles dengan role default 'PETUGAS' (Aman dari manipulasi client)
    -- Jika user sudah pernah terdaftar, jangan ubah role yang sudah ada (misal ADMIN)
    INSERT INTO public.profiles (id, nama, username, email, role)
    VALUES (
        NEW.id,
        v_nama,
        v_final_username,
        NEW.email,
        'PETUGAS'
    )
    ON CONFLICT (id) DO UPDATE
    SET
        nama = CASE 
            WHEN public.profiles.nama IS NULL OR public.profiles.nama = '' THEN EXCLUDED.nama 
            ELSE public.profiles.nama 
        END,
        email = EXCLUDED.email,
        updated_at = timezone('utc'::text, now());

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Pasang ulang trigger pada tabel auth.users
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Muat ulang cache schema PostgREST Supabase
NOTIFY pgrst, 'reload schema';
