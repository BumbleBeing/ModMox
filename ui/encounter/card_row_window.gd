class_name CardRowWindow
extends ZoneWindow
## What the Surveil window and the Look window share (game ADRs 0069 and 0085): cards face up
## in one row, leftmost on top of the library, with one button baked into the window's bottom
## edge, centered however it is resized, and no close button. A press on a card holds it;
## while the row may be ordered, moving the press more than DRAG_START drags the card, the
## row making room where it is held, and letting go says where it went; a press let go
## without a drag clicks its card. A row wider than the window scrolls sideways as a line
## of the battlefield does (ScrollRow): an arrow at each end it can scroll toward, colored
## like the Glow of a card hidden past it, and a thin bar under the cards. It changes nothing
## itself: what a drag, a click or the button means is the screen's.

## A card was clicked: it is selected, or let go if it was.
signal card_clicked(object_id: int)
## A card was dragged from place [param from] in the row to place [param to].
signal moved(from: int, to: int)

const TINT: Color = StackColors.PLAIN
## The Glow of the card selected, white as a card chosen to discard is (A401).
const PICKED_GLOW: Color = Color.WHITE
## How far a press moves before it is a drag, and how much of the way to its place a card
## eases each frame.
const DRAG_START: float = 3.0
const EASE: float = 0.3
## A unit of space: four pixels at 1080p.
const UNIT: float = 4.0
## No card, as SurveilChoice.NONE and LookChoice.NONE are.
const NONE: int = 0

## The view the row is shown in, as wide as the window lets it be, and the scrolling line in
## it that holds the row.
var _view: Control
var _line: ScrollRow
var _row_area: Control
var _button: Button
## The cards in the row, in the order drawn: the choice's, or a drag's while one is held.
var _order: Array[int] = []
var _faces: Dictionary[int, CardFace] = {}
## Whether the row may be ordered by dragging.
var _is_ordered: bool = true
## Whether a press let go clicks its card only while the cursor is still on that card.
var _clicks_only_on_card: bool = false
## The card pressed and where, where on it, its place when pressed, and whether the press
## has become a drag.
var _held: int = NONE
var _press_at: Vector2 = Vector2.ZERO
var _grab_offset: Vector2 = Vector2.ZERO
var _held_from: int = -1
var _is_dragging_card: bool = false
## What was last shown, so that a redraw that changes nothing rebuilds nothing.
var _shown: String = ""


## The size of a row [param cards_wide] cards wide.
static func row_size(cards_wide: int) -> Vector2:
	var card: Vector2 = card_size()
	var room: float = PileWindow.GLOW_ROOM
	return Vector2(cards_wide * card.x + (cards_wide - 1) * PileWindow.GAP + room * 2.0, card.y + room * 2.0)


## The size of a card in the row.
static func card_size() -> Vector2:
	return Vector2(PileWindow.CARD_HEIGHT * CardGeometry.ASPECT, PileWindow.CARD_HEIGHT)


## A window titled [param title] that opens [param cards_wide] cards wide, with a button
## reading [param words], [param button_size] large, in its bottom edge.
func _init(title: String, cards_wide: int, words: String, button_size: Vector2) -> void:
	super(title, false, TINT)
	size = ZoneWindow.size_around(row_size(cards_wide), button_size.y)
	# The row scrolls sideways by its own arrows, never by the window's scroll bar.
	scroll().horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_view = Control.new()
	_view.custom_minimum_size = Vector2(0.0, row_size(1).y)
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body().add_child(_view)
	_row_area = Control.new()
	_row_area.size = row_size(cards_wide)
	_row_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_row_area.gui_input.connect(_on_row_input)
	_line = ScrollRow.new(Rect2(Vector2.ZERO, _row_area.size), _row_area.size.x, 0.0)
	_line.content().add_child(_row_area)
	_view.add_child(_line)
	_view.resized.connect(_fit_line)
	_button = Button.new()
	_button.text = words
	_button.focus_mode = Control.FOCUS_NONE
	_button.add_theme_font_size_override("font_size", InfoPanel.BUTTON_FONT + UiText.RAISE)
	_button.disabled = true
	_button.pressed.connect(_on_button_pressed)
	bake_button(_button, button_size)
	SteelFrame.apply(_button, InfoPanel.BUTTON)


## Forgets what it showed, so the next choice is drawn afresh.
func forget() -> void:
	_shown = ""


## The cards in the row, in the order drawn.
func entries() -> Array[int]:
	return _order.duplicate()


## The line the row scrolls in.
func row_line() -> ScrollRow:
	return _line


## The face of [param object_id] in the row, or null.
func face_of(object_id: int) -> CardFace:
	return _faces.get(object_id, null) as CardFace


## Where the card at [param place] in the row rests, in the row's own coordinates.
func slot_at(place: int) -> Vector2:
	return Vector2(PileWindow.GLOW_ROOM + place * (card_size().x + PileWindow.GAP), PileWindow.GLOW_ROOM)


## The middle of the place [param place] in the row, on the screen.
func slot_center(place: int) -> Vector2:
	return _row_area.get_global_transform() * (slot_at(place) + card_size() / 2.0)


## Every card but the one dragged eases toward its place, and the arrows show the Glow of a
## card hidden past them.
func _process(_delta: float) -> void:
	for place: int in _order.size():
		var object_id: int = _order[place]
		if (object_id == _held and _is_dragging_card) or not _faces.has(object_id):
			continue
		var face: CardFace = _faces[object_id]
		face.position = face.position.lerp(slot_at(place), EASE)
	_tint_arrows()


## Fits the line to the view and to the row, which keeps to the left of a view wider than it.
## Until the window has laid out its contents, the view is taken to be as wide as the area
## they scroll in, so a click on a card lands from the moment the window opens.
func _fit_line() -> void:
	_row_area.size.x = row_size(maxi(_order.size(), 1)).x
	var view: Vector2 = Vector2(_view.size.x if _view.size.x > 0.0 else scroll().size.x, row_size(1).y)
	_line.refit(view, maxf(_row_area.size.x, view.x))


## A glowing card whose place is scrolled past an end of the line colors that end's arrow, so
## a card that may be chosen is never out of sight without a sign, as on the battlefield.
func _tint_arrows() -> void:
	var left: Variant = null
	var right: Variant = null
	if _line.can_scroll():
		for place: int in _order.size():
			var color: Variant = BorderEffects.glow_color(_faces[_order[place]]) if _faces.has(_order[place]) else null
			if color == null:
				continue
			var middle: float = _line.content().position.x + slot_at(place).x + card_size().x / 2.0
			var side: int = EncounterLayout.hidden_past(middle, _line.size.x, ScrollRow.ARROW_WIDTH)
			if side < 0:
				left = color
			elif side > 0:
				right = color
	_line.tint_arrows(left, right)


## Draws [param row] afresh from [param looks], by object ID, each card where its face was
## or else at its place, and lets go of any card held. The window that shows it adds each
## face's Glow.
func _show_row(row: Array[int], looks: Dictionary[int, CardLook]) -> void:
	_held = NONE
	_is_dragging_card = false
	_order = row
	var was_at: Dictionary[int, Vector2] = {}
	for object_id: int in _faces:
		if is_instance_valid(_faces[object_id]):
			was_at[object_id] = _faces[object_id].position
			_row_area.remove_child(_faces[object_id])
			_faces[object_id].queue_free()
	_faces.clear()
	for place: int in _order.size():
		var object_id: int = _order[place]
		var face: CardFace = CardFace.new()
		face.setup(looks[object_id], card_size().y)
		face.position = was_at.get(object_id, slot_at(place))
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_row_area.add_child(face)
		_faces[object_id] = face
	_fit_line()


## The button in the bottom edge was pressed: the window that shows it says so.
func _on_button_pressed() -> void:
	pass


## A press on a card holds it; while the row may be ordered, moving it more than DRAG_START
## drags it, and the row makes room where it is; letting go says where it went, or clicks it.
func _on_row_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_held = _card_at(button.position)
			if _held != NONE:
				_press_at = button.position
				_grab_offset = button.position - _faces[_held].position
				_held_from = _order.find(_held)
				_is_dragging_card = false
				_row_area.move_child(_faces[_held], -1)
		elif _held != NONE:
			var released: int = _held
			var was_drag: bool = _is_dragging_card
			_held = NONE
			_is_dragging_card = false
			if not was_drag:
				if not _clicks_only_on_card or _card_at(button.position) == released:
					card_clicked.emit(released)
			elif _order.find(released) != _held_from:
				_shown = ""
				moved.emit(_held_from, _order.find(released))
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _held != NONE and _is_ordered:
		if not _is_dragging_card and motion.position.distance_to(_press_at) > DRAG_START:
			_is_dragging_card = true
		if _is_dragging_card:
			_drag_to(motion.position - _grab_offset)


## Holds the dragged card at [param at], and moves it in the row to the nearest place.
func _drag_to(at: Vector2) -> void:
	_faces[_held].position = at
	var step: float = card_size().x + PileWindow.GAP
	var place: int = clampi(roundi((at.x - PileWindow.GLOW_ROOM) / step), 0, _order.size() - 1)
	if _order.find(_held) != place:
		_order.erase(_held)
		_order.insert(place, _held)


## The card of the row under [param point], the one drawn on top first, or NONE.
func _card_at(point: Vector2) -> int:
	for index: int in range(_row_area.get_child_count() - 1, -1, -1):
		var child: Node = _row_area.get_child(index)
		for object_id: int in _faces:
			var face: CardFace = _faces[object_id]
			if face == child and Rect2(face.position, face.size).has_point(point):
				return object_id
	return NONE
