"""The guide, sections 1 to 6: the idea, the loop, the syntax, the values, the header and the abilities."""
from lib import *

BOLT = """name: Lightning Bolt
mana_cost: {R}
types: Instant
rarity: common

ability: Spell
  target:
    filter: AnyOf
      filter: IsPlayer
        whose: any
      filter: HasCardType
        card_type: creature
    among: players_and_permanents
  effect: DealDamage
    amount: 3
    recipients: Target
"""

SETUP = """export GODOT=~/Desktop/Godot_v4.7.2-stable_linux.x86_64  # your Godot 4.7.2 binary; it is not on PATH
TOOL="$GODOT --headless --path . -s res://tools/cards/card_tool.gd --"
"""


def section_idea():
    out = ['<h1 id="s1"><span class="num">1</span>The idea in one page</h1>']
    out.append('<p class="lede">A <b>Card Spec</b> is the <code>.card</code> text file that holds one Card Definition: '
        'a card, a Token Definition, a Potion or an Emblem. The engine reads the file as it is. Nothing is compiled '
        'from it and no other file holds the card\'s rules, so writing a card means writing this one file '
        '(engine ADR 0130).</p>')
    out.append('<p>Here is Lightning Bolt, whole, with what each part of it is:</p>')
    out.append(annotated([
        ("name: Lightning Bolt\nmana_cost: {R}\ntypes: Instant\nrarity: common",
         "<b>The header.</b> The card's printed characteristics, one to a line. A mana cost is written in braces "
         "and the type line as the card prints it."),
        ("\nability: Spell",
         "<b>One <code>ability:</code> block for each ability</b>, with a blank line before it. <code>Spell</code> "
         "is its <i>kind</i>: what an instant or sorcery does when it resolves."),
        ("  target:\n    filter: AnyOf\n      filter: IsPlayer\n        whose: any\n      filter: HasCardType\n"
         "        card_type: creature\n    among: players_and_permanents",
         "<b>One target requirement</b>: one use of the word \"target\". Its Filter says what may be chosen, here a "
         "player or a creature, which is \"any target\". Two spaces of indent put a line inside the part above it."),
        ("  effect: DealDamage\n    amount: 3\n    recipients: Target",
         "<b>One effect</b>, of the kind <code>DealDamage</code>. An effect never holds a target itself: "
         "<code>Target</code> is a Selection that points back at the requirement above."),
    ]))
    out.append('<p>The card tool reads the file back and prints the rules text the game will show for it:</p>')
    out.append(printed("res://content/cards/alpha/lightning_bolt.card: Lightning Bolt\n    Lightning Bolt deals 3 damage to any target."))
    out.append('<h2>Four ideas carry the whole format</h2>')
    out.append('<ol class="ideas">'
        '<li><b>A file is a tree of <code>field: value</code> lines.</b> A line indented two spaces further belongs '
        'to the line above it. That is all the punctuation there is.</li>'
        '<li><b>A card is composed from parts, and every part is a kind of primitive the engine already has.</b> '
        '<code>effect: DealDamage</code> names a <code>DealDamageEffect</code>. You never invent a name: a kind the '
        'engine does not have is a mechanic the game does not have yet (engine ADR 0001).</li>'
        '<li><b>Every choice is written.</b> A field that takes one of a fixed list of words, such as '
        '<code>whose: any</code>, is written even when it holds its default. Any other field is written only when '
        'it says something.</li>'
        '<li><b>Effects point at things through Selections.</b> "Target creature" is a target requirement on the '
        'ability plus the Selection <code>Target</code> on the effect. "Each creature" is the Selection '
        '<code>Each</code> with no target at all (engine ADR 0014).</li>'
        '</ol>')
    out.append('<h2>What the file does not hold</h2>')
    out.append('<ul>'
        '<li><b>Rules text.</b> It is generated from the abilities (game ADR 0023), which is why it works as a check: '
        'text that reads as the card should means the abilities were composed right.</li>'
        '<li><b>Reminder text and flavor text.</b> Words in parentheses are not rules and are never written.</li>'
        '<li><b>Art.</b> It lives in <code>content/art/</code>, found by the card\'s file name.</li>'
        '<li><b>Oracle Data.</b> A real card\'s printed characteristics are also kept in '
        '<code>content/cards/oracle.json</code>, which one test holds the file to (game ADR 0040).</li>'
        '<li><b>A UID.</b> A <code>.card</code> has none. Everything that names a card names it by its path.</li>'
        '</ul>')
    out.append('<h2>Where the files live</h2>')
    out.append(table(["What", "Folder", "What its file holds"], [
        ["Cards", c("content/cards/<first set>/"), "A header and abilities. Every card here is a real Magic card with an entry in <code>oracle.json</code>."],
        ["Token Definitions", c("content/tokens/"), "What a token is made from. A card that creates one links this file by its path."],
        ["Potions", c("content/potions/"), "A name, a Rarity and one activated ability whose cost is <code>UseUp</code>."],
        ["Emblems", c("content/emblems/"), "A name, a Rarity and abilities, and nothing else."],
    ], widths=["19%", "29%", "52%"]))
    out.append('<p>A card\'s file is named for the card: lower case, apostrophes dropped, and every other run of '
        'characters that are not letters or digits made one underscore. <i>Pirate\'s Prize</i> is '
        '<code>pirates_prize.card</code>. Its folder is its first set, named the same way '
        '(<code>modern_horizons_3</code>); the four earliest sets go by <code>alpha</code>, <code>beta</code>, '
        '<code>unlimited</code> and <code>revised</code>.</p>')
    out.append('<h2>Words this guide uses</h2>')
    out.append(table(None, [
        ["<b>Card Definition</b>", "What a card is to the engine: its name, types, mana cost, power and toughness, and abilities."],
        ["<b>Card Spec</b>", "The <code>.card</code> file that spells one Card Definition. (Never \"Card Text\": that is the rules text a card's face prints.)"],
        ["<b>Primitive</b>", "One of the engine's classes that cards are composed from, such as <code>DealDamageEffect</code>."],
        ["<b>Part</b>", "One primitive as a file writes it: a line such as <code>effect: DealDamage</code> and the fields indented under it."],
        ["<b>Kind</b>", "Which primitive a part is: the <code>DealDamage</code> in <code>effect: DealDamage</code>."],
        ["<b>Family</b>", "The kinds that may fill one place: Abilities, Effects, Costs, Triggers, Filters, Selections, Values, Conditions and Continuous effects."],
        ["<b>Field</b>", "A named value of a part, such as <code>amount</code>."],
        ["<b>Choice</b>", "A field that takes one of a fixed list of words, such as <code>whose</code>. Tables in this guide print a choice's name in <code class=\"choice\">bold</code>."],
    ], widths=["19%", "81%"], cls="plain"))
    return "".join(out)


def section_loop():
    out = ['<h1 id="s2"><span class="num">2</span>Writing a card, start to finish</h1>']
    out.append('<p class="lede">Writing a Card Spec is a short loop: write, check, read what the check prints, fix. '
        'The card tool does the checking. Set it up once in your shell, from the repo root:</p>')
    out.append(shell(SETUP))
    out.append('<div class="steps">')
    steps = [
        ("Get the exact text.", "For a real card, its current Oracle text: <code>$TOOL fetch \"Lightning Bolt\"</code> "
         "prints it, with the file the card would go in. For a card of your own, write the text out as a card would "
         "print it. Cross out reminder text and, for a real card, any words about planeswalkers: there are none in "
         "this game, so \"target creature or planeswalker\" is \"target creature\"."),
        ("Write the header.", "Name, mana cost, type line, power and toughness, Rarity "
         "(<a href=\"#s5\">section 5</a>). For a real card, <code>$TOOL write \"Name\"</code> writes the file with its "
         "header, and the card's Oracle Data entry, for you."),
        ("Split the text into abilities.", "One <code>ability:</code> block for each: a spell's effect, each "
         "\"[cost]: [effect]\", each \"When / Whenever / At\", each static sentence, each keyword "
         "(<a href=\"#s6\">section 6</a>)."),
        ("Write each block from a card that already says nearly the same thing.", "Content has %d Card "
         "Specs. Find a part by its short name and read the closest file: "
         "<code>grep -rl \"effect: DealDamage\" content/ --include=*.card</code>. The phrase book "
         "(<a href=\"#s9\">section 9</a>) has the common shapes, and Appendix A every kind with a card that uses it." % USAGE["files"]),
        ("Check the file.", "<code>$TOOL check content/cards/alpha/lightning_bolt.card</code> prints the card's "
         "rules text, or each problem with its line and often the name it thinks you meant. Fix and check again "
         "until no problem is left (<a href=\"#s10\">section 10</a>)."),
        ("Read the rules text it prints.", "It must mean what the card means, in any plainly correct wording. A "
         "difference in meaning is a mistake in the composition, however well the file reads. This is the step that "
         "catches a wrong <code>whose</code> or a forgotten \"another\"."),
        ("Finish the card for Content.", "Art, the review against Oracle text, its line in the rules text test, and "
         "the test run (<a href=\"#s11\">section 11</a>)."),
    ]
    for index, (title, body) in enumerate(steps, 1):
        out.append('<div class="step"><div class="sn">%d</div><div class="sb"><b>%s</b> %s</div></div>' % (index, title, body))
    out.append('</div>')
    out.append('<h2>The card tool\'s commands</h2>')
    out.append(table(["Command", "What it does"], [
        [c("$TOOL check PATH..."), "Prints each Card Spec's generated rules text, or each problem with its line, and fails if any file has one. Run it after every edit. A path is <code>res://</code> or from the project's folder."],
        [c("$TOOL primitives"), "Prints every primitive in the engine with its doc comment and fields, read from the source. It is the live version of Appendix A."],
        [c("$TOOL fetch NAME..."), "Prints each card's Oracle Data from Scryfall and anything the tool cannot read of it (a refusal)."],
        [c("$TOOL search QUERY"), "The same for every card a Scryfall search finds, such as <code>\"set:lea\"</code>."],
        [c("$TOOL write NAME..."), "Writes each real card's file with its header, and its entry in <code>oracle.json</code>. It never writes abilities. It refuses a card it cannot read whole, such as one with a <code>*</code> power, unless told <code>--anyway</code>."],
        [c("$TOOL record"), "Fetches the Oracle Data of every card file that has none, for a real card whose header you typed yourself."],
        [c("$TOOL review FILE..."), "Prints each card's generated rules text under its Oracle text. A file is named without its folder or <code>.card</code>."],
        [c("$TOOL creature-types"), "Rewrites the engine's list of creature types from Scryfall's catalog, for a card with a type it lacks."],
    ], widths=["30%", "70%"]))
    out.append(note("tip", "Adding a real Magic card?",
        "The skill <code>/add-card</code> runs this whole loop, from Scryfall to the test run, and "
        "<code>/primitives</code> breaks a card or a piece of text into the parts it takes. This guide is what they "
        "do by hand, and what you need to read or correct what they wrote."))
    return "".join(out)


def section_syntax():
    out = ['<h1 id="s3"><span class="num">3</span>Syntax</h1>']
    out.append('<p class="lede">The whole grammar is lines, indentation and a handful of spellings. The reader is '
        'strict on purpose: it refuses anything it does not know and says which line, so a mistake fails loudly and '
        'is never quietly misread.</p>')

    out.append('<h2>3.1 Lines</h2>')
    out.append('<p>Every line is <code>field: value</code>. The field is everything before the first colon and the '
        'value everything after it, with the spaces around each trimmed. Blank lines mean nothing; by convention one '
        'goes before each <code>ability:</code> of the card and before <code>adventure:</code>.</p>')

    out.append('<h2>3.2 Indentation</h2>')
    out.append('<p>A line belongs to the nearest line above it that is indented one level less. One level is '
        '<b>two spaces</b>, never a tab, and a line may be only one level deeper than the line above it.</p>')
    out.append(card("""ability: Triggered            # level 0: a field of the card
  trigger: StepBegan          # level 1: a field of the Triggered ability
    step: upkeep              # level 2: a field of the StepBegan trigger
    whose: you
  effect: DrawCards           # level 1 again: the ability's next field
    amount: 1
    players: You
"""))

    out.append('<h2>3.3 Comments</h2>')
    out.append('<p><code>#</code> starts a comment that runs to the end of the line, when it is the first character '
        'of the line or follows a space. Content\'s own files carry none, since the rules text already says what a '
        'card does, but a note on an odd choice is welcome.</p>')

    out.append('<h2>3.4 Parts and their kinds</h2>')
    out.append('<p>A part is written as its field, then its kind, then its own fields indented under it. The kind '
        'is the engine\'s class name with the ending its family implies taken off:</p>')
    out.append(table(["In a field that holds", "The class", "Is written", "Ending dropped"], [
        ["an Ability", c("FlyingAbility"), c("ability: Flying"), c("Ability")],
        ["an Effect", c("DealDamageEffect"), c("effect: DealDamage"), c("Effect")],
        ["a Cost", c("TapCost"), c("cost: Tap"), c("Cost")],
        ["a Trigger", c("ZoneChangeTrigger"), c("trigger: ZoneChange"), c("Trigger")],
        ["a Filter", c("HasCardTypeFilter"), c("filter: HasCardType"), c("Filter")],
        ["a Selection", c("EachOpponentSelection"), c("recipients: EachOpponent"), c("Selection")],
        ["a Value", c("CountValue"), c("amount: Count"), c("Value")],
        ["a Condition", c("ValueAtLeastCondition"), c("condition: ValueAtLeast"), c("Condition")],
        ["a Continuous effect", c("ModifyPowerToughnessContinuousEffect"), c("continuous: ModifyPowerToughness"), c("ContinuousEffect")],
    ], widths=["21%", "32%", "30%", "17%"]))
    out.append('<ul>'
        '<li>A kind is one word in the engine\'s own capitals, and capitals matter: <code>DealDamage</code>, never '
        '<code>dealdamage</code> or <code>Deal Damage</code>.</li>'
        '<li>The field\'s name is the place and the kind is what fills it, so the same kind of thing sits under '
        'different names: a Selection is <code>recipients:</code> on <code>DealDamage</code>, <code>players:</code> '
        'on <code>DrawCards</code> and <code>affected:</code> on a Continuous effect. Appendix A gives each kind\'s '
        'field names.</li>'
        '<li>A part with nothing to say is one line: <code>cost: Tap</code>, <code>filter: IsSource</code>, '
        '<code>players: You</code>, <code>ability: Flying</code>.</li>'
        '<li><b>A bare part</b> names no kind, because its field can hold only one class: <code>target:</code> is '
        'always a target requirement, <code>mode:</code> always a mode, and the <code>ability:</code> inside a '
        '<code>CreateDelayedTrigger</code> or <code>ReflexiveTrigger</code> effect always a triggered ability. '
        'Everywhere else a part must name its kind, and the reader refuses one that does not.</li>'
        '</ul>')

    out.append('<h2>3.5 Lists</h2>')
    out.append('<p><b>A list of parts repeats its field\'s singular name</b>, one part to each, in order. The '
        'engine\'s <code>abilities</code> is written <code>ability:</code>, <code>effects</code> is '
        '<code>effect:</code>, <code>costs</code> is <code>cost:</code>, <code>targets</code> is '
        '<code>target:</code>, <code>filters</code> is <code>filter:</code>. Order is meaning: effects happen in the '
        'order written, and targets are numbered from 0 in the order written.</p>')
    out.append(card("""ability: Activated
  mana_cost: {2}
  cost: Tap                    # the first cost
  cost: SacrificeThis          # the second cost
  effect: DrawCards
    amount: 1
    players: You
"""))
    out.append('<p><b>A list of plain values is one line</b>, separated by commas: '
        '<code>color_indicator: white, black</code>, <code>color_choices: blue, red</code>.</p>')

    out.append('<h2>3.6 What is written and what is left out</h2>')
    out.append('<ul>'
        '<li><b>Every choice is written</b>, even at its default and even where another field makes it moot. '
        'Leave one out and the reader names it and the words it may take. This is the rule people trip on most: '
        '<code>IsPlayer</code> always has its <code>whose:</code>, a target always has its <code>among:</code>, '
        'a <code>ZoneChange</code> always has <code>origin:</code>, <code>destination:</code> and <code>whose:</code>, '
        'and the card always has its <code>rarity:</code>.</li>'
        '<li><b>Any other field is written only when it differs from a fresh part\'s</b>: a target that chooses one '
        'thing leaves out <code>most: 1</code>, an effect that is not optional leaves out anything that would say '
        '<code>no</code>, and a <code>DealDamage</code> whose damage comes from the ability\'s own source leaves out '
        '<code>source:</code>. Writing a default is not an error, but Content leaves them out, and so should you.</li>'
        '<li><b>Fields are read in the order written</b>, each at most once, and nearly every part reads the same '
        'in any order. Content writes them in the engine\'s order, the order <code>$TOOL primitives</code> and '
        'Appendix A list them in. Follow it: two files that say the same thing then look the same, and the few '
        'keywords that build themselves from their fields get them in the order they expect.</li>'
        '<li><code>none</code> writes an empty place out loud: <code>mana_cost: none</code>. It is rarely needed, '
        'since leaving the line out says the same.</li>'
        '</ul>')

    out.append('<h2>3.7 Names and text</h2>')
    out.append('<ul>'
        '<li><b>A name of more than one word is one word, joined by underscores</b>: <code>mana_cost</code>, '
        '<code>card_type</code>, <code>players_and_permanents</code>, <code>until_end_of_turn</code>, '
        '<code>plus_one_plus_one</code>. The reader refuses the spaced form and says how to write it.</li>'
        '<li><b>A field is the engine\'s field name less any <code>is_</code></b>: the engine\'s '
        '<code>is_once_each_turn</code> is <code>once_each_turn: yes</code>, <code>is_up_to</code> is '
        '<code>up_to: yes</code>.</li>'
        '<li><b>A choice is lower case</b>: <code>whose: you</code>, <code>card_type: creature</code>.</li>'
        '<li><b>Text is written as it is</b>: <code>name: Urza\'s Saga</code>, <code>subtype: Wall</code>. Put it '
        'in double quotes only where it could be misread: when it holds a <code>#</code> after a space, starts with '
        'a quote mark, or is an item with a comma in a list. <code>name: "Edge #1, the Tested"</code>.</li>'
        '</ul>')

    out.append('<h2>3.8 Four shorthands</h2>')
    out.append(table(["What", "Is written", "Instead of"], [
        ["A mana cost", c("mana_cost: {1}{W}"), "a part with a generic amount and a list of symbols"],
        ["A fixed number, where a Value goes", c("amount: 3"), "a <code>Constant</code> part holding 3"],
        ["A class, where a field holds one", c("ability_kind: FlyingAbility"), "a link to its script"],
        ["A card's types", c("types: Artifact Creature — Golem"), "three lists: supertypes, card types and subtypes"],
    ], widths=["34%", "33%", "33%"]))
    out.append('<p>And one link: <b>a part kept in a file of its own is written as its path</b>, with nothing under '
        'it. Today that is a Token Definition: <code>token: res://content/tokens/treasure.card</code>. Every card '
        'that makes a Treasure shares the one file.</p>')
    return "".join(out)


def section_values():
    out = ['<h1 id="s4"><span class="num">4</span>What a field may hold</h1>']
    out.append('<p class="lede">Every field takes one type of value. This table is the whole list; Appendix A says '
        'which type each field of each kind takes.</p>')
    out.append(table(["Type", "Written as", "Examples", "Notes"], [
        ["<b>Text</b>", "the words, as they are", c("name: Lightning Bolt") + "<br>" + c("subtype: Wall"),
         "Quoted only where it could be misread (3.7)."],
        ["<b>Whole number</b>", "digits, with a minus sign if negative", c("power: 2") + "<br>" + c("count: 2"),
         "Not a word (<code>two</code>) and not a Value part. Left out at its default, usually 0 or 1."],
        ["<b>Yes or no</b>", "<code>yes</code> or <code>no</code>", c("up_to: yes") + "<br>" + c("sorcery_speed: yes"),
         "Never <code>true</code> or <code>false</code>. Left out when it would be the default, nearly always <code>no</code>."],
        ["<b>Choice</b>", "one of a fixed list of words", c("whose: you") + "<br>" + c("duration: until_end_of_turn"),
         "<b>Always written.</b> The lists are in <a href=\"#s8\">section 8</a>."],
        ["<b>List of choices</b>", "words separated by commas", c("color_indicator: white, black") + "<br>" + c("zones: hand, graveyard"),
         "Left out when empty."],
        ["<b>List of text</b>", "items separated by commas", c("subtypes: Time Lord, Human"),
         "An item with a comma in it is quoted."],
        ["<b>Mana cost</b>", "symbols in braces", c("mana_cost: {2}{R}") + "<br>" + c("unless_paid: {4}"),
         "<code>{0}</code> is a cost of zero; no line at all is no mana cost. See 5.2."],
        ["<b>Value</b>", "a bare number, or a Value part", c("amount: 3") + "<br>" + c("amount: Count") + " + fields",
         "A number worked out in play. Where a field takes a Value, any Value kind fits (7.4)."],
        ["<b>Part</b>", "a kind, then its fields indented", c("effect: DealDamage"),
         "The kind must be one of the field's family."],
        ["<b>Bare part</b>", "nothing after the colon", c("target:") + "<br>" + c("mode:"),
         "Only where the field holds a single class (3.4)."],
        ["<b>List of parts</b>", "the singular field name, repeated", c("effect: …") + "<br>" + c("effect: …"),
         "In order. Left out when empty."],
        ["<b>Class name</b>", "the engine's class name, in full", c("ability_kind: FlyingAbility"),
         "Only the <code>HasAbility</code> filter has one. The suffix is kept."],
        ["<b>Linked file</b>", "a <code>res://</code> path", c("token: res://content/tokens/treasure.card"),
         "Nothing is written under it. The file must exist."],
        ["<b>A card inside a card</b>", "the field, then a header indented", c("adventure:") + " + a card",
         "An Adventurer card's Adventure (5.5)."],
    ], widths=["16%", "23%", "31%", "30%"], cls="dense"))
    out.append(note("warn", "Number or Value?",
        "Two fields that look alike can differ. <code>DealDamage</code>'s <code>amount</code> is a Value, so it takes "
        "<code>3</code> or <code>Count</code>. <code>CreateToken</code>'s <code>amount</code> and a cost's "
        "<code>count</code> are whole numbers, so they take digits only. Appendix A says which: <i>Value</i> or "
        "<i>number</i>. Give a number field a Value part and the reader answers "
        "<code>\"amount\" is a whole number, not \"ChosenX\"</code>, or for a part with fields under it "
        "<code>\"amount\" takes a value on its own line, with nothing under it</code>."))
    return "".join(out)


def section_header():
    out = ['<h1 id="s5"><span class="num">5</span>The header</h1>']
    out.append('<p class="lede">The first lines of a file are the card\'s printed characteristics. For a real card '
        '<code>$TOOL write</code> writes them from Scryfall, and a test holds all but the Rarity to the card\'s Oracle Data ever '
        'after. For anything else you type them.</p>')
    out.append('<h2>5.1 The fields, in the order they are written</h2>')
    out.append(table(["Field", "Holds", "Written when", "Notes"], [
        [c("name"), "text", "always", "The only field a file cannot do without: <i>a card needs a name</i>."],
        [c("mana_cost"), "a mana cost", "the card has one", "A land, a token, a Potion and an Emblem have none: leave the line out. <code>{0}</code> is a cost, not the lack of one."],
        [c("types"), "a type line", "the card has types", "Supertypes, card types, a dash, subtypes (5.3). A Potion and an Emblem have none."],
        [c("power") + "<br>" + c("toughness"), "whole numbers", "it is a creature", "Both lines, even at 0. A printed <code>*</code> is 0 here plus a <code>CharacteristicDefining</code> ability that says what it equals."],
        [c("color_indicator"), "a list of colors", "its color is not its mana cost's", "How a Token Definition says its color: <code>color_indicator: red</code>. A card's color otherwise comes from its mana cost."],
        ['<code class="choice">rarity</code>', "a choice", "always", "<code>common</code>, <code>uncommon</code>, <code>rare</code>, <code>mythic</code> or <code>power_nine</code>. Tokens, Potions and Emblems have one too."],
        [c("ability"), "an Ability part", "once for each ability", "Section 6."],
        [c("adventure"), "a card", "it is an Adventurer card", "Its Adventure, written as a header and abilities indented under it (5.5)."],
    ], widths=["16%", "17%", "22%", "45%"]))

    out.append('<h2>5.2 Mana costs</h2>')
    out.append('<p>Symbols in braces, one after another, in the order the card prints them. The same spelling serves '
        'every mana cost in a file: the card\'s own, an ability\'s <code>mana_cost:</code>, a counterspell\'s '
        '<code>unless_paid:</code>.</p>')
    out.append(table(["Symbol", "Means", "Example"], [
        [c("{0}") + " " + c("{1}") + " " + c("{2}") + " …", "generic mana", c("{3}{G}{G}")],
        [c("{W}") + " " + c("{U}") + " " + c("{B}") + " " + c("{R}") + " " + c("{G}"), "one white, blue, black, red or green mana", c("{1}{B}{B}")],
        [c("{C}"), "one colorless mana, which generic mana is not", c("{2}{C}")],
        [c("{X}"), "an amount chosen as the spell is cast; a later <code>ChosenX</code> Value reads it", c("{X}{U}")],
        [c("{W/U}") + " " + c("{B/R}") + " …", "hybrid: one mana of either color", c("{4}{B/R}")],
    ], widths=["30%", "48%", "22%"]))
    out.append('<p>That is every symbol the reader knows. Phyrexian mana, snow mana and two-or-a-color hybrid '
        '(<code>{2/W}</code>) are not in the game, and the reader refuses them: '
        '<code>{Q} is not a mana symbol</code>.</p>')

    out.append('<h2>5.3 The type line</h2>')
    out.append(card("types: Legendary Artifact Creature — Golem Knight\n"))
    out.append('<ul>'
        '<li><b>Before the dash</b>, each word must be a supertype (<code>basic</code>, <code>legendary</code>) or '
        'a card type (<code>artifact</code>, <code>creature</code>, <code>enchantment</code>, <code>instant</code>, '
        '<code>land</code>, <code>sorcery</code>, <code>kindred</code>). Capitals do not matter here; write them as '
        'the card prints them. There are no planeswalkers or battles (engine ADR 0001).</li>'
        '<li><b>The dash is an em dash</b>, <code>—</code>, as a card prints it, with a space each side. A hyphen '
        'is read as a word and refused. Copy the line from another card if your keyboard has no em dash.</li>'
        '<li><b>After the dash</b>, each word is a subtype, kept exactly as written: <code>Golem</code>, '
        '<code>Aura</code>, <code>Equipment</code>, <code>Mountain</code>, <code>Adventure</code>. The reader takes '
        'any word, so a typo here passes <code>check</code>; a creature\'s subtypes are held to the engine\'s list of '
        'creature types by a Content test instead.</li>'
        '<li><b>A subtype of two words</b> cannot go on a type line, which splits on spaces. Write the three lists '
        'instead of <code>types:</code>: <code>supertypes: legendary</code>, '
        '<code>card_types: artifact, creature</code>, <code>subtypes: Time Lord, Human</code>.</li>'
        '</ul>')

    out.append('<h2>5.4 Headers by kind of file</h2>')
    out.append('<div class="cols3">')
    out.append('<div><div class="cap">A creature card</div>' + card("""name: Molten Gatekeeper
mana_cost: {2}{R}
types: Artifact Creature — Golem
power: 2
toughness: 3
rarity: common
""") + '</div>')
    out.append('<div><div class="cap">A land</div>' + card("""name: Sunlit Marsh
types: Land — Plains Swamp
rarity: common

ability: EntersTapped
""") + '<p class="small">A basic land has no abilities written: the rules give it its mana ability.</p></div>')
    out.append('<div><div class="cap">A Token Definition</div>' + card("""name: Spirit Token
types: Creature — Spirit
power: 1
toughness: 1
color_indicator: white, black
rarity: common

ability: Flying
""") + '</div>')
    out.append('</div>')
    out.append('<div class="cols3">')
    out.append('<div><div class="cap">A Potion</div>' + card("""name: Big Gulp
rarity: common

ability: Activated
  cost: UseUp
  target:
    …
""") + '</div>')
    out.append('<div><div class="cap">An Emblem</div>' + card("""name: Bramblewrought Cuirass
rarity: common

ability: Triggered
  trigger: ZoneChange
    …
""") + '</div>')
    out.append('<div><p class="small">A Token Definition is named <i>[what it is] Token</i>, or for a Role its own name, <i>Cursed Role</i>, and its file for what '
        'makes it differ: <code>goblin_1_1_red.card</code>, '
        '<code>spirit_1_1_white_black_flying.card</code>, <code>treasure.card</code>. Before writing one, look in '
        '<code>content/tokens/</code>: the token you need is often there.</p>'
        '<p class="small">Potions, Armor and their Emblems have skills of their own (<code>/add-potion</code>, '
        '<code>/add-armor</code>) that also draw the icon and write the test. Their rules text names the source '
        '"this potion" or "this emblem".</p></div>')
    out.append('</div>')

    out.append('<h2>5.5 An Adventure</h2>')
    out.append('<p>An Adventurer card writes its Adventure last, under <code>adventure:</code>, as a small card '
        'of its own: a header and abilities, all indented one level. Grabby Giant ends:</p>')
    out.append(card("""adventure:
  name: That's Mine
  mana_cost: {1}{R}
  types: Instant — Adventure
  rarity: common
  ability: Spell
    effect: CreateToken
      token: res://content/tokens/treasure.card
"""))
    return "".join(out)


def _field_rows(cls, notes):
    rows = []
    for field in CLASSES[cls]["fields"]:
        key = written_key(field)
        if key not in notes:
            continue
        name = '<code class="%s">%s</code>' % ("choice" if field["type"] == "enum" else "", esc(key))
        rows.append([name, esc(field_type(field)), notes[key]])
    order = list(notes.keys())
    rows.sort(key=lambda row: order.index(re.sub(r"<[^>]+>", "", row[0])))
    return rows


def section_abilities():
    out = ['<h1 id="s6"><span class="num">6</span>Abilities</h1>']
    out.append('<p class="lede">Under the header comes one <code>ability:</code> block for each ability the card '
        'prints, in the card\'s order. An ability always names its kind. There are %d kinds, but nearly every card '
        'is made of five shapes.</p>' % len([kind for kind in kinds("MmAbility") if kind != "StaticAbility"]))
    out.append(table(["Shape", "Written", "It is", "Cards in Content"], [
        ["Spell", c("ability: Spell"), "what an instant or sorcery does as it resolves", str(COUNTS.get("SpellAbility", 0))],
        ["Activated", c("ability: Activated"), "\"[cost]: [effect]\"", str(COUNTS.get("ActivatedAbility", 0))],
        ["Triggered", c("ability: Triggered"), "\"When …\", \"Whenever …\", \"At …\"", str(COUNTS.get("TriggeredAbility", 0))],
        ["Static", c("ability: ContinuousStatic") + " and others", "a sentence that is simply true: \"gets +1/+1\", \"can't block\"", "%d and more" % COUNTS.get("ContinuousStaticAbility", 0)],
        ["Keyword", c("ability: Flying") + ", " + c("ability: Equip"), "a keyword, with its cost or number if it has one", "many"],
    ], widths=["12%", "30%", "42%", "16%"]))

    out.append('<h2>6.1 Spell</h2>')
    out.append('<p>An instant or sorcery has one. A permanent card has none: an Aura\'s target comes from its '
        '<code>Enchant</code> ability, and anything a creature does "when it enters" is a triggered ability.</p>')
    out.append(table(["Field", "Holds", "Says"], _field_rows("SpellAbility", {
        "target": "Each use of the word \"target\", in order. Left out for a spell with no targets.",
        "effect": "What happens, in order.",
        "mode": "For \"Choose one —\": one <code>mode:</code> for each bullet, each with its own <code>target:</code> and <code>effect:</code> lines. The spell's own are then left out.",
        "most_modes": "How many modes may be chosen, for \"choose one or both\".",
    }), widths=["18%", "30%", "52%"]))

    out.append('<h2>6.2 Activated</h2>')
    out.append('<p>Everything before the colon is the cost, split in two: mana goes in <code>mana_cost:</code>, and '
        'each other part of the cost, {T} included, is a <code>cost:</code> line. Whether it is a mana ability is '
        'worked out from what it does, never written.</p>')
    out.append(table(["Field", "Holds", "Says"], _field_rows("ActivatedAbility", {
        "mana_cost": "The mana in the cost: <code>{1}{R}</code>.",
        "generic_reduction": "\"This ability costs {N} less to activate\": a Value, taken off the generic mana.",
        "reduction_condition": "\"… if [condition]\": the reduction only while it holds.",
        "cost": "Each other cost: <code>Tap</code>, <code>SacrificeThis</code>, <code>PayLife</code> … (7.6).",
        "target": "Each use of the word \"target\".",
        "effect": "What happens, in order.",
        "sorcery_speed": "\"Activate only as a sorcery.\"",
        "once_each_turn": "\"Activate only once each turn.\"",
        "once_each_game": "Once in the whole encounter. Every activated ability of an Armor's Emblem has it.",
        "condition": "\"Activate only if …\": a Condition (7.8).",
        "activated_from_graveyard": "It works while its card is in the graveyard, not on the battlefield.",
        "activated_from_hand": "It works while its card is in the hand, as cycling does.",
        "only_while_attached": "It works only while its Equipment or Aura is attached.",
    }), widths=["27%", "25%", "48%"]))

    out.append('<h2>6.3 Triggered</h2>')
    out.append(table(["Field", "Holds", "Says"], _field_rows("TriggeredAbility", {
        "trigger": "What it waits for: one Trigger part (7.7). Always there.",
        "condition": "An intervening \"if\": \"When this enters, <i>if you control an artifact</i>, …\". Checked as it triggers and again as it resolves.",
        "target": "Each use of the word \"target\".",
        "effect": "What happens, in order. \"You may\" is a <code>May</code> effect wrapped around the rest.",
        "mode": "For \"…, choose one —\".",
        "once_each_turn": "\"This ability triggers only once each turn.\"",
        "triggered_from_graveyard": "It triggers while its card is in the graveyard.",
    }), widths=["27%", "25%", "48%"]))

    out.append('<h2>6.4 Static</h2>')
    out.append('<p>A static sentence that changes what things <i>are</i> (their power, abilities, types, color, '
        'controller) is a <code>ContinuousStatic</code> ability holding one or more Continuous effects (7.9). Each '
        'says what it changes and, in <code>affected:</code>, a Selection of what it changes. With a '
        '<code>condition:</code> it is "As long as …".</p>')
    out.append(card("""ability: ContinuousStatic
  effect: ModifyPowerToughness      # "Enchanted creature gets +2/+2
    power: 2
    toughness: 2
    affected: AttachedTo
  effect: GainAbilities             #  and has flying."
    ability: Flying
    affected: AttachedTo
"""))
    out.append('<p>A static sentence that changes a <i>rule</i> has a kind of its own. The ones Content uses most:</p>')
    rows = []
    for cls, says in [
        ("EntersTappedAbility", "\"This permanent enters tapped.\""),
        ("EntersWithCountersAbility", "\"This permanent enters with [amount] [kind] counters on it.\""),
        ("EnchantAbility", "\"Enchant [filter]\": what an Aura may be attached to, and so what its spell targets."),
        ("AdditionalCostAbility", "\"As an additional cost to cast this spell, [costs].\""),
        ("CostReductionAbility", "\"This spell costs {N} less to cast for each … / if …\""),
        ("CharacteristicDefiningAbility", "\"This creature's power is equal to …\": what a printed <code>*</code> stands for."),
        ("CantBlockAbility", "\"This creature can't block.\" Also <code>CantAttack</code>, <code>CantBeBlocked</code>, <code>CantBeBlockedBy</code>."),
        ("ProtectionAbility", "\"Protection from [quality]\", the quality a Filter."),
    ]:
        rows.append([c(short(cls, "MmAbility")), says, keys_html(cls)])
    out.append(table(["Kind", "Says", "Fields"], rows, widths=["25%", "50%", "25%"]))

    out.append('<h2>6.5 Keywords</h2>')
    out.append('<p>A keyword with nothing after it is one line. These are all of them:</p>')
    simple = sorted(short(cls, "MmAbility") for cls in kinds("StaticAbility") if not CLASSES[cls]["fields"])
    words = {"AsEntersChooseCreatureType", "AttacksEachCombat", "CantAttack", "CantBeBlocked",
        "CantBeBlockedByMoreThanOne", "CantBeCountered", "CantBlock", "DamageStays", "DoesntUntap", "EntersTapped",
        "ExileInsteadOfDying", "InstantSpeedEquip", "LookAtTopOfLibrary", "PlayLandsFromTopOfLibrary",
        "RevealTopOfLibrary"}
    keywords = [name for name in simple if name not in words] + ["BattleCry", "Evolve", "Exalted", "Mentor", "Prowess", "Storm", "Undying"]
    out.append('<p class="chips">%s</p>' % " ".join('<code>%s</code>' % name for name in sorted(keywords)))
    out.append('<div class="keep"><p>and so are these one-line static sentences, which are not keywords but are written the same way:</p>')
    out.append('<p class="chips">%s</p></div>' % " ".join('<code>%s</code>' % name for name in sorted(words)))
    out.append('<p>A keyword with a cost or a number takes that and nothing more. <b>It builds the rest of itself.</b> '
        '<code>Unearth</code> makes its own four effects from the reminder text\'s meaning, <code>Equip</code> its own '
        'target and attach effect, <code>Ward</code> its own trigger. Writing them out is a mistake.</p>')
    rows = []
    for cls, example in [
        ("EquipAbility", "ability: Equip\n  mana_cost: {1}"),
        ("EnchantAbility", "ability: Enchant\n  filter: HasCardType\n    card_type: creature"),
        ("CyclingAbility", "ability: Cycling\n  mana_cost: {2}"),
        ("FlashbackAbility", "ability: Flashback\n  mana_cost: {3}{U}"),
        ("KickerAbility", "ability: Kicker\n  mana_cost: {R}"),
        ("UnearthAbility", "ability: Unearth\n  mana_cost: {R}"),
        ("WardAbility", "ability: Ward\n  mana_cost: {2}"),
        ("ProtectionAbility", "ability: Protection\n  from: HasColor\n    color: white"),
        ("AffinityAbility", "ability: Affinity\n  filter: HasCardType\n    card_type: artifact"),
        ("EscapeAbility", "ability: Escape\n  mana_cost: {2}{R}\n  cost: ExileFromGraveyard\n    count: 2\n    other: yes"),
    ]:
        rows.append(card(example, cls="mini"))
    out.append('<div class="grid5">%s</div>' % "".join('<div>%s</div>' % row for row in rows))
    out.append('<p>The rest take a number or a cost the same way: <code>Bestow</code>, <code>Overload</code> '
        '(<code>mana_cost</code>), <code>Fabricate</code> (<code>count</code> and <code>servo</code>, the linked Servo token), '
        '<code>Modular</code> (<code>count</code>), '
        '<code>Reinforce</code> (<code>count</code> and <code>mana_cost</code>), and <code>Reconfigure</code>, which a '
        'card writes twice, the second time with <code>unattaches: yes</code>. A card with typecycling adds '
        '<code>search:</code>, a Filter, to its <code>Cycling</code>.</p>')
    out.append(note("warn", "A keyword that is not here is not in the game",
        "The engine implements a mechanic only when the game has it (engine ADR 0001). If a card needs a keyword, "
        "an effect or a trigger that Appendix A does not list, stop: a new primitive is a decision the project "
        "lead agrees before it is built, never a side effect of adding a card. A primitive that <i>almost</i> says it "
        "is not close enough: \"can't be blocked except by Walls\" is never <code>CantBeBlocked</code>."))
    return "".join(out)
