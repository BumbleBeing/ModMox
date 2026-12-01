extends RefCounted
## Shared steps for GUI tests: mouse events to hand a screen, and an encounter read and driven
## through its presenter and screen.


## The cursor moving to [param at].
static func motion(at: Vector2) -> InputEventMouseMotion:
	var moved: InputEventMouseMotion = InputEventMouseMotion.new()
	moved.position = at
	moved.global_position = at
	return moved


## The left mouse button pressed, or let go, at [param at].
static func button(is_pressed: bool, at: Vector2) -> InputEventMouseButton:
	return button_of(MOUSE_BUTTON_LEFT, is_pressed, at)


## Mouse button [param index] pressed, or let go, at [param at].
static func button_of(index: MouseButton, is_pressed: bool, at: Vector2) -> InputEventMouseButton:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = index
	click.pressed = is_pressed
	click.position = at
	click.global_position = at
	return click


## The IDs of the permanents named [param card_name] that [param presenter]'s snapshot shows
## on the battlefield, in its order.
static func permanents(presenter: EncounterPresenter, card_name: String) -> Array[int]:
	var found: Array[int] = []
	for permanent: MmObjectView in presenter.snapshot().view.battlefield:
		if permanent.name == card_name:
			found.append(permanent.id)
	return found


## The ID of the first permanent named [param card_name] on the battlefield, or -1.
static func permanent(presenter: EncounterPresenter, card_name: String) -> int:
	var found: Array[int] = permanents(presenter, card_name)
	return found[0] if not found.is_empty() else -1


## Answers the pregame for the Hero: play first when asked, and keep.
static func answer_pregame(presenter: EncounterPresenter) -> void:
	if presenter.snapshot().decision is ChoosePlayOrDrawDecision:
		presenter.answer(ChoosePlayOrDrawDecision.Choice.PLAY)
		presenter.wait_until_idle()
	presenter.answer(KeepOrMulliganDecision.Choice.KEEP)
	presenter.wait_until_idle()


## Steps [param screen]'s motion through [param seconds], a hundredth of a second at a time.
static func advance(screen: EncounterScreen, seconds: float) -> void:
	var frames: int = ceili(seconds / 0.01)
	for frame: int in frames:
		screen.advance_motion(seconds / frames)
	screen.advance_motion(0.000001)
