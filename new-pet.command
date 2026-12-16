#!/bin/zsh
# Makes a new pet. Claude interviews you (what it's for, its personality, its look…), writes
# pets/<Name>/pet.json, then this builds and starts the pet. Without Claude, it asks a few quick questions instead.
#   ./new-pet.command           Claude-guided setup
#   ./new-pet.command --quick   just the quick questions
set -e
KIT="${0:A:h}"
cd "$KIT"
command -v swiftc >/dev/null || { echo "swiftc not found. Install Apple's command line tools first:  xcode-select --install"; exit 1; }

RESULT="$(mktemp)"
DIR=""
if [[ "$1" != "--quick" ]]; then
  if PETKIT_RESULT="$RESULT" /usr/bin/python3 -B setup/interview.py; then
    DIR="$(cat "$RESULT")"
  elif [[ $? -ne 2 ]]; then
    rm -f "$RESULT"; exit 1
  fi
fi
rm -f "$RESULT"

if [[ -z "$DIR" ]]; then
  echo "Quick setup: a few questions, then your pet is built."
  read "NAME?Pet's name: "
  /usr/bin/python3 -B - "$NAME" <<'PY'
import sys
sys.path.insert(0, "setup")
from build import executable_name
try:
    executable_name(sys.argv[1])
except ValueError as error:
    sys.exit(str(error))
PY
  [[ -e "pets/$NAME" ]] && { echo "pets/$NAME already exists."; exit 1; }
  read "OWNER?Your name (what $NAME calls you): "
  read "PERSON?Describe $NAME's personality in a sentence or two: "
  read "SKILLS?What's $NAME for? (e.g. explain my code, tech news; comma-separated, Return to skip): "
  read "FOLDER?A folder of your projects $NAME may read (e.g. ~/Code; Return to skip): "
  read "ANIMAL?Animal: fox, cat, bunny, bear, panda, penguin, frog, mouse or lion (Return for fox): "
  mkdir "pets/$NAME"
  NAME="$NAME" OWNER="$OWNER" PERSON="$PERSON" SKILLS="$SKILLS" FOLDER="$FOLDER" ANIMAL="${ANIMAL:-fox}" /usr/bin/python3 - "pets/$NAME/pet.json" <<'PY'
import json, os, sys
cfg = {
  "name": os.environ["NAME"],
  "owner": os.environ["OWNER"],
  "personality": os.environ["PERSON"] or "Friendly, curious and a little cheeky.",
  "greeting": f"Hi! I'm {os.environ['NAME']}. Ask me about your projects, the news, or anything.",
  "skills": [s.strip() for s in os.environ["SKILLS"].split(",") if s.strip()],
  "projectsFolders": [os.environ["FOLDER"]] if os.environ["FOLDER"] else [],
  "animal": os.environ["ANIMAL"].strip().lower() or "fox",
  "size": 110,
  "idleLines": ["Hi!", "Double-click me to chat.", "I'm watching the desktop for you."],
  "wander": True,
}
json.dump(cfg, open(sys.argv[1], "w"), indent=2, ensure_ascii=False)
PY
  DIR="pets/$NAME"
fi

NAME="$(plutil -extract name raw -o - "$DIR/pet.json")"
echo "Building $NAME… (edit $DIR/pet.json any time, then run ./build-pet.command \"$DIR\")"
./build-pet.command "$DIR"
[[ -n "$PETKIT_NO_INSTALL" ]] && exit 0
open ~/Applications/"$NAME.app"
echo "🎉 $NAME is on your desktop. Double-click it to chat."
