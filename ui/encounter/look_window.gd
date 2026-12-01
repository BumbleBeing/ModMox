class_name LookWindow
extends CardRowWindow
## The Look window (game ADR 0085): the cards a look at the top of the Hero's library shows,
## face up in one row, leftmost on top of the library, as Militia Bugler's, with "Hand" baked
## into the window's bottom edge, centered however it is resized. The cards that may be taken
## glow green, the one selected white, and the rest not at all. A click on a card that may
## be taken selects it, or lets it go. When the rest go to the bottom in a random order, as
## Militia Bugler's, there is no dragging; when they go in any order, as Faerie Mechanist's
## (engine ADR 0084's addendum), a press moved more than DRAG_START drags a card, and the row
## makes room where it is held, as the Surveil window's does, leftmost first and rightmost
## deepest. A press on a card clicks it only when it is let go on that card. "Hand" is grayed
## out while nothing is selected. It has no close button. It shows a LookChoice and changes
## nothing itself: what a drag, a click or the button means is the screen's.

## "Hand" was pressed.
signal hand_pressed

const HAND: String = "Hand"
const HAND_BUTTON: Vector2 = Vector2(50.0 * UNIT, InfoPanel.ROW_HEIGHT)
## How many cards wide it opens, as the Library window does.
const CARDS_WIDE: int = 4


## How big it opens: four cards wide, with Hand in its bottom edge.
static func opening_size() -> Vector2:
	return ZoneWindow.size_around(row_size(CARDS_WIDE), HAND_BUTTON.y)


func _init() -> void:
	super("Look", CARDS_WIDE, HAND, HAND_BUTTON)
	_clicks_only_on_card = true


## Shows [param choice], each card drawn from [param looks] by object ID: its title, its row
## in order, how each card glows and whether Hand can be pressed.
func show_choice(choice: LookChoice, looks: Dictionary[int, CardLook]) -> void:
	show_title("Look at %d" % choice.count())
	var row: Array[int] = choice.row()
	var may_pick: Array[int] = []
	for object_id: int in row:
		if choice.can_pick(object_id):
			may_pick.append(object_id)
	var signature: String = "%s %d %s" % [row, choice.picked(), may_pick]
	if signature == _shown and not _is_dragging_card:
		return
	_shown = signature
	_is_ordered = choice.orders_rest()
	_show_row(row, looks)
	for object_id: int in _faces:
		var face: CardFace = _faces[object_id]
		if object_id == choice.picked():
			BorderEffects.add_glow(face, face.size, PICKED_GLOW)
		elif may_pick.has(object_id):
			BorderEffects.add_glow(face, face.size, DecisionClicks.color_of(DecisionClicks.Kind.OTHER))
	_button.disabled = choice.picked() == LookChoice.NONE


func hand_button() -> Button:
	return _button


func _on_button_pressed() -> void:
	hand_pressed.emit()
