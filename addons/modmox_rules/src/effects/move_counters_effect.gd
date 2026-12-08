class_name MoveCountersEffect
extends MmEffect
## "Move [amount] [kind] counters from [selection] onto [recipients]" (CR 122.5), as Explorer's
## Cache's "{T}: Move a +1/+1 counter from this artifact onto target creature.": the counters
## are removed from the first permanent and put on the second, both at once, the put by the
## ability's controller (CR 122.6), so "whenever one or more counters are put" triggers. If
## either is no longer on the battlefield, none move; and no more move than the first has, so
## with none it does nothing (engine ADR 0096's third addendum). Unlike PutItsCountersEffect,
## something is removed; unlike RemoveCountersCost, nothing stops it being activated.
# Later: moving onto more than one permanent, or from several, once a card says it.

@export var kind: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
@export var amount: MmValue
## Where they come from, such as "this artifact".
@export var selection: MmSelection
## Where they go, such as "target creature".
@export var recipients: MmSelection


## How many move: [member amount], but no more than the permanent [member selection] finds
## has as the effect begins, and none when it finds nothing on the battlefield.
func numbers(state: MmGameState, context: MmEffectContext) -> Array[int]:
	var holder: MmGameObject = _one_of(selection.select_permanents(state, context), "from")
	var has: int = 0 if holder == null else holder.counters_of(kind)
	var worked_out: Array[int] = [clampi(amount.evaluate(state, context), 0, has)]  # CR 107.1b: never negative.
	return worked_out


func next_batch(state: MmGameState, context: MmEffectContext, step: int, worked_out: Array[int]) -> Array[MmEvent]:
	var events: Array[MmEvent] = []
	if step > 0 or worked_out[0] <= 0:
		return events
	var holder: MmGameObject = _one_of(selection.select_permanents(state, context), "from")
	var recipient: MmGameObject = _one_of(recipients.select_permanents(state, context), "onto")
	if holder == null or recipient == null:  # CR 122.5: neither removed nor put.
		return events
	events.append(CountersRemovedEvent.new(holder.id, kind, worked_out[0]))
	events.append(CountersPutEvent.new(recipient.id, kind, worked_out[0], context.controller_id))
	return events


func selections() -> Array[MmSelection]:
	return [selection, recipients]


## The one permanent in [param found], or null for none.
func _one_of(found: Array[MmGameObject], end: String) -> MmGameObject:
	assert(found.size() <= 1, "Move counters %s one permanent, not %d." % [end, found.size()])
	return null if found.is_empty() else found[0]
