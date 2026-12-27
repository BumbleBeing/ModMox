extends GutTest
## SR4 (milestone 24, ADR 0070): everything a Store sells or buys is priced from one short
## list by one formula. A card starts from its Rarity's price, each Hex takes 40% off what is
## left, then half of each Mod's Workshop price is added, rounded to the nearest 5 and never
## below 5. A Potion is priced by its Rarity, an Armor by its own price, and a Store buys at a
## third of what it sells for, rounded down. Every number here is the spec's, written out, a
## card's Rarity prices 25, 50, 75 and 100 since Choose your Packs (CP11, game ADR 0124).

const Sample := preload("res://tests/support/store_sample.gd")
const COMMON: MmCardDefinition.Rarity = MmCardDefinition.Rarity.COMMON
const UNCOMMON: MmCardDefinition.Rarity = MmCardDefinition.Rarity.UNCOMMON
const RARE: MmCardDefinition.Rarity = MmCardDefinition.Rarity.RARE
const MYTHIC: MmCardDefinition.Rarity = MmCardDefinition.Rarity.MYTHIC
const ANCESTRAL_RECALL: String = "res://content/cards/alpha/ancestral_recall.card"
const FOREST: String = "res://content/cards/alpha/forest.card"
const SEERS_CUIRASS: String = "res://content/armor/seers_cuirass.tres"
const BIG_GULP: String = "res://content/potions/big_gulp.card"


## CP11: a card with no Mods or Hexes costs 25, 50, 75 and 100 by Rarity.
func test_a_plain_card_costs_its_raritys_price() -> void:
	assert_eq(_price_of(COMMON, []), 25)
	assert_eq(_price_of(UNCOMMON, []), 50)
	assert_eq(_price_of(RARE, []), 75)
	assert_eq(_price_of(MYTHIC, []), 100)


## Half of a Mod's Workshop price is added: a Common Mod's 40 adds 20, a Mythic's 160 adds 80.
func test_a_mod_adds_half_its_workshop_price() -> void:
	assert_eq(_price_of(RARE, [Sample.mod("Common Mod", Mod.Rarity.COMMON)]), 95)
	assert_eq(_price_of(COMMON, [Sample.mod("Mythic Mod", Mod.Rarity.MYTHIC)]), 105)


## 25 and half of an Uncommon Mod's 75 is 62.5, which rounds to the nearest 5, up.
func test_the_price_is_rounded_to_the_nearest_5() -> void:
	assert_eq(_price_of(COMMON, [Sample.mod("Uncommon Mod", Mod.Rarity.UNCOMMON)]), 65)


## 100, half of a Rare Mod's 125 and half of a Mythic Mod's 160: 242.5, which is 245.
func test_each_mod_adds_its_own_half() -> void:
	var mods: Array[Mod] = [Sample.mod("Rare Mod", Mod.Rarity.RARE), Sample.mod("Mythic Mod", Mod.Rarity.MYTHIC)]

	assert_eq(_price_of(MYTHIC, mods), 245)


## Each Hex takes 40% off what is left: 75, then 45, then 27, which is 25.
func test_each_hex_takes_40_percent_off_compounding() -> void:
	assert_eq(_price_of(RARE, [Sample.hex("Hex")]), 45)
	assert_eq(_price_of(RARE, [Sample.hex("Hex"), Sample.hex("Other Hex")]), 25)


## Three Hexes on a Common leave 5.4, which is 5; nothing is ever priced below 5.
func test_a_price_is_never_below_5() -> void:
	assert_eq(_price_of(COMMON, [Sample.hex("Hex"), Sample.hex("Other Hex"), Sample.hex("Third Hex")]), 5)


## The Hexes discount the card before any Mod is added, whichever came first: 75 less 40% is
## 45, and a Mythic Mod adds 80.
func test_a_hex_discounts_the_card_and_never_its_mod() -> void:
	var hex: Mod = Sample.hex("Hex")
	var mythic: Mod = Sample.mod("Mythic Mod", Mod.Rarity.MYTHIC)

	assert_eq(_price_of(RARE, [hex, mythic]), 125)
	assert_eq(_price_of(RARE, [mythic, hex]), 125)


func test_a_potion_costs_its_raritys_price() -> void:
	assert_eq(Prices.of_potion(Sample.potion("Common Potion", COMMON)), 20)
	assert_eq(Prices.of_potion(Sample.potion("Uncommon Potion", UNCOMMON)), 35)
	assert_eq(Prices.of_potion(Sample.potion("Rare Potion", RARE)), 60)
	assert_eq(Prices.of_potion(Sample.potion("Mythic Potion", MYTHIC)), 100)
	assert_eq(Prices.of_potion(load(BIG_GULP) as MmCardDefinition), 20, "Big Gulp is Common")


func test_an_armor_costs_its_own_price() -> void:
	assert_eq(Prices.of_armor(load(SEERS_CUIRASS) as Armor), 280)


## A shop buys an Item at a third of what it sells for, rounded down: 65 is 21, 100 is 33.
func test_a_shop_buys_an_item_at_a_third_rounded_down() -> void:
	assert_eq(Prices.sale_of(65), 21)
	assert_eq(Prices.sale_of(100), 33)
	assert_eq(Prices.sale_of(200), 66)
	assert_eq(Prices.sale_of(20), 6)


## A card is sold for a quarter of its Store price as it is, rounded down, its Mods with it:
## 95 is 23, and a Common's 25 is 6.
func test_a_card_sells_for_a_quarter_of_its_price_as_it_is() -> void:
	var card: DeckbuilderCard = Sample.held(Sample.card("Rare", RARE), [Sample.mod("Common Mod", Mod.Rarity.COMMON)])

	assert_eq(Prices.sale_of_card(card), 23)
	assert_eq(Prices.sale_of_card(Sample.held(Sample.card("Common", COMMON))), 6)


## Agreed at the milestone's start: a Power-9 card and a basic land, with or without a Mod,
## cannot be sold; every other card can.
func test_neither_a_power_9_card_nor_a_basic_land_can_be_sold() -> void:
	var forest: MmCardDefinition = load(FOREST) as MmCardDefinition
	var land_mod: Mod = Sample.land_mod("Land Mod")

	assert_false(Prices.can_be_sold(Sample.held(load(ANCESTRAL_RECALL) as MmCardDefinition)), "Power-9")
	assert_false(Prices.can_be_sold(Sample.held(forest)), "a basic land")
	assert_false(Prices.can_be_sold(Sample.held(forest, [land_mod])), "a basic land with a Mod")
	assert_true(Prices.can_be_sold(Sample.held(Sample.card("Mythic", MYTHIC))))


## Milestone 25: the Workshop sells a Mod at its Rarity's price, Common to Mythic 40, 75, 125
## and 160.
func test_a_mod_costs_its_raritys_price() -> void:
	var prices: Array[int] = []
	for rarity: Mod.Rarity in [Mod.Rarity.COMMON, Mod.Rarity.UNCOMMON, Mod.Rarity.RARE, Mod.Rarity.MYTHIC]:
		prices.append(Prices.of_mod(Sample.mod("Mod", rarity)))

	assert_eq(prices, [40, 75, 125, 160] as Array[int])


## Milestone 27 (ADR 0070): a Unique Mod has no price, so a card that carries one is priced as
## if it did not, its other Mods and Hexes counting as they do.
func test_a_unique_mod_adds_nothing_to_its_cards_price() -> void:
	var unique: Mod = Sample.mod("Unique Mod", Mod.Rarity.UNIQUE)
	var mythic: Mod = Sample.mod("Mythic Mod", Mod.Rarity.MYTHIC)
	var hex: Mod = Sample.hex("Hex")

	assert_eq(_price_of(RARE, [unique]), _price_of(RARE, []))
	assert_eq(_price_of(RARE, [hex, unique, mythic]), _price_of(RARE, [hex, mythic]))
	assert_eq(Prices.sale_of_card(Sample.held(Sample.card("Rare", RARE), [unique])),
		Prices.sale_of_card(Sample.held(Sample.card("Rare", RARE))), "sold with its card, it is thrown away for nothing")


## WR6: an Item from the Satchel sells for a third of what a shop asks for it, rounded down: a
## Rare Mod 125 is 41, a Big Gulp its Potion price's third, an Armor its own price's.
func test_an_item_sells_for_a_third_of_its_price() -> void:
	var big_gulp: MmCardDefinition = load(BIG_GULP) as MmCardDefinition
	var cuirass: Armor = load(SEERS_CUIRASS) as Armor

	assert_eq(Prices.sale_of_item(Sample.mod("Rare Mod", Mod.Rarity.RARE)), 41)
	assert_eq(Prices.sale_of_item(big_gulp), Prices.of_potion(big_gulp) / 3)
	assert_eq(Prices.sale_of_item(cuirass), cuirass.price / 3)


## WR5: a Duplication costs the card's Store price as it is, and a Power-9 card, a card with a
## Unique Mod and a plain basic land cannot be duplicated; a basic land with a Mod can.
func test_what_can_be_duplicated() -> void:
	var forest: MmCardDefinition = load(FOREST) as MmCardDefinition
	var unique: Mod = Sample.mod("Unique Mod", Mod.Rarity.UNIQUE)

	assert_false(Prices.can_be_duplicated(Sample.held(load(ANCESTRAL_RECALL) as MmCardDefinition)), "Power-9")
	assert_false(Prices.can_be_duplicated(Sample.held(Sample.card("Rare", RARE), [unique])), "a Unique Mod")
	assert_false(Prices.can_be_duplicated(Sample.held(forest)), "a plain basic land")
	assert_true(Prices.can_be_duplicated(Sample.held(forest, [Sample.land_mod("Land Mod")])), "a Modded basic land")
	assert_true(Prices.can_be_duplicated(Sample.held(Sample.card("Mythic", MYTHIC), [Sample.hex("Burden")])))


func _price_of(rarity: MmCardDefinition.Rarity, mods: Array[Mod]) -> int:
	return Prices.of_card(Sample.held(Sample.card("Card", rarity), mods))
