"""Gathers what the Card Spec guide is built from: every primitive's fields as the Card Spec reader sees them,
the engine's doc comments, how often Content uses each kind, and what the card tool prints for the guide's own
phrase book and example files."""
import collections
import glob
import hashlib
import json
import os
import re
import shutil
import subprocess

from paths import CACHE, EXAMPLES, EXPECTED, HERE, ROOT
from snippets import ENTRIES, HEADERS

GODOT_DEFAULT = "~/Desktop/Godot_v4.7.2-stable_linux.x86_64"
CARD_TOOL = "res://tools/cards/card_tool.gd"
# The two real cards the worked examples build, checked beside the guide's own example files.
REAL_EXAMPLES = ["content/cards/alpha/lightning_bolt.card", "content/cards/modern_horizons_3/molten_gatekeeper.card"]
CONTENT_FOLDERS = ["content/cards", "content/tokens", "content/potions", "content/emblems"]
# Everything a change to which could change the guide: the cheap first look of build.py --if-stale.
SOURCE_GLOBS = ["addons/modmox_rules/src/**/*.gd", "ui/cards/*_text.gd", "tools/cards/*.gd", "content/tokens/*.card",
    "tools/card_spec_guide/*.py", "tools/card_spec_guide/*.gd", "tools/card_spec_guide/examples/*"] + REAL_EXAMPLES


class EngineNotReady(Exception):
    """Godot could not load the project's scripts: the engine is mid-change, so there is nothing to build from."""


class GuideStale(Exception):
    """The engine has moved away from something the guide's hand-written parts say."""


def godot():
    for candidate in (os.environ.get("GODOT", ""), os.path.expanduser(GODOT_DEFAULT), shutil.which("godot") or ""):
        if candidate and os.path.isfile(candidate) and os.access(candidate, os.X_OK):
            return candidate
    return ""


def _run(arguments, timeout=300):
    result = subprocess.run([godot(), "--headless", "--path", ROOT, "-s"] + arguments,
        capture_output=True, text=True, timeout=timeout)
    lines = (result.stdout + result.stderr).split("\n")
    return "\n".join(line for line in lines if not line.startswith("Godot Engine v")).strip("\n") + "\n"


def sources_hash():
    digest = hashlib.sha256()
    paths = set()
    for pattern in SOURCE_GLOBS:
        paths.update(glob.glob(os.path.join(ROOT, pattern), recursive=True))
    for path in sorted(paths):
        if os.path.isfile(path):
            digest.update(os.path.relpath(path, ROOT).encode() + b"\0" + open(path, "rb").read() + b"\0")
    return digest.hexdigest()


def gather_dump():
    path = os.path.join(CACHE, "dump.json")
    if os.path.exists(path):
        os.remove(path)
    output = _run(["res://tools/card_spec_guide/dump.gd", "--", path])
    try:
        dump = json.load(open(path))
    except (OSError, ValueError):
        raise EngineNotReady(output.strip()[-2000:])
    if not dump.get("classes") or "SCRIPT ERROR" in output or "Parse Error" in output:
        raise EngineNotReady(output.strip()[-2000:])
    return dump


def gather_docs():
    text = _run([CARD_TOOL, "--", "primitives"])
    if not re.search(r"^[A-Za-z0-9]+ < [A-Za-z0-9]+: ", text, re.M):
        raise EngineNotReady(text.strip()[-2000:])
    open(os.path.join(CACHE, "primitives.txt"), "w", encoding="utf-8").write(text)
    return text


def _check(paths):
    """What the card tool prints for [paths], less its closing count."""
    text = _run([CARD_TOOL, "--", "check"] + paths)
    return "\n".join(line for line in text.split("\n") if not line.startswith("Checked ")).strip("\n") + "\n"


def gather_snippets():
    """Checks every phrase-book entry and keeps the rules text printed for each."""
    folder = os.path.join(CACHE, "snips")
    os.makedirs(folder, exist_ok=True)
    paths = []
    for index, (_group, _phrase, header, block, _note) in enumerate(ENTRIES):
        path = os.path.join(folder, "s%03d.card" % index)
        open(path, "w", encoding="utf-8").write(HEADERS[header] + "\n" + block)
        paths.append(path)
    texts = {}
    problems = []
    current = None
    for line in _check(paths).split("\n"):
        found = re.match(r"^\S*s(\d+)\.card: (.*)$", line)
        if found and found.group(2).startswith("line "):
            problems.append('"%s": %s' % (ENTRIES[int(found.group(1))][1], found.group(2)))
            current = None
        elif found:
            current = int(found.group(1))
            texts[current] = []
        elif line.startswith("    ") and current is not None:
            texts[current].append(line.strip())
    for index, entry in enumerate(ENTRIES):
        if index not in texts and not any(problem.startswith('"%s"' % entry[1]) for problem in problems):
            problems.append('"%s": the card tool printed nothing for it' % entry[1])
    if problems:
        raise GuideStale("The phrase book in tools/card_spec_guide/snippets.py no longer checks:\n  "
            + "\n  ".join(problems))
    snips = {str(index): lines for index, lines in texts.items()}
    json.dump(snips, open(os.path.join(CACHE, "snips.json"), "w"), indent=1)
    return snips


def example_output():
    """What the card tool prints today for the worked examples and the deliberate mistakes."""
    names = sorted(name for name in os.listdir(EXAMPLES) if name.endswith(".card"))
    text = _check(REAL_EXAMPLES + [os.path.join(EXAMPLES, name) for name in names])
    return text.replace("res://tools/card_spec_guide/examples/", "")


def gather_examples():
    """Holds the tool's answers that sections 10 and 12 quote to what the tool answers today."""
    text = example_output()
    open(os.path.join(CACHE, "examples.txt"), "w", encoding="utf-8").write(text)
    expected = open(EXPECTED, encoding="utf-8").read() if os.path.exists(EXPECTED) else ""
    if text != expected:
        want, got = expected.split("\n"), text.split("\n")
        new = [line for line in got if line not in want][:12]
        gone = [line for line in want if line not in got][:12]
        raise GuideStale("The card tool no longer answers the guide's examples as sections 10 and 12 quote it.\n"
            "Now printed:\n  " + ("\n  ".join(new) or "(nothing new)") + "\nNo longer printed:\n  "
            + ("\n  ".join(gone) or "(nothing)") + "\nCorrect the quotes in part2.py and part3.py, then run "
            "build.py --accept-examples (the whole output is in .godot/card_spec_guide/examples.txt).")
    return text


# ---- How often Content uses each kind ------------------------------------------------------------

def _parse(text):
    root = {"depth": -1, "children": [], "key": "", "value": ""}
    stack = [root]
    for raw in text.split("\n"):
        body = re.sub(r"(^|\s)#.*$", "", raw).rstrip()
        if not body.strip():
            continue
        depth = (len(body) - len(body.lstrip())) // 2
        key, _, value = body.strip().partition(":")
        node = {"depth": depth, "children": [], "key": key.strip(), "value": value.strip()}
        while stack[-1]["depth"] >= depth:
            stack.pop()
        stack[-1]["children"].append(node)
        stack.append(node)
    return root


def gather_usage(dump):
    classes = dump["classes"]

    def is_a(cls, ancestor):
        while cls:
            if cls == ancestor:
                return True
            cls = classes.get(cls, {}).get("base", "")
        return False

    def resolve(name, slot):
        tail = slot[2:] if slot.startswith("Mm") and len(slot) > 2 and slot[2].isupper() else slot
        for candidate in (name + tail, name):
            if candidate in classes and is_a(candidate, slot):
                return candidate
        return ""

    def walk(cls, nodes, found):
        fields = {}
        for field in classes[cls]["fields"]:
            fields[field["key"]] = field
            if field["item"]:
                fields[field["item"]] = field
        for node in nodes:
            field = fields.get(node["key"])
            if field is None or "slot" not in field:
                continue
            slot, value = field["slot"], node["value"]
            if value.startswith("res://") or value == "none" or slot in ("MmManaCost", "Script"):
                continue
            if slot == "MmCardDefinition":
                walk("MmCardDefinition", node["children"], found)
                continue
            if is_a("ConstantValue", slot) and re.fullmatch(r"-?\d+", value):
                found.append("ConstantValue")
                continue
            kind = slot if value == "" else resolve(value, slot)
            if kind:
                found.append(kind)
                walk(kind, node["children"], found)

    counts = collections.Counter()
    example = {}
    files = []
    for folder in CONTENT_FOLDERS:
        files += glob.glob(os.path.join(ROOT, folder, "**", "*.card"), recursive=True)
    for path in sorted(files):
        text = open(path, encoding="utf-8").read()
        found = []
        walk("MmCardDefinition", _parse(text)["children"], found)
        named = re.search(r"^name: (.*)$", text, re.M)
        entry = (text.count("\n"), named.group(1) if named else os.path.basename(path), os.path.relpath(path, ROOT))
        for kind in set(found):
            counts[kind] += 1
            is_card = "/cards/" in path
            if kind not in example or (is_card and (not example[kind][3] or entry[0] < example[kind][0])):
                example[kind] = entry + (is_card,)
    usage = {"files": len(files), "counts": counts, "example": {kind: list(entry[:3]) for kind, entry in example.items()}}
    json.dump(usage, open(os.path.join(CACHE, "usage.json"), "w"), indent=1)
    return usage


def gather():
    """Everything a build needs, left in the cache. Returns the hash of what the guide says about the engine:
    it changes when a primitive is added, loses or gains a field or a choice, has its doc comment reworded, or
    prints different words, and not when Content only uses the kinds more or less."""
    os.makedirs(CACHE, exist_ok=True)
    dump = gather_dump()
    docs = gather_docs()
    snips = gather_snippets()
    examples = gather_examples()
    gather_usage(dump)
    digest = hashlib.sha256()
    for part in (json.dumps(dump, sort_keys=True), docs, json.dumps(snips, sort_keys=True), examples):
        digest.update(part.encode() + b"\0")
    for path in sorted(glob.glob(os.path.join(HERE, "*.py")) + glob.glob(os.path.join(HERE, "*.gd"))):
        digest.update(open(path, "rb").read() + b"\0")
    return digest.hexdigest()
