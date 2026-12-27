"""Where the Card Spec guide's builder finds things and leaves them."""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
# What a build gathers from the engine and Content, and the HTML it prints from. Never committed.
CACHE = os.path.join(ROOT, ".godot", "card_spec_guide")
EXAMPLES = os.path.join(HERE, "examples")
EXPECTED = os.path.join(EXAMPLES, "expected.txt")
OUT_PDF = os.path.join(ROOT, "docs", "card_spec_guide.pdf")
# What the guide was last built from: build.py --if-stale compares against it.
STAMP = os.path.join(HERE, "stamp.json")
