#!/usr/bin/env bash
# Build ChipSutra-VLSI Ollama tags locally (no API keys).
#   ./scripts/create-all.sh            # every modelfiles/Modelfile.<tag>
#   ./scripts/create-all.sh 3b 7b      # just these tags
set -euo pipefail
. "$(dirname "$0")/common.sh"

if [ "$#" -gt 0 ]; then
  TAGS=("$@")
else
  mapfile -t TAGS < <(cs_tags)
fi
for tag in "${TAGS[@]}"; do cs_check_tag "$tag"; done

echo "[chipsutra-vlsi] building VERSION=${CS_VERSION}: ${TAGS[*]}"
for tag in "${TAGS[@]}"; do
  base="$(cs_base "$tag")"
  echo "[chipsutra-vlsi] pulling base ${base}..."
  ollama pull "$base"
  echo "[chipsutra-vlsi] creating $(cs_model "$tag")..."
  ollama create "$(cs_model "$tag")" -f "$(cs_modelfile "$tag")"
done

echo "[chipsutra-vlsi] done. Try: ollama run $(cs_model "$CHIPSUTRA_VLSI_DEFAULT_TAG")"
