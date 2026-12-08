class_name BecomesTargetTrigger
extends MmTrigger
## "Whenever [filter] becomes the target of a spell or ability [whose] controls" (CR 115.1,
## 603.2), as ward is (CR 702.21a). It triggers as each target is chosen, while the spell or
## ability is being put on the stack, and goes on the stack once it is (CR 603.3). "That
## player" is the controller of the spell or ability, and "it" the spell or ability. With
## [member is_spells_only] it is "Whenever [filter] becomes the target of a spell", as
## Bonecrusher Giant says: an activated or triggered ability never triggers it.
## With [member is_first_time_each_turn] it is "... for the first time each turn", as valiant
## says: it triggers only the first time each turn the target becomes the target of a spell
## or ability of that player (TargetChosenEvent.is_first_this_turn), which counts whether or
## not this ability triggered then, so one made the target while it had lost all abilities
## has had its first time (engine ADR 0062's addendum). The target keeps the count, so one
## that leaves and returns is a new object with a first time of its own (ADR 0008).
# Later: a permanent made the target of one spell twice, through two "target" words, becomes
# its target once; it triggers twice here. Once a card can aim one spell at one object twice.
# Later: "for the first time each turn" with whose ANY, the first time of anyone's spell or
# ability. Once a card says it.

## Null matches anything that becomes a target, a player included.
@export var filter: MmFilter = null
## Compared with the controller of the spell or ability.
@export var whose: MmTrigger.Whose = MmTrigger.Whose.ANY
## "Of a spell" only (CR 112.1): a card or a copy of one on the stack, never an ability.
@export var is_spells_only: bool = false
## "For the first time each turn": only the target's first time this turn as the target of a
## spell or ability of the player [member whose] names, YOU or OPPONENT.
@export var is_first_time_each_turn: bool = false


func matches(state: MmGameState, event: MmEvent, context: MmEffectContext) -> bool:
	var chosen: TargetChosenEvent = event as TargetChosenEvent
	if chosen == null or chosen.target == null:
		return false
	var targeting: MmGameObject = state.object(chosen.object_id)
	if targeting == null or not is_whose(whose, targeting.controller_id, context):
		return false
	if is_spells_only and not targeting.is_card_or_copy():
		return false
	if is_first_time_each_turn and not chosen.is_first_this_turn:
		return false
	return filter == null or filter.matches(state, chosen.target, context)


func triggering_player_id(state: MmGameState, event: MmEvent) -> int:
	var targeting: MmGameObject = state.object((event as TargetChosenEvent).object_id)
	return MmGameState.NO_PLAYER if targeting == null else targeting.controller_id


func triggering_object_id(event: MmEvent) -> int:
	var chosen: TargetChosenEvent = event as TargetChosenEvent
	return 0 if chosen == null else chosen.object_id


## Whether, with [member is_first_time_each_turn], [param game_object]'s first time this turn
## has passed for an ability controlled by [param controller_id]: it has become the target of
## a spell or ability of the player [member whose] names this Game Turn, whether or not the
## ability triggered then. Never with whose ANY.
func is_first_time_passed(state: MmGameState, game_object: MmGameObject, controller_id: int) -> bool:
	if not is_first_time_each_turn:
		return false
	match whose:
		MmTrigger.Whose.YOU:
			return game_object.was_targeted_by_in(controller_id, state.game_turn)
		MmTrigger.Whose.OPPONENT:
			return game_object.was_targeted_by_in(state.opponent_of(controller_id).id, state.game_turn)
	return false
