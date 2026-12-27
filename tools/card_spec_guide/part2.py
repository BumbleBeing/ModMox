"""The guide, sections 7 to 11: the families of parts, the choice lists, the phrase book, checking, finishing."""
import json
import os

from lib import *
from snippets import ENTRIES

SNIPS = json.load(open(os.path.join(CACHE, "snips.json")))


def _kind_rows(slot, entries):
    """Rows of (kind, says, fields) for [entries], each a class name or a (class, says) pair."""
    rows = []
    for entry in entries:
        cls, says = (entry, None) if isinstance(entry, str) else entry
        if says is None:
            says = esc(lead(cls))
        rows.append([c(short(cls, slot)), says, keys_html(cls)])
    return rows


def section_families():
    out = ['<h1 id="s7"><span class="num">7</span>The families of parts</h1>']
    out.append('<p class="lede">An ability is put together from nine families of parts. This section says what each '
        'family is for and gives the kinds you will reach for first. Appendix A has every kind, each with all its '
        'fields and a card that uses it.</p>')
    out.append('<div class="fam">'
        '<div><b>Ability</b><span>what the card can do</span></div>'
        '<div><b>Trigger</b><span>when it happens</span></div>'
        '<div><b>Cost</b><span>what is paid</span></div>'
        '<div><b>Target</b><span>what is chosen</span></div>'
        '<div><b>Effect</b><span>what happens</span></div>'
        '<div><b>Selection</b><span>to whom</span></div>'
        '<div><b>Filter</b><span>which ones</span></div>'
        '<div><b>Value</b><span>how many</span></div>'
        '<div><b>Condition</b><span>whether</span></div>'
        '<div><b>Continuous effect</b><span>what stays changed</span></div>'
        '</div>')

    # ---- Targets ----
    out.append('<h2>7.1 Targets</h2>')
    out.append('<p>Each use of the word "target" in the text is one <code>target:</code> block on the ability '
        '(or on a mode). It is a bare part: it names no kind. "Up to two target creatures" is still one block.</p>')
    out.append(table(["Field", "Holds", "Says"], [
        [c("filter"), "a Filter", "What may be chosen. Left out for anything at all, as in \"target spell\"."],
        ['<code class="choice">among</code>', "players_and_permanents | spells | graveyard_cards | abilities",
         "Where the targets are: players and permanents on the battlefield, spells on the stack, cards in graveyards, or activated and triggered abilities on the stack. Always written."],
        [c("most"), "number (1)", "With <code>up_to</code>, the most that may be chosen: <code>most: 2</code> for \"up to two target creatures\"."],
        [c("up_to"), "yes / no", "\"Up to\": it may choose fewer, or none."],
        [c("least"), "number", "With <code>up_to</code>, the fewest: 1 for \"one or two target creatures\"."],
        [c("any_number"), "yes / no", "With <code>up_to</code>, \"any number of target …\"."],
        [c("other"), "yes / no", "\"Any other target\": never one already chosen for the same spell or ability."],
        [c("divided"), "a Value", "With <code>up_to</code>, \"[N] divided as you choose among\" these targets. The effect that uses them sets <code>divided: yes</code>."],
    ], widths=["14%", "30%", "56%"]))
    out.append('<p>An effect reaches a target through the Selection <code>Target</code>, which finds the first '
        '<code>target:</code> block unless it says otherwise. Blocks are numbered from 0 in the order written, and '
        'several effects may read the same one:</p>')
    out.append(card("""ability: Spell
  target:                              # target 0: a creature you control
    filter: AllOf
      filter: HasCardType
        card_type: creature
      filter: ControlledBy
        whose: you
    among: players_and_permanents
  target:                              # target 1: a creature you don't control
    filter: AllOf
      filter: HasCardType
        card_type: creature
      filter: Not
        filter: ControlledBy
          whose: you
    among: players_and_permanents
  effect: Fight
    creature: Target                   # target 0, the default
    other: Target
      target_index: 1                  # target 1
"""))

    # ---- Selections ----
    out.append('<h2>7.2 Selections</h2>')
    out.append('<p>A Selection is who or what an effect applies to. An effect never names its subject any other '
        'way, so the difference between "target creature", "each creature" and "this creature" is one word in the '
        'file: <code>Target</code>, <code>Each</code> or <code>Source</code>.</p>')
    out.append(table(["Kind", "Finds", "Fields"], _kind_rows("MmSelection", [
        ("TargetSelection", "The target chosen for a <code>target:</code> block, or every target an \"up to\" block chose."),
        ("YouSelection", "\"You\": the controller of the spell or ability."),
        ("EachOpponentSelection", "\"Each opponent\". An encounter is one Hero against one Villain, so that is the one opponent."),
        ("EachSelection", "\"Each …\": every player and permanent that matches its Filter as the effect happens. It does not target."),
        ("SourceSelection", "\"This creature\", \"this spell\": the spell itself, or the permanent or Emblem the ability is on."),
        ("AttachedToSelection", "\"Equipped creature\", \"enchanted creature\": what the ability's source is attached to."),
        ("TriggeringObjectSelection", "\"That creature\", \"that spell\": what the trigger's event was about."),
        ("TriggeringPlayerSelection", "\"That player\": whose step began, or who cast the spell."),
        ("ControllerOfSelection", "\"Its controller\": the controller of whatever its own <code>selection</code> finds."),
        ("ChosenSelection", "\"A creature you control\", chosen as the effect happens and not targeted."),
        ("MovedCardsSelection", "\"Them\", \"it\": the cards an earlier effect of the same ability milled, moved or created."),
        ("ExiledWithSourceSelection", "\"The exiled card\": what this source's ability exiled."),
        ("SacrificedSelection", "\"The sacrificed creature\": what this ability's cost or effect sacrificed."),
        ("TriggeringCardSelection", "\"It\", for the card a moving object became where it went, as in undying's \"return it\"."),
        ("DefendingPlayerSelection", "\"Defending player\"."),
        ("CardsInZoneSelection", "\"All [filter] cards from [whose] [zone]\"."),
    ]), widths=["21%", "55%", "24%"]))
    out.append('<p class="small"><code>Overloaded</code>, the last kind, is built by the Overload keyword and '
        'never written.</p>')

    # ---- Filters ----
    out.append('<h2>7.3 Filters</h2>')
    out.append('<p>A Filter is a yes-or-no question asked of a player, a permanent, a spell or a card: "is it a '
        'creature?" One vocabulary serves targets, <code>Each</code>, triggers, costs, searches and protection. '
        'Three kinds combine the rest:</p>')
    out.append('<div class="cols3">')
    out.append('<div><div class="cap">and</div>' + card("""filter: AllOf
  filter: HasCardType
    card_type: creature
  filter: ControlledBy
    whose: you
""") + '<p class="small">"creature you control"</p></div>')
    out.append('<div><div class="cap">or</div>' + card("""filter: AnyOf
  filter: HasCardType
    card_type: artifact
  filter: HasCardType
    card_type: enchantment
""") + '<p class="small">"artifact or enchantment"</p></div>')
    out.append('<div><div class="cap">not</div>' + card("""filter: Not
  filter: HasCardType
    card_type: creature
""") + '<p class="small">"noncreature". <code>Not</code> also makes "untapped" from <code>IsTapped</code>, "nontoken" from <code>IsToken</code> and "another" from <code>IsSource</code>.</p></div>')
    out.append('</div>')
    out.append(table(["Kind", "Matches", "Fields"], _kind_rows("MmFilter", [
        ("HasCardTypeFilter", "Something of a card type: \"creature\", \"land\"."),
        ("HasSubtypeFilter", "Something with a subtype, written as text: <code>subtype: Goblin</code>."),
        ("HasSupertypeFilter", "\"Basic\", \"legendary\"."),
        ("HasColorFilter", "\"White\", \"red\"."),
        ("IsPlayerFilter", "A player: any player, you, or an opponent."),
        ("IsSourceFilter", "The ability's own source: \"this creature\"."),
        ("ControlledByFilter", "\"You control\", \"an opponent controls\". For permanents and spells."),
        ("OwnedByFilter", "\"In your graveyard\", \"your\": for cards, which are owned and never controlled."),
        ("IsTokenFilter", "A token."),
        ("IsTappedFilter", "A tapped permanent."),
        ("IsAttackingFilter", "An attacking creature. <code>IsBlocking</code> is its twin."),
        ("IsEquippedFilter", "An equipped permanent. <code>IsEnchanted</code> and <code>Modified</code> are alike."),
        ("IsPermanentFilter", "A permanent card, wherever it is."),
        ("HasCountersFilter", "A permanent with counters of a kind on it."),
        ("HasAbilityFilter", "\"With flying\": something that has an ability of a class, written in full."),
        ("PowerFilter", "\"With power 2 or less\". <code>Toughness</code> and <code>ManaValue</code> are written the same way."),
        ("HasOriginalNameFilter", "\"Named Charmed Stray\", read here as \"originally named\"."),
        ("TargetsFilter", "A spell or ability that targets something matching its own Filter."),
    ]), widths=["21%", "55%", "24%"]))
    out.append(note("warn", "Three ways to say \"you control\"",
        "In a target or an <code>Each</code>, it is a <code>ControlledBy</code> filter. In a trigger, it is the "
        "trigger's own <code>whose: you</code>, and no filter. In a cost such as <code>SacrificePermanents</code>, it "
        "is part of the cost, and nothing is written. Getting this wrong still checks: only the rules text shows it."))

    # ---- Values ----
    out.append('<h2>7.4 Values</h2>')
    out.append('<p>A Value is a number worked out when it is needed. A printed number is written bare, '
        '<code>amount: 3</code>. Anything counted is a Value part:</p>')
    out.append(table(["Kind", "Is", "Fields"], _kind_rows("MmValue", [
        ("CountValue", "\"The number of [selection]\": how many things a Selection finds."),
        ("ChosenXValue", "\"X\", where the mana cost has <code>{X}</code>."),
        ("PaidXValue", "\"X\", after a \"you may pay {X}\" in the ability itself."),
        ("PowerValue", "\"Its power\": the power of what a Selection finds. <code>Toughness</code> is its twin."),
        ("CardsInZoneValue", "\"The number of cards in your graveyard\"."),
        ("HandSizeValue", "\"The number of cards in [players]'s hand\"."),
        ("CounterCountValue", "\"The number of +1/+1 counters on [selection]\"."),
        ("BasicLandTypeCountValue", "Domain: \"the number of basic land types among [selection]\"."),
        ("GreatestPowerValue", "\"The greatest power among [selection]\". <code>GreatestManaValue</code> is alike."),
        ("SumValue", "\"[a] plus [b]\": one <code>addend:</code> for each."),
        ("DifferenceValue", "\"[minuend] minus [subtrahend]\"."),
        ("ProductValue", "\"[factor] times [value]\", for \"+2/+0 for each …\"."),
    ]), widths=["24%", "50%", "26%"]))
    out.append('<p class="small">Five more count what has happened this turn: <code>CardsDrawnThisTurn</code>, '
        '<code>LifeGainedThisTurn</code>, <code>SpellsCastThisTurn</code>, <code>DiedThisTurn</code> and '
        '<code>PermanentsSacrificedThisTurn</code>. A sixth, <code>SpellsCastBeforeIt</code>, is built by the Storm keyword.</p>')

    # ---- Effects ----
    out.append('<h2>7.5 Effects</h2>')
    out.append('<p>An Effect is one thing a spell or ability does. There are %d; these do most of the work. In '
        'each, the Selection is the field named <code>recipients</code>, <code>players</code> or '
        '<code>selection</code>.</p>' % len(kinds("MmEffect")))
    out.append(table(["Kind", "Says", "Fields"], _kind_rows("MmEffect", [
        ("DealDamageEffect", "\"[This] deals [amount] damage to [recipients].\""),
        ("DrawCardsEffect", "\"[players] draw [amount] cards.\""),
        ("GainLifeEffect", "\"[players] gain [amount] life.\" <code>LoseLife</code> is written the same way."),
        ("CreateTokenEffect", "\"Create [amount] [token].\" The token is a linked file."),
        ("PutCountersEffect", "\"Put [amount] [kind] counters on [recipients].\""),
        ("CreateContinuousEffect", "\"… until end of turn\": a Continuous effect (7.9) that lasts for a duration."),
        ("DestroyEffect", "\"Destroy [selection].\" <code>Exile</code>, <code>Tap</code>, <code>Untap</code> and <code>ReturnToHand</code> also take one <code>selection</code>."),
        ("CounterEffect", "\"Counter [selection]\", and with <code>unless_paid</code> \"unless its controller pays …\"."),
        ("AddManaEffect", "\"Add …\": mana of one type, of any color, or of a choice of colors."),
        ("DiscardEffect", "\"[players] discard [amount] cards.\" <code>Mill</code> is written the same way."),
        ("ScryEffect", "\"Scry [amount].\" <code>Surveil</code> is written the same way."),
        ("SearchLibraryEffect", "\"Search your library for [amount] [filter] cards … then shuffle.\""),
        ("ReturnToBattlefieldEffect", "\"Return [selection] to the battlefield.\""),
        ("FightEffect", "\"[creature] fights [other].\""),
        ("SacrificeEffect", "\"[players] sacrifice [count] [filter].\""),
    ]), widths=["21%", "45%", "34%"]))
    out.append('<p>Seven effects hold other effects, and are how a sentence gets its "may", "if" and "when":</p>')
    out.append(table(["Kind", "Says", "Fields"], _kind_rows("MmEffect", [
        ("MayEffect", "\"You may [effect].\""),
        ("MayPayEffect", "\"You may [pay a cost]. If you do, [effect].\""),
        ("MayPayXEffect", "\"You may pay {X}. If you do, [effect].\" <code>PaidX</code> reads the X."),
        ("IfEffect", "\"If [condition], [effect].\""),
        ("InsteadEffect", "\"[effect]. If [condition], [instead] instead.\""),
        ("CreateDelayedTriggerEffect", "\"… at the beginning of the next end step\": a triggered ability made now, to trigger later."),
        ("ReflexiveTriggerEffect", "\"When you do, …\": a triggered ability that triggers at once, with targets of its own."),
    ]), widths=["24%", "50%", "26%"]))

    # ---- Costs ----
    out.append('<h2>7.6 Costs</h2>')
    out.append('<p>Mana is never a Cost part: it is the ability\'s <code>mana_cost:</code>. Every other part of a '
        'cost is one of these %d, each on its own <code>cost:</code> line.</p>' % len(kinds("MmCost")))
    out.append(table(["Kind", "Says", "Fields"], _kind_rows("MmCost", [
        ("TapCost", "{T}"),
        "SacrificeThisCost", "SacrificePermanentsCost", "DiscardCardsCost", "DiscardThisCardCost", "DiscardHandCost",
        "PayLifeCost", "ExileFromGraveyardCost", "RemoveCountersCost", "ReturnPermanentsCost", "TapCreaturesCost",
        "PutFromHandOnBottomCost", "ExertCost",
        ("SacrificeGrantingPermanentCost", "\"Sacrifice [the Equipment or Aura that grants this ability]\""),
        ("UseUpCost", "\"Use up this Potion\": the cost of every Potion's ability."),
    ]), widths=["30%", "44%", "26%"]))

    # ---- Triggers ----
    out.append('<h2>7.7 Triggers</h2>')
    out.append('<p>A triggered ability has exactly one <code>trigger:</code>. There are %d kinds, and one of them, '
        '<code>ZoneChange</code>, is in %d of the %d Card Specs that have a triggered ability.</p>'
        % (len(kinds("MmTrigger")), COUNTS.get("ZoneChangeTrigger", 0), COUNTS.get("TriggeredAbility", 0)))
    out.append(table(["Kind", "Says", "Fields"], _kind_rows("MmTrigger", [
        "ZoneChangeTrigger", "StepBeganTrigger", "SpellCastTrigger", "AttackersDeclaredTrigger",
        "BlockersDeclaredTrigger", "DealsCombatDamageTrigger", "LifeGainedTrigger", "CardDrawnTrigger",
        "CountersPutTrigger", "BecomesTappedTrigger", "BecomesTargetTrigger", "CycledTrigger",
    ]), widths=["21%", "41%", "38%"]))
    out.append('<p><code>ZoneChange</code> is every "enters", "dies" and "leaves". Its two zones say which:</p>')
    out.append(table(["The card says", c("origin"), c("destination"), "And"], [
        ["\"enters\"", c("any"), c("battlefield"), ""],
        ["\"dies\"", c("battlefield"), c("graveyard"), ""],
        ["\"leaves the battlefield\"", c("battlefield"), c("any"), ""],
        ["\"leaves the battlefield without dying\"", c("battlefield"), c("graveyard"), c("except_to_zone: yes")],
        ["\"Whenever you sacrifice …\"", c("battlefield"), c("any"), c("sacrifice_only: yes")],
        ["\"Whenever one or more … enter\"", c("any"), c("battlefield"), c("one_or_more: yes")],
    ], widths=["40%", "17%", "17%", "26%"]))
    out.append('<p>Its <code>filter</code> says <i>what</i> moved and its <code>whose</code> under whose control: '
        '<code>filter: IsSource</code> with <code>whose: any</code> is "When this creature enters", and a creature '
        'filter with <code>whose: you</code> is "Whenever a creature you control enters".</p>')

    # ---- Conditions ----
    out.append('<h2>7.8 Conditions</h2>')
    out.append('<p>A Condition is something true or false right now. It goes where the text says "if", "as long '
        'as" or "only if": a triggered ability\'s <code>condition:</code> (an intervening "if"), a '
        '<code>ContinuousStatic</code>\'s (an "as long as"), an activated ability\'s ("activate only if"), a '
        '<code>CostReduction</code>\'s, and the <code>If</code> and <code>Instead</code> effects.</p>')
    out.append(table(["Kind", "Says", "Fields"], _kind_rows("MmCondition", [
        "ValueAtLeastCondition", "ValueAtMostCondition", "SelectionMatchesCondition", "DiedThisTurnCondition",
        "LeftBattlefieldThisTurnCondition", "CastAnotherSpellThisTurnCondition", "NthSpellCastThisTurnCondition",
        "AttackedThisTurnCondition",
        "GainedLifeThisTurnCondition", "LostLifeThisTurnCondition",
        ("AdditionalCostPaidCondition", "\"If this spell's additional cost was paid\", \"if it was kicked\""),
        "YouDidCondition", "TheyDidCondition", "TargetsCondition", "CastFromZoneCondition",
        "CastDuringMainPhaseCondition", "StepCondition", "TimesResolvedThisTurnCondition",
        "LifeAtLeastStartingCondition", "ExcessDamageDealtThisWayCondition", "AttachedThisWayCondition",
        "ReturnedThisWayCondition",
    ]), widths=["31%", "45%", "24%"], cls="dense"))
    out.append('<p class="small">"If you control an artifact" has no kind of its own: it is <code>ValueAtLeast</code> '
        'with a <code>Count</code> of your artifacts and <code>amount: 1</code>. Threshold and its like are '
        'written the same way.</p>')

    # ---- Continuous effects ----
    out.append('<h2>7.9 Continuous effects</h2>')
    out.append('<p>A Continuous effect is a change to what something is. Each has an <code>affected:</code> '
        'Selection, and lives in one of two places:</p>')
    out.append('<div class="cols2">')
    out.append('<div><div class="cap">Always true: in a <code>ContinuousStatic</code> ability</div>' + card("""ability: ContinuousStatic
  effect: ModifyPowerToughness
    power: 1
    toughness: 1
    affected: Each
      filter: AllOf
        filter: HasCardType
          card_type: creature
        filter: ControlledBy
          whose: you
""") + '<p class="small">"Creatures you control get +1/+1." What it affects is matched again all the time.</p></div>')
    out.append('<div><div class="cap">For a while: in a <code>CreateContinuous</code> effect</div>' + card("""effect: CreateContinuous
  continuous: ModifyPowerToughness
    power: 3
    toughness: 3
    affected: Target
  duration: until_end_of_turn
""") + '<p class="small">"Target creature gets +3/+3 until end of turn." What it affects is fixed as it resolves. '
        '<code>duration</code> is a choice: <code>until_end_of_turn</code>, <code>indefinitely</code> or '
        '<code>for_as_long_as_you_control_source</code>.</p></div>')
    out.append('</div>')
    out.append(table(["Kind", "Says", "Fields besides " + c("affected")], [
        [c(short(cls, "MmContinuousEffect")), esc(lead(cls)),
         ", ".join('<code class="%s">%s</code>' % ("choice" if f["type"] == "enum" else "", esc(written_key(f)))
             for f in CLASSES[cls]["fields"] if f["name"] != "affected") or '<span class="muted">none</span>']
        for cls in ["ModifyPowerToughnessContinuousEffect", "SetPowerToughnessContinuousEffect",
            "GainAbilitiesContinuousEffect", "LoseAbilitiesContinuousEffect", "LoseAllAbilitiesContinuousEffect",
            "AddCardTypesContinuousEffect", "SetCardTypesContinuousEffect", "AddSubtypesContinuousEffect",
            "SetCreatureTypesContinuousEffect", "EveryCreatureTypeContinuousEffect", "SetColorsContinuousEffect",
            "SetNameContinuousEffect", "ChangeControlContinuousEffect", "BecomeCopyContinuousEffect",
            "ProtectionFromChosenColorContinuousEffect"]
    ], widths=["30%", "46%", "24%"], cls="dense"))
    out.append('<p class="small">A granted ability is a whole Ability part: <code>ability: Flying</code> on one '
        'line, or <code>ability: Triggered</code> with a trigger and effects indented under it.</p>')
    return "".join(out)


def section_choices():
    out = ['<h1 id="s8"><span class="num">8</span>The choice lists</h1>']
    out.append('<p class="lede">A choice takes one word from a fixed list, in lower case, and is always written. '
        'These are all the lists. Appendix A prints each kind\'s own beside its field.</p>')
    out.append(table(["Field", "Words it may take", "Notes"], [
        ['<code class="choice">whose</code>', c("any") + " " + c("you") + " " + c("opponent"),
         "Relative to the controller of the spell or ability. On a trigger, whose permanent, spell or step it is. Also <code>by_whose</code> and <code>during_whose_turn</code>."],
        ['<code class="choice">card_type</code>', " ".join(c(w) for w in ["artifact", "creature", "enchantment", "instant", "land", "sorcery", "kindred"]),
         "The same words a type line takes."],
        ['<code class="choice">supertype</code>', c("basic") + " " + c("legendary"), ""],
        ['<code class="choice">color</code>', " ".join(c(w) for w in ["white", "blue", "black", "red", "green"]),
         "Also the items of <code>color_indicator</code> and <code>colors</code>."],
        ['<code class="choice">mana_type</code>', " ".join(c(w) for w in ["white", "blue", "black", "red", "green", "colorless"]),
         "<code>AddMana</code>. Also the items of its <code>color_choices</code>."],
        ['<code class="choice">rarity</code>', " ".join(c(w) for w in ["common", "uncommon", "rare", "mythic", "power_nine"]),
         "The card's own."],
        ['<code class="choice">among</code>', " ".join(c(w) for w in ["players_and_permanents", "spells", "graveyard_cards", "abilities"]),
         "A target requirement's."],
        ['<code class="choice">origin</code><br><code class="choice">destination</code>',
         " ".join(c(w) for w in ["library", "hand", "graveyard", "battlefield", "stack", "exile", "command", "any"]),
         "A <code>ZoneChange</code> trigger's."],
        ['<code class="choice">zone</code>', " ".join(c(w) for w in ["library", "hand", "graveyard", "battlefield", "stack", "exile", "command"]),
         "Also a <code>SearchLibrary</code>'s <code>destination</code> and <code>instead_destination</code>."],
        ['<code class="choice">step</code>', " ".join(c(w) for w in ["untap", "upkeep", "draw", "precombat_main", "beginning_of_combat",
            "declare_attackers", "declare_blockers", "combat_damage", "end_of_combat", "postcombat_main", "end", "cleanup", "none"]),
         "<code>StepBegan</code> and the <code>Step</code> condition. \"End step\" is <code>end</code>."],
        ['<code class="choice">kind</code><br><code class="choice">counter_kind</code>', " ".join(c(w) for w in ["plus_one_plus_one", "minus_one_minus_one", "stun"]),
         "The kinds of counter in the game."],
        ['<code class="choice">duration</code>', " ".join(c(w) for w in ["until_end_of_turn", "indefinitely", "for_as_long_as_you_control_source"]),
         "<code>CreateContinuous</code>."],
        ['<code class="choice">duration</code>', c("this_turn") + " " + c("your_next_turn"), "<code>MayPlayExiled</code>, a different list under the same name."],
        ['<code class="choice">comparison</code>', c("or_less") + " " + c("or_greater"), "The <code>Power</code>, <code>Toughness</code> and <code>ManaValue</code> filters."],
        ['<code class="choice">uses</code>', c("next_amount") + " " + c("all_this_turn"), "<code>PreventDamage</code>."],
    ], widths=["17%", "45%", "38%"], cls="dense"))
    out.append(note("warn", "A choice is written even where nothing reads it",
        "The rule has no exceptions, so some lines look idle. <code>AddMana</code> with <code>any_color: yes</code> "
        "still writes <code>mana_type: colorless</code>. <code>SearchLibrary</code> still writes "
        "<code>instead_destination: battlefield</code> with no instead-condition. <code>ReturnToBattlefield</code> still "
        "writes <code>counter_kind: plus_one_plus_one</code> with no counters. Copy the line from a card in Content "
        "and move on."))
    return "".join(out)


def section_phrases():
    out = ['<h1 id="s9"><span class="num">9</span>Phrase book</h1>']
    out.append('<p class="lede">The words a card prints, and the lines that say them. Every block here was read '
        'by the card tool as this guide was built, and the line in italics under each is the rules text it printed '
        'for it. A line that starts with \u21aa is the end of the line above it; in the file the two are one line.</p>')
    group = None
    opened = False
    for index, (name, phrase, header, block, remark) in enumerate(ENTRIES):
        if not opened:
            out.append('<div class="phrases">')
            opened = True
        if name != group:
            out.append('<div class="pg">%s</div>' % esc(name))
            group = name
        text = SNIPS[str(index)]
        out.append('<div class="ph"><div class="pt">%s</div>%s<div class="pr">%s</div>%s</div>' % (
            esc(phrase), card(block, cls="mini", wrap=40), "<br>".join(esc(line) for line in text),
            '<div class="pn">%s</div>' % remark if remark else ""))
    out.append('</div>')
    return "".join(out)


def section_checking():
    out = ['<h1 id="s10"><span class="num">10</span>Checking your work</h1>']
    out.append('<p class="lede">Run <code>check</code> after every edit. It answers two different questions, and '
        'a card is right only when both answers are yes: does the file read, and does it say what the card says?</p>')
    out.append(shell("$TOOL check content/cards/modern_horizons_3/molten_gatekeeper.card"))
    out.append(printed("res://content/cards/modern_horizons_3/molten_gatekeeper.card: Molten Gatekeeper\n"
        "    Whenever another creature you control enters, this creature deals 1 damage to each opponent.\n"
        "    Unearth {R}"))
    out.append('<p>It takes any number of paths, ends with a count when given more than one, and fails if any '
        'file has a problem, so it can gate a script.</p>')

    out.append('<h2>10.1 Does the file read? The problems, and what to do</h2>')
    out.append('<p>Every problem starts with the file and the line. These are the messages as the tool prints them.</p>')
    out.append(table(["The tool says", "It means", "Do this"], [
        [c('IsPlayer leaves out "whose", one of: any, you, opponent. Every choice is written'),
         "A choice was left out. The line is the part's own, not where the field would go.",
         "Add the field under that part, with one of the words listed."],
        [c('there is no effect called "DealDamge". Did you mean DealDamage?'),
         "No kind of that family has that name.",
         "Take the suggestion, or look the family up in Appendix A. Check the capitals."],
        [c('there is no selection called "each opponent". Did you mean EachOpponent or Each?'),
         "A kind was written as words.",
         "A kind is one word in capitals: <code>EachOpponent</code>."],
        [c('"ability:" names no kind of ability'),
         "A part that must name its kind names none.",
         "Write the kind after the colon: <code>ability: Triggered</code>."],
        [c('ZoneChange has no field "colour". Its fields are: origin, destination, …'),
         "That kind has no such field. The message lists the ones it has.",
         "Pick from the list. Often the field belongs to a part one level up or down."],
        [c('Spell has no field "amount". Its fields are: target, effect, …'),
         "The same, caused by indentation: the line sits one level too shallow.",
         "Indent it under the part it belongs to."],
        [c('write "card type" as card_type: a name of more than one word is written as one, joined by underscores'),
         "A field or a choice was written with spaces.",
         "Join it with underscores."],
        [c('"whose" is given twice'), "A field appears twice in one part.", "Remove one. Only lists of parts repeat."],
        [c('"divided" is yes or no, not "true"'), "A yes-or-no field got something else.", "Write <code>yes</code> or <code>no</code>."],
        [c('"power" is a whole number, not "two"'), "A number field got something else.", "Write digits. If you meant a Value, the field does not take one."],
        [c('"rarity" is one of: common, uncommon, rare, mythic, power_nine; not "Legendary"'),
         "A choice got a word that is not on its list.", "Use a word from the list."],
        [c('a mana cost is written in braces, as {1}{W}, not "R"'), "A mana cost without braces.", "<code>{R}</code>."],
        [c('{Q} is not a mana symbol (use {2}, {X}, {W}, {U}, {B}, {R}, {G}, {C} or {W/U})'),
         "A symbol the game does not have.", "See 5.2. A card that needs another symbol cannot be written yet."],
        [c('"Wizard" is not a card type or supertype (card types: …; supertypes: …)'),
         "A subtype stands before the dash, or the dash is a hyphen.", "Put subtypes after an em dash: <code>Creature — Wizard</code>."],
        [c('there is no file res://content/tokens/tresure.card'), "A linked path points at nothing.", "Fix the path. <code>ls content/tokens/</code> shows what is there."],
        [c('indent with spaces, not tabs') + "<br>" + c('indent by two spaces at a time') + "<br>" + c('indented further than the line above it allows'),
         "The indentation is off.", "Two spaces a level, and one level at a time. Set your editor to insert spaces."],
        [c('expected "field: value", found "just some words"'), "A line with no colon.", "Every line is a field, a colon and a value; or make it a <code>#</code> comment."],
        [c('The card leaves out "rarity", one of: …') + "<br>" + c('a card needs a name'),
         "The header is missing a line it must have.", "Add it."],
    ], widths=["41%", "30%", "29%"], cls="dense msgs"))
    out.append('<p class="small">One mistake often prints several problems, and a part that could not be read hides '
        'the mistakes inside it. Fix the first, check again, and repeat.</p>')

    out.append('<h2>10.2 Does it say what the card says?</h2>')
    out.append('<p>A file that reads can still be the wrong card. The reader knows the grammar, not your intent. '
        'So read the rules text the tool prints, word for word, against the card.</p>')
    out.append(table(["You wrote", "The tool prints", "What happened"], [
        ["Molten Gatekeeper's trigger with <code>whose: any</code>",
         "<i>Whenever another creature enters, this creature deals 1 damage to each opponent.</i>",
         "\"You control\" is gone: it would trigger for the Villain's creatures too."],
        ["The same trigger without <code>Not</code> / <code>IsSource</code>",
         "<i>Whenever a creature you control enters, …</i>",
         "\"Another\" is gone: it would trigger for itself."],
        ["Lightning Bolt with no <code>target:</code> block",
         "<i>Lightning Bolt deals 3 damage to that target.</i>",
         "The effect reads a target the ability never asks for. \"That target\" is the tell."],
        ["An effect whose amount is <code>ChosenX</code>, in a place the rules text has no words for yet",
         "<i>Example deals damage to any target equal to [chosen x].</i>",
         "Square brackets mean the text generator has no words for this combination. The card needs them written before it can go in."],
    ], widths=["33%", "34%", "33%"]))
    out.append('<ul>'
        '<li><b>The same meaning is enough.</b> Generated text need not match Oracle wording (game ADR 0023): '
        '"Each creature you control gets +1/+1" for "Creatures you control get +1/+1" is right.</li>'
        '<li><b>A near miss is wrong.</b> If the closest kind says almost what the card says, the card cannot be '
        'written yet. Do not round it off.</li>'
        '<li><b>Reminder text never appears</b>, and a keyword prints as its name and cost: <i>Unearth {R}</i>.</li>'
        '<li><b>The text names its source by its type</b>: "this creature", "this enchantment", and for a file in '
        '<code>content/potions/</code> or <code>content/emblems/</code>, "this potion" or "this emblem".</li>'
        '</ul>')
    out.append('<h2>10.3 What check cannot see</h2>')
    out.append('<p>A misspelled subtype, wrong power or toughness, a wrong mana cost and a wrong Rarity all read '
        'without complaint. For a real card the Oracle Data test catches all of these but the Rarity, which it never checks, and another '
        'test holds creature subtypes to the engine\'s list of creature types. For a card of your own, nothing '
        'does: read the header twice.</p>')
    return "".join(out)


def section_finishing():
    out = ['<h1 id="s11"><span class="num">11</span>From a checked file to a card in the game</h1>']
    out.append('<p class="lede">A Card Spec that checks is a card the engine can play. A card <i>in Content</i> '
        'needs a little more around it. The tests name a missing Oracle Data entry, but not missing art or a missing '
        'line in the rules text test.</p>')
    out.append('<h2>11.1 A real Magic card</h2>')
    out.append('<div class="steps">')
    steps = [
        ("Write the file where the tool would.", "<code>$TOOL write \"Name\"</code> makes "
         "<code>content/cards/&lt;first set&gt;/&lt;name&gt;.card</code> with its header, and the card's entry in "
         "<code>content/cards/oracle.json</code>. If you typed the header yourself, <code>$TOOL record</code> fetches "
         "the entry."),
        ("Write the abilities and check them.", "Sections 6 to 10."),
        ("Fetch its art.", "<code>$GODOT --headless --path . -s res://tools/art/fetch_art.gd</code> fetches art for "
         "every card that has none. Set its focus point in the Card Gallery when you like."),
        ("Review it against its Oracle text.", "<code>$TOOL review name</code> prints the generated text under the "
         "Oracle text. Mark each difference as the same meaning or a different one, and fix every different one."),
        ("Add its line to the rules text test.", "A card with abilities goes in <code>PRINTED</code> in "
         "<code>tests/ui/cards/test_ability_text.gd</code>, with the text the review accepted."),
        ("Give it a behavior test only if it is new.", "A card that repeats a tested pattern with other numbers "
         "needs none. One that puts parts together in a way no test covers gets a test in "
         "<code>tests/content/test_card_content.gd</code>."),
        ("Run the tests.", "<code>tools/test.sh --quick</code> while working and the whole suite before committing. "
         "<code>-gselect=test_card_spec_content</code>, <code>test_card_oracle_data</code> and "
         "<code>test_ability_text</code> are the three that check a card's file, its Oracle Data and its line in <code>PRINTED</code>."),
        ("Add it to the devlog list.", "A line for players in <code>docs/devlog/next.md</code>; cards added together "
         "share one."),
        ("Take it off the waiting list.", "If the card is in <code>docs/waiting_cards.md</code>, take it out."),
    ]
    for index, (title, body) in enumerate(steps, 1):
        out.append('<div class="step"><div class="sn">%d</div><div class="sb"><b>%s</b> %s</div></div>' % (index, title, body))
    out.append('</div>')
    out.append('<p>Adding a card makes it Content and nothing more. No deck, Pack or Store Pool holds it until '
        'someone adds its path there.</p>')

    out.append('<h2>11.2 Changing a card on purpose</h2>')
    out.append('<p>A <b>Rebalance</b> is a deliberate difference from a card\'s Oracle Data. Edit the file, check '
        'it, and unless the change is only to its Rarity, add the field (<code>name</code>, <code>mana_cost</code>, '
        '<code>type_line</code>, <code>power</code> or <code>toughness</code>) to the <code>"rebalanced"</code> list '
        'of the card\'s entry in <code>oracle.json</code>, so the test lets it through.</p>')

    out.append('<h2>11.3 A card of your own design</h2>')
    out.append('<p>The format has no opinion on where a card came from: Potions, Emblems and Token Definitions are '
        'all the game\'s own designs, written exactly this way. <code>content/cards/</code> does have an opinion. '
        'Every card file there must have an entry in <code>oracle.json</code>, and '
        '<code>test_card_oracle_data</code> fails for one that has none. So a card of your own can be written and '
        'checked today, anywhere in the project, but it cannot sit in <code>content/cards/</code> until the '
        'project decides where its own card designs live. Ask before you add one.</p>')

    out.append('<h2>11.4 When the engine cannot say it</h2>')
    out.append('<p>Stop writing. Say which words of the card no kind carries, and what the nearest kind does '
        'differently. <code>/primitives \"the text\"</code> does this breakdown and sketches the missing primitive. '
        'A new primitive is proposed, agreed, and built test-first; then the card is a few lines.</p>')

    out.append('<h2>11.5 Moving or renaming a file</h2>')
    out.append('<p>No tool moves a card. Its path is its identity: decks, Packs, Store Pools, other Card Specs and '
        'saved runs name it by path, and <code>oracle.json</code> and the art manifest by file name. Move it by '
        'rewriting every one of those by hand; the Content tests name any link left pointing at nothing.</p>')
    return "".join(out)
