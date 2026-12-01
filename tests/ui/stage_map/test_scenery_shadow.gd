extends GutTest
## The Scenery Shadow: a Scenery Piece's sprite laid on the ground away from the light. The
## ground is the bottom of the lowest row the sprite fills, and each pixel's shadow falls
## from its foot by the Lean for each pixel it stands above it, so the shadow is the sprite
## sheared and stretched or squashed, on the sprite's own pixel grid.


## A [param size] sprite, clear but for [param filled].
func _sprite(size: Vector2i, filled: Array[Rect2i]) -> Image:
	var image: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for rect: Rect2i in filled:
		image.fill_rect(rect, Color.WHITE)
	return image


## A pole one pixel wide and four high, in column [param column] of a sprite 4 wide, standing
## on its bottom row.
func _pole(column: int = 1) -> Image:
	return _sprite(Vector2i(4, 8), [Rect2i(column, 4, 1, 4)])


## Where [param shadow] is shaded, in the sprite's pixels, top to bottom and left to right.
func _shaded(shadow: SceneryShadow) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y: int in shadow.image.get_height():
		for x: int in shadow.image.get_width():
			if shadow.image.get_pixel(x, y).a > 0.0:
				found.append(shadow.offset + Vector2i(x, y))
	return found


func test_a_poles_shadow_steps_along_one_pixel_for_each_pixel_up() -> void:
	var shadow: SceneryShadow = SceneryShadow.cast(_pole(), false, Vector2(1, -1))

	assert_eq(_shaded(shadow), [Vector2i(4, 4), Vector2i(3, 5), Vector2i(2, 6), Vector2i(1, 7)] as Array[Vector2i],
		"leaning up and right from its foot, behind the pole")


func test_the_shadow_falls_from_the_lowest_row_the_sprite_fills() -> void:
	var raised: Image = _sprite(Vector2i(4, 12), [Rect2i(1, 4, 1, 4)])

	assert_eq(_shaded(SceneryShadow.cast(raised, false, Vector2(1, -1))), _shaded(SceneryShadow.cast(_pole(), false, Vector2(1, -1))),
		"the empty rows under the pole are not ground")


func test_a_light_from_behind_lays_the_shadow_in_front_below_the_ground() -> void:
	var shadow: SceneryShadow = SceneryShadow.cast(_pole(), false, Vector2(1, 1))

	assert_eq(_shaded(shadow), [Vector2i(1, 8), Vector2i(2, 9), Vector2i(3, 10), Vector2i(4, 11)] as Array[Vector2i])


func test_a_short_shadow_squashes_the_sprite_and_a_long_one_stretches_it() -> void:
	var block: Image = _sprite(Vector2i(4, 4), [Rect2i(0, 0, 4, 4)])

	var short: SceneryShadow = SceneryShadow.cast(block, false, Vector2(0, 0.5))
	var long: SceneryShadow = SceneryShadow.cast(block, false, Vector2(0, 2))

	assert_eq(short.offset, Vector2i(0, 4), "starting under the block")
	assert_eq(short.image.get_size(), Vector2i(4, 2), "half as high")
	assert_eq(_shaded(short).size(), 8, "and all of it shaded")
	assert_eq(long.offset, Vector2i(0, 4))
	assert_eq(long.image.get_size(), Vector2i(4, 8), "twice as high")
	assert_eq(_shaded(long).size(), 32)


func test_a_sprite_facing_the_other_way_still_throws_its_shadow_away_from_the_light() -> void:
	var shadow: SceneryShadow = SceneryShadow.cast(_pole(0), true, Vector2(1, -1))

	assert_eq(_shaded(shadow), [Vector2i(6, 4), Vector2i(5, 5), Vector2i(4, 6), Vector2i(3, 7)] as Array[Vector2i],
		"the pole stands in the last column once mirrored, and its shadow still leans right")


func test_it_is_shaded_in_the_shadow_color_and_clear_elsewhere() -> void:
	var shadow: SceneryShadow = SceneryShadow.cast(_pole(), false, Vector2(1, -1))

	for y: int in shadow.image.get_height():
		for x: int in shadow.image.get_width():
			var pixel: Color = shadow.image.get_pixel(x, y)
			# An 8-bit alpha keeps the shadow's to the nearest 255th.
			var is_shadow: bool = pixel.r == 0.0 and pixel.g == 0.0 and pixel.b == 0.0 \
				and absf(pixel.a - SceneryShadow.COLOR.a) <= 1.0 / 255.0
			assert_true(is_shadow or pixel.a == 0.0, "pixel %d, %d" % [x, y])
	assert_eq(SceneryShadow.COLOR, Color(0, 0, 0, 0.3))


func test_an_empty_sprite_or_a_light_from_straight_aside_throws_no_shadow() -> void:
	assert_eq(_shaded(SceneryShadow.cast(_sprite(Vector2i(4, 4), []), false, Vector2(1, 1))), [] as Array[Vector2i])
	assert_eq(_shaded(SceneryShadow.cast(_pole(), false, Vector2(1, 0))), [] as Array[Vector2i])


func test_the_lean_points_away_from_the_light() -> void:
	var from_upper_left: Vector2 = SceneryShadow.lean_of(135.0, 1.0)
	var from_above: Vector2 = SceneryShadow.lean_of(90.0, 0.5)
	var from_lower_right: Vector2 = SceneryShadow.lean_of(-45.0, 2.0)

	assert_almost_eq(from_upper_left, Vector2(sqrt(0.5), sqrt(0.5)), Vector2.ONE * 0.0001, "down and to the right")
	assert_almost_eq(from_above, Vector2(0, 0.5), Vector2.ONE * 0.0001, "straight down the screen, in front")
	assert_almost_eq(from_lower_right, Vector2(-sqrt(2.0), -sqrt(2.0)), Vector2.ONE * 0.0001, "up and to the left, behind")


## Where the light comes from is each Stage's (StageDefinition.light_angle); how long the
## shadows are is the same everywhere.
func test_shadows_lie_short() -> void:
	assert_eq(SceneryShadow.LENGTH, 0.6)


func test_it_is_drawn_at_the_sprites_scale_from_where_the_sprite_is_drawn() -> void:
	var shadow: SceneryShadow = SceneryShadow.cast(_pole(), false, Vector2(1, 1))

	assert_eq(shadow.drawn_rect(Rect2(100, 200, 16, 32), 4), Rect2(104, 232, 16, 16))
