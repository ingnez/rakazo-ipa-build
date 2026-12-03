# Sourced by sim-v37-ui-e2e.sh (and by test-collect-shots.sh): gathers the sections' screenshots
# into $OUT/screens and checks the ones the run needs. Always runs under `set -euo pipefail`, so
# nothing here may exit non-zero on a path that is merely absent: run 47077515649 passed both avatar
# sections in Maestro and then died here, on a find over the v37 "shots" folder that the avatar run
# never makes, before it wrote RESULTS.txt.
# In:  OUT, optional E2E_NEED (space-separated names or path fragments), optional RC.
# Out: MISSING (0/1), FIND_SHOTS, $OUT/screens/*, $OUT/screens-list.txt.
collect_shots() {
  mkdir -p "$OUT/screens"
  FIND_SHOTS=()
  local d
  for d in "$OUT/shots" "$OUT/shots-compose" "$OUT"/shots-*-*; do
    if [ -d "$d" ]; then FIND_SHOTS+=("$d"); fi
  done
  MISSING=0
  if [ "${#FIND_SHOTS[@]}" -eq 0 ]; then
    echo "::error::no screenshot folder was written"
    MISSING=1
    return 0
  fi
  local f base rel
  while IFS= read -r -d '' f; do
    base="$(basename "$f")"
    if [[ "$f" == "$OUT"/shots-*-*/* ]]; then
      # shots-avatar-dark/avatar/A1-idle.png -> avatar-dark-A1-idle.png (light and dark apart).
      rel="${f#"$OUT"/shots-}"
      cp "$f" "$OUT/screens/${rel%%/*}-$base" || true
    elif [[ "$base" =~ ^[0-9]{2} ]]; then
      cp "$f" "$OUT/screens/$base" || true
    else
      cp "$f" "$OUT/screens/$(basename "$(dirname "$f")")-$base" 2>/dev/null || cp "$f" "$OUT/screens/" || true
    fi
  done < <(find "${FIND_SHOTS[@]}" -name '*.png' -print0 2>/dev/null || true)
  ls -la "$OUT/screens" > "$OUT/screens-list.txt" 2>&1 || true
  cat "$OUT/screens-list.txt"

  local need=(P2-after-kill-1 P3-after-kill-2 01-thread 07-integrations 04-message-actions 04b-image-stack 04c-image-viewer-paged 05-new-bot-en 11-new-bot-zh 12-new-bot-picked-zh 14-after-create-zh 15-usage-zh)
  if [ -n "${E2E_NEED:-}" ]; then read -r -a need <<< "$E2E_NEED"; fi
  local n hit
  for n in "${need[@]}"; do
    # -path, so an entry may name the run too (shots-avatar-dark/*A1-idle); plain names match as before.
    hit="$(find "${FIND_SHOTS[@]}" -path "*${n}*" -name '*.png' 2>/dev/null | head -1 || true)"
    if [ -z "$hit" ]; then
      echo "::error::missing screenshot $n"
      MISSING=1
    else
      echo "found screenshot $n: $hit"
    fi
  done
  return 0
}
