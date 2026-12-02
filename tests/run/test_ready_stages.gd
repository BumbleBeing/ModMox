extends GutTest
## Kitty Keep alone (milestone 29, ADR 0116): a run draws only Ready Stages, each Tier's
## rolled among that Tier's Ready Stages of colors not yet played. When the next Tier has
## none, the run asks: Next Stage draws evenly among every Ready Stage, the one just beaten
## among them, and plays it at the run's next Tier; End Run wins the run there. A Stage played
## at a Tier other than its own brings its own Villains, but everything else it gives is the
## run's Tier's. A test may name the Stages that are Ready for its run.

const KITTY_KEEP: String = "res://content/stages/kitty_keep.tres"
const BLUE_1: String = "res://content/stages/placeholder_blue.tres"
const RED_1: String = "res://content/stages/placeholder_red.tres"
const WHITE_2: String = "res://content/stages/placeholder_white_tier_2.tres"
const BLUE_2: String = "res://content/stages/placeholder_blue_tier_2.tres"
const RED_3: String = "res://content/stages/placeholder_red_tier_3.tres"
const FOLDER: String = "user://test_ready_stages/"
const SAVE: String = FOLDER + "run.json"
const LOGS: String = FOLDER + "logs/"


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(LOGS)
	RunFlow.clear()


func after_each() -> void:
	RunFlow.clear()
	RunFlow.use_storage("", "")
	RunFlow.remembers_saves = false
	for folder: String in [LOGS, FOLDER]:
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + file)
		DirAccess.remove_absolute(folder)


## K1: Kitty Keep is Ready and every placeholder Stage is not.
func test_kitty_keep_is_ready_and_no_placeholder_stage_is() -> void:
	var ready: Array[String] = []
	for stage: StageDefinition in ContentStages.ready():
		ready.append(stage.resource_path)

	assert_true(_stage(KITTY_KEEP).is_ready)
	assert_has(ready, KITTY_KEEP)
	for stage: StageDefinition in ContentStages.all():
		if stage.resource_path.get_file().begins_with("placeholder_"):
			assert_false(stage.is_ready, "%s is a placeholder." % stage.resource_path.get_file())
			assert_does_not_have(ready, stage.resource_path)


## K1: a new run begins in a Ready Stage: in the demo, Kitty Keep.
func test_a_new_run_begins_in_kitty_keep() -> void:
	var run: Run = Run.begin(21, ContentHeroes.urza())

	assert_eq(run.stage_visit.stage.resource_path, KITTY_KEEP)
	assert_eq(run.stage_visit.tier, 1)


## K2: each Tier's Stage is rolled only among that Tier's Ready Stages.
func test_each_tiers_stage_is_rolled_only_among_its_ready_stages() -> void:
	var ready: Array[StageDefinition] = [_stage(KITTY_KEEP), _stage(BLUE_1), _stage(BLUE_2)]
	var first: Dictionary[String, bool] = {}
	for run_seed: int in range(1, 13):
		var run: Run = Run.debug(run_seed, null, 1, ready)
		first[run.stage_visit.stage.resource_path] = true
		_beat_the_stage(run)

		if run.stage_visit.stage.resource_path == BLUE_1:
			assert_true(run.asks_whether_to_go_on(), "Blue was played, so no Tier 2 Stage is left.")
		else:
			assert_false(run.asks_whether_to_go_on())
			run.enter_next_stage()
			assert_eq(run.stage_visit.stage.resource_path, BLUE_2)

	assert_eq(first.keys().size(), 2, "Both Ready Tier 1 Stages come up, and nothing else.")
	assert_true(first.has(KITTY_KEEP) and first.has(BLUE_1))


## K2: a Ready Stage of a color already played is never rolled.
func test_a_ready_stage_of_a_color_already_played_is_never_rolled() -> void:
	var ready: Array[StageDefinition] = [_stage(KITTY_KEEP), _stage(WHITE_2), _stage(BLUE_2)]
	for run_seed: int in range(1, 9):
		var run: Run = Run.debug(run_seed, null, 1, ready)
		_beat_the_stage(run)

		run.enter_next_stage()

		assert_eq(run.stage_visit.stage.resource_path, BLUE_2, "White was played at Tier 1.")


## K3: a Ready Stage of an unplayed color at the next Tier is entered with no question, and
## with none the run asks.
func test_a_ready_stage_ahead_is_entered_unasked_and_with_none_the_run_asks() -> void:
	var ready: Array[StageDefinition] = [_stage(KITTY_KEEP), _stage(BLUE_2)]
	var run: Run = Run.debug(3, null, 1, ready)
	_beat_the_stage(run)

	assert_false(run.asks_whether_to_go_on())
	run.enter_next_stage()
	assert_eq(run.stage_visit.stage.resource_path, BLUE_2)
	assert_eq(run.stage_visit.tier, 2)
	_beat_the_stage(run)

	assert_true(run.asks_whether_to_go_on())


## K3: with Kitty Keep alone, the run asks after every Boss but the fifth.
func test_with_kitty_keep_alone_the_run_asks_after_every_boss_but_the_fifth() -> void:
	var run: Run = Run.debug(3)
	for tier: int in range(1, Villain.TIERS):
		assert_false(run.asks_whether_to_go_on(), "Nothing is asked before the Boss.")
		_beat_the_stage(run)
		assert_true(run.asks_whether_to_go_on(), "The run asks after the Tier %d Boss." % tier)
		run.go_on_to_next_stage()
		assert_eq(run.stage_visit.tier, tier + 1)

	_beat_the_stage(run)

	assert_false(run.asks_whether_to_go_on())


## K4: Next Stage draws among every Ready Stage, of any Tier and any color, the one just
## beaten among them, and plays it at the run's next Tier.
func test_next_stage_draws_among_every_ready_stage_the_one_just_beaten_among_them() -> void:
	var ready: Array[StageDefinition] = [_stage(KITTY_KEEP), _stage(RED_3)]
	var drawn: Dictionary[String, bool] = {}
	for run_seed: int in range(1, 25):
		var run: Run = Run.debug(run_seed, null, 1, ready)
		_beat_the_stage(run)
		assert_true(run.asks_whether_to_go_on(), "No Ready Stage is at Tier 2.")

		run.go_on_to_next_stage()

		drawn[run.stage_visit.stage.resource_path] = true
		assert_eq(run.stage_visit.tier, 2)

	assert_true(drawn.has(KITTY_KEEP), "The Stage just beaten is drawn too.")
	assert_true(drawn.has(RED_3), "A Ready Stage of another Tier is drawn too.")


## K4: the same Run Seed and choices draw the same Stages.
func test_the_same_run_seed_and_choices_draw_the_same_next_stages() -> void:
	var ready: Array[StageDefinition] = [_stage(KITTY_KEEP), _stage(BLUE_1), _stage(RED_3)]

	assert_eq(_walk_on(9, ready), _walk_on(9, ready))


## K5: Next Stage enters the drawn Stage on a fresh map's Start Node, its Boss rolled again,
## the Hearts not refilled and everything held carried unchanged.
func test_next_stage_enters_a_fresh_map_carrying_everything_held() -> void:
	var run: Run = Run.debug(4)
	_beat_the_stage(run)
	run.hearts = 2
	run.gold = 77
	run.held_armor.put_on(run.held_armor.kinds()[0])
	var beaten: StageVisit = run.stage_visit
	var held: Dictionary = _held(run)

	run.go_on_to_next_stage()

	assert_ne(run.stage_visit, beaten)
	assert_ne(run.stage_visit.map, beaten.map)
	assert_eq(run.stage_visit.tier, 2)
	assert_eq(run.stage_visit.node().kind, StageMap.Kind.START)
	assert_false(run.is_stage_beaten())
	assert_has(run.stage_visit.stage.bosses, run.stage_visit.boss)
	assert_eq(run.stages_beaten(), [beaten] as Array[StageVisit])
	assert_eq(run.hearts, 2, "Hearts never refill.")
	assert_eq(_held(run), held)


## K5: the Boss of the Stage drawn is rolled again.
func test_the_boss_of_the_stage_drawn_is_rolled_again() -> void:
	var changed: bool = false
	for run_seed: int in range(1, 13):
		var run: Run = Run.debug(run_seed)
		var first: Villain = run.stage_visit.boss
		_beat_the_stage(run)

		run.go_on_to_next_stage()

		changed = changed or run.stage_visit.boss != first
	assert_true(changed, "Some run meets another of Kitty Keep's Bosses the second time.")


## K6: Kitty Keep at the run's Tier 3 brings its own Villains, their decks unchanged, but its
## Spoils are rolled for Tier 3, and the run says Tier 3.
func test_a_stage_played_at_a_later_tier_brings_its_own_villains_and_tier_three_spoils() -> void:
	var run: Run = Run.debug(8, null, 3)
	var kitty_keep: StageDefinition = _stage(KITTY_KEEP)
	assert_eq(run.stage_visit.stage, kitty_keep)
	assert_eq(run.stage_visit.tier, 3)
	_move_to_an_encounter(run)
	var rank: StageMap.Kind = run.stage_visit.node().kind
	var villain: Villain = run.stage_visit.meeting
	var scale: float = 1.0 + SpoilsRoll.GOLD_PER_TIER * 2
	var gold: int = run.gold

	var request: EncounterRequest = EncounterRequest.for_run(run)
	run.record_encounter(true)

	assert_has(kitty_keep.villains_for(rank), villain)
	assert_eq(_deck_names(request.villain_setup), _deck_names(villain.setup_for_tier(kitty_keep.tier)),
			"The Villain plays the deck it plays at its Stage's own Tier.")
	assert_between(run.gold - gold, roundi(SpoilsRoll.GOLD[rank].x * scale), roundi(SpoilsRoll.GOLD[rank].y * scale))


## K6: a Store and a Workshop in Kitty Keep at the run's Tier 3 are stocked at Tier 3.
func test_a_stage_played_at_a_later_tier_stocks_its_shops_at_the_runs_tier() -> void:
	var differs_from_tier_one: bool = false
	for run_seed: int in range(8, 12):
		for kind: StageMap.Kind in [StageMap.Kind.STORE, StageMap.Kind.WORKSHOP]:
			var run: Run = Run.debug(run_seed, null, 3)
			var random: Dictionary = run.to_data()["random"]
			var shop: int = _choice_of_kind(run, kind)
			assert_ne(shop, -1, "A %s is a step from the Start Node." % StageMap.Kind.keys()[kind])

			run.move_to(shop)

			var stocked: Array[String] = _good_names(run.store_stock().goods() if kind == StageMap.Kind.STORE
					else run.workshop_stock().goods())
			assert_eq(stocked, _stock_at(run.run_seed, random, kind, 3))
			differs_from_tier_one = differs_from_tier_one or stocked != _stock_at(run.run_seed, random, kind, 1)
	assert_true(differs_from_tier_one, "The Tier makes a difference to what is stocked.")


## K7: End Run wins the run, which knows the Stages played, fewer than five.
func test_end_run_wins_the_run_with_the_stages_played_so_far() -> void:
	var run: Run = Run.debug(5)
	_beat_the_stage(run)
	run.go_on_to_next_stage()
	_beat_the_stage(run)

	run.end_run()

	assert_true(run.is_won())
	assert_false(run.is_lost())
	assert_eq(run.stages_played().size(), 2)
	assert_eq(run.stage_visit.tier, 2)


## K7 and K10: End Run opens Run Won; the Run Log says so, with its options, and ends "won",
## and the save is deleted.
func test_end_run_opens_run_won_logs_the_choice_and_deletes_the_save() -> void:
	RunFlow.use_storage(SAVE, LOGS)
	var run: Run = _at_the_beaten_boss(5)
	assert_true(FileAccess.file_exists(SAVE))
	assert_true(RunFlow.asks_whether_to_go_on())

	assert_eq(RunFlow.choose_end_run(), RunFlow.Screen.RUN_WON)

	assert_true(run.is_won())
	assert_eq(RunFlow.run, run, "Run Won reads the run.")
	assert_false(FileAccess.file_exists(SAVE))
	var lines: Array[Dictionary] = RunLog.read(run.run_log.path)
	assert_eq(lines[-1]["kind"], "run_ended")
	assert_eq(lines[-1]["how"], "won")
	assert_eq(lines[-2]["kind"], "after_boss")
	assert_eq(lines[-2]["choice"], "end_run")
	assert_eq(lines[-2]["options"], ["next_stage", "end_run"])


## K10: Next Stage is logged with its options, and opens the drawn Stage's Stage Intro.
func test_next_stage_logs_the_choice_and_opens_the_stage_intro() -> void:
	RunFlow.use_storage("", LOGS)
	var run: Run = _at_the_beaten_boss(5)

	assert_eq(RunFlow.choose_next_stage(), RunFlow.Screen.STAGE_INTRO)

	assert_eq(run.stage_visit.tier, 2)
	assert_false(RunFlow.asks_whether_to_go_on())
	var lines: Array[Dictionary] = RunLog.read(run.run_log.path)
	assert_eq(lines[-1]["kind"], "after_boss")
	assert_eq(lines[-1]["choice"], "next_stage")
	assert_eq(RunFlow.finish_intro(), RunFlow.Screen.STAGE_MAP)


## K8: the fifth Boss wins the run with no question.
func test_the_fifth_boss_wins_the_run_with_no_question() -> void:
	var run: Run = Run.debug(6, null, Run.LAST_TIER)
	_beat_the_stage(run)

	assert_false(run.asks_whether_to_go_on())
	assert_true(run.is_won())


## K9: a run quit on a Spoils screen whose Continue asks reopens there on Continue, and asks
## again.
func test_a_run_quit_on_spoils_that_ask_reopens_there_and_asks_again() -> void:
	RunFlow.remembers_saves = true
	_at_the_beaten_boss(5)

	assert_eq(RunFlow.quit(), RunFlow.Screen.MENU)
	assert_eq(RunFlow.continue_run(RunFlow.last_save()), RunFlow.Screen.SPOILS)

	assert_true(RunFlow.asks_whether_to_go_on())


## K9: a run gone on with Next Stage saves and loads its Tier and its Stages played, one
## played twice among them.
func test_a_run_gone_on_saves_and_loads_its_tier_and_stages_played() -> void:
	var run: Run = Run.debug(5)
	_beat_the_stage(run)
	run.go_on_to_next_stage()
	_beat_the_stage(run)
	run.go_on_to_next_stage()

	var loaded: Run = Run.from_data(JSON.parse_string(JSON.stringify(run.to_data())))

	assert_eq(loaded.stage_visit.tier, 3)
	var tiers: Array[int] = []
	var stages: Array[String] = []
	for visit: StageVisit in loaded.stages_played():
		tiers.append(visit.tier)
		stages.append(visit.stage.resource_path)
	assert_eq(tiers, [1, 2, 3] as Array[int])
	assert_eq(stages, [KITTY_KEEP, KITTY_KEEP, KITTY_KEEP] as Array[String])
	assert_false(loaded.asks_whether_to_go_on())


## K11: a debug run may begin in any Tier 1 Stage, Ready or not, but every later Stage, the
## walk to the Tier asked for included, is drawn as a real run's is.
func test_a_debug_run_begins_anywhere_but_draws_the_rest_as_a_real_run() -> void:
	var run: Run = Run.debug(7, _stage(RED_1), 3)

	var played: Array[StageVisit] = run.stages_played()
	assert_eq(played[0].stage.resource_path, RED_1)
	assert_eq(played.size(), 3)
	for visit: StageVisit in played.slice(1):
		assert_true(visit.stage.is_ready, "%s was drawn among the Ready Stages." % visit.stage.name)
	assert_eq(run.stage_visit.tier, 3)


func _stage(path: String) -> StageDefinition:
	return load(path) as StageDefinition


## A debug run of [param run_seed] in RunFlow, walked to its Boss and won: the Spoils screen.
func _at_the_beaten_boss(run_seed: int) -> Run:
	var run: Run = Run.debug(run_seed)
	RunFlow.start(run)
	RunFlow.finish_intro()
	while run.stage_visit.node().kind != StageMap.Kind.BOSS:
		if run.stage_visit.must_play():
			run.record_encounter(true)
		else:
			if run.stage_visit.must_take():
				run.take_from_trove(0)
			run.move_to(run.stage_visit.choices()[0])
	RunFlow.arrive()
	assert_eq(RunFlow.finish_encounter(true), RunFlow.Screen.SPOILS)
	return run


## The Stages and Bosses of a run of [param run_seed] over [param ready], going on after
## every Boss but the fifth.
func _walk_on(run_seed: int, ready: Array[StageDefinition]) -> Array[String]:
	var run: Run = Run.debug(run_seed, null, 1, ready)
	_beat_the_stage(run)
	while not run.is_won():
		if run.asks_whether_to_go_on():
			run.go_on_to_next_stage()
		else:
			run.enter_next_stage()
		_beat_the_stage(run)
	var walked: Array[String] = []
	for visit: StageVisit in run.stages_played():
		walked.append("%s %d %s" % [visit.stage.name, visit.tier, visit.boss.name])
	return walked


## Walks the Stage being walked to its Boss and beats it, winning every encounter on the way.
func _beat_the_stage(run: Run) -> void:
	while not run.is_stage_beaten():
		if run.stage_visit.must_play():
			run.record_encounter(true)
		else:
			if run.stage_visit.must_take():
				run.take_from_trove(0)
			run.move_to(run.stage_visit.choices()[0])


func _move_to_an_encounter(run: Run) -> void:
	while not run.stage_visit.must_play():
		if run.stage_visit.must_take():
			run.take_from_trove(0)
		run.move_to(run.stage_visit.choices()[0])


## The Node of [param kind] the Hero may move to next, or -1.
func _choice_of_kind(run: Run, kind: StageMap.Kind) -> int:
	for id: int in run.stage_visit.choices():
		if run.stage_visit.map.nodes[id].kind == kind:
			return id
	return -1


## What a shop of [param kind] at [param tier] stocks, rolled from a run of [param run_seed]
## whose random streams stand at [param random].
func _stock_at(run_seed: int, random: Dictionary, kind: StageMap.Kind, tier: int) -> Array[String]:
	var streams: RunRandom = RunRandom.new(run_seed)
	streams.restore(random)
	if kind == StageMap.Kind.STORE:
		return _good_names(StoreStock.of_content(tier, streams).goods())
	return _good_names(WorkshopStock.of_content(tier, streams).goods())


func _good_names(goods: Array[StoreGood]) -> Array[String]:
	var names: Array[String] = []
	for good: StoreGood in goods:
		names.append(good.name())
	return names


func _deck_names(setup: MmPlayerSetup) -> Array[String]:
	var names: Array[String] = []
	for card: MmRunCard in setup.deck:
		names.append(card.base.name)
	return names


## Everything [param run] holds that goes from Stage to Stage, as plain data.
func _held(run: Run) -> Dictionary:
	var data: Dictionary = run.to_data()
	var held: Dictionary = {}
	for key: String in ["gold", "collection", "deckbox", "held_mods", "held_armor", "held_potions", "emblems"]:
		held[key] = data[key]
	return held
