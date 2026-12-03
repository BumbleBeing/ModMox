class_name EveryCreatureTypeContinuousEffect
extends MmContinuousEffect
## "[affected] is every creature type" (layer 4, CR 613.1d, 205.3m), as Mutavault's and the
## Mutable Mod's "becomes a 2/2 creature with all creature types until end of turn" says
## (ADR 0075's addendum). It sets the flag changeling sets, so the object keeps its own
## subtypes and has every creature type besides (MmCharacteristics.has_subtype()). It is no
## ability, so losing all abilities in layer 6 leaves it, and a later effect in layer 4 that
## sets creature types, as a SetCreatureTypesContinuousEffect, takes it away again
## (CR 613.7).


func layer() -> Layer:
	return Layer.TYPE


func apply_to(characteristics: MmCharacteristics, _amounts: Array[int]) -> void:
	characteristics.is_every_creature_type = true
