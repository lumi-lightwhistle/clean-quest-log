#!/bin/bash
# gen.sh <job> <crop> [out]: paint one sheet with Codex into work/<theme>/gen/<out>.png, attaching the concept and
# the crop (art-src/themes/<theme>/ref/crops/<crop>.png). Jobs and their crops: art-src/themes/<theme>/prompts/jobs.txt.
# Then: python split.py <out>, pick a variant in choice.json, python assemble.py, python export.py.
# $CODEX is the Codex app's codex.exe (this machine's path is in CLAUDE.local.md; default: codex on PATH);
# $CQL_THEME picks the theme (default "default").
CODEX="${CODEX:-codex}"
here="$(cd "$(dirname "$0")" && pwd)"
theme="${CQL_THEME:-default}"
art="$here/../art-src/themes/$theme"
work="$here/work/$theme"
j=$1; r=$2; out=${3:-$j}
mkdir -p "$work/gen" "$work/logs"
cd "$work/gen" || exit 1
sed "s/save it as $j.png/save it as $out.png/" "$art/prompts/$j.txt" > "../logs/$out.prompt"
"$CODEX" exec --skip-git-repo-check -s workspace-write -i "$art/ref/concept.png" -i "$art/ref/crops/$r.png" - < "../logs/$out.prompt" > "../logs/$out.log" 2>&1
[ -f "$out.png" ] && echo "done $out" || echo "FAILED $out"
