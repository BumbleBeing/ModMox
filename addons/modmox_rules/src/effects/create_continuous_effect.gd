class_name CreateContinuousEffect
extends MmEffect
## "[continuous] until end of turn": creates a continuous effect that lasts for
## [member duration] (CR 611.2). What it affects, and its numbers, are fixed now
## (CR 611.2c, 608.2h), so a creature arriving later is not affected. With INDEFINITELY it
## has no duration, as Bring to Life's "becomes a 0/0 artifact creature", and lasts for the
## rest of the encounter (CR 611.2a, engine ADR 0091), applying only to the objects it
## found, so an object that leaves and comes back is a new one it does not reach (ADR 0008).
## With FOR_AS_LONG_AS_YOU_CONTROL_SOURCE it lasts while its controller controls its source,
## as Mind Flayer's "for as long as you control this creature" (CR 611.2b, ADR 0109), and
## does nothing if that is already over as it would begin.

## How long it lasts. Saved card files store these as numbers: never change or reuse a
## value, only add new ones. INDEFINITELY is no duration at all (CR 611.2a), and
## FOR_AS_LONG_AS_YOU_CONTROL_SOURCE ends once its controller no longer controls its source
## (ControlRules). Later: other durations, such as "until your next turn".
enum Duration { UNTIL_END_OF_TURN = 0, INDEFINITELY = 1, FOR_AS_LONG_AS_YOU_CONTROL_SOURCE = 2 }

@export var continuous: MmContinuousEffect
@export var duration: Duration = Duration.UNTIL_END_OF_TURN


func next_batch(state: MmGameState, context: MmEffectContext, step: int, _numbers: Array[int]) -> Array[MmEvent]:
	if step > 0:
		return []
	if duration == Duration.FOR_AS_LONG_AS_YOU_CONTROL_SOURCE \
			and not ControlRules.controls_source(state, context.controller_id, context.source_object_id):
		return []  # CR 611.2b: already over as it would begin, it does nothing.
	var ids: Array[int] = []
	for found: MmReference in continuous.affected.select(state, context):
		var game_object: MmGameObject = state.object(found.id) if found.is_object() else null
		if game_object != null and game_object.zone() == state.battlefield:
			ids.append(found.id)
	if ids.is_empty():
		return []
	var source: MmGameObject = state.object_or_last_known(context.source_object_id)
	var source_card: int = MmGameObject.NO_CARD if source == null else source.card_id
	var created: ContinuousEffectCreatedEvent = ContinuousEffectCreatedEvent.new(continuous, context.controller_id,
		context.source_object_id, source_card, ids, continuous.numbers(state, context), duration)
	var copy: BecomeCopyContinuousEffect = continuous as BecomeCopyContinuousEffect
	if copy != null:
		# CR 707.2: the copiable values are fixed as it begins; with nothing to copy it does nothing.
		var values: Array[MmCardDefinition] = copy.values_of(state, context)
		if values.is_empty():
			return []
		created.copied_values = values[0]
		created.copied_from = values[1]
	return [created]


func selections() -> Array[MmSelection]:
	return continuous.selections()
