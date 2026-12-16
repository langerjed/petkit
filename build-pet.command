#!/bin/zsh
# ./build-pet.command [pets/Name ...] builds every example when no folders are given.
# Set PETKIT_NO_INSTALL=1 to leave the apps in their build folders.
set -e
if ! command -v swiftc >/dev/null; then
  echo "Install Apple's command line tools first with xcode-select --install"
  exit 1
fi
exec /usr/bin/python3 -B "${0:A:h}/setup/build.py" "$@"
