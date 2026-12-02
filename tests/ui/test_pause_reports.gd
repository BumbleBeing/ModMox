extends GutTest
## Milestone 28: the reports a playtester sends from the Pause Menu (PauseReports), on a
## run's screens away from an encounter (RunPause) and before a run. Report a Bug and Report
## Dumb AI each open a page of the menu, with a Title, required, and "What happened?", then
## Send and Back; Send posts once to that report's webhook, and the page says whether it was
## sent. Nothing is ever sent: a stand-in takes each post, and a stand-in camera the picture.

const FOLDER: String = "user://test_pause_reports/"
const SAVE: String = FOLDER + "run.json"
const LOGS: String = FOLDER + "logs/"
const AI_LOGS: String = FOLDER + "ai_logs/"
const SETTINGS: String = FOLDER + "settings.cfg"
const BUG_HOOK: String = FOLDER + "bug_report_webhook.txt"
const AI_HOOK: String = FOLDER + "misplay_report_webhook.txt"
const NO_HOOK: String = FOLDER + "none.txt"
const SERVER: String = FOLDER + "discord_server_id.txt"
const KITTY_KEEP: String = "res://content/stages/kitty_keep.tres"
const BUG_URL: String = "https://discord.com/api/webhooks/1/bug"
const AI_URL: String = "https://discord.com/api/webhooks/2/ai"

var _posts: Array[Dictionary] = []
var _answer: Callable = Callable()
var _opened: Array[String] = []
var _pictures: int = 0


func before_each() -> void:
	_posts.clear()
	_opened.clear()
	_answer = Callable()
	_pictures = 0
	for folder: String in [LOGS, AI_LOGS]:
		DirAccess.make_dir_recursive_absolute(folder)
	_write(BUG_HOOK, BUG_URL + "\n")
	_write(AI_HOOK, AI_URL + "\n")
	_write(SERVER, "999\n")
	RunFlow.clear()
	RunFlow.use_storage(SAVE, LOGS)


func after_each() -> void:
	RunFlow.clear()
	RunFlow.use_storage("", "")
	for folder: String in [LOGS, AI_LOGS, FOLDER]:
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + file)
		DirAccess.remove_absolute(folder)
	await wait_process_frames(2)


## R5: Back returns to the first page, and what was written is there when the page opens
## again.
func test_back_returns_to_the_first_page_keeping_what_was_written() -> void:
	var menu: PauseMenu = _open_page(PauseMenu.REPORT_BUG).menu()
	_write_report(menu, "Cards vanish", "They went away.")

	menu.button(PauseMenu.BACK).pressed.emit()
	assert_eq(menu.page(), PauseMenu.Page.MENU)
	menu.button(PauseMenu.REPORT_BUG).pressed.emit()

	assert_eq(menu.title_box().text, "Cards vanish")
	assert_eq(menu.description_box().text, "They went away.")


## R5: Escape on the page returns to the first page, the menu still open.
func test_escape_on_the_page_returns_to_the_first_page() -> void:
	var pause: RunPause = _open_page(PauseMenu.REPORT_BUG)

	pause.press_key(KEY_ESCAPE)

	assert_true(pause.is_open())
	assert_eq(pause.menu().page(), PauseMenu.Page.MENU)
	pause.press_key(KEY_ESCAPE)
	assert_false(pause.is_open())


## A RunPause on its own, as a run's screen lays one, its reports in a playtest build carrying
## [param bug_hook] and [param ai_hook], everything they would send taken by stand-ins.
func _pause(is_playtest: bool = true, bug_hook: String = BUG_HOOK, ai_hook: String = AI_HOOK) -> RunPause:
	var pause: RunPause = RunPause.new()
	pause.navigate = func(_scene: String) -> void: pass
	pause.settings_path = SETTINGS
	add_child_autofree(pause)
	var reports: PauseReports = pause.reports()
	reports.is_playtest = is_playtest
	reports.webhook_files = {ReportPost.Kind.BUG: bug_hook, ReportPost.Kind.MISPLAY: ai_hook}
	reports.server_id_file = SERVER
	reports.ai_log_folder = AI_LOGS
	reports.camera = func() -> Image:
		_pictures += 1
		return _picture(_pictures)
	reports.post = func(request: Dictionary, answered: Callable) -> void:
		_posts.append(request)
		_answer = answered
	reports.open_url = func(url: String) -> void: _opened.append(url)
	reports.describe_window = func() -> String: return "1920 × 1080"
	return pause


## A RunPause opened on the page of [param report], Report a Bug's or Report Dumb AI's.
func _open_page(report: String) -> RunPause:
	var pause: RunPause = _pause()
	pause.press_key(KEY_ESCAPE)
	pause.menu().button(report).pressed.emit()
	return pause


## A picture told from any other by [param number].
func _picture(number: int) -> Image:
	var made: Image = Image.create(4, 4, false, Image.FORMAT_RGB8)
	made.fill(Color8(number * 40, 0, 0))
	return made


func _write_report(menu: PauseMenu, title: String, description: String) -> void:
	_type_title(menu, title)
	menu.description_box().insert_text_at_caret(description)


func _files_under(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		found.append(folder + file)
	for inner: String in DirAccess.get_directories_at(folder):
		found.append_array(_files_under(folder + inner + "/"))
	found.sort()
	return found


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## Puts [param text] in the Title box at its caret, as typing or pasting does: the box says
## its text changed, which putting it there by code does not.
func _type_title(menu: PauseMenu, text: String) -> void:
	menu.title_box().insert_text_at_caret(text)
	menu.title_box().text_changed.emit(menu.title_box().text)
