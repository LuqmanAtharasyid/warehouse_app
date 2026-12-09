-- Migration: 008_harden_admin_rbac.sql
-- Description: Enforce role-based access control (ADMIN vs PETUGAS) in PostgreSQL RLS.
--   - Only ADMIN may INSERT, UPDATE, or DELETE master records (barang & lokasi).
--   - Authenticated PETUGAS & ADMIN may log regular MASUK/KELUAR transactions.
--   - Only ADMIN may record [STOCK OPNAME] adjustment transactions.

-- 1. Harden Barang write policies (ADMIN only)
DROP POLICY IF EXISTS "Barang insertable by authenticated users" ON public.barang;
DROP POLICY IF EXISTS "Barang updatable by admin" ON public.barang;

CREATE POLICY "Barang insertable only by admin"
    ON public.barang FOR INSERT
    TO authenticated
    WITH CHECK (public.is_admin());

CREATE POLICY "Barang updatable only by admin"
    ON public.barang FOR UPDATE
    TO authenticated
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

-- 2. Harden Lokasi write policies (ADMIN only)
DROP POLICY IF EXISTS "Lokasi insertable by authenticated users" ON public.lokasi;
DROP POLICY IF EXISTS "Lokasi updatable by admin" ON public.lokasi;

CREATE POLICY "Lokasi insertable only by admin"
    ON public.lokasi FOR INSERT
    TO authenticated
    WITH CHECK (public.is_admin());

CREATE POLICY "Lokasi updatable only by admin"
    ON public.lokasi FOR UPDATE
    TO authenticated
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

-- 3. Harden Stok Transaksi insert policy (Stock Opname reserved for ADMIN)
DROP POLICY IF EXISTS "Stok transaksi insertable by authenticated users" ON public.stok_transaksi;

CREATE POLICY "Stok transaksi insertable with role check"
    ON public.stok_transaksi FOR INSERT
    TO authenticated
    WITH CHECK (
        (auth.uid() = user_id OR user_id IS NULL)
        AND (
            COALESCE(keterangan, '') NOT LIKE '[STOCK OPNAME]%'
            OR public.is_admin()
        )
    );

NOTIFY pgrst, 'reload schema';
