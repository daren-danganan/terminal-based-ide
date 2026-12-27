#!/usr/bin/env bash
# Builds a download for each system into dist/. Needs cargo-zigbuild.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist
for target in "windows-x64 x86_64-pc-windows-gnu nv.exe" "linux-x64 x86_64-unknown-linux-musl nv" \
  "mac-apple-silicon aarch64-apple-darwin nv" "mac-intel x86_64-apple-darwin nv"; do
  set -- $target
  cargo zigbuild --quiet --release --manifest-path launcher/Cargo.toml --target "$2"
  python3 - "$1" "launcher/target/$2/release/$3" "$3" <<'PY'
import subprocess, sys, zipfile
system, binary, name = sys.argv[1:]
files = subprocess.check_output(["git", "ls-files", "config", "lib", "tests", "README.md", "GUIDE.md", "KEYS.md", ".gitignore"], text=True)
if system.startswith("mac"):
    files += "launcher/mac-app.sh launcher/nv.icns\n"
with zipfile.ZipFile(f"dist/nv-{system}.zip", "w", zipfile.ZIP_DEFLATED) as z:
    for file in files.split():
        z.write(file, "nv/" + file)
    z.write(binary, "nv/" + name)
PY
  echo "dist/nv-$1.zip"
done
