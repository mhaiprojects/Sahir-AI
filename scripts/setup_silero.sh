#!/usr/bin/env bash
# Download official Silero VAD v6 ONNX (MIT, snakers4/silero-vad) into models/silero/
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="${ROOT}/models/silero/silero_vad.onnx"
URL="https://github.com/snakers4/silero-vad/raw/v6.2/src/silero_vad/data/silero_vad.onnx"
SHA256="1a153a22f4509e292a94e67d6f9b85e8deb25b4988682b7e174c65279d8788e3"
EXPECTED_BYTES=2327524

mkdir -p "$(dirname "${DEST}")"

if [[ -f "${DEST}" ]]; then
  actual=$(sha256sum "${DEST}" | awk '{print $1}')
  if [[ "${actual}" == "${SHA256}" ]]; then
    echo "Silero VAD model already present (${EXPECTED_BYTES} bytes, hash ok)"
    exit 0
  fi
  echo "Existing ${DEST} has wrong hash; re-downloading..."
fi

echo "Downloading Silero VAD ONNX from ${URL}..."
curl -fsSL -o "${DEST}.partial" "${URL}"
mv "${DEST}.partial" "${DEST}"

actual=$(sha256sum "${DEST}" | awk '{print $1}')
size=$(wc -c <"${DEST}" | tr -d ' ')
if [[ "${actual}" != "${SHA256}" || "${size}" != "${EXPECTED_BYTES}" ]]; then
  rm -f "${DEST}"
  echo "Download failed: expected sha256=${SHA256} size=${EXPECTED_BYTES}, got sha256=${actual} size=${size}" >&2
  exit 1
fi

chmod 644 "${DEST}"
echo "Silero VAD ready at ${DEST}"