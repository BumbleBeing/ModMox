class_name ZoneChangeTrigger
extends MmTrigger
## "Whenever a [filter] [whose] is put into [destination] from [origin]", which covers
## "enters the battlefield" (from any zone, as it is left when made), "dies" (battlefield to
## graveyard, CR 700.4) and, from the battlefield to any zone, "leaves the battlefield"
## (CR 603.6c). The Filter and whose see the object as it was before it moved when it left
## the battlefield, and as it is now otherwise. "That creature" is the moving object, as it
## was before it moved. A token created on the battlefield enters it from no zone (CR 111.2,
## 603.6a), so it is seen only by a trigger whose origin is any zone.
## With [member is_except_to_zone] it is a move to any zone but [member destination]: from
## the battlefield, all but the graveyard is "leaves the battlefield without dying"
## (CR 700.4), as Dour Port-Mage says. With [member is_one_or_more] it is "Whenever one or
## more [filter] ...": every matching move of one batch is one occasion, so it triggers once
## for all of them (occasion_of(), engine ADR 0082's addendum), and "that creature" is the
## first. With [member is_sacrifice_only] it is "Whenever you sacrifice [filter]", as
## Ulvenwald Mysteries says (CR 701.21a, engine ADR 0098's addendum): only a move from the
## battlefield by sacrifice, wherever a replacement sends it; [member whose] is the player who
## sacrificed it, its controller.

## A zone a move is waited for from or to: each of MmZone.Kind's zones by the same number, or
## any zone. Saved card files store these as numbers: never change or reuse a value, only add
## new ones.
enum Zone { LIBRARY = 0, HAND = 1, GRAVEYARD = 2, BATTLEFIELD = 3, STACK = 4, EXILE = 5, COMMAND = 6, ANY = 7 }

## The zone the object comes from. Any zone takes in a token created on the battlefield,
## which comes from none (CR 111.2).
@export var origin: Zone = Zone.ANY
## The zone the object is put into. Any zone is "leaves [origin]", from the battlefield
## "leaves the battlefield" (CR 603.6c), and with any origin "changes zones".
@export var destination: Zone = Zone.BATTLEFIELD
## True for a move to any zone but [member destination].
@export var is_except_to_zone: bool = false
## True for "one or more": once for each batch, however many moves of it match.
@export var is_one_or_more: bool = false
## Null matches any object.
@export var filter: MmFilter = null
## Compared with the object's controller (its owner outside the battlefield and stack).
@export var whose: MmTrigger.Whose = MmTrigger.Whose.ANY
## True for "Whenever you sacrifice": only a move by sacrifice.
@export var is_sacrifice_only: bool = false


func matches(state: MmGameState, event: MmEvent, context: MmEffectContext) -> bool:
	var created: TokenCreatedEvent = event as TokenCreatedEvent
	if created != null:
		if created.new_object_id == 0:
			return false  # CR 303.4g: no token was created.
		return origin == Zone.ANY and not is_sacrifice_only and _goes_to(MmZone.Kind.BATTLEFIELD) \
			and _matches_object(state, created.new_object_id, context)
	var moved: ZoneChangeEvent = event as ZoneChangeEvent
	if moved == null or not _goes_to(moved.to_zone_kind):
		return false
	if is_sacrifice_only and moved.reason != ZoneChangeEvent.Reason.SACRIFICE:
		return false
	if origin != Zone.ANY and (moved.from_zone_kind as int) != (origin as int):
		return false
	return _matches_object(state, _seen_object_id(moved), context)


func looks_back() -> bool:
	return origin == Zone.BATTLEFIELD


func occasion_of(_state: MmGameState, _event: MmEvent) -> String:
	return "one or more" if is_one_or_more else ""


func triggering_object_id(event: MmEvent) -> int:
	if event is TokenCreatedEvent:
		return (event as TokenCreatedEvent).new_object_id
	var moved: ZoneChangeEvent = event as ZoneChangeEvent
	return 0 if moved == null else _seen_object_id(moved)


func triggering_player_id(state: MmGameState, event: MmEvent) -> int:
	var seen: MmGameObject = state.object_or_last_known(triggering_object_id(event))
	return MmGameState.NO_PLAYER if seen == null else seen.controller_id


## Whether a move to [param zone_kind] is one this trigger waits for.
func _goes_to(zone_kind: MmZone.Kind) -> bool:
	return destination == Zone.ANY or ((zone_kind as int) == (destination as int)) != is_except_to_zone


## CR 603.10a and 603.6a: the object as it was on the battlefield when it left it, and the
## new object otherwise.
func _seen_object_id(moved: ZoneChangeEvent) -> int:
	return moved.object_id if moved.from_zone_kind == MmZone.Kind.BATTLEFIELD else moved.new_object_id


func _matches_object(state: MmGameState, seen_id: int, context: MmEffectContext) -> bool:
	var seen: MmGameObject = state.object_or_last_known(seen_id)
	if seen == null or not is_whose(whose, seen.controller_id, context):
		return false
	return filter == null or filter.matches(state, MmReference.to_object(seen_id), context)
