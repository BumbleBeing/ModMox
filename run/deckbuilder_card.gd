class_name DeckbuilderCard
extends RefCounted
## One card as the deckbuilder handles it: a Run Card, the identity that lasts the run, and
## the Mods in its Mod Slots (ADR 0028). Every card is its own; nothing is stacked. The Mods'
## names go in front of the card's own, as ModdedName puts them (A559, ADR 0029).

## How many Mod Slots a card has, Hexes included. A basic land has them too (A558).
const MOD_SLOTS: int = 3
## Where a card sorts by color: white to green, then multicolor, then colorless.
const MULTICOLOR_RANK: int = 5
const COLORLESS_RANK: int = 6

var id: int = 0
var run_card: MmRunCard = null
## The Mods on the card, in the order earned. Each one's Modifications are on the Run Card.
var mods: Array[Mod] = []

## How many times the card has changed: one more for each Mod attached or taken off, so that
## whatever is worked out from the card, such as how it is drawn, knows when to work it out
## again.
var revision: int = 0

var _characteristics: MmCharacteristics = null
var _original_characteristics: MmCharacteristics = null


func _init(card_id: int, card: MmRunCard) -> void:
	id = card_id
	run_card = card


## The card's printed characteristics as it reads now, with every Mod applied and each
## Mod's name in front of its own. Never change what it returns.
func characteristics() -> MmCharacteristics:
	if _characteristics == null:
		_characteristics = MmCharacteristics.printed(run_card.flatten())
		_characteristics.name = ModdedName.of(_characteristics.name, mods)
	return _characteristics


## The printed characteristics of its Card Definition: no Mods and no Hexes. Never change
## what it returns.
func original_characteristics() -> MmCharacteristics:
	if _original_characteristics == null:
		_original_characteristics = MmCharacteristics.printed(run_card.base)
	return _original_characteristics


## The card's name as it reads now, its Modded Name.
func card_name() -> String:
	return characteristics().name


## Which art the card is drawn with: its Card Definition's file name, whatever the Mods
## have made of it.
func art_key() -> String:
	return run_card.base.resource_path.get_file().get_basename()


## Whether it has a Mod or a Hex, and so differs from its Original.
func is_modified() -> bool:
	return not mods.is_empty()


func is_land() -> bool:
	return characteristics().has_card_type(MmCardTypes.CardType.LAND)


func is_basic_land() -> bool:
	return is_land() and run_card.base.supertypes.has(MmCardTypes.Supertype.BASIC)


func mana_value() -> int:
	return characteristics().mana_value()


func color_rank() -> int:
	var colors: Array[MmCardTypes.CardColor] = characteristics().colors
	if colors.is_empty():
		return COLORLESS_RANK
	return MULTICOLOR_RANK if colors.size() > 1 else colors[0] as int


func mod_slots() -> int:
	return MOD_SLOTS


func has_empty_mod_slot() -> bool:
	return mods.size() < mod_slots()


## Puts [param mod] in the next Mod Slot. Whether it may go there is the caller's question
## (Mod.is_applicable_to): a Hex arrives without being asked.
func attach(mod: Mod) -> void:
	mods.append(mod)
	run_card.modifications.append_array(mod.modifications())
	revision += 1
	_characteristics = null


## Takes the Mod or Hex in Mod Slot [param index] off, and returns it: the card then reads as
## if its other Mods had been put on in order (milestone 25's Removal). Whether it may come off
## is the caller's question (Run.remove_mod).
func detach(index: int) -> Mod:
	var taken: Mod = mods[index]
	mods.remove_at(index)
	run_card.modifications.clear()
	for kept: Mod in mods:
		run_card.modifications.append_array(kept.modifications())
	revision += 1
	_characteristics = null
	return taken


## A throwaway copy of this card as it would be with [param mod] in its next Mod Slot,
## for showing before it is applied. This card is not changed.
func with_mod(mod: Mod) -> DeckbuilderCard:
	var copy_card: MmRunCard = MmRunCard.new()
	copy_card.base = run_card.base
	copy_card.modifications = run_card.modifications.duplicate()
	var copy: DeckbuilderCard = DeckbuilderCard.new(id, copy_card)
	copy.mods = mods.duplicate()
	copy.attach(mod)
	return copy


## Whether this card comes before [param other] in a column: color, then name.
func sorts_before(other: DeckbuilderCard) -> bool:
	if color_rank() != other.color_rank():
		return color_rank() < other.color_rank()
	return comes_before_by_name(other)


func comes_before_by_name(other: DeckbuilderCard) -> bool:
	var order: int = card_name().naturalnocasecmp_to(other.card_name())
	return id < other.id if order == 0 else order < 0
