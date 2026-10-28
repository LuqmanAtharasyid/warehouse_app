-- Migration: 001_initial_schema.sql
-- Warehouse Management System Database Schema for Supabase PostgreSQL

-- Enable UUID extension if not enabled
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ====================================================
-- 1. PROFILES TABLE
-- ====================================================
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    nama TEXT NOT NULL,
    username TEXT UNIQUE NOT NULL,
    email TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'PETUGAS' CHECK (role IN ('ADMIN', 'PETUGAS')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- ====================================================
-- 2. BARANG TABLE
-- ====================================================
CREATE TABLE IF NOT EXISTS public.barang (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    kode_barang TEXT UNIQUE NOT NULL,
    nama_barang TEXT NOT NULL,
    kategori TEXT NOT NULL,
    satuan TEXT NOT NULL,
    stok_minimum INTEGER NOT NULL DEFAULT 0 CHECK (stok_minimum >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- Indexes for barang
CREATE INDEX IF NOT EXISTS idx_barang_kode ON public.barang(kode_barang);
CREATE INDEX IF NOT EXISTS idx_barang_nama ON public.barang(nama_barang);
CREATE INDEX IF NOT EXISTS idx_barang_kategori ON public.barang(kategori);

-- ====================================================
-- 3. LOKASI TABLE
-- ====================================================
CREATE TABLE IF NOT EXISTS public.lokasi (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    kode_lokasi TEXT UNIQUE NOT NULL,
    nama_lokasi TEXT NOT NULL,
    keterangan TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- Indexes for lokasi
CREATE INDEX IF NOT EXISTS idx_lokasi_kode ON public.lokasi(kode_lokasi);

-- ====================================================
-- 4. STOK_TRANSAKSI TABLE (Stock Movement Log)
-- ====================================================
CREATE TABLE IF NOT EXISTS public.stok_transaksi (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    barang_id UUID NOT NULL REFERENCES public.barang(id) ON DELETE RESTRICT,
    lokasi_id UUID NOT NULL REFERENCES public.lokasi(id) ON DELETE RESTRICT,
    jenis TEXT NOT NULL CHECK (jenis IN ('MASUK', 'KELUAR')),
    jumlah INTEGER NOT NULL CHECK (jumlah > 0),
    tanggal TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    user_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    keterangan TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- Indexes for stok_transaksi
CREATE INDEX IF NOT EXISTS idx_transaksi_barang ON public.stok_transaksi(barang_id);
CREATE INDEX IF NOT EXISTS idx_transaksi_lokasi ON public.stok_transaksi(lokasi_id);
CREATE INDEX IF NOT EXISTS idx_transaksi_tanggal ON public.stok_transaksi(tanggal DESC);
CREATE INDEX IF NOT EXISTS idx_transaksi_jenis ON public.stok_transaksi(jenis);

-- ====================================================
-- 5. VIEWS FOR AGGREGATED STOCK
-- ====================================================
CREATE OR REPLACE VIEW public.v_barang_stok AS
SELECT 
    b.id,
    b.kode_barang,
    b.nama_barang,
    b.kategori,
    b.satuan,
    b.stok_minimum,
    b.created_at,
    b.updated_at,
    COALESCE(SUM(CASE WHEN t.jenis = 'MASUK' THEN t.jumlah WHEN t.jenis = 'KELUAR' THEN -t.jumlah ELSE 0 END), 0)::INTEGER AS stok_sekarang,
    COALESCE(SUM(CASE WHEN t.jenis = 'MASUK' THEN t.jumlah ELSE 0 END), 0)::INTEGER AS total_masuk,
    COALESCE(SUM(CASE WHEN t.jenis = 'KELUAR' THEN t.jumlah ELSE 0 END), 0)::INTEGER AS total_keluar
FROM public.barang b
LEFT JOIN public.stok_transaksi t ON b.id = t.barang_id
GROUP BY b.id, b.kode_barang, b.nama_barang, b.kategori, b.satuan, b.stok_minimum, b.created_at, b.updated_at;

CREATE OR REPLACE VIEW public.v_barang_lokasi_stok AS
SELECT 
    t.barang_id,
    t.lokasi_id,
    l.kode_lokasi,
    l.nama_lokasi,
    COALESCE(SUM(CASE WHEN t.jenis = 'MASUK' THEN t.jumlah WHEN t.jenis = 'KELUAR' THEN -t.jumlah ELSE 0 END), 0)::INTEGER AS stok_lokasi
FROM public.stok_transaksi t
JOIN public.lokasi l ON t.lokasi_id = l.id
GROUP BY t.barang_id, t.lokasi_id, l.kode_lokasi, l.nama_lokasi
HAVING COALESCE(SUM(CASE WHEN t.jenis = 'MASUK' THEN t.jumlah WHEN t.jenis = 'KELUAR' THEN -t.jumlah ELSE 0 END), 0) > 0;

-- Function to check stock availability before KELUAR
CREATE OR REPLACE FUNCTION public.check_stock_availability(p_barang_id UUID, p_jumlah INTEGER)
RETURNS BOOLEAN AS $$
DECLARE
    current_stock INTEGER;
BEGIN
    SELECT COALESCE(SUM(CASE WHEN jenis = 'MASUK' THEN jumlah WHEN jenis = 'KELUAR' THEN -jumlah ELSE 0 END), 0)
    INTO current_stock
    FROM public.stok_transaksi
    WHERE barang_id = p_barang_id;

    RETURN (current_stock >= p_jumlah);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ====================================================
-- 6. AUTOMATIC USER CREATION TRIGGER
-- ====================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, nama, username, email, role)
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'nama', NEW.raw_user_meta_data->>'full_name', split_part(NEW.email, '@', 1)),
        COALESCE(NEW.raw_user_meta_data->>'username', split_part(NEW.email, '@', 1)),
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'role', 'PETUGAS')
    )
    ON CONFLICT (id) DO NOTHING;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ====================================================
-- 7. ROW LEVEL SECURITY (RLS)
-- ====================================================
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.barang ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lokasi ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stok_transaksi ENABLE ROW LEVEL SECURITY;

-- Helper function to check if current user is ADMIN
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.profiles 
        WHERE id = auth.uid() AND role = 'ADMIN'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Profiles Policies
CREATE POLICY "Profiles readable by authenticated users"
    ON public.profiles FOR SELECT
    TO authenticated
    USING (true);

CREATE POLICY "Users can update own profile"
    ON public.profiles FOR UPDATE
    TO authenticated
    USING (auth.uid() = id);

-- Barang Policies
CREATE POLICY "Barang readable by authenticated users"
    ON public.barang FOR SELECT
    TO authenticated
    USING (true);

CREATE POLICY "Barang insertable by authenticated users"
    ON public.barang FOR INSERT
    TO authenticated
    WITH CHECK (public.is_admin() OR auth.role() = 'authenticated');

CREATE POLICY "Barang updatable by admin"
    ON public.barang FOR UPDATE
    TO authenticated
    USING (public.is_admin() OR auth.role() = 'authenticated');

CREATE POLICY "Barang deletable by admin"
    ON public.barang FOR DELETE
    TO authenticated
    USING (public.is_admin());

-- Lokasi Policies
CREATE POLICY "Lokasi readable by authenticated users"
    ON public.lokasi FOR SELECT
    TO authenticated
    USING (true);

CREATE POLICY "Lokasi insertable by authenticated users"
    ON public.lokasi FOR INSERT
    TO authenticated
    WITH CHECK (public.is_admin() OR auth.role() = 'authenticated');

CREATE POLICY "Lokasi updatable by admin"
    ON public.lokasi FOR UPDATE
    TO authenticated
    USING (public.is_admin() OR auth.role() = 'authenticated');

CREATE POLICY "Lokasi deletable by admin"
    ON public.lokasi FOR DELETE
    TO authenticated
    USING (public.is_admin());

-- Stok Transaksi Policies
CREATE POLICY "Stok transaksi readable by authenticated users"
    ON public.stok_transaksi FOR SELECT
    TO authenticated
    USING (true);

CREATE POLICY "Stok transaksi insertable by authenticated users"
    ON public.stok_transaksi FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = user_id OR user_id IS NULL OR auth.role() = 'authenticated');

-- Transaksi log is immutable (no UPDATE/DELETE permitted for regular users)
CREATE POLICY "Stok transaksi updateable only by admin"
    ON public.stok_transaksi FOR UPDATE
    TO authenticated
    USING (public.is_admin());

CREATE POLICY "Stok transaksi deletable only by admin"
    ON public.stok_transaksi FOR DELETE
    TO authenticated
    USING (public.is_admin());
