class_name SetNameContinuousEffect
extends MmContinuousEffect
## "[affected] is ... named [card name]", as Witness Protection's "named Legitimate
## Businessperson": the object has that name instead of its own. CR 613 gives a name set this
## way no layer, so it is set in layer 3, before anything in a later layer reads it (engine
## ADR 0018's second addendum). "Originally named" reads the Original, which no effect
## changes (ADR 0004), and the legend rule reads the name it has now (CR 704.5j).

@export var card_name: String = ""


func layer() -> Layer:
	return Layer.TEXT


func apply_to(characteristics: MmCharacteristics, _amounts: Array[int]) -> void:
	characteristics.name = card_name
