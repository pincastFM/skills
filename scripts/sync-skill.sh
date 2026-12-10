#!/usr/bin/env bash
# Copies the Pincast skill from the live docs into skills/pincast/SKILL.md.
# The docs are the source: never edit SKILL.md in this repository by hand.
set -euo pipefail

SRC="${SKILL_SOURCE:-https://docs.pincast.fm/skill.md}"
DEST="$(cd "$(dirname "$0")/.." && pwd)/skills/pincast/SKILL.md"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

curl -fsSL --retry 3 --retry-delay 10 --max-time 60 \
  -H 'Accept: text/markdown, text/plain' \
  -A 'pincast-skills-sync (+https://github.com/pincastFM/skills)' \
  "$SRC" -o "$TMP"

# Refuse anything that isn't the skill: an error page, an empty answer, a renamed skill.
size=$(wc -c < "$TMP")
if [ "$size" -lt 1000 ] || [ "$size" -gt 100000 ]; then
  echo "sync-skill: $SRC answered $size bytes; expected 1 KB to 100 KB" >&2; exit 1
fi
if [ "$(head -n 1 "$TMP")" != "---" ]; then
  echo "sync-skill: $SRC doesn't start with frontmatter" >&2; exit 1
fi
if ! sed -n '2,10p' "$TMP" | grep -qx 'name: pincast'; then
  echo "sync-skill: $SRC has no 'name: pincast' in its frontmatter" >&2; exit 1
fi
if ! sed -n '2,10p' "$TMP" | grep -q '^description: '; then
  echo "sync-skill: $SRC has no description in its frontmatter" >&2; exit 1
fi
if grep -qi '<html' "$TMP"; then
  echo "sync-skill: $SRC answered HTML" >&2; exit 1
fi

if cmp -s "$TMP" "$DEST"; then
  echo "sync-skill: no change"
else
  cp "$TMP" "$DEST"
  echo "sync-skill: SKILL.md updated from $SRC"
fi
