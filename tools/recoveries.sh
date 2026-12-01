#!/bin/bash
# Find the newest SHRP, OrangeFox and PitchBlack zips on this laptop and publish them
# (download page + Ultimate ROM app).
#
#   bash tools/recoveries.sh          # show what it found (nothing is uploaded)
#   bash tools/recoveries.sh release  # upload + publish them
set -e -f   # -f: keep the *patterns* below literal
RUN=${1:-}
cd "$(dirname "$0")/.."
export UR_SERVER=${UR_SERVER:-gord@100.96.176.61}
#      id    name in app/page   filename pattern (case-insensitive)
RECS=( "shrp  SHRP               *shrp*a50*.zip *SHRP*.zip"
       "ofox  OrangeFox          *orangefox*a50*.zip *OrangeFox*.zip"
       "pbrp  PitchBlack_(PBRP)  *pbrp*a50*.zip *PBRP*.zip *pitchblack*.zip"
       "shrp_addon  SHRP_Add-on_Rescue  *SHRP_Addon*.zip" )

newest() {  # newest zip under home matching any pattern (skips ROM zips and our own uploads)
  local args=() p; for p in "$@"; do args+=(-iname "$p" -o); done; unset 'args[${#args[@]}-1]'
  local skip=(! -iname '*addon*'); [[ "$*" == *[Aa]ddon* ]] && skip=()   # add-ons only for the add-on entry
  find ~ -maxdepth 6 -type f \( "${args[@]}" \) "${skip[@]}" ! -iname '*Ultimate_Rom*' ! -iname 'Recovery_A50_*' \
       -size -200M -printf '%T@ %p\n' 2>/dev/null | sort -rn | head -1 | cut -d' ' -f2-
}
version() {  # first x.y[.z] number in the file name, else the file date
  local v; v=$(basename "$1" | grep -oE '[vV]?[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1 | tr -d vV)
  echo "${v:-$(date -r "$1" +%Y%m%d)}"
}

for r in "${RECS[@]}"; do
  set -- $r; id=$1; name=${2//_/ }; shift 2
  f=$(newest "$@")
  if [ -z "$f" ]; then echo "$name: no zip found"; continue; fi
  v=$(version "$f")
  echo "$name $v  <-  $f"
  if [ "$RUN" = release ]; then bash tools/release_recovery.sh "$id" "$name" "$v" "$f"; fi
done
if [ "$RUN" != release ]; then echo; echo "Looks right? Publish with: bash tools/recoveries.sh release"; fi
