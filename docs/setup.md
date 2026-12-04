# Setup & Menjalankan Proyek

Panduan dari kondisi repo baru di-clone sampai aplikasi berjalan di web,
emulator, atau HP.

Proyek ini terdiri dari **dua repositori**:

| Repositori | Isi | URL |
| --- | --- | --- |
| `dragoncare-app` | Aplikasi Flutter (repo ini) | <https://github.com/ArjnCrly/PBL-Semester-5-Kelompok-1> |
| `dragoncare-backend` | REST API FastAPI + model TFLite | <https://github.com/danielassaqovi/dragoncare-backend> |

## 0. Prasyarat

| Kebutuhan | Versi / catatan |
| --- | --- |
| Flutter SDK | 3.35+ (Dart 3) |
| Python | 3.11 atau 3.12 |
| Android SDK | untuk build/HP Android |
| `adb` | untuk pengujian di perangkat fisik |

Perintah di bawah memakai bash. Untuk **fish shell**, ganti
`VAR=nilai perintah` menjadi `env VAR=nilai perintah`.

## 1. Clone kedua repositori berdampingan

Skrip di repo aplikasi mencari backend di `../dragoncare-backend`, jadi
letakkan keduanya dalam satu folder induk:

```bash
mkdir -p ~/proyek && cd ~/proyek
git clone https://github.com/ArjnCrly/PBL-Semester-5-Kelompok-1.git dragoncare-app
git clone https://github.com/danielassaqovi/dragoncare-backend.git dragoncare-backend

cd dragoncare-app
flutter pub get
```

Lokasi backend berbeda? Setel `BACKEND_DIR` saat menjalankan skrip:

```bash
BACKEND_DIR=/path/ke/dragoncare-backend ./scripts/run_web.sh
```

## 2. Siapkan backend

```bash
cd ../dragoncare-backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt -r requirements-dev.txt
```

## 3. Unduh model

Model tidak ikut Git karena berukuran ±6 MB per file.

```bash
./scripts/download_models.sh
```

Verifikasi:

```bash
ls -lh models/
# model_batang.tflite, model_buah.tflite,
# class_mapping_*.json, metrics_*.json
```

Detail lain (unduh manual per file ID, konfigurasi environment) ada di
[README backend](https://github.com/danielassaqovi/dragoncare-backend#readme).

## 4. Jalankan backend

```bash
./scripts/run_backend.sh
```

Default `http://0.0.0.0:5000`. Cek kesiapan:

```bash
curl -s http://127.0.0.1:5000/api/health
```

Harus muncul `"model_loaded":true` dan kedua organ `"loaded":true`.

Dokumentasi interaktif API tersedia di <http://127.0.0.1:5000/docs>.

Jika port 5000 sudah dipakai program lain:

```bash
APP_PORT=5002 ./scripts/run_backend.sh
```

Alternatif tanpa memasang Python (butuh Docker):

```bash
docker compose up --build
```

## 5. Jalankan aplikasi

### 5a. Web (paling cepat untuk demo)

```bash
cd ../dragoncare-app
./scripts/run_web.sh
```

Skrip menyalakan backend (dari `../dragoncare-backend`) dengan CORS yang
sesuai, lalu menjalankan Flutter web di port 8090. Buka
**http://localhost:8090**.

Bila backend sudah jalan terpisah:

```bash
WEB_PORT=8090 BACKEND_PORT=5002 ./scripts/run_web.sh --only-web
```

Catatan: browser hanya mengizinkan kamera pada *secure context*, yaitu
`localhost` atau HTTPS. Membuka lewat IP LAN membuat live camera gagal
(tombol Galeri tetap berfungsi).

### 5b. Emulator Android

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000
```

`10.0.2.2` adalah alias `127.0.0.1` komputer dari dalam emulator.

### 5c. HP fisik

Paling andal lewat kabel USB:

```bash
./scripts/run_device.sh
```

Skrip menjalankan `adb reverse` lalu memasang aplikasi dengan base URL
`http://127.0.0.1:<port backend>`.

Alternatif lewat Wi-Fi (komputer dan HP harus satu jaringan):

```bash
flutter run --dart-define=API_BASE_URL=http://IP-LAN-KOMPUTER:5000
```

## 6. Menjalankan pengujian

```bash
cd ../dragoncare-app
./scripts/check.sh
```

Skrip menjalankan `flutter analyze`, `flutter test`, lalu unittest
backend bila `../dragoncare-backend` tersedia.

Manual:

```bash
flutter analyze
flutter test
cd ../dragoncare-backend && python -m unittest discover -s tests -v
```

## 7. Masalah umum

| Gejala | Penyebab | Solusi |
| --- | --- | --- |
| `Folder backend tidak ditemukan` | Repo backend belum di-clone di `../dragoncare-backend` | Clone backend atau setel `BACKEND_DIR` |
| `model_loaded: false` | `.tflite` belum ada | Jalankan `download_models.sh` di repo backend |
| `CONNECTION_ERROR` di aplikasi | Backend mati / base URL salah | Cek `curl /api/health`, cocokkan port |
| Error CORS di console browser | Origin tidak terdaftar | Jalankan backend dengan `WEB_PORT` yang sama dengan port web |
| Kamera tidak muncul di web | Bukan `localhost`/HTTPS | Buka lewat `http://localhost:8090` |
| `Address already in use` | Port terpakai | Ganti `FLASK_PORT` / `WEB_PORT` |
| HP tidak terdeteksi | USB debugging belum diizinkan | Terima dialog "Allow USB debugging" |
