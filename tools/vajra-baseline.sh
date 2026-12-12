#!/usr/bin/env bash
# Local baseline build; no original game binaries or output belong in Git.
set -euo pipefail
cd "$(dirname "$0")/.."
if (( $# > 1 )); then
    echo "Usage: bash tools/vajra-baseline.sh [absolute/path/to/Steam/gamemd.exe]" >&2
    exit 2
fi
original="${1:-orig/gamemd.exe}"
if [[ ! -f "$original" ]]; then
    echo "Supply the absolute path to your unmodified Steam gamemd.exe." >&2
    exit 2
fi
expected=2a1307f6f57c9c492f985b4e3afb88e6
actual="$(md5sum < "$original")"
actual="${actual%% *}"
if [[ "$actual" != "$expected" ]]; then
    echo "Unexpected Steam executable MD5: $actual (expected $expected)" >&2
    exit 2
fi
for tool in git curl 7z cabextract wine wineboot wineserver python3 clang uv sha256sum; do
    command -v "$tool" >/dev/null || { echo "Missing prerequisite: $tool" >&2; exit 2; }
done
mkdir -p orig
if ! git check-ignore -q orig/gamemd.exe; then
    echo "Original executable must be excluded from Git." >&2
    exit 2
fi
if [[ ! "$original" -ef orig/gamemd.exe ]]; then
    if [[ -e orig/gamemd.exe ]]; then
        echo "orig/gamemd.exe already exists; refusing to overwrite it." >&2
        exit 2
    fi
    cp -- "$original" orig/gamemd.exe
fi
bash tools/setup_toolchain.sh
uv run tools/exelink/build.py
uv run tools/exelink/prepare.py --objdir build/exelink/obj
uv run tools/exelink/link.py --hybrid --source-data --search-literals --out build/exelink/vajra-baseline-pinned
uv run tools/exelink/link_diag.py --strict --artwork-from orig/gamemd.exe --out build/exelink/vajra-baseline-unpinned
printf '\nBuild commands completed. Inspect the reports before playtesting.\n'
printf '%s\n' 'Pinned: build/exelink/vajra-baseline-pinned/image.exe' 'Unpinned: build/exelink/vajra-baseline-unpinned/strict.exe'
