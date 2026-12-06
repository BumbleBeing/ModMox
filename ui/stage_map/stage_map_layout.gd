class_name StageMapLayout
extends RefCounted
## Where the Stage Map draws things (milestone 17, signed off as prototypes/stage_map_screen):
## the map split into even cells, a row 320 pixels tall and a column 192 wide, each Node
## somewhere in its own cell; and the view, which frames the Hero's row near the bottom and
## the two rows ahead under the Run Bar, scrolling only up and down, and which the player can
## look ahead and back along the Stage a row at a time, with the Stage Rail down the left
## (game ADR 0121). Pure: no Nodes.

const SCREEN: Vector2 = Vector2(1920, 1080)
const BAR_HEIGHT: float = 96.0
const ROW_PITCH: float = 320.0
const COLUMN_PITCH: float = 192.0
## The framed row's centers stand this far down the screen.
const FRAMED_ROW_Y: float = SCREEN.y - 170.0
## A Node is drawn up to this far from the center of its cell, sideways and up or down.
const NODE_LEEWAY: Vector2 = Vector2(40.0, 80.0)
## A Node's 32 × 32 icon is drawn at twice its size; the Boss's Node is a larger disc.
const ICON_SCALE: int = 2
const ICON_RADIUS: float = 32.0
const BOSS_RADIUS: float = 52.0
## How far beyond a Node's edge a click still picks it.
const CLICK_SLACK: float = 4.0
## A glide along one row's length takes this long at Blazing; longer links take longer, and
## none takes less than the shortest.
const GLIDE_SECONDS: float = 0.8
const SHORTEST_GLIDE: float = 0.6
## A Map Backdrop is this many pixels, each drawn this many screen pixels square, so it is
## as wide as the screen and taller than all the view ever shows of the map (ADR 0038).
const MAP_BACKDROP_SIZE: Vector2i = Vector2i(320, 560)
const BACKDROP_PIXEL: int = 6
## A Node's halo (ADR 0038): a circle of the map's slate HALO_PIXELS pixels across, drawn
## at the whole scale nearest to reaching HALO_REACH beyond the Node's edge, widened by
## HALO_WIDEN, in three rings at these opacities from the Node outward.
const HALO_PIXELS: int = 32
const HALO_REACH: float = 12.0
const HALO_WIDEN: float = 1.1
const HALO_ALPHAS: Array[float] = [0.5, 0.3, 0.15]
## The Stage Rail (game ADR 0121): RAIL_WIDTH wide, down the left of the screen from
## RAIL_MARGIN under the Run Bar to RAIL_GAP above the return button, which stands
## RAIL_MARGIN in from the screen's corner, the rail centered over it. The first and last
## rows' boxes stand RAIL_INSET in from the rail's ends.
const RAIL_WIDTH: float = 44.0
const RAIL_MARGIN: float = 24.0
const RAIL_GAP: float = 16.0
const RAIL_INSET: float = 22.0
const RETURN_BUTTON_SIZE: Vector2 = Vector2(96, 112)


## The row framed at the bottom while the Hero is at [param hero_row], never past either
## end of the map.
static func framed_row(hero_row: float) -> float:
	return clampf(hero_row, 1.0, StageMap.ROWS - 2)


## The row framed at the bottom while the view looks [param look] rows ahead of the Hero at
## [param hero_row] (back along the Stage, below zero), never past either end of the map.
static func looked_row(hero_row: float, look: int) -> float:
	return framed_row(framed_row(hero_row) + look)


## How many rows ahead of the Hero at [param hero_row] the view looks with [param row]
## framed at the bottom, or as near as either end of the map allows (back, below zero).
static func look_to(hero_row: float, row: int) -> int:
	return roundi(framed_row(row) - framed_row(hero_row))


## The rows in view with the view at [param scroll_row]: from the one at the screen's foot
## (x) to the one at the Run Bar's (y), in parts of rows.
static func rows_in_view(scroll_row: float) -> Vector2:
	return Vector2(scroll_row - (SCREEN.y - FRAMED_ROW_Y) / ROW_PITCH, scroll_row + (FRAMED_ROW_Y - BAR_HEIGHT) / ROW_PITCH)


## Where the Stage Rail is drawn on the screen.
static func rail_rect() -> Rect2:
	var top: float = BAR_HEIGHT + RAIL_MARGIN
	var bottom: float = return_button_rect().position.y - RAIL_GAP
	return Rect2(return_button_rect().get_center().x - RAIL_WIDTH / 2.0, top, RAIL_WIDTH, bottom - top)


## Where the return button stands, eased in: at the Stage Rail's foot.
static func return_button_rect() -> Rect2:
	return Rect2(Vector2(RAIL_MARGIN, SCREEN.y - RAIL_MARGIN - RETURN_BUTTON_SIZE.y), RETURN_BUTTON_SIZE)


## How far down the Stage Rail [param row] stands (in parts of rows): the Start's at its
## foot, the Boss's at its top.
static func rail_y(row: float) -> float:
	var height: float = rail_rect().size.y
	return height - RAIL_INSET - (row - 1.0) * _rail_step()


## The row whose box on the Stage Rail is nearest [param y], down from the rail's top.
static func rail_row_at(y: float) -> int:
	var height: float = rail_rect().size.y
	return clampi(roundi(1.0 + (height - RAIL_INSET - y) / _rail_step()), 1, StageMap.ROWS)


static func _rail_step() -> float:
	return (rail_rect().size.y - 2.0 * RAIL_INSET) / (StageMap.ROWS - 1)


## The center of the cell at [param row] and [param column] with the view at
## [param scroll_row]. Row 1 is at the bottom.
static func cell_center(row: int, column: int, scroll_row: float) -> Vector2:
	return Vector2(
		SCREEN.x / 2.0 + (column - 5) * COLUMN_PITCH,
		FRAMED_ROW_Y - (row - scroll_row) * ROW_PITCH)


## Where [param node] is drawn with the view at [param scroll_row]: its cell's center moved
## by [param offset], a share (-1 to 1 each way) of NODE_LEEWAY.
static func node_spot(node: MapNode, offset: Vector2, scroll_row: float) -> Vector2:
	return (cell_center(node.row, node.column, scroll_row) + offset * NODE_LEEWAY).round()


## How far a Node of [param kind] reaches from its center.
static func radius_of(kind: StageMap.Kind) -> float:
	return BOSS_RADIUS if kind == StageMap.Kind.BOSS else ICON_RADIUS


## The id of the Node of [param visit] drawn under [param point] with the view at
## [param scroll_row], or -1.
static func node_at(point: Vector2, visit: StageVisit, scroll_row: float) -> int:
	for node: MapNode in visit.map.nodes:
		var spot: Vector2 = node_spot(node, visit.offsets.get(node.id, Vector2.ZERO), scroll_row)
		if spot.distance_to(point) <= radius_of(node.kind) + CLICK_SLACK:
			return node.id
	return -1


## How long the glide from [param from] to [param to] takes at [param speed].
static func glide_seconds(from: MapNode, to: MapNode, speed: GameSpeed.Speed) -> float:
	var rows: float = Vector2((to.column - from.column) * COLUMN_PITCH, (to.row - from.row) * ROW_PITCH).length() / ROW_PITCH
	return GameSpeed.seconds(maxf(SHORTEST_GLIDE, GLIDE_SECONDS * rows), speed)


## The glide's easing, slow at both ends: [param t] from 0 to 1.
static func eased(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


## Where the Map Backdrop is drawn with the view at [param scroll_row]: its bottom at the
## screen's with the view at the Start, moving with the Nodes (ADR 0038).
static func map_backdrop_rect(scroll_row: float) -> Rect2:
	var extent: Vector2 = Vector2(MAP_BACKDROP_SIZE * BACKDROP_PIXEL)
	return Rect2(Vector2(0.0, SCREEN.y - extent.y + (scroll_row - 1.0) * ROW_PITCH), extent)


## How many screen pixels square each of the halo's pixels is round a Node of
## [param radius].
static func halo_scale(radius: float) -> int:
	return maxi(1, roundi((radius + HALO_REACH) * HALO_WIDEN * 2.0 / HALO_PIXELS))


## The opacity of the halo's pixel [param x], [param y] round a Node of [param radius] at
## [param scale]: HALO_ALPHAS[0] under and next to the Node, each ring fainter, and clear
## outside the circle.
static func halo_alpha(x: int, y: int, radius: float, scale: int) -> float:
	var half: float = HALO_PIXELS / 2.0
	var distance: float = Vector2(x + 0.5 - half, y + 0.5 - half).length() * scale
	var outer: float = half * scale
	if distance > outer:
		return 0.0
	if distance <= radius:
		return HALO_ALPHAS[0]
	var ring: float = (outer - radius) / HALO_ALPHAS.size()
	return HALO_ALPHAS[mini(HALO_ALPHAS.size() - 1, floori((distance - radius) / ring))]
