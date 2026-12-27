"""Builds docs/ai/How the Villain Thinks.pdf, the working guide to the AI Agent, with ReportLab.

Run it from anywhere:

    uv run --with reportlab python docs/ai/how_the_villain_thinks/build.py

It writes the PDF to its place in the repo, or to a path given as its one argument.

The words are written by hand. The line numbers, line counts, constants and settings are read
from the source as the PDF is built. A reference is a snippet of one line of a file (ref_at(),
line_at()), and the build stops, listing every one, when a snippet is gone or is on more than
one line. When that happens, read the code again and correct the words around the reference,
not only the snippet. The build also stops when a setting, a file, a decision kind, a Timing
Tag or a Reason has no words here.
"""
import sys

sys.dont_write_bytecode = True

import math
import re
from pathlib import Path

from reportlab.graphics.shapes import Drawing, Line, Polygon, Rect
from reportlab.graphics.shapes import String as _String
from reportlab.lib import colors
from reportlab.lib.fonts import addMapping
from reportlab.lib.pagesizes import letter
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.units import inch
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import (BaseDocTemplate, CondPageBreak, Frame, KeepTogether, PageBreak, PageTemplate,
                                Preformatted, Spacer, Table, TableStyle)
from reportlab.platypus import Paragraph as _Paragraph
from reportlab.platypus.tableofcontents import TableOfContents

REPO = Path(__file__).resolve().parents[3]
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else REPO / "docs/ai/How the Villain Thinks.pdf"

# ---------------------------------------------------------------- reading the source

SRC = "addons/modmox_ai/src/"
RULES = "addons/modmox_rules/src/"
REQUEST = "ui/encounter/encounter_request.gd"
PRESENTER = "ui/encounter/encounter_presenter.gd"

problems = []
_read = {}


def source_lines(name):
    """The lines of a file named from the repo's root, or from the AI's src folder."""
    if name not in _read:
        path = next((p for p in (REPO / name, REPO / SRC / name) if p.is_file()), None)
        if path is None:
            problems.append("%s: there is no such file." % name)
        _read[name] = path.read_text(encoding="utf-8").splitlines() if path else []
    return _read[name]


def at(name, snippet):
    """The number of the one line of a file that holds a snippet."""
    found = [number for number, line in enumerate(source_lines(name), 1) if snippet in line]
    if len(found) != 1:
        problems.append("%s: %s holds %r." % (name, "no line" if not found else "more than one line (%s)"
                                              % ", ".join(map(str, found)), snippet))
        return 0
    return found[0]


def line_at(name, *snippets):
    """"line 243", for a file the sentence has already named."""
    numbers = [str(at(name, snippet)) for snippet in snippets]
    return ("line " if len(numbers) == 1 else "lines ") + ", ".join(numbers)


def number(text):
    """A constant's or a setting's value, as GDScript writes it."""
    text = text.strip()
    if text in ("true", "false"):
        return text == "true"
    win = constant("ai_board_evaluator.gd", "WIN") if "AiBoardEvaluator.WIN" in text else 0
    return eval(text.replace("AiBoardEvaluator.WIN", str(win)), {"__builtins__": {}})


def constant(name, const_name):
    """The value of a named constant."""
    for line in source_lines(name):
        found = re.match(r"const %s: \w+ = (.+)$" % const_name, line)
        if found:
            return number(found.group(1))
    problems.append("%s: there is no constant %s." % (name, const_name))
    return 0


def settings(name):
    """Every exported setting of a Resource, in order: name to (default, range or None, line)."""
    found = {}
    for line_number, line in enumerate(source_lines(name), 1):
        match = re.match(r"@export(?:_range\((\d+), (\d+)\))? var (\w+): \w+ = (.+)$", line)
        if match:
            low, high, setting, default = match.groups()
            found[setting] = (number(default), (int(low), int(high)) if low else None, line_number)
    return found


def names_in_enum(name, enum):
    """The members of an enum written one to a line."""
    lines = source_lines(name)
    start = at(name, "enum %s {" % enum)
    names = []
    for line in lines[start:]:
        if line.startswith("}"):
            break
        match = re.match(r"\t([A-Z_]+),$", line)
        if match:
            names.append(match.group(1))
    return names


def covers(what, names, words):
    """Records each name the words of this guide leave out."""
    for name in names:
        if not re.search(r"\b%s\b" % name, words):
            problems.append("%s %s is in the code and has no words in this guide." % (what, name))


def fmt(value):
    """A number as the guide prints it."""
    if isinstance(value, bool):
        return "true" if value else "false"
    return "{:,}".format(value).replace("-", "−")


PROFILE = settings("ai_profile.gd")
DIFFICULTY = settings("ai_difficulty.gd")


def worth(setting):
    """The default of an AI Profile setting."""
    if setting not in PROFILE:
        problems.append("ai_profile.gd: there is no setting %s." % setting)
        return 0
    return PROFILE[setting][0]


def level(name):
    """A shipped AI Difficulty: the defaults and what its file in content/ai/ changes."""
    values = {setting: found[0] for setting, found in DIFFICULTY.items()}
    for line in source_lines("content/ai/difficulty_%s.tres" % name):
        match = re.match(r"(\w+) = (.+)$", line)
        if match and match.group(1) in values:
            values[match.group(1)] = number(match.group(2))
    return values


EASY, NORMAL, HARD = level("easy"), level("normal"), level("hard")
WIN = constant("ai_board_evaluator.gd", "WIN")

# ---------------------------------------------------------------- type

MISSING = "→−≤≥"


def String(x, y, text, **kw):
    kw["fontName"] = _font_for(text, kw.get("fontName", "Sans"))
    return _String(x, y, text, **kw)


def _sym(text):
    for c in MISSING:
        text = text.replace(c, '<font name="Sym">%s</font>' % c)
    return text


def Paragraph(text, style, **kw):
    return _Paragraph(_sym(text), style, **kw)


def _font_for(text, font):
    if any(c in text for c in MISSING):
        return "Sym-Bold" if "Bold" in font else "Sym"
    return font


NOTO = "/usr/share/fonts/truetype/noto/"
DEJAVU = "/usr/share/fonts/truetype/dejavu/"
pdfmetrics.registerFont(TTFont("Sans", NOTO + "NotoSans-Regular.ttf"))
pdfmetrics.registerFont(TTFont("Sans-Bold", NOTO + "NotoSans-Bold.ttf"))
pdfmetrics.registerFont(TTFont("Sans-Italic", NOTO + "NotoSans-Italic.ttf"))
pdfmetrics.registerFont(TTFont("Sans-BoldItalic", NOTO + "NotoSans-BoldItalic.ttf"))
pdfmetrics.registerFont(TTFont("Mono", DEJAVU + "DejaVuSansMono.ttf"))
pdfmetrics.registerFont(TTFont("Sym", DEJAVU + "DejaVuSans.ttf"))
pdfmetrics.registerFont(TTFont("Sym-Bold", DEJAVU + "DejaVuSans-Bold.ttf"))
addMapping("Sans", 0, 0, "Sans")
addMapping("Sans", 1, 0, "Sans-Bold")
addMapping("Sans", 0, 1, "Sans-Italic")
addMapping("Sans", 1, 1, "Sans-BoldItalic")

INK = colors.HexColor("#1f2430")
MUTED = colors.HexColor("#5b6272")
ACCENT = colors.HexColor("#8a3b12")      # rust
ACCENT2 = colors.HexColor("#2f5d62")     # teal
FULLC = colors.HexColor("#dbe7f3")       # FULL agent fill
CHEAPC = colors.HexColor("#f6e3cf")      # CHEAP agent fill
NEUTRAL = colors.HexColor("#eceef2")
RULE = colors.HexColor("#c9cdd6")
WARN_BG = colors.HexColor("#fbf1e6")
NOTE_BG = colors.HexColor("#eaf2f2")
LEVER_BG = colors.HexColor("#eef0f8")

body = ParagraphStyle("body", fontName="Sans", fontSize=9.6, leading=13.6, textColor=INK, spaceAfter=6)
small = ParagraphStyle("small", parent=body, fontSize=8.2, leading=10.8, spaceAfter=0)
cell = ParagraphStyle("cell", parent=body, fontSize=8.2, leading=10.6, spaceAfter=0)
cellb = ParagraphStyle("cellb", parent=cell, fontName="Sans-Bold")
h1 = ParagraphStyle("h1", fontName="Sans-Bold", fontSize=17, leading=21, textColor=ACCENT, spaceBefore=4, spaceAfter=8)
h2 = ParagraphStyle("h2", fontName="Sans-Bold", fontSize=12, leading=15, textColor=INK, spaceBefore=10, spaceAfter=4)
part = ParagraphStyle("part", fontName="Sans-Bold", fontSize=26, leading=32, textColor=ACCENT, spaceAfter=10)
partsub = ParagraphStyle("partsub", parent=body, fontSize=11, leading=16, textColor=MUTED)
bullet = ParagraphStyle("bullet", parent=body, leftIndent=14, bulletIndent=3, spaceAfter=3)
numbered = ParagraphStyle("numbered", parent=body, leftIndent=24, bulletIndent=3, spaceAfter=3,
                          bulletFontName="Sans-Bold", bulletFontSize=9.6)
codest = ParagraphStyle("code", fontName="Mono", fontSize=7.8, leading=10.2, textColor=INK,
                        backColor=NEUTRAL, borderPadding=(5, 6, 5, 6), leftIndent=6, rightIndent=6,
                        spaceBefore=4, spaceAfter=10)
toc1 = ParagraphStyle("toc1", fontName="Sans-Bold", fontSize=10.5, leading=13, leftIndent=0, spaceBefore=2, textColor=ACCENT)
toc2 = ParagraphStyle("toc2", fontName="Sans", fontSize=9, leading=10.4, leftIndent=14, textColor=INK)

story = []


def P(text, style=body):
    story.append(Paragraph(text, style))


def B(items, style=bullet):
    for item in items:
        story.append(Paragraph(item, style, bulletText="•"))
    story.append(Spacer(1, 3))


def STEPS(items):
    for place, item in enumerate(items, 1):
        story.append(Paragraph(item, numbered, bulletText="%d." % place))
    story.append(Spacer(1, 3))


def code(text, size=7.8):
    style = ParagraphStyle("code%s" % size, parent=codest, fontSize=size, leading=size + 2.4)
    story.append(Preformatted(text.strip("\n"), style))


def excerpt(name, first, last, size=7.8):
    """The lines of a file from the one that holds [first] to the first after it that holds [last]."""
    start = at(name, first)
    lines = []
    for line in source_lines(name)[max(start - 1, 0):]:
        lines.append(line.replace("\t", "    "))
        if last in line:
            break
    else:
        problems.append("%s: no line after %r holds %r." % (name, first, last))
    code("\n".join(lines), size)


def H1(text, room=1.6):
    story.append(CondPageBreak(room * inch))
    p = Paragraph(text, h1)
    p._toc = (1, text)
    story.append(p)


def H2(text, room=1.1):
    story.append(CondPageBreak(room * inch))
    p = Paragraph(text, h2)
    p._toc = (2, text)
    story.append(p)


def PART(title, sub):
    story.append(PageBreak())
    story.append(Spacer(1, 2.2 * inch))
    p = Paragraph(title, part)
    p._toc = (0, title)
    story.append(p)
    story.append(Paragraph(sub, partsub))
    story.append(PageBreak())


def box(kind, title, text):
    bg = {"warn": WARN_BG, "note": NOTE_BG, "lever": LEVER_BG}[kind]
    edge = {"warn": ACCENT, "note": ACCENT2, "lever": colors.HexColor("#4a4f8c")}[kind]
    inner = [Paragraph("<b>%s</b>" % title, ParagraphStyle("bt", parent=cell, textColor=edge, fontSize=8.6)),
             Paragraph(text, ParagraphStyle("bb", parent=cell, fontSize=8.6, leading=11.6))]
    t = Table([[inner]], colWidths=[6.5 * inch])
    t.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, -1), bg),
        ("LINEBEFORE", (0, 0), (0, -1), 3, edge),
        ("LEFTPADDING", (0, 0), (-1, -1), 9), ("RIGHTPADDING", (0, 0), (-1, -1), 9),
        ("TOPPADDING", (0, 0), (-1, -1), 6), ("BOTTOMPADDING", (0, 0), (-1, -1), 7),
    ]))
    story.append(Spacer(1, 2))
    story.append(t)
    story.append(Spacer(1, 8))


def table(rows, widths, header=True, zebra=True, font=cell, keep=False):
    data = []
    for r, row in enumerate(rows):
        style = cellb if (header and r == 0) else font
        data.append([c if not isinstance(c, str) else Paragraph(c, style) for c in row])
    t = Table(data, colWidths=[w * inch for w in widths], repeatRows=1 if header else 0)
    st = [
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("LEFTPADDING", (0, 0), (-1, -1), 4), ("RIGHTPADDING", (0, 0), (-1, -1), 4),
        ("TOPPADDING", (0, 0), (-1, -1), 3), ("BOTTOMPADDING", (0, 0), (-1, -1), 3),
        ("LINEBELOW", (0, 0), (-1, -1), 0.4, RULE),
    ]
    if header:
        st += [("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#d9dce4")),
               ("LINEBELOW", (0, 0), (-1, 0), 0.8, INK)]
    if zebra:
        for r in range(1 if header else 0, len(rows)):
            if r % 2 == 0:
                st.append(("BACKGROUND", (0, r), (-1, r), colors.HexColor("#f5f6f8")))
    t.setStyle(TableStyle(st))
    story.append(KeepTogether(t) if keep else t)
    story.append(Spacer(1, 8))


def figure(drawing, caption):
    story.append(KeepTogether([drawing, Paragraph("<i>%s</i>" % caption, small)]))
    story.append(Spacer(1, 8))


def m(text):
    """Code inside a sentence."""
    return '<font name="Mono">%s</font>' % text


def ref(text):
    """A file, a path or a function, as a reference."""
    return '<font name="Mono" size="7.6" color="#2f5d62">%s</font>' % text


def ref_at(name, *snippets, shown=None):
    """A reference to a file and the line that holds each snippet, "ai_agent.gd:243"."""
    return ref("%s:%s" % (shown or name, ", ".join(str(at(name, snippet)) for snippet in snippets)))


def agent(*functions):
    """A reference to functions of ai_agent.gd by name."""
    return ref_at("ai_agent.gd", *["func %s(" % function for function in functions])


def handler(function):
    """"_priority 243", for the front door's table."""
    return "%s %d" % (function, at("ai_agent.gd", "func %s(" % function))


def inline(kind):
    """"inline 166", for a decision answer() handles without a function of its own."""
    return "inline %d" % at("ai_agent.gd", "if decision is %s:" % kind)


YES = '<font name="Sym" color="#2f6b2f">✔</font>'
NO = '<font name="Sym" color="#a33">·</font>'

# ---------------------------------------------------------------- diagrams


def dbox(d, x, y, w, h, lines, fill, bold_first=True, size=7.6, stroke=INK):
    d.add(Rect(x, y, w, h, fillColor=fill, strokeColor=stroke, strokeWidth=0.7, rx=3, ry=3))
    n = len(lines)
    lead = size + 2.2
    top = y + h / 2 + (n - 1) * lead / 2 - size / 3
    for i, line in enumerate(lines):
        font = "Sans-Bold" if (i == 0 and bold_first) else "Sans"
        d.add(String(x + w / 2, top - i * lead, line, fontName=font, fontSize=size, fillColor=INK, textAnchor="middle"))


def arrow(d, x1, y1, x2, y2, color=INK):
    d.add(Line(x1, y1, x2, y2, strokeColor=color, strokeWidth=0.8))
    a = math.atan2(y2 - y1, x2 - x1)
    s = 5
    p1 = (x2 - s * math.cos(a - 0.4), y2 - s * math.sin(a - 0.4))
    p2 = (x2 - s * math.cos(a + 0.4), y2 - s * math.sin(a + 0.4))
    d.add(Polygon([x2, y2, p1[0], p1[1], p2[0], p2[1]], fillColor=color, strokeColor=color, strokeWidth=0.5))


def nesting_diagram():
    W, H = 468, 340
    d = Drawing(W, H)
    # real encounter
    dbox(d, 8, 272, 140, 56, ["Real encounter", "MmEngine + Encounter Driver", "(worker thread in the", "Encounter Presenter)"], NEUTRAL)
    dbox(d, 170, 272, 130, 56, ["Villain: FULL AiAgent", "AiDifficulty from", "content/ai/*.tres; its own", "AiProfile, or the defaults"], FULLC)
    dbox(d, 322, 272, 138, 56, ["MmSimulationSource", "AI RNG (fresh per decision)", "World: hidden cards re-dealt", "simulation_copy(rng)"], NEUTRAL)
    arrow(d, 148, 300, 170, 300)
    arrow(d, 300, 300, 322, 300)
    d.add(String(159, 307, "asks", fontName="Sans-Italic", fontSize=6.5, fillColor=MUTED, textAnchor="middle"))
    # copies container
    d.add(Rect(8, 8, 452, 246, fillColor=colors.HexColor("#fafafa"), strokeColor=RULE, strokeWidth=0.8, rx=4, ry=4,
               strokeDashArray=[3, 2]))
    d.add(String(16, 242, "Inside every Simulation Copy (same seed → same re-dealt world for every option compared)",
                 fontName="Sans-Bold", fontSize=7.6, fillColor=MUTED))
    arrow(d, 391, 272, 391, 254)
    # three consumers
    dbox(d, 20, 160, 134, 72, ["One-step simulation", "submit option, play on until", "the step ends / the stack", "is empty / combat ends /", "the turn ends (§4.3)"], FULLC)
    dbox(d, 167, 160, 134, 72, ["Flat Monte Carlo rollout", "submit option, play the rest", "of this Game Turn and the", "whole next one", "(Normal and Hard only)"], FULLC)
    dbox(d, 314, 160, 134, 72, ["Combat Oracle", "run the engine's own combat", "for a proposed attack/block,", "again with each ability the", "Hero could answer with"], FULLC)
    # cheap agents
    dbox(d, 50, 74, 170, 58, ["CHEAP AiAgent: Villain seat", "the Villain's AiProfile", "heuristics only, no simulation", "(holds lands when told to)"], CHEAPC)
    dbox(d, 248, 74, 170, 58, ["CHEAP AiAgent: Hero seat", "default AiProfile", "the AI's model of the Hero", "(never the real Hero)"], CHEAPC)
    arrow(d, 87, 160, 112, 132)
    arrow(d, 234, 160, 175, 132)
    arrow(d, 234, 160, 293, 132)
    arrow(d, 381, 160, 356, 132)
    dbox(d, 150, 18, 168, 38, ["AiBoardEvaluator.score()", "Villain's side minus Hero's side"], NEUTRAL)
    arrow(d, 135, 74, 200, 56)
    arrow(d, 333, 74, 270, 56)
    return d


def priority_diagram():
    W, H = 468, 350
    d = Drawing(W, H)
    x, w = 112, 232
    ys = [327, 278, 229, 180, 131, 92, 43, 4]
    boxes = [
        (["PriorityDecision for the Villain"], NEUTRAL),
        (["1. Land play", "best land by color need, weighed against passing", "(one step, then a rollout; at Easy one step alone)"], FULLC),
        (["2. Candidate filter", "drop pass, lands, mana abilities, on-top-of-itself,", "out-of-window tags, mana nothing would spend"], FULLC),
        (["3. One-step simulation", "pass + every candidate, scored at the end of the step,", "or of the turn if a play lasts only until then"], FULLC),
        (["4. Repeat Plans and follow-ups", "abilities as 2, 4, 8… activations;", "spells that want another play first"], FULLC),
        (["5. One-step pick", "best score; must beat pass by ≥ 1"], FULLC),
        (["6. Flat Monte Carlo", "pick, pass, best others (≤ %d) × samples;" % NORMAL["rollout_candidates"], "rollouts through the next Game Turn"], FULLC),
        (["7. Answer", "pick kept unless beaten by the switch margin"], NEUTRAL),
    ]
    hs = [20, 36, 36, 36, 36, 26, 36, 26]
    for (lines, fill), y, h in zip(boxes, ys, hs):
        dbox(d, x, y, w, h, lines, fill)
    for i in range(len(ys) - 1):
        arrow(d, x + w / 2, ys[i], x + w / 2, ys[i + 1] + hs[i + 1])
    # side exits
    ex = 362
    exits = [
        (ys[0] + 10, "only Pass legal → Pass", ["NOTHING_WORTH_DOING"]),
        (ys[1] + 18, "land worth it → play it", ["PLAY_LAND"]),
        (ys[2] + 18, "no candidates → Pass", ["WAIT_FOR_COMBAT / OUTSIDE_WINDOW", "/ NOTHING_WORTH_DOING"]),
        (ys[5] + 13, "Easy (no rollouts) → answer", ["BEST_SCORE", "/ SCORES_WORSE_THAN_PASS"]),
        (ys[6] + 18, "one candidate → answer", ["BEST_SCORE", "/ SCORES_WORSE_THAN_PASS"]),
    ]
    for y, text, reasons in exits:
        arrow(d, x + w, y, ex, y)
        d.add(String(ex + 3, y + 1, text, fontName="Sans", fontSize=6.8, fillColor=INK))
        for i, reason in enumerate(reasons):
            d.add(String(ex + 3, y - 7.5 - 7 * i, reason, fontName="Mono", fontSize=5.0, fillColor=ACCENT2))
    # left annotations
    notes = [
        (ys[1] + 18, "AiPaymentPlanner colors"),
        (ys[2] + 18, "AiTiming windows"),
        (ys[3] + 18, "AiSimulation.score_answer"),
        (ys[4] + 18, "same re-dealt worlds"),
        (ys[6] + 18, "AiMonteCarlo"),
        (ys[7] + 13, "ROLLOUT_SCORE"),
    ]
    for y, text in notes:
        d.add(String(x - 6, y - 2, text, fontName="Sans-Italic", fontSize=6.8, fillColor=MUTED, textAnchor="end"))
    return d


def horizon_diagram():
    W, H = 468, 172
    d = Drawing(W, H)
    x0 = 20
    # turns
    d.add(Rect(x0, 118, 210, 18, fillColor=NEUTRAL, strokeColor=RULE))
    d.add(Rect(x0 + 210, 118, 210, 18, fillColor=colors.HexColor("#f3f4f6"), strokeColor=RULE))
    d.add(String(x0 + 135, 123, "Game Turn T", fontName="Sans-Bold", fontSize=7.2, fillColor=INK, textAnchor="middle"))
    d.add(String(x0 + 315, 123, "Game Turn T + 1 (either player's)", fontName="Sans-Bold", fontSize=7.2, fillColor=INK, textAnchor="middle"))
    dx = x0 + 45
    d.add(Line(dx, 112, dx, 142, strokeColor=ACCENT, strokeWidth=1.4))
    d.add(String(dx, 146, "decision", fontName="Sans-Bold", fontSize=7, fillColor=ACCENT, textAnchor="middle"))
    bars = [
        (94, dx, dx + 28, "PRIORITY, any other choice: until the stack is empty and the Villain has priority, or the step ends", FULLC),
        (76, dx, dx + 56, "STEP, a priority decision: until the step ends, so a play and passing are scored together", FULLC),
        (58, dx, dx + 92, "STEP or PRIORITY in combat: until combat is over", FULLC),
        (40, dx, x0 + 210, "TURN, a play or target that counts only until end of turn: until T is over", FULLC),
        (22, dx, x0 + 420, "Flat Monte Carlo rollout: the rest of T and all of T + 1", CHEAPC),
    ]
    for y, a, b, label, fill in bars:
        d.add(Rect(a, y, b - a, 11, fillColor=fill, strokeColor=INK, strokeWidth=0.5))
        d.add(String(a + 3 if b - a > 300 else b + 4, y + 3, label, fontName="Sans", fontSize=6.6, fillColor=INK))
    return d


# ---------------------------------------------------------------- page furniture

class Doc(BaseDocTemplate):
    def __init__(self, filename, **kw):
        super().__init__(filename, **kw)
        frame = Frame(self.leftMargin, self.bottomMargin, self.width, self.height, id="f")
        self.addPageTemplates([PageTemplate(id="p", frames=[frame], onPage=self.furniture)])

    def furniture(self, canvas, doc):
        if doc.page == 1:
            return
        canvas.saveState()
        canvas.setFont("Sans", 7.5)
        canvas.setFillColor(MUTED)
        canvas.drawString(doc.leftMargin, 0.5 * inch, "ModMox · How the Villain Thinks")
        canvas.drawRightString(doc.leftMargin + doc.width, 0.5 * inch, str(doc.page))
        canvas.setStrokeColor(RULE)
        canvas.line(doc.leftMargin, 0.62 * inch, doc.leftMargin + doc.width, 0.62 * inch)
        canvas.restoreState()

    def afterFlowable(self, flowable):
        if hasattr(flowable, "_toc"):
            level, text = flowable._toc
            key = "h%d" % id(flowable)
            self.canv.bookmarkPage(key)
            self.canv.addOutlineEntry(text, key, level=level, closed=level > 0)
            if level <= 1:
                self.notify("TOCEntry", (level, text, self.page, key))


# ---------------------------------------------------------------- cover

story.append(Spacer(1, 1.7 * inch))
story.append(Paragraph("ModMox", ParagraphStyle("k", parent=body, fontName="Sans-Bold", fontSize=12, textColor=ACCENT)))
story.append(Paragraph("How the Villain Thinks", ParagraphStyle("t", fontName="Sans-Bold", fontSize=34, leading=40, textColor=INK)))
story.append(Spacer(1, 6))
story.append(Paragraph("A working guide to the AI Agent: its FULL and CHEAP modes, how they interact, "
                       "every decision it makes, and where its judgment goes wrong",
                       ParagraphStyle("s", parent=body, fontSize=13, leading=18, textColor=MUTED)))
story.append(Spacer(1, 0.5 * inch))
P("It describes the code as it stands on <b>26 December 2026</b>: commit " + m("e7a843f") + " plus the "
  "uncommitted working tree (a spell that waits to be the Nth one cast this turn, and players among “up to N” "
  "targets). The first edition, of 25 November 2026, was written for the post-playtest AI upgrade. Part of that "
  "upgrade is built, and §23.7 lists what is fixed since.")
P("Every claim points at a file and line so it can be checked, and every shortcoming is marked with how sure "
  "it is. Line numbers, constants and settings are read from the source each time this PDF is built.")
story.append(Spacer(1, 0.2 * inch))
table([
    ["Marker", "Meaning"],
    ["<b>Documented</b>", "Stated in an ADR, a code comment or the roadmap: a known limitation the code's authors chose."],
    ["<b>Read in code</b>", "Traced through the source for this guide; the behavior follows from the code as written."],
    ["<b>Plausible</b>", "Follows from the code, but no test or game log confirms it; check before fixing."],
], [1.3, 5.2], zebra=False)
story.append(PageBreak())

story.append(Paragraph("Contents", h1))
toc = TableOfContents()
toc.levelStyles = [toc1, toc2]
toc.dotsMinLevel = 1
story.append(toc)

# ================================================================ PART I

PART("Part I: The shape of the AI", "Where the AI sits in the game, what it is allowed to see, and the two "
     "kinds of Agent it is made of: the FULL Agent that plays the Villain and the CHEAP Agents that play "
     "inside every simulation.")

H1("1. How to read this guide")
P("The enemy AI is one class, <b>AiAgent</b>, in "
  + ref("addons/modmox_ai/src/ai_agent.gd") + ", with helpers beside it in the same folder. It runs in one "
  "of two modes. A <b>FULL</b> Agent answers the Villain's real decisions. A <b>CHEAP</b> Agent answers "
  "inside simulations, for both seats, by fast heuristics. Almost every judgment the Villain makes is "
  "<i>FULL asking what would happen if CHEAP Agents played on from here</i>, so most of what looks like "
  "a FULL mistake turns out to be a CHEAP blind spot, a Board Evaluator weight, or a Timing Tag window.")
P("Parts I and II explain the machinery: the boundary and fairness rules, the two modes and how they "
  "nest, the priority pipeline, one-step simulation, Flat Monte Carlo and the Board Evaluator. Parts III "
  "and IV go decision by decision: combat, then targets, modes, choices, card selection and mana. Part V "
  "lists every tuning knob. Part VI is the part to keep open while watching playtest games: the "
  "shortcomings, a symptom-to-cause lookup table, a debugging workflow, and a suggested upgrade order.")
P("File references look like " + agent("_choose_play") + " and are relative to "
  + ref("addons/modmox_ai/src/") + " unless a longer path is given. Words in the project's glossary keep "
  "their glossary meaning: World, Simulation Copy, Simulation Source, Board Evaluator, Combat Oracle, "
  "Timing Tag, Rollout, Repeat Plan, Payment Planner, AI Profile, AI Difficulty, AI Log, Tournament, Seed "
  "Pair, Calibration.")
box("note", "What changed since the November edition",
    "Easy is now Normal's judgment without rollouts, and a run always plays at Easy (§2.2, §20). A play and Pass are "
    "scored at the same moment, the end of the step (§6.3). The Combat Oracle expects the Hero's activated abilities, "
    "and gang blocks take as many blockers as they need (§12, §13). Mana is paid by weighing whole payments (§19). "
    "Every worth in the Board Evaluator is an AI Profile setting a Calibration can tune, but none has been "
    "changed yet (§10, §21).")
box("lever", "Tuning lever boxes", "Mark a place where one number or one rule changes behavior. Two rules hold for "
    "defaults, since saved .tres files leave out values equal to them. In " + ref_at("ai_difficulty.gd",
    "never change a default once") + " a default never changes; add a new setting instead. In "
    + ref_at("ai_profile.gd", "A default changes only") + " a default changes only through a Calibration "
    "the user accepts (engine ADR 0123), and every Villain without a value of its own follows it.")
box("warn", "Shortcoming boxes", "Mark behavior that is likely to look wrong in a playtest. Each is collected "
    "again, with its fix location, in Part VI.")

H1("2. Where the AI sits")
H2("2.1 The boundary")
P("The AI is its own addon, " + ref("addons/modmox_ai/") + ". It depends on the rules engine and the "
  "engine never references it (engine ADR 0020). Every Agent answers through one engine interface:")
code("MmAgent.answer(decision: MmPendingDecision, view: MmPlayerView, source: MmSimulationSource) -> Variant", 7.4)
P("The call is synchronous and a FULL Agent keeps nothing between decisions apart from the reason for its "
  "last answer, which is for debugging. That is why it can run on a worker thread and why it answers "
  "the same after a reload. A CHEAP Agent does remember the last priority decision it answered and the plays "
  "there that the engine rewound (" + ref_at("ai_agent.gd", "var _answered_priority:") + "), so that it does "
  "not give a cast it cannot pay for over and over. It lives only inside one play-out. The engine's "
  "<b>MmEncounterDriver</b> runs an encounter by asking each player's Agent in turn, and stops where a "
  "player has no Agent: that is how the Hero plays.")
H2("2.2 How the game builds the Villain")
P("The game makes the Villain's Agent in " + ref_at(REQUEST, "func villain_agent(") + ":")
excerpt(REQUEST, "func villain_agent(", "return AiLoggingAgent.begin(", 6.9)
P("The AI Difficulty is loaded from " + ref("content/ai/difficulty_easy|normal|hard.tres") + ". The AI "
  "Profile is the Villain's own (" + ref_at("run/villain.gd", "@export var ai_profile:") + "), or the default "
  "<b>AiProfile</b> when it has none. In a real encounter the Agent is wrapped in an <b>AiLoggingAgent</b>, which "
  "answers exactly as it does and writes the AI Log (§25.2). The Encounter Presenter runs the driver on a "
  + m("WorkerThreadPool") + " task (" + ref_at(PRESENTER, "func _think(") + "), so the screen stays live while the "
  "Villain thinks.")
box("warn", "A run always plays the Villain at Easy (Read in code)",
    m("EncounterRequest.difficulty") + " starts at “easy” (" + ref_at(REQUEST, 'var difficulty: String = "easy"')
    + ") and " + m("for_run()") + " (" + line_at(REQUEST, "static func for_run(")
    + ") never sets it. Normal and Hard are met only through the start form or " + m("--difficulty=") + ", and a "
    "playtest build's main menu has no Start Encounter. So no Villain met in a run uses Flat Monte Carlo.")
box("warn", "No Villain has its own temperament yet (Read in code)",
    "The game hands a Villain its own AI Profile, but no file in " + ref("content/villains/") + " has one. So "
    + m("plays_aggressively") + ", " + m("chance_to_attack_into_trade") + ", " + m("life_danger_threshold") + ", "
    + m("search_budget_percent") + " for a boss that thinks harder, and the rest are the defaults for every "
    "Villain. Every Villain is the same player with a different deck, until an AiProfile is set on its file.")
H2("2.3 Fairness: what the AI may see")
P("The Agent is never handed the real game state. It reads the decision's own fields and its <b>World</b>: a copy "
  "of the game in which every card its player cannot see is re-dealt at random. (It is handed its Player View too, "
  "and does not read it.) The Hero's hand and library are pooled and dealt back into the same places, and so is the "
  "Villain's own library, so zone sizes and object IDs never change. A card the Villain can see (a "
  "Known Card, a top card it may look at, the cards a look or surveil shows it) stays put, and while it searches "
  "its library that library is not re-dealt at all. The pool is sorted before it is shuffled, so two "
  "games that differ only in where hidden cards lie produce identical Worlds; a test checks this.")
P("The consequence for strength: the Villain knows what <i>could</i> be in the Hero's hand (the Hero's "
  "real deck list), never what <i>is</i>. It does not infer anything from how the Hero plays: an "
  "untapped Island held all turn does not make a counterspell more likely in its imagination.")
H2("2.4 Randomness and budgets")
B([
    "<b>The AI RNG</b> is seeded fresh for each decision from the Encounter Seed, the player and the number "
    "of decisions so far (A158). A running stream would be lost on reload, so the Villain could be reloaded "
    "until it misplayed. All of the Agent's randomness, including tie-breaks, comes from it.",
    "<b>Budgets are counts, never time</b> (A159): samples, candidates and plan lengths, and caps on the fights, "
    "groups of blockers and ways of paying it weighs (§22). The clock only produces a warning, when a decision "
    "takes longer than " + m("slow_decision_warning_ms") + " (%s ms): " % fmt(worth("slow_decision_warning_ms"))
    + agent("_warn_if_slow") + ".",
    "<b>Villains never concede</b> (A196).",
    "<b>No card-named logic and no authored hints.</b> What the AI knows about a card, such as its Timing "
    "Tag, is derived from the card's effects. A card a Mod rewrote needs no AI code.",
])

H1("3. FULL and CHEAP at a glance")
P("The FULL Agent is expensive and careful; the CHEAP Agent is fast and blunt. They are the same class "
  "with a " + m("mode") + " field (" + ref_at("ai_agent.gd", "var mode: Mode") + "), and most handlers branch "
  "on it. The reason for two modes is cost: if the Agents inside a simulation simulated too, the cost "
  "would multiply with every level (A178). So simulations are always played by CHEAP Agents.")
figure(nesting_diagram(), "Figure 1. The Villain's FULL Agent never plays on the real engine except to "
       "submit its answer. Almost every judgment is a Simulation Copy played on by two CHEAP Agents and then scored.")
H2("3.1 Who plays where", room=4)
table([
    ["Situation", "Villain seat", "Hero seat", "Where"],
    ["The real encounter", "FULL, at the chosen AI Difficulty (Easy in a run), its own Profile or the defaults", "the human",
     ref_at(REQUEST, "func villain_agent(", shown="ui/encounter/<br/>encounter_request.gd")],
    ["One-step play-out of an option", "CHEAP, Villain's Profile", "CHEAP, default Profile",
     ref_at("ai_simulation.gd", "static func score_answer(", "static func _play_out_from(")],
    ["Rollout (Flat Monte Carlo)", "CHEAP, Villain's Profile; holds lands when the option is “keep the land”", "CHEAP, default Profile",
     ref_at("ai_simulation.gd", "static func score_rollout(", "static func _roll_out_through(")],
    ["Combat Oracle reaching the blocks", "CHEAP, Villain's Profile", "CHEAP, Villain's Profile",
     ref_at("ai_combat_oracle.gd", "func _play_until_blocks(")],
    ["Combat Oracle's fight", "CHEAP play-out", "CHEAP play-out", ref_at("ai_combat_oracle.gd", "func _fought(")],
    ["Combat Oracle, the Hero answering the blocks", "CHEAP", "one activated ability, once and as a Repeat Plan, aimed at the fight",
     ref_at("ai_combat_oracle.gd", "func _answer_blocks(")],
    ["Repeat Plan: waiting for an activation to resolve", "CHEAP", "CHEAP", ref_at("ai_simulation.gd", "static func _play_until_resolved(")],
    ["Was this cast rewound?", "CHEAP, paying for it", "CHEAP", ref_at("ai_simulation.gd", "static func _was_rewound(")],
    ["“Does this mana unlock a play?” probe", "CHEAP play-out", "CHEAP play-out", agent("_mana_unlocks_a_play")],
    ["Paying mana (any mode)", "Payment Planner", "the Hero's Auto-tap uses the same planner", ref_at("ai_payment_planner.gd", "static func choose(")],
    ["Tournament and Calibration", "FULL", "FULL", ref("tools/ai/contender.gd")],
], [1.5, 1.75, 1.45, 1.8])
H2("3.2 The two modes side by side")
table([
    ["", "FULL", "CHEAP"],
    ["Purpose", "the Villain's real decisions", "every seat inside every simulation"],
    ["Priority", "filter by Timing Tag, one-step simulate each option, Repeat Plans and follow-ups, then Flat Monte Carlo "
     "(Normal and Hard)", "fixed rule: play a land; counter the top spell if the counter costs no more; else in its own main phase cast "
     "the most expensive non-trick, non-mana spell"],
    ["Activated abilities", "weighed as Repeat Plans", "<b>never</b> activated, except to pay mana. The Combat Oracle activates the "
     "Hero's for it"],
    ["Instants on the other player's turn", "whenever a tag's window is open", "<b>never</b>, except a counter"],
    ["Land play", "best land, weighed against holding it at every level", "always the best land"],
    ["Targets", "simulates each candidate (three exceptions, §15.1)", "value rules: most valuable thing it would kill, else the player"],
    ["Attacks", "attack planner over the Combat Oracle (engine combat)", "attack planner over AiQuickCombat (a formula) and a guess at who can block"],
    ["Blocks", "block planner over the Combat Oracle, with gang blocks of as many creatures as it takes", "block planner over AiQuickCombat, no gang blocks"],
    ["Other choices", "simulates most of them (one step); a color, a surveil, a discard, a mulligan and a division of damage or "
     "counters go by rule", "value rules (least valuable permanent, first mode that reaches the opponent, …)"],
    ["Cost", "about 1 s at Normal and 2.7 s at Hard for the middle priority decision when last timed; far less at Easy (§6.8)",
     "no simulation, so next to nothing"],
], [1.25, 2.6, 2.65])

H1("4. How FULL and CHEAP interact")
P("This is the most important section for understanding bad plays. The FULL Agent never reasons about "
  "a play directly. It submits the play on a Simulation Copy, lets two CHEAP Agents play on for a while, "
  "and scores where they end up. So the FULL Agent's opinion of any play is exactly as good as the "
  "CHEAP Agents' continuation of it. Whatever CHEAP cannot do, FULL cannot see being done, by the Hero "
  "<i>or</i> by the Villain itself later on. There is one exception: in the Combat Oracle's fights the Hero "
  "answers blocks with activated abilities that no CHEAP Agent would use (§13).")
H2("4.1 What CHEAP cannot do, and what FULL therefore misjudges")
table([
    ["CHEAP blind spot", "What it hides from the FULL Agent", "Code"],
    ["Never activates an ability", "In one-step play-outs and rollouts the Hero's pingers, pumps, sacrifice outlets and card-draw "
     "abilities never fire. The Villain's own never fire after the first decision either, so a creature whose worth is its "
     "ability looks like a vanilla body. Repeat Plans (§6.5) patch this for the decision in hand, and the Combat Oracle for "
     "the Hero's abilities in a fight.", agent("_cheap_priority")],
    ["Casts nothing outside its own main phase except a counter", "The Hero never casts a combat trick, and casts a flash creature "
     "or instant removal only in its own main phase. So attacks and blocks look safer than they are, and holding mana up looks "
     "worthless (except for a counter).", ref_at("ai_agent.gd", "if world.active_player_id != me or not main_phase or not world.stack.is_empty():")],
    ["Never casts a trick or a mana spell at all", "A pump in the Villain's own hand is invisible to its own attack planning.",
     ref_at("ai_agent.gd", "if AiTiming.is_trick(tag) or _adds_mana(effects):")],
    ["Greedy curve: the most expensive castable spell, one per priority", "Sequencing (two cheap spells instead of one big "
     "one, or holding a creature until after combat) is never modeled, apart from FULL's follow-ups (§6.4). A creature that "
     "wants an attack first (raid) is cast before it, so its trigger never shows.", agent("_cheap_play")],
    ["Removal only with an opposing target, aimed by value", "Fine, but CHEAP fires removal the moment it can.",
     ref_at("ai_agent.gd", "if tag == AiTiming.Tag.REMOVAL and not _has_something_to_remove(")],
    ["Combat by formula", "AiQuickCombat knows power (or toughness for damage), toughness, damage marked, first strike, "
     "double strike, deathtouch and indestructible; nothing else, battle cry and exalted included. Its guess at who can block "
     "knows flying, reach, skulk, “can't be blocked”, “can't be blocked by”, “can block only” and “can't block this turn”, "
     "not menace, protection or a lasting “can't block”.",
     ref_at("ai_quick_combat.gd", "static func duel(") + "; " + agent("_guess_blockable")],
    ["Blocks without gang blocks", "Simulated Hero blocks are simpler than a human's.", agent("_blockers")],
    ["Default Profile for the Hero seat", "The Hero is modeled as a cautious AI (no aggression, no trades into value).",
     ref_at("ai_simulation.gd", "static func _cheap_driver(")],
], [1.45, 3.4, 1.65])
box("note", "What changes a CHEAP Agent's play",
    "The CHEAP policy began as milestone 11's (A201) and has gained rules since, such as never paying its last life for a spell. "
    "Three things can also bend it in one play-out. "
    + m("holds_lands_through_turn") + " (" + ref_at("ai_agent.gd", "var holds_lands_through_turn:") + "): when the "
    "FULL Agent compares playing a land with keeping it, the “keep it” rollout tells the Villain's CHEAP Agent to play "
    "no land for the rest of the Game Turn, or it would play the same land after combat. "
    + m("_rewound_plays") + " (" + ref_at("ai_agent.gd", "var _rewound_plays:") + "): a play the engine rewound is not "
    "given again at the same decision. " + m("favored_target_ids") + " (" + ref_at("ai_agent.gd", "var favored_target_ids:")
    + "): in the Combat Oracle only, the Hero's ability is aimed at the creatures in the fight first.")
H2("4.2 Same worlds, fair comparisons")
P("Every option compared at one decision is played on a Simulation Copy made from <i>the same seed</i>: "
  "the same re-dealt Hero hand and libraries, the same Game RNG, and the same AI RNGs for the CHEAP "
  "Agents. The options differ only by the choice itself (A193). This makes comparisons low-noise, but it "
  "also means a decision is judged in very few imagined worlds:")
B([
    "One-step simulation uses " + m("one_step_samples") + " worlds, which is <b>%d</b> at every " % EASY["one_step_samples"]
    + "shipped difficulty (" + ref_at("ai_difficulty.gd", "var one_step_samples:") + "). Every other choice FULL simulates "
    "(targets, modes, searches, picks) is therefore judged in one re-dealt world.",
    "Flat Monte Carlo uses " + m("rollout_samples") + " worlds: %d at Normal, %d at Hard. " % (NORMAL["rollout_samples"], HARD["rollout_samples"])
    + "Easy, which is what a run plays, has none.",
    "The Combat Oracle uses one world per decision, and caches every fight it has run (" + ref_at("ai_combat_oracle.gd", "func fight(")
    + "). It plays a fight again for each ability the Hero could answer with, up to %d more in all." % constant("ai_combat_oracle.gd", "ANSWER_FIGHTS"),
])
H2("4.3 Why the horizon matters", room=4.2)
figure(horizon_diagram(), "Figure 2. How far each kind of look-ahead plays before the Board Evaluator scores it. The names are "
       "those of " + m("AiSimulation.Horizon") + " (" + ref_at("ai_simulation.gd", "enum Horizon {") + ").")
P("Anything whose value arrives after the horizon (mana spent now that a better spell needed in the second main "
  "phase, a creature held back, a card drawn for next turn) is invisible to one-step scoring. Only the rollouts of "
  "Normal and Hard see it, and then only through what the CHEAP Agents do with it. In a run, which plays at Easy, "
  "nothing sees it.")

# ================================================================ PART II

PART("Part II: The decision pipeline", "From the front door of answer() through the priority pipeline, "
     "Timing Tags, one-step simulation, Flat Monte Carlo and the Board Evaluator that every comparison "
     "ends in.")

H1("5. The front door")
P(agent("answer") + " " + m("answer()") + " times the decision (FULL only), and "
  + m("_answer()") + " (" + line_at("ai_agent.gd", "func _answer(") + ") resets the debugging fields, returns Pass at once when "
  "Pass is the only legal action, takes the AI RNG and World from the Simulation Source, and dispatches "
  "by decision kind. Every kind has one handler:")
FRONT_DOOR = [
    ["PriorityDecision", handler("_priority") + ", " + handler("_choose_play"), "§6: land, filter, one-step, Repeat Plans, follow-ups, Monte Carlo",
     handler("_cheap_priority")],
    ["PayManaDecision", inline("PayManaDecision") + ", the Payment Planner", "§19", "same"],
    ["ChooseTargetDecision, ChooseNewTargetDecision (a copy's)", handler("_target"), "simulate each target", handler("_cheap_target")],
    ["ChooseTargetsDecision (up to N, or one or two)", handler("_up_to_targets"), "add one at a time while it beats stopping",
     handler("_cheap_up_to_targets") + ": most valuable N"],
    ["DeclareAttackersDecision", handler("_attackers"), "attack planner + Combat Oracle", "attack planner + quick combat"],
    ["DeclareBlockersDecision", handler("_blockers"), "block planner + Oracle, gang blocks of any size", "block planner + quick combat"],
    ["DivideCombatDamageDecision", handler("_divide_damage"), "lethal to the most valuable first", "same"],
    ["DivideAmongTargetsDecision", handler("_divide_among_targets"), "one each; damage then as above, counters all to the most valuable", "same"],
    ["KeepOrMulliganDecision", handler("_keep_or_mulligan"), "land count", "same"],
    ["ChoosePlayOrDrawDecision", inline("ChoosePlayOrDrawDecision"), "Profile: play first", "same"],
    ["ChooseCardsToBottomDecision, ChooseCardsToDiscardDecision", handler("_least_useful"), "excess lands, then dearest spells", "same"],
    ["OrderTriggersDecision", handler("_order_triggers"), "simulate every order of up to 3", "the given order"],
    ["ChooseReplacementEffectDecision", handler("_choose_replacement"), "simulate each", "the first"],
    ["ChooseObjectDecision", handler("_choose_object"), "simulate each; by rule for a card given up as a cost", "own least valuable permanent; what to copy, "
     "the most valuable"],
    ["ChooseModeDecision", handler("_choose_mode") + ", " + handler("_choose_modes"), "simulate each mode, or each set of modes",
     "first mode reaching the opponent; of several, the first ones"],
    ["ChoosePermanentsDecision (costs, keeping, untapping)", handler("_choose_permanents"),
     "simulate every pick if ≤ %d; to untap, its own tapped ones" % constant("ai_agent.gd", "MOST_PICKS_SIMULATED"),
     "least valuable; to keep, the most valuable; to untap, the same as FULL"],
    ["ChoosePermanentsDecision (for a mana ability)", "Payment Planner, choose_tapped %d" % at("ai_payment_planner.gd", "static func choose_tapped("),
     "least missed", "same"],
    ["ChooseLegendToKeepDecision", handler("_choose_legend"), "simulate each", "most valuable"],
    ["ChooseCreatureTypeDecision", handler("_choose_creature_type"), "simulate best %d" % constant("ai_agent.gd", "MOST_TYPES_SIMULATED"), "best ranked"],
    ["ChooseColorDecision", handler("_their_color"), "the other player's color", "same"],
    ["ChooseOddOrEvenDecision", handler("_choose_parity"), "simulate both, CHEAP answer default", "takes more of theirs than of its own"],
    ["ChooseCardsInLibraryDecision", handler("_search"), "simulate one of each name", handler("_search_rank")],
    ["ChooseLookedAtCardsDecision", inline("ChooseLookedAtCardsDecision"), "as a search; the rest as looked at, where the card lets it order them", "as a search"],
    ["ChooseYesOrNoDecision", handler("_yes_or_no"), "simulate both, CHEAP answer default", handler("_cheap_yes_or_no")],
    ["ChooseXToPayDecision", handler("_choose_x_to_pay"), "simulate decline and each worthwhile X", "largest worthwhile X"],
    ["ChooseXDecision", inline("ChooseXDecision"), "always the most it could pay", "same"],
    ["SurveilDecision, ScryDecision, ExploreDecision", handler("_surveil"), "land-count rule", "same"],
]
covers("Decision kind", [next(line.split()[1] for line in path.read_text(encoding="utf-8").splitlines() if line.startswith("class_name "))
                         for path in sorted((REPO / RULES / "decisions").glob("*.gd")) if path.name != "mm_pending_decision.gd"],
       " ".join(row[0] for row in FRONT_DOOR))
table([["Decision", "Handler (line)", "FULL", "CHEAP"]] + FRONT_DOOR, [1.98, 1.37, 1.7, 1.45])

H1("6. Priority, step by step (FULL)")
P("Priority is where most of the Villain's visible behavior comes from and the only decision that Flat "
  "Monte Carlo touches. Figure 3 is the whole pipeline; the subsections follow its numbers.")
figure(priority_diagram(), "Figure 3. The FULL Agent's priority pipeline (" + agent("_priority", "_choose_play")
       + "). Reasons on the right are the values of " + m("explain()") + ".")
H2("6.1 Land play first")
P("If a land can be played (and the Agent is not holding lands this turn), "
  + m("_best_land()") + " (" + agent("_best_land") + ") picks one: the land making the "
  "color the hand needs most (counted by " + ref("AiPaymentPlanner.colors_needed_by_hand") + "). When one "
  "of the offered lands enters tapped, or would unless it were paid for, the ranking becomes: an untapped land whose mana "
  "lets a spell in hand be cast this turn (one that costs no life before one that does), then a land that enters tapped "
  "(its mana is not missed), then the other untapped lands. Of two as good, the one on top of the library is "
  "played, which keeps the other in hand.")
P("Every shipped level then weighs that land (" + m("weighs_land_plays") + "). "
  + m("_is_land_worth_playing()") + " (" + line_at("ai_agent.gd", "func _is_land_worth_playing(") + ") first compares land and "
  "Pass one step ahead, both at the end of the step. A land that scores at least as well is played, which is nearly always. "
  "One that scores worse (a trigger of the Villain's own deals it damage, as Ankh of Mishra's does) is, at Normal and Hard, "
  "rolled out against passing, with the land as the default, and kept back only if passing clearly wins. Easy has no "
  "rollouts, so it keeps the land back only if one step says playing it loses the encounter. The reason is "
  + m("LAND_COSTS_TOO_MUCH") + ".")
box("note", "Land always comes before spells", "The land decision happens before any spell is weighed. "
    "The Agent never asks “should I cast this first and then decide on the land”; it only learns, from one step or a "
    "rollout, that keeping the land was better.")
H2("6.2 The candidate filter")
P("Each action except Pass and land plays becomes a candidate unless it is dropped by "
  + ref("ai_agent.gd:%d–%d" % (at("ai_agent.gd", "if action is PassAction or action is PlayLandAction:"),
                                at("ai_agent.gd", "candidates.append(index)"))) + ":")
B([
    "<b>Mana abilities</b> are never candidates; mana is made while paying.",
    "<b>On top of itself</b>: an activation while the same ability of the same permanent is the top object "
    "of the stack (" + ref_at("ai_timing.gd", "static func is_on_top_of_itself(") + "). Waiting loses nothing, and one answer to "
    "the permanent then wastes one activation instead of all of them.",
    "<b>Out of window</b>: the action's Timing Tag (§7) says it is not worth looking at in this step. If nothing else is "
    "left, a held trick gives the reason " + m("WAIT_FOR_COMBAT") + ", held removal " + m("OUTSIDE_WINDOW")
    + " and anything else " + m("NOTHING_WORTH_DOING") + ".",
    "<b>Mana nothing would spend</b>: a spell or ability that only adds mana is kept only if "
    + m("_mana_unlocks_a_play()") + " (" + line_at("ai_agent.gd", "func _mana_unlocks_a_play(") + ") finds, on a Simulation Copy, "
    "a new cast or activation in its window that the decision did not offer before. (This stopped wasted Dark Rituals.)",
])
P("With no candidates left, the Agent passes.")
H2("6.3 One-step simulation of every option")
P("Pass and every candidate are scored by " + ref("_simulate_each()") + " (" + line_at("ai_agent.gd", "func _simulate_each(")
  + "), described in §8. How far each is played is set for all of them at once (" + agent("_priority_horizon") + "):")
B([
    "to the <b>end of the Game Turn</b>, if any candidate is a combat trick or evasion, or creates an “until end of turn” "
    "effect whatever its tag (Defiant Strike's +1/+0 beside its draw). A pump then beats passing only by leaving something "
    "that lasts: damage dealt, a creature killed or saved.",
    "otherwise to the <b>end of the step</b>: once the play has resolved the Villain passes until the step ends, as passing "
    "does. In combat both run on until combat is over.",
])
P("Both hold at every shipped level. Before December a play was scored before the next step's turn-based actions and Pass "
  "after them, so in the Hero's upkeep or its own end step a play that changed nothing beat Pass, and the Villain cast "
  "Whitemane Lion again and again, returning itself.")
H2("6.4 Follow-ups")
P(ref("_plan_follow_ups()") + " (" + line_at("ai_agent.gd", "func _plan_follow_ups(") + ") handles a spell that waits for another "
  "play this turn. There are three kinds:")
B([
    "its own cast trigger asks for another spell this turn, and none has been cast (Sage of the Skies): " + agent("_waits_for_another_spell") + ";",
    "its trigger asks that it be the Nth spell cast this turn, and one more first would make it so (Codespell Cleric): "
    + agent("_waits_to_be_nth_spell") + ";",
    "it enters with counters for the life gained this turn (Voracious Wurm): " + agent("_waits_for_life_gain") + ".",
])
P("For each other play it scores “that play, then this spell” on the same worlds; if a pair beats both plays alone, the "
  "first play inherits the pair's score so it goes first. A waiting spell is never the first of a pair.")
H2("6.5 Repeat Plans")
P("Because CHEAP Agents never activate abilities, one activation of a pump that needs two to win a "
  "fight would look useless. " + ref("_plan_repeats()") + " (" + line_at("ai_agent.gd", "func _plan_repeats(") + ") therefore weighs "
  "each activated ability as a Repeat Plan: the ability activated several times in a row, each after the last has "
  "resolved. How many are possible is asked of the engine on a probe copy, up to "
  + m("repeat_plan_length") + " (%d at every shipped level). " % EASY["repeat_plan_length"]
  + "Lengths 2, 4, 8 … and the longest are scored on the same worlds; a longer plan replaces the single activation only if it "
  "scores strictly better. Only the first activation is submitted, and the plan is made again, shorter, next priority.")
H2("6.6 The one-step pick")
P(ref("_best_option(options, scores, rng, 1)") + " (" + line_at("ai_agent.gd", "func _best_option(") + "): Pass is the default and a "
  "play must beat it by at least 1 point (A161). Equal best scores are broken at random with the AI RNG. At Easy this is "
  "the answer.")
H2("6.7 Flat Monte Carlo")
P("At Normal and Hard, " + ref("AiMonteCarlo.candidates()") + " picks what to roll out: the one-step "
  "pick, Pass, then the best of the rest by one-step score, up to " + m("rollout_candidates")
  + " (%d) in all. Each is rolled out in " % NORMAL["rollout_candidates"] + m("rollout_samples")
  + " worlds (%d at Normal, %d at Hard, scaled by the Profile's " % (NORMAL["rollout_samples"], HARD["rollout_samples"])
  + m("search_budget_percent") + "), all candidates of one sample sharing one seed. Totals are summed; the one-step pick is "
  "kept unless another candidate beats it by " + m("rollout_switch_margin × samples")
  + " (%d per sample) and by at least 1 (" % worth("rollout_switch_margin")
  + ref_at("ai_monte_carlo.gd", "static func choose(") + "). Details in §9.")
H2("6.8 What it costs")
table([
    ["", "Last recorded", "Notes"],
    ["Easy", "median about 13 ms", "at milestone 12 (ADR 0020), before Easy judged tricks after the turn, planned repeats and weighed lands"],
    ["Normal", "median 962 ms, slowest 3,352 ms", "30 November, 163 decisions (game ADR 0031): up to %d candidates × %d samples, about 112 ms a "
     "rollout. The slowest is over the benchmark's 2,000 ms gate" % (NORMAL["rollout_candidates"], NORMAL["rollout_samples"])],
    ["Hard", "median 2,749 ms", "the same run: up to %d candidates × %d samples" % (HARD["rollout_candidates"], HARD["rollout_samples"])],
    ["Late, crowded games", "up to about 5.7 s", "at Normal, in a 100-seed soak during milestone 13 (ADR 0020)"],
    ["A whole encounter", "about 23 s of one core", "Easy against Easy on the 12 decks in Content (ADR 0123)"],
], [1.2, 1.9, 3.4])
P("The benchmark has not been run since December's changes to the horizon, gang blocks and the Combat Oracle.", small)
story.append(Spacer(1, 6))

H1("7. Timing Tags and their windows")
P("A Timing Tag (" + ref("ai_timing.gd") + ") says <i>when</i> a play is worth looking at, never "
  "<i>whether</i> it is good: simulation decides that. Tags are derived from the effects, after each “you "
  "may”, “you may pay”, “you may [cost]” and “if” is unwrapped to what it offers (" + line_at("ai_timing.gd", "static func unwrapped(")
  + ").")
TAGS = [
    ["COUNTER", "any CounterEffect, or a spell that returns a target spell to its owner's hand (Spellscorn Coven's Take It Back)",
     "%d, %d" % (at("ai_timing.gd", "if effect is CounterEffect:"), at("ai_timing.gd", "static func returns_a_spell("))],
    ["REMOVAL", "deals damage, fights, destroys, exiles, shuffles into a library, puts -1/-1 counters, or gains control",
     str(at("ai_timing.gd", "if effect is DealDamageEffect or effect is FightEffect"))],
    ["COMBAT_TRICK", "every effect is an “until end of turn” continuous effect, prevention or regeneration; "
     "also equip offered at instant speed",
     "%d, %d" % (at("ai_timing.gd", "is_trick = false"), at("ai_timing.gd", "if activated is EquipAbility"))],
    ["EVASION", "every effect only grants abilities until end of turn (flying and the like)", str(at("ai_timing.gd", "is_evasion = false"))],
    ["SPARE_MANA", "an activated ability, not sorcery-speed, that only draws or searches into the hand (cycling, landcycling, "
     "“{5}, {T}: draw”) or only returns its own card from the graveyard to the hand; or an untagged one whose cost exerts",
     "%d, %d" % (at("ai_timing.gd", "static func _only_draws_or_searches_into_the_hand("), at("ai_timing.gd", "static func _exerts("))],
    ["AFTER_ATTACKING", "a permanent spell whose own “enters” trigger works only if you attacked this turn (raid) or an opponent lost "
     "life this turn", str(at("ai_timing.gd", "static func _enters_after_attacking("))],
    ["BEFORE_ATTACKING", "unearth", str(at("ai_timing.gd", "if activated is UnearthAbility:"))],
    ["NONE", "everything else: every other permanent spell (unless a flash permanent's own “enters” trigger is removal or a trick), "
     "and instants that only draw, gain life or return a permanent to its owner's hand",
     "%d, %d" % (at("ai_timing.gd", "static func tag_of_effects("), at("ai_timing.gd", "static func _tag_of_flash_permanent("))],
]
covers("Timing Tag", names_in_enum("ai_timing.gd", "Tag"), " ".join(row[0] for row in TAGS))
table([["Tag", "Derived from", "Line"]] + TAGS, [1.35, 4.45, 0.7])
P("A modal spell whose modes disagree gets NONE (" + line_at("ai_timing.gd", "static func tag_of_spell(") + "). "
  + ref("is_in_window()") + " (" + line_at("ai_timing.gd", "static func is_in_window(") + ") then "
  "decides, for the deciding player:")
t_rows = [
    ["When"] + ['<font size="7">%s</font>' % t for t in ("NONE", "TRICK", "EVASION", "REMOVAL", "COUNTER", "SPARE", "AFTER", "BEFORE")],
    ["The other player's spell or ability is on top of the stack", YES, YES, YES, YES, YES, YES, YES, YES],
    ["Own precombat main phase, empty stack", YES, NO, NO, YES, NO, NO, NO, YES],
    ["Own postcombat main phase, empty stack", YES, NO, NO, YES, NO, NO, YES, NO],
    ["Declare attackers step (either turn)", YES, NO, YES, NO, NO, NO, NO, NO],
    ["Declare blockers step (either turn)", YES, YES, YES, YES, NO, NO, NO, NO],
    ["Other player's end step", YES, NO, NO, YES, NO, YES, NO, NO],
    ["Any other step: upkeep, draw, beginning of combat, combat damage, own end step, the other player's main phases", YES, NO, NO, NO, NO, NO, NO, NO],
]
table(t_rows, [2.0, 0.48, 0.5, 0.6, 0.63, 0.64, 0.51, 0.52, 0.62], keep=True)
P("The engine's own legality still applies on top: a sorcery-speed play is offered only in the "
  "controller's main phase with an empty stack.", small)
story.append(Spacer(1, 6))
box("warn", "Windows that can surprise you (Read in code)",
    "<b>NONE is open everywhere.</b> An instant that only draws cards, gains life or returns a permanent to hand "
    "is weighed at every priority, including the Villain's own upkeep and the Hero's main phase. A play that changes "
    "nothing ties Pass and is held. SPARE_MANA's end-step timing applies only to activated abilities. "
    "<b>Removal is closed</b> in the Hero's beginning of combat and declare attackers step: the Villain "
    "cannot kill a would-be attacker before attacks, only an attacker once blocks are declared. "
    "<b>Everything is open</b> while any Hero object is on top of the stack, including a Hero trigger.")

H1("8. One-step simulation")
P(ref("AiSimulation.score_answer()") + " (" + ref_at("ai_simulation.gd", "static func score_answer(") + ") submits the answer (as a "
  "Repeat Plan if asked), then runs CHEAP Agents for both seats (" + ref("_play_out_from()") + ", "
  + line_at("ai_simulation.gd", "static func _play_out_from(") + ") as far as a <b>Horizon</b> says:")
table([
    ["Horizon", "Stops when", "Used for"],
    ["STEP", "the step of the decision ends; once the play has resolved the Villain keeps passing", "priority decisions and the land check"],
    ["TURN", "the Game Turn of the decision is over", "priority decisions offering a trick or an “until end of turn” play; targets of a trick, "
     "tap or untap; a “you may” that taps or untaps"],
    ["PRIORITY", "the step ends, or the Villain has priority again with an empty stack and no pending trigger",
     "every other choice: other targets, trigger orders, objects, cost picks, modes, X, searches, replacements; also the first play of a "
     "follow-up pair"],
], [0.95, 2.75, 2.8], keep=True)
P("In combat, STEP and PRIORITY both run on until combat is over, so the damage counts. Every horizon ends with the Game "
  "Turn at the latest. STEP and TURN are counted from the decision, before the answer is submitted, so a Pass that ends the "
  "step is played no further than a play.")
P("The result is scored by the Board Evaluator from the Villain's point of view. " + m("FAILED")
  + " = %s, below any real outcome, is the score of a copy that could not go on: the engine reported failure, the answer was "
  "rejected, or a cast could not be paid for and was rewound (" % fmt(constant("ai_simulation.gd", "FAILED"))
  + ref_at("ai_simulation.gd", "static func _was_rewound(") + "). A play-out stops after "
  + m("DECISION_CAP") + " = %s answers so a runaway copy always ends." % fmt(constant("ai_simulation.gd", "DECISION_CAP")))
P("Scores are summed over " + m("one_step_samples") + " worlds (%d), and the seeds are " % EASY["one_step_samples"]
  + "remembered in " + m("_world_seeds") + " so Repeat Plans and follow-ups are scored on the very same worlds.")

H1("9. Flat Monte Carlo")
P(ref("ai_monte_carlo.gd") + " compares a few candidates by rolling each out on the same re-dealt "
  "worlds (A188–A193). It runs at Normal and Hard only.")
table([
    ["Rule", "Value", "Effect"],
    ["Candidates", "pick, Pass, best others by one-step score, ≤ rollout_candidates (%d)" % NORMAL["rollout_candidates"],
     "a play the one step ranks low is never rolled out"],
    ["Horizon", "rest of the current Game Turn + ROLLOUT_EXTRA_TURNS (%d)" % constant("ai_simulation.gd", "ROLLOUT_EXTRA_TURNS"),
     "counted from the decision, so a pass that ends the turn plays no further than other options"],
    ["Cap", "ROLLOUT_DECISION_CAP = %s answers" % fmt(constant("ai_simulation.gd", "ROLLOUT_DECISION_CAP")), "stops a runaway rollout"],
    ["Samples", "rollout_samples × search_budget_percent / 100, at least 1", "%d at Normal, %d at Hard" % (NORMAL["rollout_samples"], HARD["rollout_samples"])],
    ["Shared randomness", "one seed per sample for the re-deal, Game RNG and CHEAP AI RNGs", "candidates differ only by the choice"],
    ["Scoring", "sum of Board Evaluator scores; WIN = %s" % fmt(WIN), "totals rank by wins minus losses first, then board"],
    ["Switch rule", "beat the pick by rollout_switch_margin × samples, and by ≥ 1", "a tie always keeps the one-step pick"],
    ["Land check", "the land against Pass, with Pass rolled out holding lands", "the land is the default (§6.1)"],
    ["Rewound cast", "scores FAILED", "a CHEAP Agent handed the same decision again picks another play"],
], [1.25, 2.75, 2.5])
P("Flat Monte Carlo is used <b>only</b> for priority decisions and the land check. Targets, trigger "
  "order, modes, replacement choices, searches and every other choice keep one-step simulation; attacks "
  "and blocks keep their planners (A188).")
box("note", "Measured strength (Documented)",
    "What rollouts add today is not known. In milestone 12 Normal changed the old Easy's pick in 12 of 238 benchmark decisions, and "
    "beat it only 52.5% (105–95, 95% interval 45.6–59.3%), short of the 55% gate. In 85 of 100 Seed Pairs each side won once, so "
    "seat and deck matchup decided most games. After the changes made during milestone 13 it differed in 30 of 190, nearly all by passing "
    "where Easy activated an ability, but its strength was not measured again. The 52.5% predates the horizon fix, and today's Easy no "
    "longer makes most of the plays Normal corrected.")
P("Since then a change to how the AI plays is measured in a Mirror Tournament against the AI without it, and must show no loss "
  "(engine ADR 0123, §25.4). The results so far, all at Easy (ADR 0020):")
table([
    ["Change", "Seed Pairs", "Score a game", "Verdict"],
    ["Easy as Normal's judgment without rollouts", "120", "+0.014", "no loss"],
    ["“Until end of turn” plays judged after the turn", "62", "−0.002", "no loss"],
    ["A play and Pass scored at the end of the step", "59", "+0.001", "no loss"],
    ["Gang blocks of any size", "82", "−0.001", "no loss, measured before a review changed them the same day"],
    ["The Combat Oracle expects the Hero's abilities", "stopped at 27", "none", "not decided"],
], [2.9, 0.95, 0.95, 1.7], keep=True)

H1("10. The Board Evaluator")
P(ref("ai_board_evaluator.gd") + " turns a game state into one number: the Villain's side minus the "
  "Hero's side. Every characteristic is read through " + m("characteristics_of()") + ", so "
  "pumps, granted keywords and Mods all count. It is the single place where “what is good” is defined, "
  "and every FULL comparison ends in it. Every worth but a win's is an AI Profile setting with a declared range, so a Calibration "
  "can tune it and a Villain's own Profile can change it (§21). No Calibration has been accepted yet: these are the first defaults.")
table([
    ["Item", "Worth", "Setting"],
    ["Encounter won / lost / drawn", "+%s / −%s / 0" % (fmt(WIN), fmt(WIN)), "WIN, a constant"],
    ["Each point of life", fmt(worth("life_value")), "life_value"],
    ["Land card in hand", fmt(worth("hand_card_value")), "hand_card_value"],
    ["Nonland card in hand", "%d + %d × mana value" % (worth("hand_card_value"), worth("hand_mana_value_bonus")), "and hand_mana_value_bonus"],
    ["Land on the battlefield", fmt(worth("land_value")), "land_value"],
    ["Creature", "%d + %d × combat damage it assigns + %d × toughness + %d × mana value + keywords; %d%% while summoning sick"
     % (worth("creature_base_value"), worth("creature_damage_value"), worth("creature_toughness_value"),
        worth("creature_mana_value_bonus"), worth("summoning_sick_percent")),
     "creature_base_value and the three after it, summoning_sick_percent"],
    ["Noncreature token whose every ability sacrifices it (Treasure, Clue, Map)", fmt(worth("used_up_token_value")), "used_up_token_value"],
    ["Any other noncreature permanent (artifact, enchantment, Aura, Equipment)", "%d + %d × mana value"
     % (worth("noncreature_value"), worth("noncreature_mana_value_bonus")), "noncreature_value, noncreature_mana_value_bonus"],
    ["Library, graveyard, exile, mana pool, tapped or untapped, counters (except through P/T)", "0", "none"],
], [2.45, 2.15, 1.9], keep=True)
H2("10.1 Keyword bonuses")
P("Each kind of keyword counts once per creature (a creature granted flying twice is not worth more). "
  "“P” below is the combat damage it assigns, normally its power, and “T” its toughness.")
w = worth
table([
    ["Keyword", "Bonus", "Keyword", "Bonus"],
    ["Flying", "+%d P" % w("flying_bonus_per_damage"), "Vigilance", "+%d (P + T)" % w("vigilance_bonus_per_damage_and_toughness")],
    ["Deathtouch", "+%d" % w("deathtouch_bonus"), "Trample", "+%d (P − 1)" % w("trample_bonus_per_damage_over_one")],
    ["Lifelink", "+%d + %d P" % (w("lifelink_bonus"), w("lifelink_bonus_per_damage")),
     "Menace, skulk, can't be blocked by some creatures or by more than one", "+%d P" % w("evasion_bonus_per_damage")],
    ["Double strike", "+%d + %d P" % (w("double_strike_bonus"), w("double_strike_bonus_per_damage")), "Can't be blocked", "+%d P" % w("unblockable_bonus_per_damage")],
    ["First strike", "+%d + %d P" % (w("first_strike_bonus"), w("first_strike_bonus_per_damage")), "Indestructible", "+%d" % w("indestructible_bonus")],
    ["Protection", "+%d" % w("protection_bonus"), "Defender or can't attack", "−(%d P + %d)" % (w("defender_cost_per_damage"), w("defender_cost"))],
    ["Each activated ability, cycling and equip included", "+%d" % w("activated_ability_bonus"), "Can't block", "−%d T" % w("cant_block_cost_per_toughness")],
    ["Reach, hexproof, ward, flash, doesn't untap, triggered and other static abilities", "0", "Can block only some creatures",
     "−%d T" % w("can_block_only_cost_per_toughness")],
], [2.05, 1.0, 2.35, 1.1], keep=True)
P("Haste has no bonus, but a creature with it is never summoning sick, so it counts in full the turn it arrives.", small)


def creature(power, toughness, mana_value, bonus=0):
    return w("creature_base_value") + w("creature_damage_value") * power + w("creature_toughness_value") * toughness \
        + w("creature_mana_value_bonus") * mana_value + bonus


def in_life(points):
    return "%s life" % fmt(points // w("life_value"))


def signed(points):
    return "+" + fmt(points) if points >= 0 else fmt(points)


def card(mana_value):
    return w("hand_card_value") + w("hand_mana_value_bonus") * mana_value


bears = creature(2, 2, 2)
sick_bears = bears * w("summoning_sick_percent") // 100
angel_plain = creature(4, 4, 5)
angel_flying = w("flying_bonus_per_damage") * 4
angel_vigilance = w("vigilance_bonus_per_damage_and_toughness") * 8
angel = angel_plain + angel_flying + angel_vigilance
dragon_plain = creature(5, 5, 6)
dragon_flying = w("flying_bonus_per_damage") * 5
dragon = dragon_plain + dragon_flying + w("activated_ability_bonus")
token = creature(1, 1, 0)
face = 3 * w("life_value")
cant_attack = w("defender_cost_per_damage") * 4 + w("defender_cost")
cant_block = w("cant_block_cost_per_toughness") * 4
H2("10.2 Worked numbers", room=3.4)
table([
    ["Thing", "Worth", "In life points"],
    ["Grizzly Bears (2/2, MV 2) on the battlefield", "%d + %d + %d + %d = %d (%d summoning sick)" % (
        w("creature_base_value"), 2 * w("creature_damage_value"), 2 * w("creature_toughness_value"), 2 * w("creature_mana_value_bonus"),
        bears, sick_bears), in_life(bears)],
    ["Serra Angel (4/4 flying vigilance, MV 5)", "%d + %d + %d = %d" % (angel_plain, angel_flying, angel_vigilance, angel), in_life(angel)],
    ["Shivan Dragon (5/5 flying, firebreathing, MV 6)", "%d + %d + %d = %d" % (dragon_plain, dragon_flying, w("activated_ability_bonus"), dragon), in_life(dragon)],
    ["A 1/1 token with no abilities", "%d + %d + %d = %d" % (w("creature_base_value"), w("creature_damage_value"), w("creature_toughness_value"), token), in_life(token)],
    ["Lightning Bolt in hand (MV 1)", fmt(card(1)), in_life(card(1))],
    ["Casting Bolt at the Hero's face, against Pass", "%d − %d = %s, so it is held unless it wins" % (face, card(1), fmt(face - card(1))), "none"],
    ["Casting Bolt at Grizzly Bears, against Pass", "%d − %d = %s" % (bears, card(1), signed(bears - card(1))), in_life(bears - card(1))],
    ["Casting Grizzly Bears, against Pass", "%d − %d = %s" % (sick_bears, card(2), signed(sick_bears - card(2))), in_life(sick_bears - card(2))],
    ["Cooped Up on the Hero's Serra Angel: what the Angel loses", "%d (can't attack) + %d (can't block) = %d" % (cant_attack, cant_block, cant_attack + cant_block),
     in_life(cant_attack + cant_block)],
], [2.75, 2.75, 1.0])
box("warn", "Board beats life by a wide margin (Read in code)",
    "With life at %d points and a creature at %d points before its stats, removing the smallest creature is "
    "worth more than %d life. Until a play wins the encounter outright (the WIN term), the Villain will "
    "point burn and drain at creatures, hold burn rather than aim it at the Hero's face, undervalue life gain, and treat 3 life "
    "and 20 life as equally precious per point. Life matters elsewhere only in a few rules: the block planner's danger threshold (§12), the "
    "attack planner's clocks (§11), the %d life it keeps when it pays for an untapped land (§16), and a CHEAP Agent never paying "
    "its last life." % (w("life_value"), w("creature_base_value"), w("creature_base_value") // w("life_value"),
                        constant("ai_agent.gd", "MIN_LIFE_AFTER_PAYING")))
box("warn", "What it cannot see (Read in code)",
    "Every noncreature permanent but a land or a used-up token is %d + %d × MV by default, whatever it does, so an artifact that hurts its own "
    "controller still counts as an asset, and an Aura counts once on its own and again in the creature it "
    "boosts. Beyond the keywords in §10.1, a triggered or static ability is worth 0 unless it limits attacking or blocking, and each activated "
    "ability is worth %d, whatever it does. Reach, hexproof and ward are worth nothing, and neither is being tapped or never untapping. "
    "Cards are valued by mana value alone, so drawing a land is worth %d and a 5-drop %d. Nothing values mana held open or a "
    "creature left untapped to block." % (w("noncreature_value"), w("noncreature_mana_value_bonus"), w("activated_ability_bonus"),
                                          w("hand_card_value"), card(5)))

# ================================================================ PART III

PART("Part III: Combat", "Attacks and blocks are not simulated against each other. They are heuristic "
     "planners, reimplemented from the behavior Forge is known for, whose questions about single fights are "
     "answered by the engine (FULL) or by a formula (CHEAP).")

H1("11. Attacks")
P(ref("ai_attack_planner.gd") + " " + ref("plan()") + " (" + line_at("ai_attack_planner.gd", "func plan(") + "), called from "
  + agent("_attackers") + ". A FULL Agent passes in the Combat Oracle's "
  + m("duel_among") + " and the engine's own list of who could block whom; a CHEAP Agent "
  "passes AiQuickCombat and " + m("_guess_blockable()") + ".")
H2("11.1 The order of work")
ATTACK = "ai_attack_planner.gd"
B([
    "<b>Lethal check</b> (" + line_at(ATTACK, "func _is_lethal(") + "): sort attackers by damage; give each to a blocker that can stop it, "
    "moving earlier assignments when that frees one (an exact matching). If the damage left unblocked is "
    "at least the Hero's life, attack with everything. Reason " + m("LETHAL_ATTACK") + ".",
    "<b>Aggression level</b> from the two clocks (" + line_at(ATTACK, "func _aggression(") + "), table below.",
    "<b>Each creature judged alone</b> against every creature that could block it (" + line_at(ATTACK, "func _should_attack(") + ").",
    "<b>Always attacks</b>: a creature that must attack each combat if able, and one the Villain's own delayed trigger will "
    "sacrifice before the Hero's turn, such as Harried Dronesmith's Thopter (" + line_at(ATTACK, "func _doomed_ids(") + ").",
    "<b>Battle cry</b>: while a chosen attacker has it, the rest are judged again beside the chosen, and "
    "each that clears the bar in their company joins (" + line_at(ATTACK, "func _beside_battle_cry(") + ").",
    "<b>Exalted</b> (“attacks alone”): when the Villain controls such a trigger, the chosen are judged again "
    "beside each other and the least valuable that no longer clears the bar stays home, unless it must attack ("
    + line_at(ATTACK, "func _together(") + ").",
    "<b>Hold back</b> (" + line_at(ATTACK, "func _hold_back(") + "): while the Hero's swing back could kill, keep the sturdiest (highest "
    "toughness) non-vigilant attacker home, never one that must attack or will be sacrificed first.",
])
H2("11.2 Aggression from the clocks", room=2.6)
P(m("turns_to_win") + " = ceil(Hero life ÷ total combat damage of every possible "
  "attacker); " + m("turns_to_lose") + " = ceil(Villain life ÷ total damage of the Hero's "
  "creatures that may attack at all), or 99 if that is 0. A creature with defender or “can't attack” is left out. If no "
  "creature could block at all, the level is ALL_OUT.")
table([
    ["Clocks", "Default Profile", "plays_aggressively"],
    ["win + 1 &lt; lose", "4 EXPECT_TRADES", "4 EXPECT_TRADES"],
    ["win &lt; lose", "3 GOOD_TRADES", "3 GOOD_TRADES"],
    ["win = lose", "2 SAFE", "3 GOOD_TRADES"],
    ["win &gt; lose", "1 EVASION_ONLY", "2 SAFE"],
], [2.2, 2.15, 2.15], keep=True)
H2("11.3 The bar at each level", room=2.2)
table([
    ["Level", "An attacker goes when…"],
    ["5 ALL_OUT", "always"],
    ["4 EXPECT_TRADES", "nothing can block it, or no blocker kills it, or it kills every creature that could block it"],
    ["3 GOOD_TRADES", "no blocker kills it, or every blocker that kills it dies too and is worth at least as much. When they all "
     "die but one is worth less, a chance_to_attack_into_trade %% roll decides (%d by default)" % worth("chance_to_attack_into_trade")],
    ["2 SAFE", "no blocker kills it, and it is unblockable, or would kill some blocker, or the Profile plays aggressively"],
    ["1 EVASION_ONLY", "nothing can block it"],
], [1.4, 5.1], keep=True)
box("warn", "Attack weaknesses (Read in code)",
    "The clocks count every possible attacker's damage as if all of it connected, ignoring blockers; the "
    "Hero's clock ignores evasion and summoning sickness. The clocks and the lethal check count a double striker's damage once. "
    "The lethal check takes a stopped trampler to deal nothing and one blocker to stop a creature with menace, so it misses some "
    "lethal attacks. Each attacker is judged against one blocker at a time, so double blocks against it are never foreseen, and one "
    "with menace is never dueled at all: the engine refuses the single block, so nothing seems to kill it and it seems to kill nothing. "
    "The Combat Oracle expects the Hero to answer a block with an activated ability of a permanent they control, but not with a "
    "trick from hand, and never counts the Villain's own pumps and abilities.")
box("warn", "More attack weaknesses (Read in code)",
    "Hold back sends home the highest-toughness creature first, not the one that matters least on offense, and the swing-back "
    "estimate assumes each untapped defender stops one of the biggest attackers whatever their evasion. "
    "Attack choices are never rolled out against alternatives, so Normal and Hard attack exactly as Easy does.")

BLOCK = "ai_block_planner.gd"
H1("12. Blocks")
P(ref(BLOCK) + " " + ref("plan()") + " (" + line_at(BLOCK, "func plan(") + ") blocks in rounds that grow more "
  "defensive as danger rises. <i>In danger</i> means life after combat would be at most "
  + m("life_danger_threshold") + " (%d); <i>lethal</i> means at most 0." % worth("life_danger_threshold"))
table([
    ["Round", "When", "What it does"],
    ["1", "always", "good blocks (the blocker survives, or would come back as it dies, as with undying; prefer one that kills, then "
     "the least valuable); trades where the attacker is worth strictly more; gang blocks; then chump blocks if in danger"],
    ["2", "still in danger", "start over: good blocks, trades when even or better, chump blocks (no gang blocks)"],
    ["3", "the attack would be lethal", "start over: chump blocks first, then good blocks"],
], [0.6, 1.4, 4.5], keep=True)
B([
    "<b>Gang blocks</b> (" + line_at(BLOCK, "func _gang_blocks(") + ", FULL only): on an attacker no single blocker took, groups of "
    "two, then three and so on, the least valuable blockers first. A group is worth making when the attacker dies and what is lost is "
    "worth less than it, even if every blocker dies. Of the smallest size that has one, the group that loses least is taken.",
    "<b>Their budget</b>: a group is fought on the Combat Oracle only if what its members dealt in their own duels could add up to a kill, "
    "with at most " + m("GANG_FIGHTS") + " (%s) fought and " % fmt(constant(BLOCK, "GANG_FIGHTS")) + m("GANG_GROUPS")
    + " (%s) weighed for each attacker. If the Oracle ran out of answer fights (§13), one blocker must survive. " % fmt(constant(BLOCK, "GANG_GROUPS"))
    + m("gang_blocks_as_many_as_needed") + " turned off goes back to pairs, one of which survives.",
    "<b>Chump blocks</b> (" + line_at(BLOCK, "func _chump_blocks(") + "): the least valuable free blockers on the biggest unblocked "
    "attackers, as many as each needs, until out of danger.",
    "<b>Menace</b>: an attacker needing two or more blockers is never blocked alone. It is gang blocked by at least as many as it "
    "needs. One that can't be blocked by more than one creature is never gang blocked.",
    "<b>Life after combat</b> (" + line_at(BLOCK, "func _life_after(") + ") is unblocked damage plus a trampler's damage beyond its "
    "blockers' toughness. It ignores first strike, double strike's second hit, lifelink, prevention, tricks and damage triggers.",
])
box("warn", "Block weaknesses (Read in code)",
    "Above the danger threshold the Villain never chump blocks and trades only when the attacker is worth "
    "strictly more, so it can take large hits at high life and then be one turn from dead. The danger test "
    "looks at this combat only, never next turn's clock. It counts an unblocked attacker's power as it is now, so a pump the "
    "Hero could still make, or a double striker's second hit, is not counted toward lethal. A block that only the Villain's own "
    "pump would win is missed.")

ORACLE = "ai_combat_oracle.gd"
H1("13. Combat Oracle and Quick Combat", room=2.6)
table([
    ["", "AiCombatOracle (FULL)", "AiQuickCombat (CHEAP)"],
    ["How", "runs the engine's own combat on a Simulation Copy and reads who left the battlefield", "a formula"],
    ["Knows", "everything the engine does: first strike, trample, deathtouch, protection, prevention, "
     "regeneration, triggers, static abilities", "combat damage, toughness, damage marked, first/double strike, deathtouch, indestructible"],
    ["Who could block", "the engine's DeclareBlockersDecision after the attack", "_guess_blockable: untapped, not under “can't block this "
     "turn”, flying/reach, skulk, can't be blocked, “can't be blocked by”, “can block only”"],
    ["Plays in between", "CHEAP Agents; then again with the Hero answering the blocks with each activated ability", "nothing"],
    ["World", "one seed per decision; every fight cached by attackers and blocks", "the Agent's World"],
    ["Cost", "most of an AI-vs-AI encounter's time is in its duels (ADR 0020)", "negligible"],
], [1.2, 2.8, 2.5])
P("<b>The Hero's answers.</b> A CHEAP Agent never activates an ability, so a fight it plays leaves the Hero's pump unused. With "
  + m("expects_activations_in_combat") + " (on at every level) the Oracle plays each fight again with the Hero answering the blocks "
  "(" + ref_at(ORACLE, "func fight(", "func _answer_blocks(") + "). It tries each activated ability of a permanent the Hero controls, "
  "mana abilities apart, once and as a Repeat Plan, aimed at the creatures in the fight. The outcome worst for the Villain is the answer: "
  "the creatures it loses less the Hero's, and the life it loses less theirs, at the Board Evaluator's worths ("
  + line_at(ORACLE, "func _harm(") + "). This is one ability at a time, at the Hero's first priority after blocks.")
box("warn", "The answer fights run out (Documented)",
    "At most " + m("ANSWER_FIGHTS") + " (%d) such fights are played for one decision, in the order asked. After that a fight is "
    "judged as if the Hero had no abilities, so on a crowded board the creatures judged last are judged as before "
    "December. Without the limit one attack decision took 110 s (ADR 0020)." % constant(ORACLE, "ANSWER_FIGHTS"))

H1("14. Dividing damage")
P("<b>Combat damage</b> (" + agent("_divide_damage") + "): lethal damage to each blocker, most valuable first; anything left goes to "
  "the player if the attacker may trample over, otherwise onto the most valuable blocker. Same in both modes. Reason "
  + m("KILL_MOST_VALUABLE") + ".")
P("<b>Divided among targets</b> (" + agent("_divide_among_targets") + "), as Forked Bolt's 2 damage: one to each target, as each must have. "
  "Damage is then made lethal to each creature, most valuable first. A target player counts after every creature, so what is left goes to "
  "the player, or else onto the most valuable creature, though it already has lethal damage. Counters all go onto the most valuable (reason "
  + m("MOST_VALUABLE_GETS_THE_REST") + "). Same in both modes.")

# ================================================================ PART IV

PART("Part IV: Every other decision", "Targets, modes and yes-or-no questions, choices made on "
     "resolution, card selection, and mana.")

H1("15. Targets")
H2("15.1 FULL")
P(agent("_target") + ". With one candidate there is nothing to decide. Otherwise every candidate is "
  "simulated one step and the best is taken, ties at random, with these exceptions and twists:")
B([
    "A target that puts a card from the Hero's graveyard on the <b>bottom of their library</b> is chosen by rule in both modes, since no "
    "simulation sees a graveyard. " + m("_card_they_could_use()") + " (" + line_at("ai_agent.gd", "func _card_they_could_use(")
    + ") takes a card with flashback or escape first, then the dearest creature, then the dearest card. Reason " + m("MOST_USEFUL_TO_THEM") + ".",
    "A <b>helpful Aura</b> is simulated only on the Villain's own permanents: the evaluator values the Aura "
    "and what it enchants separately, so either side would score the same. An Aura that keeps its creature from attacking, blocking or "
    "untapping, takes away its abilities, or only shrinks it, is harmful and is simulated on every candidate.",
    "A <b>tap or untap</b> often changes nothing the turn can show, so the CHEAP pick is the default and "
    "another target must beat it by 1. It is scored through the turn. “Can't block this turn” and stun counters count as a tap.",
    "A <b>trick</b>'s targets are scored after the turn is over, at every level.",
])
H2("15.2 CHEAP")
P(ref("_cheap_target()") + " (" + line_at("ai_agent.gd", "func _cheap_target(") + ") sorts by side and value:")
B([
    "<b>Harmful</b> effects go to the Hero's most valuable creature they would not be wasted on, else the Hero; <b>helpful</b> ones go "
    "to the Villain's own most valuable creature. Harmful means removal (gaining control, shuffling into a library and -1/-1 counters "
    "included), a counter, a tap, returning a spell or a permanent to its owner's hand, −N/−N or −N/−0 until end of turn, “target player "
    "sacrifices a creature”, or a harmful Aura. Each target is judged by what happens to it, and an “… instead” effect by what it would do now.",
    "<b>Wasted</b> means: a ward it cannot also pay; a target that would leave the spell's own cost unpayable; damage short of the creature's "
    "remaining toughness; −N/−N the creature would survive (at 0 toughness even an indestructible one dies); damage or “destroy” at an indestructible creature, unless the spell takes indestructible away; a tap on a "
    "tapped creature; an untap on an untapped one; a counter at something that can't be countered.",
    "A counter aims at the most expensive spell. A fight sends in the Villain's most powerful creature and aims "
    "at what that power would kill. A helpful Aura adds %s to an untapped target. " % fmt(constant("ai_agent.gd", "UNTAPPED_AURA_TARGET_BONUS"))
    + "A copy effect takes the most valuable creature on either side.",
    "With nothing worth hitting on the right side: the player on that side, then the wasted pick. Only when that side has no candidate at "
    "all does it take the first one, which is then on the wrong side, or for a return to hand its own least valuable.",
])
box("warn", "Helpful or harmful is a guess (Read in code)",
    m("AiTiming.is_harmful()") + " (" + ref_at("ai_timing.gd", "static func is_harmful(") + ") and " + m("_is_harmful_aura()") + " ("
    + agent("_is_harmful_aura") + ") read harm from what an effect does, so an effect of a new kind is taken for help until one of them knows it. "
    "FULL weighs a cast with CHEAP Agents choosing its targets, so a miss shows as a spell held, or cast on its own creature. Still taken for help: "
    "a trade such as +1/−1 (Desperate Measures), which may be meant for its own creature.")
H2("15.3 Up to N targets")
P("FULL (" + agent("_up_to_targets") + ") adds one target at a time: it simulates stopping and each "
  "possible addition, stopping is the default, and it stops when no addition beats it. For “one or two targets” it may stop only once "
  "it has the least it must choose. CHEAP (" + agent("_cheap_up_to_targets") + ") takes as many as it may of those it would aim at, "
  "most valuable first, then the player on that side. For creatures that deal damage equal to their power (Coordinated Clobbering) it takes "
  "its own strongest. It never asks whether divided damage would kill, so it spreads Forked Bolt over two creatures even when neither dies.")

H1("16. Modes, yes-or-no, and X")
table([
    ["Decision", "FULL", "CHEAP"],
    ["Mode of a modal spell or trigger", "simulate each mode", "first mode that could reach something of the Hero's; else the first"],
    ["Several modes, “Choose one or both”", "simulate every combination, most modes first", "as many as it may, the first ones"],
    ["“You may …”", "simulate both, the CHEAP answer the default (a tap or untap scored through the turn)", "harmful: yes only if it reaches the Hero's things; otherwise yes if it reaches its own or nothing"],
    ["Pay ward, or “you may pay {1}”", "simulate both, paying the default", "pay"],
    ["Pay life for a land to enter untapped", "simulate both, the CHEAP answer the default", "pay only if its mana casts a spell in hand this turn and life stays ≥ %d"
     % constant("ai_agent.gd", "MIN_LIFE_AFTER_PAYING")],
    ["Enter as a copy (Mirrormade)", "simulate both, yes the default", "yes"],
    ["“You may pay {X}”", "simulate declining and each X worth paying, the largest the default", "the largest X worth paying"],
    ["X in a cost", "always the most it could pay", "same"],
    ["A color (Feat of Resistance)", "the color of the Hero's spell or ability it answers, else the commonest among their creatures, then among their "
     "other permanents. Reason THEIR_COLOR", "same"],
    ["Odd or even (Extinction Event)", "simulate both, the CHEAP answer the default", "the one that takes more of the Hero's worth than of its own; odd on a tie"],
], [1.7, 2.45, 2.35])
P("“Worth paying” (" + ref("xs_worth_paying()") + ", " + line_at("ai_agent.gd", "static func xs_worth_paying(") + "): for a search, each X that offers cards "
  "no smaller X does; for anything else, only the most.", small)
story.append(Spacer(1, 6))

H1("17. Choices made on resolution")
table([
    ["Decision", "FULL", "CHEAP"],
    ["Choose an object (“a creature you control”)", "simulate each", "own least valuable permanent; for cards that aren't permanents, the dearest"],
    ["What to enter as a copy of", "simulate each", "the most valuable, on either side"],
    ["Exile a card from its graveyard as a cost", "least mana value, leaving for last one it could cast from there with flashback or escape", "same"],
    ["Put a card from hand on the bottom as a cost (Fire Prophecy)", "the one it would discard (§18.3)", "same"],
    ["Permanents to pay a cost or for an effect (tap, sacrifice, return to hand, remove counters)", "simulate every pick when ≤ %d combinations"
     % constant("ai_agent.gd", "MOST_PICKS_SIMULATED"), "least valuable, which puts a summoning-sick creature first; last, one that losing the counters would kill"],
    ["Keep one, sacrifice the rest", "simulate every pick when ≤ %d combinations" % constant("ai_agent.gd", "MOST_PICKS_SIMULATED"), "the most valuable"],
    ["Untap up to N", "its own tapped permanents, oldest first, as many as it may", "same"],
    ["What a mana ability taps too (Jaspera Sentinel)", "one with no {T} ability first, then the least valuable", "same"],
    ["Legend to keep", "simulate each", "most valuable (one that can attack over one that can't)"],
    ["Creature type", "simulate the best %d by count controlled, then owned" % constant("ai_agent.gd", "MOST_TYPES_SIMULATED"), "the best"],
    ["Replacement effect to apply", "simulate each", "the first"],
    ["Order of triggers", "simulate every order of up to 3", "as given"],
], [2.1, 2.1, 2.3])
box("warn", "Random tie-breaks where one step cannot tell options apart (Read in code)",
    "Many FULL choices end in " + m("_best_option(…, margin 0)") + ", which breaks equal scores "
    "at random. These choices still play out only until the stack is empty, so options that differ only later (which "
    "creature is sacrificed, which legend stays, which card goes to hand) often score the same, and the "
    "choice is a coin flip instead of the CHEAP heuristic that was written for it. See §18.1 for the clearest case.")

H1("18. Card selection")
H2("18.1 Search and look")
P(ref("_found_among()") + " (" + line_at("ai_agent.gd", "func _found_among(") + ") always takes as many cards as it may. CHEAP ranks with "
  + ref("_search_rank()") + " (" + line_at("ai_agent.gd", "func _search_rank(") + "): a basic land of the color the hand most lacks first, then other "
  "lands, then other cards by mana value, highest first. FULL simulates taking one card of each name and "
  "puts the best first; the rest follow the CHEAP rank. The cards of a look that are not taken go to the bottom in the order looked at "
  "when the card says “in any order” (Faerie Mechanist). When it says “in a random order” (Militia Bugler) the Game RNG orders them and the "
  "AI is not asked.")
box("warn", "FULL fetches a random basic land (Read in code; no test checks it)",
    "A card going to hand is worth %d if a land and %d + %d × MV otherwise, and the play-out stops as soon as "
    "the search resolves. So every basic land scores the same, and the tie is broken at random, ignoring "
    "the color ranking. Among nonland cards the highest mana value always wins, castable or not. "
    % (w("hand_card_value"), w("hand_card_value"), w("hand_mana_value_bonus"))
    + ref("test_ai_searching.gd") + " checks the color only for a CHEAP Agent; the FULL test checks the "
    "count. A fix: make the ranked first the default (margin 1) or break ties by rank.")
H2("18.2 Surveil, scry and explore")
P(ref("_surveil()") + " (" + line_at("ai_agent.gd", "func _surveil(") + "), the same in both modes, because one-step simulation sees neither the "
  "library's top nor the graveyard. From the top down, a land is kept while lands controlled and held "
  "(plus those kept above it) number fewer than " + m("SURVEIL_LANDS") + " (%d); a spell is kept " % constant("ai_agent.gd", "SURVEIL_LANDS")
  + "when it costs at most that many lands plus one. Kept lands go on top while short of lands, then the "
  "kept spells, cheapest first. The nonland card an explore shows is answered the same way.")
H2("18.3 Mulligan, bottom and discard")
B([
    "<b>Keep or mulligan</b> (" + line_at("ai_agent.gd", "func _keep_or_mulligan(") + "): always keep at %d cards or fewer; otherwise keep %d–%d lands "
    % (worth("always_keeps_at"), worth("mulligan_min_lands"), worth("mulligan_max_lands"))
    + "(tightened by one each side while a Free Mulligan remains). Colors and curve are not checked.",
    "<b>Cards to the bottom</b>: lands beyond the ideal (%d%% of the kept hand), then the most expensive " % worth("land_share_percent")
    + "spells, then the other lands.",
    "<b>Discard</b>: lands beyond max(6 − lands on the battlefield, 0), then the most expensive spells. A card put on the bottom as a "
    "cost is chosen the same way.",
])
box("warn", "It throws away its best cards first (Read in code)",
    "Both bottom and discard (" + agent("_least_useful") + ") drop the <i>most expensive</i> spells before the cheaper ones, regardless of "
    "whether they are castable soon, on color, or the deck's best card. A discard does not spare a card for its flashback or escape, "
    "nor prefer it.")

SEARCH = "ai_payment_search.gd"
PLANNER = "ai_payment_planner.gd"
H1("19. Mana")
H2("19.1 Paying")
P("The Payment Planner (" + ref_at(PLANNER, "static func choose(") + ") answers one step at a time, but each step is the first of the best "
  "<i>whole</i> payment. " + ref(SEARCH) + " groups sources that are alike, finds up to %s ways to pay in %s tries, and keeps, in this "
  "order, the ways that (%s):" % (fmt(constant(SEARCH, "MOST_WAYS")), fmt(constant(SEARCH, "MOST_TRIES")), line_at(SEARCH, "func _best_way(")))
table([
    ["Order", "Keeps the ways that…"],
    ["1", "spend the most pool mana, which empties anyway"],
    ["2", "sacrifice the fewest sources, such as a Treasure"],
    ["3", "leave the most other cards castable, each alone; then the most castable together, by number and then by mana"],
    ["4", "leave the most activated abilities payable"],
    ["5", "tap the fewest creatures, then the fewest sources with an ability costing only {T}"],
    ["6", "leave the most mana, then the most colors, then the most colors per source"],
    ["7", "tap a land before another source, and the older before the newer"],
], [0.7, 5.8], keep=True)
P("Castable cards are the hand (by any way a card is cast from there), flashback and escape cards in the graveyard, cards it may play from exile, and "
  "the library's top card while something lets it cast that. A land it could still play this turn counts as mana left. Within the "
  "payment, colored symbols are paid before generic mana, and each with pool mana before a source.")
P("When the search has no way it can weigh, " + ref("ranked()") + " (" + line_at(PLANNER, "static func ranked(") + ") ranks one action at a time "
  "and takes the best that leaves the rest payable. That happens when the only way to pay taps another creature too or costs mana itself, "
  "or when a source on offer makes two types of mana at once, makes more with one of its abilities than with another, or makes two or more "
  "mana of a color chosen among several (Black Lotus). Its tiers, cheapest to use first:")
TIERS = [
    ["_POOL_FOR_COLOR", "_SOURCE_FOR_COLOR", "pool mana / a source of a color still owed"],
    ["_POOL", None, "other pool mana"],
    ["_IMPROVISE", None, "an artifact with nothing else to do, tapped for improvise"],
    ["_LAND", None, "a land"],
    ["_OTHER_SOURCE", None, "another non-creature source"],
    ["_CREATURE", None, "a creature (left untapped it can still block), by its mana ability or for convoke"],
    ["_TAPS_ANOTHER", None, "a source whose mana ability taps another creature too (Jaspera Sentinel)"],
    ["_PAYS_LIFE", None, "a mana ability that pays life (the Confluent Mod)"],
    ["_COSTS_MANA", None, "a mana ability with mana in its cost (Prophetic Prism, the Chromatic Mod)"],
    ["_SACRIFICED", None, "a source its mana ability sacrifices, such as a Treasure"],
]
table([["Tier", "Source"]] + [[" / ".join(str(constant(PLANNER, name)) for name in row[:2] if name), row[2]] for row in TIERS], [0.7, 5.8], keep=True)
P("The Hero's Auto-tap and CHEAP Agents use the same planner, so both players pay the same way everywhere. The search took 0.41 ms a "
  "step on average when it was built, against 0.08 ms before, and chose differently in 18 of 352 steps (game ADR 0031).")
box("warn", "What paying does not weigh (Documented)",
    "Timing: a sorcery is kept castable on the Hero's turn too (" + ref_at("ai_mana_want.gd", "Timing is not weighed") + "). A spell with {X} "
    "counts as if X were 0 (" + ref_at("ai_mana_demand.gd", "{X} counts as nothing") + "). Life paid for mana is weighed only between one "
    "source's own actions.")
H2("19.2 Mana spells")
P("A spell or ability that only adds mana is a candidate only when its mana would unlock a play this "
  "step (§6.2). CHEAP Agents never cast one.")

# ================================================================ PART V

PART("Part V: The knobs", "Every setting, constant and weight that changes how the Villain plays, with "
     "its default and what it touches.")

H1("20. AI Difficulty")
P(ref("ai_difficulty.gd") + "; the shipped levels are " + ref("content/ai/difficulty_*.tres") + ". "
  "Difficulty only sets how much the AI searches; it never adds mistakes and never cheats. Easy is Normal's judgment without rollouts, "
  "and it is what a run plays (§2.2).")
DIFFICULTY_WORDS = {
    "uses_monte_carlo": "priority decisions go on to Flat Monte Carlo",
    "one_step_samples": "worlds for every one-step comparison",
    "rollout_candidates": "plays compared by rollouts",
    "rollout_samples": "worlds each candidate is rolled out in",
    "judges_tricks_after_the_turn": "with a trick on offer, score every option at end of turn",
    "repeat_plan_length": "most activations in a Repeat Plan",
    "weighs_land_plays": "weigh a land against holding it",
    "judges_until_end_of_turn_effects_after_the_turn": "the same for a play that creates an “until end of turn” effect, whatever its tag",
    "scores_plays_after_the_step": "score a play and Pass at the same moment, the end of the step",
    "gang_blocks_as_many_as_needed": "gang blocks of any size, not only pairs",
    "expects_activations_in_combat": "the Combat Oracle lets the Hero answer blocks with activated abilities",
}


def on_off(value):
    return ("on" if value else "off") if isinstance(value, bool) else fmt(value)


covers("AI Difficulty setting", DIFFICULTY, " ".join(DIFFICULTY_WORDS))
for setting in DIFFICULTY_WORDS:
    if setting not in DIFFICULTY:
        problems.append("ai_difficulty.gd: there is no setting %s." % setting)
rows = [["Setting", "Easy", "Normal", "Hard", "What it does"]]
for setting, words in DIFFICULTY_WORDS.items():
    if setting in DIFFICULTY:
        values = [on_off(found[setting]) for found in (EASY, NORMAL, HARD)]
        if setting.startswith("rollout_") and not EASY["uses_monte_carlo"]:
            values[0] = "none"
        rows.append([setting.replace("_after_the_turn", " _after_the_turn") if len(setting) > 40 else setting] + values + [words])
table(rows, [2.15, 0.5, 0.6, 0.5, 2.75])
P("The last four are on at every level. They are settings so that a Tournament can play the AI against itself without one of them (§25.4).", small)
story.append(Spacer(1, 6))
box("lever", "Cheapest strength levers",
    m("one_step_samples") + " above 1 makes every FULL choice (targets, modes, searches, "
    "picks, and which plays get rolled out) less dependent on one imagined Hero hand, at Easy too. "
    + m("rollout_candidates") + " above 4 lets plays the one step ranks low be rolled out. "
    "Both cost time roughly linearly. Add them as a new difficulty or a new setting; never change a default.")

H1("21. AI Profile")
P(ref("ai_profile.gd") + ". In the game today every Villain uses the defaults (§2.2), and the Hero's seat in play-outs and rollouts "
  "always does. A Calibration tunes each setting with a range, within that range (a weight from a quarter of its first default to four times it), and "
  + m("plays_aggressively") + ", a yes or no. It leaves alone a keyword's setting when none of its decks has that keyword. "
  "No Calibration has been accepted yet, so every default is the first one.")
PROFILE_WORDS = {
    "prefers_to_play_first": "play or draw",
    "mulligan_min_lands": "keep or mulligan",
    "mulligan_max_lands": "keep or mulligan",
    "always_keeps_at": "keep or mulligan",
    "land_share_percent": "cards to the bottom",
    "chance_to_attack_into_trade": "attack planner, GOOD_TRADES",
    "plays_aggressively": "attack planner aggression and SAFE bar",
    "life_danger_threshold": "block planner",
    "life_value": "each point of life",
    "land_value": "a land on the battlefield",
    "hand_card_value": "any card in hand",
    "hand_mana_value_bonus": "each point of a nonland card's mana value, in hand",
    "summoning_sick_percent": "the share a creature that can't attack yet is worth",
    "creature_base_value": "any creature",
    "creature_damage_value": "each point of combat damage it assigns",
    "creature_toughness_value": "each point of toughness",
    "creature_mana_value_bonus": "each point of a creature's mana value",
    "noncreature_value": "any other permanent that is not a land",
    "noncreature_mana_value_bonus": "each point of its mana value",
    "used_up_token_value": "a token used up by its own abilities (Treasure, Clue, Map)",
    "flying_bonus_per_damage": "flying",
    "deathtouch_bonus": "deathtouch",
    "lifelink_bonus": "lifelink",
    "lifelink_bonus_per_damage": "lifelink",
    "double_strike_bonus": "double strike",
    "double_strike_bonus_per_damage": "double strike",
    "first_strike_bonus": "first strike",
    "first_strike_bonus_per_damage": "first strike",
    "vigilance_bonus_per_damage_and_toughness": "vigilance",
    "trample_bonus_per_damage_over_one": "trample",
    "evasion_bonus_per_damage": "menace, skulk, can't be blocked by some or by more than one",
    "unblockable_bonus_per_damage": "can't be blocked",
    "indestructible_bonus": "indestructible",
    "protection_bonus": "protection",
    "defender_cost": "taken off for defender or “can't attack”",
    "defender_cost_per_damage": "taken off for defender or “can't attack”",
    "cant_block_cost_per_toughness": "taken off for “can't block”",
    "can_block_only_cost_per_toughness": "taken off for “can block only”",
    "activated_ability_bonus": "each activated ability of a creature, keywords such as cycling included",
    "slow_decision_warning_ms": "warning only",
    "search_budget_percent": "scales one-step and rollout samples (never below 1)",
    "rollout_switch_margin": "Flat Monte Carlo: points per sample to beat the one-step pick",
}
covers("AI Profile setting", PROFILE, " ".join(PROFILE_WORDS))
for setting in PROFILE_WORDS:
    worth(setting)


# A Calibration tunes this one too, apart from those with a range (AiProfile.calibrated_ranges()).
TUNED_SWITCH = "plays_aggressively"
at("tools/ai/calibration.gd", '= "%s"' % TUNED_SWITCH)


def profile_rows(settings_shown):
    rows = [["Setting", "Default", "Range", "Used for"]]
    for setting in settings_shown:
        default, bounds, _line = PROFILE.get(setting, (0, None, 0))
        rows.append([setting, fmt(default), "%d–%d" % bounds if bounds else "yes or no" if setting == TUNED_SWITCH else "not tuned", PROFILE_WORDS[setting]])
    return rows


words_in_order = [setting for setting in PROFILE if setting in PROFILE_WORDS]
first_weight, first_keyword, last_keyword = (words_in_order.index(name) if name in words_in_order else 0 for name in (
    "life_value", "flying_bonus_per_damage", "activated_ability_bonus"))
table(profile_rows(words_in_order[:first_weight] + words_in_order[last_keyword + 1:]), [2.65, 0.65, 0.8, 2.4])
H2("21.1 What the Board Evaluator counts")
table(profile_rows(words_in_order[first_weight:first_keyword]), [2.65, 0.65, 0.8, 2.4])
H2("21.2 Its keyword bonuses")
table(profile_rows(words_in_order[first_keyword:last_keyword + 1]), [2.65, 0.65, 0.8, 2.4])

H1("22. Constants in code")
CONSTANTS = [
    ("ai_board_evaluator.gd", "WIN", "a won encounter"),
    ("ai_simulation.gd", "FAILED", "a copy that could not go on"),
    ("ai_simulation.gd", "DECISION_CAP", "answers in one play-out"),
    ("ai_simulation.gd", "ROLLOUT_EXTRA_TURNS", "rollout horizon beyond this turn"),
    ("ai_simulation.gd", "ROLLOUT_DECISION_CAP", "answers in one rollout"),
    ("ai_agent.gd", "MOST_PICKS_SIMULATED", "cost picks simulated"),
    ("ai_agent.gd", "MOST_TYPES_SIMULATED", "creature types simulated"),
    ("ai_agent.gd", "UNTAPPED_AURA_TARGET_BONUS", "CHEAP Aura on an untapped creature"),
    ("ai_agent.gd", "FAVORED_TARGET_BONUS", "CHEAP aims at a creature in the Oracle's fight"),
    ("ai_agent.gd", "GRAVEYARD_USE_WEIGHT", "ranking a graveyard card to bottom, or its own to exile"),
    ("ai_agent.gd", "MIN_LIFE_AFTER_PAYING", "life kept when paying for an untapped land"),
    ("ai_agent.gd", "SURVEIL_LANDS", "lands wanted when surveilling, scrying or exploring"),
    ("ai_combat_oracle.gd", "KILLED", "what a duel's damage says when the attacker died"),
    ("ai_combat_oracle.gd", "ANSWER_FIGHTS", "fights replayed with the Hero's abilities, a decision"),
    ("ai_block_planner.gd", "GANG_FIGHTS", "gang blocks fought, an attacker"),
    ("ai_block_planner.gd", "GANG_GROUPS", "groups of blockers weighed, an attacker"),
    ("ai_payment_search.gd", "MOST_WAYS", "ways of paying compared"),
    ("ai_payment_search.gd", "MOST_TRIES", "steps of the search for them"),
]
table([["Constant", "Value", "File", "Meaning"]] + [
    [name, fmt(constant(file, name)), "%s:%d" % (file, at(file, "const %s:" % name)), meaning] for file, name, meaning in CONSTANTS],
    [2.2, 0.8, 1.65, 1.85])
P("Some numbers have no name, among them: 6 lands wanted when discarding; 3 triggers simulated in every order; 99 turns to lose when the "
  "other side deals no damage; the extra turn's lead it needs to expect trades (§11); 1,000 that ranks lands first in a search; 100 for each creature a "
  "payment taps; and the one land more that a kept spell may need in a surveil.", small)

# ================================================================ PART VI

PART("Part VI: Shortcomings and a field guide", "What to look for in the playtest, what usually causes "
     "it, how to pin a bad decision down, and a suggested order for what is left of the upgrade.")

H1("23. Known shortcomings")
P("Grouped by the kinds of problem you expect to see. Each names where a fix would go. The numbers are the first edition's, so a gap is "
  "a shortcoming that has been fixed; §23.7 lists those.")

EVALUATOR = "ai_board_evaluator.gd"
SIMULATION = "ai_simulation.gd"
TIMING = "ai_timing.gd"
MONTE_CARLO = "ai_monte_carlo.gd"
LOGGING = "ai_logging_agent.gd"


def issues(rows):
    table([["#", "Shortcoming", "Where", "Sure"]] + rows, [0.4, 3.6, 1.65, 0.85])


H2("23.1 Prioritization and valuation")
issues([
    ["A1", "Board dwarfs life: a creature is worth %d+ life, so burn and drain go at creatures, burn is held rather than aimed at the "
     "Hero, life gain is nearly worthless, and life has no extra weight when low." % (w("creature_base_value") // w("life_value")),
     ref_at(EVALUATOR, "func side_value("), "Read"],
    ["A2", "Mana held open and untapped blockers are worth nothing; one step never sees mana a later play "
     "needed. ADR 0020: “Not done: valuing held mana”. Paying does leave the most castable (§19.1).", ref_at(EVALUATOR, "func side_value("), "Documented"],
    ["A3", "Every noncreature permanent but a land or a used-up token is %d + %d × MV whatever it does; Auras and Equipment count twice."
     % (w("noncreature_value"), w("noncreature_mana_value_bonus")), ref_at(EVALUATOR, "func permanent_value("), "Read"],
    ["A4", "Beyond the keywords in §10.1, a triggered or static ability is worth 0 unless it limits attacking or blocking, and each activated "
     "ability a flat %d; reach, haste, hexproof and ward are worth 0." % w("activated_ability_bonus"), ref_at(EVALUATOR, "func creature_value("), "Read"],
    ["A5", "Cards are worth their mana value: a drawn land %d, a 5-drop %d. The library and graveyard are worth "
     "nothing, so self-mill, flashback and recursion are seen only through rollouts, and at Easy not at all." % (w("hand_card_value"), card(5)),
     ref_at(EVALUATOR, "func hand_card_value("), "Read"],
    ["A6", "One world for every one-step comparison at every difficulty, so the pick and the rollout shortlist "
     "rest on one imagined Hero hand.", ref_at("ai_difficulty.gd", "var one_step_samples:"), "Read"],
    ["A7", "Only %d options are rolled out: the pick, Pass and the next best by one-step score. A setup play the one step "
     "ranks low is never found." % NORMAL["rollout_candidates"], ref_at(MONTE_CARLO, "func candidates("), "Read"],
    ["A8", "The switch margin keeps the one-step pick most of the time. Normal changed 12 of the old Easy's 238 decisions in milestone 12, when "
     "it won only 52.5%, and 30 of 190 during milestone 13. Its strength has not been measured since.", ref_at(MONTE_CARLO, "func margin("), "Documented"],
    ["A9", "The rollout horizon ends after the next Game Turn: slow value is half-seen.", ref_at(SIMULATION, "const ROLLOUT_EXTRA_TURNS:"), "Documented"],
    ["A10", "No plan survives between decisions: it cannot decide to hold up a counter for the Hero's turn. The follow-ups and the "
     "AFTER_ATTACKING and BEFORE_ATTACKING tags are narrow exceptions.", "by design", "Documented"],
    ["A11", "Being tapped and never untapping are worth nothing, so for an Aura that keeps a creature tapped (Capture Sphere) every creature "
     "scores alike and FULL picks at random, its own included. A test expects the Hero's best creature, and may pass by its seed's draw.",
     agent("_target"), "Plausible"],
    ["A12", "Paying mana ignores timing (a sorcery is kept castable on the Hero's turn) and counts {X} as nothing.",
     ref_at("ai_mana_want.gd", "Timing is not weighed"), "Documented"],
])
H2("23.2 Wasted or mistimed spells and abilities", room=1.9)
issues([
    ["B1", "Untagged instants (draw, life gain, bounce) and flash creatures are weighed at every priority "
     "and cast at the first one where one step beats Pass, which can be its own upkeep or the Hero's main "
     "phase, spending mana its main phase needed. Ancestral Recall in the Blue-Red deck is one.", ref_at(TIMING, "func is_in_window("), "Read"],
    ["B3", "Removal is out of window in the Hero's beginning of combat and declare attackers step: it cannot "
     "kill a would-be attacker before attacks.", ref_at(TIMING, "func is_in_window("), "Read"],
    ["B4", "Every play is in window while any Hero object, a trigger included, is on top of the stack.",
     ref_at(TIMING, "func _opposing_object_on_top("), "Read"],
    ["B5", "Never activates on top of its own activation; an ability that wants to be stacked (one whose "
     "first resolution kills its source) will need an exception.", ref_at(TIMING, "func is_on_top_of_itself("), "Documented"],
    ["B6", "X in a cost is always the most it could pay; a smaller X that leaves mana for another spell is "
     "never weighed.", ref_at("ai_agent.gd", "if decision is ChooseXDecision:"), "Read"],
    ["B8", "CHEAP never activates abilities or casts on the other player's turn (except a counter), so "
     "rollouts undervalue any card whose worth is an ability or instant speed.", agent("_cheap_priority"), "Documented"],
    ["B9", "CHEAP counters a spell whenever its counter costs no more; FULL compares countering with passing "
     "one step ahead and cannot see the bigger spell that might come next.", agent("_cheap_counter"), "Read"],
    ["B11", "CHEAP casts a raid creature before attacking, since it does not read AFTER_ATTACKING, so no simulation shows the trigger. "
     "No deck or Pack holds one today.", agent("_cheap_play"), "Read"],
    ["B12", "CHEAP spreads divided damage over as many creatures as it may (Forked Bolt), even when that kills none of them.", agent("_cheap_up_to_targets"), "Read"],
])
H2("23.3 Combat", room=1.9)
issues([
    ["C1", "Attacks and blocks are never rolled out against alternatives; every difficulty attacks and blocks "
     "alike. ADR 0020 names rolling out the attack planner's alternatives as the likeliest next step.",
     agent("_attackers"), "Documented"],
    ["C2", "The clocks are crude (all damage connects; the Hero's evasion and summoning sickness ignored), "
     "and a behind Villain drops to EVASION_ONLY, which can stall a board.", ref_at(ATTACK, "func _aggression("), "Read"],
    ["C3", "Each attacker is judged against one blocker at a time; double blocks are never foreseen.",
     ref_at(ATTACK, "func _should_attack("), "Read"],
    ["C4", "Tricks from hand are unseen on both sides, and the Villain never attacks or blocks counting on its own pump. The Hero's activated "
     "abilities are expected since December.", ref_at(ORACLE, "func fight("), "Documented"],
    ["C5", "Hold back keeps the highest-toughness attacker home first, and the swing-back estimate ignores "
     "evasion.", ref_at(ATTACK, "func _hold_back("), "Read"],
    ["C6", "Above %d life after combat it never chumps and trades only when strictly ahead; danger is judged on "
     "this combat only." % w("life_danger_threshold"), ref_at(BLOCK, "func _in_danger("), "Read"],
    ["C7", "Life after combat ignores first strike, double strike's second hit, lifelink, prevention, triggers and a pump the Hero could still make.",
     ref_at(BLOCK, "func _life_after("), "Read"],
    ["C9", "CHEAP combat (the Hero's model) ignores trample, protection, regeneration, lifelink, menace when "
     "attacking, battle cry, exalted, and every trigger.", ref_at("ai_quick_combat.gd", "static func duel("), "Read"],
    ["C10", "A double striker's damage counts once in the clocks, the lethal check and the danger test: the Villain can miss its own lethal, "
     "or take a deadly hit for a survivable one.", ref_at(RULES + "rules/combat_procedure.gd", "func combat_damage_amount(",
                                                       shown=RULES + "<br/>rules/<br/>combat_procedure.gd"), "Read"],
    ["C11", "The lethal check takes a stopped trampler to deal nothing, and one blocker to stop a creature with menace, so it misses some lethal attacks.",
     ref_at(ATTACK, "func _is_lethal("), "Read"],
    ["C12", "A CHEAP attacker fears a creature that can't block (Rimrock Knight) as a blocker.", agent("_guess_blockable"), "Read"],
    ["C13", "An attacker with menace is never dueled, since the engine refuses a single block: when racing it attacks into a double block, "
     "otherwise it may stay home.", ref_at(ORACLE, "func _fought("), "Read"],
    ["C14", "The %d answer fights are spent in the order asked, so on a crowded board the creatures judged last are judged as if the Hero had no "
     "abilities." % constant(ORACLE, "ANSWER_FIGHTS"), ref_at(ORACLE, "const ANSWER_FIGHTS:"), "Documented"],
])
H2("23.4 Card selection", room=1.9)
issues([
    ["D1", "FULL searches tie on every basic land and pick at random; among spells the highest MV wins, "
     "castable or not.", agent("_found_among"), "Read"],
    ["D2", "Bottom and discard drop the most expensive spells first.", agent("_least_useful"), "Read"],
    ["D3", "Mulligans count lands only: no colors, no curve.", agent("_keep_or_mulligan"), "Read"],
    ["D4", "Surveil, scry and explore use fixed numbers (%d lands, MV ≤ lands + 1)." % constant("ai_agent.gd", "SURVEIL_LANDS"), agent("_surveil"), "Read"],
    ["D6", "Other FULL choices with margin 0 (objects, legends, cost picks) break ties at random rather than "
     "by their CHEAP heuristic.", agent("_best_option"), "Read"],
])
H2("23.5 Modeling the Hero", room=1.9)
issues([
    ["E1", "The Hero's hidden cards are re-dealt uniformly from the Hero's deck; nothing is inferred from "
     "their play.", ref("MmSimulationSource"), "Documented"],
    ["E2", "In every play-out and rollout the Hero is a CHEAP AI with the default Profile: no tricks, no abilities, no "
     "instant-speed removal, cautious attacks. Only the Combat Oracle gives them their abilities.", ref_at(SIMULATION, "func _cheap_driver("), "Read"],
])
H2("23.6 Plumbing", room=1.9)
issues([
    ["F1", "Every Villain in Content plays the default AiProfile, though the game would use its own; no boss thinks harder.",
     ref_at("run/villain.gd", "@export var ai_profile:"), "Read"],
    ["F3", "Late, crowded decisions can take several seconds. In the 30 November benchmark Normal's slowest took 3,352 ms, over the "
     "2,000 ms gate.", "ADR 0020, game ADR 0031", "Documented"],
    ["F4", "The benchmark has not been run since December's changes, and Normal has not been measured against today's Easy.",
     "ADR 0020", "Documented"],
    ["F5", "A run always plays at Easy, so nothing Flat Monte Carlo does is met in one.",
     ref_at(REQUEST, "static func for_run(", shown="ui/encounter/<br/>encounter_request.gd"), "Read"],
    ["F6", "No Calibration has been accepted, so every weight is still a first guess.", "ADR 0123", "Documented"],
    ["F7", "Expecting the Hero's activated abilities has no verdict: its Tournament was stopped after 27 seeds.",
     ref_at("ai_difficulty.gd", "var expects_activations_in_combat:"), "Documented"],
])
H2("23.7 Fixed since the first edition", room=1.9)
table([
    ["Was", "Now"],
    ["B2: Easy pumped and granted flying for nothing, and played every land", "Easy is Normal's judgment without rollouts (6 December)"],
    ["C8: gang blocks were pairs only", "as many blockers as it takes (14 December)"],
    ["D5: a card exiled from its graveyard for a cost was the cheapest, even one with flashback", "one it could still cast from there goes last"],
    ["F2: nothing recorded why the Villain did what it did", "every real encounter writes an AI Log (§25.2)"],
    ["A play that changed nothing beat Pass in the Hero's upkeep and its own end step, so it returned Whitemane Lion to itself again and again",
     "a play and Pass are scored at the same moment (§6.3)"],
    ["A CHEAP Agent gave a cast it could not pay for until the rollout's cap", "a rewound play is not given again there (§4.1)"],
    ["B7: gaining control, “can't block”, bounce, −N/−N, “target player sacrifices” and Auras that hold a creature back or shrink it were taken for "
     "help, so it held Unsummon and Stab and put Dead Weight on its own creature", "all read as harm and aimed at the other side (§15.2; the last four on 27 December)"],
    ["B10: “… instead” effects were not read, so it held Brimstone Volley and Voltage Surge", "read as the effect that would happen now (27 December)"],
    ["C4, in part: the Hero's activated abilities were never expected in combat", "the Combat Oracle replays each fight with them (§13)"],
    ["Paying mana planned for no second spell", "the payment that leaves the most castable is chosen (§19.1)"],
], [3.5, 3.0])

H1("24. Field guide: symptom to cause")
P("When a playtest shows one of these, start with the listed suspects. In a run the Villain plays at Easy, so leave the rollouts out of it.")
table([
    ["You see the Villain…", "First suspects", "Look at"],
    ["burn or drain a creature when the Hero is nearly dead, or hold burn", "A1", ref_at(EVALUATOR, "func side_value(")],
    ["cast a draw or life instant in its own upkeep or the Hero's main phase, then miss its main-phase play", "B1, A2", ref_at(TIMING, "func is_in_window(")],
    ["pump or grant flying for no effect", "a tag gap", ref_at(TIMING, "func tag_of_effects(")],
    ["hold a spell that would hurt the Hero, or aim one at its own creature", "a harm it does not read (§15.2)",
     ref_at(TIMING, "func is_harmful(") + ", " + ref_at(TIMING, "func unwrapped(") + ", " + agent("_is_harmful_aura")],
    ["hold removal while an attacker hits it", "B3", ref_at(TIMING, "func is_in_window(")],
    ["get blown out by a combat trick", "C4, E2", ref_at(ORACLE, "func fight(")],
    ["ignore the Hero's pump ability in its combat math", "C14 (a crowded board), C7 (an unblocked attacker)", ref_at(ORACLE, "func fight(")],
    ["never attack; the board stalls", "C2, F1 (no aggressive Villains)", ref_at(ATTACK, "func _aggression(")],
    ["miss a lethal attack, or die to a double striker", "C10, C11", ref_at(ATTACK, "func _is_lethal(") + ", " + ref_at(BLOCK, "func _life_after(")],
    ["attack and die to the swing back, or keep the wrong creature home", "C5", ref_at(ATTACK, "func _hold_back(")],
    ["take big hits at high life, then chump too late", "C6, A1", ref_at(BLOCK, "func _in_danger(")],
    ["lose a creature to a first striker or a damage trigger it could have avoided blocking", "C7", ref_at(BLOCK, "func _life_after(")],
    ["fetch the wrong basic land", "D1", agent("_found_among")],
    ["discard or bottom its best spell", "D2", agent("_least_useful")],
    ["keep a hand of the wrong colors", "D3", agent("_keep_or_mulligan")],
    ["sit on an activated ability that would win, or use one at a strange time", "B8, Repeat Plans, SPARE_MANA", agent("_plan_repeats")],
    ["counter a small spell, then have nothing for the big one", "B9, A10", agent("_cheap_counter")],
    ["tap out on the Hero's turn for something minor", "B1, B4", ref_at(TIMING, "func _opposing_object_on_top(")],
    ["make the same mistake at Normal and Easy", "C1 (combat), targets and choices are one-step only, A8", ref(MONTE_CARLO)],
    ["make a choice that looks random", "D1, D6, A11", agent("_best_option")],
    ["think for a long time late in the game", "F3", "the benchmark"],
], [2.6, 1.75, 2.15])

H1("25. Pinning a bad decision down")
H2("25.1 Reproduce it")
P("Every encounter is deterministic from its seed and its decision log, so a bad decision can be replayed "
  "exactly. Without " + m("--difficulty=") + " an encounter plays at Easy, as a run does.")
code("godot --path . -- --hero=red_green --villain=white_black --seed=7\n"
     "godot --headless --path . -s res://tools/run_log/replay.gd -- <run log>")
H2("25.2 Ask it why")
P("Every real encounter writes an <b>AI Log</b> of the Villain's answers to "
  + ref("user://ai_logs/") + " (on Linux " + ref("~/.local/share/ModMox/ai_logs/")
  + "), one file per encounter named for the time and the Encounter Seed, beside the Run Logs. "
  + m("AiLoggingAgent") + " (" + ref(LOGGING) + ") wraps the Villain's AiAgent "
  "in " + m("villain_agent()") + ", answers exactly as it does, and writes one entry per "
  "answer. A screenshot run writes none. A priority decision offering nothing but Pass and mana "
  "abilities, and every mana payment, are left out. In a playtest build, Report Dumb AI in the pause menu sends the log of the encounter "
  "being played, or of the last one played. "
  "A log starts with its Encounter Seed and how much the Villain searched, and an entry looks like this one from Normal:")
code("Game Turn 4 (its own), precombat main: player 1: priority (5 actions)\n"
     "  chose: cast 94 (Black Knight)  [ROLLOUT_SCORE, 8 rollouts]\n"
     "  options: 0: pass; 1: cast 94 (Black Knight); 2: cast 100 (Dark Ritual); ...\n"
     "  detail: 1: 309 (0W 0L), 0: 309 (0W 0L)")
P("The brackets hold the reason, then, in logs written since 27 December, how long the answer took in ms, then the rollouts played and “a Repeat Plan of N” where there were any. The options are listed for priority "
  "and single targets only, and for those the numbers in <i>detail</i> are the option numbers: one-step scores (“2: 341, 0: 330”), a Repeat Plan of four "
  "(“1 x4: 341”), a follow-up (“1 then 2: 350”), or each rollout candidate's total with wins and losses, as here. For a search, a look or a pick of "
  "permanents, each score follows the answer itself, a list of object IDs (“[41]: 352”). For an attack the detail is the aggression level, and "
  "for a mulligan the lands in hand. The reasons mean:")
REASONS = [
    ["ONLY_CHOICE", "one possible answer, or no real choice"],
    ["PLAY_LAND / LAND_COSTS_TOO_MUCH", "a land was played / kept back after rollouts, or at Easy because playing it loses"],
    ["NOTHING_WORTH_DOING", "nothing but Pass was legal or worth looking at"],
    ["WAIT_FOR_COMBAT / OUTSIDE_WINDOW", "a trick / removal was held by its Timing Tag"],
    ["SCORES_WORSE_THAN_PASS", "one step said pass (Easy, or no rollouts)"],
    ["BEST_SCORE", "one step said play (Easy, or no rollouts); at every level, also the reason for a target, a mode, a yes or no, X, a pick, "
     "a legend or a search"],
    ["ROLLOUT_SCORE", "Flat Monte Carlo decided, whether or not it kept the one-step pick"],
    ["LETHAL_ATTACK / AGGRESSION", "attacked with everything / by aggression level (detail gives it)"],
    ["LIFE_IN_DANGER / SAFE_BLOCKS", "blocked while in danger / not"],
    ["PROFILE, LAND_COUNT, PAYMENT_PLAN, KILL_MOST_VALUABLE, MOST_USEFUL_TO_THEM, MOST_VALUABLE_GETS_THE_REST, THEIR_COLOR",
     "the heuristic named decided"],
]
covers("Reason", [name for name in names_in_enum("ai_agent.gd", "Reason") if name != "NONE"], " ".join(row[0] for row in REASONS))
table([["Reason", "Means"]] + REASONS, [2.9, 3.6])
box("note", "No times in the game's logs (Read in code)",
    "The logger can write how long each answer took, and the glossary says it does, but " + m("villain_agent()") + " hands it no clock ("
    + ref_at(REQUEST, "return AiLoggingAgent.begin(") + "), so the game's own logs carry none.")
H2("25.3 Lock it in a test")
P("Write the position as an AI test, assert the answer and the reason, then fix. The helpers are "
  + ref("addons/modmox_ai/tests/support/ai_scenario.gd") + " (" + m("ask()") + ", " + m("let_answer()") + ", " + m("ready_with()") + ", "
  + m("pass_to()") + ") on top of the engine's " + ref("tests/support/scenario.gd") + ". "
  "Test a FULL Agent at the difficulty that misplayed and a CHEAP Agent where the cause is in the play-outs. An " + m("AiAgent.new()")
  + " plays at Normal, so a test of what a run does needs " + m("AiDifficulty.easy()") + ". "
  + ref("test_ai_searching.gd") + " and " + ref("test_ai_land_plays.gd") + " are good models.")
H2("25.4 Measure the change")
P("Set " + m("GODOT") + " to the Godot executable first, as in " + ref("CLAUDE.md") + ".")
code("tools/guarded.sh tools/test.sh --quick\n"
     "tools/ai/tournament.sh --a=normal --b=easy\n"
     "tools/ai/tournament.sh --a=easy --b=easy --trial=life_danger_threshold=7\n"
     "tools/ai/tournament.sh --a=easy --b=easy --b-trial=<new setting>=0 --claim=no_loss\n"
     "GUARD_SECONDS=21600 MODMOX_SOAK_SEEDS=100 MODMOX_SOAK_DIFFICULTY=normal \\\n"
     "    tools/guarded.sh tools/test.sh -gselect=test_soak\n"
     "GUARD_SECONDS=21600 MODMOX_FULL_BENCHMARK=1 tools/guarded.sh tools/test.sh -gselect=test_benchmark", 7.2)
at("tools/guarded.sh", 'GUARD_SECONDS="${GUARD_SECONDS:-600}"')  # The ten minutes in the next sentence.
P(ref("tools/guarded.sh") + " stops a command after ten minutes unless " + m("GUARD_SECONDS") + " gives it longer. A 100-seed soak at Normal "
  "takes hours, and the benchmark can pass ten minutes.")
SEQUENTIAL = "tools/ai/sequential_test.gd"
P("A <b>Tournament</b> (engine ADR 0123) plays Seed Pairs, each seed twice with the seats swapped, until a sequential test can tell a gain of %s a "
  "game from none at %d%% errors, or gives up at %s Seed Pairs. A win also earns a Speed Bonus of up to a quarter. " % (
      constant(SEQUENTIAL, "MARGIN"), round(100 * constant(SEQUENTIAL, "ERROR_RATE")), fmt(constant(SEQUENTIAL, "MOST_SEED_PAIRS")))
  + m("--trial=") + " gives the first contender AI Profile or AI Difficulty settings of its own and " + m("--b-trial=")
  + " the second, a switch as 1 or 0. " + m("--claim=no_loss") + " asks only that the first is no worse, and " + m("--pairing=cross")
  + " plays two decks instead of a Mirror Tournament's one. Its files are in " + ref(".godot/tournaments/&lt;name&gt;/") + ", and "
  + m("--name=") + " takes up a stopped one.")
P("A <b>Calibration</b> (" + ref("tools/ai/calibration.sh") + ") tunes the AI Profile's defaults in Mirror Tournaments for many hours and ends with a report "
  "and a candidate Profile, which changes nothing until the user accepts it. Both scripts run themselves under "
  + ref("tools/guarded.sh") + ", which refuses to start beside another run. The soak proves every encounter still ends and "
  "replays exactly; the benchmark guards the time budget (Normal median under 1,000 ms, slowest under 2,000 ms).")

H1("26. A suggested upgrade order")
P("My recommendation, cheapest and most visible first. ADR 0123 puts fixes to how the AI plays before a Calibration, so the first Calibration "
  "comes after the small fixes. Each step can be measured with a Mirror Tournament before the next.")
STEPS([
    "<b>Fix the coin flips</b> (D1, D6). Break FULL ties by the CHEAP heuristic, or make it the default "
    "with a margin of 1, as targets for taps already do. Small, local, testable.",
    "<b>Count combat damage right</b> (C10, C11, C12). Double strike twice, trample and menace in the lethal check, and “can't block” in CHEAP's "
    "guess at blockers.",
    "<b>Tighten the windows</b> (B1, B3). Give instants that only draw or gain life the SPARE_MANA window, "
    "and open REMOVAL in the other player's beginning of combat or declare attackers step.",
    "<b>Give life a curve</b> (A1). Weight life more as it falls (or add a term for the opponent's clock) "
    "in " + m("side_value()") + ". A Calibration can change " + m("life_value") + " but not bend it. This changes burn targets, life gain, "
    "blocks and racing all at once.",
    "<b>Measure, then calibrate</b> (F4, F6, F7). Finish the Tournament of the Hero's activated abilities, run the benchmark again, "
    "then run the first Calibration.",
    "<b>Give some Villains a temperament</b> (F1). The game reads a Villain's own AiProfile now. Bosses can search harder and aggressive decks "
    "can play aggressively, with only a value on their files.",
    "<b>Teach CHEAP a little more</b> (B8, E2). The biggest lever and the costliest: activating a "
    "non-mana ability that passes a quick test, or casting a trick in its own blocks, changes every play-out "
    "and every Oracle fight. ADR 0020 deliberately left CHEAP unchanged (A201); revisit it with the "
    "benchmark open.",
    "<b>Roll out combat</b> (C1). ADR 0020's likeliest next step: compare the attack planner's choice "
    "with a few alternatives (all in, none, the planner's minus its riskiest attacker) by rollouts. A run would not feel it at Easy.",
    "<b>Search a little wider</b> (A6, A7). More one-step samples help at Easy too; more candidates help only Normal and Hard.",
])
box("note", "Constraints to keep", "The AI must not cheat or read the real game state (ADR 0020), must hold no "
    "card-named logic, must take all randomness from the AI RNG and compare candidates on shared seeds, and "
    "must keep budgets as counts. A default in AiDifficulty never changes; add a setting. A default in AiProfile changes only through a Calibration "
    "the user accepts. A change to how the AI plays goes behind an AiDifficulty setting and is shown to be no worse in a Mirror Tournament "
    "(ADR 0123). An ADR that changes must be updated and mirrored to the Obsidian vault.")

# ================================================================ Appendix

ROLES = {
    "ai_agent.gd": "the Agent: dispatch, priority pipeline, every decision handler, both modes",
    "ai_payment_search.gd": "compares whole ways of paying and keeps the one that leaves the most castable",
    "ai_timing.gd": "Timing Tags, windows, harmful, tap and untap, effect unwrapping",
    "ai_attack_planner.gd": "attackers: lethal check, aggression, bars, battle cry, exalted, hold back",
    "ai_block_planner.gd": "blockers: good, trade, gang and chump rounds",
    "ai_payment_planner.gd": "paying mana, colors the hand needs (shared with Auto-tap)",
    "ai_combat_oracle.gd": "engine combat on copies, cached, and the Hero's activated abilities in it",
    "ai_simulation.gd": "one-step play-out, horizons, Repeat Plans, rollouts, CHEAP drivers",
    "ai_logging_agent.gd": "the AI Log: wraps the Villain's Agent and writes each answer and why",
    "ai_mana_source.gd": "one thing that could pay mana",
    "ai_board_evaluator.gd": "the score of a game state",
    "ai_mana_wants.gd": "finds what else the player could spend mana on",
    "ai_profile.gd": "temperament and evaluator weights, with the ranges a Calibration may try",
    "ai_monte_carlo.gd": "candidates, samples, totals, the switch rule",
    "ai_mana_demand.gd": "what a mana cost asks for",
    "ai_difficulty.gd": "search budgets and settings; Easy, Normal, Hard",
    "ai_mana_supply.gd": "whether some mana covers what a cost asks for",
    "ai_mana_want.gd": "one card or ability it could spend mana on",
    "ai_quick_combat.gd": "CHEAP's one-on-one fight formula",
    "ai_fight_result.gd": "what an Oracle fight did",
}
FILES = sorted((path.name for path in (REPO / SRC).glob("*.gd")), key=lambda name: -len(source_lines(name)))
covers("File", FILES, " ".join(ROLES))
for name in ROLES:
    if name not in FILES:
        problems.append("%s%s: there is no such file, and the file map still lists it." % (SRC, name))

H1("Appendix A. File map")
P("%d files and %s lines in %s, longest first, counted as this PDF was built." % (
    len(FILES), fmt(sum(len(source_lines(name)) for name in FILES)), ref(SRC)))
table([["File", "Lines", "Role"]] + [[name, fmt(len(source_lines(name))), ROLES.get(name, "")] for name in FILES] + [
    [ref("addons/modmox_rules/src/agents/"), "", "MmAgent, MmEncounterDriver, MmSimulationSource (engine side)"],
    [ref("ui/encounter/encounter_request.gd"), "", "builds the Villain's Agent"],
    [ref("ui/encounter/encounter_presenter.gd"), "", "runs it on a worker thread"],
    [ref("run/villain.gd"), "", "a Villain, with its own AI Profile if it has one"],
    [ref("content/ai/"), "", "the shipped difficulties"],
    [ref("tools/ai/"), "", "Tournaments and Calibrations"],
    [ref("addons/modmox_ai/tests/"), "", "AI tests, soak, benchmark"],
    [ref("tests/tools/ai/"), "", "tests of the Tournament and Calibration code"],
], [2.4, 0.6, 3.5])
H1("Appendix B. Decisions recorded about the AI")
P("<b>Engine ADR 0020</b> (" + ref("addons/modmox_rules/docs/adr/0020-ai-agents-read-their-view-and-look-ahead-on-simulation-copies.md")
  + ") holds the whole design and its later sections: Flat Monte Carlo and difficulty (milestone 12), "
  "activated abilities and tricks (during milestone 13), land plays (before milestone 17), Villains never "
  "conceding, a play the engine rewinds, what Easy is and the horizon a play is scored at (6 December), and gang blocks of any size and the "
  "other player's abilities in combat (14 December). Its A-numbers (A157–A202) are the assumptions referred to throughout this guide.")
P("<b>Engine ADR 0123</b> (" + ref("addons/modmox_rules/docs/adr/0123-the-ais-default-weights-are-calibrated-in-mirror-tournaments-<br/>against-the-nash-mixture-of-a-calibration-pool.md")
  + ") holds Tournaments, Seed Pairs and Calibrations. The addenda of <b>game ADR 0031</b> ("
  + ref("docs/adr/0031-the-presenter-pays-the-heros-mana-and-shows-what-it-would-tap.md") + ") hold how mana is paid. "
  "The glossary's “AI Agents” section (" + ref("addons/modmox_rules/GLOSSARY.md") + ") defines the "
  "terms, and the conventions' “The AI addon” section sets its code rules.")

# ---------------------------------------------------------------- build

if problems:
    sys.exit("The guide was not built. The source has changed under it; read the code, then correct these:\n  "
             + "\n  ".join(dict.fromkeys(problems)))
doc = Doc(str(OUT), pagesize=letter, leftMargin=inch, rightMargin=inch, topMargin=0.85 * inch, bottomMargin=0.85 * inch,
          title="How the Villain Thinks: the ModMox enemy AI", author="ModMox", subject="AI Agent guide")
doc.multiBuild(story)
print("Built", OUT)
