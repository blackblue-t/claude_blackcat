#!/bin/bash
# Remembers which version of the code the tests last passed on, so the same
# code is never tested twice (also across sessions, commits and merges).
#
#   test-state.sh files          files this piece of work changed
#   test-state.sh check changed  "fresh" if the related tests passed on this code
#   test-state.sh check full     same, for the whole suite
#   test-state.sh mark changed|full   call only after the tests were green
#
# Exit: check returns 0 fresh, 2 stale. Nothing is written to the project: the
# record is a local git ref, which a normal push does not send.
# Edits to .claude/ and to *.md do not make a result stale.

cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 1
cd "$(git rev-parse --show-toplevel 2>/dev/null)" 2>/dev/null || { echo "[tests] not a git repository: run the full suite"; exit 1; }
FULL="refs/blackcat/tests-full"          # shared by all worktrees
CHANGED="refs/worktree/tests-changed"    # one per worktree
SPEC=(-- . ':(exclude,top).claude' ':(exclude,glob)**/*.md')

now_tree() { # tree of the files as they are now, committed or not
    local idx t
    idx="$(mktemp)" || return 1
    cp "$(git rev-parse --git-path index)" "$idx" 2>/dev/null || rm -f "$idx"
    GIT_INDEX_FILE="$idx" git add -A . >/dev/null 2>&1 && t="$(GIT_INDEX_FILE="$idx" git write-tree 2>/dev/null)"
    rm -f "$idx" "$idx.lock"
    [ -n "$t" ] && echo "$t"
}
same() { # $1=ref $2=tree
    git rev-parse -q --verify "$1" >/dev/null 2>&1 && git diff --quiet "$1" "$2" "${SPEC[@]}" 2>/dev/null
}
base() { # where this work started: the main branch, or HEAD when already on it
    local m
    for m in "$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null)" main master; do
        [ -n "$m" ] && git rev-parse -q --verify "$m^{commit}" >/dev/null 2>&1 || continue
        [ "${m#origin/}" = "$(git branch --show-current)" ] && break
        git merge-base HEAD "$m" 2>/dev/null && return
        break
    done
    git rev-parse -q --verify HEAD
}

case "$1:$2" in
    files:*)
        b="$(base)"
        { git -c core.quotepath=off diff --name-only ${b:+"$b"}; git -c core.quotepath=off ls-files -o --exclude-standard; } 2>/dev/null | grep -v '^\.claude/' | sort -u ;;
    mark:full|mark:changed)
        t="$(now_tree)" || { echo "[tests] could not record the result"; exit 1; }
        git update-ref "$CHANGED" "$t" && { [ "$2" = changed ] || git update-ref "$FULL" "$t"; } || exit 1
        echo "[tests] recorded: $2 passed on this code" ;;
    check:full|check:changed)
        t="$(now_tree)" || { echo "[tests] stale: cannot read the current code"; exit 2; }
        if same "$FULL" "$t" || { [ "$2" = changed ] && same "$CHANGED" "$t"; }; then
            echo "[tests] fresh: $2 already passed on exactly this code"; exit 0
        fi
        if git rev-parse -q --verify "$FULL" >/dev/null 2>&1; then
            echo "[tests] stale: $(git diff --name-only "$FULL" "$t" "${SPEC[@]}" | wc -l | tr -d ' ') file(s) changed since the last full run"
        else
            echo "[tests] stale: no full run recorded yet"
        fi
        exit 2 ;;
    *) echo "usage: test-state.sh files | check changed|full | mark changed|full"; exit 1 ;;
esac
