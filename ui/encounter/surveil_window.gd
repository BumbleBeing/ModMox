class_name SurveilWindow
extends CardRowWindow
## The Surveil window (game ADR 0069): the cards a surveil of the Hero's looks at, face up in
## one row, leftmost on top of the library, with "Graveyard" baked into the window's bottom
## edge, centered however it is resized (game ADR 0085). A press moved more
## than DRAG_START drags a card, and the row makes room where it is held; letting go where
## it was pressed clicks it. Every card glows green, and the one selected white. "Graveyard"
## is grayed out while nothing is selected. It has no close button. It shows a SurveilChoice
## and changes nothing itself: what a drag, a click or the button means is the screen's.
## A scry opens it too, titled "Scry N", its button reading "Bottom" (game ADR 0069's
## addendum), and an explore, titled "Explore", with its one revealed card (engine ADR 0090).

## "Graveyard" was pressed, or "Bottom" for a scry.
signal graveyard_pressed

const GRAVEYARD: String = "Graveyard"
## The button's words while the Hero scries: the user's.
const BOTTOM: String = "Bottom"
const GRAVEYARD_BUTTON: Vector2 = Vector2(50.0 * UNIT, InfoPanel.ROW_HEIGHT)
## How many cards wide it opens.
const CARDS_WIDE: int = 3


## How big it opens: three cards wide, with Graveyard in its bottom edge.
static func opening_size() -> Vector2:
	return ZoneWindow.size_around(row_size(CARDS_WIDE), GRAVEYARD_BUTTON.y)


func _init() -> void:
	super("Surveil", CARDS_WIDE, GRAVEYARD, GRAVEYARD_BUTTON)


## Shows [param choice], each card drawn from [param looks] by object ID: its title, its
## row in order, the card selected and whether Graveyard, or Bottom, can be pressed.
func show_choice(choice: SurveilChoice, looks: Dictionary[int, CardLook]) -> void:
	if choice.is_explore():
		show_title("Explore")  # Engine ADR 0090: one card, so no number.
	else:
		show_title("%s %d" % ["Scry" if choice.is_scry() else "Surveil", choice.count()])
	_button.text = BOTTOM if choice.is_scry() else GRAVEYARD
	var row: Array[int] = choice.row()
	var signature: String = "%s %d" % [row, choice.picked()]
	if signature == _shown and not _is_dragging_card:
		return
	_shown = signature
	_show_row(row, looks)
	for object_id: int in _faces:
		var face: CardFace = _faces[object_id]
		BorderEffects.add_glow(face, face.size,
			PICKED_GLOW if object_id == choice.picked() else DecisionClicks.color_of(DecisionClicks.Kind.OTHER))
	_button.disabled = choice.picked() == SurveilChoice.NONE


## The button that sends the selected card: "Graveyard", or "Bottom" for a scry.
func graveyard_button() -> Button:
	return _button


func _on_button_pressed() -> void:
	graveyard_pressed.emit()
