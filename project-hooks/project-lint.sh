#!/bin/bash
# Project lint: this project's own "do not write this" rules.
#
#   (as a PostToolUse hook)  --hook      check the file Claude just edited
#   bash .claude/hooks/project-lint.sh             changed lines vs HEAD
#   bash .claude/hooks/project-lint.sh --all       every tracked file
#   bash .claude/hooks/project-lint.sh --rule ID   one rule, every tracked file
#
# Rules: .claude/lint/rules.conf (format documented at the top of that file).
# The hook and the default mode judge only lines that are new or changed, so
# old violations never block unrelated work; --all lists them.
# Exit: 0 clean, 2 violations, 1 broken rule file. PROJECT_LINT=off skips.

[ "${PROJECT_LINT:-on}" = "off" ] && exit 0
ROOT="${CLAUDE_PROJECT_DIR:-$PWD}"
RULES="$ROOT/.claude/lint/rules.conf"
MODE="changed"; ONLY=""
while [ $# -gt 0 ]; do
    case "$1" in
        --hook) MODE="hook" ;;
        --all) MODE="all" ;;
        --rule) MODE="all"; ONLY="$2"; shift ;;
        *) echo "usage: project-lint.sh [--all | --rule ID | --hook]"; exit 1 ;;
    esac
    shift
done
if ! grep -q '^\[' "$RULES" 2>/dev/null; then
    [ "$MODE" = hook ] || echo "[lint] no rules yet (.claude/lint/rules.conf) -- add one with /lint-rule"
    exit 0
fi
cd "$ROOT" || exit 1

# ---- files to look at ----
if [ "$MODE" = hook ]; then
    INPUT="$(cat)"
    T="$(printf '%s' "$INPUT" | sed -n 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -1 | sed 's#\\\\#/#g; s#\\#/#g; s#//*#/#g')"
    [ -n "$T" ] || exit 0
    R="${ROOT//\\//}"; FILES="${T#"$R"/}"
    [ -f "$FILES" ] || exit 0
elif [ "$MODE" = all ]; then
    FILES="$(git -c core.quotepath=off ls-files -co --exclude-standard 2>/dev/null)"
else
    FILES="$( { git -c core.quotepath=off diff --name-only --relative HEAD 2>/dev/null || git -c core.quotepath=off ls-files; git -c core.quotepath=off ls-files -o --exclude-standard; } | sort -u)"
fi

matches() { # $1=path $2=globs separated by ", "; * also crosses /
    local g IFS=','
    for g in $2; do
        g="${g#"${g%%[![:space:]]*}"}"; g="${g%"${g##*[![:space:]]}"}"
        [ -n "$g" ] || continue
        g="${g//\*\*\//*}"
        case "$1" in $g) return 0 ;; esac
    done
    return 1
}
new_lines() { # line numbers added or changed vs HEAD; "all" for a new file
    git cat-file -e "HEAD:./$1" 2>/dev/null || { echo all; return; }
    git diff -U0 HEAD -- "$1" | awk '/^@@/ { s=$3; sub(/^\+/,"",s); n=split(s,a,","); c=(n>1)?a[2]:1; for(i=0;i<c;i++) print a[1]+i }'
}

OUT=""; COUNT=0; BROKEN=""
add() { OUT="$OUT$1
"; COUNT=$((COUNT+1)); }

LAST_F=""; NEW=""
check_rule() {
    [ -n "$id" ] || return 0
    [ -z "$ONLY" ] || [ "$ONLY" = "$id" ] || return 0
    if [ -z "$files" ] || { [ -z "$ban" ] && [ -z "$once" ]; }; then
        BROKEN="$BROKEN [$id] needs files: and one of ban: / once:."; return 0
    fi
    echo | grep -E -- "${ban:-$once}" >/dev/null 2>&1; [ $? -le 1 ] || { BROKEN="$BROKEN [$id] pattern is not a valid regex."; return 0; }
    local f hits line no text list=() tip="    why: $why
    fix: $fix"
    while IFS= read -r f; do
        [ -n "$f" ] && [ -f "$f" ] || continue
        case "$f" in .claude/*) continue ;; esac
        matches "$f" "$files" || continue
        [ -n "$allow" ] && matches "$f" "$allow" && continue
        list+=("$f")
    done <<LIST
$( [ -n "$once" ] && [ "$MODE" != all ] && [ "$MODE" != hook ] && git -c core.quotepath=off ls-files -co --exclude-standard || printf '%s\n' "$FILES" )
LIST
    [ "${#list[@]}" -gt 0 ] || return 0
    if [ -n "$once" ]; then
        # Each distinct matched text may be defined in one place only. Needs
        # the whole project, so the per-edit hook skips it.
        [ "$MODE" = hook ] && return 0
        local dup
        dup="$(grep -ohE -- "$once" "${list[@]}" 2>/dev/null | sed 's/[[:space:]]\{1,\}/ /g; s/^ //; s/ $//' | sort | uniq -d)"
        while IFS= read -r text; do
            [ -n "$text" ] || continue
            add "[$id] defined more than once: $text
$(grep -nHoE -- "$once" "${list[@]}" | sed 's/[[:space:]]\{1,\}/ /g' | awk -v t=":$text" 'substr($0, length($0)-length(t)+1) == t { print "    " $0 }')
$tip"
        done <<DUP
$dup
DUP
        return 0
    fi
    hits="$(grep -nHE -- "$ban" "${list[@]}" 2>/dev/null)"
    [ -n "$hits" ] || return 0
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        f="${line%%:*}"; line="${line#*:}"; no="${line%%:*}"; text="${line#*:}"
        case "$text" in *"lint-ok: $id "?*) continue ;; esac
        if [ "$MODE" != all ]; then
            [ "$f" = "$LAST_F" ] || { NEW=" $(new_lines "$f" | tr '\n' ' ')"; LAST_F="$f"; }
            case "$NEW" in *" all "*|*" $no "*) ;; *) continue ;; esac
        fi
        text="${text#"${text%%[![:space:]]*}"}"
        add "[$id] $f:$no  ${text:0:120}
$tip"
    done <<HITS
$hits
HITS
}

id=""; files=""; allow=""; ban=""; once=""; why=""; fix=""
while IFS= read -r l || [ -n "$l" ]; do
    l="${l%$'\r'}"
    case "$l" in
        '#'*|'') continue ;;
        '['*']') check_rule; id="${l#[}"; id="${id%]}"; files=""; allow=""; ban=""; once=""; why=""; fix="" ;;
        files:*|allow:*|ban:*|once:*|why:*|fix:*)
            v="${l#*:}"; v="${v#"${v%%[![:space:]]*}"}"; printf -v "${l%%:*}" '%s' "$v" ;;
        *) BROKEN="$BROKEN [$id] unknown line: ${l:0:60}." ;;
    esac
done < "$RULES"
check_rule

if [ -n "$BROKEN" ]; then
    echo "[lint] rules.conf has problems:$BROKEN" >&2
    [ "$MODE" = hook ] || exit 1
fi
if [ "$COUNT" = 0 ]; then
    [ "$MODE" = hook ] || echo "[lint] pass ($MODE)"
    exit 0
fi
{
    printf '%s' "$OUT"
    echo "[lint] $COUNT violation(s) of this project's rules. Fix the code as each"
    echo "\"fix:\" says. Do not edit rules.conf or add a lint-ok comment to get past"
    echo "a rule; if a rule looks wrong for this case, ask the user."
} >&2
exit 2
