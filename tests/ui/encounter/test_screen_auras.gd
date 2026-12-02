extends GutTest
## An Aura on the Encounter Screen (game ADR 0042, engine ADR 0064): a land glows as a target
## while an Aura is cast, and an Aura on a land lies sideways behind it in that land's row,
## whoever controls the land, with the land that much wider to its neighbors.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const DefaultAnswerAgent := preload("res://addons/modmox_rules/tests/support/default_answer_agent.gd")
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const SCREEN: Vector2 = Vector2(1920, 1080)

var _presenter: EncounterPresenter
var _screen: EncounterScreen


func after_each() -> void:
	# What a redraw replaced is freed at the end of the frame.
	await wait_process_frames(2)


func test_a_land_glows_as_the_target_of_an_aura_and_a_click_on_it_answers() -> void:
	_open_with_forests(1)
	_begin_casting("Aura")
	var forest: int = _hero_permanents("Forest")[0]

	var catcher: ClickCatcher = _screen.click_catcher(forest)

	assert_not_null(catcher, "The Forest can be clicked as the Aura's target.")
	catcher.clicked.emit()
	_presenter.wait_until_idle()
	_resolve()
	assert_eq(Scenario.seen(_presenter.snapshot().view, _hero_permanents("Aura")[0]).attached_to_object_id, forest)


## Opens the screen at the Hero's first main phase with [param count] Forests played and an
## Aura costing {0} in hand. Each player's deck is Forests and Auras.
func _open_with_forests(count: int) -> void:
	var deck: Array[MmCardDefinition] = []
	for index: int in 40:
		deck.append(Scenario.basic_land("Forest") if index % 2 == 0 else Scenario.aura())
	_screen = EncounterScreen.new()
	_screen.starts_itself = false
	add_child_autofree(_screen)
	_screen.size = SCREEN
	_presenter = EncounterPresenter.new(Scenario.setup_with(deck, deck.duplicate()), DefaultAnswerAgent.new())
	_presenter.set_auto_passing(false)
	_screen.begin(_presenter)
	_presenter.wait_until_idle()
	if _presenter.snapshot().decision is ChoosePlayOrDrawDecision:
		_presenter.answer(ChoosePlayOrDrawDecision.Choice.PLAY)
		_presenter.wait_until_idle()
	_presenter.answer(KeepOrMulliganDecision.Choice.KEEP)
	_presenter.wait_until_idle()
	_pass_to_heros_main()
	for land: int in count:
		if land > 0:
			_play_to_the_heros_next_main_phase()
		_play_a_land()


func _pass_to_heros_main() -> void:
	for attempt: int in 40:
		var view: MmPlayerView = _presenter.snapshot().view
		if view.step == MmTurn.Step.PRECOMBAT_MAIN and view.active_player_id == HERO \
				and _presenter.snapshot().decision is PriorityDecision:
			return
		_presenter.pass_priority()
		_presenter.wait_until_idle()


func _play_to_the_heros_next_main_phase() -> void:
	for attempt: int in 10:
		if _presenter.snapshot().view.step != MmTurn.Step.PRECOMBAT_MAIN:
			break
		_presenter.pass_priority()
		_presenter.wait_until_idle()
	_pass_to_heros_main()


func _play_a_land() -> void:
	var priority: PriorityDecision = _presenter.snapshot().decision as PriorityDecision
	for index: int in priority.actions.size():
		if priority.actions[index] is PlayLandAction:
			assert_eq(_presenter.answer(index), "")
			_presenter.wait_until_idle()
			return
	fail_test("No land to play.")


func _begin_casting(card_name: String) -> void:
	var snapshot: EncounterSnapshot = _presenter.snapshot()
	var priority: PriorityDecision = snapshot.decision as PriorityDecision
	for index: int in priority.actions.size():
		var action: MmAction = priority.actions[index]
		if action is CastSpellAction and EncounterSnapshot.name_in(snapshot.view, DecisionClicks.object_of(action)) == card_name:
			assert_eq(_presenter.answer(index), "")
			_presenter.wait_until_idle()
			return
	fail_test("No %s to cast." % card_name)


func _resolve() -> void:
	for attempt: int in 10:
		if _presenter.snapshot().view.stack.is_empty():
			return
		_presenter.pass_priority()
		_presenter.wait_until_idle()


func _hero_permanents(card_name: String) -> Array[int]:
	return _permanents_of(HERO, card_name)


func _permanents_of(player_id: int, card_name: String) -> Array[int]:
	var found: Array[int] = []
	for permanent: MmObjectView in _presenter.snapshot().view.battlefield:
		if permanent.name == card_name and permanent.controller_id == player_id:
			found.append(permanent.id)
	return found
