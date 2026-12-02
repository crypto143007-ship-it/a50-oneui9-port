#!/bin/bash
# Find the newest root manager APKs on this laptop and publish them (download page + Ultimate ROM app).
#   bash tools/managers.sh          # show what it found (nothing uploaded)
#   bash tools/managers.sh release  # upload + publish
# id must match the kernel tag ("" = main kernel, which uses APatch) so the app can mark
# "(for your kernel)".
set -e -f
RUN=${1:-}
cd "$(dirname "$0")/.."
export UR_SERVER=${UR_SERVER:-gord@100.96.176.61} KIND=managers
#      id      name                 filename patterns
MGRS=( "KSU     KernelSU_manager     KernelSU*.apk *KernelSU*.apk"
       "SUKISU  SukiSU_Nova_manager  SukiSU*.apk"
       "-       APatch_manager       APatch*.apk" )
newest() {
  local args=() p; for p in "$@"; do args+=(-iname "$p" -o); done; unset 'args[${#args[@]}-1]'
  find ~ -maxdepth 4 -type f \( "${args[@]}" \) ! -iname 'Manager_*' -printf '%T@ %p\n' 2>/dev/null | sort -rn | head -1 | cut -d' ' -f2-
}
for m in "${MGRS[@]}"; do
  set -- $m; id=$1; [ "$id" = - ] && id=""; name=${2//_/ }; shift 2
  f=$(newest "$@")
  if [ -z "$f" ]; then echo "$name: no APK found"; continue; fi
  # real version from inside the APK (aapt2 from the Android SDK), else from the file name, else its date
  A=$(find ~/Android/Sdk/build-tools -maxdepth 2 -name aapt2 2>/dev/null | sort -V | tail -1 || true)
  v=""
  if [ -n "$A" ]; then v=$("$A" dump badging "$f" 2>/dev/null | grep -oE "versionName='[^']+'" | head -1 | cut -d"'" -f2 | tr ' /' '__' || true); fi
  # git-hash version names (APatch: e5b8618) -> use versionCode instead (11289)
  if [ -n "$A" ] && [[ "$v" =~ ^[0-9a-f]{7,}$ ]]; then v=$("$A" dump badging "$f" 2>/dev/null | grep -oE "versionCode='[0-9]+'" | head -1 | cut -d"'" -f2); fi
  [ -n "$v" ] || v=$(basename "$f" | grep -oE '[vV]?[0-9]+\.[0-9]+(\.[0-9]+)?(_[0-9]+)?' | head -1 | tr -d vV || true)
  v=${v:-$(date -r "$f" +%Y%m%d)}
  echo "$name $v  <-  $f"
  if [ "$RUN" = release ]; then bash tools/release_recovery.sh "$id" "$name" "$v" "$f"; fi
done
if [ "$RUN" != release ]; then echo; echo "Looks right? Publish with: bash tools/managers.sh release"; fi
