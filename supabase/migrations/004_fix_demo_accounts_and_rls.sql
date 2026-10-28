-- Migration: 004_fix_demo_accounts_and_rls.sql
-- 1. Konfirmasi email akun demo admin & petugas di auth.users Supabase
UPDATE auth.users 
SET email_confirmed_at = NOW() 
WHERE email IN ('admin@warehouse.com', 'petugas@warehouse.com');

-- 2. Pastikan data profile admin & petugas ada di public.profiles
INSERT INTO public.profiles (id, nama, username, email, role)
SELECT id, 'Budi Santoso (Admin)', 'admin', 'admin@warehouse.com', 'ADMIN'
FROM auth.users WHERE email = 'admin@warehouse.com'
ON CONFLICT (id) DO UPDATE SET role = 'ADMIN', nama = 'Budi Santoso (Admin)';

INSERT INTO public.profiles (id, nama, username, email, role)
SELECT id, 'Ahmad Rifai (Petugas)', 'petugas', 'petugas@warehouse.com', 'PETUGAS'
FROM auth.users WHERE email = 'petugas@warehouse.com'
ON CONFLICT (id) DO UPDATE SET role = 'PETUGAS', nama = 'Ahmad Rifai (Petugas)';

-- 3. Kebijakan RLS: Izinkan simpan transaksi stok (MASUK & KELUAR) baik login maupun anon
DROP POLICY IF EXISTS "Stok transaksi insertable by all" ON public.stok_transaksi;
CREATE POLICY "Stok transaksi insertable by all" 
    ON public.stok_transaksi FOR INSERT 
    TO anon, authenticated 
    WITH CHECK (true);

DROP POLICY IF EXISTS "Stok transaksi readable by all" ON public.stok_transaksi;
CREATE POLICY "Stok transaksi readable by all" 
    ON public.stok_transaksi FOR SELECT 
    TO anon, authenticated 
    USING (true);

DROP POLICY IF EXISTS "Barang readable by all" ON public.barang;
CREATE POLICY "Barang readable by all" 
    ON public.barang FOR SELECT 
    TO anon, authenticated 
    USING (true);

DROP POLICY IF EXISTS "Lokasi readable by all" ON public.lokasi;
CREATE POLICY "Lokasi readable by all" 
    ON public.lokasi FOR SELECT 
    TO anon, authenticated 
    USING (true);

-- 4. Reload PostgREST schema cache
NOTIFY pgrst, 'reload schema';
