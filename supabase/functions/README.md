# Supabase Edge Function: warehouse-ai

Edge Function ini bertindak sebagai jembatan yang aman (secure serverless proxy) antara aplikasi mobile Flutter, database Supabase, dan Google Gemini API.

Sesuai dengan prinsip keamanan:
- **TIDAK ADA Gemini API Key** yang diekspos di aplikasi client (Flutter).
- **TIDAK ADA Supabase Service Role Key** di client.
- Fungsi ini hanya memiliki hak akses **READ-ONLY** terhadap data gudang.

---

## 1. Secrets / Environment Variables yang Diperlukan

| Variable Name | Keterangan |
|---|---|
| `GEMINI_API_KEY` | API Key dari Google AI Studio (Gemini). |
| `SUPABASE_URL` | URL project Supabase Anda (misal `https://xyzcompany.supabase.co`). Otomatis diisi oleh Supabase saat deploy. |
| `SUPABASE_SERVICE_ROLE_KEY` | Service role key Supabase untuk membaca data snapshot gudang. Otomatis diisi oleh Supabase saat deploy. |

---

## 2. Cara Mengatur Secret di Supabase CLI

Jalankan perintah berikut di terminal:

```bash
# Login ke Supabase CLI
supabase login

# Tautkan project (ganti <project-ref> dengan ref id project Anda)
supabase link --project-ref <project-ref>

# Set secret untuk Gemini API
supabase secrets set GEMINI_API_KEY="AIzaSyYourGeminiApiKeyHere"
```

---

## 3. Cara Deploy Edge Function

Jalankan perintah deployment:

```bash
supabase functions deploy warehouse-ai --no-verify-jwt
```
*(Catatan: Opsi `--no-verify-jwt` dapat disesuaikan jika ingin autentikasi ditangani langsung di dalam kode fungsi atau melalui gateway Supabase)*

---

## 4. Endpoint & Contoh Request

### Endpoint:
`POST https://<project-ref>.supabase.co/functions/v1/warehouse-ai`

### Headers:
```http
Authorization: Bearer <supabase_access_token_or_anon_key>
Content-Type: application/json
```

### Request Body:
```json
{
  "prompt": "Barang apa saja yang stoknya di bawah stok minimum saat ini?"
}
```

### Response Success (200 OK):
```json
{
  "answer": "Berdasarkan data gudang terkini, terdapat 3 barang yang stoknya di bawah batas minimum:\n1. Monitor 24 Inch IPS 100Hz (Stok saat ini: 3, Minimum: 5)\n2. USB-C Hub 7-in-1 Dual Display (Stok saat ini: 4, Minimum: 10)\n3. Headset Gaming 7.1 Surround (Stok saat ini: 5, Minimum: 8)\n\nDisarankan segera membuat purchase order restock untuk ketiga barang tersebut.",
  "timestamp": "2026-10-08T13:00:00.000Z"
}
```
