extends GutTest
## The Info Panel shows the prompt, what is owed and a refused answer's reason, all centered,
## over its Answer Row: a question's two answers, whose presses it reports, or one action
## across its width. It gives way to an Option Menu row while one is pointed at (game ADR
## 0066).

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const BOX: Rect2 = Rect2(352, 904.5, 360, 169.5)

var _cancels: int = 0


func before_each() -> void:
	_cancels = 0


func after_each() -> void:
	await wait_process_frames(2)


func test_it_fills_its_box_with_a_border_and_the_prompt() -> void:
	var panel: InfoPanel = _panel(_snapshot(ChooseCardsToDiscardDecision.new(HERO, 1, [1] as Array[int])), "")

	assert_eq(panel.position, BOX.position)
	assert_eq(panel.size, BOX.size)
	assert_true(panel.has_border())
	assert_false(panel.is_dim())
	assert_eq(panel.prompt_text(), "Discard 1 card (0 chosen)")
	assert_true(panel.shows_prompt())
	assert_eq(panel.mouse_filter, Control.MOUSE_FILTER_IGNORE, "It never takes a click meant for the board.")
	assert_null(panel.cancel_button())
	assert_eq(panel.owed_pip_names().size(), 0)


func test_while_paying_it_shows_what_is_owed_as_pips_and_a_cancel_button() -> void:
	var decision: PayManaDecision = PayManaDecision.new(HERO, [PayWithManaAction.new(0)] as Array[MmAction], 1,
		[MmMana.Type.RED, MmMana.Type.RED] as Array[MmMana.Type])
	var panel: InfoPanel = _panel(_snapshot(decision), "")

	assert_eq(panel.owed_pip_names(), ["1", "r", "r"] as Array[String])
	assert_true(panel.prompt_written().ends_with("\n{1}{R}{R}"), "What is owed is under the prompt, drawn as its symbols.")
	assert_not_null(panel.cancel_button())
	assert_true(BOX.encloses(panel.cancel_button().get_global_rect()), "Cancel is inside the panel.")

	panel.cancel_button().pressed.emit()

	assert_eq(_cancels, 1)


func test_a_refused_answers_reason_shows_only_when_there_is_one() -> void:
	var decision: ChooseCardsToDiscardDecision = ChooseCardsToDiscardDecision.new(HERO, 1, [1] as Array[int])
	var refused: InfoPanel = _panel(_snapshot(decision), "That card cannot be discarded.")
	var fine: InfoPanel = _panel(_snapshot(decision), "")

	assert_eq(refused.error_text(), "That card cannot be discarded.")
	assert_true(refused._error.visible)
	assert_eq(fine.error_text(), "")
	assert_false(fine._error.visible)


func test_an_option_replaces_everything_and_clearing_it_puts_everything_back() -> void:
	var decision: PayManaDecision = PayManaDecision.new(HERO, [PayWithManaAction.new(0)] as Array[MmAction], 1,
		[] as Array[MmMana.Type])
	var held: EncounterSnapshot = _snapshot(decision)
	held.is_holding_priority = true
	var panel: InfoPanel = _panel(held, "No.")

	panel.show_option("{2}, {T}: Deal Damage")

	assert_eq(panel.option_text(), "{2}, {T}: Deal Damage")
	assert_false(panel.shows_prompt())
	assert_false(panel._error.visible)
	assert_false(panel.cancel_button().visible)
	assert_true(panel.has_border(), "The box itself stays.")

	panel.show_option("")

	assert_eq(panel.option_text(), "")
	assert_true(panel.shows_prompt())
	assert_true(panel._error.visible)
	assert_true(panel.cancel_button().visible)


func test_while_auto_tap_pays_it_is_lit_and_shows_what_is_owed_and_a_cancel_button() -> void:
	var paying: EncounterSnapshot = _snapshot(null)
	paying.paying = PayManaDecision.new(HERO, [PayWithManaAction.new(0)] as Array[MmAction], 2, [] as Array[MmMana.Type])
	var panel: InfoPanel = _panel(paying, "")

	assert_false(panel.is_dim(), "Nothing is asked, but something is happening for the Hero.")
	assert_true(panel.prompt_text().begins_with("Paying for"))
	assert_eq(panel.owed_pip_names(), ["2"] as Array[String])
	assert_not_null(panel.cancel_button())


func test_declaring_attackers_offers_all_attack_and_nothing_else_does() -> void:
	var events: Array[String] = []
	var panel: InfoPanel = _panel(_snapshot(DeclareAttackersDecision.new(HERO, [1, 2] as Array[int])), "")
	panel.all_attack_pressed.connect(func() -> void: events.append("all"))

	assert_eq(panel.prompt_text(), "Declare attackers")
	assert_not_null(panel.all_attack_button())
	assert_true(BOX.encloses(panel.all_attack_button().get_global_rect()))
	assert_null(panel.cancel_button(), "Declaring attackers is not a step of a cast.")
	panel.all_attack_button().pressed.emit()

	assert_eq(events, ["all"] as Array[String])
	assert_null(_panel(_snapshot(ChooseCardsToDiscardDecision.new(HERO, 1, [1] as Array[int])), "").all_attack_button())
	panel.show_option("{T}: Something")
	assert_false(panel.all_attack_button().visible, "An option replaces it like everything else.")


func _snapshot(decision: MmPendingDecision) -> EncounterSnapshot:
	var snapshot: EncounterSnapshot = EncounterSnapshot.new()
	snapshot.view = MmPlayerView.new()
	snapshot.view.viewer_id = HERO
	snapshot.decision = decision
	return snapshot


func _panel(snapshot: EncounterSnapshot, error: String) -> InfoPanel:
	var panel: InfoPanel = InfoPanel.new()
	add_child_autofree(panel)
	panel.cancel_pressed.connect(func() -> void: _cancels += 1)
	panel.show_snapshot(snapshot, error, BOX)
	return panel


func test_all_attack_reads_undeclare_all_once_told_an_attacker_is_declared_and_turns_back() -> void:
	var events: Array[String] = []
	var panel: InfoPanel = _panel(_snapshot(DeclareAttackersDecision.new(HERO, [1, 2] as Array[int])), "")
	panel.all_attack_pressed.connect(func() -> void: events.append("all"))
	panel.undeclare_all_pressed.connect(func() -> void: events.append("none"))
	assert_eq(panel.all_attack_button().text, "Declare All")

	panel.show_undeclare(true)

	assert_eq(panel.all_attack_button().text, "Undeclare All")
	assert_true(BOX.encloses(panel.all_attack_button().get_global_rect()))
	panel.all_attack_button().pressed.emit()
	assert_eq(events, ["none"] as Array[String])

	panel.show_undeclare(false)

	assert_eq(panel.all_attack_button().text, "Declare All")
	panel.all_attack_button().pressed.emit()
	assert_eq(events, ["none", "all"] as Array[String])
	_panel(_snapshot(ChooseCardsToDiscardDecision.new(HERO, 1, [1] as Array[int])), "").show_undeclare(true)


func test_a_you_may_has_yes_and_no_as_the_halves_of_the_answer_row_and_a_press_says_which() -> void:
	# Game ADR 0066: the panel only says which was pressed; the screen answers or selects.
	var said: Array[int] = []
	var panel: InfoPanel = _panel(_snapshot(ChooseYesOrNoDecision.new(HERO, 21, Scenario.draw_cards(1, Scenario.you()))), "")
	panel.answer_pressed.connect(func(index: int) -> void: said.append(index))

	assert_eq(panel.affirmative_button().text, "Yes")
	assert_eq(panel.affirmative_text(), "Yes")
	assert_eq(panel.no_button().text, "No")
	var row: Rect2 = panel.row_rect()
	assert_eq(panel.affirmative_button().position, row.position, "The affirmative on the left,")
	assert_almost_eq(panel.no_button().position.x + panel.no_button().size.x, row.end.x, 0.01, "No on the right,")
	assert_almost_eq(panel.affirmative_button().size.x, panel.no_button().size.x, 0.01, "in equal halves")
	assert_almost_eq(panel.no_button().position.x - (row.position.x + panel.affirmative_button().size.x), InfoPanel.ROW_GAP, 0.01)
	assert_eq(panel.no_button().focus_mode, Control.FOCUS_NONE)
	assert_null(panel.cancel_button())
	panel.affirmative_button().pressed.emit()
	panel.no_button().pressed.emit()

	assert_eq(said, [InfoPanel.AFFIRMATIVE, InfoPanel.NO_ANSWER] as Array[int])
	assert_null(_panel(_snapshot(ChooseCardsToDiscardDecision.new(HERO, 1, [1] as Array[int])), "").no_button())
	panel.show_option("{T}: Something")
	assert_false(panel.no_button().visible, "An option replaces it like everything else.")
	assert_false(panel.affirmative_button().visible)


func test_a_cost_asked_reads_pay_and_its_cost_as_the_affirmative() -> void:
	var cost: MmManaCost = MmManaCost.new()
	cost.generic = 2
	var asked: ChooseYesOrNoDecision = ChooseYesOrNoDecision.new(HERO, 21, Scenario.draw_cards(1, Scenario.you()))
	asked.cost = cost
	var panel: InfoPanel = _panel(_snapshot(asked), "")

	assert_eq(panel.affirmative_text(), "Pay {2}")
	assert_eq(panel.affirmative_button().text, "", "Drawn with its symbol.")
	assert_true(panel.prompt_written().ends_with(": {2}"), "The cost follows the prompt on its line.")
