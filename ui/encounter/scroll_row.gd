class_name ScrollRow
extends Control
## A line of permanents that keeps its faces' size and scrolls sideways when there are too
## many to show (A278). An arrow appears at each end it can scroll toward: pressing one
## scrolls, and holding it keeps scrolling quickly. A thin bar under the line shows where it
## is and can be dragged. An arrow takes the color of a Glow hidden past its end (A292).

## The line was scrolled to [param offset] pixels, so whoever redraws it can keep its place.
signal scrolled(offset: float)

const ARROW_WIDTH: float = 26.0
## Pixels a second while an arrow is held, and pixels at once when it is first pressed.
const SPEED: float = 1100.0
const NUDGE: float = 60.0
const BAR_HEIGHT: float = 8.0
## How far above and below the line its faces are still drawn: a Glow reaches 7 pixels past
## its face, and a face lying sideways is as tall as the line (a tapped permanent, or the
## card tucked behind one), so a line that cut at its own top and bottom cut that Glow off.
const GLOW_ROOM: float = 8.0
## How wide and how tall the triangle on an arrow is.
const ARROWHEAD: Vector2 = Vector2(10.0, 14.0)

var _window: Control
var _content: Control
var _left: Button
var _right: Button
var _bar: HScrollBar
var _content_width: float = 0.0
var _offset: float = 0.0


## Shows a line [param content_width] wide in [param view_rect], scrolled to [param offset].
func _init(view_rect: Rect2, content_width: float, offset: float) -> void:
	position = view_rect.position
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# It cuts the line off at its two ends only, with room above and below for a Glow.
	_window = Control.new()
	_window.clip_contents = true
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_window)
	_content = Control.new()
	_content.position.y = GLOW_ROOM
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.add_child(_content)
	_left = _arrow(-1.0)
	_right = _arrow(1.0)
	_bar = HScrollBar.new()
	_bar.value_changed.connect(func(value: float) -> void: scroll_to(value))
	add_child(_bar)
	refit(view_rect.size, content_width)
	scroll_to(offset)


## Fits the line to a view [param view_size] big, the line [param content_width] wide, as a
## window it is shown in is resized: its arrows, its bar and its place, kept as nearly as
## the new sizes let it be.
func refit(view_size: Vector2, content_width: float) -> void:
	size = view_size
	_content_width = content_width
	_window.position = Vector2(0.0, -GLOW_ROOM)
	_window.size = view_size + Vector2(0.0, GLOW_ROOM * 2.0)
	_place_arrow(_left, 0.0, -1.0)
	_place_arrow(_right, view_size.x - ARROW_WIDTH, 1.0)
	# Its new size is not a scroll: the bar says nothing of it, and scroll_to() places the line.
	_bar.set_block_signals(true)
	_bar.position = Vector2(ARROW_WIDTH, view_size.y - BAR_HEIGHT)
	_bar.size = Vector2(view_size.x - ARROW_WIDTH * 2.0, BAR_HEIGHT)
	_bar.max_value = content_width
	_bar.page = view_size.x
	_bar.set_block_signals(false)
	_bar.visible = can_scroll()
	scroll_to(_offset)


func _process(delta: float) -> void:
	if _left.is_pressed():
		scroll_by(-SPEED * delta)
	elif _right.is_pressed():
		scroll_by(SPEED * delta)


## Where the line's faces go. Its left edge is the start of the line.
func content() -> Control:
	return _content


func offset() -> float:
	return _offset


## How wide the whole line is, shown or not.
func content_width() -> float:
	return _content_width


## Whether the line is wider than its view.
func can_scroll() -> bool:
	return EncounterLayout.max_scroll(_content_width, size.x) > 0.0


func left_arrow() -> Button:
	return _left


func right_arrow() -> Button:
	return _right


## Colors each arrow like the Glow of something hidden past its end of the line, or plain
## for null. The colors are Variants because "no Glow" is not a color.
func tint_arrows(left: Variant, right: Variant) -> void:
	_paint(_left, left)
	_paint(_right, right)


## The Glow color [param arrow] is painted in, or null if it is plain.
func arrow_tint(arrow: Button) -> Variant:
	return arrow.get_meta("tint") if arrow.has_meta("tint") else null


func scroll_by(distance: float) -> void:
	scroll_to(_offset + distance)


## Scrolls to [param offset], stopping at either end. A line that fits is centered.
func scroll_to(offset: float) -> void:
	var before: float = _offset
	_offset = clampf(offset, 0.0, EncounterLayout.max_scroll(_content_width, size.x))
	_content.position.x = EncounterLayout.line_start(_content_width, size.x, _offset)
	_left.visible = _offset > 0.0
	_right.visible = _offset < EncounterLayout.max_scroll(_content_width, size.x)
	_bar.set_value_no_signal(_offset)
	if _offset != before:
		scrolled.emit(_offset)


## The points of the triangle on an arrow of [param arrow_size] that points left
## ([param direction] -1) or right (1), in the arrow's own coordinates.
static func arrowhead(arrow_size: Vector2, direction: float) -> PackedVector2Array:
	var middle: Vector2 = arrow_size / 2.0
	return PackedVector2Array([
		middle + Vector2(ARROWHEAD.x / 2.0 * direction, 0),
		middle + Vector2(-ARROWHEAD.x / 2.0 * direction, -ARROWHEAD.y / 2.0),
		middle + Vector2(-ARROWHEAD.x / 2.0 * direction, ARROWHEAD.y / 2.0),
	])


## An arrow's triangle is drawn, not written: the "◀" character is not in the game's font,
## and laying out a character from a fallback font takes about a millisecond every time,
## which with four lines of two arrows was a third of every redraw. It points left
## ([param direction] -1) or right (1); refit() places it.
func _arrow(direction: float) -> Button:
	var arrow: Button = Button.new()
	arrow.focus_mode = Control.FOCUS_NONE
	var head: Polygon2D = Polygon2D.new()
	head.color = Color(0.88, 0.88, 0.88)
	arrow.add_child(head)
	_paint(arrow, null)
	arrow.button_down.connect(func() -> void: scroll_by(NUDGE * direction))
	add_child(arrow)
	return arrow


## Puts [param arrow], pointing left ([param direction] -1) or right (1), at [param x], as
## tall as the line above its bar.
func _place_arrow(arrow: Button, x: float, direction: float) -> void:
	arrow.position = Vector2(x, 0)
	arrow.size = Vector2(ARROW_WIDTH, size.y - BAR_HEIGHT)
	(arrow.get_child(0) as Polygon2D).polygon = arrowhead(arrow.size, direction)


func _paint(arrow: Button, tint: Variant) -> void:
	# Painting lays the arrow's text out again, which is slow, and the arrows are asked to
	# be painted on every redraw: one that already has this color is left alone.
	if arrow.has_meta("painted") and arrow_tint(arrow) == tint:
		return
	arrow.set_meta("painted", true)
	# Setting a meta to null removes it, which is how "plain" is remembered.
	arrow.set_meta("tint", tint)
	for state: String in ["normal", "hover", "pressed"]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		if tint == null:
			style.bg_color = Color(0.05, 0.05, 0.07, 0.75 if state == "normal" else 0.95)
		else:
			style.bg_color = Color(tint as Color, 0.8 if state == "normal" else 1.0)
		style.set_corner_radius_all(4)
		arrow.add_theme_stylebox_override(state, style)
