class_name GreatestPowerValue
extends MmValue
## "The greatest power among [selection]", as Monstrous Onslaught's "the greatest power among
## creatures you control": the largest power of anything [member selection] finds right now.
## 0 when it finds nothing (CR 107.1b treats a negative result as 0 where an amount is read).

@export var selection: MmSelection


func evaluate(state: MmGameState, context: MmEffectContext) -> int:
	var greatest: int = 0
	for found: MmReference in selection.select(state, context):
		var game_object: MmGameObject = state.object(found.id) if found.is_object() else null
		if game_object != null:
			greatest = maxi(greatest, state.characteristics_of(game_object).power)
	return greatest
