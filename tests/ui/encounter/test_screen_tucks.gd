extends GutTest
## A Tucked Card on the Encounter Screen (game ADR 0043): a card in exile lies behind the
## permanent that exiled it as an attachment does, with no Attached Mark and past every
## attachment; its exile pile counts it and does not show it; and while that exile's Pile
## Window is open the card is in the window, a Tuck Outline keeping its place. The Prison
## is Oblivion Ring's two abilities on an enchantment costing {0}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const DefaultAnswerAgent := preload("res://addons/modmox_rules/tests/support/default_answer_agent.gd")
const Drive := preload("res://tests/ui/encounter/support/drive.gd")
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const SCREEN: Vector2 = Vector2(1920, 1080)
const MOVE: float = 0.25
const FLIGHT: float = 0.4
const NEAR: Vector2 = Vector2(1.0, 1.0)

var _presenter: EncounterPresenter
var _screen: EncounterScreen


func after_each() -> void:
	# What a redraw replaced is freed at the end of the frame.
	await wait_process_frames(2)


func test_the_exile_pile_counts_a_tucked_card_and_does_not_show_it() -> void:
	_open_with_a_bear_in_prison()

	assert_eq(_screen.pile_text("hero_exile"), "Exile (1)")
	assert_false(_screen.face_of(_exiled("Bear")) is CardFace, "No card lies on the pile.")
	_screen.pile_catcher("hero_exile").clicked.emit()
	assert_eq(_screen.pile_window("hero_exile").title_text(), "Hero's Exile (1)")


func test_only_the_strip_of_a_tucked_card_is_pinned_and_the_inspector_says_both_ends() -> void:
	_open_with_a_bear_in_prison()
	var prison: Rect2 = _screen.face_of(Drive.permanent(_presenter, "Prison")).get_global_rect()
	var bear: Rect2 = _screen.face_of(_exiled("Bear")).get_global_rect()
	var on_strip: Vector2 = Vector2((prison.end.x + bear.end.x) / 2.0, bear.get_center().y) - _screen.global_position
	var on_prison: Vector2 = Vector2(prison.end.x - 6.0, prison.get_center().y) - _screen.global_position

	assert_eq(_screen.inspectable_at(on_strip), _exiled("Bear"))
	assert_eq(_screen.inspectable_at(on_prison), Drive.permanent(_presenter, "Prison"), "Where the card lies under the permanent, the permanent is pinned.")

	_screen.right_click_at(on_strip)
	assert_eq(_screen.inspector().shown_key(), _exiled("Bear"))
	assert_true(_screen.inspector().state_texts().has(["Exiled", "Exiled by Prison."]))
	_screen.right_click_at(on_prison)
	assert_eq(_screen.inspector().shown_key(), Drive.permanent(_presenter, "Prison"))
	assert_true(_screen.inspector().state_texts().has(["Exiled Card", "Bear."]))


func test_a_card_whose_permanent_left_before_it_was_exiled_is_in_the_pile() -> void:
	_open(Scenario.setup_of([_bear(), Scenario.free_prison("Prison"), Scenario.free_disenchant("Disenchant")]))
	_cast("Bear")
	_cast_only("Prison")
	_resolve()
	assert_true(_presenter.snapshot().decision is ChooseTargetDecision, "Its trigger asks for its target.")
	_screen.set_hold_key_down(true)
	_answer_targets([Drive.permanent(_presenter, "Bear")])
	assert_true(_presenter.snapshot().decision is PriorityDecision, "The Hero keeps priority with the trigger on the stack.")
	assert_eq(_presenter.snapshot().view.stack.size(), 1)
	_cast_only("Disenchant")
	_answer_targets([Drive.permanent(_presenter, "Prison")])
	_screen.set_hold_key_down(false)
	_resolve()

	assert_eq(Drive.permanent(_presenter, "Prison"), -1)
	var bear: int = _exiled("Bear")
	assert_gt(bear, 0, "Exiled for good.")
	assert_true(_screen.face_of(bear) is CardFace, "It lies on the pile like any other card.")
	assert_eq(_screen.pile_text("hero_exile"), "Exile (1)")


func test_the_windows_own_close_button_sends_the_card_back_too() -> void:
	_open_with_a_bear_in_prison()
	var bear: int = _exiled("Bear")
	_screen.pile_catcher("hero_exile").clicked.emit()
	assert_null(_screen.face_of(bear))

	_screen.pile_window("hero_exile").close_button().pressed.emit()

	assert_not_null(_screen.face_of(bear))
	assert_null(_screen.tuck_outline_of(bear))


func test_nothing_flies_with_no_flight_speed_and_the_card_is_simply_in_the_window() -> void:
	_open_with_a_bear_in_prison()
	var bear: int = _exiled("Bear")

	_screen.pile_catcher("hero_exile").clicked.emit()

	assert_null(_screen.flight_card_of(bear))
	assert_null(_screen.ghost_of(bear))
	assert_not_null(_screen.tuck_outline_of(bear))
	assert_eq(_screen.pile_window("hero_exile").face_of(bear).modulate.a, 1.0)


func _open_with_a_bear_in_prison(flight_seconds: float = 0.0) -> void:
	_open(Scenario.setup_of([_bear(), Scenario.free_prison("Prison"), Scenario.free_disenchant("Disenchant")]), flight_seconds)
	_cast("Bear")
	_cast("Prison", [Drive.permanent(_presenter, "Bear")])
	_exiled_before = _exiled("Bear")
	assert_gt(_exiled_before, 0, "The Prison exiled the Bear.")


var _exiled_before: int = -1


func _bear() -> MmCardDefinition:
	return Scenario.creature("Bear", 2, 2, [], Scenario.mana_cost(0))


## Opens the screen and plays to the Hero's first main phase. Its faces take MOVE seconds
## to move and its cards [param flight_seconds] to fly; frames go by only as a test says.
func _open(setup: MmEncounterSetup, flight_seconds: float = 0.0) -> void:
	_screen = EncounterScreen.new()
	_screen.starts_itself = false
	add_child_autofree(_screen)
	_screen.set_process(false)
	_screen.size = SCREEN
	_screen.position = Vector2(30, 20)
	_screen.face_motion().seconds = MOVE if flight_seconds > 0.0 else 0.0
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
	for attempt: int in 10:
		if _presenter.snapshot().view.step == MmTurn.Step.PRECOMBAT_MAIN:
			return
		_presenter.pass_priority()
		_presenter.wait_until_idle()


## Casts the card named [param card_name] from the Hero's hand, answers each target it or
## its triggers ask for from [param target_ids] in turn, and lets everything resolve.
func _cast(card_name: String, target_ids: Array[int] = []) -> void:
	_cast_only(card_name)
	_answer_targets(target_ids)
	_resolve()
	_answer_targets(target_ids)
	_resolve()


func _cast_only(card_name: String) -> void:
	var snapshot: EncounterSnapshot = _presenter.snapshot()
	var priority: PriorityDecision = snapshot.decision as PriorityDecision
	for index: int in priority.actions.size():
		var action: MmAction = priority.actions[index]
		if action is CastSpellAction and EncounterSnapshot.name_in(snapshot.view, DecisionClicks.object_of(action)) == card_name:
			assert_eq(_presenter.answer(index), "")
			_presenter.wait_until_idle()
			return
	fail_test("No %s to cast." % card_name)


## Answers each target asked for now with the first of [param target_ids] it offers, and
## puts triggers on the stack in the order offered.
func _answer_targets(target_ids: Array[int]) -> void:
	var used: Array[int] = []
	for attempt: int in 6:
		var decision: MmPendingDecision = _presenter.snapshot().decision
		if decision is OrderTriggersDecision:
			_presenter.answer(range((decision as OrderTriggersDecision).source_object_ids.size()))
			_presenter.wait_until_idle()
			continue
		var target: ChooseTargetDecision = decision as ChooseTargetDecision
		if target == null:
			return
		for index: int in target.candidates.size():
			var candidate: MmReference = target.candidates[index]
			if candidate.is_object() and target_ids.has(candidate.id) and not used.has(candidate.id):
				used.append(candidate.id)
				assert_eq(_presenter.answer(index), "")
				break
		_presenter.wait_until_idle()


## Passes priority until the stack is empty.
func _resolve() -> void:
	for attempt: int in 10:
		var snapshot: EncounterSnapshot = _presenter.snapshot()
		if snapshot.view.stack.is_empty() or not (snapshot.decision is PriorityDecision):
			return
		_presenter.pass_priority()
		_presenter.wait_until_idle()


## The first card named [param card_name] in the Hero's exile, or -1.
func _exiled(card_name: String) -> int:
	var found: Array[int] = _all_exiled(card_name)
	return found[0] if not found.is_empty() else -1


func _all_exiled(card_name: String) -> Array[int]:
	var found: Array[int] = []
	for card: MmObjectView in _presenter.snapshot().view.exiles.get(HERO, []):
		if card.name == card_name:
			found.append(card.id)
	found.sort()
	return found
