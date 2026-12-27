#!/usr/bin/env bash
# Builds nv.app beside nv: a Mac app that opens nv in iTerm, or in Terminal.
set -euo pipefail
cd "$(dirname "$0")/.."
app=nv.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp launcher/nv.icns "$app/Contents/Resources/nv.icns"

cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>nv</string>
  <key>CFBundleIdentifier</key><string>local.nv</string>
  <key>CFBundleExecutable</key><string>open-nv</string>
  <key>CFBundleIconFile</key><string>nv</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSArchitecturePriority</key><array><string>arm64</string><string>x86_64</string></array>
</dict>
</plist>
PLIST

cat > "$app/Contents/MacOS/open-nv" <<'SH'
#!/bin/bash
contents="$(cd "$(dirname "$0")/.." && pwd)"
if [ ! -x "$contents/../../nv" ]; then
  osascript -e 'display alert "Can’t find nv" message "Keep nv.app in the same folder as nv. You can drag it to the Dock from there."'
  exit 1
fi
terminal=Terminal
for dir in /Applications "$HOME/Applications"; do
  [ -d "$dir/iTerm.app" ] && terminal="$dir/iTerm.app"
done
exec open -a "$terminal" "$contents/Resources/nv.command"
SH

# If nv fails, wait for a key, so the message can be read before the window closes.
cat > "$app/Contents/Resources/nv.command" <<'SH'
#!/bin/bash
"$(cd "$(dirname "$0")/../../.." && pwd)/nv" || read -n 1 -s -r -p "Press any key to close."
SH

chmod +x "$app/Contents/MacOS/open-nv" "$app/Contents/Resources/nv.command"
touch "$app" # so that macOS shows a changed icon
echo "$app"
