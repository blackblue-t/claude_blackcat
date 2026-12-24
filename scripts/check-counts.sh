#!/bin/bash
# Consistency check for this repo: README counts, preset names in the
# installer, items README never mentions, ui-library catalog, and ASCII-only
# installer scripts. Run after adding/removing a skill, command, agent,
# output style or ui-library style. Exit 1 when anything is out of sync.
#
# Usage: bash scripts/check-counts.sh

cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
FAIL=0
bad() { echo "  [x] $*"; FAIL=1; }
ok()  { echo "  [ok] $*"; }

count_dirs()  { ls -d "$1"/*/ 2>/dev/null | wc -l | tr -d ' '; }
count_md()    { ls "$1"/*.md 2>/dev/null | grep -vc '/README\.md$'; }
readme_num()  { grep -m1 "$1" README.md | grep -o '[0-9]\+' | head -1; }
readme_num2() { grep -m1 "$1" README.md | grep -o '[0-9]\+' | sed -n 2p; }

echo "[counts] README headings vs files"
check() { # $1=label $2=actual $3=readme value
    if [ -z "$3" ]; then bad "$1: heading not found in README"
    elif [ "$2" != "$3" ]; then bad "$1: README says $3, repo has $2"
    else ok "$1: $2"; fi
}
check skills        "$(count_dirs skills)"   "$(readme_num '^## Skills')"
check commands      "$(count_md commands)"   "$(readme_num '^## Commands')"
check agents        "$(count_md agents)"     "$(readme_num '^## Agents')"
check output-styles "$(count_md output-styles)" "$(readme_num2 '^## Agents')"

echo "[mentions] every item named somewhere in README"
for d in skills/*/; do n="$(basename "$d")"; grep -qF "$n" README.md || bad "skill $n not in README"; done
for kind in commands agents output-styles; do
    for f in "$kind"/*.md; do
        n="$(basename "$f" .md)"; [ "$n" = README ] && continue
        grep -qF "$n" README.md || bad "${kind%s} $n not in README"
    done
done

echo "[presets] names in install-project.sh exist"
for var in LEAN_SKILLS STRICT_SKILLS WRITING_SKILLS UI_SKILLS PM_SKILLS; do
    for n in $(grep -m1 "^$var=" install-project.sh | sed 's/^[^"]*"//; s/".*//'); do
        [ -d "skills/$n" ] || bad "$var: skills/$n missing"
    done
done
for var in LEAN_COMMANDS STRICT_COMMANDS UI_COMMANDS PM_COMMANDS; do
    for n in $(grep -m1 "^$var=" install-project.sh | sed 's/^[^"]*"//; s/".*//'); do
        [ -f "commands/$n.md" ] || bad "$var: commands/$n.md missing"
    done
done
for n in $(grep -m1 '^UI_AGENTS=' install-project.sh | sed 's/^[^"]*"//; s/".*//'); do
    [ -f "agents/$n.md" ] || bad "UI_AGENTS: agents/$n.md missing"
done
for n in $(grep -m1 '^PRESET_STYLES=' install-project.sh | sed 's/^[^"]*"//; s/".*//'); do
    [ -f "output-styles/$n.md" ] || bad "PRESET_STYLES: output-styles/$n.md missing"
done

for n in $(grep -m1 '^PRESET_AGENTS=' install-project.sh | sed 's/^[^"]*"//; s/".*//'); do
    [ -f "agents/$n.md" ] || bad "PRESET_AGENTS: agents/$n.md missing"
done
for n in $(grep -m1 '^TEAM_AGENTS=' install-project.sh | sed 's/^[^"]*"//; s/".*//'); do
    [ -f "agents/$n.md" ] || bad "TEAM_AGENTS: agents/$n.md missing"
done
while IFS='|' read -r old _ now; do
    [ -f "agents/$old.md" ] && bad "retired-agents.txt: agents/$old.md still exists"
    [ -f "agents/$now.md" ] || bad "retired-agents.txt: replacement agents/$now.md missing"
done < templates/retired-agents.txt

echo "[dispatch] agents named in commands exist"
# matches: **name** agent / `name` agent
for n in $(grep -ohE '(\*\*|`)[a-z0-9-]+(\*\*|`) agent' commands/*.md | sed -E 's/[*`]//g; s/ agent$//' | sort -u); do
    [ -f "agents/$n.md" ] || bad "a command dispatches agent $n, but agents/$n.md does not exist"
done

echo "[refs] every /command mentioned is one the project will have"
# commands/, agents/, the preset skills and WORKFLOW.md may name: a command in
# LEAN_COMMANDS, a Claude Code built-in, or an optional command when the same
# line says how to get it (blackcat --ui / strict / installed-if).
CORE=" $(grep -m1 '^LEAN_COMMANDS=' install-project.sh | sed 's/^[^"]*"//; s/".*//') "
UI=" $(grep -m1 '^UI_COMMANDS=' install-project.sh | sed 's/^[^"]*"//; s/".*//') "
BUILTIN=" clear compact memory model code-review output-style resume agents usage goal loop "
SKILLREF=" $(ls skills | tr '\n' ' ') "
REFS="$(grep -noE '(^|[^A-Za-z0-9_./~:*>}"<-])/[a-z][a-z0-9]*(-[a-z0-9]+)*($|[^A-Za-z0-9_/.*-])' \
    commands/*.md WORKFLOW.md $(for a in $(grep -hE '^(PRESET|TEAM|UI)_AGENTS=' install-project.sh | sed 's/^[^"]*"//; s/".*//'); do echo "agents/$a.md"; done) \
    skills/{worklog,session-etiquette,wbs,package-manager,doc-writing,ponytail,ponytail-review,writing-extensions,ui-style-compliance}/*.md 2>/dev/null \
    | sed -E 's/^([^:]+):([0-9]+):.*\/([a-z0-9-]+).*$/\1 \2 \3/' | sort -u)"
while read -r f no n; do
    [ -n "$n" ] || continue
    case "$CORE$BUILTIN$SKILLREF" in *" $n "*) continue ;; esac
    case "$f" in commands/ui-*|*ui-builder*|*ui-style-compliance*) case "$UI" in *" $n "*) continue ;; esac ;; esac
    line="$(sed -n "${no}p" "$f")"
    if [ -f "commands/$n.md" ]; then
        case "$f" in commands/$n.md) continue ;; esac
        case "$line" in *"blackcat --"*|*strict*) continue ;; esac
        bad "$f:$no names /$n, which not every project has (say how to get it on that line)"
    else
        case " pricing x bin blackcat video mcp " in *" $n "*) continue ;; esac
        bad "$f:$no names /$n, which does not exist"
    fi
done <<LIST
$REFS
LIST

echo "[ui-library] catalog vs style folders"
if [ -d ui-library ]; then
    styles=0
    for d in ui-library/*/; do
        n="$(basename "$d")"; case "$n" in _*) continue ;; esac
        styles=$((styles+1))
        [ -f "$d/DESIGN.md" ]   || bad "ui-library/$n: no DESIGN.md"
        [ -f "$d/SOURCE.json" ] || bad "ui-library/$n: no SOURCE.json"
        grep -qF "**$n**" ui-library/CATALOG.md || bad "ui-library/$n not in CATALOG.md"
    done
    cat_n="$(grep -m1 -o '[0-9]\+' ui-library/CATALOG.md)"
    check ui-library "$styles" "$cat_n"
fi

echo "[ignored] files README or skills point to must be tracked"
for f in scripts/check-counts.sh skills/wbs/scripts/wbs.sh skills/unslop/scripts/snapshot.mjs ui-library/_unslop-refs/meadow-3d.webp skills/doc-writing/scripts/md2docx.py ui-library/_tools/extract-style.js ui-library/_tools/probe-cli.js; do
    git check-ignore -q "$f" 2>/dev/null && bad "$f is gitignored -- it would be lost on a fresh clone"
done

echo "[ascii] installer scripts (cmd mis-parses UTF-8)"
for f in install.sh install-project.sh install.bat dispatch.sh project-hooks/*.sh scripts/*.sh; do
    [ -f "$f" ] || continue
    if LC_ALL=C grep -q '[^ -~[:space:]]' "$f"; then
        bad "$f has non-ASCII bytes (line $(LC_ALL=C grep -n -m1 '[^ -~[:space:]]' "$f" | cut -d: -f1))"
    fi
done

echo ""
if [ "$FAIL" = 0 ]; then echo "[pass] everything in sync"; else echo "[fail] fix the [x] lines above"; exit 1; fi
