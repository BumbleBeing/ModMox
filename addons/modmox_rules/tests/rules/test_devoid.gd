extends GutTest
## Devoid (CR 702.114a): "This object is colorless." It is a characteristic-defining ability
## (CR 604.3), so it works in every zone, and it applies in layer 5 before the layer's
## continuous effects (CR 613.3), so an effect that sets its colors still does. Its mana cost
## is left as it is, and so is the mana it takes to cast (ADR 0075's addendum). Shade is a
## 2/2 costing {0} with a black color indicator, so it can be cast without lands; Pocket Shade
## costs {B}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const CardColor := MmCardTypes.CardColor
const NO_CARDS: Array[MmCardDefinition] = []


func test_it_is_colorless_on_the_battlefield() -> void:
	var engine: MmEngine = _main_with([_shade("Shade", [DevoidAbility.new()]), _shade("Plain Shade")], NO_CARDS)
	var shade: int = Scenario.permanent_named(engine, engine.hero().id, "Shade")
	var plain: int = Scenario.permanent_named(engine, engine.hero().id, "Plain Shade")

	assert_true(Scenario.now(engine, shade).colors.is_empty())
	assert_eq(Scenario.now(engine, plain).colors, [CardColor.BLACK] as Array[CardColor], "Without it, black.")


func test_a_filter_for_black_does_not_match_it() -> void:
	var engine: MmEngine = _main_with([_shade("Shade", [DevoidAbility.new()]), _shade("Plain Shade")], NO_CARDS)
	var shade: int = Scenario.permanent_named(engine, engine.hero().id, "Shade")
	var plain: int = Scenario.permanent_named(engine, engine.hero().id, "Plain Shade")
	var context: MmEffectContext = MmEffectContext.new(engine.hero().id, shade)

	var black: HasColorFilter = Scenario.of_color(CardColor.BLACK)

	assert_false(black.matches(engine.game_state(), MmReference.to_object(shade), context))
	assert_true(black.matches(engine.game_state(), MmReference.to_object(plain), context))


func test_in_the_hand_it_is_colorless_and_still_costs_black_mana() -> void:
	# CR 604.3: a characteristic-defining ability works in every zone. CR 702.114a changes
	# its color, never its mana cost.
	var pocket: MmCardDefinition = Scenario.creature("Pocket Shade", 2, 2, [DevoidAbility.new()],
		Scenario.mana_cost(0, [MmMana.Type.BLACK]))
	var engine: MmEngine = _main_with(NO_CARDS, [pocket])
	var in_hand: MmCharacteristics = Scenario.now(engine, Scenario.card_in_hand(engine, engine.hero(), "Pocket Shade"))

	assert_true(in_hand.colors.is_empty())
	assert_eq(in_hand.mana_cost.symbols, [MmMana.Type.BLACK] as Array[MmMana.Type])
	assert_eq(in_hand.mana_cost.mana_value(), 1)


func test_as_printed_it_is_colorless() -> void:
	# A deck screen reads printed characteristics (ADR 0009).
	var pocket: MmCardDefinition = Scenario.creature("Pocket Shade", 2, 2, [DevoidAbility.new()],
		Scenario.mana_cost(0, [MmMana.Type.BLACK]))

	assert_true(MmCharacteristics.printed(pocket).colors.is_empty())


func test_an_effect_that_sets_its_colors_still_does() -> void:
	# CR 613.3: it applies first in layer 5, before the effect.
	var paint: MmCardDefinition = Scenario.creature_spell_until_end_of_turn("Paint Red",
		Scenario.set_colors([CardColor.RED], Scenario.targeted(0)))
	var engine: MmEngine = _main_with([_shade("Shade", [DevoidAbility.new()])], [paint])
	var shade: int = Scenario.permanent_named(engine, engine.hero().id, "Shade")

	assert_eq(Scenario.cast_and_resolve(engine, "Paint Red", [MmReference.to_object(shade)]), "")

	assert_eq(Scenario.now(engine, shade).colors, [CardColor.RED] as Array[CardColor])


func test_after_losing_all_abilities_it_is_still_colorless() -> void:
	# CR 613.1e, 613.1f: it applied in layer 5, before layer 6 takes the ability away.
	var hush: MmCardDefinition = Scenario.creature_spell_until_end_of_turn("Hush",
		Scenario.lose_all_abilities(Scenario.targeted(0)))
	var engine: MmEngine = _main_with([_shade("Shade", [DevoidAbility.new()])], [hush])
	var shade: int = Scenario.permanent_named(engine, engine.hero().id, "Shade")

	assert_eq(Scenario.cast_and_resolve(engine, "Hush", [MmReference.to_object(shade)]), "")

	assert_false(Scenario.now(engine, shade).has_ability(DevoidAbility))
	assert_true(Scenario.now(engine, shade).colors.is_empty())


func test_devoid_is_saved_with_its_card() -> void:
	var path: String = "user://test_devoid.tres"
	assert_eq(ResourceSaver.save(_shade("Shade", [DevoidAbility.new()]), path), OK)

	var loaded: MmCardDefinition = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmCardDefinition

	assert_true(loaded.abilities[0] is DevoidAbility)
	DirAccess.remove_absolute(path)


# --- Helpers ---------------------------------------------------------------------------


## A 2/2 costing {0} with a black color indicator (CR 204), so it is black without black mana.
func _shade(card_name: String, abilities: Array[MmAbility] = []) -> MmCardDefinition:
	var shade: MmCardDefinition = Scenario.creature(card_name, 2, 2, abilities)
	shade.color_indicator = [CardColor.BLACK] as Array[CardColor]
	return shade


## The Hero's [param hero_permanents] on the battlefield, with [param hero_extras] in hand, in
## the Hero's main phase.
func _main_with(hero_permanents: Array[MmCardDefinition], hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hero_extras)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine
