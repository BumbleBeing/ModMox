class_name Run
extends RefCounted
## One run's state: its Run Seed, the Named Hero it plays as (milestone 22), the Collection,
## the Deckbox and its Active Deck, the Mods,
## Armor and Potions held (the Satchel), Hearts and gold (milestone 16), the Stage being walked (milestone 17) and the
## Stages beaten before it (milestone 19), and for a new run the Packs Choose your Packs offers
## and those taken (game ADR 0124). A run plays five Stages, Tiers 1 to 5 in order,
## each rolled on entering it among the Ready Stages of its Tier in colors not yet played
## (ADR 0116); everything the Hero holds carries from one to the next, and Hearts never
## refill. When the next Tier has no such Stage, the run asks: Next Stage draws one among
## every Ready Stage and plays it at that Tier, and End Run wins the run there. The fifth
## Boss wins it too, and the last Heart, at any Tier, loses it. It knows nothing of screens;
## they change it only through its own methods. Gold is spent and earned at a Store (milestone 24) and a Workshop
## (milestone 25), a Trove hands out an Item (milestone 26), and a Chaos Node's Dilemma may give or
## take gold, Hearts, cards, Items, a Mod or Hex on a card, or a Starting Condition for the next
## encounter, or offer a fight with a Unique Villain (milestone 27, ADR 0110).

const STARTING_HEARTS: int = 3
## The gold a new run begins with (game ADR 0124); a debug run has none.
const STARTING_GOLD: int = 200
const DEBUG_DECK: String = "red_green"
const DEBUG_DECK_NAME: String = "Red-Green"
## How many copies of each nonland card in Content a debug run owns.
const DEBUG_COPIES: int = 4
const BASIC_LANDS: String = "res://content/cards/alpha/%s.card"
const BASIC_LAND_FILES: Array[String] = ["plains", "island", "swamp", "mountain", "forest"]
## The Emblem the Hero holds in every debug run, to end encounters quickly when playtesting.
const PLAYTEST_EMBLEM: String = "res://content/emblems/playtest_bolt.card"
## The Potion a debug run holds two of, to try the Satchel and Potions out.
const DEBUG_POTION: String = "res://content/potions/big_gulp.card"
const DEBUG_POTIONS: int = 2
const FIRST_TIER: int = 1
## The Tier whose Boss wins the run.
const LAST_TIER: int = Villain.TIERS

var run_seed: int
## The Named Hero the run plays as, chosen on Choose your Hero (milestone 22): Urza unless
## another is chosen, as in every debug run.
var hero: NamedHero = null
var collection: Collection = Collection.new()
var deckbox: Deckbox = Deckbox.new()
var held_mods: HeldMods = HeldMods.new()
## The Armor held and what is Worn (milestone 23, game ADR 0106).
var held_armor: HeldArmor = HeldArmor.new()
## The Potions held between encounters (milestone 24).
var held_potions: HeldPotions = HeldPotions.new()
## The basic lands a Deck may count, free and unlimited (ADR 0028).
var basic_lands: Array[MmCardDefinition] = []
var hearts: int = STARTING_HEARTS
var gold: int = 0
## The Emblems the Hero holds in every encounter.
var hero_emblems: Array[MmCardDefinition] = []
## The Stage being walked, or null before one is entered.
var stage_visit: StageVisit = null
## What the last encounter recorded paid (milestone 18, ADR 0039), which the Spoils screen
## shows; null after a loss, or before any win.
var last_spoils: Spoils = null
## The Villain that took the last Heart, once the run is lost; null until then.
var fell_to: Villain = null
## Where every choice made in the run is logged (milestone 21), or null for none; use_log()
## sets it.
var run_log: RunLog = null
## How the run began, as its Run Log's run_started line says: how, and what with.
var beginning: Dictionary = {}
## Whether this is a debug run, which never pays into the Vault (game ADR 0133).
var is_debug: bool = false
## What Choose your Packs offers and the Packs taken there, for a run Begin Run began; null for
## a debug run and for a run saved before Choose your Packs (game ADR 0124).
var pack_offers: PackOffers = null

var _random: RunRandom
## The Stages whose Bosses were beaten before the one being walked, in Tier order.
var _beaten: Array[StageVisit] = []
## The Stages the run draws from (ADR 0116): Content's Ready Stages, unless a test names
## others.
var _ready: Array[StageDefinition] = []
## Whether the Hero ended the run with End Run, which wins it.
var _is_ended: bool = false
## The Dilemmas a Chaos Node draws from (milestone 27): Content's, unless a test names others.
var dilemmas: Array[Dilemma] = []
## The Dilemmas drawn so far in the run, in the order drawn, none twice while an unseen one can
## be drawn (DR2).
var dilemmas_seen: Array[Dilemma] = []
## The Consequences of Dilemmas that hold a Starting Condition for the next encounter only, in
## the order gained: in that encounter's setup, and gone after it, won or lost (DR6).
var next_encounter: Array[Consequence] = []
## Where each of next_encounter is in its Dilemma, [path, Choice, fall, Consequence], to save it
## and to find the picture an Emblem among them is drawn with (game ADR 0112).
var _next_addresses: Array[Array] = []


## A run of [param seed_of_run] drawing its Stages from [param ready], or from Content's
## Ready Stages when none are given.
func _init(seed_of_run: int, ready: Array[StageDefinition] = []) -> void:
	run_seed = seed_of_run
	_random = RunRandom.new(seed_of_run)
	_ready = ready if not ready.is_empty() else ContentStages.ready()
	dilemmas = ContentDilemmas.all()
	hero = ContentHeroes.urza()
	for land: String in BASIC_LAND_FILES:
		basic_lands.append(load(BASIC_LANDS % land) as MmCardDefinition)


## The run Choose your Hero's Begin Run begins (milestone 22), playing as [param chosen]: the
## two offers of Packs Choose your Packs makes for it from the Run Seed, no card and no Deck
## until a Pack is taken from each (take_pack()), STARTING_GOLD, nothing else held, and a Tier
## 1 Stage rolled from the Run Seed, entered. It draws its Stages from [param ready], or from
## Content's Ready Stages when none are given.
static func begin(seed_of_run: int, chosen: NamedHero, ready: Array[StageDefinition] = []) -> Run:
	var run: Run = Run.new(seed_of_run, ready)
	run.hero = chosen
	run.beginning = {"how": "new", "hero": SavedRun.path_of(chosen)}
	run.pack_offers = PackOffers.roll(ContentPacks.all(), chosen, run._random)
	run.gold = STARTING_GOLD
	run.enter_stage(run._first_stage(), FIRST_TIER)
	return run


## The run the main menu's Start Run (debug) begins, for playtesting, playing as Urza: at least
## [constant DEBUG_COPIES] copies of every nonland card in Content, more of a card some
## Villain's deck has more of; a Deck built from each Villain's deck, named after it, with
## the one built from red_green first as the Active Deck; the Playtest Bolt; one of every
## Mod in Content that is not a Hex, one of every Armor, none Worn, and two Big Gulps, to try
## them out; and a Tier 1
## Stage rolled from the Run Seed, entered; or [param stage], when given, Ready or not. Asked
## for at a later [param tier], it walks there as a real run goes on, going on with Next Stage
## where it would be asked, each Stage before it counted as won (its Boss beaten and nothing
## paid), for pictures and playtesting. It draws its Stages from [param ready], or from
## Content's Ready Stages when none are given (ADR 0116).
static func debug(seed_of_run: int, stage: StageDefinition = null, tier: int = FIRST_TIER,
		ready: Array[StageDefinition] = []) -> Run:
	var run: Run = Run.new(seed_of_run, ready)
	run.is_debug = true
	run.beginning = {
		"how": "debug", "stage": stage.resource_path if stage != null else "", "tier": tier,
		"hero": SavedRun.path_of(run.hero),
	}
	var red_green: MmPlayerSetup = ContentDecks.load_deck(DEBUG_DECK)
	var lists: Array[MmPlayerSetup] = [red_green]
	var names: Array[String] = [DEBUG_DECK_NAME]
	for villain: Villain in ContentStages.all_villains():
		for setup: MmPlayerSetup in villain.setups:
			if not lists.has(setup):
				lists.append(setup)
				names.append(villain.name)
	var copies: Dictionary[MmCardDefinition, int] = {}
	for definition: MmCardDefinition in ContentCards.all():
		if not definition.supertypes.has(MmCardTypes.Supertype.BASIC):
			copies[definition] = DEBUG_COPIES
	for list: MmPlayerSetup in lists:
		var counted: Dictionary[MmCardDefinition, int] = {}
		for run_card: MmRunCard in list.deck:
			counted[run_card.base] = counted.get(run_card.base, 0) + 1
		for definition: MmCardDefinition in counted:
			if copies.has(definition):
				copies[definition] = maxi(copies[definition], counted[definition])
	var owned: Dictionary[MmCardDefinition, Array] = {}
	for definition: MmCardDefinition in copies:
		owned[definition] = []
		for copy: int in copies[definition]:
			var run_card: MmRunCard = MmRunCard.new()
			run_card.base = definition
			owned[definition].append(run.collection.add(run_card).id)
	for index: int in lists.size():
		var deck: Deck = Deck.new()
		deck.name = run.deckbox.free_name(names[index])
		var next: Dictionary[MmCardDefinition, int] = {}
		for run_card: MmRunCard in lists[index].deck:
			if run_card.base.supertypes.has(MmCardTypes.Supertype.BASIC):
				deck.basic_lands[run_card.base.name] = deck.basic_lands.get(run_card.base.name, 0) + 1
			else:
				deck.card_ids.append(owned[run_card.base][next.get(run_card.base, 0)])
				next[run_card.base] = next.get(run_card.base, 0) + 1
		run.deckbox.put(deck)
	run.deckbox.set_active(run.deckbox.decks()[0])
	run.hero_emblems.append(load(PLAYTEST_EMBLEM) as MmCardDefinition)
	# For playtesting the Mods, which a Workshop sells (milestone 25). A Hex is never held
	# (ADR 0029).
	for mod: Mod in ContentMods.all():
		if not mod.is_hex:
			run.held_mods.add(mod)
	# And the Armor, until a Store or the Spoils hand it out (milestone 24).
	for armor: Armor in ContentArmor.all():
		run.held_armor.add(armor)
	for count: int in DEBUG_POTIONS:
		run.held_potions.add(load(DEBUG_POTION) as MmCardDefinition)
	run.enter_stage(stage if stage != null else run._first_stage(), FIRST_TIER)
	while run.stage_visit.tier < clampi(tier, FIRST_TIER, LAST_TIER):
		run.stage_visit.is_won = true
		if run.asks_whether_to_go_on():
			run.go_on_to_next_stage()
		else:
			run.enter_next_stage()
	return run


## Whether the run waits on Choose your Packs for a Pack to be taken from an offer.
func is_choosing_packs() -> bool:
	return pack_offers != null and not pack_offers.is_done()


## Takes the Pack at [param index] in the offer on Choose your Packs (game ADR 0124). Once one
## is taken from each offer, the two are the first Deck: every card of theirs but a basic land
## a Run Card of the Collection, a card in both being two, their basic lands its free basic
## lands, named after both ("Goblins & Angels") and Active. Says why not, changing nothing,
## when no Pack is to be taken or the offer has none at [param index].
func take_pack(index: int) -> String:
	if not is_choosing_packs():
		return "There are no Packs to take."
	var offered: Array[Pack] = pack_offers.offer()
	var refusal: String = pack_offers.take(index)
	if refusal != "":
		return refusal
	if run_log != null:
		run_log.record("pack_taken", {
			"pack": index, "path": offered[index].resource_path, "offered": SavedRun.paths_of(offered),
		})
	if pack_offers.is_done():
		_make_first_deck(pack_offers.taken())
	return ""


## Logs every choice made in the run from here on in [param log_to]: the Nodes walked to, the
## encounters begun, and what the Deckbox, the Mods held and the Armor held log of their own.
func use_log(log_to: RunLog) -> void:
	run_log = log_to
	deckbox.run_log = log_to
	held_mods.run_log = log_to
	held_armor.run_log = log_to


## A Ready Stage of [param tier], rolled from the Run Seed among the colors not yet played in
## this run, or null when there is none (ADR 0116).
func roll_stage(tier: int) -> StageDefinition:
	var stages: Array[StageDefinition] = _rollable(tier)
	if stages.is_empty():
		return null
	return stages[_random.pick(RunRandom.STAGES, stages.size())]


## Enters the next Tier's Stage, rolled among its Ready Stages in colors not yet played, once
## the Boss of the Stage being walked is beaten and there is one. Everything the Hero holds
## goes with them.
func enter_next_stage() -> void:
	assert(is_stage_beaten() and not is_won(), "The next Stage is entered once a Boss before the last is beaten.")
	assert(not asks_whether_to_go_on(), "With no Ready Stage left at the next Tier, the run asks.")
	var tier: int = stage_visit.tier + 1
	var stage: StageDefinition = roll_stage(tier)
	_beaten.append(stage_visit)
	enter_stage(stage, tier)


## Whether the run asks the Hero to go on with Next Stage or end it with End Run: a Boss before
## the fifth is beaten, and the next Tier has no Ready Stage in a color not yet played
## (ADR 0116).
func asks_whether_to_go_on() -> bool:
	return is_stage_beaten() and not is_won() and _rollable(stage_visit.tier + 1).is_empty()


## Next Stage: enters a Stage drawn evenly from the Run Seed among every Ready Stage, of any
## Tier and any color, the one just beaten among them, and plays it at the run's next Tier.
## Everything the Hero holds goes with them.
func go_on_to_next_stage() -> void:
	assert(asks_whether_to_go_on(), "Next Stage is chosen only when the run asks.")
	var tier: int = stage_visit.tier + 1
	_beaten.append(stage_visit)
	enter_stage(_ready[_random.pick(RunRandom.STAGES, _ready.size())], tier)


## End Run: the run is won with the Stages played so far.
func end_run() -> void:
	assert(asks_whether_to_go_on(), "End Run is chosen only when the run asks.")
	_is_ended = true


## The Stages whose Bosses were beaten before the one being walked, in Tier order.
func stages_beaten() -> Array[StageVisit]:
	return _beaten.duplicate()


## Every Stage entered, in Tier order: those beaten, then the one being walked.
func stages_played() -> Array[StageVisit]:
	var played: Array[StageVisit] = stages_beaten()
	if stage_visit != null:
		played.append(stage_visit)
	return played


## Whether the Boss of the Stage being walked has been beaten.
func is_stage_beaten() -> bool:
	return stage_visit != null and stage_visit.is_won


## Enters [param stage], played at the run's [param tier]: its map is built, its Boss picked
## and where each Node is drawn chosen, each from a stream of its own of the Run Seed (ADR
## 0025), and the Hero stands on its Start Node. The Boss's Node is always at its cell's
## center, so a Map Backdrop can be painted round it (ADR 0038); its place is drawn all the
## same, so the rest are not moved. The seed its Scenery is placed from comes last, from a
## stream of its own.
func enter_stage(stage: StageDefinition, tier: int) -> void:
	var map: StageMap = StageMapGenerator.generate(_random.next_seed(RunRandom.STAGE_MAPS))
	var boss: Villain = stage.bosses[_random.pick(RunRandom.BOSSES, stage.bosses.size())]
	stage_visit = StageVisit.new(stage, map, boss)
	stage_visit.tier = tier
	for node: MapNode in map.nodes:
		var offset: Vector2 = Vector2(
			_random.fraction(RunRandom.MAP_LAYOUT) * 2.0 - 1.0, _random.fraction(RunRandom.MAP_LAYOUT) * 2.0 - 1.0)
		stage_visit.offsets[node.id] = Vector2.ZERO if node.kind == StageMap.Kind.BOSS else offset
	stage_visit.scenery_seed = _random.next_seed(RunRandom.SCENERY)


## Moves the Hero to the Node [param id] of the Stage, meeting its Villain if it is an
## encounter, rolling its stock if it is a Store or a Workshop (ADR 0071), what it offers if
## it is a Trove (milestone 26), or drawing its Dilemma, fixed whole, if it is a Chaos Node
## (milestone 27, ADR 0110). Says why not, changing nothing, if a Path does not allow it.
func move_to(id: int) -> String:
	var options: Array[int] = stage_visit.choices()
	var refusal: String = stage_visit.move_to(id, _random)
	if refusal != "":
		return refusal
	if stage_visit.node().kind == StageMap.Kind.STORE:
		stage_visit.stock = StoreStock.of_content(stage_visit.tier, _random)
	elif stage_visit.node().kind == StageMap.Kind.WORKSHOP:
		stage_visit.workshop = WorkshopStock.of_content(stage_visit.tier, _random)
	elif stage_visit.node().kind == StageMap.Kind.TROVE:
		var offer: TroveOffer = TroveOffer.of_content(stage_visit.tier, _random)
		# With nothing in Content to offer, there is nothing to take, and the Hero moves on.
		stage_visit.trove = offer if not offer.items().is_empty() else null
	elif stage_visit.node().kind == StageMap.Kind.CHAOS:
		_arrive_at_chaos()
	if run_log != null:
		run_log.record("node_chosen", {"node": id, "options": options})
	return ""


## What the Store the Hero stands on has for sale and has sold, or null when they stand on
## no Store.
func store_stock() -> StoreStock:
	return stage_visit.stock if stage_visit != null else null


## What the Workshop the Hero stands on has for sale and has sold, or null when they stand on
## no Workshop.
func workshop_stock() -> WorkshopStock:
	return stage_visit.workshop if stage_visit != null else null


## What the Trove the Hero stands on offers, or null when they stand on none or have taken
## one of its Items.
func trove_offer() -> TroveOffer:
	return stage_visit.trove if stage_visit != null else null


## Takes the Item at [param index] of what the Trove the Hero stands on offers (milestone 26):
## a Potion or a Mod joins the Satchel, and an Armor too, put on at once if its Armor Slot is
## empty and otherwise only held. The other two are gone, and the Hero may move on. Says why
## not, changing nothing, away from a Trove that offers anything, or for an Item it does not
## offer. Barred Armor Slots wait for Statuses (milestone 33).
func take_from_trove(index: int) -> String:
	var offer: TroveOffer = trove_offer()
	if offer == null:
		return "There is no Trove offering Items where the Hero stands."
	var items: Array[Resource] = offer.items()
	if index < 0 or index >= items.size():
		return "The Trove offers no Item %d." % index
	var item: Resource = items[index]
	var is_put_on: bool = false
	if item is Mod:
		held_mods.add(item as Mod)
	elif item is Armor:
		held_armor.add(item as Armor)
		is_put_on = held_armor.put_on_if_empty(item as Armor)
	else:
		held_potions.add(item as MmCardDefinition)
	stage_visit.trove = null
	if run_log != null:
		run_log.record("trove_taken", {
			"item": index, "path": item.resource_path, "offered": SavedRun.paths_of(items), "put_on": is_put_on,
		})
	return ""


## The Dilemma of the Chaos Node the Hero stands on, as fixed on arrival, answered or not, or
## null when they stand on none or it held none (milestone 27).
func chaos_visit() -> ChaosVisit:
	return stage_visit.chaos if stage_visit != null else null


## Whether the Run Bar's Deckbox button is off: from arriving at a Chaos Node until its Dilemma
## is answered, unless the Dilemma offers a Unique Villain's encounter (ADR 0110, DR7).
func is_deckbox_shut() -> bool:
	var visit: ChaosVisit = chaos_visit()
	return visit != null and visit.is_unanswered() and not visit.dilemma.offers_a_fight()


## Whether a held Mod may be applied now, from its entry in the Satchel (ADR 0029): not while
## the Deckbox is shut, from arriving at a Chaos Node until its Dilemma is answered, since a Mod
## could fill the Mod Slot that a Hex fixed on arrival is waiting for (ADR 0110).
func can_apply_mods() -> bool:
	return not is_deckbox_shut()


## Whether [param dilemma] can be drawn now: some Choice of it can be taken (DR3).
func can_take_any(dilemma: Dilemma) -> bool:
	for index: int in dilemma.choices.size():
		if is_choice_on(dilemma, index):
			return true
	return false


## Whether the Choice at [param index] of [param dilemma] can be taken now (DR3): it is off if
## any of its falls, even only by chance, would cost gold not held, a card or an Item not held,
## or the last Heart, or would have the Hero pick a card and none can be picked. A Heart gained
## at three Hearts leaves it on.
func is_choice_on(dilemma: Dilemma, index: int) -> bool:
	var tier: int = stage_visit.tier if stage_visit != null else FIRST_TIER
	for consequence: Consequence in dilemma.choices[index].every_consequence():
		match consequence.kind:
			Consequence.Kind.GOLD:
				if consequence.amount < 0 and gold < SpoilsRoll.grown_gold(-consequence.amount, tier):
					return false
			Consequence.Kind.HEARTS:
				if consequence.amount < 0 and hearts <= -consequence.amount:
					return false
			Consequence.Kind.FIGHT:
				# A loss costs a Heart.
				if hearts <= 1:
					return false
			Consequence.Kind.CARD_LOST:
				if consequence.is_picked and collection.cards().is_empty():
					return false
				if not consequence.is_picked and _active_cards().is_empty():
					return false
			Consequence.Kind.ITEM_LOST:
				if _count_held(consequence.item) == 0:
					return false
			Consequence.Kind.MOD_ON_CARD:
				if consequence.is_picked and not collection.cards().any(consequence.mod.is_applicable_to):
					return false
	return true


## The Consequence of the Choice at [param index] that has the Hero pick a card, by the fall
## fixed for it, or null when it needs no pick. A pick opens the Collection Window.
func pick_needed(index: int) -> Consequence:
	var visit: ChaosVisit = chaos_visit()
	if visit == null or index < 0 or index >= visit.falls.size():
		return null
	for consequence: Consequence in visit.fall_of(index).consequences:
		if consequence.needs_pick():
			return consequence
	return null


## Whether [param card] may be picked for [param consequence]: any card of the Collection to
## lose, and one the Hex is applicable to.
func can_pick(consequence: Consequence, card: DeckbuilderCard) -> bool:
	if card == null or not collection.owns(card):
		return false
	if consequence.kind == Consequence.Kind.MOD_ON_CARD:
		return consequence.mod.is_applicable_to(card)
	return true


## Makes the Choice at [param index] of the Dilemma the Hero stands on (milestone 27): its fall,
## fixed on arrival, applies its Consequences at once, in order, and the Dilemma is answered.
## [param picked] is the card the Hero picked, when the fall needs one. A Choice that fights a
## Unique Villain meets it here, to be played next. Says why not, changing nothing, away from an
## unanswered Dilemma, for a Choice it does not have or that is off, or without a card it needs.
func choose(index: int, picked: DeckbuilderCard = null) -> String:
	var visit: ChaosVisit = chaos_visit()
	if visit == null or not visit.is_unanswered():
		return "There is no Dilemma to answer where the Hero stands."
	if index < 0 or index >= visit.dilemma.choices.size():
		return "The Dilemma has no Choice %d." % index
	var options: Array[bool] = []
	for each: int in visit.dilemma.choices.size():
		options.append(is_choice_on(visit.dilemma, each))
	if not options[index]:
		return "\"%s\" cannot be taken now." % visit.dilemma.choices[index].words
	var needed: Consequence = pick_needed(index)
	if needed != null and not can_pick(needed, picked):
		return "\"%s\" needs a card to be picked." % visit.dilemma.choices[index].words
	var fall: DilemmaFall = visit.fall_of(index)
	visit.chosen = index
	for place: int in fall.consequences.size():
		_bring(fall.consequences[place], visit.drawn[index][place], picked, visit, [index, visit.falls[index], place])
	if run_log != null:
		run_log.record("dilemma_chosen", {
			"dilemma": SavedRun.path_of(visit.dilemma), "choice": index, "options": options,
			"fall": visit.falls[index], "picked": picked.id if picked != null else -1,
		})
	return ""


## Answers the Dilemma of the Chaos Node the Hero stands on as a walk that only passes through
## does, a debug walk or a test's: with the Choice that can be taken whose fall brings the least,
## one that fights no one and needs no pick before one that does, then the fewest Consequences,
## then the first. A pick takes the first card of the Collection that may be picked. Says why
## not, changing nothing, away from an unanswered Dilemma.
func answer_in_passing() -> String:
	var visit: ChaosVisit = chaos_visit()
	if visit == null or not visit.is_unanswered():
		return "There is no Dilemma to answer where the Hero stands."
	var best: int = -1
	var best_cost: int = 0
	for index: int in visit.dilemma.choices.size():
		if not is_choice_on(visit.dilemma, index):
			continue
		var consequences: Array[Consequence] = visit.fall_of(index).consequences
		var cost: int = consequences.size()
		if pick_needed(index) != null:
			cost += 100
		if consequences.any(func(each: Consequence) -> bool: return each.kind == Consequence.Kind.FIGHT):
			cost += 1000
		if best == -1 or cost < best_cost:
			best = index
			best_cost = cost
	if best == -1:
		return "No Choice of \"%s\" can be taken now." % visit.dilemma.title
	var picked: DeckbuilderCard = null
	var needed: Consequence = pick_needed(best)
	if needed != null:
		for card: DeckbuilderCard in collection.cards():
			if can_pick(needed, card):
				picked = card
				break
	return choose(best, picked)


## The Starting Conditions held for the next encounter, in the order gained.
func next_encounter_conditions() -> Array[StartingCondition]:
	var found: Array[StartingCondition] = []
	for consequence: Consequence in next_encounter:
		found.append(consequence.starting_condition)
	return found


## The picture each Emblem held for the next encounter is drawn with (game ADR 0112), by the
## Emblem: {"art": a card's name} or {"portrait": a Villain}, the fall's own where it has one and
## otherwise its Dilemma's.
func next_encounter_pictures() -> Dictionary[MmCardDefinition, Dictionary]:
	var found: Dictionary[MmCardDefinition, Dictionary] = {}
	for place: int in next_encounter.size():
		var condition: StartingCondition = next_encounter[place].starting_condition
		if not condition is EmblemStartingCondition:
			continue
		var address: Array = _next_addresses[place]
		var dilemma: Dilemma = address[0]
		var fall: DilemmaFall = dilemma.choices[address[1]].falls[address[2]]
		var art: String = fall.art if fall.has_picture() else dilemma.art
		var portrait: Villain = fall.portrait if fall.has_picture() else dilemma.portrait
		found[(condition as EmblemStartingCondition).emblem] = {"art": art} if art != "" else {"portrait": portrait}
	return found


## Draws the Dilemma of the Chaos Node the Hero has arrived at and fixes everything it leaves to
## chance (ADR 0110), or holds none when none can be drawn, and the Hero moves on.
func _arrive_at_chaos() -> void:
	var dilemma: Dilemma = ChaosVisit.draw(dilemmas, stage_visit.tier, dilemmas_seen, can_take_any, _random)
	if dilemma == null:
		return
	dilemmas_seen.append(dilemma)
	stage_visit.chaos = ChaosVisit.fix(dilemma, stage_visit.tier, _active_cards(), _random,
		ContentStorePools.pool(stage_visit.tier), ContentPotions.all(), ContentMods.all(), ContentArmor.all())


## The cards of the Active Deck in the Collection, in the Deck's order: never a basic land it
## counts (ADR 0028).
func _active_cards() -> Array[DeckbuilderCard]:
	var found: Array[DeckbuilderCard] = []
	var active: Deck = deckbox.active()
	if active == null:
		return found
	for id: int in active.card_ids:
		var card: DeckbuilderCard = collection.card(id)
		if card != null:
			found.append(card)
	return found


## How many of [param item], a Potion, a Mod or an Armor, the Hero holds.
func _count_held(item: Resource) -> int:
	if item is Mod:
		return held_mods.count_of(item as Mod)
	if item is Armor:
		return held_armor.count_of(item as Armor)
	return held_potions.count_of(item as MmCardDefinition)


## Brings [param consequence], with [param drawn], what was drawn for it on arrival, and
## [param picked], the card the Hero picked, noting in [param visit] what it touched.
## [param address] is where it is in its Dilemma: its Choice, fall and place.
func _bring(consequence: Consequence, drawn: Variant, picked: DeckbuilderCard, visit: ChaosVisit,
		address: Array) -> void:
	match consequence.kind:
		Consequence.Kind.GOLD:
			gold = maxi(0, gold + signi(consequence.amount) * SpoilsRoll.grown_gold(absi(consequence.amount), visit.tier))
		Consequence.Kind.HEARTS:
			# Never above three, and never the last Heart (milestone 27).
			hearts = clampi(hearts + consequence.amount, 1, STARTING_HEARTS)
		Consequence.Kind.CARD_GAINED:
			var definition: MmCardDefinition = consequence.card if consequence.card != null else drawn as MmCardDefinition
			if definition != null:
				var run_card: MmRunCard = MmRunCard.new()
				run_card.base = definition
				visit.touched.append({"card": collection.add(run_card), "what": ChaosVisit.GAINED})
		Consequence.Kind.CARD_LOST:
			var lost: DeckbuilderCard = picked if consequence.is_picked else collection.card(int(drawn))
			if lost != null:
				collection.remove(lost)
				deckbox.forget(lost.id)
				visit.touched.append({"card": lost, "what": ChaosVisit.LOST})
		Consequence.Kind.ITEM_GAINED:
			var item: Resource = consequence.item if consequence.item != null else drawn as Resource
			if item is Mod:
				held_mods.add(item as Mod)
			elif item is Armor:
				held_armor.add(item as Armor)
			elif item != null:
				held_potions.add(item as MmCardDefinition)
			if item != null:
				visit.items_gained.append(item)
		Consequence.Kind.ITEM_LOST:
			if consequence.item is Mod:
				held_mods.remove(consequence.item as Mod)
			elif consequence.item is Armor:
				held_armor.remove(consequence.item as Armor)
			else:
				held_potions.remove(consequence.item as MmCardDefinition)
		Consequence.Kind.MOD_ON_CARD:
			var target: DeckbuilderCard = picked if consequence.is_picked else collection.card(int(drawn))
			if target != null and consequence.mod.is_applicable_to(target):
				target.attach(consequence.mod)
				visit.touched.append({
					"card": target, "what": ChaosVisit.HEXED if consequence.mod.is_hex else ChaosVisit.MODIFIED})
		Consequence.Kind.NEXT_ENCOUNTER:
			next_encounter.append(consequence)
			_next_addresses.append([visit.dilemma, address[0], address[1], address[2]])
		Consequence.Kind.FIGHT:
			stage_visit.meeting = consequence.villain


## Buys [param good] at the Store or the Workshop the Hero stands on (ADR 0070): its price comes
## off the gold, and a card joins the Collection as it is, Mods and Hexes included, in no Deck,
## while a Potion, an Armor or a Mod joins the Satchel, the Armor not put on. The good is Sold.
## Says why not, changing nothing, if it is not for sale here or cannot be afforded.
func buy(good: StoreGood) -> String:
	var at_store: bool = store_stock() != null and store_stock().has(good)
	var at_workshop: bool = workshop_stock() != null and workshop_stock().has(good)
	if not at_store and not at_workshop:
		return "That good is not for sale where the Hero stands."
	if good.is_sold:
		return "%s is already Sold." % good.name()
	var price: int = good.price()
	if price > gold:
		return "%s costs %d, and the Hero holds %d." % [good.name(), price, gold]
	gold -= price
	good.is_sold = true
	match good.kind:
		StoreGood.Kind.CARD:
			# The Collection's own Run Card: the good's stays the Store's.
			var run_card: MmRunCard = MmRunCard.new()
			run_card.base = good.card.run_card.base
			collection.add(run_card, good.card.mods)
		StoreGood.Kind.POTION:
			held_potions.add(good.potion)
		StoreGood.Kind.ARMOR:
			held_armor.add(good.armor)
		StoreGood.Kind.MOD:
			held_mods.add(good.mod)
	if run_log != null:
		var place: int = store_stock().goods().find(good) if at_store else workshop_stock().goods().find(good)
		run_log.record("store_bought" if at_store else "workshop_bought", {
			"good": place, "name": good.name(), "price": price,
		})
	return ""


## Whether a shop buys [param card]: not a Power-9 card nor a basic land (Prices).
func can_sell(card: DeckbuilderCard) -> bool:
	return Prices.can_be_sold(card)


## Sells [param card] to the shop the Hero stands on, a Store or a Workshop, for a quarter of
## its Store price as it is (ADR 0070): it leaves the Collection and every Deck, its Mods with
## it, though that leaves a Deck under 40 cards (ADR 0037). Says why not, changing nothing,
## away from a shop or for a card a shop does not buy or the Collection does not hold.
func sell(card: DeckbuilderCard) -> String:
	if not _is_at_shop():
		return "There is no shop where the Hero stands."
	if card == null or not collection.owns(card):
		return "The Collection does not hold that card."
	if not can_sell(card):
		return "A shop does not buy %s." % card.card_name()
	var price: int = Prices.sale_of_card(card)
	gold += price
	collection.remove(card)
	deckbox.forget(card.id)
	if run_log != null:
		run_log.record("card_sold", {"card": card.id, "name": card.card_name(), "price": price})
	return ""


## Takes the Mod or Hex in Mod Slot [param index] off [param card] at the Workshop the Hero
## stands on, for one flat price (Prices.REMOVAL, ADR 0070): a Mod goes back into the Satchel
## and a Hex is gone, and the card reads as if its other Mods had been put on in order. A basic
## land that loses its last Mod is a free basic land again: it leaves the Collection, and each
## Deck that held it counts one more of that basic land (A558, agreed at milestone 25's start).
## Says why not, changing nothing, away from a Workshop, for a card the Collection does not hold
## or an empty Mod Slot, or when the price cannot be paid.
func remove_mod(card: DeckbuilderCard, index: int) -> String:
	if workshop_stock() == null:
		return "There is no Workshop where the Hero stands."
	if card == null or not collection.owns(card):
		return "The Collection does not hold that card."
	if index < 0 or index >= card.mods.size():
		return "%s has nothing in Mod Slot %d." % [card.card_name(), index]
	if gold < Prices.REMOVAL:
		return "A Removal costs %d, and the Hero holds %d." % [Prices.REMOVAL, gold]
	var name_was: String = card.card_name()
	gold -= Prices.REMOVAL
	var taken: Mod = card.detach(index)
	if not taken.is_hex:
		held_mods.add(taken)
	if card.is_basic_land() and not card.is_modified():
		collection.remove(card)
		deckbox.return_basic_land(card.id, card.run_card.base.name)
	if run_log != null:
		run_log.record("mod_removed", {
			"card": card.id, "name": name_was, "slot": index, "mod": taken.resource_path, "price": Prices.REMOVAL,
		})
	return ""


## Whether the Workshop duplicates [param card]: not a Power-9 card, a card with a Unique Mod
## nor a plain basic land (Prices).
func can_duplicate(card: DeckbuilderCard) -> bool:
	return Prices.can_be_duplicated(card)


## Makes an exact second Run Card of [param card], its Mods and Hexes included, at the Workshop
## the Hero stands on, for the card's Store price as it is (ADR 0070). The new card joins the
## Collection and no Deck, and the visit's one Duplication is used. Says why not, changing
## nothing, away from a Workshop, once the Duplication is used, for a card the Collection does
## not hold or the Workshop does not duplicate, or when the price cannot be paid.
func duplicate_card(card: DeckbuilderCard) -> String:
	var workshop: WorkshopStock = workshop_stock()
	if workshop == null:
		return "There is no Workshop where the Hero stands."
	if workshop.is_duplication_used:
		return "This Workshop's Duplication is used."
	if card == null or not collection.owns(card):
		return "The Collection does not hold that card."
	if not can_duplicate(card):
		return "A Workshop does not duplicate %s." % card.card_name()
	var price: int = Prices.of_card(card)
	if price > gold:
		return "Duplicating %s costs %d, and the Hero holds %d." % [card.card_name(), price, gold]
	gold -= price
	var run_card: MmRunCard = MmRunCard.new()
	run_card.base = card.run_card.base
	var copy: DeckbuilderCard = collection.add(run_card, card.mods)
	workshop.is_duplication_used = true
	if run_log != null:
		run_log.record("card_duplicated", {"card": card.id, "name": card.card_name(), "price": price, "copy": copy.id})
	return ""


## Whether the Hero stands on a shop, a Store or a Workshop, which buys [param item], a Mod, a
## Potion or an Armor, from the Satchel, and one is held: either shop buys every one but a
## Unique Mod, which has no price (ADR 0070).
func can_sell_item(item: Resource) -> bool:
	if not _is_at_shop():
		return false
	if item is Mod:
		return (item as Mod).rarity != Mod.Rarity.UNIQUE and held_mods.count_of(item as Mod) > 0
	if item is Armor:
		return held_armor.count_of(item as Armor) > 0
	return held_potions.count_of(item as MmCardDefinition) > 0


## Sells one held [param item] from the Satchel to the shop the Hero stands on, for a third of
## what the shop that sells it asks (Prices.sale_of_item()). The last of a Worn Armor sold is no
## longer Worn. Says why not, changing nothing, if this shop does not buy it or none is held.
func sell_item(item: Resource) -> String:
	if not can_sell_item(item):
		return "The Hero cannot sell %s here." % item.resource_path.get_file().get_basename()
	var price: int = Prices.sale_of_item(item)
	if item is Mod:
		held_mods.remove(item as Mod)
	elif item is Armor:
		held_armor.remove(item as Armor)
	else:
		held_potions.remove(item as MmCardDefinition)
	gold += price
	if run_log != null:
		run_log.record("item_sold", {"item": item.resource_path, "price": price})
	return ""


## A new Encounter Seed, so that each attempt at an encounter is a new game (ADR 0025).
## Drawing it begins the encounter, which the Run Log records with the Villain met and the
## Deck the Hero plays.
func next_encounter_seed() -> int:
	var encounter_seed: int = _random.next_seed(RunRandom.ENCOUNTER_SEEDS)
	if run_log != null:
		var active: Deck = deckbox.active()
		run_log.record("encounter_started", {
			"villain": stage_visit.meeting.resource_path if stage_visit != null and stage_visit.meeting != null else "",
			"encounter_seed": encounter_seed,
			"deck": deckbox.decks().find(active),
			"card_ids": active.card_ids.duplicate() if active != null else [],
			"basic_lands": active.basic_lands.duplicate() if active != null else {},
		})
	return encounter_seed


## Counts an encounter's end: a loss (or a draw) costs a Heart, and a win pays its Spoils
## at once (ADR 0039). The Node it was at is passed, unless it is the Boss Encounter and
## was lost.
func record_encounter(won: bool) -> void:
	last_spoils = null
	# A Dilemma's Starting Conditions count for one encounter, won or lost (DR6).
	next_encounter.clear()
	_next_addresses.clear()
	if not won:
		hearts = maxi(0, hearts - 1)
		if hearts == 0 and fell_to == null and stage_visit != null:
			fell_to = stage_visit.meeting
	if stage_visit == null:
		return
	if won and stage_visit.meeting != null and stage_visit.node().kind == StageMap.Kind.CHAOS:
		_pay(SpoilsRoll.roll_unique(stage_visit.tier, stage_visit.meeting, _random))
	elif won and stage_visit.meeting != null:
		_pay(SpoilsRoll.roll(stage_visit.node().kind, stage_visit.tier, stage_visit.meeting, _random))
	stage_visit.record(won)


## The run as plain data, for a saved run (ADR 0074): everything it holds, with Content by
## its path, and where each of its random streams has reached. The Spoils last paid are
## named by the identities their cards have in the Collection.
func to_data() -> Dictionary:
	var beaten: Array = []
	for visit: StageVisit in _beaten:
		beaten.append(visit.to_data())
	var spoils: Variant = null
	if last_spoils != null:
		var ids: Array[int] = []
		for card: MmRunCard in last_spoils.cards:
			for owned: DeckbuilderCard in collection.cards():
				if owned.run_card == card:
					ids.append(owned.id)
		spoils = {
			"gold": last_spoils.gold, "cards": ids,
			"item": SavedRun.path_of(last_spoils.item) if last_spoils.item != null else null,
		}
	return {
		"run_seed": run_seed,
		"is_debug": is_debug,
		"hero": SavedRun.path_of(hero),
		"random": _random.to_data(),
		"collection": collection.to_data(),
		"deckbox": deckbox.to_data(),
		"held_mods": held_mods.to_data(),
		"held_armor": held_armor.to_data(),
		"held_potions": held_potions.to_data(),
		"hearts": hearts,
		"gold": gold,
		"emblems": SavedRun.paths_of(hero_emblems),
		"stage_visit": stage_visit.to_data() if stage_visit != null else null,
		"beaten": beaten,
		"last_spoils": spoils,
		"fell_to": SavedRun.path_of(fell_to) if fell_to != null else "",
		"run_log": run_log.path if run_log != null else "",
		"dilemmas_seen": SavedRun.paths_of(dilemmas_seen),
		"next_encounter": _saved_next_encounter(),
		"pack_offers": pack_offers.to_data() if pack_offers != null else null,
	}


## The run [param data] holds, as to_data() made it, its random streams each where it had
## reached.
static func from_data(data: Dictionary) -> Run:
	var run: Run = Run.new(int(data["run_seed"]))
	# A run saved before Heroes names none, and played as Urza, as Run.new() leaves it.
	if str(data.get("hero", "")) != "":
		run.hero = SavedRun.content_at(str(data["hero"])) as NamedHero
	run._random.restore(data["random"])
	run.collection = Collection.from_data(data["collection"])
	run.deckbox = Deckbox.from_data(data["deckbox"])
	run.held_mods = HeldMods.from_data(data["held_mods"])
	run.held_armor = HeldArmor.from_data(data["held_armor"])
	run.held_potions = HeldPotions.from_data(data["held_potions"])
	run.hearts = int(data["hearts"])
	run.gold = int(data["gold"])
	for path: Variant in data["emblems"]:
		run.hero_emblems.append(SavedRun.content_at(str(path)) as MmCardDefinition)
	# A run saved before the Vault does not say whether it is a debug run, but every debug run
	# holds the Playtest Bolt (game ADR 0133).
	run.is_debug = bool(data.get("is_debug", run.hero_emblems.has(load(PLAYTEST_EMBLEM))))
	if data["stage_visit"] != null:
		run.stage_visit = StageVisit.from_data(data["stage_visit"])
	for visit: Dictionary in data["beaten"]:
		run._beaten.append(StageVisit.from_data(visit))
	if data["last_spoils"] != null:
		run.last_spoils = Spoils.new()
		run.last_spoils.gold = int(data["last_spoils"]["gold"])
		for id: Variant in data["last_spoils"]["cards"]:
			var owned: DeckbuilderCard = run.collection.card(int(id))
			if owned != null:
				run.last_spoils.cards.append(owned.run_card)
		# A run saved before milestone 24 has no Item in its Spoils.
		var item: Variant = data["last_spoils"].get("item")
		if item != null:
			run.last_spoils.item = SavedRun.content_at(str(item))
	if str(data["fell_to"]) != "":
		run.fell_to = SavedRun.content_at(str(data["fell_to"])) as Villain
	# A run saved before milestone 27 has seen no Dilemma and holds nothing for the next encounter.
	for path: Variant in data.get("dilemmas_seen", []):
		run.dilemmas_seen.append(SavedRun.content_at(str(path)) as Dilemma)
	for address: Array in data.get("next_encounter", []):
		var dilemma: Dilemma = SavedRun.content_at(str(address[0])) as Dilemma
		var where: Array = [dilemma, int(address[1]), int(address[2]), int(address[3])]
		run.next_encounter.append(dilemma.choices[where[1]].falls[where[2]].consequences[where[3]])
		run._next_addresses.append(where)
	# A run saved before Choose your Packs has no offers (game ADR 0124).
	if data.get("pack_offers") != null:
		run.pack_offers = PackOffers.from_data(data["pack_offers"])
	return run


## The file of the Run Log the run in [param data] was writing, or "" for none.
static func log_path_of(data: Dictionary) -> String:
	return str(data.get("run_log", ""))


## Each Starting Condition held for the next encounter as plain data: where it is in its
## Dilemma, [path, Choice, fall, Consequence].
func _saved_next_encounter() -> Array:
	var saved: Array = []
	for address: Array in _next_addresses:
		saved.append([SavedRun.path_of(address[0]), address[1], address[2], address[3]])
	return saved


## The first Deck, made of [param packs] as take_pack() says, and Active.
func _make_first_deck(packs: Array[Pack]) -> void:
	var lands: Array[String] = []
	for land: MmCardDefinition in basic_lands:
		lands.append(land.name)
	var deck: Deck = Deck.new()
	deck.name = "%s & %s" % [packs[0].name, packs[1].name]
	for pack: Pack in packs:
		for card: MmCardDefinition in pack.cards:
			if lands.has(card.name):
				deck.basic_lands[card.name] = deck.basic_lands.get(card.name, 0) + 1
			else:
				var run_card: MmRunCard = MmRunCard.new()
				run_card.base = card
				deck.card_ids.append(collection.add(run_card).id)
	deckbox.save(deck)


## Whether the Hero stands on a shop, a Store or a Workshop, where cards and Items are sold.
func _is_at_shop() -> bool:
	return store_stock() != null or workshop_stock() != null


## The first Stage: a Ready Tier 1 Stage rolled among them, or, with none, one drawn among
## every Ready Stage.
func _first_stage() -> StageDefinition:
	var stage: StageDefinition = roll_stage(FIRST_TIER)
	return stage if stage != null else _ready[_random.pick(RunRandom.STAGES, _ready.size())]


## The Ready Stages of [param tier] in colors not yet played in this run, in Content's order.
func _rollable(tier: int) -> Array[StageDefinition]:
	var played: Dictionary[MmCardTypes.CardColor, bool] = {}
	for visit: StageVisit in stages_played():
		played[visit.stage.color] = true
	var stages: Array[StageDefinition] = []
	for stage: StageDefinition in _ready:
		if stage.tier == tier and not played.has(stage.color):
			stages.append(stage)
	return stages


## Pays [param spoils]: its gold to the run's and its cards into the Collection, and keeps
## it as the last Spoils.
func _pay(spoils: Spoils) -> void:
	gold += spoils.gold
	for card: MmRunCard in spoils.cards:
		collection.add(card)
	# An Item goes in the Satchel (milestone 24).
	if spoils.item is Mod:
		held_mods.add(spoils.item as Mod)
	elif spoils.item is Armor:
		held_armor.add(spoils.item as Armor)
	elif spoils.item != null:
		held_potions.add(spoils.item as MmCardDefinition)
	last_spoils = spoils


## What the Hero is called in the run: its Named Hero's name, the Hero's Player Name.
func hero_name() -> String:
	return hero.name


## Whether the run is won: the fifth Boss, the last Tier's, has been beaten, or the Hero
## ended the run with End Run (ADR 0116).
func is_won() -> bool:
	return is_stage_beaten() and (_is_ended or stage_visit.tier == LAST_TIER)


func is_lost() -> bool:
	return hearts <= 0


## The Hero's setup for an encounter: the Active Deck's Run Cards with their Mods, a fresh
## Run Card for each basic land it counts (ADR 0028), the Emblems the Hero holds, then the
## Starting Conditions of the Armor Worn (game ADR 0106) and of the Dilemmas held for this
## encounter (milestone 27), and every Potion held, in the order held (milestone 24).
func hero_setup() -> MmPlayerSetup:
	var setup: MmPlayerSetup = MmPlayerSetup.new()
	setup.emblems = hero_emblems.duplicate()
	setup.potions = held_potions.all()
	var conditions: Array[StartingCondition] = held_armor.starting_conditions()
	conditions.append_array(next_encounter_conditions())
	StartingCondition.apply_all(conditions, setup)
	var active: Deck = deckbox.active()
	for id: int in active.card_ids:
		setup.deck.append(collection.card(id).run_card)
	for land: MmCardDefinition in basic_lands:
		for index: int in active.basic_lands.get(land.name, 0):
			var fresh: MmRunCard = MmRunCard.new()
			fresh.base = land
			setup.deck.append(fresh)
	return setup


## The Doppelganger's setup (milestone 27, DG1): a copy of the Active Deck as it stands now, its
## Mods and Hexes included, each card a Run Card of its own, and nothing else of the Hero's: no
## Armor, Potions, Emblems or Statuses. [param names] is given the Modded Name of each copy that
## has a Mod or a Hex, as modded_names() gives the Hero's.
func mirror_setup(names: Dictionary[MmRunCard, String]) -> MmPlayerSetup:
	var setup: MmPlayerSetup = MmPlayerSetup.new()
	var active: Deck = deckbox.active()
	for id: int in active.card_ids:
		var card: DeckbuilderCard = collection.card(id)
		var copy: MmRunCard = MmRunCard.new()
		copy.base = card.run_card.base
		copy.modifications = card.run_card.modifications.duplicate()
		setup.deck.append(copy)
		if card.is_modified():
			names[copy] = card.card_name()
	for land: MmCardDefinition in basic_lands:
		for index: int in active.basic_lands.get(land.name, 0):
			var fresh: MmRunCard = MmRunCard.new()
			fresh.base = land
			setup.deck.append(fresh)
	return setup


## The Modded Name of each Run Card in the Active Deck that has a Mod or a Hex (ADR 0029),
## for the encounter to call it by: the engine never learns a Mod was involved, so it names
## each card after its Original.
func modded_names() -> Dictionary[MmRunCard, String]:
	var names: Dictionary[MmRunCard, String] = {}
	for id: int in deckbox.active().card_ids:
		var card: DeckbuilderCard = collection.card(id)
		if card.is_modified():
			names[card.run_card] = card.card_name()
	return names
