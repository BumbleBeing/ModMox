class_name MulticoloredFilter
extends MmFilter
## Matches a multicolored Game Object: one of two or more colors (CR 105.2b), as Mage Tower
## Referee's "Whenever you cast a multicolored spell". A player has no colors, so it never
## matches one. Wrap it in a NotFilter for "monocolored or colorless".


func matches(state: MmGameState, candidate: MmReference, _context: MmEffectContext) -> bool:
	var game_object: MmGameObject = object_of(state, candidate)
	return game_object != null and state.characteristics_of(game_object).colors.size() >= 2
