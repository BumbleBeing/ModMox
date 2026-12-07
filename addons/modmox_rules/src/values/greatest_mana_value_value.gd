class_name GreatestManaValueValue
extends MmValue
## "The greatest mana value among [selection]", as Emissary Escort's "where X is the greatest
## mana value among other artifacts you control": the largest mana value (CR 202.3) of anything
## [member selection] finds right now, read from its current characteristics as
## [ManaValueFilter] reads it. So a token with no mana cost counts 0 (CR 202.3a), a copy counts
## what it copies (CR 707.2), and a permanent's {X} counts 0 (CR 202.3e). 0 when it finds
## nothing. The mana value counterpart of [GreatestPowerValue].

@export var selection: MmSelection


func evaluate(state: MmGameState, context: MmEffectContext) -> int:
	var greatest: int = 0
	for found: MmReference in selection.select(state, context):
		var game_object: MmGameObject = state.object(found.id) if found.is_object() else null
		if game_object != null:
			greatest = maxi(greatest, state.characteristics_of(game_object).mana_value())
	return greatest
