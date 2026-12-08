class_name Inspection
extends RefCounted
## Which card the Inspector shows (13h, ADR 0033): the Pinned card, which a right-click
## pins, and while none is pinned the card under the cursor, as the deckbuilder's does. The
## screen keeps one of these outside the nodes it redraws and tells it of right-clicks and,
## every frame, of what the cursor is over.

## No card: object IDs start above this.
const NOTHING: int = 0
## How long the hovered card is still shown after the cursor leaves it, so that crossing
## the gap between two cards does not flash the sidebar (A458).
const HOVER_HOLD_SECONDS: float = 0.15

var _pinned: int = NOTHING
var _hovered: int = NOTHING
## How long the cursor has been off the hovered card.
var _hovered_off_for: float = 0.0
var _is_dragging: bool = false


## A right-click on the card [param object_id], or on NOTHING: it pins that card, and on
## the Pinned card or on nothing lets the Pinned card go. While something is dragged a
## right-click puts it down and means nothing here.
func right_click(object_id: int) -> void:
	if _is_dragging:
		return
	_pinned = NOTHING if object_id == _pinned else object_id


## The cursor is over the card [param object_id], or over NOTHING, for [param delta]
## seconds. A card is hovered at once, and let go HOVER_HOLD_SECONDS after the cursor
## leaves it for nothing. Nothing is hovered while something is dragged.
func hover(object_id: int, delta: float) -> void:
	if _is_dragging:
		_hovered = NOTHING
	elif object_id != NOTHING:
		_hovered = object_id
		_hovered_off_for = 0.0
	elif _hovered != NOTHING:
		_hovered_off_for += delta
		if _hovered_off_for >= HOVER_HOLD_SECONDS:
			_hovered = NOTHING


## Lets the Pinned card go.
func let_go() -> void:
	_pinned = NOTHING


## Whether a card or a trigger is being dragged.
func set_dragging(is_dragging: bool) -> void:
	_is_dragging = is_dragging


## Forgets the Pinned card if it is not among [param object_ids], the cards that can still
## be seen.
func keep_only(object_ids: Array[int]) -> void:
	if not object_ids.has(_pinned):
		_pinned = NOTHING
	if not object_ids.has(_hovered):
		_hovered = NOTHING


## The card to show, or NOTHING: the Pinned card, or the hovered one while none is pinned.
func shown() -> int:
	return _pinned if _pinned != NOTHING else _hovered


func pinned() -> int:
	return _pinned
