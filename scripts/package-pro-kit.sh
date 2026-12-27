#!/usr/bin/env bash
set -euo pipefail

VERSION="v1.0"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
SRC_DIR="${ROOT_DIR}/pro-kit"
DIST_DIR="${ROOT_DIR}/dist"
OUT_ZIP="${DIST_DIR}/scalecost-pro-kit-${VERSION}.zip"

if [[ ! -d "${SRC_DIR}" ]]; then
  echo "Error: pro-kit directory not found at ${SRC_DIR}" >&2
  exit 1
fi

mkdir -p "${DIST_DIR}"
rm -f "${OUT_ZIP}"

# Package cleanly without OS metadata files
if command -v zip >/dev/null 2>&1; then
  (
    cd "${ROOT_DIR}"
    zip -r -q "${OUT_ZIP}" pro-kit -x "*.DS_Store" "*__MACOSX*" "*.swp"
  )
else
  # Portable fallback using Python's built-in zipfile module
  python3 - "${ROOT_DIR}" "${OUT_ZIP}" <<'PY'
import os, sys, zipfile
root_dir, out_zip = sys.argv[1], sys.argv[2]
src_dir = os.path.join(root_dir, "pro-kit")
skip_suffixes = (".DS_Store", ".swp")
with zipfile.ZipFile(out_zip, "w", compression=zipfile.ZIP_DEFLATED) as zf:
    for dirpath, dirnames, filenames in os.walk(src_dir):
        dirnames[:] = sorted(d for d in dirnames if d != "__MACOSX")
        for fname in sorted(filenames):
            if fname.endswith(skip_suffixes):
                continue
            full_path = os.path.join(dirpath, fname)
            arcname = os.path.relpath(full_path, root_dir)
            zf.write(full_path, arcname)
PY
fi

SIZE="$(ls -lh "${OUT_ZIP}" | awk '{print $5}')"
echo "Packaged: ${OUT_ZIP} (${SIZE})"
