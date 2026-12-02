extends GutTest
## The Flight Layer (game glossary, 13k): where Card Flights are worked out and drawn,
## driven here from made-up zone changes, hand-built snapshots and fixed places, with no
## engine. It asks where a zone is drawn and touches nothing else.

const ALPHA: String = "res://content/cards/alpha/%s.tres"
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const VILLAIN: int = MmEncounterSetup.VILLAIN_PLAYER_ID
const SECONDS: float = 0.4
const GAP: float = 0.1
const HAND_PLACE: Vector2 = Vector2(900, 950)
const FIELD_PLACE: Vector2 = Vector2(800, 600)
const STACK_PLACE: Vector2 = Vector2(1500, 300)
const LIBRARY_PLACE: Vector2 = Vector2(1800, 900)
const GRAVEYARD_PLACE: Vector2 = Vector2(1800, 1000)

var _layer: FlightLayer
## Where each zone is drawn, by _key(); what the fake place_of() answers.
var _places: Dictionary[String, FacePose] = {}
var _redraws: int = 0


func before_each() -> void:
	_layer = FlightLayer.new()
	_layer.size = Vector2(1920, 1080)
	add_child_autofree(_layer)
	_layer.seconds = SECONDS
	_layer.gap_seconds = GAP
	_layer.setup(_place_of)
	_redraws = 0
	_places.clear()
	_put(MmZone.Kind.HAND, HERO, HAND_PLACE, 250.0)
	_put(MmZone.Kind.BATTLEFIELD, HERO, FIELD_PLACE, 140.0)
	_put(MmZone.Kind.STACK, MmZone.NO_OWNER, STACK_PLACE, StackEntry.ART_SIZE)
	_put(MmZone.Kind.LIBRARY, HERO, LIBRARY_PLACE, 96.0)
	_put(MmZone.Kind.GRAVEYARD, HERO, GRAVEYARD_PLACE, 96.0)


func after_each() -> void:
	# What a redraw replaced is freed at the end of the frame.
	await wait_process_frames(2)


# --- Flying ---


func test_landing_everything_at_once_takes_every_card_down_and_says_so() -> void:
	_fly([
		_moved(1, 60, MmZone.Kind.LIBRARY, HERO, MmZone.Kind.HAND, HERO, 11),
		_moved(3, 50, MmZone.Kind.HAND, HERO, MmZone.Kind.BATTLEFIELD, HERO, 4),
	])
	watch_signals(_layer)

	_layer.land_all()

	assert_false(_layer.is_flying(11))
	assert_false(_layer.is_flying(4))
	assert_eq(_layer.drawn_in_air(HERO), [] as Array[int])
	assert_signal_emit_count(_layer, "landed", 2)
	assert_eq(_layer.get_child_count(), 0)


# --- What does not fly ---


func test_a_card_with_nowhere_to_start_from_does_not_fly_and_one_with_nowhere_to_land_comes_down() -> void:
	_places.erase(_key(MmZone.Kind.LIBRARY, HERO))
	watch_signals(_layer)

	_fly([_moved(1, 60, MmZone.Kind.LIBRARY, HERO, MmZone.Kind.HAND, HERO, 11)])

	assert_false(_layer.is_flying(11), "Nothing showed where it was.")
	assert_signal_not_emitted(_layer, "took_off")

	_places.erase(_key(MmZone.Kind.BATTLEFIELD, HERO))
	_fly([_moved(3, 50, MmZone.Kind.HAND, HERO, MmZone.Kind.BATTLEFIELD, HERO, 4)])

	assert_false(_layer.is_flying(4), "Nothing shows where it lands, so it is taken down at once")
	assert_signal_emitted(_layer, "landed", "and that is a landing.")


# --- Helpers ---


func _place_of(route: CardFlights.Route, is_landing: bool) -> FacePose:
	var zone_kind: MmZone.Kind = route.to_zone_kind if is_landing else route.from_zone_kind
	var owner_id: int = route.to_owner_id if is_landing else route.from_owner_id
	return _places.get(_key(zone_kind, owner_id), null)


func _put(zone_kind: MmZone.Kind, owner_id: int, center: Vector2, height: float) -> void:
	_places[_key(zone_kind, owner_id)] = FacePose.of(center, height, 0.0)


func _key(zone_kind: MmZone.Kind, owner_id: int) -> String:
	return "%d/%d" % [zone_kind, owner_id]


func _redraw() -> void:
	_redraws += 1


## Shows the layer a snapshot made of [param events] after an empty one.
func _fly(events: Array[MmEvent]) -> void:
	_layer.show_snapshot(_snapshot([]), _snapshot(events), _redraw)


func _snapshot(events: Array[MmEvent]) -> EncounterSnapshot:
	var snapshot: EncounterSnapshot = EncounterSnapshot.new()
	snapshot.events = events
	for event: MmEvent in events:
		var change: ZoneChangeEvent = event as ZoneChangeEvent
		snapshot.looks[change.new_object_id] = _look("grizzly_bears")
	return snapshot


## Card [param card_id], Game Object [param object_id], moves from one zone to another and
## becomes Game Object [param new_object_id].
func _moved(object_id: int, card_id: int, from_kind: MmZone.Kind, from_owner: int, to_kind: MmZone.Kind,
		to_owner: int, new_object_id: int) -> ZoneChangeEvent:
	var from: MmZone = MmZone.new(from_kind, from_owner)
	var card: MmGameObject = MmGameObject.new(object_id, card_id, from_owner if from_owner != MmZone.NO_OWNER else HERO, null)
	card.attach_to_zone(from)
	var change: ZoneChangeEvent = ZoneChangeEvent.new(card, MmZone.new(to_kind, to_owner), 0, ZoneChangeEvent.Reason.CAST)
	change.new_object_id = new_object_id
	return change


func _look(file_name: String) -> CardLook:
	return CardLook.of_definition(load(ALPHA % file_name) as MmCardDefinition)
