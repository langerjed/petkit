#!/bin/zsh
# Makes a new pet folder in pets/ from a few questions, then builds it.
set -e
KIT="${0:A:h}"
cd "$KIT"
read "NAME?Pet's name: "
NAME="${NAME//\"/}"
[[ -n "${NAME//[^A-Za-z0-9]/}" ]] || { echo "The name needs letters or numbers."; exit 1; }
[[ -e "pets/$NAME" ]] && { echo "pets/$NAME already exists."; exit 1; }
read "OWNER?Your name (what $NAME calls you): "
read "PERSON?Describe $NAME's personality in a sentence or two: "
read "FOLDER?A folder of your projects $NAME may read (e.g. ~/Code; Return to skip): "
read "COLOR?Colour as #RRGGBB (Return for orange): "
read "EARS?Ears: cat, bunny, bear, antenna or none (Return for cat): "
mkdir -p "pets/$NAME"
NAME="$NAME" OWNER="$OWNER" PERSON="$PERSON" FOLDER="$FOLDER" COLOR="${COLOR:-#F2A541}" EARS="${EARS:-cat}" /usr/bin/python3 - "pets/$NAME/pet.json" <<'PY'
import json, os, sys
cfg = {
  "name": os.environ["NAME"],
  "owner": os.environ["OWNER"],
  "personality": os.environ["PERSON"] or "Friendly, curious and a little cheeky.",
  "greeting": f"Hi! I'm {os.environ['NAME']}. Ask me about your projects, the news, or anything.",
  "projectsFolders": [os.environ["FOLDER"]] if os.environ["FOLDER"] else [],
  "color": os.environ["COLOR"],
  "ears": os.environ["EARS"],
  "size": 110,
  "idleLines": ["Hi!", "Double-click me to chat.", "I'm watching the desktop for you."],
  "wander": True,
}
json.dump(cfg, open(sys.argv[1], "w"), indent=2, ensure_ascii=False)
PY
echo "Made pets/$NAME/pet.json. Edit it any time (add a \"sprite\" PNG to give $NAME a picture), then rebuild."
./build-pet.command "pets/$NAME"
open ~/Applications/"$NAME.app"
