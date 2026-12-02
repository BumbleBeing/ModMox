extends GutTest
## A DamageStepper shows how much damage one recipient is given, with a button to give it
## less and one to give it more.

const BOX: Rect2 = Rect2(40, 60, 112, 36)

var _events: Array[String] = []


func before_each() -> void:
	_events.clear()


func test_its_buttons_say_lower_and_raise() -> void:
	var stepper: DamageStepper = _stepper(3, false, true, true)

	stepper.plus_button().pressed.emit()
	stepper.minus_button().pressed.emit()
	stepper.minus_button().pressed.emit()

	assert_eq(_events, ["raised", "lowered", "lowered"] as Array[String])


func test_a_button_that_would_do_nothing_is_grayed_out() -> void:
	var full: DamageStepper = _stepper(0, false, false, true)
	var spent: DamageStepper = _stepper(4, true, true, false)

	assert_true(full.minus_button().disabled, "Nothing to take away.")
	assert_false(full.plus_button().disabled)
	assert_false(spent.minus_button().disabled)
	assert_true(spent.plus_button().disabled, "Nothing left to give.")
	var normal: Color = (spent.plus_button().get_theme_stylebox("normal") as StyleBoxFlat).bg_color
	var disabled: Color = (spent.plus_button().get_theme_stylebox("disabled") as StyleBoxFlat).bg_color
	var hover: Color = (spent.plus_button().get_theme_stylebox("hover") as StyleBoxFlat).bg_color
	assert_lt(disabled.get_luminance(), normal.get_luminance(), "It looks like it cannot be pressed.")
	assert_gt(hover.get_luminance(), normal.get_luminance(), "And one that can brightens under the cursor.")


func _stepper(amount: int, is_lethal: bool, can_lower: bool, can_raise: bool) -> DamageStepper:
	var stepper: DamageStepper = DamageStepper.new(BOX, amount, is_lethal, can_lower, can_raise)
	add_child_autofree(stepper)
	stepper.lowered.connect(func() -> void: _events.append("lowered"))
	stepper.raised.connect(func() -> void: _events.append("raised"))
	return stepper
