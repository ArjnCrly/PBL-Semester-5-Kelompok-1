# Arsitektur — DragonCare

## Gambaran singkat

DragonCare terdiri dari dua repositori yang dijalankan terpisah:

| Repositori | Isi |
| --- | --- |
| `dragoncare-app` (repo ini) | Aplikasi Flutter |
| `dragoncare-backend` | REST API FastAPI + model TFLite |

```
┌──────────────────────┐        HTTP (multipart)       ┌──────────────────────┐
│  Flutter app         │  ──────────────────────────►  │  FastAPI backend     │
│  lib/                │                               │  app/                │
│                      │  ◄──────────────────────────  │                      │
│  • kamera / galeri   │        JSON prediksi          │  • validasi gambar   │
│  • layar hasil       │                               │  • preprocessing     │
│  • riwayat           │                               │  • inferensi TFLite  │
└──────────┬───────────┘                               └──────────┬───────────┘
           │                                                      │
  ┌────────▼────────────┐                              ┌──────────▼───────────┐
  │  SQLite (sqflite)   │                              │  Model .tflite        │
  │  history_entries    │                              │  models/              │
  │  di perangkat       │                              │  MobileNetV3Large     │
  └─────────────────────┘                              └──────────────────────┘
```

Tidak ada server database. Riwayat scan disimpan **permanen di perangkat**
memakai SQLite (`sqflite`), sehingga tetap ada setelah aplikasi ditutup.

## Penyimpanan data (SQLite)

Satu-satunya mekanisme penyimpanan lokal adalah SQLite. Tidak ada
`shared_preferences`, Hive, maupun berkas JSON.

| Berkas | Peran |
| --- | --- |
| `lib/data/app_database.dart` | Membuka koneksi, membuat skema, dan menangani migrasi versi |
| `lib/data/history_repository.dart` | Seluruh query SQL untuk tabel `history_entries` |
| `lib/state/history_store.dart` | Cache di memori untuk UI + memanggil repository |
| `lib/data/database_factory_{io,web,stub}.dart` | Memilih implementasi SQLite sesuai platform |

Skema `history_entries` (versi 3):

| Kolom | Tipe | Keterangan |
| --- | --- | --- |
| `id` | INTEGER PK AUTOINCREMENT | Kunci utama |
| `title` | TEXT | Judul kartu, mis. "Sehat" |
| `status` | TEXT | `healthy` / `needsTreatment` |
| `created_at` | INTEGER | Waktu scan (epoch milidetik) |
| `location` | TEXT | Lokasi pemantauan |
| `organ` | TEXT | `batang` / `buah` (null untuk data versi 1) |
| `symptom` | TEXT | Gejala hasil diagnosis (null untuk v1/v2) |
| `cause` | TEXT | Penyebab hasil diagnosis (null untuk v1/v2) |
| `recommendation` | TEXT | Rekomendasi penanganan (null untuk v1/v2) |
| `confidence` | REAL | Keyakinan model dalam persen (null untuk v1/v2) |
| `image_path` | TEXT | Path asal gambar (opsional) |
| `image_bytes` | BLOB | Foto asli sebagai byte |

Riwayat skema:

- **v1** — tabel `history_entries` tanpa kolom `organ`.
- **v2** — menambah `organ`. Data lama dibiarkan `NULL` karena judulnya
  sudah dipotong saat disimpan ("Batang - Sehat" → "Sehat"), sehingga
  organ tidak bisa dipulihkan tanpa menebak.
- **v3** — menambah `symptom`, `cause`, `recommendation`, dan `confidence`
  agar layar detail riwayat bisa menampilkan isi diagnosis lengkap.
  Data v1/v2 dibiarkan `NULL` karena isinya memang tidak pernah disimpan;
  layar detail menandainya sebagai catatan lama, bukan menebak.

## Layar detail riwayat

Menekan kartu riwayat membuka `lib/screens/history_detail_screen.dart`:

- foto ukuran penuh,
- judul, status, tanggal & jam,
- lokasi, organ, dan keyakinan model (bila ada),
- gejala, penyebab, dan rekomendasi penanganan (bila tersimpan),
- tombol **Hapus Riwayat** dengan dialog konfirmasi.

Penghapusan memakai `HistoryStore.delete()`, yang menghapus baris dari
SQLite lalu memperbarui cache memori, sehingga entri langsung hilang dari
daftar dan tidak kembali setelah aplikasi dibuka ulang.

Kolom `organ` diisi setiap kali scan disimpan, meski UI belum memakainya.
Tujuannya agar filter atau statistik batang-vs-buah bisa ditambahkan nanti
tanpa kehilangan data yang sudah terlanjur tersimpan.

Implementasi SQLite per platform:

| Platform | Implementasi |
| --- | --- |
| Android, iOS | plugin `sqflite` |
| Linux, Windows, macOS | `sqflite_common_ffi` (SQLite lewat FFI) |
| Web | `sqflite_common_ffi_web` (SQLite → WebAssembly, disimpan di IndexedDB) |

`main.dart` memanggil `HistoryStore.init()` sebelum UI tampil, sehingga
daftar riwayat sudah terisi saat layar Riwayat dibuka. Bila database gagal
dibuka, aplikasi tetap berjalan, dan layar Riwayat menampilkan peringatan
bahwa data hanya tersimpan di memori.

## Alur satu kali scan

1. Pengguna memilih target **Batang** atau **Buah** di tab Scan.
2. `scan_screen.dart` menampilkan live camera (`CameraController`) atau
   membuka galeri (`image_picker`).
3. Foto dikirim oleh `lib/services/api_service.dart` sebagai
   `multipart/form-data` ke `POST /api/predict` beserta field `organ`.
4. Backend memvalidasi gambar (`image_service.py`), menjalankan
   inferensi (`model_service.py`), lalu mengembalikan kelas + confidence.
5. `Diagnosis.fromPrediction` memetakan kelas ke judul, status, dan teks
   panduan berbahasa Indonesia.
6. Hasil ditampilkan di `analysis_screen.dart` dan otomatis masuk
   `HistoryStore`, yang langsung menuliskannya ke tabel
   `history_entries` lewat `HistoryRepository`.

## Pembagian tanggung jawab

| Lapisan | Tanggung jawab | Tidak boleh |
| --- | --- | --- |
| Flutter UI | Tampilan, navigasi, input pengguna | Menghitung prediksi sendiri |
| `ApiService` | Bentuk request, timeout, pemetaan error | Menyimpan state UI |
| `HistoryStore` | Cache memori + notifikasi ke UI | Menulis SQL sendiri |
| `HistoryRepository` | Seluruh query SQL tabel riwayat | Mengurus tampilan |
| `AppDatabase` | Koneksi, skema, migrasi | Berisi logika bisnis |
| FastAPI routes | Kontrak HTTP, kode status, validasi organ | Memuat model per request |
| `model_service` | Pemuatan model, inferensi, thread-safety | Mengubah pixel |
| `image_service` | Validasi format, EXIF, resize | Menormalisasi nilai piksel |

## Keputusan desain dan alasannya

**1. Memakai `.tflite`, bukan `.keras`.**
Runtime `ai-edge-litert` jauh lebih ringan daripada TensorFlow penuh dan
tidak butuh GPU. Model `.keras` tetap tersedia di Drive bila dibutuhkan
untuk eksperimen lanjutan.

**2. Normalisasi berada di dalam model.**
Graf model sudah memuat `rescaling` (`x/127.5 - 1`). Backend hanya
mengirim RGB 0–255. Ini mencegah *double normalization* yang akan
merusak akurasi. Aturan ini diuji otomatis
(`tests/test_model_service.py::test_preprocess_produces_raw_rgb_range`).

**3. Model dimuat sekali saat startup.**
Memuat ulang 6 MB per request akan menambah latensi besar dan
memungkinkan kebocoran memori. Jika model gagal dimuat, server tetap
hidup dan melaporkan statusnya lewat `/api/health`, sehingga aplikasi
mendapat pesan yang jelas, bukan koneksi putus.

**4. Satu lock per model.**
Interpreter TFLite tidak aman dipakai bersamaan dari beberapa thread.
Setiap `ModelBundle` memiliki `threading.Lock`.

**5. Kelas diambil dari metadata JSON, bukan hardcode.**
`class_mapping_*.json` berasal dari proses training. Backend memvalidasi
jumlah kelas metadata terhadap output model saat pemuatan; bila tidak
cocok, model ditolak. Urutan kelas tidak boleh diubah.

**6. Kontrak error seragam.**
Semua kegagalan memakai `{"success": false, "error": {code, message}}`,
sehingga `ApiService` bisa memetakan kode ke pesan berbahasa Indonesia
tanpa menebak isi respons.

**7. CORS bersifat opt-in.**
`CORS_ALLOWED_ORIGINS` kosong berarti tidak ada header CORS (perilaku
aman untuk mobile). Header hanya dikirim untuk origin yang terdaftar.

**8. SQLite sebagai satu-satunya penyimpanan lokal.**
Riwayat harus bertahan setelah aplikasi ditutup, dan datanya berupa
kumpulan catatan (bukan sekadar nilai pengaturan). SQLite dipilih karena
punya skema, query, dan migrasi versi yang jelas; gambar disimpan sebagai
BLOB di tabel yang sama sehingga tidak ada berkas yatim yang perlu
dibersihkan manual. `shared_preferences` dan Hive sengaja tidak dipakai.

## Struktur direktori

```
.
├── lib/                     # kode Flutter
│   ├── config/              # base URL API per platform
│   ├── data/                # SQLite: koneksi, skema, repository
│   ├── models/              # Diagnosis, HistoryEntry, PredictionResult
│   ├── screens/             # splash, onboarding, home, scan, hasil, riwayat, panduan
│   ├── services/            # ApiService (HTTP)
│   ├── state/               # HistoryStore (cache memori di atas SQLite)
│   ├── theme/               # warna & tipografi
│   └── widgets/             # komponen bersama
├── assets/images/           # aset UI
├── test/                    # flutter test
├── docs/                    # arsitektur & panduan setup
├── scripts/                 # run_web, run_device, check
└── README.md                # pintu masuk proyek
```

Repositori backend (`dragoncare-backend`) memiliki struktur sendiri:

```
dragoncare-backend/
├── app/                     # factory, config, routes, services
├── models/                  # .tflite (tidak di-commit) + metadata JSON
├── tests/                   # unittest dengan model asli
├── docs/api.md              # kontrak API
├── scripts/                 # run_backend, download_models
└── README.md                # panduan setup backend
```

## Batasan yang diketahui

- Riwayat hanya tersimpan di perangkat; belum ada sinkronisasi ke server,
  sehingga riwayat tidak berpindah bila aplikasi dipasang di perangkat lain.
- Belum ada fitur hapus-banyak (hapus seluruh riwayat) di UI; API
  `HistoryStore.clear` sudah tersedia, sedangkan hapus per entri sudah ada
  di layar detail.
- Filter riwayat berdasarkan status: Semua/Sehat/Perlu Ditangani.
  Kolom `organ` tetap disimpan dan ditampilkan di layar detail, tetapi belum
  dipakai sebagai filter karena baris chip tambahan terlalu ramai.
- Tombol **Hapus semua** ada di kepala layar riwayat (hanya tampil bila ada
  catatan) dan memakai dialog konfirmasi sebelum memanggil
  `HistoryStore.clear()`.
- Backend berjalan di Uvicorn (ASGI) dengan satu worker; setiap worker
  memuat model sendiri sehingga penambahan worker menambah RAM.
- Belum ada autentikasi maupun rate limiting.
- Live camera di Flutter Web hanya berjalan pada `localhost` atau HTTPS.
