# MUSLIM CHAT — Your Intelligent Islamic Assistant

**MUSLIM CHAT** adalah aplikasi web asisten kecerdasan buatan khusus pengetahuan agama Islam berbasis **Elixir, Phoenix Framework, Phoenix LiveView, PostgreSQL, dan Google Gemini API**. Aplikasi ini membantu pengguna mempelajari Al-Qur'an, hadis, tafsir, fikih empat mazhab, akidah, akhlak, doa, dzikir, dan sejarah Islam menggunakan bahasa sehari-hari dengan dukungan **Retrieval-Augmented Generation (RAG)** serta validasi referensi dari sumber terverifikasi.

---

## 1. Fitur Utama

- **AI Chat Islam (Pengalaman Serupa ChatGPT)**:
  - *New Chat*, histori percakapan tersimpan di PostgreSQL, ubah judul, hapus percakapan, dan pencarian histori.
  - Mode percobaan tanpa akun (sementara) serta penyimpanan permanen untuk pengguna yang login.
  - Kirim dengan `Enter`, baris baru dengan `Shift + Enter`, tombol hapus input, *auto-scroll*, indikator loading, *Markdown rendering* aman, teks Arab RTL (`dir="rtl"`), tombol *Copy Response*, dan feedback *Like/Dislike*.
- **RAG & Validasi Referensi Ketat**:
  - Pencarian *PostgreSQL Full-Text Search* (`tsvector` + indeks GIN) hanya pada sumber berstatus `verified`.
  - Backend memvalidasi seluruh ID referensi yang digunakan AI dan menolak ID fiktif/belum terverifikasi.
- **Halaman Al-Qur'an**: Daftar 114 surah lengkap (nama Arab, Latin, terjemahan nama surah, jumlah ayat), pencarian surah dan ayat, teks Arab RTL, transliterasi, terjemahan Bahasa Indonesia, tafsir terkait, bookmark ayat, serta tombol salin ayat.
- **Halaman Hadis**: Daftar kitab hadis terverifikasi, filter kitab dan tema/bab, pencarian hadis, detail perawi, nomor hadis, edisi, derajat hadis, ulama penilai, serta hadis terkait.
- **Halaman Tafsir**: Perbandingan tafsir dari sumber terverifikasi beserta keterangan mufasir dan edisi.
- **Halaman Doa & Dzikir**: Kategori doa sehari-hari, doa sebelum/bangun tidur, doa makan, doa setelah shalat, dzikir pagi/petang, dan dzikir setelah shalat.
- **Panduan Ibadah**: Fikih komparatif empat mazhab (Hanafi, Maliki, Syafi'i, Hanbali), akidah, akhlak, dan sejarah Islam.
- **Autentikasi & Profil**: Registrasi, Login, Logout, Edit Profil, Ubah Email, dan Ubah Password.
- **Admin Dashboard (`/admin`)**: Statistik pengguna/percakapan/pertanyaan, manajemen sumber & status verifikasi (`unverified`, `verified`, `rejected`), manajemen dokumen, import dataset JSON/CSV (maks 5 MB), moderasi feedback, serta *Audit Log*.
- **Tema Islamic Modern Green**: Mendukung *Dark Mode* (Forest Green `#082D23`) dan *Light Mode* hijau konsisten, responsif di desktop, laptop, tablet, dan smartphone (sidebar drawer).

---

## 2. Teknologi yang Digunakan

- **Backend**: Elixir `~> 1.17` (diuji pada Elixir 1.20.5 & Erlang/OTP 29), Phoenix `~> 1.8.17`, Phoenix LiveView `~> 1.2`, Ecto SQL, `Req` HTTP client.
- **Frontend**: Phoenix LiveView, HEEx, Tailwind CSS v4, JavaScript minimal (LiveView Hooks).
- **Database**: PostgreSQL 16 (`citext`, `jsonb`, `tsvector` + GIN index).
- **AI**: Google Gemini API (`MuslimChat.AI.Provider` + `MuslimChat.AI.Gemini`), dikonfigurasi melalui environment variables.
- **Keamanan & Utilitas**: `pbkdf2_elixir` (password hashing), `earmark_parser` (AST Markdown anti-XSS), `nimble_csv` (import CSV), Rate Limiter berbasis ETS.

---

## 3. Prasyarat & Instalasi di Windows

1. **Erlang/OTP** (OTP 27+):
   ```powershell
   winget install --id Erlang.ErlangOTP -e
   ```
2. **Elixir** (1.17+):
   ```powershell
   winget install --id Elixir.Elixir -e
   ```
3. **PostgreSQL** (16+):
   ```powershell
   winget install --id PostgreSQL.PostgreSQL -e
   ```
4. **Hex, Rebar, & Phoenix**:
   ```powershell
   mix local.hex --force
   mix local.rebar --force
   mix archive.install hex phx_new --force
   ```

---

## 4. Setup Database PostgreSQL

Konfigurasi default development ada pada `config/dev.exs` (database `muslim_chat_dev`) dan `config/test.exs` (database `muslim_chat_test`). Pastikan service PostgreSQL berjalan, lalu jalankan:

```powershell
mix deps.get
mix ecto.create
mix ecto.migrate
```

Untuk mengisi data awal (akun admin development dan referensi pokok terverifikasi):

```powershell
mix run priv/repo/seeds.exs
```

---

## 5. Konfigurasi Gemini API & Environment Variables

Salin file `.env.example` menjadi `.env`:

```powershell
Copy-Item .env.example .env
```

Isi variabel berikut di `.env` (jangan pernah commit file `.env` atau API key asli ke Git):

| Variabel | Keterangan | Contoh / Default |
|---|---|---|
| `GEMINI_API_KEY` | API key dari Google AI Studio (https://aistudio.google.com) | `AIza...` (jangan dibagikan) |
| `GEMINI_MODEL` | Nama model Gemini yang aktif di akun & wilayah Anda | `gemini-2.5-flash` |
| `AI_MAX_MESSAGE_LENGTH` | Batas maksimal karakter pesan user | `4000` |
| `AI_TIMEOUT_MS` | Batas waktu request HTTP ke API Gemini (ms) | `30000` |
| `PORT` | Port server lokal | `4000` |
| `SEED_ADMIN_EMAIL` | *(Opsional)* Email admin awal untuk `seeds.exs` | `admin@muslimchat.local` |
| `SEED_ADMIN_PASSWORD` | *(Opsional)* Password admin awal untuk `seeds.exs` | *(isi sesuai kebutuhan lokal)* |

> **Catatan Kuota & Model:** Periksa ketersediaan model dan batas kuota (RPM/TPM/RPD) di dashboard Google AI Studio pada akun dan wilayah Anda. Jika `GEMINI_API_KEY` belum diisi, aplikasi tetap dapat dibuka dan seluruh halaman/penjelajahan/test berjalan normal; permintaan AI akan menampilkan pesan panduan konfigurasi API key dengan ramah.

---

## 6. Menjalankan Server Development

```powershell
mix phx.server
```

Lalu buka browser dan akses:
- Landing Page: `http://localhost:4000`
- AI Chat: `http://localhost:4000/chat`
- Al-Qur'an: `http://localhost:4000/quran`
- Hadis: `http://localhost:4000/hadis`
- Tafsir: `http://localhost:4000/tafsir`
- Doa & Dzikir: `http://localhost:4000/doa`
- Panduan Ibadah: `http://localhost:4000/ibadah`
- Admin Dashboard (login sebagai admin): `http://localhost:4000/admin`

---

## 7. Menjalankan Pengujian (Testing)

Seluruh unit test dan integration test berjalan tanpa memerlukan `GEMINI_API_KEY` aktif (menggunakan `Req.Test` stub dan fixture pengujian):

```powershell
mix test
```

Untuk pemeriksaan lengkap sebelum commit (compile tanpa warning, unlock deps tak terpakai, formatter, dan test):

```powershell
mix precommit
```

---

## 8. Cara Import Dataset (JSON & CSV)

1. Masuk sebagai akun dengan peran `admin`, lalu buka `/admin` -> tab **Import JSON / CSV**.
2. Template format tersedia pada `priv/repo/datasets/sample_template.json` dan `priv/repo/datasets/sample_template.csv`.
3. Batas ukuran file maksimal **5 MB** dengan tipe MIME JSON/CSV yang valid.
4. Setiap sumber baru hasil import otomatis berstatus **`unverified` (Belum Diverifikasi)** dan **tidak digunakan oleh RAG** sampai Admin memeriksanya serta mengubah status menjadi **`verified` (Terverifikasi)** pada tab **Sumber & Verifikasi**.
5. Pastikan setiap dataset memiliki atribusi sumber, pengarang, edisi, dan informasi lisensi yang sah.

---

## 9. Struktur Folder Penting

```text
config/                  # Konfigurasi dev, test, prod, dan runtime (.env loader)
lib/
  muslim_chat/
    accounts/            # User, UserToken, Scope, UserNotifier
    ai/                  # Provider behaviour, Gemini (Req), PromptBuilder, ChatService
    conversations/       # Conversation schema
    messages/            # Message schema
    knowledge/           # IslamicSource, IslamicDocument, DocumentChunk, QuranBookmark, Importer
    quran/               # Katalog 114 surah
    feedback/            # Feedback Entry schema
    admin/               # AuditLog schema
    accounts.ex          # Context autentikasi & profil
    conversations.ex     # Context histori percakapan (scoped per user)
    messages.ex          # Context pesan
    knowledge.ex         # Context manajemen sumber, dokumen, chunks & bookmark
    search.ex            # PostgreSQL FTS & validasi ID referensi RAG
    quran.ex             # Context Al-Qur'an
    hadith.ex            # Context Hadis
    tafsir.ex            # Context Tafsir
    duas.ex              # Context Doa & Dzikir
    fiqh.ex              # Context Panduan Ibadah, Akidah, Akhlak & Sejarah
    markdown.ex          # Renderer Markdown aman dengan deteksi Arab RTL
    rate_limiter.ex      # Rate limiter berbasis ETS
  muslim_chat_web/
    components/          # CoreComponents & Layouts (app + workspace sidebar)
    controllers/         # PageController, UserSessionController, Error views
    live/                # ChatLive, QuranLive, HadithLive, TafsirLive, DuasLive, IbadahLive, AdminLive, UserLive.*
    router.ex            # Definisi routing & live_session auth/admin
    user_auth.ex         # Plugs & LiveView on_mount hooks
priv/
  repo/migrations/       # Migrasi tabel PostgreSQL & indeks GIN FTS
  repo/datasets/         # Template import JSON & CSV
  repo/seeds.exs         # Seed awal terverifikasi
test/                    # ExUnit tests (unit, LiveView, controller, AI stub, RAG)
```

---

## 10. Deployment (Ringkas)

1. Set environment variables produksi: `DATABASE_URL`, `SECRET_KEY_BASE` (hasil `mix phx.gen.secret`), `PHX_HOST`, `GEMINI_API_KEY`, `GEMINI_MODEL`, dan `PHX_SERVER=true`.
2. Jalankan kompilasi aset dan release:
   ```powershell
   $env:MIX_ENV = "prod"
   mix deps.get --only prod
   mix compile
   mix assets.deploy
   mix ecto.migrate
   mix phx.server
   ```

---

## 11. Panduan Kontribusi

- Pastikan seluruh perubahan mengikuti konvensi Elixir/Phoenix, tidak mencampur secret ke kode/Git, menjaga akurasi sumber keislaman, dan lulus `mix precommit` sebelum membuat Pull Request.
