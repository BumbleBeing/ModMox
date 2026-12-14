extends GutTest
## Attacking and blocking (A163): aggression levels and escalating block passes over the
## Combat Oracle, which runs the engine's own combat on Simulation Copies.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const Step := MmTurn.Step


func test_attacks_with_everything_into_an_empty_board() -> void:
	var no_creatures: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.combat_ready([AiScenario.free_alpha("grizzly_bears"), AiScenario.free_alpha("savannah_lions")], no_creatures)
	assert_not_null(engine)

	var attackers: Array = AiScenario.ask(engine, AiAgent.new())

	assert_eq(attackers.size(), 2)


func test_does_not_attack_into_a_blocker_that_kills_it_and_survives() -> void:
	var engine: MmEngine = Scenario.combat_ready([AiScenario.free_alpha("grizzly_bears")], [AiScenario.free_alpha("hill_giant")])
	assert_not_null(engine)
	var agent: AiAgent = AiAgent.new()

	assert_eq(AiScenario.ask(engine, agent), [])
	assert_eq(agent.explain(), AiAgent.Reason.AGGRESSION)


func test_attacks_with_everything_when_that_is_lethal() -> void:
	var bears: MmCardDefinition = AiScenario.free_alpha("grizzly_bears")
	var engine: MmEngine = AiScenario.ready_with([bears, bears], [AiScenario.free_alpha("hill_giant")], [], [],
		Step.DECLARE_ATTACKERS, 2)
	assert_not_null(engine)
	var agent: AiAgent = AiAgent.new()

	assert_eq((AiScenario.ask(engine, agent) as Array).size(), 2, "The Giant can stop only one.")
	assert_eq(agent.explain(), AiAgent.Reason.LETHAL_ATTACK)


func test_an_attack_is_not_lethal_when_the_blockers_can_stop_every_attacker_between_them() -> void:
	# The Spider can block either, the Wall only the Ogre: Spider on the Hawk, Wall on the
	# Ogre, and no damage is dealt.
	var hero_creatures: Array[MmCardDefinition] = [Scenario.creature("Ogre", 5, 5),
		Scenario.creature("Hawk", 4, 4, [FlyingAbility.new()])]
	var villain_creatures: Array[MmCardDefinition] = [Scenario.creature("Spider", 1, 6, [ReachAbility.new()]),
		Scenario.creature("Wall", 1, 6)]
	var engine: MmEngine = AiScenario.ready_with(hero_creatures, villain_creatures, [], [], Step.DECLARE_ATTACKERS, 4)
	assert_not_null(engine)
	var agent: AiAgent = AiAgent.new()

	AiScenario.ask(engine, agent)

	assert_eq(agent.explain(), AiAgent.Reason.AGGRESSION, "The Villain is at 4, but takes none.")


func test_a_tapped_creature_is_not_counted_on_to_block_the_swing_back() -> void:
	# At 4 life against two Ogres: the Elf is tapped, so the Hawk must stay home to block one.
	var hawk: MmCardDefinition = Scenario.creature("Hawk", 2, 2, [FlyingAbility.new()])
	var elf: MmCardDefinition = Scenario.creature("Elf", 1, 1, [Scenario.tap_for_mana(MmMana.Type.GREEN, 1)])
	var ogre: MmCardDefinition = Scenario.creature("Ogre", 3, 3)
	var hero_creatures: Array[MmCardDefinition] = [hawk, elf]
	var villain_creatures: Array[MmCardDefinition] = [ogre, ogre]
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_creatures, villain_creatures)
	setup.hero.starting_life = 4
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_creatures, villain_creatures, no_cards, no_cards,
		3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine)
	var elf_id: int = Scenario.permanent_named(engine, engine.hero().id, "Elf")
	engine.submit(Scenario.activate_index(engine.pending_decision() as PriorityDecision, elf_id))
	assert_eq(AiScenario.pass_to(engine, engine.hero().id, DeclareAttackersDecision), "")
	assert_true(engine.game_state().object(elf_id).is_tapped)

	assert_eq(AiScenario.ask(engine, AiAgent.new()), [])


func test_a_flyer_attacks_past_ground_blockers() -> void:
	var engine: MmEngine = Scenario.combat_ready([AiScenario.free_alpha("serra_angel")], [AiScenario.free_alpha("hill_giant")])
	assert_not_null(engine)

	assert_eq((AiScenario.ask(engine, AiAgent.new()) as Array).size(), 1)


func test_blocks_when_the_blocker_survives_and_kills() -> void:
	var engine: MmEngine = _villain_to_block([AiScenario.free_alpha("grizzly_bears")], [AiScenario.free_alpha("hurloon_minotaur")])

	var blocks: Array = AiScenario.ask(engine, AiAgent.new())

	assert_eq(blocks.size(), 1)


func test_does_not_chump_block_while_life_is_safe() -> void:
	var engine: MmEngine = _villain_to_block([AiScenario.free_alpha("craw_wurm")], [AiScenario.free_alpha("grizzly_bears")])
	var agent: AiAgent = AiAgent.new()

	assert_eq(AiScenario.ask(engine, agent), [])
	assert_eq(agent.explain(), AiAgent.Reason.SAFE_BLOCKS)


func test_blocks_with_an_undying_creature_that_would_come_back_while_life_is_safe() -> void:
	# CR 702.93a: a creature with undying and no +1/+1 counters returns as it dies, bigger, so
	# blocking with it costs nothing.
	var engine: MmEngine = _villain_to_block([AiScenario.free_alpha("craw_wurm")], [Scenario.ghoul()])
	var ghoul: int = Scenario.permanent_named(engine, engine.villain().id, "Ghoul")
	var wurm: int = Scenario.permanent_named(engine, engine.hero().id, "Craw Wurm")

	assert_eq(AiScenario.ask(engine, AiAgent.new()), [[ghoul, wurm]])


func test_does_not_block_with_an_undying_creature_that_has_a_counter_while_life_is_safe() -> void:
	var countered: MmCardDefinition = Scenario.ghoul("Ghoul", [Scenario.enters_with_counters(Scenario.constant(1))])
	var engine: MmEngine = _villain_to_block([AiScenario.free_alpha("craw_wurm")], [countered])

	assert_eq(AiScenario.ask(engine, AiAgent.new()), [], "With a counter it would stay dead.")


func test_chump_blocks_when_the_attack_would_be_lethal() -> void:
	var engine: MmEngine = _villain_to_block([AiScenario.free_alpha("craw_wurm")], [AiScenario.free_alpha("grizzly_bears")], 6)
	var agent: AiAgent = AiAgent.new()

	var blocks: Array = AiScenario.ask(engine, agent)

	assert_eq(blocks.size(), 1)
	assert_eq(agent.explain(), AiAgent.Reason.LIFE_IN_DANGER)


func test_chump_blocks_a_token_put_onto_the_battlefield_attacking_when_its_damage_would_be_lethal() -> void:
	# CR 508.4: Brimaz's Cat was never declared, but it is attacking, so the blockers
	# decision lists it with Brimaz.
	var cub: MmCardDefinition = Scenario.creature("Cub", 1, 1)
	var engine: MmEngine = _villain_to_block([Scenario.brimaz()], [cub, cub], 1)
	var cat: int = Scenario.tokens_on_battlefield(engine)[0]

	var blocks: Array = AiScenario.ask(engine, AiAgent.new())

	var blocked: Array[int] = []
	for pair: Variant in blocks:
		blocked.append((pair as Array)[1] as int)
	assert_eq(blocks.size(), 2)
	assert_true(blocked.has(cat), "Brimaz's 3 or the Cat's 1 would each take the Villain's last life.")


func test_gang_blocks_an_attacker_neither_blocker_could_kill_alone() -> void:
	var bears: MmCardDefinition = AiScenario.free_alpha("grizzly_bears")
	var engine: MmEngine = _villain_to_block([AiScenario.free_alpha("hill_giant")], [bears, bears])

	var blocks: Array = AiScenario.ask(engine, AiAgent.new())

	assert_eq(blocks.size(), 2, "Two Bears kill the Giant, which can kill only one of them.")


func test_does_not_gang_block_an_attacker_the_pair_cannot_kill() -> void:
	var bears: MmCardDefinition = AiScenario.free_alpha("grizzly_bears")
	var engine: MmEngine = _villain_to_block([AiScenario.free_alpha("ironroot_treefolk")], [bears, bears])

	assert_eq(AiScenario.ask(engine, AiAgent.new()), [], "Two Bears deal 4 to a 3/5 and one of them dies.")


func test_gang_blocks_with_three_an_attacker_no_two_could_kill() -> void:
	var wall: MmCardDefinition = Scenario.creature("Wall", 2, 4)
	var engine: MmEngine = _villain_to_block([Scenario.creature("Behemoth", 5, 5)], [wall, wall, wall])

	var blocks: Array = AiScenario.ask(engine, AiAgent.new())

	assert_eq(blocks.size(), 3, "Three Walls deal 6 to the 5/5, which can kill only one of them.")
	assert_eq(engine.submit(blocks), "")


func test_gang_blocks_with_only_as_many_as_it_needs() -> void:
	var wall: MmCardDefinition = Scenario.creature("Wall", 2, 4)
	var engine: MmEngine = _villain_to_block([Scenario.creature("Behemoth", 5, 5)], [wall, wall, wall, wall])

	var blocks: Array = AiScenario.ask(engine, AiAgent.new())

	assert_eq(blocks.size(), 3, "Three Walls kill the 5/5; the fourth stays out of it.")


func test_does_not_gang_block_when_the_blockers_it_would_lose_are_worth_more_than_the_attacker() -> void:
	var bears: MmCardDefinition = AiScenario.free_alpha("grizzly_bears")
	var engine: MmEngine = _villain_to_block([AiScenario.free_alpha("craw_wurm")], [bears, bears, bears])

	assert_eq(AiScenario.ask(engine, AiAgent.new()), [], "Any two Bears kill the 6/4, but it kills both, and they are worth more.")


func test_gang_blocks_when_every_blocker_dies_but_they_were_worth_less_than_the_attacker() -> void:
	var drake: MmCardDefinition = Scenario.creature("Drake", 6, 4, [FlyingAbility.new(), LifelinkAbility.new()])
	var spider: MmCardDefinition = Scenario.creature("Spider", 2, 2, [ReachAbility.new()])
	var engine: MmEngine = _villain_to_block([drake], [spider, spider])

	var blocks: Array = AiScenario.ask(engine, AiAgent.new())

	assert_eq(blocks.size(), 2, "Two Spiders are worth less than the Drake they kill.")


func test_a_difficulty_can_keep_gang_blocks_to_two_creatures() -> void:
	var wall: MmCardDefinition = Scenario.creature("Wall", 2, 4)
	var engine: MmEngine = _villain_to_block([Scenario.creature("Behemoth", 5, 5)], [wall, wall, wall])
	var difficulty: AiDifficulty = AiDifficulty.normal()
	difficulty.gang_blocks_as_many_as_needed = false

	assert_eq(AiScenario.ask(engine, AiAgent.new(null, AiAgent.Mode.FULL, difficulty)), [], "No two Walls kill it.")


func test_a_difficulty_keeping_gang_blocks_to_two_creatures_keeps_one_of_them_alive() -> void:
	var drake: MmCardDefinition = Scenario.creature("Drake", 6, 4, [FlyingAbility.new(), LifelinkAbility.new()])
	var spider: MmCardDefinition = Scenario.creature("Spider", 2, 2, [ReachAbility.new()])
	var engine: MmEngine = _villain_to_block([drake], [spider, spider])
	var difficulty: AiDifficulty = AiDifficulty.normal()
	difficulty.gang_blocks_as_many_as_needed = false

	assert_eq(AiScenario.ask(engine, AiAgent.new(null, AiAgent.Mode.FULL, difficulty)), [], "The Drake kills both Spiders.")


func test_gang_blocks_a_first_striker_that_kills_each_blocker_before_it_strikes() -> void:
	# Alone, each Bear dies to first-strike damage having dealt none; together, one survives it.
	var bears: MmCardDefinition = AiScenario.free_alpha("grizzly_bears")
	var engine: MmEngine = _villain_to_block([AiScenario.free_alpha("white_knight")], [bears, bears])

	assert_eq(AiScenario.ask(engine, AiAgent.new()).size(), 2, "The Knight kills one Bear, and the other kills it.")


func test_gang_blocks_with_the_group_that_loses_the_least() -> void:
	# Two Bears kill the Champion and die to it, losing 260 of its 270; a Bear and the 2/3
	# Sentry kill it too, and it can kill only one of them.
	var champion: MmCardDefinition = Scenario.creature("Champion", 4, 4, [LifelinkAbility.new(), VigilanceAbility.new()])
	var bears: MmCardDefinition = AiScenario.free_alpha("grizzly_bears")
	var engine: MmEngine = _villain_to_block([champion], [bears, bears, Scenario.creature("Sentry", 2, 3)])
	var sentry: int = Scenario.permanent_named(engine, engine.villain().id, "Sentry")

	var blocks: Array = AiScenario.ask(engine, AiAgent.new())

	var blockers: Array[int] = []
	for pair: Variant in blocks:
		blockers.append((pair as Array)[0] as int)
	assert_eq(blockers.size(), 2)
	assert_true(blockers.has(sentry), "Of two that kill it, the pair it can kill only one of.")


func test_never_blocks_a_menace_attacker_with_one_creature_it_would_kill() -> void:
	var brute: MmCardDefinition = Scenario.creature("Brute", 2, 2, [MenaceAbility.new()])
	var engine: MmEngine = _villain_to_block([brute], [AiScenario.free_alpha("hurloon_minotaur")])

	assert_eq(AiScenario.ask(engine, AiAgent.new()), [], "CR 702.111b: one Minotaur can't block it.")


func test_gang_blocks_a_menace_attacker_with_two_creatures() -> void:
	var brute: MmCardDefinition = Scenario.creature("Brute", 3, 3, [MenaceAbility.new()])
	var bears: MmCardDefinition = AiScenario.free_alpha("grizzly_bears")
	var engine: MmEngine = _villain_to_block([brute], [bears, bears])

	var blocks: Array = AiScenario.ask(engine, AiAgent.new())

	assert_eq(blocks.size(), 2)
	assert_eq(engine.submit(blocks), "")


func test_never_gang_blocks_an_attacker_that_cant_be_blocked_by_more_than_one() -> void:
	# Engine ADR 0118, as Wolfrider's Saddle gives: two Bears would kill it, but only one may block.
	var abilities: Array[MmAbility] = [CantBeBlockedByMoreThanOneAbility.new()]
	var rider: MmCardDefinition = Scenario.creature("Rider", 3, 3, abilities)
	var bears: MmCardDefinition = AiScenario.free_alpha("grizzly_bears")
	var engine: MmEngine = _villain_to_block([rider], [bears, bears])

	var blocks: Array = AiScenario.ask(engine, AiAgent.new())

	assert_lt(blocks.size(), 2)
	assert_eq(engine.submit(blocks), "")


func test_chump_blocks_a_menace_attacker_with_two_creatures_when_the_attack_would_be_lethal() -> void:
	var brute: MmCardDefinition = Scenario.creature("Brute", 6, 6, [MenaceAbility.new()])
	var cub: MmCardDefinition = Scenario.creature("Cub", 1, 1)
	var engine: MmEngine = _villain_to_block([brute], [cub, cub, cub], 6)

	var blocks: Array = AiScenario.ask(engine, AiAgent.new())

	assert_eq(blocks.size(), 2, "Two Cubs are enough, and one alone can't block it.")
	assert_eq(engine.submit(blocks), "")


func test_a_cheap_agent_never_blocks_a_menace_attacker_with_one_creature() -> void:
	var brute: MmCardDefinition = Scenario.creature("Brute", 6, 6, [MenaceAbility.new()])
	var engine: MmEngine = _villain_to_block([brute], [Scenario.creature("Cub", 1, 1)], 6)

	assert_eq(AiScenario.ask(engine, AiAgent.new(null, AiAgent.Mode.CHEAP)), [],
		"One Cub can't block it, lethal or not.")


func test_a_creature_that_cant_be_blocked_attacks_past_a_blocker_that_would_kill_it() -> void:
	var phantom: MmCardDefinition = Scenario.creature("Phantom", 2, 1, [CantBeBlockedAbility.new()])
	var engine: MmEngine = Scenario.combat_ready([phantom], [AiScenario.free_alpha("hill_giant")])
	assert_not_null(engine)

	assert_eq((AiScenario.ask(engine, AiAgent.new()) as Array).size(), 1)


func test_a_cheap_agent_guesses_that_nothing_blocks_a_creature_that_cant_be_blocked() -> void:
	var phantom: MmCardDefinition = Scenario.creature("Phantom", 2, 1, [CantBeBlockedAbility.new()])
	var engine: MmEngine = Scenario.combat_ready([phantom], [AiScenario.free_alpha("hill_giant")])
	assert_not_null(engine)

	assert_eq((AiScenario.ask(engine, AiAgent.new(null, AiAgent.Mode.CHEAP)) as Array).size(), 1)


func test_a_creature_with_skulk_attacks_past_a_blocker_with_greater_power() -> void:
	# CR 702.118b: the Hill Giant's 3 power is greater than the Sneak's 1, so it can't block.
	var engine: MmEngine = Scenario.combat_ready([Scenario.skulker()], [AiScenario.free_alpha("hill_giant")])
	assert_not_null(engine)

	assert_eq((AiScenario.ask(engine, AiAgent.new()) as Array).size(), 1)


func test_a_cheap_agent_guesses_that_a_blocker_with_greater_power_cant_block_skulk() -> void:
	var engine: MmEngine = Scenario.combat_ready([Scenario.skulker()], [AiScenario.free_alpha("hill_giant")])
	assert_not_null(engine)

	assert_eq((AiScenario.ask(engine, AiAgent.new(null, AiAgent.Mode.CHEAP)) as Array).size(), 1)


func test_a_creature_with_skulk_does_not_attack_into_a_blocker_with_no_more_power_that_kills_it() -> void:
	var engine: MmEngine = Scenario.combat_ready([Scenario.skulker()], [Scenario.creature("Wall", 1, 3)])
	assert_not_null(engine)

	assert_eq(AiScenario.ask(engine, AiAgent.new()), [], "The Wall's 1 power is not greater, so it may block and kill.")
	assert_eq(AiScenario.ask(engine, AiAgent.new(null, AiAgent.Mode.CHEAP)), [])


func test_a_creature_that_cant_be_blocked_by_low_power_attacks_past_a_blocker_that_would_kill_it() -> void:
	# Brushfire Elemental's "can't be blocked by creatures with power 2 or less" (CR 509.1b):
	# the Grizzly Bears' 2 power is 2 or less, so it can't block the 1/1.
	var low_power: PowerFilter = PowerFilter.new()
	low_power.amount = 2
	var filter: MmFilter = Scenario.all_of([Scenario.of_type(MmCardTypes.CardType.CREATURE), low_power])
	var ember: MmCardDefinition = Scenario.creature("Ember", 1, 1, [Scenario.cant_be_blocked_by(filter)])
	var engine: MmEngine = Scenario.combat_ready([ember], [AiScenario.free_alpha("grizzly_bears")])
	assert_not_null(engine)

	assert_eq((AiScenario.ask(engine, AiAgent.new()) as Array).size(), 1)
	assert_eq((AiScenario.ask(engine, AiAgent.new(null, AiAgent.Mode.CHEAP)) as Array).size(), 1,
		"A CHEAP Agent guesses that the Bears can't block it either.")


func test_a_creature_attacks_past_a_blocker_that_can_block_only_creatures_with_flying() -> void:
	# The Drone token's "can block only creatures with flying" (CR 509.1b): the 3/3 Warden
	# would kill the Grizzly Bears, but can't block them.
	var warden: MmCardDefinition = Scenario.creature("Warden", 3, 3,
		[FlyingAbility.new(), Scenario.can_block_only(Scenario.creatures_with(FlyingAbility))])
	var engine: MmEngine = Scenario.combat_ready([AiScenario.free_alpha("grizzly_bears")], [warden])
	assert_not_null(engine)

	assert_eq((AiScenario.ask(engine, AiAgent.new()) as Array).size(), 1)
	assert_eq((AiScenario.ask(engine, AiAgent.new(null, AiAgent.Mode.CHEAP)) as Array).size(), 1,
		"A CHEAP Agent guesses that the Warden can't block it either.")


func test_does_not_attack_into_an_even_trade_when_the_race_is_even() -> void:
	# Even clocks set the SAFE aggression level: only attacks it survives.
	var engine: MmEngine = Scenario.combat_ready([AiScenario.free_alpha("grizzly_bears")], [AiScenario.free_alpha("grizzly_bears")])
	assert_not_null(engine)
	var agent: AiAgent = AiAgent.new()

	assert_eq(AiScenario.ask(engine, agent), [])
	assert_eq(agent.explain_detail(), "aggression %d" % AiAttackPlanner.Aggression.SAFE)


func test_attacks_into_an_even_trade_that_its_own_attack_trigger_turns_into_a_win() -> void:
	# The Combat Oracle resolves "whenever this creature attacks" before blockers, as the
	# engine does.
	var counter: PutCountersEffect = Scenario.put_counters(MmCounter.Kind.PLUS_ONE_PLUS_ONE, 1, SourceSelection.new())
	var charger: MmCardDefinition = Scenario.creature("Charger", 2, 2, [Scenario.triggered(Scenario.attacks(), [counter])])
	var engine: MmEngine = Scenario.combat_ready([charger], [AiScenario.free_alpha("grizzly_bears")])
	assert_not_null(engine)

	var attackers: Array = AiScenario.ask(engine, AiAgent.new())

	assert_eq(attackers.size(), 1, "With its +1/+1 counter, a 3/3 kills a 2/2 blocker and survives.")


func test_with_exalted_it_sends_one_attacker_rather_than_two_that_each_counted_on_it() -> void:
	# CR 506.5: judged alone, the Squire (2/2 with its own exalted) and the Bears (3/3) each
	# clear the bar, but sent together neither gets exalted and the Squire only dies. The
	# plan is checked again with each attacker beside the others, and the least valuable
	# that no longer clears the bar stays home.
	var engine: MmEngine = Scenario.combat_ready([Scenario.squire(), AiScenario.free_alpha("grizzly_bears")],
		[AiScenario.free_alpha("grizzly_bears")])
	assert_not_null(engine)
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")

	var attackers: Array = AiScenario.ask(engine, AiAgent.new())

	assert_eq(attackers, [bears], "Alone, the Bears is a 3/3.")


func test_beside_a_battle_cry_it_sends_a_creature_that_only_then_trades() -> void:
	# CR 702.91a: judged alone, the 2/2 dies to the 2/3 Guard for nothing; beside the flying
	# Crier, whose battle cry the Combat Oracle plays, it is a 3/2 that trades with it.
	var crier: MmCardDefinition = Scenario.creature("Crier", 2, 1, [FlyingAbility.new(), BattleCryAbility.new()])
	var engine: MmEngine = Scenario.combat_ready([crier, AiScenario.free_alpha("grizzly_bears")],
		[Scenario.creature("Guard", 2, 3)])
	assert_not_null(engine)
	var crier_id: int = Scenario.permanent_named(engine, engine.hero().id, "Crier")
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Grizzly Bears")

	var attackers: Array = AiScenario.ask(engine, AiAgent.new())

	assert_eq(attackers.size(), 2)
	assert_true(attackers.has(crier_id), "Nothing can block the Crier.")
	assert_true(attackers.has(bears), "Beside the Crier, the Bears trades with the Guard.")


func test_blocks_with_a_creature_its_own_block_trigger_lets_survive_and_kill() -> void:
	# The Combat Oracle resolves "whenever this creature blocks a creature" before combat
	# damage, as the engine does. Without it, the 2/2 would be a chump block at safe life.
	var grow: CreateContinuousEffect = Scenario.until_end_of_turn(Scenario.modify_pt(3, 3, SourceSelection.new()))
	var bulwark: MmCardDefinition = Scenario.creature("Bulwark", 2, 2, [Scenario.triggered(Scenario.blocks_a_creature(), [grow])])
	var engine: MmEngine = _villain_to_block([AiScenario.free_alpha("hill_giant")], [bulwark])
	var agent: AiAgent = AiAgent.new()

	var blocks: Array = AiScenario.ask(engine, agent)

	assert_eq(blocks.size(), 1, "As a 5/5 it kills the 3/3 Giant and survives.")
	assert_eq(agent.explain(), AiAgent.Reason.SAFE_BLOCKS)


func test_blocks_with_brimaz_whose_token_blocking_too_makes_the_block_kill() -> void:
	# The Combat Oracle resolves Brimaz's trigger, so the Cat that enters blocking the Ox adds
	# its 1 to Brimaz's 3. Without it both blockers would only survive, and the cheaper Wall
	# would block.
	var engine: MmEngine = _villain_to_block([Scenario.creature("Ox", 2, 4)], [Scenario.blocking_brimaz(), Scenario.creature("Wall", 0, 5)])
	var ox: int = Scenario.permanent_named(engine, engine.hero().id, "Ox")
	var brimaz: int = Scenario.permanent_named(engine, engine.villain().id, "Brimaz")

	var blocks: Array = AiScenario.ask(engine, AiAgent.new())

	assert_eq(blocks, [[brimaz, ox]], "Brimaz and its Cat deal 4 to the 2/4 Ox, which can't kill Brimaz.")


func test_trampling_damage_kills_the_blockers_and_the_rest_goes_to_the_player() -> void:
	var trampler: MmCardDefinition = Scenario.creature("Trampler", 6, 6, [TrampleAbility.new()])
	var engine: MmEngine = _villain_to_block([trampler],
		[AiScenario.free_alpha("grizzly_bears"), AiScenario.free_alpha("hurloon_minotaur")])
	var attacker: int = Scenario.permanent_named(engine, engine.hero().id, "Trampler")
	var blocks: Array = []
	for blocker: int in (engine.pending_decision() as DeclareBlockersDecision).candidate_blocker_ids:
		blocks.append([blocker, attacker])
	engine.submit(blocks)
	AiScenario.pass_to(engine, engine.hero().id, DivideCombatDamageDecision)
	var decision: DivideCombatDamageDecision = engine.pending_decision() as DivideCombatDamageDecision
	var agent: AiAgent = AiAgent.new()

	var amounts: Array = AiScenario.ask(engine, agent)

	assert_eq(decision.validate(amounts), "")
	assert_eq(amounts, [2, 3, 1], "Bears 2 and Minotaur 3 are lethal; 1 tramples over.")
	assert_eq(agent.explain(), AiAgent.Reason.KILL_MOST_VALUABLE)


## The Hero attacks with all of [param hero_creatures]; stops at the Villain's blockers
## decision.
func test_a_creature_defining_its_power_attacks_for_lethal_by_that_power() -> void:
	# A */3 such as Nishoba Brawler, printed with power 0: its power is worked out (CR 604.3).
	var defining: CharacteristicDefiningAbility = CharacteristicDefiningAbility.new()
	defining.power = Scenario.constant(3)
	var no_creatures: Array[MmCardDefinition] = []
	var engine: MmEngine = AiScenario.ready_with([Scenario.creature("Brawler", 0, 3, [defining])], no_creatures, [], [],
		Step.DECLARE_ATTACKERS, 3)
	assert_not_null(engine)
	var agent: AiAgent = AiAgent.new()

	assert_eq((AiScenario.ask(engine, agent) as Array).size(), 1)
	assert_eq(agent.explain(), AiAgent.Reason.LETHAL_ATTACK, "Its 3 power is the Villain's last 3 life.")


# --- Assigning combat damage by toughness ---------------------------------------------
# "This creature assigns combat damage equal to its toughness rather than its power" (CR
# 510.1a): the estimates read the damage a creature assigns, never its power alone.


func test_a_creature_that_assigns_damage_by_toughness_attacks_for_lethal_by_its_toughness() -> void:
	var no_creatures: Array[MmCardDefinition] = []
	var engine: MmEngine = AiScenario.ready_with([Scenario.creature("Oak", 0, 4, [Scenario.by_toughness()])], no_creatures, [], [],
		Step.DECLARE_ATTACKERS, 4)
	assert_not_null(engine)
	var agent: AiAgent = AiAgent.new()

	assert_eq((AiScenario.ask(engine, agent) as Array).size(), 1)
	assert_eq(agent.explain(), AiAgent.Reason.LETHAL_ATTACK, "Its toughness, 4, is the Villain's last 4 life.")


func test_chump_blocks_an_attacker_whose_toughness_would_be_lethal() -> void:
	var oak: MmCardDefinition = Scenario.creature("Oak", 1, 6, [Scenario.by_toughness()])
	var engine: MmEngine = _villain_to_block([oak], [Scenario.creature("Cub", 1, 1)], 6)
	var agent: AiAgent = AiAgent.new()

	var blocks: Array = AiScenario.ask(engine, agent)

	assert_eq(blocks.size(), 1, "Its power is 1, but it assigns 6, the Villain's last 6 life.")
	assert_eq(agent.explain(), AiAgent.Reason.LIFE_IN_DANGER)


func test_the_quick_guess_at_a_fight_reads_the_damage_a_creature_assigns_by_toughness() -> void:
	# A CHEAP Agent's duels (A178): the 1/4 assigns 4, enough for the 2/3, which deals it 2.
	var engine: MmEngine = Scenario.combat_ready([Scenario.creature("Oak", 1, 4, [Scenario.by_toughness()])],
		[Scenario.creature("Ogre", 2, 3)])
	assert_not_null(engine)
	var oak: int = Scenario.permanent_named(engine, engine.hero().id, "Oak")
	var ogre: int = Scenario.permanent_named(engine, engine.villain().id, "Ogre")

	assert_eq(AiQuickCombat.duel(engine.game_state(), oak, ogre), [false, true])


func test_attacking_with_a_creature_that_triggers_on_becoming_tapped_sets_off_its_trigger() -> void:
	# Zar Ojanen's ability: the attack taps it, and the trigger resolves before blockers.
	var scion: MmCardDefinition = Scenario.scion()
	var cub: MmCardDefinition = Scenario.creature("Cub", 1, 1)
	var hero_creatures: Array[MmCardDefinition] = [scion, cub]
	var no_creatures: Array[MmCardDefinition] = []
	var fetch: Array[MmCardDefinition] = [Scenario.free_land_fetch()]
	var lands: Array[MmCardDefinition] = [Scenario.basic_land("Plains"), Scenario.basic_land("Forest")]
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_creatures, no_creatures, fetch + lands)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_creatures, no_creatures, fetch, no_creatures, 3,
		Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	assert_eq(Scenario.fetch_lands(engine, ["Plains", "Forest"]), "")
	assert_eq(Scenario.play_until_step(engine, 3, Step.DECLARE_ATTACKERS), "")
	var scion_id: int = Scenario.permanent_named(engine, engine.hero().id, "Scion")

	var attackers: Array = AiScenario.ask(engine, AiAgent.new())

	assert_true(attackers.has(scion_id), "Into an empty board.")
	assert_eq(engine.submit(attackers), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	var cub_id: int = Scenario.permanent_named(engine, engine.hero().id, "Cub")
	assert_eq(Scenario.counters_on(engine, cub_id, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 1, "Toughness 1 is less than Domain 2.")


func _villain_to_block(hero_creatures: Array[MmCardDefinition], villain_creatures: Array[MmCardDefinition],
		villain_life: int = 20) -> MmEngine:
	var engine: MmEngine = AiScenario.ready_with(hero_creatures, villain_creatures, [], [], Step.DECLARE_ATTACKERS, villain_life)
	assert_not_null(engine)
	engine.submit((engine.pending_decision() as DeclareAttackersDecision).candidate_ids.duplicate())
	Scenario.pass_to_blockers(engine)
	return engine


func test_a_token_sacrificed_at_end_of_turn_attacks_into_a_blocker_that_kills_it() -> void:
	# Engine ADR 0103: Dronesmith's Thopter is gone at the end step whatever it does, so it
	# loses nothing by attacking. A Kite, the same 1/1 flyer to stay, holds back.
	var spider: MmCardDefinition = Scenario.creature("Spider", 2, 4, [ReachAbility.new()])
	var smith: MmEngine = Scenario.combat_ready([Scenario.dronesmith()], [spider])
	var kite: MmEngine = Scenario.combat_ready([Scenario.creature("Kite", 1, 1, [FlyingAbility.new()])], [spider])
	assert_not_null(smith)
	assert_not_null(kite)
	var thopter: int = Scenario.tokens_on_battlefield(smith)[0]

	var smith_attackers: Array = AiScenario.ask(smith, AiAgent.new())
	var kite_attackers: Array = AiScenario.ask(kite, AiAgent.new())

	assert_true(smith_attackers.has(thopter))
	assert_eq(kite_attackers, [], "A Spider kills a 1/1 flyer and survives.")


func test_a_token_sacrificed_at_end_of_turn_is_not_kept_home_to_block_the_swing_back() -> void:
	# At 3 life against two Ogres, a 1/1 kept home would block one of them, but the Thopter
	# is sacrificed before they attack, so keeping it home saves nothing: it attacks. The
	# Dronesmith, which a blocking Ogre would kill, stays home.
	var hero_creatures: Array[MmCardDefinition] = [Scenario.dronesmith()]
	var ogre: MmCardDefinition = Scenario.creature("Ogre", 3, 3)
	var villain_creatures: Array[MmCardDefinition] = [ogre, ogre]
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_creatures, villain_creatures)
	setup.hero.starting_life = 3
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_creatures, villain_creatures, no_cards, no_cards,
		3, Step.DECLARE_ATTACKERS)
	assert_not_null(engine)
	var thopter: int = Scenario.tokens_on_battlefield(engine)[0]

	assert_eq(AiScenario.ask(engine, AiAgent.new()), [thopter])
