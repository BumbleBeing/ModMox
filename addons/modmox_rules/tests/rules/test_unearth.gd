extends GutTest
## The keyword "Unearth [cost]", as Scrapwork Mutt has it (CR 702.84a, engine ADR 0094's
## second addendum): "[Cost]: Return this card from your graveyard to the battlefield. It
## gains haste. Exile it at the beginning of the next end step. If it would leave the
## battlefield, exile it instead of putting it anywhere else. Activate only as a sorcery."
## Mutt is a 2/1 costing {0} with "Unearth {0}". Shock, an instant costing {0} that deals 2
## damage to any target, puts it into the graveyard.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_it_returns_with_haste_and_may_attack_at_once() -> void:
	var engine: MmEngine = _mutt_in_graveyard()

	assert_eq(_unearth(engine), "")

	var mutt: int = Scenario.permanent_named(engine, engine.hero().id, "Mutt")
	assert_ne(mutt, -1, "Back on the battlefield.")
	assert_true(engine.game_state().characteristics_of(engine.game_state().object(mutt)).has_ability(HasteAbility))
	Scenario.pass_until_step(engine, Step.DECLARE_ATTACKERS)
	assert_eq(Scenario.declare_attackers(engine, [mutt]), "", "Haste: it attacks the turn it returned.")


func test_it_is_exiled_at_the_beginning_of_the_next_end_step() -> void:
	var engine: MmEngine = _mutt_in_graveyard()
	assert_eq(_unearth(engine), "")
	var card: int = _mutt_card(engine)

	Scenario.pass_until_step(engine, Step.END)
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_zone_of_card(engine, card), MmZone.Kind.EXILE, "Exiled, not put into the graveyard.")


func test_destroyed_it_is_exiled_instead() -> void:
	var engine: MmEngine = _mutt_in_graveyard([Scenario.free_destroy("Doom")])
	assert_eq(_unearth(engine), "")
	var mutt: int = Scenario.permanent_named(engine, engine.hero().id, "Mutt")
	var card: int = _mutt_card(engine)

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Doom"), [MmReference.to_object(mutt)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_zone_of_card(engine, card), MmZone.Kind.EXILE, "It never reaches the graveyard to unearth again.")


func test_returned_to_hand_it_is_exiled_instead() -> void:
	var bounce: MmCardDefinition = Scenario.instant("Bounce", Scenario.mana_cost(0),
		[Scenario.target(Scenario.of_type(MmCardTypes.CardType.CREATURE))], [Scenario.return_to_hand(Scenario.targeted(0))])
	var engine: MmEngine = _mutt_in_graveyard([bounce])
	assert_eq(_unearth(engine), "")
	var mutt: int = Scenario.permanent_named(engine, engine.hero().id, "Mutt")
	var card: int = _mutt_card(engine)

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Bounce"), [MmReference.to_object(mutt)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_zone_of_card(engine, card), MmZone.Kind.EXILE, "Not its owner's hand.")


func test_once_it_has_left_and_come_back_a_new_object_stays() -> void:
	# ADR 0008: the replacement and the end step's exile are bound to the unearthed Mutt.
	# Pup, another creature with unearth, cast from the hand, is bound to neither.
	var engine: MmEngine = _mutt_in_graveyard([_mutt("Pup")])
	assert_eq(_unearth(engine), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Pup"), "")

	Scenario.pass_until_step(engine, Step.END)
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Pup"), -1, "Only the unearthed Mutt is exiled.")


func test_it_is_offered_only_from_the_graveyard_and_only_as_a_sorcery() -> void:
	var engine: MmEngine = _hero_main([_mutt()], [_mutt("Pup"), Scenario.free_shock("Shock", 2)])
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	assert_eq(Scenario.activate_index(decision, Scenario.permanent_named(engine, engine.hero().id, "Mutt")), -1,
		"CR 113.6k: not from the battlefield.")
	assert_eq(Scenario.activate_index(decision, Scenario.card_in_hand(engine, engine.hero(), "Pup")), -1, "Nor from the hand.")
	_shock(engine, Scenario.permanent_named(engine, engine.hero().id, "Mutt"))
	var dead: int = Scenario.card_in_graveyard(engine, engine.hero(), "Mutt")
	assert_ne(Scenario.activate_index(engine.pending_decision() as PriorityDecision, dead), -1, "Main phase, empty stack.")

	Scenario.pass_until_step(engine, Step.BEGINNING_OF_COMBAT)

	assert_eq(Scenario.activate_index(engine.pending_decision() as PriorityDecision, dead), -1, "Only as a sorcery.")


func test_it_keeps_what_it_does_through_saving() -> void:
	var path: String = "user://test_unearth.tres"
	assert_eq(ResourceSaver.save(_mutt(), path), OK)
	var loaded: MmCardDefinition = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmCardDefinition
	DirAccess.remove_absolute(path)
	var unearth: UnearthAbility = loaded.abilities[0] as UnearthAbility

	assert_true(unearth.is_activated_from_graveyard)
	assert_true(unearth.is_sorcery_speed)
	assert_eq(unearth.effects.size(), 4, "Return, haste, the end step's exile, and exile instead of leaving.")


# --- Helpers ---------------------------------------------------------------------------


## The Card Identity of the Mutt on the Hero's battlefield.
func _mutt_card(engine: MmEngine) -> int:
	return engine.game_state().object(Scenario.permanent_named(engine, engine.hero().id, "Mutt")).card_id


## The kind of zone the object of Card Identity [param card_id] is in now. The deck holds
## other Mutts, so names would not tell this one apart.
func _zone_of_card(engine: MmEngine, card_id: int) -> MmZone.Kind:
	for zone: MmZone in [engine.hero().hand, engine.hero().graveyard, engine.hero().library, engine.game_state().battlefield,
			engine.game_state().exile]:
		for card: MmGameObject in zone.objects():
			if card.card_id == card_id:
				return zone.kind
	return MmZone.Kind.STACK


## A 2/1 costing {0} with "Unearth {0}".
func _mutt(card_name: String = "Mutt") -> MmCardDefinition:
	var unearth: UnearthAbility = UnearthAbility.new()
	unearth.mana_cost = Scenario.mana_cost(0)
	var abilities: Array[MmAbility] = [unearth]
	return Scenario.creature(card_name, 2, 1, abilities)


## The Hero in their main phase of Game Turn 3 with the Mutt in their graveyard, Shocked, and
## [param hand] in hand.
func _mutt_in_graveyard(hand: Array[MmCardDefinition] = []) -> MmEngine:
	var held: Array[MmCardDefinition] = [Scenario.free_shock("Shock", 2)]
	held.append_array(hand)
	var engine: MmEngine = _hero_main([_mutt()], held)
	_shock(engine, Scenario.permanent_named(engine, engine.hero().id, "Mutt"))
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Mutt"), -1)
	return engine


## Unearths the Mutt from the Hero's graveyard and lets the ability resolve.
func _unearth(engine: MmEngine) -> String:
	var error: String = Scenario.activate(engine, Scenario.card_in_graveyard(engine, engine.hero(), "Mutt"))
	return error if error != "" else Scenario.resolve_stack(engine)


func _hero_main(hero_permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hand)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine


## Casts the Hero's Shock at [param permanent] and lets it resolve.
func _shock(engine: MmEngine, permanent: int) -> void:
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Shock"), [MmReference.to_object(permanent)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
