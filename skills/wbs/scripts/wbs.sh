#!/bin/bash
# WBS 計算：進度、現況、下一個任務、可並行的任務、格式問題。
# 數字由腳本算，不要讓模型自己加總。
#
#   bash .claude/skills/wbs/scripts/wbs.sh           印現況、候選與問題，不改檔
#   bash .claude/skills/wbs/scripts/wbs.sh --write   另外把總進度與「現況」區寫回 wbs.md
#
# 依每張表自己的表頭找欄位，所以沒有「模組」「負責」欄的舊表也能用。
# 只用 bash 與 awk（mawk、gawk、Git Bash 都能跑）。

ROOT="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}"
ROOT="${ROOT//\\//}"   # Windows 的反斜線路徑
DIR="${WBS_DIR:-$ROOT/.claude/taskmaster-data}"
WBS="$DIR/wbs.md"; ARC="$DIR/wbs-archive.md"
WRITE=0; [ "$1" = "--write" ] && WRITE=1
[ -f "$WBS" ] || { echo "沒有 $WBS，先跑 /task-init"; exit 1; }
[ -f "$ARC" ] || ARC=/dev/null
NEW="$WBS.new.$$"
trap 'rm -f "$NEW"' EXIT
CUR="$(head -1 "$DIR/.current-task" 2>/dev/null | tr -d '\r ')"

LC_ALL=C awk -v write="$WRITE" -v out="$NEW" -v today="$(date +%Y-%m-%d)" -v cur="$CUR" -v dir="$DIR" '
function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
function chars(s) { gsub(/[\200-\277]/, "", s); return length(s) }   # UTF-8 字數
function has(s, t) { return index(s, t) > 0 }
function blank(s) { return s == "" || s == "-" || s == "—" }
function state(s) {
    if (has(s, "完成") || has(s, "✅")) return "done"
    if (has(s, "進行中") || has(s, "🔄")) return "doing"
    if (has(s, "阻塞") || has(s, "🚫")) return "blocked"
    if (has(s, "跳過") || has(s, "⏭")) return "skip"
    if (has(s, "待處理") || has(s, "⏳")) return "todo"
    return "?"
}
function bar(d, t, n,   i, f, r) {
    f = t > 0 ? int(d / t * n + 0.5) : 0
    for (i = 1; i <= n; i++) r = r (i <= f ? "█" : "░")
    return r
}
function cells(line, c,   n, i) {          # 切表格列；\| 不算分隔
    gsub(/\\\|/, "\001", line)
    n = split(line, c, "|")
    for (i = 1; i <= n; i++) { c[i] = trim(c[i]); gsub(/\001/, "|", c[i]) }
    return n
}
function issue(s) { issues[++ni] = s }
function prio(s) { return has(s, "高") ? 3 : has(s, "低") ? 1 : 2 }
function list(kind,   i, k, n, r) {
    for (i = 1; i <= nt; i++) if (st[i] == kind) {
        n++
        if (n <= 3) {
            k = id[i] " " name[i]
            if (kind == "blocked") k = k (rid[i] != "" ? " - " risk[rid[i]] "（" rid[i] "）" : "")
            r = r (r == "" ? "" : "；") k
        }
    }
    return n == 0 ? "-" : r (n > 3 ? " 等 " n " 項" : "")
}

FILENAME != wbsfile { sub(/\r$/, "")
    if ($0 ~ /^\|/) { cells($0, c); if (c[2] ~ /^[0-9]+\.[0-9]+$/) archived[c[2]] = 1 }
    next
}
{
    if (sub(/\r$/, "")) crlf = 1
    L[++nl] = $0
    if ($0 ~ /^## /) {
        sec = trim(substr($0, 4)); intable = 0
        if (sec == "現況") hasnow = 1
        next
    }
    if ($0 !~ /^\|/) { intable = 0; next }
    n = cells($0, c)
    if (c[2] ~ /^:?-+:?$/) next
    if (sec == "現況") {
        if (c[2] == "里程碑") next
        if (match(c[3], /[0-9]+/) && has(c[3], "已歸檔")) {
            arcn += substr(c[3], RSTART, RLENGTH); arcrow[++na] = $0
        } else target[c[2]] = c[5]
        next
    }
    if (has(sec, "風險")) { if (c[2] ~ /^R[0-9]+$/) risk[c[2]] = c[3]; next }
    if (c[2] == "#") {
        intable = 1; hn = n; for (i in col) delete col[i]
        for (i = 2; i < n; i++) { col[c[i]] = i; hname[i] = c[i] }
        next
    }
    if (!intable || c[2] !~ /^[0-9]+\.[0-9]+$/) next
    if (!(sec in ms)) { ms[sec] = ++nm; mname[nm] = sec }
    nt++; id[nt] = c[2]; m[nt] = ms[sec]; name[nt] = c[col["任務"]]
    st[nt] = state(c[col["狀態"]]); pr[nt] = prio(c[col["優先"]])
    dep[nt] = ("依賴" in col) ? c[col["依賴"]] : ""
    mod[nt] = ("模組" in col) ? c[col["模組"]] : ""
    link = ("連結" in col) ? c[col["連結"]] : ""
    if (match(link, /R[0-9]+/)) rid[nt] = substr(link, RSTART, RLENGTH)
    if (n != hn) issue(id[nt] " 有 " n - 2 " 格，表頭是 " hn - 2 " 欄，後面的欄位會錯位")
    if (st[nt] == "?") issue(id[nt] " 狀態看不懂：" c[col["狀態"]])
    if ((id[nt] in at) || (id[nt] in archived)) issue(id[nt] " 編號重複（編號永不重用，含已歸檔的）")
    at[id[nt]] = nt
    for (i = 2; i < n; i++)
        if (hname[i] != "任務" && hname[i] != "連結" && chars(c[i]) > 40)
            issue(id[nt] " 的「" hname[i] "」有 " chars(c[i]) " 字，搬到計畫檔或風險表（wbs skill 第 5 節）")
    if (chars(name[nt]) > 60 || has(name[nt], "→")) issue(id[nt] " 的任務名稱太長或在串步驟，做法寫在計畫檔")
    while (match(link, /\([^)]*\.md/)) {
        p = substr(link, RSTART + 1, RLENGTH - 1); link = substr(link, RSTART + RLENGTH)
        if (p !~ /^(http|\/)/) { if ((getline junk < (dir "/" p)) < 0) issue(id[nt] " 的連結找不到檔案：" p); close(dir "/" p) }
    }
}
END {
    # 先設成 0：gawk 把沒用過的陣列元素傳進函式後會變成亂數
    for (k = 1; k <= nm; k++) { dn[k] = 0; tot[k] = 0; doing[k] = 0; blk[k] = 0 }
    for (i = 1; i <= nt; i++) unlock[i] = 0
    arcn += 0; D = 0; T = 0
    for (i = 1; i <= nt; i++) {
        k = m[i]; if (st[i] == "skip") { sk[k]++; continue }
        tot[k]++; T++
        if (st[i] == "done") { dn[k]++; D++ }
        if (st[i] == "doing") doing[k]++
        if (st[i] == "blocked") { blk[k]++; if (rid[i] == "") issue(id[i] " 是阻塞但沒有風險 ID")
                                  else if (!(rid[i] in risk)) issue(id[i] " 的 " rid[i] " 不在風險表") }
    }
    # 依賴：全部完成（或已歸檔）才算可以開始；已跳過的依賴要人判斷
    for (i = 1; i <= nt; i++) {
        ready[i] = (st[i] == "todo")
        if (blank(dep[i])) continue
        x = dep[i]; gsub(/、|，/, ",", x); q = split(x, dd, ",")
        for (j = 1; j <= q; j++) {
            d = trim(dd[j]); if (d == "") continue
            if (d in at) {
                if (st[at[d]] != "done") ready[i] = 0
                if (st[at[d]] == "skip" && st[i] == "todo") issue(id[i] " 依賴的 " d " 已跳過，請決定還要不要做")
                if (st[i] != "done" && st[i] != "skip") { unlock[at[d]]++; edge[i, at[d]] = 1 }
            } else if (!(d in archived) && st[i] != "done" && st[i] != "skip") { ready[i] = 0; issue(id[i] " 依賴的 " d " 不存在") }
        }
    }
    # 循環依賴：把沒有未完成依賴的一輪輪拿掉，剩下的就是互相等的
    for (i = 1; i <= nt; i++) left[i] = (st[i] != "done" && st[i] != "skip")
    do {
        moved = 0
        for (i = 1; i <= nt; i++) if (left[i]) {
            w = 0; for (j = 1; j <= nt; j++) if (left[j] && ((i, j) in edge)) w = 1
            if (!w) { left[i] = 0; moved = 1 }
        }
    } while (moved)
    r = ""; for (i = 1; i <= nt; i++) if (left[i]) r = r " " id[i]
    if (r != "") issue("依賴互相等待，永遠輪不到：" r)

    # 候選排序：優先、解鎖最多、編號小
    for (i = 1; i <= nt; i++) if (ready[i]) {
        split(id[i], a, "."); score[i] = pr[i] * 1e9 + unlock[i] * 1e7 - a[1] * 1000 - a[2]; o[++no] = i
    }
    for (i = 2; i <= no; i++) { x = o[i]; for (j = i - 1; j > 0 && score[o[j]] < score[x]; j--) o[j + 1] = o[j]; o[j + 1] = x }

    D += arcn; T += arcn
    pct = T > 0 ? int(D / T * 100 + 0.5) : 0; if (D < T && pct == 100) pct = 99
    prog = bar(D, T, 10) " " pct "%（" D + 0 " / " T + 0 "）"
    now = "| 里程碑 | 進度 | 狀態 | 目標日 |\n|---|---|---|---|\n"
    for (k = 1; k <= nm; k++) {
        if (tot[k] == dn[k]) s = "完成"; else if (doing[k] || dn[k]) s = "進行中"
        else if (blk[k]) s = "阻塞"; else s = "待處理"
        if (s == "完成") done_ms = done_ms (done_ms == "" ? "" : "、") mname[k]
        g = target[mname[k]]; if (g == "") g = "-"
        now = now "| " mname[k] " | " bar(dn[k], tot[k], 5) " " dn[k] + 0 "/" tot[k] + 0 " | " s " | " g " |\n"
    }
    for (k = 1; k <= na; k++) now = now arcrow[k] "\n"
    now = now "\n- 進行中：" list("doing") "\n- 阻塞：" list("blocked") "\n- 下一個：" (no ? id[o[1]] " " name[o[1]] : "-") "\n"

    print "總進度：" prog "\n\n" now
    if (no) {
        print "可以開始的任務（依建議順序）："
        for (i = 1; i <= no && i <= 5; i++) print "  " id[o[i]] " " name[o[i]] "（" (pr[o[i]] == 3 ? "高" : pr[o[i]] == 1 ? "低" : "中") (unlock[o[i]] ? "，做完可解鎖 " unlock[o[i]] " 個" : "") "）"
        if (no > 5) print "  另有 " no - 5 " 個"
        par = ""; np = 0
        for (i = 1; i <= no && np < 4; i++) {
            x = mod[o[i]]; if (blank(x)) continue
            gsub(/、|，/, ",", x); q = split(x, dd, ","); clash = 0
            for (j = 1; j <= q; j++) if (trim(dd[j]) in used) clash = 1
            if (clash) continue
            for (j = 1; j <= q; j++) used[trim(dd[j])] = 1
            np++; par = par (par == "" ? "" : "、") id[o[i]]
        }
        if (np > 1) print "\n可能可以並行：" par "（模組不同；派工前仍要確認檔案不重疊）"
    } else if (T > D) print "沒有可以開始的任務：剩下的都在進行中、阻塞或等依賴"
    if (cur != "" && cur != "parallel" && (!(cur in at) || st[at[cur]] != "doing")) issue(".current-task 是 " cur "，但它在 WBS 不是進行中")
    if (done_ms != "") print "\n可以歸檔：" done_ms
    else if (nt > 40) print "\n任務超過 40 列，做完的里程碑可以歸檔"
    if (!hasnow) issue("沒有「## 現況」區，是舊格式（wbs skill 第 7 節）")
    if (ni) { print "\n要處理的問題："; for (i = 1; i <= ni; i++) print "  - " issues[i] }

    if (write && hasnow) {
        eol = crlf ? "\r\n" : "\n"; gsub(/\n/, eol, now); skipping = 0
        for (i = 1; i <= nl; i++) {
            x = L[i]
            if (skipping) { if (x !~ /^## /) continue; skipping = 0; printf "%s", eol > out }
            if (!seen && has(x, "總進度：")) {
                seen = 1
                p = index(x, "總進度："); rest = substr(x, p); e = index(rest, " ・")
                x = substr(x, 1, p - 1) "總進度：" prog (e ? substr(rest, e) : "")
                sub(/最後更新：[0-9-]*/, "最後更新：" today, x)
            }
            printf "%s%s", x, eol > out
            if (x == "## 現況") { printf "%s%s%s", "<!-- 本區由 wbs.sh 重算，勿手改（目標日除外） -->", eol, now > out; skipping = 1 }
        }
        close(out)
    }
}' wbsfile="$WBS" "$ARC" "$WBS"
rc=$?
if [ "$WRITE" = 1 ] && [ $rc = 0 ] && [ -s "$NEW" ]; then
    if cmp -s "$NEW" "$WBS"; then echo; echo "[ok] 現況區已是最新"
    else cat "$NEW" > "$WBS"; echo; echo "[ok] 已更新 ${WBS#"$ROOT"/} 的總進度與現況區"; fi
fi
exit $rc
