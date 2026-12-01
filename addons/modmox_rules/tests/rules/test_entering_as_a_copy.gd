extends GutTest
## "You may have this enchantment enter as a copy of any artifact or enchantment on the
## battlefield.", as Mirrormade says (CR 707.5, 614.1c): whatever puts it onto the battlefield
## asks first whether it enters as a copy, then of which, and it arrives already a copy, with
## the copiable values that permanent had then (engine ADR 0052's second addendum). Its own
## ability is then gone, the copied permanent's "enters" abilities trigger, and nothing that
## later happens to the copied permanent changes it. Mirrormade is an enchantment costing {0}
## with that ability; Idol is an artifact costing {0}, "When this artifact enters, you gain 3
## life." and "{0}: You gain 1 life."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step

## The setup _hero_main() last started from, for a replay.
var _setup: MmEncounterSetup = null


func test_it_asks_whether_to_enter_as_a_copy_then_of_which() -> void:
	var engine: MmEngine = _hero_main([_idol()], [Scenario.creature("Ogre", 3, 3), _idol("Totem")])

	_cast_mirrormade_until_asked(engine)

	var asked: ChooseYesOrNoDecision = engine.pending_decision() as ChooseYesOrNoDecision
	assert_not_null(asked)
	assert_true(asked.enters_as_copy)
	assert_eq(asked.player_id, engine.hero().id)
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	var which: ChooseObjectDecision = engine.pending_decision() as ChooseObjectDecision
	assert_not_null(which)
	assert_eq(which.purpose, ChooseObjectDecision.Purpose.COPY)
	assert_eq(_ids(which.candidates), [_permanent(engine, "Idol"), _permanent(engine, "Totem")],
		"Any artifact or enchantment, whoever controls it, in ID order; no creature.")


func test_it_enters_as_a_copy_with_its_name_and_abilities() -> void:
	var engine: MmEngine = _hero_main([_idol()], [])
	var mirrormade: int = _cast_mirrormade_until_asked(engine)

	_copy(engine, "Idol")

	var copy: MmCharacteristics = Scenario.now(engine, _became(engine, mirrormade))
	assert_eq(copy.name, "Idol")
	assert_eq(copy.card_types, [MmCardTypes.CardType.ARTIFACT] as Array[MmCardTypes.CardType], "CR 707.2: no longer an enchantment.")
	assert_eq(copy.abilities.size(), 2, "Its own ability is gone, and the Idol's two are its.")
	assert_false(copy.has_ability(EntersAsCopyAbility))


func test_the_copied_permanents_enters_ability_triggers() -> void:
	var engine: MmEngine = _hero_main([_idol()], [])
	_cast_mirrormade_until_asked(engine)
	var life: int = engine.hero().life

	_copy(engine, "Idol")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.hero().life, life + 3, "CR 707.5: it entered as an Idol, so its enters ability triggered.")


func test_declining_leaves_a_plain_mirrormade() -> void:
	var engine: MmEngine = _hero_main([_idol()], [])
	var mirrormade: int = _cast_mirrormade_until_asked(engine)

	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.NO), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var plain: MmCharacteristics = Scenario.now(engine, _became(engine, mirrormade))
	assert_eq(plain.name, "Mirrormade")
	assert_true(plain.has_card_type(MmCardTypes.CardType.ENCHANTMENT))


func test_with_nothing_to_copy_nothing_is_asked() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.creature("Ogre", 3, 3)])

	var mirrormade: int = _cast_mirrormade_until_asked(engine)

	assert_true(engine.pending_decision() is PriorityDecision, "Nothing to copy, so no question.")
	assert_true(engine.game_state().stack.is_empty())
	assert_eq(Scenario.now(engine, _became(engine, mirrormade)).name, "Mirrormade")


func test_a_copy_of_a_token_is_no_token() -> void:
	var engine: MmEngine = _hero_main([], [], [Scenario.free_tokens("Riches", Scenario.treasure())])
	assert_eq(Scenario.cast_and_resolve(engine, "Riches"), "")
	var mirrormade: int = _cast_mirrormade_until_asked(engine)

	_copy(engine, "Treasure Token")

	var copy: MmGameObject = engine.game_state().object(_became(engine, mirrormade))
	assert_eq(engine.game_state().characteristics_of(copy).name, "Treasure Token")
	assert_false(copy.is_token, "CR 707.2: being a token is no copiable value.")


func test_the_copied_permanent_leaving_changes_nothing() -> void:
	var shatter: MmCardDefinition = Scenario.instant("Shatter", Scenario.mana_cost(0),
		[Scenario.target(Scenario.of_type(MmCardTypes.CardType.ARTIFACT))], [Scenario.destroy(Scenario.targeted(0))])
	var engine: MmEngine = _hero_main([_idol()], [], [shatter])
	var idol: int = _permanent(engine, "Idol")
	var mirrormade: int = _cast_mirrormade_until_asked(engine)
	_copy(engine, "Idol")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Shatter", [MmReference.to_object(idol)]), "")

	assert_eq(Scenario.now(engine, _became(engine, mirrormade)).name, "Idol", "CR 707.5: its values were fixed as it entered.")


func test_simulation_copies_and_replays_keep_the_choice() -> void:
	var engine: MmEngine = _hero_main([_idol()], [])
	var mirrormade: int = _cast_mirrormade_until_asked(engine)
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	assert_eq(copy.submit(0), "")
	assert_eq(engine.submit(0), "")

	assert_eq(Scenario.now(copy, _became(copy, mirrormade)).name, "Idol")
	var replayed: MmEngine = MmEngine.replay(_setup, engine.decision_log())
	assert_eq(replayed.fingerprint(), engine.fingerprint())


## An artifact costing {0}: "When this artifact enters, you gain 3 life." and "{0}: You gain
## 1 life."
func _idol(card_name: String = "Idol") -> MmCardDefinition:
	return Scenario.artifact(card_name, [Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [Scenario.gain_life(3, Scenario.you())]),
		Scenario.activated(Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])])


## Casts the Hero's Mirrormade and passes until it asks whether to enter as a copy, or has
## resolved without asking; returns its Card Identity.
func _cast_mirrormade_until_asked(engine: MmEngine) -> int:
	var card: int = Scenario.card_in_hand(engine, engine.hero(), "Mirrormade")
	var card_id: int = engine.game_state().object(card).card_id
	assert_eq(Scenario.cast(engine, card), "")
	while engine.pending_decision() is PriorityDecision and not engine.game_state().stack.is_empty():
		assert_eq(Scenario.pass_priority(engine), "")
	return card_id


## Says yes, then copies the permanent named [param card_name].
func _copy(engine: MmEngine, card_name: String) -> void:
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	var which: ChooseObjectDecision = engine.pending_decision() as ChooseObjectDecision
	for index: int in which.candidates.size():
		if engine.game_state().characteristics_of(engine.game_state().object(which.candidates[index].id)).name == card_name:
			assert_eq(engine.submit(index), "")
			return
	fail_test("No %s to copy." % card_name)


## The permanent on the battlefield with the Card Identity [param card_id], or -1.
func _became(engine: MmEngine, card_id: int) -> int:
	for permanent: MmGameObject in engine.game_state().battlefield.objects():
		if permanent.card_id == card_id:
			return permanent.id
	return -1


func _permanent(engine: MmEngine, card_name: String) -> int:
	for permanent: MmGameObject in engine.game_state().battlefield.objects():
		if engine.game_state().characteristics_of(permanent).name == card_name:
			return permanent.id
	return -1


func _ids(references: Array[MmReference]) -> Array[int]:
	var ids: Array[int] = []
	for reference: MmReference in references:
		ids.append(reference.id)
	return ids


## Stops in the Hero's precombat main phase of Game Turn 3 holding Mirrormade and
## [param hand], with [param hero_permanents] cast in Game Turn 1 and [param villain_permanents]
## in Game Turn 2.
func _hero_main(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition],
		hand: Array[MmCardDefinition] = []) -> MmEngine:
	var held: Array[MmCardDefinition] = [Scenario.mirrormade()]
	held.append_array(hand)
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, villain_permanents, held)
	_setup = setup
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, villain_permanents, held,
		[] as Array[MmCardDefinition], 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
