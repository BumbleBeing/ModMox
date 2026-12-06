class_name StageRail
extends Control
## The Stage Rail (game glossary; game ADR 0121, signed off as prototypes/stage_map_scroll):
## a slim rail down the left of the Stage Map that always shows the whole Stage. Each row has a
## box, from the Start's at its foot up to the Boss's, where the Boss's Portrait stands; the
## rows walked are lit, the Hero's Portrait stands at their row, and a bracket lies over the
## rows in view, moving as the view does. A click on a row's box asks for the view there, and
## the box under the cursor grows to show it can be clicked. At its foot the return button, the Hero's Portrait with an arrow the way the view moves to
## reach them, eases in while the view is anywhere but on the Hero, and asks for it back.
##
## The screen places it at StageMapLayout.rail_rect() and hands it what to show each frame.
## It takes a press on a box and lets every other press and the wheel pass to the map.

signal row_pressed(row: int)
signal return_pressed

## The rail's slate, the hover label's, Dither Shaded and edged dark.
const SLATE: Color = Color("#2a2f37")
const EDGE: Color = Color("#14171c")
const RADIUS: int = 6
const EDGE_WIDTH: int = 2
## A row's box: this big, edged dark, light once walked.
const BOX: float = 8.0
const WALKED: Color = Color8(228, 231, 238)
const AHEAD: Color = Color8(90, 96, 110)
## The box under the cursor grows to this size, a whole pixel each side at a time, easing over
## this long, as a button's hover does.
const HOVERED_BOX: float = 12.0
const HOVER_SECONDS: float = 0.1
## The bracket over the rows in view, this far in from the rail's sides and ends.
const BRACKET: Color = Color(0.9, 0.92, 0.95, 0.8)
const BRACKET_WIDTH: float = 2.0
const BRACKET_INSET: float = 4.0
## The Hero's and the Boss's Portraits are drawn at their own size on the rail, the Hero's
## standing a little above their row's box.
const PORTRAIT: float = 32.0
const HERO_LIFT: float = 4.0
## The return button, in the Steel Frame of the Run Bar's buttons, eases in over this long at
## Blazing, rising this far from below.
const EASE_SECONDS: float = 0.2
const RISE: float = 40.0
const ARROW_FILL: Color = Color8(228, 231, 238)
const ARROW_EDGE: Color = Color("#14171c")

## How long the return button takes to ease in or out: 0, as in a screen a test makes,
## shows and hides it at once.
var ease_seconds: float = 0.0

var _hero: Texture2D = null
var _boss: Texture2D = null
var _plate: StyleBoxTexture
var _button: Button
var _up_arrow: Texture2D
var _down_arrow: Texture2D
var _walked: Dictionary[int, bool] = {}
var _hero_row: float = 1.0
var _scroll_row: float = 1.0
## Whether the view looks away from the Hero, and how far the return button has eased in,
## from 0 to 1.
var _is_looking: bool = false
var _shown: float = 0.0
## The row whose box is under the cursor, or -1, and how far each row's box has grown, from
## 0 to 1.
var _pointed: int = -1
var _hover_levels: Dictionary[int, float] = {}


func _init() -> void:
	name = "StageRail"
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Shows the Stage with [param hero] for the Hero's Portrait and [param boss] for the
## Boss's, either of which may be null.
func setup(hero: Texture2D, boss: Texture2D) -> void:
	_hero = hero
	_boss = boss
	var rect: Rect2 = StageMapLayout.rail_rect()
	position = rect.position
	size = rect.size
	_plate = DitherShading.plate(SLATE.lightened(0.06), SLATE.darkened(0.3), EDGE, RADIUS, EDGE_WIDTH, 0,
		int(rect.size.y))
	_up_arrow = _return_icon(hero, true)
	_down_arrow = _return_icon(hero, false)
	_button = Button.new()
	_button.focus_mode = Control.FOCUS_NONE
	_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	_button.size = StageMapLayout.RETURN_BUTTON_SIZE
	SteelFrame.frame_roomy(_button, RunBar.BUTTON_FILL, int(StageMapLayout.RETURN_BUTTON_SIZE.y))
	_button.icon = _down_arrow
	_button.pressed.connect(func() -> void: return_pressed.emit())
	add_child(_button)
	frame(0.0)


## What the rail shows now: [param walked], the rows with a Node visited; the Hero at
## [param hero_row] and the view at [param scroll_row], in parts of rows; and [param look],
## how many rows ahead of the Hero the view looks (back, below zero).
func show_view(walked: Dictionary[int, bool], hero_row: float, scroll_row: float, look: int) -> void:
	_walked = walked
	_hero_row = hero_row
	_scroll_row = scroll_row
	_is_looking = look != 0
	if look != 0:
		# Ahead of the Hero the view moves down the Stage to reach them; behind, up.
		_button.icon = _down_arrow if look > 0 else _up_arrow
	queue_redraw()


## Grows the box of the row under [param point], in the rail's own place, or none for a
## point off the rail. Asked each frame from where the cursor is.
func point_at(point: Vector2) -> void:
	var row: int = -1
	if Rect2(Vector2.ZERO, size).has_point(point):
		row = StageMapLayout.rail_row_at(point.y)
	if row != _pointed:
		_pointed = row
		queue_redraw()


## Moves time on by [param delta] seconds: the box under the cursor grows and the others
## shrink back, and the return button eases in while the view looks away from the Hero, and
## out while it does not.
func frame(delta: float) -> void:
	for row: int in range(1, StageMap.ROWS):
		var level: float = _hover_levels.get(row, 0.0)
		var grown: float = move_toward(level, 1.0 if row == _pointed else 0.0, delta / HOVER_SECONDS)
		if grown != level:
			_hover_levels[row] = grown
			queue_redraw()
	var target: float = 1.0 if _is_looking else 0.0
	_shown = target if ease_seconds <= 0.0 else move_toward(_shown, target, delta / ease_seconds)
	var eased: float = StageMapLayout.eased(_shown)
	_button.visible = _shown > 0.0
	_button.modulate.a = eased
	var rest: Vector2 = StageMapLayout.return_button_rect().position - position
	_button.position = (rest + Vector2(0.0, RISE * (1.0 - eased))).round()


## The return button, at the rail's foot.
func return_button() -> Button:
	return _button


## The center of the box of [param row], where the rail stands on its screen.
func row_spot(row: int) -> Vector2:
	return position + Vector2(size.x / 2.0, StageMapLayout.rail_y(row))


func _gui_input(event: InputEvent) -> void:
	var press: InputEventMouseButton = event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	row_pressed.emit(StageMapLayout.rail_row_at(press.position.y))


func _draw() -> void:
	if _plate == null:
		return
	draw_style_box(_plate, Rect2(Vector2.ZERO, size))
	var center_x: float = size.x / 2.0
	for row: int in range(1, StageMap.ROWS):
		var center: Vector2 = Vector2(center_x, StageMapLayout.rail_y(row))
		var grow: float = roundf(StageMapLayout.eased(_hover_levels.get(row, 0.0)) * (HOVERED_BOX - BOX) / 2.0)
		var box: float = BOX + 2.0 * grow
		draw_rect(Rect2(center - Vector2.ONE * (box / 2.0 + 2.0), Vector2.ONE * (box + 4.0)), EDGE)
		draw_rect(Rect2(center - Vector2.ONE * (box / 2.0), Vector2.ONE * box), WALKED if _walked.has(row) else AHEAD)
	var view: Vector2 = StageMapLayout.rows_in_view(_scroll_row)
	var top: float = roundf(maxf(BRACKET_INSET, StageMapLayout.rail_y(view.y)))
	var bottom: float = roundf(minf(size.y - BRACKET_INSET, StageMapLayout.rail_y(view.x)))
	draw_rect(Rect2(BRACKET_INSET, top, size.x - 2.0 * BRACKET_INSET, bottom - top), BRACKET, false, BRACKET_WIDTH)
	if _boss != null:
		var boss_at: Vector2 = Vector2(center_x, StageMapLayout.rail_y(StageMap.ROWS)) - Vector2.ONE * (PORTRAIT / 2.0)
		draw_texture_rect(_boss, Rect2(boss_at.round(), Vector2.ONE * PORTRAIT), false)
	if _hero != null:
		var hero_at: Vector2 = Vector2(center_x, StageMapLayout.rail_y(_hero_row) - HERO_LIFT) - Vector2.ONE * (PORTRAIT / 2.0)
		draw_texture_rect(_hero, Rect2(hero_at.round(), Vector2.ONE * PORTRAIT), false)


## The return button's picture: [param hero]'s Portrait with an arrow above it pointing up
## ([param is_up]) or below it pointing down, at twice their size.
static func _return_icon(hero: Texture2D, is_up: bool) -> Texture2D:
	var made: Image = Image.create_empty(32, 41, false, Image.FORMAT_RGBA8)
	if hero != null:
		var face: Image = hero.get_image().duplicate() as Image
		if face.is_compressed():
			face.decompress()
		face.convert(Image.FORMAT_RGBA8)
		made.blit_rect(face, Rect2i(0, 0, 32, 32), Vector2i(0, 9 if is_up else 0))
	# An arrowhead seven rows tall and fourteen wide, edged dark.
	for row: int in 7:
		var y: int = 6 - row if is_up else 34 + row
		for x: int in range(9 + row, 23 - row):
			var is_edge: bool = x == 9 + row or x == 22 - row or row == 0 or row == 6
			made.set_pixel(x, y, ARROW_EDGE if is_edge else ARROW_FILL)
	made.resize(64, 82, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(made)
