#!/bin/bash
# v2.5: hide on-device generative-AI text features the A50 can't run.
# The A50 (Exynos 9610) has no NPU and the offline language model is a stub (OfflineLanguageModel_stub),
# so Note Assist / writing assist / summarize can't work. Turning off the offline-LLM flag removes those
# dead buttons while keeping the Galaxy AI settings menu (gated by AI_VERSION / AI_AGENT, left TRUE).
# Image GenAI erasers are left ON for separate testing (they may use other paths).
# Run on the laptop:  bash config/v2.5/hide_dead_ai.sh
set -e
S=${S:-~/s26fe/sys17/system/system}; F=$S/etc/floating_feature.xml
[ -f "$F" ] || { echo "missing $F"; exit 1; }
sed -i 's#\(<SEC_FLOATING_FEATURE_GENAI_SUPPORT_OFFLINE_LANGUAGEMODEL>\)TRUE\(</SEC_FLOATING_FEATURE_GENAI_SUPPORT_OFFLINE_LANGUAGEMODEL>\)#\1FALSE\2#' "$F"
echo "offline LLM flag now:"; grep -o 'GENAI_SUPPORT_OFFLINE_LANGUAGEMODEL>[A-Z]*<' "$F"
