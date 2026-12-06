#!/bin/zsh
# Gives your PetKit pets a long-lived Claude key (about a year), stored in your macOS Keychain.
# Every PetKit pet uses it automatically, so they keep working even if your normal Claude login expires.
SERVICE="PetKit - Claude token"

CLAUDE=""
for p in "$HOME/.local/bin/claude" "$HOME/.claude/local/claude" /opt/homebrew/bin/claude /usr/local/bin/claude; do
  [[ -x "$p" ]] && CLAUDE="$p" && break
done
if [[ -z "$CLAUDE" ]]; then
  CLAUDE=$(print -l "$HOME/Library/Application Support/Claude/claude-code/"*/*/claude.app/Contents/MacOS/claude(N) | sort -V | tail -1)
fi
if [[ -z "$CLAUDE" ]]; then
  echo "Claude Code not found. Install it from https://claude.com/claude-code, then run this again."
  read -k1 "?Press any key to close."
  exit 1
fi

echo "Step 1: a browser window opens. Approve it, and a long token will print here."
echo
"$CLAUDE" setup-token
echo
echo "Step 2: copy that token (it starts with sk-ant-) and paste it below."
printf "Token: "
stty -echo
read TOKEN
stty echo
printf "\n"
TOKEN="${TOKEN//[[:space:]]/}"
# A paste can arrive doubled (the same key two or three times in a row): keep only the first copy.
if [[ "$TOKEN" == sk-ant-*sk-ant-* ]]; then
  REST="${TOKEN#sk-ant-}"
  TOKEN="sk-ant-${REST%%sk-ant-*}"
  echo "(That paste had the key more than once; keeping just one copy.)"
fi
if [[ -z "$TOKEN" ]]; then
  echo "No token entered. Nothing changed."
  read -k1 "?Press any key to close."
  exit 1
fi

security delete-generic-password -s "$SERVICE" >/dev/null 2>&1
if security add-generic-password -a "$USER" -s "$SERVICE" -w "$TOKEN" >/dev/null; then
  echo "Saved in your Keychain as \"$SERVICE\". Your pets will use it from their next question on."
else
  echo "Could not save to the Keychain."
fi
unset TOKEN
read -k1 "?Press any key to close."
