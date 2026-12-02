extends GutTest
## CH12 and CH13 (milestone 22): a run's Named Hero is who the Hero is in its encounters, its
## name the Hero's Player Name and its Portrait, with its Pain and Blink Portraits, on the
## Hero's panel; a debug run and an encounter asked for on the command line play as Urza,
## named "Urza".

const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const VILLAIN: int = MmEncounterSetup.VILLAIN_PLAYER_ID


## CH12: the encounter a run leads to names and draws the Hero as its Named Hero.
func test_the_encounter_names_and_draws_the_hero_as_the_runs_named_hero() -> void:
	var koth: NamedHero = ContentHeroes.named("koth")
	var run: Run = _at_an_encounter(Run.begin(7, koth))

	var request: EncounterRequest = EncounterRequest.for_run(run)

	assert_eq(request.hero_name, "Koth")
	assert_eq(request.names().of(HERO), "Koth")
	assert_eq(request.hero_portrait, koth.portrait)
	assert_eq(request.hero_pain_portrait, koth.pain_portrait)
	assert_eq(PlayerPanel.blink_of(request.hero_portrait).resource_path, koth.blink_path())


## CH12: the Encounter Screen hands the Hero's panel the Named Hero's Portraits, and the
## Villain's the Villain's.
func test_the_screen_gives_the_heros_panel_the_named_heros_portraits() -> void:
	var nissa: NamedHero = ContentHeroes.named("nissa")
	var run: Run = _at_an_encounter(Run.begin(9, nissa))
	var request: EncounterRequest = EncounterRequest.for_run(run)
	var screen: EncounterScreen = EncounterScreen.new()
	screen.starts_itself = false
	add_child_autofree(screen)

	screen.show_portraits(request)

	assert_eq(screen.player_panel(HERO).portrait_override, nissa.portrait)
	assert_eq(screen.player_panel(HERO).pain_override, nissa.pain_portrait)
	assert_eq(screen.player_panel(VILLAIN).portrait_override, run.stage_visit.meeting.sprite)


## CH13: a debug run's encounters play as Urza, named "Urza".
func test_a_debug_runs_encounter_plays_as_urza() -> void:
	var request: EncounterRequest = EncounterRequest.for_run(_at_an_encounter(Run.debug(3)))

	assert_eq(request.hero_name, "Urza")
	assert_eq(request.hero_portrait, ContentHeroes.urza().portrait)


## CH13: an encounter asked for on the command line plays as Urza, named "Urza", unless
## --hero-name= names the Hero otherwise.
func test_a_command_line_encounter_plays_as_urza_named_urza() -> void:
	var request: EncounterRequest = EncounterRequest.from_arguments(PackedStringArray(["--hero=red_green", "--seed=3"]))
	var named: EncounterRequest = EncounterRequest.from_arguments(PackedStringArray(["--seed=3", "--hero-name=Jackson"]))

	assert_eq(request.names().of(HERO), "Urza")
	assert_null(request.hero_portrait, "The placeholder, Urza's Portrait (PlayerPortraits).")
	assert_eq(PlayerPortraits.texture_of(HERO), ContentHeroes.urza().portrait)
	assert_eq(named.names().of(HERO), "Jackson")


## [param run] with a Deck of its first 40 cards saved, walked to its first encounter.
func _at_an_encounter(run: Run) -> Run:
	if run.deckbox.active() == null:
		var deck: Deck = Deck.new()
		deck.name = "Forty"
		for card: DeckbuilderCard in run.collection.cards().slice(0, 40):
			deck.card_ids.append(card.id)
		run.deckbox.save(deck)
	while not run.stage_visit.must_play():
		if run.stage_visit.must_take():
			run.take_from_trove(0)
		run.move_to(run.stage_visit.choices()[0])
	return run
