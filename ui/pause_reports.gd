class_name PauseReports
extends Node
## Sends the Pause Menu's reports (milestone 28, ADR 0074): a Bug Report from Report a Bug,
## and a Misplay Report from Report Dumb AI. Whoever shows a Pause Menu attaches one to it,
## and calls prepare() as the menu opens, before it is drawn: that takes the picture of the
## game's window the report sends, and says which reports the menu offers. Only a playtest
## build carrying a report's webhook file offers it, and Report Dumb AI only once the run has
## played an encounter, or in one. Send posts what ReportPost makes once, and the menu says
## whether it was sent; the post goes on if the screen is left, and is let go once answered.
##
## Everything that leaves the game goes through a Callable a test replaces: the camera, the
## post, the browser opening a thread, and the words for the window.

## Whether this is a playtest build, which offers the reports it has webhooks for. Tests
## replace it.
var is_playtest: bool = OS.has_feature(MainMenu.PLAYTEST_FEATURE)
## Where each report's webhook address is kept. Tests replace them.
var webhook_files: Dictionary[ReportPost.Kind, String] = {
	ReportPost.Kind.BUG: ReportPost.BUG_WEBHOOK_FILE,
	ReportPost.Kind.MISPLAY: ReportPost.MISPLAY_WEBHOOK_FILE,
}
## Where the Discord server's ID is kept, for Open thread.
var server_id_file: String = ReportPost.SERVER_ID_FILE
## Where the AI Logs are, among which a Misplay Report finds the one it sends.
var ai_log_folder: String = AiLoggingAgent.FOLDER
## The run reported on, or null before a run.
var run: Run = null
## Whether the menu is an encounter's, which is being played: Report Dumb AI is offered.
var is_in_encounter: bool = false
## The answers of the encounter being played, so far, for the copy of the Run Log sent.
var answers_so_far: Callable = func() -> Array: return []
## Takes the picture of the game's window as it was last drawn, or null if there is none, as
## when nothing is drawn at all.
var camera: Callable = func() -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	return get_viewport().get_texture().get_image()
## Makes [param request] (ReportPost.request_for()) and calls [param answered] with whether
## it was sent and Discord's answer.
var post: Callable = _post
## Opens the address of a thread in the player's browser.
var open_url: Callable = func(url: String) -> void: OS.shell_open(url)
## The window, as a report's first line names it.
var describe_window: Callable = func() -> String:
	var window: Window = get_window()
	return ReportPost.window_words(window.size, window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN])

var _menu: PauseMenu = null
var _picture: Image = null
var _thread_url: String = ""
var _is_sending: bool = false


## Sends the reports [param menu] asks for.
func attach(menu: PauseMenu) -> void:
	_menu = menu
	menu.report_sent.connect(_send)
	menu.open_thread_pressed.connect(func() -> void: open_url.call(_thread_url))


## What is done as the menu opens, before it is drawn: the picture is taken, and the menu
## told which reports it offers.
func prepare() -> void:
	_menu.has_bug_report = is_playtest and _webhook(ReportPost.Kind.BUG) != ""
	_menu.has_misplay_report = is_playtest and _webhook(ReportPost.Kind.MISPLAY) != "" and _has_played()
	# Reading the picture back costs a moment, so it is taken only where a report can send it.
	_picture = camera.call() if _menu.has_bug_report or _menu.has_misplay_report else null


## The picture taken as the menu last opened, or null.
func picture() -> Image:
	return _picture


func _has_played() -> bool:
	return run != null and (is_in_encounter or ReportPost.has_played_an_encounter(run.run_log))


func _webhook(kind: ReportPost.Kind) -> String:
	return ReportPost.read_file(webhook_files.get(kind, ""))


func _send(kind: ReportPost.Kind, title: String, description: String) -> void:
	if _is_sending:
		return
	_is_sending = true
	var files: Array[Dictionary] = []
	var has_log: bool = run != null and run.run_log != null
	if has_log:
		files.append(ReportPost.run_log_file(run.run_log, answers_so_far.call() if is_in_encounter else []))
	if kind == ReportPost.Kind.MISPLAY and has_log:
		var ai_log: String = ReportPost.ai_log_of(ReportPost.lines_of(run.run_log), ai_log_folder)
		if ai_log != "":
			files.append(ReportPost.gzipped_file(ai_log))
	if _picture != null and not _picture.is_empty():
		files.append({"name": ReportPost.PICTURE_NAME, "type": "image/png", "bytes": _picture.save_png_to_buffer()})
	var header: String = ReportPost.first_line(SavedRun.build(), run.run_seed if run != null else ReportPost.NO_RUN,
		OS.get_name(), describe_window.call())
	post.call(ReportPost.request_for(_webhook(kind), title, description, header, files), _on_answered)


func _on_answered(is_sent: bool, answer: PackedByteArray) -> void:
	_is_sending = false
	if is_sent:
		_thread_url = ReportPost.thread_url(ReportPost.read_file(server_id_file), answer)
		_menu.show_report_sent()
	else:
		_menu.show_report_failed()


## Posts [param request] from the scene tree's root, so it goes on while the screens change,
## and tells [param answered] whether Discord took it, and its answer, if this is still there
## to be told.
func _post(request: Dictionary, answered: Callable) -> void:
	var http: HTTPRequest = HTTPRequest.new()
	http.timeout = ReportPost.TIMEOUT
	get_tree().root.add_child(http)
	http.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		if answered.is_valid():
			answered.call(result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300, body))
	if http.request_raw(request["url"], request["headers"], HTTPClient.METHOD_POST, request["body"]) != OK:
		http.queue_free()
		answered.call(false, PackedByteArray())
