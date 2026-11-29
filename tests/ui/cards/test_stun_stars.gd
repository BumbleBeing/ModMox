extends GutTest
## The Stun Stars turn above the middle of the art of a permanent with stun counters on it
## (CR 122.1d, game ADR 0108): one pixel-art star for each counter, spread evenly round a
## flat ring that goes round once every 2.4 seconds, drawn at a whole multiple of its size.

const ART: Vector2 = Vector2(155.0, 126.0)


func test_the_star_is_nine_pixels_square() -> void:
	assert_eq(StunStars.star().get_size(), Vector2(StunStars.STAR_PIXELS, StunStars.STAR_PIXELS))


func test_a_star_is_drawn_at_the_largest_whole_multiple_of_its_size_that_fits() -> void:
	var most: float = StunStars.MOST_OF_ART

	assert_eq(StunStars.star_side(Vector2(400.0, 27.0 / most)), 27.0)
	assert_eq(StunStars.star_side(Vector2(400.0, 27.0 / most - 1.0)), 18.0, "Never a part of a pixel.")
	assert_eq(StunStars.star_side(Vector2(18.0 / most, 400.0)), 18.0, "The art's shorter side decides.")
	assert_eq(StunStars.star_side(Vector2(20.0, 20.0)), 9.0, "Never smaller than it was drawn.")


func test_one_star_starts_at_the_front_of_the_ring_above_the_middle_of_the_art() -> void:
	var middle: Vector2 = StunStars.ring_middle(ART)

	var star: Rect2 = StunStars.star_rect(0, 1, 0.0, ART)

	assert_lt(middle.y, ART.y / 2.0, "The ring is above the art's middle.")
	assert_almost_eq(middle.x, ART.x / 2.0, 0.001)
	assert_almost_eq(star.get_center(), middle + Vector2(0.0, StunStars.ring_radii(ART).y), Vector2(1.0, 1.0),
		"The front of the ring, nearest the player.")
	assert_eq(star.position, star.position.round(), "On whole pixels.")
	assert_eq(star.size, Vector2.ONE * StunStars.star_side(ART))


func test_it_goes_round_once_every_loop_and_starts_again() -> void:
	var start: Rect2 = StunStars.star_rect(0, 1, 0.0, ART)
	var quarter: Rect2 = StunStars.star_rect(0, 1, StunStars.LOOP_SECONDS / 4.0, ART)

	assert_ne(quarter, start, "It has moved round.")
	assert_eq(StunStars.star_rect(0, 1, StunStars.LOOP_SECONDS, ART), start)
	assert_eq(StunStars.star_rect(0, 1, StunStars.LOOP_SECONDS * 3.0 + 0.6, ART), StunStars.star_rect(0, 1, 0.6, ART))


func test_the_stars_are_spread_evenly_round_the_ring() -> void:
	var middle: Vector2 = StunStars.ring_middle(ART)
	var radii: Vector2 = StunStars.ring_radii(ART)

	var front: Rect2 = StunStars.star_rect(0, 2, 0.0, ART)
	var back: Rect2 = StunStars.star_rect(1, 2, 0.0, ART)

	assert_almost_eq(front.get_center(), middle + Vector2(0.0, radii.y), Vector2(1.0, 1.0))
	assert_almost_eq(back.get_center(), middle - Vector2(0.0, radii.y), Vector2(1.0, 1.0), "Halfway round.")
	for count: int in [3, 5]:
		var centers: Array[Vector2] = []
		for index: int in count:
			centers.append(StunStars.star_rect(index, count, 0.0, ART).get_center())
		assert_eq(centers.size(), count, "One star for each counter.")


func test_the_ring_stays_inside_the_art_however_the_card_lies() -> void:
	var middle: Vector2 = StunStars.ring_middle(ART)
	var radii: Vector2 = StunStars.ring_radii(ART)
	var side: float = StunStars.star_side(ART)
	var shorter: float = minf(ART.x, ART.y)

	assert_lt(2.0 * radii.x + side, shorter, "As wide as the art is tall, so it fits a tapped face too.")
	assert_gt(middle.y - radii.y - side / 2.0, ART.y / 2.0 - shorter / 2.0)


func test_it_covers_the_art_turns_about_its_middle_and_takes_no_clicks() -> void:
	var art: Rect2 = Rect2(10.0, 30.0, ART.x, ART.y)

	var stars: StunStars = StunStars.make(art, 3)
	add_child_autofree(stars)

	assert_eq(stars.count, 3)
	assert_eq(stars.position, art.position)
	assert_eq(stars.size, art.size)
	assert_eq(stars.pivot_offset, art.size / 2.0, "It turns back about the art's middle.")
	assert_eq(stars.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_eq(stars.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(stars.star_texture(), StunStars.star(), "It holds its star, so the star is not freed before it is drawn.")
