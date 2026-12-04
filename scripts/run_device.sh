#!/usr/bin/env bash
# Memasang aplikasi ke HP Android yang terhubung lewat USB.
#
# Skrip ini membuat adb reverse sehingga 127.0.0.1:<port> di HP
# mengarah ke backend di komputer.
#
# Contoh:
#   ./scripts/run_device.sh
#   BACKEND_PORT=5002 ./scripts/run_device.sh
#   DEVICE_ID=RRCX405M8RM ./scripts/run_device.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

BACKEND_PORT="${BACKEND_PORT:-5000}"

if ! command -v adb >/dev/null 2>&1; then
  echo "adb tidak ditemukan. Pasang Android platform-tools lebih dulu." >&2
  exit 1
fi

DEVICE_ID="${DEVICE_ID:-}"
if [[ -z "$DEVICE_ID" ]]; then
  DEVICE_ID="$(adb devices | awk 'NR>1 && $2=="device" {print $1; exit}')"
fi

if [[ -z "$DEVICE_ID" ]]; then
  echo "Tidak ada perangkat Android yang terdeteksi (status 'device')." >&2
  echo "Periksa: adb devices  — dan terima dialog 'Allow USB debugging' di HP." >&2
  exit 1
fi

echo "Perangkat: $DEVICE_ID"

if curl -fsS "http://127.0.0.1:${BACKEND_PORT}/api/health" >/dev/null 2>&1; then
  echo "Backend terdeteksi di port ${BACKEND_PORT}."
else
  echo "Peringatan: backend belum merespons di port ${BACKEND_PORT}." >&2
  echo "Jalankan skrip backend di terminal lain, misalnya:" >&2
  echo "  ../dragoncare-backend/scripts/run_backend.sh" >&2
fi

echo "Meneruskan port ${BACKEND_PORT} ke perangkat (adb reverse)..."
adb -s "$DEVICE_ID" reverse "tcp:${BACKEND_PORT}" "tcp:${BACKEND_PORT}"

echo "Memasang & menjalankan aplikasi..."
flutter run -d "$DEVICE_ID" \
  --dart-define=API_BASE_URL="http://127.0.0.1:${BACKEND_PORT}"
