extends GutTest
## A new run begun from Choose your Hero (milestone 22): its Named Hero kept in the run,
## saved with it and named on the Run Log's run_started line, its Collection the 90 cards the
## Starting Pool deals, and no Deck yet. A run opens on the Stage Intro, where it is first
## saved, with no visit to the Deckbox (ADR 0037 amended), a debug run too, which plays as
## Urza. Saving a Deck makes it the Active Deck (CH16).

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


## CH8: a new run plays as its Hero, owns the 90 cards dealt for the Hero from the Run Seed,
## has no Deck, and stands in a Tier 1 Stage.
func test_a_new_run_plays_as_its_hero_with_the_cards_dealt() -> void:
	var koth: NamedHero = ContentHeroes.named("koth")

	var run: Run = Run.begin(7, koth)

	assert_eq(run.hero, koth)
	assert_eq(run.hero_name(), "Koth")
	assert_eq(_bases_of(run), _names_of(StartingPool.of_content().deal(koth, RunRandom.new(7))))
	assert_eq(run.deckbox.decks(), [] as Array[Deck])
	assert_null(run.deckbox.active())
	assert_eq(run.stage_visit.stage.tier, Run.FIRST_TIER)


## CH8: a new run holds nothing else: no Emblem, Mod, Armor or Potion, and no gold.
func test_a_new_run_holds_nothing_but_its_cards() -> void:
	var run: Run = Run.begin(7, ContentHeroes.named("elspeth"))

	assert_eq(run.hero_emblems, [] as Array[MmCardDefinition])
	assert_true(run.held_mods.kinds().is_empty())
	assert_true(run.held_armor.kinds().is_empty())
	assert_true(run.held_potions.all().is_empty())
	assert_eq(run.gold, 0)
	assert_eq(run.hearts, Run.STARTING_HEARTS)


## CH8: the run opens on the Stage Intro, where it is first saved, and its Run Log's
## run_started line names the Hero.
func test_a_new_run_opens_on_the_stage_intro_where_it_is_saved() -> void:
	RunFlow.use_storage(PATH, FOLDER)
	var jace: NamedHero = ContentHeroes.named("jace")

	var screen: RunFlow.Screen = RunFlow.start(Run.begin(7, jace))

	assert_eq(screen, RunFlow.Screen.STAGE_INTRO)
	var saved: Dictionary = SavedRun.read(PATH)
	assert_false(saved.is_empty(), "The run is saved on the Stage Intro.")
	assert_eq(SavedRun.from_data(saved).screen, RunFlow.Screen.STAGE_INTRO)
	var started: Dictionary = RunFlow.run.run_log.lines()[1]
	assert_eq(started["kind"], "run_started")
	assert_eq(started["how"], "new")
	assert_eq(started["hero"], jace.resource_path)


## CH13: a debug run plays as Urza, named "Urza", and opens on the Stage Intro too.
func test_a_debug_run_plays_as_urza_and_opens_on_the_stage_intro() -> void:
	var run: Run = Run.debug(4)

	assert_eq(run.hero, ContentHeroes.urza())
	assert_eq(run.hero_name(), "Urza")
	assert_eq(RunFlow.start(run), RunFlow.Screen.STAGE_INTRO)
	assert_eq(RunFlow.run.run_log.lines()[1]["hero"], ContentHeroes.urza().resource_path)
	assert_eq(RunFlow.finish_intro(), RunFlow.Screen.STAGE_MAP)
	assert_eq(RunFlow.back_from_deckbox, RunFlow.Screen.STAGE_MAP)


## CH9: a saved run loads with its Hero.
func test_a_saved_run_loads_with_its_hero() -> void:
	var run: Run = Run.begin(7, ContentHeroes.named("nissa"))

	assert_true(SavedRun.write(SavedRun.data_of(run, RunFlow.Screen.STAGE_MAP, RunFlow.Screen.STAGE_MAP), PATH))
	var loaded: Run = SavedRun.from_data(SavedRun.read(PATH)).run

	assert_eq(loaded.hero, run.hero)
	assert_eq(_bases_of(loaded), _bases_of(run))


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


func _bases_of(run: Run) -> Array[String]:
	var names: Array[String] = []
	for card: DeckbuilderCard in run.collection.cards():
		names.append(card.run_card.base.name)
	return names


func _names_of(cards: Array[MmCardDefinition]) -> Array[String]:
	var names: Array[String] = []
	for card: MmCardDefinition in cards:
		names.append(card.name)
	return names
