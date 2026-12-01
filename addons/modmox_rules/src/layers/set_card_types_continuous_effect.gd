class_name SetCardTypesContinuousEffect
extends MmContinuousEffect
## "[affected] is a [card types]" (layer 4, CR 613.1d), as Eaten by Piranhas's "is a black
## Skeleton creature": the new card types replace every card type it had (CR 205.1a). Its
## supertypes are not card types, so a legendary creature stays legendary (CR 205.4). A
## subtype goes with the card type it belongs to (CR 205.1a): its creature types stay only
## while it is still a creature, and every other subtype, such as Equipment, only while it is
## still something other than a creature. Kindred keeps creature types as a creature does
## (CR 308.3, 205.3d, engine ADR 0114). One that says "in addition to its other types" is
## an AddCardTypesContinuousEffect instead.
## Later: telling an artifact's subtypes from an enchantment's and a land's, once an effect
## sets card types other than creature alone.

## The card types it is, in order.
@export var card_types: Array[MmCardTypes.CardType] = []


func layer() -> Layer:
	return Layer.TYPE


func apply_to(characteristics: MmCharacteristics, _amounts: Array[int]) -> void:
	characteristics.card_types = card_types.duplicate()
	var is_creature: bool = card_types.has(MmCardTypes.CardType.CREATURE) or card_types.has(MmCardTypes.CardType.KINDRED)
	var is_other: bool = card_types.any(func(card_type: MmCardTypes.CardType) -> bool:
		return card_type != MmCardTypes.CardType.CREATURE and card_type != MmCardTypes.CardType.KINDRED)
	var kept: Array[String] = []
	for subtype: String in characteristics.subtypes:
		var belongs: bool = is_creature if CreatureTypes.is_creature_type(subtype) else is_other
		if belongs:
			kept.append(subtype)
	characteristics.subtypes = kept
	characteristics.is_every_creature_type = characteristics.is_every_creature_type and is_creature
