extends GutTest
## "Up to" targets among the cards in a graveyard on the Encounter Screen (engine ADR 0014's
## addendum, game ADR 0032's), as Blood Fountain's "Return up to two target creature cards
## from your graveyard to your hand." The Hero's Graveyard window opens by itself, its
## candidates glowing as targets. A click picks a card, white, and a second lets it go; the
## pick that leaves nothing more to pick answers, and fewer are answered with the pass
## button, as targets on the board are (game ADR 0022). Exhume is that sentence as an
## instant costing {0}; Kill is "Destroy target creature." costing {0}, and Bears a 2/2
## costing {0}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const DefaultAnswerAgent := preload("res://addons/modmox_rules/tests/support/default_answer_agent.gd")
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const SCREEN: Vector2 = Vector2(1920, 1080)
const MINE: String = "hero_graveyard"

var _presenter: EncounterPresenter
var _screen: EncounterScreen


func after_each() -> void:
	# What a redraw replaced is freed at the end of the frame.
	await wait_process_frames(2)


func test_the_graveyard_window_opens_by_itself_with_each_candidate_glowing_as_a_target() -> void:
	_open_choosing()

	var window: PileWindow = _screen.pile_window(MINE)
	assert_true(window.is_open(), "Opened by the choice itself.")
	var target: Color = DecisionClicks.color_of(DecisionClicks.Kind.TARGET)
	for bears: int in _choice_ids():
		assert_eq(BorderEffects.glow_colors(window.face_of(bears)), [target] as Array[Color])
	assert_eq(_screen.info_panel().prompt_text(), "Choose up to two targets for Exhume (0 of 2)")
	assert_eq(_screen.pass_button().shown_text(), "No targets")


func test_a_click_picks_a_card_white_and_a_second_click_lets_it_go() -> void:
	_open_choosing()
	var first: int = _choice_ids()[0]
	var second: int = _choice_ids()[1]

	_screen.pile_window(MINE).catcher_of(first).clicked.emit()

	var window: PileWindow = _screen.pile_window(MINE)
	var target: Color = DecisionClicks.color_of(DecisionClicks.Kind.TARGET)
	assert_eq(BorderEffects.glow_colors(window.face_of(first)), [PileWindow.PICKED_GLOW] as Array[Color])
	assert_eq(BorderEffects.glow_colors(window.face_of(second)), [target] as Array[Color])
	assert_eq(_screen.pass_button().shown_text(), "Confirm targets")
	assert_true(_presenter.snapshot().decision is ChooseTargetsDecision, "One of two answers nothing alone.")

	window.catcher_of(first).clicked.emit()

	window = _screen.pile_window(MINE)
	assert_eq(BorderEffects.glow_colors(window.face_of(first)), [target] as Array[Color])
	assert_eq(_screen.pass_button().shown_text(), "No targets")


func test_picking_both_answers_and_both_come_back_to_the_hand() -> void:
	_open_choosing()
	var hand_before: int = _presenter.snapshot().view.hand.size()

	for bears: int in _choice_ids():
		_screen.pile_window(MINE).catcher_of(bears).clicked.emit()
	_presenter.wait_until_idle()

	assert_false(_presenter.snapshot().decision is ChooseTargetsDecision, "The last pick answers.")
	assert_false(_screen.pile_window(MINE).is_open(), "It closes with the choice.")
	_pass_until_the_stack_is_empty()
	assert_eq(_presenter.snapshot().view.hand.size(), hand_before + 2, "Both Bears.")


func _choice_ids() -> Array[int]:
	var ids: Array[int] = []
	for candidate: MmReference in (_presenter.snapshot().decision as ChooseTargetsDecision).candidates:
		ids.append(candidate.id)
	return ids


## Opens the screen in the Hero's first main phase with two Bears killed, and casts Exhume
## up to its choice of targets.
func _open_choosing() -> void:
	var dead: TargetRequirement = Scenario.your_dead_creature()
	dead.most = 2
	dead.is_up_to = true
	var exhume: MmCardDefinition = Scenario.instant("Exhume", Scenario.mana_cost(0), [dead],
		[Scenario.return_to_hand(Scenario.targeted(0))])
	var deck: Array[MmCardDefinition] = Scenario.cycled([exhume, Scenario.creature("Bears", 2, 2),
		Scenario.free_destroy("Kill")])
	var chosen: MmEncounterSetup = null
	for encounter_seed: int in range(1, 400):
		var setup: MmEncounterSetup = Scenario.setup_with(deck, Scenario.cycled([]), MmEncounterSetup.StartingPlayerRule.HERO_STARTS, encounter_seed)
		var engine: MmEngine = MmEngine.start(setup)
		Scenario.keep_all(engine)
		var held: Array[String] = Scenario.names(engine, engine.hero().hand)
		if held.has("Exhume") and held.count("Bears") >= 2 and held.count("Kill") >= 2:
			chosen = setup
			break
	assert_not_null(chosen, "No seed gave the needed cards.")
	_screen = EncounterScreen.new()
	_screen.starts_itself = false
	add_child_autofree(_screen)
	_screen.size = SCREEN
	_presenter = EncounterPresenter.new(chosen, DefaultAnswerAgent.new())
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
			break
		_presenter.pass_priority()
		_presenter.wait_until_idle()
	for kill: int in 2:
		_cast("Bears")
		_pass_until_the_stack_is_empty()
		var bears: int = _on_battlefield("Bears")
		_cast("Kill")
		var aim: ChooseTargetDecision = _presenter.snapshot().decision as ChooseTargetDecision
		assert_not_null(aim, "Kill asks for its target.")
		for index: int in aim.candidates.size():
			if aim.candidates[index].id == bears:
				_presenter.answer(index)
				_presenter.wait_until_idle()
		_pass_until_the_stack_is_empty()
	_cast("Exhume")
	assert_true(_presenter.snapshot().decision is ChooseTargetsDecision, "Exhume asks for its targets.")
	_presenter.wait_until_idle()


## Casts the card named [param card_name] from the Hero's hand.
func _cast(card_name: String) -> void:
	var snapshot: EncounterSnapshot = _presenter.snapshot()
	var priority: PriorityDecision = snapshot.decision as PriorityDecision
	for index: int in priority.actions.size():
		var cast: CastSpellAction = priority.actions[index] as CastSpellAction
		if cast != null and EncounterSnapshot.name_in(snapshot.view, cast.object_id) == card_name:
			assert_eq(_presenter.answer(index), "")
			_presenter.wait_until_idle()
			return
	fail_test("%s could not be cast." % card_name)


func _pass_until_the_stack_is_empty() -> void:
	for attempt: int in 10:
		var snapshot: EncounterSnapshot = _presenter.snapshot()
		if snapshot.decision is PriorityDecision and snapshot.view.stack.is_empty():
			return
		_presenter.pass_priority()
		_presenter.wait_until_idle()


## The ID of the Hero's permanent named [param card_name], the newest of them.
func _on_battlefield(card_name: String) -> int:
	var found: int = -1
	for permanent: MmObjectView in _presenter.snapshot().view.battlefield:
		if permanent.name == card_name and permanent.controller_id == HERO:
			found = maxi(found, permanent.id)
	return found
