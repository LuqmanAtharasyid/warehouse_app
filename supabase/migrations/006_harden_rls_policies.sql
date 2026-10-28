-- Migration: 006_harden_rls_policies.sql
-- Description: Cabut seluruh policy anon yang terbuka lebar dari migrasi 003 dan 004.
-- Memastikan HANYA pengguna terotentikasi (authenticated) yang bisa mengakses data master dan stok.

-- 1. Hapus policy anon pada tabel barang
DROP POLICY IF EXISTS "Barang readable by all" ON public.barang;

-- 2. Hapus policy anon pada tabel lokasi
DROP POLICY IF EXISTS "Lokasi readable by all" ON public.lokasi;

-- 3. Hapus policy anon pada tabel stok_transaksi
DROP POLICY IF EXISTS "Stok transaksi readable by all" ON public.stok_transaksi;
DROP POLICY IF EXISTS "Stok transaksi insertable by all" ON public.stok_transaksi;

-- 4. Reload PostgREST schema cache
NOTIFY pgrst, 'reload schema';
