extends GutTest
## The Board Evaluator's weights are AI Profile settings, so a Calibration can tune them
## (ADR 0123). F8: with the values its constants had, it scores every position as before; and
## every tuned setting reaches the score.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step

const PLAINS: String = "res://content/cards/alpha/plains.tres"
const TREASURE: String = "res://content/tokens/treasure.tres"

## The Board Evaluator's constants before they became AI Profile settings, so this test still
## holds once a Calibration changes the defaults.
const MILESTONE_12_WEIGHTS: Dictionary[String, int] = {
	"life_value": 2, "land_value": 8, "hand_card_value": 5, "hand_mana_value_bonus": 10, "summoning_sick_percent": 90,
	"creature_base_value": 80, "creature_damage_value": 15, "creature_toughness_value": 10,
	"creature_mana_value_bonus": 5, "noncreature_value": 50, "noncreature_mana_value_bonus": 30,
	"used_up_token_value": 15, "flying_bonus_per_damage": 10, "deathtouch_bonus": 25, "lifelink_bonus": 10,
	"lifelink_bonus_per_damage": 10, "double_strike_bonus": 10, "double_strike_bonus_per_damage": 15,
	"first_strike_bonus": 10, "first_strike_bonus_per_damage": 5, "vigilance_bonus_per_damage_and_toughness": 5,
	"trample_bonus_per_damage_over_one": 5, "evasion_bonus_per_damage": 5, "unblockable_bonus_per_damage": 15,
	"indestructible_bonus": 70, "protection_bonus": 20, "defender_cost": 40, "defender_cost_per_damage": 9,
	"cant_block_cost_per_toughness": 5, "can_block_only_cost_per_toughness": 2, "activated_ability_bonus": 10,
}

## The tuned settings that steer combat rather than score a position.
const COMBAT_SETTINGS: Array[String] = ["chance_to_attack_into_trade", "life_danger_threshold"]

## What each of the Hero's permanents was worth under the constants: 80, 15 a point of the
## damage it assigns, 10 a point of toughness and 5 a point of mana value, and each keyword's
## bonus or cost.
const WORTH: Dictionary[String, int] = {
	"Plain": 80 + 30 + 20 + 10,
	"Flier": 80 + 45 + 20 + 30,
	"Deathtoucher": 80 + 15 + 10 + 25,
	"Lifelinker": 80 + 30 + 30 + 10 + 20,
	"Double Striker": 80 + 30 + 20 + 10 + 30,
	"First Striker": 80 + 45 + 10 + 10 + 15,
	"Vigilant": 80 + 30 + 40 + 30,
	"Trampler": 80 + 60 + 40 + 15,
	"Menacer": 80 + 45 + 30 + 15,
	"Skulker": 80 + 30 + 10 + 10,
	"Picky Evader": 80 + 30 + 20 + 10,
	"Lone Evader": 80 + 30 + 20 + 10,
	"Unblockable": 80 + 15 + 20 + 15,
	"Indestructible": 80 + 30 + 20 + 70,
	"Protected": 80 + 30 + 20 + 20,
	"Wall": 80 + 0 + 50 - 40,
	"Pacifist": 80 + 45 + 30 - 27 - 40,
	"Coward": 80 + 30 + 30 - 15,
	"Picky Blocker": 80 + 30 + 40 - 8,
	"Healer": 80 + 15 + 10 + 10,
	"Newcomer": (80 + 30 + 20 + 10) * 90 / 100,
	"Plains": 8,
	"Relic": 50 + 60,
	"Treasure Token": 15,
}


func test_with_its_old_constants_the_board_evaluator_values_every_permanent_as_before() -> void:
	var engine: MmEngine = _board()
	var state: MmGameState = engine.game_state()
	var profile: AiProfile = _milestone_12_profile()

	var values: Dictionary[String, int] = {}
	for permanent: MmGameObject in state.battlefield.objects():
		if permanent.controller_id == engine.hero().id:
			values[state.characteristics_of(permanent).name] = AiBoardEvaluator.permanent_value(state, permanent, profile)

	assert_eq(values, WORTH)


func test_with_its_old_constants_the_board_evaluator_values_a_side_as_before() -> void:
	var engine: MmEngine = _board()
	var state: MmGameState = engine.game_state()
	var hand: int = 0
	for card: MmGameObject in engine.hero().hand.objects():
		hand += 5 if state.characteristics_of(card).has_card_type(MmCardTypes.CardType.LAND) else 5 + 10 * 2
	var permanents: int = 0
	for worth: int in WORTH.values():
		permanents += worth

	assert_eq(AiBoardEvaluator.side_value(state, engine.hero().id, _milestone_12_profile()),
		2 * 20 + hand + permanents, "Two points a point of life, the hand and the permanents.")


func test_every_tuned_setting_that_scores_a_position_reaches_the_score() -> void:
	var engine: MmEngine = _board()
	var state: MmGameState = engine.game_state()
	var ranges: Dictionary[String, Vector2i] = AiProfile.calibrated_ranges()
	var base: int = AiBoardEvaluator.side_value(state, engine.hero().id, _milestone_12_profile())

	for setting: String in MILESTONE_12_WEIGHTS:
		assert_true(ranges.has(setting), "%s declares its range." % setting)
	for setting: String in ranges:
		if COMBAT_SETTINGS.has(setting):
			continue
		var changed: AiProfile = _milestone_12_profile()
		var value: int = changed.get(setting)
		changed.set(setting, value + 1 if value < ranges[setting].y else value - 1)

		assert_ne(AiBoardEvaluator.side_value(state, engine.hero().id, changed), base, setting)


func _milestone_12_profile() -> AiProfile:
	var profile: AiProfile = AiProfile.new()
	for setting: String in MILESTONE_12_WEIGHTS:
		profile.set(setting, MILESTONE_12_WEIGHTS[setting])
	return profile


## The Hero, on Game Turn 3 with a hand of Plains and Relics, controls a creature with each
## keyword the Board Evaluator weighs, made on Game Turn 1, a Newcomer made just now, a
## Plains, a Relic and a Treasure.
func _board() -> MmEngine:
	var relic: MmCardDefinition = Scenario.artifact("Relic", [])
	relic.mana_cost = Scenario.mana_cost(2)
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([relic, load(PLAINS)]), Scenario.cycled([load(PLAINS)]))
	var engine: MmEngine = MmEngine.start(setup)
	assert_eq(Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN), "")
	var flying: AllOfFilter = Scenario.creatures_with(FlyingAbility)
	var plain: MmCardDefinition = Scenario.creature("Plain", 2, 2, [], Scenario.mana_cost(2))
	var made: Array[MmCardDefinition] = [
		plain,
		Scenario.creature("Flier", 3, 2, [FlyingAbility.new()]),
		Scenario.creature("Deathtoucher", 1, 1, [DeathtouchAbility.new()]),
		Scenario.creature("Lifelinker", 2, 3, [LifelinkAbility.new()]),
		Scenario.creature("Double Striker", 2, 2, [DoubleStrikeAbility.new()]),
		Scenario.creature("First Striker", 3, 1, [FirstStrikeAbility.new()]),
		Scenario.creature("Vigilant", 2, 4, [VigilanceAbility.new()]),
		Scenario.creature("Trampler", 4, 4, [TrampleAbility.new()]),
		Scenario.creature("Menacer", 3, 3, [MenaceAbility.new()]),
		Scenario.creature("Skulker", 2, 1, [SkulkAbility.new()]),
		Scenario.creature("Picky Evader", 2, 2, [Scenario.cant_be_blocked_by(flying)]),
		Scenario.creature("Lone Evader", 2, 2, [CantBeBlockedByMoreThanOneAbility.new()]),
		Scenario.creature("Unblockable", 1, 2, [CantBeBlockedAbility.new()]),
		Scenario.creature("Indestructible", 2, 2, [IndestructibleAbility.new()]),
		Scenario.creature("Protected", 2, 2, [Scenario.protection_from(Scenario.of_color(MmCardTypes.CardColor.RED))]),
		Scenario.creature("Wall", 0, 5, [DefenderAbility.new()]),
		Scenario.creature("Pacifist", 3, 3, [CantAttackAbility.new()]),
		Scenario.creature("Coward", 2, 3, [CantBlockAbility.new()]),
		Scenario.creature("Picky Blocker", 2, 4, [Scenario.can_block_only(flying)]),
		Scenario.healer("Healer"),
		load(PLAINS), relic, load(TREASURE)]
	for definition: MmCardDefinition in made:
		engine.game_state().perform(TokenCreatedEvent.new(definition, engine.hero().id))  # As a card making one would.
	assert_eq(Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN), "")
	var newcomer: MmCardDefinition = plain.duplicate()
	newcomer.name = "Newcomer"
	engine.game_state().perform(TokenCreatedEvent.new(newcomer, engine.hero().id))
	assert_ne(Scenario.card_in_hand(engine, engine.hero(), "Relic"), -1, "The hand holds a card that is not a land.")
	return engine
