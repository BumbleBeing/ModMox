extends GutTest
## The Agent casts what a cost reduction lets it afford (ADR 0050): what it may cast comes
## from the engine's legal actions, which pay the reduced cost, so it needs no rule of its own.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const Step := MmTurn.Step
const W: MmMana.Type = MmMana.Type.WHITE


func test_a_pump_with_affinity_is_cast_for_its_reduced_cost_to_win_a_fight() -> void:
	var claws: MmCardDefinition = Scenario.instant("Claws", Scenario.mana_cost(2, [W, W]), [],
		[Scenario.until_end_of_turn(Scenario.modify_pt(2, 2, Scenario.each_creature(ControlledByFilter.new())))])
	claws.abilities.push_front(Scenario.affinity(Scenario.has_subtype("Cat")))
	var engine: MmEngine = AiScenario.ready_with([_lion(), _lion(), Scenario.elf(), Scenario.elf()],
		[AiScenario.free_alpha("hill_giant")], [claws], [], Step.DECLARE_ATTACKERS)
	assert_not_null(engine)
	var cats: Array[int] = Scenario.permanents_named(engine, engine.hero().id, "Lion")
	var giant: int = Scenario.permanent_named(engine, engine.villain().id, "Hill Giant")
	engine.submit([cats[0]])
	Scenario.pass_to_blockers(engine)
	engine.submit([[giant, cats[0]]])
	AiScenario.pass_to(engine, engine.hero().id, PriorityDecision)
	var agent: AiAgent = AiAgent.new()

	var play: int = AiScenario.ask(engine, agent)

	assert_eq(AiScenario.cast_name(engine, play), "Claws", "Two Elves pay {W}{W}, all {2}{W}{W} costs with two Cats.")


func test_an_untapped_land_is_played_when_its_mana_casts_a_spell_at_its_reduced_cost() -> void:
	# The Hero controls an Island and a Mountain, so the Horror's {3}{B} costs {1}{B}: the
	# Swamp's mana casts it this turn, though its printed cost would still be out of reach.
	var horror: MmCardDefinition = Scenario.creature("Horror", 4, 4, [], Scenario.mana_cost(3, [MmMana.Type.BLACK]))
	horror.abilities.push_front(Scenario.cost_reduction(Scenario.domain()))
	var hand: Array[MmCardDefinition] = [Scenario.free_land_fetch(), Scenario.tapped_dual_land("Plains", "Forest"),
		Scenario.basic_land("Swamp"), horror]
	var library: Array[MmCardDefinition] = [Scenario.basic_land("Island"), Scenario.basic_land("Mountain")]
	var none: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(none, none, hand + library)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, none, none, hand, none, 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.fetch_lands(engine, ["Island", "Mountain"]), "")
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())

	var play: PlayLandAction = AiScenario.action_at(engine, AiScenario.ask(engine, agent)) as PlayLandAction

	assert_not_null(play)
	assert_eq(engine.game_state().characteristics_of(engine.game_state().object(play.object_id)).name, "Swamp")


func test_a_second_spell_made_cheaper_by_a_permanent_is_cast_with_the_mana_left() -> void:
	# Engine ADR 0050's addendum: the Ringer makes the second spell each turn cost {1} less,
	# so the one Elf left after the first Footman pays another's {1}{W} as {W}.
	var footman: MmCardDefinition = Scenario.creature("Footman", 2, 2, [], Scenario.mana_cost(1, [W]))
	var engine: MmEngine = AiScenario.ready_with([Scenario.ringer(), Scenario.elf(), Scenario.elf(), Scenario.elf()],
		[], [footman])
	assert_not_null(engine)
	assert_eq(Scenario.cast_and_resolve(engine, "Footman"), "")
	assert_ne(Scenario.card_in_hand(engine, engine.hero(), "Footman"), -1, "The cycled deck dealt more than one.")
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())

	var play: int = AiScenario.ask(engine, agent)

	assert_eq(AiScenario.cast_name(engine, play), "Footman")


func test_a_spell_cheaper_once_another_was_cast_is_cast_with_the_mana_left() -> void:
	# Engine ADR 0050's addendum: after a Footman, the Titan's {4}{W} costs {1}{W}, which the
	# two Elves left pay.
	var footman: MmCardDefinition = Scenario.creature("Footman", 2, 2, [], Scenario.mana_cost(0, [W]))
	var engine: MmEngine = AiScenario.ready_with([Scenario.elf(), Scenario.elf(), Scenario.elf()], [],
		[footman, Scenario.titan()])
	assert_not_null(engine)
	assert_eq(Scenario.cast_and_resolve(engine, "Footman"), "")
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())

	var play: int = AiScenario.ask(engine, agent)

	assert_eq(AiScenario.cast_name(engine, play), "Titan")


func test_a_creature_cheaper_for_each_differently_named_land_is_cast_with_the_mana_there_is() -> void:
	# Fungal Colossus's "costs {X} less, where X is the number of differently named lands you
	# control": with a Plains, an Island, a Forest and a Mountain, its {6}{W} costs {2}{W} or
	# less, which those lands pay.
	var colossus: MmCardDefinition = Scenario.creature("Colossus", 5, 5,
		[Scenario.cost_reduction(Scenario.differently_named_lands())], Scenario.mana_cost(6, [W]))
	var hand: Array[MmCardDefinition] = [Scenario.free_land_fetch(), colossus]
	var library: Array[MmCardDefinition] = [Scenario.basic_land("Plains"), Scenario.basic_land("Island"),
		Scenario.basic_land("Forest"), Scenario.basic_land("Mountain")]
	var none: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(none, none, hand + library)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, none, none, hand, none, 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.fetch_lands(engine, ["Plains", "Island", "Forest", "Mountain"]), "")
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())

	var play: int = AiScenario.ask(engine, agent)
	if AiScenario.action_at(engine, play) is PlayLandAction:
		assert_eq(engine.submit(play), "", "Its land for the turn first.")
		play = AiScenario.ask(engine, agent)

	assert_eq(AiScenario.cast_name(engine, play), "Colossus")


## A 2/2 Cat costing {0}.
func _lion() -> MmCardDefinition:
	var lion: MmCardDefinition = Scenario.creature("Lion", 2, 2)
	lion.subtypes = ["Cat"]
	return lion


func test_a_spell_cheaper_for_a_tapped_target_is_aimed_at_one_when_only_that_is_affordable() -> void:
	# Engine ADR 0050's third addendum: two Elves pay the Rebuke's {1}{W} only if it targets
	# a tapped creature, so the Ogre, worth more but untapped, would leave it unpaid.
	for agent: AiAgent in [AiAgent.new(null, AiAgent.Mode.CHEAP), AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy()),
			AiAgent.new()]:
		var engine: MmEngine = AiScenario.ready_with([Scenario.elf(), Scenario.elf()],
			[Scenario.creature("Rival", 2, 2), Scenario.creature("Ogre", 4, 4)], [Scenario.rebuke(), Scenario.free_tap("Tapper")])
		assert_not_null(engine)
		var rival: int = Scenario.permanent_named(engine, engine.villain().id, "Rival")
		assert_eq(Scenario.cast_and_resolve(engine, "Tapper", [MmReference.to_object(rival)]), "")
		var rebuke: int = Scenario.card_in_hand(engine, engine.hero(), "Rebuke")
		assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, rebuke)), "")

		var target: MmReference = AiScenario.chosen_target(engine, AiScenario.ask(engine, agent))

		assert_eq(target.id, rival, "Only the tapped creature makes it {1}{W}.")


func test_a_spell_cheaper_for_a_tapped_target_is_cast_when_one_is_there() -> void:
	var engine: MmEngine = AiScenario.ready_with([Scenario.elf(), Scenario.elf()], [Scenario.creature("Ogre", 4, 4)],
		[Scenario.rebuke(), Scenario.free_tap("Tapper")])
	assert_not_null(engine)
	assert_eq(Scenario.cast_and_resolve(engine, "Tapper",
		[MmReference.to_object(Scenario.permanent_named(engine, engine.villain().id, "Ogre"))]), "")

	var play: int = AiScenario.ask(engine, AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy()))

	assert_eq(AiScenario.cast_name(engine, play), "Rebuke")


func test_a_duel_made_cheaper_by_a_sorcery_cast_this_turn_is_cast_at_the_creature_it_beats() -> void:
	# Engine ADR 0050's fourth addendum, after Mage Duel: once the Study has been cast, the one
	# Elf pays the Duel's {2}{W} as {W}, and either creature of the Hero's, +1/+2 for the turn,
	# kills the Wolf and lives.
	var another: CastAnotherSpellThisTurnCondition = CastAnotherSpellThisTurnCondition.new()
	another.filter = Scenario.any_of([Scenario.of_type(MmCardTypes.CardType.INSTANT), Scenario.of_type(MmCardTypes.CardType.SORCERY)])
	var duel: MmCardDefinition = Scenario.sorcery("Duel", Scenario.mana_cost(2, [W]),
		[Scenario.target(Scenario.creature_you_control()), Scenario.target(Scenario.creature_you_dont_control())],
		[Scenario.until_end_of_turn(Scenario.modify_pt(1, 2, Scenario.targeted(0))), Scenario.fight(Scenario.targeted(0), Scenario.targeted(1))])
	duel.abilities.push_front(Scenario.cost_reduction_if(2, another))
	var study: MmCardDefinition = Scenario.sorcery("Study", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])
	var engine: MmEngine = AiScenario.ready_with([Scenario.creature("Bear", 2, 2), Scenario.elf()], [Scenario.creature("Wolf", 2, 2)],
		[duel, study])
	assert_not_null(engine)
	assert_false(Scenario.offers_cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Duel")), "One Elf can't pay {2}{W}.")
	assert_eq(Scenario.cast_and_resolve(engine, "Study"), "")
	var agent: AiAgent = AiAgent.new()

	var play: int = AiScenario.ask(engine, agent)
	assert_eq(AiScenario.cast_name(engine, play), "Duel")
	assert_eq(engine.submit(play), "")

	var fighter: MmReference = AiScenario.chosen_target(engine, AiScenario.ask(engine, agent))
	assert_eq(engine.game_state().object(fighter.id).controller_id, engine.hero().id)
	assert_eq(AiScenario.let_answer(engine, agent), "")
	assert_eq(AiScenario.chosen_target(engine, AiScenario.ask(engine, agent)).id, Scenario.permanent_named(engine, engine.villain().id, "Wolf"))
	assert_eq(AiScenario.let_answer(engine, agent), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.permanents_named(engine, engine.villain().id, "Wolf").size(), 0)
	assert_not_null(engine.game_state().object(fighter.id), "It lives.")


func test_a_fight_cheaper_for_its_own_target_sends_in_the_creature_that_earns_it() -> void:
	# Engine ADR 0050's third addendum, after Titanic Brawl: the one Elf pays the Brawl's
	# {1}{W} as {W} only if the Hero's creature it targets has a +1/+1 counter, so the Brute,
	# stronger but with none, would leave it unpaid. The Bear, a 4/4 with its counter, then
	# fights the Ogre it kills, not the Giant it can't, though the Ogre earns nothing itself.
	for agent: AiAgent in [AiAgent.new(null, AiAgent.Mode.CHEAP), AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy()),
			AiAgent.new()]:
		var engine: MmEngine = _ready_to_brawl()
		var brawl: int = Scenario.card_in_hand(engine, engine.hero(), "Brawl")
		assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, brawl)), "")

		var fighter: MmReference = AiScenario.chosen_target(engine, AiScenario.ask(engine, agent))
		assert_eq(fighter.id, Scenario.permanent_named(engine, engine.hero().id, "Bear"), "Only the Bear makes it {W}.")
		assert_eq(engine.submit(AiScenario.ask(engine, agent)), "")
		var fought: MmReference = AiScenario.chosen_target(engine, AiScenario.ask(engine, agent))

		assert_eq(fought.id, Scenario.permanent_named(engine, engine.villain().id, "Ogre"), "The Bear's 4 kills the Ogre.")


func test_a_fight_cheaper_for_its_own_target_is_cast_when_only_the_reduced_cost_can_be_paid() -> void:
	# Its simulations choose the Brawl's targets as a CHEAP Agent does, so a fighter that
	# left it unpaid would rewind the cast there and it would pass instead.
	var engine: MmEngine = _ready_to_brawl()
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())
	var plays: Array[String] = []

	for _play: int in 6:  # Free cards from its hand first, as it likes.
		var play: int = AiScenario.ask(engine, agent)
		plays.append(AiScenario.cast_name(engine, play))
		if plays.back() == "Brawl" or plays.back() == "":
			break
		assert_eq(engine.submit(play), "")
		for _answer: int in 4:
			if engine.pending_decision() is PriorityDecision:
				break
			assert_eq(AiScenario.let_answer(engine, agent), "")
		assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(plays.back(), "Brawl", "Its plays: %s." % [plays])


## The Hero's precombat main phase with one Elf, a 5/5 Brute and a 3/3 Bear with a +1/+1
## counter, against a 3/3 Ogre and an 8/8 Giant, holding a Brawl: an instant costing {1}{W}
## with Titanic Brawl's "This spell costs {1} less to cast if it targets a creature you
## control with a +1/+1 counter on it. Target creature you control fights target creature
## you don't control."
func _ready_to_brawl() -> MmEngine:
	var earns: TargetsCondition = TargetsCondition.new()
	earns.filter = Scenario.all_of([Scenario.creature_you_control(), Scenario.has_counters(MmCounter.Kind.PLUS_ONE_PLUS_ONE, 1)])
	var brawl: MmCardDefinition = Scenario.instant("Brawl", Scenario.mana_cost(1, [W]),
		[Scenario.target(Scenario.creature_you_control()), Scenario.target(Scenario.creature_you_dont_control())],
		[Scenario.fight(Scenario.targeted(0), Scenario.targeted(1))])
	brawl.abilities.push_front(Scenario.cost_reduction_if(1, earns))
	var engine: MmEngine = AiScenario.ready_with([Scenario.elf(), Scenario.creature("Brute", 5, 5), Scenario.creature("Bear", 3, 3)],
		[Scenario.creature("Ogre", 3, 3), Scenario.creature("Giant", 8, 8)],
		[brawl, Scenario.free_counters("Grow", MmCounter.Kind.PLUS_ONE_PLUS_ONE, 1)])
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast_and_resolve(engine, "Grow",
		[MmReference.to_object(Scenario.permanent_named(engine, engine.hero().id, "Bear"))]), "")
	return engine
