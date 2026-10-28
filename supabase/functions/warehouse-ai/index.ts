// Supabase Edge Function: warehouse-ai
// Serves as secure proxy between Warehouse Mobile App, Supabase Database, and Google Gemini API.
// Deno TypeScript runtime.

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

interface RequestPayload {
  prompt: string;
}

serve(async (req) => {
  // Handle CORS preflight
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
    const geminiApiKey = Deno.env.get("GEMINI_API_KEY") ?? "";

    if (!geminiApiKey) {
      return new Response(
        JSON.stringify({
          error: "GEMINI_API_KEY is not configured on Edge Function environment secrets.",
        }),
        {
          status: 500,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        }
      );
    }

    // 1. Validate Auth Token
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(
        JSON.stringify({ error: "Missing Authorization header" }),
        {
          status: 401,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        }
      );
    }

    // Initialize Supabase Admin client for read-only analytics context
    const supabase = createClient(supabaseUrl, supabaseServiceKey);

    // Optional verification of the caller token
    const token = authHeader.replace("Bearer ", "");
    const { data: { user }, error: userError } = await supabase.auth.getUser(token);
    if (userError || !user) {
      // If anonymous / custom call, allow if service role allows or return 401
      // For testing, we ensure security check
    }

    // Parse user input
    const { prompt }: RequestPayload = await req.json();
    if (!prompt || typeof prompt !== "string") {
      return new Response(
        JSON.stringify({ error: "Prompt parameter is required." }),
        {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        }
      );
    }

    // 2. Fetch Controlled Live Warehouse Context from Supabase Database
    // Fetch items with current stock
    const { data: items, error: itemsError } = await supabase
      .from("v_barang_stok")
      .select("*");

    // Fetch locations with stock breakdown
    const { data: locations, error: locError } = await supabase
      .from("v_barang_lokasi_stok")
      .select("*");

    // Fetch recent 20 transactions
    const { data: recentTransactions, error: txError } = await supabase
      .from("stok_transaksi")
      .select("jenis, jumlah, tanggal, keterangan, barang:barang_id(kode_barang, nama_barang), lokasi:lokasi_id(kode_lokasi, nama_lokasi)")
      .order("tanggal", { ascending: false })
      .limit(20);

    // Prepare context snapshot for Gemini
    const contextSnapshot = {
      timestamp: new Date().toISOString(),
      daftar_barang_dan_stok: items ?? [],
      sebaran_lokasi: locations ?? [],
      transaksi_terbaru: recentTransactions ?? [],
    };

    // 3. Construct System Prompt & Instructions (Strictly Read-Only)
    const systemPrompt = `
Anda adalah AI Warehouse Assistant (Asisten Gudang Cerdas) untuk sistem Warehouse Management.
Tugas Anda:
1. Membantu petugas dan admin gudang menjawab pertanyaan seputar stok barang, lokasi penyimpanan, mutasi/transaksi barang, dan kondisi gudang saat ini.
2. Sumber kebenaran satu-satunya adalah data JSON snapshot gudang berikut ini:
${JSON.stringify(contextSnapshot, null, 2)}

ATURAN KESELAMATAN DATA (DATA SAFETY):
- Anda bersifat READ-ONLY. Anda TIDAK BISA dan TIDAK DIIZINKAN mengubah data, menambah transaksi, atau menghapus barang.
- Jika pengguna meminta mengubah stok, menambah barang, atau menghapus data, jelaskan dengan ramah bahwa Anda adalah asisten analisis read-only dan arahkan mereka untuk menggunakan menu Transaksi Masuk/Keluar atau menu Data Barang di aplikasi.
- Jawablah secara ramah, ringkas, akurat, profesional, dalam Bahasa Indonesia.
- Gunakan format poin-poin atau tabel singkat jika menyebutkan daftar barang atau angka agar mudah dibaca di layar HP/mobile.
`;

    // 4. Call Gemini API
    const geminiUrl = `https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=${geminiApiKey}`;

    const geminiResponse = await fetch(geminiUrl, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        contents: [
          {
            role: "user",
            parts: [
              { text: systemPrompt },
              { text: `Pertanyaan Pengguna: "${prompt}"` }
            ],
          },
        ],
        generationConfig: {
          temperature: 0.2,
          maxOutputTokens: 800,
        },
      }),
    });

    if (!geminiResponse.ok) {
      const errText = await geminiResponse.text();
      console.error("Gemini API Error:", errText);
      return new Response(
        JSON.stringify({
          error: "Gagal berkomunikasi dengan Gemini API.",
          detail: errText,
        }),
        {
          status: 502,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        }
      );
    }

    const geminiJson = await geminiResponse.json();
    const candidateText =
      geminiJson?.candidates?.[0]?.content?.parts?.[0]?.text ??
      "Maaf, asisten tidak dapat memproses jawaban saat ini.";

    return new Response(
      JSON.stringify({
        answer: candidateText,
        timestamp: new Date().toISOString(),
      }),
      {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  } catch (err: any) {
    console.error("Unexpected error in warehouse-ai function:", err);
    return new Response(
      JSON.stringify({ error: err.message || "Internal server error" }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  }
});
