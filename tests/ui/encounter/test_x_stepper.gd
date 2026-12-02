extends GutTest
## The X stepper (game ADR 0066): one framed plate whose ends are − and + and whose number
## sits in a flat dark gray well between them.

const BOX: Rect2 = Rect2(12, 114, 164, 44)
const GRAY: Color = Color("#4b4e55")


func test_an_end_steps_and_the_plate_selects() -> void:
	var stepper: XStepper = _stepper(2, true, true, false)
	var said: Array[String] = []
	stepper.lowered.connect(func() -> void: said.append("lower"))
	stepper.raised.connect(func() -> void: said.append("raise"))
	stepper.pressed.connect(func() -> void: said.append("select"))

	stepper.minus_button().pressed.emit()
	stepper.plus_button().pressed.emit()
	stepper.pressed.emit()

	assert_eq(said, ["lower", "raise", "select"] as Array[String])
	assert_eq(stepper.focus_mode, Control.FOCUS_NONE)


func test_a_sign_that_cannot_step_is_dimmed() -> void:
	var lowest: XStepper = _stepper(0, false, true, false)
	var highest: XStepper = _stepper(4, true, false, false)

	assert_true(lowest.minus_button().disabled)
	assert_false(lowest.plus_button().disabled)
	assert_true(highest.plus_button().disabled)
	assert_false(highest.minus_button().disabled)


func _stepper(amount: int, can_lower: bool, can_raise: bool, is_selected: bool) -> XStepper:
	var stepper: XStepper = XStepper.new(BOX, amount, can_lower, can_raise, GRAY, is_selected)
	add_child_autofree(stepper)
	return stepper
