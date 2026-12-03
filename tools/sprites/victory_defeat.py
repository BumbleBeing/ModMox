"""Draws the letters of Victory and Defeat, each into its own 32 x 32 sprite.

    python3 -I tools/sprites/victory_defeat.py

The words an encounter ends on, in the Logo's blocky letters: capitals at the height of its M,
drawn from the masks in tools/sprites/victory_defeat.txt and outlined, lit, shaded and faded
as logo.py draws the Logo's (draw_letter), each casting the Logo's shadow a few pixels down in
its own picture. Victory is white tinged with gold, a touch warmer than the Logo's "Mod", and
Defeat white tinged with red.

Each word's letters go to their own folder, one sprite to each letter however often it comes:
ui/sprites/encounter/victory/v.png, i.png, ... and ui/sprites/encounter/defeat/d.png, e.png,
... The T of each word is its own, in its word's tint.

The words are set as the Logo's characters are (logo.py's place, counted over the capitals'
rows), and how is written to ui/sprites/encounter/end_words.json for EndWord, which draws them:
for each word, its letters' sprites in order, where each sets its 32 x 32 cell from the left
of the word, and the word's width, all in the sprites' own pixels. A letter's shadow falls
straight down, so the letters drawn one by one with theirs look as the word does with its own.

Also writes a review sheet to tools/sprites/preview/victory_defeat.png: both words set at
four, two and one times their size on the main menu's window and on a dark ground, then every
sprite at four times on its 32 x 32 cell.
"""
import importlib.util
import json
import os
import sys

from PIL import Image

sys.dont_write_bytecode = True

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GRID = os.path.join(ROOT, "tools", "sprites", "victory_defeat.txt")
LOGO = os.path.join(ROOT, "tools", "sprites", "logo.py")
OUT = os.path.join(ROOT, "ui", "sprites", "encounter")
SETTING = os.path.join(OUT, "end_words.json")
SHEET = os.path.join(ROOT, "tools", "sprites", "preview", "victory_defeat.png")

# Each word, its letters' masks in order and its tint: the shaded edge, the face's deeper tone,
# its lighter one, and the lit edge, as logo.py's TINTS have them.
WORDS = {
    "victory": ("VICTORY", ["#d9a948", "#f8e3ad", "#fff7dc", "#ffffff"]),
    "defeat": ("DEFEAT", ["#c9503f", "#fad4c4", "#fff3ec", "#ffffff"]),
}
# How the words are set: the room between two letters, counted over the rows of the capitals.
SPACE = 50
SPACE_ROWS = range(3, 28)
PAD = 12


def load_logo():
    """logo.py, for its letter drawing, its spacing and its shadow."""
    spec = importlib.util.spec_from_file_location("logo", LOGO)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def draw_words(logo):
    """Each word's letters in order, by the word: each its mask's name and its picture,
    without the shadow."""
    masks = logo.read_masks(GRID)
    filled = [y for rows in masks.values() for y in range(logo.SIZE) if "#" in rows[y]]
    turn = min(filled) + (max(filled) - min(filled) + 1) * logo.FACE_TURN
    words = {}
    for word, (letters, tint) in WORDS.items():
        drawn = {letter: logo.draw_letter(masks[letter], tint, turn) for letter in set(letters)}
        words[word] = [(letter, drawn[letter]) for letter in letters]
    return words


def sprite(logo, letter):
    """The sprite of [param letter]: the letter alone, with the shadow it casts."""
    return logo.draw_logo([letter], [0], logo.SIZE)


def setting(logo, words):
    """Where each letter of each of [param words] sets its cell, and how wide the word is."""
    setting = {}
    for word, letters in words.items():
        places, width = logo.place([[picture] for _, picture in letters], SPACE, SPACE_ROWS)
        setting[word] = {"letters": [letter.lower() for letter, _ in letters], "places": places, "width": width}
    return setting


def review_sheet(logo, words, placed):
    """Both words of [param words] set at four, two and one times their size on the window and
    on a dark ground, as [param placed] has them, then every sprite at four times on its cell."""
    set_words = []
    for word, letters in words.items():
        cells = [picture for _, picture in letters]
        set_words.append(logo.draw_logo(cells, placed[word]["places"], placed[word]["width"]))
    side = logo.SIZE * 4
    most = max(len(dict(letters)) for letters in words.values())
    width = max(max(word.width for word in set_words) * 4 + PAD * 2, PAD + most * (side + PAD))
    strips = []
    for scale in (4, 2, 1):
        for ground in (logo.WINDOW, logo.DARK):
            for word in set_words:
                big = word.resize((word.width * scale, word.height * scale), Image.NEAREST)
                strip = Image.new("RGBA", (width, big.height + PAD), ground + (255,))
                strip.alpha_composite(big, (PAD, PAD // 2))
                strips.append(strip)
    for letters in words.values():
        strip = Image.new("RGBA", (width, side + PAD * 2), logo.WINDOW + (255,))
        # Each letter once, in the order the word first has it.
        for number, picture in enumerate(dict(letters).values()):
            x = PAD + number * (side + PAD)
            strip.paste(logo.DARK + (255,), (x, PAD, x + side, PAD + side))
            strip.alpha_composite(sprite(logo, picture).resize((side, side), Image.NEAREST), (x, PAD))
        strips.append(strip)
    sheet = Image.new("RGBA", (width, sum(strip.height for strip in strips)), logo.DARK + (255,))
    y = 0
    for strip in strips:
        sheet.alpha_composite(strip, (0, y))
        y += strip.height
    return sheet


def main():
    logo = load_logo()
    words = draw_words(logo)
    written = 0
    for word, letters in words.items():
        folder = os.path.join(OUT, word)
        os.makedirs(folder, exist_ok=True)
        for letter, picture in dict(letters).items():
            sprite(logo, picture).save(os.path.join(folder, letter.lower() + ".png"))
            written += 1
    placed = setting(logo, words)
    with open(SETTING, "w") as file:
        json.dump(placed, file, indent="\t", sort_keys=True)
        file.write("\n")
    os.makedirs(os.path.dirname(SHEET), exist_ok=True)
    review_sheet(logo, words, placed).save(SHEET)
    print("OK: %d letters of %d x %d in %s, set in %s, sheet at %s" % (
        written, logo.SIZE, logo.SIZE, ", ".join(os.path.relpath(os.path.join(OUT, word), ROOT) for word in words),
        os.path.relpath(SETTING, ROOT), os.path.relpath(SHEET, ROOT)))


if __name__ == "__main__":
    main()
