extends GutTest
## "This creature becomes a copy of another target creature, except it has this ability", the
## Mirroring Mod's ability: a copy effect (layer 1, CR 613.2a) from a resolved ability with no
## duration. The creature takes the copiable values the target has as the ability resolves
## (CR 707.2), with the ability itself besides (CR 707.9b), and keeps them for as long as it
## is on the battlefield. Mirror is a 1/1 costing {0} with the ability at {0}; Bear is a green
## 2/2 Bear with vigilance and Ox a 4/4.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const CardType := MmCardTypes.CardType
const CardColor := MmCardTypes.CardColor


func test_it_becomes_a_copy_of_the_target_with_this_ability_besides() -> void:
	# CR 707.2: name, types, subtypes, colors, power, toughness and abilities are copied.
	# CR 707.9b: the exception is part of what it becomes.
	var mirror: MmCardDefinition = Scenario.mirror()
	var engine: MmEngine = _hero_main([mirror], [_bear()])
	var copying: int = _hero_named(engine, "Mirror")

	assert_eq(_copy(engine, copying, _villain_named(engine, "Bear")), "")

	var now: MmCharacteristics = Scenario.now(engine, copying)
	assert_eq(now.name, "Bear")
	assert_eq(now.card_types, [CardType.CREATURE] as Array[CardType])
	assert_eq(now.subtypes, ["Bear"] as Array[String])
	assert_eq(now.colors, [CardColor.GREEN] as Array[CardColor])
	assert_eq(Scenario.pt(engine, copying), [2, 2])
	assert_true(now.has_ability(VigilanceAbility))
	assert_eq(_copying_abilities(now), 1, "This ability, kept.")


func test_its_own_abilities_are_gone_while_it_is_a_copy() -> void:
	# CR 707.2: what was written on it, a Mod's ability included (ADR 0004), is replaced.
	var flier: MmCardDefinition = Scenario.mirror("Mirror", [FlyingAbility.new()])
	var engine: MmEngine = _hero_main([flier], [_bear()])
	var copying: int = _hero_named(engine, "Mirror")

	assert_eq(_copy(engine, copying, _villain_named(engine, "Bear")), "")

	assert_false(Scenario.now(engine, copying).has_ability(FlyingAbility))


func test_counters_and_an_effect_on_it_still_apply_over_the_copy() -> void:
	# CR 707.2: counters and other effects are not copiable values, so they stay; CR 613.1:
	# they apply in later layers, over what layer 1 made it.
	var engine: MmEngine = _hero_main([Scenario.mirror()], [_bear()],
		[Scenario.free_counters("Grow", MmCounter.Kind.PLUS_ONE_PLUS_ONE, 1), Scenario.pump_spell("Pump", 2, 2)])
	var copying: int = _hero_named(engine, "Mirror")
	assert_eq(Scenario.cast_and_resolve(engine, "Grow", [_object(copying)]), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Pump", [_object(copying)]), "")

	assert_eq(_copy(engine, copying, _villain_named(engine, "Bear")), "")

	assert_eq(Scenario.pt(engine, copying), [5, 5], "A 2/2 with a +1/+1 counter and +2/+2.")


func test_damage_and_being_tapped_stay() -> void:
	var engine: MmEngine = _hero_main([Scenario.mirror()], [_ox()],
		[Scenario.free_shock("Shock", 1), Scenario.free_tap("Tap")])
	var copying: int = _hero_named(engine, "Mirror")
	assert_eq(Scenario.cast_and_resolve(engine, "Tap", [_object(copying)]), "")

	assert_eq(_copy(engine, copying, _villain_named(engine, "Ox")), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [_object(copying)]), "")

	var game_object: MmGameObject = engine.game_state().object(copying)
	assert_true(game_object.is_tapped)
	assert_eq(game_object.damage_marked, 1)
	assert_eq(Scenario.pt(engine, copying), [4, 4])


func test_a_second_activation_makes_it_a_copy_of_another_creature_instead() -> void:
	# CR 613.7: the later copy effect applies last.
	var engine: MmEngine = _hero_main([Scenario.mirror()], [_bear(), _ox()])
	var copying: int = _hero_named(engine, "Mirror")
	assert_eq(_copy(engine, copying, _villain_named(engine, "Bear")), "")

	assert_eq(_copy(engine, copying, _villain_named(engine, "Ox")), "")

	var now: MmCharacteristics = Scenario.now(engine, copying)
	assert_eq(now.name, "Ox")
	assert_eq(Scenario.pt(engine, copying), [4, 4])
	assert_false(now.has_ability(VigilanceAbility), "Nothing of the Bear is left.")
	assert_eq(_copying_abilities(now), 1)


func test_what_becomes_of_the_copied_creature_afterward_changes_nothing() -> void:
	# CR 707.2: the values were copied as the ability resolved.
	var engine: MmEngine = _hero_main([Scenario.mirror()], [_bear()], [Scenario.exile_spell("Exile")])
	var copying: int = _hero_named(engine, "Mirror")
	var bear: int = _villain_named(engine, "Bear")
	assert_eq(_copy(engine, copying, bear), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Exile", [_object(bear)]), "")

	assert_eq(Scenario.now(engine, copying).name, "Bear")
	assert_eq(Scenario.pt(engine, copying), [2, 2])


func test_a_copy_of_it_is_what_it_became_with_both_abilities() -> void:
	# CR 707.3: a copy of a copy copies what the copy effect made it, and CR 707.9b: the first
	# exception is part of that, beside the second copy's own.
	var engine: MmEngine = _hero_main([Scenario.mirror(), Scenario.mirror("Glass")], [_bear()])
	var mirror: int = _hero_named(engine, "Mirror")
	var glass: int = _hero_named(engine, "Glass")
	assert_eq(_copy(engine, mirror, _villain_named(engine, "Bear")), "")

	assert_eq(_copy(engine, glass, mirror), "")

	var now: MmCharacteristics = Scenario.now(engine, glass)
	assert_eq(now.name, "Bear")
	assert_true(now.has_ability(VigilanceAbility))
	assert_eq(_copying_abilities(now), 2)


func test_a_token_copy_of_it_is_what_it_became() -> void:
	# CR 707.2: the token takes its copiable values, which the copy effect made.
	var copy: CreateTokenCopyEffect = CreateTokenCopyEffect.new()
	copy.selection = Scenario.targeted(0)
	var clone: MmCardDefinition = Scenario.instant("Clone", Scenario.mana_cost(0),
		[Scenario.target(Scenario.of_type(CardType.CREATURE))], [copy])
	var engine: MmEngine = _hero_main([Scenario.mirror()], [_bear()], [clone])
	var copying: int = _hero_named(engine, "Mirror")
	assert_eq(_copy(engine, copying, _villain_named(engine, "Bear")), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Clone", [_object(copying)]), "")

	var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(tokens.size(), 1)
	var token: MmCharacteristics = Scenario.now(engine, tokens[0])
	assert_eq(token.name, "Bear")
	assert_eq(_copying_abilities(token), 1)


func test_a_copy_of_a_token_is_no_token() -> void:
	# CR 707.2: being a token is not a copiable value (CR 111.1).
	var engine: MmEngine = _hero_main([Scenario.mirror()], [], [Scenario.free_tokens("Litter", Scenario.cat())])
	var copying: int = _hero_named(engine, "Mirror")
	assert_eq(Scenario.cast_and_resolve(engine, "Litter"), "")

	assert_eq(_copy(engine, copying, Scenario.tokens_on_battlefield(engine)[0]), "")

	assert_eq(Scenario.now(engine, copying).name, "Cat Token")
	assert_false(engine.game_state().object(copying).is_token)
	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 1)


func test_it_cant_target_itself() -> void:
	var engine: MmEngine = _hero_main([Scenario.mirror()], [_bear()])
	var copying: int = _hero_named(engine, "Mirror")

	assert_eq(engine.submit(Scenario.activate_index(engine.pending_decision() as PriorityDecision, copying)), "")

	var decision: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_not_null(decision)
	assert_eq(decision.candidates.size(), 1, "Only the Bear: another target creature.")
	assert_eq(decision.candidates[0].id, _villain_named(engine, "Bear"))


func test_it_is_activated_only_as_a_sorcery() -> void:
	var engine: MmEngine = _hero_main([Scenario.mirror()], [_bear()])
	var copying: int = _hero_named(engine, "Mirror")

	assert_eq(Scenario.pass_until_step(engine, Step.BEGINNING_OF_COMBAT), "")

	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	assert_not_null(decision)
	assert_eq(Scenario.activate_index(decision, copying), -1)


func test_with_its_target_gone_as_it_resolves_nothing_happens() -> void:
	# CR 608.2b: its only target is illegal, so it does nothing.
	var engine: MmEngine = _hero_main([Scenario.mirror()], [_bear()], [Scenario.exile_spell("Exile")])
	var copying: int = _hero_named(engine, "Mirror")
	var bear: int = _villain_named(engine, "Bear")
	assert_eq(Scenario.activate(engine, copying, [_object(bear)]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Exile", [_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.now(engine, copying).name, "Mirror")
	assert_eq(Scenario.pt(engine, copying), [1, 1])


func test_it_is_the_same_creature_and_lasts_beyond_the_turn() -> void:
	# CR 611.2a: no duration. CR 302.6: it has been under its controller's control all along.
	var engine: MmEngine = _hero_main([Scenario.mirror()], [_bear()])
	var copying: int = _hero_named(engine, "Mirror")
	assert_eq(_copy(engine, copying, _villain_named(engine, "Bear")), "")

	Scenario.play_until_game_turn(engine, 5)

	assert_not_null(engine.game_state().object(copying), "No zone changed, so it is the same object (ADR 0008).")
	assert_eq(Scenario.now(engine, copying).name, "Bear")
	assert_false(engine.game_state().is_summoning_sick(engine.game_state().object(copying)))


func test_once_it_leaves_and_comes_back_it_is_its_own_card() -> void:
	# ADR 0008: a new object, which the copy effect never reached.
	var engine: MmEngine = _hero_main([Scenario.mirror()], [_bear()], [Scenario.free_bounce("Bounce")])
	var copying: int = _hero_named(engine, "Mirror")
	assert_eq(_copy(engine, copying, _villain_named(engine, "Bear")), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Bounce", [_object(copying)]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Mirror"), "")

	var again: int = _hero_named(engine, "Mirror")
	assert_ne(again, copying)
	assert_eq(Scenario.pt(engine, again), [1, 1])


func test_its_view_names_what_it_copies_for_the_gui() -> void:
	var engine: MmEngine = _hero_main([Scenario.mirror()], [_bear()])
	var copying: int = _hero_named(engine, "Mirror")
	var bear: MmGameObject = engine.game_state().object(_villain_named(engine, "Bear"))
	assert_null(_view_of(engine, copying).copied_definition, "No copy yet.")

	assert_eq(_copy(engine, copying, bear.id), "")

	var seen: MmObjectView = _view_of(engine, copying)
	assert_eq(seen.copied_definition, bear.definition)
	assert_eq(seen.made_from_card_id, bear.card_id)
	assert_eq(seen.name, "Bear")


func test_it_is_saved_with_its_card() -> void:
	var path: String = "user://test_becoming_a_copy.tres"
	assert_eq(ResourceSaver.save(Scenario.mirror(), path), OK)

	var loaded: MmCardDefinition = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmCardDefinition

	var ability: ActivatedAbility = loaded.abilities[0] as ActivatedAbility
	assert_true(ability.is_sorcery_speed)
	var becomes: CreateContinuousEffect = ability.effects[0] as CreateContinuousEffect
	assert_eq(becomes.duration, CreateContinuousEffect.Duration.INDEFINITELY)
	var copy: BecomeCopyContinuousEffect = becomes.continuous as BecomeCopyContinuousEffect
	assert_true(copy.keeps_this_ability)
	assert_true(copy.copied is TargetSelection)
	assert_true(copy.affected is SourceSelection)
	DirAccess.remove_absolute(path)


## Activates the copying ability of [param copying] at [param copied] and lets it resolve.
func _copy(engine: MmEngine, copying: int, copied: int) -> String:
	var error: String = Scenario.activate(engine, copying, [_object(copied)])
	return error if error != "" else Scenario.resolve_stack(engine)


## How many abilities of [param characteristics] make their creature a copy.
func _copying_abilities(characteristics: MmCharacteristics) -> int:
	var count: int = 0
	for ability: MmAbility in characteristics.abilities:
		var activated: ActivatedAbility = ability as ActivatedAbility
		if activated != null and not activated.effects.is_empty() and activated.effects[0] is CreateContinuousEffect \
				and (activated.effects[0] as CreateContinuousEffect).continuous is BecomeCopyContinuousEffect:
			count += 1
	return count


func _view_of(engine: MmEngine, object_id: int) -> MmObjectView:
	for seen: MmObjectView in engine.view_for(engine.hero()).battlefield:
		if seen.id == object_id:
			return seen
	return null


func _bear() -> MmCardDefinition:
	var bear: MmCardDefinition = Scenario.creature("Bear", 2, 2, [VigilanceAbility.new()])
	bear.subtypes = ["Bear"]
	bear.color_indicator = [CardColor.GREEN]
	return bear


func _ox() -> MmCardDefinition:
	return Scenario.creature("Ox", 4, 4)


func _hero_named(engine: MmEngine, card_name: String) -> int:
	return Scenario.permanent_named(engine, engine.hero().id, card_name)


func _villain_named(engine: MmEngine, card_name: String) -> int:
	return Scenario.permanent_named(engine, engine.villain().id, card_name)


func _object(id: int) -> MmReference:
	return MmReference.to_object(id)


func _hero_main(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition],
		hand: Array[MmCardDefinition] = []) -> MmEngine:
	var none: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, villain_permanents, hand)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, villain_permanents, hand, none, 3,
		Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine
