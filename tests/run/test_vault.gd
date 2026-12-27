extends GutTest
## The Vault (milestone 32, game ADR 0133): a won run pays all the gold still held into it, the
## last Boss's Spoils included, whether it is won by the fifth Boss or with End Run. A run lost,
## abandoned or replaced pays nothing, nor does a debug run, and a run pays in once.

const FOLDER: String = "user://test_vault/"
const SAVE: String = FOLDER + "run.json"
const LOGS: String = FOLDER + "logs/"
const PROFILE: String = FOLDER + "profile.json"
const KITTY_KEEP: String = "res://content/stages/kitty_keep.tres"
## What an earlier run left in the Vault.
const HELD_BEFORE: int = 1000

## A run saved on the Spoils of the Boss of each Tier asked for so far. Walking there takes a
## second or two, so each is walked once.
var _on_spoils: Dictionary[int, Dictionary] = {}


func before_each() -> void:
	RunFlow.clear()
	DirAccess.make_dir_recursive_absolute(LOGS)
	RunFlow.use_storage(SAVE, LOGS, PROFILE)
	Profile.load_from(PROFILE).pay_in(HELD_BEFORE, "an_earlier_run.jsonl")


func after_each() -> void:
	RunFlow.clear()
	RunFlow.use_storage("", "")
	DirAccess.remove_absolute(PROFILE + ".writing")
	for folder: String in [LOGS, FOLDER]:
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + file)
		DirAccess.remove_absolute(folder)


## VA1: closing the fifth Boss's Spoils adds all the gold held, those Spoils included, to what
## the Vault had.
func test_the_fifth_bosss_spoils_closed_pay_the_gold_held_into_the_vault() -> void:
	var run: Run = _met_the_boss_at(Run.LAST_TIER)
	var before_the_boss: int = run.gold
	RunFlow.finish_encounter(true)
	assert_eq(_vault(), HELD_BEFORE, "Nothing is paid in until the Spoils are closed.")

	assert_eq(RunFlow.finish_spoils(), RunFlow.Screen.RUN_WON)

	assert_gt(run.last_spoils.gold, 0)
	assert_eq(_vault(), HELD_BEFORE + before_the_boss + run.last_spoils.gold)
	assert_false(SavedRun.exists(SAVE))


## VA2: End Run does the same.
func test_end_run_pays_the_gold_held_into_the_vault() -> void:
	var run: Run = _on_the_spoils_at(1)

	assert_eq(RunFlow.choose_end_run(), RunFlow.Screen.RUN_WON)

	assert_gt(run.gold, Run.STARTING_GOLD)
	assert_eq(_vault(), HELD_BEFORE + run.gold)
	assert_false(SavedRun.exists(SAVE))


## Going on with Next Stage pays nothing in.
func test_next_stage_pays_nothing_in() -> void:
	_on_the_spoils_at(1)

	RunFlow.choose_next_stage()

	assert_eq(_vault(), HELD_BEFORE)


## VA3: a lost run pays nothing in.
func test_a_lost_run_pays_nothing_in() -> void:
	var run: Run = _met_the_boss_at(1)
	run.hearts = 1

	assert_eq(RunFlow.finish_encounter(false), RunFlow.Screen.RUN_LOST)

	assert_eq(_vault(), HELD_BEFORE)
	assert_eq(RunFlow.vault_after_win, 0)


## VA3: a run abandoned pays nothing in, even on the fifth Boss's Spoils.
func test_an_abandoned_run_pays_nothing_in() -> void:
	for tier: int in [1, Run.LAST_TIER]:
		_on_the_spoils_at(tier)

		RunFlow.abandon()

		assert_eq(_vault(), HELD_BEFORE)


## VA3: a run left on the fifth Boss's Spoils and replaced by a new one pays nothing in.
func test_a_replaced_run_pays_nothing_in() -> void:
	_on_the_spoils_at(Run.LAST_TIER)
	RunFlow.quit()

	RunFlow.start(Run.begin(8, ContentHeroes.urza()))

	assert_eq(_vault(), HELD_BEFORE)


## VA4: the Vault survives the game closing, and a new run still begins with its own 200 gold.
func test_the_vault_is_kept_and_a_new_run_begins_with_its_own_gold() -> void:
	var won: Run = _on_the_spoils_at(1)
	RunFlow.choose_end_run()
	RunFlow.finish_run_won()
	RunFlow.use_storage("", "")
	RunFlow.use_storage(SAVE, LOGS, PROFILE)

	RunFlow.start(Run.begin(8, ContentHeroes.urza()))

	assert_eq(RunFlow.run.gold, 200)
	assert_eq(_vault(), HELD_BEFORE + won.gold)


## VA5: a run that paid in, its save left behind by a game that closed as it ended, is taken up
## and won again: it pays nothing more, and its save goes.
func test_a_run_that_paid_in_and_is_won_again_pays_nothing_more() -> void:
	var run: Run = _on_the_spoils_at(1)
	var left: Dictionary = SavedRun.read(SAVE)
	RunFlow.choose_end_run()
	RunFlow.finish_run_won()
	SavedRun.write(left, SAVE)

	RunFlow.continue_run(SavedRun.read(SAVE))
	assert_eq(RunFlow.choose_end_run(), RunFlow.Screen.RUN_WON)

	assert_eq(_vault(), HELD_BEFORE + run.gold)
	assert_eq(RunFlow.vault_after_win, HELD_BEFORE + run.gold)
	assert_false(SavedRun.exists(SAVE))


## A run that paid in, its save left behind, may go on with Next Stage instead: won at last, it
## pays what it holds beyond what it paid, so nothing is paid twice or lost.
func test_a_run_that_paid_in_and_goes_on_pays_the_rest_when_it_is_won() -> void:
	var run: Run = _on_the_spoils_at(1)
	RunFlow.choose_end_run()
	RunFlow.finish_run_won()
	assert_eq(_vault(), HELD_BEFORE + run.gold)

	run = _on_the_spoils_at(1)
	RunFlow.choose_next_stage()
	_walk_to_the_boss(run)
	RunFlow.arrive()
	RunFlow.finish_encounter(true)
	RunFlow.choose_end_run()

	assert_gt(run.gold, _on_spoils[1]["run"]["gold"])
	assert_eq(_vault(), HELD_BEFORE + run.gold)


## VA5: when the payment cannot be written the save is kept, and the run, taken up again and won
## again, pays in then. Its Run Log ends once.
func test_a_run_whose_payment_cannot_be_written_is_kept_to_try_again() -> void:
	for tier: int in [1, Run.LAST_TIER]:
		var before: int = _vault()
		var run: Run = _on_the_spoils_at(tier)
		DirAccess.make_dir_absolute(PROFILE + ".writing")

		assert_eq(_win(tier), RunFlow.Screen.RUN_WON)

		assert_eq(_vault(), before)
		assert_eq(RunFlow.vault_after_win, 0)
		assert_true(SavedRun.exists(SAVE))
		RunFlow.finish_run_won()
		DirAccess.remove_absolute(PROFILE + ".writing")
		assert_eq(RunFlow.continue_run(SavedRun.read(SAVE)), RunFlow.Screen.SPOILS)
		_win(tier)
		assert_eq(_vault(), before + run.gold)
		assert_false(SavedRun.exists(SAVE))
		var kinds: Array[String] = []
		for line: Dictionary in RunLog.read(run.run_log.path):
			kinds.append(line["kind"])
		assert_eq(kinds.count("run_ended"), 1)
		assert_eq(kinds.count("after_boss"), 1 if tier == 1 else 0)
		RunFlow.finish_run_won()


## VA6: a debug run pays nothing in, nor after it is quit and continued.
func test_a_debug_run_pays_nothing_in() -> void:
	for is_continued: bool in [false, true]:
		var run: Run = Run.debug(5, load(KITTY_KEEP) as StageDefinition)
		RunFlow.start(run)
		RunFlow.finish_intro()
		_walk_to_the_boss(run)
		RunFlow.arrive()
		RunFlow.finish_encounter(true)
		if is_continued:
			RunFlow.quit()
			RunFlow.continue_run(SavedRun.read(SAVE))
		assert_gt(RunFlow.run.gold, 0)

		RunFlow.choose_end_run()

		assert_eq(_vault(), HELD_BEFORE)
		assert_eq(RunFlow.vault_after_win, 0)
		assert_false(SavedRun.exists(SAVE), "A debug run still ends.")


## VA7: a run saved before the Vault, which does not say whether it is a debug run, pays in when
## it is won; one that holds the Playtest Bolt, as every debug run does, does not.
func test_a_run_saved_before_the_vault_pays_in() -> void:
	var run: Run = _on_the_spoils_at(1)
	RunFlow.quit()
	var normal: Dictionary = SavedRun.read(SAVE)
	normal["run"].erase("is_debug")
	assert_eq(int(normal["format"]), 5)

	RunFlow.continue_run(normal)
	RunFlow.choose_end_run()

	assert_eq(_vault(), HELD_BEFORE + run.gold)
	var debug: Dictionary = Run.debug(5).to_data()
	debug.erase("is_debug")
	assert_true(Run.from_data(JSON.parse_string(JSON.stringify(debug))).is_debug)


## A run won with no gold left ends with nothing to pay, its save gone.
func test_a_run_won_with_no_gold_pays_nothing_and_ends() -> void:
	var run: Run = _on_the_spoils_at(1)
	run.gold = 0

	RunFlow.choose_end_run()

	assert_eq(_vault(), HELD_BEFORE)
	assert_eq(RunFlow.vault_after_win, 0)
	assert_false(SavedRun.exists(SAVE))


func _vault() -> int:
	return Profile.load_from(PROFILE).vault()


## Wins the run on the Spoils of the Boss of [param tier].
func _win(tier: int) -> RunFlow.Screen:
	return RunFlow.finish_spoils() if tier == Run.LAST_TIER else RunFlow.choose_end_run()


## A run in RunFlow that has beaten the Boss of [param tier], continued on that Boss's Spoils.
## At Tier 1 no other Stage is Ready, so its Spoils ask whether to go on.
func _on_the_spoils_at(tier: int) -> Run:
	if not _on_spoils.has(tier):
		_met_the_boss_at(tier)
		RunFlow.finish_encounter(true)
		_on_spoils[tier] = RunFlow.last_save()
	SavedRun.write(_on_spoils[tier], SAVE)
	assert_eq(RunFlow.continue_run(SavedRun.read(SAVE)), RunFlow.Screen.SPOILS)
	return RunFlow.run


## A new run in RunFlow, its two Packs taken, playing the Boss of [param tier]. Each Tier's has
## a Run Seed of its own, so that no two of them share a Run Log's name.
func _met_the_boss_at(tier: int) -> Run:
	var ready: Array[StageDefinition] = [load(KITTY_KEEP) as StageDefinition]
	var run: Run = Run.begin(4 + tier, ContentHeroes.urza(), ready)
	RunFlow.start(run)
	RunFlow.take_pack(0)
	RunFlow.take_pack(0)
	RunFlow.finish_editing()
	RunFlow.finish_intro()
	_walk_to_the_boss(run)
	while run.stage_visit.tier < tier:
		run.record_encounter(true)
		run.go_on_to_next_stage()
		_walk_to_the_boss(run)
	RunFlow.arrive()
	RunFlow.begin_encounter()
	return run


func _walk_to_the_boss(run: Run) -> void:
	while run.stage_visit.node().kind != StageMap.Kind.BOSS:
		if run.stage_visit.must_play():
			run.record_encounter(true)
		if run.stage_visit.must_take():
			run.take_from_trove(0)
		if run.stage_visit.must_answer():
			run.answer_in_passing()
		run.move_to(run.stage_visit.choices()[0])
