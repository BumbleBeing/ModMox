class_name PutOnTopOfLibraryEffect
extends MmEffect
## Stub, for the red run.

@export var selection: MmSelection


func next_batch(_state: MmGameState, _context: MmEffectContext, _step: int, _numbers: Array[int]) -> Array[MmEvent]:
	return []


func selections() -> Array[MmSelection]:
	return [selection]
