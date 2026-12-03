extends GutTest
## "Whenever you sacrifice a Clue", as Ulvenwald Mysteries says (CR 701.21a, engine ADR 0098's
## addendum): a ZoneChangeTrigger from the battlefield that waits only for a sacrifice, by
## the player whose permanent it was. Watcher is an enchantment costing {0}: "Whenever you
## sacrifice a Clue, you gain 1 life." A Clue is an artifact with "{0}, Sacrifice this
## artifact: Draw a card."; Investigate is an instant costing {0} that makes a Clue token.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func test_sacrificing_a_clue_for_its_card_triggers_it() -> void:
	var engine: MmEngine = Scenario.hero_main([_watcher("Watcher"), _clue_card()], [])
	assert_not_null(engine)
	var life: int = engine.hero().life

	assert_eq(Scenario.activate(engine, Scenario.permanent_named(engine, engine.hero().id, "Clue")), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.triggers_of(engine, "Watcher"), 1)
	assert_eq(engine.hero().life, life + 1)


func test_sacrificing_a_clue_token_triggers_it() -> void:
	var engine: MmEngine = Scenario.hero_main([_watcher("Watcher")], [Scenario.free_tokens("Investigate", _clue_token())])
	assert_not_null(engine)
	assert_eq(Scenario.cast_and_resolve(engine, "Investigate"), "")
	var clue: int = Scenario.tokens_on_battlefield(engine)[0]

	assert_eq(Scenario.activate(engine, clue), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.triggers_of(engine, "Watcher"), 1)


func test_a_clue_destroyed_triggers_nothing() -> void:
	var shatter: MmCardDefinition = Scenario.instant("Shatter", Scenario.mana_cost(0),
		[Scenario.target(Scenario.of_type(MmCardTypes.CardType.ARTIFACT))], [Scenario.destroy(Scenario.targeted(0))])
	var engine: MmEngine = Scenario.hero_main([_watcher("Watcher"), _clue_card()], [shatter])
	assert_not_null(engine)
	var clue: int = Scenario.permanent_named(engine, engine.hero().id, "Clue")

	assert_eq(Scenario.cast_and_resolve(engine, "Shatter", [MmReference.to_object(clue)]), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Clue"), -1)
	assert_eq(Scenario.triggers_of(engine, "Watcher"), 0, "It was destroyed, not sacrificed.")


func test_another_players_sacrifice_triggers_nothing() -> void:
	var engine: MmEngine = Scenario.hero_main([_watcher("Hero Watcher"), _clue_card()], [], [_watcher("Villain Watcher")])
	assert_not_null(engine)

	assert_eq(Scenario.activate(engine, Scenario.permanent_named(engine, engine.hero().id, "Clue")), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.triggers_of(engine, "Hero Watcher"), 1)
	assert_eq(Scenario.triggers_of(engine, "Villain Watcher"), 0, "The Villain sacrificed nothing.")


func test_sacrificing_something_else_triggers_nothing() -> void:
	var engine: MmEngine = Scenario.hero_main([_watcher("Watcher"), Scenario.artifact("Trinket", [_clue_ability()])], [])
	assert_not_null(engine)

	assert_eq(Scenario.activate(engine, Scenario.permanent_named(engine, engine.hero().id, "Trinket")), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Trinket"), -1)
	assert_eq(Scenario.triggers_of(engine, "Watcher"), 0, "Not a Clue.")


# --- Helpers ---------------------------------------------------------------------------


func _watcher(card_name: String) -> MmCardDefinition:
	var sacrificed: ZoneChangeTrigger = ZoneChangeTrigger.new()
	sacrificed.any_from_zone = false
	sacrificed.from_zone = MmZone.Kind.BATTLEFIELD
	sacrificed.any_to_zone = true
	sacrificed.is_sacrifice_only = true
	sacrificed.filter = Scenario.has_subtype("Clue")
	sacrificed.whose = MmTrigger.Whose.YOU
	var definition: MmCardDefinition = Scenario.vanilla(card_name)
	definition.card_types = [MmCardTypes.CardType.ENCHANTMENT]
	definition.mana_cost = Scenario.mana_cost(0)
	definition.abilities = [Scenario.triggered(sacrificed, [Scenario.gain_life(1, Scenario.you())])]
	return definition


func _clue_card() -> MmCardDefinition:
	var clue: MmCardDefinition = Scenario.artifact("Clue", [_clue_ability()])
	clue.subtypes = ["Clue"]
	return clue


func _clue_token() -> MmCardDefinition:
	var clue: MmCardDefinition = MmCardDefinition.new()
	clue.name = "Clue Token"
	clue.card_types = [MmCardTypes.CardType.ARTIFACT]
	clue.subtypes = ["Clue"]
	clue.abilities = [_clue_ability()]
	return clue


## "{0}, Sacrifice this artifact: Draw a card."
func _clue_ability() -> ActivatedAbility:
	var draw: DrawCardsEffect = DrawCardsEffect.new()
	draw.amount = Scenario.constant(1)
	draw.players = Scenario.you()
	return Scenario.activated(Scenario.mana_cost(0), [SacrificeThisCost.new()], [draw])
