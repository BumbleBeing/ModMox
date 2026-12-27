extends GutTest
## Game-side checks on the authored Card Definitions in res://content/cards (ADR 0002).

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const CONTENT_ROOT: String = "res://content/cards"
const BASIC_LANDS: Array[String] = ["Plains", "Island", "Swamp", "Mountain", "Forest"]
const FixedCostReduction := preload("res://addons/modmox_rules/tests/support/fixed_cost_reduction.gd")


func test_every_card_file_is_a_named_card_definition() -> void:
	var paths: PackedStringArray = _find_cards(CONTENT_ROOT)
	assert_gt(paths.size(), 0)
	for path: String in paths:
		var card: MmCardDefinition = load(path) as MmCardDefinition
		assert_not_null(card, "%s is not a Card Definition." % path)
		if card != null:
			assert_ne(card.name, "", "%s has no name." % path)


func test_the_basic_lands_are_basic_lands_of_their_own_type() -> void:
	for land_type: String in BASIC_LANDS:
		var card: MmCardDefinition = load("%s/alpha/%s.card" % [CONTENT_ROOT, land_type.to_lower()]) as MmCardDefinition
		assert_eq(card.name, land_type)
		assert_eq(card.card_types, [MmCardTypes.CardType.LAND])
		assert_eq(card.supertypes, [MmCardTypes.Supertype.BASIC])
		assert_eq(card.subtypes, [land_type])
		assert_eq(card.abilities.size(), 0, "A basic land's mana ability comes from its type.")


func test_a_basic_land_from_content_taps_for_its_mana_in_a_game() -> void:
	var forest: MmCardDefinition = load(CONTENT_ROOT + "/alpha/forest.card") as MmCardDefinition
	var engine: MmEngine = MmEngine.start(_setup_with_deck_of(forest))

	var in_library: MmGameObject = engine.hero().library.objects()[0]
	var abilities: Array[MmAbility] = engine.game_state().characteristics_of(in_library).abilities

	assert_eq(abilities.size(), 1)
	var add_mana: AddManaEffect = (abilities[0] as ActivatedAbility).effects[0] as AddManaEffect
	assert_eq(add_mana.mana_type, MmMana.Type.GREEN)


func test_lightning_bolt_deals_three_damage_to_a_player() -> void:
	var engine: MmEngine = _hero_ready_to_cast(_alpha("lightning_bolt"), "mountain")

	Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Lightning Bolt"), [MmReference.to_player(engine.villain().id)])
	_resolve(engine)

	assert_eq(engine.villain().life, 17)


func test_lightning_bolt_can_target_creatures_and_players_only() -> void:
	# Its filter is saved with default values left out; check it still means "any target".
	var spec: TargetRequirement = (_alpha("lightning_bolt").abilities[0] as SpellAbility).targets[0]
	var engine: MmEngine = _hero_ready_to_cast(_alpha("lightning_bolt"), "mountain")
	var context: MmEffectContext = MmEffectContext.new(engine.hero().id, 0)
	var land: MmReference = MmReference.to_object(Scenario.first_permanent_of(engine, engine.hero().id))

	assert_true(spec.filter.matches(engine.game_state(), MmReference.to_player(engine.villain().id), context))
	assert_false(spec.filter.matches(engine.game_state(), land, context), "A land is not a creature.")


func test_ancestral_recall_makes_its_target_draw_three() -> void:
	var engine: MmEngine = _hero_ready_to_cast(_alpha("ancestral_recall"), "island")
	Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Ancestral Recall"), [MmReference.to_player(engine.hero().id)])
	var hand_before: int = engine.hero().hand.size()

	_resolve(engine)

	assert_eq(engine.hero().hand.size(), hand_before + 3)


func test_counterspell_counters_a_spell_so_it_never_resolves() -> void:
	var cards: Array[MmCardDefinition] = Scenario.cycled([_alpha("island"), _alpha("island"), _alpha("counterspell"), _alpha("ancestral_recall")])
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(cards, Scenario.copies(Scenario.vanilla("Card"), 40)),
		func(running: MmEngine) -> bool:
			return Scenario.ready_in_main(running, 5, 3, "Counterspell") and Scenario.card_in_hand(running, running.hero(), "Ancestral Recall") != -1)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	assert_false(Scenario.offers_cast(engine, Scenario.card_in_hand(engine, hero, "Counterspell")), "There is no spell to target yet.")
	Scenario.cast(engine, Scenario.card_in_hand(engine, hero, "Ancestral Recall"), [MmReference.to_player(hero.id)])
	var recall: int = engine.view_for(hero).stack[0].id
	var hand_before: int = hero.hand.size()

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, hero, "Counterspell"), [MmReference.to_object(recall)]), "")
	Scenario.resolve_stack(engine)

	assert_eq(hero.hand.size(), hand_before - 1, "Counterspell left the hand, and nothing was drawn.")
	assert_eq(Scenario.names(engine, hero.graveyard), ["Ancestral Recall", "Counterspell"])


func test_raise_dead_returns_a_creature_card_from_its_casters_graveyard() -> void:
	var zombies: MmCardDefinition = Scenario.free_copy(_alpha("scathe_zombies"))
	var cards: Array[MmCardDefinition] = Scenario.cycled([_alpha("swamp"), _alpha("raise_dead"), zombies, Scenario.free_destroy("Doom")])
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(cards, Scenario.copies(Scenario.vanilla("Card"), 40)),
		func(running: MmEngine) -> bool:
			if not Scenario.ready_in_main(running, 1, 1, "Raise Dead"):
				return false
			var held: Array[String] = Scenario.names(running, running.hero().hand)
			return held.count("Scathe Zombies") == 1 and held.has("Doom"))
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	var raise: int = Scenario.card_in_hand(engine, hero, "Raise Dead")
	assert_false(Scenario.offers_cast(engine, raise), "There is no creature card in the graveyard yet.")
	Scenario.cast_and_resolve(engine, "Scathe Zombies")
	Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Scathe Zombies"))])
	var dead: int = Scenario.card_in_graveyard(engine, hero, "Scathe Zombies")

	assert_eq(Scenario.cast_and_resolve(engine, "Raise Dead", [MmReference.to_object(dead)]), "")

	assert_eq(Scenario.names(engine, hero.hand).count("Scathe Zombies"), 1)
	assert_eq(Scenario.names(engine, hero.graveyard), ["Doom", "Raise Dead"])


func test_stifle_counters_a_triggered_ability_so_it_never_resolves() -> void:
	var greeter: MmCardDefinition = Scenario.creature("Greeter", 1, 1,
		[Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [Scenario.gain_life(5, Scenario.you())])])
	var cards: Array[MmCardDefinition] = Scenario.cycled([_alpha("island"), _card("scourge", "stifle"), greeter])
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(cards, Scenario.copies(Scenario.vanilla("Card"), 40)),
		func(running: MmEngine) -> bool:
			return Scenario.ready_in_main(running, 1, 1, "Stifle") and Scenario.card_in_hand(running, running.hero(), "Greeter") != -1)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	var stifle: int = Scenario.card_in_hand(engine, hero, "Stifle")
	Scenario.cast(engine, Scenario.card_in_hand(engine, hero, "Greeter"))
	assert_false(Scenario.offers_cast(engine, stifle), "A creature spell is not an ability.")
	Scenario.pass_priority(engine)
	Scenario.pass_priority(engine)
	var trigger: int = engine.view_for(hero).stack[0].id

	assert_eq(Scenario.cast(engine, stifle, [MmReference.to_object(trigger)]), "")
	Scenario.resolve_stack(engine)

	assert_eq(hero.life, 20, "The Greeter's trigger never resolved.")
	assert_eq(Scenario.names(engine, hero.graveyard), ["Stifle"])


func test_dark_ritual_adds_three_black_mana_when_it_resolves() -> void:
	var engine: MmEngine = _hero_ready_to_cast(_alpha("dark_ritual"), "swamp")

	Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Dark Ritual"))
	assert_eq(engine.hero().mana_pool().size(), 0, "A spell is not a mana ability.")
	_resolve(engine)

	var pool: Array[MmMana] = engine.hero().mana_pool()
	assert_eq(pool.size(), 3)
	for mana: MmMana in pool:
		assert_eq(mana.type, MmMana.Type.BLACK)


func test_grizzly_bears_is_cast_with_forests_and_enters_the_battlefield_as_a_two_two() -> void:
	var bears: MmCardDefinition = _alpha("grizzly_bears")
	var cards: Array[MmCardDefinition] = Scenario.deck_of(_alpha("forest"), 20, bears, 20)
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(cards, Scenario.copies(Scenario.vanilla("Card"), 40)),
		func(running: MmEngine) -> bool: return Scenario.ready_in_main(running, 3, 2, "Grizzly Bears"))
	assert_not_null(engine, "No seed gave the needed hand.")

	assert_eq(Scenario.cast_and_resolve(engine, "Grizzly Bears"), "")

	var on_battlefield: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	assert_ne(on_battlefield, -1)
	var characteristics: MmCharacteristics = engine.game_state().characteristics_of(engine.game_state().object(on_battlefield))
	assert_eq([characteristics.power, characteristics.toughness], [2, 2])


func test_hill_giant_deals_three_combat_damage() -> void:
	var giant: MmCardDefinition = Scenario.free_copy(_alpha("hill_giant"))
	var engine: MmEngine = Scenario.combat_ready([giant], [])
	assert_not_null(engine, "No seed gave the needed hand.")

	Scenario.declare_attackers(engine, Scenario.permanents_named(engine, engine.hero().id, "Hill Giant"))
	Scenario.pass_until_step(engine, MmTurn.Step.END_OF_COMBAT)

	assert_eq(engine.villain().life, 17)


func test_lightning_bolt_destroys_grizzly_bears() -> void:
	var bolt: MmCardDefinition = Scenario.free_copy(_alpha("lightning_bolt"))
	var engine: MmEngine = Scenario.combat_ready([], [Scenario.free_copy(_alpha("grizzly_bears"))], [bolt])
	assert_not_null(engine, "No seed gave the needed hand.")
	var bears: int = Scenario.permanent_named(engine, engine.villain().id, "Grizzly Bears")

	Scenario.cast_and_resolve(engine, "Lightning Bolt", [MmReference.to_object(bears)])

	assert_eq(Scenario.names(engine, engine.villain().graveyard), ["Grizzly Bears"])


func test_forked_bolt_divides_its_two_damage_between_a_creature_and_the_opponent() -> void:
	# The first card to divide among players as well as creatures (engine ADR 0115's third addendum).
	var bolt: MmCardDefinition = Scenario.free_copy(_card("rise_of_the_eldrazi", "forked_bolt"))
	var engine: MmEngine = Scenario.hero_main([], [bolt], [Scenario.free_copy(_alpha("savannah_lions"))])
	assert_not_null(engine, "No seed gave the needed hand.")
	var lions: int = Scenario.permanent_named(engine, engine.villain().id, "Savannah Lions")
	var life: int = engine.villain().life
	var forked_bolt: int = Scenario.card_in_hand(engine, engine.hero(), "Forked Bolt")
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, forked_bolt)), "")
	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(lions), MmReference.to_player(engine.villain().id)]), "")

	var division: DivideAmongTargetsDecision = engine.pending_decision() as DivideAmongTargetsDecision
	assert_not_null(division, "Two targets are asked how the 2 damage is divided (CR 601.2d).")
	if division == null:
		return
	assert_eq(division.amount, 2)
	assert_eq(division.lethal_amounts, [1, life] as Array[int], "The Lions' toughness, then the Villain's life.")
	assert_eq(engine.submit([1, 1]), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanents_named(engine, engine.villain().id, "Savannah Lions").size(), 0, "1 damage to a 2/1.")
	assert_eq(engine.villain().life, life - 1)


func test_elvish_archers_kill_a_one_one_blocker_before_it_strikes_back() -> void:
	var archers: MmCardDefinition = Scenario.free_copy(_alpha("elvish_archers"))
	var engine: MmEngine = Scenario.combat_ready([archers], [Scenario.creature("Goblin", 1, 1)])
	var archers_id: int = Scenario.permanent_named(engine, engine.hero().id, "Elvish Archers")
	var goblin: int = Scenario.permanent_named(engine, engine.villain().id, "Goblin")
	Scenario.declare_attackers(engine, [archers_id])
	Scenario.pass_to_blockers(engine)
	Scenario.declare_blockers(engine, [[goblin, archers_id]])

	Scenario.pass_until_step(engine, MmTurn.Step.END_OF_COMBAT)

	assert_eq(Scenario.names(engine, engine.villain().graveyard), ["Goblin"])
	assert_eq(Scenario.damage_on(engine, archers_id), 0)


func test_three_elvish_archers_kill_a_blocked_hill_giant_before_it_strikes() -> void:
	var archers: MmCardDefinition = Scenario.free_copy(_alpha("elvish_archers"))
	var giant: MmCardDefinition = Scenario.free_copy(_alpha("hill_giant"))
	var engine: MmEngine = Scenario.combat_ready([giant], [archers, archers, archers])
	assert_not_null(engine, "No seed gave the needed hand.")
	var giant_id: int = Scenario.permanent_named(engine, engine.hero().id, "Hill Giant")
	var blocks: Array = []
	for archer_id: int in Scenario.permanents_named(engine, engine.villain().id, "Elvish Archers"):
		blocks.append([archer_id, giant_id])
	Scenario.declare_attackers(engine, [giant_id])
	Scenario.pass_to_blockers(engine)
	Scenario.declare_blockers(engine, blocks)

	Scenario.pass_until_step(engine, MmTurn.Step.END_OF_COMBAT)

	assert_eq(Scenario.names(engine, engine.hero().graveyard), ["Hill Giant"])
	assert_eq(Scenario.permanents_named(engine, engine.villain().id, "Elvish Archers").size(), 3, "No Archer was hurt.")
	assert_eq(Scenario.combat_damage_events(engine).size(), 3)


func test_ancestral_recall_from_a_short_library_makes_its_target_lose() -> void:
	var recall: MmCardDefinition = Scenario.free_copy(_alpha("ancestral_recall"))
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.copies(recall, 8), Scenario.copies(Scenario.vanilla("Card"), 40))
	var engine: MmEngine = MmEngine.start(setup)
	Scenario.play_until_step(engine, 1, MmTurn.Step.PRECOMBAT_MAIN)

	Scenario.cast_and_resolve(engine, "Ancestral Recall", [MmReference.to_player(engine.hero().id)])

	assert_eq(engine.outcome(), MmEngine.Outcome.VILLAIN_WON)
	assert_eq(engine.hero().loss_reason, MmPlayer.LossReason.EMPTY_LIBRARY)


func test_ankh_of_mishra_damages_the_controller_of_each_land_that_enters() -> void:
	var engine: MmEngine = _artifact_cast_on_turn_three("ankh_of_mishra", "mountain")

	Scenario.play_until_step(engine, 4, MmTurn.Step.PRECOMBAT_MAIN)
	Scenario.play_first_land(engine)
	Scenario.resolve_stack(engine)

	assert_eq(engine.villain().life, 18)
	assert_eq(engine.hero().life, 20)


func test_howling_mine_gives_each_player_an_extra_card_in_their_draw_step() -> void:
	var engine: MmEngine = _artifact_cast_on_turn_three("howling_mine", "island")
	var hand_before: int = engine.villain().hand.size()

	Scenario.play_until_step(engine, 4, MmTurn.Step.DRAW)
	Scenario.resolve_stack(engine)

	assert_eq(engine.villain().hand.size(), hand_before + 2)


func test_ivory_tower_gains_life_for_each_card_in_hand_beyond_four() -> void:
	var tower: MmCardDefinition = _alpha("ivory_tower")
	var cards: Array[MmCardDefinition] = Scenario.deck_of(_alpha("plains"), 20, tower, 20)
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(cards, Scenario.copies(Scenario.vanilla("Card"), 40)),
		func(running: MmEngine) -> bool: return Scenario.ready_in_main(running, 1, 1, "Ivory Tower"))
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast_and_resolve(engine, "Ivory Tower"), "")
	var hand_at_upkeep: int = engine.hero().hand.size()
	assert_eq(hand_at_upkeep, 5, "Seven, minus the Plains and the Tower.")

	Scenario.play_until_step(engine, 3, MmTurn.Step.UPKEEP)
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().life, 21)


## The Hero's second turn (Game Turn 3) after casting the Alpha artifact in
## [param file_name] with two lands from [param land_file].
## The Hero casts Leonin Snarecaster in their second main phase, with the Villain's untapped
## Savannah Lions as its trigger's target, and passes until the trigger asks yes or no; null
## when no seed gives the hand.
func _snarecaster_asked() -> MmEngine:
	var engine: MmEngine = Scenario.combat_ready([Scenario.free_copy(_alpha("grizzly_bears"))],
		[Scenario.free_copy(_alpha("savannah_lions"))],
		[Scenario.free_copy(_card("theros", "leonin_snarecaster"))])
	if engine == null:
		return null
	Scenario.declare_attackers(engine, [])
	Scenario.pass_until_step(engine, MmTurn.Step.POSTCOMBAT_MAIN)
	var lions: int = Scenario.permanent_named(engine, engine.villain().id, "Savannah Lions")
	assert_false(engine.game_state().object(lions).is_tapped)
	assert_eq(Scenario.cast_and_resolve(engine, "Leonin Snarecaster"), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(lions)), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_true(engine.pending_decision() is ChooseYesOrNoDecision, "CR 608.2d: asked as it resolves.")
	return engine


func _artifact_cast_on_turn_three(file_name: String, land_file: String) -> MmEngine:
	var artifact: MmCardDefinition = _alpha(file_name)
	var cards: Array[MmCardDefinition] = Scenario.deck_of(_alpha(land_file), 20, artifact, 20)
	var lands: Array[MmCardDefinition] = Scenario.copies(_alpha("forest"), 40)
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(cards, lands),
		func(running: MmEngine) -> bool: return Scenario.ready_in_main(running, 3, 2, artifact.name))
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast_and_resolve(engine, artifact.name), "")
	return engine


func test_giant_growth_gives_plus_three_plus_three_until_end_of_turn() -> void:
	var growth: MmCardDefinition = Scenario.free_copy(_alpha("giant_growth"))
	var engine: MmEngine = Scenario.combat_ready([Scenario.free_copy(_alpha("grizzly_bears"))], [], [growth])
	assert_not_null(engine, "No seed gave the needed hand.")
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	Scenario.declare_attackers(engine, [bears])

	Scenario.cast_and_resolve(engine, "Giant Growth", [MmReference.to_object(bears)])
	Scenario.play_until_game_turn(engine, 4)

	assert_eq(engine.villain().life, 15, "A 5/5 attacked.")
	assert_eq(Scenario.pt(engine, bears), [2, 2], "Back to normal after the turn.")


func test_battlegrowth_puts_a_plus_one_plus_one_counter_that_stays() -> void:
	var engine: MmEngine = Scenario.combat_ready([Scenario.free_copy(_alpha("grizzly_bears"))], [],
		[Scenario.free_copy(_card("mirrodin", "battlegrowth"))])
	assert_not_null(engine, "No seed gave the needed hand.")
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	Scenario.declare_attackers(engine, [bears])

	Scenario.cast_and_resolve(engine, "Battlegrowth", [MmReference.to_object(bears)])
	Scenario.play_until_game_turn(engine, 4)

	assert_eq(engine.villain().life, 17, "A 3/3 attacked.")
	assert_eq(Scenario.pt(engine, bears), [3, 3], "The counter is still there after the turn.")
	assert_eq(Scenario.counters_on(engine, bears, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 1)


func test_instill_infection_kills_a_one_toughness_creature_and_draws_a_card() -> void:
	var engine: MmEngine = Scenario.combat_ready([], [Scenario.free_copy(_alpha("savannah_lions"))],
		[Scenario.free_copy(_card("scars_of_mirrodin", "instill_infection"))])
	assert_not_null(engine, "No seed gave the needed hand.")
	var lions: int = Scenario.permanent_named(engine, engine.villain().id, "Savannah Lions")
	var hand_before: int = engine.hero().hand.size()

	Scenario.cast_and_resolve(engine, "Instill Infection", [MmReference.to_object(lions)])

	assert_eq(Scenario.permanents_named(engine, engine.villain().id, "Savannah Lions").size(), 0, "A 2/1 with a -1/-1 counter.")
	assert_eq(Scenario.last_reason_into(engine, MmZone.Kind.GRAVEYARD), ZoneChangeEvent.Reason.ZERO_TOUGHNESS)
	assert_eq(engine.hero().hand.size(), hand_before, "One card cast, one drawn.")


func test_rabid_gnaw_has_its_pumped_creature_deal_damage_equal_to_its_new_power() -> void:
	var engine: MmEngine = Scenario.combat_ready([Scenario.free_copy(_alpha("grizzly_bears"))],
		[Scenario.free_copy(_alpha("hill_giant"))], [Scenario.free_copy(_card("bloomburrow", "rabid_gnaw"))])
	assert_not_null(engine, "No seed gave the needed hand.")
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	var giant: int = Scenario.permanent_named(engine, engine.villain().id, "Hill Giant")
	Scenario.declare_attackers(engine, [bears])

	assert_eq(Scenario.cast_and_resolve(engine, "Rabid Gnaw",
		[MmReference.to_object(bears), MmReference.to_object(giant)]), "")

	assert_eq(Scenario.permanents_named(engine, engine.villain().id, "Hill Giant").size(), 0,
		"A 3/2 Bears dealt 3 to a 3/3, not the 2 it had before the pump.")
	assert_eq(Scenario.pt(engine, bears), [3, 2], "Nothing dealt damage back.")


func test_savage_punch_pumps_its_creature_before_the_fight_only_while_ferocious() -> void:
	# Ferocious is checked as it resolves: a 4/4 Wurm makes the Bears a 4/4 that kills the
	# Giant and lives; without it, the 2/2 Bears dies and the Giant lives.
	for is_ferocious: bool in [true, false]:
		var permanents: Array[MmCardDefinition] = [Scenario.free_copy(_alpha("grizzly_bears"))]
		if is_ferocious:
			permanents.append(Scenario.creature("Wurm", 4, 4))
		var engine: MmEngine = Scenario.hero_main(permanents, [Scenario.free_copy(_card("khans_of_tarkir", "savage_punch"))],
			[Scenario.free_copy(_alpha("hill_giant"))])
		assert_not_null(engine, "No seed gave the needed hand.")
		var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
		var giant: int = Scenario.permanent_named(engine, engine.villain().id, "Hill Giant")

		assert_eq(Scenario.cast_and_resolve(engine, "Savage Punch",
			[MmReference.to_object(bears), MmReference.to_object(giant)]), "")

		assert_eq(Scenario.permanents_named(engine, engine.villain().id, "Hill Giant").size(), 0 if is_ferocious else 1)
		assert_eq(Scenario.permanents_named(engine, engine.hero().id, "Grizzly Bears").size(), 1 if is_ferocious else 0)


func test_instill_infection_cannot_target_a_player() -> void:
	var engine: MmEngine = Scenario.combat_ready([], [Scenario.free_copy(_alpha("savannah_lions"))],
		[Scenario.free_copy(_card("scars_of_mirrodin", "instill_infection"))])
	assert_not_null(engine, "No seed gave the needed hand.")

	var error: String = Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Instill Infection"),
		[MmReference.to_player(engine.villain().id)])

	assert_ne(error, "")


func test_ornery_kudu_puts_a_minus_one_minus_one_counter_on_a_creature_of_its_controllers_only() -> void:
	var engine: MmEngine = Scenario.combat_ready([Scenario.free_copy(_alpha("grizzly_bears"))],
		[Scenario.free_copy(_alpha("savannah_lions"))], [Scenario.free_copy(_card("amonkhet", "ornery_kudu"))])
	assert_not_null(engine, "No seed gave the needed hand.")
	Scenario.declare_attackers(engine, [])
	Scenario.pass_until_step(engine, MmTurn.Step.POSTCOMBAT_MAIN)
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")

	Scenario.cast_and_resolve(engine, "Ornery Kudu")

	var kudu: int = Scenario.permanent_named(engine, engine.hero().id, "Ornery Kudu")
	var decision: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_not_null(decision, "CR 603.3d: its target is chosen as the trigger is put on the stack.")
	var candidates: Array[int] = []
	for candidate: MmReference in decision.candidates:
		candidates.append(candidate.id)
	candidates.sort()
	assert_eq(candidates, [bears, kudu], "Its controller's creatures, itself among them, and never the Villain's.")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(kudu)), "")
	Scenario.resolve_stack(engine)
	assert_eq(Scenario.pt(engine, kudu), [2, 3])
	assert_eq(Scenario.pt(engine, bears), [2, 2])


func test_seed_of_hope_puts_the_milled_permanent_card_chosen_into_the_hand_on_yes() -> void:
	var engine: MmEngine = _seed_of_hope_cast()
	var life: int = engine.hero().life
	var hand: int = engine.hero().hand.size()
	assert_eq(Scenario.pass_to_choice(engine), "")
	var choice: ChooseObjectDecision = engine.pending_decision() as ChooseObjectDecision
	assert_not_null(choice, "A permanent card from among the milled cards.")
	if choice == null:
		return
	assert_eq(choice.candidates.size(), 2, "Both milled cards are permanent cards.")

	assert_eq(engine.submit(0), "")
	assert_true(engine.pending_decision() is ChooseYesOrNoDecision, "Then whether to put it into the hand.")
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().hand.size(), hand + 1)
	assert_eq(engine.hero().graveyard.size(), 2, "The other milled card, then Seed of Hope.")
	assert_eq(engine.hero().life, life + 2)


func test_seed_of_hope_leaves_the_milled_cards_in_the_graveyard_on_no_and_still_gains_life() -> void:
	var engine: MmEngine = _seed_of_hope_cast()
	var life: int = engine.hero().life
	var hand: int = engine.hero().hand.size()
	assert_eq(Scenario.pass_to_choice(engine), "")
	assert_eq(engine.submit(0), "")

	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.NO), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().hand.size(), hand)
	assert_eq(engine.hero().graveyard.size(), 3, "Both milled cards, then Seed of Hope.")
	assert_eq(engine.hero().life, life + 2)


## The Hero in their main phase with Seed of Hope, cast for nothing, on the stack: their
## library is Grizzly Bears and Plains, both permanent cards.
func _seed_of_hope_cast() -> MmEngine:
	var seed: MmCardDefinition = Scenario.free_copy(_card("march_of_the_machine", "seed_of_hope"))
	var rest: Array[MmCardDefinition] = Scenario.cycled([_alpha("grizzly_bears"), Scenario.basic_land("Plains")] as Array[MmCardDefinition]).slice(0, 39)
	rest.append(seed)
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.setup_with(rest, Scenario.cycled(no_cards)),
		no_cards, no_cards, [seed] as Array[MmCardDefinition], no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Seed of Hope")), "")
	return engine


func test_leonin_snarecaster_taps_the_creature_it_targets_on_yes() -> void:
	var engine: MmEngine = _snarecaster_asked()
	assert_not_null(engine, "No seed gave the needed hand.")
	var lions: int = Scenario.permanent_named(engine, engine.villain().id, "Savannah Lions")

	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")

	assert_true(engine.game_state().object(lions).is_tapped)


func test_leonin_snarecaster_leaves_the_creature_it_targets_untapped_on_no() -> void:
	var engine: MmEngine = _snarecaster_asked()
	assert_not_null(engine, "No seed gave the needed hand.")
	var lions: int = Scenario.permanent_named(engine, engine.villain().id, "Savannah Lions")

	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.NO), "")

	assert_false(engine.game_state().object(lions).is_tapped)
	assert_true(engine.game_state().stack.is_empty(), "Saying no still resolves the trigger.")


func test_malamet_war_scribe_pumps_each_creature_its_controller_controls_until_end_of_turn() -> void:
	var engine: MmEngine = Scenario.combat_ready([Scenario.free_copy(_alpha("grizzly_bears"))],
		[Scenario.free_copy(_alpha("savannah_lions"))],
		[Scenario.free_copy(_card("the_lost_caverns_of_ixalan", "malamet_war_scribe"))])
	assert_not_null(engine, "No seed gave the needed hand.")
	Scenario.declare_attackers(engine, [])
	Scenario.pass_until_step(engine, MmTurn.Step.POSTCOMBAT_MAIN)
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	var lions: int = Scenario.permanent_named(engine, engine.villain().id, "Savannah Lions")

	Scenario.cast_and_resolve(engine, "Malamet War Scribe")
	Scenario.resolve_stack(engine)

	var scribe: int = Scenario.permanent_named(engine, engine.hero().id, "Malamet War Scribe")
	assert_eq(Scenario.pt(engine, scribe), [6, 4], "It gets the bonus itself.")
	assert_eq(Scenario.pt(engine, bears), [4, 3])
	assert_eq(Scenario.pt(engine, lions), [2, 1], "Never the Villain's creatures.")
	Scenario.play_until_game_turn(engine, 4)
	assert_eq(Scenario.pt(engine, bears), [2, 2], "Back to normal after the turn.")


func test_coordinated_maneuver_deals_damage_equal_to_its_casters_creatures_or_destroys_an_enchantment() -> void:
	var maneuver: MmCardDefinition = Scenario.free_copy(_card("tarkir_dragonstorm", "coordinated_maneuver"))
	var engine: MmEngine = Scenario.combat_ready(
		[Scenario.free_copy(_alpha("grizzly_bears")), Scenario.free_copy(_alpha("savannah_lions"))],
		[Scenario.free_copy(_alpha("hill_giant")), Scenario.free_copy(_card("lorwyn", "oblivion_ring"))],
		[maneuver, maneuver])
	assert_not_null(engine, "No seed gave the needed hand.")
	Scenario.declare_attackers(engine, [])
	Scenario.pass_until_step(engine, MmTurn.Step.POSTCOMBAT_MAIN)
	var giant: int = Scenario.permanent_named(engine, engine.villain().id, "Hill Giant")
	var ring: int = Scenario.permanent_named(engine, engine.villain().id, "Oblivion Ring")
	var creatures: int = Scenario.permanents_named(engine, engine.hero().id, "Grizzly Bears").size() \
		+ Scenario.permanents_named(engine, engine.hero().id, "Savannah Lions").size()
	assert_eq(creatures, 1, "The Oblivion Ring exiled one of the Hero's two creatures as it entered.")

	assert_eq(Scenario.cast_mode(engine, Scenario.card_in_hand(engine, engine.hero(), "Coordinated Maneuver"), 0,
		[MmReference.to_object(giant)]), "")
	Scenario.resolve_stack(engine)
	assert_eq(Scenario.damage_on(engine, giant), 1, "One creature, so 1 damage.")
	assert_eq(Scenario.cast_mode(engine, Scenario.card_in_hand(engine, engine.hero(), "Coordinated Maneuver"), 1,
		[MmReference.to_object(ring)]), "")
	Scenario.resolve_stack(engine)

	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Oblivion Ring"), -1, "The enchantment is destroyed.")
	assert_eq(Scenario.permanents_named(engine, engine.hero().id, "Grizzly Bears").size()
		+ Scenario.permanents_named(engine, engine.hero().id, "Savannah Lions").size(), 2, "And the exiled creature came back.")


func test_settle_beyond_reality_with_both_modes_returns_only_the_creature_its_caster_controls() -> void:
	# Engine ADR 0046's addendum: the first mode's exile is not linked to Settle, so the
	# second mode's "the exiled card" is only its own.
	var settle: MmCardDefinition = Scenario.free_copy(_card("modern_horizons", "settle_beyond_reality"))
	var engine: MmEngine = Scenario.combat_ready([Scenario.free_copy(_alpha("grizzly_bears"))],
		[Scenario.free_copy(_alpha("hill_giant"))], [settle])
	assert_not_null(engine, "No seed gave the needed hand.")
	Scenario.declare_attackers(engine, [])
	Scenario.pass_until_step(engine, MmTurn.Step.POSTCOMBAT_MAIN)
	var giant: int = Scenario.permanent_named(engine, engine.villain().id, "Hill Giant")
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision,
		Scenario.card_in_hand(engine, engine.hero(), "Settle Beyond Reality"))), "")

	assert_eq(engine.submit([0, 1]), "", "Choose one or both: both.")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(giant)), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(bears)), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Hill Giant"), -1)
	assert_ne(Scenario.card_in_exile(engine, engine.villain(), "Hill Giant"), -1, "Exiled for good.")
	var returned: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	assert_ne(returned, -1, "Back under its owner's control.")
	assert_ne(returned, bears, "CR 400.7: a new object.")


func test_destroy_evil_cannot_target_a_three_three_but_destroys_a_two_four_or_an_enchantment() -> void:
	var destroy_evil: MmCardDefinition = Scenario.free_copy(_card("dominaria_united", "destroy_evil"))
	var engine: MmEngine = Scenario.combat_ready(
		[Scenario.free_copy(_alpha("grizzly_bears"))],
		[Scenario.free_copy(_alpha("hill_giant")), Scenario.creature("Wall of Wood", 2, 4), Scenario.enchantment("Warding Sign", [])],
		[destroy_evil, destroy_evil])
	assert_not_null(engine, "No seed gave the needed hand.")
	Scenario.declare_attackers(engine, [])
	Scenario.pass_until_step(engine, MmTurn.Step.POSTCOMBAT_MAIN)
	var wall: int = Scenario.permanent_named(engine, engine.villain().id, "Wall of Wood")
	engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision,
		Scenario.card_in_hand(engine, engine.hero(), "Destroy Evil")))
	assert_eq(Scenario.choose_mode(engine, 0), "")

	var candidates: Array[MmReference] = (engine.pending_decision() as ChooseTargetDecision).candidates

	assert_eq(candidates.size(), 1, "Neither the 3/3 Hill Giant nor the 2/2 Bears has toughness 4 or greater.")
	assert_true(candidates[0].equals(MmReference.to_object(wall)))
	Scenario.choose_target(engine, candidates[0])
	Scenario.auto_pay(engine)
	Scenario.resolve_stack(engine)
	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Wall of Wood"), -1, "The 2/4 is destroyed.")
	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Hill Giant"), -1)
	var sign: int = Scenario.permanent_named(engine, engine.villain().id, "Warding Sign")
	assert_eq(Scenario.cast_mode(engine, Scenario.card_in_hand(engine, engine.hero(), "Destroy Evil"), 1,
		[MmReference.to_object(sign)]), "")
	Scenario.resolve_stack(engine)
	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Warding Sign"), -1, "The enchantment is destroyed.")


func test_skyknight_squire_becomes_a_flying_knight_once_three_other_creatures_enter() -> void:
	var others: Array[MmCardDefinition] = [Scenario.free_copy(_alpha("grizzly_bears")),
		Scenario.free_copy(_alpha("savannah_lions")), Scenario.free_copy(_alpha("hill_giant"))]
	var engine: MmEngine = Scenario.combat_ready([Scenario.free_copy(_card("foundations", "skyknight_squire"))], [], others)
	assert_not_null(engine, "No seed gave the needed hand.")
	Scenario.declare_attackers(engine, [])
	Scenario.pass_until_step(engine, MmTurn.Step.POSTCOMBAT_MAIN)
	var squire: int = Scenario.permanent_named(engine, engine.hero().id, "Skyknight Squire")
	for other: MmCardDefinition in others.slice(0, 2):
		Scenario.cast_and_resolve(engine, other.name)
		Scenario.resolve_stack(engine)
	assert_eq(Scenario.pt(engine, squire), [3, 3])
	assert_false(Scenario.now(engine, squire).has_ability(FlyingAbility), "Two counters are not enough.")

	Scenario.cast_and_resolve(engine, "Hill Giant")
	Scenario.resolve_stack(engine)

	assert_eq(Scenario.counters_on(engine, squire, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 3)
	assert_eq(Scenario.pt(engine, squire), [4, 4])
	assert_true(Scenario.now(engine, squire).has_ability(FlyingAbility))
	assert_eq(Scenario.now(engine, squire).subtypes, ["Cat", "Scout", "Knight"] as Array[String])


func test_whitemane_lion_is_cast_in_combat_and_returns_the_creature_its_controller_chooses() -> void:
	var engine: MmEngine = Scenario.combat_ready([Scenario.free_copy(_alpha("grizzly_bears"))], [],
		[Scenario.free_copy(_card("salvat_2005", "whitemane_lion"))])
	assert_not_null(engine, "No seed gave the needed hand.")
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	Scenario.declare_attackers(engine, [bears])

	assert_eq(Scenario.cast_and_resolve(engine, "Whitemane Lion"), "", "Flash: cast during combat.")
	assert_eq(Scenario.pass_to_choice(engine), "")

	var decision: ChooseObjectDecision = engine.pending_decision() as ChooseObjectDecision
	var lion: int = Scenario.permanent_named(engine, engine.hero().id, "Whitemane Lion")
	var candidates: Array[int] = []
	for candidate: MmReference in decision.candidates:
		candidates.append(candidate.id)
	assert_eq(candidates, [bears, lion])
	assert_eq(engine.submit(candidates.find(bears)), "")
	Scenario.resolve_stack(engine)
	assert_ne(Scenario.card_in_hand(engine, engine.hero(), "Grizzly Bears"), -1, "Back in hand, out of the attack.")
	assert_eq(Scenario.permanent_named(engine, engine.hero().id, "Whitemane Lion"), lion)


func test_aviary_mechanic_entering_may_return_another_permanent_its_controller_chooses() -> void:
	var engine: MmEngine = Scenario.hero_main([Scenario.free_copy(_alpha("grizzly_bears"))],
		[Scenario.free_copy(_card("kaladesh", "aviary_mechanic"))])
	assert_not_null(engine, "No seed gave the needed hand.")
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")

	assert_eq(Scenario.cast_and_resolve(engine, "Aviary Mechanic"), "")
	assert_eq(Scenario.pass_to_choice(engine), "")
	var mechanic: int = Scenario.permanent_named(engine, engine.hero().id, "Aviary Mechanic")
	var decision: ChooseObjectDecision = engine.pending_decision() as ChooseObjectDecision
	var candidates: Array[int] = []
	for candidate: MmReference in decision.candidates:
		candidates.append(candidate.id)
	assert_has(candidates, bears)
	assert_does_not_have(candidates, mechanic, "Another permanent: never itself.")
	assert_eq(engine.submit(candidates.find(bears)), "")
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	Scenario.resolve_stack(engine)

	assert_ne(Scenario.card_in_hand(engine, engine.hero(), "Grizzly Bears"), -1)
	assert_eq(Scenario.permanent_named(engine, engine.hero().id, "Aviary Mechanic"), mechanic)


func test_arahbo_entering_makes_one_cat_token_that_makes_no_more() -> void:
	var arahbo: MmCardDefinition = Scenario.free_copy(_card("foundations", "arahbo_the_first_fang"))
	var legends: Array[MmCardDefinition] = [arahbo]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(legends, no_cards),
		legends, no_cards, no_cards, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")

	var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(tokens.size(), 1, "Arahbo's own arrival made one; the token's made none.")
	assert_eq(Scenario.pt(engine, tokens[0]), [2, 2], "Other Cats get +1/+1.")
	assert_eq(Scenario.pt(engine, Scenario.permanent_named(engine, engine.hero().id, arahbo.name)), [2, 2], "Not itself.")


func test_a_second_arahbo_makes_cats_from_both_triggers_and_the_legend_rule_keeps_one() -> void:
	var arahbo: MmCardDefinition = Scenario.free_copy(_card("foundations", "arahbo_the_first_fang"))
	var legends: Array[MmCardDefinition] = [arahbo]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(legends, no_cards, legends),
		legends, no_cards, legends, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero_id: int = engine.hero().id
	var first: int = Scenario.permanent_named(engine, hero_id, arahbo.name)
	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 1)

	assert_eq(Scenario.cast_and_resolve(engine, arahbo.name), "")
	assert_true(engine.pending_decision() is ChooseLegendToKeepDecision, "CR 704.5j: two Arahbos.")
	assert_eq(Scenario.keep_legend(engine, first), "")
	Scenario.resolve_stack(engine)

	assert_eq(Scenario.permanents_named(engine, hero_id, arahbo.name), [first], "The legend rule kept exactly one.")
	assert_eq(Scenario.names(engine, engine.hero().graveyard), [arahbo.name])
	var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(tokens.size(), 3, "Both Arahbos saw the second enter (CR 603.2): two more Cats, and none from a token.")
	for cat: int in tokens:
		assert_eq(Scenario.pt(engine, cat), [2, 2])


func test_helping_hand_returns_savannah_lions_from_your_graveyard_tapped_and_arahbo_makes_a_cat() -> void:
	var arahbo: MmCardDefinition = Scenario.free_copy(_card("foundations", "arahbo_the_first_fang"))
	var lions: MmCardDefinition = Scenario.free_copy(_alpha("savannah_lions"))
	var helping: MmCardDefinition = Scenario.free_copy(_card("the_lost_caverns_of_ixalan", "helping_hand"))
	var creatures: Array[MmCardDefinition] = [arahbo, lions]
	var extras: Array[MmCardDefinition] = [helping, Scenario.free_destroy("Doom")]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(creatures, no_cards, extras),
		creatures, no_cards, extras, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	assert_eq(Scenario.cast_and_resolve(engine, "Doom",
		[MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Savannah Lions"))]), "")
	var dead: int = Scenario.card_in_graveyard(engine, hero, "Savannah Lions")
	assert_ne(dead, -1, "The Lions are in the Hero's graveyard.")
	var cats: int = Scenario.tokens_on_battlefield(engine).size()

	assert_eq(Scenario.cast_and_resolve(engine, "Helping Hand", [MmReference.to_object(dead)]), "")
	Scenario.resolve_stack(engine)

	var returned: int = Scenario.permanent_named(engine, hero.id, "Savannah Lions")
	assert_ne(returned, -1, "Back on the battlefield.")
	assert_true(engine.game_state().object(returned).is_tapped, "CR 110.5b: it enters tapped.")
	assert_eq(Scenario.card_in_graveyard(engine, hero, "Savannah Lions"), -1)
	assert_eq(Scenario.tokens_on_battlefield(engine).size(), cats + 1, "Arahbo saw a nontoken Cat enter.")


func test_rally_the_ranks_choosing_cat_pumps_savannah_lions_and_not_llanowar_elves() -> void:
	var creatures: Array[MmCardDefinition] = [Scenario.free_copy(_alpha("savannah_lions")),
		Scenario.free_copy(_alpha("llanowar_elves"))]
	var extras: Array[MmCardDefinition] = [Scenario.free_copy(_card("kaldheim", "rally_the_ranks"))]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(creatures, no_cards, extras),
		creatures, no_cards, extras, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var lions: int = Scenario.permanent_named(engine, engine.hero().id, "Savannah Lions")
	var elves: int = Scenario.permanent_named(engine, engine.hero().id, "Llanowar Elves")

	Scenario.cast_and_resolve(engine, "Rally the Ranks")
	assert_eq(Scenario.choose_creature_type(engine, "Cat"), "")
	Scenario.resolve_stack(engine)

	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Rally the Ranks"), -1)
	assert_eq(Scenario.pt(engine, lions), [3, 2], "A Cat you control gets +1/+1.")
	assert_eq(Scenario.pt(engine, elves), [1, 1], "An Elf is not of the chosen type.")


func test_assemble_the_players_casts_savannah_lions_from_the_top_once_each_turn() -> void:
	var assemble: MmCardDefinition = Scenario.free_copy(_card("murders_at_karlov_manor", "assemble_the_players"))
	var lions: MmCardDefinition = Scenario.free_copy(_alpha("savannah_lions"))
	var elves: MmCardDefinition = Scenario.free_copy(_alpha("llanowar_elves"))
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([assemble, lions, elves]), Scenario.cycled([]))
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.top_ready(setup, [assemble], no_cards, ["Savannah Lions", "Llanowar Elves"])
	assert_not_null(engine, "No seed gave the needed cards.")
	var hero: MmPlayer = engine.hero()
	var top: int = hero.library.top().id

	assert_true(Scenario.offers_cast(engine, top))
	assert_eq(Scenario.cast(engine, top), "")
	assert_true(engine.game_state().object(Scenario.stack_ids(engine)[0]).cast_from_library)
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanents_named(engine, hero.id, "Savannah Lions").size(), 1)
	assert_eq(Scenario.top_name(engine, hero), "Llanowar Elves")
	assert_false(Scenario.offers_cast(engine, hero.library.top().id), "Once each turn: a 1/1 on top waits for next turn.")


func test_serra_angel_attacks_without_tapping_over_ground_blockers() -> void:
	var engine: MmEngine = Scenario.combat_ready([Scenario.free_copy(_alpha("serra_angel"))], [Scenario.free_copy(_alpha("grizzly_bears"))])
	var angel: int = Scenario.permanent_named(engine, engine.hero().id, "Serra Angel")

	Scenario.declare_attackers(engine, [angel])
	Scenario.pass_until_step(engine, MmTurn.Step.DECLARE_BLOCKERS)

	assert_false(engine.game_state().object(angel).is_tapped)
	assert_true(engine.pending_decision() is PriorityDecision, "Grizzly Bears cannot block it.")
	Scenario.pass_until_step(engine, MmTurn.Step.END_OF_COMBAT)
	assert_eq(engine.villain().life, 16)


func test_giant_spider_can_block_serra_angel() -> void:
	var engine: MmEngine = Scenario.combat_ready([Scenario.free_copy(_alpha("serra_angel"))], [Scenario.free_copy(_alpha("giant_spider"))])
	var angel: int = Scenario.permanent_named(engine, engine.hero().id, "Serra Angel")
	var spider: int = Scenario.permanent_named(engine, engine.villain().id, "Giant Spider")
	Scenario.declare_attackers(engine, [angel])
	Scenario.pass_to_blockers(engine)

	assert_eq(Scenario.declare_blockers(engine, [[spider, angel]]), "")
	Scenario.pass_until_step(engine, MmTurn.Step.END_OF_COMBAT)

	assert_eq(Scenario.names(engine, engine.villain().graveyard), ["Giant Spider"])
	assert_eq(Scenario.damage_on(engine, angel), 2)


func test_wall_of_stone_cannot_attack() -> void:
	var engine: MmEngine = Scenario.combat_ready([Scenario.free_copy(_alpha("wall_of_stone")), Scenario.free_copy(_alpha("grizzly_bears"))], [])

	var decision: DeclareAttackersDecision = engine.pending_decision() as DeclareAttackersDecision

	assert_eq(decision.candidate_ids, [Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")])


func test_keldon_warlord_counts_the_non_wall_creatures_its_controller_controls() -> void:
	var warlord: MmCardDefinition = Scenario.free_copy(_alpha("keldon_warlord"))
	var engine: MmEngine = Scenario.combat_ready(
		[warlord, Scenario.free_copy(_alpha("grizzly_bears")), Scenario.free_copy(_alpha("wall_of_stone"))],
		[Scenario.free_copy(_alpha("grizzly_bears"))])
	assert_not_null(engine, "No seed gave the needed hand.")

	var warlord_id: int = Scenario.permanent_named(engine, engine.hero().id, "Keldon Warlord")

	assert_eq(Scenario.pt(engine, warlord_id), [2, 2])


func test_fog_prevents_all_combat_damage() -> void:
	var fog: MmCardDefinition = Scenario.free_copy(_alpha("fog"))
	var engine: MmEngine = Scenario.combat_ready([Scenario.free_copy(_alpha("hill_giant"))], [], [fog])
	assert_not_null(engine, "No seed gave the needed hand.")
	Scenario.declare_attackers(engine, [Scenario.permanent_named(engine, engine.hero().id, "Hill Giant")])

	assert_eq(Scenario.cast_and_resolve(engine, "Fog"), "")
	Scenario.pass_until_step(engine, MmTurn.Step.END_OF_COMBAT)

	assert_eq(engine.villain().life, 20)


func test_fog_does_not_prevent_lightning_bolt() -> void:
	var fog: MmCardDefinition = Scenario.free_copy(_alpha("fog"))
	var bolt: MmCardDefinition = Scenario.free_copy(_alpha("lightning_bolt"))
	var engine: MmEngine = Scenario.combat_ready([], [], [fog, bolt])
	assert_not_null(engine, "No seed gave the needed hand.")
	Scenario.pass_until_step(engine, MmTurn.Step.POSTCOMBAT_MAIN)
	Scenario.cast_and_resolve(engine, "Fog")

	Scenario.cast_and_resolve(engine, "Lightning Bolt", [MmReference.to_player(engine.villain().id)])

	assert_eq(engine.villain().life, 17)


func test_samite_healer_prevents_one_damage_to_any_target() -> void:
	var healer: MmCardDefinition = Scenario.free_copy(_alpha("samite_healer"))
	var bolt: MmCardDefinition = Scenario.free_copy(_alpha("lightning_bolt"))
	var engine: MmEngine = Scenario.combat_ready([healer], [], [bolt])
	assert_not_null(engine, "No seed gave the needed hand.")
	Scenario.pass_until_step(engine, MmTurn.Step.POSTCOMBAT_MAIN)
	var villain: MmReference = MmReference.to_player(engine.villain().id)

	Scenario.activate(engine, Scenario.permanent_named(engine, engine.hero().id, "Samite Healer"), [villain])
	Scenario.resolve_stack(engine)
	Scenario.cast_and_resolve(engine, "Lightning Bolt", [villain])

	assert_eq(engine.villain().life, 18)


func test_black_knight_cannot_block_white_knight() -> void:
	# CR 702.16c: each Knight has protection from the other's color, so neither can block
	# the other.
	var cards: Array[MmCardDefinition] = Scenario.deck_of(_alpha("plains"), 20, _alpha("white_knight"), 20)
	var villain_cards: Array[MmCardDefinition] = Scenario.deck_of(_alpha("swamp"), 20, _alpha("black_knight"), 20)
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(cards, villain_cards), func(running: MmEngine) -> bool:
		if not Scenario.ready_in_main(running, 3, 2, "White Knight") or Scenario.cast_and_resolve(running, "White Knight") != "":
			return false
		return Scenario.ready_in_main(running, 4, 2, "Black Knight") and Scenario.cast_and_resolve(running, "Black Knight") == "")
	assert_not_null(engine, "No seed gave the needed hands.")
	Scenario.play_until_step(engine, 5, MmTurn.Step.DECLARE_ATTACKERS)
	var white_knight: int = Scenario.permanent_named(engine, engine.hero().id, "White Knight")
	var black_knight: int = Scenario.permanent_named(engine, engine.villain().id, "Black Knight")
	assert_ne(black_knight, -1)
	Scenario.declare_attackers(engine, [white_knight])

	Scenario.pass_until_step(engine, MmTurn.Step.END_OF_COMBAT)

	assert_eq(Scenario.events_of(engine, BlockersDeclaredEvent), [], "No blockers decision was even asked.")
	assert_eq(engine.villain().life, 18)


func test_terror_cannot_target_white_knight_but_destroys_grizzly_bears() -> void:
	var cards: Array[MmCardDefinition] = Scenario.deck_of(_alpha("swamp"), 20, _alpha("terror"), 20)
	var villain_cards: Array[MmCardDefinition] = Scenario.cycled([Scenario.free_copy(_alpha("white_knight")), Scenario.free_copy(_alpha("grizzly_bears"))])
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(cards, villain_cards), func(running: MmEngine) -> bool:
		if not Scenario.ready_in_main(running, 1, 1, "Terror") or Scenario.play_until_step(running, 2, MmTurn.Step.PRECOMBAT_MAIN) != "":
			return false
		if Scenario.cast_and_resolve(running, "White Knight") != "" or Scenario.cast_and_resolve(running, "Grizzly Bears") != "":
			return false
		return Scenario.ready_in_main(running, 3, 2, "Terror"))
	assert_not_null(engine, "No seed gave the needed hands.")
	var knight: int = Scenario.permanent_named(engine, engine.villain().id, "White Knight")
	var bears: int = Scenario.permanent_named(engine, engine.villain().id, "Grizzly Bears")
	engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, Scenario.card_in_hand(engine, engine.hero(), "Terror")))

	var candidates: Array[MmReference] = (engine.pending_decision() as ChooseTargetDecision).candidates

	assert_eq(candidates.size(), 1, "Only a creature, and not the Knight with protection from black.")
	assert_true(candidates[0].equals(MmReference.to_object(bears)))
	assert_ne(knight, -1)
	Scenario.choose_target(engine, candidates[0])
	Scenario.auto_pay(engine)
	_resolve(engine)
	assert_eq(Scenario.names(engine, engine.villain().graveyard), ["Grizzly Bears"])


func test_terror_cannot_target_artifact_or_black_creatures() -> void:
	var spec: TargetRequirement = (_alpha("terror").abilities[0] as SpellAbility).targets[0]
	var engine: MmEngine = MmEngine.start(_setup_with_deck_of(_alpha("black_knight")))
	var state: MmGameState = engine.game_state()
	var context: MmEffectContext = MmEffectContext.new(engine.hero().id, 0)
	var black_creature: MmReference = MmReference.to_object(engine.hero().library.objects()[0].id)
	var artifact_creature: MmCardDefinition = Scenario.free_copy(_alpha("grizzly_bears"))
	artifact_creature.card_types = [MmCardTypes.CardType.ARTIFACT, MmCardTypes.CardType.CREATURE]
	var artifact_engine: MmEngine = MmEngine.start(_setup_with_deck_of(artifact_creature))
	var bears_engine: MmEngine = MmEngine.start(_setup_with_deck_of(Scenario.free_copy(_alpha("grizzly_bears"))))

	assert_false(spec.filter.matches(state, black_creature, context), "Nonblack.")
	assert_false(spec.filter.matches(artifact_engine.game_state(), MmReference.to_object(artifact_engine.hero().library.objects()[0].id), context), "Nonartifact.")
	assert_true(spec.filter.matches(bears_engine.game_state(), MmReference.to_object(bears_engine.hero().library.objects()[0].id), context))
	assert_false(((_alpha("terror").abilities[0] as SpellAbility).effects[0] as DestroyEffect).can_be_regenerated)


func test_drudge_skeletons_regenerates_for_black_mana() -> void:
	var skeletons: MmCardDefinition = Scenario.free_copy(_alpha("drudge_skeletons"))
	var swamp: MmCardDefinition = _alpha("swamp")
	var bolt: MmCardDefinition = Scenario.free_copy(_alpha("lightning_bolt"))
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup([skeletons], no_cards, [swamp, bolt])
	var engine: MmEngine = Scenario.permanents_ready_with(setup, [skeletons], no_cards, [swamp, bolt], no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var skeleton: int = Scenario.permanent_named(engine, engine.hero().id, "Drudge Skeletons")
	Scenario.play_first_land(engine)

	assert_eq(Scenario.activate(engine, skeleton), "")
	Scenario.resolve_stack(engine)
	Scenario.cast_and_resolve(engine, "Lightning Bolt", [MmReference.to_object(skeleton)])

	assert_not_null(engine.game_state().object(skeleton))
	assert_true(engine.game_state().object(skeleton).is_tapped)
	assert_eq(Scenario.damage_on(engine, skeleton), 0)


func test_shivan_dragon_gets_plus_one_plus_zero_for_each_red_paid_until_end_of_turn() -> void:
	var engine: MmEngine = _ready_with_lands(Scenario.free_copy(_alpha("shivan_dragon")), "mountain", 2)
	var dragon: int = Scenario.permanent_named(engine, engine.hero().id, "Shivan Dragon")

	assert_eq(Scenario.activate(engine, dragon), "")
	Scenario.resolve_stack(engine)
	assert_eq(Scenario.activate(engine, dragon), "")
	Scenario.resolve_stack(engine)

	assert_eq(Scenario.pt(engine, dragon), [7, 5])
	Scenario.play_until_game_turn(engine, engine.game_state().game_turn + 1)
	assert_eq(Scenario.pt(engine, dragon), [5, 5], "Until end of turn.")


func test_frozen_shade_pumped_three_times_survives_lightning_bolt() -> void:
	var bolt: MmCardDefinition = Scenario.free_copy(_alpha("lightning_bolt"))
	var engine: MmEngine = _ready_with_lands(Scenario.free_copy(_alpha("frozen_shade")), "swamp", 3, [bolt])
	var shade: int = Scenario.permanent_named(engine, engine.hero().id, "Frozen Shade")

	for _pump: int in 3:
		assert_eq(Scenario.activate(engine, shade), "")
		Scenario.resolve_stack(engine)
	assert_eq(Scenario.pt(engine, shade), [3, 4])
	Scenario.cast_and_resolve(engine, "Lightning Bolt", [MmReference.to_object(shade)])

	assert_not_null(engine.game_state().object(shade), "4 toughness survives 3 damage.")


func test_goblin_balloon_brigade_gains_flying_and_cannot_be_blocked_from_the_ground() -> void:
	var brigade: MmCardDefinition = Scenario.free_copy(_alpha("goblin_balloon_brigade"))
	var bears: MmCardDefinition = Scenario.free_copy(_alpha("grizzly_bears"))
	var mountain: MmCardDefinition = _alpha("mountain")
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup([brigade], [bears], [mountain]),
		[brigade], [bears], [mountain], no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var goblin: int = Scenario.permanent_named(engine, engine.hero().id, "Goblin Balloon Brigade")
	Scenario.play_first_land(engine)

	assert_eq(Scenario.activate(engine, goblin), "")
	Scenario.resolve_stack(engine)
	assert_true(Scenario.now(engine, goblin).has_ability(FlyingAbility))
	Scenario.pass_until_step(engine, MmTurn.Step.DECLARE_ATTACKERS)
	assert_eq(engine.submit([goblin]), "")
	Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.pending_decision() is DeclareBlockersDecision or running.game_state().step == MmTurn.Step.END_OF_COMBAT)

	assert_false(engine.pending_decision() is DeclareBlockersDecision, "The Bears cannot block it, so no block is asked.")
	assert_eq(engine.villain().life, 19)


func test_uthden_troll_regenerates_for_red_mana() -> void:
	var bolt: MmCardDefinition = Scenario.free_copy(_alpha("lightning_bolt"))
	var engine: MmEngine = _ready_with_lands(Scenario.free_copy(_alpha("uthden_troll")), "mountain", 1, [bolt])
	var troll: int = Scenario.permanent_named(engine, engine.hero().id, "Uthden Troll")

	assert_eq(Scenario.activate(engine, troll), "")
	Scenario.resolve_stack(engine)
	Scenario.cast_and_resolve(engine, "Lightning Bolt", [MmReference.to_object(troll)])

	assert_not_null(engine.game_state().object(troll))
	assert_true(engine.game_state().object(troll).is_tapped, "Regeneration taps it (CR 701.19a).")


func test_llanowar_elves_taps_for_green_but_not_the_turn_it_enters() -> void:
	var elves: MmCardDefinition = Scenario.free_copy(_alpha("llanowar_elves"))
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup([elves], no_cards, [elves]),
		[elves], no_cards, [elves], no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var old_elf: int = Scenario.permanent_named(engine, engine.hero().id, "Llanowar Elves")

	Scenario.cast_and_resolve(engine, "Llanowar Elves")
	var new_elf: int = Scenario.permanents_named(engine, engine.hero().id, "Llanowar Elves").back()

	assert_eq(Scenario.activate_index(engine.pending_decision() as PriorityDecision, new_elf), -1,
		"CR 302.6: it cannot pay {T} yet.")
	assert_eq(Scenario.activate(engine, old_elf), "")
	assert_eq(engine.hero().mana_pool().size(), 1)
	assert_eq(engine.hero().mana_pool()[0].type, MmMana.Type.GREEN)


func test_prodigal_sorcerer_pings_a_player_and_a_creature() -> void:
	var sorcerer: MmCardDefinition = Scenario.free_copy(_alpha("prodigal_sorcerer"))
	var merfolk: MmCardDefinition = Scenario.free_copy(_alpha("merfolk_of_the_pearl_trident"))
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup([sorcerer], [merfolk]),
		[sorcerer], [merfolk], no_cards, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var pinger: int = Scenario.permanent_named(engine, engine.hero().id, "Prodigal Sorcerer")
	var target: int = Scenario.permanent_named(engine, engine.villain().id, "Merfolk of the Pearl Trident")

	assert_eq(Scenario.activate(engine, pinger, [MmReference.to_player(engine.villain().id)]), "")
	Scenario.resolve_stack(engine)
	assert_eq(engine.villain().life, 19)
	Scenario.play_until_step(engine, 5, MmTurn.Step.PRECOMBAT_MAIN)
	assert_eq(Scenario.activate(engine, pinger, [MmReference.to_object(target)]), "")
	Scenario.resolve_stack(engine)

	assert_null(engine.game_state().object(target))


func test_shatter_destroys_an_artifact_and_cannot_target_a_creature() -> void:
	var mine: MmCardDefinition = Scenario.free_copy(_alpha("howling_mine"))
	var bears: MmCardDefinition = Scenario.free_copy(_alpha("grizzly_bears"))
	var shatter: MmCardDefinition = Scenario.free_copy(_alpha("shatter"))
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(no_cards, [mine, bears], [shatter]),
		no_cards, [mine, bears], [shatter], no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var artifact: int = Scenario.permanent_named(engine, engine.villain().id, "Howling Mine")
	var bear: int = Scenario.permanent_named(engine, engine.villain().id, "Grizzly Bears")

	assert_ne(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Shatter"), [MmReference.to_object(bear)]), "")
	engine.cancel_cast()
	Scenario.cast_and_resolve(engine, "Shatter", [MmReference.to_object(artifact)])

	assert_null(engine.game_state().object(artifact))


func test_oblivion_ring_exiles_a_noncreature_permanent_until_it_leaves() -> void:
	var mine: MmCardDefinition = Scenario.free_copy(_alpha("howling_mine"))
	var bears: MmCardDefinition = Scenario.free_copy(_alpha("grizzly_bears"))
	var ring: MmCardDefinition = Scenario.free_copy(_card("lorwyn", "oblivion_ring"))
	var disenchant: MmCardDefinition = Scenario.free_disenchant("Disenchant")
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(no_cards, [mine, bears], [ring, disenchant]),
		no_cards, [mine, bears], [ring, disenchant], no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var artifact: int = Scenario.permanent_named(engine, engine.villain().id, "Howling Mine")

	Scenario.cast_and_resolve(engine, "Oblivion Ring")
	var decision: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_not_null(decision)
	var candidates: Array[int] = []
	for candidate: MmReference in decision.candidates:
		candidates.append(candidate.id)
	assert_eq(candidates, [artifact, Scenario.permanent_named(engine, engine.villain().id, "Grizzly Bears")],
		"Any nonland permanent but itself, and never a player.")
	Scenario.choose_target(engine, MmReference.to_object(artifact))
	Scenario.resolve_stack(engine)
	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Howling Mine"), -1)
	assert_eq(Scenario.exiled_by_owner(engine, engine.villain()).size(), 1)

	var ring_id: int = Scenario.permanent_named(engine, engine.hero().id, "Oblivion Ring")
	Scenario.cast_and_resolve(engine, "Disenchant", [MmReference.to_object(ring_id)])
	Scenario.resolve_stack(engine)

	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Howling Mine"), -1, "Back under its owner's control.")
	assert_eq(Scenario.exiled_by_owner(engine, engine.villain()).size(), 0)


func test_leyline_binding_costs_w_with_five_land_types_and_exiles_a_creature_until_it_leaves() -> void:
	var bears: MmCardDefinition = Scenario.free_copy(_alpha("grizzly_bears"))
	var hand: Array[MmCardDefinition] = [Scenario.free_land_fetch(), _card("dominaria_united", "leyline_binding"),
		Scenario.free_disenchant("Disenchant")]
	var lands: Array[MmCardDefinition] = []
	for land: String in BASIC_LANDS:
		lands.append(_alpha(land.to_lower()))
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(no_cards, [bears], hand + lands),
		no_cards, [bears], hand, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero_id: int = engine.hero().id
	assert_eq(Scenario.fetch_lands(engine, BASIC_LANDS), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Leyline Binding"), "", "{5}{W} less five basic land types is {W}.")
	var tapped: Array[String] = []
	for land: String in BASIC_LANDS:
		if engine.game_state().object(Scenario.permanent_named(engine, hero_id, land)).is_tapped:
			tapped.append(land)
	assert_eq(tapped, ["Plains"] as Array[String])
	var creature: int = Scenario.permanent_named(engine, engine.villain().id, "Grizzly Bears")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(creature)), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Grizzly Bears"), -1)
	assert_eq(Scenario.exiled_by_owner(engine, engine.villain()).size(), 1)

	var binding: int = Scenario.permanent_named(engine, hero_id, "Leyline Binding")
	assert_eq(Scenario.cast_and_resolve(engine, "Disenchant", [MmReference.to_object(binding)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Grizzly Bears"), -1, "Back when the Binding leaves.")
	assert_eq(Scenario.exiled_by_owner(engine, engine.villain()).size(), 0)


func test_lay_down_arms_exiles_a_creature_up_to_your_plains_count_and_its_controller_gains_3_life() -> void:
	var arms: MmCardDefinition = _card("the_brothers_war", "lay_down_arms")
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([_alpha("plains"), arms]),
		Scenario.cycled([_alpha("forest"), _alpha("grizzly_bears")]), MmEncounterSetup.StartingPlayerRule.VILLAIN_STARTS)
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if not Scenario.ready_in_main(running, 3, 2, "Grizzly Bears") or Scenario.cast_and_resolve(running, "Grizzly Bears") != "":
			return false
		if Scenario.play_until_step(running, 4, MmTurn.Step.PRECOMBAT_MAIN, true) != "":
			return false
		return Scenario.permanents_named(running, running.hero().id, "Plains").size() == 1 \
			and Scenario.card_in_hand(running, running.hero(), "Plains") != -1 \
			and Scenario.card_in_hand(running, running.hero(), "Lay Down Arms") != -1)
	assert_not_null(engine, "No seed gave the needed hands.")
	var bears: int = Scenario.permanent_named(engine, engine.villain().id, "Grizzly Bears")
	var card: int = Scenario.card_in_hand(engine, engine.hero(), "Lay Down Arms")
	assert_false(Scenario.offers_cast(engine, card), "One Plains: the Bears' mana value 2 is too high, so nothing to target.")

	Scenario.play_first_land(engine)
	assert_true(Scenario.offers_cast(engine, card), "Two Plains now.")
	assert_eq(Scenario.cast_and_resolve(engine, "Lay Down Arms", [MmReference.to_object(bears)]), "")

	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Grizzly Bears"), -1)
	assert_eq(Scenario.exiled_by_owner(engine, engine.villain()).size(), 1)
	assert_eq(engine.villain().life, 23, "The exiled creature's controller gains the life.")
	assert_eq(engine.hero().life, 20)


func test_stroke_of_midnight_destroys_a_permanent_and_its_controller_creates_the_human() -> void:
	var stroke: MmCardDefinition = Scenario.free_copy(_card("wilds_of_eldraine", "stroke_of_midnight"))
	var engine: MmEngine = Scenario.hero_main([], [stroke], [Scenario.free_copy(_alpha("grizzly_bears"))])
	assert_not_null(engine, "No seed gave the needed hand.")
	var bears: int = Scenario.permanent_named(engine, engine.villain().id, "Grizzly Bears")

	assert_eq(Scenario.cast_and_resolve(engine, "Stroke of Midnight", [MmReference.to_object(bears)]), "")

	assert_eq(Scenario.names(engine, engine.villain().graveyard), ["Grizzly Bears"])
	var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(tokens.size(), 1, "The Hero, who cast it, creates none.")
	var human: MmGameObject = engine.game_state().object(tokens[0])
	assert_eq(human.controller_id, engine.villain().id, "The destroyed permanent's controller creates it (CR 111.2).")
	assert_eq(human.owner_id, engine.villain().id)
	assert_eq(Scenario.pt(engine, tokens[0]), [1, 1])
	assert_eq(Scenario.now(engine, tokens[0]).subtypes, ["Human"] as Array[String])
	assert_eq(Scenario.now(engine, tokens[0]).colors, [MmCardTypes.CardColor.WHITE] as Array[MmCardTypes.CardColor])


func test_short_sword_is_equipped_for_one_mana_and_gives_its_creature_plus_one_plus_one() -> void:
	var bears: MmCardDefinition = Scenario.free_copy(_alpha("grizzly_bears"))
	var sword: MmCardDefinition = Scenario.free_copy(_card("dominaria", "short_sword"))
	var rock: MmCardDefinition = Scenario.artifact("Rock", [Scenario.tap_for_mana(MmMana.Type.COLORLESS, 1)])
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup([bears, sword, rock], no_cards),
		[bears, sword, rock], no_cards, no_cards, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var creature: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	var equipment: int = Scenario.permanent_named(engine, engine.hero().id, "Short Sword")
	assert_eq(Scenario.pt(engine, creature), [2, 2], "On its own it gives nothing.")

	assert_eq(Scenario.equip_and_resolve(engine, equipment, creature), "")

	assert_eq(Scenario.attached_to(engine, equipment), creature)
	assert_eq(Scenario.pt(engine, creature), [3, 3])
	assert_true(engine.game_state().object(Scenario.permanent_named(engine, engine.hero().id, "Rock")).is_tapped, "Equip {1} was paid.")
	assert_eq(Scenario.activate_index(engine.pending_decision() as PriorityDecision, equipment), -1, "With no mana left it is not offered.")


func test_kemba_attaches_the_equipment_its_controller_targets_to_a_cat_that_enters_and_pumps_it() -> void:
	var kemba: MmCardDefinition = Scenario.free_copy(_card("phyrexia_all_will_be_one", "kemba_kha_enduring"))
	var sword: MmCardDefinition = Scenario.free_copy(_card("dominaria", "short_sword"))
	var lions: MmCardDefinition = Scenario.free_copy(_alpha("savannah_lions"))
	var permanents: Array[MmCardDefinition] = [kemba, sword]
	var hand: Array[MmCardDefinition] = [lions]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(permanents, no_cards, hand),
		permanents, no_cards, hand, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero_id: int = engine.hero().id
	var equipment: int = Scenario.permanent_named(engine, hero_id, "Short Sword")
	assert_eq(Scenario.attached_to(engine, equipment), 0, "Kemba entered before the Sword, with nothing to attach.")

	assert_eq(Scenario.cast_and_resolve(engine, "Savannah Lions"), "")
	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(equipment)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var cat: int = Scenario.permanent_named(engine, hero_id, "Savannah Lions")
	assert_eq(Scenario.attached_to(engine, equipment), cat, "Attached to that creature, with no equip cost paid.")
	assert_eq(Scenario.pt(engine, cat), [4, 3], "+1/+1 from the Sword and +1/+1 from Kemba.")
	assert_eq(Scenario.pt(engine, Scenario.permanent_named(engine, hero_id, kemba.name)), [2, 2], "Kemba is unequipped.")


func test_thorin_attaches_the_chosen_equipment_to_the_chosen_creature_which_deals_damage_equal_to_its_power() -> void:
	# The first card whose reflexive trigger waits on what its ability attached (engine ADR
	# 0088's eighth addendum): the Bears with the Sword and the Claw are a 4/3, and they, not
	# Thorin, deal 4 to the Villain's 4/4, its target chosen once both are attached.
	var thorin: MmCardDefinition = Scenario.free_copy(_card("the_hobbit", "thorin_mountain_king"))
	var permanents: Array[MmCardDefinition] = [Scenario.free_copy(_alpha("grizzly_bears")),
		Scenario.free_copy(_card("dominaria", "short_sword")), Scenario.free_copy(_card("mirrodin_besieged", "viridian_claw"))]
	var villain_permanents: Array[MmCardDefinition] = [Scenario.creature("Ogre", 4, 4)]
	var hand: Array[MmCardDefinition] = [thorin]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(permanents, villain_permanents, hand),
		permanents, villain_permanents, hand, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero_id: int = engine.hero().id
	var bears: int = Scenario.permanent_named(engine, hero_id, "Grizzly Bears")
	var sword: int = Scenario.permanent_named(engine, hero_id, "Short Sword")
	var claw: int = Scenario.permanent_named(engine, hero_id, "Viridian Claw")
	var ogre: int = Scenario.permanent_named(engine, engine.villain().id, "Ogre")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), thorin.name)), "")
	assert_eq(Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.pending_decision() is ChooseTargetsDecision), "")
	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(sword), MmReference.to_object(claw)]), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(bears)), "")
	assert_eq(Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.pending_decision() is ChooseTargetsDecision), "")

	assert_eq([Scenario.attached_to(engine, sword), Scenario.attached_to(engine, claw)], [bears, bears],
		"Both are attached before the damage's target is chosen, with no equip cost paid.")
	assert_eq(Scenario.pt(engine, bears), [4, 3])
	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(ogre)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var dealt: Array[MmEvent] = Scenario.events_of(engine, DamageEvent).filter(func(event: MmEvent) -> bool:
		var damage: DamageEvent = event as DamageEvent
		return damage.recipient.is_object() and damage.recipient.id == ogre)
	assert_eq(dealt.size(), 1)
	assert_eq((dealt[0] as DamageEvent).amount, 4, "The Bears' power with both Equipment.")
	assert_eq((dealt[0] as DamageEvent).source_object_id, bears, "That creature deals it, not Thorin.")
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Ogre"), -1)


func test_nyleas_presence_on_a_forest_draws_a_card_and_lets_the_forest_tap_for_white() -> void:
	var presence: MmCardDefinition = Scenario.free_copy(_card("theros", "nyleas_presence"))
	var dawn: MmCardDefinition = Scenario.instant("Dawn", Scenario.mana_cost(0, [MmMana.Type.WHITE]), [],
		[Scenario.gain_life(1, Scenario.you())])
	var hand: Array[MmCardDefinition] = [_alpha("forest"), presence, dawn]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(no_cards, no_cards, hand),
		no_cards, no_cards, hand, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var in_hand: int = Scenario.card_in_hand(engine, engine.hero(), "Forest")
	assert_eq(engine.submit(Scenario.play_land_index(engine.pending_decision() as PriorityDecision, in_hand)), "")
	var forest: int = Scenario.permanent_named(engine, engine.hero().id, "Forest")
	var hand_before: int = engine.hero().hand.size()

	assert_eq(Scenario.cast_and_resolve(engine, "Nylea's Presence", [MmReference.to_object(forest)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var aura: int = Scenario.permanent_named(engine, engine.hero().id, "Nylea's Presence")
	assert_eq(Scenario.attached_to(engine, aura), forest)
	assert_eq(engine.hero().hand.size(), hand_before, "The Aura left the hand and its trigger drew a card.")
	assert_eq(Scenario.now(engine, forest).subtypes, ["Forest", "Plains", "Island", "Swamp", "Mountain"] as Array[String])
	var life: int = engine.hero().life
	assert_eq(Scenario.cast_and_resolve(engine, "Dawn"), "", "The Forest taps for {W}.")
	assert_eq(engine.hero().life, life + 1)
	assert_true(engine.game_state().object(forest).is_tapped)


func test_adventuring_gear_pumps_the_creature_equipped_as_its_landfall_resolves_and_nothing_while_unattached() -> void:
	var bears: MmCardDefinition = Scenario.free_copy(_alpha("grizzly_bears"))
	var lions: MmCardDefinition = Scenario.free_copy(_alpha("savannah_lions"))
	var gear: MmCardDefinition = Scenario.free_copy(_card("zendikar", "adventuring_gear"))
	var rock: MmCardDefinition = Scenario.artifact("Rock", [Scenario.tap_for_mana(MmMana.Type.COLORLESS, 1)])
	var lands: Array[MmCardDefinition] = [_alpha("forest"), _alpha("plains")]
	var permanents: Array[MmCardDefinition] = [bears, lions, gear, rock]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(permanents, no_cards, lands),
		permanents, no_cards, lands, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	var lion: int = Scenario.permanent_named(engine, engine.hero().id, "Savannah Lions")
	var equipment: int = Scenario.permanent_named(engine, engine.hero().id, "Adventuring Gear")

	var forest: int = Scenario.card_in_hand(engine, engine.hero(), "Forest")
	assert_eq(engine.submit(Scenario.play_land_index(engine.pending_decision() as PriorityDecision, forest)), "")
	assert_eq(Scenario.stacked_abilities(engine).size(), 1, "It triggers while unattached.")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.pt(engine, bear), [2, 2], "Unattached, it pumps nothing.")
	assert_eq(Scenario.pt(engine, lion), [2, 1])

	assert_eq(Scenario.play_until_step(engine, 5, MmTurn.Step.PRECOMBAT_MAIN), "")
	assert_eq(Scenario.equip_and_resolve(engine, equipment, bear), "")
	assert_eq(Scenario.pt(engine, bear), [2, 2], "On its own it gives nothing.")
	var plains: int = Scenario.card_in_hand(engine, engine.hero(), "Plains")
	assert_eq(engine.submit(Scenario.play_land_index(engine.pending_decision() as PriorityDecision, plains)), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.pt(engine, bear), [4, 4])

	assert_eq(Scenario.equip_and_resolve(engine, equipment, lion), "")
	assert_eq(Scenario.pt(engine, bear), [4, 4], "The creature equipped as it resolved keeps it (CR 611.2c).")
	assert_eq(Scenario.pt(engine, lion), [2, 1])

	assert_eq(Scenario.play_until_game_turn(engine, 6), "")
	assert_eq(Scenario.pt(engine, bear), [2, 2], "Until end of turn.")


func test_viridian_claw_gives_the_equipped_creature_plus_one_plus_zero_and_first_strike_and_both_move_with_it() -> void:
	var bears: MmCardDefinition = Scenario.free_copy(_alpha("grizzly_bears"))
	var lions: MmCardDefinition = Scenario.free_copy(_alpha("savannah_lions"))
	var claw: MmCardDefinition = Scenario.free_copy(_card("mirrodin_besieged", "viridian_claw"))
	var rock: MmCardDefinition = Scenario.artifact("Rock", [Scenario.tap_for_mana(MmMana.Type.COLORLESS, 1)])
	var permanents: Array[MmCardDefinition] = [bears, lions, claw, rock]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(permanents, no_cards),
		permanents, no_cards, no_cards, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	var lion: int = Scenario.permanent_named(engine, engine.hero().id, "Savannah Lions")
	var equipment: int = Scenario.permanent_named(engine, engine.hero().id, "Viridian Claw")
	assert_false(Scenario.now(engine, bear).has_ability(FirstStrikeAbility), "Unattached, it gives nothing.")

	assert_eq(Scenario.equip_and_resolve(engine, equipment, bear), "")
	assert_eq(Scenario.pt(engine, bear), [3, 2])
	assert_true(Scenario.now(engine, bear).has_ability(FirstStrikeAbility))

	assert_eq(Scenario.play_until_step(engine, 5, MmTurn.Step.PRECOMBAT_MAIN), "")
	assert_eq(Scenario.equip_and_resolve(engine, equipment, lion), "")
	assert_eq(Scenario.pt(engine, lion), [3, 1])
	assert_true(Scenario.now(engine, lion).has_ability(FirstStrikeAbility))
	assert_eq(Scenario.pt(engine, bear), [2, 2])
	assert_false(Scenario.now(engine, bear).has_ability(FirstStrikeAbility))


func test_armguard_familiar_reconfigured_gives_its_creature_ward_that_counters_an_opponents_unpaid_spell() -> void:
	var bears: MmCardDefinition = Scenario.free_copy(_alpha("grizzly_bears"))
	var familiar: MmCardDefinition = Scenario.free_copy(_card("kamigawa_neon_dynasty", "armguard_familiar"))
	var bird: MmCardDefinition = Scenario.mana_bird("Mana Bird", 4)
	var zap: MmCardDefinition = Scenario.free_shock("Zap", 1)
	var hero_permanents: Array[MmCardDefinition] = [bears, familiar, bird]
	var no_cards: Array[MmCardDefinition] = []
	var villain_hand: Array[MmCardDefinition] = [zap]
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_permanents, no_cards, no_cards, villain_hand),
		hero_permanents, no_cards, no_cards, villain_hand, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	var armguard: int = Scenario.permanent_named(engine, engine.hero().id, "Armguard Familiar")
	assert_false(Scenario.now(engine, bear).has_ability(WardAbility), "Unattached, it gives nothing.")

	assert_eq(Scenario.equip_and_resolve(engine, armguard, bear), "", "Reconfigure {4}, paid by the Mana Bird.")
	assert_eq(Scenario.attached_to(engine, armguard), bear)
	assert_eq(Scenario.pt(engine, bear), [4, 3])
	assert_true(Scenario.now(engine, bear).has_ability(WardAbility))

	assert_eq(Scenario.play_until_step(engine, 4, MmTurn.Step.PRECOMBAT_MAIN), "")
	var spell: int = Scenario.card_in_hand(engine, engine.villain(), "Zap")
	assert_eq(Scenario.cast(engine, spell, [MmReference.to_object(bear)]), "")
	var stack: Array[int] = Scenario.stack_ids(engine)
	assert_eq(stack.size(), 2, "The ward it gave triggers above the Zap.")
	var trigger: MmGameObject = engine.game_state().object(stack[0])
	assert_true(trigger.ability is WardAbility)
	assert_eq(trigger.controller_id, engine.hero().id)

	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(engine.game_state().object(bear).damage_marked, 0, "The Villain cannot pay {2}, so the Zap is countered.")


func test_bronze_guardian_gives_each_other_artifact_you_control_ward_and_has_one_ward_itself() -> void:
	var guardian_card: MmCardDefinition = Scenario.free_copy(_card("commander_2021", "bronze_guardian"))
	var brass_bird: MmCardDefinition = Scenario.creature("Brass Bird", 1, 1)
	brass_bird.card_types = [MmCardTypes.CardType.ARTIFACT, MmCardTypes.CardType.CREATURE]
	var bears: MmCardDefinition = Scenario.free_copy(_alpha("grizzly_bears"))
	var zap: MmCardDefinition = Scenario.free_shock("Zap", 1)
	var hero_permanents: Array[MmCardDefinition] = [guardian_card, brass_bird, bears]
	var no_cards: Array[MmCardDefinition] = []
	var villain_hand: Array[MmCardDefinition] = [zap]
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_permanents, no_cards, no_cards, villain_hand),
		hero_permanents, no_cards, no_cards, villain_hand, 4, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	var guardian: int = Scenario.permanent_named(engine, engine.hero().id, "Bronze Guardian")
	var bird: int = Scenario.permanent_named(engine, engine.hero().id, "Brass Bird")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	assert_eq(Scenario.pt(engine, guardian), [2, 5], "Its power is the two artifacts the Hero controls.")
	assert_true(Scenario.now(engine, bird).has_ability(WardAbility))
	assert_false(Scenario.now(engine, bear).has_ability(WardAbility), "Not an artifact.")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.villain(), "Zap"), [MmReference.to_object(bird)]), "")
	assert_eq(Scenario.stack_ids(engine).size(), 2, "The ward it gave the Brass Bird triggers above the Zap.")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(engine.game_state().object(bird).damage_marked, 0, "The Villain cannot pay {2}, so the Zap is countered.")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.villain(), "Zap"), [MmReference.to_object(guardian)]), "")
	assert_eq(Scenario.stack_ids(engine).size(), 2, "Only its own ward triggers: it is not among the other artifacts.")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(engine.game_state().object(guardian).damage_marked, 0)


func test_dour_port_mage_returning_another_creature_draws_a_card_for_it() -> void:
	var port_mage: MmCardDefinition = Scenario.free_copy(_card("bloomburrow", "dour_port_mage"))
	var bird: MmCardDefinition = Scenario.creature("Blue Bird", 0, 1, [Scenario.tap_for_mana(MmMana.Type.BLUE, 2)])
	var bears: MmCardDefinition = Scenario.free_copy(_alpha("grizzly_bears"))
	var permanents: Array[MmCardDefinition] = [port_mage, bird, bears]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(permanents, no_cards),
		permanents, no_cards, no_cards, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var mage: int = Scenario.permanent_named(engine, engine.hero().id, "Dour Port-Mage")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	var hand_before: int = engine.hero().hand.size()

	assert_eq(Scenario.activate(engine, mage, [MmReference.to_object(bear)]), "", "{1}{U}, {T}, paid by the Blue Bird.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanents_named(engine, engine.hero().id, "Grizzly Bears"), [] as Array[int])
	assert_eq(engine.hero().hand.size(), hand_before + 2, "The Bears, and the card its leaving drew.")


func test_hero_of_the_pride_pumps_its_controllers_creatures_when_their_spell_targets_it() -> void:
	var hero: MmCardDefinition = Scenario.free_copy(_card("theros_beyond_death", "hero_of_the_pride"))
	var bears: MmCardDefinition = Scenario.free_copy(_alpha("grizzly_bears"))
	var lions: MmCardDefinition = Scenario.free_copy(_alpha("savannah_lions"))
	var strike: MmCardDefinition = Scenario.free_copy(_card("khans_of_tarkir", "defiant_strike"))
	var pump: MmCardDefinition = Scenario.pump_spell("Pump", 1, 1)
	var hand: Array[MmCardDefinition] = [strike, pump]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup([hero, bears], [lions], hand),
		[hero, bears], [lions], hand, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	var pride: int = Scenario.permanent_named(engine, engine.hero().id, "Hero of the Pride")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	var lion: int = Scenario.permanent_named(engine, engine.villain().id, "Savannah Lions")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Pump"), [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.stack_ids(engine).size(), 1, "A spell targeting another creature does not trigger it.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Defiant Strike"),
		[MmReference.to_object(pride)]), "")
	assert_eq(Scenario.stack_ids(engine).size(), 2, "The spell and its Heroic trigger.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.pt(engine, pride), [4, 2], "+1/+0 from Heroic and +1/+0 from Defiant Strike.")
	assert_eq(Scenario.pt(engine, bear), [4, 3], "+1/+1 from Pump and +1/+0 from Heroic.")
	assert_eq(Scenario.pt(engine, lion), [2, 1], "Only creatures its controller controls.")

	assert_eq(Scenario.play_until_game_turn(engine, 4), "")
	assert_eq(Scenario.pt(engine, pride), [2, 2], "Until end of turn.")


func test_tethmos_high_priest_returns_a_cheap_creature_card_from_your_graveyard_when_your_spell_targets_it() -> void:
	var priest: MmCardDefinition = Scenario.free_copy(_card("journey_into_nyx", "tethmos_high_priest"))
	var lions: MmCardDefinition = Scenario.free_copy(_alpha("savannah_lions"))
	var bears: MmCardDefinition = Scenario.free_copy(_alpha("grizzly_bears"))
	var strike: MmCardDefinition = Scenario.free_copy(_card("khans_of_tarkir", "defiant_strike"))
	var hand: Array[MmCardDefinition] = [strike, Scenario.free_destroy("Doom"), Scenario.free_destroy("Wreck")]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup([priest, lions], [bears], hand),
		[priest, lions], [bears], hand, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	var hero: MmPlayer = engine.hero()
	assert_eq(Scenario.cast_and_resolve(engine, "Doom",
		[MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Savannah Lions"))]), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Wreck",
		[MmReference.to_object(Scenario.permanent_named(engine, engine.villain().id, "Grizzly Bears"))]), "")
	var dead: int = Scenario.card_in_graveyard(engine, hero, "Savannah Lions")
	var tethmos: int = Scenario.permanent_named(engine, hero.id, "Tethmos High Priest")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, hero, "Defiant Strike"),
		[MmReference.to_object(tethmos)]), "")
	var decision: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_not_null(decision, "The Heroic trigger chooses its target.")
	assert_eq(decision.candidates.size(), 1, "Only the Lions: the Bears are in another player's graveyard.")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(dead)), "")
	assert_eq(Scenario.stack_ids(engine).size(), 2, "The spell and its Heroic trigger.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.permanent_named(engine, hero.id, "Savannah Lions"), -1, "Back on the battlefield.")
	assert_eq(Scenario.card_in_graveyard(engine, hero, "Savannah Lions"), -1)
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Grizzly Bears"), -1, "Not the opponent's card.")


func test_vanguard_of_brimaz_makes_a_vigilant_cat_soldier_when_your_spell_targets_it() -> void:
	var vanguard: MmCardDefinition = Scenario.free_copy(_card("born_of_the_gods", "vanguard_of_brimaz"))
	var strike: MmCardDefinition = Scenario.free_copy(_card("khans_of_tarkir", "defiant_strike"))
	var hand: Array[MmCardDefinition] = [strike]
	var yours: Array[MmCardDefinition] = [vanguard]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(yours, no_cards, hand),
		yours, no_cards, hand, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var brimaz: int = Scenario.permanent_named(engine, engine.hero().id, "Vanguard of Brimaz")
	assert_true(Scenario.now(engine, brimaz).has_ability(VigilanceAbility))

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Defiant Strike"),
		[MmReference.to_object(brimaz)]), "")
	assert_eq(Scenario.stack_ids(engine).size(), 2, "The spell and its Heroic trigger.")
	assert_eq(Scenario.resolve_stack(engine), "")

	var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(tokens.size(), 1)
	assert_eq(Scenario.pt(engine, tokens[0]), [1, 1])
	assert_true(Scenario.now(engine, tokens[0]).has_ability(VigilanceAbility), "The token has its definition's vigilance.")
	assert_eq(Scenario.now(engine, tokens[0]).subtypes, ["Cat", "Soldier"] as Array[String])


func test_brimaz_attacking_makes_a_vigilant_cat_soldier_that_is_attacking_too() -> void:
	var brimaz_card: MmCardDefinition = Scenario.free_copy(_card("born_of_the_gods", "brimaz_king_of_oreskos"))
	var engine: MmEngine = Scenario.combat_ready([brimaz_card], [])
	assert_not_null(engine, "No seed gave the needed hand.")
	var brimaz: int = Scenario.permanent_named(engine, engine.hero().id, brimaz_card.name)
	assert_eq(Scenario.declare_attackers(engine, [brimaz]), "")

	assert_eq(Scenario.resolve_stack(engine), "")

	var state: MmGameState = engine.game_state()
	assert_false(state.object(brimaz).is_tapped, "Vigilance.")
	var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(tokens.size(), 1)
	var cat: int = tokens[0]
	_assert_is_a_white_vigilant_cat_soldier(engine, cat)
	assert_eq(state.object(cat).controller_id, engine.hero().id)
	assert_true(state.combat.is_attacking(cat), "CR 508.4")
	Scenario.pass_until_step(engine, MmTurn.Step.POSTCOMBAT_MAIN)
	assert_eq(engine.villain().life, 16, "Brimaz's 3 and the Cat's 1.")


func test_brimaz_blocking_makes_a_vigilant_cat_soldier_blocking_the_creature_it_blocks() -> void:
	var brimaz_card: MmCardDefinition = Scenario.free_copy(_card("born_of_the_gods", "brimaz_king_of_oreskos"))
	var engine: MmEngine = Scenario.combat_ready([Scenario.creature("Ox", 2, 4)], [brimaz_card])
	assert_not_null(engine, "No seed gave the needed hand.")
	var ox: int = Scenario.permanent_named(engine, engine.hero().id, "Ox")
	var brimaz: int = Scenario.permanent_named(engine, engine.villain().id, brimaz_card.name)
	assert_eq(Scenario.declare_attackers(engine, [ox]), "")
	assert_eq(Scenario.pass_to_blockers(engine), "")
	assert_eq(Scenario.declare_blockers(engine, [[brimaz, ox]]), "")

	assert_eq(Scenario.resolve_stack(engine), "")

	var state: MmGameState = engine.game_state()
	var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(tokens.size(), 1)
	var cat: int = tokens[0]
	_assert_is_a_white_vigilant_cat_soldier(engine, cat)
	assert_eq(state.object(cat).controller_id, engine.villain().id)
	assert_eq(state.combat.attackers_blocked_by(state, cat), [ox], "CR 509.7")
	assert_eq(state.combat.blockers_of(state, ox), [brimaz, cat])
	assert_eq(Scenario.pass_until_step(engine, MmTurn.Step.COMBAT_DAMAGE), "")
	assert_true(engine.pending_decision() is DivideCombatDamageDecision, "CR 510.1c: two creatures block the Ox.")
	assert_eq(engine.submit([1, 1]), "")
	Scenario.pass_until_step(engine, MmTurn.Step.POSTCOMBAT_MAIN)
	assert_eq(Scenario.permanent_named(engine, engine.hero().id, "Ox"), -1, "Brimaz's 3 and the Cat's 1 killed the 2/4 Ox.")


func _assert_is_a_white_vigilant_cat_soldier(engine: MmEngine, token_id: int) -> void:
	var characteristics: MmCharacteristics = Scenario.now(engine, token_id)
	assert_eq([characteristics.power, characteristics.toughness], [1, 1])
	assert_eq(characteristics.colors, [MmCardTypes.CardColor.WHITE] as Array[MmCardTypes.CardColor])
	assert_eq(characteristics.subtypes, ["Cat", "Soldier"] as Array[String])
	assert_true(characteristics.has_ability(VigilanceAbility), "The content token's vigilance.")


func test_frondland_felidar_lets_a_vigilant_creature_you_control_tap_target_creature() -> void:
	var felidar_card: MmCardDefinition = Scenario.free_copy(_card("ikoria_lair_of_behemoths", "frondland_felidar"))
	var watchman: MmCardDefinition = Scenario.creature("Watchman", 1, 1, [VigilanceAbility.new()])
	var yours: Array[MmCardDefinition] = [felidar_card, watchman, Scenario.free_copy(_alpha("grizzly_bears"))]
	var theirs: Array[MmCardDefinition] = [Scenario.free_copy(_alpha("grizzly_bears"))]
	var hand: Array[MmCardDefinition] = [_alpha("forest")]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(yours, theirs, hand),
		yours, theirs, hand, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var felidar: int = Scenario.permanent_named(engine, engine.hero().id, "Frondland Felidar")
	var vigilant: int = Scenario.permanent_named(engine, engine.hero().id, "Watchman")
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	var their_bears: int = Scenario.permanent_named(engine, engine.villain().id, "Grizzly Bears")
	Scenario.play_first_land(engine)
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	assert_eq(Scenario.activate_index(decision, bears), -1, "Without vigilance, the Bears have no such ability.")
	assert_ne(Scenario.activate_index(decision, felidar), -1, "The Felidar has vigilance, so it has the ability too.")
	assert_eq(Scenario.activate(engine, vigilant, [MmReference.to_object(their_bears)]), "")
	assert_true(engine.game_state().object(vigilant).is_tapped, "The {T} is the Watchman's own.")
	assert_false(engine.game_state().object(felidar).is_tapped)
	Scenario.resolve_stack(engine)

	assert_true(engine.game_state().object(their_bears).is_tapped)


func test_felidar_savior_puts_a_counter_on_each_of_up_to_two_other_creatures_its_controller_chooses() -> void:
	var savior: MmCardDefinition = Scenario.free_copy(_card("foundations", "felidar_savior"))
	var hand: Array[MmCardDefinition] = [savior]
	var yours: Array[MmCardDefinition] = [Scenario.free_copy(_alpha("savannah_lions")), Scenario.free_copy(_alpha("grizzly_bears"))]
	var theirs: Array[MmCardDefinition] = [Scenario.free_copy(_alpha("grizzly_bears"))]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(yours, theirs, hand),
		yours, theirs, hand, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var lions: int = Scenario.permanent_named(engine, engine.hero().id, "Savannah Lions")
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Felidar Savior")), "")
	Scenario.pass_priority(engine)
	Scenario.pass_priority(engine)
	var choice: ChooseTargetsDecision = engine.pending_decision() as ChooseTargetsDecision
	assert_not_null(choice, "The enters trigger asks for up to two targets.")
	assert_eq(choice.candidates.size(), 2, "The Lions and the Bears: not the Savior, nor the Villain's Bears.")
	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(lions)]), "", "One of two is enough.")
	assert_eq(Scenario.resolve_stack(engine), "")

	var plus: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
	var felidar: int = Scenario.permanent_named(engine, engine.hero().id, "Felidar Savior")
	assert_eq(Scenario.counters_on(engine, lions, plus), 1)
	assert_eq(Scenario.counters_on(engine, bears, plus), 0, "Not chosen.")
	assert_eq(Scenario.counters_on(engine, felidar, plus), 0)
	assert_true(Scenario.now(engine, felidar).has_ability(LifelinkAbility))


func test_lightshield_parry_pumps_a_creature_when_cast_and_draws_a_card_when_cycled() -> void:
	var parry: MmCardDefinition = _card("aetherdrift", "lightshield_parry")
	var cast: MmEngine = _lightshield_parry_engine(Scenario.free_copy(parry))
	var bear: int = Scenario.permanent_named(cast, cast.hero().id, "Grizzly Bears")

	assert_eq(Scenario.cast_and_resolve(cast, "Lightshield Parry", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.pt(cast, bear), [4, 4])
	assert_eq(Scenario.play_until_game_turn(cast, 4), "")
	assert_eq(Scenario.pt(cast, bear), [2, 2], "Until end of turn.")

	var cycle: MmEngine = _lightshield_parry_engine(parry.duplicate(true) as MmCardDefinition)
	var hero: MmPlayer = cycle.hero()
	var hand_size: int = hero.hand.size()
	var library: int = hero.library.size()
	assert_eq(Scenario.activate(cycle, Scenario.card_in_hand(cycle, hero, "Lightshield Parry")), "",
		"Cycling {2}, paid by the two Elves.")
	assert_eq(Scenario.resolve_stack(cycle), "")
	assert_ne(Scenario.card_in_graveyard(cycle, hero, "Lightshield Parry"), -1, "Discarded to cycle it.")
	assert_eq(hero.hand.size(), hand_size, "One card out, one drawn.")
	assert_eq(hero.library.size(), library - 1)
	assert_eq(Scenario.pt(cycle, Scenario.permanent_named(cycle, hero.id, "Grizzly Bears")), [2, 2],
		"Cycled, its spell does not happen.")


func test_harried_dronesmiths_thopter_has_haste_and_is_sacrificed_as_the_end_step_begins() -> void:
	var smith: MmCardDefinition = Scenario.free_copy(_card("murders_at_karlov_manor", "harried_dronesmith"))
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.combat_ready([smith], no_cards)
	assert_not_null(engine, "No seed gave the needed hand.")
	var thopters: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(thopters.size(), 1, "Made at this turn's beginning of combat; Game Turn 1's is gone.")
	var thopter: int = thopters[0]
	assert_true(Scenario.now(engine, thopter).has_ability(FlyingAbility))
	assert_true((engine.pending_decision() as DeclareAttackersDecision).candidate_ids.has(thopter), "Haste.")

	assert_eq(Scenario.play_until_step(engine, 3, MmTurn.Step.END), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.tokens_on_battlefield(engine), [] as Array[int])
	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Harried Dronesmith"), -1)


func test_twinshot_sniper_channels_from_the_hand_to_deal_2_damage_as_the_discarded_card() -> void:
	var yours: Array[MmCardDefinition] = [
		Scenario.creature("Ember Elf", 1, 1, [Scenario.tap_for_mana(MmMana.Type.RED, 1)]),
		Scenario.creature("Cinder Elf", 1, 1, [Scenario.tap_for_mana(MmMana.Type.RED, 1)])]
	var hand: Array[MmCardDefinition] = [_card("kamigawa_neon_dynasty", "twinshot_sniper")]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(yours, no_cards, hand),
		yours, no_cards, hand, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	var villain_life: int = engine.villain().life

	assert_eq(Scenario.activate(engine, Scenario.card_in_hand(engine, hero, "Twinshot Sniper"),
		[MmReference.to_player(engine.villain().id)]), "", "Channel {1}{R}, paid by the two Elves.")
	assert_ne(Scenario.card_in_graveyard(engine, hero, "Twinshot Sniper"), -1, "Discarded to channel it.")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(engine.villain().life, villain_life - 2, "It deals the damage from the graveyard.")
	assert_eq(Scenario.permanent_named(engine, hero.id, "Twinshot Sniper"), -1, "Never cast.")


func test_reinforced_ronin_attacks_at_once_and_returns_to_hand_at_your_end_step_to_channel() -> void:
	var yours: Array[MmCardDefinition] = [
		Scenario.creature("Ember Elf", 1, 1, [Scenario.tap_for_mana(MmMana.Type.RED, 1)]),
		Scenario.creature("Cinder Elf", 1, 1, [Scenario.tap_for_mana(MmMana.Type.RED, 1)])]
	var hand: Array[MmCardDefinition] = [Scenario.free_copy(_card("kamigawa_neon_dynasty", "reinforced_ronin"))]
	var engine: MmEngine = Scenario.hero_main(yours, hand)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	assert_eq(Scenario.cast_and_resolve(engine, "Reinforced Ronin"), "")
	var ronin: int = Scenario.permanent_named(engine, hero.id, "Reinforced Ronin")
	assert_ne(ronin, -1)
	assert_eq(Scenario.play_until_step(engine, 3, MmTurn.Step.DECLARE_ATTACKERS), "")
	assert_true((engine.pending_decision() as DeclareAttackersDecision).candidate_ids.has(ronin), "Haste.")

	assert_eq(Scenario.play_until_step(engine, 3, MmTurn.Step.END), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.permanent_named(engine, hero.id, "Reinforced Ronin"), -1)
	var in_hand: int = Scenario.card_in_hand(engine, hero, "Reinforced Ronin")
	assert_ne(in_hand, -1, "Returned to its owner's hand.")

	var hand_size: int = hero.hand.size()
	var library: int = hero.library.size()
	assert_eq(Scenario.activate(engine, in_hand), "", "Channel {1}{R}, paid by the two Elves.")
	assert_ne(Scenario.card_in_graveyard(engine, hero, "Reinforced Ronin"), -1, "Discarded to channel it.")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(hero.hand.size(), hand_size, "One card out, one drawn.")
	assert_eq(hero.library.size(), library - 1)


func test_combat_courier_sacrificed_after_its_unearth_is_exiled_and_still_draws() -> void:
	var courier: MmCardDefinition = Scenario.free_copy(_card("the_brothers_war", "combat_courier"))
	var ritual: MmCardDefinition = Scenario.instant("Ritual", Scenario.mana_cost(0), [], [Scenario.add_mana(MmMana.Type.BLUE, 5)])
	var engine: MmEngine = Scenario.hero_main([courier], [ritual])
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	assert_eq(Scenario.cast_and_resolve(engine, "Ritual"), "")
	var hand_before: int = hero.hand.size()

	assert_eq(Scenario.activate(engine, Scenario.permanent_named(engine, hero.id, "Combat Courier")), "", "{2}, sacrificed.")
	assert_eq(Scenario.resolve_stack(engine), "")
	var dead: int = Scenario.card_in_graveyard(engine, hero, "Combat Courier")
	assert_ne(dead, -1)
	assert_eq(Scenario.activate(engine, dead), "", "Unearth {U}.")
	assert_eq(Scenario.resolve_stack(engine), "")
	var unearthed: int = Scenario.permanent_named(engine, hero.id, "Combat Courier")
	assert_ne(unearthed, -1)
	assert_eq(Scenario.activate(engine, unearthed), "", "{2} again, sacrificed again.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_exile(engine, hero, "Combat Courier"), -1, "Exiled instead of put into the graveyard.")
	assert_eq(Scenario.card_in_graveyard(engine, hero, "Combat Courier"), -1)
	assert_eq(hero.hand.size(), hand_before + 2, "Each sacrifice drew a card.")


func test_crumbling_necropolis_enters_tapped_and_later_taps_for_each_of_its_three_colors() -> void:
	var necropolis: MmCardDefinition = _card("shards_of_alara", "crumbling_necropolis")
	var engine: MmEngine = MmEngine.start(Scenario.setup_with(Scenario.copies(necropolis, 40), Scenario.copies(Scenario.vanilla("Card"), 40)))
	assert_eq(Scenario.play_until_step(engine, 1, MmTurn.Step.PRECOMBAT_MAIN), "")

	var played: int = Scenario.play_first_land(engine)

	assert_ne(played, -1)
	assert_true(engine.game_state().object(played).is_tapped, "This land enters tapped.")
	assert_eq(Scenario.play_until_step(engine, 3, MmTurn.Step.PRECOMBAT_MAIN), "")
	assert_false(engine.game_state().object(played).is_tapped, "Untapped in the Hero's next untap step.")
	var actions: Array[MmAction] = (engine.pending_decision() as PriorityDecision).actions
	assert_eq(Scenario.colors_offered(actions, played), [MmMana.Type.BLUE, MmMana.Type.BLACK, MmMana.Type.RED])
	assert_eq(Scenario.activate_for(engine, played, MmMana.Type.BLACK), "")
	assert_eq(engine.hero().mana_pool()[0].type, MmMana.Type.BLACK)


func test_nephalia_smuggler_exiles_another_creature_you_control_and_returns_it_as_a_new_object() -> void:
	var smuggler: MmCardDefinition = Scenario.free_copy(_card("avacyn_restored", "nephalia_smuggler"))
	var bear: MmCardDefinition = Scenario.creature("Bear", 2, 2)
	var creatures: Array[MmCardDefinition] = [smuggler, bear]
	var extras: Array[MmCardDefinition] = [Scenario.free_land_fetch()]
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(creatures, no_cards, [extras[0], Scenario.basic_land("Island")])
	var engine: MmEngine = Scenario.permanents_ready_with(setup, creatures, no_cards, extras, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed board.")
	if engine == null:
		return
	assert_eq(Scenario.fetch_lands(engine, ["Island", "Island", "Island", "Island"]), "")
	var hero: int = engine.hero().id
	var smuggler_id: int = Scenario.permanent_named(engine, hero, "Nephalia Smuggler")
	var bear_id: int = Scenario.permanent_named(engine, hero, "Bear")
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	assert_eq(engine.submit(Scenario.activate_index(decision, smuggler_id)), "")
	var choosing: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_not_null(choosing)
	assert_false(choosing.candidates.any(func(candidate: MmReference) -> bool:
		return candidate.equals(MmReference.to_object(smuggler_id))), "Another target creature.")

	assert_eq(Scenario.choose_target(engine, MmReference.to_object(bear_id)), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var returned: int = Scenario.permanent_named(engine, hero, "Bear")
	assert_ne(returned, -1, "The Bear came back.")
	assert_ne(returned, bear_id, "ADR 0008: a new object.")
	assert_eq(engine.game_state().object(returned).controller_id, hero)
	assert_eq(engine.game_state().exile.size(), 0)
	assert_true(engine.game_state().object(smuggler_id).is_tapped, "{T} was paid.")


func test_wood_elves_may_pay_for_the_temple_garden_they_find() -> void:
	var elves: MmCardDefinition = Scenario.free_copy(_card("portal", "wood_elves"))
	var garden: MmCardDefinition = _card("ravnica_city_of_guilds", "temple_garden")
	var hand: Array[MmCardDefinition] = [elves]
	var deck: Array[MmCardDefinition] = [elves, garden]
	var none: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(none, none, deck)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, none, none, hand, none, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	if engine == null:
		return
	var hero: MmPlayer = engine.hero()
	assert_eq(Scenario.cast_to_search(engine, "Wood Elves"), "")
	var search: ChooseCardsInLibraryDecision = engine.pending_decision() as ChooseCardsInLibraryDecision

	assert_eq(engine.submit([search.candidate_ids[0]]), "")
	assert_true(engine.pending_decision() is ChooseYesOrNoDecision, "As this land enters, you may pay 2 life.")
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")

	assert_false(engine.game_state().object(Scenario.permanent_named(engine, hero.id, "Temple Garden")).is_tapped)
	assert_eq(hero.life, 18)


func test_nephalia_smuggler_keeps_a_stolen_creature_for_good() -> void:
	# "... then return that card to the battlefield under your control" (CR 110.2).
	var smuggler: MmCardDefinition = Scenario.free_copy(_card("avacyn_restored", "nephalia_smuggler"))
	var heros: Array[MmCardDefinition] = [smuggler]
	var villains: Array[MmCardDefinition] = [Scenario.creature("Ogre", 3, 3)]
	var hand: Array[MmCardDefinition] = [Scenario.free_land_fetch(), Scenario.flayer(), Scenario.free_bounce("Bounce")]
	var no_cards: Array[MmCardDefinition] = []
	var filler: Array[MmCardDefinition] = hand.duplicate()
	filler.append(Scenario.basic_land("Island"))
	var setup: MmEncounterSetup = Scenario.combat_setup(heros, villains, filler)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, heros, villains, hand, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed board.")
	if engine == null:
		return
	assert_eq(Scenario.fetch_lands(engine, ["Island", "Island", "Island", "Island"]), "")
	var hero: int = engine.hero().id
	assert_eq(Scenario.cast_and_resolve(engine, "Flayer"), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(Scenario.permanent_named(engine, engine.villain().id, "Ogre"))), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	var stolen: int = Scenario.permanent_named(engine, hero, "Ogre")
	assert_ne(stolen, -1)

	var smuggler_id: int = Scenario.permanent_named(engine, hero, "Nephalia Smuggler")
	assert_eq(engine.submit(Scenario.activate_index(engine.pending_decision() as PriorityDecision, smuggler_id)), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(stolen)), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	var flayer: int = Scenario.permanent_named(engine, hero, "Flayer")
	assert_eq(Scenario.cast_and_resolve(engine, "Bounce", [MmReference.to_object(flayer)]), "")

	var returned: int = Scenario.permanent_named(engine, hero, "Ogre")
	assert_ne(returned, -1, "Still the Hero's, with the Flayer gone.")
	assert_ne(returned, stolen, "ADR 0008: a new object.")


func test_destiny_spinner_makes_a_land_an_x_x_elemental_with_x_fixed_as_it_resolves() -> void:
	# CR 611.2c, 205.1b: X is the number of enchantments the Hero controls as it resolves, and
	# the land keeps being a land.
	var spinner: MmCardDefinition = Scenario.free_copy(_card("theros_beyond_death", "destiny_spinner"))
	var charm: MmCardDefinition = Scenario.enchantment("Charm", [])
	var creatures: Array[MmCardDefinition] = [spinner, charm]
	var extras: Array[MmCardDefinition] = [Scenario.free_land_fetch(), Scenario.enchantment("Late Charm", [])]
	var no_cards: Array[MmCardDefinition] = []
	var in_deck: Array[MmCardDefinition] = extras.duplicate()
	in_deck.append(_alpha("forest"))
	var setup: MmEncounterSetup = Scenario.combat_setup(creatures, no_cards, in_deck)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, creatures, no_cards, extras, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed board.")
	if engine == null:
		return
	assert_eq(Scenario.fetch_lands(engine, ["Forest", "Forest", "Forest", "Forest", "Forest"]), "")
	var hero: int = engine.hero().id
	var forest: int = Scenario.permanents_named(engine, hero, "Forest")[0]

	assert_eq(engine.submit(Scenario.activate_index(engine.pending_decision() as PriorityDecision,
		Scenario.permanent_named(engine, hero, "Destiny Spinner"))), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(forest)), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Late Charm"), "")

	var now: MmCharacteristics = engine.game_state().characteristics_of(engine.game_state().object(forest))
	assert_true(now.has_card_type(MmCardTypes.CardType.CREATURE))
	assert_true(now.has_card_type(MmCardTypes.CardType.LAND), "It's still a land.")
	assert_true(now.has_subtype("Elemental"))
	assert_true(now.has_subtype("Forest"))
	assert_eq([now.power, now.toughness], [2, 2], "The Spinner and the Charm, not the Late Charm.")
	assert_true(now.has_ability(TrampleAbility))
	assert_true(now.has_ability(HasteAbility))
	assert_eq(Scenario.play_until_step(engine, 4, MmTurn.Step.UPKEEP), "")
	assert_false(engine.game_state().characteristics_of(engine.game_state().object(forest)).has_card_type(
		MmCardTypes.CardType.CREATURE), "Until end of turn.")


func test_topiary_panther_landcycles_for_a_forest_paid_by_two_forests() -> void:
	var panther: MmCardDefinition = _card("murders_at_karlov_manor", "topiary_panther")
	var cards: Array[MmCardDefinition] = Scenario.deck_of(_alpha("forest"), 20, panther, 20)
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(cards, Scenario.copies(Scenario.vanilla("Card"), 40)),
		func(running: MmEngine) -> bool: return Scenario.ready_in_main(running, 3, 2, "Topiary Panther"))
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	var hand_size: int = hero.hand.size()
	var library: int = hero.library.size()

	assert_eq(Scenario.activate(engine, Scenario.card_in_hand(engine, hero, "Topiary Panther")), "",
		"Basic landcycling {1}{G}, paid by the two Forests.")
	assert_eq(Scenario.pass_to_search(engine), "")
	var search: ChooseCardsInLibraryDecision = engine.pending_decision() as ChooseCardsInLibraryDecision
	assert_gt(search.candidate_ids.size(), 0)
	for id: int in search.candidate_ids:
		assert_eq(engine.game_state().characteristics_of(engine.game_state().object(id)).name, "Forest")
	assert_eq(engine.submit([search.candidate_ids[0]]), "")

	assert_ne(Scenario.card_in_graveyard(engine, hero, "Topiary Panther"), -1, "Discarded to landcycle it.")
	for forest: int in Scenario.permanents_named(engine, hero.id, "Forest"):
		assert_true(engine.game_state().object(forest).is_tapped)
	assert_eq(hero.hand.size(), hand_size, "One card out, one Forest found.")
	assert_eq(hero.library.size(), library - 1)
	assert_ne(Scenario.card_in_hand(engine, hero, "Forest"), -1)


func test_pride_sovereign_exerted_with_one_other_cat_makes_two_lifelink_cats_and_becomes_five_five() -> void:
	var housecat: MmCardDefinition = Scenario.creature("Housecat", 1, 1)
	housecat.subtypes = ["Cat"] as Array[String]
	var yours: Array[MmCardDefinition] = [Scenario.free_copy(_card("hour_of_devastation", "pride_sovereign")),
		housecat, Scenario.elf()]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(yours, no_cards),
		yours, no_cards, no_cards, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var sovereign: int = Scenario.permanent_named(engine, engine.hero().id, "Pride Sovereign")
	assert_eq(Scenario.pt(engine, sovereign), [3, 3], "+1/+1 for the Housecat, not for itself.")

	assert_eq(Scenario.activate(engine, sovereign), "", "{W} paid by the Elf.")
	assert_eq(Scenario.resolve_stack(engine), "")

	var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(tokens.size(), 2)
	for token: int in tokens:
		assert_eq(Scenario.pt(engine, token), [1, 1])
		assert_eq(Scenario.now(engine, token).subtypes, ["Cat"] as Array[String])
		assert_true(Scenario.now(engine, token).has_ability(LifelinkAbility))
	assert_eq(Scenario.pt(engine, sovereign), [5, 5], "Three other Cats now.")
	var exerted: MmGameObject = engine.game_state().object(sovereign)
	assert_true(exerted.is_tapped)
	assert_eq(exerted.exerted_by_player_id, engine.hero().id)


func test_exemplar_of_light_grows_as_life_is_gained_and_draws_from_its_own_counter_once_each_turn() -> void:
	# Its controller puts its counter on it, so its own "Whenever you put" triggers (CR 122.6).
	var yours: Array[MmCardDefinition] = [Scenario.free_copy(_card("foundations", "exemplar_of_light"))]
	var hand: Array[MmCardDefinition] = [Scenario.instant("Salve", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())]),
		Scenario.instant("Balm", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(yours, no_cards, hand),
		yours, no_cards, hand, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var exemplar: int = Scenario.permanent_named(engine, engine.hero().id, "Exemplar of Light")
	var hand_before: int = engine.hero().hand.size()

	assert_eq(Scenario.cast_and_resolve(engine, "Salve"), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(engine.hero().hand.size(), hand_before, "Salve left the hand, and a card was drawn.")
	assert_eq(Scenario.cast_and_resolve(engine, "Balm"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, exemplar, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 2, "One for each life gain.")
	assert_eq(engine.hero().hand.size(), hand_before - 1, "Balm left the hand; it draws only once each turn.")


func test_guiding_hydra_enters_with_x_counters_and_spreads_one_at_the_beginning_of_combat() -> void:
	# Engine ADR 0076: {X}{W}, a 1/0 that enters with X +1/+1 counters.
	var hydra: MmCardDefinition = load("res://content/cards/reality_fracture/guiding_hydra.card") as MmCardDefinition
	var hero: Array[MmCardDefinition] = [Scenario.mana_bird(), Scenario.mana_bird("Second Bird")]
	var hand: Array[MmCardDefinition] = [hydra]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero, no_cards, hand), hero, no_cards, hand,
		no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")

	assert_eq(Scenario.cast_with_x(engine, Scenario.card_in_hand(engine, engine.hero(), "Guiding Hydra"), 3), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	var id: int = Scenario.permanent_named(engine, engine.hero().id, "Guiding Hydra")
	assert_eq(Scenario.pt(engine, id), [4, 3], "1/0 with three +1/+1 counters.")
	var bird: int = Scenario.permanent_named(engine, engine.hero().id, "Second Bird")
	assert_eq(Scenario.pass_until_step(engine, MmTurn.Step.BEGINNING_OF_COMBAT), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	Scenario.resolve_stack(engine)

	assert_eq(Scenario.pt(engine, id), [3, 2])
	assert_eq(Scenario.counters_on(engine, bird, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 1)


func test_wildwood_scourge_grows_once_for_each_other_non_hydra_creature_given_counters() -> void:
	# {X}{G}, a 0/0 Hydra that enters with X +1/+1 counters. Counters put on another non-Hydra
	# creature you control, or that one enters with (CR 122.6), grow it by one, however many
	# are put; its own counter, and a Hydra's, do not.
	const PLUS: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
	var scourge: MmCardDefinition = _card("core_set_2021", "wildwood_scourge")
	var elf: MmCardDefinition = Scenario.creature("Green Bird", 0, 1, [Scenario.tap_for_mana(MmMana.Type.GREEN, 3)])
	var pump: ActivatedAbility = Scenario.activated(Scenario.mana_cost(0), [],
		[Scenario.put_counters(PLUS, 2, Scenario.each(Scenario.creature_you_control()))])
	var bear: MmCardDefinition = Scenario.creature("Bear", 2, 2, [pump])
	var grower: MmCardDefinition = Scenario.creature("Grower", 0, 0, [Scenario.enters_with_counters(Scenario.constant(2))])
	var pup: MmCardDefinition = Scenario.creature("Pup", 0, 0, [Scenario.enters_with_counters(Scenario.constant(1))])
	pup.subtypes = ["Hydra"]
	var hero: Array[MmCardDefinition] = [elf, bear]
	var hand: Array[MmCardDefinition] = [scourge, grower, pup]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero, no_cards, hand), hero, no_cards, hand,
		no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast_with_x(engine, Scenario.card_in_hand(engine, engine.hero(), "Wildwood Scourge"), 2), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	var id: int = Scenario.permanent_named(engine, engine.hero().id, "Wildwood Scourge")
	assert_eq(Scenario.counters_on(engine, id, PLUS), 2)

	assert_eq(Scenario.cast_and_resolve(engine, "Grower"), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.counters_on(engine, id, PLUS), 3, "Grower entered with two: one trigger.")
	assert_eq(Scenario.cast_and_resolve(engine, "Pup"), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.counters_on(engine, id, PLUS), 3, "A Hydra does not count.")

	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	var bear_id: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var activate: int = -1
	for index: int in decision.actions.size():
		var action: ActivateAbilityAction = decision.actions[index] as ActivateAbilityAction
		if action != null and action.object_id == bear_id:
			activate = index
	assert_eq(engine.submit(activate), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, id, PLUS), 8, "Two of its own, and one each for Green Bird, Bear and Grower.")


func test_ingenious_prodigy_trades_a_counter_for_a_card_at_upkeep_only_while_it_has_one() -> void:
	# {X}{U}: a 0/1 with skulk that enters with X +1/+1 counters. Its upkeep trigger has an
	# intervening "if" (CR 603.4), so with no counter left it does not trigger at all.
	var prodigy: MmCardDefinition = _card("wilds_of_eldraine", "ingenious_prodigy")
	var bird: Array[MmCardDefinition] = [Scenario.creature("Blue Bird", 0, 1, [Scenario.tap_for_mana(MmMana.Type.BLUE, 3)])]
	var hand: Array[MmCardDefinition] = [prodigy]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(bird, no_cards, hand), bird, no_cards, hand,
		no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast_with_x(engine, Scenario.card_in_hand(engine, engine.hero(), "Ingenious Prodigy"), 1), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	var id: int = Scenario.permanent_named(engine, engine.hero().id, "Ingenious Prodigy")
	assert_eq(Scenario.pt(engine, id), [1, 2], "0/1 with one +1/+1 counter.")
	assert_true(Scenario.now(engine, id).has_ability(SkulkAbility))

	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.game_state().game_turn, 5)
	assert_eq(engine.game_state().step, MmTurn.Step.UPKEEP)
	var cards_in_hand: int = engine.hero().hand.size()
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().hand.size(), cards_in_hand + 1, "It drew a card.")
	assert_eq(Scenario.counters_on(engine, id, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 0)
	assert_eq(Scenario.play_until_step(engine, 7, MmTurn.Step.DRAW), "")
	var triggers: int = 0
	for event: MmEvent in Scenario.events_of(engine, AbilityTriggeredEvent):
		if (event as AbilityTriggeredEvent).pending.source_name == "Ingenious Prodigy":
			triggers += 1
	assert_eq(triggers, 1, "No counter on it at the next upkeep, so no trigger.")


func test_the_clue_token_is_a_colorless_clue_artifact_that_sacrifices_itself_for_a_card() -> void:
	# CR 111.10f.
	var clue: MmCardDefinition = load("res://content/tokens/clue.card") as MmCardDefinition
	var printed: MmCharacteristics = MmCharacteristics.printed(clue)
	assert_eq(printed.name, "Clue Token", "CR 111.4.")
	assert_eq(printed.card_types, [MmCardTypes.CardType.ARTIFACT] as Array[MmCardTypes.CardType])
	assert_eq(printed.subtypes, ["Clue"] as Array[String])
	assert_eq(printed.colors, [] as Array[MmCardTypes.CardColor])
	var bird: Array[MmCardDefinition] = [Scenario.mana_bird()]
	var hoard: Array[MmCardDefinition] = [Scenario.free_tokens("Hoard", clue)]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(bird, no_cards, hoard),
		bird, no_cards, hoard, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast_and_resolve(engine, "Hoard"), "")
	var made: int = Scenario.tokens_on_battlefield(engine)[0]
	var hand: int = engine.hero().hand.size()

	assert_eq(Scenario.activate(engine, made), "")
	assert_eq(Scenario.auto_pay(engine), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().hand.size(), hand + 1, "It drew a card.")
	assert_eq(Scenario.tokens_on_battlefield(engine), [] as Array[int], "Sacrificed, then gone (CR 111.7).")


func test_the_blood_token_is_a_colorless_blood_artifact_that_discards_and_sacrifices_itself_for_a_card() -> void:
	# CR 111.10g, engine ADR 0072's addendum.
	var blood: MmCardDefinition = load("res://content/tokens/blood.card") as MmCardDefinition
	var printed: MmCharacteristics = MmCharacteristics.printed(blood)
	assert_eq(printed.name, "Blood Token", "CR 111.4.")
	assert_eq(printed.card_types, [MmCardTypes.CardType.ARTIFACT] as Array[MmCardTypes.CardType])
	assert_eq(printed.subtypes, ["Blood"] as Array[String])
	assert_eq(printed.colors, [] as Array[MmCardTypes.CardColor])
	var bird: Array[MmCardDefinition] = [Scenario.mana_bird()]
	var vial: Array[MmCardDefinition] = [Scenario.free_tokens("Vial", blood)]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(bird, no_cards, vial),
		bird, no_cards, vial, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast_and_resolve(engine, "Vial"), "")
	var made: int = Scenario.tokens_on_battlefield(engine)[0]
	var hand: int = engine.hero().hand.size()
	var graveyard: int = engine.hero().graveyard.size()
	assert_gt(hand, 1, "A card to discard, and a choice of which.")

	assert_eq(engine.submit(Scenario.activate_index(engine.pending_decision() as PriorityDecision, made)), "")
	var discard: ChooseCardsToDiscardDecision = engine.pending_decision() as ChooseCardsToDiscardDecision
	assert_not_null(discard, "Discard a card is part of its cost.")
	assert_eq(engine.submit(discard.candidate_ids.slice(0, 1)), "")
	assert_eq(Scenario.auto_pay(engine), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().hand.size(), hand, "One discarded, one drawn.")
	assert_eq(engine.hero().graveyard.size(), graveyard + 1, "The discarded card; the token ceased to exist.")
	assert_eq(Scenario.tokens_on_battlefield(engine), [] as Array[int], "Sacrificed, then gone (CR 111.7).")


func test_the_map_token_is_a_colorless_map_artifact_that_sacrifices_itself_to_have_a_creature_explore() -> void:
	# CR 111.10, 701.44a, engine ADR 0090. Autoplay keeps a nonland card an explore reveals.
	var map: MmCardDefinition = load("res://content/tokens/map.card") as MmCardDefinition
	var printed: MmCharacteristics = MmCharacteristics.printed(map)
	assert_eq(printed.name, "Map Token", "CR 111.4.")
	assert_eq(printed.card_types, [MmCardTypes.CardType.ARTIFACT] as Array[MmCardTypes.CardType])
	assert_eq(printed.subtypes, ["Map"] as Array[String])
	assert_eq(printed.colors, [] as Array[MmCardTypes.CardColor])
	var bird: Array[MmCardDefinition] = [Scenario.mana_bird()]
	var charter: Array[MmCardDefinition] = [Scenario.free_tokens("Charter", map)]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(bird, no_cards, charter),
		bird, no_cards, charter, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast_and_resolve(engine, "Charter"), "")
	var made: int = Scenario.tokens_on_battlefield(engine)[0]
	var bird_id: int = Scenario.permanent_named(engine, engine.hero().id, "Mana Bird")
	var top_is_land: bool = engine.game_state().characteristics_of(engine.hero().library.top()).has_card_type(
		MmCardTypes.CardType.LAND)

	assert_eq(Scenario.activate(engine, made, [MmReference.to_object(bird_id)]), "")
	Scenario.resolve_stack(engine)

	assert_eq(Scenario.counters_on(engine, bird_id, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 0 if top_is_land else 1)
	assert_eq(Scenario.tokens_on_battlefield(engine), [] as Array[int], "Sacrificed, then gone (CR 111.7).")


func test_brackish_blunder_creates_a_map_only_when_the_creature_it_returned_was_tapped() -> void:
	# CR 608.2h: "if it was tapped" reads the creature as it last was on the battlefield,
	# not the new object in its owner's hand.
	for was_tapped: bool in [true, false]:
		var lions: Array[MmCardDefinition] = [Scenario.free_copy(_alpha("savannah_lions"))]
		var extras: Array[MmCardDefinition] = [Scenario.free_copy(_card("the_lost_caverns_of_ixalan", "brackish_blunder")),
			Scenario.free_tap("Snare")]
		var no_cards: Array[MmCardDefinition] = []
		var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(lions, no_cards, extras),
			lions, no_cards, extras, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
		assert_not_null(engine, "No seed gave the needed hand.")
		var hero: MmPlayer = engine.hero()
		var target: Array[MmReference] = [MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Savannah Lions"))]
		if was_tapped:
			assert_eq(Scenario.cast_and_resolve(engine, "Snare", target), "")

		assert_eq(Scenario.cast_and_resolve(engine, "Brackish Blunder", target), "")
		Scenario.resolve_stack(engine)

		assert_eq(Scenario.permanent_named(engine, hero.id, "Savannah Lions"), -1)
		assert_ne(Scenario.card_in_hand(engine, hero, "Savannah Lions"), -1, "Returned to its owner's hand.")
		var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
		assert_eq(tokens.size(), 1 if was_tapped else 0, "A Map only for a creature that was tapped.")
		if was_tapped and tokens.size() == 1:
			assert_eq(engine.game_state().characteristics_of(engine.game_state().object(tokens[0])).name, "Map Token")
			assert_eq(engine.game_state().object(tokens[0]).controller_id, hero.id)


func test_the_treasure_token_is_a_colorless_treasure_artifact_that_sacrifices_itself_for_one_mana_of_any_color() -> void:
	# CR 111.10a, engine ADR 0072.
	var treasure: MmCardDefinition = load("res://content/tokens/treasure.card") as MmCardDefinition
	var printed: MmCharacteristics = MmCharacteristics.printed(treasure)
	assert_eq(printed.name, "Treasure Token", "CR 111.4.")
	assert_eq(printed.card_types, [MmCardTypes.CardType.ARTIFACT] as Array[MmCardTypes.CardType])
	assert_eq(printed.subtypes, ["Treasure"] as Array[String])
	assert_eq(printed.colors, [] as Array[MmCardTypes.CardColor])
	var hoard: Array[MmCardDefinition] = [Scenario.free_tokens("Hoard", treasure)]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(no_cards, no_cards, hoard),
		no_cards, no_cards, hoard, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast_and_resolve(engine, "Hoard"), "")
	var made: int = Scenario.tokens_on_battlefield(engine)[0]
	var actions: Array[MmAction] = (engine.pending_decision() as PriorityDecision).actions
	assert_eq(Scenario.colors_offered(actions, made), [0, 1, 2, 3, 4] as Array[int], "One action for each color, WUBRG.")

	assert_eq(Scenario.activate_for(engine, made, MmMana.Type.BLUE), "")

	assert_eq(engine.hero().mana_pool().size(), 1)
	assert_eq(engine.hero().mana_pool()[0].type, MmMana.Type.BLUE)
	assert_eq(Scenario.tokens_on_battlefield(engine), [] as Array[int], "Sacrificed, then gone (CR 111.7).")
	assert_eq(Scenario.last_reason_into(engine, MmZone.Kind.GRAVEYARD), ZoneChangeEvent.Reason.SACRIFICE)


func test_jewel_thief_entering_makes_its_controller_a_treasure_whose_white_pays_for_savannah_lions() -> void:
	var thief: MmCardDefinition = Scenario.free_copy(_card("streets_of_new_capenna", "jewel_thief"))
	var held: Array[MmCardDefinition] = [thief, _alpha("savannah_lions")]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(no_cards, no_cards, held),
		no_cards, no_cards, held, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast_and_resolve(engine, thief.name), "")
	assert_eq(Scenario.resolve_stack(engine), "", "Its enters trigger resolves.")

	var made: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(made.size(), 1)
	assert_eq(engine.game_state().object(made[0]).controller_id, engine.hero().id, "CR 111.2.")
	assert_eq(Scenario.now(engine, made[0]).subtypes, ["Treasure"] as Array[String])
	var lions: int = Scenario.card_in_hand(engine, engine.hero(), "Savannah Lions")
	var cast: int = Scenario.cast_index(engine.pending_decision() as PriorityDecision, lions)
	assert_ne(cast, -1, "No land, but the Treasure can pay {W}.")
	assert_eq(engine.submit(cast), "")
	assert_eq(Scenario.pay_for(engine, made[0], MmMana.Type.WHITE), "")

	assert_eq(Scenario.names(engine, engine.game_state().stack), ["Savannah Lions"] as Array[String], "Paid in full, so cast.")
	assert_eq(Scenario.tokens_on_battlefield(engine), [] as Array[int], "Sacrificed to pay.")


func test_black_lotus_sacrifices_itself_for_three_red_that_pay_for_hurloon_minotaur() -> void:
	# "Add three mana of any one color": one activation, one color, three mana (CR 106.1a, ADR 0072).
	var lotus: MmCardDefinition = _alpha("black_lotus")
	var held: Array[MmCardDefinition] = [_alpha("hurloon_minotaur")]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup([lotus], no_cards, held),
		[lotus], no_cards, held, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var lotus_id: int = Scenario.permanent_named(engine, engine.hero().id, "Black Lotus")
	var minotaur: int = Scenario.card_in_hand(engine, engine.hero(), "Hurloon Minotaur")
	var cast: int = Scenario.cast_index(engine.pending_decision() as PriorityDecision, minotaur)
	assert_ne(cast, -1, "No land, but the Lotus can pay {1}{R}{R}.")
	assert_eq(engine.submit(cast), "")

	assert_eq(Scenario.pay_for(engine, lotus_id, MmMana.Type.RED), "")
	assert_eq(Scenario.auto_pay(engine), "", "What is left is paid from the pool.")

	assert_eq(Scenario.names(engine, engine.game_state().stack), ["Hurloon Minotaur"] as Array[String], "Paid in full.")
	assert_eq(engine.hero().mana_pool().size(), 0, "All three were spent.")
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Black Lotus"), -1, "Sacrificed to pay.")


func test_replication_specialist_pays_to_copy_the_nontoken_artifact_that_entered() -> void:
	# CR 603.5, 707.2: "you may pay {1}{U}. If you do, create a token that's a copy of that
	# artifact." The copy is a token, so it triggers nothing more.
	var mer: MmCardDefinition = Scenario.creature("Mer", 1, 1, [Scenario.tap_for_mana(MmMana.Type.BLUE, 1)])
	var hero_cards: Array[MmCardDefinition] = [Scenario.free_copy(_card("kamigawa_neon_dynasty", "replication_specialist")),
		mer, mer.duplicate_deep()]
	var held: Array[MmCardDefinition] = [Scenario.artifact("Lamp", [])]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_cards, no_cards, held),
		hero_cards, no_cards, held, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Lamp")), "")
	assert_eq(Scenario.pass_to_pay_or_not(engine), "")
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var made: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(made.size(), 1)
	assert_eq(Scenario.now(engine, made[0]).name, "Lamp")
	assert_eq(Scenario.permanents_named(engine, engine.hero().id, "Lamp").size(), 2)
	assert_false(engine.pending_decision() is ChooseYesOrNoDecision, "A token entering is no nontoken artifact.")


func test_oltec_matterweaver_makes_a_gnome_then_copies_a_treasure() -> void:
	# Engine ADR 0046: with no artifact token to copy, the copy mode can't be chosen and the
	# Gnome is made without asking. Then the Gnome and the Treasure may each be copied (CR 707.2).
	var weavers: Array[MmCardDefinition] = [Scenario.free_copy(_card("the_big_score", "oltec_matterweaver"))]
	var treasure: MmCardDefinition = load("res://content/tokens/treasure.card") as MmCardDefinition
	var held: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2), Scenario.creature("Ox", 2, 4),
		Scenario.free_tokens("Hoard", treasure)]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(weavers, no_cards, held),
		weavers, no_cards, held, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, hero, "Bear")), "")
	assert_false(engine.pending_decision() is ChooseModeDecision, "Only the Gnome could be chosen.")
	assert_eq(Scenario.resolve_stack(engine), "")
	var gnomes: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(gnomes.size(), 1)
	var gnome: MmCharacteristics = Scenario.now(engine, gnomes[0])
	assert_eq(gnome.name, "Gnome Token", "CR 111.4.")
	assert_eq(gnome.card_types, [MmCardTypes.CardType.ARTIFACT, MmCardTypes.CardType.CREATURE] as Array[MmCardTypes.CardType])
	assert_eq(gnome.colors, [] as Array[MmCardTypes.CardColor])
	assert_eq([gnome.power, gnome.toughness], [1, 1])
	assert_eq(Scenario.cast_and_resolve(engine, "Hoard"), "")
	var hoarded: int = Scenario.tokens_on_battlefield(engine)[1]

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, hero, "Ox")), "")
	var modes: ChooseModeDecision = engine.pending_decision() as ChooseModeDecision
	assert_not_null(modes, "Now there are artifact tokens to copy.")
	assert_eq(modes.mode_targets[1].size(), 2, "The Gnome and the Treasure.")
	assert_eq(Scenario.choose_mode(engine, 1), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(hoarded)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var made: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(made.size(), 3)
	assert_eq(Scenario.now(engine, made[2]).subtypes, ["Treasure"] as Array[String])
	assert_eq(engine.game_state().object(made[2]).controller_id, hero.id)


func test_sage_of_the_skies_cast_as_the_second_spell_is_copied_into_a_token_with_flying_and_lifelink() -> void:
	# Engine ADR 0083 (CR 113.6k, 603.4, 707.10, 608.3f).
	var sage: MmCardDefinition = Scenario.free_copy(_card("tarkir_dragonstorm", "sage_of_the_skies"))
	var gift: MmCardDefinition = Scenario.instant("Gift", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])
	var held: Array[MmCardDefinition] = [sage, gift]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(no_cards, no_cards, held),
		no_cards, no_cards, held, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), sage.name)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var sages: Array[int] = Scenario.permanents_named(engine, engine.hero().id, "Sage of the Skies")
	assert_eq(sages.size(), 2)
	assert_true(engine.game_state().object(sages[0]).is_token, "The copy resolved first.")
	for sage_id: int in sages:
		var now: MmCharacteristics = Scenario.now(engine, sage_id)
		assert_true(now.has_ability(FlyingAbility) and now.has_ability(LifelinkAbility))
		assert_eq([now.power, now.toughness], [2, 3])


func test_codespell_cleric_cast_as_the_second_spell_puts_a_counter_on_its_target() -> void:
	# The first card whose permanent asks which spell it was (engine ADR 0083's fifth addendum).
	var cleric: MmCardDefinition = Scenario.free_copy(_card("kaldheim", "codespell_cleric"))
	var gift: MmCardDefinition = Scenario.instant("Gift", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])
	var engine: MmEngine = Scenario.hero_main([Scenario.free_copy(_alpha("grizzly_bears"))], [gift, cleric])
	assert_not_null(engine, "No seed gave the needed hand.")
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Codespell Cleric"), "")
	assert_true(engine.pending_decision() is ChooseTargetDecision, "Its trigger's target.")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(bears)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, bears, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 1)
	assert_eq(Scenario.pt(engine, bears), [3, 3])


func test_wavebreak_hippocamp_draws_for_the_first_spell_of_the_opponents_turn_only() -> void:
	# Its trigger counts the spells its controller cast this turn and asks whose turn it is.
	var hippocamp: MmCardDefinition = Scenario.free_copy(_card("theros_beyond_death", "wavebreak_hippocamp"))
	var hand: Array[MmCardDefinition] = []
	for gift_name: String in ["Gift", "Second Gift", "Third Gift"]:
		hand.append(Scenario.instant(gift_name, Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())]))
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup([hippocamp], no_cards, hand),
		[hippocamp], no_cards, hand, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")

	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(_hippocamp_draws(engine), 0, "Game Turn 3 is the Hero's own.")

	Scenario.play_until_step(engine, 4, MmTurn.Step.UPKEEP)
	Scenario.pass_priority(engine)  # CR 117.3b: the Villain, as the active player, has it first.
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Second Gift")), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(_hippocamp_draws(engine), 1, "The Hero's first spell of the Villain's turn.")
	Scenario.pass_priority(engine)  # CR 117.3b: after a resolution the active player has it.
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Third Gift")), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_hippocamp_draws(engine), 1, "The second spell of that turn draws nothing.")


## How many times Wavebreak Hippocamp's ability has triggered.
func _hippocamp_draws(engine: MmEngine) -> int:
	var count: int = 0
	for event: MmEvent in Scenario.events_of(engine, AbilityTriggeredEvent):
		if (event as AbilityTriggeredEvent).pending.source_name == "Wavebreak Hippocamp":
			count += 1
	return count


func test_militia_bugler_takes_a_small_creature_from_the_top_four_and_puts_the_rest_on_the_bottom() -> void:
	# Engine ADR 0084 (CR 701.20e).
	var bugler: MmCardDefinition = Scenario.free_copy(_card("core_set_2019", "militia_bugler"))
	var deck: Array[MmCardDefinition] = Scenario.cycled([bugler, _alpha("savannah_lions"), _alpha("serra_angel")])
	var setup: MmEncounterSetup = Scenario.setup_with(deck, Scenario.cycled([] as Array[MmCardDefinition]))
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.play_until_step(running, 3, MmTurn.Step.PRECOMBAT_MAIN) != "":
			return false
		if Scenario.card_in_hand(running, running.hero(), bugler.name) == -1:
			return false
		for card: MmGameObject in running.hero().library.objects().slice(0, 4):
			if running.game_state().characteristics_of(card).name == "Savannah Lions":
				return true
		return false)
	assert_not_null(engine, "No seed gave the needed hand and library.")
	var top: Array[int] = engine.hero().library.object_ids().slice(0, 4)
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), bugler.name)), "")
	Scenario.autoplay(engine, func(running: MmEngine) -> bool: return running.pending_decision() is ChooseLookedAtCardsDecision)
	var look: ChooseLookedAtCardsDecision = engine.pending_decision() as ChooseLookedAtCardsDecision
	assert_not_null(look)
	assert_eq(look.card_ids, top)
	for id: int in top:
		var card_name: String = engine.game_state().characteristics_of(engine.game_state().object(id)).name
		assert_eq(look.candidate_ids.has(id), card_name != "Serra Angel",
			"Savannah Lions (power 2) and Militia Bugler (power 2) may be taken; Serra Angel (power 4) may not.")
	var lions: int = -1
	for id: int in look.candidate_ids:
		if engine.game_state().characteristics_of(engine.game_state().object(id)).name == "Savannah Lions":
			lions = id
	var hand: int = engine.hero().hand.size()

	assert_eq(engine.submit([lions]), "")

	assert_eq(engine.hero().hand.size(), hand + 1)
	assert_true(Scenario.names(engine, engine.hero().hand).has("Savannah Lions"))
	var library: Array[int] = engine.hero().library.object_ids()
	var bottom: Array[int] = library.slice(library.size() - 3)
	var rest: Array[int] = top.duplicate()
	rest.erase(lions)
	bottom.sort()
	rest.sort()
	assert_eq(bottom, rest)
	var bugler_now: int = Scenario.permanent_named(engine, engine.hero().id, bugler.name)
	assert_true(Scenario.now(engine, bugler_now).has_ability(VigilanceAbility))


func test_makeshift_mauler_is_cast_only_by_exiling_a_creature_card_from_the_graveyard() -> void:
	# Engine ADR 0086: an additional cost that asks a choice, here ExileFromGraveyardCost's.
	var mauler: MmCardDefinition = Scenario.free_copy(_card("innistrad", "makeshift_mauler"))
	var husk: MmCardDefinition = Scenario.creature("Husk", 0, 0)
	var gift: MmCardDefinition = Scenario.instant("Gift", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])
	var hand: Array[MmCardDefinition] = [mauler, gift, husk]
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(none, none, hand), none, none, hand, none, 3,
		MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var mauler_in_hand: int = Scenario.card_in_hand(engine, engine.hero(), mauler.name)
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.cast_index(engine.pending_decision() as PriorityDecision, mauler_in_hand), -1,
		"Gift is no creature card, so the cost cannot be paid.")
	assert_eq(Scenario.cast_and_resolve(engine, "Husk"), "")
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Husk"), -1, "The 0/0 Husk died as it entered.")

	assert_eq(Scenario.cast(engine, mauler_in_hand), "")

	var choice: ChooseObjectDecision = engine.pending_decision() as ChooseObjectDecision
	assert_not_null(choice, "The cost asks which card to exile.")
	assert_eq(choice.purpose, ChooseObjectDecision.Purpose.EXILE_FROM_GRAVEYARD)
	assert_eq(choice.candidates.size(), 1, "Only Husk: Gift is no creature card.")
	assert_eq(engine.submit(0), "")
	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Husk"), -1)
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Gift"), -1)
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_ne(Scenario.permanent_named(engine, engine.hero().id, mauler.name), -1)


func test_magmatic_insight_is_cast_only_by_discarding_a_land_card_and_draws_two() -> void:
	# CR 601.2f-h, 118.3, engine ADR 0086: its additional cost, a DiscardCardsCost of a land
	# card, must be payable for it to be offered, and is asked once it is on the stack.
	var insight: MmCardDefinition = Scenario.free_copy(_card("magic_origins", "magmatic_insight"))
	var filler: MmCardDefinition = Scenario.vanilla("Card")
	var landless: MmEngine = _insight_ready(Scenario.cycled([insight, filler]), 0)
	assert_eq(Scenario.cast_index(landless.pending_decision() as PriorityDecision,
		Scenario.card_in_hand(landless, landless.hero(), insight.name)), -1, "No land card to discard.")

	var engine: MmEngine = _insight_ready(Scenario.cycled([insight, filler, _alpha("mountain"), _alpha("forest")]), 2)
	var hero: MmPlayer = engine.hero()
	var lands: Array[int] = _land_cards_in_hand(engine)
	var hand: int = hero.hand.size()

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, hero, insight.name)), "")

	var discard: ChooseCardsToDiscardDecision = engine.pending_decision() as ChooseCardsToDiscardDecision
	assert_not_null(discard, "The cost asks which land card to discard.")
	assert_eq(discard.count, 1)
	assert_eq(discard.candidate_ids, lands, "Only the land cards: no Card, and not the Insight on the stack.")
	var land: String = engine.game_state().characteristics_of(engine.game_state().object(lands[0])).name
	assert_eq(engine.submit([lands[0]]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(hero.hand.size(), hand, "The Insight and a land card left the hand, and two cards were drawn.")
	assert_eq(Scenario.names(engine, hero.graveyard), [land, insight.name])


## The Hero in their first main phase holding Magmatic Insight and at least [param lands] land
## cards, from [param cards], with no land played.
func _insight_ready(cards: Array[MmCardDefinition], lands: int) -> MmEngine:
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(cards, Scenario.copies(Scenario.vanilla("Card"), 40)),
		func(running: MmEngine) -> bool:
			return Scenario.play_until_step(running, 1, MmTurn.Step.PRECOMBAT_MAIN) == "" \
				and Scenario.card_in_hand(running, running.hero(), "Magmatic Insight") != -1 \
				and _land_cards_in_hand(running).size() >= lands)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine


## The land cards in the Hero's hand, in its order.
func _land_cards_in_hand(engine: MmEngine) -> Array[int]:
	var lands: Array[int] = []
	for card: MmGameObject in engine.hero().hand.objects():
		if engine.game_state().characteristics_of(card).has_card_type(MmCardTypes.CardType.LAND):
			lands.append(card.id)
	return lands


func test_rust_harvester_exiles_only_an_artifact_card_and_deals_its_grown_power_or_its_last_power_once_gone() -> void:
	# Its own power once the counter is on it, 2; destroyed in response, its power as it last
	# existed, 1 (CR 608.2h).
	for is_destroyed: bool in [false, true]:
		var harvester: MmCardDefinition = Scenario.free_copy(_card("edge_of_eternities", "rust_harvester"))
		var ritual: MmCardDefinition = Scenario.instant("Ritual", Scenario.mana_cost(0), [], [Scenario.add_mana(MmMana.Type.RED, 2)])
		var husk: MmCardDefinition = Scenario.creature("Husk", 0, 0)
		var scrap: MmCardDefinition = Scenario.creature("Scrap", 0, 0)
		scrap.card_types = [MmCardTypes.CardType.ARTIFACT, MmCardTypes.CardType.CREATURE]
		var engine: MmEngine = Scenario.hero_main([harvester], [ritual, husk, scrap, Scenario.free_destroy("Doom")])
		assert_not_null(engine, "No seed gave the needed hand.")
		var hero: MmPlayer = engine.hero()
		var rust: int = Scenario.permanent_named(engine, hero.id, "Rust Harvester")
		assert_eq(Scenario.cast_and_resolve(engine, "Ritual"), "")
		assert_eq(Scenario.cast_and_resolve(engine, "Husk"), "")
		assert_eq(Scenario.activate_index(engine.pending_decision() as PriorityDecision, rust), -1,
			"Husk is no artifact card, so the cost cannot be paid.")
		assert_eq(Scenario.cast_and_resolve(engine, "Scrap"), "")

		assert_eq(Scenario.activate(engine, rust, [MmReference.to_player(engine.villain().id)]), "")
		var choice: ChooseObjectDecision = engine.pending_decision() as ChooseObjectDecision
		assert_not_null(choice, "The cost asks which card to exile.")
		assert_eq(choice.candidates.size(), 1, "Only Scrap: Husk is no artifact card.")
		assert_eq(engine.submit(0), "")
		assert_eq(Scenario.auto_pay(engine), "")
		if is_destroyed:
			assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, hero, "Doom"), [MmReference.to_object(rust)]), "")
		assert_eq(Scenario.resolve_stack(engine), "")

		assert_eq(engine.villain().life, 19 if is_destroyed else 18)
		assert_ne(Scenario.card_in_exile(engine, hero, "Scrap"), -1)
		assert_ne(Scenario.card_in_graveyard(engine, hero, "Husk"), -1)
		if not is_destroyed:
			assert_eq(Scenario.pt(engine, rust), [2, 2])


func test_headless_rider_makes_a_zombie_when_it_or_another_nontoken_zombie_dies() -> void:
	# "Whenever this creature or another nontoken Zombie you control dies": the Zombie token
	# it makes is a token, so its death makes nothing.
	var hero_cards: Array[MmCardDefinition] = [Scenario.free_copy(_card("innistrad_crimson_vow", "headless_rider")),
		Scenario.free_copy(_alpha("scathe_zombies"))]
	var held: Array[MmCardDefinition] = [Scenario.free_destroy("Doom"), Scenario.free_destroy("Ruin"), Scenario.free_destroy("Bane")]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_cards, no_cards, held),
		hero_cards, no_cards, held, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero_id: int = engine.hero().id

	assert_eq(Scenario.cast_and_resolve(engine, "Doom",
		[MmReference.to_object(Scenario.permanent_named(engine, hero_id, "Scathe Zombies"))]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	var made: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(made.size(), 1, "Scathe Zombies is a nontoken Zombie.")
	assert_eq(Scenario.now(engine, made[0]).name, "Zombie Token")
	assert_eq(Scenario.pt(engine, made[0]), [2, 2])

	assert_eq(Scenario.cast_and_resolve(engine, "Ruin", [MmReference.to_object(made[0])]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 0, "A Zombie token dying makes nothing.")

	assert_eq(Scenario.cast_and_resolve(engine, "Bane",
		[MmReference.to_object(Scenario.permanent_named(engine, hero_id, "Headless Rider"))]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 1, "The Rider dying makes one too.")


func test_lilianas_devotee_pays_for_a_zombie_at_the_end_step_only_after_a_creature_died() -> void:
	# An intervening "if" (CR 603.4): with no death this turn it does not trigger at all.
	var bat: MmCardDefinition = Scenario.creature("Bat", 0, 1, [Scenario.tap_for_mana(MmMana.Type.BLACK, 2)])
	var hero_cards: Array[MmCardDefinition] = [bat, Scenario.free_copy(_card("core_set_2021", "lilianas_devotee")),
		Scenario.free_copy(_alpha("scathe_zombies"))]
	var held: Array[MmCardDefinition] = [Scenario.free_destroy("Doom")]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_cards, no_cards, held),
		hero_cards, no_cards, held, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero_id: int = engine.hero().id
	var zombies: int = Scenario.permanent_named(engine, hero_id, "Scathe Zombies")
	assert_eq(Scenario.pt(engine, zombies), [3, 2], "Zombies you control get +1/+0.")
	assert_eq(Scenario.pt(engine, Scenario.permanent_named(engine, hero_id, "Liliana's Devotee")), [2, 3], "A Human.")
	assert_eq(_triggers_of(engine, "Liliana's Devotee"), 0, "Nothing died on Game Turn 1.")

	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(zombies)]), "")
	assert_eq(Scenario.pass_to_pay_or_not(engine), "")
	assert_eq(engine.game_state().step, MmTurn.Step.END)
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var made: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(made.size(), 1)
	assert_eq(Scenario.pt(engine, made[0]), [3, 2], "A 2/2 Zombie, pumped by the Devotee.")


func test_murderous_rider_goes_to_the_bottom_of_its_owners_library_when_it_dies() -> void:
	var hero_cards: Array[MmCardDefinition] = [Scenario.free_copy(_card("throne_of_eldraine", "murderous_rider"))]
	var held: Array[MmCardDefinition] = [Scenario.free_destroy("Doom")]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_cards, no_cards, held),
		hero_cards, no_cards, held, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()

	assert_eq(Scenario.cast_and_resolve(engine, "Doom",
		[MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Murderous Rider"))]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.card_in_graveyard(engine, hero, "Murderous Rider"), -1)
	var library: Array[String] = Scenario.names(engine, hero.library)
	assert_eq(library[library.size() - 1], "Murderous Rider", "It is the bottom card.")


func test_agent_of_the_fates_makes_the_opponent_sacrifice_when_a_spell_of_yours_targets_it() -> void:
	# Heroic, then "each opponent sacrifices a creature of their choice" (CR 701.21a). A
	# spell aimed at the opponent's creature is no spell that targets this creature.
	var hero_cards: Array[MmCardDefinition] = [Scenario.free_copy(_card("theros", "agent_of_the_fates"))]
	var villain_cards: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2)]
	var held: Array[MmCardDefinition] = [_boost("Boost"), _boost("Lift")]
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_cards, villain_cards, held),
		hero_cards, villain_cards, held, [] as Array[MmCardDefinition], 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var bear: int = Scenario.permanent_named(engine, engine.villain().id, "Bear")
	assert_true(Scenario.now(engine, Scenario.permanent_named(engine, engine.hero().id, "Agent of the Fates"))
		.has_ability(DeathtouchAbility))

	assert_eq(Scenario.cast_and_resolve(engine, "Lift", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Bear"), bear, "Lift targeted the Bear.")

	assert_eq(Scenario.cast_and_resolve(engine, "Boost",
		[MmReference.to_object(Scenario.permanent_named(engine, engine.hero().id, "Agent of the Fates"))]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Bear"), -1, "Its only creature, sacrificed.")


func test_accursed_marauder_cast_by_the_villain_has_it_choose_first_and_both_picks_sacrificed_at_once() -> void:
	# "Each player sacrifices a nontoken creature of their choice": in turn order from the
	# active player, each knowing the choices before theirs (CR 101.4, engine ADR 0088's
	# addendum "each player sacrificing"), the Villain's pick carried to the Hero as
	# bound_ids (game ADR 0127), then everything chosen sacrificed in one batch.
	var hero_cards: Array[MmCardDefinition] = [Scenario.creature("Mine", 1, 1), Scenario.creature("Pet", 1, 1)]
	var villain_cards: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2)]
	var villain_hand: Array[MmCardDefinition] = [Scenario.free_copy(_card("modern_horizons_3", "accursed_marauder"))]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_cards, villain_cards, no_cards, villain_hand),
		hero_cards, villain_cards, no_cards, villain_hand, 4, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	var hero: MmPlayer = engine.hero()
	var villain: MmPlayer = engine.villain()
	var bear: int = Scenario.permanent_named(engine, villain.id, "Bear")
	var pet: int = Scenario.permanent_named(engine, hero.id, "Pet")

	assert_eq(Scenario.cast_and_resolve(engine, "Accursed Marauder"), "")
	var marauder: int = Scenario.permanent_named(engine, villain.id, "Accursed Marauder")
	assert_ne(marauder, -1)
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	var first: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_not_null(first)
	if first == null:
		return
	assert_eq(first.player_id, villain.id, "The Villain, the active player, chooses first.")
	assert_eq(first.bound_ids, [] as Array[int], "Nothing was chosen before it.")
	assert_eq(first.candidate_ids.size(), 2)
	assert_true(first.candidate_ids.has(marauder), "The Marauder is a nontoken creature too.")
	assert_eq(engine.submit([bear] as Array[int]), "")

	var second: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_not_null(second, "Then the Hero chooses.")
	if second == null:
		return
	assert_eq(second.player_id, hero.id)
	assert_eq(second.purpose, ChoosePermanentsDecision.Purpose.SACRIFICE)
	assert_eq(second.bound_ids, [bear] as Array[int], "The Hero chooses knowing the Villain's pick.")
	assert_eq(Scenario.permanent_named(engine, villain.id, "Bear"), bear, "Nothing is sacrificed until the Hero has chosen.")
	assert_eq(engine.submit([pet] as Array[int]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, villain, "Bear"), -1)
	assert_ne(Scenario.card_in_graveyard(engine, hero, "Pet"), -1)
	assert_eq(Scenario.permanent_named(engine, villain.id, "Accursed Marauder"), marauder, "The Villain kept its Marauder.")
	assert_ne(Scenario.permanent_named(engine, hero.id, "Mine"), -1)
	var sacrificed: Array[ZoneChangeEvent] = Scenario.moves_with(engine, ZoneChangeEvent.Reason.SACRIFICE)
	assert_eq(sacrificed.size(), 2, "The Bear and the Pet.")
	if sacrificed.size() == 2:
		assert_eq(sacrificed[0].batch, sacrificed[1].batch, "Sacrificed together.")


func test_monoist_circuit_feeder_counts_its_artifacts_as_it_resolves_and_lowers_toughness_by_them() -> void:
	# "+X/+0 and -0/-X, where X is the number of artifacts you control", itself among them:
	# 0 minus X is a negative change (DifferenceValue), fixed as it resolves (CR 611.2c).
	var hero_cards: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2),
		Scenario.artifact("Trinket", []), Scenario.artifact("Bauble", [])]
	var villain_cards: Array[MmCardDefinition] = [Scenario.creature("Wall", 0, 5)]
	var held: Array[MmCardDefinition] = [Scenario.free_copy(_card("edge_of_eternities", "monoist_circuit_feeder"))]
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_cards, villain_cards, held),
		hero_cards, villain_cards, held, [] as Array[MmCardDefinition], 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var wall: int = Scenario.permanent_named(engine, engine.villain().id, "Wall")

	assert_eq(Scenario.cast_and_resolve(engine, "Monoist Circuit-Feeder"), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(bear)), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(wall)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.pt(engine, bear), [5, 2], "Three artifacts: the Feeder and the two others.")
	assert_eq(Scenario.pt(engine, wall), [0, 2])
	Scenario.play_until_game_turn(engine, 4)
	assert_eq(Scenario.pt(engine, wall), [0, 5], "Until end of turn only.")


func test_sly_requisitioner_makes_a_servo_when_a_nontoken_artifact_dies_and_none_for_a_servo() -> void:
	var hero_cards: Array[MmCardDefinition] = [Scenario.free_copy(_card("aether_revolt", "sly_requisitioner")),
		Scenario.artifact("Trinket", [])]
	var held: Array[MmCardDefinition] = [_shatter("Shatter"), _shatter("Smash")]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_cards, no_cards, held),
		hero_cards, no_cards, held, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var trinket: int = Scenario.permanent_named(engine, engine.hero().id, "Trinket")

	assert_eq(Scenario.cast_and_resolve(engine, "Shatter", [MmReference.to_object(trinket)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var servos: Array[int] = Scenario.permanents_named(engine, engine.hero().id, "Servo Token")
	assert_eq(servos.size(), 1)
	assert_eq(Scenario.pt(engine, servos[0]), [1, 1])

	assert_eq(Scenario.cast_and_resolve(engine, "Smash", [MmReference.to_object(servos[0])]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanents_named(engine, engine.hero().id, "Servo Token").size(), 0, "A token is no nontoken artifact.")


## An instant costing {0}: "Destroy target artifact."
func _shatter(card_name: String) -> MmCardDefinition:
	return Scenario.instant(card_name, Scenario.mana_cost(0), [Scenario.target(Scenario.of_type(MmCardTypes.CardType.ARTIFACT))],
		[Scenario.destroy(Scenario.targeted(0))])


func test_price_of_beauty_puts_a_wicked_role_on_a_creature_that_drains_one_as_it_goes() -> void:
	# Conceited Witch's Adventure (engine ADR 0078), and the Wicked Role (CR 111.10, 303.7):
	# a colorless Aura Role token, "Enchanted creature gets +1/+1" and "When this Aura is put
	# into a graveyard, each opponent loses 1 life."
	var witch: MmCardDefinition = Scenario.free_copy(_card("wilds_of_eldraine", "conceited_witch"))
	witch.adventure.mana_cost = Scenario.mana_cost(0)
	var hero_cards: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2)]
	var held: Array[MmCardDefinition] = [witch, Scenario.free_destroy("Doom")]
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_cards, [] as Array[MmCardDefinition], held),
		hero_cards, [] as Array[MmCardDefinition], held, [] as Array[MmCardDefinition], 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")

	assert_eq(Scenario.cast_adventure(engine, Scenario.card_in_hand(engine, engine.hero(), witch.name),
		MmReference.to_object(bear)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var role: int = Scenario.tokens_on_battlefield(engine)[0]
	var printed: MmCharacteristics = engine.game_state().characteristics_of(engine.game_state().object(role))
	assert_eq(printed.name, "Wicked Role", "CR 111.10: a predefined token, named by its name.")
	assert_eq(printed.colors, [] as Array[MmCardTypes.CardColor])
	assert_eq(printed.subtypes, ["Aura", "Role"] as Array[String])
	assert_eq(engine.game_state().object(role).attached_to_object_id, bear)
	assert_eq(Scenario.pt(engine, bear), [3, 3])
	assert_true(engine.game_state().exile.objects().any(func(card: MmGameObject) -> bool: return card.is_on_adventure))

	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().life, 19, "The Role went to the graveyard with its creature.")


func test_cultivator_of_blades_declined_makes_two_servos_from_content() -> void:
	# Fabricate 2 (CR 702.123a), its Servo the Token Definition the card names.
	var cultivator: MmCardDefinition = Scenario.free_copy(_card("kaladesh", "cultivator_of_blades"))
	var held: Array[MmCardDefinition] = [cultivator]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(no_cards, no_cards, held),
		no_cards, no_cards, held, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), cultivator.name)), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")

	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.NO), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var servos: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(servos.size(), 2)
	var servo: MmCharacteristics = engine.game_state().characteristics_of(engine.game_state().object(servos[0]))
	assert_eq(servo.name, "Servo Token")
	assert_eq(servo.card_types, [MmCardTypes.CardType.ARTIFACT, MmCardTypes.CardType.CREATURE] as Array[MmCardTypes.CardType])
	assert_eq(Scenario.pt(engine, servos[0]), [1, 1])


func test_cultivator_of_blades_attacking_gives_the_other_attackers_its_power() -> void:
	# "you may have other attacking creatures get +X/+X until end of turn, where X is this
	# creature's power": fabricate said yes to as it was cast made it a 3/3.
	var cultivator: MmCardDefinition = Scenario.free_copy(_card("kaladesh", "cultivator_of_blades"))
	var bear: MmCardDefinition = Scenario.creature("Bear", 2, 2)
	var engine: MmEngine = Scenario.combat_ready([cultivator, bear], [])
	assert_not_null(engine, "No seed gave the needed hand.")
	var cultivator_id: int = Scenario.permanent_named(engine, engine.hero().id, cultivator.name)
	var bear_id: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_eq(Scenario.pt(engine, cultivator_id), [3, 3], "Autoplay put fabricate's counters on it.")

	Scenario.declare_attackers(engine, [cultivator_id, bear_id])
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.pt(engine, bear_id), [5, 5])
	assert_eq(Scenario.pt(engine, cultivator_id), [3, 3], "Other attacking creatures only.")


func test_intrepid_trufflesnout_attacking_alone_creates_a_food() -> void:
	var engine: MmEngine = _trufflesnout_attacking_with_a_bear()
	var trufflesnout: int = Scenario.permanent_named(engine, engine.hero().id, "Intrepid Trufflesnout")

	assert_eq(Scenario.declare_attackers(engine, [trufflesnout]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(tokens.size(), 1)
	assert_true(engine.game_state().characteristics_of(engine.game_state().object(tokens[0])).subtypes.has("Food"))
	assert_eq(engine.game_state().object(tokens[0]).controller_id, engine.hero().id)


func test_intrepid_trufflesnout_attacking_beside_another_creature_creates_nothing() -> void:
	var engine: MmEngine = _trufflesnout_attacking_with_a_bear()
	var trufflesnout: int = Scenario.permanent_named(engine, engine.hero().id, "Intrepid Trufflesnout")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")

	assert_eq(Scenario.declare_attackers(engine, [trufflesnout, bear]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 0, "CR 506.5: it attacked, but not alone.")


## The Hero's turn, Intrepid Trufflesnout and a Bear on their battlefield, attackers about to
## be declared.
func _trufflesnout_attacking_with_a_bear() -> MmEngine:
	var trufflesnout: MmCardDefinition = Scenario.free_copy(_card("wilds_of_eldraine", "intrepid_trufflesnout"))
	var engine: MmEngine = Scenario.combat_ready([trufflesnout, Scenario.creature("Bear", 2, 2)], [])
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine


func test_provisions_merchant_attacking_sacrifices_its_food_to_pump_and_give_trample_to_the_attackers() -> void:
	# "you may sacrifice a Food. If you do, attacking creatures get +1/+1 and gain trample
	# until end of turn": the trample behind its own "If you do" (YouDidCondition) comes only
	# with the Food paid.
	for is_paid: bool in [true, false]:
		var merchant: MmCardDefinition = Scenario.free_copy(_card("wilds_of_eldraine", "provisions_merchant"))
		var engine: MmEngine = Scenario.combat_ready([merchant, Scenario.creature("Bear", 2, 2)], [])
		assert_not_null(engine, "No seed gave the needed hand.")
		var hero: MmPlayer = engine.hero()
		var merchant_id: int = Scenario.permanent_named(engine, hero.id, merchant.name)
		var bear: int = Scenario.permanent_named(engine, hero.id, "Bear")
		var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
		assert_eq(tokens.size(), 1, "Its enters trigger made a Food.")
		if tokens.size() == 1:
			assert_true(engine.game_state().characteristics_of(engine.game_state().object(tokens[0])).subtypes.has("Food"))

		assert_eq(Scenario.declare_attackers(engine, [merchant_id, bear]), "")
		assert_eq(Scenario.pass_to_yes_or_no(engine), "")
		var asked: ChooseYesOrNoDecision = engine.pending_decision() as ChooseYesOrNoDecision
		assert_not_null(asked)
		if asked == null:
			return
		assert_not_null(asked.resolution_cost, "Sacrificing the Food is the cost asked for.")
		assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES if is_paid else ChooseYesOrNoDecision.Choice.NO), "")
		assert_eq(Scenario.resolve_stack(engine), "")

		assert_eq(Scenario.tokens_on_battlefield(engine).size(), 0 if is_paid else 1)
		assert_eq(Scenario.pt(engine, merchant_id), [4, 4] if is_paid else [3, 3])
		assert_eq(Scenario.pt(engine, bear), [3, 3] if is_paid else [2, 2])
		assert_eq(Scenario.now(engine, merchant_id).has_ability(TrampleAbility), is_paid)
		assert_eq(Scenario.now(engine, bear).has_ability(TrampleAbility), is_paid)


func test_wicked_wolf_fights_as_it_enters_and_a_food_sacrificed_in_response_keeps_it_alive() -> void:
	# "When this creature enters, it fights up to one target creature you don't control": the
	# Wolf itself (SourceSelection) fights. A Food sacrificed with the fight on the stack makes
	# it a 4/4 that is indestructible, so it kills the 4/4 Ogre and survives its 4, tapped.
	var snack: MmCardDefinition = Scenario.artifact("Snack", [])
	snack.subtypes = ["Food"]
	var wolf: MmCardDefinition = Scenario.free_copy(_card("throne_of_eldraine", "wicked_wolf"))
	var engine: MmEngine = Scenario.hero_main([snack], [wolf], [Scenario.creature("Ogre", 4, 4)])
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	var snack_id: int = Scenario.permanent_named(engine, hero.id, "Snack")
	var ogre: int = Scenario.permanent_named(engine, engine.villain().id, "Ogre")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, hero, wolf.name)), "")
	assert_eq(Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.pending_decision() is ChooseTargetsDecision), "")
	var asked: ChooseTargetsDecision = engine.pending_decision() as ChooseTargetsDecision
	assert_not_null(asked, "The enters trigger asks for up to one target.")
	if asked == null:
		return
	assert_eq(asked.candidates.size(), 1, "The Ogre: not the Wolf, nor the Snack.")
	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(ogre)]), "")
	var wolf_id: int = Scenario.permanent_named(engine, hero.id, wolf.name)
	assert_eq(Scenario.activate_ability(engine, wolf_id, 1), "")
	if engine.pending_decision() is ChoosePermanentsDecision:
		assert_eq(engine.submit([snack_id] as Array[int]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanent_named(engine, hero.id, "Snack"), -1, "The Food was sacrificed.")
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Ogre"), -1, "The Wolf dealt it 4.")
	assert_eq(Scenario.permanent_named(engine, hero.id, wolf.name), wolf_id, "Indestructible, it survives 4 damage.")
	assert_eq(Scenario.pt(engine, wolf_id), [4, 4])
	assert_true(Scenario.now(engine, wolf_id).has_ability(IndestructibleAbility))
	assert_true(engine.game_state().object(wolf_id).is_tapped, "Tap it.")


func test_guard_change_puts_a_monster_role_on_a_creature_that_gives_it_one_one_and_trample() -> void:
	# Ferocious Werefox's Adventure (engine ADR 0078), and the Monster Role (CR 111.10, 303.7):
	# a colorless Aura Role token, "Enchanted creature gets +1/+1 and has trample."
	var werefox: MmCardDefinition = Scenario.free_copy(_card("wilds_of_eldraine", "ferocious_werefox"))
	werefox.adventure.mana_cost = Scenario.mana_cost(0)
	var hero_cards: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2)]
	var held: Array[MmCardDefinition] = [werefox]
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_cards, [] as Array[MmCardDefinition], held),
		hero_cards, [] as Array[MmCardDefinition], held, [] as Array[MmCardDefinition], 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_false(Scenario.now(engine, bear).has_ability(TrampleAbility))

	assert_eq(Scenario.cast_adventure(engine, Scenario.card_in_hand(engine, engine.hero(), werefox.name),
		MmReference.to_object(bear)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var role: int = Scenario.tokens_on_battlefield(engine)[0]
	var printed: MmCharacteristics = engine.game_state().characteristics_of(engine.game_state().object(role))
	assert_eq(printed.name, "Monster Role", "CR 111.10: a predefined token, named by its name.")
	assert_eq(printed.colors, [] as Array[MmCardTypes.CardColor])
	assert_eq(printed.subtypes, ["Aura", "Role"] as Array[String])
	assert_eq(engine.game_state().object(role).attached_to_object_id, bear)
	assert_eq(Scenario.pt(engine, bear), [3, 3])
	assert_true(Scenario.now(engine, bear).has_ability(TrampleAbility))
	var definition: MmCardDefinition = load("res://content/tokens/monster_role.card") as MmCardDefinition
	assert_eq(AbilityText.of_card(definition.abilities, definition.card_types, definition.supertypes, definition.name),
		"Enchant creature\nEnchanted creature gets +1/+1. Enchanted creature has trample.")


## An instant costing {0}: "Target creature gets +1/+1 until end of turn."
func _boost(card_name: String) -> MmCardDefinition:
	return Scenario.instant(card_name, Scenario.mana_cost(0), [Scenario.target(Scenario.of_type(MmCardTypes.CardType.CREATURE))],
		[Scenario.until_end_of_turn(Scenario.modify_pt(1, 1, Scenario.targeted(0)))])


## How many times an ability of the permanent named [param source_name] has triggered.
func _triggers_of(engine: MmEngine, source_name: String) -> int:
	var triggers: int = 0
	for event: MmEvent in Scenario.events_of(engine, AbilityTriggeredEvent):
		if (event as AbilityTriggeredEvent).pending.source_name == source_name:
			triggers += 1
	return triggers


func test_each_deck_is_forty_cards_with_seventeen_lands() -> void:
	for deck_name: String in ["red_green", "white_black", "blue_red"]:
		var setup: MmPlayerSetup = load("res://content/decks/%s.tres" % deck_name) as MmPlayerSetup
		assert_not_null(setup, deck_name)
		assert_eq(setup.validate(), "", deck_name)
		assert_eq(setup.deck.size(), 40, deck_name)
		var lands: int = 0
		for run_card: MmRunCard in setup.deck:
			if MmCharacteristics.printed(run_card.base).has_card_type(MmCardTypes.CardType.LAND):
				lands += 1
		assert_eq(lands, 17, deck_name)


func test_the_decks_hold_two_raise_dead_and_two_stifle() -> void:
	assert_eq(_copies_in("white_black", "Raise Dead"), 2)
	assert_eq(_copies_in("blue_red", "Stifle"), 2)


func _copies_in(deck_name: String, card_name: String) -> int:
	var count: int = 0
	for run_card: MmRunCard in (load("res://content/decks/%s.tres" % deck_name) as MmPlayerSetup).deck:
		if run_card.base.name == card_name:
			count += 1
	return count


## [param creature] on the Hero's battlefield since Game Turn 1, stopped in the Hero's
## main phase once they control [param land_count] of the land [param land_file], holding
## [param extras].
func _ready_with_lands(creature: MmCardDefinition, land_file: String, land_count: int,
		extras: Array[MmCardDefinition] = []) -> MmEngine:
	var land: MmCardDefinition = _alpha(land_file)
	var hero_extras: Array[MmCardDefinition] = [land]
	hero_extras.append_array(extras)
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup([creature], no_cards, hero_extras)
	var game_turn: int = 1 + 2 * land_count
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.play_until_step(running, 1, MmTurn.Step.PRECOMBAT_MAIN) != "" \
				or Scenario.cast_and_resolve(running, creature.name) != "":
			return false
		if Scenario.play_until_step(running, game_turn, MmTurn.Step.PRECOMBAT_MAIN, true) != "":
			return false
		for extra: MmCardDefinition in extras:
			if Scenario.card_in_hand(running, running.hero(), extra.name) == -1:
				return false
		return Scenario.permanents_named(running, running.hero().id, land.name).size() == land_count)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine


## The Hero's turn-3 main phase with Grizzly Bears and two Elves out and [param parry] in hand.
func _lightshield_parry_engine(parry: MmCardDefinition) -> MmEngine:
	var yours: Array[MmCardDefinition] = [Scenario.free_copy(_alpha("grizzly_bears")), Scenario.elf(), Scenario.elf()]
	var hand: Array[MmCardDefinition] = [parry]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(yours, no_cards, hand),
		yours, no_cards, hand, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine


## Its Soldiers are made before "until end of turn, creatures you control" is fixed, so they
## are pumped and hasted with the creatures already there.
func test_heroic_reinforcements_pumps_and_hastes_the_soldiers_it_makes() -> void:
	var engine: MmEngine = Scenario.hero_main([Scenario.free_copy(_alpha("grizzly_bears"))],
		[Scenario.free_copy(_card("core_set_2019", "heroic_reinforcements"))])
	assert_not_null(engine, "No seed gave the needed hand.")
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")

	assert_eq(Scenario.cast_and_resolve(engine, "Heroic Reinforcements"), "")

	var soldiers: Array[int] = Scenario.permanents_named(engine, engine.hero().id, "Soldier Token")
	assert_eq(soldiers.size(), 2)
	for soldier: int in soldiers:
		assert_eq(Scenario.pt(engine, soldier), [2, 2])
		assert_true(Scenario.now(engine, soldier).has_ability(HasteAbility), "A new Soldier may attack this turn.")
	assert_eq(Scenario.pt(engine, bears), [3, 3])


## X is counted once its Thopters are made, so with no other artifact it drains 2.
func test_haunt_the_network_counts_the_thopters_it_just_made() -> void:
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.hero_main(no_cards, [Scenario.free_copy(_card("aetherdrift", "haunt_the_network"))])
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero_life: int = engine.hero().life
	var villain_life: int = engine.villain().life

	assert_eq(Scenario.cast_and_resolve(engine, "Haunt the Network", [MmReference.to_player(engine.villain().id)]), "")

	assert_eq(Scenario.permanents_named(engine, engine.hero().id, "Thopter Token").size(), 2)
	assert_eq(engine.villain().life, villain_life - 2)
	assert_eq(engine.hero().life, hero_life + 2)


## Control lasts the turn: the creature is the Hero's and hasty now, and goes back as the turn
## ends.
func test_bloody_betrayal_takes_a_creature_for_the_turn_with_haste_and_a_blood_token() -> void:
	var engine: MmEngine = Scenario.hero_main([], [Scenario.free_copy(_card("innistrad_crimson_vow", "bloody_betrayal"))],
		[Scenario.free_copy(_alpha("grizzly_bears"))])
	assert_not_null(engine, "No seed gave the needed hand.")
	var bears: int = Scenario.permanent_named(engine, engine.villain().id, "Grizzly Bears")

	assert_eq(Scenario.cast_and_resolve(engine, "Bloody Betrayal", [MmReference.to_object(bears)]), "")

	assert_true(Scenario.permanents_named(engine, engine.hero().id, "Grizzly Bears").has(bears))
	assert_true(Scenario.now(engine, bears).has_ability(HasteAbility))
	assert_eq(Scenario.permanents_named(engine, engine.hero().id, "Blood Token").size(), 1)
	assert_eq(Scenario.play_until_game_turn(engine, 4), "")
	assert_true(Scenario.permanents_named(engine, engine.villain().id, "Grizzly Bears").has(bears),
		"Back to the Villain once the turn ended.")


func _alpha(file_name: String) -> MmCardDefinition:
	return _card("alpha", file_name)


## The authored card [param file_name] of the set in folder [param set_name].
func test_oreskos_explorer_finds_a_plains_while_an_opponent_controls_more_lands() -> void:
	var engine: MmEngine = _explorer_ready(MmEncounterSetup.StartingPlayerRule.VILLAIN_STARTS)
	assert_eq(_lands_of(engine, engine.villain().id), 1)
	assert_eq(_lands_of(engine, engine.hero().id), 0)

	Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Oreskos Explorer"))
	assert_eq(Scenario.pass_to_search(engine), "")

	var search: ChooseCardsInLibraryDecision = engine.pending_decision() as ChooseCardsInLibraryDecision
	assert_eq(search.most, 1, "One player controls more lands.")
	for id: int in search.candidate_ids:
		assert_eq(engine.game_state().characteristics_of(engine.game_state().object(id)).name, "Plains")
	assert_eq(engine.submit([search.candidate_ids[0]]), "")
	assert_ne(Scenario.card_in_hand(engine, engine.hero(), "Plains"), -1)


func test_oreskos_explorer_asks_nothing_when_no_one_controls_more_lands() -> void:
	var engine: MmEngine = _explorer_ready(MmEncounterSetup.StartingPlayerRule.HERO_STARTS)
	var hand_before: int = engine.hero().hand.size()

	Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Oreskos Explorer"))
	_resolve(engine)

	assert_eq(engine.hero().hand.size(), hand_before - 1, "X is 0: no Plains found, and none asked for.")
	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Oreskos Explorer"), -1)


## The Hero, holding a free Oreskos Explorer with Plains in their library, in their first
## main phase before playing a land: behind on lands when the Villain started and played
## one, level when the Hero starts.
func _explorer_ready(rule: MmEncounterSetup.StartingPlayerRule) -> MmEngine:
	var explorer: MmCardDefinition = Scenario.free_copy(_card("commander_2015", "oreskos_explorer"))
	var plains: MmCardDefinition = _alpha("plains")
	var forest: MmCardDefinition = _alpha("forest")
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([explorer, plains]), Scenario.cycled([forest]), rule)
	var first_hero_turn: int = 2 if rule == MmEncounterSetup.StartingPlayerRule.VILLAIN_STARTS else 1
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.play_until_step(running, first_hero_turn, MmTurn.Step.PRECOMBAT_MAIN, true) != "":
			return false
		return running.pending_decision() is PriorityDecision and running.pending_decision().player_id == running.hero().id \
			and Scenario.card_in_hand(running, running.hero(), "Oreskos Explorer") != -1)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine


func _lands_of(engine: MmEngine, player_id: int) -> int:
	var count: int = 0
	for permanent: MmGameObject in engine.game_state().battlefield.objects():
		if permanent.controller_id == player_id \
				and engine.game_state().characteristics_of(permanent).has_card_type(MmCardTypes.CardType.LAND):
			count += 1
	return count


func test_galvanic_giant_stuns_an_opposing_creature_only_for_a_spell_of_mana_value_5_or_greater() -> void:
	# CR 122.1d, ADR 0107: the stun counter keeps the Ogre tapped through the Villain's next
	# untap step, Game Turn 4's.
	var giant: Array[MmCardDefinition] = [Scenario.free_copy(_card("wilds_of_eldraine", "galvanic_giant"))]
	var ogre: Array[MmCardDefinition] = [Scenario.creature("Ogre", 3, 3)]
	var hand: Array[MmCardDefinition] = [_free_spell_of_mana_value("Small", 4), _free_spell_of_mana_value("Big", 5)]
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(giant, ogre, hand), giant, ogre, hand,
		[] as Array[MmCardDefinition], 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	var ogre_id: int = Scenario.permanent_named(engine, engine.villain().id, "Ogre")

	assert_eq(Scenario.cast_and_resolve(engine, "Small"), "")
	assert_false(engine.game_state().object(ogre_id).is_tapped, "Mana value 4 is not enough.")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Big")), "")
	assert_true(engine.pending_decision() is ChooseTargetDecision, "The trigger's target.")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(ogre_id)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var stunned: MmGameObject = engine.game_state().object(ogre_id)
	assert_true(stunned.is_tapped)
	assert_eq(stunned.counters_of(MmCounter.Kind.STUN), 1)
	assert_eq(Scenario.play_until_step(engine, 4, MmTurn.Step.PRECOMBAT_MAIN), "")
	assert_true(stunned.is_tapped)
	assert_eq(stunned.counters_of(MmCounter.Kind.STUN), 0)


func test_citizens_crowbar_enters_with_its_citizen_equipped() -> void:
	# The token it creates is "it" (MovedCardsSelection), and the Crowbar attaches to it.
	var none: Array[MmCardDefinition] = []
	var hand: Array[MmCardDefinition] = [Scenario.free_copy(_card("streets_of_new_capenna", "citizens_crowbar"))]
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(none, none, hand), none, none, hand, none, 3,
		MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")

	assert_eq(Scenario.cast_and_resolve(engine, "Citizen's Crowbar"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(tokens.size(), 1, "A Citizen.")
	var crowbar: int = Scenario.permanent_named(engine, engine.hero().id, "Citizen's Crowbar")
	assert_eq(Scenario.attached_to(engine, crowbar), tokens[0], "Then attach this Equipment to it.")
	assert_eq(Scenario.pt(engine, tokens[0]), [2, 2] as Array[int], "A 1/1 with +1/+1.")
	var view: MmObjectView = MmObjectView.of(engine.game_state(), engine.game_state().object(tokens[0]))
	assert_eq(view.granting_names, {0: "Citizen's Crowbar"} as Dictionary[int, String], "What its ability sacrifices.")


func test_cooped_up_exiles_the_creature_it_enchants() -> void:
	var bird: Array[MmCardDefinition] = [Scenario.mana_bird()]
	var ogre: Array[MmCardDefinition] = [Scenario.creature("Ogre", 4, 4)]
	var hand: Array[MmCardDefinition] = [Scenario.free_copy(_card("wilds_of_eldraine", "cooped_up"))]
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(bird, ogre, hand), bird, ogre, hand,
		[] as Array[MmCardDefinition], 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	var villain: MmPlayer = engine.villain()
	assert_eq(Scenario.cast_and_resolve(engine, "Cooped Up", [MmReference.to_object(Scenario.permanent_named(engine, villain.id, "Ogre"))]), "")
	var cooped: int = Scenario.permanent_named(engine, engine.hero().id, "Cooped Up")

	assert_eq(Scenario.activate(engine, cooped), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_exile(engine, villain, "Ogre"), -1, "{2}{W}: Exile enchanted creature.")
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Cooped Up"), -1, "With nothing to enchant, it goes (CR 704.5m).")


## An instant costing {[param mana_value]}, "You gain 1 life.", that costs nothing to cast
## and keeps its mana value (CR 118.7).
func _free_spell_of_mana_value(card_name: String, mana_value: int) -> MmCardDefinition:
	var spell: MmCardDefinition = Scenario.instant(card_name, Scenario.mana_cost(mana_value), [],
		[Scenario.gain_life(1, Scenario.you())])
	var reduction: FixedCostReduction = FixedCostReduction.new()
	reduction.mana = Scenario.mana_cost(mana_value)
	spell.abilities.push_front(reduction)
	return spell


func _card(set_name: String, file_name: String) -> MmCardDefinition:
	return load("%s/%s/%s.card" % [CONTENT_ROOT, set_name, file_name]) as MmCardDefinition


## The Hero in their first main phase with one basic land of [param land_file] in play and
## [param spell] in hand.
func _hero_ready_to_cast(spell: MmCardDefinition, land_file: String) -> MmEngine:
	var cards: Array[MmCardDefinition] = Scenario.deck_of(_alpha(land_file), 20, spell, 20)
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(cards, Scenario.copies(Scenario.vanilla("Card"), 40)),
		func(running: MmEngine) -> bool: return Scenario.ready_in_main(running, 1, 1, spell.name))
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine


func _resolve(engine: MmEngine) -> void:
	Scenario.pass_priority(engine)
	Scenario.pass_priority(engine)


func _setup_with_deck_of(card: MmCardDefinition) -> MmEncounterSetup:
	var deck: Array[MmRunCard] = []
	for _index: int in 20:
		var run_card: MmRunCard = MmRunCard.new()
		run_card.base = card
		deck.append(run_card)
	var setup: MmEncounterSetup = MmEncounterSetup.new()
	setup.hero = MmPlayerSetup.new()
	setup.hero.deck = deck
	setup.villain = MmPlayerSetup.new()
	setup.villain.deck = deck.duplicate()
	setup.starting_player_rule = MmEncounterSetup.StartingPlayerRule.HERO_STARTS
	return setup


func _find_cards(dir_path: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return found
	for file_name: String in dir.get_files():
		if file_name.ends_with(".card"):
			found.append(dir_path.path_join(file_name))
	for sub_dir: String in dir.get_directories():
		found.append_array(_find_cards(dir_path.path_join(sub_dir)))
	return found


func test_teething_wurmlet_takes_a_counter_only_for_the_first_artifact_each_turn() -> void:
	var wurmlet: MmCardDefinition = Scenario.free_copy(_card("the_brothers_war", "teething_wurmlet"))
	var tower: MmCardDefinition = Scenario.free_copy(_alpha("ivory_tower"))
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([wurmlet, tower]), Scenario.cycled([]))
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.play_until_step(running, 1, MmTurn.Step.PRECOMBAT_MAIN) != "":
			return false
		var towers: int = 0
		for card: MmGameObject in running.hero().hand.objects():
			if running.game_state().characteristics_of(card).name == "Ivory Tower":
				towers += 1
		return towers >= 2 and Scenario.card_in_hand(running, running.hero(), "Teething Wurmlet") != -1)
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast_and_resolve(engine, "Teething Wurmlet"), "")
	var id: int = Scenario.permanent_named(engine, engine.hero().id, "Teething Wurmlet")
	var life: int = engine.hero().life

	assert_eq(Scenario.cast_and_resolve(engine, "Ivory Tower"), "")
	_resolve(engine)
	assert_eq(engine.hero().life, life + 1)
	assert_eq(Scenario.counters_on(engine, id, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 1, "The first time it resolved this turn.")

	assert_eq(Scenario.cast_and_resolve(engine, "Ivory Tower"), "")
	_resolve(engine)
	assert_eq(engine.hero().life, life + 2, "It gains life every time.")
	assert_eq(Scenario.counters_on(engine, id, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 1, "Only the first time puts a counter.")


func test_mild_mannered_librarian_becomes_a_werewolf_with_two_counters_and_draws_only_once() -> void:
	# CR 205.1a: a Werewolf instead of a Human. CR 602.5b: only once.
	var librarian: MmCardDefinition = Scenario.free_copy(_card("jumpstart_2022", "mild_mannered_librarian"))
	var free_ability: ActivatedAbility = librarian.abilities[0].duplicate() as ActivatedAbility
	free_ability.mana_cost = Scenario.mana_cost(0)  # A copy: the loaded card is never changed.
	librarian.abilities = [free_ability]
	var hero_creatures: Array[MmCardDefinition] = [librarian]
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_creatures, no_cards)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_creatures, no_cards, no_cards, no_cards, 3,
		MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	var id: int = Scenario.permanent_named(engine, engine.hero().id, "Mild-Mannered Librarian")
	assert_eq(engine.game_state().characteristics_of(engine.game_state().object(id)).subtypes, ["Human"] as Array[String])
	var hand_before: int = engine.hero().hand.size()

	assert_eq(Scenario.activate(engine, id), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var now: MmCharacteristics = engine.game_state().characteristics_of(engine.game_state().object(id))
	assert_eq(now.subtypes, ["Werewolf"] as Array[String])
	assert_eq([now.power, now.toughness], [3, 3])
	assert_eq(engine.hero().hand.size(), hand_before + 1)
	assert_eq(Scenario.activate_index(engine.pending_decision() as PriorityDecision, id), -1, "Activate only once.")


func test_meltstrider_eulogist_draws_when_a_creature_of_its_controllers_dies_with_a_counter_on_it() -> void:
	# The dies trigger's filter sees the creature as it last existed on the battlefield
	# (CR 603.10a), so its +1/+1 counter still counts; one without a counter draws nothing.
	var grown: MmCardDefinition = Scenario.creature("Grown Bear", 2, 2, [Scenario.enters_with_counters(Scenario.constant(1))])
	var hero_creatures: Array[MmCardDefinition] = [Scenario.free_copy(_card("edge_of_eternities", "meltstrider_eulogist")),
		grown, Scenario.creature("Bear", 2, 2)]
	var villain_creatures: Array[MmCardDefinition] = [Scenario.creature("Grown Ogre", 3, 3,
		[Scenario.enters_with_counters(Scenario.constant(1))])]
	var held: Array[MmCardDefinition] = [Scenario.free_destroy("Doom"), Scenario.free_destroy("Ruin"),
		Scenario.free_destroy("Wreck")]
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_creatures, villain_creatures, held),
		hero_creatures, villain_creatures, held, [] as Array[MmCardDefinition], 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()

	var hand: int = hero.hand.size()
	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Bear"))]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(hero.hand.size(), hand - 1, "Doom left the hand; the Bear had no counter.")

	hand = hero.hand.size()
	assert_eq(Scenario.cast_and_resolve(engine, "Ruin",
		[MmReference.to_object(Scenario.permanent_named(engine, engine.villain().id, "Grown Ogre"))]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(hero.hand.size(), hand - 1, "A creature you control: the Villain's Ogre draws nothing.")

	hand = hero.hand.size()
	assert_eq(Scenario.cast_and_resolve(engine, "Wreck",
		[MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Grown Bear"))]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(hero.hand.size(), hand, "Wreck left the hand, and the Grown Bear's counter drew a card.")


func test_fear_of_exposure_taps_two_more_untapped_lands_once_its_mana_is_paid() -> void:
	# CR 601.2g-h, engine ADR 0086: the additional cost is asked once the mana is paid, so the
	# three Forests that paid {2}{G} are no longer among the creatures and/or lands to tap.
	var engine: MmEngine = _fear_of_exposure_with_forests(9, 5)
	var hero: MmPlayer = engine.hero()

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, hero, "Fear of Exposure")), "")

	var asked: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_not_null(asked, "The cost asks which two to tap.")
	assert_eq(asked.count, 2)
	var untapped: Array[int] = []
	for forest: int in Scenario.permanents_named(engine, hero.id, "Forest"):
		if not engine.game_state().object(forest).is_tapped:
			untapped.append(forest)
	assert_eq(asked.candidate_ids, untapped, "The two Forests the mana left untapped.")
	assert_eq(engine.submit(untapped), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.permanent_named(engine, hero.id, "Fear of Exposure"), -1)
	for forest: int in Scenario.permanents_named(engine, hero.id, "Forest"):
		assert_true(engine.game_state().object(forest).is_tapped, "All five Forests are tapped.")


## The Hero in their main phase of [param game_turn] with [param lands] Forests and Fear of
## Exposure in hand, from a deck of Forests and Fears.
func _fear_of_exposure_with_forests(game_turn: int, lands: int) -> MmEngine:
	var fear: MmCardDefinition = _card("duskmourn_house_of_horror", "fear_of_exposure")
	var forest: MmCardDefinition = _alpha("forest")
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(Scenario.deck_of(forest, 20, fear, 20),
		Scenario.copies(forest, 40)),
		func(running: MmEngine) -> bool:
			return Scenario.ready_in_main(running, game_turn, lands, fear.name) \
				and Scenario.permanents_named(running, running.hero().id, "Forest").size() == lands)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine


func test_planar_incision_returns_its_target_as_a_new_object_with_a_counter_under_its_owners_control() -> void:
	var engine: MmEngine = Scenario.combat_ready([], [Scenario.free_copy(_alpha("savannah_lions"))],
		[Scenario.free_copy(_card("kamigawa_neon_dynasty", "planar_incision"))])
	assert_not_null(engine, "No seed gave the needed hand.")
	var lions: int = Scenario.permanent_named(engine, engine.villain().id, "Savannah Lions")

	assert_eq(Scenario.cast_and_resolve(engine, "Planar Incision", [MmReference.to_object(lions)]), "")

	var returned: int = Scenario.permanent_named(engine, engine.villain().id, "Savannah Lions")
	assert_ne(returned, -1, "Back under its owner's control.")
	assert_ne(returned, lions, "ADR 0008: a new object.")
	assert_eq(Scenario.counters_on(engine, returned, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 1)
	assert_eq(engine.game_state().exile.objects().size(), 0, "Nothing is left in exile.")


func test_essence_capture_counters_a_creature_spell_and_puts_a_counter_on_a_creature_you_control() -> void:
	var bears: MmCardDefinition = Scenario.free_copy(_alpha("grizzly_bears"))
	var hand: Array[MmCardDefinition] = [Scenario.free_copy(_alpha("savannah_lions")),
		Scenario.free_copy(_card("ravnica_allegiance", "essence_capture"))]
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup([bears], none, hand), [bears], none,
		hand, none, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	var bear: int = Scenario.permanent_named(engine, hero.id, "Grizzly Bears")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, hero, "Savannah Lions")), "")
	var lions: int = Scenario.stack_ids(engine)[0]

	var capture: int = Scenario.card_in_hand(engine, hero, "Essence Capture")
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, capture)), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(lions)), "")
	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanents_named(engine, hero.id, "Savannah Lions").size(), 0, "Countered.")
	assert_true(Scenario.names(engine, hero.graveyard).has("Savannah Lions"))
	assert_eq(Scenario.counters_on(engine, bear, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 1)


func test_curious_inquiry_investigates_whenever_its_creature_deals_combat_damage_to_a_player() -> void:
	var engine: MmEngine = _bears_ready_with(Scenario.free_copy(_card("murders_at_karlov_manor", "curious_inquiry")))
	var hero: MmPlayer = engine.hero()
	var bear: int = Scenario.permanent_named(engine, hero.id, "Grizzly Bears")
	assert_eq(Scenario.cast_and_resolve(engine, "Curious Inquiry", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.pt(engine, bear), [3, 3])
	assert_eq(Scenario.pass_until_step(engine, MmTurn.Step.DECLARE_ATTACKERS), "")

	assert_eq(Scenario.declare_attackers(engine, [bear]), "")
	assert_eq(Scenario.pass_until_step(engine, MmTurn.Step.POSTCOMBAT_MAIN), "")

	assert_eq(engine.villain().life, 17)
	assert_eq(Scenario.permanents_named(engine, hero.id, "Clue Token").size(), 1, "The ability it gave the Bears.")


func test_aquitects_defenses_gives_hexproof_for_the_turn_and_plus_one_plus_two_for_as_long_as_it_stays() -> void:
	var engine: MmEngine = _bears_ready_with(Scenario.free_copy(_card("lorwyn_eclipsed", "aquitects_defenses")))
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")

	assert_eq(Scenario.cast_and_resolve(engine, "Aquitect's Defenses", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_true(Scenario.now(engine, bear).has_ability(HexproofAbility), "Its enters trigger reached the Bears.")
	assert_eq(Scenario.pt(engine, bear), [3, 4])
	Scenario.play_until_game_turn(engine, 4)
	assert_false(Scenario.now(engine, bear).has_ability(HexproofAbility), "Only until end of turn.")
	assert_eq(Scenario.pt(engine, bear), [3, 4])


func test_mightstones_animation_makes_the_artifact_it_enchants_a_four_four_that_is_still_an_artifact() -> void:
	var stone: Array[MmCardDefinition] = [Scenario.free_copy(_card("weatherlight", "mind_stone"))]
	var hand: Array[MmCardDefinition] = [Scenario.free_copy(_card("the_brothers_war", "mightstones_animation"))]
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(stone, none, hand), stone, none, hand,
		none, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	var mind_stone: int = Scenario.permanent_named(engine, hero.id, "Mind Stone")
	var hand_before: int = hero.hand.size()

	assert_eq(Scenario.cast_and_resolve(engine, "Mightstone's Animation", [MmReference.to_object(mind_stone)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var animated: MmCharacteristics = Scenario.now(engine, mind_stone)
	assert_true(animated.has_card_type(MmCardTypes.CardType.CREATURE))
	assert_true(animated.has_card_type(MmCardTypes.CardType.ARTIFACT), "In addition to its other types.")
	assert_eq(Scenario.pt(engine, mind_stone), [4, 4])
	assert_eq(hero.hand.size(), hand_before, "One card cast, one drawn.")


func test_rise_and_shine_for_its_mana_cost_makes_only_its_target_a_four_four_artifact_creature() -> void:
	var engine: MmEngine = _rise_and_shine_ready()
	var hero: MmPlayer = engine.hero()
	var mox: int = Scenario.permanent_named(engine, hero.id, "Mox Sapphire")
	var stone: int = Scenario.permanent_named(engine, hero.id, "Mind Stone")
	var villains_stone: int = Scenario.permanent_named(engine, engine.villain().id, "Mind Stone")
	var rise: int = Scenario.card_in_hand(engine, hero, "Rise and Shine")

	assert_eq(engine.submit(Scenario.cast_index_overloaded(engine.pending_decision() as PriorityDecision, rise, false)), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(stone)), "")
	var payment: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_not_null(payment)
	if payment != null:
		assert_eq([payment.remaining_generic, payment.remaining_symbols], [1, [MmMana.Type.BLUE]], "Its mana cost, {1}{U}.")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var animated: MmCharacteristics = Scenario.now(engine, stone)
	assert_true(animated.has_card_type(MmCardTypes.CardType.CREATURE))
	assert_true(animated.has_card_type(MmCardTypes.CardType.ARTIFACT))
	assert_eq(Scenario.pt(engine, stone), [4, 4], "Base 0/0 with four +1/+1 counters.")
	assert_false(Scenario.now(engine, mox).has_card_type(MmCardTypes.CardType.CREATURE), "Not its target.")
	assert_false(Scenario.now(engine, villains_stone).has_card_type(MmCardTypes.CardType.CREATURE))


func test_rise_and_shine_overloaded_makes_each_noncreature_artifact_you_control_a_four_four_artifact_creature() -> void:
	# Engine ADR 0126: cast for its overload cost, "target" becomes "each" (CR 702.96b).
	var engine: MmEngine = _rise_and_shine_ready()
	var hero: MmPlayer = engine.hero()
	var mox: int = Scenario.permanent_named(engine, hero.id, "Mox Sapphire")
	var stone: int = Scenario.permanent_named(engine, hero.id, "Mind Stone")
	var pool: int = Scenario.permanent_named(engine, hero.id, "Tide Pool")
	var villains_stone: int = Scenario.permanent_named(engine, engine.villain().id, "Mind Stone")
	var rise: int = Scenario.card_in_hand(engine, hero, "Rise and Shine")

	assert_eq(engine.submit(Scenario.cast_index_overloaded(engine.pending_decision() as PriorityDecision, rise)), "")
	assert_false(engine.pending_decision() is ChooseTargetDecision, "Overloaded, it chooses no targets.")
	var payment: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_not_null(payment)
	if payment != null:
		assert_eq([payment.remaining_generic, payment.remaining_symbols], [4, [MmMana.Type.BLUE, MmMana.Type.BLUE]],
			"Its overload cost, {4}{U}{U}, instead of its mana cost.")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	for animated: int in [mox, stone]:
		assert_true(Scenario.now(engine, animated).has_card_type(MmCardTypes.CardType.CREATURE))
		assert_true(Scenario.now(engine, animated).has_card_type(MmCardTypes.CardType.ARTIFACT))
		assert_eq(Scenario.pt(engine, animated), [4, 4], "Base 0/0 with four +1/+1 counters.")
	assert_eq(Scenario.counters_on(engine, pool, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 0, "A creature already, not an artifact.")
	assert_false(Scenario.now(engine, villains_stone).has_card_type(MmCardTypes.CardType.CREATURE), "Not an artifact you control.")


## The Hero in their main phase on Game Turn 3 holding Rise and Shine, with a Mox Sapphire, a
## Mind Stone and a Tide Pool, a creature that taps for {U}{U}{U}{U}{U}{U}, and the Villain
## with a Mind Stone of its own.
func _rise_and_shine_ready() -> MmEngine:
	var pool: MmCardDefinition = Scenario.creature("Tide Pool", 0, 1, [Scenario.tap_for_mana(MmMana.Type.BLUE, 6)])
	var hero_permanents: Array[MmCardDefinition] = [Scenario.free_copy(_alpha("mox_sapphire")),
		Scenario.free_copy(_card("weatherlight", "mind_stone")), pool]
	var villain_permanents: Array[MmCardDefinition] = [Scenario.free_copy(_card("weatherlight", "mind_stone"))]
	var hand: Array[MmCardDefinition] = [_card("modern_horizons_2", "rise_and_shine")]
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hand, villain_permanents)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine


func test_otterball_antics_puts_a_counter_on_its_otter_only_when_cast_from_the_graveyard() -> void:
	# A Pearl Bird ({T}: Add {U}{U}{U}{U}) pays its flashback.
	var bird: Array[MmCardDefinition] = [Scenario.creature("Pearl Bird", 0, 1, [Scenario.tap_for_mana(MmMana.Type.BLUE, 4)])]
	var hand: Array[MmCardDefinition] = [Scenario.free_copy(_card("bloomburrow", "otterball_antics"))]
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(bird, none, hand), bird, none, hand,
		none, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	assert_eq(Scenario.cast_and_resolve(engine, "Otterball Antics"), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	var first: int = Scenario.tokens_on_battlefield(engine)[0]
	assert_eq(Scenario.counters_on(engine, first, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 0, "Cast from the hand.")

	assert_eq(Scenario.cast(engine, Scenario.card_in_graveyard(engine, hero, "Otterball Antics")), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var second: int = Scenario.tokens_on_battlefield(engine)[1]
	assert_eq(Scenario.now(engine, second).name, "Otter Token")
	assert_true(Scenario.now(engine, second).has_ability(ProwessAbility))
	assert_eq(Scenario.counters_on(engine, second, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 1, "Cast with flashback, so from a graveyard.")
	assert_eq(Scenario.counters_on(engine, first, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 0, "Only on the Otter it created.")
	assert_ne(Scenario.card_in_exile(engine, hero, "Otterball Antics"), -1)


## The Hero in their main phase of Game Turn 3 with Grizzly Bears on the battlefield, cast
## on Game Turn 1, and [param aura], costing {0}, in hand.
func _bears_ready_with(aura: MmCardDefinition) -> MmEngine:
	var bears: Array[MmCardDefinition] = [Scenario.free_copy(_alpha("grizzly_bears"))]
	var hand: Array[MmCardDefinition] = [aura]
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(bears, none, hand), bears, none, hand,
		none, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine


func test_clawing_torment_shrinks_only_a_creature_and_drains_the_controller_of_each_permanent_it_enchants() -> void:
	# "Enchant artifact or creature": the -1/-1 and "can't block" apply only while what it
	# enchants is a creature, and the upkeep ability it grants either way, so the Villain
	# loses 1 life for each of their permanents it enchants.
	var villain_cards: Array[MmCardDefinition] = [Scenario.creature("Ogre", 4, 4),
		Scenario.free_copy(_card("weatherlight", "mind_stone"))]
	var held: Array[MmCardDefinition] = [Scenario.free_copy(_card("kamigawa_neon_dynasty", "clawing_torment"))]
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(none, villain_cards, held), none,
		villain_cards, held, none, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	var villain: MmPlayer = engine.villain()
	var ogre: int = Scenario.permanent_named(engine, villain.id, "Ogre")
	var stone: int = Scenario.permanent_named(engine, villain.id, "Mind Stone")

	assert_eq(Scenario.cast_and_resolve(engine, "Clawing Torment", [MmReference.to_object(ogre)]), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Clawing Torment", [MmReference.to_object(stone)]), "")

	assert_eq(Scenario.pt(engine, ogre), [3, 3] as Array[int])
	assert_true(Scenario.now(engine, ogre).has_ability(CantBlockAbility))
	assert_false(Scenario.now(engine, stone).has_card_type(MmCardTypes.CardType.CREATURE))
	assert_true(Scenario.now(engine, stone).abilities.any(func(ability: MmAbility) -> bool:
		return ability is TriggeredAbility), "The Mind Stone has the upkeep ability, though not a creature.")
	assert_eq(Scenario.play_until_game_turn(engine, 5), "")
	assert_eq(villain.life, 18, "One life for each permanent at the Villain's upkeep.")
	assert_eq(engine.hero().life, 20, "\"You\" is the enchanted permanent's controller.")


func test_ghost_lantern_returns_a_creature_card_then_is_cast_from_exile_and_grows_its_creature_as_others_die() -> void:
	# The first Adventurer that is no creature (engine ADR 0078): Bind Spirit sends it on an
	# adventure, and it is cast from exile as the Equipment.
	var lantern: MmCardDefinition = Scenario.free_copy(_card("commander_legends_battle_for_baldurs_gate", "ghost_lantern"))
	lantern.adventure.mana_cost = Scenario.mana_cost(0)
	(lantern.abilities[1] as EquipAbility).mana_cost = Scenario.mana_cost(0)
	var hero_cards: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2), Scenario.creature("Ogre", 4, 4),
		Scenario.creature("Elf", 1, 1)]
	var held: Array[MmCardDefinition] = [lantern, Scenario.free_destroy("Doom"), Scenario.free_destroy("Ruin")]
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_cards, none, held), hero_cards, none,
		held, none, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	var ogre: int = Scenario.permanent_named(engine, hero.id, "Ogre")
	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Bear"))]), "")
	var bear_card: int = Scenario.card_in_graveyard(engine, hero, "Bear")

	assert_eq(Scenario.cast_adventure(engine, Scenario.card_in_hand(engine, hero, "Ghost Lantern"),
		MmReference.to_object(bear_card)), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_ne(Scenario.card_in_hand(engine, hero, "Bear"), -1, "Bind Spirit returned it.")
	var exiled: int = Scenario.card_in_exile(engine, hero, "Ghost Lantern")
	assert_true(engine.game_state().object(exiled).is_on_adventure)
	assert_eq(Scenario.cast(engine, exiled), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	var equipment: int = Scenario.permanent_named(engine, hero.id, "Ghost Lantern")
	assert_eq(Scenario.activate(engine, equipment, [MmReference.to_object(ogre)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Ruin", [MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Elf"))]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.attached_to(engine, equipment), ogre)
	assert_eq(Scenario.counters_on(engine, ogre, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 1, "The Elf died.")


func test_blood_fountain_makes_blood_then_returns_two_creature_cards_from_the_graveyard() -> void:
	var fountain: MmCardDefinition = Scenario.free_copy(_card("innistrad_crimson_vow", "blood_fountain"))
	(fountain.abilities[1] as ActivatedAbility).mana_cost = Scenario.mana_cost(0)
	var hero_cards: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2), Scenario.creature("Ogre", 4, 4)]
	var held: Array[MmCardDefinition] = [fountain, Scenario.free_destroy("Doom"), Scenario.free_destroy("Ruin")]
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_cards, none, held), hero_cards, none,
		held, none, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Bear"))]), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Ruin", [MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Ogre"))]), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Blood Fountain"), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.permanents_named(engine, hero.id, "Blood Token").size(), 1)
	var dead: Array[MmReference] = [MmReference.to_object(Scenario.card_in_graveyard(engine, hero, "Bear")),
		MmReference.to_object(Scenario.card_in_graveyard(engine, hero, "Ogre"))]

	assert_eq(engine.submit(Scenario.activate_index(engine.pending_decision() as PriorityDecision,
		Scenario.permanent_named(engine, hero.id, "Blood Fountain"))), "")
	assert_eq(Scenario.choose_targets(engine, dead), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_hand(engine, hero, "Bear"), -1)
	assert_ne(Scenario.card_in_hand(engine, hero, "Ogre"), -1)
	assert_ne(Scenario.card_in_graveyard(engine, hero, "Blood Fountain"), -1, "Sacrificed to pay for it.")


func test_hopeless_nightmare_strips_and_drains_then_scries_two_once_it_sacrifices_itself() -> void:
	var nightmare: MmCardDefinition = Scenario.free_copy(_card("wilds_of_eldraine", "hopeless_nightmare"))
	(nightmare.abilities[2] as ActivatedAbility).mana_cost = Scenario.mana_cost(0)
	var held: Array[MmCardDefinition] = [nightmare]
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(none, none, held), none, none, held,
		none, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var villain: MmPlayer = engine.villain()
	var villain_hand: int = villain.hand.size()
	assert_eq(Scenario.cast_and_resolve(engine, "Hopeless Nightmare"), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(villain.life, 18)
	assert_eq(villain.hand.size(), villain_hand - 1)

	assert_eq(Scenario.activate(engine, Scenario.permanent_named(engine, engine.hero().id, "Hopeless Nightmare")), "")
	assert_eq(Scenario.pass_to_scry(engine), "")

	assert_eq((engine.pending_decision() as ScryDecision).card_ids.size(), 2, "Its own trigger, from the graveyard.")
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Hopeless Nightmare"), -1)


func test_desperate_measures_draws_two_only_when_its_creature_dies_under_your_control() -> void:
	# "When it dies under your control this turn": the Villain's Elf, made 2/0, dies under the
	# Villain's control, so nothing is drawn; the Hero's Bear, destroyed later that turn, does.
	var bears: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2)]
	var elves: Array[MmCardDefinition] = [Scenario.creature("Elf", 1, 1)]
	var held: Array[MmCardDefinition] = [Scenario.free_copy(_card("tarkir_dragonstorm", "desperate_measures")),
		Scenario.free_copy(_card("tarkir_dragonstorm", "desperate_measures")), Scenario.free_destroy("Doom")]
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(bears, elves, held), bears, elves, held,
		[], 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	var hero: MmPlayer = engine.hero()
	var bear: int = Scenario.permanent_named(engine, hero.id, "Bear")
	var elf: int = Scenario.permanent_named(engine, engine.villain().id, "Elf")

	assert_eq(Scenario.cast_and_resolve(engine, "Desperate Measures", [MmReference.to_object(elf)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Elf"), -1)
	var hand: int = hero.hand.size()
	assert_eq(Scenario.cast_and_resolve(engine, "Desperate Measures", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.pt(engine, bear), [3, 1])
	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(hero.hand.size(), hand - 2 + 2, "Two cast from the hand, two drawn for the Bear alone.")


func test_black_suns_twilight_returns_a_creature_card_tapped_only_when_x_is_five_or_more() -> void:
	var twilight: MmCardDefinition = Scenario.free_copy(_card("phyrexia_all_will_be_one", "black_suns_twilight"))
	twilight.mana_cost = Scenario.x_cost()
	var hero_cards: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2),
		Scenario.creature("Pearl Bird", 0, 1, [Scenario.tap_for_mana(MmMana.Type.BLACK, 9)])]
	var ogres: Array[MmCardDefinition] = [Scenario.creature("Ogre", 4, 4)]
	var held: Array[MmCardDefinition] = [twilight, twilight.duplicate(true), Scenario.free_destroy("Doom")]
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_cards, ogres, held), hero_cards,
		ogres, held, [], 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	var hero: MmPlayer = engine.hero()
	var ogre: int = Scenario.permanent_named(engine, engine.villain().id, "Ogre")
	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Bear"))]), "")

	assert_eq(_cast_twilight(engine, 4, [MmReference.to_object(ogre)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Ogre"), -1, "-4/-4.")
	assert_ne(Scenario.card_in_graveyard(engine, hero, "Bear"), -1, "X is 4, so nothing returns.")

	assert_eq(_cast_twilight(engine, 5, []), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var bear: int = Scenario.permanent_named(engine, hero.id, "Bear")
	assert_ne(bear, -1, "X is 5, so the Bear returns, with no target needed.")
	assert_true(engine.game_state().object(bear).is_tapped)



func test_rabid_attack_pumps_each_chosen_creature_and_draws_a_card_for_each_that_dies() -> void:
	var hero_cards: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2), Scenario.creature("Elf", 1, 1),
		Scenario.creature("Ogre", 4, 4)]
	var held: Array[MmCardDefinition] = [Scenario.free_copy(_card("secrets_of_strixhaven", "rabid_attack")),
		Scenario.free_destroy("Doom"), Scenario.free_destroy("Ruin"), Scenario.free_destroy("Wreck")]
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(hero_cards, [], held), hero_cards, [],
		held, [], 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	var bear: int = Scenario.permanent_named(engine, hero.id, "Bear")
	var elf: int = Scenario.permanent_named(engine, hero.id, "Elf")
	var ogre: int = Scenario.permanent_named(engine, hero.id, "Ogre")
	assert_eq(Scenario.cast_up_to(engine, Scenario.card_in_hand(engine, hero, "Rabid Attack"),
		[MmReference.to_object(bear), MmReference.to_object(elf)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.pt(engine, bear), [3, 2])
	assert_eq(Scenario.pt(engine, elf), [2, 1])
	assert_eq(Scenario.pt(engine, ogre), [4, 4], "Not chosen.")
	var hand: int = hero.hand.size()

	for doomed: Array in [["Doom", bear], ["Ruin", elf], ["Wreck", ogre]]:
		assert_eq(Scenario.cast_and_resolve(engine, doomed[0], [MmReference.to_object(doomed[1])]), "")
		assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(hero.hand.size(), hand - 3 + 2, "A card for the Bear and the Elf, none for the Ogre.")


func test_dream_eater_surveils_four_then_may_return_a_nonland_permanent_an_opponent_controls() -> void:
	var held: Array[MmCardDefinition] = [Scenario.free_copy(_card("guilds_of_ravnica", "dream_eater"))]
	var villain_creatures: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2)]
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(none, villain_creatures, held), none,
		villain_creatures, held, none, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	var villain: MmPlayer = engine.villain()
	var bear: int = Scenario.permanent_named(engine, villain.id, "Bear")
	var graveyard: int = hero.graveyard.size()
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, hero, "Dream Eater")), "")
	assert_eq(Scenario.pass_to_surveil(engine), "")
	var asked: SurveilDecision = engine.pending_decision() as SurveilDecision
	assert_eq(asked.card_ids.size(), 4)

	assert_eq(engine.submit([[asked.card_ids[0]], asked.card_ids.slice(1)]), "")

	assert_eq(hero.graveyard.size(), graveyard + 1, "The surveil is done before the reflexive trigger.")
	var decision: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_not_null(decision, "CR 603.12: \"When you do\" follows the surveil, with no \"you may\" before it.")
	assert_eq(decision.candidates.size(), 1, "Only the Villain's nonland permanent.")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(bear)), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_ne(Scenario.card_in_hand(engine, villain, "Bear"), -1, "Returned to its owner's hand.")

## Casts Black Sun's Twilight from the Hero's hand with [param x], choosing [param targets]
## for its "up to one target creature", and pays from the Pearl Bird's mana.
func _cast_twilight(engine: MmEngine, x: int, targets: Array[MmReference]) -> String:
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	var error: String = engine.submit(Scenario.cast_index(decision,
		Scenario.card_in_hand(engine, engine.hero(), "Black Sun's Twilight")))
	if error == "":
		error = Scenario.choose_cast_x(engine, x)
	if error == "":
		error = Scenario.choose_targets(engine, targets)
	return error if error != "" else Scenario.auto_pay(engine)


func test_two_handed_axe_doubles_the_power_of_the_creature_it_equips_as_that_creature_attacks() -> void:
	# The first "Whenever equipped creature attacks": an attack trigger whose filter is what
	# the Equipment is attached to, so the other attacker triggers nothing.
	var rock: MmCardDefinition = Scenario.artifact("Rock", [Scenario.tap_for_mana(MmMana.Type.RED, 2)])
	var permanents: Array[MmCardDefinition] = [Scenario.free_copy(_alpha("grizzly_bears")),
		Scenario.free_copy(_alpha("savannah_lions")),
		Scenario.free_copy(_card("commander_legends_battle_for_baldurs_gate", "two_handed_axe")), rock]
	var engine: MmEngine = Scenario.hero_main(permanents, [] as Array[MmCardDefinition])
	assert_not_null(engine, "No seed gave the needed board.")
	var hero_id: int = engine.hero().id
	var bear: int = Scenario.permanent_named(engine, hero_id, "Grizzly Bears")
	var lion: int = Scenario.permanent_named(engine, hero_id, "Savannah Lions")
	assert_eq(Scenario.equip_and_resolve(engine, Scenario.permanent_named(engine, hero_id, "Two-Handed Axe"), bear), "")
	assert_eq(Scenario.pt(engine, bear), [2, 2], "On its own it gives nothing.")

	assert_eq(Scenario.play_until_step(engine, 3, MmTurn.Step.DECLARE_ATTACKERS), "")
	assert_eq(Scenario.declare_attackers(engine, [lion]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(_triggers_of(engine, "Two-Handed Axe"), 0, "Another creature's attack triggers nothing.")

	assert_eq(Scenario.play_until_step(engine, 5, MmTurn.Step.DECLARE_ATTACKERS), "")
	assert_eq(Scenario.declare_attackers(engine, [bear, lion]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_triggers_of(engine, "Two-Handed Axe"), 1, "Once, for the equipped creature.")
	assert_eq(Scenario.pt(engine, bear), [4, 2])
	assert_eq(Scenario.pt(engine, lion), [2, 1])
	assert_eq(Scenario.play_until_game_turn(engine, 6), "")
	assert_eq(Scenario.pt(engine, bear), [2, 2], "Until end of turn.")


func test_tormentors_helm_has_its_creature_deal_one_to_defending_player_once_however_many_block_it() -> void:
	# The first "Whenever equipped creature becomes blocked" (engine ADR 0017's third addendum):
	# the attacker the Helm is attached to, not the other, and "it deals" is that creature.
	var rock: MmCardDefinition = Scenario.artifact("Rock", [Scenario.tap_for_mana(MmMana.Type.RED, 2)])
	var permanents: Array[MmCardDefinition] = [Scenario.free_copy(_alpha("grizzly_bears")),
		Scenario.free_copy(_alpha("savannah_lions")), Scenario.free_copy(_card("kaldheim", "tormentors_helm")), rock]
	var walls: Array[MmCardDefinition] = Scenario.copies(Scenario.creature("Wall", 0, 4), 3)
	var engine: MmEngine = Scenario.hero_main(permanents, [] as Array[MmCardDefinition], walls)
	assert_not_null(engine, "No seed gave the needed board.")
	var hero_id: int = engine.hero().id
	var bear: int = Scenario.permanent_named(engine, hero_id, "Grizzly Bears")
	var lion: int = Scenario.permanent_named(engine, hero_id, "Savannah Lions")
	assert_eq(Scenario.equip_and_resolve(engine, Scenario.permanent_named(engine, hero_id, "Tormentor's Helm"), bear), "")
	assert_eq(Scenario.pt(engine, bear), [3, 3])
	assert_eq(Scenario.play_until_step(engine, 3, MmTurn.Step.DECLARE_ATTACKERS), "")
	assert_eq(Scenario.declare_attackers(engine, [bear, lion]), "")
	assert_eq(Scenario.pass_to_blockers(engine), "")
	var wall_ids: Array[int] = Scenario.permanents_named(engine, engine.villain().id, "Wall")
	var life: int = engine.villain().life

	assert_eq(Scenario.declare_blockers(engine, [[wall_ids[0], bear], [wall_ids[1], bear], [wall_ids[2], lion]]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_triggers_of(engine, "Tormentor's Helm"), 1, "Once, for the equipped creature, however many block it.")
	assert_eq(engine.villain().life, life - 1)
	var dealt: Array[MmEvent] = Scenario.events_of(engine, DamageEvent).filter(func(event: MmEvent) -> bool:
		return not (event as DamageEvent).is_combat)
	assert_eq((dealt.back() as DamageEvent).source_object_id, bear, "\"It deals\": the equipped creature.")


func test_simian_sling_deals_one_to_defending_player_when_it_or_the_creature_it_is_reconfigured_onto_becomes_blocked() -> void:
	# The first "Whenever this creature or equipped creature becomes blocked": the Sling's own
	# block while it is a creature, then once reconfigured its creature's, never another attacker's.
	var rock: MmCardDefinition = Scenario.artifact("Rock", [Scenario.tap_for_mana(MmMana.Type.RED, 2)])
	var permanents: Array[MmCardDefinition] = [Scenario.free_copy(_alpha("grizzly_bears")),
		Scenario.free_copy(_alpha("savannah_lions")),
		Scenario.free_copy(_card("kamigawa_neon_dynasty", "simian_sling")), rock]
	var walls: Array[MmCardDefinition] = Scenario.copies(Scenario.creature("Wall", 0, 4), 3)
	var engine: MmEngine = Scenario.hero_main(permanents, [] as Array[MmCardDefinition], walls)
	assert_not_null(engine, "No seed gave the needed board.")
	var hero_id: int = engine.hero().id
	var bear: int = Scenario.permanent_named(engine, hero_id, "Grizzly Bears")
	var lion: int = Scenario.permanent_named(engine, hero_id, "Savannah Lions")
	var sling: int = Scenario.permanent_named(engine, hero_id, "Simian Sling")
	var wall_ids: Array[int] = Scenario.permanents_named(engine, engine.villain().id, "Wall")

	assert_eq(Scenario.play_until_step(engine, 3, MmTurn.Step.DECLARE_ATTACKERS), "")
	assert_eq(Scenario.declare_attackers(engine, [sling, lion]), "")
	assert_eq(Scenario.pass_to_blockers(engine), "")
	var life: int = engine.villain().life
	assert_eq(Scenario.declare_blockers(engine, [[wall_ids[0], sling], [wall_ids[1], lion]]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(_triggers_of(engine, "Simian Sling"), 1, "Once, for the Sling itself, not the Lions.")
	assert_eq(engine.villain().life, life - 1)
	var dealt: Array[MmEvent] = Scenario.events_of(engine, DamageEvent).filter(func(event: MmEvent) -> bool:
		return not (event as DamageEvent).is_combat)
	assert_eq((dealt.back() as DamageEvent).source_object_id, sling, "\"It deals\": the Sling.")

	assert_eq(Scenario.play_until_step(engine, 5, MmTurn.Step.PRECOMBAT_MAIN), "")
	assert_eq(Scenario.equip_and_resolve(engine, sling, bear), "", "Reconfigure {2}, paid by the Rock.")
	assert_eq(Scenario.attached_to(engine, sling), bear)
	assert_eq(Scenario.pt(engine, bear), [3, 3])
	assert_eq(Scenario.play_until_step(engine, 5, MmTurn.Step.DECLARE_ATTACKERS), "")
	assert_eq(Scenario.declare_attackers(engine, [bear, lion]), "")
	assert_eq(Scenario.pass_to_blockers(engine), "")
	life = engine.villain().life
	assert_eq(Scenario.declare_blockers(engine, [[wall_ids[0], bear], [wall_ids[1], bear], [wall_ids[2], lion]]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(_triggers_of(engine, "Simian Sling"), 2, "Once more, for the equipped creature, however many block it.")
	assert_eq(engine.villain().life, life - 1)
	dealt = Scenario.events_of(engine, DamageEvent).filter(func(event: MmEvent) -> bool:
		return not (event as DamageEvent).is_combat)
	assert_eq((dealt.back() as DamageEvent).source_object_id, bear, "\"It deals\": the equipped creature.")


func test_abundant_growth_draws_a_card_and_lets_the_land_it_enchants_add_one_mana_of_any_color() -> void:
	# The first Aura that grants a mana ability: the land it enchants taps for it as for its own.
	var hand: Array[MmCardDefinition] = [Scenario.free_copy(_card("avacyn_restored", "abundant_growth")), _alpha("forest")]
	var engine: MmEngine = Scenario.hero_main([] as Array[MmCardDefinition], hand)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	var forest: int = Scenario.card_in_hand(engine, hero, "Forest")
	assert_eq(engine.submit(Scenario.play_land_index(engine.pending_decision() as PriorityDecision, forest)), "")
	var land: int = Scenario.permanent_named(engine, hero.id, "Forest")
	var held: int = hero.hand.size()

	assert_eq(Scenario.cast_and_resolve(engine, "Abundant Growth", [MmReference.to_object(land)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(hero.hand.size(), held, "One card cast, one drawn.")
	assert_eq(Scenario.attached_to(engine, Scenario.permanent_named(engine, hero.id, "Abundant Growth")), land)
	assert_eq(Scenario.activate_for(engine, land, MmMana.Type.RED), "")
	assert_eq(hero.mana_pool()[0].type, MmMana.Type.RED)


func test_pitiless_fists_has_the_creature_it_enchants_fight_with_its_plus_two_plus_two() -> void:
	# The Aura is attached as it enters, so its creature fights as a 4/4: it kills the 3/3
	# Ogre and survives the 3 damage a 2/2 would not.
	var engine: MmEngine = Scenario.hero_main([Scenario.free_copy(_alpha("grizzly_bears"))],
		[Scenario.free_copy(_card("lorwyn_eclipsed", "pitiless_fists"))], [Scenario.creature("Ogre", 3, 3)])
	assert_not_null(engine, "No seed gave the needed hands.")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")

	assert_eq(Scenario.cast_and_resolve(engine, "Pitiless Fists", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Ogre"), -1, "The Bears dealt it 4.")
	assert_eq(Scenario.pt(engine, bear), [4, 4])
	assert_eq(engine.game_state().object(bear).damage_marked, 3, "The Ogre dealt it 3.")


func test_curse_of_the_werefox_has_the_creature_its_monster_role_went_on_fight_with_the_role() -> void:
	# "When you do, that creature fights ...": the reflexive ability is about the spell's
	# target and chooses its own once the Role is on it, so the Bears fight as a 3/3: they
	# kill the 2/3 Wall and survive the 2 damage it deals.
	var engine: MmEngine = Scenario.hero_main([Scenario.free_copy(_alpha("grizzly_bears"))],
		[Scenario.free_copy(_card("wilds_of_eldraine", "curse_of_the_werefox"))], [Scenario.creature("Wall", 2, 3)])
	assert_not_null(engine, "No seed gave the needed hands.")
	var hero_id: int = engine.hero().id
	var bear: int = Scenario.permanent_named(engine, hero_id, "Grizzly Bears")
	var wall: int = Scenario.permanent_named(engine, engine.villain().id, "Wall")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Curse of the Werefox"),
		[MmReference.to_object(bear)]), "")
	assert_eq(Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.pending_decision() is ChooseTargetsDecision), "")
	assert_eq(Scenario.attached_to(engine, Scenario.permanent_named(engine, hero_id, "Monster Role")), bear,
		"The Role is on the Bears before the fight's target is chosen.")
	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(wall)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Wall"), -1, "The Bears dealt it 3.")
	assert_eq(Scenario.pt(engine, bear), [3, 3])
	assert_eq(engine.game_state().object(bear).damage_marked, 2, "The Wall dealt it 2.")


func test_network_terminal_loots_by_tapping_another_artifact_never_itself() -> void:
	# "{1}, {T}, Tap another untapped artifact you control": with no other artifact its draw is
	# not offered, though the Terminal is an untapped artifact itself until its {T} is paid.
	var permanents: Array[MmCardDefinition] = [Scenario.free_copy(_card("kamigawa_neon_dynasty", "network_terminal")),
		Scenario.mana_bird()]
	var engine: MmEngine = Scenario.hero_main(permanents, [Scenario.artifact("Bauble", [])])
	assert_not_null(engine, "No seed gave the needed board.")
	var hero: MmPlayer = engine.hero()
	var terminal: int = Scenario.permanent_named(engine, hero.id, "Network Terminal")
	assert_eq(Scenario.activate_ability(engine, terminal, 1), "Object %d has no ability 1 to activate." % terminal,
		"No other artifact to tap.")

	assert_eq(Scenario.cast_and_resolve(engine, "Bauble"), "")
	var bauble: int = Scenario.permanent_named(engine, hero.id, "Bauble")
	var held: int = hero.hand.size()
	var graveyard: int = hero.graveyard.size()
	assert_eq(Scenario.activate_ability(engine, terminal, 1), "")
	var asked: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_not_null(asked, "CR 601.2h: the artifact to tap is asked before the mana.")
	assert_eq(asked.candidate_ids, [bauble] as Array[int], "Another artifact, never the Terminal.")
	assert_eq(engine.submit([bauble] as Array[int]), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_true(engine.game_state().object(bauble).is_tapped, "The other artifact paid for it.")
	assert_true(engine.game_state().object(terminal).is_tapped)
	assert_eq(hero.hand.size(), held, "Draw a card, then discard a card.")
	assert_eq(hero.graveyard.size(), graveyard + 1)


func test_sawblade_skinripper_deals_damage_at_your_end_step_equal_to_the_permanents_you_sacrificed() -> void:
	# The first count of the permanents sacrificed this turn (engine ADR 0095's second
	# addendum). Its "if" is an intervening one, so a turn with no sacrifice triggers nothing.
	var permanents: Array[MmCardDefinition] = [Scenario.free_copy(_card("duskmourn_house_of_horror", "sawblade_skinripper")),
		Scenario.free_copy(_alpha("grizzly_bears")), Scenario.enchantment("Charm", []),
		Scenario.artifact("Rock", [Scenario.tap_for_mana(MmMana.Type.RED, 2)]),
		Scenario.artifact("Stone", [Scenario.tap_for_mana(MmMana.Type.RED, 2)])]
	var engine: MmEngine = Scenario.hero_main(permanents, [] as Array[MmCardDefinition])
	assert_not_null(engine, "No seed gave the needed board.")
	var hero_id: int = engine.hero().id
	var skinripper: int = Scenario.permanent_named(engine, hero_id, "Sawblade Skinripper")
	var bear: int = Scenario.permanent_named(engine, hero_id, "Grizzly Bears")
	var charm: int = Scenario.permanent_named(engine, hero_id, "Charm")
	assert_eq(Scenario.play_until_step(engine, 3, MmTurn.Step.END), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(_triggers_of(engine, "Sawblade Skinripper"), 0, "Nothing sacrificed this turn.")

	assert_eq(Scenario.play_until_step(engine, 5, MmTurn.Step.PRECOMBAT_MAIN), "")
	assert_eq(Scenario.activate(engine, skinripper), "")
	var asked: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_not_null(asked)
	var candidates: Array[int] = asked.candidate_ids.duplicate()
	candidates.sort()
	assert_eq(candidates, [bear, charm] as Array[int], "Another creature or enchantment: not itself, nor an artifact.")
	assert_eq(engine.submit([bear] as Array[int]), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.activate(engine, skinripper), "")
	assert_eq(engine.submit([charm] as Array[int]), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.counters_on(engine, skinripper, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 2)

	assert_eq(Scenario.play_until_step(engine, 5, MmTurn.Step.END), "")
	var life: int = engine.villain().life
	assert_eq(Scenario.choose_target(engine, MmReference.to_player(engine.villain().id)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_triggers_of(engine, "Sawblade Skinripper"), 1)
	assert_eq(engine.villain().life, life - 2, "The Bear and the Charm.")


func test_reverberating_summons_becomes_a_monk_after_two_spells_and_trades_the_hand_for_two_cards() -> void:
	# The first count of the spells cast this turn (engine ADR 0095's third addendum), and
	# the first "Discard your hand" (engine ADR 0088's sixth addendum).
	var permanents: Array[MmCardDefinition] = [Scenario.free_copy(_card("tarkir_dragonstorm", "reverberating_summons")),
		Scenario.artifact("Rock", [Scenario.tap_for_mana(MmMana.Type.RED, 2)])]
	var hand: Array[MmCardDefinition] = [_gift("Gift"), _gift("Second Gift"), _gift("Third Gift")]
	var engine: MmEngine = Scenario.hero_main(permanents, hand)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	var summons: int = Scenario.permanent_named(engine, hero.id, "Reverberating Summons")
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.play_until_step(engine, 3, MmTurn.Step.BEGINNING_OF_COMBAT), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_false(Scenario.now(engine, summons).has_card_type(MmCardTypes.CardType.CREATURE), "One spell is not two.")

	assert_eq(Scenario.play_until_step(engine, 5, MmTurn.Step.PRECOMBAT_MAIN), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Second Gift"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Third Gift"), "")
	assert_eq(Scenario.play_until_step(engine, 5, MmTurn.Step.BEGINNING_OF_COMBAT), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	var monk: MmCharacteristics = Scenario.now(engine, summons)
	assert_true(monk.has_card_type(MmCardTypes.CardType.CREATURE))
	assert_true(monk.has_card_type(MmCardTypes.CardType.ENCHANTMENT), "Still an enchantment.")
	assert_true(monk.has_subtype("Monk"))
	assert_true(monk.has_ability(HasteAbility))
	assert_eq(Scenario.pt(engine, summons), [3, 3])

	assert_eq(Scenario.play_until_step(engine, 5, MmTurn.Step.POSTCOMBAT_MAIN), "")
	var graveyard: int = hero.graveyard.size()
	var held: int = hero.hand.size()
	assert_eq(Scenario.activate(engine, summons), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(hero.hand.size(), 2, "The whole hand discarded, two cards drawn.")
	assert_eq(hero.graveyard.size(), graveyard + held + 1, "And the Summons sacrificed.")
	assert_ne(Scenario.card_in_graveyard(engine, hero, "Reverberating Summons"), -1)


## An instant costing {0}: "You gain 1 life."
func _gift(card_name: String) -> MmCardDefinition:
	return Scenario.instant(card_name, Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])


func test_refurbished_familiar_makes_an_opponent_discard_their_last_card_and_draws_nothing() -> void:
	# The condition is read before the discard (CR 608.2c), so the hand it empties is not
	# an opponent who couldn't.
	var engine: MmEngine = _familiar_entering_against_a_hand_of(1)
	var held: int = engine.hero().hand.size()

	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().hand.size(), 0)
	assert_eq(engine.villain().graveyard.size(), 1, "They discarded the one card they held.")
	assert_eq(engine.hero().hand.size(), held, "They could discard, so no card is drawn.")


func test_refurbished_familiar_draws_a_card_for_an_opponent_with_none_to_discard() -> void:
	var engine: MmEngine = _familiar_entering_against_a_hand_of(0)
	var held: int = engine.hero().hand.size()

	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().graveyard.size(), 0)
	assert_eq(engine.hero().hand.size(), held + 1, "For each opponent who can't, you draw a card.")


## The Hero's first main phase, Refurbished Familiar just cast and its enters trigger not yet
## resolved, the Villain holding [param villain_hand] cards.
func _familiar_entering_against_a_hand_of(villain_hand: int) -> MmEngine:
	var familiar: MmCardDefinition = Scenario.free_copy(_card("modern_horizons_3", "refurbished_familiar"))
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([familiar]), Scenario.cycled([]))
	setup.villain.opening_hand_size = villain_hand
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		return Scenario.play_until_step(running, 1, MmTurn.Step.PRECOMBAT_MAIN) == "" \
			and Scenario.cast_and_resolve(running, "Refurbished Familiar") == "")
	assert_not_null(engine, "No seed cast the Familiar in the Hero's first main phase.")
	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Refurbished Familiar"), -1)
	assert_eq(engine.villain().hand.size(), villain_hand)
	assert_eq(engine.villain().graveyard.size(), 0)
	return engine


func test_redtooth_vanguard_returns_from_the_graveyard_to_hand_for_two_when_an_enchantment_you_control_enters() -> void:
	# A ZoneChangeTrigger that works only from the graveyard: with the Vanguard on the
	# battlefield the Glyph entering asks nothing; once it has died, the Sigil entering
	# asks for {2}, and paying returns it to its owner's hand.
	var engine: MmEngine = Scenario.hero_main([Scenario.free_copy(_card("wilds_of_eldraine", "redtooth_vanguard")),
		Scenario.mana_bird()], [Scenario.enchantment("Glyph", []), Scenario.free_shock("Zap", 1),
		Scenario.enchantment("Sigil", [])])
	assert_not_null(engine, "No seed gave the needed hands.")
	var hero: MmPlayer = engine.hero()
	var vanguard: int = Scenario.permanent_named(engine, hero.id, "Redtooth Vanguard")

	assert_eq(Scenario.cast_and_resolve(engine, "Glyph"), "")
	assert_true(engine.pending_decision() is PriorityDecision, "On the battlefield it triggers nothing.")
	assert_eq(engine.game_state().stack.size(), 0)
	assert_eq(Scenario.cast_and_resolve(engine, "Zap", [MmReference.to_object(vanguard)]), "")
	assert_ne(Scenario.card_in_graveyard(engine, hero, "Redtooth Vanguard"), -1, "The 3/1 died.")

	assert_eq(Scenario.cast_and_resolve(engine, "Sigil"), "")
	assert_eq(Scenario.pass_to_pay_or_not(engine), "")
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_hand(engine, hero, "Redtooth Vanguard"), -1, "It returned to its owner's hand.")
	assert_eq(Scenario.card_in_graveyard(engine, hero, "Redtooth Vanguard"), -1)


func test_explorers_cache_moves_its_counter_and_gets_one_for_each_creature_you_control_that_dies_with_one() -> void:
	# The dies trigger's filter reads the creature as it last existed on the battlefield
	# (CR 603.10a), counters and all: the Hero's Elf with none and the Villain's Orc with one
	# add nothing; the Bear, given the Cache's counter, adds it back.
	var plus: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
	var hero_permanents: Array[MmCardDefinition] = [
		Scenario.free_copy(_card("the_lost_caverns_of_ixalan", "explorers_cache")),
		Scenario.creature("Bear", 2, 2), Scenario.creature("Elf", 2, 2)]
	var engine: MmEngine = Scenario.hero_main(hero_permanents,
		[Scenario.free_counters("Growth", plus, 1), Scenario.free_destroy("Doom"), Scenario.free_destroy("Doom"),
			Scenario.free_destroy("Doom")], [Scenario.creature("Orc", 2, 2)])
	assert_not_null(engine, "No seed gave the needed hands.")
	var hero: MmPlayer = engine.hero()
	var cache: int = Scenario.permanent_named(engine, hero.id, "Explorer's Cache")
	var bear: int = Scenario.permanent_named(engine, hero.id, "Bear")
	var elf: int = Scenario.permanent_named(engine, hero.id, "Elf")
	var orc: int = Scenario.permanent_named(engine, engine.villain().id, "Orc")
	assert_eq(Scenario.counters_on(engine, cache, plus), 2, "It enters with two.")

	assert_eq(Scenario.activate(engine, cache, [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.counters_on(engine, cache, plus), 1)
	assert_eq(Scenario.pt(engine, bear), [3, 3])
	assert_eq(Scenario.cast_and_resolve(engine, "Growth", [MmReference.to_object(orc)]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(elf)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.counters_on(engine, cache, plus), 1, "The Elf had no counter.")
	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(orc)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.counters_on(engine, cache, plus), 1, "The Orc was not the Hero's.")
	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, cache, plus), 2, "The Bear died with a counter on it.")
