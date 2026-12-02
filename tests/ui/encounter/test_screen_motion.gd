extends GutTest
## Face Motion on the Encounter Screen: the board is rebuilt from every snapshot, and each
## permanent's face eases from where it was drawn to where it now belongs (A356, A360).

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const DefaultAnswerAgent := preload("res://addons/modmox_rules/tests/support/default_answer_agent.gd")
const CombatAgent := preload("res://tests/ui/encounter/support/combat_agent.gd")
const Drive := preload("res://tests/ui/encounter/support/drive.gd")
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const SCREEN: Vector2 = Vector2(1920, 1080)
const MOVE: float = 0.25
const NEAR: Vector2 = Vector2(0.05, 0.05)

var _presenter: EncounterPresenter
var _screen: EncounterScreen


func after_each() -> void:
	# What a redraw replaced, and a ghost that has faded, are freed at the end of the frame.
	await wait_process_frames(2)


func test_the_screen_draws_a_step_shown_before_the_hero_is_passed_for() -> void:
	_screen = EncounterScreen.new()
	_screen.starts_itself = false
	add_child_autofree(_screen)
	_screen.size = SCREEN
	var forest: MmCardDefinition = Scenario.basic_land("Forest")
	_presenter = EncounterPresenter.new(Scenario.setup_with(Scenario.copies(forest, 40), Scenario.copies(forest, 40)), DefaultAnswerAgent.new())
	_presenter.clock = func() -> int: return 0
	_presenter.step_wait_msec = Pacing.STEP_MSEC
	_screen.begin(_presenter)

	for attempt: int in 200:
		if _presenter.is_passing_for_hero() or _presenter.snapshot().is_over():
			break
		if _presenter.is_villain_thinking():
			OS.delay_msec(2)
			_presenter.clock = func() -> int: return (attempt + 1) * Pacing.STEP_MSEC
			_presenter.poll()
		elif _presenter.snapshot().decision != null:
			_presenter.answer(Scenario.default_answer(_presenter.snapshot().decision))

	assert_true(_presenter.is_passing_for_hero())
	assert_null(_presenter.snapshot().decision, "The Hero is asked nothing while the step is shown,")
	assert_eq(_screen.player_panel(MmEncounterSetup.VILLAIN_PLAYER_ID).thinking_text(), "", "and the Villain is not thinking.")
	_presenter.wait_until_idle()


func test_a_creature_clicked_to_attack_eases_into_the_lane_and_is_clicked_where_it_is_drawn() -> void:
	_open_combat([_bear()])
	_reach_attackers(2)
	_settle()
	var attacker: int = (_presenter.snapshot().decision as DeclareAttackersDecision).candidate_ids[0]
	var rest: Vector2 = _middle(_screen.face_of(attacker))

	_click(attacker)

	var lane: Vector2 = _screen.face_motion().rest_of(attacker).center
	assert_almost_eq(rest.y - lane.y, EncounterLayout.COMBAT_STEP, 0.5)
	assert_almost_eq(_middle(_screen.face_of(attacker)), rest, NEAR, "The Hero's own click moves it too (A365).")
	Drive.advance(_screen, MOVE / 2.0)
	var catcher: ClickCatcher = _screen.click_catcher(attacker)
	assert_almost_eq(_middle(_screen.face_of(attacker)).y, (rest.y + lane.y) / 2.0, 0.05)
	assert_almost_eq(catcher.get_global_transform() * (catcher.size / 2.0), _middle(_screen.face_of(attacker)) + _screen.global_position,
			Vector2(1, 1), "What takes the click is where the face is drawn (A366).")
	Drive.advance(_screen, MOVE / 2.0)
	assert_almost_eq(_middle(_screen.face_of(attacker)), lane, NEAR)


func test_a_permanent_that_leaves_is_a_ghost_that_fades_and_takes_no_clicks() -> void:
	_open(Scenario.setup_of([_bear(), Scenario.free_shock("Zap", 2)]))
	_cast("Bear")
	_resolve()
	_settle()
	var bear: int = Drive.permanents(_presenter, "Bear")[0]
	var place: Vector2 = _middle(_screen.face_of(bear))
	var height: float = (_screen.face_of(bear) as BattlefieldFace).card().size.y

	_cast("Zap")
	_target(bear)
	_resolve()

	var ghost: BattlefieldFace = _screen.ghost_of(bear)
	assert_null(_screen.face_of(bear), "The creature died.")
	assert_null(_screen.click_catcher(bear))
	assert_almost_eq(_middle(ghost), place, NEAR)
	assert_eq(ghost.card().size.y, height)
	assert_eq(ghost.name_text().shown_text(), "Bear")
	assert_eq(ghost.modulate.a, 1.0)
	assert_eq(ghost.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_null(ClickCatcher.of(ghost))
	assert_gt(ghost.get_parent().get_index(), 1, "Ghosts are on a layer over the board")
	assert_lt(ghost.get_parent().get_index(), _screen.block_lines().get_index(), "and under the block lines.")
	assert_eq((ghost.get_parent() as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE)
	Drive.advance(_screen, MOVE / 2.0)
	assert_almost_eq(ghost.modulate.a, 0.5, 0.01)

	_presenter.toggle_stop(HERO, MmTurn.Step.UPKEEP)
	assert_eq(_screen.ghost_of(bear), ghost, "A redraw leaves a ghost alone.")
	Drive.advance(_screen, MOVE / 2.0)

	assert_null(_screen.ghost_of(bear))
	assert_true(ghost.is_queued_for_deletion())


func test_marked_damage_shows_on_the_creature_until_it_wears_off() -> void:
	_open(Scenario.setup_of([_bear(), Scenario.free_shock("Zap", 1)]))
	_cast("Bear")
	_resolve()
	var bear: int = Drive.permanents(_presenter, "Bear")[0]
	assert_null((_screen.face_of(bear) as BattlefieldFace).damage_chip())

	_cast("Zap")
	_target(bear)
	_resolve()

	assert_eq(_presenter.snapshot().look_of(bear).damage_marked, 1)
	assert_eq((_screen.face_of(bear) as BattlefieldFace).damage_chip().amount, 1)
	var turn: int = _presenter.snapshot().view.game_turn
	_pass_until(func() -> bool: return _presenter.snapshot().view.game_turn > turn)
	assert_null((_screen.face_of(bear) as BattlefieldFace).damage_chip(), "Damage wears off at cleanup.")


## Opens a screen whose faces take MOVE seconds to move, with the Hero in their first main
## phase, auto-pass off.
func test_counters_show_on_the_creature_and_stay_through_the_turn() -> void:
	_open(Scenario.setup_of([_bear(), Scenario.free_counters("Grow", MmCounter.Kind.PLUS_ONE_PLUS_ONE, 2)]))
	_cast("Bear")
	_resolve()
	var bear: int = Drive.permanents(_presenter, "Bear")[0]
	assert_null((_screen.face_of(bear) as BattlefieldFace).counter_chip())

	_cast("Grow")
	_target(bear)
	_resolve()

	var chip: CounterChip = (_screen.face_of(bear) as BattlefieldFace).counter_chip()
	assert_eq([chip.kind, chip.amount], [MmCounter.Kind.PLUS_ONE_PLUS_ONE, 2])
	assert_eq(_presenter.snapshot().look_of(bear).power_toughness_texts(), ["4", "/", "4"])
	var turn: int = _presenter.snapshot().view.game_turn
	_pass_until(func() -> bool: return _presenter.snapshot().view.game_turn > turn)
	assert_eq((_screen.face_of(bear) as BattlefieldFace).counter_chip().amount, 2, "Counters do not wear off.")


func _open(setup: MmEncounterSetup, agent: MmAgent = DefaultAnswerAgent.new()) -> void:
	_screen = EncounterScreen.new()
	_screen.starts_itself = false
	add_child_autofree(_screen)
	_screen.size = SCREEN
	# Not at the corner of the window, so a place worked out from the wrong corner shows.
	_screen.position = Vector2(30, 20)
	_screen.face_motion().seconds = MOVE
	_presenter = EncounterPresenter.new(setup, agent)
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


## The Hero's deck cycles through [param cards]; the Villain, who fights, has free Ogres.
func _open_combat(cards: Array[MmCardDefinition]) -> void:
	var deck: Array[MmCardDefinition] = []
	for index: int in 40:
		deck.append(cards[index % cards.size()])
	var ogre: MmCardDefinition = Scenario.creature("Ogre", 2, 2, [], Scenario.mana_cost(0))
	_open(Scenario.setup_with(deck, Scenario.copies(ogre, 40)), CombatAgent.new())


func _bear() -> MmCardDefinition:
	return Scenario.creature("Bear", 2, 2, [], Scenario.mana_cost(0))


## Lets every move finish.
func _settle() -> void:
	Drive.advance(_screen, MOVE * 1.5)


## Where the middle of [param face] is drawn, in the screen's coordinates.
func _middle(face: Control) -> Vector2:
	return face.get_global_transform() * (face.size / 2.0) - _screen.global_position


func _cast(card_name: String) -> void:
	_act(CastSpellAction, card_name)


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


## Aims the spell being cast at Game Object [param object_id].
func _target(object_id: int) -> void:
	var target: ChooseTargetDecision = _presenter.snapshot().decision as ChooseTargetDecision
	for index: int in target.candidates.size():
		if target.candidates[index].is_object() and target.candidates[index].id == object_id:
			assert_eq(_presenter.answer(index), "")
			_presenter.wait_until_idle()
			return
	fail_test("Nothing can target %d." % object_id)


## Passes until the stack is empty.
func _resolve() -> void:
	for attempt: int in 10:
		if _presenter.snapshot().view.stack.is_empty():
			return
		_presenter.pass_priority()
		_presenter.wait_until_idle()


func _click(object_id: int) -> void:
	_screen.click_catcher(object_id).clicked.emit()


func _cast_creatures(count: int) -> void:
	for cast: int in count:
		_cast("Bear")
		_resolve()


## The Hero has [param count] creatures and is asked which of them attack.
func _reach_attackers(count: int) -> void:
	_cast_creatures(count)
	_pass_until(func() -> bool:
		var attackers: DeclareAttackersDecision = _presenter.snapshot().decision as DeclareAttackersDecision
		return attackers != null and attackers.candidate_ids.size() == count)


## Passes, declaring no attackers or blockers, until [param is_there] says to stop.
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
		elif decision is DivideCombatDamageDecision:
			_presenter.answer(CombatSelection.default_split(decision as DivideCombatDamageDecision))
		else:
			_presenter.answer([])
		_presenter.wait_until_idle()
	fail_test("Never got there.")
