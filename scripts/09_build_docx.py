import random
import re
from pathlib import Path

import numpy as np
from docx import Document
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import nsdecls, qn
from docx.shared import Inches, Pt, RGBColor

# Rule 3: Seed set at the top of every script
random.seed(2026)
np.random.seed(2026)

MD_PATH = Path("docs/paper_draft.md")
DOCX_PATH = Path("docs/paper_draft.docx")


def clean_inline_math(text: str) -> str:
    # Convert inline LaTeX math used in markdown to clean Unicode text for Word
    repl = {
        r"$$\text{fdi}_{it} = \beta_1 \text{trade}_{it} + \beta_2 \text{gdp\_pc\_growth}_{it} + \beta_3 \text{inflation}_{it} + \beta_4 \text{gcf}_{it} + \alpha_i + \gamma_t + \varepsilon_{it}$$":
            "fdi_it = \u03b2\u2081 trade_it + \u03b2\u2082 gdp_pc_growth_it + \u03b2\u2083 inflation_it + \u03b2\u2084 gcf_it + \u03b1_i + \u03b3_t + \u03b5_it",
        "$i = 1, \\dots, 93$": "i = 1, ..., 93",
        "$t = 2005, \\dots, 2023$": "t = 2005, ..., 2023",
        "$\\alpha_i$": "\u03b1_i",
        "$\\gamma_t$": "\u03b3_t",
        "$\\varepsilon_{it}$": "\u03b5_it",
        "$R^2$": "R\u00b2",
        "within-$R^2$": "within-R\u00b2",
    }
    for k, v in repl.items():
        text = text.replace(k, v)
    return text


def add_formatted_runs(p, text: str, base_italic: bool = False) -> None:
    text = clean_inline_math(text)
    # Tokenize **bold**, *italic*, `code`
    token_re = re.compile(r"(\*\*[^*]+\*\*|\*[^*]+\*|`[^`]+`)")
    pos = 0
    for m in token_re.finditer(text):
        if m.start() > pos:
            r = p.add_run(text[pos : m.start()])
            r.italic = base_italic
        tok = m.group(0)
        if tok.startswith("**") and tok.endswith("**"):
            r = p.add_run(tok[2:-2].replace("`", ""))
            r.bold = True
            r.italic = base_italic
        elif tok.startswith("*") and tok.endswith("*"):
            r = p.add_run(tok[1:-1].replace("`", ""))
            r.italic = True
        elif tok.startswith("`") and tok.endswith("`"):
            r = p.add_run(tok[1:-1])
            r.font.name = "Consolas"
            r.font.size = Pt(9.5)
            r.italic = base_italic
        pos = m.end()
    if pos < len(text):
        r = p.add_run(text[pos:])
        r.italic = base_italic


def set_cell_shading(cell, fill_hex: str) -> None:
    shading = parse_xml(f'<w:shd {nsdecls("w")} w:fill="{fill_hex}"/>')
    cell._tc.get_or_add_tcPr().append(shading)


def set_table_borders(table) -> None:
    tblPr = table._tbl.tblPr
    borders = parse_xml(
        f'<w:tblBorders {nsdecls("w")}>'
        '<w:top w:val="single" w:sz="8" w:space="0" w:color="000000"/>'
        '<w:bottom w:val="single" w:sz="8" w:space="0" w:color="000000"/>'
        '<w:insideH w:val="single" w:sz="4" w:space="0" w:color="CCCCCC"/>'
        '<w:left w:val="none"/><w:right w:val="none"/><w:insideV w:val="none"/>'
        "</w:tblBorders>"
    )
    tblPr.append(borders)


def add_markdown_table(doc: Document, table_lines: list[str]) -> None:
    rows = []
    aligns = []
    for idx, line in enumerate(table_lines):
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if idx == 1 and all(re.fullmatch(r":?-+:?", c) for c in cells):
            for c in cells:
                if c.startswith(":") and c.endswith(":"):
                    aligns.append(WD_ALIGN_PARAGRAPH.CENTER)
                elif c.endswith(":"):
                    aligns.append(WD_ALIGN_PARAGRAPH.RIGHT)
                else:
                    aligns.append(WD_ALIGN_PARAGRAPH.LEFT)
            continue
        rows.append(cells)

    if not rows:
        return
    ncols = len(rows[0])
    tbl = doc.add_table(rows=len(rows), cols=ncols)
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    set_table_borders(tbl)

    for r_idx, row_vals in enumerate(rows):
        tr = tbl.rows[r_idx]
        for c_idx in range(ncols):
            val = row_vals[c_idx] if c_idx < len(row_vals) else ""
            cell = tr.cells[c_idx]
            p = cell.paragraphs[0]
            p.paragraph_format.space_before = Pt(2)
            p.paragraph_format.space_after = Pt(2)
            p.paragraph_format.line_spacing = 1.05
            if c_idx < len(aligns):
                p.alignment = aligns[c_idx]
            add_formatted_runs(p, val)
            for run in p.runs:
                if run.font.name != "Consolas":
                    run.font.name = "Times New Roman"
                run.font.size = Pt(8.5)
                if r_idx == 0:
                    run.bold = True
            if r_idx == 0:
                set_cell_shading(cell, "EEEEEE")

    spacer = doc.add_paragraph()
    spacer.paragraph_format.space_before = Pt(0)
    spacer.paragraph_format.space_after = Pt(6)


def main() -> None:
    lines = MD_PATH.read_text(encoding="utf-8").splitlines()
    doc = Document()

    for sec in doc.sections:
        sec.top_margin = Inches(1.0)
        sec.bottom_margin = Inches(1.0)
        sec.left_margin = Inches(1.0)
        sec.right_margin = Inches(1.0)

    normal_style = doc.styles["Normal"]
    normal_style.font.name = "Times New Roman"
    normal_style.font.size = Pt(11)
    normal_style.font.color.rgb = RGBColor(0, 0, 0)

    in_references = False
    i = 0
    while i < len(lines):
        line = lines[i]
        stripped = line.strip()

        if not stripped:
            i += 1
            continue

        # Title
        if stripped.startswith("# "):
            p = doc.add_paragraph()
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            p.paragraph_format.space_after = Pt(10)
            r = p.add_run(stripped[2:].strip())
            r.bold = True
            r.font.size = Pt(15)
            r.font.name = "Times New Roman"
            i += 1
            continue

        # H2 headings
        if stripped.startswith("## "):
            hdr = stripped[3:].strip()
            in_references = hdr == "References"
            p = doc.add_paragraph()
            p.paragraph_format.space_before = Pt(14)
            p.paragraph_format.space_after = Pt(4)
            p.paragraph_format.keep_with_next = True
            r = p.add_run(hdr)
            r.bold = True
            r.font.size = Pt(12.5)
            r.font.name = "Times New Roman"
            i += 1
            continue

        # H3 headings
        if stripped.startswith("### "):
            hdr = stripped[4:].strip()
            p = doc.add_paragraph()
            p.paragraph_format.space_before = Pt(10)
            p.paragraph_format.space_after = Pt(3)
            p.paragraph_format.keep_with_next = True
            r = p.add_run(hdr)
            r.bold = True
            r.italic = True
            r.font.size = Pt(11)
            r.font.name = "Times New Roman"
            i += 1
            continue

        # Images: ![alt](../outputs/figures/figX.png)
        img_m = re.match(r"^!\[([^\]]*)\]\(([^)]+)\)$", stripped)
        if img_m:
            rel = img_m.group(2).replace("../", "")
            img_path = Path(rel)
            if img_path.exists():
                p = doc.add_paragraph()
                p.alignment = WD_ALIGN_PARAGRAPH.CENTER
                p.paragraph_format.space_before = Pt(8)
                p.paragraph_format.space_after = Pt(3)
                p.paragraph_format.keep_with_next = True
                run = p.add_run()
                run.add_picture(str(img_path), width=Inches(6.2))
            i += 1
            continue

        # Markdown tables
        if stripped.startswith("|"):
            tbl_lines = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                tbl_lines.append(lines[i])
                i += 1
            add_markdown_table(doc, tbl_lines)
            continue

        # Display equation
        if stripped.startswith("$$") and stripped.endswith("$$"):
            p = doc.add_paragraph()
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            p.paragraph_format.space_before = Pt(6)
            p.paragraph_format.space_after = Pt(6)
            add_formatted_runs(p, stripped, base_italic=True)
            i += 1
            continue

        # Bullet / numbered list items or regular paragraphs
        p = doc.add_paragraph()
        p.paragraph_format.line_spacing = 1.15
        p.paragraph_format.space_after = Pt(6)

        if in_references:
            p.paragraph_format.left_indent = Inches(0.4)
            p.paragraph_format.first_line_indent = Inches(-0.4)
            p.paragraph_format.space_after = Pt(4)
            add_formatted_runs(p, stripped)
        elif stripped.startswith("- "):
            p.paragraph_format.left_indent = Inches(0.3)
            add_formatted_runs(p, "\u2022  " + stripped[2:])
        elif re.match(r"^\d+\.\s", stripped):
            p.paragraph_format.left_indent = Inches(0.25)
            add_formatted_runs(p, stripped)
        elif stripped.startswith("*Figure ") or stripped.startswith("*Source:"):
            p.paragraph_format.space_after = Pt(8)
            add_formatted_runs(p, stripped)
            for run in p.runs:
                run.font.size = Pt(9.5)
        elif stripped.startswith("**Table "):
            p.paragraph_format.space_before = Pt(8)
            p.paragraph_format.space_after = Pt(2)
            p.paragraph_format.keep_with_next = True
            add_formatted_runs(p, stripped)
        else:
            add_formatted_runs(p, stripped)

        i += 1

    doc.save(DOCX_PATH)
    print(f"Saved {DOCX_PATH} ({DOCX_PATH.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
