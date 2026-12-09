class_name PackCell
extends Control
## A Pack offered on Choose your Packs: its face, risen by lift (0 at rest, 1 under the
## cursor, three blocks higher) over its shadow. A click on it takes the Pack.

## How far a Pack rises under the cursor: three of its blocks.
const LIFT: int = PackFace.U * 3

var face: PackFace = null
var lift: float = 0.0:
	set(value):
		lift = value
		if face != null:
			face.position = Vector2(0, LIFT * (1.0 - lift))
		queue_redraw()


## A cell offering [param pack], at rest.
static func of(pack: Pack) -> PackCell:
	var cell: PackCell = PackCell.new()
	cell.custom_minimum_size = PackFace.whole_size() + Vector2(0, LIFT)
	cell.face = PackFace.of(pack)
	cell.add_child(cell.face)
	cell.lift = 0.0
	cell.mouse_filter = Control.MOUSE_FILTER_STOP
	cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return cell


func _draw() -> void:
	if face == null or not face.visible:
		return
	var drop: float = 2 + 5 * lift
	draw_rect(Rect2(Vector2(6, LIFT + drop), face.size - Vector2(12, 0)), Color(0, 0, 0, 0.18 + 0.14 * lift))
