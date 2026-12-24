#!/usr/bin/env python3
"""Markdown -> Word for client documents (needs: pip install python-docx).

  python md2docx.py docs/x/需求確認書.md [-o out.docx] [--config docs/doc-config.json]
  python md2docx.py --check some.docx      report mixed fonts / sizes

All text gets its font and size from styles, never from single runs, so every
heading of one level looks the same. Supported markdown: headings, paragraphs,
**bold**, `code`, links, nested lists, tables, images, code blocks, quotes.
"""
import argparse
import json
import re
import sys
from pathlib import Path

try:
    from docx import Document
    from docx.enum.table import WD_TABLE_ALIGNMENT
    from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
    from docx.oxml import OxmlElement
    from docx.oxml.ns import qn
    from docx.shared import Cm, Pt, RGBColor
except ImportError:
    sys.exit("缺少 python-docx，請先執行：pip install python-docx")

for stream in (sys.stdout, sys.stderr):  # Windows 主控台預設 cp950
    if hasattr(stream, "reconfigure"):
        stream.reconfigure(encoding="utf-8", errors="replace")

FONT = "Microsoft JhengHei"  # 微軟正黑體
SIZES = {"Heading 1": 16, "Heading 2": 14, "Heading 3": 12, "Heading 4": 11, "Normal": 11}
TABLE_PT, CODE_PT = 10, 9
SIGN_OFF, REVISIONS = "確認部門", "版本及修訂記錄"


# ---------------------------------------------------------------- helpers ----
def el(tag, **attrs):
    node = OxmlElement(tag)
    for key, value in attrs.items():
        node.set(qn("w:" + key), str(value))
    return node


def set_font(style, size=None, bold=None):
    style.font.name = FONT
    fonts = style.element.get_or_add_rPr().get_or_add_rFonts()
    for key in list(fonts.attrib):
        del fonts.attrib[key]
    for key in ("ascii", "hAnsi", "eastAsia", "cs"):
        fonts.set(qn("w:" + key), FONT)
    if size:
        style.font.size = Pt(size)
    if bold is not None:
        style.font.bold = bold
    style.font.italic = False
    style.font.color.rgb = RGBColor(0, 0, 0)


def set_number(ppr, number, level):
    node = ppr.get_or_add_numPr()  # keeps the element order Word expects
    node.get_or_add_ilvl().val = level
    node.get_or_add_numId().val = number


def add_field(paragraph, code, placeholder=""):
    for kind in ("begin", None, "separate", "text", "end"):
        run = paragraph.add_run()
        if kind is None:
            node = el("w:instrText")
            node.set(qn("xml:space"), "preserve")
            node.text = code
            run._r.append(node)
        elif kind == "text":
            run.text = placeholder
        else:
            run._r.append(el("w:fldChar", fldCharType=kind))


def read_source(path):
    text = path.read_text(encoding="utf-8-sig").replace("\r\n", "\n")
    meta = {}
    match = re.match(r"---\n(.*?)\n---\n", text, re.S)
    if match:
        for line in match.group(1).split("\n"):
            key, sep, value = line.partition(":")
            if sep:
                meta[key.strip()] = value.strip().strip("\"'")
        text = text[match.end():]
    text = re.sub(r"<!--.*?-->", "", text, flags=re.S)
    return meta, text.split("\n")


def split_row(line):
    cells = re.split(r"(?<!\\)\|", line.strip().strip("|"))
    return [c.strip().replace("\\|", "|") for c in cells]


def is_table_rule(line):
    return bool(re.fullmatch(r"\s*\|?\s*:?-+:?\s*(\|\s*:?-+:?\s*)*\|?\s*", line)) and "-" in line


def take_section(lines, title):
    """Remove '## title' from the body and return its table rows."""
    fenced, start, level_two = False, None, []
    for i, line in enumerate(lines):
        if line.startswith("```"):
            fenced = not fenced
        elif not fenced and line.startswith("## "):
            level_two.append(i)
            if line[3:].strip() == title:
                start = i
    if start is None:
        return lines, []
    end = next((i for i in level_two if i > start), len(lines))
    rows = [split_row(x) for x in lines[start:end] if x.strip().startswith("|") and not is_table_rule(x)]
    return lines[:start] + lines[end:], rows


# --------------------------------------------------------------- document ----
class Builder:
    def __init__(self, meta, config, base):
        self.config, self.base = {**config, **meta}, base
        self.show_ids = str(self.config.get("showIds", False)).lower() == "true"
        self.doc, self.problems = Document(), []
        section = self.doc.sections[0]
        section.page_width, section.page_height = Cm(21), Cm(29.7)
        for side in ("top", "bottom", "left", "right"):
            setattr(section, side + "_margin", Cm(2.8 if side == "top" else 2))
        section.header_distance = Cm(1)
        # Word fills in the table of contents and page numbers on opening.
        settings = self.doc.settings.element
        later = ("hdrShapeDefaults", "footnotePr", "endnotePr", "compat", "docVars", "rsids")
        spot = next((n for n in settings if n.tag.split("}")[-1] in later or "math" in n.tag), None)
        node = el("w:updateFields", val="true")
        settings.append(node) if spot is None else spot.addprevious(node)
        self.width = Cm(17)
        self.make_styles()
        self.make_numbering()

    def make_styles(self):
        styles = self.doc.styles
        for style in styles:
            if style.type in (1, 2):  # paragraph, character
                set_font(style)
        for name, size in SIZES.items():
            set_font(styles[name], size, bold=name != "Normal")
        styles["Normal"].paragraph_format.space_after = Pt(6)
        styles["Normal"].paragraph_format.line_spacing = 1.25
        for name, before in (("Heading 1", 18), ("Heading 2", 14), ("Heading 3", 10), ("Heading 4", 8)):
            fmt = styles[name].paragraph_format
            fmt.space_before, fmt.space_after, fmt.keep_with_next = Pt(before), Pt(6), True
        for name, size, bold in (("Table Text", TABLE_PT, False), ("Table Head", TABLE_PT, True),
                                 ("Code Block", CODE_PT, False), ("Cover Title", 26, True),
                                 ("Cover Subtitle", 18, True), ("Front Title", 16, True)):
            style = styles.add_style(name, 1)
            style.base_style = styles["Normal"]
            set_font(style, size, bold)
            style.paragraph_format.space_after = Pt(2 if size <= TABLE_PT else 12)
            style.paragraph_format.line_spacing = 1.1
            if name.startswith("Table"):
                style.paragraph_format.space_before = Pt(3)
                style.paragraph_format.space_after = Pt(3)
        for name in ("Header", "Footer"):
            set_font(styles[name], 9)
            tabs = styles[name].element.pPr.find(qn("w:tabs")) if styles[name].element.pPr is not None else None
            if tabs is not None:
                tabs.getparent().remove(tabs)
        for level in (1, 2):
            style = styles.add_style("TOC %d" % level, 1)
            style.base_style = styles["Normal"]
            set_font(style, 11)
            style.paragraph_format.left_indent = Cm(0.8 * (level - 1))
            style.paragraph_format.tab_stops.add_tab_stop(self.width, 2, 1)

    # -- numbering: headings 1. / 1.1 / 1.1.1, bullets, restarting lists
    def make_numbering(self):
        self.numbering = self.doc.part.numbering_part.element
        used = [int(n.get(qn("w:abstractNumId"))) for n in self.numbering.findall(qn("w:abstractNum"))]
        self.next_abs = max(used, default=0) + 1
        heading = [("decimal", ".".join("%%%d" % (i + 1) for i in range(n + 1)) + ("." if n == 0 else ""), 0, 0)
                   for n in range(3)]
        self.heading_num = self.new_num(self.new_abstract(heading, links=("Heading1", "Heading2", "Heading3")))
        for level in range(3):
            ppr = self.doc.styles["Heading %d" % (level + 1)].element.get_or_add_pPr()
            set_number(ppr, self.heading_num, level)
        indent = [(1 + 0.75 * n, 0.6) for n in range(4)]
        self.bullet_abs = self.new_abstract([("bullet", "•" if n % 2 == 0 else "–", *indent[n]) for n in range(4)])
        self.ordered_abs = self.new_abstract([("decimal", "%%%d." % (n + 1), *indent[n]) for n in range(4)])
        self.bullet_num = self.new_num(self.bullet_abs)

    def new_abstract(self, levels, links=()):
        node = el("w:abstractNum", abstractNumId=self.next_abs)
        node.append(el("w:multiLevelType", val="multilevel"))
        for i, (fmt, text, left, hang) in enumerate(levels):
            lvl = el("w:lvl", ilvl=i)
            lvl.append(el("w:start", val=1))
            lvl.append(el("w:numFmt", val=fmt))
            if links:
                lvl.append(el("w:pStyle", val=links[i]))
                lvl.append(el("w:suff", val="space"))
            lvl.append(el("w:lvlText", val=text))
            lvl.append(el("w:lvlJc", val="left"))
            ppr = el("w:pPr")
            ppr.append(el("w:ind", left=round(left * 567), hanging=round(hang * 567)))
            lvl.append(ppr)
            node.append(lvl)
        first = self.numbering.find(qn("w:num"))
        self.numbering.append(node) if first is None else first.addprevious(node)
        self.next_abs += 1
        return self.next_abs - 1

    def new_num(self, abstract, restart=False):
        ids = [int(n.get(qn("w:numId"))) for n in self.numbering.findall(qn("w:num"))]
        num = el("w:num", numId=max(ids, default=0) + 1)
        num.append(el("w:abstractNumId", val=abstract))
        if restart:
            for level in range(4):
                over = el("w:lvlOverride", ilvl=level)
                over.append(el("w:startOverride", val=1))
                num.append(over)
        self.numbering.append(num)
        return max(ids, default=0) + 1

    # -- text
    def inline(self, paragraph, text):
        if not self.show_ids:
            text = re.sub(r"\[[A-Z][A-Z0-9]*-[A-Z]?\d+\]\s*", "", text)
        text = re.sub(r"\[([^\]]+)\]\((?!#)[^)]+\)", r"\1", text)
        for part in re.split(r"(\*\*.+?\*\*|`[^`]+`|<br\s*/?>)", text):
            if not part:
                continue
            if part.startswith("<br"):
                paragraph.add_run().add_break()
            elif part.startswith("**"):
                paragraph.add_run(part[2:-2]).bold = True
            else:
                paragraph.add_run(part.strip("`") if part.startswith("`") else part)

    def table(self, rows, widths=None, head=True):
        count = max(len(r) for r in rows)
        table = self.doc.add_table(rows=0, cols=count, style="Table Grid")
        table.alignment, table.autofit = WD_TABLE_ALIGNMENT.CENTER, False
        if not widths:  # by longest text in a column, kept within sane limits
            need = [min(30, max(6, max(sum(2 if ord(c) > 255 else 1 for c in (r[i] if i < len(r) else ""))
                                       for r in rows))) for i in range(count)]
            widths = [n / sum(need) for n in need]
        for index, row in enumerate(rows):
            cells = table.add_row().cells
            for i, cell in enumerate(cells):
                cell.width = int(self.width * widths[i])
                paragraph = cell.paragraphs[0]
                paragraph.style = "Table Head" if head and index == 0 else "Table Text"
                self.inline(paragraph, row[i] if i < len(row) else "")
                if head and index == 0:
                    cell._tc.get_or_add_tcPr().append(el("w:shd", val="clear", color="auto", fill="E7ECF4"))
            props = table.rows[-1]._tr.get_or_add_trPr()
            props.append(el("w:cantSplit"))
            if head and index == 0:
                props.append(el("w:tblHeader"))
        for i, column in enumerate(table.columns):
            column.width = int(self.width * widths[i])
        self.doc.add_paragraph().paragraph_format.space_after = Pt(0)
        return table

    def page_break(self):
        self.doc.add_paragraph().add_run().add_break(WD_BREAK.PAGE)

    # -- front pages
    def header_footer(self):
        section, cfg = self.doc.sections[0], self.config
        fields = {k: cfg.get(k, "") for k in ("project", "subject", "type", "version", "partyA", "partyB")}
        text = re.sub(r"\{(\w+)\}", lambda m: str(fields.get(m.group(1), m.group(0))),
                      cfg.get("header", "{subject}{type}"))
        header = section.header.paragraphs[0]
        header.paragraph_format.tab_stops.add_tab_stop(self.width, 2)
        header.add_run(text)
        if cfg.get("logo"):
            logo = self.find(cfg["logo"])
            if logo:
                header.add_run("\t").add_picture(str(logo), height=Cm(0.9))
            else:
                self.problems.append("找不到 logo 圖檔：%s" % cfg["logo"])
        footer = section.footer.paragraphs[0]
        footer.alignment = WD_ALIGN_PARAGRAPH.CENTER
        footer.add_run("第 ")
        add_field(footer, "PAGE", "1")
        footer.add_run(" 頁，共 ")
        add_field(footer, "NUMPAGES", "1")
        footer.add_run(" 頁")

    def front(self, sign_off, revisions):
        cfg, doc = self.config, self.doc
        for _ in range(5):
            doc.add_paragraph()
        for style, text in (("Cover Subtitle", "【%s】" % cfg["project"] if cfg.get("project") else ""),
                            ("Cover Title", cfg.get("type", "")), ("Cover Subtitle", cfg.get("subject", ""))):
            if text:
                doc.add_paragraph(text, style=style).alignment = WD_ALIGN_PARAGRAPH.CENTER
        for _ in range(7):
            doc.add_paragraph()
        rows = [["版本編號：", cfg.get("version", "")]]
        for side in ("partyA", "partyB"):
            label = "甲方" if side == "partyA" else "乙方"
            if cfg.get(side):
                rows.append([label + "：", cfg[side]])
                if sign_off:
                    rows.append([label + "代表簽名：", "　" * 14 + "日期："])
        table = self.table(rows, [0.25, 0.75], head=False)
        for row, (label, _) in zip(table.rows, rows):
            row.height = Cm(1.6 if "簽名" in label else 0.9)
            for cell in row.cells:
                cell.vertical_alignment = 1
        self.page_break()
        doc.add_paragraph("目錄", style="Front Title").alignment = WD_ALIGN_PARAGRAPH.CENTER
        add_field(doc.add_paragraph(), 'TOC \\o "1-2" \\h \\z \\u', "（開啟時若詢問是否更新欄位，請選「是」；也可以在這裡按右鍵選「更新功能變數」）")
        if sign_off:
            self.page_break()
            doc.add_paragraph("需求部門：" + "＿" * 20)
            self.table([["項次"] + sign_off[0]] + [[str(i)] + r for i, r in enumerate(sign_off[1:], 1)])
            for who in ("確認人員／主管：", "部　門　主　管："):
                for _ in range(3):
                    doc.add_paragraph()
                doc.add_paragraph(who)
                doc.add_paragraph("（包含簽署日期）")
        if revisions:
            self.page_break()
            doc.add_paragraph(REVISIONS, style="Front Title")
            self.table(revisions, [0.13, 0.17, 0.25, 0.45] if len(revisions[0]) == 4 else None)

    def find(self, name):
        for root in (self.base, Path.cwd()):
            if (root / name).is_file():
                return root / name
        return None

    # -- body
    def body(self, lines):
        doc, i, list_nums = self.doc, 0, {}
        first_chapter = True
        while i < len(lines):
            line = lines[i]
            stripped = line.strip()
            item = re.match(r"^(\s*)([-*+]|\d+[.)])\s+(.*)$", line)
            if not item and stripped:
                list_nums = {}
            if not stripped:
                i += 1
            elif stripped.startswith("```"):
                lang, block, i = stripped[3:].strip(), [], i + 1
                while i < len(lines) and not lines[i].strip().startswith("```"):
                    block.append(lines[i])
                    i += 1
                i += 1
                if lang == "mermaid":
                    self.problems.append("mermaid 圖還沒轉成圖片，Word 裡只會是文字：%s" % (block[0] if block else ""))
                paragraph = doc.add_paragraph(style="Code Block")
                for n, text in enumerate(block):
                    run = paragraph.add_run(text)
                    if n < len(block) - 1:
                        run.add_break()
            elif re.match(r"^#{1,6}\s", stripped):
                level = len(stripped) - len(stripped.lstrip("#"))
                title = stripped.lstrip("#").strip()
                i += 1
                if level == 1:  # the document title is on the cover
                    continue
                paragraph = doc.add_paragraph(style="Heading %d" % min(level - 1, 4))
                if level == 2 and first_chapter:
                    paragraph.paragraph_format.page_break_before, first_chapter = True, False
                self.inline(paragraph, title)
            elif stripped.startswith("|") and i + 1 < len(lines) and is_table_rule(lines[i + 1]):
                rows = [split_row(line)]
                i += 2
                while i < len(lines) and lines[i].strip().startswith("|"):
                    rows.append(split_row(lines[i]))
                    i += 1
                self.table(rows)
            elif re.fullmatch(r"!\[[^\]]*\]\([^)]+\)", stripped):
                alt, name = re.fullmatch(r"!\[([^\]]*)\]\(([^)\s]+)[^)]*\)", stripped).groups()
                path = self.find(name)
                i += 1
                if not path:
                    self.problems.append("找不到圖片：%s" % name)
                    doc.add_paragraph("【缺圖：%s】" % (alt or name))
                    continue
                paragraph = doc.add_paragraph()
                paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
                shape = paragraph.add_run().add_picture(str(path))
                scale = min(1, self.width / shape.width, Cm(20) / shape.height)
                shape.width, shape.height = int(shape.width * scale), int(shape.height * scale)
                if alt:
                    doc.add_paragraph("圖：" + alt, style="Table Text").alignment = WD_ALIGN_PARAGRAPH.CENTER
            elif item:
                level = min(len(item.group(1).expandtabs(4)) // 2, 3)
                if item.group(2)[0] in "-*+":
                    number = self.bullet_num
                else:
                    list_nums = {k: v for k, v in list_nums.items() if k <= level}
                    if level not in list_nums:
                        list_nums[level] = self.new_num(self.ordered_abs, restart=True)
                    number = list_nums[level]
                paragraph = doc.add_paragraph()
                set_number(paragraph._p.get_or_add_pPr(), number, level)
                paragraph.paragraph_format.space_after = Pt(3)
                text, i = item.group(3), i + 1
                while i < len(lines) and re.match(r"^\s{2,}\S", lines[i]) and not re.match(r"^\s*([-*+]|\d+[.)])\s", lines[i]):
                    text += lines[i].strip()
                    i += 1
                self.inline(paragraph, text)
            elif re.fullmatch(r"(-{3,}|\*{3,})", stripped):
                i += 1
            else:
                text, i = stripped.lstrip("> "), i + 1
                while i < len(lines) and lines[i].strip() and not re.match(r"^\s*(#{1,6}\s|[-*+]\s|\d+[.)]\s|\||```|!\[|>)", lines[i]):
                    nxt = lines[i].strip()
                    text += (" " if text[-1:].isascii() and nxt[:1].isascii() else "") + nxt
                    i += 1
                self.inline(doc.add_paragraph(), text)


# ------------------------------------------------------------------ check ----
def check(path):
    doc = Document(str(path))
    default = doc.styles["Normal"].font
    seen, fonts = {}, {}

    def paragraphs():
        yield from doc.paragraphs
        for table in doc.tables:
            for row in table.rows:
                for cell in row.cells:
                    yield from cell.paragraphs

    for paragraph in paragraphs():
        for run in paragraph.runs:
            if not run.text.strip():
                continue
            size, style = run.font.size, paragraph.style
            while size is None and style is not None:
                size, style = style.font.size, style.base_style
            size = (size or default.size or Pt(11)).pt
            sample = paragraph.text.strip()[:24]
            seen.setdefault(paragraph.style.name, {}).setdefault(size, sample)
            rpr = run._r.rPr
            node = rpr.rFonts if rpr is not None else None
            if node is not None:
                for key in ("eastAsia", "ascii"):
                    name = node.get(qn("w:" + key))
                    if name and name not in (FONT, "微軟正黑體"):
                        fonts.setdefault(name, sample)
    bad = [(name, sizes) for name, sizes in seen.items() if len(sizes) > 1]
    for name, sizes in bad:
        print("字級不一致　%s：%s" % (name, "；".join("%gpt「%s」" % (k, v) for k, v in sorted(sizes.items()))))
    for name, sample in fonts.items():
        print("字型不是微軟正黑體　%s：「%s」" % (name, sample))
    if not bad and not fonts:
        print("檢查通過：字型一致，同一層級字級一致")
    return 2 if bad or fonts else 0


def main():
    parser = argparse.ArgumentParser(description="把 md 轉成 Word")
    parser.add_argument("source")
    parser.add_argument("-o", "--output")
    parser.add_argument("--config", default="docs/doc-config.json")
    parser.add_argument("--check", action="store_true", help="只檢查 docx 的字型與字級")
    args = parser.parse_args()
    source = Path(args.source)
    if not source.is_file():
        sys.exit("找不到檔案：%s" % source)
    if args.check:
        sys.exit(check(source))
    config = {}
    if Path(args.config).is_file():
        try:
            config = json.loads(Path(args.config).read_text(encoding="utf-8-sig"))
        except ValueError as error:
            sys.exit("%s 格式錯誤：%s" % (args.config, error))
    meta, lines = read_source(source)
    lines, sign_off = take_section(lines, SIGN_OFF)
    lines, revisions = take_section(lines, REVISIONS)
    builder = Builder(meta, config, source.parent)
    builder.header_footer()
    builder.front(sign_off, revisions)
    builder.body(lines)
    text = "\n".join(lines)
    blanks = sorted(set(re.findall(r"<[^<>\n]*[\u4e00-\u9fff][^<>\n]*>", text)))
    if blanks:
        builder.problems.append("還有 %d 處範本佔位字沒填，例如 %s" % (len(blanks), blanks[0]))
    output = Path(args.output) if args.output else source.with_suffix(".docx")
    try:
        builder.doc.save(str(output))
    except PermissionError:
        sys.exit("寫不進 %s，請先關掉正在開啟這個檔的 Word" % output)
    print("已產出：%s" % output)
    waiting = len(re.findall("【待確認", text))
    if waiting:
        print("還有 %d 個【待確認】" % waiting)
    for problem in builder.problems:
        print("注意：" + problem)
    code = check(output)
    sys.exit(code or (2 if builder.problems else 0))


if __name__ == "__main__":
    main()
