extends GutTest
## Every Region of the Encounter Screen is worked out from the screen's size, so the layout
## can be checked without a window.

const SIZES: Array[Vector2] = [Vector2(1920, 1080), Vector2(2560, 1080), Vector2(1920, 1440)]
## Everything right of the sidebar on a 1920 x 1080 screen.
const OPENING_AREA: Rect2 = Rect2(340, 0, 1580, 1080)


func test_no_two_regions_overlap_at_any_supported_size() -> void:
	# 1280 × 720 is 1920 × 1080 scaled down (A205), so it lays out exactly like it.
	for screen: Vector2 in SIZES:
		var regions: Dictionary[String, Rect2] = EncounterLayout.regions(screen)
		for first: int in EncounterLayout.LEAVES.size():
			for second: int in range(first + 1, EncounterLayout.LEAVES.size()):
				var one: String = EncounterLayout.LEAVES[first]
				var other: String = EncounterLayout.LEAVES[second]
				assert_false(regions[one].intersects(regions[other]), "%s and %s overlap at %s." % [one, other, screen])


func test_every_region_is_on_the_screen() -> void:
	for screen: Vector2 in SIZES:
		var regions: Dictionary[String, Rect2] = EncounterLayout.regions(screen)
		for region: String in regions:
			assert_true(Rect2(Vector2.ZERO, screen).encloses(regions[region]), "%s is off the screen at %s." % [region, screen])


func test_a_hand_of_any_size_rests_inside_its_bounds() -> void:
	var hand: Rect2 = EncounterLayout.regions(Vector2(1920, 1080))["hero_hand"]
	var card: Vector2 = Vector2(EncounterLayout.HAND_CARD_HEIGHT * CardGeometry.ASPECT, EncounterLayout.HAND_CARD_HEIGHT)

	for count: int in [1, 2, 7, 12, 25, 40]:
		var rest: Array[Vector2] = EncounterLayout.hand_rest(count, hand, card)
		assert_gt(rest[0].x, hand.position.x - 0.01, "%d cards start inside." % count)
		assert_lt(rest[count - 1].x + card.x, hand.end.x + 0.01, "%d cards end inside." % count)
		if count > 2:
			assert_almost_eq(rest[1].x - rest[0].x, rest[count - 1].x - rest[count - 2].x, 0.01, "Evenly spread.")


func test_the_option_menu_stays_inside_the_battlefield() -> void:
	var field: Rect2 = EncounterLayout.regions(Vector2(1920, 1080))["battlefield"]

	for at: Vector2 in [field.end, field.position, Vector2(field.end.x, field.position.y), field.end + Vector2(500, 500),
			field.position - Vector2(500, 500)]:
		assert_true(field.encloses(EncounterLayout.menu_rect(at, 4, field)), "Clicked at %s." % at)


func test_above_the_hands_strip_is_where_a_card_is_played_and_the_left_panels_are_off_limits() -> void:
	var regions: Dictionary[String, Rect2] = EncounterLayout.regions(SIZES[0])
	var strip_top: float = regions["hero_hand"].position.y

	assert_true(EncounterLayout.is_above_hand(Vector2(900, strip_top - 1.0), regions))
	assert_false(EncounterLayout.is_above_hand(Vector2(900, strip_top), regions), "The strip itself is the hand.")
	assert_false(EncounterLayout.is_above_hand(regions["info"].get_center(), regions), "The Info Panel is in the strip (A382).")
	assert_true(EncounterLayout.is_above_hand(regions["hero_graveyard"].position, regions), "The piles are above it too (A372).")
	assert_true(EncounterLayout.is_over_panels(Vector2(regions["sidebar"].end.x - 1.0, 500), regions))
	assert_false(EncounterLayout.is_over_panels(Vector2(regions["sidebar"].end.x, 500), regions))
	assert_true(EncounterLayout.is_over_panels(regions["hero_panel"].get_center(), regions))
	assert_false(EncounterLayout.is_over_panels(regions["info"].get_center(), regions))


func test_the_opening_hands_words_and_buttons_stand_clear_of_the_cards() -> void:
	for count: int in [0, 1, 7, 8, 9, 10]:
		var parts: Dictionary[String, Rect2] = EncounterLayout.opening_hand(count, OPENING_AREA)
		var box: Rect2 = _fan_box(count)
		for key: String in ["heading", "under_heading", "buttons", "villain"]:
			assert_true(OPENING_AREA.encloses(parts[key]), "%d cards: %s is inside." % [count, key])
			if count > 0:
				assert_false(box.intersects(parts[key]), "%d cards: %s is clear of the cards, turned as they are." % [count, key])
		assert_lt(parts["heading"].end.y, parts["under_heading"].end.y)
		assert_lt(parts["buttons"].end.y, parts["villain"].position.y + 1.0)


## The corners of a card drawn in [param rect] and turned by [param turn] about the middle
## of its bottom edge: top left, top right, bottom right, bottom left.
func _corners(rect: Rect2, turn: float) -> Array[Vector2]:
	var pivot: Vector2 = rect.position + Vector2(rect.size.x / 2.0, rect.size.y)
	var found: Array[Vector2] = []
	for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		found.append(pivot + (corner - pivot).rotated(turn))
	return found


## The box around everything drawn of an opening hand of [param count] cards.
func _fan_box(count: int) -> Rect2:
	var cards: Array[Rect2] = EncounterLayout.opening_hand_cards(count, count, OPENING_AREA)
	var turns: Array[float] = EncounterLayout.opening_hand_turns(count, count)
	if cards.is_empty():
		return Rect2()
	var box: Rect2 = Rect2(_corners(cards[0], turns[0])[0], Vector2.ZERO)
	for index: int in count:
		for corner: Vector2 in _corners(cards[index], turns[index]):
			box = box.expand(corner)
	return box


func test_a_pile_is_found_by_its_zone_and_its_player() -> void:
	var regions: Dictionary[String, Rect2] = EncounterLayout.regions(Vector2(1920, 1080))

	for zone_kind: MmZone.Kind in [MmZone.Kind.LIBRARY, MmZone.Kind.GRAVEYARD, MmZone.Kind.EXILE]:
		for is_hero: bool in [true, false]:
			assert_true(regions.has(EncounterLayout.pile_key(zone_kind, is_hero)))
	assert_eq(EncounterLayout.pile_key(MmZone.Kind.GRAVEYARD, true), "hero_graveyard")
	assert_eq(EncounterLayout.pile_key(MmZone.Kind.LIBRARY, false), "villain_library")


func test_only_the_name_strip_of_an_attachment_takes_the_mouse() -> void:
	var footprint: Vector2 = Vector2(150.0, 165.0)

	var shown: Rect2 = EncounterLayout.attached_shown(footprint, 30.0)

	assert_eq(shown, Rect2(120.0, 0.0, 30.0, 165.0), "The rest is behind the permanent it is attached to.")
