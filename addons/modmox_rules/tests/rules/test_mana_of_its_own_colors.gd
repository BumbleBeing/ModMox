extends GutTest
## "Add one mana of any of this creature's colors", as the Mod Druidic gives: its color is
## one of its source's colors as it is activated, chosen as mana of any color's is, one
## Action for each, in WUBRG order (ADR 0072's addendum). A colorless source has none to
## choose, so its ability adds no mana (CR 106.5): it is never offered, and never counted on
## to pay. Each Druid here is a 1/1 costing {0} with a color indicator and "{T}: Add one mana
## of any of this creature's colors."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Type := MmMana.Type
const CardColor := MmCardTypes.CardColor
const NO_CARDS: Array[MmCardDefinition] = []


func test_a_green_druid_offers_green_alone_and_adds_it() -> void:
	var engine: MmEngine = _main_with([Scenario.druid("Druid", [CardColor.GREEN])], NO_CARDS)
	var druid: int = Scenario.permanent_named(engine, engine.hero().id, "Druid")

	var actions: Array[MmAction] = (engine.pending_decision() as PriorityDecision).actions
	assert_eq(Scenario.colors_offered(actions, druid), [Type.GREEN] as Array[int])
	assert_eq(Scenario.activate_for(engine, druid, Type.GREEN), "")

	var pool: Array[MmMana] = engine.hero().mana_pool()
	assert_eq(pool.size(), 1)
	assert_eq([pool[0].type, pool[0].source_object_id], [Type.GREEN, druid])


func test_a_green_and_white_druid_offers_both_in_wubrg_order_and_adds_the_one_chosen() -> void:
	var engine: MmEngine = _main_with([Scenario.druid("Druid", [CardColor.GREEN, CardColor.WHITE])], NO_CARDS)
	var druid: int = Scenario.permanent_named(engine, engine.hero().id, "Druid")

	var actions: Array[MmAction] = (engine.pending_decision() as PriorityDecision).actions
	assert_eq(Scenario.colors_offered(actions, druid), [Type.WHITE, Type.GREEN] as Array[int])
	assert_eq(Scenario.activate_for(engine, druid, Type.WHITE), "")

	assert_eq(engine.hero().mana_pool()[0].type, Type.WHITE)


func test_its_white_pays_for_a_white_creature() -> void:
	var page: MmCardDefinition = Scenario.creature("Page", 1, 1, [], Scenario.mana_cost(0, [Type.WHITE]))
	var engine: MmEngine = _main_with([Scenario.druid("Druid", [CardColor.WHITE])], [page])
	var druid: int = Scenario.permanent_named(engine, engine.hero().id, "Druid")
	var state: MmGameState = engine.game_state()
	assert_true(ManaPayment.can_afford(state, engine.hero().id, Scenario.mana_cost(0, [Type.WHITE])))
	assert_false(ManaPayment.can_afford(state, engine.hero().id, Scenario.mana_cost(0, [Type.GREEN])), "Not its color.")
	_begin_cast(engine, "Page")

	assert_eq(Scenario.pay_for(engine, druid, Type.WHITE), "")

	assert_eq(Scenario.names(engine, engine.game_state().stack), ["Page"], "Paid in full, so cast.")


func test_a_colorless_druid_is_not_offered_and_pays_nothing() -> void:
	var engine: MmEngine = _main_with([Scenario.druid("Druid", [])], NO_CARDS)
	var druid: int = Scenario.permanent_named(engine, engine.hero().id, "Druid")

	var actions: Array[MmAction] = (engine.pending_decision() as PriorityDecision).actions

	assert_eq(Scenario.activate_index(engine.pending_decision() as PriorityDecision, druid), -1, "CR 106.5: nothing to add.")
	assert_eq(Scenario.colors_offered(actions, druid), [] as Array[int])
	assert_false(ManaPayment.can_afford(engine.game_state(), engine.hero().id, Scenario.mana_cost(1)))


func test_an_effect_that_makes_it_red_makes_it_add_red() -> void:
	# Layer 5: its colors as it is activated.
	var paint: MmCardDefinition = Scenario.creature_spell_until_end_of_turn("Paint Red",
		Scenario.set_colors([CardColor.RED], Scenario.targeted(0)))
	var engine: MmEngine = _main_with([Scenario.druid("Druid", [CardColor.GREEN])], [paint])
	var druid: int = Scenario.permanent_named(engine, engine.hero().id, "Druid")

	assert_eq(Scenario.cast_and_resolve(engine, "Paint Red", [MmReference.to_object(druid)]), "")

	var actions: Array[MmAction] = (engine.pending_decision() as PriorityDecision).actions
	assert_eq(Scenario.colors_offered(actions, druid), [Type.RED] as Array[int])
	assert_eq(Scenario.activate_for(engine, druid, Type.RED), "")
	assert_eq(engine.hero().mana_pool()[0].type, Type.RED)


# --- Helpers ---------------------------------------------------------------------------


## The Hero's [param hero_permanents] on the battlefield, with [param hero_extras] in hand, in
## the Hero's main phase.
func _main_with(hero_permanents: Array[MmCardDefinition], hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hero_extras)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine


## Casts the card named [param card_name] from the Hero's hand, up to its first payment.
func _begin_cast(engine: MmEngine, card_name: String) -> void:
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	var index: int = Scenario.cast_index(decision, Scenario.card_in_hand(engine, engine.hero(), card_name))
	assert_ne(index, -1, "%s can be cast." % card_name)
	if index != -1:
		assert_eq(engine.submit(index), "")
