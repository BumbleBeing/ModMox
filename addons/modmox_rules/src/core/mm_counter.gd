class_name MmCounter
extends RefCounted
## The kinds of counter a permanent can have (CR 122), and what each does. A counter is a
## marker on a Game Object, not a characteristic: a permanent keeps how many of each kind
## it has, and loses them all when it changes zones (CR 122.2, ADR 0008).
##
## +1/+1 and -1/-1 counters change power and toughness (CR 122.1a). A stun counter changes
## nothing about the permanent: the rules replace its untapping with the counter's removal
## (CR 122.1d, ADR 0107).
##
## Later: other kinds, and counters on players.

## Saved in card files, so append-only.
enum Kind {
	PLUS_ONE_PLUS_ONE = 0,
	MINUS_ONE_MINUS_ONE = 1,
	STUN = 2,
}

## Every kind, in the order anything that lists counters goes through them.
const KINDS: Array[Kind] = [Kind.PLUS_ONE_PLUS_ONE, Kind.MINUS_ONE_MINUS_ONE, Kind.STUN]


## What one counter of [param kind] adds to power and to toughness (CR 122.1a): none for a
## stun counter.
static func power_toughness_change(kind: Kind) -> int:
	match kind:
		Kind.PLUS_ONE_PLUS_ONE:
			return 1
		Kind.MINUS_ONE_MINUS_ONE:
			return -1
	return 0


## The kind as it is written on a card: "+1/+1", "-1/-1" or "stun".
static func label(kind: Kind) -> String:
	match kind:
		Kind.PLUS_ONE_PLUS_ONE:
			return "+1/+1"
		Kind.MINUS_ONE_MINUS_ONE:
			return "-1/-1"
	return "stun"
