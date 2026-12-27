"""Builds docs/card_spec_guide.pdf, the contributor's guide to writing Card Specs.

    python3 -I tools/card_spec_guide/build.py                    build it
    python3 -I tools/card_spec_guide/build.py --if-stale         build it only if the primitives have changed
    python3 -I tools/card_spec_guide/build.py --accept-examples  keep what the card tool prints for examples/ today
    python3 -I tools/card_spec_guide/build.py --hook             --if-stale, as Claude Code's Stop hook runs it

The reference (Appendix A, the choice lists, every count) is read from the engine by the Card Spec reader's own
reflection (dump.gd) and from `card_tool.gd primitives`; the phrase book (snippets.py) and the example files
(examples/) are checked by the card tool on every build, and a build stops rather than print a guide whose
hand-written parts the engine has left behind. It needs Godot (GODOT, as tools/test.sh takes it), pdftotext and
a headless Chromium (CHROMIUM, or the one Playwright keeps in ~/.cache/ms-playwright).

--hook exits 0 without a word when there is nothing to do or nothing it can do yet (no change, the engine
mid-change, a test run going, a worktree), and exits 2, which wakes Claude, when the guide's own text needs a
hand: once for each state of the engine, never twice running."""
import fcntl
import json
import os
import subprocess
import sys

sys.dont_write_bytecode = True  # No __pycache__ beside the tools.
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import gather
from paths import CACHE, EXPECTED, OUT_PDF, ROOT, STAMP

BUSY = "gut_cmdln.gd|tournament_runner.gd|calibration_runner.gd"


def read_stamp():
    try:
        return json.load(open(STAMP))
    except (OSError, ValueError):
        return {}


def write_stamp(sources, guide):
    json.dump({"sources": sources, "guide": guide}, open(STAMP, "w"), indent=1)
    open(STAMP, "a").write("\n")


def check_listings():
    """The worked examples print each card's file a step at a time, so they are held to the files themselves."""
    import part1
    import part3
    pairs = [("part1.BOLT", part1.BOLT, gather.REAL_EXAMPLES[0]), ("part3.GATEKEEPER", part3.GATEKEEPER, gather.REAL_EXAMPLES[1]),
        ("part3.BEVEL", part3.BEVEL, "tools/card_spec_guide/examples/bevel_in_riches.card")]
    for name, listing, path in pairs:
        if listing.strip() != open(os.path.join(ROOT, path), encoding="utf-8").read().strip():
            raise gather.GuideStale("%s is no longer what %s holds: rewrite that worked example in section 12 "
                "(its listing, the lines each step marks and the line numbers its text names)." % (name, path))


def build(if_stale, quiet):
    """Returns what happened: "fresh", "unchanged" or "built"."""
    stamp = read_stamp()
    sources = gather.sources_hash()
    if if_stale and stamp.get("sources") == sources and os.path.exists(OUT_PDF):
        return "fresh"
    guide = gather.gather()
    check_listings()
    if if_stale and stamp.get("guide") == guide and os.path.exists(OUT_PDF):
        write_stamp(sources, guide)
        return "unchanged"
    import render
    pages, sections, stable = render.build(OUT_PDF)
    write_stamp(sources, guide)
    if not quiet:
        print("%s: %d pages, %d kinds of part, %d Card Specs read%s" % (os.path.relpath(OUT_PDF, ROOT), pages,
            render.META["kinds"], render.META["files"], "" if stable else " (the contents' page numbers moved)"))
    return "built"


def hook():
    try:
        event = json.load(sys.stdin)
    except ValueError:
        event = {}
    if os.path.isfile(os.path.join(ROOT, ".git")):
        return 0  # A worktree: the main checkout rebuilds once the work is merged, so branches never fight over the PDF.
    if not gather.godot() or subprocess.run(["pgrep", "-f", BUSY], capture_output=True).returncode == 0:
        return 0
    os.makedirs(CACHE, exist_ok=True)
    lock = open(os.path.join(CACHE, "lock"), "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        return 0
    reported = os.path.join(CACHE, "reported")
    try:
        outcome = build(True, True)
    except gather.EngineNotReady as error:
        open(os.path.join(CACHE, "last_error.txt"), "w").write(str(error))
        return 0
    except gather.GuideStale as error:
        state = gather.sources_hash()
        seen = open(reported).read() if os.path.exists(reported) else ""
        if seen == state or event.get("stop_hook_active"):
            return 0
        open(reported, "w").write(state)
        print("docs/card_spec_guide.pdf was not rebuilt after the primitives changed, because the guide's "
            "hand-written parts need bringing up to date first.\n%s\nThen run: python3 -I "
            "tools/card_spec_guide/build.py" % error, file=sys.stderr)
        return 2
    except (subprocess.SubprocessError, OSError, SystemExit) as error:
        open(os.path.join(CACHE, "last_error.txt"), "w").write(str(error))
        return 0
    if outcome == "built":
        print(json.dumps({"systemMessage": "The primitives changed: docs/card_spec_guide.pdf was rebuilt."}))
    return 0


def main(arguments):
    if "--hook" in arguments:
        return hook()
    if not gather.godot():
        sys.exit("Godot not found. Set GODOT=/path/to/Godot_v4.7.2-stable_linux.x86_64")
    if "--accept-examples" in arguments:
        os.makedirs(CACHE, exist_ok=True)
        open(EXPECTED, "w", encoding="utf-8").write(gather.example_output())
        print("Kept in %s" % os.path.relpath(EXPECTED, ROOT))
        return 0
    try:
        outcome = build("--if-stale" in arguments, False)
    except gather.EngineNotReady as error:
        sys.exit("Godot could not read the primitives; the guide is as it was.\n%s" % error)
    except gather.GuideStale as error:
        sys.exit("The guide is as it was.\n%s" % error)
    if outcome != "built":
        print("The guide is up to date.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
