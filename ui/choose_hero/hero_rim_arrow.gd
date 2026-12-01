class_name HeroRimArrow
extends Button
## One of the two arrows of Choose your Hero's rim (HeroRim), each set into a socket in the
## rim's side (milestone 22, signed off from prototypes/choose_your_hero): a button in the
## Steel Frame (SteelFrame, game ADR 0066), in Back's and Begin Run's color, with a triangle
## of the rim's blocks on its face. Under the cursor its face lightens with the ease every
## button has (HoverEase) and its triangle turns white; held, it sits down on its lip with the
## triangle; and it steps on release, as every button does. Its key shows it held for a moment
## (flash()), so a step by key answers on the button too.

## The triangle, pointing left; the right arrow's is mirrored.
const SHAPE: Array[String] = ["...#", "..##", ".###", "####", ".###", "..##", "...#"]
const MARK: Color = HeroRim.SHINE
const LIT: Color = Color.WHITE
## How long a key shows the button held.
const FLASH: float = 0.12

var _points_left: bool
var _flash: float = 0.0
var _mark: Control = null


## The arrow pointing left when [param points_left], filling [param area] of the rim.
func _init(points_left: bool, area: Rect2) -> void:
	_points_left = points_left
	position = area.position
	size = area.size
	custom_minimum_size = area.size
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	SteelFrame.apply(self, SpoilsScreen.BUTTON_FILL)
	_mark = Control.new()
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.size = size
	_mark.draw.connect(_draw_mark)
	add_child(_mark)
	for change: Signal in [button_down, button_up, mouse_entered, mouse_exited]:
		change.connect(_mark.queue_redraw)
	set_process(false)


## Shows the button held for a moment, as when its key steps.
func flash() -> void:
	_flash = FLASH
	_show_plate("pressed")
	set_process(true)
	_mark.queue_redraw()


## Whether the button shows held: down under the mouse, or for a moment after its key.
func is_held() -> bool:
	var mode: DrawMode = get_draw_mode()
	return _flash > 0.0 or mode == DRAW_PRESSED or mode == DRAW_HOVER_PRESSED


func _process(delta: float) -> void:
	_flash -= delta
	if _flash <= 0.0:
		_flash = 0.0
		set_process(false)
		_show_plate("normal")
		_mark.queue_redraw()


## Draws the button at rest, and under the cursor, as [param state]'s plate: "pressed" while a
## key shows it held, "normal" otherwise, as SteelFrame.apply() left it.
func _show_plate(state: String) -> void:
	var plate: StyleBoxTexture = SteelFrame.plate(SpoilsScreen.BUTTON_FILL, state, int(size.y))
	add_theme_stylebox_override("normal", plate)
	add_theme_stylebox_override("hover", plate)


## The triangle, centered on the face above the lip, and as much lower as the face is while
## the button is held. Each block casts a block of near-black under it.
func _draw_mark() -> void:
	var block: float = HeroRim.U
	var drop: float = DitherShading.LIP - DitherShading.PRESSED_LIP if is_held() else 0
	var face: float = size.y - DitherShading.LIP
	var corner: Vector2 = Vector2((size.x - 4 * block) / 2.0, (face - SHAPE.size() * block) / 2.0 + drop).round()
	var fill: Color = LIT if is_hovered() or _flash > 0.0 else MARK
	for is_shadow: bool in [true, false]:
		for row: int in SHAPE.size():
			for column: int in SHAPE[row].length():
				if SHAPE[row][column] != "#":
					continue
				var x: int = column if _points_left else 3 - column
				var at: Vector2 = corner + Vector2(x, row) * block
				if is_shadow:
					_mark.draw_rect(Rect2(at + Vector2(0, block), Vector2(block, block)), HeroRim.EDGE)
				else:
					_mark.draw_rect(Rect2(at, Vector2(block, block)), fill)
