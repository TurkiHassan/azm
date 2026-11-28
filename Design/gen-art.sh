#!/bin/zsh
# Generate every image in art-prompts.tsv that is missing from art-src/ (6 in parallel).
cd "$(dirname "$0")"
gen() { local n=$1 a=$2 p=$3; [[ -f art-src/$n.png ]] && return; ASPECT=$a ~/.claude/scripts/codex_image.sh art-src/$n.png "$p" > art-src/$n.log 2>&1 && echo "ok $n" || echo "FAIL $n"; }
typeset -i running=0
while IFS=$'\t' read -r n a p; do
  gen "$n" "$a" "$p" &
  (( running++ )); if (( running >= 6 )); then wait -n 2>/dev/null || wait; (( running-- )); fi
done < art-prompts.tsv
wait
echo DONE
