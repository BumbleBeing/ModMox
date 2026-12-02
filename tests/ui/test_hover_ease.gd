extends GutTest
## Every button lightens under the cursor with a smooth, quick ease, a tenth of a second in
## and out, and never a switch (game ADR 0066).

const GRAY: Color = Color("#4b4e55")
const HEIGHT: int = 46


func after_each() -> void:
	HoverEase.unwatch(get_tree())
	await wait_process_frames(2)


func test_a_watched_button_is_made_ready_only_when_the_cursor_first_reaches_it() -> void:
	HoverEase.watch(get_tree())
	var button: Button = _shaded()
	var hover: StyleBox = button.get_theme_stylebox("hover")

	assert_null(HoverEase.layer_of(button), "Nothing is built for a button the cursor never reaches.")
	assert_eq(button.get_theme_stylebox("hover"), hover)

	button.mouse_entered.emit()

	var layer: Control = HoverEase.layer_of(button)
	assert_not_null(layer)
	assert_eq(button.get_theme_stylebox("hover"), button.get_theme_stylebox("normal"), "It draws its normal style under the cursor")
	assert_eq(layer.modulate.a, 0.0, "and the layer over it is not lit at once.")
	assert_eq(layer.get_index(), 0)
	assert_eq(layer.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(layer.size, button.size)
	await wait_seconds(HoverEase.TIME + 0.06)
	assert_almost_eq(layer.modulate.a, 1.0, 0.01, "Lit within a tenth of a second.")
	button.mouse_exited.emit()
	await wait_seconds(HoverEase.TIME + 0.06)
	assert_almost_eq(layer.modulate.a, 0.0, 0.01, "And settled as fast.")
	assert_eq(HoverEase.TIME, 0.1)


func _shaded() -> Button:
	var button: Button = Button.new()
	button.text = "Keep 7"
	add_child_autofree(button)
	button.size = Vector2(200, HEIGHT)
	ButtonShading.apply(button, GRAY)
	return button
