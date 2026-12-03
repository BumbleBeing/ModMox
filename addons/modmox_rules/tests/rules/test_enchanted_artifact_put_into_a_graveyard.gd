extends GutTest
## "When enchanted artifact is put into a graveyard, return that card to its owner's hand", as
## Tezzeret's Touch says (CR 603.10a, engine ADR 0041's addendum): a ZoneChangeTrigger from the
## battlefield to a graveyard whose Filter is an IsInSelectionFilter over an AttachedToSelection
## with [member AttachedToSelection.is_as_it_last_existed], so the Aura still knows what it was
## attached to once that has left the battlefield, and even when the Aura left with it. "That
## card" is a TriggeringCardSelection. Touch is an Aura costing {0} with "Enchant artifact" and
## those words; Stone and Rock are artifacts costing {0}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const ARTIFACT := MmCardTypes.CardType.ARTIFACT
const ENCHANTMENT := MmCardTypes.CardType.ENCHANTMENT


func test_destroyed_the_enchanted_artifact_returns_to_its_owners_hand() -> void:
	var engine: MmEngine = _hero_main([_stone()], [_touch(), _shatter()])
	var stone: int = Scenario.permanent_named(engine, engine.hero().id, "Stone")
	var card: int = engine.game_state().object(stone).card_id
	assert_eq(Scenario.cast_and_resolve(engine, "Touch", [MmReference.to_object(stone)]), "")

	assert_eq(_cast_and_resolve_stack(engine, "Shatter", [MmReference.to_object(stone)]), "")

	assert_eq(_zone_of_card(engine, card), MmZone.Kind.HAND)
	assert_true(engine.hero().hand.objects().any(func(held: MmGameObject) -> bool: return held.card_id == card))


func test_destroyed_together_with_the_aura_it_returns_all_the_same() -> void:
	# CR 603.10a: a leaves-the-battlefield ability looks back in time, so the Aura, which left
	# with it, still triggers, and still knows what it enchanted.
	var engine: MmEngine = _hero_main([_stone()], [_touch(), _wipe()])
	var stone: int = Scenario.permanent_named(engine, engine.hero().id, "Stone")
	var card: int = engine.game_state().object(stone).card_id
	assert_eq(Scenario.cast_and_resolve(engine, "Touch", [MmReference.to_object(stone)]), "")
	var touch: int = Scenario.permanent_named(engine, engine.hero().id, "Touch")
	var touch_card: int = engine.game_state().object(touch).card_id

	assert_eq(_cast_and_resolve_stack(engine, "Wipe"), "")

	assert_eq(_zone_of_card(engine, touch_card), MmZone.Kind.GRAVEYARD)
	assert_eq(_zone_of_card(engine, card), MmZone.Kind.HAND)


func test_exiled_it_stays_in_exile() -> void:
	var engine: MmEngine = _hero_main([_stone()], [_touch(), _banish()])
	var stone: int = Scenario.permanent_named(engine, engine.hero().id, "Stone")
	var card: int = engine.game_state().object(stone).card_id
	assert_eq(Scenario.cast_and_resolve(engine, "Touch", [MmReference.to_object(stone)]), "")

	assert_eq(_cast_and_resolve_stack(engine, "Banish", [MmReference.to_object(stone)]), "")

	assert_eq(_zone_of_card(engine, card), MmZone.Kind.EXILE, "Never put into a graveyard.")
	assert_eq(engine.game_state().pending_triggers.size(), 0)


func test_the_villains_artifact_returns_to_the_villains_hand() -> void:
	var engine: MmEngine = _hero_main([], [_touch(), _shatter()], [_stone()])
	var stone: int = Scenario.permanent_named(engine, engine.villain().id, "Stone")
	var card: int = engine.game_state().object(stone).card_id
	assert_eq(Scenario.cast_and_resolve(engine, "Touch", [MmReference.to_object(stone)]), "")

	assert_eq(_cast_and_resolve_stack(engine, "Shatter", [MmReference.to_object(stone)]), "")

	assert_true(engine.villain().hand.objects().any(func(held: MmGameObject) -> bool: return held.card_id == card),
		"Its owner's hand, not the Aura's controller's.")


func test_another_artifact_destroyed_returns_nothing() -> void:
	var engine: MmEngine = _hero_main([_stone(), Scenario.artifact("Rock", [])], [_touch(), _shatter()])
	var stone: int = Scenario.permanent_named(engine, engine.hero().id, "Stone")
	var rock: int = Scenario.permanent_named(engine, engine.hero().id, "Rock")
	var card: int = engine.game_state().object(rock).card_id
	assert_eq(Scenario.cast_and_resolve(engine, "Touch", [MmReference.to_object(stone)]), "")

	assert_eq(_cast_and_resolve_stack(engine, "Shatter", [MmReference.to_object(rock)]), "")

	assert_eq(_zone_of_card(engine, card), MmZone.Kind.GRAVEYARD)
	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Touch"), -1)


func test_once_unattached_an_aura_selects_nothing_as_it_is_now() -> void:
	# The default, "enchanted artifact" in a static ability, still finds only a permanent on
	# the battlefield (ADR 0041).
	var engine: MmEngine = _hero_main([_stone()], [_touch(), _shatter()])
	var stone: int = Scenario.permanent_named(engine, engine.hero().id, "Stone")
	assert_eq(Scenario.cast_and_resolve(engine, "Touch", [MmReference.to_object(stone)]), "")
	var touch: int = Scenario.permanent_named(engine, engine.hero().id, "Touch")
	var context: MmEffectContext = MmEffectContext.new(engine.hero().id, touch)
	var as_it_is: AttachedToSelection = AttachedToSelection.new()
	var as_it_was: AttachedToSelection = AttachedToSelection.new()
	as_it_was.is_as_it_last_existed = true
	assert_eq(as_it_is.select(engine.game_state(), context).size(), 1)

	var state: MmGameState = engine.game_state()
	state.perform(ZoneChangeEvent.new(state.object(stone), engine.hero().graveyard, MmZone.BOTTOM, ZoneChangeEvent.Reason.DESTROY))

	assert_eq(as_it_is.select(state, context).size(), 0)
	var found: Array[MmReference] = as_it_was.select(state, context)
	assert_eq(found.size(), 1)
	assert_true(found[0].equals(MmReference.to_object(stone)), "The artifact as it last existed.")


# --- Helpers ---------------------------------------------------------------------------


## An artifact costing {0}.
func _stone() -> MmCardDefinition:
	return Scenario.artifact("Stone", [])


## An Aura costing {0}: "Enchant artifact / When enchanted artifact is put into a graveyard,
## return that card to its owner's hand."
func _touch() -> MmCardDefinition:
	var attached: AttachedToSelection = AttachedToSelection.new()
	attached.is_as_it_last_existed = true
	var enchanted: IsInSelectionFilter = IsInSelectionFilter.new()
	enchanted.selection = attached
	var put: ZoneChangeTrigger = ZoneChangeTrigger.new()
	put.any_from_zone = false
	put.from_zone = MmZone.Kind.BATTLEFIELD
	put.to_zone = MmZone.Kind.GRAVEYARD
	put.filter = enchanted
	var returning: ReturnToHandEffect = ReturnToHandEffect.new()
	returning.selection = TriggeringCardSelection.new()
	var abilities: Array[MmAbility] = [Scenario.triggered(put, [returning])]
	return Scenario.aura("Touch", Scenario.of_type(ARTIFACT), abilities)


## An instant costing {0}: "Destroy target artifact."
func _shatter() -> MmCardDefinition:
	return Scenario.instant("Shatter", Scenario.mana_cost(0), [Scenario.target(Scenario.of_type(ARTIFACT))],
		[Scenario.destroy(Scenario.targeted(0))])


## An instant costing {0}: "Exile target artifact."
func _banish() -> MmCardDefinition:
	return Scenario.instant("Banish", Scenario.mana_cost(0), [Scenario.target(Scenario.of_type(ARTIFACT))],
		[Scenario.exile(Scenario.targeted(0))])


## A sorcery costing {0}: "Destroy all artifacts and enchantments."
func _wipe() -> MmCardDefinition:
	var both: AnyOfFilter = Scenario.any_of([Scenario.of_type(ARTIFACT), Scenario.of_type(ENCHANTMENT)])
	return Scenario.sorcery("Wipe", Scenario.mana_cost(0), [], [Scenario.destroy(Scenario.each(both))])


## Casts [param card_name] from the Hero's hand at [param targets] and resolves the stack,
## triggers and all.
func _cast_and_resolve_stack(engine: MmEngine, card_name: String, targets: Array[MmReference] = []) -> String:
	var error: String = Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), card_name), targets)
	return error if error != "" else Scenario.resolve_stack(engine)


## The kind of zone the object of Card Identity [param card_id] is in now. The decks hold
## other copies, so names would not tell this one apart.
func _zone_of_card(engine: MmEngine, card_id: int) -> MmZone.Kind:
	var state: MmGameState = engine.game_state()
	var zones: Array[MmZone] = [state.battlefield, state.exile]
	for player: MmPlayer in [engine.hero(), engine.villain()]:
		zones.append_array([player.hand, player.graveyard, player.library])
	for zone: MmZone in zones:
		for card: MmGameObject in zone.objects():
			if card.card_id == card_id:
				return zone.kind
	return MmZone.Kind.STACK


func _hero_main(hero_permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition],
		villain_permanents: Array[MmCardDefinition] = []) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hand, villain_permanents)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
