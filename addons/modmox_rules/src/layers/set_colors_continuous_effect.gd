class_name SetColorsContinuousEffect
extends MmContinuousEffect
## "[affected] is [colors]" (layer 5, CR 613.1e), as Eaten by Piranhas's "is a black
## Skeleton creature": the new colors replace every color it had (CR 105.3), so a colorless
## object becomes that color and a green one is no longer green.

## The colors it is, kept in WUBRG order.
@export var colors: Array[MmCardTypes.CardColor] = []


func layer() -> Layer:
	return Layer.COLOR


func apply_to(characteristics: MmCharacteristics, _amounts: Array[int]) -> void:
	var ordered: Array[MmCardTypes.CardColor] = []
	for color: MmCardTypes.CardColor in MmCardTypes.CardColor.values():
		if colors.has(color):
			ordered.append(color)
	characteristics.colors = ordered
