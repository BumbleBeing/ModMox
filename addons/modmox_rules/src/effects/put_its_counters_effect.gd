class_name PutItsCountersEffect
extends MmEffect
## "Put its counters on [recipients]", as Dockworker Drone's "When this creature dies, put its
## counters on target creature you control." (CR 122.8): as many counters of each kind as
## [member selection] has are put on each permanent [member recipients] finds, all at once
## (CR 122.6). A permanent that has left the battlefield is read as it last existed there
## (CR 608.2h), so a "dies" ability puts the counters the creature died with, though its card
## has none (CR 122.2). They are put, not moved: nothing is removed from anything (CR 122.8,
## engine ADR 0096's second addendum). Every kind in MmCounter.KINDS is read, so a kind added
## later is put too. The counters on everything [member selection] finds are added up kind by
## kind, as CounterCountValue adds them. With none, nothing is put.
# Later: "put its +1/+1 counters on", only the kinds named (CR 122.8), once a card says it.

## Whose counters: "its", the permanent a "dies" ability was about, as it last existed.
@export var selection: MmSelection
## Where they go, such as "target creature you control".
@export var recipients: MmSelection


## Each kind [member selection] has counters of, followed by how many, in the order of
## MmCounter.KINDS, as the effect begins (CR 608.2h).
func numbers(state: MmGameState, context: MmEffectContext) -> Array[int]:
	var holders: Array[MmGameObject] = []
	for found: MmReference in selection.select(state, context):
		var game_object: MmGameObject = state.object_or_last_known(found.id) if found.is_object() else null
		if game_object != null:
			holders.append(game_object)
	var worked_out: Array[int] = []
	for kind: MmCounter.Kind in MmCounter.KINDS:
		var total: int = 0
		for holder: MmGameObject in holders:
			total += holder.counters_of(kind)
		if total > 0:
			worked_out.append(int(kind))
			worked_out.append(total)
	return worked_out


func next_batch(state: MmGameState, context: MmEffectContext, step: int, worked_out: Array[int]) -> Array[MmEvent]:
	var events: Array[MmEvent] = []
	if step > 0:
		return events
	for permanent: MmGameObject in recipients.select_permanents(state, context):
		for index: int in range(0, worked_out.size(), 2):
			events.append(CountersPutEvent.new(permanent.id, worked_out[index] as MmCounter.Kind, worked_out[index + 1],
				context.controller_id))
	return events


func selections() -> Array[MmSelection]:
	return [selection, recipients]
