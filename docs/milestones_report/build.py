"""Builds docs/milestones_report/modmox_milestones.pdf, the milestone report, a page to each roadmap entry.

    python3 -I docs/milestones_report/build.py                 writes the PDF in its place in the repo
    python3 -I docs/milestones_report/build.py /path/to.pdf    writes it somewhere else

What the pages say is in content.py beside this file, with the date it was last checked. This lays it
out as HTML in .godot/milestones_report/, has headless Chromium check that nothing runs out of its
page or its box, and stops without touching the PDF if something does. It needs a headless Chromium
(Playwright's, one on PATH, or CHROMIUM=/path/to/chromium) and the Ubuntu Sans fonts.
"""
import glob
import html
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
sys.path.insert(0, str(HERE))
from content import DATE, M, SUBS, PHASES  # noqa: E402

OUT = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else HERE / "modmox_milestones.pdf"
SCRATCH = REPO / ".godot" / "milestones_report"
FONTS = (REPO / "assets" / "fonts" / "linux_libertine").as_uri()

PHASE = {k: (name, blurb) for k, name, blurb in PHASES}
PHASE_COLOR = {"engine": "#34506e", "ai": "#5d4a86", "gui": "#2c6f74", "tools": "#7d3344",
               "run": "#946417", "demo": "#56702f", "updates": "#2f6f58", "after": "#40618f",
               "between": "#6b5747", "track": "#4f5a68"}
STATUS = {
    "done": ("Complete", "#2f7d52", "#e6f3ea"),
    "built": ("Built · not marked complete", "#2a64a6", "#e4eefa"),
    "progress": ("In progress", "#b8740f", "#fcf0da"),
    "planned": ("Not started", "#7c8696", "#f1f3f6"),
    "ongoing": ("Ongoing", "#4f5a68", "#e9edf1"),
}
TAG = {
    "on demand": ("When a card needs it", "#4a5d74", "#e8edf3"),
    "unscheduled": ("No milestone yet", "#5f6773", "#eceef1"),
    "open question": ("Open question", "#6a4c93", "#efe9f7"),
    "deferred": ("Deferred", "#a2620c", "#fbefdc"),
    "user to supply": ("Art from the user", "#2c6f74", "#e3f1f1"),
    "to confirm": ("To confirm", "#2a64a6", "#e4eefa"),
    "this milestone": ("Remaining here", "#b8740f", "#fcf0da"),
    "demo updates": ("→ The demo’s updates", "#7a4f0e", "#f6ead2"),
    "card track": ("→ The card track", "#7a4f0e", "#f6ead2"),
}

NUMBERED = [m for m in M if m["num"].isdigit()]
UPDATES = [m for m in M if m["phase"] == "updates"]
BY_KEY = {m["key"]: m for m in M + SUBS}


def esc(s):
    return html.escape(s, quote=False)


def check_svg(color, size=12):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 12 12"><circle cx="6" cy="6" r="6" fill="{color}"/>'
            f'<path d="M3.2 6.2 L5.2 8.1 L8.9 4.1" stroke="#fff" stroke-width="1.6" fill="none" '
            f'stroke-linecap="round" stroke-linejoin="round"/></svg>')


def status_icon(status, size=12):
    c = STATUS[status][1]
    if status == "done":
        return check_svg(c, size)
    if status == "progress":
        return (f'<svg width="{size}" height="{size}" viewBox="0 0 12 12"><circle cx="6" cy="6" r="5.2" fill="#fff" '
                f'stroke="{c}" stroke-width="1.6"/><path d="M6 0.8 A5.2 5.2 0 0 1 6 11.2 Z" fill="{c}"/></svg>')
    if status == "ongoing":
        return (f'<svg width="{size}" height="{size}" viewBox="0 0 12 12"><circle cx="6" cy="6" r="6" fill="{c}"/>'
                f'<path d="M3 6 H8.6 M6.4 3.7 L8.8 6 L6.4 8.3" stroke="#fff" stroke-width="1.5" fill="none" '
                f'stroke-linecap="round" stroke-linejoin="round"/></svg>')
    if status == "built":
        return (f'<svg width="{size}" height="{size}" viewBox="0 0 12 12"><circle cx="6" cy="6" r="5.2" fill="#fff" '
                f'stroke="{c}" stroke-width="1.6"/><circle cx="6" cy="6" r="2.6" fill="{c}"/></svg>')
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 12 12"><circle cx="6" cy="6" r="5.2" fill="#fff" '
            f'stroke="{c}" stroke-width="1.6" stroke-dasharray="2.2 1.6"/></svg>')


def pill(status):
    label, fg, bg = STATUS[status]
    return (f'<span class="pill" style="color:{fg};background:{bg};border-color:{fg}33">'
            f'{status_icon(status, 13)}<span>{label}</span></span>')


def tag_chip(tag):
    m = re.match(r"milestone (\d+)", tag)
    if m:
        target = m.group(1)
        return f'<span class="tag tag-ms">→ Milestone {target}</span>'
    label, fg, bg = TAG[tag]
    return f'<span class="tag" style="color:{fg};background:{bg}">{label}</span>'


# ------------------------------------------------------------------ ladder strip (footer)
def ladder(current_key, sub_key=None):
    cells = []
    for m in NUMBERED[:-8] + UPDATES + NUMBERED[-8:]:  # the updates stand between 30 and 31
        _, fg, bg = STATUS[m["status"]]
        cur = " cur" if m["key"] == current_key else ""
        cur += "" if m["num"].isdigit() else " up"
        style = f"background:{bg};color:{fg};border-color:{fg}66"
        if m["status"] == "done":
            style = f"background:{fg};color:#fff;border-color:{fg}"
        cells.append(f'<span class="lc{cur}" style="{style}">{m["num"] if m["num"].isdigit() else "&nbsp;"}</span>')
    out = '<div class="ladder">' + "".join(cells) + "</div>"
    if sub_key is not None:
        subs = []
        for s in SUBS:
            _, fg, bg = STATUS[s["status"]]
            cur = " cur" if s["key"] == sub_key else ""
            style = f"background:{fg};color:#fff;border-color:{fg}" if s["status"] == "done" else \
                f"background:{bg};color:{fg};border-color:{fg}"
            subs.append(f'<span class="sc{cur}" style="{style}">{s["num"][2:]}</span>')
        out += '<div class="subladder"><span class="sublabel">13</span>' + "".join(subs) + "</div>"
    return out


# ------------------------------------------------------------------ dither art
BAYER = [[0, 32, 8, 40, 2, 34, 10, 42], [48, 16, 56, 24, 50, 18, 58, 26], [12, 44, 4, 36, 14, 46, 6, 38],
         [60, 28, 52, 20, 62, 30, 54, 22], [3, 35, 11, 43, 1, 33, 9, 41], [51, 19, 59, 27, 49, 17, 57, 25],
         [15, 47, 7, 39, 13, 45, 5, 37], [63, 31, 55, 23, 61, 29, 53, 21]]


def dither_svg(w, h, cell, color, top_density=0.0, bottom_density=1.0, opacity=1.0):
    cols, rows = w // cell, h // cell
    rects = []
    for r in range(rows):
        t = r / max(1, rows - 1)
        d = top_density + (bottom_density - top_density) * (t ** 1.4)
        c = 0
        while c < cols:
            if BAYER[r % 8][c % 8] / 64 < d:
                start = c
                while c < cols and BAYER[r % 8][c % 8] / 64 < d:
                    c += 1
                rects.append(f'<rect x="{start*cell}" y="{r*cell}" width="{(c-start)*cell}" height="{cell}"/>')
            else:
                c += 1
    return (f'<svg class="dither" width="{w}" height="{h}" viewBox="0 0 {w} {h}" shape-rendering="crispEdges">'
            f'<g fill="{color}" opacity="{opacity}">{"".join(rects)}</g></svg>')


# ------------------------------------------------------------------ cover
def cover():
    counts = {s: sum(1 for m in NUMBERED if m["status"] == s) for s in STATUS}
    total = len(NUMBERED)
    segs = []
    for m in NUMBERED:
        _, fg, _ = STATUS[m["status"]]
        cls = m["status"]
        segs.append(f'<span class="seg seg-{cls}" style="--c:{fg}" title="{m["num"]}"></span>')
    subs_done = sum(1 for s in SUBS if s["status"] == "done")
    stat = lambda n, label, status: (  # noqa: E731
        f'<div class="cstat"><div class="cnum">{n}</div><div class="clabel">{status_icon(status, 12)} {label}</div></div>')
    of_updates = {s: sum(1 for m in UPDATES if m["status"] == s) for s in STATUS}
    in_updates = (f'{of_updates["built"]} built but not marked complete, {of_updates["progress"]} in progress '
                  f'and {of_updates["planned"]} not started')
    return f"""
<section class="page cover">
  {dither_svg(816, 376, 8, "#3a4552", 0.0, 0.92)}
  <div class="cover-inner">
    <div class="eyebrow light">Development report · {DATE}</div>
    <h1 class="cover-title">ModMox</h1>
    <div class="cover-sub">Every milestone, from the rules engine to the Gallery</div>
    <p class="cover-lead">A roguelike RPG around a Magic-style rules engine, in Godot 4.7.2. This report walks the
    roadmap one entry at a time: what each one built, what it left for later, what of that has since been built,
    and whether it has been marked complete.</p>
    <div class="cstats">
      {stat(counts["done"], "marked complete", "done")}
      {stat(counts["built"], "built, not marked", "built")}
      {stat(counts["planned"], "not started", "planned")}
      <div class="cstat"><div class="cnum">{subs_done}<span class="cof">/{len(SUBS)}</span></div>
        <div class="clabel">GUI sub-milestones marked</div></div>
    </div>
    <div class="bar">{"".join(segs)}</div>
    <div class="bar-legend"><span>Milestone {NUMBERED[0]["num"]}</span><span>{total} milestones</span><span>Milestone {NUMBERED[-1]["num"]}</span></div>
    <p class="cover-updates"><b>The demo’s {len(UPDATES)} updates</b> stand between milestones 30 and 31, unnumbered:
    {in_updates}. The card track runs beside the ladder and is counted apart.</p>
  </div>
  <div class="cover-foot">Summarized from <code>addons/modmox_rules/docs/roadmap.md</code> and checked against the code,
  Content and tools in the working tree on {DATE}. “Marked complete” means the roadmap’s own ✓, which is the user’s to
  give. The roadmap numbers two milestones 16 and two milestones 18; all four appear here.</div>
</section>"""


# ------------------------------------------------------------------ flowchart
LADDERS = [
    ("The milestone ladder", "Each milestone is test-first and fully green before the next begins. Milestones 1 to the "
     "first 16 build the encounter. From the second 16 on, they build the game around it, in the order that matters "
     "most to completing a run.",
     [("engine", [["1", "2", "3", "4"], ["5", "6", "7", "8"], ["9", "10"]]),
      ("ai", [["11", "12"]]),
      ("gui", [["13"]]),
      ("tools", [["14", "15", "16i"]]),
      ("run", [["16r", "17", "18s", "18m"], ["19"]])]),
    ("The demo and after", "Milestones 20 to 30 made the first build shared with playtesters. The demo’s updates have no "
     "numbers and no fixed order, and ship in the builds between 30 and 31. The card track runs beside everything.",
     [("demo", [["20", "21", "22", "23"], ["24", "25", "26", "27"], ["28", "29", "30"]]),
      ("updates", [["u-hints", "u-spoils", "u-content", "u-look"], ["u-ai", "u-packs", "u-store", "u-select"],
                   ["u-specs", "u-patch"]]),
      ("after", [["31", "32", "33", "34"]]),
      ("between", [["35", "36", "37", "38"]]),
      ("track", [["track"]])]),
]
WIDE = ("13", "track")
UNORDERED = ("updates", "track")  # phases whose entries have no order, so no arrows join them


def flowchart(part):
    title, lead, phases = LADDERS[part]
    W = 696
    LW = 118
    X0 = LW + 10
    AREA = W - X0
    COLW = AREA / 4
    NW = COLW - 18
    NH = 52
    WIDE_H = 60
    ROWGAP = 22
    PAD = 9
    BANDGAP = 14
    y = 18 if part else 0
    bands, nodes, pos = [], [], {}
    for phase, rows in phases:
        top = y
        y += PAD
        for ri, row in enumerate(rows):
            h = WIDE_H if row[0] in WIDE else NH
            for ci, key in enumerate(row):
                m = BY_KEY[key]
                x = X0 + ci * COLW + 4
                w = AREA - 8 if key in WIDE else NW
                pos[key] = (x, y, w, h)
                nodes.append((m, x, y, w, h))
            y += h
            if ri < len(rows) - 1:
                y += ROWGAP
        y += PAD
        bands.append((phase, top, y - top, rows))
        y += BANDGAP
    H = y - BANDGAP

    # connectors
    def down(sx, sy, ex, ey):
        if abs(sx - ex) < 1:
            return f'<path d="M{sx:.1f} {sy:.1f} V{ey-3:.1f}" class="arr"/>'
        r = 7
        my = (sy + ey) / 2
        dirx = -1 if ex < sx else 1
        return (f'<path d="M{sx:.1f} {sy:.1f} V{my-r:.1f} Q{sx:.1f} {my:.1f} {sx+dirx*r:.1f} {my:.1f} '
                f'H{ex-dirx*r:.1f} Q{ex:.1f} {my:.1f} {ex:.1f} {my+r:.1f} V{ey-3:.1f}" class="arr"/>')

    paths = []
    middle = lambda key: pos[key][0] + NW / 2  # noqa: E731
    foot_of = lambda key: pos[key][1] + pos[key][3]  # noqa: E731
    order = [k for phase, rows in phases if phase not in UNORDERED for row in rows for k in row]
    for a, b in zip(order, order[1:]):
        if a == "30":  # through the updates' band, which has no order of its own
            top, height = next((t, h) for phase, t, h, _ in bands if phase == "updates")
            paths.append(down(middle(a), foot_of(a), middle(a), top))
            paths.append(down(middle(b), top + height, middle(b), pos[b][1]))
        elif abs(pos[a][1] - pos[b][1]) < 1:  # same row
            paths.append(f'<path d="M{pos[a][0]+pos[a][2]:.1f} {pos[a][1]+pos[a][3]/2:.1f} H{pos[b][0]-3:.1f}" class="arr"/>')
        else:
            paths.append(down(middle(a), foot_of(a), middle(b), pos[b][1]))
    turn = ""
    if part == 0:
        paths.append(down(middle(order[-1]), foot_of(order[-1]), middle(order[-1]), H + 22))
        turn = f'<div class="turn" style="left:{middle(order[-1])+10:.1f}px;top:{H+7}px">To milestone 20, on the next page</div>'
    else:
        paths.append(down(middle(order[0]), 0, middle(order[0]), pos[order[0]][1]))
        turn = f'<div class="turn" style="left:{middle(order[0])+10:.1f}px;top:0">From milestone 19</div>'

    band_html = []
    for phase, top, h, rows in bands:
        name, _ = PHASE[phase]
        nums = [BY_KEY[k]["num"] for row in rows for k in row]
        rng = {"updates": "Unnumbered", "track": "Outside the ladder"}.get(
            phase, f"Milestone {nums[0]}" if len(nums) == 1 else f"Milestones {nums[0]}–{nums[-1]}")
        c = PHASE_COLOR[phase]
        band_html.append(
            f'<div class="band" style="top:{top}px;height:{h}px;--pc:{c}">'
            f'<div class="band-label"><div class="band-name">{esc(name)}</div>'
            f'<div class="band-range">{rng}</div></div></div>')

    node_html = []
    for m, x, y0, w, h in nodes:
        label, fg, bg = STATUS[m["status"]]
        if m["key"] == "13":
            chips = []
            for s in SUBS:
                _, sfg, sbg = STATUS[s["status"]]
                st = (f"background:{sfg};color:#fff;border-color:{sfg}" if s["status"] == "done"
                      else f"background:#fff;color:{sfg};border-color:{sfg}")
                chips.append(f'<span class="fchip" style="{st}">{s["num"]}</span>')
            inner = (f'<div class="fn-num">13</div><div class="fn-title">The GUI'
                     f'<div class="fn-subnote">{len(SUBS)} sub-milestones, each on its own page</div></div>'
                     f'<div class="fchips">{"".join(chips)}</div>')
        elif m["key"] == "track":
            inner = (f'<div class="fn-title">{esc(m["title"])}<div class="fn-subnote">Cards and the primitives they need, '
                     f'added between milestones at any time</div></div>')
        elif m["num"].isdigit():
            inner = f'<div class="fn-num">{m["num"]}</div><div class="fn-title">{esc(m.get("short", m["title"]))}</div>'
        else:
            inner = f'<div class="fn-title">{esc(m["title"])}</div>'
        node_html.append(
            f'<div class="fnode fnode-{m["status"]}{" wide" if m["key"] in WIDE else ""}" '
            f'style="left:{x:.1f}px;top:{y0}px;width:{w:.1f}px;height:{h}px;--sc:{fg};--sb:{bg}">'
            f'{inner}<div class="fn-icon">{status_icon(m["status"], 11)}</div></div>')

    svg = (f'<svg class="flow-svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
           f'<defs><marker id="ah{part}" viewBox="0 0 8 8" refX="5" refY="4" markerWidth="7" markerHeight="7" '
           f'orient="auto-start-reverse"><path d="M0 0.6 L6.4 4 L0 7.4 Z" fill="#5b6573"/></marker></defs>'
           f'<g style="--ah:url(#ah{part})">{"".join(paths)}</g></svg>')

    shown = {BY_KEY[k]["status"] for _, rows in phases for row in rows for k in row} | {"done"}
    legend = "".join(f'<span class="leg">{status_icon(s, 12)} {STATUS[s][0]}</span>' for s in STATUS if s in shown)
    return f"""
<section class="page">
  <div class="runhead"><span>ModMox · Development milestones</span><span>Overview</span></div>
  <div class="eyebrow">The roadmap at a glance · {part + 1} of {len(LADDERS)}</div>
  <h2 class="page-title">{title}</h2>
  <p class="page-lead">{lead}</p>
  <div class="legend">{legend}</div>
  <div class="flow" style="height:{H}px">{"".join(band_html)}{svg}{turn}{"".join(node_html)}</div>
</section>"""


# ------------------------------------------------------------------ milestone pages
def meta_row(m):
    items = []
    name, _ = PHASE[m["phase"]]
    items.append(("Phase", esc(name)))
    if m.get("adrs"):
        items.append(("ADRs", esc(m["adrs"])))
    if m.get("where"):
        items.append(("Lives in", ", ".join(f"<code>{esc(w.strip())}</code>" if "/" in w or "." in w else esc(w.strip())
                                          for w in m["where"].split(","))))
    if m.get("cards"):
        items.append(("Cards", esc(m["cards"])))
    return '<div class="meta">' + "".join(
        f'<div class="mi"><div class="mk">{k}</div><div class="mv">{v}</div></div>' for k, v in items) + "</div>"


def did_list(items, status):
    icon = check_svg(STATUS["done"][1], 14) if status != "planned" else ""
    lis = "".join(f'<li><span class="li-ic">{icon}</span><span>{t}</span></li>' for t in items)
    return f'<ul class="did">{lis}</ul>'


def left_block(m):
    status = m["status"]
    if status == "planned":
        lis = "".join(
            f'<li><span class="li-ic">{status_icon("planned", 14)}</span><span>{t}</span></li>' for t, _ in m["left"])
        return f'<h3 class="sec">Planned scope</h3><ul class="did">{lis}</ul>'
    if not m["left"]:
        tail = ("What it left for later has since been done." if m["since"]
                else "Everything it set out to do is in the tree." if m["status"] == "built"
                else "Everything this milestone set out to do is done, and nothing was left for later.")
        return ('<h3 class="sec">What’s left</h3><div class="nothing">'
                f'{check_svg(STATUS["done"][1], 18)}<div><b>Nothing left.</b> {tail}</div></div>')
    rows = "".join(f'<li><span class="lt">{t}</span>{tag_chip(g)}</li>' for t, g in m["left"])
    return f'<h3 class="sec">What’s left</h3><ul class="left">{rows}</ul>'


def since_block(m):
    if not m["since"]:
        return ""
    heading = "Left for later, since done" if m["status"] != "planned" else "Already done elsewhere"
    rows = "".join(
        f'<li><span class="st">{t}</span><span class="sa">done {esc(w)}</span></li>' for t, w in m["since"])
    return f'<h3 class="sec small">{heading}</h3><ul class="since">{rows}</ul>'


def decided_block(m):
    if not m["decided"]:
        return ""
    heading = "Decided along the way"
    if m["status"] == "planned":
        carried = [t.startswith(("Carried in", "Moved here")) for t in m["decided"]]
        heading = ("From earlier milestones" if all(carried) else
                   "Carried in and already settled" if any(carried) else "Already settled")
    rows = "".join(f"<li>{t}</li>" for t in m["decided"])
    return f'<h3 class="sec small">{heading}</h3><ul class="decided">{rows}</ul>'


def did_heading(m):
    return {"done": "What it did", "built": "What it did", "progress": "Done so far",
            "ongoing": "What it has added"}.get(m["status"], "")


def milestone_page(m, page_no, sub_of=None):
    c = PHASE_COLOR[m["phase"]]
    pname, _ = PHASE[m["phase"]]
    label = {"updates": "Unnumbered", "track": "Outside the ladder"}.get(m["phase"], f"Milestone {m['num']}")
    did = ""
    if m["did"]:
        did = f'<h3 class="sec">{did_heading(m)}</h3>{did_list(m["did"], m["status"])}'
    if m["status"] == "planned" and not m.get("note"):
        m["note"] = ("Not started. As with every entry from the second milestone 16 on, its exact scope and test scenarios "
                     "are agreed with the user when it begins.")
    if m["phase"] == "updates" and m["status"] == "built" and not m.get("note"):
        m["note"] = ("Built, but not marked complete. The roadmap marks none of the demo’s updates, so whether this one "
                     "is closed is the user’s to say.")
    note = f'<div class="note">{esc(m["note"])}</div>' if m.get("note") else ""
    extra = ""
    if m["key"] == "13":
        extra = subs_table()
    numclass = "bignum word" if m["num"].isalpha() else "bignum long" if len(m["num"]) > 3 else "bignum"
    body = f"""
  <div class="mhead" style="--pc:{c}">
    <div class="{numclass}">{m["num"]}</div>
    <div class="mtitle">
      <div class="eyebrow" style="color:{c}">{label} · {esc(pname)}</div>
      <h2>{esc(m["title"])}</h2>
      {pill(m["status"])}
    </div>
  </div>
  {meta_row(m)}
  <p class="lead">{m["summary"]}</p>
  {note}
  {extra}
  {did}
  {left_block(m)}
  {decided_block(m)}
  {since_block(m)}"""
    flow = neighbors(m)
    foot = flow + ladder("13" if sub_of else m["key"], m["key"] if sub_of else ("" if m["key"] == "13" else None))
    return f"""
<section class="page mpage" style="--pc:{c}">
  <div class="runhead"><span>ModMox · Development milestones</span><span>{esc(pname)}</span></div>
  <div class="mbody">{body}</div>
  <div class="foot">{foot}<div class="pno">{page_no}</div></div>
</section>"""


SEQ = []


def neighbors(m):
    i = SEQ.index(m["key"])
    cells = []
    for j, role in ((i - 1, "Before"), (i, "This milestone" if m["num"][0].isdigit() else "This entry"), (i + 1, "After")):
        if 0 <= j < len(SEQ):
            o = BY_KEY[SEQ[j]]
            _, fg, bg = STATUS[o["status"]]
            cur = " nb-cur" if j == i else ""
            cells.append(f'<div class="nb{cur}" style="--sc:{fg};--sb:{bg}"><div class="nb-role">{role}</div>'
                         f'<div class="nb-main"><span class="nb-num">{o["num"]}</span><span class="nb-title">{esc(o["title"])}</span>'
                         f'{status_icon(o["status"], 12)}</div></div>')
        else:
            cells.append('<div class="nb nb-empty"><div class="nb-role">' + ("Start of the roadmap" if j < 0 else "End of the roadmap") + '</div></div>')
    arrows = '<div class="nb-arrow">\u2192</div>'
    return '<div class="nbrow">' + arrows.join(cells) + '</div>'


def subs_table():
    rows = []
    for s in SUBS:
        label, fg, bg = STATUS[s["status"]]
        plain = re.sub(r"<[^>]+>", "", s["summary"])
        first = plain.split(". ")[0].rstrip(".") + "."
        rows.append(
            f'<div class="subrow"><div class="subnum" style="color:{fg}">{status_icon(s["status"], 12)} {s["num"]}</div>'
            f'<div class="subtxt"><b>{esc(s["title"])}</b></div></div>')
    return f'<h3 class="sec">Sub-milestones</h3><div class="subgrid">{"".join(rows)}</div>'


def threads_page(page_no):
    groups = {}
    for m in (BY_KEY[key] for key in SEQ):
        if m["status"] == "planned" or m["key"] == "13":  # 13's one thread is on 13b's page
            continue
        for t, g in m["left"]:
            if g in ("on demand", "this milestone", "demo updates", "card track") or g.startswith("milestone"):
                continue
            lst = groups.setdefault(g, [])
            for i, (ms_, t_) in enumerate(lst):
                if t_ == t:
                    lst[i] = (ms_ + [m], t_)
                    break
            else:
                lst.append(([m], t))
    unmarked = [m["title"] for m in UPDATES if m["status"] == "built"]
    if unmarked:
        groups.setdefault("to confirm", []).append((
            [UPDATES[0]], f"Whether these updates are closed, since the roadmap marks none of them: {', '.join(unmarked[:-1])} "
                          f"and {unmarked[-1]}."))
    on_demand = sum(1 for m in M + SUBS for _, g in m["left"] if g == "on demand")
    order = ["to confirm", "deferred", "open question", "user to supply", "unscheduled"]
    blocks = []
    for g in order:
        if g not in groups:
            continue
        label, fg, bg = TAG[g]
        rows = "".join(
            f'<li><span class="tm" style="color:{PHASE_COLOR[ms_[0]["phase"]]}">{", ".join(x["num"] for x in ms_)}</span><span>{t}</span></li>'
            for ms_, t in groups[g])
        blocks.append(f'<div class="tgroup"><div class="tg-head" style="color:{fg};background:{bg}">{label}'
                      f'<span>{len(groups[g])}</span></div><ul>{rows}</ul></div>')
    return f"""
<section class="page mpage">
  <div class="runhead"><span>ModMox · Development milestones</span><span>Summary</span></div>
  <div class="mbody">
  <div class="eyebrow">Across every milestone</div>
  <h2 class="page-title">Open threads</h2>
  <p class="page-lead">Everything a started milestone left behind that no later milestone has picked up yet.
  Not listed: work already scheduled into a later milestone, the demo’s updates or the card track, and the
  {on_demand} engine mechanics that wait, by ADR 0001, until a card needs them.</p>
  <div class="threads">{"".join(blocks)}</div>
  </div>
  <div class="foot"><div class="pno">{page_no}</div></div>
</section>"""


# ------------------------------------------------------------------ CSS
CSS = f"""
@font-face {{ font-family: 'Libertine'; src: url('{FONTS}/linlibertine-regular.ttf'); font-weight: 400; }}
@font-face {{ font-family: 'Libertine'; src: url('{FONTS}/linlibertine-bold.ttf'); font-weight: 700; }}
@font-face {{ font-family: 'Libertine'; src: url('{FONTS}/linlibertine-italic.ttf'); font-style: italic; }}
@page {{ size: 8.5in 11in; margin: 0; }}
* {{ box-sizing: border-box; }}
html, body {{ margin: 0; padding: 0; }}
body {{ font-family: 'Ubuntu Sans', 'Ubuntu', 'Noto Sans', sans-serif; color: #1f2630; font-size: 11.5px;
       line-height: 1.5; -webkit-print-color-adjust: exact; print-color-adjust: exact; }}
code {{ font-family: 'Ubuntu Sans Mono', 'Ubuntu Mono', monospace; font-size: 0.92em; background: #eef0f3;
        padding: 0.5px 4px; border-radius: 3px; color: #2c3440; }}
.page {{ width: 816px; height: 1056px; position: relative; overflow: hidden; padding: 46px 60px 0;
         background: #fbfaf7; break-after: page; }}
.runhead {{ display: flex; justify-content: space-between; font-size: 8.5px; letter-spacing: 0.14em;
            text-transform: uppercase; color: #8a919b; border-bottom: 1px solid #e3e1db; padding-bottom: 7px;
            margin-bottom: 26px; }}
.eyebrow {{ font-size: 9.5px; letter-spacing: 0.16em; text-transform: uppercase; font-weight: 600; color: #7b8491; }}
.eyebrow.light {{ color: #aeb8c4; }}
h2, h3 {{ margin: 0; }}
.page-title {{ font-family: 'Libertine', serif; font-size: 34px; font-weight: 700; line-height: 1.1;
               margin: 4px 0 8px; color: #1c232c; }}
.page-lead {{ font-size: 12.5px; color: #4a5361; margin: 0 0 14px; max-width: 640px; }}

/* cover */
.cover {{ background: #20262e; color: #e9edf2; padding: 0; }}
.cover .dither {{ position: absolute; left: 0; bottom: 0; }}
.cover-inner {{ position: absolute; left: 72px; right: 72px; top: 150px; }}
.cover-title {{ font-family: 'Libertine', serif; font-weight: 700; font-size: 104px; line-height: 1;
                margin: 14px 0 8px; letter-spacing: -0.01em; color: #f4f1ea; }}
.cover-sub {{ font-family: 'Libertine', serif; font-style: italic; font-size: 25px; color: #d5b46a; margin-bottom: 26px; }}
.cover-lead {{ font-size: 13.5px; line-height: 1.6; color: #b9c2cd; max-width: 560px; margin: 0 0 40px; }}
.cstats {{ display: flex; gap: 14px; margin-bottom: 26px; }}
.cstat {{ flex: 1; background: #2a323c; border: 1px solid #3a4452; border-radius: 10px; padding: 14px 16px 12px; }}
.cnum {{ font-family: 'Libertine', serif; font-size: 40px; font-weight: 700; line-height: 1; color: #f4f1ea; }}
.cof {{ font-size: 22px; color: #8d98a6; }}
.clabel {{ font-size: 10.5px; color: #aab4c0; margin-top: 7px; display: flex; align-items: center; gap: 6px; }}
.bar {{ display: flex; gap: 3px; height: 16px; }}
.seg {{ flex: 1; border-radius: 3px; }}
.seg-done {{ background: var(--c); }}
.seg-progress, .seg-built {{ background: repeating-linear-gradient(135deg, var(--c) 0 3px, #2a323c 3px 6px); }}
.seg-planned {{ background: #2a323c; border: 1px solid #485364; }}
.bar-legend {{ display: flex; justify-content: space-between; font-size: 9.5px; color: #7f8b99; margin-top: 7px; }}
.cover-updates {{ font-size: 11px; line-height: 1.55; color: #aab4c0; margin: 16px 0 0; max-width: 620px; }}
.cover-updates b {{ color: #e9edf2; font-weight: 600; }}
.cover-foot {{ position: absolute; left: 72px; right: 72px; bottom: 44px; font-size: 9.5px; color: #aab4c0;
               background: #20262e; border: 1px solid #3a4452; border-radius: 8px; padding: 10px 14px; }}
.cover-foot code {{ background: #2e3640; color: #c9d1db; }}

/* flowchart */
.legend {{ display: flex; gap: 18px; margin: 0 0 14px; font-size: 10px; color: #4a5361; }}
.leg {{ display: inline-flex; align-items: center; gap: 6px; }}
.flow {{ position: relative; width: 696px; }}
.band {{ position: absolute; left: 0; width: 696px; border-radius: 10px;
         background: color-mix(in srgb, var(--pc) 7%, #fbfaf7);
         border: 1px solid color-mix(in srgb, var(--pc) 18%, #fbfaf7); }}
.band::before {{ content: ''; position: absolute; left: 0; top: 0; bottom: 0; width: 4px;
                 border-radius: 10px 0 0 10px; background: var(--pc); }}
.band-label {{ position: absolute; left: 16px; top: 11px; width: 96px; }}
.band-name {{ font-family: 'Libertine', serif; font-weight: 700; font-size: 14px; line-height: 1.15; color: var(--pc); }}
.band-range {{ font-size: 8.5px; color: #7b8491; margin-top: 4px; letter-spacing: 0.04em; }}
.flow-svg {{ position: absolute; left: 0; top: 0; overflow: visible; }}
.arr {{ fill: none; stroke: #5b6573; stroke-width: 1.3; marker-end: var(--ah); }}
.fnode {{ position: absolute; display: flex; align-items: center; gap: 7px; padding: 5px 16px 5px 8px;
          border-radius: 7px; background: #fff; border: 1.3px solid var(--sc);
          box-shadow: 0 1px 0 rgba(20,30,40,0.06); }}
.fnode-done {{ background: var(--sb); }}
.fnode-planned {{ border-style: dashed; border-color: #aeb5c0; }}
.fnode-progress {{ background: var(--sb); border-width: 1.6px; }}
.fn-num {{ font-family: 'Libertine', serif; font-weight: 700; font-size: 17px; min-width: 20px; text-align: center;
           color: var(--sc); line-height: 1; }}
.fnode-planned .fn-num {{ color: #7c8696; }}
.fn-title {{ font-size: 9.6px; line-height: 1.22; color: #1f2630; font-weight: 500; }}
.fnode-planned .fn-title {{ color: #4d5562; }}
.fn-icon {{ position: absolute; right: 4px; top: 4px; line-height: 0; }}
.fnode.wide {{ gap: 10px; }}
.fnode.wide .fn-title {{ font-size: 12px; font-weight: 600; min-width: 120px; }}
.fn-subnote {{ font-size: 8.5px; font-weight: 400; color: #5c6572; margin-top: 2px; }}
.turn {{ position: absolute; font-size: 8.5px; color: #7b8491; letter-spacing: 0.04em; }}
.fnode-ongoing {{ background: var(--sb); }}
.fchips {{ display: flex; flex-wrap: wrap; gap: 4px; margin-left: auto; margin-right: 6px; max-width: 360px;
           justify-content: flex-end; }}
.fchip {{ font-size: 8.5px; font-weight: 600; border: 1px solid; border-radius: 4px; padding: 1px 5px; }}

/* milestone pages */
.mpage {{ display: flex; flex-direction: column; }}
.mpage::before {{ content: ''; position: absolute; left: 0; top: 0; bottom: 0; width: 6px; background: var(--pc, #8a919b); }}
.mbody {{ flex: 1; min-height: 0; overflow: hidden; }}
.mhead {{ display: flex; align-items: center; gap: 22px; margin-bottom: 16px; }}
.bignum {{ font-family: 'Libertine', serif; font-weight: 700; font-size: 92px; line-height: 0.85;
           color: var(--pc); min-width: 110px; letter-spacing: -0.02em; }}
.bignum.long {{ font-size: 64px; min-width: 150px; }}
.bignum.word {{ font-size: 46px; line-height: 1; }}
.bignum {{ white-space: nowrap; }}
.mtitle h2 {{ font-family: 'Libertine', serif; font-size: 31px; font-weight: 700; line-height: 1.08;
              color: #1c232c; margin: 4px 0 9px; }}
.pill {{ display: inline-flex; align-items: center; gap: 6px; font-size: 10.5px; font-weight: 600;
         padding: 3px 10px 3px 6px; border-radius: 999px; border: 1px solid; }}
.meta {{ display: flex; flex-wrap: wrap; gap: 0; border-top: 1px solid #e3e1db; border-bottom: 1px solid #e3e1db;
         margin-bottom: 16px; }}
.meta {{ column-gap: 34px; }}
.mi {{ padding: 8px 0; }}
.mk {{ font-size: 8.5px; letter-spacing: 0.14em; text-transform: uppercase; color: #8a919b; font-weight: 600; }}
.mv {{ font-size: 10.5px; color: #2c3440; margin-top: 1px; }}
.lead {{ font-family: 'Libertine', serif; font-size: 18px; line-height: 1.45; color: #2a313b; margin: 0 0 14px; }}
.note {{ font-size: 10.5px; color: #6a5a2e; background: #f8f0dc; border-left: 3px solid #d5b46a;
         padding: 6px 10px; border-radius: 0 6px 6px 0; margin: -4px 0 14px; }}
h3.sec {{ font-size: 10px; letter-spacing: 0.16em; text-transform: uppercase; color: var(--pc, #5b6573);
          font-weight: 700; margin: 16px 0 8px; display: flex; align-items: center; gap: 10px; }}
h3.sec::after {{ content: ''; flex: 1; height: 1px; background: #e3e1db; }}
h3.sec.small {{ color: #7b8491; font-size: 9px; }}
ul {{ list-style: none; margin: 0; padding: 0; }}
ul.did li {{ display: flex; gap: 10px; align-items: flex-start; padding: 4.5px 0; font-size: 12.6px; }}
.li-ic {{ line-height: 0; padding-top: 2px; flex: none; }}
ul.left li {{ display: flex; gap: 12px; align-items: center; justify-content: space-between; padding: 7px 11px;
              background: #fff; border: 1px solid #e6e3dc; border-radius: 7px; margin-bottom: 5px; font-size: 12.2px; }}
.lt {{ flex: 1; }}
.tag {{ flex: none; font-size: 9px; font-weight: 700; letter-spacing: 0.03em; padding: 2px 8px; border-radius: 999px;
        white-space: nowrap; }}
.tag-ms {{ color: #7a4f0e; background: #f6ead2; }}
.nothing {{ display: flex; gap: 10px; align-items: center; background: #e9f4ed; border: 1px solid #c6e2d0;
            color: #24573b; border-radius: 8px; padding: 11px 14px; font-size: 11.8px; }}
.nothing svg {{ flex: none; }}
ul.since li {{ display: flex; justify-content: space-between; gap: 12px; padding: 3px 0; font-size: 10.8px;
               color: #5c6572; border-bottom: 1px dotted #dcd9d2; }}
.st {{ text-decoration: line-through; text-decoration-color: #b9bec6; }}
.sa {{ color: #2f7d52; font-weight: 600; white-space: nowrap; }}
ul.decided li {{ font-size: 11px; padding: 3px 0 3px 14px; position: relative; color: #3a424e; }}
ul.decided li::before {{ content: ''; position: absolute; left: 2px; top: 10px; width: 5px; height: 5px;
                         border-radius: 50%; background: #c2b48a; }}
.subgrid {{ display: grid; grid-template-columns: 1fr 1fr; gap: 5px 14px; }}
.subrow {{ display: flex; gap: 10px; align-items: center; background: #fff; border: 1px solid #e6e3dc; border-radius: 7px; padding: 5px 10px; }}
.subnum {{ display: flex; align-items: center; gap: 5px; font-weight: 700; font-size: 11px; min-width: 56px; }}
.subtxt {{ font-size: 10px; line-height: 1.35; color: #4a5361; }}
.subtxt b {{ display: block; color: #1f2630; font-size: 11px; }}
.nbrow {{ display: flex; align-items: stretch; gap: 8px; margin-bottom: 14px; }}
.nb {{ flex: 1; border: 1px solid #e3e1db; border-radius: 8px; padding: 7px 10px; background: #fff; min-height: 50px; }}
.nb-cur {{ border-color: var(--sc); background: var(--sb); }}
.nb-empty {{ background: transparent; border-style: dashed; display: flex; align-items: center; justify-content: center; }}
.nb-empty .nb-role {{ margin: 0; }}
.nb-role {{ font-size: 8px; letter-spacing: 0.14em; text-transform: uppercase; color: #8a919b; font-weight: 700; margin-bottom: 3px; }}
.nb-main {{ display: flex; align-items: center; gap: 7px; }}
.nb-main svg {{ flex: none; margin-left: auto; }}
.nb-num {{ white-space: nowrap; font-family: 'Libertine', serif; font-weight: 700; font-size: 16px; color: var(--sc); }}
.nb-title {{ font-size: 10.5px; line-height: 1.25; color: #2c3440; }}
.nb-arrow {{ align-self: center; color: #9aa1ab; font-size: 14px; }}
.foot {{ padding: 0 0 26px; display: flex; flex-direction: column; gap: 6px; position: relative; }}
.ladder {{ display: flex; gap: 2px; }}
.lc {{ flex: 1; text-align: center; font-size: 7.5px; font-weight: 700; border: 1px solid; border-radius: 3px;
       padding: 2px 0; line-height: 1.2; }}
.lc.cur {{ outline: 2px solid #1f2630; outline-offset: 1px; position: relative; z-index: 1; }}
.lc.up {{ flex: 0.55; }}
.subladder {{ display: flex; gap: 2px; align-items: center; }}
.sublabel {{ font-size: 7.5px; font-weight: 700; color: #7b8491; margin-right: 4px; }}
.sc {{ font-size: 7.5px; font-weight: 700; border: 1px solid; border-radius: 3px; padding: 1px 5px; }}
.sc.cur {{ outline: 2px solid #1f2630; outline-offset: 1px; }}
.pno {{ font-size: 9px; color: #8a919b; text-align: right; }}
.threads {{ display: grid; grid-template-columns: 1fr; gap: 10px; }}
.tgroup {{ background: #fff; border: 1px solid #e6e3dc; border-radius: 9px; overflow: hidden; }}
.tg-head {{ font-size: 10px; font-weight: 700; letter-spacing: 0.12em; text-transform: uppercase; padding: 6px 12px;
            display: flex; justify-content: space-between; }}
.tgroup ul {{ padding: 3px 12px 4px; }}
.tgroup li {{ display: flex; gap: 12px; padding: 2.8px 0; font-size: 11px; border-bottom: 1px dotted #e3e0d9; }}
.tgroup li:last-child {{ border-bottom: none; }}
.tm {{ font-weight: 700; min-width: 64px; font-size: 10.5px; }}
"""


# Run in the page: names every page where something runs out of its box or out of the page.
CHECK = """
document.fonts.ready.then(() => {
  const faults = [];
  document.querySelectorAll(".page").forEach((page, i) => {
    const edge = page.getBoundingClientRect();
    page.querySelectorAll(".mbody, .fnode, .nb, .cstat, .lc, .sc, .tag, .band-label").forEach(box => {
      const over = Math.max(box.scrollHeight - box.clientHeight, box.scrollWidth - box.clientWidth);
      if (box.clientWidth && over > 1) faults.push("p" + (i + 1) + " ." + box.className.split(" ")[0] + " by " + over + "px");
    });
    page.querySelectorAll(".flow, .foot, .cover-inner, .cover-foot, .nbrow, .meta").forEach(box => {
      const b = box.getBoundingClientRect();
      if (b.bottom > edge.bottom + 1 || b.right > edge.right + 1)
        faults.push("p" + (i + 1) + " ." + box.className.split(" ")[0] + " past the page's edge");
    });
  });
  document.body.setAttribute("data-checked", faults.length ? faults.join("; ") : "fits");
});
"""


def chromium():
    named = os.environ.get("CHROMIUM", "")
    if named:
        return named
    found = sorted(glob.glob(os.path.expanduser(
        "~/.cache/ms-playwright/chromium_headless_shell-*/chrome-headless-shell-linux64/chrome-headless-shell")))
    if found:
        return found[-1]
    for name in ("chromium", "chromium-browser", "google-chrome", "google-chrome-stable"):
        if shutil.which(name):
            return shutil.which(name)
    sys.exit("No headless Chromium found. Set CHROMIUM=/path/to/chromium")


def run_chromium(*options):
    return subprocess.run([chromium(), "--headless", "--no-sandbox", "--disable-gpu", "--allow-file-access-from-files",
                           "--virtual-time-budget=5000", *options], check=True, capture_output=True, text=True, timeout=120)


def build():
    for m in M:
        SEQ.append(m["key"])
        if m["key"] == "13":
            SEQ.extend(s["key"] for s in SUBS)
    pages = [cover()] + [flowchart(part) for part in range(len(LADDERS))]
    for key in SEQ:
        m = BY_KEY[key]
        pages.append(milestone_page(m, len(pages) + 1, sub_of="13" if m in SUBS else None))
    pages.append(threads_page(len(pages) + 1))
    doc = (f'<!doctype html><html lang="en"><head><meta charset="utf-8"><title>ModMox Development Milestones</title>'
           f'<style>{CSS}</style></head><body>{"".join(pages)}<script>{CHECK}</script></body></html>')
    SCRATCH.mkdir(parents=True, exist_ok=True)
    page = SCRATCH / "report.html"
    page.write_text(doc, encoding="utf-8")
    checked = re.search(r'data-checked="([^"]*)"', run_chromium("--dump-dom", page.as_uri()).stdout)
    if checked is None:
        sys.exit("The layout check did not run; the PDF is untouched.")
    if checked.group(1) != "fits":
        sys.exit(f"Something does not fit, so the PDF is untouched: {html.unescape(checked.group(1))}")
    printed = SCRATCH / "report.pdf"
    printed.unlink(missing_ok=True)
    run_chromium("--no-pdf-header-footer", f"--print-to-pdf={printed}", page.as_uri())
    if not printed.exists():
        sys.exit("Chromium printed nothing; the PDF is untouched.")
    shutil.copyfile(printed, OUT)
    print(f"{len(pages)} pages, everything fits -> {OUT}")


if __name__ == "__main__":
    build()
