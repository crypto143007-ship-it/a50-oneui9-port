#!/bin/bash
# Galaxy AI pieces removed in the debloat (no model spoofing - only what the ROM can run itself):
#   OfflineLanguageModel_stub  Samsung on-device language model (Live Translate, Interpreter, writing tools)
#   AndroidSystemIntelligence  Google smart features: Live Caption, smart text selection, Now Playing
#   AssistantShell             Gemini / Assistant overlay
#   MoaiApc                    small Samsung AI helper
# Skipped: SketchBook (70 MB, server-gated cloud feature), AICore (needs newer AI hardware).
# Run on the laptop: bash config/v2.3/galaxyai.sh   (then rebuild; watch the zip stays < 4 GB)
set -e
H=$(cd "$(dirname "$0")" && pwd)
D=~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17; T=~/s26fe/sys17/system/system
# PhotoEditor_AIFull left out: it crashes on open in the A50 Mali GPU driver (effect init) - see todo: older editor
SRC=$D/system/system S=$T bash "$H/restore_apps.sh" priv-app/OfflineLanguageModel_stub app/MoaiApc
# product apps live in the main system folder on this ROM
SRC=$D/product S=$T bash "$H/restore_apps.sh" priv-app/AndroidSystemIntelligence app/AssistantShell
# Photo editor needs Samsung's OpenCV build (removed in the debloat) - without it libsum_opencv.plugin
# asserts "handle != nullptr" and the editor crashes.
for d in lib64 lib; do
  [ -e "$D/system/system/$d/libopencv_java4.12.media.samsung.so" ] || continue
  cp -a "$D/system/system/$d/libopencv_java4.12.media.samsung.so" "$T/$d/"
  python3 ~/addcfg.py "$d/libopencv_java4.12.media.samsung.so" >/dev/null 2>&1 || true
done
