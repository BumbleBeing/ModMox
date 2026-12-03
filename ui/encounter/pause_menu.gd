class_name PauseMenu
extends Control
## The Pause Menu (game glossary): a fixed window over the battlefield, with the rest of the
## screen dimmed behind it and taking no clicks. It offers Resume, Concede, Settings and
## Quit to main menu. Concede and Quit each ask once more before they happen (A298, A300).
## Settings is a page of its own, which holds the Game Speed, Auto-pass and Auto-tap, the
## Fullscreen box and the dropdown of the Window Sizes (game ADR 0111), and
## a Controls button that opens the Controls Page (game glossary): a row for each action that has
## a key, which waits for the next key pressed once it is clicked, with "Reset controls" under
## them. Rows that share a key are red (ADR 0034).
##
## In a run (milestone 21) it also offers Abandon Run under Quit, which asks once more, and
## shows the Run Seed at its foot; on a run's screens away from an encounter it has no
## Concede, and Quit goes at once, since nothing is lost there. In a run's encounter Quit
## says the encounter will start over. The settings page has the Open Run Logs folder button,
## and in a playtest build the Share Run Logs box.
##
## Milestone 28 lays it over every screen but the main menu. Once a run has ended it has no
## Abandon Run, and in the deckbuilder Quit can ask first, with words of its own. In a
## playtest build it offers Report a Bug and, once the run has played an encounter, Report
## Dumb AI: each a page of its own, as Settings is, with a Title, required, and "What
## happened?", then Send and Back. What is written stays while the screen does, until it is
## sent. The page says whether the report was sent; whoever shows the menu sends it
## (PauseReports).
##
## It is drawn as the Spoils screen's window is (WindowLook): an edged, well rounded window
## with Dither Shading, and rounded, dithered slate-gray buttons; the Game Speed in use has
## a gold ring.

signal resume_pressed
## Conceding was confirmed.
signal concede_confirmed
## Quitting was confirmed.
signal quit_confirmed
## A Game Speed was pressed on the settings page.
signal speed_chosen(speed: GameSpeed.Speed)
## The Auto-pass box was pressed on the settings page: it is now [param is_on].
signal auto_pass_chosen(is_on: bool)
## The Auto-tapping box was pressed on the settings page: it is now [param is_on].
signal auto_tap_chosen(is_on: bool)
## The Fullscreen box was pressed on the settings page: it is now [param is_on].
signal fullscreen_chosen(is_on: bool)
## A Window Size was chosen from the settings page's dropdown, as its Window Scale.
signal window_scale_chosen(window_scale: int)

## A row of the Controls Page was given another key, or every key was reset.
signal keys_changed
## Abandoning the run was confirmed.
signal abandon_confirmed
## The Share Run Logs box was pressed on the settings page: it is now [param is_on].
signal share_logs_chosen(is_on: bool)
## Open Run Logs folder was pressed.
signal open_logs_pressed
## Send or Try again was pressed on a report's page: the report of [param kind] is to be sent,
## titled [param title] and saying [param description], each trimmed.
signal report_sent(kind: ReportPost.Kind, title: String, description: String)
## Open thread was pressed once a report was sent.
signal open_thread_pressed

enum Page { MENU, CONCEDE, QUIT, SETTINGS, CONTROLS, ABANDON, REPORT, SENT, FAILED }

const RESUME: String = "Resume  [ESC]"
const CONCEDE: String = "Concede"
const SETTINGS: String = "Settings"
const QUIT: String = "Quit to main menu"
const BACK: String = "Back"
const CONTROLS: String = "Controls"
const RESET_KEYS: String = "Reset controls"
## What a row of the Controls Page reads while it waits for a key.
const WAITING: String = "Press a key…"
## Rows of the Controls Page whose actions share a key.
const SHARED: Color = Color("#ff5c4d")
const QUIT_NOW: String = "Quit"
const ABANDON: String = "Abandon Run"
const ABANDON_NOW: String = "Abandon"
const OPEN_LOGS: String = "Open Run Logs folder"
const SHARE_LOGS: String = "Share Run Logs"
const RUN_SEED: String = "Run Seed %d"
const REPORT_BUG: String = "Report a Bug"
const REPORT_AI: String = "Report Dumb AI"
const SEND: String = "Send"
## What Send reads while the report is sent.
const SENDING: String = "Sending…"
const OPEN_THREAD: String = "Open thread"
const TRY_AGAIN: String = "Try again"
const TITLE_FIELD: String = "Title"
const DESCRIPTION_FIELD: String = "What happened?"
## Each report's grayed hints in its Title and its "What happened?".
const HINTS: Dictionary[ReportPost.Kind, Array] = {
	ReportPost.Kind.BUG: ["What went wrong, in a few short words",
		"What did you do, what did you expect, and what happened instead?"],
	ReportPost.Kind.MISPLAY: ["What the AI did, in a few words", "What did the AI do? What should it have done?"],
}
## What a report's page says it sends, muted: a Bug Report's, a Misplay Report's, and either
## before a run.
const SENDS_RUN_LOG: String = "Sent to the ModMox Discord with your Run Log and a screenshot of the game."
const SENDS_AI_LOG: String = "Sent to the ModMox Discord with your Run Log, the AI's log and a screenshot of the game."
const SENDS_PICTURE: String = "Sent to the ModMox Discord with a screenshot of the game."
const SENT_HEADING: String = "Report sent\nThank you! It has a thread of its own on the Discord."
const FAILED_HEADING: String = "Couldn't send your report\nCheck your connection and try again."
## Discord's limit on a thread's name, and what a message holds with room for its first line.
const TITLE_LIMIT: int = 100
const DESCRIPTION_LIMIT: int = 1800
## A report's pages are wider than the menu's others, for the boxes.
const REPORT_WIDTH: float = 640.0
## The report page's rows above its buttons: a field's name, the Title, the description, and
## the muted line, and the gaps among them.
const FIELD_NAME_HEIGHT: float = 30.0
const TITLE_HEIGHT: float = 46.0
const DESCRIPTION_HEIGHT: float = 176.0
const NOTE_HEIGHT: float = 52.0
const FIELD_GAP: float = 10.0
const FIELD_FONT_SIZE: int = 19
const NOTE_FONT_SIZE: int = 16
## The size of a key's name on the Controls Page, and the smallest a long one shrinks to.
const KEY_FONT_SIZE: int = 21
const SMALLEST_KEY_FONT: int = 13
## The boxes' grayed hints.
const HINT: Color = Color(1, 1, 1, 0.4)
const RUN_SEED_SIZE: int = 18
const SPEED_HEADING: String = "Game speed"
const AUTO_PASS: String = "Auto-pass"
const AUTO_TAP: String = "Auto-tapping"
const FULLSCREEN: String = "Fullscreen"
## What the dropdown of the Window Sizes shows on its face: the size in use and an arrow.
const SIZE_FACE: String = "%s  ▾"
## The dropdown's list: the height of a row, the room round the rows, and the size of its
## words, which is its face's.
const SIZE_ROW: float = 36.0
const SIZE_LIST_MARGIN: float = WindowLook.RIM_BAND * 2.0
const SIZES_FONT_SIZE: int = 19
## The border of the speed in use.
const CHOSEN: Color = Color("#f2d36b")
const SPEED_GAP: float = 6.0
## What rings the Game Speed in use.
const RING: String = "Chosen"
const RING_WIDTH: int = 2

static var _rings: Dictionary[int, StyleBoxTexture] = {}

## How long it takes to ease in or out; the Encounter Screen sets it.
var ease_seconds: float = 0.0
## Whether it offers Concede: in an encounter, and not on a run's other screens.
var has_concede: bool = true
## Whether Quit asks once more before it happens: in an encounter, where something is lost.
var asks_before_quitting: bool = true
## Whether the settings page has the Share Run Logs box: in a playtest build.
var has_share_box: bool = false
## Whether it offers Report a Bug, and Report Dumb AI: whoever shows the menu says, as it opens.
var has_bug_report: bool = false
var has_misplay_report: bool = false
## What Quit says will be lost, asking once more before it happens, or "" to say what an
## encounter's Quit says.
var quit_warning: String = ""
var _is_in_run: bool = false
var _can_abandon: bool = false
var _report_kind: ReportPost.Kind = ReportPost.Kind.BUG
## What was written on each report's page, by kind: its Title and its "What happened?".
var _drafts: Dictionary[ReportPost.Kind, PackedStringArray] = {}
var _is_sending: bool = false
## Which report is being sent, or was sent last.
var _sending_kind: ReportPost.Kind = ReportPost.Kind.BUG
var _title_box: LineEdit = null
var _description_box: TextEdit = null
var _note: Label = null
var _field_labels: Array[Label] = []
var _button_names: Array[String] = []
var _run_seed: int = 0
var _is_sharing: bool = false
var _share_box: Button = null
var _run_seed_label: Label = null
var _field: Rect2 = Rect2()
var _can_concede: bool = true
var _page: Page = Page.MENU
var _window: Panel = null
var _heading: Label = null
var _buttons: Dictionary[String, Button] = {}
var _speed_heading: Label = null
var _speed: GameSpeed.Speed = GameSpeed.Speed.NORMAL
var _speed_buttons: Dictionary[GameSpeed.Speed, Button] = {}
var _is_auto_passing: bool = true
var _auto_pass: Button = null
var _is_auto_tapping: bool = true
var _auto_tap: Button = null
## Every Window Scale the dropdown offers, smallest first; whoever shows the menu gives it
## those that fit the screen.
var window_scales: Array[int] = [GameWindow.SMALLEST]
var _is_fullscreen: bool = false
var _fullscreen: Button = null
var _window_scale: int = GameWindow.SMALLEST
var _window_sizes: Button = null
## The dropdown's list while it is open, and its row for each Window Scale.
var _size_list: Control = null
var _size_rows: Dictionary[int, Button] = {}
## The Key Bindings the Controls Page shows and changes; the Encounter Screen gives it the
## ones in use.
var key_bindings: KeyBindings = KeyBindings.new()
## The action whose row waits for a key, or KeyBindings.NOTHING.
var _waiting: int = KeyBindings.NOTHING
var _key_buttons: Dictionary[KeyBindings.Action, Button] = {}
var _key_labels: Dictionary[KeyBindings.Action, Label] = {}


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()


## Opens on its first page, centered on [param field]. [param can_concede] is false once
## the encounter is over.
func open(field: Rect2, can_concede: bool) -> void:
	_field = field
	_can_concede = can_concede
	_show_page(Page.MENU)
	Easing.appear(self, ease_seconds)


## Closes, easing out. It is closed at once and takes no clicks while it fades.
func close() -> void:
	Easing.disappear(self, ease_seconds)


func is_open() -> bool:
	return Easing.is_shown(self)


func page() -> Page:
	return _page


func heading_text() -> String:
	return _heading.text


## Shows the menu as a run's: [param run_seed] at its foot, and Abandon Run under Quit unless
## [param can_abandon] is off, once the run has ended.
func show_run(run_seed: int, can_abandon: bool = true) -> void:
	_is_in_run = true
	_can_abandon = can_abandon
	_run_seed = run_seed


## Shows the menu as it is outside a run: no Abandon Run and no Run Seed.
func show_no_run() -> void:
	_is_in_run = false
	_can_abandon = false


## The names of the page's buttons, top to bottom.
func button_names() -> Array[String]:
	return _button_names.duplicate()


## Which report's page shows, or showed last.
func report_kind() -> ReportPost.Kind:
	return _report_kind


## The report page's Title box, or null on any other page.
func title_box() -> LineEdit:
	return _title_box


## The report page's "What happened?" box, or null on any other page.
func description_box() -> TextEdit:
	return _description_box


## The report page's muted line saying what is sent, or null on any other page.
func note_label() -> Label:
	return _note


## The report page's name of a field reading [param text], or null.
func field_label(text: String) -> Label:
	for label: Label in _field_labels:
		if label.text == text:
			return label
	return null


## Whether a report is being sent.
func is_sending() -> bool:
	return _is_sending


## The report was sent: what was written for it is let go, and if the menu is open its page
## says so.
func show_report_sent() -> void:
	_is_sending = false
	_report_kind = _sending_kind
	# The boxes still showing are not what is written any more.
	_title_box = null
	_description_box = null
	_drafts.erase(_sending_kind)
	if is_open():
		_show_page(Page.SENT)


## The report could not be sent: what was written is kept, and if the menu is open its page
## says so.
func show_report_failed() -> void:
	_is_sending = false
	_report_kind = _sending_kind
	if is_open():
		_show_page(Page.FAILED)


## What Escape does before it closes the menu: on a report's pages it returns to the first
## page instead, and says so.
func goes_back_on_escape() -> bool:
	if _page in [Page.REPORT, Page.SENT, Page.FAILED]:
		_show_page(Page.MENU)
		return true
	return false


## The Run Seed at the first page's foot, or null outside a run or on another page.
func run_seed_label() -> Label:
	return _run_seed_label


## Marks the Share Run Logs box [param is_on].
func show_share_logs(is_on: bool) -> void:
	_is_sharing = is_on
	if _share_box != null:
		_share_box.text = _box_text(is_on, SHARE_LOGS)


## The settings page's Share Run Logs box, or null on any other page or outside a playtest
## build.
func share_box() -> Button:
	return _share_box


## The button reading [param text] on the page showing, or null.
func button(text: String) -> Button:
	return _buttons.get(text, null) as Button


## Marks [param speed] as the Game Speed in use.
func show_game_speed(speed: GameSpeed.Speed) -> void:
	_speed = speed
	for shown: GameSpeed.Speed in _speed_buttons:
		_mark_speed(_speed_buttons[shown], shown == speed)


## The settings page's button for [param speed], or null on any other page.
func speed_button(speed: GameSpeed.Speed) -> Button:
	return _speed_buttons.get(speed, null) as Button


## Whether [param speed] is marked as the one in use.
func is_speed_chosen(speed: GameSpeed.Speed) -> bool:
	return _speed == speed


## Shows Auto-pass as on or off.
func show_auto_pass(is_on: bool) -> void:
	_is_auto_passing = is_on
	if _auto_pass != null:
		_auto_pass.text = _auto_pass_text()


## The settings page's Auto-pass box, or null on any other page.
func auto_pass_button() -> Button:
	return _auto_pass


## Shows Auto-tap (game glossary) as on or off in its box.
func show_auto_tap(is_on: bool) -> void:
	_is_auto_tapping = is_on
	if _auto_tap != null:
		_auto_tap.text = _box_text(is_on, AUTO_TAP)


## The Auto-tapping box: null except on the settings page.
func auto_tap_button() -> Button:
	return _auto_tap


## Shows the game as filling the screen or not in the Fullscreen box. While it does, no
## Window Size can be chosen.
func show_fullscreen(is_on: bool) -> void:
	_is_fullscreen = is_on
	if _fullscreen != null:
		_fullscreen.text = _box_text(is_on, FULLSCREEN)
	if _window_sizes != null:
		_window_sizes.disabled = is_on
	if is_on:
		_close_size_list()


## Shows the window as [param settings] have it where there is [param room] for a window:
## whether it fills the screen, the Window Sizes that fit, and the one in use.
func show_window_settings(settings: GameSettings, room: Vector2i) -> void:
	window_scales = GameWindow.scales_for(room)
	show_fullscreen(settings.is_fullscreen)
	show_window_scale(GameWindow.scale_in_use(settings.window_scale, room))


## The settings page's Fullscreen box, or null on any other page.
func fullscreen_button() -> Button:
	return _fullscreen


## Marks the Window Size of [param window_scale] as the one in use.
func show_window_scale(window_scale: int) -> void:
	_window_scale = window_scale
	if _window_sizes != null:
		_window_sizes.text = SIZE_FACE % GameWindow.name_of(window_scale)


## The face of the settings page's dropdown of the Window Sizes, which shows the one in use
## and opens and closes its list; null on any other page.
func window_size_button() -> Button:
	return _window_sizes


## Whether the dropdown's list is open.
func is_choosing_window_size() -> bool:
	return _size_list != null


## The open list's row for [param window_scale], or null while it is closed or offers no
## such size.
func window_size_row(window_scale: int) -> Button:
	return _size_rows.get(window_scale, null) as Button


## Where the open list is on the screen, or an empty rectangle while it is closed.
func window_size_list_rect() -> Rect2:
	if _size_list == null:
		return Rect2()
	var box: Control = _size_list.get_child(0) as Control
	return Rect2(box.position, box.size)


## Whether a row of the Controls Page waits for a key: the next key pressed is its, not the
## game's.
func is_waiting_for_key() -> bool:
	return _waiting != KeyBindings.NOTHING


## Gives [param keycode] to the row that waits for a key. Escape, which is never bound,
## only stops the row waiting.
func take_key(keycode: Key) -> void:
	if not is_waiting_for_key():
		return
	var is_bound: bool = key_bindings.bind(_waiting as KeyBindings.Action, keycode)
	_waiting = KeyBindings.NOTHING
	_show_page(Page.CONTROLS)
	if is_bound:
		keys_changed.emit()


## The Controls Page's button for [param action], which shows its key, or null on any other
## page.
func key_button(action: KeyBindings.Action) -> Button:
	return _key_buttons.get(action)


## Whether the Controls Page shows [param action] in red, as sharing its key.
func shows_shared(action: KeyBindings.Action) -> bool:
	return _key_labels.has(action) and _key_labels[action].get_theme_color("font_color") == SHARED


## The window of the page showing.
func window() -> Panel:
	return _window


## The "Game speed" heading of the settings page, or null on any other page.
func speed_heading() -> Label:
	return _speed_heading if is_instance_valid(_speed_heading) else null


## The gold ring on the button for [param speed], shown while it is the Game Speed in use;
## null on any other page.
func chosen_ring(speed: GameSpeed.Speed) -> Panel:
	var made: Button = speed_button(speed)
	return made.get_node(RING) as Panel if made != null else null


func window_rect() -> Rect2:
	return Rect2(_window.position, _window.size)


func _show_page(shown: Page) -> void:
	if _title_box != null:
		_keep_draft()
	_page = shown
	if shown != Page.CONTROLS:
		_waiting = KeyBindings.NOTHING
	_key_buttons.clear()
	_key_labels.clear()
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_buttons.clear()
	_speed_buttons.clear()
	_auto_pass = null
	_auto_tap = null
	_fullscreen = null
	_window_sizes = null
	_size_list = null
	_size_rows.clear()
	_share_box = null
	_run_seed_label = null
	_title_box = null
	_description_box = null
	_note = null
	_field_labels.clear()
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var title: String = "Paused"
	var names: Array[String] = [RESUME]
	if has_concede:
		names.append(CONCEDE)
	names.append(SETTINGS)
	if has_bug_report:
		names.append(REPORT_BUG)
	if has_misplay_report:
		names.append(REPORT_AI)
	names.append(QUIT)
	if _is_in_run and _can_abandon:
		names.append(ABANDON)
	if shown == Page.CONCEDE:
		title = "Concede this encounter?"
		names = [CONCEDE, BACK]
	elif shown == Page.QUIT and quit_warning != "":
		title = "Quit to the main menu?\n%s" % quit_warning
		names = [QUIT_NOW, BACK]
	elif shown == Page.QUIT:
		title = "Quit to the main menu?\nThis encounter will %s." % ("start over when you continue" if _is_in_run else "be lost")
		names = [QUIT_NOW, BACK]
	elif shown == Page.REPORT:
		title = REPORT_BUG if _report_kind == ReportPost.Kind.BUG else REPORT_AI
		names = [SEND, BACK]
	elif shown == Page.SENT:
		title = SENT_HEADING
		names = [OPEN_THREAD, BACK]
	elif shown == Page.FAILED:
		title = FAILED_HEADING
		names = [TRY_AGAIN, BACK]
	elif shown == Page.ABANDON:
		title = "Abandon this run?\nIt can't be continued."
		names = [ABANDON_NOW, BACK]
	elif shown == Page.SETTINGS:
		title = "Settings"
		names = [CONTROLS, OPEN_LOGS, BACK]
	elif shown == Page.CONTROLS:
		title = "Controls"
		names = [RESET_KEYS, BACK]
	# The settings page has six rows above its buttons: a heading, the speeds, Auto-pass,
	# Auto-tapping, Fullscreen and the Window Sizes. The Controls Page has a row for each
	# action. A playtest build's settings page has the Share Run Logs box under them. The
	# first page of a run's menu has a row under its buttons for the Run Seed.
	var rows_above: int = 0
	if shown == Page.SETTINGS:
		rows_above = 7 if has_share_box else 6
	elif shown == Page.CONTROLS:
		rows_above = KeyBindings.ACTIONS.size()
	var rows_below: int = 1 if shown == Page.MENU and _is_in_run else 0
	var rect: Rect2 = EncounterLayout.pause_rect(names.size() + rows_above + rows_below, _field)
	# A report's pages are wider, and its page has its boxes over its buttons.
	var above: float = rows_above * EncounterLayout.PAUSE_ROW
	if shown == Page.REPORT:
		above = _report_fields_height()
	if shown in [Page.REPORT, Page.SENT, Page.FAILED]:
		var report_size: Vector2 = Vector2(REPORT_WIDTH, rect.size.y + above)
		rect = Rect2(_field.position + (_field.size - report_size) / 2.0, report_size)
	_button_names = names.duplicate()
	_window = Panel.new()
	_window.position = rect.position
	_window.size = rect.size
	add_child(_window)
	WindowLook.shade(_window)
	_heading = Label.new()
	_heading.text = title
	_heading.position = Vector2(20, 14)
	_heading.size = Vector2(rect.size.x - 40, EncounterLayout.PAUSE_HEADING - 24)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_heading.add_theme_font_size_override("font_size", 32 if shown == Page.MENU else 23)
	if shown in [Page.SENT, Page.FAILED]:
		_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_window.add_child(_heading)
	for index: int in names.size():
		var made: Button = _button(names[index])
		made.position = Vector2(60, EncounterLayout.PAUSE_HEADING + above + index * EncounterLayout.PAUSE_ROW)
		made.size = Vector2(rect.size.x - 120, EncounterLayout.PAUSE_ROW - 12)
		_shade(made)
		_window.add_child(made)
		_buttons[names[index]] = made
	if shown == Page.MENU:
		if has_concede:
			_buttons[CONCEDE].disabled = not _can_concede
		if _is_in_run:
			_add_run_seed(rect.size.x, names.size())
	elif shown == Page.SETTINGS:
		_add_speeds(rect.size.x)
		_add_auto_pass(rect.size.x)
		_add_auto_tap(rect.size.x)
		_add_fullscreen(rect.size.x)
		_add_window_sizes(rect.size.x)
		if has_share_box:
			_add_share_box(rect.size.x)
	elif shown == Page.CONTROLS:
		_add_key_rows(rect.size.x)
	elif shown == Page.REPORT:
		_add_report_fields(rect.size.x)


## The height of the report page's boxes and muted line, over its buttons.
func _report_fields_height() -> float:
	return FIELD_NAME_HEIGHT * 2.0 + TITLE_HEIGHT + DESCRIPTION_HEIGHT + NOTE_HEIGHT + FIELD_GAP * 4.0


## The report page's boxes: the Title's name and box, "What happened?" and its box, each
## with its grayed hint, holding what was written, and the muted line saying what is sent.
## Send is grayed while the Title is empty, and reads Sending… while the report is sent.
func _add_report_fields(window_width: float) -> void:
	var draft: PackedStringArray = _drafts.get(_report_kind, PackedStringArray(["", ""]))
	var hints: Array = HINTS[_report_kind]
	var width: float = window_width - 120.0
	var top: float = EncounterLayout.PAUSE_HEADING
	_add_field_label(TITLE_FIELD, top, width)
	top += FIELD_NAME_HEIGHT
	_title_box = LineEdit.new()
	_title_box.max_length = TITLE_LIMIT
	_title_box.placeholder_text = hints[0]
	_title_box.text = draft[0]
	_title_box.position = Vector2(60, top)
	_title_box.size = Vector2(width, TITLE_HEIGHT)
	_style_box(_title_box)
	_title_box.text_changed.connect(func(_text: String) -> void: _keep_draft())
	_window.add_child(_title_box)
	top += TITLE_HEIGHT + FIELD_GAP
	_add_field_label(DESCRIPTION_FIELD, top, width)
	top += FIELD_NAME_HEIGHT
	_description_box = TextEdit.new()
	_description_box.placeholder_text = hints[1]
	_description_box.text = draft[1]
	_description_box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_description_box.position = Vector2(60, top)
	_description_box.size = Vector2(width, DESCRIPTION_HEIGHT)
	_style_box(_description_box)
	_description_box.text_changed.connect(_on_description_changed)
	_window.add_child(_description_box)
	top += DESCRIPTION_HEIGHT + FIELD_GAP
	_note = Label.new()
	_note.text = SENDS_PICTURE if not _is_in_run else (SENDS_AI_LOG if _report_kind == ReportPost.Kind.MISPLAY else SENDS_RUN_LOG)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_note.add_theme_font_size_override("font_size", NOTE_FONT_SIZE)
	_note.add_theme_color_override("font_color", CreditsScreen.MUTED)
	_note.position = Vector2(60, top)
	_note.size = Vector2(width, NOTE_HEIGHT)
	_window.add_child(_note)
	_show_send()
	# Typing goes to the Title at once; once drawn, if the page still shows it.
	var box: LineEdit = _title_box
	(func() -> void:
		if is_instance_valid(box) and box.is_inside_tree() and box.is_visible_in_tree():
			box.grab_focus()).call_deferred()


func _add_field_label(text: String, top: float, width: float) -> void:
	var label: Label = Label.new()
	label.text = text
	label.position = Vector2(60, top)
	label.size = Vector2(width, FIELD_NAME_HEIGHT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.add_theme_font_size_override("font_size", FIELD_FONT_SIZE)
	label.modulate = Color(1, 1, 1, 0.8)
	_window.add_child(label)
	_field_labels.append(label)


## A report's box, near-black inside an edge of the Steel Rim's steel, as the Window Sizes'
## list is, its hint grayed.
func _style_box(box: Control) -> void:
	for state: String in ["normal", "focus", "read_only"]:
		var flat: StyleBoxFlat = StyleBoxFlat.new()
		flat.bg_color = WindowLook.EDGE
		flat.border_color = WindowLook.STEEL
		flat.set_border_width_all(WindowLook.RIM_BAND)
		flat.set_content_margin_all(10)
		box.add_theme_stylebox_override(state, flat)
	box.add_theme_font_size_override("font_size", FIELD_FONT_SIZE)
	box.add_theme_color_override("font_placeholder_color", HINT)


## "What happened?" takes no more than DESCRIPTION_LIMIT characters, typed or pasted.
func _on_description_changed() -> void:
	if _description_box.text.length() > DESCRIPTION_LIMIT:
		_description_box.text = _description_box.text.left(DESCRIPTION_LIMIT)
		_description_box.set_caret_line(_description_box.get_line_count() - 1)
		_description_box.set_caret_column(_description_box.get_line(_description_box.get_line_count() - 1).length())
	_keep_draft()


func _keep_draft() -> void:
	if _title_box == null or _description_box == null:
		return
	_drafts[_report_kind] = PackedStringArray([_title_box.text, _description_box.text])
	_show_send()


## Send: grayed while the Title is empty or only spaces, and reading Sending… while the report
## is sent.
func _show_send() -> void:
	var send: Button = button(SEND)
	if send == null or _title_box == null:
		return
	send.text = SENDING if _is_sending else SEND
	send.disabled = _is_sending or _title_box.text.strip_edges() == ""


## Sends what is written for the report showing, unless it is already being sent.
func _send_report() -> void:
	# "What happened?" says it has changed only at the end of the frame: what it holds now is
	# what is sent.
	_keep_draft()
	var draft: PackedStringArray = _drafts.get(_report_kind, PackedStringArray(["", ""]))
	if _is_sending or draft[0].strip_edges() == "":
		return
	_is_sending = true
	_sending_kind = _report_kind
	_show_send()
	report_sent.emit(_report_kind, draft[0].strip_edges(), draft[1].strip_edges())


## The Controls Page's rows: each action's name, and a button showing its key that waits for
## another when pressed. An action that shares its key is red.
func _add_key_rows(window_width: float) -> void:
	for index: int in KeyBindings.ACTIONS.size():
		var action: KeyBindings.Action = KeyBindings.ACTIONS[index]
		var top: float = EncounterLayout.PAUSE_HEADING + index * EncounterLayout.PAUSE_ROW
		var label: Label = Label.new()
		label.text = KeyBindings.name_of(action)
		label.position = Vector2(40, top)
		label.size = Vector2(180, EncounterLayout.PAUSE_ROW - 12)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 21)
		_window.add_child(label)
		_key_labels[action] = label
		var made: Button = _button(WAITING if action == _waiting else key_bindings.label_of(action))
		made.position = Vector2(230, top)
		made.size = Vector2(window_width - 270, EncounterLayout.PAUSE_ROW - 12)
		_shade(made)
		# A key with a long name, as a media key has, shrinks to stay on its button.
		var room: float = made.size.x - made.get_theme_stylebox("normal").get_minimum_size().x
		made.add_theme_font_size_override("font_size",
			UiText.fitting_line_size(made.text, made.get_theme_font("font"), room, KEY_FONT_SIZE, SMALLEST_KEY_FONT))
		made.clip_text = true
		made.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		made.pressed.connect(_on_key_row_pressed.bind(action))
		_window.add_child(made)
		_key_buttons[action] = made
		if key_bindings.is_shared(action) and action != _waiting:
			label.add_theme_color_override("font_color", SHARED)
			for color: String in ["font_color", "font_hover_color", "font_pressed_color"]:
				made.add_theme_color_override(color, SHARED)


func _on_key_row_pressed(action: KeyBindings.Action) -> void:
	_waiting = action
	_show_page(Page.CONTROLS)


## The settings page's Game Speed: a heading, and under it a button for each speed, slowest
## at the left, the one in use with a gold border.
func _add_speeds(window_width: float) -> void:
	var heading: Label = Label.new()
	heading.text = SPEED_HEADING
	heading.position = Vector2(60, EncounterLayout.PAUSE_HEADING)
	heading.size = Vector2(window_width - 120, EncounterLayout.PAUSE_ROW - 12)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	heading.add_theme_font_size_override("font_size", 19)
	heading.modulate = Color(1, 1, 1, 0.8)
	_window.add_child(heading)
	_speed_heading = heading
	var count: int = GameSpeed.ALL.size()
	var width: float = (window_width - 120 - SPEED_GAP * (count - 1)) / count
	for index: int in count:
		var speed: GameSpeed.Speed = GameSpeed.ALL[index]
		var made: Button = _button(GameSpeed.name_of(speed), 17)
		made.position = Vector2(60 + index * (width + SPEED_GAP), EncounterLayout.PAUSE_HEADING + EncounterLayout.PAUSE_ROW)
		made.size = Vector2(width, EncounterLayout.PAUSE_ROW - 12)
		_shade(made)
		# The ring is painted round the button's own plate, so its corners are the button's.
		var ring: Panel = Panel.new()
		ring.name = RING
		ring.size = made.size
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ring.add_theme_stylebox_override("panel", _chosen_ring_of(made))
		made.add_child(ring)
		made.pressed.connect(_on_speed_pressed.bind(speed))
		_window.add_child(made)
		_speed_buttons[speed] = made
		_mark_speed(made, speed == _speed)


## The settings page's Auto-pass box, under the speeds.
func _add_auto_pass(window_width: float) -> void:
	_auto_pass = _button(_auto_pass_text(), 19)
	_auto_pass.position = Vector2(60, EncounterLayout.PAUSE_HEADING + EncounterLayout.PAUSE_ROW * 2.0)
	_auto_pass.size = Vector2(window_width - 120, EncounterLayout.PAUSE_ROW - 12)
	_shade(_auto_pass)
	_auto_pass.pressed.connect(_on_auto_pass_pressed)
	_window.add_child(_auto_pass)


func _auto_pass_text() -> String:
	return _box_text(_is_auto_passing, AUTO_PASS)


## The settings page's Auto-tapping box, under Auto-pass.
func _add_auto_tap(window_width: float) -> void:
	_auto_tap = _button(_box_text(_is_auto_tapping, AUTO_TAP), 19)
	_auto_tap.position = Vector2(60, EncounterLayout.PAUSE_HEADING + EncounterLayout.PAUSE_ROW * 3.0)
	_auto_tap.size = Vector2(window_width - 120, EncounterLayout.PAUSE_ROW - 12)
	_shade(_auto_tap)
	_auto_tap.pressed.connect(_on_auto_tap_pressed)
	_window.add_child(_auto_tap)


## The settings page's Fullscreen box, under Auto-tapping.
func _add_fullscreen(window_width: float) -> void:
	_fullscreen = _button(_box_text(_is_fullscreen, FULLSCREEN), 19)
	_fullscreen.position = Vector2(60, EncounterLayout.PAUSE_HEADING + EncounterLayout.PAUSE_ROW * 4.0)
	_fullscreen.size = Vector2(window_width - 120, EncounterLayout.PAUSE_ROW - 12)
	_shade(_fullscreen)
	_fullscreen.pressed.connect(func() -> void:
		show_fullscreen(not _is_fullscreen)
		fullscreen_chosen.emit(_is_fullscreen))
	_window.add_child(_fullscreen)


## The settings page's dropdown of the Window Sizes, under Fullscreen: a button showing the
## one in use, which opens a list of them all under it. Grayed while the game fills the
## screen. The list is the menu's own and not Godot's: that one is a window of its own, and
## its words are cut short wherever the game is not drawn at its full size.
func _add_window_sizes(window_width: float) -> void:
	_window_sizes = _button(SIZE_FACE % GameWindow.name_of(_window_scale), SIZES_FONT_SIZE)
	_window_sizes.position = Vector2(60, EncounterLayout.PAUSE_HEADING + EncounterLayout.PAUSE_ROW * 5.0)
	_window_sizes.size = Vector2(window_width - 120, EncounterLayout.PAUSE_ROW - 12)
	_shade(_window_sizes)
	_window_sizes.disabled = _is_fullscreen
	_window_sizes.pressed.connect(func() -> void:
		if is_choosing_window_size():
			_close_size_list()
		else:
			_open_size_list())
	_window.add_child(_window_sizes)


## Opens the dropdown's list under its face: a row for each Window Size offered, smallest
## first, near-black inside an edge of the Steel Rim's steel, the row under the cursor in
## the buttons' gray. It lies over the rest of the menu, and a click anywhere else closes
## it without choosing.
func _open_size_list() -> void:
	_size_list = Control.new()
	_size_list.set_anchors_preset(Control.PRESET_FULL_RECT)
	_size_list.mouse_filter = Control.MOUSE_FILTER_STOP
	_size_list.gui_input.connect(func(event: InputEvent) -> void:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click != null and click.pressed:
			_close_size_list())
	add_child(_size_list)
	var box: Panel = Panel.new()
	var edge: StyleBoxFlat = StyleBoxFlat.new()
	edge.bg_color = WindowLook.EDGE
	edge.border_color = WindowLook.STEEL
	edge.set_border_width_all(WindowLook.RIM_BAND)
	box.add_theme_stylebox_override("panel", edge)
	box.position = _window.position + _window_sizes.position + Vector2(0, _window_sizes.size.y)
	box.size = Vector2(_window_sizes.size.x, window_scales.size() * SIZE_ROW + SIZE_LIST_MARGIN * 2.0)
	_size_list.add_child(box)
	for index: int in window_scales.size():
		var window_scale: int = window_scales[index]
		var row: Button = Button.new()
		row.text = GameWindow.name_of(window_scale)
		row.focus_mode = Control.FOCUS_NONE
		row.add_theme_font_size_override("font_size", SIZES_FONT_SIZE)
		for state: String in ["normal", "hover", "pressed"]:
			var flat: StyleBoxFlat = StyleBoxFlat.new()
			flat.bg_color = WindowLook.EDGE if state == "normal" else WindowLook.BUTTON
			row.add_theme_stylebox_override(state, flat)
		row.position = Vector2(SIZE_LIST_MARGIN, SIZE_LIST_MARGIN + index * SIZE_ROW)
		row.size = Vector2(box.size.x - SIZE_LIST_MARGIN * 2.0, SIZE_ROW)
		row.pressed.connect(func() -> void:
			_close_size_list()
			show_window_scale(window_scale)
			window_scale_chosen.emit(window_scale))
		box.add_child(row)
		_size_rows[window_scale] = row


func _close_size_list() -> void:
	if _size_list == null:
		return
	_size_list.queue_free()
	_size_list = null
	_size_rows.clear()


## The settings page's Share Run Logs box, under the Window Sizes.
func _add_share_box(window_width: float) -> void:
	_share_box = _button(_box_text(_is_sharing, SHARE_LOGS), 19)
	_share_box.position = Vector2(60, EncounterLayout.PAUSE_HEADING + EncounterLayout.PAUSE_ROW * 6.0)
	_share_box.size = Vector2(window_width - 120, EncounterLayout.PAUSE_ROW - 12)
	_shade(_share_box)
	_share_box.pressed.connect(func() -> void:
		show_share_logs(not _is_sharing)
		share_logs_chosen.emit(_is_sharing))
	_window.add_child(_share_box)


## The Run Seed, muted, in the row under the first page's [param button_count] buttons.
func _add_run_seed(window_width: float, button_count: int) -> void:
	_run_seed_label = Label.new()
	_run_seed_label.text = RUN_SEED % _run_seed
	_run_seed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_run_seed_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_run_seed_label.add_theme_font_size_override("font_size", RUN_SEED_SIZE)
	_run_seed_label.add_theme_color_override("font_color", CreditsScreen.MUTED)
	_run_seed_label.position = Vector2(20, EncounterLayout.PAUSE_HEADING + button_count * EncounterLayout.PAUSE_ROW)
	_run_seed_label.size = Vector2(window_width - 40, EncounterLayout.PAUSE_ROW - 12)
	_window.add_child(_run_seed_label)


func _on_auto_tap_pressed() -> void:
	show_auto_tap(not _is_auto_tapping)
	auto_tap_chosen.emit(_is_auto_tapping)


static func _box_text(is_on: bool, text: String) -> String:
	return ("☑" if is_on else "☐") + "  " + text


func _on_auto_pass_pressed() -> void:
	show_auto_pass(not _is_auto_passing)
	auto_pass_chosen.emit(_is_auto_passing)


func _mark_speed(made: Button, is_chosen: bool) -> void:
	made.get_node(RING).visible = is_chosen


func _on_speed_pressed(speed: GameSpeed.Speed) -> void:
	show_game_speed(speed)
	speed_chosen.emit(speed)


func _button(text: String, font_size: int = 21) -> Button:
	var made: Button = Button.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	made.add_theme_font_size_override("font_size", font_size)
	if [RESUME, CONCEDE, SETTINGS, QUIT, BACK, QUIT_NOW, CONTROLS, RESET_KEYS, ABANDON, ABANDON_NOW, OPEN_LOGS,
			REPORT_BUG, REPORT_AI, SEND, OPEN_THREAD, TRY_AGAIN].has(text):
		made.pressed.connect(_on_pressed.bind(text))
	return made


## The gold ring round [param made], shaped as the plate it is drawn with. Painted once for
## each plate.
static func _chosen_ring_of(made: Button) -> StyleBoxTexture:
	var plate: StyleBoxTexture = made.get_theme_stylebox("normal") as StyleBoxTexture
	var key: int = plate.get_instance_id()
	if not _rings.has(key):
		_rings[key] = DitherShading.ring_round(plate, RING_WIDTH, CHOSEN)
	return _rings[key]


## Dither Shades [param made], its size already set, as the Spoils screen's buttons are,
## and in the Inspector's gray while it cannot be pressed.
static func _shade(made: Button) -> void:
	ButtonShading.shade(made, WindowLook.BUTTON, Inspector.palette().button_disabled)


func _on_pressed(text: String) -> void:
	if text == RESUME:
		resume_pressed.emit()
	elif text == BACK and _page == Page.CONTROLS:
		_show_page(Page.SETTINGS)
	elif text == BACK and _page == Page.FAILED:
		_show_page(Page.REPORT)
	elif text == REPORT_BUG or text == REPORT_AI:
		_report_kind = ReportPost.Kind.BUG if text == REPORT_BUG else ReportPost.Kind.MISPLAY
		_show_page(Page.REPORT)
	elif text == SEND:
		_send_report()
	elif text == TRY_AGAIN:
		_show_page(Page.REPORT)
		_send_report()
	elif text == OPEN_THREAD:
		open_thread_pressed.emit()
	elif text == CONTROLS:
		_show_page(Page.CONTROLS)
	elif text == RESET_KEYS:
		key_bindings.reset()
		_waiting = KeyBindings.NOTHING
		_show_page(Page.CONTROLS)
		keys_changed.emit()
	elif text == BACK:
		_show_page(Page.MENU)
	elif text == QUIT and asks_before_quitting:
		_show_page(Page.QUIT)
	elif text == QUIT:
		quit_confirmed.emit()
	elif text == ABANDON:
		_show_page(Page.ABANDON)
	elif text == ABANDON_NOW:
		abandon_confirmed.emit()
	elif text == OPEN_LOGS:
		open_logs_pressed.emit()
	elif text == SETTINGS:
		_show_page(Page.SETTINGS)
	elif text == QUIT_NOW:
		quit_confirmed.emit()
	elif text == CONCEDE and _page == Page.MENU:
		_show_page(Page.CONCEDE)
	elif text == CONCEDE:
		concede_confirmed.emit()
