"""Helpers for building the Card Spec guide: code blocks, tables, and the reference generated from the engine."""
import html
import json
import os
import re

from paths import CACHE, HERE

DUMP = json.load(open(os.path.join(CACHE, "dump.json")))
CLASSES = DUMP["classes"]
USAGE = json.load(open(os.path.join(CACHE, "usage.json")))
COUNTS = USAGE["counts"]
EXAMPLES = USAGE["example"]

# ---- The engine's doc comments, from `card_tool.gd primitives` --------------------------------

DOCS = {}
SETTER_FIELDS = {}
_current = None
for _line in open(os.path.join(CACHE, "primitives.txt"), encoding="utf-8"):
    _found = re.match(r"^([A-Za-z0-9]+) < ([A-Za-z0-9]+): (.*)$", _line.rstrip("\n"))
    if _found:
        _current = _found.group(1)
        DOCS[_current] = _found.group(3)
    elif _line.startswith("    ") and _current and _line.rstrip().endswith(":") and "enum " not in _line:
        SETTER_FIELDS.setdefault(_current, []).append(_line.strip().split(":")[0])

FAMILY_OF_SLOT = {
    "MmAbility": "Ability", "MmEffect": "Effect", "MmCost": "Cost", "MmTrigger": "Trigger", "MmFilter": "Filter",
    "MmSelection": "Selection", "MmValue": "Value", "MmCondition": "Condition",
    "MmContinuousEffect": "Continuous effect", "TargetRequirement": "target requirement", "AbilityMode": "mode",
    "MmManaCost": "mana cost", "MmCardDefinition": "card", "Script": "ability class name",
    "TriggeredAbility": "Triggered ability, bare", "MmModification": "Modification",
}


def esc(text):
    return html.escape(str(text), quote=False)


def is_a(cls, ancestor):
    while cls:
        if cls == ancestor:
            return True
        cls = CLASSES.get(cls, {}).get("base", "")
    return False


def suffix(slot):
    return slot[2:] if slot.startswith("Mm") and len(slot) > 2 and slot[2].isupper() else slot


def short(cls, slot):
    tail = suffix(slot)
    if cls.endswith(tail) and len(cls) > len(tail):
        return cls[: -len(tail)]
    return cls


def kinds(slot):
    return sorted(c for c in CLASSES if c != slot and is_a(c, slot))


# ---- Doc comments made readable ---------------------------------------------------------------

def clean_doc(doc):
    doc = doc.replace("\\n## ", " ").replace("\\n##", " ")
    doc = re.sub(r"\[member ([a-z_0-9]+)\]", lambda m: "‹" + re.sub(r"^is_", "", m.group(1)) + "›", doc)
    doc = re.sub(r"\[param ([a-z_0-9]+)\]", lambda m: m.group(1), doc)
    doc = re.sub(r"\s+", " ", doc).strip()
    return doc


def shorten(doc, limit):
    """The start of [doc]: whole sentences where they fit in [limit], else cut at a word."""
    doc = clean_doc(doc)
    if len(doc) <= limit:
        return doc
    cut = doc[:limit]
    ends = [m.end() for m in re.finditer(r"\.(?=\s)", cut)]
    ends = [end for end in ends if end >= min(70, limit // 2)]
    if ends:
        return cut[: ends[-1]]
    return cut[: cut.rfind(" ")].rstrip(",;:(") + " …"


def doc_html(text):
    """Escaped doc text with its ‹field› marks set as code."""
    out = esc(text)
    return re.sub(r"‹([a-z_0-9]+)›", r'<code>\1</code>', out)


def lead(cls, limit=120):
    """A short "reads as" for [cls]: its doc comment's opening quotation, or its first sentence."""
    doc = clean_doc(DOCS.get(cls, ""))
    if doc.startswith('"'):
        end = doc.find('"', 1)
        if 0 < end <= limit + 30:
            return doc[1:end]
    return shorten(doc, limit)


# ---- Fields -----------------------------------------------------------------------------------

def field_type(field, brief=False):
    kind = field["type"]
    if kind == "bool":
        return "yes / no"
    if kind == "int":
        default = field.get("default", "0")
        return "number" + ("" if default == "0" else " (%s)" % default)
    if kind == "string":
        return "text"
    if kind == "enum":
        return " | ".join(field["choices"])
    if kind == "enum_list":
        return "list of " + " | ".join(field["choices"])
    if kind == "string_list":
        return "list of text"
    if kind == "pair_list":
        return "pairs"
    family = FAMILY_OF_SLOT.get(field.get("slot", ""), field.get("slot", "?"))
    if field.get("slot") == "MmCardDefinition":
        family = "card: a res:// path, or written inside"
    if kind == "object_list":
        return family + ", one line each"
    return family


def written_key(field):
    return field["item"] or field["key"]


def own_fields(cls):
    """The fields a person writes for [cls], and whether it builds the rest of its parts itself."""
    fields = CLASSES[cls]["fields"]
    found = re.search(r"Authored with ([^:.]*)", DOCS.get(cls, ""))
    if not found and cls != "AffinityAbility":
        return fields, False
    base = CLASSES[cls]["base"]
    inherited = {f["name"] for f in CLASSES.get(base, {}).get("fields", [])}
    authored = set(re.findall(r"\[member ([a-z_0-9]+)\]", found.group(1))) if found else set()
    return [f for f in fields if f["name"] not in inherited or f["name"] in authored], True


def fields_html(fields, sep=" · "):
    parts = []
    for field in fields:
        key = esc(written_key(field))
        if field["type"] in ("enum",):
            parts.append('<span class="f"><code class="choice">%s</code> <span class="ft">%s</span></span>' % (key, esc(field_type(field))))
        else:
            parts.append('<span class="f"><code>%s</code> <span class="ft">%s</span></span>' % (key, esc(field_type(field))))
    return sep.join(parts)


def keys_html(cls, only=None):
    """[cls]'s written keys, comma-separated, choices in bold: for the family tables."""
    fields, _ = own_fields(cls)
    out = []
    for field in fields:
        if only is not None and written_key(field) not in only:
            continue
        out.append('<code class="%s">%s</code>' % ("choice" if field["type"] == "enum" else "", esc(written_key(field))))
    return ", ".join(out) if out else '<span class="muted">none</span>'


# ---- Code blocks ------------------------------------------------------------------------------

_KIND = re.compile(r"^[A-Z][A-Za-z0-9]+$")
_PLAIN_KEYS = {"name", "types", "subtype", "subtypes", "original_name", "card_name", "creature_types"}


def _line_html(line):
    comment = ""
    cut = None
    for index, character in enumerate(line):
        if character == "#" and (index == 0 or line[index - 1] in " \t"):
            cut = index
            break
    if cut is not None:
        comment = '<span class="c">%s</span>' % esc(line[cut:])
        line = line[:cut]
    if not line.strip():
        return esc(line) + comment
    found = re.match(r"^(\s*)([^:]+):(\s*)(.*?)(\s*)$", line)
    if not found:
        return esc(line) + comment
    indent, key, gap, value, tail = found.groups()
    value_html = esc(value)
    if key.strip() not in _PLAIN_KEYS and _KIND.match(value):
        value_html = '<span class="kind">%s</span>' % esc(value)
    elif value.startswith("res://"):
        value_html = '<span class="path">%s</span>' % esc(value)
    elif value.startswith("{"):
        value_html = '<span class="mana">%s</span>' % esc(value)
    return '%s<span class="k">%s</span>:%s%s%s%s' % (esc(indent), esc(key), gap, value_html, esc(tail), comment)


def card(text, new=(), numbers=False, cls="", dim=(), wrap=0):
    """A Card Spec as a code block. [new] lists the line numbers (from 1) to mark as just added."""
    lines = text.rstrip("\n").split("\n")
    rows = []
    for index, line in enumerate(lines, 1):
        classes = "ln"
        if index in new:
            classes += " new"
        if index in dim:
            classes += " dim"
        number = '<span class="no">%2d</span>' % index if numbers else ""
        rest = ""
        if wrap and len(line) > wrap and "res://" in line:
            cut = line.rindex("/") + 1
            line, rest = line[:cut], line[cut:]
        rows.append('<span class="%s">%s%s</span>' % (classes, number, _line_html(line) or " "))
        if rest:
            indent = " " * (len(line) - len(line.lstrip()) + 2)
            rows.append('<span class="%s">%s<span class="c">\u21aa</span> <span class="path">%s</span></span>' % (
                classes, indent, esc(rest)))
    return '<pre class="card %s">%s</pre>' % (cls, "".join(rows))


def shell(text):
    return '<pre class="shell">%s</pre>' % esc(text.rstrip("\n"))


def printed(text, bad=False):
    """What the card tool printed."""
    return '<pre class="out %s">%s</pre>' % ("bad" if bad else "", esc(text.rstrip("\n")))


def rules(lines):
    return '<div class="rules">%s</div>' % "<br>".join(esc(line) for line in lines)


def table(headers, rows, widths=None, cls=""):
    out = ['<table class="t %s %s">' % (cls, "keep" if len(rows) <= 9 else "")]
    if widths:
        out.append("<colgroup>%s</colgroup>" % "".join('<col style="width:%s">' % width for width in widths))
    if headers:
        out.append("<thead><tr>%s</tr></thead>" % "".join("<th>%s</th>" % header for header in headers))
    out.append("<tbody>")
    for row in rows:
        out.append("<tr>%s</tr>" % "".join("<td>%s</td>" % cell for cell in row))
    out.append("</tbody></table>")
    return "".join(out)


def note(kind, title, body):
    return '<div class="note %s"><div class="nt">%s</div><div class="nb">%s</div></div>' % (kind, title, body)


def annotated(rows):
    """Code beside what it means: each row is (code, note)."""
    out = ['<table class="anno">']
    for code_text, text in rows:
        code_lines = "\n".join(_line_html(line) for line in code_text.rstrip("\n").split("\n"))
        out.append('<tr><td class="ac"><pre>%s</pre></td><td class="an">%s</td></tr>' % (code_lines, text))
    out.append("</table>")
    return "".join(out)


def c(text):
    return "<code>%s</code>" % esc(text)


# ---- The reference, generated -----------------------------------------------------------------

def reference_entry(cls, slot, limit=215):
    name = short(cls, slot)
    fields, builds = own_fields(cls)
    used = COUNTS.get(cls, 0)
    example = EXAMPLES.get(cls)
    parts = ['<div class="ref"><div class="rh"><span class="rk">%s</span>' % esc(name)]
    if used and example:
        parts.append('<span class="ru">%d %s · e.g. %s</span>' % (used, "file" if used == 1 else "files", esc(example[1])))
    else:
        parts.append('<span class="ru">not yet used in Content</span>')
    parts.append("</div>")
    parts.append('<div class="rd">%s</div>' % doc_html(shorten(DOCS.get(cls, ""), limit)))
    if fields:
        parts.append('<div class="rf">%s</div>' % fields_html(fields))
    elif not builds:
        parts.append('<div class="rf none">no fields: written on one line</div>')
    if builds:
        parts.append('<div class="rf none">its other parts are built for it; write nothing else</div>')
    parts.append("</div>")
    return "".join(parts)
