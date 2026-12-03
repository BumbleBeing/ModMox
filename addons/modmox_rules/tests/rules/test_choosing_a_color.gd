extends GutTest
## "Choose a color" as a spell resolves (CR 608.2d, engine ADR 0119): a ChooseColorEffect
## asks its controller a ChooseColorDecision as it begins, and the color chosen is kept for
## the effects after it, as Feat of Resistance's "It gains protection from the color of your
## choice until end of turn" reads it through a ProtectionFromChosenColorContinuousEffect.
## Feat is an instant costing {0}: "Put a +1/+1 counter on target creature you control.
## Choose a color. It gains protection from that color until end of turn." Goblin is a red
## creature and Drake a blue one, each costing {0}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const PLUS_ONE := MmCounter.Kind.PLUS_ONE_PLUS_ONE
const RED := MmCardTypes.CardColor.RED
const BLUE := MmCardTypes.CardColor.BLUE


func test_the_color_is_asked_of_the_caster_once_the_effect_before_it_is_done() -> void:
	var engine: MmEngine = _hero_main()
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Bears")

	assert_eq(_cast_to_color(engine, bears), "")

	var asked: ChooseColorDecision = engine.pending_decision() as ChooseColorDecision
	assert_not_null(asked, "CR 608.2d: the color is chosen as the spell resolves.")
	assert_eq(asked.player_id, engine.hero().id)
	assert_eq(asked.stack_object_id, Scenario.stack_ids(engine)[0], "Asked for Feat, still on the stack.")
	assert_eq(asked.colors, [MmCardTypes.CardColor.WHITE, BLUE, MmCardTypes.CardColor.BLACK, RED,
		MmCardTypes.CardColor.GREEN], "Every color, in WUBRG order.")
	assert_eq(Scenario.counters_on(engine, bears, PLUS_ONE), 1, "CR 608.2c: the counter came first.")


func test_the_creature_gains_protection_from_the_chosen_color_only() -> void:
	var engine: MmEngine = _hero_main()
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Bears")
	assert_eq(_cast_to_color(engine, bears), "")

	assert_eq(engine.submit(_answer_for(engine, RED)), "")

	var state: MmGameState = engine.game_state()
	assert_true(Scenario.now(engine, bears).has_ability(ProtectionAbility))
	assert_true(ProtectionRules.protects(state, state.object(bears), _villains(engine, "Goblin")), "Protection from red.")
	assert_false(ProtectionRules.protects(state, state.object(bears), _villains(engine, "Drake")), "Not from blue.")


func test_the_protection_ends_with_the_turn() -> void:
	var engine: MmEngine = _hero_main()
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Bears")
	assert_eq(_cast_to_color(engine, bears), "")
	assert_eq(engine.submit(_answer_for(engine, RED)), "")

	assert_eq(Scenario.play_until_game_turn(engine, 4), "")

	var state: MmGameState = engine.game_state()
	assert_false(ProtectionRules.protects(state, state.object(bears), _villains(engine, "Goblin")))
	assert_eq(Scenario.counters_on(engine, bears, PLUS_ONE), 1, "The counter stays.")


func test_no_color_chosen_gives_no_protection() -> void:
	# A ProtectionFromChosenColorContinuousEffect with no ChooseColorEffect before it.
	var engine: MmEngine = _hero_main()
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Bears")
	var protection: ProtectionFromChosenColorContinuousEffect = ProtectionFromChosenColorContinuousEffect.new()
	protection.affected = Scenario.targeted(0)
	var context: MmEffectContext = MmEffectContext.new(engine.hero().id, 0, [MmReference.to_object(bears)])

	assert_eq(protection.numbers(engine.game_state(), context), [MmEffectContext.NO_COLOR])
	var characteristics: MmCharacteristics = Scenario.now(engine, bears).copy()
	protection.apply_to(characteristics, [MmEffectContext.NO_COLOR])
	assert_false(characteristics.has_ability(ProtectionAbility))


func test_an_answer_outside_the_colors_is_refused() -> void:
	var engine: MmEngine = _hero_main()
	assert_eq(_cast_to_color(engine, Scenario.permanent_named(engine, engine.hero().id, "Bears")), "")

	assert_ne(engine.submit(5), "")
	assert_ne(engine.submit(-1), "")
	assert_true(engine.pending_decision() is ChooseColorDecision, "Still asked.")


# --- Helpers ---------------------------------------------------------------------------


func _feat() -> MmCardDefinition:
	var protection: ProtectionFromChosenColorContinuousEffect = ProtectionFromChosenColorContinuousEffect.new()
	protection.affected = Scenario.targeted(0)
	return Scenario.instant("Feat", Scenario.mana_cost(0), [Scenario.target(Scenario.creature_you_control())],
		[Scenario.put_counters(PLUS_ONE, 1, Scenario.targeted(0)), ChooseColorEffect.new(),
			Scenario.until_end_of_turn(protection)])


## Casts Feat at [param target] and passes until its color is asked.
func _cast_to_color(engine: MmEngine, target: int) -> String:
	var error: String = Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Feat"),
		[MmReference.to_object(target)])
	if error != "":
		return error
	return Scenario.autoplay(engine, func(running: MmEngine) -> bool: return running.pending_decision() is ChooseColorDecision)


## The answer to the pending ChooseColorDecision that chooses [param color].
func _answer_for(engine: MmEngine, color: MmCardTypes.CardColor) -> int:
	return (engine.pending_decision() as ChooseColorDecision).colors.find(color)


func _villains(engine: MmEngine, card_name: String) -> int:
	return Scenario.permanent_named(engine, engine.villain().id, card_name)


func _hero_main() -> MmEngine:
	var engine: MmEngine = Scenario.hero_main([Scenario.creature("Bears", 2, 2)], [_feat()],
		[Scenario.colored_creature("Goblin", [RED]), Scenario.colored_creature("Drake", [BLUE])])
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
