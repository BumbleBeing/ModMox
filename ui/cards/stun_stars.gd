class_name StunStars
extends Control
## The Stun Stars (game glossary): dizzy stars turning on a flat ring above the middle of the
## art of a permanent with stun counters on it, one star for each counter (CR 122.1d, game
## ADR 0108). The user chose them over a bead from a prototype.
##
## The star is pixel art, drawn at a whole multiple of its size with hard edges. Every ring
## reads the same clock, the time since the game started, so one made by a redraw is where
## the one it replaces had got to, and all of them turn together. It keeps the same time at
## every Game Speed, as the Sickness Spiral does: it says what the permanent is, and is no
## part of the game's pace. It covers the art and is turned back about the art's middle as
## the card turns, so the ring stays level on a tapped face.
##
## The star is built from tools/sprites/stun_star.txt:
##   ASEPRITE=... tools/sprites/build.sh tools/sprites/stun_star.txt ui/sprites/encounter

const STAR_PATH: String = "res://ui/sprites/encounter/stun_star.png"
## The star's width and height as drawn.
const STAR_PIXELS: int = 9
const LOOP_SECONDS: float = 2.4
## A star is at most this much of the art's shorter side.
const MOST_OF_ART: float = 0.22
## How far the ring's middle is above the art's middle, and the ring's half-width and
## half-height, each a fraction of the art's shorter side, so it fits a tapped face as well.
const RING_RISE: float = 0.26
const RING_WIDTH: float = 0.36
const RING_HEIGHT: float = 0.1

## How many stun counters, so how many stars.
var count: int = 0

var _seconds: float = 0.0
## Held for as long as the stars are, since a texture only drawn in _draw() is freed before
## the frame is rendered, and the stars would show as blank squares.
var _star: Texture2D = null


## The star, as drawn.
static func star() -> Texture2D:
	return load(STAR_PATH) as Texture2D


## How wide and tall a star is over art of [param art_size]: the largest whole multiple of
## its own size that is at most MOST_OF_ART of the art's shorter side, and never smaller than
## it was drawn.
static func star_side(art_size: Vector2) -> float:
	var most: float = minf(art_size.x, art_size.y) * MOST_OF_ART
	return maxf(1.0, floorf(most / STAR_PIXELS + 0.0001)) * STAR_PIXELS


## The ring's middle, from the art's top left corner, for art of [param art_size].
static func ring_middle(art_size: Vector2) -> Vector2:
	return art_size / 2.0 - Vector2(0.0, minf(art_size.x, art_size.y) * RING_RISE)


## The ring's half-width and half-height for art of [param art_size].
static func ring_radii(art_size: Vector2) -> Vector2:
	var shorter: float = minf(art_size.x, art_size.y)
	return Vector2(shorter * RING_WIDTH, shorter * RING_HEIGHT)


## Where star [param index] of [param stars] is drawn [param seconds] into the game, from
## the art's top left corner, on whole pixels: the first at the front of the ring as the loop
## starts, the rest spread evenly round it.
static func star_rect(index: int, stars: int, seconds: float, art_size: Vector2) -> Rect2:
	var angle: float = fposmod(seconds, LOOP_SECONDS) / LOOP_SECONDS * TAU + PI / 2.0 + TAU * index / stars
	var radii: Vector2 = ring_radii(art_size)
	var middle: Vector2 = ring_middle(art_size) + Vector2(cos(angle) * radii.x, sin(angle) * radii.y)
	var side: float = star_side(art_size)
	return Rect2((middle - Vector2(side, side) / 2.0).round(), Vector2(side, side))


## The stars for [param stun_count] stun counters over [param art], a Battlefield Face's art
## box.
static func make(art: Rect2, stun_count: int) -> StunStars:
	var stars: StunStars = StunStars.new()
	stars.count = stun_count
	stars.position = art.position
	stars.size = art.size
	stars.pivot_offset = art.size / 2.0
	stars.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars._seconds = _now()
	stars._star = star()
	return stars


## The star these stars draw.
func star_texture() -> Texture2D:
	return _star


func _process(_delta: float) -> void:
	_seconds = _now()
	queue_redraw()


func _draw() -> void:
	var places: Array[Rect2] = []
	for index: int in count:
		places.append(star_rect(index, count, _seconds, size))
	# The back of the ring first, so a star in front is drawn over one behind it.
	places.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.y < b.position.y)
	for place: Rect2 in places:
		draw_texture_rect(_star, place, false)


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
