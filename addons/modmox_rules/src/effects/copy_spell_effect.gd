class_name CopySpellEffect
extends MmEffect
## "Copy [selection]" (CR 707.10), as Sage of the Skies's "copy this spell": puts a copy of
## each spell [member selection] finds onto the stack, all at once, owned and controlled by
## the player whose spell or ability copies it (SpellCopiedEvent). The copy has the spell's
## copiable values and the choices it was cast with: its mode, its X and its targets. It
## isn't cast. A copy of a permanent spell becomes a token as it resolves (CR 608.3f), which is
## not "created" (CR 111.13); one anywhere but the stack ceases to exist (CR 704.5e). A spell
## that has left the stack is copied no more, unless the Selection finds it as it last
## existed, as a spell's own cast trigger does, Sage of the Skies's "this spell" and storm's
## "it" (SourceSelection.is_as_it_last_existed): its copies are made even if it has been
## countered (CR 113.7a, 608.2h). An ability on the stack is not a spell.
## Storm's "copy it for each other spell that was cast before it this turn. You may choose new
## targets for the copies" (CR 702.40a) is [member amount] and [member may_choose_new_targets]
## (engine ADR 0083's addendum).

## What is copied: "this spell" (SourceSelection), or "target spell".
@export var selection: MmSelection
## "Copy it for each [amount]": how many copies of each spell are made, worked out once as the
## effect begins (CR 608.2h). Null for one.
@export var amount: MmValue = null
## "You may choose new targets for the copies" (CR 707.10c): the copies are put on the stack
## one at a time, and as each is, its controller may keep each of its targets, even one no
## longer legal, or choose a new legal one (ChooseNewTargetDecision).
@export var may_choose_new_targets: bool = false


func numbers(state: MmGameState, context: MmEffectContext) -> Array[int]:
	var worked_out: Array[int] = [1 if amount == null else maxi(amount.evaluate(state, context), 0)]
	return worked_out


func next_batch(state: MmGameState, context: MmEffectContext, step: int, worked_out: Array[int]) -> Array[MmEvent]:
	var events: Array[MmEvent] = []
	var copies: int = worked_out[0] if not worked_out.is_empty() else 1
	# One copy at a time when its targets may change, so each is asked before the next is made.
	var one_at_a_time: bool = may_choose_new_targets
	if (not one_at_a_time and step > 0) or (one_at_a_time and step >= copies):
		return events
	for found: MmReference in selection.select(state, context):
		if not found.is_object():
			continue
		var spell: MmGameObject = _spell_to_copy(state, found.id)
		if spell == null:
			continue
		var made: int = 1 if one_at_a_time else copies
		for _index: int in made:
			events.append(SpellCopiedEvent.new(found.id, context.controller_id))
	return events


func selections() -> Array[MmSelection]:
	var used: Array[MmSelection] = [selection]
	return used


## The spell [param object_id] is, to be copied: on the stack, or once it has left, as it
## last existed there, found only by a Selection that looks for it so. Null for anything else.
func _spell_to_copy(state: MmGameState, object_id: int) -> MmGameObject:
	var spell: MmGameObject = state.object(object_id)
	if spell != null:
		return spell if spell.zone() == state.stack and spell.is_card_or_copy() else null
	var last: MmGameObject = state.object_or_last_known(object_id)
	return last if last != null and last.is_card_or_copy() else null
