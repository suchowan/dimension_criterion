#!/bin/sh
# Build the GitHub-facing English edition:  ../manuscript_en.md
#   merges meta.yaml + manuscript.md + references.md and rewrites the parts
#   that pandoc-flavoured Markdown and GitHub disagree about; the same source
#   gives manuscript.pdf (build.sh).
#   usage (from src/):  ./build_en_md.sh
set -e
OUT=../manuscript_en.md

# --- 0. metadata: read from meta.yaml so they live in exactly one place ----
TITLE=$(sed -n 's/^title: *"\(.*\)"/\1/p'    meta.yaml)
SUB=$(  sed -n 's/^subtitle: *"\(.*\)"/\1/p' meta.yaml)
NAME=$( sed -n 's/^author: *"\([^^]*\)\^\[.*/\1/p' meta.yaml)
DATE=$( sed -n 's/^date: *"\(.*\)"/\1/p'     meta.yaml)

# --- 1. title block (GitHub renders YAML front matter as a table) --------
cat > "$OUT" <<HEAD
# $TITLE

## $SUB

$NAME — Independent researcher, Japan
$DATE

> This is the Markdown edition of [manuscript.pdf](manuscript.pdf), built from
> the same source. In case of any discrepancy, manuscript.pdf is authoritative.
> A Japanese edition is [manuscript_ja.md](manuscript_ja.md).

---

HEAD

# --- 1b. table of contents ----------------------------------------------
#     toc_en.md holds GitHub's heading slugs and is kept as a committed file;
#     the check below fails loudly if the headings drift from it.
HEADINGS=$(grep -cE '^(##|###) ' manuscript.md)
HEADINGS=$((HEADINGS - 1 + 1))          # less the subtitle, plus References
TOCLINKS=$(grep -cE '^ *- \[' toc_en.md)
if [ "$HEADINGS" -ne "$TOCLINKS" ]; then
  echo "build_en_md.sh: toc_en.md is out of date" >&2
  echo "  headings in sources: $HEADINGS / entries in toc_en.md: $TOCLINKS" >&2
  exit 1
fi
cat toc_en.md >> "$OUT"
printf '\n---\n\n' >> "$OUT"

# --- 2. body --------------------------------------------------------------
#     (a) drop the title/subtitle headings supplied above
#     (b) ![cap](../fig/X.png) → <img width> + a caption paragraph, and
#         ../fig/ → fig/ because the output sits one level up from src/
sed -e '1{/^# /d;}' -e '2{/^## /d;}' manuscript.md \
  | sed -E 's#^!\[\*\*(Figure [0-9]+\.)\*\* (.*)\]\((\.\./)?fig/([^)]*)\)#<img src="fig/\4" width="480">\n\n***\1** \2*#' \
  >> "$OUT"

# --- 3. references (without the "Figures" note that follows them) ---------
printf '\n---\n\n' >> "$OUT"
awk '/^## References$/{on=1} /^## Figures/{on=0} on{a[n++]=$0}
     END{while(n>0 && a[n-1] ~ /^(---)?$/) n--; for(i=0;i<n;i++) print a[i]}' \
  references.md >> "$OUT"

echo "built: $OUT"
