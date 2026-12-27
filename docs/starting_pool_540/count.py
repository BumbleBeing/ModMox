"""Counts the creatures, and the noncreature cards by purpose, of docs/starting_pool_540.pdf from
Scryfall. Run it from the repo root:

    python3 -I docs/starting_pool_540/count.py
    python3 -I docs/starting_pool_540/count.py --list Blue

The Starting Pool is retired (game ADR 0124). It was the 540 cards a new run's first 90 were dealt
from, and the PDF's tables were the targets for giving it the makeup of a real core set. They are
kept only as a guide for drafting the ten two-color Packs (content/packs/), and this folder is
deleted once those are in. It holds no card list: the Starting Pool's own, content/starting_pool/,
are in git history before commit 4b278ac.

It prints the PDF's "Noncreature cards by purpose" table, with each group's creatures beside it
and a row for the average color. It does not print the PDF's counts of nonbasic lands, creatures
with removal, card types, mana values or rarities.

The pool counted here is not the Starting Pool. It is the booster cards of the last five core sets
(Foundations, Core Set 2021, Core Set 2020, Core Set 2019, Magic Origins), with basic lands,
duplicate printings and Foundations' Starter Collection (292 and up) left out: 1,302 cards, 260.4
a set. Each color is scaled to 87 cards, the multicolored and colorless cards by 540 / 1302, and
each row rounded by largest remainder so it sums to its total. Removal is Scryfall Tagger's
creature-removal tag; every other noncreature card's purpose is sorted by hand in purpose.py, and
one not named there is misc. --list prints a group's noncreature cards with the purpose each
counts under, for checking purpose.py or sorting new cards into it.

Scryfall's answers are cached in ~/.cache/starting_pool_540/ (--cache to put them elsewhere);
delete the cache to count from today's Scryfall.

The PDF is built from starting_pool_540.html beside this script, with LibreOffice, from the repo
root:

    soffice --headless --infilter="HTML (StarWriter)" --convert-to pdf:writer_pdf_Export \
        --outdir docs docs/starting_pool_540/starting_pool_540.html

LibreOffice's HTML import ignores CSS on tables, which is why their widths, borders, shading
and alignment are HTML attributes.
"""
import argparse
import json
import math
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from purpose import DRAW_NAMES, PUMP_NAMES  # noqa: E402

SETS = ["fdn", "m21", "m20", "m19", "ori"]
COLORS = ["White", "Blue", "Black", "Red", "Green"]
GROUPS = COLORS + ["Multicolored", "Colorless"]
GROUP_TOTALS = {"Multicolored": 32, "Colorless": 42}
PURPOSES = ["draw", "removal", "pump", "misc"]
HEADINGS = {"draw": "Card draw / advantage", "removal": "Removal", "pump": "Pump / trick", "misc": "Misc"}
POOL_SIZE = 1302


def search(cache, name, query):
    path = os.path.join(cache, name + ".json")
    if os.path.exists(path):
        with open(path) as f:
            return json.load(f)
    url = "https://api.scryfall.com/cards/search?" + urllib.parse.urlencode({"q": query, "unique": "prints"})
    cards = []
    while url:
        request = urllib.request.Request(url, headers={"User-Agent": "card-stats-script/1.0", "Accept": "application/json"})
        try:
            with urllib.request.urlopen(request) as response:
                page = json.load(response)
        except urllib.error.HTTPError as error:
            if error.code != 404:
                raise
            page = {"data": [], "has_more": False}
        cards += page["data"]
        url = page.get("next_page") if page.get("has_more") else None
        time.sleep(0.12)
    os.makedirs(cache, exist_ok=True)
    with open(path, "w") as f:
        json.dump(cards, f)
    return cards


def collector_number(card):
    match = re.match(r"\d+", card["collector_number"])
    return int(match.group()) if match else 9999


def oracle_id(card):
    return card.get("oracle_id") or card["card_faces"][0]["oracle_id"]


def pool(cache):
    cards = []
    for code in SETS:
        seen = set()
        for card in sorted(search(cache, code, f"e:{code} is:booster"), key=collector_number):
            if "Basic" in card["type_line"] and "Land" in card["type_line"]:
                continue
            if code == "fdn" and collector_number(card) >= 292:
                continue
            if oracle_id(card) in seen:
                continue
            seen.add(oracle_id(card))
            cards.append(card)
    return cards


def group(card):
    if "Land" in card["type_line"] and "Creature" not in card["type_line"]:
        return "Nonbasic land"
    colors = card["colors"] if "colors" in card else card["card_faces"][0]["colors"]
    if len(colors) > 1:
        return "Multicolored"
    if not colors:
        return "Colorless"
    return {"W": "White", "U": "Blue", "B": "Black", "R": "Red", "G": "Green"}[colors[0]]


def purpose(card, removal):
    if (card["set"], oracle_id(card)) in removal:
        return "removal"
    if card["name"] in DRAW_NAMES:
        return "draw"
    if card["name"] in PUMP_NAMES:
        return "pump"
    return "misc"


def largest_remainder(values, total):
    rounded = {k: math.floor(v) for k, v in values.items()}
    for k in sorted(values, key=lambda k: rounded[k] - values[k])[: total - sum(rounded.values())]:
        rounded[k] += 1
    return rounded


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--cache", default=os.path.expanduser("~/.cache/starting_pool_540"))
    parser.add_argument("--list", metavar="GROUP", choices=GROUPS)
    args = parser.parse_args()

    cards = pool(args.cache)
    assert len(cards) == POOL_SIZE, f"{len(cards)} cards in the pool, not {POOL_SIZE}"
    tagged = search(args.cache, "tag_creature-removal",
                    "(" + " or ".join("e:" + code for code in SETS) + ") is:booster -t:creature -t:land otag:creature-removal")
    removal = {(card["set"], oracle_id(card)) for card in tagged}
    noncreature = [c for c in cards if group(c) in GROUPS and "Creature" not in c["type_line"]]

    if args.list:
        for card in sorted((c for c in noncreature if group(c) == args.list), key=lambda c: c["name"]):
            print(f"{purpose(card, removal):8} {card['set']}  {card['name']}  ({card['type_line']})")
        return

    named = {c["name"] for c in noncreature if purpose(c, removal) in ("draw", "pump")}
    unmatched = (DRAW_NAMES | PUMP_NAMES) - named
    assert not unmatched, f"purpose.py names cards not in the pool: {sorted(unmatched)}"

    counts = {g: dict.fromkeys(["creature"] + PURPOSES, 0) for g in GROUPS}
    for card in cards:
        if group(card) in GROUPS:
            counts[group(card)]["creature" if "Creature" in card["type_line"] else purpose(card, removal)] += 1

    rows = {}
    for g in COLORS:
        size = sum(counts[g].values())
        rows[g] = largest_remainder({k: v * 87 / size for k, v in counts[g].items()}, 87)
    for g, total in GROUP_TOTALS.items():
        rows[g] = largest_remainder({k: v * 540 / POOL_SIZE for k, v in counts[g].items()}, total)
    average = {k: sum(counts[g][k] * 87 / sum(counts[g].values()) for g in COLORS) / 5 for k in counts["White"]}
    rows["Average color"] = largest_remainder(average, 87)

    print(f"{'Group':14}{'Creature':>10}" + "".join(f"{HEADINGS[k]:>23}" for k in PURPOSES) + f"{'Noncreature':>13}")
    for g in GROUPS + ["Average color"]:
        row = rows[g]
        print(f"{g:14}{row['creature']:>10}" + "".join(f"{row[k]:>23}" for k in PURPOSES)
              + f"{sum(row[k] for k in PURPOSES):>13}")
    print(f"{'Total':14}{sum(rows[g]['creature'] for g in GROUPS):>10}"
          + "".join(f"{sum(rows[g][k] for g in GROUPS):>23}" for k in PURPOSES)
          + f"{sum(rows[g][k] for g in GROUPS for k in PURPOSES):>13}")


if __name__ == "__main__":
    main()
