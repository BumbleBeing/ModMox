class_name UntapEffect
extends MmEffect
## "Untap [selection]" (CR 701.26b): each selected permanent becomes untapped, all at once.
## Only a tapped permanent can be untapped, so one already untapped is left as it is. The
## counterpart of TapEffect.

@export var selection: MmSelection


func next_batch(state: MmGameState, context: MmEffectContext, step: int, _numbers: Array[int]) -> Array[MmEvent]:
	var events: Array[MmEvent] = []
	if step > 0:
		return events
	for permanent: MmGameObject in selection.select_permanents(state, context):
		if permanent.is_tapped:
			events.append(UntapEvent.new(permanent.id))
	return events


func selections() -> Array[MmSelection]:
	return [selection]
