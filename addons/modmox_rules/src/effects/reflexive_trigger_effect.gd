class_name ReflexiveTriggerEffect
extends MmEffect
## "When you do, [ability]" (CR 603.12): a reflexive triggered ability, as Kishla Trawlers's
## "you may exile a creature card from your graveyard. When you do, return target instant or
## sorcery card from your graveyard to your hand." It follows a "you may" whose yes it
## needs, held as a MayPayEffect's effect, or an action that always happens, as Dream
## Eater's "surveil 4. When you do, ...", and triggers as it happens: [member ability]
## waits with any other pending trigger and is put on the stack the next time a player
## would receive priority (CR 603.3), its mode and targets chosen then, so it is removed if
## none can be (CR 603.3c-d). Its source and controller are those of the ability it is part
## of, the source as it last existed if it has gone (CR 608.2h), and it is that ability's,
## at that ability's place among its source's abilities. Its targets are its own, so the
## ability holding it targets nothing for them. Held by a MayPayXEffect, as Wildborn
## Preserver's "you may pay {X}. When you do, put X +1/+1 counters on this creature." is, it
## carries the X paid, which its own "X" reads (PaidXValue, engine ADR 0088's fifth addendum).
## With a [member condition] it is "When [something happens] this way, [ability]", as Thorin,
## Mountain-king's "When one or more Equipment become attached to that creature this way,
## that creature deals damage equal to its power to up to one target creature." (engine ADR
## 0088's eighth addendum): it triggers only if an earlier effect of its ability did that,
## and is about the object [member triggering_object] finds, which its own "that creature"
## (TriggeringObjectSelection) names, as it last existed once it has gone (CR 603.7c,
## 608.2h).

## What triggers: a triggered ability with no trigger of its own.
@export var ability: TriggeredAbility
## "When [condition]": [member ability] triggers only if this holds as this effect happens,
## whether what it names happened earlier in the resolution (CR 603.12), as an
## AttachedThisWayCondition asks. Null for "When you do": it triggers whenever this effect
## happens.
@export var condition: MmCondition = null
## What [member ability] is about, its "that creature": the first object this finds as it
## triggers, in the context of the ability holding it, becomes its triggering object. Null
## for nothing.
@export var triggering_object: MmSelection = null


func next_batch(state: MmGameState, context: MmEffectContext, step: int, _numbers: Array[int]) -> Array[MmEvent]:
	var events: Array[MmEvent] = []
	if step > 0:
		return events
	if condition != null and not condition.is_true(state, context):
		return events  # CR 603.12: what it waits for did not happen this way.
	var source: MmGameObject = state.object_or_last_known(context.source_object_id)
	if source == null:
		return events
	var holding: MmGameObject = state.object_or_last_known(context.own_object_id)
	var index: int = holding.source_ability_index if holding != null and not holding.is_card_or_copy() else -1
	var pending: PendingTrigger = PendingTrigger.new(ability, index, source, state.characteristics_of(source),
		context.controller_id, _triggering_object_id(state, context))
	pending.controller_id = context.controller_id
	# Engine ADR 0088's fifth addendum: after "you may pay {X}", its X is the X paid.
	pending.paid_x = context.paid_x
	events.append(AbilityTriggeredEvent.new(pending))
	return events


## The Selections it uses: what it is about, never its own ability's targets, which are
## chosen apart as it goes on the stack.
func selections() -> Array[MmSelection]:
	var used: Array[MmSelection] = []
	if triggering_object != null:
		used.append(triggering_object)
	return used


## The ID of the first object [member triggering_object] finds, or 0.
func _triggering_object_id(state: MmGameState, context: MmEffectContext) -> int:
	if triggering_object == null:
		return 0
	for found: MmReference in triggering_object.select(state, context):
		if found.is_object():
			return found.id
	return 0
