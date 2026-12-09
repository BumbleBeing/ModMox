extends GutTest
## CP1 to CP4 (Choose your Packs, game ADR 0124): a new run's two offers of three Packs. The
## first is three different Packs holding the Hero Color, or three of any colors for a Hero
## with none; the second is three more, none of them already offered. All six are drawn from a
## stream of the Run Seed of their own, so the same Run Seed and Hero offer the same six.

const SEEDS: int = 20


## CP1: a Hero with a Hero Color is first offered three different Packs, each holding it.
func test_a_hero_with_a_color_is_first_offered_three_packs_holding_it() -> void:
	for hero: NamedHero in ContentHeroes.all():
		if not hero.has_hero_color():
			continue
		for run_seed: int in SEEDS:
			var first: Array[Pack] = _roll(run_seed, hero).first_offer()

			assert_eq(first.size(), PackOffers.PER_OFFER, hero.name)
			assert_eq(_distinct(first).size(), PackOffers.PER_OFFER, "%s, seed %d" % [hero.name, run_seed])
			for pack: Pack in first:
				assert_true(pack.colors().has(hero.hero_color), "%s offered %s" % [hero.name, pack.name])


## CP2: a Hero with no Hero Color is first offered three different Packs, drawn from them all.
func test_a_hero_with_no_color_is_first_offered_three_of_any_colors() -> void:
	var seen: Dictionary[MmCardTypes.CardColor, bool] = {}
	for run_seed: int in SEEDS:
		var first: Array[Pack] = _roll(run_seed, ContentHeroes.urza()).first_offer()

		assert_eq(_distinct(first).size(), PackOffers.PER_OFFER, "seed %d" % run_seed)
		for pack: Pack in first:
			for color: MmCardTypes.CardColor in pack.colors():
				seen[color] = true

	assert_eq(seen.size(), MmCardTypes.CardColor.size(), "Urza's first offers hold every color.")


## CP3: the second offer is three Packs, none of them among the first three.
func test_the_second_offer_holds_none_of_the_first() -> void:
	for hero: NamedHero in ContentHeroes.all():
		for run_seed: int in SEEDS:
			var offers: PackOffers = _roll(run_seed, hero)
			var six: Array[Pack] = offers.first_offer()
			six.append_array(offers.second_offer())

			assert_eq(offers.second_offer().size(), PackOffers.PER_OFFER)
			assert_eq(_distinct(six).size(), PackOffers.PER_OFFER * 2, "%s, seed %d" % [hero.name, run_seed])


## CP4: the same Run Seed and Hero offer the same six Packs, and another seed another six.
func test_the_same_seed_and_hero_offer_the_same_six() -> void:
	var koth: NamedHero = ContentHeroes.named("koth")
	var once: Array[String] = _names(Run.begin(7, koth).pack_offers)
	var again: Array[String] = _names(Run.begin(7, koth).pack_offers)
	var others: Array[Array] = []
	for run_seed: int in range(8, 8 + SEEDS):
		others.append(_names(_roll(run_seed, koth)))

	assert_eq(again, once)
	assert_true(others.any(func(other: Array) -> bool: return other != once), "Another seed offers another six.")


## A new run offers what the Packs' own stream draws, whatever else its Run Seed has drawn.
func test_a_new_run_offers_from_the_packs_stream() -> void:
	var jace: NamedHero = ContentHeroes.named("jace")

	assert_eq(_names(Run.begin(5, jace).pack_offers), _names(_roll(5, jace)))


## The Packs are taken one from each offer, in turn, and an offer once taken from is done.
func test_a_pack_is_taken_from_each_offer_in_turn() -> void:
	var offers: PackOffers = _roll(3, ContentHeroes.named("nissa"))
	var first: Array[Pack] = offers.first_offer()
	var second: Array[Pack] = offers.second_offer()

	assert_eq(offers.offer(), first)
	assert_eq(offers.take(2), "")
	assert_eq(offers.offer(), second)
	assert_eq(offers.take(0), "")

	assert_eq(offers.taken(), [first[2], second[0]] as Array[Pack])
	assert_true(offers.is_done())
	assert_eq(offers.offer(), [] as Array[Pack])
	assert_ne(offers.take(0), "", "No third Pack can be taken.")


## A place outside the offer takes nothing.
func test_a_place_outside_the_offer_takes_nothing() -> void:
	var offers: PackOffers = _roll(3, ContentHeroes.named("nissa"))

	assert_ne(offers.take(3), "")
	assert_ne(offers.take(-1), "")
	assert_eq(offers.taken(), [] as Array[Pack])


## The offers and the Packs taken come back from plain data as they were.
func test_the_offers_come_back_from_their_data() -> void:
	var offers: PackOffers = _roll(9, ContentHeroes.named("liliana"))
	offers.take(1)

	var loaded: PackOffers = PackOffers.from_data(JSON.parse_string(JSON.stringify(offers.to_data())))

	assert_eq(loaded.first_offer(), offers.first_offer())
	assert_eq(loaded.second_offer(), offers.second_offer())
	assert_eq(loaded.taken(), offers.taken())


func _roll(run_seed: int, hero: NamedHero) -> PackOffers:
	return PackOffers.roll(ContentPacks.all(), hero, RunRandom.new(run_seed))


func _distinct(packs: Array[Pack]) -> Array[Pack]:
	var found: Array[Pack] = []
	for pack: Pack in packs:
		if not found.has(pack):
			found.append(pack)
	return found


func _names(offers: PackOffers) -> Array[String]:
	var names: Array[String] = []
	for pack: Pack in offers.first_offer() + offers.second_offer():
		names.append(pack.name)
	return names
