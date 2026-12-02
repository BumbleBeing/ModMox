extends GutTest
## Game Speed on the Encounter Screen: chosen in the Pause Menu's settings, applied at once
## to the running encounter, and kept for the next one (13d-2).

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const DefaultAnswerAgent := preload("res://addons/modmox_rules/tests/support/default_answer_agent.gd")
const PATH: String = "user://test_screen_speed.cfg"

var _presenter: EncounterPresenter
var _screen: EncounterScreen


func before_each() -> void:
	_remove()


func after_each() -> void:
	_remove()
	await wait_process_frames(2)


func test_auto_pass_turned_off_in_the_pause_menu_applies_once_the_game_resumes_and_is_saved() -> void:
	_make()
	_screen.settings_path = PATH
	_begin()
	_presenter.answer(KeepOrMulliganDecision.Choice.KEEP)
	_presenter.wait_until_idle()
	assert_eq(_presenter.snapshot().view.step, MmTurn.Step.PRECOMBAT_MAIN, "Auto-pass went by the upkeep.")
	_presenter.answer(_land_index())
	_presenter.wait_until_idle()
	var turn: int = _presenter.snapshot().view.game_turn
	_screen.set_paused(true)
	_screen.pause_menu().button(PauseMenu.SETTINGS).pressed.emit()
	assert_eq(_screen.pause_menu().auto_pass_button().text, "☑  Auto-pass")

	_screen.pause_menu().auto_pass_button().pressed.emit()

	assert_false(_presenter.is_auto_passing())
	assert_false(GameSettings.load_from(PATH).is_auto_passing)
	_screen.set_paused(false)
	_presenter.pass_priority()
	_presenter.wait_until_idle()
	assert_eq(_presenter.snapshot().view.game_turn, turn, "The Hero is asked at the very next step.")


func test_turning_auto_pass_on_in_the_pause_menu_passes_nothing_until_the_game_resumes() -> void:
	_make()
	_presenter.set_auto_passing(false)
	_begin()
	_presenter.answer(KeepOrMulliganDecision.Choice.KEEP)
	_presenter.wait_until_idle()
	assert_eq(_presenter.snapshot().view.step, MmTurn.Step.UPKEEP)
	_screen.set_paused(true)
	_screen.pause_menu().button(PauseMenu.SETTINGS).pressed.emit()
	assert_eq(_screen.pause_menu().auto_pass_button().text, "☐  Auto-pass", "It shows the presenter's own.")

	_screen.pause_menu().auto_pass_button().pressed.emit()

	assert_true(_presenter.is_auto_passing())
	assert_eq(_presenter.snapshot().view.step, MmTurn.Step.UPKEEP, "Nothing moves under the Pause Menu.")
	_screen.set_paused(false)
	_presenter.wait_until_idle()
	assert_eq(_presenter.snapshot().view.step, MmTurn.Step.PRECOMBAT_MAIN)


func test_auto_tapping_is_turned_off_and_on_in_the_pause_menu_and_saved() -> void:
	_make()
	_screen.settings_path = PATH
	_screen.load_settings()
	_screen.use_settings(_presenter)
	_begin()
	assert_true(_presenter.is_auto_tapping(), "On unless the player turned it off.")
	_screen.set_paused(true)
	_screen.pause_menu().button(PauseMenu.SETTINGS).pressed.emit()
	assert_eq(_screen.pause_menu().auto_tap_button().text, "☑  Auto-tapping")

	_screen.pause_menu().auto_tap_button().pressed.emit()

	assert_false(_presenter.is_auto_tapping())
	assert_false(GameSettings.load_from(PATH).is_auto_tapping)
	assert_true(GameSettings.load_from(PATH).is_auto_passing, "Saving one setting keeps the others.")
	_screen.pause_menu().auto_tap_button().pressed.emit()
	assert_true(_presenter.is_auto_tapping())
	assert_true(GameSettings.load_from(PATH).is_auto_tapping)
	_screen.set_paused(false)


func test_the_pause_menu_shows_the_presenters_own_auto_tap_and_a_saved_one_reaches_the_presenter() -> void:
	var settings: GameSettings = GameSettings.new()
	settings.is_auto_tapping = false
	settings.save_to(PATH)
	_make()
	assert_false(_presenter.is_auto_tapping(), "A presenter pays nothing until it is told to.")
	_presenter.set_auto_tapping(true)
	_screen.settings_path = PATH
	_screen.load_settings()
	_screen.use_settings(_presenter)
	_begin()

	assert_false(_presenter.is_auto_tapping(), "The saved choice reached it.")
	_screen.set_paused(true)
	_screen.pause_menu().button(PauseMenu.SETTINGS).pressed.emit()
	assert_eq(_screen.pause_menu().auto_tap_button().text, "☐  Auto-tapping")
	_screen.set_paused(false)


func test_saving_one_setting_keeps_the_other() -> void:
	_make()
	_screen.settings_path = PATH
	_begin()

	_screen.set_auto_passing(false)
	_screen.set_game_speed(GameSpeed.Speed.FAST)

	assert_false(GameSettings.load_from(PATH).is_auto_passing)
	assert_eq(GameSettings.load_from(PATH).game_speed, GameSpeed.Speed.FAST)


func test_a_screen_that_starts_itself_gives_its_presenter_the_saved_auto_pass() -> void:
	var settings: GameSettings = GameSettings.new()
	settings.is_auto_passing = false
	settings.save_to(PATH)
	_make()
	_screen.settings_path = PATH

	_screen.load_settings()
	_screen.use_settings(_presenter)

	assert_false(_presenter.is_auto_passing())


func test_a_screen_made_in_a_test_reads_and_saves_no_settings() -> void:
	_make()

	assert_eq(_screen.settings_path, "", "Only a screen that starts itself uses the player's file.")
	_screen.set_game_speed(GameSpeed.Speed.FAST)
	assert_false(FileAccess.file_exists(PATH))


func _make() -> void:
	_screen = EncounterScreen.new()
	_screen.starts_itself = false
	add_child_autofree(_screen)
	_screen.set_process(false)
	_screen.size = Vector2(1920, 1080)
	_presenter = EncounterPresenter.new(_setup(), DefaultAnswerAgent.new())


func _begin() -> void:
	_screen.begin(_presenter)
	_presenter.wait_until_idle()


func _land_index() -> int:
	var actions: Array[MmAction] = (_presenter.snapshot().decision as PriorityDecision).actions
	for index: int in actions.size():
		if actions[index] is PlayLandAction:
			return index
	return -1


func _setup() -> MmEncounterSetup:
	return Scenario.setup_with(Scenario.copies(Scenario.basic_land("Forest"), 40), Scenario.copies(Scenario.basic_land("Forest"), 40))


func _remove() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
