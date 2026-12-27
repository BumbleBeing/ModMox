"""Builds docs/dilemma_ideas.pdf, thirty Dilemmas for the Chaos Node, some now in the game.

    python3 -I docs/dilemma_ideas/build.py                  build it in place
    python3 -I docs/dilemma_ideas/build.py <out.pdf>        build it somewhere else
    python3 -I docs/dilemma_ideas/build.py --lines <file>   write the ideas' /add-dilemma lines there too

The thirty are in dilemmas.py beside this. An idea is written out there; one that is in the game is
read from its file in content/dilemmas/, so its page says what the game says. Everything named is
checked against Content first, and the build stops with a list of what is missing or no longer true,
leaving the PDF as it was. It needs cairo and Pango (python3-cairo, python3-gi) and no Godot."""
import datetime
import glob
import io
import os
import re
import sys
import textwrap
import zlib

import cairo
import gi

gi.require_version("Pango", "1.0")
gi.require_version("PangoCairo", "1.0")
from gi.repository import GLib, Pango, PangoCairo  # noqa: E402

sys.dont_write_bytecode = True  # No __pycache__ beside the document's sources.
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from dilemmas import DILEMMAS as LISTED  # noqa: E402

REPO = os.path.dirname(os.path.dirname(HERE))

# ---------------------------------------------------------------- reading Content

def res(path):
    return os.path.join(REPO, path.replace("res://", ""))


def read(path):
    with open(res(path), encoding="utf-8") as f:
        return f.read()


def names_in(folder):
    """What each file under a folder of Content names itself, with its path: a Card Spec's name line, or
    a resource's own name."""
    found = {}
    for ending, line in ((".card", r"^name: (.+)$"), (".tres", r'^name = "(.+)"$')):
        for path in sorted(glob.glob(res(folder) + "/**/*" + ending, recursive=True)):
            text = read(path)
            body = text[text.rfind("\n[resource]"):] if ending == ".tres" else text
            m = re.search(line, body, re.M)
            if m:
                found[m.group(1).strip()] = path
    return found


CARDS, POTIONS, ARMOR, MODS = (names_in("content/" + f) for f in ("cards", "potions", "armor", "mods"))
HEXES = sorted(name for name, path in MODS.items() if re.search(r"^is_hex = true$", read(path), re.M))
UNIQUE_MODS = {name for name, path in MODS.items() if re.search(r"^rarity = 4$", read(path), re.M)}

# An Emblem's words as the game generates them (AbilityText), with a mark of the abilities they were
# written for: a changed Emblem stops the build until its words here are looked at again.
EMBLEM_WORDS = {
    "Howling Dreams": ("At the beginning of each player's draw step, that player draws a card.", 3802882911),
    "Laid to Rest": ("Whenever a nontoken creature you control dies, you gain 2 life.", 206499271),
}


def mark_of(spec):
    return zlib.crc32(spec[spec.index("ability:"):].strip().encode())


class Resource:
    """A saved Godot resource: a Dilemma's fields, and each resource inside it, read from its text."""

    def __init__(self, path):
        self.text, self.at = read(path), 0
        self.linked, self.parts, self.fields = {}, {}, {}
        for m in re.finditer(r'^\[ext_resource .*?path="([^"]+)".*? id="([^"]+)"\]$', self.text, re.M):
            self.linked[m.group(2)] = m.group(1)
        into = None
        while self.at < len(self.text):
            m = re.compile(r'\[(\w+)[^\n]*?(?: id="([^"]+)")?\]\n|(\w+) = |\s+').match(self.text, self.at)
            if not m:
                raise ValueError("%s: cannot read: %s" % (path, self.text[self.at:self.at + 60]))
            self.at = m.end()
            if m.group(1):
                into = {"sub_resource": self.parts.setdefault(m.group(2), {}), "resource": self.fields}.get(m.group(1), {})
            elif m.group(3):
                into[m.group(3)] = self.value()

    def take(self, pattern):
        m = re.compile(r"\s*(?:%s)" % pattern).match(self.text, self.at)
        if m:
            self.at = m.end()
        return m

    def value(self):
        if m := self.take(r'"((?:[^"\\]|\\.)*)"'):
            return re.sub(r"\\(.)", lambda c: {"n": "\n", "t": "\t"}.get(c.group(1), c.group(1)), m.group(1))
        if m := self.take(r"(true|false|null)\b"):
            return {"true": True, "false": False, "null": None}[m.group(1)]
        if m := self.take(r"-?\d+(?:\.\d+)?"):
            return float(m.group().strip()) if "." in m.group() else int(m.group())
        if m := self.take(r'ExtResource\("([^"]+)"\)'):
            return self.linked[m.group(1)]
        if m := self.take(r'SubResource\("([^"]+)"\)'):
            return self.parts[m.group(1)]
        if self.take(r"(?:Array|Dictionary)\[(?:[^\[\]]|\[[^\]]*\])*\]\("):
            held = self.value()
            self.take(r"\)")
            return held
        if self.take(r"\["):
            held = []
            while not self.take(r"\]"):
                held.append(self.value())
                self.take(",")
            return held
        if self.take(r"\{"):
            held = {}
            while not self.take(r"\}"):
                key = self.value()
                self.take(":")
                held[key] = self.value()
                self.take(",")
            return held
        raise ValueError("cannot read the value at: %s" % self.text[self.at:self.at + 60])


def name_of(path):
    """The name a linked card, Item, Mod, Emblem or Villain has."""
    if not os.path.exists(res(path)):
        return os.path.basename(path)  # check() lists it as missing.
    line = r"^name: (.+)$" if path.endswith(".card") else r'^name = "(.+)"$'
    return re.findall(line, read(path), re.M)[-1].strip()


KINDS = ["GOLD", "HEARTS", "CARD_GAINED", "CARD_LOST", "ITEM_GAINED", "ITEM_LOST", "MOD_ON_CARD", "NEXT_ENCOUNTER", "FIGHT"]


def condition_words(condition):
    """A Starting Condition for the next encounter, in the words /add-dilemma reads."""
    kind = os.path.basename(condition["script"])
    if kind == "life_starting_condition.gd":
        return "%d %s life next encounter" % (abs(condition["amount"]), "more" if condition["amount"] > 0 else "less")
    if kind == "opening_hand_starting_condition.gd":
        n = condition["fewer_cards"]
        return "%s fewer card%s in my opening hand next encounter" % (number_word(n), "" if n == 1 else "s")
    if kind == "free_mulligan_starting_condition.gd":
        n = condition["amount"]
        return "an extra free mulligan next encounter" if n == 1 else "%s extra free mulligans next encounter" % number_word(n)
    name = name_of(condition["emblem"])
    return "the emblem %s next encounter: «%s»" % (name, EMBLEM_WORDS.get(name, ("", 0))[0])


def brings_of(consequences):
    """What a fall brings, like losses of random cards counted as one, as the Odds Bar counts them."""
    said = []
    lost = {picked: sum(1 for c in consequences if c.get("kind", 0) == 3 and c.get("is_picked", False) == picked) for picked in (True, False)}
    modded = 0
    for c in consequences:
        kind, amount = KINDS[c.get("kind", 0)], c.get("amount", 0)
        verb = "gain" if amount > 0 else "lose"
        if kind == "GOLD":
            said.append("%s %d gold" % (verb, abs(amount)))
        elif kind == "HEARTS":
            said.append("%s a Heart" % verb if abs(amount) == 1 else "%s %d Hearts" % (verb, abs(amount)))
        elif kind == "CARD_GAINED":
            said.append("gain " + (name_of(c["card"]) if c.get("card") else "a random card"))
        elif kind == "CARD_LOST":
            picked = c.get("is_picked", False)
            n, lost[picked] = lost[picked], 0
            if n:
                said.append("lose " + (("a card" if n == 1 else "%d cards" % n) + " of my choice" if picked else
                    ("a random card" if n == 1 else "%d random cards" % n)))
        elif kind == "ITEM_GAINED":
            said.append("gain " + (name_of(c["item"]) if c.get("item") else "a random Item"))
        elif kind == "ITEM_LOST":
            said.append("lose " + name_of(c["item"]))
        elif kind == "MOD_ON_CARD":
            if c.get("is_picked"):
                said.append(name_of(c["mod"]) + " on a card of my choice")
            else:
                # Never the card another of the same fall landed on (ChaosVisit).
                said.append(name_of(c["mod"]) + (" on another random card" if modded else " on a random card"))
                modded += 1
        elif kind == "NEXT_ENCOUNTER":
            said.append(condition_words(c["starting_condition"]))
        else:
            said.append("fight " + name_of(c["villain"]))
    return said


def from_content(file):
    """A Dilemma in Content, held as dilemmas.py holds an idea."""
    d = Resource("content/dilemmas/%s.tres" % file).fields
    choices = []
    for c in d["choices"]:
        chance = len(c["falls"]) > 1
        choices.append(dict(text=c["words"], outs=[dict(
            odds="%d%%" % f.get("odds", 100) if chance else None, told=f["words"], button=f.get("button", "Continue"),
            brings=brings_of(f.get("consequences", [])),
            pic=f.get("art") or (name_of(f["portrait"]) if f.get("portrait") else None)) for f in c["falls"]]))
    tiers = d.get("tiers", [])
    run = tiers and tiers == list(range(tiers[0], tiers[-1] + 1)) and len(tiers) > 1
    return dict(file=file, title=d["title"], picture=d.get("art") or name_of(d["portrait"]), is_portrait=not d.get("art"),
        words=d["words"], choices=choices, rare=d.get("is_rare", False), stand_ins=d.get("stand_ins", {}), near=None,
        tiers=("%d-%d" % (tiers[0], tiers[-1]) if run else ", ".join(map(str, tiers))) or None)


def gather():
    """The thirty, those in the game read from Content, and every other Dilemma in Content."""
    listed = {d["file"] for d in LISTED if "file" in d}
    files = sorted(os.path.basename(p)[:-5] for p in glob.glob(res("content/dilemmas/*.tres")))
    gone = sorted(listed - set(files))
    if gone:
        sys.exit("\n".join("content/dilemmas/%s.tres is not in Content." % f for f in gone))
    thirty = [dict(from_content(d["file"]), idea_title=d["idea_title"], idea_picture=d["idea_picture"]) if "file" in d else d
        for d in LISTED]
    return thirty, [from_content(f) for f in files if f not in listed]


WORDS = "none one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen".split()


def number_word(n):
    if n < 20:
        return WORDS[n]
    tens = {2: "twenty", 3: "thirty", 4: "forty", 5: "fifty"}[n // 10]
    return tens if n % 10 == 0 else "%s-%s" % (tens, WORDS[n % 10])


def listing(items):
    items = [str(i) for i in items]
    return items[0] if len(items) == 1 else ", ".join(items[:-1]) + " and " + items[-1]


DILEMMAS, OTHERS = gather()
IDEAS = [(i, d) for i, d in enumerate(DILEMMAS, 1) if "file" not in d]
IN_GAME = [(i, d) for i, d in enumerate(DILEMMAS, 1) if "file" in d]

# ---------------------------------------------------------------- the words

def shown(text):
    """As the Hero reads it: speech in double quotes, apostrophes curled."""
    text = re.sub(r'(^|[\s(])"', r"\1“", text).replace('"', "”")
    return text.replace("«", "“").replace("»", "”").replace("'", "’")


def typed(text):
    """As /add-dilemma takes it: speech in single quotes."""
    return text.replace("«", "'").replace("»", "'")


def quoted(text):
    return '"' + typed(text) + '"'


def brings_typed(brings):
    joined = ", ".join(brings)
    return joined[0].upper() + joined[1:]


def outcome_typed(o, with_odds):
    parts = ([quoted(o["odds"])] if with_odds else []) + [quoted(o["told"]), quoted(o["button"])]
    if o["brings"] or o["pic"]:
        parts.append(quoted(brings_typed(o["brings"])) if o["brings"] else quoted("nothing"))
    if o["pic"]:
        parts.append(quoted(o["pic"]))
    return "[" + ", ".join(parts) + "]"


def is_chance(c):
    return len(c["outs"]) > 1


def command(d):
    choices = "[" + ", ".join("[" + quoted(c["text"]) + "]" for c in d["choices"]) + "]"
    outs = []
    for c in d["choices"]:
        if is_chance(c):
            outs.append("[" + ", ".join(outcome_typed(o, True) for o in c["outs"]) + "]")
        else:
            outs.append(outcome_typed(c["outs"][0], False))
    line = "/add-dilemma [%s] [%s] [%s] %s [%s]" % (
        d["title"], d["picture"], quoted(d["words"]), choices, ", ".join(outs))
    if d["tiers"]:
        line += " [Tiers %s]" % d["tiers"]
    if d["rare"]:
        line += " [Rare]"
    return line


def every_bring(d):
    return [b for c in d["choices"] for o in c["outs"] for b in o["brings"]]


def off_when(c):
    """When the Choice is turned off, from what any of its falls could cost (Run.is_choice_on())."""
    brings = [b for o in c["outs"] for b in o["brings"]]
    reasons = []
    gold = [int(m) for b in brings for m in re.findall(r"^lose (\d+) gold$", b)]
    if gold:
        reasons.append("gold under %d" % max(gold))
    if any(b == "lose a Heart" or b.startswith("fight ") for b in brings):
        reasons.append("at one Heart")
    for b in brings:
        m = re.match(r"^lose ([A-Z].*)$", b)
        if m and "%s not held" % m.group(1) not in reasons:
            reasons.append("%s not held" % m.group(1))
    return reasons


def sign(b):
    if b.startswith("fight "):
        return "!"
    m = re.match(r"^(.+?) on a(?:nother)? (?:random )?card", b)
    if b.startswith("lose") or "less life" in b or "fewer card" in b or (m and m.group(1) in HEXES):
        return "-"
    return "+"


def notes_of(d):
    """What to know about an idea before using it, on its own page."""
    notes = []
    if d["near"]:
        notes.append("It is near <b>%s</b>, which is in the game: %s." % (esc(shown(d["near"][0])), esc(shown(d["near"][1]))))
    if any(b.startswith("an emblem with") for b in every_bring(d)):
        notes.append("Its emblem needs a name of its own, which /add-dilemma asks for.")
    for b in every_bring(d):
        if b.startswith("gain ") and b[5:] in ARMOR:
            notes.append("%s goes into the Satchel. An Armor a Dilemma gives is not put on for the Hero." % esc(shown(b[5:])))
    return notes

# ---------------------------------------------------------------- checks

def snake(name):
    """ArtLibrary.card_key()."""
    return "_".join(re.findall("[a-z0-9]+", name.lower().replace("'", "").replace("’", "")))


def pictures_of(d):
    """Every card whose art a Dilemma shows."""
    return ([] if d.get("is_portrait") else [d["picture"]]) + [o["pic"] for c in d["choices"] for o in c["outs"] if o["pic"]]


def bring_problem(b, is_rare):
    """What is wrong with one thing an idea's Choice brings, or None."""
    if re.match(r"^(gain|lose) (\d+ gold|a Heart)$|^gain a random (card|Item)$|^lose a (random card|card of my choice)$", b):
        return None
    if re.match(r"^\d+ (more|less) life next encounter$|^an emblem with «[^»]+» next encounter$", b):
        return None
    if b in ("one fewer card in my opening hand next encounter", "an extra free mulligan next encounter"):
        return None
    if m := re.match(r"^gain ([A-Z].*)$", b):
        if m.group(1) in HEXES:
            return "%s is a Hex, which is never held" % m.group(1)
        if m.group(1) in UNIQUE_MODS and not is_rare:
            return "%s is a Unique Mod, and only a Rare Dilemma may give one" % m.group(1)
        return None if any(m.group(1) in kind for kind in (CARDS, POTIONS, ARMOR, MODS)) else "%s is not in Content" % m.group(1)
    if m := re.match(r"^lose ([A-Z].*)$", b):
        return None if any(m.group(1) in kind for kind in (POTIONS, ARMOR, MODS)) else "the Item %s is not in Content" % m.group(1)
    if m := re.match(r"^([A-Z].*) on a (random card|card of my choice)$", b):
        if m.group(1) not in MODS:
            return "the Mod or Hex %s is not in Content" % m.group(1)
        if m.group(2) == "card of my choice" and m.group(1) not in HEXES:
            return "%s is not a Hex, and only a Hex goes on a card the Hero picks" % m.group(1)
        return None
    return "no Consequence the game has reads: %s" % b


def check():
    problems = []
    # What the front page says of the game.
    kinds = re.search(r"enum Kind \{([^}]*)\}", read("run/consequence.gd"))
    if not kinds or [k.strip() for k in kinds.group(1).split(",") if k.strip()] != KINDS:
        problems.append("run/consequence.gd: the kinds of Consequence have changed; so must KINDS and the front page")
    visit = read("run/chaos_visit.gd")
    if "COMMON_WEIGHT: int = 4" not in visit or "RARE_WEIGHT: int = 1" not in visit:
        problems.append("run/chaos_visit.gd: a Rare Dilemma is no longer drawn a quarter as often as a Common one")
    if "Feeble" not in HEXES or not re.search(r"^power = -1\ntoughness = -1$", read(MODS["Feeble"]), re.M):
        problems.append("Feeble is no longer a Hex that gives -1/-1")
    for name in sorted({m.group(1) for _, d in IDEAS for b in every_bring(d) if (m := re.match(r"^([A-Z].*) on a ", b))} & set(MODS)):
        if not re.search(r"^card_types = Array\[int\]\(\[1\]\)$", read(MODS[name]), re.M):
            problems.append("%s goes on more than creatures, which the front page says no idea's does" % name)
    # The Dilemmas in Content.
    everything = DILEMMAS + OTHERS
    for d in everything:
        if "file" not in d:
            continue
        where = "content/dilemmas/%s.tres" % d["file"]
        for linked in Resource(where).linked.values():
            if not os.path.exists(res(linked)):
                problems.append("%s: %s is missing" % (where, linked))
            elif linked.startswith("res://content/emblems/"):
                name, mark = name_of(linked), mark_of(read(linked))
                if name not in EMBLEM_WORDS or EMBLEM_WORDS[name][1] != mark:
                    problems.append("%s: write the words of the Emblem %s in EMBLEM_WORDS, with the mark %d" % (where, name, mark))
        if snake(d["title"]) != d["file"]:
            problems.append("%s: not named after its title, %s" % (where, d["title"]))
    # Titles and pictures, across all of them.
    titles, shows = {}, {}
    for d in everything:
        t = d["title"]
        if t in titles:
            problems.append("%s: title twice; if the idea is in the game now, name it with in_game()" % t)
        titles[t] = d
        for p in pictures_of(d):
            if not os.path.exists(res("content/art/%s.jpg" % snake(p))):
                problems.append("%s: no art for %s" % (t, p))
            if p in shows:
                problems.append("%s: %s's art is shown by %s too" % (t, p, shows[p]))
            shows[p] = t
        for name in re.findall(r"\{([a-z_]+)\}", " ".join([d["words"]] + [o["told"] for c in d["choices"] for o in c["outs"]])):
            amount = d["stand_ins"].get(name)
            if amount is None:
                problems.append("%s: {%s} has no amount" % (t, name))
            elif not {"lose %d gold" % amount, "gain %d gold" % amount} & set(every_bring(d)):
                problems.append("%s: no Choice costs or pays the %d of {%s}" % (t, amount, name))
    # The ideas.
    for _, d in IDEAS:
        t = d["title"]
        if not 1 <= len(d["choices"]) <= 3:
            problems.append("%s: %d Choices" % (t, len(d["choices"])))
        if d["near"] and "file" not in titles.get(d["near"][0], {}):
            problems.append("%s: near %s, which is not in Content" % (t, d["near"][0]))
        if d["tiers"] not in (None, "2-5"):
            problems.append("%s: the front page says an idea that names its Tiers names 2 to 5" % t)
        for text in [d["words"]] + [o["told"] for c in d["choices"] for o in c["outs"]]:
            if '"' in text or "[" in text or "]" in text:
                problems.append("%s: a quote or bracket in: %s" % (t, text[:40]))
            if text.count("«") != text.count("»"):
                problems.append("%s: speech not closed in: %s" % (t, text[:40]))
            if re.search(r"\d", text):
                problems.append("%s: a digit in: %s" % (t, text[:40]))
        for c in d["choices"]:
            if is_chance(c):
                total = sum(int(o["odds"][:-1]) for o in c["outs"])
                if total != 100:
                    problems.append("%s / %s: odds add to %d" % (t, c["text"], total))
            elif c["outs"][0]["odds"]:
                problems.append("%s / %s: one fall alone" % (t, c["text"]))
            for o in c["outs"]:
                if len(o["brings"]) > 3:
                    problems.append("%s / %s: over three Consequences" % (t, c["text"]))
                for b in o["brings"]:
                    if wrong := bring_problem(b, d["rare"]):
                        problems.append("%s / %s: %s" % (t, c["text"], wrong))
    return problems

# ---------------------------------------------------------------- the page

PW, PH = 612.0, 792.0
MARGIN = 54.0
CW = PW - 2 * MARGIN
TOP = 56.0
BOTTOM = PH - 58.0

SERIF, SANS, MONO = "P052", "Ubuntu", "DejaVu Sans Mono"

INK = (0.11, 0.10, 0.09)
MUTED = (0.42, 0.40, 0.37)
FAINT = (0.62, 0.60, 0.56)
RULE = (0.85, 0.83, 0.79)
ACCENT = (0.35, 0.24, 0.56)
GOLD = (0.62, 0.45, 0.10)
PANEL = (0.965, 0.953, 0.925)
STEEL = (0.18, 0.20, 0.25)
STEEL_SOFT = (0.925, 0.933, 0.949)
CODE_BG = (0.955, 0.955, 0.945)
GAIN = ((0.90, 0.95, 0.91), (0.36, 0.54, 0.40), (0.14, 0.29, 0.17))
LOSS = ((0.97, 0.91, 0.89), (0.69, 0.42, 0.37), (0.42, 0.14, 0.10))
EVEN = ((0.93, 0.93, 0.92), (0.60, 0.60, 0.58), (0.25, 0.25, 0.24))

MONO_SIZE = 7.5
MONO_LEAD = 10.2
MONO_COLS = 107

FONT_OPTIONS = cairo.FontOptions()
FONT_OPTIONS.set_hint_metrics(cairo.HINT_METRICS_OFF)
FONT_OPTIONS.set_hint_style(cairo.HINT_STYLE_NONE)


class Page:
    def __init__(self, to):
        self.surface = cairo.PDFSurface(to, PW, PH)
        self.surface.set_metadata(cairo.PDF_METADATA_TITLE, "Thirty Dilemmas: ideas for the Chaos Node")
        self.surface.set_metadata(cairo.PDF_METADATA_SUBJECT, "ModMox, milestone 27")
        self.ctx = cairo.Context(self.surface)
        self.draw = True
        self.number = 1

    def layout(self, text, font, size, width=None, markup=False, spacing=1.0, align=None):
        lay = PangoCairo.create_layout(self.ctx)
        context = lay.get_context()
        PangoCairo.context_set_font_options(context, FONT_OPTIONS)
        context.set_round_glyph_positions(False)
        lay.context_changed()
        desc = Pango.FontDescription(font)
        desc.set_absolute_size(size * Pango.SCALE)
        lay.set_font_description(desc)
        if width is not None:
            lay.set_width(int(width * Pango.SCALE))
            lay.set_wrap(Pango.WrapMode.WORD)
        if align == "right":
            lay.set_alignment(Pango.Alignment.RIGHT)
        elif align == "center":
            lay.set_alignment(Pango.Alignment.CENTER)
        lay.set_line_spacing(spacing)
        if markup:
            lay.set_markup(text, -1)
        else:
            lay.set_text(text, -1)
        return lay

    @staticmethod
    def size(lay):
        w, h = lay.get_size()
        return w / Pango.SCALE, h / Pango.SCALE

    def show(self, lay, x, y, color):
        if self.draw:
            self.ctx.set_source_rgb(*color)
            self.ctx.move_to(x, y)
            PangoCairo.show_layout(self.ctx, lay)

    def text(self, x, y, text, font, size, color, **kw):
        lay = self.layout(text, font, size, **kw)
        self.show(lay, x, y, color)
        return self.size(lay)

    def box(self, x, y, w, h, r, fill=None, stroke=None, line=0.6):
        if not self.draw:
            return
        c = self.ctx
        c.new_sub_path()
        c.arc(x + w - r, y + r, r, -1.5708, 0)
        c.arc(x + w - r, y + h - r, r, 0, 1.5708)
        c.arc(x + r, y + h - r, r, 1.5708, 3.1416)
        c.arc(x + r, y + r, r, 3.1416, 4.7124)
        c.close_path()
        if fill:
            c.set_source_rgb(*fill)
            if stroke:
                c.fill_preserve()
            else:
                c.fill()
        if stroke:
            c.set_source_rgb(*stroke)
            c.set_line_width(line)
            c.stroke()

    def line(self, x1, y1, x2, y2, color=RULE, width=0.6):
        if not self.draw:
            return
        c = self.ctx
        c.set_source_rgb(*color)
        c.set_line_width(width)
        c.move_to(x1, y1)
        c.line_to(x2, y2)
        c.stroke()

    def footer(self):
        self.text(MARGIN, PH - 40, "Thirty Dilemmas  ·  ideas for the Chaos Node", SANS, 7.5, FAINT)
        self.text(MARGIN, PH - 40, str(self.number), SANS, 7.5, FAINT, width=CW, align="right")

    def next(self):
        self.footer()
        self.ctx.show_page()
        self.number += 1


def esc(text):
    return GLib.markup_escape_text(text, -1)


def caps(text, spacing=900):
    return '<span letter_spacing="%d">%s</span>' % (spacing, esc(text.upper()))


def words_markup(text):
    """The words, with a stand-in for an amount set apart."""
    return re.sub(r"\{(\w+)\}", lambda m: '<span font_family="%s" font_size="90%%" foreground="#5a3e8e">{%s}</span>' % (MONO, m.group(1)), esc(shown(text)))


def pill(pg, x, y, text, colors, size=7.2, pad=5.0, max_width=None):
    """A small rounded label. Returns its width and height."""
    fill, stroke, ink = colors
    lay = pg.layout(text, SANS + " Medium", size, width=(max_width - 2 * pad) if max_width else None)
    w, h = pg.size(lay)
    if max_width and lay.get_line_count() == 1:
        lay = pg.layout(text, SANS + " Medium", size)
        w, h = pg.size(lay)
    pg.box(x, y, w + 2 * pad, h + 5.0, 3.0, fill=fill, stroke=stroke, line=0.5)
    pg.show(lay, x + pad, y + 2.5, ink)
    return w + 2 * pad, h + 5.0


def tags_of(d):
    tags = [("In the game", "game")] if "file" in d else []
    tags += [("Rare" if d["rare"] else "Common", "rare" if d["rare"] else "plain")]
    n = len(d["choices"])
    tags.append(("%d Choice%s" % (n, "" if n == 1 else "s"), "plain"))
    if any(is_chance(c) for c in d["choices"]):
        tags.append(("Left to chance", "chance"))
    tags.append(("Tiers %s" % d["tiers"].replace("-", "–") if d["tiers"] else "Every Tier", "plain"))
    return tags


TAG_COLORS = {
    "plain": ((1, 1, 1), RULE, MUTED),
    "rare": ((0.98, 0.95, 0.86), GOLD, (0.45, 0.32, 0.05)),
    "chance": ((0.94, 0.92, 0.97), ACCENT, ACCENT),
    "game": (ACCENT, ACCENT, (1, 1, 1)),
}


def dilemma_page(pg, index, d, s):
    """Lays one Dilemma's words and Choices out from the top of a page at scale s. Returns where they end."""
    x0, y = MARGIN, TOP
    # The strip over the title.
    pg.text(x0, y, caps("Dilemma %02d of %d" % (index, len(DILEMMAS))), SANS + " Medium", 7.5, ACCENT, markup=True)
    tx = x0 + CW
    for label, kind in reversed(tags_of(d)):
        lay = pg.layout(label, SANS + " Medium", 7.2)
        w, _ = pg.size(lay)
        tx -= w + 10.0
        pill(pg, tx, y - 3.0, label, TAG_COLORS[kind])
        tx -= 5.0
    y += 17.0
    _, h = pg.text(x0, y, shown(d["title"]), SERIF + " Bold", 25.0 * s, INK)
    y += h + 3.0
    pg.text(x0, y, caps("Picture") + '   <span font_family="%s" style="italic" font_size="125%%" letter_spacing="0" foreground="#1c1a17">%s</span>   <span letter_spacing="0">%s</span>' % (SERIF, esc(shown(d["picture"])), "Portrait" if d.get("is_portrait") else "card art"), SANS + " Medium", 7.5, MUTED, markup=True)
    y += 21.0 * s

    # The words, on a pane.
    pad = 12.0 * s
    lay = pg.layout(words_markup(d["words"]), SERIF, 11.6 * s, width=CW - 2 * pad - 4.0, markup=True, spacing=1.32)
    _, h = pg.size(lay)
    pg.box(x0, y, CW, h + 2 * pad, 4.0, fill=PANEL)
    pg.box(x0, y, 3.0, h + 2 * pad, 1.5, fill=ACCENT)
    pg.show(lay, x0 + pad + 4.0, y + pad, INK)
    y += h + 2 * pad + 15.0 * s

    # The Choices.
    pg.text(x0, y, caps("Choices"), SANS + " Medium", 7.5, MUTED, markup=True)
    y += 15.0 * s
    indent = 26.0
    for number, c in enumerate(d["choices"], 1):
        top = y
        # Its button.
        lay = pg.layout(shown(c["text"]), SANS + " Bold", 10.0 * s)
        w, h = pg.size(lay)
        bh = h + 9.0 * s
        pg.text(x0, y + 4.5 * s, str(number), SANS + " Bold", 10.0 * s, FAINT)
        pg.box(x0 + 16.0, y, w + 24.0, bh, 4.0, fill=STEEL)
        pg.show(lay, x0 + 28.0, y + 4.5 * s, (1, 1, 1))
        reasons = off_when(c)
        if reasons:
            pg.text(x0, y + 5.5 * s, "Off when: " + ", ".join(reasons), SANS + " Italic", 7.6, MUTED, width=CW, align="right")
        y += bh + 8.0 * s
        chance = is_chance(c)
        ox = x0 + indent
        for o in c["outs"]:
            tx = ox
            if chance:
                pill(pg, ox, y - 0.5, o["odds"], TAG_COLORS["chance"], size=7.8, pad=4.5)
                tx = ox + 36.0
            _, h = pg.text(tx, y, shown(o["told"]), SERIF, 10.3 * s, INK, width=x0 + CW - tx, spacing=1.25)
            y += h + 5.0 * s
            # The one button under what happened, then what it brings.
            lay = pg.layout(shown(o["button"]), SANS + " Bold", 7.8)
            w, h = pg.size(lay)
            pg.box(tx, y, w + 14.0, h + 6.0, 3.0, fill=STEEL_SOFT, stroke=STEEL, line=0.7)
            pg.show(lay, tx + 7.0, y + 3.0, STEEL)
            cx = tx + w + 14.0 + 9.0
            row_h = h + 6.0
            pg.text(cx, y + 3.4, caps("brings", 600), SANS + " Medium", 6.4, FAINT, markup=True)
            cx += 34.0
            chips = [(b[0].upper() + shown(b)[1:], {"+": GAIN, "-": LOSS, "!": TAG_COLORS["chance"]}[sign(b)]) for b in o["brings"]] or [("Nothing", EVEN)]
            if o["pic"]:
                chips.append(("Picture: " + o["pic"], TAG_COLORS["plain"]))
            right = x0 + CW
            line_start = cx
            for label, colors in chips:
                probe = pg.layout(label, SANS + " Medium", 7.2)
                w, _ = pg.size(probe)
                w = min(w + 10.0, right - line_start)
                if cx + w > right and cx > line_start:
                    cx = line_start
                    y += row_h + 3.0
                was = pg.draw
                cw_, ch_ = pill(pg, cx, y + 0.5, label, colors, max_width=right - line_start)
                pg.draw = was
                row_h = max(row_h, ch_)
                cx += cw_ + 4.0
            y += row_h + 9.0 * s
        # A rule down the side ties the outcomes to their Choice.
        pg.line(x0 + 19.0, top + bh + 3.0, x0 + 19.0, y - 9.0 * s, RULE, 1.0)
        y += 4.0 * s

    return y + 4.0 * s


def code_block(pg, y, label, lines):
    x0 = MARGIN
    pg.text(x0, y, caps(label), SANS + " Medium", 7.5, MUTED, markup=True)
    y += 13.0
    h = len(lines) * MONO_LEAD + 14.0
    pg.box(x0, y, CW, h, 3.0, fill=CODE_BG, stroke=RULE, line=0.5)
    ty = y + 7.0
    for line in lines:
        pg.text(x0 + 9.0, ty, line, MONO, MONO_SIZE, INK)
        ty += MONO_LEAD
    return y + h


def foot_of(pg, y, d):
    """Under the Choices: an idea's notes and its line for /add-dilemma, or where one in the game is
    and what its idea was called and showed. Returns where it ends."""
    x0 = MARGIN
    if "file" in d:
        y = code_block(pg, y, "In Content", ["content/dilemmas/%s.tres" % d["file"],
            "godot --path . -- --chaos --dilemma=%s --run-seed=7" % d["file"]])
        was = []
        if d["idea_title"] != d["title"]:
            was.append("was titled <b>%s</b>" % esc(shown(d["idea_title"])))
        if d["idea_picture"] != d["picture"]:
            was.append("had %s’s art" % esc(shown(d["idea_picture"])))
        if was:
            _, h = pg.text(x0, y + 8.0, "The idea it came from %s." % " and ".join(was), SERIF + " Italic", 9.6, MUTED, width=CW, markup=True)
            y += 8.0 + h
        return y
    notes = notes_of(d)
    if notes:
        pg.text(x0, y, caps("Before using it"), SANS + " Medium", 7.5, MUTED, markup=True)
        y += 14.0
        for note in notes:
            y = bullet(pg, x0, y, note, CW)
        y += 7.0
    return code_block(pg, y, "The line for /add-dilemma", wrap_command(command(d)))


def wrap_command(line):
    return textwrap.wrap(line, MONO_COLS, break_on_hyphens=False, break_long_words=False)


def bullet(pg, x, y, text, width, size=9.6):
    pg.text(x, y, "•", SERIF, size, ACCENT)
    _, h = pg.text(x + 11.0, y, text, SERIF, size, INK, width=width - 11.0, markup=True, spacing=1.24)
    return y + h + 4.0


def front_page(pg):
    x0, y = MARGIN, 66.0
    today = datetime.date.today()
    pg.text(x0, y, caps("ModMox  ·  the Chaos Node  ·  checked against Content on %s %d, %d" % (today.strftime("%B"), today.day, today.year)),
        SANS + " Medium", 8.0, ACCENT, markup=True)
    y += 20.0
    _, h = pg.text(x0, y, "Thirty Dilemmas", SERIF + " Bold", 44.0, INK)
    y += h + 4.0
    game, ideas = len(IN_GAME), len(IDEAS)
    _, h = pg.text(x0, y, "Drawn up for the Chaos Node before it was built. %s in the game now, each shown as the game has it; %s, each with its line for /add-dilemma." % (
        ("%s are" if game != 1 else "%s is") % number_word(game).capitalize(),
        ("%s are still ideas" if ideas != 1 else "%s is still an idea") % number_word(ideas)),
        SERIF + " Italic", 13.0, MUTED, width=CW - 20.0, spacing=1.3)
    y += h + 16.0
    pg.line(x0, y, x0 + CW, y)
    y += 16.0

    def heading(label, y):
        pg.text(x0, y, caps(label), SANS + " Medium", 7.8, MUTED, markup=True)
        return y + 16.0

    def numbers(test):
        return [i for i, d in IDEAS if test(d)]

    y = heading("How a page reads", y)
    y = bullet(pg, x0, y, "The <b>words</b> the Hero reads on arriving stand on the tinted pane, under the title and the picture.", CW)
    y = bullet(pg, x0, y, "Each <b>Choice</b> is a dark button, reading what its button reads. Under it is what happened, the one button under those words, and what the Choice brings. A Choice left to chance lists every fall with its odds.", CW)
    y = bullet(pg, x0, y, "What a Choice brings is in the plain words /add-dilemma reads: green for a gain, red for a loss. In the game the Choice’s own button shows it, with the odds, on its <b>Odds Bar</b> before it is made.", CW)
    y = bullet(pg, x0, y, "A page marked <b>In the game</b> is read from its file in Content, and ends with that file and the command that opens it, then the title or picture its idea had where the game’s is another.", CW)
    y = bullet(pg, x0, y, "An idea’s page ends with its <b>line for /add-dilemma</b>, as plain text. Speech is typed there in single quotes, as the skill asks; the game shows it in double quotes.", CW)
    y += 7.0
    y = heading("What all thirty keep to", y)
    y = bullet(pg, x0, y, "Only Consequences the game has: gold, Hearts, a card gained or lost, an Item (a Potion, a Mod or an Armor) gained or lost, a Mod or Hex on a card, and a Starting Condition for the next encounter only. The game has one kind more, a fight with a Unique Villain, which %s. A Choice ends its Dilemma." % (
        "none of the thirty brings" if not any(b.startswith("fight ") for d in DILEMMAS for b in every_bring(d)) else "no idea brings"), CW)
    filled = ["{%s} is %d in %s" % (name, amount, esc(shown(d["title"]))) for d in DILEMMAS for name, amount in d["stand_ins"].items()]
    y = bullet(pg, x0, y, "Gold is written at its Tier 1 amount and grows with the Tier as the Spoils’ gold does, so “gold under 40” is at Tier 1 too. An amount in the words is a stand-in the game fills: %s." % listing(filled), CW)
    y = bullet(pg, x0, y, "Every card, Mod, Hex, Potion and Armor named is in Content, every picture is card art already fetched, and no two Dilemmas show the same art. The script that builds this document checks it all.", CW)
    y = bullet(pg, x0, y, "A Mod or Hex on a random card lands on a card of the Active Deck that can take it, and on none if none can. Every one the ideas name goes only on a creature.", CW)
    y += 7.0
    y = heading("What to check before using one", y)
    y = bullet(pg, x0, y, "<b>The game has %s Dilemmas already</b>, and milestone 27 asked for ten. An idea added now is one more." % number_word(len(IN_GAME) + len(OTHERS)), CW)
    near = numbers(lambda d: d["near"])
    if near:
        y = bullet(pg, x0, y, "<b>Some are near one in the game.</b> Ideas %s each share a premise with one, named on their pages." % listing(near), CW)
    others = [h for h in HEXES if h != "Feeble"]
    y = bullet(pg, x0, y, "<b>Feeble is a real Hex now</b>, giving a creature −1/−1, so the ideas that name it (%s) can use it as written. Content has %s more, should another suit one better: %s." % (
        listing(numbers(lambda d: "Feeble" in command(d))), number_word(len(others)), listing(others)), CW)
    emblems = numbers(lambda d: any(b.startswith("an emblem with") for b in every_bring(d)))
    if emblems:
        y = bullet(pg, x0, y, "<b>An emblem needs a name</b>, its title in the encounter, and those of ideas %s have none yet. The engine has the primitives to compose them." % listing(emblems), CW)
    y = bullet(pg, x0, y, "<b>The ideas’ amounts and odds are first guesses.</b> None has been played.", CW)
    rare = numbers(lambda d: d["rare"])
    if rare:
        y = bullet(pg, x0, y, "<b>%s Rare</b>, for its size. A Rare Dilemma is drawn a quarter as often as a Common one, and the game has %s: %s." % (
            ("Idea %s is" if len(rare) == 1 else "Ideas %s are each") % listing(rare), number_word(len(rare_in_game())), listing(rare_in_game())), CW)
    late = numbers(lambda d: d["tiers"])
    if late:
        y = bullet(pg, x0, y, "<b>Ideas %s name their Tiers</b>, 2 to 5, so they are not drawn before the run’s first Boss is beaten." % listing(late), CW)
    y = bullet(pg, x0, y, "A Choice that loses a card, or puts a Hex on one the Hero picks, is also off when there is none to lose or to Hex, which the pages leave unsaid.", CW)
    return y


def rare_in_game():
    return [esc(shown(d["title"])) for d in DILEMMAS + OTHERS if "file" in d and d["rare"]]


COLUMNS = [(0.0, "#"), (26.0, "Title"), (163.0, "Picture"), (272.0, "Now"), (326.0, "Choices"), (366.0, "Chance"), (405.0, "Drawn"), (453.0, "Tiers")]


def index_row(pg, y, number, d, page):
    x0 = MARGIN
    at = {label: x0 + cx for cx, label in COLUMNS}
    if pg.draw and page:
        pg.ctx.tag_begin(cairo.TAG_LINK, "page=%d" % page)
    if number:
        pg.text(at["#"], y + 1.0, "%02d" % number, SANS + " Medium", 8.0, FAINT)
    pg.text(at["Title"], y, shown(d["title"]), SERIF + " Bold", 10.2, INK)
    if pg.draw and page:
        pg.ctx.tag_end(cairo.TAG_LINK)
    pg.text(at["Picture"], y + 0.5, shown(d["picture"]), SERIF + " Italic", 9.4, MUTED)
    if "file" in d:
        pg.text(at["Now"], y + 1.0, "In the game", SANS + " Medium", 8.4, ACCENT)
    else:
        pg.text(at["Now"], y + 1.0, "Idea", SANS, 8.4, FAINT)
    pg.text(at["Choices"], y + 1.0, str(len(d["choices"])), SANS, 8.4, INK)
    falls = [len(c["outs"]) for c in d["choices"] if is_chance(c)]
    if falls:
        pg.text(at["Chance"], y + 1.0, "%d falls" % sum(falls), SANS, 8.4, INK)
    pg.text(at["Drawn"], y + 1.0, "Rare" if d["rare"] else "Common", SANS, 8.4, GOLD if d["rare"] else INK)
    pg.text(at["Tiers"], y + 1.0, d["tiers"].replace("-", "–") if d["tiers"] else "Every", SANS, 8.4, INK if d["tiers"] else FAINT)
    if page:
        pg.text(x0, y + 1.0, str(page), SANS, 8.4, MUTED, width=CW, align="right")


def index_page(pg, pages):
    x0, y = MARGIN, TOP
    pg.text(x0, y, caps("At a glance"), SANS + " Medium", 7.5, ACCENT, markup=True)
    y += 17.0
    _, h = pg.text(x0, y, "The thirty", SERIF + " Bold", 25.0, INK)
    y += h + 10.0
    for cx, label in COLUMNS + [(CW - 19.0, "Page")]:
        pg.text(x0 + cx, y, caps(label, 600), SANS + " Medium", 6.6, MUTED, markup=True)
    y += 12.0
    pg.line(x0, y, x0 + CW, y)
    y += 5.0
    row = 17.0
    for i, d in enumerate(DILEMMAS, 1):
        if i % 2 == 0:
            pg.box(x0 - 4.0, y - 2.0, CW + 8.0, row, 2.0, fill=(0.975, 0.97, 0.955))
        index_row(pg, y, i, d, pages[i - 1])
        y += row
    if OTHERS:
        y += 12.0
        pg.text(x0, y, caps("Also in the game, and not one of the thirty"), SANS + " Medium", 7.5, MUTED, markup=True)
        y += 13.0
        pg.line(x0, y, x0 + CW, y)
        y += 5.0
        for d in OTHERS:
            index_row(pg, y, None, d, None)
            y += row - 1.0
            said = []
            for c in d["choices"]:
                falls = [", ".join(o["brings"]) or "nothing" for o in c["outs"]]
                said.append("<b>%s:</b> %s." % (esc(shown(c["text"])), esc(shown(" or ".join(falls)))))
            _, h = pg.text(x0 + 26.0, y, "%s\n<span font_family=\"%s\" font_size=\"82%%\">content/dilemmas/%s.tres</span>" % (" ".join(said), MONO, d["file"]),
                SERIF, 9.0, MUTED, width=CW - 26.0, markup=True, spacing=1.2)
            y += h + 6.0
    return y


def build(to, pages):
    """Lays the whole document out. Returns each Dilemma's page, a line of report for each, and what
    ran past the foot of a page."""
    pg = Page(to)
    over = []
    for label, end in (("the front page", front_page), ("the index", lambda p: index_page(p, pages))):
        y = end(pg)
        if y > BOTTOM:
            over.append("%s runs %d points past the foot" % (label, y - BOTTOM))
        pg.next()
    found = []
    report = []
    for i, d in enumerate(DILEMMAS, 1):
        pg.draw = False
        s = next((s for s in (1.0, 0.96, 0.92, 0.88, 0.84) if foot_of(pg, dilemma_page(pg, i, d, s), d) <= BOTTOM), None)
        pg.draw = True
        if s is None:
            over.append("%s does not fit on a page" % d["title"])
            s = 0.84
        found.append(pg.number)
        pg.surface.add_outline(cairo.PDF_OUTLINE_ROOT, "%02d  %s%s" % (i, shown(d["title"]), "  (in the game)" if "file" in d else ""), "page=%d" % pg.number, 0)
        end = foot_of(pg, dilemma_page(pg, i, d, s), d)
        report.append("%02d %-26s %-7s scale %.2f ends %d" % (i, d["title"], "in game" if "file" in d else "idea", s, end))
        pg.next()
    pg.surface.finish()
    return found, report, over


def main():
    arguments = sys.argv[1:]
    lines_to = None
    if "--lines" in arguments:
        at = arguments.index("--lines")
        lines_to = arguments[at + 1]
        del arguments[at:at + 2]
    out = arguments[0] if arguments else os.path.join(REPO, "docs", "dilemma_ideas.pdf")
    problems = check()
    if problems:
        sys.exit("\n".join(problems))
    # Built twice: the first pass finds each Dilemma's page for the index.
    pages, _, _ = build(io.BytesIO(), [1] * len(DILEMMAS))
    made = io.BytesIO()
    pages, report, over = build(made, pages)
    if over:
        sys.exit("\n".join(over))
    with open(out, "wb") as f:
        f.write(made.getvalue())
    if lines_to:
        with open(lines_to, "w", encoding="utf-8") as f:
            f.writelines(command(d) + "\n" for _, d in IDEAS)
    print("\n".join(report))
    print("%s: %d pages, %d in the game, %d ideas, %d more in Content" % (out, pages[-1], len(IN_GAME), len(IDEAS), len(OTHERS)))


main()
