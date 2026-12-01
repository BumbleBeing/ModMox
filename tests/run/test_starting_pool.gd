extends GutTest
## SP1 to SP6 (milestone 22): the deal of a new run's Collection from the Starting Pool. It is
## 90 cards, from the Run Seed, each with its Rarity rolled, Common 60%, Uncommon 33% and
## Rare 7%: first 15 from the Hero Color's list, a Rarity that list lacks falling to the next
## lower, then 75 from the whole Pool, the Hero Color's list included, every card of the
## rolled Rarity as likely as any other. A Hero with no Hero Color, Urza, is dealt all 90 from
## the whole Pool. There is no limit on copies. Every number here is the spec's, written out.

const Sample := preload("res://tests/support/store_sample.gd")
const COMMON: MmCardDefinition.Rarity = MmCardDefinition.Rarity.COMMON
const UNCOMMON: MmCardDefinition.Rarity = MmCardDefinition.Rarity.UNCOMMON
const RARE: MmCardDefinition.Rarity = MmCardDefinition.Rarity.RARE
const MYTHIC: MmCardDefinition.Rarity = MmCardDefinition.Rarity.MYTHIC
const POWER_NINE: MmCardDefinition.Rarity = MmCardDefinition.Rarity.POWER_NINE
## Enough deals that a share is within a couple of points of its odds.
const MANY: int = 120
const TOLERANCE: float = 0.02


## SP1: a deal is 90 cards, every one from the Pool, with no basic land, no Mythic and no
## Power-9, for every Hero in Content.
func test_a_deal_is_ninety_cards_all_from_the_pool() -> void:
	var pool: StartingPool = StartingPool.of_content()
	var cards: Array[MmCardDefinition] = pool.cards()

	for hero: NamedHero in ContentHeroes.all():
		var dealt: Array[MmCardDefinition] = pool.deal(hero, RunRandom.new(7))
		assert_eq(dealt.size(), 90, hero.name)
		for card: MmCardDefinition in dealt:
			assert_true(cards.has(card), "%s: %s is in the Pool." % [hero.name, card.name])
			assert_false(card.supertypes.has(MmCardTypes.Supertype.BASIC), "%s: %s" % [hero.name, card.name])
			assert_false(card.rarity in [MYTHIC, POWER_NINE], "%s: %s" % [hero.name, card.name])


## SP2: a Hero with a Hero Color is dealt its first 15 from that color's list.
func test_a_hero_with_a_hero_color_is_dealt_fifteen_of_its_color_first() -> void:
	var pool: StartingPool = _pool()

	for seed_of_run: int in range(1, 21):
		var dealt: Array[MmCardDefinition] = pool.deal(_hero(MmCardTypes.CardColor.RED), RunRandom.new(seed_of_run))
		for card: MmCardDefinition in dealt.slice(0, 15):
			assert_true(card.name.begins_with("red "), "Seed %d: %s" % [seed_of_run, card.name])


## SP2, with Content: Koth is dealt at least 15 cards from the red list.
func test_koth_is_dealt_at_least_fifteen_red_cards() -> void:
	var pool: StartingPool = StartingPool.of_content()
	var red: Array[MmCardDefinition] = pool.list("red")

	var dealt: Array[MmCardDefinition] = pool.deal(ContentHeroes.named("koth"), RunRandom.new(7))

	assert_gte(dealt.filter(func(card: MmCardDefinition) -> bool: return red.has(card)).size(), 15)


## SP2 and SP3: the 75 after the head start, and all of Urza's 90, come from the whole Pool,
## so a group comes up about as often as its share of the Pool: here an eighth, 11.25 of
## Urza's 90, and 15 + 9.4 of a white Hero's.
func test_after_the_head_start_every_group_comes_up_by_its_share() -> void:
	var pool: StartingPool = _pool()
	var urza_white: int = 0
	var elspeth_white: int = 0

	for seed_of_run: int in MANY:
		urza_white += _count_of(pool.deal(_hero(NamedHero.NO_HERO_COLOR), RunRandom.new(seed_of_run)), "white ")
		elspeth_white += _count_of(pool.deal(_hero(MmCardTypes.CardColor.WHITE), RunRandom.new(seed_of_run)), "white ")

	assert_almost_eq(urza_white / float(MANY), 11.25, 1.0, "Urza is dealt no head start.")
	assert_almost_eq(elspeth_white / float(MANY), 15.0 + 75.0 / 8.0, 1.0)


## SP4: the same Run Seed and Hero deal the same 90, and another seed another 90.
func test_the_same_run_seed_deals_the_same_cards() -> void:
	var pool: StartingPool = _pool()
	var nissa: NamedHero = _hero(MmCardTypes.CardColor.GREEN)

	var first: Array[MmCardDefinition] = pool.deal(nissa, RunRandom.new(7))
	var second: Array[MmCardDefinition] = pool.deal(nissa, RunRandom.new(7))

	assert_eq(_names_of(first), _names_of(second))
	assert_ne(_names_of(first), _names_of(pool.deal(nissa, RunRandom.new(8))))


## SP4: the deal draws from a stream of its own, so dealing leaves every other stream where it
## was.
func test_dealing_leaves_the_other_streams_alone() -> void:
	var dealt: RunRandom = RunRandom.new(7)
	var untouched: RunRandom = RunRandom.new(7)

	_pool().deal(_hero(MmCardTypes.CardColor.BLUE), dealt)

	for stream: String in [RunRandom.STAGES, RunRandom.STAGE_MAPS, RunRandom.BOSSES, RunRandom.ENCOUNTER_SEEDS]:
		assert_eq(dealt.pick(stream, 1000000), untouched.pick(stream, 1000000), stream)


## SP5: over many deals the Rarities come out near 60, 33 and 7 in a hundred.
func test_the_rarities_come_out_at_their_odds() -> void:
	var pool: StartingPool = _pool()
	var counts: Dictionary[int, int] = {COMMON: 0, UNCOMMON: 0, RARE: 0}
	var total: int = 0

	for seed_of_run: int in MANY:
		for card: MmCardDefinition in pool.deal(_hero(MmCardTypes.CardColor.BLACK), RunRandom.new(seed_of_run)):
			counts[card.rarity] += 1
			total += 1

	assert_almost_eq(counts[COMMON] / float(total), 0.60, TOLERANCE)
	assert_almost_eq(counts[UNCOMMON] / float(total), 0.33, TOLERANCE)
	assert_almost_eq(counts[RARE] / float(total), 0.07, TOLERANCE)


## SP6: a Rare rolled for the head start of a Hero whose list has no Rare deals one of its
## Uncommons, so its 15 are Uncommon 33 + 7 = 40 in a hundred.
func test_a_rarity_the_color_lacks_falls_to_the_next_lower() -> void:
	var pool: StartingPool = _pool([RARE])
	var uncommon: int = 0

	for seed_of_run: int in MANY:
		for card: MmCardDefinition in pool.deal(_hero(MmCardTypes.CardColor.RED), RunRandom.new(seed_of_run)).slice(0, 15):
			assert_true(card.name.begins_with("red "), card.name)
			assert_ne(card.rarity, RARE, card.name)
			if card.rarity == UNCOMMON:
				uncommon += 1

	assert_almost_eq(uncommon / float(MANY * 15), 0.40, 0.03)


## No limit on copies: a Pool of one card deals it 90 times.
func test_a_card_can_be_dealt_any_number_of_times() -> void:
	var only: MmCardDefinition = Sample.card("white Common 1", COMMON)
	var pool: StartingPool = StartingPool.new({"white": [only]})

	var dealt: Array[MmCardDefinition] = pool.deal(_hero(MmCardTypes.CardColor.WHITE), RunRandom.new(3))

	assert_eq(dealt.size(), 90)
	assert_eq(dealt.count(only), 90)


## Each card goes in the list of its group: a land in lands, a card of one color in its
## color's, of two or more in multicolored, and of none in colorless.
func test_each_card_belongs_to_one_group() -> void:
	assert_eq(StartingPool.group_of(_content("alpha/lightning_bolt")), "red")
	assert_eq(StartingPool.group_of(_content("alpha/serra_angel")), "white")
	assert_eq(StartingPool.group_of(_content("antiquities/ornithopter")), "colorless")
	assert_eq(StartingPool.group_of(_content("ikoria_lair_of_behemoths/frondland_felidar")), "multicolored")
	assert_eq(StartingPool.group_of(_content("commander_2016/ash_barrens")), "lands")
	assert_eq(StartingPool.group_of_hero(_hero(MmCardTypes.CardColor.GREEN)), "green")
	assert_eq(StartingPool.group_of_hero(_hero(NamedHero.NO_HERO_COLOR)), "")


## A Pool of eight lists, one for each group, each holding four cards of each Rarity from
## Common to Rare but those in [param missing], named for their group and Rarity: "red Rare 2".
func _pool(missing: Array[MmCardDefinition.Rarity] = []) -> StartingPool:
	var lists: Dictionary[String, Array] = {}
	for group: String in StartingPool.GROUPS:
		var cards: Array[MmCardDefinition] = []
		for rarity: MmCardDefinition.Rarity in [COMMON, UNCOMMON, RARE]:
			if group == "red" and missing.has(rarity):
				continue
			for index: int in 4:
				cards.append(Sample.card("%s %s %d" % [group, Inspector.RARITY_NAMES[rarity], index + 1], rarity))
		lists[group] = cards
	return StartingPool.new(lists)


func _hero(color: int) -> NamedHero:
	var hero: NamedHero = NamedHero.new()
	hero.name = "Test Hero"
	hero.hero_color = color
	return hero


func _count_of(cards: Array[MmCardDefinition], prefix: String) -> int:
	return cards.filter(func(card: MmCardDefinition) -> bool: return card.name.begins_with(prefix)).size()


func _names_of(cards: Array[MmCardDefinition]) -> Array[String]:
	var names: Array[String] = []
	for card: MmCardDefinition in cards:
		names.append(card.name)
	return names


func _content(path: String) -> MmCardDefinition:
	return load("res://content/cards/%s.tres" % path) as MmCardDefinition
