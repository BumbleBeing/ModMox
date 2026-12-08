extends GutTest
## A Mod is a game-side item that leaves an engine Modification on a Run Card (ADR 0029).
## Every card has three Mod Slots, Hexes included. A basic land is free until its first Mod,
## which makes it a Run Card of the Collection's (A558). The Mods' names go in front of the
## card's, as ModdedName puts them (A559).

const Fixture: GDScript = preload("res://tests/ui/deckbuilder/support/deckbuilder_fixture.gd")

var _fixture: Fixture


func before_each() -> void:
	_fixture = Fixture.new()


func test_a_mod_is_applicable_to_a_card_with_an_empty_mod_slot_that_its_rule_accepts() -> void:
	var bolt: DeckbuilderCard = _fixture.own("lightning_bolt")

	assert_true(Fixture.add_symbol_mod(MmMana.Type.RED).is_applicable_to(bolt))
	assert_eq(bolt.mod_slots(), 3)
	assert_true(bolt.has_empty_mod_slot())


func test_a_mod_is_not_applicable_to_a_card_its_rule_refuses() -> void:
	var run_card: MmRunCard = MmRunCard.new()
	run_card.base = MmCardDefinition.new()
	run_card.base.name = "Costless Relic"
	run_card.base.card_types = [MmCardTypes.CardType.ARTIFACT]
	var relic: DeckbuilderCard = _fixture.collection.add(run_card)

	assert_false(Fixture.add_symbol_mod(MmMana.Type.RED).is_applicable_to(relic), "It has no mana cost.")
	assert_true(Fixture.rename_mod("Relic").is_applicable_to(relic))


func test_a_card_with_three_mods_takes_no_more() -> void:
	var bolt: DeckbuilderCard = _fixture.own("lightning_bolt")
	for index: int in 3:
		bolt.attach(Fixture.add_symbol_mod(MmMana.Type.RED))

	assert_false(bolt.has_empty_mod_slot())
	assert_false(Fixture.rename_mod("Bolt").is_applicable_to(bolt))


func test_a_hex_takes_a_mod_slot() -> void:
	var hex: Mod = Fixture.add_symbol_mod(MmMana.Type.COLORLESS, true)
	var bolt: DeckbuilderCard = _fixture.own("lightning_bolt", [hex, hex])

	assert_eq(bolt.mods.size(), 2)
	assert_eq(bolt.mana_value(), 3)
	bolt.attach(Fixture.rename_mod("Bolt"))
	assert_false(bolt.has_empty_mod_slot())


func test_a_basic_land_has_three_mod_slots_like_any_card() -> void:
	var forest: DeckbuilderCard = _fixture.working_deck().add_basic_land("Forest")

	assert_eq(forest.mod_slots(), 3)
	assert_true(Fixture.word_mod("Ancient").is_applicable_to(forest))
	assert_false(Fixture.add_symbol_mod(MmMana.Type.RED).is_applicable_to(forest), "It has no mana cost.")


func test_a_basic_lands_first_mod_makes_it_a_run_card_of_the_collections() -> void:
	var deck: WorkingDeck = _fixture.working_deck()
	deck.add_basic_land("Plains")
	var plains: DeckbuilderCard = deck.add_basic_land("Plains")
	var ancient: Mod = Fixture.word_mod("Ancient")
	_fixture.held_mods.add(ancient)
	assert_false(_fixture.collection.owns(plains))

	assert_true(_fixture.held_mods.apply(ancient, plains, _fixture.collection))

	assert_true(_fixture.collection.owns(plains))
	assert_gt(plains.id, 0, "The Collection gave it an identity that lasts the run.")
	assert_eq(_fixture.collection.card(plains.id), plains)
	assert_true(deck.contains(plains), "It stays in the Deck, where it was.")
	assert_eq(DeckbuilderLooks.look_of(plains).name, "Ancient Plains")
	assert_eq(deck.basic_land_count("Plains"), 1, "Only a card named exactly Plains counts.")


func test_a_modified_basic_land_is_saved_as_a_card_and_stays_owned_when_taken_out() -> void:
	var deck: WorkingDeck = _fixture.working_deck()
	deck.name = "Lands"
	var plains: DeckbuilderCard = deck.add_basic_land("Plains")
	deck.add_basic_land("Plains")
	var ancient: Mod = Fixture.word_mod("Ancient")
	_fixture.held_mods.add(ancient)
	_fixture.held_mods.apply(ancient, plains, _fixture.collection)

	assert_eq(deck.save(), "")
	var saved: Deck = _fixture.deckbox.decks()[0]
	assert_eq(saved.card_ids, [plains.id] as Array[int])
	assert_eq(saved.basic_lands, {"Plains": 1} as Dictionary[String, int])

	assert_true(deck.remove(plains))
	assert_true(_fixture.collection.owns(plains), "It is not thrown away like a free basic land.")
	assert_true(deck.add_to_own_column(plains))
	assert_eq(deck.column_of(plains), WorkingDeck.LANDS_COLUMN)
	assert_true(_fixture.working_deck(saved).contains(plains), "And the saved Deck reopens with it.")


func test_the_original_is_the_card_with_no_mods_or_hexes() -> void:
	var bolt: DeckbuilderCard = _fixture.own("lightning_bolt", [Fixture.add_symbol_mod(MmMana.Type.RED)])

	assert_eq(DeckbuilderLooks.look_of(bolt).mana_cost.describe(), "{R}{R}")
	assert_eq(DeckbuilderLooks.original_of(bolt).mana_cost.describe(), "{R}")
	assert_eq(DeckbuilderLooks.original_of(bolt).art_key, "lightning_bolt")


func test_applying_a_held_mod_changes_the_card_and_uses_the_mod_up() -> void:
	var bolt: DeckbuilderCard = _fixture.own("lightning_bolt")
	var mod: Mod = Fixture.add_symbol_mod(MmMana.Type.RED)
	_fixture.held_mods.add(mod)
	_fixture.held_mods.add(mod)

	assert_true(_fixture.held_mods.apply(mod, bolt, _fixture.collection))

	assert_eq(bolt.mods, [mod] as Array[Mod])
	assert_eq(bolt.run_card.modifications.size(), 1)
	assert_eq(DeckbuilderLooks.look_of(bolt).mana_cost.describe(), "{R}{R}")
	assert_eq(_fixture.held_mods.count_of(mod), 1)


func test_a_mod_that_is_not_held_or_not_applicable_is_not_applied() -> void:
	var bolt: DeckbuilderCard = _fixture.own("lightning_bolt")
	var forest: DeckbuilderCard = _fixture.working_deck().add_basic_land("Forest")
	var mod: Mod = Fixture.rename_mod("Zap")

	assert_false(_fixture.held_mods.apply(mod, bolt, _fixture.collection), "It is not held.")
	_fixture.held_mods.add(mod)
	var full: DeckbuilderCard = _fixture.own("grizzly_bears", [mod, mod, mod])
	assert_false(_fixture.held_mods.apply(mod, full, _fixture.collection), "Its Mod Slots are full.")
	assert_false(_fixture.held_mods.apply(Fixture.add_symbol_mod(MmMana.Type.RED), forest, _fixture.collection))
	assert_false(_fixture.collection.owns(forest), "A basic land that took no Mod is still free.")

	assert_eq(_fixture.held_mods.count_of(mod), 1)
	assert_eq(DeckbuilderLooks.look_of(bolt).name, "Lightning Bolt")


func test_held_mods_are_listed_by_kind_in_the_order_first_held() -> void:
	var red: Mod = Fixture.add_symbol_mod(MmMana.Type.RED)
	var rename: Mod = Fixture.rename_mod("Zap")
	for mod: Mod in [red, rename, red]:
		_fixture.held_mods.add(mod)

	assert_eq(_fixture.held_mods.kinds(), [red, rename] as Array[Mod])
	assert_eq(_fixture.held_mods.count_of(red), 2)
	assert_eq(_fixture.held_mods.count_of(rename), 1)


func test_applying_a_mod_never_changes_the_base_card_definition() -> void:
	var bolt: DeckbuilderCard = _fixture.own("lightning_bolt")
	var other: DeckbuilderCard = _fixture.own("lightning_bolt")

	bolt.attach(Fixture.rename_mod("Zap"))

	assert_eq(DeckbuilderLooks.look_of(bolt).name, "Zap")
	assert_eq(DeckbuilderLooks.look_of(other).name, "Lightning Bolt")
	assert_eq(Fixture.definition("lightning_bolt").name, "Lightning Bolt")
	assert_eq(DeckbuilderLooks.look_of(bolt).art_key, "lightning_bolt", "A renamed card keeps its art.")


func test_a_mod_survives_leaving_without_saving_and_shows_in_every_deck_with_the_card() -> void:
	var bolt: DeckbuilderCard = _fixture.own("lightning_bolt")
	var first: WorkingDeck = _fixture.working_deck()
	first.add_to_own_column(bolt)
	first.name = "First"
	first.save()
	var mod: Mod = Fixture.rename_mod("Zap")
	_fixture.held_mods.add(mod)
	var abandoned: WorkingDeck = _fixture.working_deck()
	abandoned.add_to_own_column(bolt)

	_fixture.held_mods.apply(mod, bolt, _fixture.collection)
	abandoned = null

	var reopened: WorkingDeck = _fixture.working_deck(_fixture.deckbox.decks()[0])
	assert_eq(Fixture.names(reopened.cards_in(1)), ["Zap"] as Array[String])
	assert_false(reopened.has_unsaved_changes(), "A Mod is not part of the Working Deck.")


## A1 (changed on 2026-12-07, ADR 0029 amended): a Mod's candidates are exactly the Collection's
## cards it is applicable to, in the Collection's order.
func test_a_mods_candidates_are_the_collections_cards_it_is_applicable_to() -> void:
	var red: Mod = Fixture.add_symbol_mod(MmMana.Type.RED)
	var bolt: DeckbuilderCard = _fixture.own("lightning_bolt")
	_fixture.own("grizzly_bears", [red, red, red])
	var bears: DeckbuilderCard = _fixture.own("grizzly_bears")

	var candidates: Array[DeckbuilderCard] = _fixture.held_mods.candidates(red, _fixture.collection, Fixture.basic_lands())

	assert_eq(candidates, [bolt, bears] as Array[DeckbuilderCard], "Not the one whose Mod Slots are full, and no land.")


## A1: a Mod that accepts lands offers one free basic land of each type after the Collection's
## cards, each standing for a fresh copy the Collection does not own yet.
func test_a_mod_that_accepts_lands_offers_one_free_basic_land_of_each_type_last() -> void:
	var ancient: Mod = Fixture.word_mod("Ancient")
	var bolt: DeckbuilderCard = _fixture.own("lightning_bolt")
	var modded_plains: DeckbuilderCard = _fixture.own("plains", [ancient])

	var candidates: Array[DeckbuilderCard] = _fixture.held_mods.candidates(ancient, _fixture.collection, Fixture.basic_lands())

	assert_eq(candidates.slice(0, 2), [bolt, modded_plains] as Array[DeckbuilderCard])
	assert_eq(Fixture.names(candidates.slice(2)), ["Plains", "Island", "Swamp", "Mountain", "Forest"] as Array[String])
	var identities: Dictionary[int, bool] = {}
	for land: DeckbuilderCard in candidates.slice(2):
		assert_false(_fixture.collection.owns(land), "A free basic land is in no Collection.")
		identities[land.id] = true
	assert_eq(identities.size(), 5, "Each has an identity of its own to be told apart by.")


## A1: a Mod that is once per card does not offer a card that holds it already.
func test_a_once_per_card_mod_does_not_offer_a_card_that_holds_it() -> void:
	var ancient: Mod = Fixture.word_mod("Ancient")
	ancient.is_once_per_card = true
	_fixture.own("lightning_bolt", [ancient])
	var bears: DeckbuilderCard = _fixture.own("grizzly_bears")

	var candidates: Array[DeckbuilderCard] = _fixture.held_mods.candidates(ancient, _fixture.collection, [])

	assert_eq(candidates, [bears] as Array[DeckbuilderCard])


## A3: a free basic land chosen becomes a Run Card of the Collection in no Deck, and no Deck's
## count of that basic land changes.
func test_a_free_basic_land_chosen_joins_the_collection_in_no_deck() -> void:
	var deck: WorkingDeck = _fixture.working_deck()
	deck.add_basic_land("Plains")
	deck.add_basic_land("Plains")
	deck.name = "Lands"
	assert_eq(deck.save(), "")
	var ancient: Mod = Fixture.word_mod("Ancient")
	_fixture.held_mods.add(ancient)
	var plains: DeckbuilderCard = _fixture.held_mods.candidates(ancient, _fixture.collection, Fixture.basic_lands())[0]

	assert_true(_fixture.held_mods.apply(ancient, plains, _fixture.collection))

	assert_true(_fixture.collection.owns(plains))
	assert_gt(plains.id, 0, "The Collection gave it an identity that lasts the run.")
	assert_eq(plains.card_name(), "Ancient Plains")
	var saved: Deck = _fixture.deckbox.decks()[0]
	assert_false(saved.card_ids.has(plains.id), "It is in no Deck until the Hero puts it in one.")
	assert_eq(saved.basic_lands["Plains"], 2, "The Deck's free Plains are what they were.")
	assert_eq(_fixture.working_deck(saved).basic_land_count("Plains"), 2)
	assert_eq(_fixture.held_mods.count_of(ancient), 0)


## A4: a Mod no card can take has no candidates.
func test_a_mod_no_card_can_take_has_no_candidates() -> void:
	var red: Mod = Fixture.add_symbol_mod(MmMana.Type.RED)
	_fixture.own("grizzly_bears", [red, red, red])

	assert_false(_fixture.held_mods.has_candidates(red, _fixture.collection, Fixture.basic_lands()))
	assert_eq(_fixture.held_mods.candidates(red, _fixture.collection, Fixture.basic_lands()), [] as Array[DeckbuilderCard])
	_fixture.own("lightning_bolt")
	assert_true(_fixture.held_mods.has_candidates(red, _fixture.collection, Fixture.basic_lands()))


## The card as a Mod would make it, which the Collection Window shows before the Mod is applied,
## is a copy: the card itself is not changed.
func test_a_card_with_a_mod_is_a_copy_and_the_card_is_not_changed() -> void:
	var ember: Mod = DeckbuilderSample.cycling_mod("Ember", MmMana.Type.RED)
	var bears: DeckbuilderCard = _fixture.own("grizzly_bears")

	var copy: DeckbuilderCard = bears.with_mod(ember)

	assert_eq(copy.mana_value(), 3)
	assert_eq(copy.mods, [ember] as Array[Mod])
	assert_eq(bears.mana_value(), 2)
	assert_eq(bears.mods, [] as Array[Mod])
	assert_eq(bears.run_card.modifications.size(), 0)
