extends GutTest
## Milestone 28: the reports from the Pause Menu of a run's encounter. Report Dumb AI shows
## from the first encounter on; the Run Log sent mid-encounter has its answers so far added
## to the copy, the log on disk untouched, and a Misplay Report sends the encounter's own AI
## Log. The game stays paused on a report's page, and what is typed in its boxes presses no
## Key Binding. Nothing is ever sent: a stand-in takes each post.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const DefaultAnswerAgent := preload("res://addons/modmox_rules/tests/support/default_answer_agent.gd")
const SCREEN: Vector2 = Vector2(1920, 1080)
const FOLDER: String = "user://test_encounter_reports/"
const LOGS: String = FOLDER + "logs/"
const AI_LOGS: String = FOLDER + "ai_logs/"
const BUG_HOOK: String = FOLDER + "bug_report_webhook.txt"
const AI_HOOK: String = FOLDER + "misplay_report_webhook.txt"

var _presenter: EncounterPresenter
var _screen: EncounterScreen
var _posts: Array[Dictionary] = []


func before_each() -> void:
	_posts.clear()
	for folder: String in [LOGS, AI_LOGS]:
		DirAccess.make_dir_recursive_absolute(folder)
	for hook: String in [BUG_HOOK, AI_HOOK]:
		var file: FileAccess = FileAccess.open(hook, FileAccess.WRITE)
		file.store_string("https://discord.com/api/webhooks/%s\n" % hook.get_file())
		file.close()
	RunFlow.clear()
	RunFlow.use_storage("", LOGS)


func after_each() -> void:
	RunFlow.clear()
	RunFlow.use_storage("", "")
	await wait_process_frames(2)
	for folder: String in [LOGS, AI_LOGS, FOLDER]:
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + file)
		DirAccess.remove_absolute(folder)


## R14: on a report's page the game stays paused, and a space typed in the Title is the
## Title's: it passes nothing.
func test_typing_in_the_title_presses_no_key_binding() -> void:
	_a_run_in_its_encounter()
	_presenter.answer(KeepOrMulliganDecision.Choice.KEEP)
	_presenter.wait_until_idle()
	var answered: int = _presenter.record()["answers"].size()
	_screen.set_paused(true)
	_screen.pause_menu().button(PauseMenu.REPORT_BUG).pressed.emit()
	await wait_process_frames(2)

	for pressed: bool in [true, false]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = KEY_SPACE
		key.physical_keycode = KEY_SPACE
		key.unicode = 32
		key.pressed = pressed
		_screen.get_viewport().push_input(key)
	await wait_process_frames(2)
	_presenter.wait_until_idle()

	assert_true(_screen.is_paused())
	assert_eq(_screen.pause_menu().title_box().text, " ")
	assert_eq(_presenter.record()["answers"].size(), answered, "Nothing was passed.")


## A debug run on its Stage Map, its Run Log in LOGS, in an encounter of it against the
## Bears, begun as the Deckbox's Start begins one; the reports in a playtest build carrying
## both webhooks, every post taken by a stand-in.
func _a_run_in_its_encounter() -> Run:
	var run: Run = Run.debug(2)
	RunFlow.start(run)
	RunFlow.finish_intro()
	run.next_encounter_seed()
	RunFlow.begin_encounter()
	_open(_bear_setup())
	_screen.is_in_run = true
	_screen.pause_menu().show_run(run.run_seed)
	_screen.navigate = func(_scene: String) -> void: pass
	var reports: PauseReports = _screen.pause_reports()
	reports.is_playtest = true
	reports.webhook_files = {ReportPost.Kind.BUG: BUG_HOOK, ReportPost.Kind.MISPLAY: AI_HOOK}
	reports.ai_log_folder = AI_LOGS
	reports.camera = func() -> Image: return Image.create(4, 4, false, Image.FORMAT_RGB8)
	reports.post = func(request: Dictionary, _answered: Callable) -> void: _posts.append(request)
	reports.describe_window = func() -> String: return "1920 × 1080"
	return run


func _open(setup: MmEncounterSetup) -> void:
	_screen = EncounterScreen.new()
	_screen.starts_itself = false
	add_child_autofree(_screen)
	_screen.size = SCREEN
	_presenter = EncounterPresenter.new(setup, DefaultAnswerAgent.new())
	_presenter.set_auto_passing(false)
	_screen.begin(_presenter)
	_presenter.wait_until_idle()
	if _presenter.snapshot().decision is ChoosePlayOrDrawDecision:
		_presenter.answer(ChoosePlayOrDrawDecision.Choice.PLAY)
		_presenter.wait_until_idle()


## The Hero's deck alternates Forests and free 2/2 Bears.
func _bear_setup() -> MmEncounterSetup:
	var bear: MmCardDefinition = Scenario.creature("Bear", 2, 2, [], Scenario.mana_cost(0))
	var cards: Array[MmCardDefinition] = []
	for index: int in 20:
		cards.append_array([Scenario.basic_land("Forest"), bear])
	return Scenario.setup_with(cards, Scenario.copies(Scenario.vanilla("Card"), 40))
