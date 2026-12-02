extends GutTest
## T1 and T2 (milestone 26): what a Trove offers. Three Items, rolled from a stream of the
## Trove's own of the Run Seed, each as ItemRoll draws one: its kind a Potion 40%, a Mod 45% or
## an Armor 15%, a kind with nothing left to draw rolled again among those that have something
## (agreed at the milestone's start); a Potion or a Mod at the Tier's Rarity odds, falling back
## to the nearest Rarity held, never a Hex nor a Unique Mod; an Armor evenly. One Trove never
## offers the same Item twice.

const Sample := preload("res://tests/support/store_sample.gd")
const ArmorSample := preload("res://tests/support/armor_sample.gd")
const ROLLS: int = 6000
## How far a share counted over ROLLS may stray from the odds, in hundredths.
const SLACK: float = 2.5


## T1: the same Run Seed gives the same three Items.
func test_the_same_run_seed_gives_the_same_three_items() -> void:
	var first: TroveOffer = TroveOffer.of_content(1, RunRandom.new(11))
	var again: TroveOffer = TroveOffer.of_content(1, RunRandom.new(11))

	assert_eq(first.items().size(), 3)
	assert_eq(SavedRun.paths_of(first.items()), SavedRun.paths_of(again.items()))


## T1: the Trove draws from a stream of its own, so a Trove rolled leaves every other stream
## where it was.
func test_a_trove_leaves_every_other_stream_alone() -> void:
	var rolled: RunRandom = RunRandom.new(11)
	var untouched: RunRandom = RunRandom.new(11)
	TroveOffer.of_content(3, rolled)

	for stream: String in [RunRandom.STORE_STOCK, RunRandom.WORKSHOP_STOCK, RunRandom.SPOILS_GOLD,
			RunRandom.VILLAINS, RunRandom.ENCOUNTER_SEEDS]:
		assert_eq(rolled.pick(stream, 1000000), untouched.pick(stream, 1000000), stream)


## T2: a Potion of a Rarity none is held of falls back to the nearest Rarity held.
func test_a_rarity_with_nothing_falls_back_to_the_nearest_held() -> void:
	var commons: Array[MmCardDefinition] = [Sample.potion("Common Brew", MmCardDefinition.Rarity.COMMON)]
	var random: RunRandom = RunRandom.new(3)

	for index: int in 200:
		assert_eq(ItemRoll.draw(5, random, RunRandom.TROVE, commons, [] as Array[Mod], [] as Array[Armor]), commons[0])


## T2: an Armor is drawn evenly.
func test_an_armor_is_drawn_evenly() -> void:
	var armor: Array[Armor] = _armor()
	var counts: Dictionary[Armor, int] = {}
	var random: RunRandom = RunRandom.new(8)

	for index: int in ROLLS:
		var drawn: Armor = ItemRoll.draw(1, random, RunRandom.TROVE, [] as Array[MmCardDefinition], [] as Array[Mod], armor) as Armor
		counts[drawn] = counts.get(drawn, 0) + 1

	for each: Armor in armor:
		_assert_share(counts.get(each, 0), 100.0 / armor.size(), each.name)


## With nothing at all to draw, there is no Item.
func test_with_nothing_to_draw_there_is_no_item() -> void:
	assert_null(ItemRoll.draw(1, RunRandom.new(1), RunRandom.TROVE, [] as Array[MmCardDefinition], [Sample.hex("Burden")] as Array[Mod], [] as Array[Armor]))


## T2: no Trove offers the same Item twice.
func test_no_trove_offers_the_same_item_twice() -> void:
	for run_seed: int in 400:
		var offer: TroveOffer = TroveOffer.roll(2, RunRandom.new(run_seed), _few_potions(), _few_mods(), _two_armor())
		var items: Array[Resource] = offer.items()
		assert_eq(items.size(), 3, "seed %d" % run_seed)
		for index: int in items.size():
			assert_eq(items.count(items[index]), 1, "seed %d offers %s once" % [run_seed, items[index]])


## T2: with only three Items to draw, one of each kind, a Trove offers those three, each once,
## the kind it rolls rolled again once its one Item is offered.
func test_with_three_items_to_draw_a_trove_offers_all_three() -> void:
	var potion: MmCardDefinition = Sample.potion("Only Brew", MmCardDefinition.Rarity.RARE)
	var mod: Mod = Sample.mod("Only Mod", Mod.Rarity.UNCOMMON)
	var armor: Armor = _armor()[0]

	for run_seed: int in 100:
		var offer: TroveOffer = TroveOffer.roll(1, RunRandom.new(run_seed), [potion] as Array[MmCardDefinition], [mod] as Array[Mod],
			[armor] as Array[Armor])
		var items: Array[Resource] = offer.items()
		assert_eq(items.size(), 3)
		for each: Resource in [potion, mod, armor]:
			assert_true(items.has(each), "seed %d" % run_seed)


## With fewer than three Items to draw, a Trove offers what there is.
func test_with_fewer_than_three_items_a_trove_offers_what_there_is() -> void:
	var potion: MmCardDefinition = Sample.potion("Only Brew", MmCardDefinition.Rarity.RARE)

	var offer: TroveOffer = TroveOffer.roll(1, RunRandom.new(2), [potion] as Array[MmCardDefinition], [] as Array[Mod], [] as Array[Armor])

	assert_eq(offer.items(), [potion] as Array[Resource])


## What a Trove offers from Content is Content's: three Items, each a Potion, a Mod that is
## neither a Hex nor Unique, or an Armor.
func test_a_trove_of_content_offers_content() -> void:
	for run_seed: int in 30:
		for item: Resource in TroveOffer.of_content(1 + run_seed % 5, RunRandom.new(run_seed)).items():
			if item is Mod:
				assert_true(ContentMods.all().has(item))
				assert_false((item as Mod).is_hex)
				assert_ne((item as Mod).rarity, Mod.Rarity.UNIQUE)
			elif item is Armor:
				assert_true(ContentArmor.all().has(item))
			else:
				assert_true(ContentPotions.all().has(item))


## T7 in part: the offer as plain data comes back as the same three Items, in order.
func test_an_offer_comes_back_from_its_data() -> void:
	var offer: TroveOffer = TroveOffer.of_content(2, RunRandom.new(17))

	var back: TroveOffer = TroveOffer.from_data(JSON.parse_string(JSON.stringify(offer.to_data())))

	assert_eq(back.items(), offer.items())


func _assert_share(count: int, odds: float, what: String) -> void:
	var share: float = 100.0 * count / ROLLS
	assert_almost_eq(share, odds, SLACK, "%s: %.1f%% against %.1f%%" % [what, share, odds])


func _few_potions() -> Array[MmCardDefinition]:
	return [Sample.potion("Brew A", MmCardDefinition.Rarity.COMMON),
		Sample.potion("Brew B", MmCardDefinition.Rarity.RARE)] as Array[MmCardDefinition]


func _few_mods() -> Array[Mod]:
	return [Sample.mod("Mod A", Mod.Rarity.COMMON), Sample.mod("Mod B", Mod.Rarity.MYTHIC)] as Array[Mod]


## Four Armor, made in code, two Helms and two Cuirasses.
func _armor() -> Array[Armor]:
	return [
		ArmorSample.armor("Helm A", Armor.Slot.HELM, [ArmorSample.life(1)]),
		ArmorSample.armor("Helm B", Armor.Slot.HELM, [ArmorSample.life(2)]),
		ArmorSample.armor("Cuirass A", Armor.Slot.CUIRASS, [ArmorSample.life(3)]),
		ArmorSample.armor("Cuirass B", Armor.Slot.CUIRASS, [ArmorSample.life(4)]),
	] as Array[Armor]


func _two_armor() -> Array[Armor]:
	var all: Array[Armor] = _armor()
	return [all[0], all[2]] as Array[Armor]
