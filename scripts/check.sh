#!/usr/bin/env bash
# Menjalankan seluruh pemeriksaan: analyze, flutter test, dan (bila ada)
# unittest backend di repositori terpisah.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

BACKEND_DIR="${BACKEND_DIR:-$ROOT/../dragoncare-backend}"

echo "=== flutter analyze ==="
flutter analyze

echo
echo "=== flutter test ==="
flutter test

echo
if [[ -d "$BACKEND_DIR/tests" ]]; then
  PYTHON="${PYTHON:-}"
  if [[ -z "$PYTHON" ]]; then
    if [[ -x "$BACKEND_DIR/.venv/bin/python" ]]; then
      PYTHON="$BACKEND_DIR/.venv/bin/python"
    else
      PYTHON="python3"
    fi
  fi
  echo "=== backend unittest ($BACKEND_DIR) ==="
  (cd "$BACKEND_DIR" && "$PYTHON" -m unittest discover -s tests -v)
else
  echo "=== backend unittest dilewati ==="
  echo "Folder backend tidak ditemukan di: $BACKEND_DIR"
  echo "Setel BACKEND_DIR bila letaknya berbeda."
fi

echo
echo "Semua pemeriksaan selesai."
