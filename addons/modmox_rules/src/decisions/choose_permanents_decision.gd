class_name ChoosePermanentsDecision
extends MmPendingDecision
## A player picks exactly [member count] of [member candidate_ids] to pay part of a cost,
## such as "Tap three untapped creatures you control" or "return a permanent you control to
## its owner's hand" (CR 601.2h), or for an effect as it resolves, as "each opponent
## sacrifices a creature" asks (CR 701.21a), or the one a player keeps as "each player
## chooses a creature they control, then sacrifices the rest" asks, or the permanents an "up
## to" choice of an effect finds, as Cloud of Faeries' "untap up to two lands" (engine ADR
## 0014's sixth addendum). Answer: an Array of distinct object IDs from
## [member candidate_ids], from [member least] to [member count] of them (ADR 0016).
## When each player sacrifices or keeps one in turn, it carries what the effect is already
## bound to sacrifice, and answers what a pick would sacrifice, so that the player sees both
## (CR 101.4b, game ADR 0127).

## What paying does to the permanents picked, so that what is asked can be put in words.
## KEEP is the one exception: the permanent picked stays, and the others go.
enum Purpose { TAP = 0, RETURN_TO_HAND = 1, SACRIFICE = 2, REMOVE_COUNTERS = 3, KEEP = 4, UNTAP = 5 }

## The spell or ability, on the stack, whose cost or effect this is; for a mana ability's
## cost, which uses no stack, the ability's source ([member is_for_mana_ability]).
var stack_object_id: int
## The most that may be picked; for a cost or a sacrifice, exactly that many.
var count: int
## The fewest that may be picked: [member count] unless the choice is "up to" some number,
## when it is 0.
var least: int
## For an "up to" choice of an effect, the choice index its ChosenSelection reads;
## otherwise ChooseObjectDecision.NO_CHOICE_INDEX.
var choice_index: int = ChooseObjectDecision.NO_CHOICE_INDEX
## The permanents that may be picked, in ID order.
var candidate_ids: Array[int]
## What may be picked, so that what is asked can be put in words. Card data, never changed.
var filter: MmFilter
var purpose: Purpose = Purpose.TAP
## For REMOVE_COUNTERS, the kind and how many come off the permanent picked, as Bolrac-Clan
## Crusher's "Remove a +1/+1 counter from a creature you control" says.
var counter_kind: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
var counters_removed: int = 0
## Whether an effect asks it as it resolves (SacrificeEffect, SacrificeTheRestEffect),
## rather than a cost being paid, so it can never be taken back.
var is_for_effect: bool = false
## Whether a mana ability's cost asks it as the ability is activated (CR 605.3a, engine ADR
## 0105), as Jaspera Sentinel's "Tap an untapped creature you control": nothing is on the
## stack, and [member stack_object_id] is the ability's source.
var is_for_mana_ability: bool = false
## For an effect's SACRIFICE or KEEP, what the effect will sacrifice whatever this player
## picks, in ID order: what a player before them chose to sacrifice, the rest of what one
## before them kept beside, and every match of a player with no choice (CR 101.4b, game ADR
## 0127). Never this player's own candidates. Empty for anything else.
var bound_ids: Array[int] = []


func _init(deciding_player_id: int, object_id: int, pick_count: int, candidates: Array[int], picked_from: MmFilter) -> void:
	super(deciding_player_id)
	stack_object_id = object_id
	count = pick_count
	least = pick_count
	candidate_ids = candidates.duplicate()
	filter = picked_from


## What this player would sacrifice of their own were [param picked] their answer, in ID
## order: the permanents picked for SACRIFICE, every candidate not picked for KEEP, and
## nothing for any other purpose (game ADR 0127).
func sacrificed_with(picked: Array[int]) -> Array[int]:
	var sacrificed: Array[int] = []
	if purpose == Purpose.SACRIFICE:
		sacrificed = picked.duplicate()
	elif purpose == Purpose.KEEP:
		for id: int in candidate_ids:
			if not picked.has(id):
				sacrificed.append(id)
	sacrificed.sort()
	return sacrificed


func validate(answer: Variant) -> String:
	if least == count:
		return _check_distinct_ids(answer, count, candidate_ids)
	var error: String = _check_distinct_ids(answer, ANY_COUNT, candidate_ids)
	if error == "" and ((answer as Array).size() < least or (answer as Array).size() > count):
		return "Choose from %d to %d, not %d." % [least, count, (answer as Array).size()]
	return error


func describe() -> String:
	return "player %d: choose %d of %d permanents for object %d" % [player_id, count, candidate_ids.size(), stack_object_id]
