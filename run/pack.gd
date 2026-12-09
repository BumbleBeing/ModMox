class_name Pack
extends Resource
## A Pack (game glossary, game ADR 0124) as Content: one of the authored sets of 20 cards a
## run's first Deck is made from, two at a time, one file each in content/packs/, added with
## /add-pack. It holds the same cards every time, about eight of them basic lands, and may
## hold any card but a Power-9 card. Its colors are never authored: they are those of its
## cards that are not lands (colors()). Choose your Packs shows only its name, its colors and
## its Face Card's art, cropped around face_focus when it has one, and around the card's own
## focus point otherwise, which is set for the card's landscape art window and can miss in a
## Pack's tall crop.
## PackOffers draws the offers from those in Content, Run.take_pack() makes the first Deck of
## two, and the card gallery's Packs page sets face_focus. Later (milestone 36): Packs an
## Achievement unlocks.
##
## Saved files leave out values equal to these defaults, so never change a default once Packs
## exist; add a new property instead.

## How many cards a Pack holds: two make a Deck of 40, the least that is legal.
const SIZE: int = 20
## The face_focus of a Pack whose crop keeps to its Face Card's own focus point.
const NO_FOCUS: Vector2 = Vector2(-1, -1)

## What the Pack is called on Choose your Packs, and in the name of a Deck made from it.
@export var name: String = ""
## The card whose art Choose your Packs shows for it: one of its own, never a basic land.
@export var face: MmCardDefinition
## Every card it holds, one entry for each copy, basic lands included, in the order authored.
@export var cards: Array[MmCardDefinition] = []
## The point of the Face Card's art (0 to 1 on each axis) the Pack's crop keeps as near its
## middle as it can, or NO_FOCUS for the card's own.
@export var face_focus: Vector2 = NO_FOCUS


## Whether the Pack's crop has a focus point of its own.
func has_face_focus() -> bool:
	return face_focus != NO_FOCUS


## The colors of its cards that are not lands, each once, in WUBRG order: none for a Pack of
## colorless cards and lands.
func colors() -> Array[MmCardTypes.CardColor]:
	var held: Array[MmCardTypes.CardColor] = []
	for card: MmCardDefinition in cards:
		if card == null or card.card_types.has(MmCardTypes.CardType.LAND):
			continue
		for color: MmCardTypes.CardColor in MmCharacteristics.printed(card).colors:
			if not held.has(color):
				held.append(color)
	held.sort()
	return held


## What is wrong with the Pack as authored, a sentence each, or none.
func problems() -> Array[String]:
	var found: Array[String] = []
	if name.strip_edges() == "":
		found.append("A Pack needs a name.")
	if cards.size() != SIZE:
		found.append("A Pack holds %d cards, not %d." % [SIZE, cards.size()])
	if cards.has(null):
		found.append("Every card of a Pack must be a Card Definition in Content.")
	if face == null:
		found.append("A Pack needs a Face Card.")
	elif not cards.has(face):
		found.append("Its Face Card, %s, is not one of its cards." % face.name)
	elif face.supertypes.has(MmCardTypes.Supertype.BASIC) and face.card_types.has(MmCardTypes.CardType.LAND):
		found.append("A basic land cannot be its Face Card.")
	var named: Array[String] = []
	for card: MmCardDefinition in cards:
		if card != null and card.rarity == MmCardDefinition.Rarity.POWER_NINE and not named.has(card.name):
			named.append(card.name)
			found.append("%s is a Power-9 card, which no Pack may hold." % card.name)
	if has_face_focus() and not (face_focus.x >= 0.0 and face_focus.x <= 1.0 and face_focus.y >= 0.0
			and face_focus.y <= 1.0):
		found.append("Its Face Card's focus point must lie on the art, from 0 to 1 each way.")
	return found
