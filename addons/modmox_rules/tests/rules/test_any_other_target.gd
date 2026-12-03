extends GutTest
## "Any other target", as Arc Trail says (CR 115.3, 601.2c, engine ADR 0014's fifth
## addendum): a TargetRequirement with is_other never offers a target already chosen for
## the same spell or ability. Arc Trail is a sorcery costing {0}: "Arc Trail deals 2 damage to
## any target and 1 damage to any other target."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func test_the_other_target_is_never_the_first() -> void:
	var engine: MmEngine = Scenario.hero_main([], [_arc_trail()], [Scenario.creature("Ogre", 3, 3)])
	assert_not_null(engine)
	var ogre: MmReference = MmReference.to_object(Scenario.permanent_named(engine, engine.villain().id, "Ogre"))
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Arc Trail")), "")
	assert_eq(Scenario.choose_target(engine, ogre), "")

	var second: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_not_null(second)
	assert_false(second.candidates.any(func(candidate: MmReference) -> bool: return candidate.equals(ogre)),
		"Not the Ogre again.")
	assert_eq(second.candidates.size(), 2, "Either player.")


func test_without_is_other_the_first_target_may_be_chosen_again() -> void:
	var engine: MmEngine = Scenario.hero_main([], [_arc_trail(false)], [Scenario.creature("Ogre", 3, 3)])
	assert_not_null(engine)
	var ogre: MmReference = MmReference.to_object(Scenario.permanent_named(engine, engine.villain().id, "Ogre"))
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Arc Trail")), "")
	assert_eq(Scenario.choose_target(engine, ogre), "")

	var second: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_true(second.candidates.any(func(candidate: MmReference) -> bool: return candidate.equals(ogre)),
		"CR 115.3: one object may be the target of two words \"target\".")


func test_it_deals_two_to_the_first_and_one_to_the_other() -> void:
	var engine: MmEngine = Scenario.hero_main([], [_arc_trail()], [Scenario.creature("Ogre", 3, 3)])
	assert_not_null(engine)
	var ogre: int = Scenario.permanent_named(engine, engine.villain().id, "Ogre")
	var life: int = engine.villain().life

	assert_eq(Scenario.cast_and_resolve(engine, "Arc Trail",
		[MmReference.to_player(engine.villain().id), MmReference.to_object(ogre)]), "")

	assert_eq(engine.villain().life, life - 2)
	assert_eq(engine.game_state().object(ogre).damage_marked, 1)


## "Arc Trail deals 2 damage to any target and 1 damage to any other target." With
## [param is_other] off, the second is "any target".
func _arc_trail(is_other: bool = true) -> MmCardDefinition:
	var other: TargetRequirement = Scenario.any_target()
	other.is_other = is_other
	return Scenario.sorcery("Arc Trail", Scenario.mana_cost(0), [Scenario.any_target(), other],
		[Scenario.deal_damage(2, Scenario.targeted(0)), Scenario.deal_damage(1, Scenario.targeted(1))])
