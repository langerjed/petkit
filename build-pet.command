#!/bin/zsh
# Builds a pet from its folder and installs it to ~/Applications.
#   ./build-pet.command pets/Pip        (or double-click: builds every pet in pets/)
#   PETKIT_NO_INSTALL=1 ./build-pet.command …   builds into pets/<Name>/build/ only
set -e
KIT="${0:A:h}"
cd "$KIT"

build_one() {
  local DIR="${1:A}"
  local CONFIG="$DIR/pet.json"
  [[ -f "$CONFIG" ]] || { echo "No pet.json in $DIR"; return 1; }
  plutil -convert json -o /dev/null "$CONFIG" 2>/dev/null || { echo "$CONFIG isn't valid JSON. Check commas and quotes."; return 1; }
  local NAME="$(plutil -extract name raw -o - "$CONFIG")"
  local SPRITE="$(plutil -extract sprite raw -o - "$CONFIG" 2>/dev/null || true)"
  local SAFE="${NAME//[^A-Za-z0-9]/}"
  [[ -n "$SAFE" ]] || { echo "pet.json needs a \"name\" with letters or numbers."; return 1; }

  local OUT="$DIR/build/$NAME.app"
  local TMP="$(mktemp -d)"
  rm -rf "$OUT"; mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources"
  cat "$KIT/engine/PetShell.swift" "$KIT/engine/PetKit.swift" "$KIT/engine/Critters.swift" "$KIT/engine/PetApp.swift" > "$TMP/main.swift"
  echo "Building $NAME…"
  swiftc -O -o "$OUT/Contents/MacOS/$SAFE" "$TMP/main.swift" -framework AppKit
  rm -rf "$TMP"
  cp "$CONFIG" "$OUT/Contents/Resources/pet.json"
  if [[ -n "$SPRITE" && ! -f "$DIR/$SPRITE" ]]; then echo "pet.json names sprite \"$SPRITE\", but it isn't in $DIR."; return 1; fi
  # Every picture next to pet.json (sprite and animation frames) goes into the app.
  for img in "$DIR"/*.png(N); do cp "$img" "$OUT/Contents/Resources/"; done
  cat > "$OUT/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>$NAME</string>
  <key>CFBundleDisplayName</key><string>$NAME</string>
  <key>CFBundleExecutable</key><string>$SAFE</string>
  <key>CFBundleIdentifier</key><string>local.petkit.${SAFE:l}</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
  codesign --force --sign - "$OUT" >/dev/null 2>&1 || true
  if [[ -n "$PETKIT_NO_INSTALL" ]]; then echo "Built $OUT (not installed)"; return 0; fi
  mkdir -p ~/Applications
  rm -rf ~/Applications/"$NAME.app"
  cp -R "$OUT" ~/Applications/
  echo "Done: ~/Applications/$NAME.app (open it to start $NAME)"
}

if ! command -v swiftc >/dev/null; then
  echo "swiftc not found. Install Apple's command line tools first:  xcode-select --install"; exit 1
fi
if [[ $# -gt 0 ]]; then
  for d in "$@"; do build_one "$d"; done
else
  for d in "$KIT"/pets/*(/); do build_one "$d"; done
fi
