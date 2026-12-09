extends GutTest
## A new run begun from Choose your Hero (milestone 22): its Named Hero kept in the run, saved
## with it and named on the Run Log's run_started line. It opens on Choose your Packs (game ADR
## 0124), where it is first saved, holding no card and 200 gold; the two Packs taken there are
## its Collection and its first Deck, Active, and the deckbuilder opens on that Deck, whose
## Exit goes on to the first Stage Intro (ADR 0037 amended). A debug run, which plays as Urza,
## still opens on the Stage Intro. Saving a Deck makes it the Active Deck (CH16).

const FOLDER: String = "user://test_new_run/"
const PATH: String = FOLDER + "run.json"


func before_each() -> void:
	RunFlow.clear()
	DirAccess.make_dir_recursive_absolute(FOLDER)


func after_each() -> void:
	RunFlow.clear()
	RunFlow.use_storage("", "")
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + file)
	DirAccess.remove_absolute(FOLDER)


## A new run plays as its Hero, offers its first three Packs, owns no card and has no Deck
## until both are taken, and stands in a Tier 1 Stage.
func test_a_new_run_plays_as_its_hero_and_offers_packs() -> void:
	var koth: NamedHero = ContentHeroes.named("koth")

	var run: Run = Run.begin(7, koth)

	assert_eq(run.hero, koth)
	assert_eq(run.hero_name(), "Koth")
	assert_true(run.is_choosing_packs())
	assert_eq(run.pack_offers.offer(), run.pack_offers.first_offer())
	assert_true(run.collection.cards().is_empty())
	assert_eq(run.deckbox.decks(), [] as Array[Deck])
	assert_null(run.deckbox.active())
	assert_eq(run.stage_visit.stage.tier, Run.FIRST_TIER)


## CP6: a new run begins with 200 gold, and holds nothing else: no Emblem, Mod, Armor or Potion.
func test_a_new_run_begins_with_200_gold_and_nothing_else() -> void:
	var run: Run = Run.begin(7, ContentHeroes.named("elspeth"))

	assert_eq(run.gold, 200)
	assert_eq(run.hero_emblems, [] as Array[MmCardDefinition])
	assert_true(run.held_mods.kinds().is_empty())
	assert_true(run.held_armor.kinds().is_empty())
	assert_true(run.held_potions.all().is_empty())
	assert_eq(run.hearts, Run.STARTING_HEARTS)


## A debug run takes no Packs, still opens on the Stage Intro and has no gold.
func test_a_debug_run_takes_no_packs() -> void:
	var run: Run = Run.debug(7)

	assert_false(run.is_choosing_packs())
	assert_eq(run.gold, 0)
	assert_eq(RunFlow.start(run), RunFlow.Screen.STAGE_INTRO)


## Begin Run's run opens on Choose your Packs, where it is first saved, and its Run Log's
## run_started line names the Hero.
func test_a_new_run_opens_on_choose_your_packs_where_it_is_saved() -> void:
	RunFlow.use_storage(PATH, FOLDER)
	var jace: NamedHero = ContentHeroes.named("jace")

	var screen: RunFlow.Screen = RunFlow.start(Run.begin(7, jace))

	assert_eq(screen, RunFlow.Screen.CHOOSE_PACKS)
	var saved: Dictionary = SavedRun.read(PATH)
	assert_false(saved.is_empty(), "The run is saved on Choose your Packs.")
	assert_eq(SavedRun.from_data(saved).screen, RunFlow.Screen.CHOOSE_PACKS)
	var started: Dictionary = RunFlow.run.run_log.lines()[1]
	assert_eq(started["kind"], "run_started")
	assert_eq(started["how"], "new")
	assert_eq(started["hero"], jace.resource_path)


## CP5: after both picks the Collection holds one Run Card for each card of the two Packs that
## is not a basic land, two for a card in both, and the Deckbox one Deck, Active, named after
## both, holding all of them and both Packs' basic lands: 40 cards, legal.
func test_the_two_packs_taken_are_the_collection_and_the_active_deck() -> void:
	var run: Run = Run.begin(7, ContentHeroes.named("koth"))
	assert_eq(run.take_pack(1), "")
	assert_eq(run.take_pack(2), "")
	var first: Pack = run.pack_offers.taken()[0]
	var second: Pack = run.pack_offers.taken()[1]
	var cards: Array[String] = []
	var lands: Dictionary[String, int] = {}
	for pack: Pack in [first, second]:
		for card: MmCardDefinition in pack.cards:
			if _is_basic_land(card):
				lands[card.name] = lands.get(card.name, 0) + 1
			else:
				cards.append(card.name)
	cards.sort()

	assert_false(run.is_choosing_packs())
	assert_eq(_sorted_bases(run), cards)
	assert_eq(run.deckbox.decks().size(), 1)
	var deck: Deck = run.deckbox.active()
	assert_not_null(deck)
	assert_eq(deck.name, "%s & %s" % [first.name, second.name])
	assert_eq(deck.card_ids.size(), run.collection.cards().size())
	for owned: DeckbuilderCard in run.collection.cards():
		assert_true(deck.card_ids.has(owned.id), owned.card_name())
	assert_eq(deck.basic_lands, lands)
	assert_eq(deck.size(), Pack.SIZE * 2)
	assert_true(run.deckbox.is_legal(deck))


## A card in both Packs is two Run Cards, and each copy a Pack holds is a Run Card of its own.
func test_each_copy_in_a_pack_is_a_run_card_of_its_own() -> void:
	var run: Run = Run.begin(7, ContentHeroes.named("koth"))
	run.take_pack(0)
	run.take_pack(0)
	var copies: Dictionary[String, int] = {}
	for pack: Pack in run.pack_offers.taken():
		for card: MmCardDefinition in pack.cards:
			if not _is_basic_land(card):
				copies[card.name] = copies.get(card.name, 0) + 1
	var owned: Dictionary[String, int] = {}
	for card: DeckbuilderCard in run.collection.cards():
		owned[card.card_name()] = owned.get(card.card_name(), 0) + 1

	assert_eq(owned, copies)


## Each pick is written to the Run Log: the Pack's place in the offer, its path and the three
## offered.
func test_each_pick_is_written_to_the_run_log() -> void:
	var run: Run = Run.begin(7, ContentHeroes.named("nissa"))
	RunFlow.start(run)
	var offered: Array[Pack] = run.pack_offers.first_offer()

	RunFlow.take_pack(2)

	var line: Dictionary = run.run_log.lines()[-1]
	assert_eq(line["kind"], "pack_taken")
	assert_eq(line["pack"], 2)
	assert_eq(line["path"], offered[2].resource_path)
	assert_eq(line["offered"], SavedRun.paths_of(offered))


## Once both Packs are taken there is nothing more to take.
func test_no_third_pack_can_be_taken() -> void:
	var run: Run = Run.begin(7, ContentHeroes.named("nissa"))
	run.take_pack(0)
	run.take_pack(0)

	assert_ne(run.take_pack(0), "")
	assert_eq(run.deckbox.decks().size(), 1)


## CP7: a run saved before the first pick comes back on Choose your Packs with the same offers.
func test_a_run_saved_before_the_first_pick_comes_back_with_the_same_offers() -> void:
	RunFlow.use_storage(PATH, FOLDER)
	var run: Run = Run.begin(7, ContentHeroes.named("liliana"))
	RunFlow.start(run)
	RunFlow.quit()

	var screen: RunFlow.Screen = RunFlow.continue_run(SavedRun.read(PATH))

	assert_eq(screen, RunFlow.Screen.CHOOSE_PACKS)
	assert_eq(_paths(RunFlow.run.pack_offers.first_offer()), _paths(run.pack_offers.first_offer()))
	assert_eq(_paths(RunFlow.run.pack_offers.second_offer()), _paths(run.pack_offers.second_offer()))
	assert_eq(RunFlow.run.pack_offers.offer(), RunFlow.run.pack_offers.first_offer())


## CP7: a run saved between the two picks comes back on Choose your Packs with the same offers
## and the first pick kept, offering the second three.
func test_a_run_saved_between_the_picks_keeps_the_first() -> void:
	RunFlow.use_storage(PATH, FOLDER)
	var run: Run = Run.begin(7, ContentHeroes.named("liliana"))
	RunFlow.start(run)
	assert_eq(RunFlow.take_pack(1), RunFlow.Screen.NONE, "Choose your Packs stays for the second offer.")
	RunFlow.quit()

	var screen: RunFlow.Screen = RunFlow.continue_run(SavedRun.read(PATH))

	assert_eq(screen, RunFlow.Screen.CHOOSE_PACKS)
	assert_eq(_paths(RunFlow.run.pack_offers.taken()), [run.pack_offers.first_offer()[1].resource_path])
	assert_eq(_paths(RunFlow.run.pack_offers.offer()), _paths(run.pack_offers.second_offer()))
	assert_true(RunFlow.run.collection.cards().is_empty())


## CP12: after the second pick the deckbuilder opens on the first Deck, the run already saved
## on the first Stage Intro, and its Exit goes on to that Stage Intro.
func test_the_second_pick_opens_the_deckbuilder_whose_exit_leads_to_the_stage_intro() -> void:
	RunFlow.use_storage(PATH, FOLDER)
	var run: Run = Run.begin(7, ContentHeroes.named("elspeth"))
	RunFlow.start(run)
	RunFlow.take_pack(0)

	var screen: RunFlow.Screen = RunFlow.take_pack(0)

	assert_eq(screen, RunFlow.Screen.DECKBUILDER)
	assert_true(RunFlow.is_editing)
	assert_eq(RunFlow.deck_to_edit, run.deckbox.active())
	assert_eq(SavedRun.from_data(SavedRun.read(PATH)).screen, RunFlow.Screen.STAGE_INTRO)
	assert_eq(RunFlow.finish_editing(), RunFlow.Screen.STAGE_INTRO)
	assert_false(RunFlow.is_editing)
	assert_eq(SavedRun.from_data(SavedRun.read(PATH)).screen, RunFlow.Screen.STAGE_INTRO)


## CP12: a run quit in that deckbuilder resumes on the first Stage Intro, as any run does, not
## in the deckbuilder.
func test_a_run_quit_in_the_first_deckbuilder_resumes_on_the_stage_intro() -> void:
	RunFlow.use_storage(PATH, FOLDER)
	var run: Run = Run.begin(7, ContentHeroes.named("elspeth"))
	RunFlow.start(run)
	RunFlow.take_pack(0)
	RunFlow.take_pack(0)

	RunFlow.quit()
	var screen: RunFlow.Screen = RunFlow.continue_run(SavedRun.read(PATH))

	assert_eq(screen, RunFlow.Screen.STAGE_INTRO)
	assert_false(RunFlow.is_editing)
	assert_eq(RunFlow.run.deckbox.active().name, run.deckbox.active().name)


## After the first Deck's deckbuilder, the Deckbox's Edit Deck leads back to the Deckbox again.
func test_later_editing_leads_back_to_the_deckbox() -> void:
	var run: Run = Run.begin(7, ContentHeroes.named("elspeth"))
	RunFlow.start(run)
	RunFlow.take_pack(0)
	RunFlow.take_pack(0)
	RunFlow.finish_editing()
	RunFlow.finish_intro()
	RunFlow.open_deckbox()

	RunFlow.edit(run.deckbox.active())

	assert_eq(RunFlow.finish_editing(), RunFlow.Screen.DECKBOX)


## CH9: a saved run loads with its Hero, its offers and its Packs taken.
func test_a_saved_run_loads_with_its_hero_and_packs() -> void:
	var run: Run = Run.begin(7, ContentHeroes.named("nissa"))
	run.take_pack(2)
	run.take_pack(1)

	assert_true(SavedRun.write(SavedRun.data_of(run, RunFlow.Screen.STAGE_MAP, RunFlow.Screen.STAGE_MAP), PATH))
	var loaded: Run = SavedRun.from_data(SavedRun.read(PATH)).run

	assert_eq(loaded.hero, run.hero)
	assert_eq(_sorted_bases(loaded), _sorted_bases(run))
	assert_eq(loaded.deckbox.active().name, run.deckbox.active().name)
	assert_eq(_paths(loaded.pack_offers.taken()), _paths(run.pack_offers.taken()))
	assert_false(loaded.is_choosing_packs())


## A run saved before Choose your Packs, which holds no offers, still loads and takes no Packs.
func test_a_run_saved_before_choose_your_packs_still_loads() -> void:
	var data: Dictionary = Run.debug(4).to_data()
	data.erase("pack_offers")

	var loaded: Run = Run.from_data(data)

	assert_null(loaded.pack_offers)
	assert_false(loaded.is_choosing_packs())


## A snapshot saved before Heroes, which names none, loads as Urza, whom every run played as.
func test_a_snapshot_naming_no_hero_loads_as_urza() -> void:
	var data: Dictionary = Run.debug(4).to_data()
	data.erase("hero")

	assert_eq(Run.from_data(data).hero, ContentHeroes.urza())


## CH16: saving a Deck makes it the Active Deck, even while another is.
func test_saving_a_deck_makes_it_the_active_deck() -> void:
	var deckbox: Deckbox = Deckbox.new()
	var first: Deck = Deck.new()
	first.name = "First"
	var second: Deck = Deck.new()
	second.name = "Second"

	deckbox.save(first)
	assert_eq(deckbox.active(), first)
	deckbox.save(second)
	assert_eq(deckbox.active(), second)
	deckbox.save(first)

	assert_eq(deckbox.active(), first)
	assert_eq(deckbox.decks(), [first, second] as Array[Deck])


## Duplicate Deck is not a save: the original stays active.
func test_duplicating_a_deck_leaves_the_active_deck_alone() -> void:
	var deckbox: Deckbox = Deckbox.new()
	var first: Deck = Deck.new()
	first.name = "First"
	deckbox.save(first)

	deckbox.duplicate_deck(first)

	assert_eq(deckbox.active(), first)


func _is_basic_land(card: MmCardDefinition) -> bool:
	return card.supertypes.has(MmCardTypes.Supertype.BASIC) and card.card_types.has(MmCardTypes.CardType.LAND)


func _sorted_bases(run: Run) -> Array[String]:
	var names: Array[String] = []
	for card: DeckbuilderCard in run.collection.cards():
		names.append(card.run_card.base.name)
	names.sort()
	return names


func _paths(packs: Array[Pack]) -> Array[String]:
	var paths: Array[String] = []
	for pack: Pack in packs:
		paths.append(pack.resource_path)
	return paths
