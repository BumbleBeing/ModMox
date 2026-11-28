extends GutTest
## WR1 and WR2 (milestone 25, ADR 0071): a Workshop's stock, rolled on arrival from a stream of
## its own of the Run Seed. Four Mods, each drawn on its own at the Tier's Rarity odds, falling
## back to the nearest Rarity held, from every authored Mod that is not a Hex, and never a
## Unique one. One Workshop may offer the same Mod twice, as a Store's Potions may come up
## twice (agreed at the milestone's start). Every number here is the spec's, written out,
## never worked out the way the roll works it out.

const Sample := preload("res://tests/support/store_sample.gd")
## Enough Workshops that a share is within a couple of points of its odds.
const MANY: int = 800
const TOLERANCE: float = 0.02

var _mods: Array[Mod] = [
	Sample.mod("Common Mod", Mod.Rarity.COMMON), Sample.mod("Uncommon Mod", Mod.Rarity.UNCOMMON),
	Sample.mod("Rare Mod", Mod.Rarity.RARE), Sample.mod("Mythic Mod", Mod.Rarity.MYTHIC),
]


## WR1: the same Run Seed gives the same four Mods.
func test_the_same_run_seed_gives_the_same_four_mods() -> void:
	var first: WorkshopStock = WorkshopStock.roll(1, RunRandom.new(7), _mods)
	var second: WorkshopStock = WorkshopStock.roll(1, RunRandom.new(7), _mods)

	assert_eq(first.goods().size(), 4)
	assert_eq(_names(first), _names(second))
	var others: Array = []
	for run_seed: int in range(8, 12):
		others.append(_names(WorkshopStock.roll(1, RunRandom.new(run_seed), _mods)))
	assert_true(others.any(func(names: Array[String]) -> bool: return names != _names(first)), "another seed, another stock")


## WR1: the stock draws from a stream of its own, so rolling one leaves every other stream
## where it was, the Store's included.
func test_rolling_a_stock_leaves_the_other_streams_alone() -> void:
	var rolled: RunRandom = RunRandom.new(7)
	var untouched: RunRandom = RunRandom.new(7)

	WorkshopStock.roll(1, rolled, _mods)

	for stream: String in [RunRandom.VILLAINS, RunRandom.SPOILS_GOLD, RunRandom.SPOILS_CARDS, RunRandom.ENCOUNTER_SEEDS,
			RunRandom.STORE_STOCK]:
		assert_eq(rolled.pick(stream, 1000000), untouched.pick(stream, 1000000), stream)


## WR1: every good is a Mod, for sale at its Workshop price.
func test_every_good_is_a_mod_at_its_workshop_price() -> void:
	for good: StoreGood in WorkshopStock.roll(1, RunRandom.new(3), _mods).goods():
		assert_eq(good.kind, StoreGood.Kind.MOD)
		assert_eq(good.name(), good.mod.name)
		assert_eq(good.price(), Prices.of_mod(good.mod))


## WR2: at Tier 1 a Mod is Common 55%, Uncommon 30%, Rare 12% and Mythic 3%.
func test_mods_roll_their_rarity_from_tier_1s_odds() -> void:
	_assert_shares(_rarities(1, _mods), {Mod.Rarity.COMMON: 0.55, Mod.Rarity.UNCOMMON: 0.3, Mod.Rarity.RARE: 0.12,
		Mod.Rarity.MYTHIC: 0.03})


## WR2: at Tier 5, 20%, 38%, 32% and 10%.
func test_mods_roll_their_rarity_from_tier_5s_odds() -> void:
	_assert_shares(_rarities(5, _mods), {Mod.Rarity.COMMON: 0.2, Mod.Rarity.UNCOMMON: 0.38, Mod.Rarity.RARE: 0.32,
		Mod.Rarity.MYTHIC: 0.1})


## WR2: with no Uncommon or Mythic Mod, a rolled Uncommon is Common and a rolled Mythic is
## Rare, the nearest lower Rarity held.
func test_a_rarity_with_no_mod_falls_back_to_the_nearest_lower() -> void:
	var mods: Array[Mod] = [_mods[0], _mods[2]]

	_assert_shares(_rarities(1, mods), {Mod.Rarity.COMMON: 0.85, Mod.Rarity.RARE: 0.15})


## WR2: with only Mythic Mods, every Mod is a Mythic one, the nearest higher held.
func test_with_nothing_lower_the_nearest_higher_is_drawn() -> void:
	var mods: Array[Mod] = [_mods[3]]

	_assert_shares(_rarities(1, mods), {Mod.Rarity.MYTHIC: 1.0})


## WR2: within a Rarity, the Mods are drawn evenly.
func test_mods_of_a_rarity_are_drawn_evenly() -> void:
	var mods: Array[Mod] = [Sample.mod("Strong", Mod.Rarity.COMMON), Sample.mod("Tough", Mod.Rarity.COMMON)]
	var counts: Dictionary = {}
	for run_seed: int in MANY:
		for name: String in _names(WorkshopStock.roll(1, RunRandom.new(run_seed), mods)):
			counts[name] = counts.get(name, 0) + 1

	_assert_shares(counts, {"Strong": 0.5, "Tough": 0.5})


## WR2: a Hex is never for sale, nor a Unique Mod.
func test_a_hex_and_a_unique_mod_are_never_for_sale() -> void:
	var mods: Array[Mod] = [_mods[0], Sample.hex("Burden"), Sample.mod("Unique Mod", Mod.Rarity.UNIQUE)]

	for run_seed: int in 200:
		for name: String in _names(WorkshopStock.roll(5, RunRandom.new(run_seed), mods)):
			assert_eq(name, "Common Mod")


## Agreed at the milestone's start: one Workshop may offer the same Mod twice, each of its
## four drawn on its own.
func test_one_workshop_may_offer_the_same_mod_twice() -> void:
	var has_twice: bool = false
	for run_seed: int in 40:
		var names: Array[String] = _names(WorkshopStock.roll(1, RunRandom.new(run_seed), _mods))
		for name: String in names:
			if names.count(name) > 1:
				has_twice = true

	assert_true(has_twice, "some Workshop of the first 40 Run Seeds offers a Mod twice")


## With no Mod to draw, a Workshop offers nothing.
func test_with_no_mod_a_workshop_offers_nothing() -> void:
	var none: Array[Mod] = [Sample.hex("Burden")]

	assert_eq(WorkshopStock.roll(1, RunRandom.new(1), none).goods().size(), 0)


## From Content: every Mod not a Hex and not Unique.
func test_the_content_stock_draws_from_every_mod_for_sale() -> void:
	var stock: WorkshopStock = WorkshopStock.of_content(1, RunRandom.new(4))

	assert_eq(stock.goods().size(), 4)
	for good: StoreGood in stock.goods():
		assert_true(ContentMods.all().has(good.mod))
		assert_false(good.mod.is_hex)
		assert_ne(good.mod.rarity, Mod.Rarity.UNIQUE)


func _names(stock: WorkshopStock) -> Array[String]:
	var names: Array[String] = []
	for good: StoreGood in stock.goods():
		names.append(good.name())
	return names


func _rarities(tier: int, mods: Array[Mod]) -> Dictionary:
	var counts: Dictionary = {}
	for run_seed: int in MANY:
		for good: StoreGood in WorkshopStock.roll(tier, RunRandom.new(run_seed), mods).goods():
			counts[good.mod.rarity] = counts.get(good.mod.rarity, 0) + 1
	return counts


func _assert_shares(counts: Dictionary, expected: Dictionary, tolerance: float = TOLERANCE) -> void:
	var total: int = 0
	for key: Variant in counts:
		total += counts[key]
	assert_eq(counts.keys().size(), expected.keys().size(), "only %s come up: %s" % [expected.keys(), counts])
	for key: Variant in expected:
		assert_almost_eq(counts.get(key, 0) / float(total), float(expected[key]), tolerance, "the share of %s" % [key])
