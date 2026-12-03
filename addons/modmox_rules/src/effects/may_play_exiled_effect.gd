class_name MayPlayExiledEffect
extends MmEffect
## "You may play [selection] until the end of your next turn" (CR 601.2a, 305.1), as Clockwork
## Percussionist's "exile the top card of your library. You may play it until the end of your
## next turn.", or with [member duration] "... this turn": each selected card in exile is
## marked with the player who may play it, the ability's controller, and the last Game Turn
## they may (engine ADR 0100). Their next turn is whichever turn of theirs begins next, an
## extra turn too, so its Game Turn is fixed only as it begins (engine ADR 0100's addendum).
## A marked card is played as from the hand: a spell with its usual timing and mana cost, a
## land with one of their land plays (CR 305.2). A card that leaves exile is a new object
## without the mark (ADR 0008).

## How long the card may be played. Saved in Content: append only.
enum Duration { THIS_TURN = 0, YOUR_NEXT_TURN = 1 }

@export var selection: MmSelection
@export var duration: Duration = Duration.YOUR_NEXT_TURN


func next_batch(state: MmGameState, context: MmEffectContext, step: int, _numbers: Array[int]) -> Array[MmEvent]:
	var events: Array[MmEvent] = []
	if step > 0:
		return events
	var through: int = last_game_turn(state, duration)
	for card: MmGameObject in selection.select_objects(state, context):
		if card.zone() == state.exile:
			events.append(PlayPermittedEvent.new(card.id, context.controller_id, through))
	return events


## The last Game Turn the card may be played for [param how_long], counted from now: this
## one, or MmGameObject.THROUGH_NEXT_TURN until the player's next turn begins (CR 500.7: an
## extra turn may come before the other player's).
static func last_game_turn(state: MmGameState, how_long: Duration) -> int:
	if how_long == Duration.THIS_TURN:
		return state.game_turn
	return MmGameObject.THROUGH_NEXT_TURN


func selections() -> Array[MmSelection]:
	return [selection]
