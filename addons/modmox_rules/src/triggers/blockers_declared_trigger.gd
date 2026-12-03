class_name BlockersDeclaredTrigger
extends MmTrigger
## "Whenever [filter] blocks a creature" (CR 509.3b): triggers as blockers are declared, once
## for each attacking creature a creature that matches is declared blocking, so one that
## blocks two attackers triggers it twice (ADR 0017's addendum). "That creature" is the
## attacker it blocks, and "that player" the attacking player. A creature put onto the
## battlefield blocking was never declared as a blocker, so it never triggers it.
## With [member is_becomes_blocked] it is "Whenever [filter] becomes blocked" (CR 509.3c), as
## Tormentor's Helm says: [member filter] matches attackers, and it triggers once for each
## attacker that matches and is blocked, however many creatures block it, with that attacker
## as "that creature" (engine ADR 0017's third addendum).
## With [member is_or_becomes_blocked_by] it is "Whenever [filter] blocks or becomes blocked
## by a creature" (CR 509.3b, 509.3d), as the Sluggish Hex says: it triggers once for each
## block a creature that matches is in, as the blocker or as the attacker, with the other
## creature of that block as "that creature" (engine ADR 0017's fourth addendum).
# Later: "Whenever [filter] blocks" (CR 509.3a), once however many it blocks and with no
# "that creature", as a field here; and "becomes blocked by a creature" (CR 509.3d) alone.
# Once a card has one.

## Which blockers count, or with [member is_becomes_blocked] which attackers, or with
## [member is_or_becomes_blocked_by] either. Null matches any creature.
@export var filter: MmFilter = null
## "Becomes blocked": the attackers blocked trigger it, not the blockers.
@export var is_becomes_blocked: bool = false
## "Blocks or becomes blocked by a creature": a block triggers it when either of its two
## creatures matches. Never set with [member is_becomes_blocked].
@export var is_or_becomes_blocked_by: bool = false


func matches(state: MmGameState, event: MmEvent, context: MmEffectContext) -> bool:
	return not triggering_object_ids(state, event, context).is_empty()


## The attacker of each block declared by a creature that matches, by blocker ID and then
## attacker ID, whatever order the blocks were declared in.
func triggering_object_ids(state: MmGameState, event: MmEvent, context: MmEffectContext) -> Array[int]:
	var found: Array[int] = []
	var declared: BlockersDeclaredEvent = event as BlockersDeclaredEvent
	if declared == null:
		return found
	if is_becomes_blocked:
		return _blocked_attackers(state, declared, context)
	if is_or_becomes_blocked_by:
		return _others_in_blocks(state, declared, context)
	# Each block as (blocker ID, attacker ID), which sorts by blocker and then attacker.
	var blocks: Array[Vector2i] = []
	for index: int in declared.blocker_ids.size():
		var blocker_id: int = declared.blocker_ids[index]
		if filter == null or filter.matches(state, MmReference.to_object(blocker_id), context):
			blocks.append(Vector2i(blocker_id, declared.attacker_ids[index]))
	blocks.sort()
	for block: Vector2i in blocks:
		found.append(block.y)
	return found


## The other creature of each block a creature that matches is in, by blocker ID and then
## attacker ID: the attacker a matching creature blocks (CR 509.3b), and each blocker of a
## matching attacker (CR 509.3d). A block of two matching creatures triggers it twice, once
## for each.
func _others_in_blocks(state: MmGameState, declared: BlockersDeclaredEvent, context: MmEffectContext) -> Array[int]:
	var found: Array[int] = []
	var blocks: Array[Vector2i] = []
	for index: int in declared.blocker_ids.size():
		blocks.append(Vector2i(declared.blocker_ids[index], declared.attacker_ids[index]))
	blocks.sort()
	for block: Vector2i in blocks:
		if _matches(state, block.x, context):
			found.append(block.y)
		if _matches(state, block.y, context):
			found.append(block.x)
	return found


func _matches(state: MmGameState, object_id: int, context: MmEffectContext) -> bool:
	return filter == null or filter.matches(state, MmReference.to_object(object_id), context)


## Each attacker blocked that matches, once however many block it, by ID.
func _blocked_attackers(state: MmGameState, declared: BlockersDeclaredEvent, context: MmEffectContext) -> Array[int]:
	var found: Array[int] = []
	for attacker_id: int in declared.attacker_ids:
		if found.has(attacker_id):
			continue
		if filter == null or filter.matches(state, MmReference.to_object(attacker_id), context):
			found.append(attacker_id)
	found.sort()
	return found


func triggering_player_id(state: MmGameState, event: MmEvent) -> int:
	return state.opponent_of((event as BlockersDeclaredEvent).defending_player_id).id
