extends GutTest
## The Pause Menu offers Resume, Concede, Settings and Quit, and asks once more before
## conceding or quitting.

const FIELD: Rect2 = Rect2(352, 86, 1386, 806)
const PASS: KeyBindings.Action = KeyBindings.Action.PASS

var _events: Array[String] = []


func before_each() -> void:
	_events.clear()


func after_each() -> void:
	await wait_process_frames(2)


func test_it_is_hidden_until_opened_and_covers_the_screen_while_open() -> void:
	var menu: PauseMenu = _menu()
	assert_false(menu.is_open())

	menu.open(FIELD, true)

	assert_true(menu.is_open())
	assert_eq(menu.mouse_filter, Control.MOUSE_FILTER_STOP, "Nothing under it can be clicked.")
	assert_eq(menu.anchor_right, 1.0)
	assert_eq(menu.anchor_bottom, 1.0)
	assert_eq(menu.window_rect(), EncounterLayout.pause_rect(4, FIELD))

	menu.close()
	assert_false(menu.is_open())


func test_its_first_page_has_four_rows() -> void:
	var menu: PauseMenu = _menu()
	menu.open(FIELD, true)

	assert_eq(menu.page(), PauseMenu.Page.MENU)
	assert_eq(menu.heading_text(), "Paused")
	for text: String in [PauseMenu.RESUME, PauseMenu.CONCEDE, PauseMenu.SETTINGS, PauseMenu.QUIT]:
		assert_not_null(menu.button(text), text)
	assert_false(menu.button(PauseMenu.SETTINGS).disabled)
	assert_false(menu.button(PauseMenu.RESUME).disabled)
	assert_false(menu.button(PauseMenu.CONCEDE).disabled)
	assert_false(menu.button(PauseMenu.QUIT).disabled)
	assert_null(menu.button(PauseMenu.BACK))
	assert_lt(menu.button(PauseMenu.RESUME).position.y, menu.button(PauseMenu.CONCEDE).position.y)
	assert_lt(menu.button(PauseMenu.SETTINGS).position.y, menu.button(PauseMenu.QUIT).position.y)


func test_resume_says_so_at_once() -> void:
	var menu: PauseMenu = _menu()
	menu.open(FIELD, true)

	menu.button(PauseMenu.RESUME).pressed.emit()

	assert_eq(_events, ["resume"] as Array[String])


func test_concede_asks_once_more_before_it_is_confirmed() -> void:
	var menu: PauseMenu = _menu()
	menu.open(FIELD, true)

	menu.button(PauseMenu.CONCEDE).pressed.emit()

	assert_eq(_events.size(), 0, "Nothing happens on the first press.")
	assert_eq(menu.page(), PauseMenu.Page.CONCEDE)
	assert_eq(menu.heading_text(), "Concede this encounter?")
	assert_null(menu.button(PauseMenu.RESUME))
	assert_eq(menu.window_rect(), EncounterLayout.pause_rect(2, FIELD))

	menu.button(PauseMenu.CONCEDE).pressed.emit()

	assert_eq(_events, ["concede"] as Array[String])


func test_quit_asks_once_more_before_it_is_confirmed() -> void:
	var menu: PauseMenu = _menu()
	menu.open(FIELD, true)

	menu.button(PauseMenu.QUIT).pressed.emit()

	assert_eq(_events.size(), 0)
	assert_eq(menu.page(), PauseMenu.Page.QUIT)
	assert_string_contains(menu.heading_text(), "This encounter will be lost.")

	menu.button(PauseMenu.QUIT_NOW).pressed.emit()

	assert_eq(_events, ["quit"] as Array[String])


func test_back_returns_to_the_first_page_from_either_question() -> void:
	var menu: PauseMenu = _menu()
	menu.open(FIELD, true)

	menu.button(PauseMenu.CONCEDE).pressed.emit()
	menu.button(PauseMenu.BACK).pressed.emit()
	assert_eq(menu.page(), PauseMenu.Page.MENU)
	menu.button(PauseMenu.QUIT).pressed.emit()
	menu.button(PauseMenu.BACK).pressed.emit()

	assert_eq(menu.page(), PauseMenu.Page.MENU)
	assert_eq(_events.size(), 0)
	assert_not_null(menu.button(PauseMenu.RESUME))


func test_it_reopens_on_its_first_page() -> void:
	var menu: PauseMenu = _menu()
	menu.open(FIELD, true)
	menu.button(PauseMenu.QUIT).pressed.emit()
	menu.close()

	menu.open(FIELD, true)

	assert_eq(menu.page(), PauseMenu.Page.MENU)


func test_concede_is_grayed_out_once_the_encounter_is_over() -> void:
	var menu: PauseMenu = _menu()

	menu.open(FIELD, false)

	assert_true(menu.button(PauseMenu.CONCEDE).disabled)
	assert_false(menu.button(PauseMenu.QUIT).disabled)


func test_settings_opens_a_page_with_the_game_speeds_and_the_one_in_use_marked() -> void:
	var menu: PauseMenu = _menu()
	menu.show_game_speed(GameSpeed.Speed.FAST)
	menu.open(FIELD, true)

	menu.button(PauseMenu.SETTINGS).pressed.emit()

	assert_eq(menu.page(), PauseMenu.Page.SETTINGS)
	assert_eq(menu.heading_text(), "Settings")
	assert_not_null(menu.button(PauseMenu.BACK))
	assert_null(menu.button(PauseMenu.RESUME))
	var last_x: float = -1.0
	for speed: GameSpeed.Speed in GameSpeed.ALL:
		var made: Button = menu.speed_button(speed)
		assert_eq(made.text, GameSpeed.name_of(speed))
		assert_eq(menu.is_speed_chosen(speed), speed == GameSpeed.Speed.FAST, made.text)
		assert_gt(made.position.x, last_x, "Slowest at the left.")
		assert_true(Rect2(Vector2.ZERO, menu.window_rect().size).encloses(Rect2(made.position, made.size)), made.text)
		last_x = made.position.x
	assert_lt(menu.speed_button(GameSpeed.Speed.SLOW).position.y, menu.button(PauseMenu.BACK).position.y)


func test_the_game_speed_heading_is_centered_over_the_speeds() -> void:
	var menu: PauseMenu = _menu()
	menu.open(FIELD, true)
	assert_null(menu.speed_heading(), "On the settings page only.")

	menu.button(PauseMenu.SETTINGS).pressed.emit()

	var heading: Label = menu.speed_heading()
	assert_eq(heading.text, "Game speed")
	assert_eq(heading.horizontal_alignment, HORIZONTAL_ALIGNMENT_CENTER)
	var first: Button = menu.speed_button(GameSpeed.ALL[0])
	var last: Button = menu.speed_button(GameSpeed.ALL[-1])
	assert_almost_eq(heading.position.x + heading.size.x / 2.0, (first.position.x + last.position.x + last.size.x) / 2.0, 0.01,
		"Over the middle of the row of speeds.")


func test_pressing_a_speed_says_so_and_marks_it() -> void:
	var menu: PauseMenu = _menu()
	var chosen: Array[GameSpeed.Speed] = []
	menu.speed_chosen.connect(func(speed: GameSpeed.Speed) -> void: chosen.append(speed))
	menu.open(FIELD, true)
	menu.button(PauseMenu.SETTINGS).pressed.emit()
	assert_true(menu.is_speed_chosen(GameSpeed.Speed.NORMAL), "Normal until it is told otherwise.")

	menu.speed_button(GameSpeed.Speed.BLAZING).pressed.emit()

	assert_eq(chosen, [GameSpeed.Speed.BLAZING] as Array[GameSpeed.Speed])
	assert_eq(menu.page(), PauseMenu.Page.SETTINGS, "The page stays up.")
	assert_true(menu.is_speed_chosen(GameSpeed.Speed.BLAZING))
	assert_false(menu.is_speed_chosen(GameSpeed.Speed.NORMAL))

	menu.button(PauseMenu.BACK).pressed.emit()
	assert_eq(menu.page(), PauseMenu.Page.MENU)
	assert_null(menu.speed_button(GameSpeed.Speed.FAST), "The speeds are on the settings page only.")


func test_the_settings_page_has_an_auto_pass_box_under_the_speeds() -> void:
	var menu: PauseMenu = _menu()
	var chosen: Array[bool] = []
	menu.auto_pass_chosen.connect(func(is_on: bool) -> void: chosen.append(is_on))
	menu.open(FIELD, true)
	assert_null(menu.auto_pass_button(), "It is on the settings page only.")

	menu.button(PauseMenu.SETTINGS).pressed.emit()

	var box: Button = menu.auto_pass_button()
	assert_eq(box.text, "☑  Auto-pass", "On until it is told otherwise.")
	assert_gt(box.position.y, menu.speed_button(GameSpeed.Speed.SLOW).position.y)
	assert_lt(box.position.y, menu.button(PauseMenu.BACK).position.y)
	assert_true(Rect2(Vector2.ZERO, menu.window_rect().size).encloses(Rect2(box.position, box.size)))

	box.pressed.emit()

	assert_eq(chosen, [false] as Array[bool])
	assert_eq(menu.auto_pass_button().text, "☐  Auto-pass")
	assert_eq(menu.page(), PauseMenu.Page.SETTINGS, "The page stays up.")


func test_the_settings_page_has_an_auto_tapping_box_under_auto_pass() -> void:
	var menu: PauseMenu = _menu()
	var chosen: Array[bool] = []
	menu.auto_tap_chosen.connect(func(is_on: bool) -> void: chosen.append(is_on))
	menu.open(FIELD, true)
	assert_null(menu.auto_tap_button(), "It is on the settings page only.")

	menu.button(PauseMenu.SETTINGS).pressed.emit()

	var box: Button = menu.auto_tap_button()
	assert_eq(box.text, "☑  Auto-tapping", "On until it is told otherwise.")
	assert_gt(box.position.y, menu.auto_pass_button().position.y + menu.auto_pass_button().size.y - 1.0)
	assert_lt(box.position.y + box.size.y, menu.button(PauseMenu.BACK).position.y + 1.0)
	assert_true(Rect2(Vector2.ZERO, menu.window_rect().size).encloses(Rect2(box.position, box.size)))

	box.pressed.emit()

	assert_eq(chosen, [false] as Array[bool])
	assert_eq(menu.auto_tap_button().text, "☐  Auto-tapping")
	assert_eq(menu.auto_pass_button().text, "☑  Auto-pass", "Each box is its own.")
	assert_eq(menu.page(), PauseMenu.Page.SETTINGS, "The page stays up.")
	menu.show_auto_tap(true)
	assert_eq(menu.auto_tap_button().text, "☑  Auto-tapping")


func test_the_settings_page_has_a_fullscreen_box_under_auto_tapping() -> void:
	var menu: PauseMenu = _menu()
	var chosen: Array[bool] = []
	menu.fullscreen_chosen.connect(func(is_on: bool) -> void: chosen.append(is_on))
	menu.open(FIELD, true)
	assert_null(menu.fullscreen_button(), "It is on the settings page only.")

	menu.button(PauseMenu.SETTINGS).pressed.emit()

	var box: Button = menu.fullscreen_button()
	assert_eq(box.text, "☐  Fullscreen", "Off until it is told otherwise.")
	assert_gt(box.position.y, menu.auto_tap_button().position.y + menu.auto_tap_button().size.y - 1.0)
	assert_lt(box.position.y + box.size.y, menu.button(PauseMenu.CONTROLS).position.y + 1.0)
	assert_true(Rect2(Vector2.ZERO, menu.window_rect().size).encloses(Rect2(box.position, box.size)))

	box.pressed.emit()

	assert_eq(chosen, [true] as Array[bool])
	assert_eq(menu.fullscreen_button().text, "☑  Fullscreen")
	assert_eq(menu.auto_tap_button().text, "☑  Auto-tapping", "Each box is its own.")
	assert_eq(menu.page(), PauseMenu.Page.SETTINGS, "The page stays up.")
	menu.show_fullscreen(false)
	assert_eq(menu.fullscreen_button().text, "☐  Fullscreen")


func test_the_settings_page_has_a_dropdown_of_the_window_sizes_under_fullscreen() -> void:
	var menu: PauseMenu = _menu()
	menu.window_scales = [4, 5, 6]
	menu.show_window_scale(5)
	menu.open(FIELD, true)
	assert_null(menu.window_size_button(), "It is on the settings page only.")

	menu.button(PauseMenu.SETTINGS).pressed.emit()

	var face: Button = menu.window_size_button()
	assert_eq(face.text, "1600 × 900  ▾", "Its face shows the one in use.")
	assert_false(face.disabled)
	assert_false(menu.is_choosing_window_size(), "Its list is closed until it is pressed.")
	assert_null(menu.window_size_row(5))
	assert_gt(face.position.y, menu.fullscreen_button().position.y + menu.fullscreen_button().size.y - 1.0)
	assert_lt(face.position.y + face.size.y, menu.button(PauseMenu.CONTROLS).position.y + 1.0)
	assert_true(Rect2(Vector2.ZERO, menu.window_rect().size).encloses(Rect2(face.position, face.size)))


func test_pressing_the_dropdown_opens_a_list_of_every_window_size_under_it() -> void:
	var menu: PauseMenu = _menu()
	menu.window_scales = [4, 5, 6]
	menu.show_window_scale(5)
	menu.open(FIELD, true)
	menu.button(PauseMenu.SETTINGS).pressed.emit()

	menu.window_size_button().pressed.emit()

	assert_true(menu.is_choosing_window_size())
	var names: Array[String] = []
	var tops: Array[float] = []
	for window_scale: int in [4, 5, 6]:
		names.append(menu.window_size_row(window_scale).text)
		tops.append(menu.window_size_row(window_scale).position.y)
	assert_eq(names, ["1280 × 720", "1600 × 900", "1920 × 1080"] as Array[String])
	assert_true(tops[0] < tops[1] and tops[1] < tops[2], "Smallest first.")
	assert_null(menu.window_size_row(7), "Only the sizes offered have a row.")
	var face: Button = menu.window_size_button()
	var list: Rect2 = menu.window_size_list_rect()
	assert_eq(list.position, menu.window_rect().position + face.position + Vector2(0, face.size.y), "Right under its face,")
	assert_eq(list.size.x, face.size.x, "and as wide.")
	var last: Button = menu.window_size_row(6)
	assert_true(Rect2(Vector2.ZERO, list.size).encloses(Rect2(last.position, last.size)), "Every row is inside it.")

	menu.window_size_button().pressed.emit()

	assert_false(menu.is_choosing_window_size(), "Pressing the face again closes it.")


func test_choosing_a_window_size_says_so_shows_it_and_closes_the_list() -> void:
	var menu: PauseMenu = _menu()
	var chosen: Array[int] = []
	menu.window_scale_chosen.connect(func(window_scale: int) -> void: chosen.append(window_scale))
	menu.window_scales = [4, 5, 6]
	menu.show_window_scale(5)
	menu.open(FIELD, true)
	menu.button(PauseMenu.SETTINGS).pressed.emit()
	menu.window_size_button().pressed.emit()

	menu.window_size_row(6).pressed.emit()

	assert_eq(chosen, [6] as Array[int], "It says which Window Scale was chosen.")
	assert_eq(menu.window_size_button().text, "1920 × 1080  ▾")
	assert_false(menu.is_choosing_window_size())
	assert_eq(menu.page(), PauseMenu.Page.SETTINGS, "The page stays up.")
	menu.show_window_scale(4)
	assert_eq(menu.window_size_button().text, "1280 × 720  ▾")


func test_a_click_anywhere_else_closes_the_list_without_choosing() -> void:
	var menu: PauseMenu = _menu()
	var chosen: Array[int] = []
	menu.window_scale_chosen.connect(func(window_scale: int) -> void: chosen.append(window_scale))
	menu.window_scales = [4, 5]
	menu.open(FIELD, true)
	menu.button(PauseMenu.SETTINGS).pressed.emit()
	menu.window_size_button().pressed.emit()
	var catcher: Control = menu.window_size_row(4).get_parent().get_parent() as Control
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true

	catcher.gui_input.emit(click)

	assert_false(menu.is_choosing_window_size())
	assert_eq(chosen, [] as Array[int])
	assert_eq(catcher.mouse_filter, Control.MOUSE_FILTER_STOP, "Nothing under the open list is pressed.")


func test_no_window_size_can_be_chosen_while_the_game_fills_the_screen() -> void:
	var menu: PauseMenu = _menu()
	menu.window_scales = [4, 5]
	menu.show_fullscreen(true)
	menu.open(FIELD, true)
	menu.button(PauseMenu.SETTINGS).pressed.emit()
	assert_eq(menu.fullscreen_button().text, "☑  Fullscreen")
	assert_true(menu.window_size_button().disabled)

	menu.fullscreen_button().pressed.emit()

	assert_false(menu.window_size_button().disabled)
	menu.window_size_button().pressed.emit()
	menu.fullscreen_button().pressed.emit()
	assert_true(menu.window_size_button().disabled)
	assert_false(menu.is_choosing_window_size(), "Filling the screen closes the list.")


func test_the_auto_pass_box_shows_what_it_is_told() -> void:
	var menu: PauseMenu = _menu()
	menu.show_auto_pass(false)
	menu.open(FIELD, true)

	menu.button(PauseMenu.SETTINGS).pressed.emit()

	assert_eq(menu.auto_pass_button().text, "☐  Auto-pass")


func test_the_window_is_drawn_as_the_spoils_screens_is() -> void:
	var menu: PauseMenu = _menu()
	menu.open(FIELD, true)
	var window: Panel = menu.window()
	assert_eq(window.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_true(_same(window.get_theme_stylebox("panel"), WindowLook.plate(int(window.size.y))))
	menu.button(PauseMenu.SETTINGS).pressed.emit()
	window = menu.window()
	assert_eq((window.get_theme_stylebox("panel") as StyleBoxTexture).texture.get_height(), int(window.size.y),
		"Each page's window is painted for its own height.")


func test_every_button_is_dithered_as_the_spoils_screens_and_keeps_its_size() -> void:
	var menu: PauseMenu = _menu()
	menu.open(FIELD, false)
	var palette: InspectorParts.Palette = Inspector.palette()
	var pages: Array[Array] = [[PauseMenu.RESUME, PauseMenu.CONCEDE, PauseMenu.SETTINGS, PauseMenu.QUIT]]
	for text: String in pages[0]:
		_is_dithered(menu.button(text), palette)
	assert_true(menu.button(PauseMenu.CONCEDE).disabled)
	menu.button(PauseMenu.SETTINGS).pressed.emit()
	for text: String in [PauseMenu.CONTROLS, PauseMenu.BACK]:
		_is_dithered(menu.button(text), palette)
	_is_dithered(menu.auto_pass_button(), palette)
	_is_dithered(menu.auto_tap_button(), palette)
	_is_dithered(menu.fullscreen_button(), palette)
	_is_dithered(menu.window_size_button(), palette)
	for speed: GameSpeed.Speed in GameSpeed.ALL:
		_is_dithered(menu.speed_button(speed), palette)
	menu.button(PauseMenu.CONTROLS).pressed.emit()
	_is_dithered(menu.key_button(PASS), palette)
	await wait_process_frames(1)
	var row: float = EncounterLayout.PAUSE_ROW - 12
	assert_eq(menu.button(PauseMenu.BACK).size, Vector2(menu.window_rect().size.x - 120, row), "No button grows.")
	assert_eq(menu.key_button(PASS).size.y, row)


func test_the_speed_in_use_has_a_gold_ring_and_pressing_another_moves_it() -> void:
	var menu: PauseMenu = _menu()
	menu.show_game_speed(GameSpeed.Speed.NORMAL)
	menu.open(FIELD, true)
	menu.button(PauseMenu.SETTINGS).pressed.emit()
	for speed: GameSpeed.Speed in GameSpeed.ALL:
		assert_eq(menu.chosen_ring(speed).visible, speed == GameSpeed.Speed.NORMAL, GameSpeed.name_of(speed))
	var button: Button = menu.speed_button(GameSpeed.Speed.NORMAL)
	var ring: Panel = menu.chosen_ring(GameSpeed.Speed.NORMAL)
	assert_eq(ring.size, button.size)
	var plate: Image = (button.get_theme_stylebox("normal") as StyleBoxTexture).texture.get_image()
	var gold: Image = (ring.get_theme_stylebox("panel") as StyleBoxTexture).texture.get_image()
	assert_eq(gold.get_size(), plate.get_size(), "Painted round the button's own plate,")
	var middle: int = gold.get_width() / 2
	assert_true(gold.get_pixel(middle, 0).is_equal_approx(PauseMenu.CHOSEN), "gold along its top,")
	assert_true(gold.get_pixel(middle, 1).is_equal_approx(PauseMenu.CHOSEN), "two pixels thick,")
	assert_eq(gold.get_pixel(middle, 2).a, 0.0, "with nothing inside it,")
	assert_true(gold.get_pixel(middle, gold.get_height() - 1).is_equal_approx(PauseMenu.CHOSEN), "round the lip too,")
	for y: int in gold.get_height():
		for x: int in gold.get_width():
			if gold.get_pixel(x, y).a > 0.0 and plate.get_pixel(x, y).a == 0.0:
				fail_test("The ring lights %d, %d, which is outside the button's corner." % [x, y])
				return
	assert_eq(plate.get_pixel(0, 0).a, 0.0, "The button's corner is rounded away")
	assert_eq(gold.get_pixel(0, 0).a, 0.0, "and so is the ring's.")
	var other: GameSpeed.Speed = GameSpeed.ALL[0]
	menu.speed_button(other).pressed.emit()
	assert_true(menu.chosen_ring(other).visible)
	assert_false(menu.chosen_ring(GameSpeed.Speed.NORMAL).visible)


func _menu() -> PauseMenu:
	var menu: PauseMenu = PauseMenu.new()
	add_child_autofree(menu)
	menu.resume_pressed.connect(func() -> void: _events.append("resume"))
	menu.concede_confirmed.connect(func() -> void: _events.append("concede"))
	menu.quit_confirmed.connect(func() -> void: _events.append("quit"))
	return menu


func _is_dithered(button: Button, palette: InspectorParts.Palette) -> void:
	var height: int = int(button.size.y)
	assert_eq(button.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, button.text)
	assert_eq(button.get_theme_stylebox("normal"),
		ButtonShading.plate(WindowLook.BUTTON, "normal", height),
		button.text)
	assert_eq(button.get_theme_stylebox("disabled"), ButtonShading.plate(WindowLook.BUTTON, "disabled", height, ButtonShading.SIDE, true, palette.button_disabled), button.text)


## Whether two Dither Shaded plates are painted alike, pixel for pixel.
func _same(a: StyleBox, b: StyleBox) -> bool:
	var left: StyleBoxTexture = a as StyleBoxTexture
	var right: StyleBoxTexture = b as StyleBoxTexture
	if left == null or right == null:
		return false
	return left.texture.get_image().get_data() == right.texture.get_image().get_data()


func test_the_settings_page_has_a_keys_button_that_opens_the_controls_page() -> void:
	var menu: PauseMenu = _menu()
	menu.open(FIELD, true)
	menu.button(PauseMenu.SETTINGS).pressed.emit()
	assert_null(menu.key_button(PASS), "The rows are on the Controls Page only.")
	assert_lt(menu.button(PauseMenu.CONTROLS).position.y, menu.button(PauseMenu.BACK).position.y)
	assert_gt(menu.button(PauseMenu.CONTROLS).position.y, menu.auto_tap_button().position.y)
	# Six rows of settings (the last two Fullscreen and the Window Sizes, game ADR 0111),
	# then Controls, Open Run Logs folder (milestone 21) and Back.
	assert_eq(menu.window_rect(), EncounterLayout.pause_rect(9, FIELD))

	menu.button(PauseMenu.CONTROLS).pressed.emit()

	assert_eq(menu.page(), PauseMenu.Page.CONTROLS)
	assert_eq(menu.heading_text(), "Controls")
	assert_eq(menu.key_button(PASS).text, "SPACE")
	assert_eq(menu.key_button(KeyBindings.Action.UNDO).text, "Z")
	assert_eq(menu.key_button(KeyBindings.Action.CANCEL).text, "X")
	assert_eq(menu.key_button(KeyBindings.Action.HOLD).text, "CTRL")
	assert_eq(menu.key_button(KeyBindings.Action.PREVIOUS_ANSWER).text, "LEFT", "Game ADR 0066: the answer and X keys.")
	assert_eq(menu.key_button(KeyBindings.Action.NEXT_ANSWER).text, "RIGHT")
	assert_eq(menu.key_button(KeyBindings.Action.RAISE_X).text, "UP")
	assert_eq(menu.key_button(KeyBindings.Action.LOWER_X).text, "DOWN")
	assert_eq(menu.window_rect(), EncounterLayout.pause_rect(10, FIELD), "Eight rows, Reset controls and Back.")
	assert_true(FIELD.encloses(menu.window_rect()), "Still inside the battlefield.")

	menu.button(PauseMenu.BACK).pressed.emit()

	assert_eq(menu.page(), PauseMenu.Page.SETTINGS, "Back leads to the settings, not the first page.")


func test_a_row_that_is_clicked_waits_for_a_key_and_takes_the_next_one() -> void:
	var menu: PauseMenu = _controls_page()
	assert_false(menu.is_waiting_for_key())

	menu.key_button(PASS).pressed.emit()

	assert_true(menu.is_waiting_for_key())
	assert_eq(menu.key_button(PASS).text, PauseMenu.WAITING)
	assert_eq(menu.key_button(KeyBindings.Action.UNDO).text, "Z", "Only that row waits.")

	menu.take_key(KEY_ENTER)

	assert_false(menu.is_waiting_for_key())
	assert_eq(menu.key_button(PASS).text, "ENTER")
	assert_eq(menu.key_bindings.key_of(PASS), KEY_ENTER)
	assert_eq(_events, ["keys"] as Array[String])
	assert_eq(menu.page(), PauseMenu.Page.CONTROLS)


func test_escape_stops_a_row_waiting_and_leaves_its_key() -> void:
	var menu: PauseMenu = _controls_page()
	menu.key_button(PASS).pressed.emit()

	menu.take_key(KEY_ESCAPE)

	assert_false(menu.is_waiting_for_key())
	assert_eq(menu.key_button(PASS).text, "SPACE")
	assert_eq(_events, [] as Array[String], "Nothing changed.")
	assert_true(menu.is_open(), "The menu stays open.")
	menu.take_key(KEY_ENTER)
	assert_eq(menu.key_bindings.key_of(PASS), KEY_SPACE, "A key that no row waits for binds nothing.")


func test_rows_that_share_a_key_are_red_and_reset_keys_puts_the_defaults_back() -> void:
	var menu: PauseMenu = _controls_page()
	assert_false(menu.shows_shared(PASS))

	menu.key_button(KeyBindings.Action.UNDO).pressed.emit()
	menu.take_key(KEY_SPACE)

	assert_true(menu.shows_shared(PASS))
	assert_true(menu.shows_shared(KeyBindings.Action.UNDO))
	assert_false(menu.shows_shared(KeyBindings.Action.CANCEL))
	assert_eq(menu.key_button(PASS).get_theme_color("font_color"), PauseMenu.SHARED)
	_events.clear()

	menu.button(PauseMenu.RESET_KEYS).pressed.emit()

	assert_eq(menu.key_button(KeyBindings.Action.UNDO).text, "Z")
	assert_false(menu.shows_shared(PASS))
	assert_eq(_events, ["keys"] as Array[String])


func test_leaving_the_controls_page_stops_a_row_waiting() -> void:
	var menu: PauseMenu = _controls_page()
	menu.key_button(PASS).pressed.emit()

	menu.button(PauseMenu.BACK).pressed.emit()

	assert_false(menu.is_waiting_for_key())
	menu.key_button(PASS)
	menu.open(FIELD, true)
	assert_false(menu.is_waiting_for_key())


func _controls_page() -> PauseMenu:
	var menu: PauseMenu = _menu()
	menu.keys_changed.connect(func() -> void: _events.append("keys"))
	menu.open(FIELD, true)
	menu.button(PauseMenu.SETTINGS).pressed.emit()
	menu.button(PauseMenu.CONTROLS).pressed.emit()
	return menu
