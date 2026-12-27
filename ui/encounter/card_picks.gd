class_name CardPicks
extends RefCounted
## The Hero's half-made answer to a decision that chooses cards from their hand (13e-2):
## which to put on the bottom after keeping, or which to discard; or permanents on the
## battlefield, such as creatures to tap for a cost (ChoosePermanentsDecision); or up to
## some number of cards in the Hero's library, found by a search (ChooseCardsInLibraryDecision,
## game ADR 0058), any number of which up to that answers; or up to some number of target
## permanents, cards in a graveyard or players (ChooseTargetsDecision, game ADR 0022, 0032's
## addendum, and 0022's for players), any number of which up to that answers too. Cards are picked one
## click at a time, and the answer lists them in the order picked, so the last card put on
## the bottom ends up lowest. Kept by the Encounter Screen outside the nodes it redraws, as
## a CombatSelection is, and confirmed with a button.
##
## Cards are known here by Game Object ID, as the decision names them: nothing moves while
## the decision is pending, so the IDs hold. A player is known by player ID, kept apart from
## Game Object IDs, since the Villain is player 1 and a card may be object 1.

var _decision: MmPendingDecision = null
var _candidates: Array[MmReference] = []
var _count: int = 0
## The least that must be picked: 1 for "one or two targets" (engine ADR 0014's third
## addendum), the count for permanents picked for a cost, 0 for anything else that may be
## confirmed with fewer than the count, as "untap up to two lands".
var _least: int = 0
var _picked: Array[MmReference] = []
## The picks before each click, for undo.
var _history: Array = []


## Whether [param decision] is answered by picking cards.
static func covers(decision: MmPendingDecision) -> bool:
	return decision is ChooseCardsToBottomDecision or decision is ChooseCardsToDiscardDecision \
		or decision is ChoosePermanentsDecision or decision is ChooseCardsInLibraryDecision \
		or decision is ChooseTargetsDecision


func _init(decision: MmPendingDecision = null) -> void:
	if decision is ChooseCardsToBottomDecision:
		_decision = decision
		_candidates = _objects((decision as ChooseCardsToBottomDecision).candidate_ids)
		_count = (decision as ChooseCardsToBottomDecision).count
	elif decision is ChooseCardsToDiscardDecision:
		_decision = decision
		_candidates = _objects((decision as ChooseCardsToDiscardDecision).candidate_ids)
		_count = (decision as ChooseCardsToDiscardDecision).count
	elif decision is ChoosePermanentsDecision:
		_decision = decision
		_candidates = _objects((decision as ChoosePermanentsDecision).candidate_ids)
		_count = (decision as ChoosePermanentsDecision).count
		_least = (decision as ChoosePermanentsDecision).least
	elif decision is ChooseCardsInLibraryDecision:
		_decision = decision
		_candidates = _objects((decision as ChooseCardsInLibraryDecision).candidate_ids)
		_count = (decision as ChooseCardsInLibraryDecision).most
	elif decision is ChooseTargetsDecision:
		_decision = decision
		_candidates = (decision as ChooseTargetsDecision).candidates.duplicate()
		_count = (decision as ChooseTargetsDecision).most
		_least = (decision as ChooseTargetsDecision).least


## Whether these are the picks being made for [param decision]: a new decision needs new ones.
func is_for(decision: MmPendingDecision) -> bool:
	return _decision == decision


func is_active() -> bool:
	return _decision != null


func is_bottoming() -> bool:
	return _decision is ChooseCardsToBottomDecision


func is_discarding() -> bool:
	return _decision is ChooseCardsToDiscardDecision


## Whether the picks are cards found by a search, clicked in the Hero's Library window.
func is_searching() -> bool:
	return _decision is ChooseCardsInLibraryDecision


## Whether the picks are permanents on the battlefield, clicked there.
func is_picking_permanents() -> bool:
	return _decision is ChoosePermanentsDecision


## Whether the picks are "up to" some number of targets: permanents clicked on the
## battlefield, or cards clicked in a Graveyard window (game ADR 0032's addendum).
func is_targeting() -> bool:
	return _decision is ChooseTargetsDecision


## Whether the picks are permanents clicked on the battlefield: to pay a cost, or targets.
func is_picking_on_battlefield() -> bool:
	return is_picking_permanents() or is_targeting()


## Whether the order picked changes anything: only for several cards put on the bottom.
func is_ordered() -> bool:
	return is_bottoming() and _count > 1


## How many cards must be picked.
func count() -> int:
	return _count


## The cards picked so far, in the order picked; never a player picked as a target.
func picked() -> Array[int]:
	var ids: Array[int] = []
	for chosen: MmReference in _picked:
		if chosen.is_object():
			ids.append(chosen.id)
	return ids


## How many have been picked so far, players picked as targets too.
func picked_count() -> int:
	return _picked.size()


func is_picked(object_id: int) -> bool:
	return _place_in(_picked, MmReference.to_object(object_id)) != -1


## Whether player [param player_id] has been picked as a target.
func is_player_picked(player_id: int) -> bool:
	return _place_in(_picked, MmReference.to_player(player_id)) != -1


## Whether [param object_id] is one of what may be picked.
func is_candidate(object_id: int) -> bool:
	return _place_in(_candidates, MmReference.to_object(object_id)) != -1


## Whether player [param player_id] is one of the targets that may be picked.
func is_player_candidate(player_id: int) -> bool:
	return _place_in(_candidates, MmReference.to_player(player_id)) != -1


## Whether [param object_id] can be picked now: a card of the decision, not picked yet,
## while fewer than the count are.
func can_pick(object_id: int) -> bool:
	return _can_pick(MmReference.to_object(object_id))


## Whether player [param player_id] can be picked as a target now.
func can_pick_player(player_id: int) -> bool:
	return _can_pick(MmReference.to_player(player_id))


## Picks [param object_id]. Returns whether it could.
func pick(object_id: int) -> bool:
	return _pick(MmReference.to_object(object_id))


## Picks [param object_id], or lets it go if it was picked. Returns whether anything changed.
func toggle(object_id: int) -> bool:
	return _toggle(MmReference.to_object(object_id))


## Picks player [param player_id] as a target, or lets them go if they were picked (game
## ADR 0022's addendum). Returns whether anything changed.
func toggle_player(player_id: int) -> bool:
	return _toggle(MmReference.to_player(player_id))


func can_undo() -> bool:
	return not _history.is_empty()


## Takes back the last click. Returns whether there was one.
func undo() -> bool:
	if _history.is_empty():
		return false
	_picked.assign(_history.pop_back() as Array)
	return true


## Whether the picks answer: as many as asked for, or for a search, targets or "up to" some
## permanents any number up to that.
func is_complete() -> bool:
	if is_searching() or is_targeting() or is_picking_permanents():
		return _picked.size() >= _least and _picked.size() <= _count
	return is_active() and _picked.size() == _count


## Whether the permanents picked are to be untapped, as "untap up to two lands" asks (engine
## ADR 0014's sixth addendum), so each is drawn untapped once picked.
func is_untapping() -> bool:
	return is_picking_permanents() and (_decision as ChoosePermanentsDecision).purpose == ChoosePermanentsDecision.Purpose.UNTAP


## Whether the permanents are picked for an effect that sacrifices them, or keeps one and
## sacrifices the rest, as Accursed Marauder's or the Mod Cataclysmic's asks (game ADR
## 0127): the click that makes the last pick answers, so the pass button has nothing to
## confirm, and pointing at a candidate shows what picking it would sacrifice.
func is_sacrificing_for_effect() -> bool:
	var pick: ChoosePermanentsDecision = _decision as ChoosePermanentsDecision
	return pick != null and pick.is_for_effect and (pick.purpose == ChoosePermanentsDecision.Purpose.SACRIFICE
		or pick.purpose == ChoosePermanentsDecision.Purpose.KEEP)


## What picking [param object_id] would sacrifice, as the decision answers it: that
## permanent, or for a keep every other candidate (game ADR 0127).
func sacrificed_by_picking(object_id: int) -> Array[int]:
	var pick: ChoosePermanentsDecision = _decision as ChoosePermanentsDecision
	if pick == null:
		return [] as Array[int]
	return pick.sacrificed_with([object_id] as Array[int])


## What confirming the permanents picked does, on the pass button: "Untap nothing" with none
## picked and "Confirm untap" otherwise, for lands to untap; "Tap 3" for anything else.
func permanents_confirm_text() -> String:
	if is_untapping():
		return "Untap nothing" if _picked.is_empty() else "Confirm untap"
	return "Tap %d" % _count


## Whether no more can be picked: as many as asked for, or every candidate. Picking up to
## some number of targets answers once this is so (game ADR 0022).
func has_nothing_left_to_pick() -> bool:
	return _picked.size() >= mini(_count, _candidates.size())


## What confirming a search does, on the pass button: "Find nothing", "Find Forest" or
## "Find 2 cards" (game ADR 0058). [param view] names the card.
func search_confirm_text(view: MmPlayerView) -> String:
	if _picked.is_empty():
		return "Find nothing"
	if _picked.size() == 1:
		return "Find " + EncounterSnapshot.name_in(view, _picked[0].id)
	return "Find %d cards" % _picked.size()


## What confirming targets does, on the pass button: "No targets" with none picked, and
## otherwise "Confirm targets".
func targets_confirm_text() -> String:
	# "One or two targets" can't be confirmed with none: it waits, greyed, for one.
	return "No targets" if _picked.is_empty() and _least == 0 else "Confirm targets"


## The decision's answer: the picked cards' IDs, in the order picked; for targets, their
## places among the decision's candidates.
func answer() -> Array:
	var ids: Array = []
	for chosen: MmReference in _picked:
		ids.append(_place_in(_candidates, chosen) if is_targeting() else chosen.id)
	return ids


## What the Hero is asked, in one line.
func prompt() -> String:
	var cards: String = "%d card%s" % [_count, "" if _count == 1 else "s"]
	if is_bottoming():
		return "Put %s on the bottom" % cards
	if is_discarding():
		return "Discard %s (%d chosen)" % [cards, _picked.size()]
	return ""


## [param ids], Game Object IDs, as references.
static func _objects(ids: Array[int]) -> Array[MmReference]:
	var references: Array[MmReference] = []
	for id: int in ids:
		references.append(MmReference.to_object(id))
	return references


## The place of [param wanted] among [param references], or -1.
static func _place_in(references: Array[MmReference], wanted: MmReference) -> int:
	for place: int in references.size():
		if references[place].equals(wanted):
			return place
	return -1


func _can_pick(wanted: MmReference) -> bool:
	return _place_in(_candidates, wanted) != -1 and _place_in(_picked, wanted) == -1 and _picked.size() < _count


func _pick(wanted: MmReference) -> bool:
	if not _can_pick(wanted):
		return false
	_history.append(_picked.duplicate())
	_picked.append(wanted)
	return true


func _toggle(wanted: MmReference) -> bool:
	var place: int = _place_in(_picked, wanted)
	if place == -1:
		return _pick(wanted)
	_history.append(_picked.duplicate())
	_picked.remove_at(place)
	return true
