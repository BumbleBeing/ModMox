class_name PackSlot
extends Control
## A slot under Choose your Packs' offer for a Pack taken, set into the window: a faint outline
## of a Pack while empty, and the Pack drawn a quarter of its size once it is taken.

## How much smaller a Pack is drawn in its slot, and the slot's room round it.
const MINI: float = 0.25
const PAD: int = 6

var _face: PackFace = null


func _init() -> void:
	custom_minimum_size = PackFace.whole_size() * MINI + Vector2(PAD, PAD) * 2
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Where a Pack's face sits in the slot, on the screen.
func face_position() -> Vector2:
	return global_position + Vector2(PAD, PAD)


## Shows [param pack] in the slot, or nothing when it is null.
func show_pack(pack: Pack) -> void:
	if _face != null:
		remove_child(_face)
		_face.queue_free()
		_face = null
	if pack != null:
		_face = PackFace.of(pack)
		_face.scale = Vector2(MINI, MINI)
		_face.position = Vector2(PAD, PAD)
		add_child(_face)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), WindowLook.FILL.darkened(0.45))
	draw_rect(Rect2(Vector2.ZERO, size), WindowLook.EDGE, false, 3.0)
	if _face == null:
		draw_rect(Rect2(Vector2(PAD, PAD), size - Vector2(PAD, PAD) * 2), Color(WindowLook.STEEL, 0.35), false, 2.0)
