class_name HasSubtypeFilter
extends MmFilter
## Matches a Game Object that currently has the subtype [member subtype], such as "Wall".

@export var subtype: String = ""


func matches(state: MmGameState, candidate: MmReference, _context: MmEffectContext) -> bool:
	var game_object: MmGameObject = object_of(state, candidate)
	return game_object != null and state.characteristics_of(game_object).has_subtype(subtype)
