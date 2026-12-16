#!/bin/zsh
# Runs PetKit's tests: ./tests/run-tests.sh   (needs swiftc, like building a pet)
set -e
KIT="${0:A:h:h}"
/usr/bin/python3 -B "$KIT/tests/test_build.py"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/fixture/projects/"{alpha,beta,_private,.hidden} "$TMP/fixture/extra"
touch "$TMP/fixture/projects/alpha/README.md"
cat > "$TMP/fixture/pet.json" <<JSON
{ "name": "Tester", "owner": "Tester", "personality": "A test pet.", "size": 9999, "color": "#FF0000",
  "projectsFolders": ["$TMP/fixture/projects"], "projects": ["$TMP/fixture/extra", "$TMP/fixture/missing"], "webSearch": false }
JSON
cat "$KIT/engine/PetShell.swift" "$KIT/engine/PetKit.swift" "$KIT/engine/Critters.swift" "$KIT/tests/PetKitTests.swift" > "$TMP/main.swift"
swiftc -o "$TMP/petkit-tests" "$TMP/main.swift" -framework AppKit
cd "$TMP/fixture" && PETKIT_SUPPORT_DIR="$TMP/fixture/support" "$TMP/petkit-tests" "$KIT"
