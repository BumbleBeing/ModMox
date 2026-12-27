"""Prints the Card Spec guide: HTML from the parts, then a PDF with headless Chromium, in two passes so the
contents page can give page numbers. build.py gathers what the parts read before it imports this."""
import datetime
import glob
import os
import re
import subprocess
import shutil
import sys

from lib import *
from paths import CACHE
from snippets import ENTRIES
import part1
import part2
import part3

TITLE = "Writing Card Specs"
META = {
    "date": datetime.date.today().strftime("%-d %B %Y"),
    "kinds": sum(len([c for c in kinds(slot) if c not in ("StaticAbility", "ProtectedFromFilter")])
        for slot in ["MmAbility", "MmEffect", "MmCost", "MmTrigger", "MmSelection", "MmFilter", "MmValue",
            "MmCondition", "MmContinuousEffect"]),
    "files": USAGE["files"],
}

CSS = """
@page {
  size: Letter;
  margin: 17mm 17mm 19mm 17mm;
  @bottom-left { content: "Writing Card Specs"; font: 7.5pt "Noto Sans"; color: #8a8f98; }
  @bottom-right { content: counter(page); font: 7.5pt "Noto Sans"; color: #8a8f98; }
}
@page cover { @bottom-left { content: none; } @bottom-right { content: none; } }
* { box-sizing: border-box; }
html { -webkit-print-color-adjust: exact; print-color-adjust: exact; }
body { font: 9.4pt/1.47 "Noto Sans", "DejaVu Sans", sans-serif; color: #1f2328; margin: 0; }
p { margin: 0 0 6.5pt; }
a { color: inherit; text-decoration: none; border-bottom: 0.6pt dotted #b8502a; }
b { font-weight: 600; }
ul, ol { margin: 0 0 7pt; padding-left: 15pt; }
li { margin-bottom: 3pt; }
code { font: 8.3pt "DejaVu Sans Mono", monospace; background: #f1eee8; padding: 0.4pt 2.4pt; border-radius: 2pt; white-space: nowrap; }
code.choice { font-weight: bold; color: #7a2c0e; }
.small { font-size: 8.3pt; color: #4a5058; }
.small code { font-size: 7.5pt; }
.muted { color: #8a8f98; }

h1 { font: 600 21pt/1.15 "Noto Sans Display", "Noto Sans", sans-serif; margin: 0 0 9pt; padding-bottom: 7pt;
  border-bottom: 1.4pt solid #1f2328; break-before: page; break-after: avoid; letter-spacing: -0.2pt; }
h1 .num { display: inline-block; min-width: 26pt; padding-right: 9pt; color: #b8502a; }
h2 { font: 600 12pt/1.25 "Noto Sans", sans-serif; margin: 15pt 0 5pt; break-after: avoid; }
h3 { font: 600 9.8pt/1.3 "Noto Sans", sans-serif; margin: 10pt 0 4pt; break-after: avoid; }
h3.plain { margin-top: 13pt; }
.lede { font-size: 10.6pt; line-height: 1.5; color: #2c3138; margin-bottom: 9pt; }
.lede code { font-size: 9.2pt; }
.pagebreak { break-before: page; }

/* ---- Code ---- */
pre { font: 8.1pt/1.4 "DejaVu Sans Mono", monospace; margin: 0 0 8pt; white-space: pre; }
pre.card { background: #f7f5f0; border-left: 2.2pt solid #d9cfc0; padding: 6pt 8pt; border-radius: 0 3pt 3pt 0; break-inside: avoid; }
pre.card .ln { display: block; }
pre.card .ln.new { background: #fbe6c2; margin: 0 -8pt 0 -10.2pt; padding: 0 8pt 0 8pt; border-left: 2.2pt solid #b8502a; }
pre.card .no { color: #a9a294; margin-right: 9pt; user-select: none; }
pre.card.mini { font-size: 7.4pt; padding: 4.5pt 6pt; margin-bottom: 3pt; }
.k { color: #1f2328; }
.kind { color: #a8431c; font-weight: bold; }
.c { color: #7b8490; font-style: italic; }
.path { color: #23617a; }
.mana { color: #23617a; }
pre.shell { break-after: avoid; background: #23272e; color: #e9e6df; padding: 6pt 8pt; border-radius: 3pt; break-inside: avoid; font-size: 7.9pt; }
pre.out { background: #fff; border: 0.7pt solid #cfd3d8; border-left: 2.2pt solid #4b8a5c; padding: 6pt 8pt; border-radius: 0 3pt 3pt 0;
  white-space: pre-wrap; break-inside: avoid; font-size: 7.8pt; }
pre.out.bad { border-left-color: #c0392b; }

/* ---- Tables ---- */
table.t { width: 100%; border-collapse: collapse; margin: 3pt 0 9pt; font-size: 8.6pt; line-height: 1.4; }
table.t th { text-align: left; font-weight: 600; font-size: 7.6pt; text-transform: uppercase; letter-spacing: 0.4pt; color: #5c6570;
  border-bottom: 0.9pt solid #1f2328; padding: 3pt 6pt 3pt 0; }
table.t td { vertical-align: top; padding: 3.6pt 6pt 3.6pt 0; border-bottom: 0.5pt solid #dcdfe3; }
table.t tr { break-inside: avoid; }
table.t tbody tr:nth-last-child(-n+2) { break-before: avoid; }
table.t thead { display: table-header-group; }
table.t code { font-size: 7.7pt; white-space: normal; overflow-wrap: anywhere; }
table.t.dense { font-size: 8.2pt; }
table.t.dense td { padding-top: 2.8pt; padding-bottom: 2.8pt; }
table.t.plain td { border-bottom: none; padding-top: 2.2pt; padding-bottom: 2.2pt; }
table.t.msgs td:first-child code { background: none; padding: 0; color: #8f2a1f; font-size: 7.3pt; }

/* ---- Annotated code ---- */
table.anno { width: 100%; border-collapse: collapse; margin: 4pt 0 9pt; break-inside: avoid; }
table.anno td { vertical-align: top; padding: 5pt 0; border-top: 0.5pt solid #dcd5c8; }
table.anno tr:first-child td { border-top: none; }
table.anno td.ac { width: 47%; background: #f7f5f0; padding-left: 9pt; border-left: 2.2pt solid #d9cfc0; }
table.anno td.ac pre { margin: 0; }
table.anno td.an { padding-left: 12pt; font-size: 8.8pt; }

/* ---- Notes ---- */
.note { border: 0.7pt solid #d9cfc0; border-left: 2.6pt solid #b8502a; background: #fdfaf4; padding: 6pt 9pt; margin: 8pt 0 9pt;
  border-radius: 0 3pt 3pt 0; break-inside: avoid; font-size: 8.8pt; }
.note.tip { border-left-color: #23617a; }
.note .nt { font-weight: 600; margin-bottom: 2pt; }
.note code { font-size: 7.8pt; white-space: normal; }

/* ---- Steps ---- */
.steps { margin: 4pt 0 8pt; }
.step { display: flex; gap: 8pt; margin-bottom: 5.5pt; break-inside: avoid; }
.step .sn { flex: 0 0 15pt; height: 15pt; border-radius: 50%; background: #1f2328; color: #fff; font: 600 8pt/15pt "Noto Sans", sans-serif; text-align: center; margin-top: 0.5pt; }
.step .sb { flex: 1; }
.step code { white-space: normal; }
ol.ideas li { margin-bottom: 5pt; }

/* ---- Layout helpers ---- */
.cols2 { display: grid; grid-template-columns: 1fr 1fr; gap: 12pt; break-inside: avoid; }
.cols3 { display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 10pt; break-inside: avoid; margin-bottom: 4pt; }
.cols3 pre.card { font-size: 7.3pt; }
.grid5 { display: grid; grid-template-columns: repeat(5, 1fr); gap: 6pt; margin-bottom: 6pt; }
.cap { font: 600 7.6pt "Noto Sans", sans-serif; text-transform: uppercase; letter-spacing: 0.4pt; color: #5c6570; margin-bottom: 3pt; }
.cap code { text-transform: none; font-size: 7.4pt; }
.chips { line-height: 1.95; }
.chips code { margin-right: 1pt; }
.fam { display: grid; grid-template-columns: repeat(5, 1fr); gap: 5pt; margin: 4pt 0 6pt; }
.fam div { border: 0.7pt solid #d9cfc0; border-radius: 3pt; padding: 4pt 6pt; background: #fdfaf4; }
.fam b { display: block; font-size: 8.8pt; }
.fam span { font-size: 7.8pt; color: #5c6570; }

/* ---- Phrase book ---- */
.phrases { column-count: 3; column-gap: 11pt; margin-bottom: 4pt; }
.pg { font: 600 11.5pt/1.2 "Noto Sans", sans-serif; color: #b8502a; border-bottom: 0.9pt solid #b8502a; padding-bottom: 2pt; margin: 4pt 0 6pt; break-after: avoid; break-inside: avoid; }
.keep { break-inside: avoid; }
table.t.keep { break-inside: avoid; }
.ph { break-inside: avoid; margin-bottom: 9pt; }
.ph .pt { font-weight: 600; font-size: 8.6pt; margin-bottom: 2.5pt; line-height: 1.3; }
.ph .pr { font: italic 8.2pt/1.35 "Noto Serif", "DejaVu Serif", serif; color: #2f5d3c; margin-bottom: 1.5pt; }
.ph .pn { font-size: 7.6pt; color: #5c6570; line-height: 1.35; }
.ph .pn code { font-size: 7pt; white-space: normal; }

/* ---- Worked examples ---- */
.exhead { display: grid; grid-template-columns: 178pt 1fr; gap: 14pt; align-items: start; margin: 6pt 0 8pt; break-inside: avoid; }
.face { border: 1.6pt solid #2a2420; border-radius: 7pt; padding: 6pt 7pt 7pt; background: #f3ece0; font-size: 8.2pt; position: relative; }
.face .fh { display: flex; justify-content: space-between; font-weight: 600; font-size: 9pt; border: 0.7pt solid #a89b86; border-radius: 3pt; padding: 1.5pt 5pt; background: #faf6ee; }
.face .fm { font: 8pt "DejaVu Sans Mono", monospace; }
.face .fty { border: 0.7pt solid #a89b86; border-radius: 3pt; padding: 1.5pt 5pt; margin: 5pt 0; background: #faf6ee; font-size: 8pt; }
.face .fx { border: 0.7pt solid #a89b86; border-radius: 3pt; padding: 5pt 6pt 3pt; background: #fffdf8; font: 8.3pt/1.38 "Noto Serif", "DejaVu Serif", serif; min-height: 52pt; }
.face .fx p { margin-bottom: 4pt; }
.face .fp { position: absolute; right: 5pt; bottom: 3.5pt; border: 0.7pt solid #a89b86; border-radius: 3pt; padding: 0 6pt; background: #faf6ee; font-weight: 600; }
.wstep { margin-top: 9pt; }
.wstep h3 { margin: 0 0 4pt; font-size: 10.4pt; }
.wstep .wn { display: inline-block; background: #b8502a; color: #fff; font: 600 7.4pt/1 "Noto Sans", sans-serif; text-transform: uppercase; letter-spacing: 0.5pt;
  padding: 2.6pt 6pt 2.8pt; border-radius: 2pt; margin-right: 7pt; vertical-align: 1.2pt; }

/* ---- Reference ---- */
.refs { column-count: 2; column-gap: 15pt; font-size: 7.9pt; line-height: 1.38; }
.ref { break-inside: avoid; padding: 4pt 0 4.5pt; border-top: 0.5pt solid #dcdfe3; }
.ref .rh { display: flex; justify-content: space-between; align-items: baseline; gap: 6pt; }
.rk { font: bold 8.6pt "DejaVu Sans Mono", monospace; color: #a8431c; }
.ru { font-size: 6.9pt; color: #8a8f98; text-align: right; }
.ref .rd { color: #2c3138; margin: 1pt 0 2pt; }
.ref code, .legend code { font-size: 7.3pt; white-space: normal; }
.ref .rf { line-height: 1.55; }
.ref .rf.none { color: #8a8f98; font-style: italic; }
.ft { color: #5c6570; }
.f { white-space: normal; }
.legend { display: grid; grid-template-columns: 1fr 1fr; gap: 3pt 14pt; font-size: 8pt; border: 0.7pt solid #d9cfc0; background: #fdfaf4; padding: 6pt 9pt; border-radius: 3pt; margin: 5pt 0 7pt; }

/* ---- Cover and contents ---- */
.cover { page: cover; height: 240mm; padding: 14mm 0 0 13mm; display: flex; flex-direction: column; break-after: page; position: relative; }
.cover .bar { position: absolute; left: 0; top: 0; bottom: 0; width: 3.2mm; background: #b8502a; }
.cover .kicker { font: 600 9pt "Noto Sans", sans-serif; text-transform: uppercase; letter-spacing: 1.6pt; color: #b8502a; }
.cover h1.title { font: 600 44pt/1.02 "Noto Sans Display", "Noto Sans", sans-serif; border: none; margin: 10pt 0 12pt; padding: 0; break-before: auto; letter-spacing: -1pt; }
.cover .sub { font-size: 13pt; line-height: 1.45; max-width: 125mm; color: #2c3138; }
.cover .spec { margin-top: 15mm; width: 96mm; }
.cover .spec pre.card { font-size: 8.6pt; margin-bottom: 0; padding: 9pt 11pt; }
.cover .reads { font: italic 10pt "Noto Serif", "DejaVu Serif", serif; color: #2f5d3c; margin-top: 6pt; }
.cover .meta { margin-top: auto; font-size: 8.6pt; color: #4a5058; line-height: 1.6; border-top: 0.9pt solid #1f2328; padding-top: 7pt; }
.toc h1 { break-before: auto; }
.toc table { width: 100%; border-collapse: collapse; }
.toc td { padding: 4.2pt 0; vertical-align: top; border-bottom: 0.5pt solid #dcdfe3; }
.toc td.tn { width: 22pt; font-weight: 600; color: #b8502a; font-size: 10.5pt; }
.toc td.tt { font-size: 10.5pt; font-weight: 600; }
.toc td.tt a { border: none; }
.toc td.tt span { display: block; font-weight: 400; font-size: 8.2pt; color: #5c6570; margin-top: 1pt; }
.toc td.tp { width: 26pt; text-align: right; font-size: 9.5pt; color: #4a5058; }
"""

SECTIONS = [
    ("s1", "1", "The idea in one page", "What a Card Spec is, what it holds and where it lives"),
    ("s2", "2", "Writing a card, start to finish", "The loop, and the card tool's commands"),
    ("s3", "3", "Syntax", "Lines, indentation, parts and kinds, lists, what is left out, shorthands"),
    ("s4", "4", "What a field may hold", "Every type of value, and how each is written"),
    ("s5", "5", "The header", "Name, mana cost, type line, power and toughness, Rarity; tokens, Potions, Emblems, Adventures"),
    ("s6", "6", "Abilities", "Spell, Activated, Triggered, Static, and keywords"),
    ("s7", "7", "The families of parts", "Targets, Selections, Filters, Values, Effects, Costs, Triggers, Conditions, Continuous effects"),
    ("s8", "8", "The choice lists", "Every field that takes a fixed word, and the words"),
    ("s9", "9", "Phrase book", "%d things cards say, and the lines that say them" % len(ENTRIES)),
    ("s10", "10", "Checking your work", "The tool's messages and their fixes; reading the rules text"),
    ("s11", "11", "From a checked file to a card in the game", "Oracle Data, art, review, tests; a card of your own"),
    ("s12", "12", "Three worked examples", "Lightning Bolt, Molten Gatekeeper, Bevel in Riches"),
    ("sA", "A", "Every kind, by family", "The reference, generated from the engine"),
]


def cover():
    return ('<div class="cover"><div class="bar"></div>'
        '<div class="kicker">ModMox · contributor guide</div>'
        '<h1 class="title">Writing<br>Card Specs</h1>'
        '<div class="sub">How to write a <b>.card</b> file from scratch: the syntax, every field, what each may hold, '
        'and three cards built a step at a time.</div>'
        '<div class="spec">' + card(part1.BOLT) + '<div class="reads">Lightning Bolt deals 3 damage to any target.</div></div>'
        '<div class="meta">For the project lead and every contributor who writes or reviews a card.<br>'
        'Taken from the engine on %s: %d kinds of part, checked against the %d Card Specs in Content.<br>'
        'The engine is the source of truth. Where this guide and <b>card_tool.gd primitives</b> disagree, the tool is right.</div>'
        '</div>') % (META["date"], META["kinds"], META["files"])


def contents(pages):
    rows = []
    for anchor, number, title, about in SECTIONS:
        rows.append('<tr><td class="tn">%s</td><td class="tt"><a href="#%s">%s</a><span>%s</span></td><td class="tp">%s</td></tr>'
            % (number, anchor, esc(title), esc(about), pages.get(anchor, "")))
    return '<div class="toc"><h1>Contents</h1><table>%s</table></div>' % "".join(rows)


def document(pages):
    body = [cover(), contents(pages), part1.section_idea(), part1.section_loop(), part1.section_syntax(),
        part1.section_values(), part1.section_header(), part1.section_abilities(), part2.section_families(),
        part2.section_choices(), part2.section_phrases(), part2.section_checking(), part2.section_finishing(),
        part3.section_examples(), part3.appendix(META)]
    return ('<!doctype html><html lang="en"><head><meta charset="utf-8"><title>%s</title>'
        '<meta name="author" content="ModMox"><meta name="subject" content="How to write a ModMox .card file">'
        '<style>%s</style></head><body>%s</body></html>') % (TITLE, CSS, "".join(body))


def chromium():
    """A headless Chromium: CHROMIUM if set, else the newest Playwright keeps, else one on PATH."""
    named = os.environ.get("CHROMIUM", "")
    if named:
        return named
    found = sorted(glob.glob(os.path.expanduser("~/.cache/ms-playwright/chromium_headless_shell-*/chrome-headless-shell-linux64/chrome-headless-shell")))
    if found:
        return found[-1]
    for name in ("chromium", "chromium-browser", "google-chrome", "google-chrome-stable"):
        if shutil.which(name):
            return shutil.which(name)
    sys.exit("No headless Chromium found. Set CHROMIUM=/path/to/chromium")


def render(html_text, pdf_path):
    html_path = os.path.join(CACHE, "guide.html")
    open(html_path, "w", encoding="utf-8").write(html_text)
    subprocess.run([chromium(), "--headless", "--no-sandbox", "--disable-gpu", "--no-pdf-header-footer",
        "--generate-pdf-document-outline", "--print-to-pdf=" + pdf_path, "file://" + html_path],
        check=True, capture_output=True, timeout=300)


def find_pages(pdf_path):
    """The page each section's heading is on, read back from the rendered PDF."""
    text = subprocess.run(["pdftotext", "-layout", pdf_path, "-"], capture_output=True, text=True, check=True).stdout
    pages = {}
    for number, page in enumerate(text.split("\f"), 1):
        if number <= 2:
            continue
        for anchor, label, title, _ in SECTIONS:
            if anchor in pages:
                continue
            if re.search(r"^\s*%s\s*%s\s*$" % (re.escape(label), re.escape(title)), page, re.M):
                pages[anchor] = number
    return pages, len(text.split("\f")) - 1


def build(pdf_path):
    """Prints the guide to [pdf_path]. Returns its page count, the page of each section, and whether the contents'
    page numbers held between the two passes."""
    first = os.path.join(CACHE, "pass1.pdf")
    render(document({}), first)
    pages, count = find_pages(first)
    missing = [anchor for anchor, _, _, _ in SECTIONS if anchor not in pages]
    if missing:
        sys.exit("No page found for the sections: %s" % ", ".join(missing))
    final = os.path.join(CACHE, "pass2.pdf")
    render(document(pages), final)
    again, count = find_pages(final)
    os.replace(final, pdf_path)
    return count, again, again == pages
