class_name HasCardTypeFilter
extends MmFilter
## Matches a Game Object that currently has [member card_type].

@export var card_type: MmCardTypes.CardType = MmCardTypes.CardType.CREATURE


func matches(state: MmGameState, candidate: MmReference, _context: MmEffectContext) -> bool:
	var game_object: MmGameObject = object_of(state, candidate)
	return game_object != null and state.characteristics_of(game_object).has_card_type(card_type)
