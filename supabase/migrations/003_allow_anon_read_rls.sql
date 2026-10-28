-- Migration: 003_allow_anon_read_rls.sql
-- Allow anon and authenticated roles to read master tables and log transactions.

-- 1. Lokasi
DROP POLICY IF EXISTS "Lokasi readable by all" ON public.lokasi;
CREATE POLICY "Lokasi readable by all" ON public.lokasi FOR SELECT TO anon, authenticated USING (true);

-- 2. Barang
DROP POLICY IF EXISTS "Barang readable by all" ON public.barang;
CREATE POLICY "Barang readable by all" ON public.barang FOR SELECT TO anon, authenticated USING (true);

-- 3. Stok Transaksi (Read & Insert)
DROP POLICY IF EXISTS "Stok transaksi readable by all" ON public.stok_transaksi;
CREATE POLICY "Stok transaksi readable by all" ON public.stok_transaksi FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "Stok transaksi insertable by all" ON public.stok_transaksi;
CREATE POLICY "Stok transaksi insertable by all" ON public.stok_transaksi FOR INSERT TO anon, authenticated WITH CHECK (true);

-- 4. Reload PostgREST schema cache
NOTIFY pgrst, 'reload schema';
