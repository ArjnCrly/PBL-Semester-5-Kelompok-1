# DragonCare — Aplikasi Flutter

Aplikasi deteksi kesehatan tanaman buah naga: pengguna memotret **batang**
atau **buah** dengan kamera, lalu model machine learning mengklasifikasikan
kondisinya beserta panduan penanganan.

Repositori ini adalah bagian **aplikasi (Flutter)**. Model dan REST API
berada di repositori terpisah:

> **Backend:** <https://github.com/danielassaqovi/dragoncare-backend>

```
Aplikasi Flutter  --POST /api/predict-->  Backend FastAPI + TFLite
                  <--kelas + confidence--
```

## Fitur

- **Live camera** dengan frame bidik, mode Batang/Buah, tombol Refresh dan Galeri.
- **Klasifikasi AI** memakai model terlatih (tanpa melatih ulang di perangkat):
  - Batang: 5 kelas, akurasi test 92,63%
  - Buah: 3 kelas, akurasi test 97,22%
- **Layar hasil** berisi kelas, tingkat keyakinan, gejala, penyebab, dan rekomendasi.
- **Riwayat scan** otomatis tersimpan permanen di perangkat memakai
  **SQLite** (`sqflite`), jadi tetap ada setelah aplikasi ditutup.
- **Panduan** penyakit dan tips perawatan.
- Halaman pembuka (onboarding) dan splash screen.

## Prasyarat

- Flutter SDK 3.35+ (Dart 3)
- Backend DragonCare (clone terpisah)
- Python 3.11/3.12 hanya bila ingin menjalankan backend di mesin yang sama

## Mulai cepat

Letakkan kedua repositori **berdampingan**, karena skrip di repo ini mencari
backend di `../dragoncare-backend`:

```bash
cd ~/proyek
git clone https://github.com/ArjnCrly/PBL-Semester-5-Kelompok-1.git dragoncare-app
git clone https://github.com/danielassaqovi/dragoncare-backend.git dragoncare-backend
```

Siapkan backend sekali saja (instalasi dependency + unduh model):

```bash
cd dragoncare-backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt -r requirements-dev.txt
./scripts/download_models.sh
cd ..
```

Lalu jalankan aplikasi:

```bash
cd dragoncare-app
flutter pub get

# Web: backend dinyalakan otomatis -> http://localhost:8090
./scripts/run_web.sh
```

Untuk HP lewat kabel USB (backend harus sudah berjalan di terminal lain):

```bash
# terminal 1
../dragoncare-backend/scripts/run_backend.sh

# terminal 2
cd dragoncare-app
./scripts/run_device.sh
```

Panduan lengkap (emulator, HP via Wi-Fi, troubleshooting):
[`docs/setup.md`](docs/setup.md).

## Penyimpanan data

Riwayat scan disimpan di **SQLite** melalui paket `sqflite`. Tidak ada
`shared_preferences`, Hive, atau berkas JSON sebagai penyimpanan utama.

| Platform | Implementasi SQLite |
| --- | --- |
| Android, iOS | plugin `sqflite` |
| Linux, Windows, macOS | `sqflite_common_ffi` |
| Web | `sqflite_common_ffi_web` (SQLite WebAssembly) |

Berkas `web/sqlite3.wasm` dan `web/sqflite_sw.js` ikut di-commit karena
dibutuhkan saat runtime web. Bila perlu dibuat ulang:

```bash
dart run sqflite_common_ffi_web:setup
```

Detail skema dan alasannya: [`docs/architecture.md`](docs/architecture.md#penyimpanan-data-sqlite).

## Struktur repositori

```
.
├── lib/                 # kode Flutter
│   ├── config/          # base URL API per platform
│   ├── data/            # SQLite: koneksi, skema, repository riwayat
│   ├── models/          # Diagnosis, HistoryEntry, PredictionResult
│   ├── screens/         # splash, onboarding, home, scan, hasil, riwayat, panduan
│   ├── services/        # ApiService (HTTP)
│   ├── state/           # HistoryStore (cache memori di atas SQLite)
│   ├── theme/           # warna & tipografi
│   └── widgets/         # komponen bersama
├── assets/images/       # aset UI
├── test/                # flutter test
├── docs/                # arsitektur & panduan setup
├── scripts/             # run_web, run_device, check
├── android/ ios/ web/   # target platform Flutter
└── README.md
```

## Dokumentasi

| Dokumen | Isi |
| --- | --- |
| [`docs/setup.md`](docs/setup.md) | Cara menjalankan dari nol: web, emulator, HP |
| [`docs/architecture.md`](docs/architecture.md) | Alur sistem, pembagian tanggung jawab, keputusan desain |
| [Backend README](https://github.com/danielassaqovi/dragoncare-backend#readme) | Instalasi backend, unduh model, konfigurasi |
| [Kontrak API](https://github.com/danielassaqovi/dragoncare-backend/blob/main/docs/api.md) | Endpoint, contoh JSON, kode error |

## Pengujian

```bash
./scripts/check.sh
```

Menjalankan `flutter analyze`, `flutter test`, dan unittest backend bila
folder `../dragoncare-backend` tersedia.

Manual:

```bash
flutter analyze
flutter test
```

## Catatan penting

- Backend harus berjalan agar prediksi berfungsi; aplikasi menampilkan
  pesan `CONNECTION_ERROR` bila tidak bisa menghubunginya.
- Base URL diatur di `lib/config/api_config.dart` dan bisa ditimpa lewat
  `--dart-define=API_BASE_URL=...`.
- Live camera di Flutter Web hanya berjalan pada `localhost` atau HTTPS.
- Riwayat disimpan lokal di SQLite dan belum disinkronkan ke server, jadi
  tidak berpindah bila aplikasi dipasang di perangkat lain.
