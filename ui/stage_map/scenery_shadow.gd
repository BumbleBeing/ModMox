class_name SceneryShadow
extends RefCounted
## A Scenery Shadow (game glossary; ADR 0038): the shadow a Scenery Piece casts on the Map Backdrop, its sprite laid on
## the ground away from the light. The ground under a sprite is the bottom edge of the lowest
## row it fills, and each of its pixels stands some height over it; that pixel's shadow falls
## from its foot by the Lean for each pixel of height. So the shadow is the sprite sheared
## and stretched or squashed along the light, on the sprite's own pixel grid, drawn at the
## piece's scale under every piece. Each pixel of the shadow is shaded if the sprite's pixel
## that falls on its center is filled, so its edges are as crisp as the sprite's. A piece
## facing the other way casts the shadow of its mirrored sprite, still away from the light.
## Pure: no Nodes.

## How long a shadow is for the height of what casts it: the lower the light, the longer.
## Where the light comes from is each Stage's own (StageDefinition.light_angle).
const LENGTH: float = 0.6
const COLOR: Color = Color(0, 0, 0, 0.3)
## How filled a sprite's pixel must be to cast a shadow.
const FILLED: float = 0.5

## Its picture: COLOR wherever the shadow falls, clear elsewhere.
var image: Image
## Where its top-left corner lies from the sprite's, in the sprite's pixels.
var offset: Vector2i
var texture: ImageTexture


func _init(picture: Image, at: Vector2i) -> void:
	image = picture
	offset = at
	texture = ImageTexture.create_from_image(picture)


## The shadow [param sprite] casts, mirrored first if [param is_mirrored], the shadow of a
## pixel one above the ground falling [param lean] from its foot, in the sprite's pixels
## across and down. A light from straight to one side, with no down or up to its Lean, lays
## every shadow flat along the ground, too thin to draw, so it casts none.
static func cast(sprite: Image, is_mirrored: bool, lean: Vector2) -> SceneryShadow:
	var silhouette: Image = sprite
	if is_mirrored:
		silhouette = sprite.duplicate()
		silhouette.flip_x()
	var ground: int = _ground_of(silhouette)
	if ground == 0 or is_zero_approx(lean.y):
		return _none()
	# Where the shadow of the highest pixel lands from its foot.
	var reach: Vector2 = lean * ground
	var left: int = floori(minf(0.0, reach.x))
	var top: int = floori(minf(ground, ground + reach.y))
	var right: int = ceili(silhouette.get_width() + maxf(0.0, reach.x))
	var bottom: int = ceili(maxf(ground, ground + reach.y))
	var picture: Image = Image.create_empty(right - left, bottom - top, false, Image.FORMAT_RGBA8)
	for y: int in picture.get_height():
		for x: int in picture.get_width():
			var center: Vector2 = Vector2(left + x + 0.5, top + y + 0.5)
			# How high the pixel stands whose shadow falls on this center.
			var height: float = (center.y - ground) / lean.y
			if height <= 0.0 or height > ground:
				continue
			var source: Vector2i = Vector2i(floori(center.x - height * lean.x), floori(ground - height))
			if source.x >= 0 and source.x < silhouette.get_width() and silhouette.get_pixelv(source).a > FILLED:
				picture.set_pixel(x, y, COLOR)
	var used: Rect2i = picture.get_used_rect()
	if not used.has_area():
		return _none()
	return SceneryShadow.new(picture.get_region(used), Vector2i(left, top) + used.position)


## How far from its foot the shadow of a pixel one above the ground falls, in pixels across
## and down, for a light from [param light_angle] (as StageDefinition.light_angle) throwing shadows
## [param length] times as long as what casts them is high.
static func lean_of(light_angle: float, length: float) -> Vector2:
	var from: float = deg_to_rad(light_angle)
	return Vector2(-cos(from), sin(from)) * length


## Where it is drawn for its sprite drawn in [param sprite_rect], [param scale] screen pixels
## to each of the sprite's.
func drawn_rect(sprite_rect: Rect2, scale: int) -> Rect2:
	return Rect2(sprite_rect.position + Vector2(offset * scale), Vector2(image.get_size() * scale))


## The bottom edge of the lowest row [param sprite] fills, or 0 if it fills none.
static func _ground_of(sprite: Image) -> int:
	for y: int in range(sprite.get_height() - 1, -1, -1):
		for x: int in sprite.get_width():
			if sprite.get_pixel(x, y).a > FILLED:
				return y + 1
	return 0


## No shadow: one clear pixel.
static func _none() -> SceneryShadow:
	return SceneryShadow.new(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8), Vector2i.ZERO)
