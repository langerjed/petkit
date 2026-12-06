#!/bin/zsh
# Rebuilds the README pictures in docs/images from the example pets.
#   ./tools/render-images.command "<question>" "<answer>"   (the exchange shown in the chat window)
# Needs Python 3 with Pillow (pip3 install pillow).
set -e
KIT="${0:A:h:h}"; cd "$KIT"
Q="${1:-Any cool space news this week?}"
A="${2:-Ooh, let me look that up! Here's what's new up there this week…}"
TMP="$(mktemp -d)"
PETKIT_NO_INSTALL=1 ./build-pet.command
for n in Sol Ember Mochi Bramble Pebble; do pets/$n/build/$n.app/Contents/MacOS/$n --snapshot "$TMP/$n"; done
pets/Ember/build/Ember.app/Contents/MacOS/Ember --snapshot-animals "$TMP/animals"
pets/Pebble/build/Pebble.app/Contents/MacOS/Pebble --snapshot-chat "$TMP/chat.png" "$Q" "$A"
python3 tools/compose-readme-images.py "$TMP" docs/images
rm -rf "$TMP"
echo "Updated docs/images."
