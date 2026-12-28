#!/bin/bash
# render.sh NEANES [SCORE PDF]...
#
# Renders all the scores with one launch of Neanes, since starting it takes most of the time.
#
# Neanes writes each PDF next to its score, hides failures from its exit code, and on a Mac
# keeps running afterwards. This works around all three.
set -euo pipefail

neanes=$PWD/$1
shift

work=$(mktemp -d "${TMPDIR:-/tmp}/neanes.XXXXXX")
pid=
trap '[[ -z $pid ]] || kill "$pid" 2>/dev/null || true; wait 2>/dev/null || true; rm -rf "$work"' EXIT

# Each score in a folder of its own, because names repeat.
scores=() pdfs=() copies=()
while (($#)); do
  copy=$work/${#scores[@]}/$(basename "$1")
  mkdir "$(dirname "$copy")"
  cp -L "$1" "$copy"
  chmod u+w "$copy"
  scores+=("$1") pdfs+=("$2") copies+=("$copy")
  shift 2
done

# Without the "occluded" option, it can wait forever while other windows cover its own.
# https://github.com/neanes/neanes/pull/3067
: > "$work/log"
"$neanes" --no-sandbox --no-update --user-data-dir="$work/profile" \
  --disable-backgrounding-occluded-windows \
  --silent-pdf "${copies[@]}" > "$work/log" 2>&1 &
pid=$!

# Until it's done, or has printed nothing for a minute. It prints a line after each score.
size=0 idle=0
while ((idle < 600)); do
  if grep -q '^Successfully wrote' "$work/log" || ! kill -0 "$pid" 2>/dev/null; then
    break
  fi
  sleep 0.1
  new_size=$(wc -c < "$work/log")
  if ((new_size == size)); then
    idle=$((idle + 1))
  else
    size=$new_size idle=0
  fi
done

failed=0
for i in "${!scores[@]}"; do
  pdf=${copies[i]%.byzx}.pdf
  # The line comes after the whole file is written.
  if grep -qF "DONE ${copies[i]} => " "$work/log" && [[ -s $pdf ]]; then
    cp "$pdf" "${pdfs[i]}"
  else
    echo "Neanes didn't make a PDF of ${scores[i]}" >&2
    failed=1
  fi
done
if ((failed)); then
  echo "Its output:" >&2
  cat "$work/log" >&2
  exit 1
fi
