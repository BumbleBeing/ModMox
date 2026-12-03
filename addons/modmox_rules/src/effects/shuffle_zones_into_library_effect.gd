class_name ShuffleZonesIntoLibraryEffect
extends MmEffect
## "[players] shuffle(s) their [zones] into their library", as Timetwister's "Each player
## shuffles their hand and graveyard into their library": every card in those zones of each
## selected player is put into its owner's library, all at once, then each of those players'
## libraries is shuffled with the Game RNG (CR 701.24, ADR 0006), even one that took no
## cards. Each card becomes a new object there (ADR 0008).

@export var players: MmSelection
## The zones each player shuffles in, in the order said: zones a player owns, such as the
## hand and the graveyard. Saved as MmZone.Kind's values.
@export var zones: Array[MmZone.Kind] = []


## How many cards go in, then the IDs of the players who shuffle, in turn order (CR 101.4),
## found as it begins (ADR 0019).
func numbers(state: MmGameState, context: MmEffectContext) -> Array[int]:
	var selected: Array[int] = []
	for player: MmReference in players.select(state, context):
		if player.is_player():
			selected.append(player.id)
	var shufflers: Array[int] = []
	var moving: int = 0
	for player: MmPlayer in state.turn_order():
		if selected.has(player.id):
			shufflers.append(player.id)
			for kind: MmZone.Kind in zones:
				moving += state.zone(kind, player.id).size()
	var worked_out: Array[int] = [moving]
	worked_out.append_array(shufflers)
	return worked_out


## The cards into their libraries, then each library shuffled; with no cards to move, the
## shuffles at once.
func next_batch(state: MmGameState, _context: MmEffectContext, step: int, worked_out: Array[int]) -> Array[MmEvent]:
	var events: Array[MmEvent] = []
	var moving: int = worked_out[0]
	var shufflers: Array[int] = worked_out.slice(1)
	if step == 0 and moving > 0:
		for player_id: int in shufflers:
			for kind: MmZone.Kind in zones:
				for card: MmGameObject in state.zone(kind, player_id).objects():
					events.append(ZoneChangeEvent.new(card, state.player(card.owner_id).library, MmZone.BOTTOM,
						ZoneChangeEvent.Reason.SHUFFLE_INTO_LIBRARY))
	elif step == (1 if moving > 0 else 0):
		for player_id: int in shufflers:
			events.append(ShuffleEvent.new(state.player(player_id).library))
	return events


func selections() -> Array[MmSelection]:
	return [players]
