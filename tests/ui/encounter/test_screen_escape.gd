extends GutTest
## Casting with escape on the Encounter Screen (engine ADR 0131, game ADR 0049's addendum):
## a card with escape in the Hero's graveyard is clicked in the Graveyard window, as one with
## flashback is, and the cards its cost exiles are picked there too, as Kessig Wolfrider's
## are. Flee is a sorcery costing {0}, "You gain 1 life. Escape—Exile two other cards from
## your graveyard"; Husks are 0/0 creatures costing {0}, which die as they enter.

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


func test_its_row_in_the_window_casts_it_and_the_cards_its_cost_exiles_are_picked_there() -> void:
	_open_with_flee_and_two_husks_in_graveyard()
	_screen.pile_catcher(MINE).clicked.emit()
	_screen.pile_window(MINE).catcher_of(_in_graveyard("Flee")).clicked.emit()
	_presenter.wait_until_idle()
	assert_true(_presenter.snapshot().decision is ChooseObjectDecision, "Its escape cost asks which cards to exile.")
	_presenter.is_hold_key_down = true  # So it stays on the stack to be seen.

	for pick: int in 2:
		var asked: ChooseObjectDecision = _presenter.snapshot().decision as ChooseObjectDecision
		assert_not_null(asked, "Pick %d is asked." % pick)
		if asked == null:
			return
		if not _screen.pile_window(MINE).is_open():
			_screen.pile_catcher(MINE).clicked.emit()
		_screen.pile_window(MINE).catcher_of(asked.candidates[0].id).clicked.emit()
		_presenter.wait_until_idle()

	var stack: Array[MmObjectView] = _presenter.snapshot().view.stack
	assert_eq(stack.size(), 1, "Cast once both cards are picked.")
	assert_eq(stack[0].name if stack.size() == 1 else "", "Flee")
	assert_eq(_in_graveyard("Husk"), -1, "Both Husks were exiled.")


## The Hero's deck cycles Flee and free Husks; a seed deals Flee and two Husks. The Hero
## casts them all, so Flee and both Husks are in their graveyard, with priority in their main
## phase.
func _open_with_flee_and_two_husks_in_graveyard() -> void:
	var costs: Array[MmCost] = [Scenario.exile_other_cards(2)]
	var flee: MmCardDefinition = Scenario.sorcery("Flee", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])
	flee.abilities.append(Scenario.escape(null, costs))
	var cards: Array[MmCardDefinition] = Scenario.cycled([Scenario.creature("Husk", 0, 0), Scenario.creature("Husk", 0, 0), flee])
	var chosen: MmEncounterSetup = null
	for encounter_seed: int in range(1, 40):
		chosen = Scenario.setup_with(cards, Scenario.cycled([]), MmEncounterSetup.StartingPlayerRule.HERO_STARTS, encounter_seed)
		var held: Array[String] = Scenario.names(MmEngine.start(chosen), MmEngine.start(chosen).hero().hand)
		if held.count("Husk") >= 2 and held.has("Flee"):
			break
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
	for card_name: String in ["Husk", "Husk", "Flee"]:
		_cast(card_name)
	assert_ne(_in_graveyard("Flee"), -1, "Flee resolved into the graveyard.")


## Casts the card named [param card_name] from the hand and lets it resolve.
func _cast(card_name: String) -> void:
	var snapshot: EncounterSnapshot = _presenter.snapshot()
	var priority: PriorityDecision = snapshot.decision as PriorityDecision
	for index: int in priority.actions.size():
		var cast: CastSpellAction = priority.actions[index] as CastSpellAction
		if cast != null and _in_hand(cast.object_id) and EncounterSnapshot.name_in(snapshot.view, cast.object_id) == card_name:
			assert_eq(_presenter.answer(index), "")
			_presenter.wait_until_idle()
			while not _presenter.snapshot().view.stack.is_empty():
				_presenter.pass_priority()
				_presenter.wait_until_idle()
			return
	fail_test("No cast of %s." % card_name)


func _in_hand(object_id: int) -> bool:
	for seen: MmObjectView in _presenter.snapshot().view.hand:
		if seen.id == object_id:
			return true
	return false


func _in_graveyard(card_name: String) -> int:
	for seen: MmObjectView in _presenter.snapshot().view.graveyards[HERO]:
		if seen.name == card_name:
			return seen.id
	return -1
