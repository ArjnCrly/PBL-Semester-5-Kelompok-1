#!/usr/bin/env bash
# Menjalankan Flutter Web beserta backend-nya.
#
# Backend ada di repositori terpisah. Secara default skrip mencari folder
# backend di ../dragoncare-backend (satu level di atas repo ini). Ubah
# dengan BACKEND_DIR bila lokasinya berbeda.
#
# Contoh:
#   ./scripts/run_web.sh
#   WEB_PORT=8090 BACKEND_PORT=5002 ./scripts/run_web.sh
#   BACKEND_DIR=~/proyek/dragoncare-backend ./scripts/run_web.sh
#   ./scripts/run_web.sh --only-web        # backend sudah jalan terpisah
#
# Setelah selesai, buka http://localhost:<WEB_PORT> di browser.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

WEB_PORT="${WEB_PORT:-8090}"
BACKEND_PORT="${BACKEND_PORT:-5000}"
BACKEND_DIR="${BACKEND_DIR:-$ROOT/../dragoncare-backend}"

ONLY_WEB=0
for arg in "$@"; do
  case "$arg" in
    --only-web) ONLY_WEB=1 ;;
    *) echo "Argumen tidak dikenal: $arg" >&2; exit 2 ;;
  esac
done

BACKEND_PID=""
cleanup() {
  if [[ -n "$BACKEND_PID" ]]; then
    echo
    echo "Menghentikan backend (pid $BACKEND_PID)..."
    kill "$BACKEND_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT INT TERM

if [[ "$ONLY_WEB" -eq 0 ]]; then
  if [[ ! -x "$BACKEND_DIR/scripts/run_backend.sh" ]]; then
    echo "Folder backend tidak ditemukan di: $BACKEND_DIR" >&2
    echo >&2
    echo "Clone repositori backend lebih dulu, sejajar dengan repo ini:" >&2
    echo "  git clone https://github.com/danielassaqovi/dragoncare-backend.git ../dragoncare-backend" >&2
    echo >&2
    echo "Atau tentukan lokasinya lewat BACKEND_DIR, atau jalankan backend" >&2
    echo "sendiri lalu pakai: ./scripts/run_web.sh --only-web" >&2
    exit 1
  fi

  WEB_PORT="$WEB_PORT" FLASK_PORT="$BACKEND_PORT" \
    "$BACKEND_DIR/scripts/run_backend.sh" &
  BACKEND_PID=$!

  echo "Menunggu backend siap..."
  for _ in $(seq 1 40); do
    if curl -fsS "http://127.0.0.1:${BACKEND_PORT}/api/health" >/dev/null 2>&1; then
      echo "Backend siap."
      break
    fi
    sleep 1
  done
else
  echo "Mode --only-web: memakai backend yang sudah berjalan di port ${BACKEND_PORT}."
fi

echo
echo "Flutter Web akan tersedia di: http://localhost:${WEB_PORT}"
echo

flutter run -d web-server \
  --web-port "$WEB_PORT" \
  --web-hostname 0.0.0.0 \
  --dart-define=API_BASE_URL="http://127.0.0.1:${BACKEND_PORT}"
