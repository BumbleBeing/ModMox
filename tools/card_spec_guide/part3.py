"""The guide, section 12 and Appendix A: the three worked examples, and every kind, generated from the engine."""
from lib import *
from part1 import BOLT

GATEKEEPER = """name: Molten Gatekeeper
mana_cost: {2}{R}
types: Artifact Creature — Golem
power: 2
toughness: 3
rarity: common

ability: Triggered
  trigger: ZoneChange
    origin: any
    destination: battlefield
    filter: AllOf
      filter: HasCardType
        card_type: creature
      filter: Not
        filter: IsSource
    whose: you
  effect: DealDamage
    amount: 1
    recipients: EachOpponent

ability: Unearth
  mana_cost: {R}
"""

BEVEL = """name: Bevel in Riches
mana_cost: {2}{R}
types: Enchantment
rarity: uncommon

ability: Triggered
  trigger: StepBegan
    step: upkeep
    whose: you
  effect: CreateToken
    token: res://content/tokens/treasure.card

ability: Activated
  mana_cost: {1}
  cost: SacrificePermanents
    filter: HasCardType
      card_type: artifact
  target:
    filter: AnyOf
      filter: IsPlayer
        whose: any
      filter: HasCardType
        card_type: creature
    among: players_and_permanents
  effect: DealDamage
    amount: 1
    recipients: Target
"""


def face(name, cost, type_line, text, stats=""):
    lines = "".join("<p>%s</p>" % line for line in text)
    return ('<div class="face"><div class="fh"><span class="fn">%s</span><span class="fm">%s</span></div>'
        '<div class="fty">%s</div><div class="fx">%s</div>%s</div>') % (
        esc(name), esc(cost), esc(type_line), lines, '<div class="fp">%s</div>' % esc(stats) if stats else "")


def step(number, title, body):
    return '<div class="wstep"><h3><span class="wn">Step %d</span>%s</h3>%s</div>' % (number, title, body)


def first_lines(text, count):
    return "\n".join(text.split("\n")[:count]) + "\n"


def example_bolt():
    out = ['<h2 id="ex1">12.1 Lightning Bolt: a simple card</h2>']
    out.append('<div class="exhead">' + face("Lightning Bolt", "{R}", "Instant",
        ["Lightning Bolt deals 3 damage to any target."]) +
        '<div><p>One line of text and no surprises: one ability, one target, one effect. It is the whole format in '
        '16 lines, and the card every other "deals N damage to any target" is copied from.</p>'
        '<p class="small">Alpha · common · <code>content/cards/alpha/lightning_bolt.card</code></p></div></div>')

    out.append(step(1, "Write the header", '<p>Four characteristics, four lines. An instant has no power or '
        'toughness, so there is nothing more. (For a real card, <code>$TOOL write "Lightning Bolt"</code> writes '
        'exactly these lines.)</p>' + card(first_lines(BOLT, 4), new={1, 2, 3, 4}, numbers=True)))

    out.append(step(2, "Decide the ability's shape", '<p>The card has one sentence, and it is what an instant '
        'does as it resolves. That is a <code>Spell</code> ability. Leave a blank line after the header and open '
        'the block.</p>' + card(first_lines(BOLT, 6), new={6}, numbers=True)))

    out.append(step(3, "Write what it targets", '<p>The sentence says "target" once, so the ability gets one '
        '<code>target:</code> block, indented under it. Two questions fill it in.</p>'
        '<p><b>What may be chosen?</b> "Any target" means a player or a creature, since this game has no '
        'planeswalkers. "Or" is the Filter <code>AnyOf</code>, holding the two things it may be: '
        '<code>IsPlayer</code> and <code>HasCardType</code>. Each of those has a choice, and every choice is written: '
        '<code>whose: any</code> for any player, <code>card_type: creature</code>.</p>'
        '<p><b>Where is it?</b> On the battlefield or a player: <code>among: players_and_permanents</code>. It is '
        'the default, and it is a choice, so it is written.</p>'
        + card(first_lines(BOLT, 13), new=set(range(7, 14)), numbers=True)))

    out.append(step(4, "Write what it does", '<p>"Deals 3 damage to" is the Effect <code>DealDamage</code>. Its '
        '<code>amount</code> is a Value, and a printed number is written bare. Its <code>recipients</code> is a '
        'Selection: <code>Target</code>, which finds what the block above chose. The <code>effect:</code> line sits '
        'level with <code>target:</code>, because both belong to the ability.</p>'
        + card(BOLT, new={14, 15, 16}, numbers=True)))

    out.append(step(5, "Check it, and read what comes back",
        shell("$TOOL check content/cards/alpha/lightning_bolt.card")
        + printed("res://content/cards/alpha/lightning_bolt.card: Lightning Bolt\n    Lightning Bolt deals 3 damage to any target.")
        + '<p>No problems, and the text is the card\'s, word for word. Had lines 10 and 13 been forgotten, two '
        'of the choices, the tool would have said so, naming the part each belongs to and the words it may take:</p>'
        + printed('lightning_bolt.card: line 9: IsPlayer leaves out "whose", one of: any, you, opponent. Every choice is written\n'
            'lightning_bolt.card: line 7: TargetRequirement leaves out "among", one of: players_and_permanents, spells,\n'
            '    graveyard_cards, abilities. Every choice is written', bad=True)))

    out.append(step(6, "Notice what was not written", '<div class="keep"><p>The file is short because every field at its default '
        'is left out. Each of these would have been true to write, and each is unsaid:</p>'
        + table(["Left out", "Because"], [
            [c("most: 1") + " on the target", "A target requirement chooses one thing unless it says otherwise."],
            [c("up_to: no") + ", " + c("any_number: no") + ", " + c("other: no"), "A yes-or-no field is left out at <code>no</code>."],
            [c("target_index: 0") + " under " + c("Target"), "<code>Target</code> finds the first <code>target:</code> block unless told another."],
            [c("source:") + " on the effect", "The damage comes from the spell itself, which is what an empty <code>source</code> means."],
            [c("each_source: no") + ", " + c("divided: no"), "Plain damage, not divided."],
        ], widths=["42%", "58%"]) + '</div>'))
    return "".join(out)


def example_gatekeeper():
    out = ['<h2 id="ex2">12.2 Molten Gatekeeper: a card that departs from the pattern</h2>']
    out.append('<div class="exhead">' + face("Molten Gatekeeper", "{2}{R}", "Artifact Creature — Golem",
        ["Whenever another creature you control enters, this creature deals 1 damage to each opponent.",
         "Unearth {R} ({R}: Return this card from your graveyard to the battlefield. It gains haste. Exile it at the "
         "beginning of the next end step or if it would leave the battlefield. Unearth only as a sorcery.)"], "2/3") +
        '<div><p>Two abilities in 23 lines, and almost nothing in them is written the way the card says it. '
        'Lightning Bolt\'s words map to lines one for one. Here they do not, and learning where they part is most '
        'of learning the format.</p>'
        '<p class="small">Modern Horizons 3 · common · '
        '<code>content/cards/modern_horizons_3/molten_gatekeeper.card</code></p></div></div>')

    out.append('<h3 class="plain">Where it departs from Lightning Bolt</h3>')
    out.append(table(["The card says", "The file says", "Why"], [
        ["Artifact Creature — Golem, 2/3", "a type line of three words, and " + c("power:") + " / " + c("toughness:"),
         "Two card types and a subtype share the one line. A creature always writes both numbers."],
        ["two paragraphs", "two " + c("ability:") + " blocks", "One block to an ability, in the card's order."],
        ["\"Whenever … enters\"", c("trigger: ZoneChange") + " with " + c("origin: any") + " and " + c("destination: battlefield"),
         "There is no \"enters\" kind. Entering is a move to the battlefield from anywhere, and both zones are choices, so both are written though they are the defaults."],
        ["\"another creature\"", c("AllOf") + " of " + c("HasCardType") + " and " + c("Not") + " / " + c("IsSource"),
         "There is no \"another\" either. It is \"a creature\" and \"not this one\"."],
        ["\"you control\"", c("whose: you") + " on the trigger", "A trigger says whose with its own choice. No <code>ControlledBy</code> filter is written."],
        ["\"to each opponent\"", c("recipients: EachOpponent") + ", and no " + c("target:"), "Nothing is targeted. The effect's Selection finds the opponent by itself."],
        ["\"this creature deals\"", "nothing", "An effect's damage comes from the ability's own source unless it says otherwise."],
        ["\"Unearth {R}\"", c("ability: Unearth") + " and one " + c("mana_cost:"), "The keyword builds its own effects. Its cost is the only thing left to say."],
        ["the reminder text in parentheses", "nothing", "Reminder text is not rules. Those words are what <code>Unearth</code> already means."],
    ], widths=["24%", "33%", "43%"], cls="dense"))

    out.append(step(1, "Write the header", '<p>The type line holds two card types and, after the em dash, a '
        'subtype. A creature gets <code>power</code> and <code>toughness</code>, between the type line and the '
        'Rarity.</p>' + card(first_lines(GATEKEEPER, 6), new=set(range(1, 7)), numbers=True)))

    out.append(step(2, "Split the text into abilities", '<p>Strike the parentheses first. What is left is two '
        'abilities: a "Whenever", which is <code>Triggered</code>, and a keyword with a cost. A triggered ability '
        'is always the same three questions: <i>when</i> (its <code>trigger</code>), <i>to whom</i> (its targets, if '
        'any) and <i>what</i> (its effects).</p>'))

    out.append(step(3, "Write the trigger, a word at a time", '<p>"Whenever another creature you control enters." '
        'Something moved to the battlefield, so the trigger is a <code>ZoneChange</code>. Take its fields in the '
        'engine\'s order:</p>'
        + table(["Field", "Value", "From the words"], [
            ['<code class="choice">origin</code>', c("any"), "\"enters\": from anywhere. A token, which comes from no zone, counts only when this is <code>any</code>."],
            ['<code class="choice">destination</code>', c("battlefield"), "\"enters\"."],
            [c("filter"), c("AllOf") + " …", "\"another creature\": what moved. Two things must both hold, so <code>AllOf</code>, holding <code>HasCardType</code> / <code>creature</code> and <code>Not</code> / <code>IsSource</code>."],
            ['<code class="choice">whose</code>', c("you"), "\"you control\"."],
        ], widths=["17%", "17%", "66%"])
        + card(first_lines(GATEKEEPER, 17), new=set(range(8, 18)), numbers=True)
        + '<p><code>Not</code> holds exactly one Filter, indented under it; here that is <code>IsSource</code>, '
        'which has no fields and so is a single line. Count the indents on lines 12 to 16: the two '
        '<code>filter:</code> lines at six spaces are the two halves of the <code>AllOf</code>.</p>'))

    out.append(step(4, "Write the effect", '<p>"This creature deals 1 damage to each opponent." The same '
        '<code>DealDamage</code> as Lightning Bolt, with two differences. The recipients are not a target, so no '
        '<code>target:</code> block is written and the Selection is <code>EachOpponent</code>. And "this creature" '
        'is not written at all. The <code>effect:</code> line is level with <code>trigger:</code>.</p>'
        + card(first_lines(GATEKEEPER, 20), new={18, 19, 20}, numbers=True)))

    out.append(step(5, "Write the keyword", '<p>A second block, after a blank line. <code>Unearth</code> takes its '
        'cost and nothing else. This <code>mana_cost</code> is the ability\'s, indented under it, and has nothing to '
        'do with the card\'s own on line 2.</p>'
        + card(GATEKEEPER, new={22, 23}, numbers=True)))

    out.append(step(6, "Check it, and read what comes back",
        shell("$TOOL check content/cards/modern_horizons_3/molten_gatekeeper.card")
        + printed("res://content/cards/modern_horizons_3/molten_gatekeeper.card: Molten Gatekeeper\n"
            "    Whenever another creature you control enters, this creature deals 1 damage to each opponent.\n"
            "    Unearth {R}")
        + '<p>Read it against the card: "another", "you control", "each opponent", all there. Each of those three is '
        'a line or two of the file, and leaving out "another" or writing <code>whose: any</code> still reads without a '
        'problem. Only this sentence would '
        'show it.</p>'))

    out.append('<h3 class="plain">What a first guess looks like</h3>')
    out.append('<p>Written from the card\'s words alone, without looking anything up, the abilities might come out '
        'like this. The tool\'s answers show how it steers you back.</p>')
    out.append('<div class="cols2">')
    out.append('<div>' + card("""name: Molten Gatekeeper
mana_cost: {2}{R}
types: Artifact Creature — Golem
power: 2
toughness: 3
rarity: common

ability: Triggered
  trigger: Enters
    filter: Another
      filter: HasCardType
        card_type: creature
    whose: you
  effect: DealDamage
    amount: 1
    recipients: each opponent

ability: Unearth {R}
""", numbers=True) + '</div>')
    out.append('<div>' + printed('line 9: there is no trigger called "Enters".\n    Did you mean CountersPut?\n'
        'line 16: there is no selection called\n    "each opponent". Did you mean EachOpponent\n    or Each?\n'
        'line 18: there is no ability called\n    "Unearth {R}". Did you mean Unearth?', bad=True)
        + '<p class="small">The suggestion is the nearest <i>name</i>, not the nearest meaning: '
        '<code>CountersPut</code> is no help, and the trigger table in 7.7 is. <code>filter: Another</code> draws no '
        'complaint yet, because nothing inside a part that could not be read is looked at. It would be next.</p></div>')
    out.append('</div>')
    return "".join(out)


def example_bevel():
    out = ['<h2 id="ex3">12.3 Bevel in Riches: a card of your own</h2>']
    out.append('<div class="exhead">' + face("Bevel in Riches", "{2}{R}", "Enchantment",
        ["At the beginning of your upkeep, create a Treasure token.",
         "{1}, Sacrifice an artifact: This enchantment deals 1 damage to any target."]) +
        '<div><p>A card that exists nowhere else. There is no Oracle text to hold it to and no tool to write its '
        'header, so everything is typed, and the rules text the tool prints is the only thing that says whether the '
        'file is the card you meant.</p>'
        '<p class="small">The brief: <i>a red enchantment that costs {2}{R} and creates a Treasure token on its '
        'controller\'s upkeep, and also has the ability "{1}, sacrifice an artifact: this card deals 1 damage to any '
        'target."</i></p></div></div>')

    out.append(step(1, "Settle what the brief leaves open", '<p>A brief is looser than a card. Before writing a '
        'line, turn it into the text the card would print, and decide each thing it does not say. A Card Spec has '
        'no way to leave a choice open.</p>'
        + table(["The brief says", "The card will say", "Decided"], [
            ["nothing about Rarity", c("rarity: uncommon"), "The file must have one. Uncommon here is a placeholder: it is the designer's call."],
            ["\"on controller's upkeep\"", "\"At the beginning of your upkeep\"", "Its controller's upkeep only, not each player's: <code>whose: you</code>."],
            ["\"creates a treasure token\"", "\"create a Treasure token\"", "One token, for its controller. The Token Definition already exists."],
            ["\"sacrifice an artifact\"", "\"Sacrifice an artifact\"", "Any one artifact you control, the Treasures it makes included."],
            ["\"this card deals\"", "\"This enchantment deals\"", "The ability's source deals the damage. The rules text names it by its type."],
            ["nothing about timing", "no restriction", "Any time you could cast an instant, as often as you can pay."],
        ], widths=["27%", "31%", "42%"], cls="dense")))

    out.append(step(2, "Write the header", '<p>An enchantment has no power or toughness. Red comes from the '
        '<code>{R}</code> in its mana cost, so no <code>color_indicator</code> is written.</p>'
        + card(first_lines(BEVEL, 4), new={1, 2, 3, 4}, numbers=True)))

    out.append(step(3, "Write the upkeep trigger", '<p>"At the beginning of" is the trigger '
        '<code>StepBegan</code>. It has two fields and both are choices: which <code>step</code>, and '
        '<code>whose</code>.</p>'
        '<p>The effect is <code>CreateToken</code>, and a token is a linked file, so first see whether it exists:</p>'
        + shell("ls content/tokens/ | grep -i treasure        # treasure.card")
        + '<p>It does, so the effect is one line and its link. <code>amount</code> is left out for one token, and '
        '<code>players</code> for "you". Had there been no such file, the Token Definition would be written first, '
        'as a Card Spec of its own in <code>content/tokens/</code>.</p>'
        + card(first_lines(BEVEL, 11), new=set(range(6, 12)), numbers=True)
        + '<p>Check now, before writing more. Half a card checks as well as a whole one:</p>'
        + printed("bevel_in_riches.card: Bevel in Riches\n    At the beginning of your upkeep, create a Treasure token.")))

    out.append(step(4, "Write the activated ability", '<p>"{1}, Sacrifice an artifact: This enchantment deals 1 '
        'damage to any target." Split it at the colon.</p>'
        + table(["Words", "Lines", "Notes"], [
            ["{1}", c("mana_cost: {1}"), "The mana in a cost is never a <code>cost:</code> line."],
            ["Sacrifice an artifact", c("cost: SacrificePermanents") + " with a " + c("HasCardType") + " filter",
             "Not <code>SacrificeThis</code>, which is \"sacrifice this enchantment\". <code>count</code> is left out for one, and \"you control\" is part of the cost."],
            ["any target", "a " + c("target:") + " block", "Line for line the block from Lightning Bolt. Copy it."],
            ["deals 1 damage to", c("effect: DealDamage"), "<code>amount: 1</code>, <code>recipients: Target</code>."],
        ], widths=["22%", "36%", "42%"], cls="dense")
        + card(BEVEL, new=set(range(13, 28)), numbers=True)))

    out.append(step(5, "Check it, and read what comes back",
        shell("$TOOL check bevel_in_riches.card")
        + printed("bevel_in_riches.card: Bevel in Riches\n"
            "    At the beginning of your upkeep, create a Treasure token.\n"
            "    {1}, Sacrifice an artifact: This enchantment deals 1 damage to any target.")
        + '<p>Both sentences read as step 1 decided them. Now read them as a player would, because the tool has '
        'just told you three things about the design that the brief never said:</p>'
        '<ul>'
        '<li>The two abilities feed each other. Each upkeep\'s Treasure is an artifact, so the card supplies its own '
        'ammunition: with one spare mana, every upkeep is a point of damage, and more with other artifacts.</li>'
        '<li>Nothing limits the second ability. If it should be slower, <code>sorcery_speed: yes</code> or '
        '<code>once_each_turn: yes</code> under the ability is one more line, and the text will print the '
        'restriction.</li>'
        '<li>A Treasure can pay the {1} or be the sacrifice, never both.</li>'
        '</ul>'))

    out.append(step(6, "Decide where it lives", '<p>This is where a card of your own differs from the first two. '
        'The file is complete and checks clean, but <code>content/cards/</code> admits only cards with Oracle '
        'Data, and a test fails for any other (11.3). There is no <code>$TOOL write</code>, no <code>review</code> '
        'and no art to fetch for it either. Until the project has a home for its own card designs, keep the file '
        'out of <code>content/cards/</code> and ask where it should go.</p>'))

    out.append('<h3 class="plain">What a first guess looks like</h3>')
    out.append('<div class="cols2">')
    out.append('<div>' + card("""name: Bevel in Riches
mana_cost: {2}{R}
types: Enchantment

ability: Triggered
  trigger: StepBegan
    step: upkeep
  effect: CreateToken
    token: Treasure

ability: Activated
  mana_cost: {1}
  cost: Sacrifice
    filter: HasCardType
      card_type: artifact
  effect: DealDamage
    amount: 1
    recipients: AnyTarget
""", numbers=True) + '</div>')
    out.append('<div>' + printed('line 6: StepBegan leaves out "whose", one of:\n    any, you, opponent. Every choice is written\n'
        'line 9: there is no card definition called\n    "Treasure".\n'
        'line 13: there is no cost called "Sacrifice".\n    Did you mean SacrificeThis or\n    SacrificePermanents or\n    SacrificeGrantingPermanent?\n'
        'line 18: there is no selection called\n    "AnyTarget". Did you mean Target?\n'
        'line 1: The card leaves out "rarity", one of:\n    common, uncommon, rare, mythic, power_nine.\n    Every choice is written', bad=True)
        + '<p class="small">Five honest mistakes, and each answer points at its fix: a choice to add, a token to '
        'link by its path, a cost to pick, and "any target" to write as a <code>target:</code> block that '
        '<code>Target</code> then reads.</p></div>')
    out.append('</div>')
    return "".join(out)


def section_examples():
    out = ['<h1 id="s12"><span class="num">12</span>Three worked examples</h1>']
    out.append('<p class="lede">Three cards, each written from nothing, one step at a time. In each listing the '
        'lines added in that step are marked. Every file and every answer from the tool here is real: the first two '
        'are the files in Content, and the third was written and checked for this guide.</p>')
    out.append(example_bolt())
    out.append(example_gatekeeper())
    out.append(example_bevel())
    return "".join(out)


# ---- Appendix A ---------------------------------------------------------------------------------

def _entries(slot, classes):
    return '<div class="refs">%s</div>' % "".join(reference_entry(cls, slot) for cls in classes)


def appendix(meta):
    out = ['<h1 id="sA"><span class="num">A</span>Every kind, by family</h1>']
    out.append('<p class="lede">This appendix is generated from the engine, not written: every kind a Card Spec '
        'may name, the opening of its doc comment, and its fields as a file writes them. It was taken from the '
        'engine on %s and lists %d kinds. <code>tools/card_spec_guide/build.py</code> prints this guide again '
        'whenever a primitive is added or changed; between builds, when this page and '
        '<code>$TOOL primitives</code> disagree, the tool is right.</p>' % (meta["date"], meta["kinds"]))
    out.append('<div class="legend">'
        '<div><span class="rk">DealDamage</span> the kind, as it is written after its field</div>'
        '<div><code>amount</code> <span class="ft">Value</span> a field and what it holds; ‹amount› in the text is that field</div>'
        '<div><code class="choice">whose</code> <span class="ft">any | you | opponent</span> a choice: always written, with one of these words</div>'
        '<div><span class="ft">number (1)</span> a whole number, and its default when that is not 0</div>'
        '<div><span class="ft">Effect, one line each</span> a list of parts: repeat the field for each</div>'
        '<div><span class="ru">12 files · e.g. Raise Dead</span> how many Card Specs in Content use it, and the shortest card that does</div>'
        '</div>')
    out.append('<p class="small">A field that is not a choice is left out at its default. A field with no default '
        'shown is empty until written; most effects need their Selection and their Value to do anything.</p>')

    out.append('<h2>A.1 Targets and modes</h2>')
    out.append(_entries("Resource", ["TargetRequirement", "AbilityMode"]).replace(
        '<span class="rk">TargetRequirement</span>', '<span class="rk">target:</span>').replace(
        '<span class="rk">AbilityMode</span>', '<span class="rk">mode:</span>'))

    abilities = kinds("MmAbility")
    general = ["SpellAbility", "ActivatedAbility", "TriggeredAbility", "ContinuousStaticAbility"]
    one_line = [cls for cls in abilities if cls not in general and cls != "StaticAbility"
        and not own_fields(cls)[0]]
    others = [cls for cls in abilities if cls not in general and cls not in one_line and cls != "StaticAbility"]
    out.append('<h2>A.2 Abilities: the four general shapes</h2>')
    out.append(_entries("MmAbility", general))
    out.append('<h2>A.3 Abilities written on one line</h2>')
    out.append(_entries("MmAbility", one_line))
    out.append('<h2>A.4 Abilities with fields of their own</h2>')
    out.append(_entries("MmAbility", others))

    for number, (title, slot, skip) in enumerate([
        ("Effects", "MmEffect", []),
        ("Costs", "MmCost", []),
        ("Triggers", "MmTrigger", []),
        ("Selections", "MmSelection", []),
        ("Filters", "MmFilter", ["ProtectedFromFilter"]),
        ("Values", "MmValue", []),
        ("Conditions", "MmCondition", []),
        ("Continuous effects", "MmContinuousEffect", []),
    ], 5):
        classes = [cls for cls in kinds(slot) if cls not in skip]
        out.append('<h2>A.%d %s</h2>' % (number, title))
        if slot == "MmValue":
            out.append('<p class="small"><code>Constant</code> is never written as a part: a bare number says it.</p>')
        if slot == "MmContinuousEffect":
            out.append('<p class="small">Every one also has <code>affected</code>, a Selection, shown once here and '
                'not repeated: what it changes.</p>')
        out.append(_entries(slot, classes))
    return "".join(out)
