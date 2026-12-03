class_name SearchLibraryEffect
extends MmEffect
## "Search your library for up to [amount] [filter] cards, reveal them, put them into
## [destination], then shuffle." (CR 701.23, ADR 0057). Its controller searches their own
## library: as it begins they are asked a ChooseCardsInLibraryDecision of the cards that
## match, and may find from none up to [member amount] of them (CR 701.23b). The cards
## found move together, then the library is shuffled, whether or not anything was found.
## With up to none, as Oreskos Explorer's X may be, nothing is asked and only the shuffle
## happens. With [member players] it is "[players] searches their library ... then
## shuffles", as Fertilid's Favor's "Target player searches" (engine ADR 0057's second
## addendum): the player found searches their own library instead, is asked the decision,
## and what they find goes to their own zones, under their control; with nobody found,
## nothing happens. With [member instead_condition] it adds "You may put that card onto
## [instead_destination] instead of putting it into [destination] if [instead_condition]", as
## Caravan Vigil's morbid (engine ADR 0057's third addendum): once a card is found, while the
## condition holds then, the searcher is asked whether it goes there instead, untapped.
## With the library as [member destination] it is "..., then shuffle and put that card on
## top", as Old Thrush says (engine ADR 0057's fourth addendum): the cards found never leave
## the library, which is shuffled first, and then they are put on top, in the order chosen,
## known to both players if revealed.
# Later: ask an AsEntersPayOrEntersTappedAbility's cost before a found land moves onto the
# battlefield (ADR 0052), once a card can find one there; unasked, it enters tapped.
# Later: several players searching in turn, as "each player searches", once a card says so.

## What may be found, such as a basic land card.
@export var filter: MmFilter
## The most cards that may be found: 1 for "a [filter] card", X for "up to X".
@export var amount: MmValue
## Whether the cards found are revealed (CR 701.20): one put into a hand is then a Known
## Card there for the other player.
@export var reveal: bool = true
## Where the cards found go. A card put onto the battlefield enters under the searcher's
## control. The library is "then shuffle and put that card on top".
@export var destination: MmZone.Kind = MmZone.Kind.HAND
## For the battlefield: "onto the battlefield tapped" (CR 110.5b).
@export var tapped: bool = false
## Who searches, such as "target player"; null for the effect's controller ("your
## library"). Only the first player it finds searches.
@export var players: MmSelection = null
## When the searcher may put the card found into [member instead_destination] instead, such
## as "if a creature died this turn"; null for never.
@export var instead_condition: MmCondition = null
## Where the card found may go instead while [member instead_condition] holds.
@export var instead_destination: MmZone.Kind = MmZone.Kind.BATTLEFIELD


func decision_as_it_begins(state: MmGameState, context: MmEffectContext, stack_object_id: int) -> MmPendingDecision:
	var searcher_id: int = _searcher_id(state, context)
	if searcher_id == MmGameState.NO_PLAYER:
		return null  # Nobody to search: nothing is found, and no library is shuffled.
	var matching: Array[int] = []
	for card: MmGameObject in state.player(searcher_id).library.objects():
		if filter == null or filter.matches(state, MmReference.to_object(card.id), context):
			matching.append(card.id)
	var most: int = maxi(0, amount.evaluate(state, context)) if amount != null else 1
	if most == 0:
		return null  # Up to none can find nothing, and everyone knows it: only the shuffle is left.
	var constant: ConstantValue = amount as ConstantValue
	var is_up_to: bool = constant == null or constant.value != 1
	return ChooseCardsInLibraryDecision.new(searcher_id, stack_object_id, matching, most, filter, is_up_to)


## Where the cards found go, then their object IDs, in the order they were chosen; nothing
## when none was found.
func numbers_with_answer(_state: MmGameState, _context: MmEffectContext, answer: Variant) -> Array[int]:
	var found: Array[int] = MmPendingDecision.ids_of(answer)
	if found.is_empty():
		return found
	var worked_out: Array[int] = [destination]
	worked_out.append_array(found)
	return worked_out


## Whether the card found goes to [member instead_destination] instead: asked of the searcher
## once a card is found, only while [member instead_condition] holds (engine ADR 0057's third
## addendum).
# Later: several cards found that may each go elsewhere, once a card says so.
func decision_once_answered(state: MmGameState, context: MmEffectContext, answer: Variant,
		stack_object_id: int) -> MmPendingDecision:
	var found: Array[int] = MmPendingDecision.ids_of(answer)
	if instead_condition == null or found.is_empty() or not instead_condition.is_true(state, context):
		return null
	return ChooseYesOrNoDecision.as_putting_instead(_searcher_id(state, context), stack_object_id, self, found[0],
		instead_destination)


## As numbers_with_answer(), with yes to [param later_answer] sending them to
## [member instead_destination].
func numbers_with_answers(state: MmGameState, context: MmEffectContext, answer: Variant, later_answer: Variant) -> Array[int]:
	var worked_out: Array[int] = numbers_with_answer(state, context, answer)
	if not worked_out.is_empty() and (later_answer as int) == ChooseYesOrNoDecision.Choice.YES:
		worked_out[0] = instead_destination
	return worked_out


func next_batch(state: MmGameState, context: MmEffectContext, step: int, numbers: Array[int]) -> Array[MmEvent]:
	var searcher_id: int = _searcher_id(state, context)
	if searcher_id == MmGameState.NO_PLAYER:
		return []
	var library: MmZone = state.player(searcher_id).library
	if not numbers.is_empty() and (numbers[0] as MmZone.Kind) == MmZone.Kind.LIBRARY:
		return _shuffled_then_on_top(searcher_id, library, step, numbers.slice(1))
	var moves_first: bool = numbers.size() > 1
	if step == 0 and moves_first:
		var to_kind: MmZone.Kind = numbers[0] as MmZone.Kind
		var to_zone: MmZone = state.zone(to_kind, searcher_id)
		var batch: Array[MmEvent] = []
		for id: int in numbers.slice(1):
			var found: MmGameObject = state.object(id)
			if found == null or found.zone() != library:
				continue
			var moved: ZoneChangeEvent = ZoneChangeEvent.new(found, to_zone, MmZone.BOTTOM, ZoneChangeEvent.Reason.SEARCH)
			moved.revealed = reveal
			moved.tapped_on_arrival = tapped and to_kind == destination  # Morbid's battlefield is untapped.
			batch.append(moved)
		return batch
	if step == (1 if moves_first else 0):
		return [ShuffleEvent.new(library)]
	return []


## Engine ADR 0057's fourth addendum: the library shuffled, then [param found_ids] put on top
## of it, the first on top.
func _shuffled_then_on_top(searcher_id: int, library: MmZone, step: int, found_ids: Array[int]) -> Array[MmEvent]:
	if step == 0:
		return [ShuffleEvent.new(library)]
	if step == 1:
		var on_top: LibraryTopOrderedEvent = LibraryTopOrderedEvent.new(searcher_id, found_ids)
		on_top.is_revealed = reveal
		return [on_top]
	return []


func selections() -> Array[MmSelection]:
	return [players] if players != null else [] as Array[MmSelection]


## The player who searches: the first player [member players] finds, or the effect's
## controller without it; MmGameState.NO_PLAYER when it finds none.
func _searcher_id(state: MmGameState, context: MmEffectContext) -> int:
	if players == null:
		return context.controller_id
	for found: MmReference in players.select(state, context):
		if found.is_player():
			return found.id
	return MmGameState.NO_PLAYER
