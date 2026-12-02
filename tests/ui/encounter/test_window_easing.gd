extends GutTest
## Windows ease in and out as Glows do. One closing is closed at once to anyone who asks and
## to the mouse; it is only drawn while it fades. Given no time, as in tests and
## screenshots, they come and go at once.

const SECONDS: float = 0.2
const FIELD: Rect2 = Rect2(352, 86, 1386, 806)


## These tests time fades by the wall clock, so a slow first frame would carry a fade past
## the point they read. Whatever the test before left to be freed (a file of card faces, say)
## is freed in the frames waited here, before any timing starts.
func before_all() -> void:
	await wait_process_frames(5)


func after_each() -> void:
	await wait_process_frames(2)


func test_a_window_opened_again_while_it_fades_out_comes_back_from_where_it_was() -> void:
	var window: ZoneWindow = _window()
	window.open()
	await wait_seconds(SECONDS * 1.5)
	window.close()
	await wait_seconds(SECONDS / 2.0)
	var partway: float = window.modulate.a

	window.open()

	assert_true(window.is_open())
	assert_gte(window.modulate.a, partway, "Not started over.")
	assert_eq(window.mouse_behavior_recursive, Control.MOUSE_BEHAVIOR_INHERITED)
	await wait_seconds(SECONDS * 1.5)
	assert_true(window.visible, "The fade out it interrupted does not hide it.")
	assert_eq(window.modulate.a, 1.0)


func test_the_close_button_eases_the_window_out() -> void:
	var window: ZoneWindow = _window()
	window.open()

	window.close_button().pressed.emit()

	assert_false(window.is_open())
	assert_true(window.visible)


func test_the_option_menu_eases_in_and_out_and_takes_no_clicks_once_closed() -> void:
	var menu: OptionMenu = OptionMenu.new()
	menu.ease_seconds = SECONDS
	add_child_autofree(menu)

	menu.open([ClickOption.new(1, "One")] as Array[ClickOption], Vector2(600, 300), FIELD)

	var box: Control = menu.get_child(-1)
	assert_eq(box.modulate.a, 0.0)
	await wait_seconds(SECONDS * 1.5)
	assert_eq(box.modulate.a, 1.0)

	menu.close()

	assert_false(menu.is_open())
	assert_eq(menu.mouse_behavior_recursive, Control.MOUSE_BEHAVIOR_DISABLED)
	assert_eq(box.get_parent(), menu, "Still drawn while it fades.")

	menu.open([ClickOption.new(2, "Two")] as Array[ClickOption], Vector2(700, 300), FIELD)

	assert_true(menu.is_open(), "Opened at once somewhere else.")
	assert_eq(menu.mouse_behavior_recursive, Control.MOUSE_BEHAVIOR_INHERITED)
	assert_eq(menu.words()[0].written(), "Two")
	await wait_seconds(SECONDS * 1.5)
	assert_false(is_instance_valid(box), "The old box is gone once faded.")
	assert_true(menu.visible)
	menu.close()
	await wait_seconds(SECONDS * 1.5)
	assert_false(menu.visible)
	assert_eq(menu.get_child_count(), 0)


func _window() -> ZoneWindow:
	var window: ZoneWindow = ZoneWindow.new("Emblems", true, Color.GOLD)
	window.size = Vector2(300, 200)
	window.ease_seconds = SECONDS
	window.hide()
	add_child_autofree(window)
	return window
