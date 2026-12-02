extends GutTest
## Card Flights on the Encounter Screen: a card that changes zones is drawn once, in the
## air, from where it was to where it lands, in place of fading out there and in here
## (13d-2).

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const DefaultAnswerAgent := preload("res://addons/modmox_rules/tests/support/default_answer_agent.gd")
const Drive := preload("res://tests/ui/encounter/support/drive.gd")
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const VILLAIN: int = MmEncounterSetup.VILLAIN_PLAYER_ID
const SCREEN: Vector2 = Vector2(1920, 1080)
const MOVE: float = 0.25
const FLIGHT: float = 0.4
const NEAR: Vector2 = Vector2(1.0, 1.0)

var _presenter: EncounterPresenter
var _screen: EncounterScreen


func after_each() -> void:
	# What a redraw replaced, and a card that has landed, are freed at the end of the frame.
	await wait_process_frames(2)


func test_a_land_played_flies_from_its_place_in_the_hand_to_its_place_in_the_row() -> void:
	_open(_bears())
	var from: Vector2 = _middle(_screen.face_of(_in_hand("Forest")))

	_play("Forest")

	var forest: int = Drive.permanents(_presenter, "Forest")[0]
	var card: FlightCard = _screen.flight_card_of(forest)
	var to: Vector2 = _screen.face_motion().rest_of(forest).center
	assert_almost_eq(card.position, from, NEAR, "It starts where it was in the hand.")
	assert_true(card.leaving_face() is CardFace)
	assert_true(card.landing_face() is BattlefieldFace)
	assert_eq(_screen.face_of(forest).modulate.a, 0.0, "Its place in the row shows nothing until it lands.")
	Drive.advance(_screen, FLIGHT / 2.0)
	assert_almost_eq(card.position, (from + to) / 2.0, NEAR)
	assert_eq(_screen.face_of(forest).modulate.a, 0.0)
	Drive.advance(_screen, FLIGHT / 2.0)

	assert_null(_screen.flight_card_of(forest))
	assert_true(card.is_queued_for_deletion())
	assert_eq(_screen.face_of(forest).modulate.a, 1.0, "It has landed.")
	assert_eq(_screen.flight_layer().flying_ids(), [] as Array[int])


func test_a_flying_card_is_over_every_window_and_takes_no_clicks() -> void:
	_open(_bears())
	_play("Forest")
	var card: FlightCard = _screen.flight_card_of(Drive.permanents(_presenter, "Forest")[0])
	var layer: Control = card.get_parent() as Control

	_screen.stack_window().move_to_front()

	assert_gt(layer.z_index, 1, "Over a window a click brought to the front, and over the card of the hand that is raised.")
	assert_eq(layer.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(card.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_null(ClickCatcher.of(card))


func test_a_redraw_mid_flight_carries_the_card_on_from_where_it_had_got_to() -> void:
	_open(_bears())
	_play("Forest")
	var forest: int = Drive.permanents(_presenter, "Forest")[0]
	var card: FlightCard = _screen.flight_card_of(forest)
	Drive.advance(_screen, FLIGHT / 2.0)
	var before: Vector2 = card.position
	var face: Control = _screen.face_of(forest)

	_presenter.toggle_stop(HERO, MmTurn.Step.UPKEEP)

	assert_ne(_screen.face_of(forest), face, "The board was rebuilt.")
	assert_same(_screen.flight_card_of(forest), card)
	assert_almost_eq(card.position, before, NEAR)
	assert_eq(_screen.face_of(forest).modulate.a, 0.0, "The new face shows nothing either.")
	Drive.advance(_screen, FLIGHT / 2.0)
	assert_null(_screen.flight_card_of(forest))
	assert_eq(_screen.face_of(forest).modulate.a, 1.0)


func test_a_drawn_card_landing_leaves_an_open_option_menu_alone() -> void:
	_open(_bears())
	_settle()
	var held: Array[int] = _hand_ids()
	_pass_until(func() -> bool:
		return _presenter.snapshot().view.active_player_id == HERO and _presenter.snapshot().view.step == MmTurn.Step.DRAW)
	var drawn: int = -1
	for object_id: int in _hand_ids():
		if not held.has(object_id):
			drawn = object_id
	assert_true(_screen.flight_layer().is_flying(drawn))
	var options: Array[ClickOption] = [ClickOption.new(0, "One"), ClickOption.new(1, "Two")]
	_screen.option_menu().open(options, SCREEN / 2.0, EncounterLayout.regions(SCREEN)["battlefield"])

	_settle()

	assert_true(_screen.option_menu().is_open(), "The card landing is no new board: the menu stays.")
	_screen.option_menu().close()
	Drive.advance(_screen, 0.01)
	assert_not_null(_screen.face_of(drawn), "The card joins the hand once the menu has closed.")
	assert_eq(_screen.face_of(drawn).modulate.a, 1.0)


func test_an_undo_takes_every_card_out_of_the_air_and_flies_nothing() -> void:
	_open(_bears())
	_play("Forest")
	var card: FlightCard = _screen.flight_card_of(Drive.permanents(_presenter, "Forest")[0])

	_screen.undo()

	assert_eq(_screen.flight_layer().flying_ids(), [] as Array[int], "A rewind is not something that happened in the game.")
	assert_true(card.is_queued_for_deletion())
	assert_eq(_screen.face_of(_in_hand("Forest")).modulate.a, 1.0, "The card is back in the hand at once.")

	_play("Forest")
	assert_not_null(_screen.flight_card_of(Drive.permanents(_presenter, "Forest")[0]), "What happens after an undo flies as usual.")


## Opens a screen whose faces take MOVE seconds to move and whose cards take
## [param flight_seconds] to fly, with the Hero in their first main phase, auto-pass off.
## The screen does not run by itself: only Drive.advance(_screen) lets time go by.
func _open(setup: MmEncounterSetup, flight_seconds: float = FLIGHT) -> void:
	_screen = EncounterScreen.new()
	_screen.starts_itself = false
	add_child_autofree(_screen)
	_screen.set_process(false)
	_screen.size = SCREEN
	# Not at the corner of the window, so a place worked out from the wrong corner shows.
	_screen.position = Vector2(30, 20)
	_screen.face_motion().seconds = MOVE
	_screen.flight_layer().seconds = flight_seconds
	_presenter = EncounterPresenter.new(setup, DefaultAnswerAgent.new())
	_presenter.set_auto_passing(false)
	_screen.begin(_presenter)
	_presenter.wait_until_idle()
	if _presenter.snapshot().decision is ChoosePlayOrDrawDecision:
		_presenter.answer(ChoosePlayOrDrawDecision.Choice.PLAY)
		_presenter.wait_until_idle()
	_presenter.answer(KeepOrMulliganDecision.Choice.KEEP)
	_presenter.wait_until_idle()
	_pass_until(func() -> bool:
		return _presenter.snapshot().view.step == MmTurn.Step.PRECOMBAT_MAIN and _presenter.snapshot().view.active_player_id == HERO)


## The Hero's deck alternates Forests and free 2/2 Bears.
func _bears() -> MmEncounterSetup:
	return Scenario.setup_of([Scenario.basic_land("Forest"), _bear()])


func _bear() -> MmCardDefinition:
	return Scenario.creature("Bear", 2, 2, [], Scenario.mana_cost(0))


## Lets every move and flight finish.
func _settle() -> void:
	Drive.advance(_screen, FLIGHT * 1.5)


## Where the middle of [param face] is drawn, in the screen's coordinates.
func _middle(face: Control) -> Vector2:
	return face.get_global_transform() * (face.size / 2.0) - _screen.global_position


## The first card named [param card_name] in the Hero's hand, as an object ID.
func _in_hand(card_name: String) -> int:
	for in_hand: MmObjectView in _presenter.snapshot().view.hand:
		if in_hand.name == card_name:
			return in_hand.id
	return -1


func _hand_ids() -> Array[int]:
	var ids: Array[int] = []
	for in_hand: MmObjectView in _presenter.snapshot().view.hand:
		ids.append(in_hand.id)
	return ids


func _play(card_name: String) -> void:
	_act(PlayLandAction, card_name)


func _act(kind: Script, card_name: String) -> void:
	var snapshot: EncounterSnapshot = _presenter.snapshot()
	var priority: PriorityDecision = snapshot.decision as PriorityDecision
	for index: int in priority.actions.size():
		var action: MmAction = priority.actions[index]
		if is_instance_of(action, kind) and EncounterSnapshot.name_in(snapshot.view, DecisionClicks.object_of(action)) == card_name:
			assert_eq(_presenter.answer(index), "")
			_presenter.wait_until_idle()
			return
	fail_test("No %s action for %s." % [kind.resource_path.get_file(), card_name])


## Passes, one answer at a time, until [param is_there] says to stop.
func _pass_until(is_there: Callable) -> void:
	for attempt: int in 200:
		if is_there.call():
			return
		var decision: MmPendingDecision = _presenter.snapshot().decision
		if decision is PriorityDecision:
			_presenter.pass_priority()
		elif decision is ChooseCardsToDiscardDecision:
			var discard: ChooseCardsToDiscardDecision = decision as ChooseCardsToDiscardDecision
			_presenter.answer(discard.candidate_ids.slice(0, discard.count))
		else:
			_presenter.answer([])
		_presenter.wait_until_idle()
