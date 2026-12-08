class_name DeckbuilderFace
extends RefCounted
## Makes the Card Faces the deckbuilder shows: a Card Face that takes no clicks, and on it
## the mark of a Selected card and the ring of the Pinned card (game glossary). A face shows
## no Mod Slots (the user's word, 2026-12-07): they are the Inspector's to show.

## The mark of a Selected card, signed off from a prototype on 2026-12-07: a ring in the
## color the Collection Window rings its selected card in, this share of the face's width
## wide and never thinner than SELECTED_RING_THINNEST, over a wash of that color this solid.
const SELECTED_COLOR: Color = Color("#7fd4ff")
const SELECTED_RING: float = 0.03
const SELECTED_RING_THINNEST: int = 4
const SELECTED_WASH: float = 0.22
## The Pinned card's ring, in the color of the encounter's pin. It is thinner than a
## Selected card's and drawn over it, so a card that is both shows both.
const PINNED_COLOR: Color = BorderEffects.PIN_COLOR
const PINNED_RING: float = 0.018
const PINNED_RING_THINNEST: int = 2
## What the mark and the ring are named on a face.
const SELECTED: String = "Selected"
const PINNED: String = "Pinned"


## A Card Face for [param card], [param height] tall.
static func make(card: DeckbuilderCard, height: float) -> CardFace:
	var face: CardFace = CardFace.new()
	face.setup(DeckbuilderLooks.look_of(card), height)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return face


## Draws on [param face] the mark of a Selected card if [param is_selected] and the Pinned
## card's ring if [param is_pinned], and takes off whichever it should not have.
static func mark(face: CardFace, is_selected: bool, is_pinned: bool) -> void:
	if is_selected != is_selected_on(face):
		if is_selected:
			face.add_child(_selected_mark(face))
		else:
			_take_off(face, SELECTED)
	if is_pinned != is_pinned_on(face):
		if is_pinned:
			face.add_child(_ring(face, PINNED, PINNED_COLOR, PINNED_RING, PINNED_RING_THINNEST))
		else:
			_take_off(face, PINNED)
	if is_pinned:
		# Over the Selected card's mark, which is wider and shows inside it.
		face.move_child(face.get_node(PINNED), -1)


## Whether [param face] wears the mark of a Selected card.
static func is_selected_on(face: CardFace) -> bool:
	return face.has_node(SELECTED)


## Whether [param face] wears the Pinned card's ring.
static func is_pinned_on(face: CardFace) -> bool:
	return face.has_node(PINNED)


static func _take_off(face: CardFace, mark_name: String) -> void:
	var drawn: Node = face.get_node(mark_name)
	face.remove_child(drawn)
	drawn.queue_free()


## A Selected card's mark for [param face]: the wash, and the ring over it.
static func _selected_mark(face: CardFace) -> Control:
	var drawn: Control = Control.new()
	drawn.name = SELECTED
	drawn.size = face.size
	drawn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wash: Panel = Panel.new()
	var veil: StyleBoxFlat = StyleBoxFlat.new()
	veil.bg_color = Color(SELECTED_COLOR, SELECTED_WASH)
	veil.set_corner_radius_all(roundi(face.size.x * CardGeometry.CORNER))
	wash.add_theme_stylebox_override("panel", veil)
	wash.size = face.size
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawn.add_child(wash)
	drawn.add_child(_ring(face, "Ring", SELECTED_COLOR, SELECTED_RING, SELECTED_RING_THINNEST))
	return drawn


## A ring named [param ring_name] round [param face], inside its edge, in [param color]:
## [param share] of the face's width wide, and never thinner than [param thinnest].
static func _ring(face: CardFace, ring_name: String, color: Color, share: float, thinnest: int) -> Panel:
	var ring: Panel = Panel.new()
	ring.name = ring_name
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = color
	style.set_border_width_all(maxi(thinnest, roundi(face.size.x * share)))
	style.set_corner_radius_all(roundi(face.size.x * CardGeometry.CORNER))
	ring.add_theme_stylebox_override("panel", style)
	ring.size = face.size
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return ring
