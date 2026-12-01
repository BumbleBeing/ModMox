class_name CardLook
extends RefCounted
## Everything a card is drawn from: its characteristics as the viewer sees them, whether it
## is tapped, which art it uses and its rules text. Built the same way outside an encounter
## (from printed characteristics) and inside one (from a Player View), so a deck screen and
## the battlefield draw an unaffected card identically (ADR 0009).

## Power or toughness above its printed value prints green, below it red (A221).
const RAISED: Color = Color("#1f7a2a")
const LOWERED: Color = Color("#b3261e")
## A type line names every creature type at once as this (ADR 0075), drawn in its own color.
const EVERY_CREATURE_TYPE: String = "(All)"
const EVERY_CREATURE_TYPE_COLOR: Color = Color("#6b2fa0")

## What kind of thing this is the look of. An Emblem and a Potion are not cards and have no
## card type (ADR 0036): whoever makes the look says which it is, with of_held().
enum Kind { CARD, EMBLEM, POTION }

var kind: Kind = Kind.CARD
## A token (CR 111) is drawn as any card is (game ADR 0045); only its type line, "Token
## Creature — Cat", and the Inspector say what it is.
var is_token: bool = false
var name: String = ""
## In WUBRG order; empty means colorless.
var colors: Array[MmCardTypes.CardColor] = []
var card_types: Array[MmCardTypes.CardType] = []
var supertypes: Array[MmCardTypes.Supertype] = []
var subtypes: Array[String] = []
## Every creature type besides [member subtypes], as changeling makes it (CR 702.73a): the
## type line says "(All)" for its creature types (ADR 0075).
var is_every_creature_type: bool = false
## Null for a card with no mana cost, which is not the same as {0}.
var mana_cost: MmManaCost = null
var power: int = 0
var toughness: int = 0
var base_power: int = 0
var base_toughness: int = 0
var is_power_variable: bool = false
var is_toughness_variable: bool = false
## Damage marked on a creature this turn, shown on a Damage Chip. Always 0 as printed.
var damage_marked: int = 0
## How many counters of each kind are on a permanent; a kind it has none of is not listed.
var counters: Dictionary[MmCounter.Kind, int] = {}
## Every ability it has right now, including granted ones.
var abilities: Array[MmAbility] = []
var is_tapped: bool = false
## For a permanent: a creature that cannot attack or pay {T} yet (CR 302.6), drawn darkened
## a little under its Sickness Spiral.
var is_summoning_sick: bool = false
## For a permanent: the creature type chosen as it entered, drawn as its Chosen Type Chip
## (game ADR 0053), or "".
var chosen_creature_type: String = ""
## For a permanent: drawn grayed and darkened, because a cast from the top of the library
## it allows, or an ability of it that triggers only once each turn, is Spent this turn
## (game ADR 0055).
var is_dimmed: bool = false
## Which art to draw: the file name of the card's Card Definition, without its extension.
## Art belongs to the Card Definition, so a renamed Run Card keeps its art (A229).
var art_key: String = ""
## For an Emblem granted one (game ADR 0112): the sprite drawn where its art would be, its
## Armor's Armor Icon or a Portrait, with hard edges. Null for anything drawn from art_key.
var sprite: Texture2D = null
## The rules text to print, generated from the abilities by AbilityText whenever a look
## is made from characteristics or a view (A333). Only a basic land's is in parentheses:
## what a keyword means is a Reminder, listed by the Inspector (ADR 0033).
var rules_text: String = ""
## An Adventurer card's Adventure (engine ADR 0078), drawn on the left page of its book, or
## null. A spell cast as its Adventure is drawn as the whole card, with this half lit.
var adventure: CardLook = null
## Drawn as a spell cast as its Adventure: the creature's page is dimmed (game ADR 0079).
var is_adventure_cast: bool = false

## For an Emblem or a Potion: its abilities' text, one to an entry in the order of
## abilities, and which of them are Spent (ADR 0036), so each can be drawn apart.
var rules_lines: Array[String] = []
var spent_ability_indexes: Array[int] = []


## The look of a card outside any encounter, from its printed characteristics.
static func of_characteristics(characteristics: MmCharacteristics, card_art_key: String = "") -> CardLook:
	var look: CardLook = CardLook.new()
	look.name = characteristics.name
	look.colors = characteristics.colors.duplicate()
	look.card_types = characteristics.card_types.duplicate()
	look.supertypes = characteristics.supertypes.duplicate()
	look.subtypes = characteristics.subtypes.duplicate()
	look.is_every_creature_type = characteristics.is_every_creature_type
	look.mana_cost = characteristics.mana_cost
	look.power = characteristics.power
	look.toughness = characteristics.toughness
	look.base_power = characteristics.base_power
	look.base_toughness = characteristics.base_toughness
	look.is_power_variable = characteristics.is_power_variable
	look.is_toughness_variable = characteristics.is_toughness_variable
	look.abilities = characteristics.abilities.duplicate()
	look.art_key = card_art_key
	look.rules_text = AbilityText.of_card(look.abilities, look.card_types, look.supertypes, look.name)
	if characteristics.adventure != null:
		look.adventure = of_characteristics(characteristics.adventure)
	return look


## The look of a Game Object as a Player View shows it. A spell cast as its Adventure looks
## like the whole card, the Adventure's page lit and the creature's dimmed (game ADR 0079).
static func of_view(view: MmObjectView, card_art_key: String = "") -> CardLook:
	if view.is_adventure_spell and view.adventurer != null:
		var whole: CardLook = of_characteristics(view.adventurer, card_art_key)
		whole.adventure = _of_view_alone(view, card_art_key)
		whole.is_adventure_cast = true
		return whole
	var look: CardLook = _of_view_alone(view, card_art_key)
	if view.adventure != null:
		look.adventure = of_characteristics(view.adventure)
	return look


static func _of_view_alone(view: MmObjectView, card_art_key: String) -> CardLook:
	var look: CardLook = CardLook.new()
	look.name = view.name
	look.colors = view.colors.duplicate()
	look.card_types = view.card_types.duplicate()
	look.supertypes = view.supertypes.duplicate()
	look.subtypes = view.subtypes.duplicate()
	look.is_every_creature_type = view.is_every_creature_type
	look.mana_cost = view.mana_cost
	look.power = view.power
	look.toughness = view.toughness
	look.base_power = view.base_power
	look.base_toughness = view.base_toughness
	look.is_power_variable = view.is_power_variable
	look.is_toughness_variable = view.is_toughness_variable
	look.abilities = view.abilities.duplicate()
	look.is_tapped = view.is_tapped
	look.is_summoning_sick = view.is_summoning_sick
	look.damage_marked = view.damage_marked
	look.counters = view.counters.duplicate()
	look.is_token = view.is_token
	look.chosen_creature_type = view.chosen_creature_type
	look.is_dimmed = not view.permissions_used_this_turn.is_empty() or not view.triggered_this_turn.is_empty()
	look.art_key = card_art_key
	look.rules_text = AbilityText.of_card(look.abilities, look.card_types, look.supertypes, look.name, view.granting_names)
	return look


## The look of an Emblem or a Potion as a Player View shows it: [param held_kind] says
## which, and its text calls it "this emblem" or "this potion". Also the look of a Potion's
## ability on the stack, which keeps the Potion's art once the Potion is gone.
static func of_held(view: MmObjectView, held_art_key: String, held_kind: Kind) -> CardLook:
	var look: CardLook = of_view(view, held_art_key)
	look.kind = held_kind
	look.rules_lines = AbilityText.lines_of(look.abilities, noun_of(held_kind))
	look.rules_text = "\n".join(look.rules_lines)
	look.spent_ability_indexes = view.spent_ability_indexes.duplicate()
	return look


## The look of [param potion]'s ability on the stack, [param view]: the Potion itself is
## gone by then, so its name and what it does come from what it was authored as (ADR 0033).
static func of_potion_ability(view: MmObjectView, potion: MmCardDefinition, held_art_key: String) -> CardLook:
	var look: CardLook = of_held(view, held_art_key, Kind.POTION)
	look.name = potion.name
	look.abilities = potion.abilities.duplicate()
	look.rules_lines = AbilityText.lines_of(look.abilities, noun_of(Kind.POTION))
	look.rules_text = "\n".join(look.rules_lines)
	return look


## What a thing of [param held_kind] calls itself in its own text, or "" for a card, which
## AbilityText.self_noun() names from its types.
static func noun_of(held_kind: Kind) -> String:
	match held_kind:
		Kind.EMBLEM:
			return AbilityText.EMBLEM_NOUN
		Kind.POTION:
			return AbilityText.POTION_NOUN
	return ""


## The type line the GUI writes for an Emblem or a Potion, neither of which is a card type
## (ADR 0033, A536); "" for a card, whose type line comes from its types.
func held_type_line() -> String:
	match kind:
		Kind.EMBLEM:
			return "Emblem"
		Kind.POTION:
			return "Potion"
	return ""


## Whether the ability at [param ability_index] is a once-each-game ability that has been
## activated.
func is_ability_spent(ability_index: int) -> bool:
	return spent_ability_indexes.has(ability_index)


## A copy of this look to change, sharing its lists, which a look never changes.
func copy() -> CardLook:
	var made: CardLook = CardLook.new()
	for property: Dictionary in get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			made.set(property["name"], get(property["name"]))
	return made


## The look of [param definition] as printed, keyed to its file's art.
static func of_definition(definition: MmCardDefinition) -> CardLook:
	return of_characteristics(MmCharacteristics.printed(definition), definition.resource_path.get_file().get_basename())


func has_card_type(card_type: MmCardTypes.CardType) -> bool:
	return card_types.has(card_type)


func is_creature() -> bool:
	return has_card_type(MmCardTypes.CardType.CREATURE)


func is_permanent() -> bool:
	for card_type: MmCardTypes.CardType in MmCharacteristics.PERMANENT_TYPES:
		if has_card_type(card_type):
			return true
	return false


## The type line: supertypes, card types, then " — " and the subtypes.
func type_line() -> String:
	return "".join(PackedStringArray(type_line_texts()))


## The type line in runs, one for each of type_line_colors(): all of it in one, except that
## a look of every creature type ends in a run of its own, "(All)", which stands for its
## creature types after any other subtypes (ADR 0075).
## An Adventure's lines as the Inspector's Card Text writes them under its creature's text:
## its name and mana cost, its type line, then its rules (game ADR 0079).
func adventure_text_lines() -> Array[String]:
	var lines: Array[String] = []
	if adventure == null:
		return lines
	lines.append(adventure.name + ("" if adventure.mana_cost == null else " " + adventure.mana_cost.describe()))
	lines.append("".join(adventure.type_line_texts()))
	for line: String in adventure.printed_rules_text().split("\n"):
		if line != "":
			lines.append(line)
	return lines


func type_line_texts() -> Array[String]:
	var words: PackedStringArray = []
	if is_token:
		words.append("Token")
	for supertype: MmCardTypes.Supertype in supertypes:
		words.append((MmCardTypes.Supertype.keys()[supertype] as String).capitalize())
	for card_type: MmCardTypes.CardType in card_types:
		words.append((MmCardTypes.CardType.keys()[card_type] as String).capitalize())
	var line: String = " ".join(words)
	if not is_every_creature_type:
		if not subtypes.is_empty():
			line += " — " + " ".join(PackedStringArray(subtypes))
		return [line]
	var others: PackedStringArray = []
	for subtype: String in subtypes:
		if not CreatureTypes.is_creature_type(subtype):
			others.append(subtype)
	line += " — "
	if not others.is_empty():
		line += " ".join(others) + " "
	return [line, EVERY_CREATURE_TYPE]


## The color of each of type_line_texts().
func type_line_colors() -> Array[Color]:
	if is_every_creature_type:
		return [Color.BLACK, EVERY_CREATURE_TYPE_COLOR]
	return [Color.BLACK]


## Rules text as a Card Face prints it: anything in parentheses is left off, except on a
## basic land, whose parenthesized line is all it has.
func printed_rules_text() -> String:
	if supertypes.has(MmCardTypes.Supertype.BASIC):
		return rules_text
	var lines: PackedStringArray = []
	for line: String in rules_text.split("\n"):
		var kept: String = RegEx.create_from_string(" ?\\([^)]*\\)").sub(line, "", true).strip_edges()
		if kept != "":
			lines.append(kept)
	return "\n".join(lines)


## Power, "/" and toughness, with "*" for a number a characteristic-defining ability works
## out (CR 604.3).
func power_toughness_texts() -> Array[String]:
	return [
		"*" if is_power_variable else str(power), "/",
		"*" if is_toughness_variable else str(toughness),
	]


## The color of each of power_toughness_texts().
func power_toughness_colors() -> Array[Color]:
	return [_change_color(power, base_power), Color.BLACK, _change_color(toughness, base_toughness)]


static func _change_color(current: int, printed: int) -> Color:
	if current > printed:
		return RAISED
	if current < printed:
		return LOWERED
	return Color.BLACK
