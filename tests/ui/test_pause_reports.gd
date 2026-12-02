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


## R1: a developer build shows neither report.
func test_a_developer_build_shows_neither_report() -> void:
	_play_an_encounter(_start_run())
	var pause: RunPause = _pause(false)

	pause.press_key(KEY_ESCAPE)

	assert_null(pause.menu().button(PauseMenu.REPORT_BUG))
	assert_null(pause.menu().button(PauseMenu.REPORT_AI))


## R1: a playtest build shows only the reports whose webhook files it carries.
func test_a_playtest_build_shows_the_reports_whose_webhooks_it_carries() -> void:
	_play_an_encounter(_start_run())
	var bug_only: RunPause = _pause(true, BUG_HOOK, NO_HOOK)
	var ai_only: RunPause = _pause(true, NO_HOOK, AI_HOOK)

	bug_only.press_key(KEY_ESCAPE)
	ai_only.press_key(KEY_ESCAPE)

	assert_not_null(bug_only.menu().button(PauseMenu.REPORT_BUG))
	assert_null(bug_only.menu().button(PauseMenu.REPORT_AI))
	assert_null(ai_only.menu().button(PauseMenu.REPORT_BUG))
	assert_not_null(ai_only.menu().button(PauseMenu.REPORT_AI))


## P2: on a run's screens its buttons are Resume, Settings, Report a Bug, Report Dumb AI,
## Quit to main menu and Abandon Run, in that order, with the Run Seed at its foot.
func test_on_a_runs_screens_its_buttons_are_in_order() -> void:
	_play_an_encounter(_start_run())
	var pause: RunPause = _pause()

	pause.press_key(KEY_ESCAPE)

	assert_eq(_names_shown(pause.menu()), [PauseMenu.RESUME, PauseMenu.SETTINGS, PauseMenu.REPORT_BUG,
		PauseMenu.REPORT_AI, PauseMenu.QUIT, PauseMenu.ABANDON] as Array[String])
	assert_eq(pause.menu().run_seed_label().text, "Run Seed 31")


## P2: outside a run they are Resume, Settings, Report a Bug and Quit to main menu, with no
## Run Seed.
func test_outside_a_run_its_buttons_are_in_order() -> void:
	var pause: RunPause = _pause()

	pause.press_key(KEY_ESCAPE)

	assert_eq(_names_shown(pause.menu()), [PauseMenu.RESUME, PauseMenu.SETTINGS, PauseMenu.REPORT_BUG,
		PauseMenu.QUIT] as Array[String])
	assert_null(pause.menu().run_seed_label())


## R2: Report Dumb AI shows only once the run has played an encounter.
func test_report_dumb_ai_shows_only_once_the_run_has_played_an_encounter() -> void:
	var run: Run = _start_run()
	var pause: RunPause = _pause()
	pause.press_key(KEY_ESCAPE)
	assert_null(pause.menu().button(PauseMenu.REPORT_AI), "Not before the first fight.")
	pause.press_key(KEY_ESCAPE)

	_play_an_encounter(run)
	pause.press_key(KEY_ESCAPE)

	assert_not_null(pause.menu().button(PauseMenu.REPORT_AI))


## R2: a run quit and continued still knows it has played an encounter.
func test_report_dumb_ai_shows_after_a_quit_and_continue() -> void:
	_play_an_encounter(_start_run())
	RunFlow.quit()
	RunFlow.continue_run(SavedRun.read(SAVE))
	var pause: RunPause = _pause()

	pause.press_key(KEY_ESCAPE)

	assert_not_null(pause.menu().button(PauseMenu.REPORT_AI))


## R3: Report a Bug's page: its heading, the Title and "What happened?" boxes with their
## grayed hints, the muted line, then Send and Back.
func test_report_a_bugs_page_shows_its_words() -> void:
	_start_run()
	var pause: RunPause = _open_page(PauseMenu.REPORT_BUG)
	var menu: PauseMenu = pause.menu()

	assert_eq(menu.page(), PauseMenu.Page.REPORT)
	assert_eq(menu.heading_text(), "Report a Bug")
	assert_not_null(menu.field_label("Title"))
	assert_not_null(menu.field_label("What happened?"))
	assert_eq(menu.title_box().placeholder_text, "What went wrong, in a few short words")
	assert_eq(menu.description_box().placeholder_text, "What did you do, what did you expect, and what happened instead?")
	assert_eq(menu.note_label().text, "Sent to the ModMox Discord with your Run Log and a screenshot of the game.")
	assert_eq(menu.note_label().get_theme_color("font_color"), CreditsScreen.MUTED)
	assert_eq(_names_shown(menu), [PauseMenu.SEND, PauseMenu.BACK] as Array[String])
	assert_true(Rect2(Vector2.ZERO, menu.window_rect().size).encloses(Rect2(menu.note_label().position, menu.note_label().size)))


## R3: Report Dumb AI's page has its own words.
func test_report_dumb_ais_page_shows_its_words() -> void:
	_play_an_encounter(_start_run())
	var menu: PauseMenu = _open_page(PauseMenu.REPORT_AI).menu()

	assert_eq(menu.heading_text(), "Report Dumb AI")
	assert_eq(menu.title_box().placeholder_text, "What the AI did, in a few words")
	assert_eq(menu.description_box().placeholder_text, "What did the AI do? What should it have done?")
	assert_eq(menu.note_label().text,
		"Sent to the ModMox Discord with your Run Log, the AI's log and a screenshot of the game.")


## R3: before a run only the picture goes, and the page says so.
func test_before_a_run_the_page_says_only_the_picture_goes() -> void:
	var menu: PauseMenu = _open_page(PauseMenu.REPORT_BUG).menu()

	assert_eq(menu.note_label().text, "Sent to the ModMox Discord with a screenshot of the game.")


## R4: Send is grayed while the Title is empty or only spaces.
func test_send_is_grayed_while_the_title_is_empty() -> void:
	var menu: PauseMenu = _open_page(PauseMenu.REPORT_BUG).menu()
	assert_true(menu.button(PauseMenu.SEND).disabled)

	_type_title(menu, "   ")
	assert_true(menu.button(PauseMenu.SEND).disabled)
	_type_title(menu, "x")

	assert_false(menu.button(PauseMenu.SEND).disabled)


## R4: the Title takes 100 characters at most and "What happened?" 1,800, pasted or typed.
func test_the_boxes_take_only_so_much() -> void:
	var menu: PauseMenu = _open_page(PauseMenu.REPORT_BUG).menu()

	_type_title(menu, "t".repeat(150))
	menu.description_box().insert_text_at_caret("d".repeat(2000))
	await wait_process_frames(1)

	assert_eq(menu.title_box().text.length(), 100)
	assert_eq(menu.description_box().text.length(), 1800)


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


## R6: Send makes one post to that report's webhook: a thread named by the Title, its first
## line the build, the Run Seed, the system and the window, then the description.
func test_send_posts_once_to_the_reports_webhook() -> void:
	_start_run()
	var menu: PauseMenu = _open_page(PauseMenu.REPORT_BUG).menu()
	_write_report(menu, "  Cards vanish  ", "They went away.")

	menu.button(PauseMenu.SEND).pressed.emit()

	assert_eq(_posts.size(), 1)
	assert_eq(_posts[0]["url"], BUG_URL + "?wait=true")
	var payload: Dictionary = _posts[0]["payload"]
	assert_eq(payload["thread_name"], "Cards vanish")
	assert_eq(payload["content"], "Demo %s · Run Seed 31 · %s · 1920 × 1080\n\nThey went away." % [SavedRun.build(), OS.get_name()])
	assert_eq(payload["allowed_mentions"], {"parse": []})


## R6: a Misplay Report goes to its own webhook, and before a run there is no Run Seed.
func test_a_misplay_report_goes_to_its_own_webhook() -> void:
	_play_an_encounter(_start_run())
	var menu: PauseMenu = _open_page(PauseMenu.REPORT_AI).menu()
	_write_report(menu, "It attacked into my wall", "")

	menu.button(PauseMenu.SEND).pressed.emit()

	assert_eq(_posts[0]["url"], AI_URL + "?wait=true")
	assert_eq(_posts[0]["payload"]["content"], "Demo %s · Run Seed 31 · %s · 1920 × 1080" % [SavedRun.build(), OS.get_name()])


func test_before_a_run_the_first_line_has_no_run_seed() -> void:
	var menu: PauseMenu = _open_page(PauseMenu.REPORT_BUG).menu()
	_write_report(menu, "The arrows stick", "")

	menu.button(PauseMenu.SEND).pressed.emit()

	assert_eq(_posts[0]["payload"]["content"], "Demo %s · %s · 1920 × 1080" % [SavedRun.build(), OS.get_name()])


## R7: a Bug Report attaches the Run Log, gzipped and named for its file, and the picture.
## The Run Log goes even with Share Run Logs off: pressing Send is the consent.
func test_a_bug_report_attaches_the_run_log_and_the_picture() -> void:
	var settings: GameSettings = GameSettings.new()
	settings.has_answered_sharing = true
	settings.is_sharing_run_logs = false
	settings.save_to(SETTINGS)
	var run: Run = _start_run()
	var menu: PauseMenu = _open_page(PauseMenu.REPORT_BUG).menu()
	_write_report(menu, "Cards vanish", "")

	menu.button(PauseMenu.SEND).pressed.emit()

	assert_eq(_names_of(_posts[0]), [run.run_log.path.get_file() + ".gz", "screenshot.png"] as Array[String])
	var log_file: Dictionary = _posts[0]["files"][0]
	assert_eq((log_file["bytes"] as PackedByteArray).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP),
		FileAccess.get_file_as_bytes(run.run_log.path))


## R7: a Misplay Report attaches the AI Log of the last encounter too, gzipped.
func test_a_misplay_report_attaches_the_ai_log_too() -> void:
	var run: Run = _start_run()
	var encounter_seed: int = _play_an_encounter(run)
	var ai_log: String = AI_LOGS + "2026-12-01T10-00-00-%d.log" % encounter_seed
	_write(ai_log, "AI Log of Encounter Seed %d" % encounter_seed)
	var menu: PauseMenu = _open_page(PauseMenu.REPORT_AI).menu()
	_write_report(menu, "It attacked into my wall", "")

	menu.button(PauseMenu.SEND).pressed.emit()

	assert_eq(_names_of(_posts[0]), [run.run_log.path.get_file() + ".gz", ai_log.get_file() + ".gz", "screenshot.png"] as Array[String])
	var sent: PackedByteArray = _posts[0]["files"][1]["bytes"]
	assert_eq(sent.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP), FileAccess.get_file_as_bytes(ai_log))


## R10: with no AI Log on disk, a Misplay Report goes without one.
func test_a_misplay_report_with_no_ai_log_on_disk_goes_without_one() -> void:
	var run: Run = _start_run()
	_play_an_encounter(run)
	var menu: PauseMenu = _open_page(PauseMenu.REPORT_AI).menu()
	_write_report(menu, "It attacked into my wall", "")

	menu.button(PauseMenu.SEND).pressed.emit()

	assert_eq(_names_of(_posts[0]), [run.run_log.path.get_file() + ".gz", "screenshot.png"] as Array[String])


## R7: before a run the picture goes alone.
func test_before_a_run_the_picture_goes_alone() -> void:
	var menu: PauseMenu = _open_page(PauseMenu.REPORT_BUG).menu()
	_write_report(menu, "The arrows stick", "")

	menu.button(PauseMenu.SEND).pressed.emit()

	assert_eq(_names_of(_posts[0]), ["screenshot.png"] as Array[String])


## R8: the picture is taken as the menu opens, once each time, and the post carries the one
## taken as it opened last.
func test_the_picture_is_taken_as_the_menu_opens() -> void:
	var pause: RunPause = _pause()
	pause.press_key(KEY_ESCAPE)
	assert_eq(_pictures, 1)
	pause.press_key(KEY_ESCAPE)
	assert_eq(_pictures, 1, "Closing takes none.")

	pause.press_key(KEY_ESCAPE)
	pause.menu().button(PauseMenu.REPORT_BUG).pressed.emit()
	_write_report(pause.menu(), "The arrows stick", "")
	pause.menu().button(PauseMenu.SEND).pressed.emit()

	assert_eq(_pictures, 2)
	assert_eq(_posts[0]["files"][0]["bytes"], _picture(2).save_png_to_buffer())


## R11: while it sends, Send reads Sending…, and a second click makes no second post.
func test_while_it_sends_send_takes_no_click() -> void:
	var menu: PauseMenu = _open_page(PauseMenu.REPORT_BUG).menu()
	_write_report(menu, "The arrows stick", "")

	menu.button(PauseMenu.SEND).pressed.emit()
	menu.button(PauseMenu.SEND).pressed.emit()

	assert_eq(menu.button(PauseMenu.SEND).text, "Sending…")
	assert_true(menu.button(PauseMenu.SEND).disabled)
	assert_eq(_posts.size(), 1)


## R12: once sent the page says so; Open thread opens the new thread on the server, and Back
## returns to the first page, the boxes empty when the page opens again.
func test_once_sent_the_page_says_so_and_opens_the_thread() -> void:
	var menu: PauseMenu = _open_page(PauseMenu.REPORT_BUG).menu()
	_write_report(menu, "The arrows stick", "They stick.")
	menu.button(PauseMenu.SEND).pressed.emit()

	_answer.call(true, JSON.stringify({"id": "111", "channel_id": "222"}).to_utf8_buffer())

	assert_eq(menu.page(), PauseMenu.Page.SENT)
	assert_eq(menu.heading_text(), "Report sent\nThank you! It has a thread of its own on the Discord.")
	assert_eq(_names_shown(menu), [PauseMenu.OPEN_THREAD, PauseMenu.BACK] as Array[String])
	menu.button(PauseMenu.OPEN_THREAD).pressed.emit()
	assert_eq(_opened, ["https://discord.com/channels/999/222"] as Array[String])
	menu.button(PauseMenu.BACK).pressed.emit()
	assert_eq(menu.page(), PauseMenu.Page.MENU)
	menu.button(PauseMenu.REPORT_BUG).pressed.emit()
	assert_eq(menu.title_box().text, "")
	assert_eq(menu.description_box().text, "")
	assert_false(menu.button(PauseMenu.SEND).text == PauseMenu.SENDING)


## R13: if sending fails the page says so, keeping what was written; Try again posts again
## with the same picture, and nothing is written to disk.
func test_if_sending_fails_the_page_says_so_and_try_again_posts_again() -> void:
	_start_run()
	var menu: PauseMenu = _open_page(PauseMenu.REPORT_BUG).menu()
	_write_report(menu, "The arrows stick", "They stick.")
	var files_before: Array[String] = _files_under(FOLDER)
	menu.button(PauseMenu.SEND).pressed.emit()

	_answer.call(false, PackedByteArray())

	assert_eq(menu.page(), PauseMenu.Page.FAILED)
	assert_eq(menu.heading_text(), "Couldn't send your report\nCheck your connection and try again.")
	assert_eq(_names_shown(menu), [PauseMenu.TRY_AGAIN, PauseMenu.BACK] as Array[String])
	menu.button(PauseMenu.TRY_AGAIN).pressed.emit()
	assert_eq(_posts.size(), 2)
	assert_eq(_posts[1]["files"][-1]["bytes"], _posts[0]["files"][-1]["bytes"], "The same picture.")
	assert_eq(_posts[1]["payload"], _posts[0]["payload"])
	_answer.call(false, PackedByteArray())
	menu.button(PauseMenu.BACK).pressed.emit()
	assert_eq(menu.page(), PauseMenu.Page.REPORT)
	assert_eq(menu.title_box().text, "The arrows stick")
	assert_eq(menu.description_box().text, "They stick.")
	assert_eq(_files_under(FOLDER), files_before, "Nothing is written to disk.")


## A debug run of Kitty Keep on its Stage Map, its Run Log kept in LOGS.
func _start_run() -> Run:
	var run: Run = Run.debug(31, load(KITTY_KEEP) as StageDefinition)
	RunFlow.start(run)
	RunFlow.finish_intro()
	return run


## Begins an encounter of [param run], as the Deckbox's Start does: the Run Log says so.
## Returns its Encounter Seed.
func _play_an_encounter(run: Run) -> int:
	return run.next_encounter_seed()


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


func _names_of(request: Dictionary) -> Array[String]:
	var names: Array[String] = []
	for file: Dictionary in request["files"]:
		names.append(str(file["name"]))
	return names


## The names of the page's buttons, top to bottom.
func _names_shown(menu: PauseMenu) -> Array[String]:
	return menu.button_names()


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
