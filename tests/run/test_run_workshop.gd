extends GutTest
## WR1 and WR3 to WR7 and WR9 (milestone 25, ADRs 0029, 0070 and 0071): the Workshop in a
## run. Arriving at a Workshop's Node rolls four Mods from Content. Buying one takes its price
## off the gold and puts it in the Satchel. A Removal takes one Mod or Hex off a card for 60: a
## Mod goes back into the Satchel and a Hex is gone. A Duplication, once a visit, adds an exact
## second Run Card of a card to the Collection and no Deck, for the card's Store price as it
## is. Either shop buys every Mod, Potion and Armor from the Satchel at a third of its price,
## and cards at a quarter of their Store price (changed after milestone 29). The stock, what
## was bought and whether the Duplication was used are run state while the Hero stands on the
## Node, and are forgotten once they move on.

const Sample := preload("res://tests/support/store_sample.gd")
const CARDS: String = "res://content/cards/alpha/%s.card"
const MODS: String = "res://content/mods/%s.tres"
const BIG_GULP: String = "res://content/potions/big_gulp.card"
const SEERS_CUIRASS: String = "res://content/armor/seers_cuirass.tres"
const LOTS: int = 5000


func before_each() -> void:
	RunFlow.clear()


func after_each() -> void:
	RunFlow.clear()


## WR1 in a run: arriving at a Workshop rolls four Mods, the same for the same Run Seed.
func test_arriving_at_a_workshop_rolls_four_mods() -> void:
	var run: Run = _at_a_workshop(4)
	var again: Run = _at_a_workshop(4)

	var stock: WorkshopStock = run.workshop_stock()
	assert_not_null(stock)
	assert_eq(stock.goods().size(), 4)
	assert_eq(_names_of(stock), _names_of(again.workshop_stock()))
	assert_false(stock.is_duplication_used)
	assert_null(run.store_stock(), "a Workshop is no Store")


## Away from a Workshop there is no Workshop stock.
func test_there_is_no_workshop_stock_away_from_one() -> void:
	var run: Run = Run.debug(4)

	assert_null(run.workshop_stock(), "on the Start Node")
	for id: int in run.stage_visit.choices():
		if run.stage_visit.map.nodes[id].kind == StageMap.Kind.STORE:
			run.move_to(id)
	assert_null(run.workshop_stock(), "at the Store")


## WR3: buying a Mod takes its price off the gold and puts it in the Satchel; it is Sold.
func test_buying_a_mod_puts_it_in_the_satchel() -> void:
	var run: Run = _at_a_workshop(4)
	run.gold = LOTS
	var good: StoreGood = run.workshop_stock().goods()[0]
	var held: int = run.held_mods.count_of(good.mod)

	assert_eq(run.buy(good), "")

	assert_eq(run.gold, LOTS - Prices.of_mod(good.mod))
	assert_eq(run.held_mods.count_of(good.mod), held + 1)
	assert_true(good.is_sold)


## WR3: a Mod that cannot be afforded is not bought, and nothing changes.
func test_a_mod_that_cannot_be_afforded_is_not_bought() -> void:
	var run: Run = _at_a_workshop(4)
	var good: StoreGood = run.workshop_stock().goods()[0]
	run.gold = good.price() - 1
	var held: int = run.held_mods.count_of(good.mod)

	assert_ne(run.buy(good), "")

	assert_eq(run.gold, good.price() - 1)
	assert_eq(run.held_mods.count_of(good.mod), held)
	assert_false(good.is_sold)


## WR3: a Sold Mod cannot be bought again, and nothing is bought away from a Workshop.
func test_a_sold_mod_is_not_bought_again_nor_one_away_from_the_workshop() -> void:
	var run: Run = _at_a_workshop(4)
	run.gold = LOTS
	var good: StoreGood = run.workshop_stock().goods()[0]
	run.buy(good)
	var gold: int = run.gold

	assert_ne(run.buy(good), "", "Sold")
	var other: StoreGood = run.workshop_stock().goods()[1]
	_move_on(run)
	assert_ne(run.buy(other), "", "away from the Workshop")
	assert_eq(run.gold, gold)


## WR4: a removed Mod goes back into the Satchel, and the card reads as if its other Mods had
## been put on in order: its Modded Name, its Modifications and its Mod Slots.
func test_a_removed_mod_goes_back_into_the_satchel() -> void:
	var run: Run = _at_a_workshop(4)
	run.gold = LOTS
	var strong: Mod = load(MODS % "strong") as Mod
	var tough: Mod = load(MODS % "tough") as Mod
	var card: DeckbuilderCard = _owned(run, "grizzly_bears")
	card.attach(strong)
	card.attach(tough)
	var strong_held: int = run.held_mods.count_of(strong)
	var expected: DeckbuilderCard = Sample.held(card.run_card.base, [tough] as Array[Mod])

	assert_eq(run.remove_mod(card, 0), "")

	assert_eq(run.gold, LOTS - 60)
	assert_eq(card.mods, [tough] as Array[Mod])
	assert_eq(run.held_mods.count_of(strong), strong_held + 1, "Strong is back in the Satchel")
	assert_eq(card.card_name(), "Tough Grizzly Bears")
	assert_eq(card.run_card.modifications, expected.run_card.modifications)
	assert_eq(card.characteristics().power, expected.characteristics().power)
	assert_eq(card.characteristics().toughness, expected.characteristics().toughness)
	assert_true(card.has_empty_mod_slot())
	assert_true(run.collection.owns(card))


## WR4: a removed Hex is gone, held nowhere.
func test_a_removed_hex_is_gone() -> void:
	var run: Run = _at_a_workshop(4)
	run.gold = LOTS
	var burden: Mod = Sample.hex("Burden")
	var card: DeckbuilderCard = _owned(run, "grizzly_bears")
	card.attach(burden)
	var kinds: Array[Mod] = run.held_mods.kinds()

	assert_eq(run.remove_mod(card, 0), "")

	assert_false(card.is_modified())
	assert_eq(card.card_name(), "Grizzly Bears")
	assert_eq(card.characteristics().power, 2)
	assert_eq(run.held_mods.kinds(), kinds, "a Hex is never held")
	assert_eq(run.gold, LOTS - 60)


## WR4: a Removal is refused with nothing chosen, short of 60, or away from a Workshop, and
## nothing changes.
func test_a_removal_is_refused_with_nothing_to_remove_short_of_60_or_away() -> void:
	var run: Run = _at_a_workshop(4)
	var strong: Mod = load(MODS % "strong") as Mod
	var card: DeckbuilderCard = _owned(run, "grizzly_bears")
	card.attach(strong)
	run.gold = 59

	assert_ne(run.remove_mod(card, 0), "", "short of 60")
	run.gold = LOTS
	assert_ne(run.remove_mod(card, 1), "", "nothing in that Mod Slot")
	assert_ne(run.remove_mod(card, -1), "", "no Mod Slot")
	assert_ne(run.remove_mod(_owned(run, "llanowar_elves"), 0), "", "a card with no Mod")
	_move_on(run)
	assert_ne(run.remove_mod(card, 0), "", "away from the Workshop")
	assert_eq(card.mods, [strong] as Array[Mod])
	assert_eq(run.gold, LOTS)


## Agreed at the milestone's start: a Removal that takes the last Mod off a basic land makes it
## a free basic land again. It leaves the Collection, and each Deck that held it counts one more
## of that basic land (A558).
func test_the_last_mod_off_a_basic_land_makes_it_a_free_basic_land() -> void:
	var run: Run = _at_a_workshop(4)
	run.gold = LOTS
	var nomads: Mod = load(MODS % "nomads") as Mod
	var forest: DeckbuilderCard = Sample.held(load(CARDS % "forest") as MmCardDefinition)
	assert_true(run.held_mods.apply(nomads, forest, run.collection))
	var deck: Deck = run.deckbox.decks()[0]
	deck.card_ids.append(forest.id)
	var forests: int = deck.basic_lands.get("Forest", 0)
	var other: Deck = run.deckbox.decks()[1]
	var others: int = other.basic_lands.get("Forest", 0)

	assert_eq(run.remove_mod(forest, 0), "")

	assert_false(run.collection.owns(forest), "it leaves the Collection")
	assert_false(deck.card_ids.has(forest.id))
	assert_eq(deck.basic_lands.get("Forest", 0), forests + 1, "the Deck counts one more Forest")
	assert_eq(other.basic_lands.get("Forest", 0), others, "a Deck that did not hold it is as it was")
	assert_eq(run.held_mods.count_of(nomads), 1, "Nomad's is back in the Satchel")


## A basic land that keeps a Mod after a Removal stays the Collection's.
func test_a_basic_land_that_keeps_a_mod_stays_in_the_collection() -> void:
	var run: Run = _at_a_workshop(4)
	run.gold = LOTS
	var nomads: Mod = load(MODS % "nomads") as Mod
	run.held_mods.add(nomads)
	var forest: DeckbuilderCard = Sample.held(load(CARDS % "forest") as MmCardDefinition)
	run.held_mods.apply(nomads, forest, run.collection)
	run.held_mods.apply(nomads, forest, run.collection)

	assert_eq(run.remove_mod(forest, 1), "")

	assert_true(run.collection.owns(forest))
	assert_eq(forest.mods, [nomads] as Array[Mod])


## WR5: a Duplication costs the card's Store price as it is and adds an exact second Run Card,
## its Mods and Hexes included, to the Collection and to no Deck.
func test_a_duplication_adds_an_exact_second_run_card() -> void:
	var run: Run = _at_a_workshop(4)
	run.gold = LOTS
	var strong: Mod = load(MODS % "strong") as Mod
	var card: DeckbuilderCard = _owned(run, "serra_angel")
	card.attach(strong)
	card.attach(Sample.hex("Burden"))
	run.deckbox.decks()[0].card_ids.append(card.id)
	var price: int = Prices.of_card(card)
	var before: Array[DeckbuilderCard] = run.collection.cards()

	assert_eq(run.duplicate_card(card), "")

	assert_eq(run.gold, LOTS - price)
	var made: Array[DeckbuilderCard] = run.collection.cards().filter(func(owned: DeckbuilderCard) -> bool:
		return not before.has(owned))
	assert_eq(made.size(), 1)
	var copy: DeckbuilderCard = made[0]
	assert_ne(copy.id, card.id, "a Run Card of its own")
	assert_ne(copy.run_card, card.run_card)
	assert_eq(copy.run_card.base, card.run_card.base)
	assert_eq(copy.mods, card.mods)
	assert_eq(copy.card_name(), card.card_name())
	assert_eq(copy.run_card.modifications, card.run_card.modifications)
	for deck: Deck in run.deckbox.decks():
		assert_false(deck.card_ids.has(copy.id), "in no Deck: %s" % deck.name)
	assert_true(run.workshop_stock().is_duplication_used)


## WR5: a Duplication happens once a visit.
func test_a_duplication_happens_once_a_visit() -> void:
	var run: Run = _at_a_workshop(4)
	run.gold = LOTS
	assert_eq(run.duplicate_card(_owned(run, "grizzly_bears")), "")
	var owned: int = run.collection.cards().size()
	var gold: int = run.gold

	assert_ne(run.duplicate_card(_owned(run, "llanowar_elves")), "")
	assert_eq(run.collection.cards().size(), owned)
	assert_eq(run.gold, gold)


## WR5: a Power-9 card, a card with a Unique Mod and a plain basic land cannot be duplicated,
## nor what cannot be afforded, nor anything away from a Workshop.
func test_what_cannot_be_duplicated() -> void:
	var run: Run = _at_a_workshop(4)
	run.gold = LOTS
	var power_nine: DeckbuilderCard = run.collection.add(_run_card("ancestral_recall"))
	var unique: DeckbuilderCard = _owned(run, "grizzly_bears")
	unique.attach(Sample.mod("Unique Mod", Mod.Rarity.UNIQUE))
	var plain_forest: DeckbuilderCard = run.collection.add(_run_card("forest"))
	var modded_forest: DeckbuilderCard = Sample.held(load(CARDS % "forest") as MmCardDefinition)
	run.held_mods.apply(load(MODS % "nomads") as Mod, modded_forest, run.collection)
	var owned: int = run.collection.cards().size()

	assert_false(run.can_duplicate(power_nine), "Power-9")
	assert_false(run.can_duplicate(unique), "a Unique Mod")
	assert_false(run.can_duplicate(plain_forest), "a plain basic land")
	assert_true(run.can_duplicate(modded_forest), "a basic land with a Mod")
	assert_true(run.can_duplicate(_owned(run, "llanowar_elves")))
	for card: DeckbuilderCard in [power_nine, unique, plain_forest]:
		assert_ne(run.duplicate_card(card), "", card.card_name())
	var elves: DeckbuilderCard = _owned(run, "llanowar_elves")
	run.gold = Prices.of_card(elves) - 1
	assert_ne(run.duplicate_card(elves), "", "short of its price")
	assert_eq(run.collection.cards().size(), owned)
	assert_false(run.workshop_stock().is_duplication_used)
	run.gold = LOTS
	_move_on(run)
	assert_ne(run.duplicate_card(elves), "", "away from the Workshop")


## WR6: a Workshop buys every Mod, Potion and Armor in the Satchel at a third of what the shop
## that sells it asks, rounded down.
func test_a_workshop_buys_every_item_at_a_third() -> void:
	var run: Run = _at_a_workshop(4)
	run.gold = 0
	var strong: Mod = load(MODS % "strong") as Mod
	var big_gulp: MmCardDefinition = load(BIG_GULP) as MmCardDefinition
	var cuirass: Armor = load(SEERS_CUIRASS) as Armor
	var gulps: int = run.held_potions.count_of(big_gulp)

	assert_true(run.can_sell_item(strong) and run.can_sell_item(big_gulp) and run.can_sell_item(cuirass))
	assert_eq(Prices.sale_of_item(strong), Prices.of_mod(strong) / 3)
	assert_eq(Prices.sale_of_item(big_gulp), Prices.of_potion(big_gulp) / 3)
	assert_eq(Prices.sale_of_item(cuirass), cuirass.price / 3)
	assert_eq(run.sell_item(strong), "")
	assert_eq(run.sell_item(big_gulp), "")
	assert_eq(run.sell_item(cuirass), "")

	assert_eq(run.gold, Prices.of_mod(strong) / 3 + Prices.of_potion(big_gulp) / 3 + cuirass.price / 3)
	assert_eq(run.held_mods.count_of(strong), 0)
	assert_eq(run.held_potions.count_of(big_gulp), gulps - 1)
	assert_eq(run.held_armor.count_of(cuirass), 0)


## WR6, changed after milestone 29: a Store buys every Mod, Potion and Armor in the Satchel
## too, as a Workshop does, at a third.
func test_a_store_buys_every_item_at_a_third() -> void:
	var run: Run = _at_a_store(4)
	run.gold = 0
	var strong: Mod = load(MODS % "strong") as Mod
	var big_gulp: MmCardDefinition = load(BIG_GULP) as MmCardDefinition
	var cuirass: Armor = load(SEERS_CUIRASS) as Armor

	assert_true(run.can_sell_item(strong) and run.can_sell_item(big_gulp) and run.can_sell_item(cuirass))
	assert_eq(run.sell_item(strong), "")
	assert_eq(run.sell_item(big_gulp), "")
	assert_eq(run.sell_item(cuirass), "")

	assert_eq(run.gold, Prices.of_mod(strong) / 3 + Prices.of_potion(big_gulp) / 3 + cuirass.price / 3)
	assert_eq(run.held_mods.count_of(strong), 0)


## Changed after milestone 29: a Workshop buys cards too, as a Store does, at a quarter of the
## card's Store price as it is, taking it out of the Collection and every Deck; and it buys
## what a Store buys, never a Power-9 card nor a basic land.
func test_a_workshop_buys_cards_at_a_quarter() -> void:
	var run: Run = _at_a_workshop(4)
	run.gold = 0
	var deck: Deck = run.deckbox.active()
	var card: DeckbuilderCard = run.collection.card(deck.card_ids[0])
	var power_nine: DeckbuilderCard = run.collection.add(_run_card("ancestral_recall"))

	assert_true(run.can_sell(card))
	assert_eq(run.sell(card), "")
	assert_ne(run.sell(power_nine), "")

	assert_eq(run.gold, Prices.of_card(card) / 4)
	assert_false(run.collection.owns(card))
	assert_false(deck.card_ids.has(card.id))
	assert_true(run.collection.owns(power_nine))


## WR6: nothing is sold from the Satchel away from a shop, nor what is not held.
func test_nothing_is_sold_away_from_a_shop_nor_what_is_not_held() -> void:
	var run: Run = Run.debug(4)
	var cuirass: Armor = load(SEERS_CUIRASS) as Armor

	assert_false(run.can_sell_item(cuirass), "on the Start Node")
	assert_ne(run.sell_item(cuirass), "")
	run = _at_a_workshop(4)
	run.sell_item(cuirass)
	var gold: int = run.gold
	assert_false(run.can_sell_item(cuirass), "none held")
	assert_ne(run.sell_item(cuirass), "")
	assert_eq(run.gold, gold)


## WR6: selling the last of a Worn Armor takes it off; selling one of two leaves it Worn.
func test_selling_the_last_of_a_worn_armor_takes_it_off() -> void:
	var run: Run = _at_a_workshop(4)
	var cuirass: Armor = load(SEERS_CUIRASS) as Armor
	run.held_armor.add(cuirass)
	run.held_armor.put_on(cuirass)

	run.sell_item(cuirass)
	assert_true(run.held_armor.is_worn(cuirass), "one is still held, and Worn")
	run.sell_item(cuirass)

	assert_false(run.held_armor.is_worn(cuirass))
	assert_null(run.held_armor.worn_in(cuirass.slot))


## Milestone 27 (ADRs 0029 and 0070): a Unique Mod has no price, so neither shop buys one.
func test_neither_shop_buys_a_unique_mod() -> void:
	var mirroring: Mod = load(MODS % "mirroring") as Mod
	assert_eq(mirroring.rarity, Mod.Rarity.UNIQUE)

	for run: Run in [_at_a_store(4), _at_a_workshop(4)] as Array[Run]:
		var held: int = run.held_mods.count_of(mirroring)
		assert_gt(held, 0, "a debug run holds one")
		var gold: int = run.gold

		assert_false(run.can_sell_item(mirroring))
		assert_ne(run.sell_item(mirroring), "")

		assert_eq(run.held_mods.count_of(mirroring), held)
		assert_eq(run.gold, gold)


## WR7: moving on forgets the Workshop; the next one rolls a stock of its own, with its own
## Duplication.
func test_moving_on_forgets_the_workshop() -> void:
	# Not every walk meets a second Workshop: row 9 holds a Store beside it.
	for run_seed: int in range(4, 40):
		var run: Run = _at_a_workshop(run_seed)
		run.gold = LOTS
		run.duplicate_card(_owned(run, "grizzly_bears"))

		_move_on(run)
		assert_null(run.workshop_stock())
		while run.stage_visit.node().kind not in [StageMap.Kind.WORKSHOP, StageMap.Kind.BOSS]:
			if run.stage_visit.must_play():
				run.record_encounter(true)
			else:
				if run.stage_visit.must_take():
					run.take_from_trove(0)
				if run.stage_visit.must_answer():
					run.answer_in_passing()
				run.move_to(_a_workshop_if_offered(run))
		if run.stage_visit.node().kind == StageMap.Kind.WORKSHOP:
			assert_not_null(run.workshop_stock())
			assert_false(run.workshop_stock().is_duplication_used, "a Duplication of its own")
			return
	assert_true(false, "no walk of the Run Seeds from 4 to 39 meets a second Workshop")


## WR7: a run saved at a Workshop comes back with the same four Mods, what was bought Sold, and
## whether the Duplication was used.
func test_a_run_saved_at_a_workshop_comes_back_as_it_was() -> void:
	var run: Run = _at_a_workshop(4)
	run.gold = LOTS
	run.buy(run.workshop_stock().goods()[1])
	run.duplicate_card(_owned(run, "grizzly_bears"))

	var loaded: Run = Run.from_data(JSON.parse_string(JSON.stringify(run.to_data())) as Dictionary)

	assert_eq(_described(loaded.workshop_stock()), _described(run.workshop_stock()))
	assert_true(loaded.workshop_stock().is_duplication_used)
	assert_eq(loaded.gold, run.gold)
	assert_eq(loaded.buy(loaded.workshop_stock().goods()[0]), "", "the loaded Workshop still sells")


## WR9: arriving at a Workshop opens it; Leave returns to the Stage Map, and a click on the
## Node reopens it until the Hero moves on.
func test_the_workshop_opens_on_arrival_and_reopens_from_the_map() -> void:
	var run: Run = _on_the_map(4)
	run.move_to(_a_workshop_if_offered(run))

	assert_eq(RunFlow.arrive(), RunFlow.Screen.WORKSHOP)
	assert_eq(RunFlow.leave_shop(), RunFlow.Screen.STAGE_MAP)
	assert_eq(RunFlow.open_shop(), RunFlow.Screen.WORKSHOP)
	RunFlow.leave_shop()
	_move_on(run)
	assert_eq(RunFlow.open_shop(), RunFlow.Screen.NONE, "no shop here")


## WR9: the Deckbox opened from the Workshop closes back to it, and after Leave the Run Bar's
## Deckbox closes back to the Stage Map.
func test_the_deckbox_from_the_workshop_closes_back_to_it() -> void:
	var run: Run = _on_the_map(4)
	run.move_to(_a_workshop_if_offered(run))
	RunFlow.arrive()

	assert_eq(RunFlow.open_deckbox(RunFlow.Screen.WORKSHOP), RunFlow.Screen.DECKBOX)
	assert_null(RunFlow.villain)
	assert_eq(RunFlow.close_deckbox(), RunFlow.Screen.WORKSHOP)
	RunFlow.leave_shop()
	RunFlow.open_deckbox()
	assert_eq(RunFlow.close_deckbox(), RunFlow.Screen.STAGE_MAP)


## WR7 and WR9: Continue on a run saved at the Workshop reopens it as it was left.
func test_continue_at_a_workshop_reopens_it_as_it_was_left() -> void:
	RunFlow.remembers_saves = true
	var run: Run = _on_the_map(4)
	run.move_to(_a_workshop_if_offered(run))
	run.gold = LOTS
	RunFlow.arrive()
	run.buy(run.workshop_stock().goods()[0])
	run.duplicate_card(_owned(run, "grizzly_bears"))
	var shown: Array[String] = _described(run.workshop_stock())
	RunFlow.quit()

	var screen: RunFlow.Screen = RunFlow.continue_run(JSON.parse_string(JSON.stringify(RunFlow.last_save())) as Dictionary)
	RunFlow.remembers_saves = false

	assert_eq(screen, RunFlow.Screen.WORKSHOP)
	assert_eq(_described(RunFlow.run.workshop_stock()), shown)
	assert_true(RunFlow.run.workshop_stock().is_duplication_used)


## A debug run that has walked onto its Stage's first Workshop, with Run Seed [param run_seed].
func _at_a_workshop(run_seed: int) -> Run:
	var run: Run = Run.debug(run_seed)
	run.move_to(_a_workshop_if_offered(run))
	assert_eq(run.stage_visit.node().kind, StageMap.Kind.WORKSHOP)
	return run


func _at_a_store(run_seed: int) -> Run:
	var run: Run = Run.debug(run_seed)
	for id: int in run.stage_visit.choices():
		if run.stage_visit.map.nodes[id].kind == StageMap.Kind.STORE:
			run.move_to(id)
	assert_eq(run.stage_visit.node().kind, StageMap.Kind.STORE)
	return run


## A debug run begun through RunFlow and on its Stage Map, on the Start Node.
func _on_the_map(run_seed: int) -> Run:
	var run: Run = Run.debug(run_seed)
	RunFlow.start(run)
	RunFlow.finish_intro()
	return run


## The Workshop the Hero may move to next, or else the first Node they may.
func _a_workshop_if_offered(run: Run) -> int:
	for id: int in run.stage_visit.choices():
		if run.stage_visit.map.nodes[id].kind == StageMap.Kind.WORKSHOP:
			return id
	return run.stage_visit.choices()[0]


## Moves the Hero on from where they stand, to the first Node they may.
func _move_on(run: Run) -> void:
	if run.stage_visit.must_take():
		run.take_from_trove(0)
	if run.stage_visit.must_answer():
		run.answer_in_passing()
	run.move_to(run.stage_visit.choices()[0])


## The first card of the Collection whose file is [param file].
func _owned(run: Run, file: String) -> DeckbuilderCard:
	for card: DeckbuilderCard in run.collection.cards():
		if card.run_card.base.resource_path == CARDS % file:
			return card
	assert_true(false, "the Collection holds a %s" % file)
	return null


func _run_card(file: String) -> MmRunCard:
	var run_card: MmRunCard = MmRunCard.new()
	run_card.base = load(CARDS % file) as MmCardDefinition
	return run_card


func _names_of(stock: WorkshopStock) -> Array[String]:
	var names: Array[String] = []
	for good: StoreGood in stock.goods():
		names.append(good.name())
	return names


## Each Mod of [param stock] as words, in its order: its name, its price and whether it is
## Sold.
func _described(stock: WorkshopStock) -> Array[String]:
	var described: Array[String] = []
	for good: StoreGood in stock.goods():
		described.append("%s %d %s" % [good.name(), good.price(), "Sold" if good.is_sold else ""])
	return described
