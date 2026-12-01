class_name PutCountersEffect
extends MmEffect
## "Put [amount] [kind] counters on [recipients]" (CR 122.6): each selected permanent gets
## them, all at once. Something that is not on the battlefield gets none. With
## [member is_divided] it is "Distribute [the amount divided] [kind] counters among
## [recipients]" (CR 601.2d, engine ADR 0115): each target gets the share it was given as the
## spell was cast, and [member amount] is not read. Overloaded, each permanent found gets all
## of what was to be divided, read as it was cast (engine ADR 0115's addendum).

@export var kind: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
@export var amount: MmValue
@export var recipients: MmSelection
## Whether each recipient gets its share of what its target requirement divides.
@export var is_divided: bool = false


func numbers(state: MmGameState, context: MmEffectContext) -> Array[int]:
	var worked_out: Array[int] = [1 if is_divided else amount.evaluate(state, context)]
	return worked_out


func next_batch(state: MmGameState, context: MmEffectContext, step: int, worked_out: Array[int]) -> Array[MmEvent]:
	var events: Array[MmEvent] = []
	if step > 0 or worked_out[0] <= 0:  # CR 107.1b: a negative amount is treated as 0.
		return events
	for permanent: MmGameObject in recipients.select_permanents(state, context):
		var count: int = context.divided_share_of(recipients, MmReference.to_object(permanent.id)) if is_divided else worked_out[0]
		if count > 0:
			events.append(CountersPutEvent.new(permanent.id, kind, count, context.controller_id))
	return events


func selections() -> Array[MmSelection]:
	return [recipients]
