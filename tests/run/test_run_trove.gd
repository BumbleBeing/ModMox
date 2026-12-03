extends GutTest
## T1 and T3 to T7 (milestone 26): the Trove in a run. Arriving at a Trove's Node rolls its three
## Items from Content, whether its Elite Encounter was won or lost. Taking one adds it to what
## the Hero holds, an Armor put on at once if its Armor Slot is empty and only held otherwise,
## and the other two are gone. The Hero cannot move on until an Item is taken. The offer is run
## state until then, so a saved run comes back to the same three, and the Run Log replays the
## offer and the take.

const Walk := preload("res://tests/support/trove_walk.gd")
const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const FOLDER: String = "user://test_run_trove/"
const SAVE: String = FOLDER + "run.json"
const LOGS: String = FOLDER + "logs/"


func before_each() -> void:
	RunFlow.clear()


func after_each() -> void:
	RunFlow.clear()
	RunFlow.use_storage("", "")
	if DirAccess.dir_exists_absolute(FOLDER):
		for folder: String in [LOGS, FOLDER]:
			for file: String in DirAccess.get_files_at(folder):
				DirAccess.remove_absolute(folder + file)
			DirAccess.remove_absolute(folder)


## T1: the same Run Seed and choices give the same three Items at a Trove.
func test_the_same_run_seed_and_choices_give_the_same_three_items() -> void:
	var run: Run = _at_a_trove()
	var again: Run = _at_a_trove()

	assert_not_null(run.trove_offer())
	assert_eq(run.trove_offer().items().size(), 3)
	assert_eq(SavedRun.paths_of(run.trove_offer().items()), SavedRun.paths_of(again.trove_offer().items()))


## Away from a Trove there is nothing offered.
func test_there_is_no_offer_away_from_a_trove() -> void:
	var run: Run = Walk.a_run_with_a_trove()

	assert_null(run.trove_offer())
	Walk.to_its_elite(run)
	assert_null(run.trove_offer(), "on its Elite Encounter")


## T3: a Trove offers its Items whether its Elite Encounter was won or lost.
func test_a_trove_offers_its_items_whether_its_elite_was_won_or_lost() -> void:
	var lost: Run = Walk.a_run_with_a_trove()
	Walk.to_its_elite(lost, false)
	var hearts: int = lost.hearts

	lost.move_to(Walk.trove_ahead(lost))

	assert_eq(hearts, Run.STARTING_HEARTS - 1, "the Elite Encounter was lost")
	assert_eq(lost.stage_visit.node().kind, StageMap.Kind.TROVE)
	assert_not_null(lost.trove_offer())
	assert_eq(lost.trove_offer().items().size(), 3)


## T4: taking an Item adds it to what the Hero holds and changes nothing else in the run, and
## the other two are gone.
func test_taking_an_item_adds_it_and_the_other_two_are_gone() -> void:
	for index: int in 3:
		var run: Run = _at_a_trove()
		Walk.offer_one_of_each(run)
		var items: Array[Resource] = run.trove_offer().items()
		var before: Dictionary = _state_of(run)
		var counts: Array[int] = _counts_of(run, items)

		assert_eq(run.take_from_trove(index), "")

		var after: Array[int] = _counts_of(run, items)
		for each: int in 3:
			assert_eq(after[each], counts[each] + (1 if each == index else 0), "Item %d after taking %d" % [each, index])
		assert_null(run.trove_offer(), "the other two are gone")
		var now: Dictionary = _state_of(run)
		for key: String in ["gold", "hearts", "collection", "deckbox", "emblems", "beaten", "last_spoils"]:
			assert_eq(now[key], before[key], key)


## T5: a taken Armor is put on if its Armor Slot is empty.
func test_a_taken_armor_is_put_on_if_its_slot_is_empty() -> void:
	var run: Run = _at_a_trove()
	Walk.offer_one_of_each(run)
	var cuirass: Armor = run.trove_offer().items()[0] as Armor
	assert_null(run.held_armor.worn_in(Armor.Slot.CUIRASS))

	assert_eq(run.take_from_trove(0), "")

	assert_eq(run.held_armor.worn_in(Armor.Slot.CUIRASS), cuirass)


## T5: a taken Armor whose Armor Slot is filled is only held, what was Worn staying Worn.
func test_a_taken_armor_is_only_held_when_its_slot_is_filled() -> void:
	var run: Run = _at_a_trove()
	Walk.offer_one_of_each(run)
	var cuirass: Armor = run.trove_offer().items()[0] as Armor
	var worn: Armor = _another_cuirass(run, cuirass)
	run.held_armor.put_on(worn)
	var held: int = run.held_armor.count_of(cuirass)

	assert_eq(run.take_from_trove(0), "")

	assert_eq(run.held_armor.worn_in(Armor.Slot.CUIRASS), worn)
	assert_eq(run.held_armor.count_of(cuirass), held + 1)


## T6: the Hero cannot move on from a Trove until an Item is taken, and can afterward.
func test_the_hero_cannot_move_on_until_an_item_is_taken() -> void:
	var run: Run = _at_a_trove()
	var onward: Array[int] = run.stage_visit.node().forward

	assert_true(run.stage_visit.must_take())
	assert_true(run.stage_visit.choices().is_empty())
	assert_ne(run.move_to(onward[0]), "")
	assert_eq(run.stage_visit.node().kind, StageMap.Kind.TROVE)

	assert_eq(run.take_from_trove(1), "")

	assert_false(run.stage_visit.must_take())
	assert_eq(run.stage_visit.choices(), onward)
	assert_eq(run.move_to(onward[0]), "")


## A take is refused for an Item the Trove does not offer, and away from a Trove, and changes
## nothing.
func test_a_take_is_refused_for_an_item_not_offered_or_away_from_a_trove() -> void:
	var run: Run = _at_a_trove()
	var before: Dictionary = _state_of(run)

	assert_ne(run.take_from_trove(3), "")
	assert_ne(run.take_from_trove(-1), "")
	assert_eq(_state_of(run), before)
	run.take_from_trove(0)
	var taken: Dictionary = _state_of(run)
	assert_ne(run.take_from_trove(1), "", "once one is taken")
	assert_eq(_state_of(run), taken)


## T7: a run saved on an open Trove comes back with the same three Items, and the Hero still
## cannot move on.
func test_a_run_saved_on_an_open_trove_comes_back_with_the_same_items() -> void:
	var run: Run = _at_a_trove_through_run_flow()
	var items: Array[String] = SavedRun.paths_of(run.trove_offer().items())

	assert_eq(RunFlow.quit(), RunFlow.Screen.MENU)
	assert_eq(RunFlow.continue_run(SavedRun.read(SAVE)), RunFlow.Screen.STAGE_MAP)

	var back: Run = RunFlow.run
	assert_not_null(back.trove_offer())
	assert_eq(SavedRun.paths_of(back.trove_offer().items()), items)
	assert_true(back.stage_visit.choices().is_empty())


## T7: an Item taken is saved at once, the Trove emptied with it.
func test_taking_an_item_saves_the_run_on_the_stage_map() -> void:
	var run: Run = _at_a_trove_through_run_flow()
	var item: Resource = run.trove_offer().items()[2]

	assert_eq(RunFlow.take_from_trove(2), "")

	var saved: SavedRun = SavedRun.from_data(SavedRun.read(SAVE))
	assert_eq(saved.screen, RunFlow.Screen.STAGE_MAP)
	assert_null(saved.run.trove_offer())
	assert_eq(_counts_of(saved.run, [item]), _counts_of(run, [item]))


## Arriving at a Trove opens no Screen of its own: its window opens over the Stage Map.
func test_arriving_at_a_trove_stays_on_the_stage_map() -> void:
	var run: Run = Walk.a_run_with_a_trove()
	RunFlow.start(run)
	RunFlow.finish_intro()
	Walk.to_its_elite(run)
	run.move_to(Walk.trove_ahead(run))

	assert_eq(RunFlow.arrive(), RunFlow.Screen.NONE)


## T7: the Run Log replays the offer and the take.
func test_the_run_log_replays_the_offer_and_the_take() -> void:
	var played: Run = _take_and_go_on()

	var replay: RunReplay = RunReplay.replay(_log())

	assert_eq(replay.reason, "", "The replay holds at every line.")
	assert_eq(replay.line, -1)
	assert_eq(_state_of(replay.run), _state_of(played))


## T7: a take logged from another offer than the Trove's is caught at its line.
func test_a_changed_offer_is_caught_at_its_line() -> void:
	_take_and_go_on()
	var lines: Array[Dictionary] = _log()
	var index: int = _first(lines, "trove_taken")
	assert_ne(index, -1)
	var offered: Array = lines[index]["offered"]
	lines[index]["offered"] = [offered[1], offered[0], offered[2]]

	var replay: RunReplay = RunReplay.replay(lines)

	assert_eq(replay.line, index)
	assert_string_contains(replay.reason, "offered")


## T7: a take logged as an Armor put on that was not, or the other way round, is caught at its
## line.
func test_a_changed_put_on_is_caught_at_its_line() -> void:
	_take_and_go_on()
	var lines: Array[Dictionary] = _log()
	var index: int = _first(lines, "trove_taken")
	lines[index]["put_on"] = not bool(lines[index]["put_on"])

	var replay: RunReplay = RunReplay.replay(lines)

	assert_eq(replay.line, index)


## A debug run walked through RunFlow onto a Trove, its Elite Encounter won.
func _at_a_trove() -> Run:
	var run: Run = Walk.a_run_with_a_trove()
	Walk.to_the_trove(run)
	assert_eq(run.stage_visit.node().kind, StageMap.Kind.TROVE)
	return run


## A debug run, saved to a file and logged, standing on a Trove it has just arrived at.
func _at_a_trove_through_run_flow() -> Run:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	RunFlow.use_storage(SAVE, LOGS)
	var run: Run = Walk.a_run_with_a_trove()
	RunFlow.start(run)
	RunFlow.finish_intro()
	Walk.to_its_elite(run)
	run.move_to(Walk.trove_ahead(run))
	RunFlow.arrive()
	return run


## A debug run walked through RunFlow to a Trove, playing each encounter on the way through the
## engine, its Elite Encounter lost; then it takes the Trove's last Item and walks on a Node.
func _take_and_go_on() -> Run:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	RunFlow.use_storage(SAVE, LOGS)
	var run: Run = Walk.a_run_with_a_trove()
	RunFlow.start(run)
	RunFlow.finish_intro()
	while run.stage_visit.node().kind != StageMap.Kind.TROVE:
		if run.stage_visit.must_play():
			var is_its_elite: bool = run.stage_visit.node().kind == StageMap.Kind.ELITE and Walk.trove_ahead(run) != -1
			_play(run, not is_its_elite)
			if run.last_spoils != null:
				RunFlow.finish_spoils()
			continue
		if run.stage_visit.must_answer():
			assert_eq(run.answer_in_passing(), "")
			RunFlow.finish_dilemma()
			continue
		var next: int = run.stage_visit.choices()[0]
		for id: int in run.stage_visit.choices():
			if run.stage_visit.map.leads_to(id, StageMap.Kind.TROVE):
				next = id
				break
		assert_eq(run.move_to(next), "")
		RunFlow.arrive()
		if run.store_stock() != null or run.workshop_stock() != null:
			RunFlow.leave_shop()
	assert_eq(RunFlow.take_from_trove(2), "")
	assert_eq(run.move_to(run.stage_visit.choices()[0]), "")
	RunFlow.arrive()
	return RunFlow.run


## Plays the encounter the run's Hero is meeting to Game Turn 3, when [param won] has the
## Villain concede, and otherwise the Hero.
func _play(run: Run, won: bool) -> void:
	RunFlow.begin_encounter()
	var request: EncounterRequest = EncounterRequest.for_run(run)
	var setup: MmEncounterSetup = request.setup()
	var engine: MmEngine = MmEngine.start(setup)
	Scenario.play_until_game_turn(engine, 3, true)
	engine.concede(engine.villain() if won else engine.hero())
	RunFlow.finish_encounter(won, EncounterPresenter.record_of(setup, engine.decision_log()))


## How many of each of [param items] [param run] holds.
func _counts_of(run: Run, items: Array) -> Array[int]:
	var counts: Array[int] = []
	for item: Resource in items:
		if item is Mod:
			counts.append(run.held_mods.count_of(item as Mod))
		elif item is Armor:
			counts.append(run.held_armor.count_of(item as Armor))
		else:
			counts.append(run.held_potions.count_of(item as MmCardDefinition))
	return counts


## A Cuirass the run holds other than [param cuirass].
func _another_cuirass(run: Run, cuirass: Armor) -> Armor:
	for armor: Armor in run.held_armor.kinds():
		if armor.slot == Armor.Slot.CUIRASS and armor != cuirass:
			return armor
	assert_true(false, "a debug run holds every Armor in Content")
	return null


func _log() -> Array[Dictionary]:
	var files: PackedStringArray = DirAccess.get_files_at(LOGS)
	assert_eq(files.size(), 1)
	return RunLog.read(LOGS + files[0])


func _first(lines: Array[Dictionary], kind: String) -> int:
	for index: int in lines.size():
		if lines[index]["kind"] == kind:
			return index
	return -1


## Everything [param run] holds but where its log is written.
func _state_of(run: Run) -> Dictionary:
	var data: Dictionary = run.to_data()
	data.erase("run_log")
	return data
