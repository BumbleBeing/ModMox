class_name Pacing
extends RefCounted
## Pacing (game glossary): how long the Villain's next answer is held back so the Hero can
## read what the Villain just did (A238, A358). The wait comes from what the last snapshot
## showed, never from what kind of answer made it: a pass that makes a spell resolve shows
## as much as casting one. It is also how long a step of the turn is shown, at the least,
## so that the steps a turn is passed through can be followed.
##
## These are the game's numbers at the Blazing Game Speed; Normal takes twice
## as long. The Encounter Presenter and Face Motion take theirs as
## plain values that default to zero, which the Encounter Screen sets when it starts a real
## encounter, so tests and screenshots never wait.

## Between two Villain actions.
const ACTION_MSEC: int = 500
## Between two taps for mana, the Villain's or Auto-tap's for the Hero: a little shorter
## than a move, so the next land starts turning as the last one finishes. It was 270, longer
## than a move, and the user cut it to 200.
const MANA_MSEC: int = 200
## The least time a step of the turn is shown before the game leaves it.
const STEP_MSEC: int = 100
## The hangtime (A600): the least time a spell or ability is shown on the stack before it
## leaves, so it is seen there. Twice a move, the time a land takes to tap start to finish.
const HANG_MSEC: int = 500
## How long a face takes to move, turn or fade (Face Motion).
const MOVE_SECONDS: float = 0.25
## How long a card takes to fly from one zone to another (Card Flights): longer than a
## move, since it goes further, and over before the Villain's next action.
const FLIGHT_SECONDS: float = 0.35
## How long after one card of several a player draws together leaves the library the next
## one does.
const DRAW_GAP_SECONDS: float = 0.15
## How long a card of the opening-hand overlay takes to fly the full distance, such as from
## the library to the far end of the row (a shorter trip is quicker), and how long after
## one card of a new hand leaves the library the next one does.
const DEAL_SECONDS: float = 0.3
const DEAL_GAP_SECONDS: float = 0.06
## How long a Glow, Stack Mark or window takes to ease in or out.
const EASE_SECONDS: float = 0.15
## How long a letter of the ending banner's Victory or Defeat (EndWord) takes to ease into its
## place, and how long after one starts the next one does.
const END_LETTER_SECONDS: float = 0.18
const END_LETTER_GAP_SECONDS: float = 0.05


## How many milliseconds a snapshot that showed [param events] is left on screen before the
## Villain's next answer: nothing for none or only quiet ones, [param mana_msec] when the
## rest are only tapping and mana, and [param action_msec] for anything else.
static func wait_for(events: Array[MmEvent], action_msec: int, mana_msec: int) -> int:
	var wait: int = 0
	for event: MmEvent in events:
		if _is_quiet(event):
			continue
		if not _is_mana(event):
			return action_msec
		wait = mana_msec
	return wait


## Whether [param events] show a step of the turn starting. A snapshot that does is left up
## for the step wait before the game moves on, whoever moves it.
static func starts_step(events: Array[MmEvent]) -> bool:
	for event: MmEvent in events:
		if event is StepStartedEvent:
			return true
	return false


## Bookkeeping that shows the Hero nothing they need time to read (A363). Every untap
## counts: nothing but the untap step untaps yet.
static func _is_quiet(event: MmEvent) -> bool:
	return (event is StepStartedEvent or event is TurnStartedEvent or event is ManaEmptiedEvent
			or event is UntapEvent or event is CombatEndedEvent or event is ContinuousEffectsEndedEvent
			or event is DamageRemovedEvent or event is DeathtouchDamageClearedEvent
			or event is RemovedFromCombatEvent)


static func _is_mana(event: MmEvent) -> bool:
	return event is TapEvent or event is ManaAddedEvent or event is ManaSpentEvent
