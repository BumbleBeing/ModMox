class_name ShuffleIntoLibraryEffect
extends MmEffect
## "Shuffle [selection] into its owner's library", as Dramatic Accusation's "{U}{U}: Shuffle
## enchanted creature into its owner's library.": each selected permanent is put into its
## owner's library, all at once, then each of those libraries is shuffled with the Game RNG
## (CR 701.24, ADR 0006). The card becomes a new object there (ADR 0008), and a token ceases
## to exist once state-based actions see it there (CR 111.7, 704.5d).
## Later: a card in a graveyard or in exile, once a card shuffles one into a library.

@export var selection: MmSelection


## The IDs of the players whose libraries are shuffled, in ascending order: the owners of
## the permanents found as it begins (ADR 0019).
func numbers(state: MmGameState, context: MmEffectContext) -> Array[int]:
	var owners: Array[int] = []
	for permanent: MmGameObject in selection.select_permanents(state, context):
		if not owners.has(permanent.owner_id):
			owners.append(permanent.owner_id)
	owners.sort()
	return owners


## The permanents into their owners' libraries, then each library shuffled.
func next_batch(state: MmGameState, context: MmEffectContext, step: int, worked_out: Array[int]) -> Array[MmEvent]:
	var events: Array[MmEvent] = []
	if step == 0:
		for permanent: MmGameObject in selection.select_permanents(state, context):
			events.append(ZoneChangeEvent.new(permanent, state.player(permanent.owner_id).library, MmZone.BOTTOM,
				ZoneChangeEvent.Reason.SHUFFLE_INTO_LIBRARY))
	elif step == 1:
		for owner_id: int in worked_out:
			events.append(ShuffleEvent.new(state.player(owner_id).library))
	return events


func selections() -> Array[MmSelection]:
	return [selection]
