extends GutTest
## A reflexive triggered ability on what an earlier effect of its ability did (CR 603.12,
## engine ADR 0088's eighth addendum), as Thorin, Mountain-king has it: "When this creature
## enters, attach any number of target Equipment you control to target creature you control.
## When one or more Equipment become attached to that creature this way, that creature deals
## damage equal to its power to up to one target creature." The Hero has a Bear (2/2), a
## Sword (+1/+1) and a Greatsword (+2/+2), and casts a Thorin costing {0}; the Villain has an
## Ogre (5/5) and a Rat (1/1). The Bear with both is a 5/5.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_it_attaches_the_chosen_equipment_and_that_creature_deals_damage_equal_to_its_power() -> void:
	var engine: MmEngine = _ready_with()
	var bear: int = _hero_permanent(engine, "Bear")
	var ogre: int = _villain_permanent(engine, "Ogre")
	assert_eq(_cast_thorin(engine, [_hero_permanent(engine, "Sword"), _hero_permanent(engine, "Greatsword")], bear), "")
	assert_eq(_play_to_damage_target(engine), "")

	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(ogre)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var dealt: Array[DamageEvent] = _damage_to(engine, ogre)
	assert_eq(dealt.size(), 1)
	assert_eq(dealt[0].amount, 5, "The Bear's power with both Equipment's bonuses.")
	assert_eq(dealt[0].source_object_id, bear, "That creature deals it, not Thorin.")
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Ogre"), -1)
	assert_eq(Scenario.triggers_of(engine, "Thorin"), 2, "One reflexive trigger for one or more Equipment.")


func test_the_damage_target_is_chosen_once_the_equipment_is_attached() -> void:
	var engine: MmEngine = _ready_with()
	var bear: int = _hero_permanent(engine, "Bear")
	var sword: int = _hero_permanent(engine, "Sword")
	var greatsword: int = _hero_permanent(engine, "Greatsword")
	assert_eq(_cast_thorin(engine, [sword, greatsword], bear), "")

	assert_eq(_play_to_damage_target(engine), "")

	var choice: ChooseTargetsDecision = engine.pending_decision() as ChooseTargetsDecision
	assert_not_null(choice, "CR 603.12: its target is chosen as it is put on the stack.")
	assert_eq(choice.most, 1)
	assert_eq([Scenario.attached_to(engine, sword), Scenario.attached_to(engine, greatsword)], [bear, bear],
		"The enters ability has attached them already.")
	var stack: Array[int] = Scenario.stack_ids(engine)
	assert_eq(stack.size(), 1, "The enters ability has left the stack.")
	var reflexive: MmGameObject = engine.game_state().object(stack[0])
	assert_eq(reflexive.source_object_id, _hero_permanent(engine, "Thorin"))
	assert_eq(reflexive.triggering_object_id, bear, "That creature is what it is about.")


func test_with_no_equipment_chosen_nothing_attaches_and_nothing_triggers() -> void:
	var engine: MmEngine = _ready_with()
	var no_equipment: Array[int] = []
	assert_eq(_cast_thorin(engine, no_equipment, _hero_permanent(engine, "Bear")), "")

	assert_eq(_play_to_damage_target(engine), "")

	assert_false(engine.pending_decision() is ChooseTargetsDecision)
	assert_eq(Scenario.triggers_of(engine, "Thorin"), 1, "Only the enters ability triggered.")
	assert_eq(Scenario.attached_to(engine, _hero_permanent(engine, "Sword")), 0)


func test_equipment_already_attached_to_that_creature_does_not_become_attached_so_nothing_triggers() -> void:
	# CR 701.3b: attaching it to what it is attached to already does nothing.
	var engine: MmEngine = _ready_with()
	var bear: int = _hero_permanent(engine, "Bear")
	var sword: int = _hero_permanent(engine, "Sword")
	var greatsword: int = _hero_permanent(engine, "Greatsword")
	assert_eq(Scenario.equip_and_resolve(engine, sword, bear), "")
	assert_eq(Scenario.equip_and_resolve(engine, greatsword, bear), "")
	assert_eq(_cast_thorin(engine, [sword, greatsword], bear), "")

	assert_eq(_play_to_damage_target(engine), "")

	assert_eq(Scenario.triggers_of(engine, "Thorin"), 1)
	assert_true(_damage_to(engine, _villain_permanent(engine, "Ogre")).is_empty())


func test_one_equipment_already_attached_and_one_newly_attached_triggers_it() -> void:
	var engine: MmEngine = _ready_with()
	var bear: int = _hero_permanent(engine, "Bear")
	var sword: int = _hero_permanent(engine, "Sword")
	var ogre: int = _villain_permanent(engine, "Ogre")
	assert_eq(Scenario.equip_and_resolve(engine, sword, bear), "")
	assert_eq(_cast_thorin(engine, [sword, _hero_permanent(engine, "Greatsword")], bear), "")
	assert_eq(_play_to_damage_target(engine), "")

	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(ogre)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_amounts(_damage_to(engine, ogre)), [5])


func test_an_equipment_moved_from_another_creature_becomes_attached_this_way() -> void:
	# CR 701.3a: it is taken from where it was and put onto that creature.
	var engine: MmEngine = _ready_with([], [], [Scenario.creature("Elf", 1, 1)])
	var bear: int = _hero_permanent(engine, "Bear")
	var greatsword: int = _hero_permanent(engine, "Greatsword")
	var ogre: int = _villain_permanent(engine, "Ogre")
	assert_eq(Scenario.equip_and_resolve(engine, greatsword, _hero_permanent(engine, "Elf")), "")
	assert_eq(_cast_thorin(engine, [greatsword], bear), "")
	assert_eq(_play_to_damage_target(engine), "")

	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(ogre)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.attached_to(engine, greatsword), bear)
	assert_eq(_amounts(_damage_to(engine, ogre)), [4])


func test_one_of_two_equipment_destroyed_before_resolution_the_other_still_attaches_and_triggers_it() -> void:
	# CR 608.2b: an illegal target is not attached; the other still is.
	var engine: MmEngine = _ready_with([Scenario.free_shatter()])
	var bear: int = _hero_permanent(engine, "Bear")
	var greatsword: int = _hero_permanent(engine, "Greatsword")
	var ogre: int = _villain_permanent(engine, "Ogre")
	assert_eq(_cast_thorin(engine, [_hero_permanent(engine, "Sword"), greatsword], bear), "")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Shatter"), [MmReference.to_object(greatsword)]), "")
	assert_eq(_play_to_damage_target(engine), "")

	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(ogre)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_amounts(_damage_to(engine, ogre)), [3], "The Bear with the Sword alone.")
	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Ogre"), -1)


func test_with_every_equipment_gone_before_resolution_nothing_attaches_and_nothing_triggers() -> void:
	var engine: MmEngine = _ready_with([Scenario.free_shatter()])
	var sword: int = _hero_permanent(engine, "Sword")
	assert_eq(_cast_thorin(engine, [sword], _hero_permanent(engine, "Bear")), "")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Shatter"), [MmReference.to_object(sword)]), "")

	assert_eq(_play_to_damage_target(engine), "")

	assert_eq(Scenario.triggers_of(engine, "Thorin"), 1)
	assert_eq(Scenario.attached_to(engine, _hero_permanent(engine, "Greatsword")), 0)


func test_with_that_creature_gone_before_resolution_nothing_attaches_and_nothing_triggers() -> void:
	var engine: MmEngine = _ready_with([Scenario.free_bounce("Bounce")])
	var bear: int = _hero_permanent(engine, "Bear")
	var sword: int = _hero_permanent(engine, "Sword")
	var greatsword: int = _hero_permanent(engine, "Greatsword")
	assert_eq(_cast_thorin(engine, [sword, greatsword], bear), "")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Bounce"), [MmReference.to_object(bear)]), "")

	assert_eq(_play_to_damage_target(engine), "")

	assert_eq(Scenario.triggers_of(engine, "Thorin"), 1)
	assert_eq([Scenario.attached_to(engine, sword), Scenario.attached_to(engine, greatsword)], [0, 0])


func test_the_other_player_may_respond_to_the_reflexive_ability_once_the_equipment_is_attached() -> void:
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = _ready_with(no_cards, [Scenario.free_bounce("Bounce")])
	var bear: int = _hero_permanent(engine, "Bear")
	var sword: int = _hero_permanent(engine, "Sword")
	var ogre: int = _villain_permanent(engine, "Ogre")
	assert_eq(_cast_thorin(engine, [sword, _hero_permanent(engine, "Greatsword")], bear), "")
	assert_eq(_play_to_damage_target(engine), "")
	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(ogre)]), "")
	assert_eq(Scenario.pass_priority(engine), "")

	var priority: PriorityDecision = engine.pending_decision() as PriorityDecision
	assert_not_null(priority)
	assert_eq(priority.player_id, engine.villain().id, "CR 603.12: it uses the stack.")
	assert_eq(Scenario.attached_to(engine, sword), bear)
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.villain(), "Bounce"), [MmReference.to_object(ogre)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_hand(engine, engine.villain(), "Ogre"), -1)
	assert_true(_damage_dealt_by(engine, bear).is_empty(), "CR 608.2b: with its only target gone it does nothing.")


func test_its_power_is_read_as_it_resolves_so_an_equipment_destroyed_in_response_lowers_the_damage() -> void:
	var engine: MmEngine = _ready_with([Scenario.free_shatter()])
	var greatsword: int = _hero_permanent(engine, "Greatsword")
	var ogre: int = _villain_permanent(engine, "Ogre")
	assert_eq(_cast_thorin(engine, [_hero_permanent(engine, "Sword"), greatsword], _hero_permanent(engine, "Bear")), "")
	assert_eq(_play_to_damage_target(engine), "")
	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(ogre)]), "")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Shatter"), [MmReference.to_object(greatsword)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_amounts(_damage_to(engine, ogre)), [3], "CR 608.2h: its power as it resolves.")
	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Ogre"), -1)


func test_its_power_is_read_as_it_resolves_so_a_pump_in_response_raises_the_damage() -> void:
	var engine: MmEngine = _ready_with([Scenario.pump_spell("Might", 2, 0)])
	var bear: int = _hero_permanent(engine, "Bear")
	var ogre: int = _villain_permanent(engine, "Ogre")
	assert_eq(_cast_thorin(engine, [_hero_permanent(engine, "Sword")], bear), "")
	assert_eq(_play_to_damage_target(engine), "")
	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(ogre)]), "")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Might"), [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_amounts(_damage_to(engine, ogre)), [5], "A 3/3 with +2/+0.")
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Ogre"), -1)


func test_that_creature_gone_before_it_resolves_still_deals_damage_as_it_last_existed() -> void:
	# CR 603.7c, 608.2h: it is not affected, so it acts as it last existed.
	var engine: MmEngine = _ready_with([Scenario.free_bounce("Bounce")])
	var bear: int = _hero_permanent(engine, "Bear")
	var ogre: int = _villain_permanent(engine, "Ogre")
	assert_eq(_cast_thorin(engine, [_hero_permanent(engine, "Sword"), _hero_permanent(engine, "Greatsword")], bear), "")
	assert_eq(_play_to_damage_target(engine), "")
	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(ogre)]), "")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Bounce"), [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_hand(engine, engine.hero(), "Bear"), -1)
	var dealt: Array[DamageEvent] = _damage_to(engine, ogre)
	assert_eq(_amounts(dealt), [5], "The Bear as it last existed, with both Equipment.")
	assert_eq(dealt[0].source_object_id, bear)


func test_with_no_target_chosen_it_resolves_and_deals_no_damage() -> void:
	# CR 601.2c, 603.3d: "up to one" may choose none, and it still goes on the stack.
	var engine: MmEngine = _ready_with()
	var bear: int = _hero_permanent(engine, "Bear")
	assert_eq(_cast_thorin(engine, [_hero_permanent(engine, "Sword")], bear), "")
	assert_eq(_play_to_damage_target(engine), "")
	var none: Array[MmReference] = []

	assert_eq(Scenario.choose_targets(engine, none), "")
	assert_eq(Scenario.stack_ids(engine).size(), 1)
	var reflexive: int = Scenario.stack_ids(engine)[0]
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_not_null(Scenario.left_stack(engine, reflexive))
	assert_true(Scenario.events_of(engine, TriggerRemovedEvent).is_empty())
	assert_true(_damage_dealt_by(engine, bear).is_empty())


func test_it_is_saved_with_its_card() -> void:
	var path: String = "user://test_reflexive_triggers_after_attaching.tres"
	assert_eq(ResourceSaver.save(Scenario.thorin(), path), OK)

	var loaded: MmCardDefinition = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmCardDefinition

	var deals: ReflexiveTriggerEffect = (loaded.abilities[1] as TriggeredAbility).effects[1] as ReflexiveTriggerEffect
	var attached: AttachedThisWayCondition = deals.condition as AttachedThisWayCondition
	assert_not_null(attached)
	assert_eq((attached.filter as HasSubtypeFilter).subtype, "Equipment")
	assert_eq((attached.to as TargetSelection).target_index, 1)
	assert_eq((deals.triggering_object as TargetSelection).target_index, 1)
	DirAccess.remove_absolute(path)


func test_a_reflexive_trigger_effect_reaches_only_its_triggering_object() -> void:
	# Its own ability's targets are chosen apart; what it is about is the ability's own.
	var deals: ReflexiveTriggerEffect = ((Scenario.thorin().abilities[1] as TriggeredAbility).effects[1]) as ReflexiveTriggerEffect

	var reached: Array[MmSelection] = deals.selections()

	assert_eq(reached.size(), 1)
	assert_eq((reached[0] as TargetSelection).target_index, 1)


## The Hero in their main phase of Game Turn 3 with a Bear, a Sword, a Greatsword and
## [param more], holding a Thorin and [param hand]; the Villain with an Ogre and a Rat,
## holding [param villain_hand].
func _ready_with(hand: Array[MmCardDefinition] = [], villain_hand: Array[MmCardDefinition] = [],
		more: Array[MmCardDefinition] = []) -> MmEngine:
	var hero_permanents: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2), Scenario.sword("Sword", 1),
		Scenario.sword("Greatsword", 2)]
	hero_permanents.append_array(more)
	var villain_permanents: Array[MmCardDefinition] = [Scenario.creature("Ogre", 5, 5), Scenario.creature("Rat", 1, 1)]
	var held: Array[MmCardDefinition] = [Scenario.thorin()]
	held.append_array(hand)
	var engine: MmEngine = Scenario.permanents_ready_with(
		Scenario.combat_setup(hero_permanents, villain_permanents, held, villain_hand),
		hero_permanents, villain_permanents, held, villain_hand, 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine


## Casts the Thorin and chooses [param equipment] and [param creature] as its enters
## ability's targets, leaving that ability on the stack with the Hero holding priority.
func _cast_thorin(engine: MmEngine, equipment: Array[int], creature: int) -> String:
	var error: String = Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Thorin"))
	if error == "":
		error = Scenario.autoplay(engine, func(running: MmEngine) -> bool:
			return running.pending_decision() is ChooseTargetsDecision)
	if error == "":
		var chosen: Array[MmReference] = []
		for id: int in equipment:
			chosen.append(MmReference.to_object(id))
		error = Scenario.choose_targets(engine, chosen)
	return error if error != "" else Scenario.choose_target(engine, MmReference.to_object(creature))


## Plays on until the reflexive ability's target is asked, or until the stack is empty with
## nothing waiting to go on it.
func _play_to_damage_target(engine: MmEngine) -> String:
	return Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.pending_decision() is ChooseTargetsDecision or (running.pending_decision() is PriorityDecision
			and running.game_state().stack.is_empty() and running.game_state().pending_triggers.is_empty()))


func _hero_permanent(engine: MmEngine, card_name: String) -> int:
	return Scenario.permanent_named(engine, engine.hero().id, card_name)


func _villain_permanent(engine: MmEngine, card_name: String) -> int:
	return Scenario.permanent_named(engine, engine.villain().id, card_name)


## Every damage event dealt to [param object_id], in order.
func _damage_to(engine: MmEngine, object_id: int) -> Array[DamageEvent]:
	var found: Array[DamageEvent] = []
	for event: MmEvent in Scenario.events_of(engine, DamageEvent):
		var damage: DamageEvent = event as DamageEvent
		if damage.recipient.is_object() and damage.recipient.id == object_id:
			found.append(damage)
	return found


## Every damage event [param object_id] dealt, in order.
func _damage_dealt_by(engine: MmEngine, object_id: int) -> Array[DamageEvent]:
	var found: Array[DamageEvent] = []
	for event: MmEvent in Scenario.events_of(engine, DamageEvent):
		if (event as DamageEvent).source_object_id == object_id:
			found.append(event as DamageEvent)
	return found


func _amounts(dealt: Array[DamageEvent]) -> Array[int]:
	var amounts: Array[int] = []
	for damage: DamageEvent in dealt:
		amounts.append(damage.amount)
	return amounts
