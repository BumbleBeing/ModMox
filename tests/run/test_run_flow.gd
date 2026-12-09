extends GutTest
## How a run moves between screens (milestones 16 and 17): the Stage Intro first, with no
## visit to the Deckbox (milestone 22), the Stage Map, the Deckbox before each encounter met
## there, the encounter,
## and back to the Stage Map, through the Spoils screen after a win (milestone 18); the Boss
## again after losing to it. A beaten Boss's Spoils lead to the next Tier's Stage Intro, and
## the fifth Boss's to Run Won and the main menu (milestone 29: no run leads to the Credits);
## the last Heart lost leads to Run Lost and the main menu (milestone 19).


func before_each() -> void:
	RunFlow.clear()


func after_each() -> void:
	RunFlow.clear()


## T11, amended in milestone 22 (ADR 0037): a debug run opens on the Stage Intro, with no
## visit to the Deckbox, then the Stage Map. A run Begin Run began opens on Choose your Packs
## first (game ADR 0124, test_new_run.gd).
func test_a_run_opens_on_the_stage_intro_then_the_stage_map() -> void:
	var run: Run = Run.debug(4)

	assert_eq(RunFlow.start(run), RunFlow.Screen.STAGE_INTRO)
	assert_eq(RunFlow.run, run)
	assert_null(RunFlow.villain)
	assert_eq(RunFlow.finish_intro(), RunFlow.Screen.STAGE_MAP)
	assert_eq(RunFlow.back_from_deckbox, RunFlow.Screen.STAGE_MAP)


func test_the_deckbox_opened_from_the_stage_map_has_close_and_leads_back_to_it() -> void:
	RunFlow.start(Run.debug(4))
	RunFlow.finish_intro()

	assert_eq(RunFlow.open_deckbox(), RunFlow.Screen.DECKBOX)
	assert_null(RunFlow.villain)
	assert_eq(RunFlow.back_from_deckbox, RunFlow.Screen.STAGE_MAP)


func test_arriving_at_an_encounter_opens_the_deckbox_against_its_villain() -> void:
	var run: Run = _on_the_map()
	_move_to_an_encounter(run)

	assert_eq(RunFlow.arrive(), RunFlow.Screen.DECKBOX)
	assert_eq(RunFlow.villain, run.stage_visit.meeting)


## Milestone 24: arriving at a Store opens the Store (SR10).
func test_arriving_at_a_store_opens_the_store() -> void:
	var run: Run = _on_the_map()
	run.move_to(run.stage_visit.choices()[0])

	assert_eq(run.stage_visit.node().kind, StageMap.Kind.STORE)
	assert_eq(RunFlow.arrive(), RunFlow.Screen.STORE)
	assert_null(RunFlow.villain)


## Arriving at a Chaos Node that holds no Dilemma opens nothing (one that holds one opens its
## scene from milestone 27).
func test_arriving_anywhere_else_opens_nothing() -> void:
	var run: Run = _on_the_map()
	run.dilemmas.clear()
	run.move_to(_a_chaos_node_ahead(run))

	assert_eq(run.stage_visit.node().kind, StageMap.Kind.CHAOS)
	assert_eq(RunFlow.arrive(), RunFlow.Screen.NONE)
	assert_null(RunFlow.villain)


func test_after_an_encounter_the_stage_map_opens_again() -> void:
	var run: Run = _on_the_map()
	_move_to_an_encounter(run)
	RunFlow.arrive()

	assert_eq(RunFlow.finish_encounter(false), RunFlow.Screen.STAGE_MAP)
	assert_eq(run.hearts, Run.STARTING_HEARTS - 1)
	assert_null(RunFlow.villain)
	assert_false(run.stage_visit.must_play())


## T10: a won encounter opens the Spoils screen, and the Spoils screen the Stage Map.
func test_winning_an_encounter_opens_the_spoils_then_the_stage_map() -> void:
	var run: Run = _on_the_map()
	_move_to_an_encounter(run)
	RunFlow.arrive()

	assert_eq(RunFlow.finish_encounter(true), RunFlow.Screen.SPOILS)
	assert_not_null(run.last_spoils)
	assert_null(RunFlow.villain)
	assert_eq(RunFlow.finish_spoils(), RunFlow.Screen.STAGE_MAP)
	assert_false(run.stage_visit.must_play())


func test_losing_to_the_boss_opens_the_deckbox_against_it_again() -> void:
	var run: Run = _on_the_map()
	_walk_to_the_boss(run)
	RunFlow.arrive()

	assert_eq(RunFlow.finish_encounter(false), RunFlow.Screen.DECKBOX)
	assert_eq(RunFlow.villain, run.stage_visit.boss)


## T9: a Boss beaten at Tiers 1 to 4 pays its Spoils, whose Continue opens the next Tier's
## Stage Intro and then its Stage Map, on its Start Node.
func test_a_beaten_bosss_spoils_lead_to_the_next_tiers_stage_intro() -> void:
	# Milestone 29: a Ready Stage must stand at Tier 2 for the run to go on unasked.
	var run: Run = Run.debug(4, null, Run.FIRST_TIER, ContentStages.all())
	RunFlow.start(run)
	RunFlow.finish_intro()
	_walk_to_the_boss(run)
	RunFlow.arrive()

	assert_eq(RunFlow.finish_encounter(true), RunFlow.Screen.SPOILS)
	assert_false(RunFlow.asks_whether_to_go_on())
	assert_eq(RunFlow.finish_spoils(), RunFlow.Screen.STAGE_INTRO)
	assert_eq(run.stage_visit.tier, 2)
	assert_eq(RunFlow.finish_intro(), RunFlow.Screen.STAGE_MAP)
	assert_eq(run.stage_visit.node().kind, StageMap.Kind.START)
	assert_eq(RunFlow.back_from_deckbox, RunFlow.Screen.STAGE_MAP)


## T9, amended in milestone 29 (KS5): the fifth Boss's Spoils open Run Won, whose Main Menu
## opens the main menu, not the Credits.
func test_the_fifth_bosss_spoils_lead_to_run_won_and_the_main_menu() -> void:
	var run: Run = Run.debug(4, null, Run.LAST_TIER)
	RunFlow.start(run)
	RunFlow.finish_intro()
	_walk_to_the_boss(run)
	RunFlow.arrive()

	assert_eq(RunFlow.finish_encounter(true), RunFlow.Screen.SPOILS)
	assert_eq(RunFlow.finish_spoils(), RunFlow.Screen.RUN_WON)
	assert_eq(RunFlow.run, run, "Run Won reads the run.")
	assert_eq(RunFlow.finish_run_won(), RunFlow.Screen.MENU)
	assert_null(RunFlow.run)


## T9: losing the last Heart opens Run Lost, whose Main Menu goes there.
func test_losing_the_last_heart_opens_run_lost_then_the_main_menu() -> void:
	var run: Run = _on_the_map()
	run.hearts = 1
	_move_to_an_encounter(run)
	RunFlow.arrive()

	assert_eq(RunFlow.finish_encounter(false), RunFlow.Screen.RUN_LOST)
	assert_eq(RunFlow.run, run, "Run Lost reads the run.")
	assert_null(RunFlow.villain)
	assert_eq(RunFlow.finish_run_lost(), RunFlow.Screen.MENU)
	assert_null(RunFlow.run)


## T9: losing the last Heart to the Boss opens Run Lost, not the Boss again.
func test_losing_the_last_heart_to_the_boss_opens_run_lost() -> void:
	var run: Run = _on_the_map()
	run.hearts = 1
	_walk_to_the_boss(run)
	RunFlow.arrive()

	assert_eq(RunFlow.finish_encounter(false), RunFlow.Screen.RUN_LOST)
	assert_eq(run.fell_to, run.stage_visit.boss)


## The Credits, which only the main menu opens (milestone 29), lead back to the main menu.
func test_the_credits_without_a_run_lead_to_the_main_menu() -> void:
	assert_eq(RunFlow.finish_credits(), RunFlow.Screen.MENU)
	assert_null(RunFlow.run)


func test_leaving_the_deckbuilder_returns_to_the_deckbox() -> void:
	RunFlow.start(Run.debug(4))
	RunFlow.edit(null)
	assert_true(RunFlow.is_editing)
	assert_eq(RunFlow.finish_editing(), RunFlow.Screen.DECKBOX)
	assert_false(RunFlow.is_editing)


func _on_the_map() -> Run:
	var run: Run = Run.debug(4)
	RunFlow.start(run)
	RunFlow.finish_intro()
	return run


func _move_to_an_encounter(run: Run) -> void:
	while not run.stage_visit.must_play():
		if run.stage_visit.must_take():
			run.take_from_trove(0)
		if run.stage_visit.must_answer():
			run.answer_in_passing()
		run.move_to(run.stage_visit.choices()[0])


func _walk_to_the_boss(run: Run) -> void:
	while run.stage_visit.node().kind != StageMap.Kind.BOSS:
		if run.stage_visit.must_play():
			run.record_encounter(true)
		else:
			if run.stage_visit.must_take():
				run.take_from_trove(0)
			if run.stage_visit.must_answer():
				run.answer_in_passing()
			run.move_to(run.stage_visit.choices()[0])


## Walks [param run]'s Hero, recording any encounter on the way as won, until a Chaos Node is
## among the Nodes they may move to, and says which: arriving there opens nothing, now that a
## Store and a Workshop each open their own screen (milestones 24 and 25).
func _a_chaos_node_ahead(run: Run) -> int:
	while run.stage_visit.node().kind != StageMap.Kind.BOSS:
		if run.stage_visit.must_play():
			run.record_encounter(true)
			continue
		for id: int in run.stage_visit.choices():
			if run.stage_visit.map.nodes[id].kind == StageMap.Kind.CHAOS:
				return id
		if run.stage_visit.must_take():
			run.take_from_trove(0)
		if run.stage_visit.must_answer():
			run.answer_in_passing()
		run.move_to(run.stage_visit.choices()[0])
	assert_true(false, "the walk meets a Chaos Node")
	return -1
