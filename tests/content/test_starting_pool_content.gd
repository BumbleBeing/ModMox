extends GutTest
## SP1, SP7 and SP8 (milestone 22): the Starting Pool in Content, a list for each group in
## content/starting_pool/, each a card's path under content/cards/ to a line. It never holds a
## basic land, a Mythic or a Power-9 card, each list holds only cards of its own group, and
## holds each card once across them all, and every nonbasic land in it can be dealt.


func test_every_group_has_a_list() -> void:
	for group: String in StartingPool.GROUPS:
		assert_true(FileAccess.file_exists(StartingPool.FILE % group), group)


func test_every_line_names_a_card_in_content() -> void:
	for group: String in StartingPool.GROUPS:
		for line: String in StartingPool.lines_of(group):
			assert_true(ResourceLoader.exists(ContentStorePools.CARDS % line), "%s: %s" % [group, line])


## SP7: each list holds only cards of its own group.
func test_each_list_holds_only_cards_of_its_group() -> void:
	var pool: StartingPool = StartingPool.of_content()

	for group: String in StartingPool.GROUPS:
		for card: MmCardDefinition in pool.list(group):
			assert_eq(StartingPool.group_of(card), group, card.name)


## SP1 and SP7: no basic land, no Mythic and no Power-9 card.
func test_the_pool_holds_no_basic_land_mythic_or_power_9_card() -> void:
	for card: MmCardDefinition in StartingPool.of_content().cards():
		assert_false(card.supertypes.has(MmCardTypes.Supertype.BASIC), card.name)
		assert_false(card.rarity in [MmCardDefinition.Rarity.MYTHIC, MmCardDefinition.Rarity.POWER_NINE], card.name)


func test_the_pool_holds_each_card_once() -> void:
	var seen: Dictionary[MmCardDefinition, bool] = {}

	for card: MmCardDefinition in StartingPool.of_content().cards():
		assert_false(seen.has(card), "%s twice" % card.name)
		seen[card] = true


## SP8: every nonbasic land in the Pool can be dealt, by seeded deals from its lands alone.
func test_every_land_in_the_pool_can_be_dealt() -> void:
	var lands: Array[MmCardDefinition] = StartingPool.of_content().list("lands")
	var pool: StartingPool = StartingPool.new({"lands": lands})
	var dealt: Dictionary[MmCardDefinition, bool] = {}

	for seed_of_run: int in 20:
		for card: MmCardDefinition in pool.deal(ContentHeroes.urza(), RunRandom.new(seed_of_run)):
			dealt[card] = true

	assert_false(lands.is_empty())
	for land: MmCardDefinition in lands:
		assert_true(dealt.has(land), "%s was never dealt." % land.name)
