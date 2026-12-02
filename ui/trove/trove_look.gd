class_name TroveLook
extends RefCounted
## How the Trove's window is drawn (milestone 26, signed off as prototypes/trove_screen/,
## layout B): the Spoils' window, its bar and its Take buttons, over the dimmed Stage Map, with
## the Satchel's entries and Worn column in the window's warm gray.

## The dimming, which stops under the Run Bar.
const DIM: Color = Color(0, 0, 0, 0.6)
const WINDOW_WIDTH: float = 1240.0
const ROW_GAP: int = 24
const ENTRY_GAP: int = 12
const ENTRY_SEPARATION: int = 16
const TEXT: Color = Color8(228, 231, 238)
## The Worn column, set into the window: its ground, edge and room, the Portrait's and the
## Armor Slots' ground, and the gap between its rows.
const SET_IN_EDGE: Color = Color("#14171c")
const SLOT_GROUND: Color = Color("#221c1c")
const COLUMN_RADIUS: int = 14
const COLUMN_PADDING: int = 20
const COLUMN_GAP: int = 14
const PORTRAIT_SCALE: int = 5
const PORTRAIT_SIDE: int = 32 * PORTRAIT_SCALE
const COLUMN_WIDTH: int = PORTRAIT_SIDE + 8 + COLUMN_PADDING * 2
const SLOT_SIDE: int = SatchelLook.ICON_SIDE
## The Take button: the Spoils' button's fill, in the Steel Frame.
const TAKE_SIZE: Vector2 = Vector2(150, 52)
const TAKE_FONT: int = 24
## The ring round an entry taken and the Armor Slot a taken Armor was put on in.
const RING: Color = Color.WHITE
const RING_WIDTH: int = 4
## What the entries not taken fade to.
const FADED: float = 0.25
## How long the window fades in and out, slow at both ends, and how long a take shows before it
## does, at Blazing; the Game Speed scales both.
const FADE_SECONDS: float = 0.25
const HOLD_SECONDS: float = 0.6


## How wide an entry's words are, given from the start so that they are never laid out wrapping
## narrower: what is left of the window beside the Worn column, the picture and Take.
static func words_width() -> float:
	return (WINDOW_WIDTH - WindowLook.MARGIN * 2 - COLUMN_WIDTH - ROW_GAP - SatchelLook.PAPER_PADDING.x * 2
			- SatchelLook.TILE_SIDE - ENTRY_SEPARATION * 2 - TAKE_SIZE.x)


## The ground of something set into the window: flat, dark-edged.
static func set_in(fill: Color, radius: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.set_border_width_all(2)
	style.border_color = SET_IN_EDGE
	return style


## The Worn column's ground: the window's gray, darkened.
static func column_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = set_in(WindowLook.FILL.darkened(0.45), COLUMN_RADIUS)
	style.set_content_margin_all(COLUMN_PADDING)
	return style


## A white ring, rounded by [param radius], drawn over a thing's whole box.
static func ring(radius: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.draw_center = false
	style.set_corner_radius_all(radius)
	style.set_border_width_all(RING_WIDTH)
	style.border_color = RING
	return style


## A frame that draws only a drop shadow under what it holds, from a box rounded by
## [param radius], dropped [param drop] pixels, as the Spoils' parts cast.
static func shadow_style(radius: int, drop: float) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.set_corner_radius_all(radius)
	style.shadow_color = SpoilsScreen.SHADOW
	style.shadow_size = SpoilsScreen.SHADOW_SIZE
	style.shadow_offset = Vector2(0, drop)
	return style
