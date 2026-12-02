extends GutTest
## A Potion Icon is a 32 × 32 pixel icon that stands on a raised plate in its Rarity's color
## (ADR 0033, as amended): large, in the Inspector, with a margin of one art pixel; small, on
## an entry, filling the plate.

const COMMON: MmCardDefinition.Rarity = MmCardDefinition.Rarity.COMMON
const UNCOMMON: MmCardDefinition.Rarity = MmCardDefinition.Rarity.UNCOMMON
const RARE: MmCardDefinition.Rarity = MmCardDefinition.Rarity.RARE
const MYTHIC: MmCardDefinition.Rarity = MmCardDefinition.Rarity.MYTHIC


func test_a_potion_without_an_icon_gets_the_plain_bottle() -> void:
	assert_false(PotionArt.has_icon("no_such_potion"))
	assert_eq(PotionArt.icon_of("no_such_potion"), PotionArt.icon_of(PotionArt.BOTTLE))
	assert_ne(PotionArt.icon_of("big_gulp"), PotionArt.icon_of(PotionArt.BOTTLE))
	assert_eq(PotionArt.icon_of(PotionArt.BOTTLE).get_size(), Vector2(32, 32))


func test_every_rarity_has_a_plate() -> void:
	for rarity: MmCardDefinition.Rarity in MmCardDefinition.Rarity.values():
		assert_true(PotionArt.PLATES.has(rarity), "Rarity %d" % rarity)


func test_a_potion_given_no_rarity_stands_on_the_common_plate() -> void:
	var art: PotionArt = autofree(PotionArt.new("big_gulp", 64, true, null))

	assert_eq(art.plate_color(), PotionArt.PLATES[COMMON])
