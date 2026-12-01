class_name IsTappedFilter
extends MmFilter
## Matches a tapped permanent. Wrap it in a NotFilter for "untapped".


func matches(state: MmGameState, candidate: MmReference, _context: MmEffectContext) -> bool:
	var game_object: MmGameObject = object_of(state, candidate)
	return game_object != null and game_object.is_tapped
