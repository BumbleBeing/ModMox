extends GutTest
## A player's panel is built once and then only changed: each snapshot alters what it shows
## differently and leaves the rest of its thirty-odd buttons alone, because building them
## took six to nine milliseconds a panel on every redraw.

const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const VILLAIN: int = MmEncounterSetup.VILLAIN_PLAYER_ID
const BOX: Rect2 = Rect2(10, 10, 300, 520)
const UPKEEP: MmTurn.Step = MmTurn.Step.UPKEEP
const MAIN: MmTurn.Step = MmTurn.Step.PRECOMBAT_MAIN
const LONG_VILLAIN: String = "Arahbo, the First Fang"
const LONG_HERO: String = "Aurelianna Thistledown-V"

var _stops: StepStops
var _snapshot: EncounterSnapshot
var _pressed: Array = []


func before_each() -> void:
	_pressed.clear()
	_stops = StepStops.new()
	_snapshot = EncounterSnapshot.new()
	_snapshot.view = MmPlayerView.new()
	_snapshot.view.viewer_id = HERO
	_snapshot.view.life_totals = {HERO: 20, VILLAIN: 18}
	_snapshot.view.mana_pools = {HERO: [], VILLAIN: []}
	_snapshot.view.active_player_id = HERO
	_snapshot.view.priority_player_id = HERO
	_snapshot.view.step = MAIN
	_snapshot.decision = PriorityDecision.new(HERO, [PassAction.new()] as Array[MmAction])


func after_each() -> void:
	await wait_process_frames(2)


func test_a_panel_of_another_size_is_built_afresh() -> void:
	var panel: PlayerPanel = _panel(HERO)
	var step: Button = panel.step_button(UPKEEP)

	panel.show_snapshot(_snapshot, DecisionClicks.new(), _stops, Rect2(40, 20, 300, 480), true, true)

	assert_ne(panel.step_button(UPKEEP), step)
	assert_true(step.is_queued_for_deletion())
	assert_eq(panel.position, Vector2(40, 20))
	assert_eq(panel.size, Vector2(300, 480))
	assert_eq(panel.life_text(), "20", "And shows the same things.")
	assert_true(panel.shows_now(MAIN))
	var moved: Button = panel.step_button(UPKEEP)
	panel.show_snapshot(_snapshot, DecisionClicks.new(), _stops, Rect2(0, 0, 300, 480), true, true)
	assert_eq(panel.step_button(UPKEEP), moved, "Only moved, it is kept.")
	assert_eq(panel.position, Vector2.ZERO)


func test_it_shows_life_and_who_has_priority() -> void:
	var hero: PlayerPanel = _panel(HERO)
	var villain: PlayerPanel = _panel(VILLAIN)

	assert_eq(hero.life_text(), "20")
	assert_eq(villain.life_text(), "18")
	assert_true(_outline(hero).visible, "The Hero has priority.")
	assert_false(_outline(villain).visible)
	_snapshot.view.priority_player_id = VILLAIN
	_snapshot.view.life_totals[VILLAIN] = 0
	_show(hero, HERO)
	_show(villain, VILLAIN)
	assert_false(_outline(hero).visible)
	assert_true(_outline(villain).visible)
	assert_eq(villain.life_text(), "0")


func test_a_player_with_no_portrait_has_a_plain_square() -> void:
	var panel: PlayerPanel = PlayerPanel.new(77, "Stranger")
	add_child_autofree(panel)
	panel.show_snapshot(_snapshot, DecisionClicks.new(), _stops, BOX, false, false)

	assert_null(panel.portrait_texture())
	assert_not_null(panel.portrait())


func test_the_step_it_is_now_is_marked_on_the_active_players_panel_only() -> void:
	var hero: PlayerPanel = _panel(HERO)
	var villain: PlayerPanel = _panel(VILLAIN)

	assert_true(hero.shows_now(MAIN))
	assert_false(hero.shows_now(UPKEEP))
	assert_false(villain.shows_now(MAIN))
	assert_eq(BorderEffects.glow_color(hero.step_button(MAIN)), PlayerPanel.NOW_COLOR, "It glows (A477).")
	assert_null(BorderEffects.glow_color(hero.step_button(UPKEEP)))
	assert_null(BorderEffects.glow_color(villain.step_button(MAIN)), "Not on the other player's row.")

	_snapshot.view.step = UPKEEP
	_snapshot.view.active_player_id = VILLAIN
	_show(hero, HERO)
	_show(villain, VILLAIN)

	assert_false(hero.shows_now(MAIN), "The mark moved off the step it was")
	assert_null(BorderEffects.glow_color(hero.step_button(MAIN)))
	assert_true(villain.shows_now(UPKEEP), "and onto the Villain's upkeep.")
	assert_eq(BorderEffects.glow_color(villain.step_button(UPKEEP)), PlayerPanel.NOW_COLOR)
	assert_false(hero.shows_now(UPKEEP))


func test_a_stop_turns_its_step_green_and_back() -> void:
	var panel: PlayerPanel = _panel(HERO)
	var plain: Color = PlayerPanel.tint_of(panel.step_button(UPKEEP))
	var had: bool = panel.shows_stop(UPKEEP)

	_stops.toggle(HERO, UPKEEP)
	_show(panel, HERO)

	assert_eq(panel.shows_stop(UPKEEP), not had)
	assert_ne(PlayerPanel.tint_of(panel.step_button(UPKEEP)), plain)
	var colors: Array[Color] = [PlayerPanel.STOP_COLOR, Inspector.palette().button]
	assert_true(colors.has(plain))
	_stops.toggle(HERO, UPKEEP)
	_show(panel, HERO)
	assert_eq(PlayerPanel.tint_of(panel.step_button(UPKEEP)), plain)
	assert_eq(panel.shows_stop(UPKEEP), had)

	panel.stop_toggled.connect(func(step: MmTurn.Step) -> void: _pressed.append(step))
	panel.step_button(UPKEEP).pressed.emit()
	assert_eq(_pressed, [UPKEEP])
	assert_true(panel.step_button(MmTurn.Step.UNTAP).disabled, "Untap never holds a stop.")
	assert_false(panel.step_button(UPKEEP).disabled)


func test_mana_buttons_show_the_pool_and_can_be_pressed_only_while_that_color_pays() -> void:
	var panel: PlayerPanel = _panel(HERO)
	var red: Button = panel.mana_button(MmMana.Type.RED)
	panel.mana_pressed.connect(func(answer: int) -> void: _pressed.append(answer))
	assert_eq(panel.mana_count_text(MmMana.Type.RED), "(0)")
	assert_almost_eq(red.modulate.a, 0.55, 0.001, "Dim with none.")
	assert_true(red.disabled)
	red.pressed.emit()
	assert_eq(_pressed, [], "Nothing to pay with.")

	_snapshot.view.mana_pools[HERO] = [MmMana.new(MmMana.Type.RED, 0), MmMana.new(MmMana.Type.RED, 0), MmMana.new(MmMana.Type.GREEN, 0)]
	var paying: DecisionClicks = DecisionClicks.new()
	paying.pool_answers[MmMana.Type.RED] = 4
	panel.show_snapshot(_snapshot, paying, _stops, BOX, true, true)

	assert_eq(panel.mana_button(MmMana.Type.RED), red)
	assert_eq(panel.mana_count_text(MmMana.Type.RED), "(2)")
	assert_eq(panel.mana_count_text(MmMana.Type.GREEN), "(1)")
	assert_eq(red.modulate.a, 1.0)
	assert_false(red.disabled)
	assert_eq(BorderEffects.glow_color(red), DecisionClicks.color_of(DecisionClicks.Kind.MANA))
	assert_null(BorderEffects.glow_color(panel.mana_button(MmMana.Type.GREEN)), "Green cannot pay for this.")
	assert_true(panel.mana_button(MmMana.Type.GREEN).disabled)
	red.pressed.emit()
	assert_eq(_pressed, [4])
	var glow: Node = red.get_node(BorderEffects.GLOW)
	panel.show_snapshot(_snapshot, paying, _stops, BOX, true, true)
	assert_eq(red.get_node(BorderEffects.GLOW), glow, "A button that still glows keeps its Glow.")

	_show(panel, HERO)
	assert_null(BorderEffects.glow_color(red), "Paying is over.")
	assert_true(red.disabled)
	red.pressed.emit()
	assert_eq(_pressed, [4])


func test_the_villains_mana_buttons_are_never_pressed() -> void:
	var paying: DecisionClicks = DecisionClicks.new()
	paying.pool_answers[MmMana.Type.RED] = 4
	var panel: PlayerPanel = _panel(VILLAIN)
	panel.mana_pressed.connect(func(answer: int) -> void: _pressed.append(answer))

	panel.show_snapshot(_snapshot, paying, _stops, BOX, false, false)

	assert_true(panel.mana_button(MmMana.Type.RED).disabled)
	assert_null(BorderEffects.glow_color(panel.mana_button(MmMana.Type.RED)))
	panel.mana_button(MmMana.Type.RED).pressed.emit()
	assert_eq(_pressed, [])


func test_the_emblems_button_counts_emblems_and_turns_gold_with_any() -> void:
	var panel: PlayerPanel = _panel(HERO)
	var button: Button = panel.emblems_button()
	assert_eq(button.text, "⛨  Emblems (0)")
	assert_true(button.disabled)
	assert_eq(PlayerPanel.tint_of(button), PlayerPanel.NO_ITEMS_COLOR)

	_snapshot.view.command = [_emblem(HERO), _emblem(VILLAIN), _emblem(HERO)]
	_show(panel, HERO)

	assert_eq(button.text, "⛨  Emblems (2)")
	assert_false(button.disabled)
	var gold: StyleBox = button.get_theme_stylebox("normal")
	assert_eq(PlayerPanel.tint_of(button), PlayerPanel.GOLD)
	_snapshot.view.command = [_emblem(HERO)]
	_show(panel, HERO)
	assert_eq(button.text, "⛨  Emblems (1)")
	assert_eq(button.get_theme_stylebox("normal"), gold, "Still gold: not restyled.")
	_snapshot.view.command = []
	_show(panel, HERO)
	assert_eq(PlayerPanel.tint_of(button), Color("#6b7280"))
	assert_true(button.disabled)
	panel.emblems_pressed.connect(func() -> void: _pressed.append("emblems"))
	button.pressed.emit()
	assert_eq(_pressed, ["emblems"])


func test_the_portrait_glows_and_is_clicked_while_its_player_can_be_chosen() -> void:
	var panel: PlayerPanel = _panel(VILLAIN)
	var portrait: Panel = panel.portrait()
	panel.player_clicked.connect(func(answer: int) -> void: _pressed.append(answer))
	assert_null(panel.click_catcher())
	assert_null(BorderEffects.glow_color(portrait))

	var target: DecisionClicks = DecisionClicks.new()
	target.players[VILLAIN] = DecisionClicks.Kind.TARGET
	target.player_answers[VILLAIN] = 2
	panel.show_snapshot(_snapshot, target, _stops, BOX, false, false)

	assert_eq(panel.portrait(), portrait, "The same portrait.")
	assert_eq(BorderEffects.glow_color(portrait), DecisionClicks.color_of(DecisionClicks.Kind.TARGET))
	panel.click_catcher().clicked.emit()
	assert_eq(_pressed, [2])
	target.player_answers[VILLAIN] = 5
	portrait.modulate = ClickCatcher.BRIGHT
	panel.show_snapshot(_snapshot, target, _stops, BOX, false, false)
	assert_eq(portrait.get_child_count(), 2, "One Glow and one catcher, not one more of each.")
	assert_eq(portrait.modulate, Color.WHITE, "A portrait that was under the cursor is not left bright.")
	panel.click_catcher().clicked.emit()
	assert_eq(_pressed, [2, 5], "The click answers what the new decision asks.")

	_show(panel, VILLAIN)
	assert_null(panel.click_catcher())
	assert_null(BorderEffects.glow_color(portrait))


func test_what_was_drawn_on_the_portrait_from_outside_is_cleared_by_the_next_snapshot() -> void:
	var panel: PlayerPanel = _panel(HERO)
	var stepper: Control = Control.new()
	panel.portrait().add_child(stepper)

	_show(panel, HERO)

	assert_eq(panel.portrait().get_child_count(), 0)
	assert_true(stepper.is_queued_for_deletion())


func test_the_heros_controls_follow_the_snapshot() -> void:
	var panel: PlayerPanel = _panel(HERO)
	assert_true(panel.undo_button().disabled, "Nothing to undo.")
	assert_eq(panel.yield_button().text, "☑  Yield Turn")
	assert_true(panel.yield_button().flat)

	_snapshot.can_undo = true
	_snapshot.decision = KeepOrMulliganDecision.new(HERO, 0, 0)
	panel.show_snapshot(_snapshot, DecisionClicks.new(), _stops, BOX, true, false)
	assert_false(panel.undo_button().disabled)
	assert_eq(panel.yield_button().text, "☐  Yield Turn")

	_snapshot.is_villain_thinking = true
	_show(panel, HERO)
	assert_true(panel.undo_button().disabled, "Nothing is undone while the Villain thinks.")
	for control: String in ["undo", "yield"]:
		panel.connect(control + ("_toggled" if control == "yield" else "_pressed"), func() -> void: _pressed.append(control))
	panel.undo_button().pressed.emit()
	panel.yield_button().pressed.emit()
	assert_eq(_pressed, ["undo", "yield"])
	var parts: Dictionary[String, Rect2] = EncounterLayout.panel(Rect2(Vector2.ZERO, BOX.size))
	assert_eq(Rect2(panel.undo_button().position, panel.undo_button().size), parts["undo"])
	assert_gt(panel.yield_button().position.y, panel.undo_button().position.y, "Undo is over Yield Turn.")
	assert_false(panel.has_signal("pass_pressed"), "The Pass Button is over the Info Panel now (A489).")


func test_the_villains_panel_says_when_the_villain_is_thinking_and_has_no_controls() -> void:
	var panel: PlayerPanel = _panel(VILLAIN)
	assert_null(panel.undo_button())
	assert_null(panel.yield_button())
	assert_eq(panel.thinking_text(), "")

	_snapshot.is_villain_thinking = true
	_show(panel, VILLAIN)
	assert_eq(panel.thinking_text(), "The Villain is thinking…")
	_snapshot.is_villain_thinking = false
	_show(panel, VILLAIN)
	assert_eq(panel.thinking_text(), "")
	assert_eq(_panel(HERO).thinking_text(), "", "The Hero's panel never says it.")


func test_a_panel_that_changes_sides_is_built_afresh() -> void:
	var panel: PlayerPanel = _panel(HERO)
	var step: Button = panel.step_button(UPKEEP)

	panel.show_snapshot(_snapshot, DecisionClicks.new(), _stops, BOX, false, false)

	assert_ne(panel.step_button(UPKEEP), step)
	assert_null(panel.undo_button())


# --- Long Player Names -------------------------------------------------------------------

func _panel(player_id: int) -> PlayerPanel:
	var panel: PlayerPanel = PlayerPanel.new(player_id, "Hero" if player_id == HERO else "Villain")
	add_child_autofree(panel)
	_show(panel, player_id)
	return panel


func _show(panel: PlayerPanel, player_id: int) -> void:
	panel.show_snapshot(_snapshot, DecisionClicks.new(), _stops, BOX, player_id == HERO, player_id == HERO)


## The Glow that says the panel's player has priority.
func _outline(panel: PlayerPanel) -> Control:
	return panel.priority_glow()


func _emblem(player_id: int) -> MmObjectView:
	var emblem: MmObjectView = MmObjectView.new()
	emblem.controller_id = player_id
	return emblem


# --- Emblems and Potions buttons (ADR 0032, A526 and A537) -------------------------------

func test_the_potions_button_counts_potions_turns_purple_and_takes_a_press() -> void:
	var panel: PlayerPanel = _panel(HERO)
	var potions: Button = panel.potions_button()
	panel.potions_pressed.connect(func() -> void: _pressed.append("potions"))

	_snapshot.view.potions = [_potion(40), _potion(41)]
	_show(panel, HERO)

	assert_eq(potions.text, "⚗  Potions (2)")
	assert_false(potions.disabled)
	assert_eq(potions.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_eq(PlayerPanel.tint_of(potions), PlayerPanel.POTION_COLOR)
	assert_false(panel.is_glowing(potions))
	potions.pressed.emit()
	assert_eq(_pressed, ["potions"])
	_snapshot.view.potions = []
	_show(panel, HERO)
	assert_true(potions.disabled)
	assert_eq(PlayerPanel.tint_of(potions), PlayerPanel.NO_ITEMS_COLOR)


func _potion(id: int) -> MmObjectView:
	var potion: MmObjectView = _emblem(HERO)
	potion.id = id
	potion.potion_index = 0
	potion.abilities = (load("res://content/potions/big_gulp.tres") as MmCardDefinition).abilities
	return potion
