extends GutTest
## The three choices Feat of Resistance, Extinction Event and Settle Beyond Reality bring, on
## the Encounter Screen (game ADR 0120). A color and odd or even are asked in the Info
## Panel's Answer Row, an answer for each: a click gives one at once, Left and Right select,
## and the Pass Button gives the Selected Answer. The modes of a spell that may choose one or
## both are picked in the mode window, a click picking one or letting it go, and the Pass
## Button gives the modes picked.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const DefaultAnswerAgent := preload("res://addons/modmox_rules/tests/support/default_answer_agent.gd")
const Drive := preload("res://tests/ui/encounter/support/drive.gd")
const SCREEN: Vector2 = Vector2(1920, 1080)
const PLUS_ONE := MmCounter.Kind.PLUS_ONE_PLUS_ONE

var _presenter: EncounterPresenter
var _screen: EncounterScreen


func after_each() -> void:
	# What a redraw replaced is freed at the end of the frame.
	await wait_process_frames(2)


# --- A color ---------------------------------------------------------------------------

func test_a_click_on_a_color_gives_it_at_once() -> void:
	_reach_color()
	var bear: int = Drive.permanent(_presenter, "Bear")
	assert_eq(_screen.info_panel().answer_buttons().size(), 5, "White, blue, black, red and green.")

	_screen.info_panel().answer_buttons()[3].pressed.emit()
	_presenter.wait_until_idle()

	assert_false(_presenter.snapshot().decision is ChooseColorDecision)
	assert_eq(_protection_colors(bear), [MmCardTypes.CardColor.RED] as Array[MmCardTypes.CardColor])


func test_left_and_right_select_a_color_and_the_pass_button_gives_it() -> void:
	_reach_color()
	var bear: int = Drive.permanent(_presenter, "Bear")
	var asked: MmPendingDecision = _presenter.snapshot().decision

	_screen.pass_priority()
	_presenter.wait_until_idle()
	assert_eq(_presenter.snapshot().decision, asked, "Nothing is selected yet, so nothing is given.")

	for press: int in 3:
		_screen.press_key(KEY_RIGHT)
	_screen.press_key(KEY_LEFT)
	_presenter.wait_until_idle()
	assert_eq(_presenter.snapshot().decision, asked, "Still asked: the keys only select.")
	assert_true(InfoPanel.is_lit(_screen.info_panel().answer_buttons()[1]), "White first, then blue, black and back to blue.")

	_screen.press_key(KEY_SPACE)
	_presenter.wait_until_idle()

	assert_eq(_protection_colors(bear), [MmCardTypes.CardColor.BLUE] as Array[MmCardTypes.CardColor])


# --- Odd or even -----------------------------------------------------------------------

func test_a_click_on_odd_or_even_gives_it_at_once() -> void:
	_reach_parity()

	_screen.info_panel().answer_buttons()[ChooseOddOrEvenDecision.Choice.ODD].pressed.emit()
	_presenter.wait_until_idle()

	assert_eq(Drive.permanents(_presenter, "One").size(), 0, "Mana value 1 is odd.")
	assert_eq(Drive.permanents(_presenter, "Two").size(), 1)


func test_right_selects_even_and_the_pass_button_gives_it() -> void:
	_reach_parity()

	_screen.press_key(KEY_RIGHT)
	_screen.press_key(KEY_RIGHT)
	_screen.press_key(KEY_SPACE)
	_presenter.wait_until_idle()

	assert_eq(Drive.permanents(_presenter, "One").size(), 1)
	assert_eq(Drive.permanents(_presenter, "Two").size(), 0, "Mana value 2 is even.")


# --- One or both modes -----------------------------------------------------------------

func test_clicks_pick_both_modes_and_the_pass_button_gives_them() -> void:
	_reach_modes()
	var ogre: int = Drive.permanent(_presenter, "Ogre")
	var bear: int = Drive.permanent(_presenter, "Bear")

	_screen.choice_catcher(0).clicked.emit()
	_screen.choice_catcher(1).clicked.emit()
	_presenter.wait_until_idle()
	assert_true(_presenter.snapshot().decision is ChooseModeDecision, "Still asked: a click only picks.")

	_screen.pass_priority()
	_presenter.wait_until_idle()
	_choose(MmReference.to_object(ogre))
	_choose(MmReference.to_object(bear))
	_pass_until(func() -> bool: return _presenter.snapshot().view.stack.is_empty())

	assert_eq(_view_of(ogre).damage_marked, 2)
	assert_eq(_view_of(bear).counters.get(PLUS_ONE, 0), 1)


func test_a_second_click_lets_a_mode_go_and_with_none_picked_the_pass_button_gives_nothing() -> void:
	_reach_modes()
	var asked: MmPendingDecision = _presenter.snapshot().decision

	_screen.choice_catcher(0).clicked.emit()
	_screen.choice_catcher(0).clicked.emit()
	_screen.pass_priority()
	_presenter.wait_until_idle()
	assert_eq(_presenter.snapshot().decision, asked, "Nothing picked, nothing given.")

	_screen.choice_catcher(1).clicked.emit()
	_screen.pass_priority()
	_presenter.wait_until_idle()

	var decision: ChooseTargetDecision = _presenter.snapshot().decision as ChooseTargetDecision
	assert_not_null(decision, "The second mode alone: its target is asked.")
	assert_eq(_view_of(decision.stack_object_id).chosen_modes, [1] as Array[int])


# --- Helpers ---------------------------------------------------------------------------


## An instant costing {0}: "Choose a color. Target creature you control gains protection
## from that color until end of turn."
func _feat() -> MmCardDefinition:
	var protection: ProtectionFromChosenColorContinuousEffect = ProtectionFromChosenColorContinuousEffect.new()
	protection.affected = Scenario.targeted(0)
	return Scenario.instant("Feat", Scenario.mana_cost(0), [Scenario.target(Scenario.creature_you_control())],
		[ChooseColorEffect.new(), Scenario.until_end_of_turn(protection)])


## A sorcery costing {0}: "Choose odd or even. Exile each creature with mana value of the
## chosen quality."
func _extinction() -> MmCardDefinition:
	var parity: ManaValueFilter = ManaValueFilter.new()
	parity.is_of_chosen_parity = true
	return Scenario.sorcery("Extinction", Scenario.mana_cost(0), [],
		[ChooseOddOrEvenEffect.new(), Scenario.exile(Scenario.each_creature(parity))])


## An instant costing {0}: "Choose one or both — • Settle deals 2 damage to target
## creature. • Put a +1/+1 counter on target creature you control."
func _settle() -> MmCardDefinition:
	var settle: MmCardDefinition = Scenario.free_modal("Settle", [
		Scenario.ability_mode([Scenario.target(Scenario.of_type(MmCardTypes.CardType.CREATURE))],
			[Scenario.deal_damage(2, Scenario.targeted(0))]),
		Scenario.ability_mode([Scenario.target(Scenario.creature_you_control())],
			[Scenario.put_counters(PLUS_ONE, 1, Scenario.targeted(0))]),
	])
	(settle.abilities[0] as SpellAbility).most_modes = 2
	return settle


## The Hero's Bear has Feat cast on it, and Feat asks its color.
func _reach_color() -> void:
	_open([Scenario.creature("Bear", 2, 2, [], Scenario.mana_cost(0)), _feat()])
	_cast("Bear")
	_cast("Feat", MmReference.to_object(Drive.permanent(_presenter, "Bear")))
	_pass_until(func() -> bool: return _presenter.snapshot().decision is ChooseColorDecision)


## The Hero's One and Two, of mana values 1 and 2, are put onto the battlefield from their
## library by Fetch, as no land pays for them, and Extinction asks odd or even.
func _reach_parity() -> void:
	var fetch: MmCardDefinition = Scenario.free_seek("Fetch",
		Scenario.search(Scenario.of_type(MmCardTypes.CardType.CREATURE), 2, MmZone.Kind.BATTLEFIELD))
	_open([fetch, _extinction(), Scenario.creature("One", 2, 2, [], Scenario.mana_cost(1)),
		Scenario.creature("Two", 2, 2, [], Scenario.mana_cost(2))])
	_do(CastSpellAction, "Fetch")
	_pass_until(func() -> bool: return _presenter.snapshot().decision is ChooseCardsInLibraryDecision)
	var search: ChooseCardsInLibraryDecision = _presenter.snapshot().decision as ChooseCardsInLibraryDecision
	var found: Array[int] = []
	for wanted: String in ["One", "Two"]:
		for id: int in search.candidate_ids:
			if not found.has(id) and _view_of(id) != null and _view_of(id).name == wanted:
				found.append(id)
				break
	assert_eq(found.size(), 2, "One and Two are in the library.")
	assert_eq(_presenter.answer(found), "")
	_presenter.wait_until_idle()
	_pass_until(func() -> bool: return Drive.permanents(_presenter, "Two").size() == 1)
	_cast("Extinction")
	_pass_until(func() -> bool: return _presenter.snapshot().decision is ChooseOddOrEvenDecision)


## The Hero controls a Bear and an Ogre, and the Hero's Settle asks its modes.
func _reach_modes() -> void:
	_open([Scenario.creature("Bear", 2, 2, [], Scenario.mana_cost(0)), Scenario.creature("Ogre", 3, 3, [], Scenario.mana_cost(0)),
		_settle()])
	_cast("Bear")
	_cast("Ogre")
	_do(CastSpellAction, "Settle")
	_presenter.wait_until_idle()
	assert_true(_presenter.snapshot().decision is ChooseModeDecision)


## The protection from a color [param object_id] has, by color.
func _protection_colors(object_id: int) -> Array[MmCardTypes.CardColor]:
	var colors: Array[MmCardTypes.CardColor] = []
	for ability: MmAbility in _view_of(object_id).abilities:
		if ability is ProtectionAbility and (ability as ProtectionAbility).from is HasColorFilter:
			colors.append(((ability as ProtectionAbility).from as HasColorFilter).color)
	return colors


## Opens a screen where the Hero's deck cycles through [param cards], the Villain does
## nothing, and the Hero has kept and reached their first main phase.
func _open(cards: Array[MmCardDefinition]) -> void:
	var deck: Array[MmCardDefinition] = []
	for index: int in 40:
		deck.append(cards[index % cards.size()])
	_screen = EncounterScreen.new()
	_screen.starts_itself = false
	add_child_autofree(_screen)
	_screen.size = SCREEN
	_presenter = EncounterPresenter.new(Scenario.setup_with(deck, Scenario.copies(Scenario.vanilla("Card"), 40)), DefaultAnswerAgent.new())
	_presenter.set_auto_passing(false)
	_screen.begin(_presenter)
	_presenter.wait_until_idle()
	if _presenter.snapshot().decision is ChoosePlayOrDrawDecision:
		_presenter.answer(ChoosePlayOrDrawDecision.Choice.PLAY)
		_presenter.wait_until_idle()
	_presenter.answer(KeepOrMulliganDecision.Choice.KEEP)
	_presenter.wait_until_idle()
	_pass_until(func() -> bool: return _presenter.snapshot().view.step == MmTurn.Step.PRECOMBAT_MAIN)


## Casts the card named [param card_name] from the Hero's hand, at [param target] if given,
## and lets it resolve.
func _cast(card_name: String, target: MmReference = null) -> void:
	_do(CastSpellAction, card_name)
	if target != null:
		_choose(target)
	_presenter.wait_until_idle()


func _choose(target: MmReference) -> void:
	var decision: ChooseTargetDecision = _presenter.snapshot().decision as ChooseTargetDecision
	assert_not_null(decision, "No target is being asked for.")
	if decision == null:
		return
	for index: int in decision.candidates.size():
		if decision.candidates[index].equals(target):
			assert_eq(_presenter.answer(index), "")
			_presenter.wait_until_idle()
			return
	fail_test("%s cannot be targeted." % target.describe())


func _do(kind: Script, card_name: String) -> void:
	var snapshot: EncounterSnapshot = _presenter.snapshot()
	var priority: PriorityDecision = snapshot.decision as PriorityDecision
	assert_not_null(priority, "The Hero does not have priority.")
	if priority == null:
		return
	for index: int in priority.actions.size():
		var action: MmAction = priority.actions[index]
		if is_instance_of(action, kind) and EncounterSnapshot.name_in(snapshot.view, DecisionClicks.object_of(action)) == card_name:
			assert_eq(_presenter.answer(index), "")
			return
	fail_test("No %s action for %s." % [kind.resource_path.get_file(), card_name])


func _view_of(object_id: int) -> MmObjectView:
	for seen: MmObjectView in _presenter.snapshot().visible_objects():
		if seen.id == object_id:
			return seen
	return null


## Passes priority until [param is_there] says to stop, discarding down when asked.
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
	fail_test("Never got there.")
