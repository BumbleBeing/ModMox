extends GutTest
## CP9 and the shape CP10 checks (Choose your Packs, game ADR 0124): a Pack's colors are those
## of its cards that are not lands, in WUBRG order, one, two or none; and a Pack is well made
## only with a name, exactly 20 cards, its Face Card among them and not a basic land, no
## Power-9 card, and any focus point of its own on the art.

const GOBLIN_INSTIGATOR: String = "res://content/cards/core_set_2019/goblin_instigator.tres"
const CELESTIAL_UNICORN: String = "res://content/cards/adventures_in_the_forgotten_realms/celestial_unicorn.tres"
const RENEGADE_RALLIER: String = "res://content/cards/aether_revolt/renegade_rallier.tres"
const ORNITHOPTER: String = "res://content/cards/antiquities/ornithopter.tres"
const MOX_RUBY: String = "res://content/cards/alpha/mox_ruby.tres"
const MOUNTAIN: String = "res://content/cards/alpha/mountain.tres"

const WHITE: MmCardTypes.CardColor = MmCardTypes.CardColor.WHITE
const RED: MmCardTypes.CardColor = MmCardTypes.CardColor.RED
const GREEN: MmCardTypes.CardColor = MmCardTypes.CardColor.GREEN


func test_a_pack_of_red_cards_and_mountains_is_red() -> void:
	var pack: Pack = _pack({GOBLIN_INSTIGATOR: 12, MOUNTAIN: 8})

	assert_eq(pack.colors(), [RED] as Array[MmCardTypes.CardColor])


func test_a_pack_of_two_colors_gives_them_in_wubrg_order() -> void:
	var pack: Pack = _pack({GOBLIN_INSTIGATOR: 6, CELESTIAL_UNICORN: 6, MOUNTAIN: 8})

	assert_eq(pack.colors(), [WHITE, RED] as Array[MmCardTypes.CardColor])


func test_a_multicolored_card_gives_the_pack_each_of_its_colors() -> void:
	var pack: Pack = _pack({RENEGADE_RALLIER: 12, MOUNTAIN: 8})

	assert_eq(pack.colors(), [WHITE, GREEN] as Array[MmCardTypes.CardColor])


func test_a_pack_of_colorless_cards_and_lands_has_no_colors() -> void:
	var pack: Pack = _pack({ORNITHOPTER: 12, MOUNTAIN: 8})

	assert_eq(pack.colors(), [] as Array[MmCardTypes.CardColor])


func test_a_pack_of_twenty_cards_with_its_face_card_among_them_is_well_made() -> void:
	var pack: Pack = _pack({GOBLIN_INSTIGATOR: 12, MOUNTAIN: 8})

	assert_eq(pack.problems(), [] as Array[String])


func test_a_pack_must_hold_exactly_twenty_cards() -> void:
	assert_eq(_pack({GOBLIN_INSTIGATOR: 12, MOUNTAIN: 7}).problems(),
		["A Pack holds 20 cards, not 19."] as Array[String])
	assert_eq(_pack({GOBLIN_INSTIGATOR: 12, MOUNTAIN: 9}).problems(),
		["A Pack holds 20 cards, not 21."] as Array[String])


func test_a_pack_needs_a_name() -> void:
	var pack: Pack = _pack({GOBLIN_INSTIGATOR: 12, MOUNTAIN: 8})
	pack.name = " "

	assert_eq(pack.problems(), ["A Pack needs a name."] as Array[String])


func test_a_pack_needs_a_face_card_from_among_its_own_cards() -> void:
	var pack: Pack = _pack({GOBLIN_INSTIGATOR: 12, MOUNTAIN: 8})
	pack.face = null
	assert_eq(pack.problems(), ["A Pack needs a Face Card."] as Array[String])

	pack.face = _card(ORNITHOPTER)
	assert_eq(pack.problems(), ["Its Face Card, Ornithopter, is not one of its cards."] as Array[String])


func test_a_basic_land_cannot_be_a_packs_face_card() -> void:
	var pack: Pack = _pack({GOBLIN_INSTIGATOR: 12, MOUNTAIN: 8})
	pack.face = _card(MOUNTAIN)

	assert_eq(pack.problems(), ["A basic land cannot be its Face Card."] as Array[String])


func test_a_pack_holds_no_power_nine_card() -> void:
	var pack: Pack = _pack({GOBLIN_INSTIGATOR: 10, MOX_RUBY: 2, MOUNTAIN: 8})

	assert_eq(pack.problems(), ["Mox Ruby is a Power-9 card, which no Pack may hold."] as Array[String])


func test_a_pack_keeps_to_its_face_cards_own_focus_point_unless_it_has_one() -> void:
	var pack: Pack = _pack({GOBLIN_INSTIGATOR: 12, MOUNTAIN: 8})
	assert_false(pack.has_face_focus())

	pack.face_focus = Vector2(0.3, 1.0)
	assert_true(pack.has_face_focus())
	assert_eq(pack.problems(), [] as Array[String])


func test_a_packs_own_focus_point_must_lie_on_the_art() -> void:
	var pack: Pack = _pack({GOBLIN_INSTIGATOR: 12, MOUNTAIN: 8})
	pack.face_focus = Vector2(0.5, 1.2)

	assert_eq(pack.problems(), ["Its Face Card's focus point must lie on the art, from 0 to 1 each way."] as Array[String])


## A Pack named "Test Pack" of [param counts], each card file's path to its copies, in that
## order, its Face Card the first.
func _pack(counts: Dictionary) -> Pack:
	var pack: Pack = Pack.new()
	pack.name = "Test Pack"
	for path: String in counts:
		for copy: int in int(counts[path]):
			pack.cards.append(_card(path))
	pack.face = _card(counts.keys()[0])
	return pack


func _card(path: String) -> MmCardDefinition:
	return load(path) as MmCardDefinition
