class_name ChaosVisit
extends RefCounted
## The Dilemma of the Chaos Node the Hero stands on (milestone 27, game ADR 0110): drawn as they
## arrive, with everything it leaves to chance fixed then, from a stream of the Chaos Node's own
## of the Run Seed (ADR 0025): how each Choice will fall, and which card or Item each
## Consequence that touches a random one will touch, a card of the Active Deck as it stands
## then. All of it is run state, so Continue never rerolls it. Once a Choice is made it holds
## what that Choice touched, for the scene to show, until the Hero moves on.

## How much more often a Common Dilemma is drawn than a Rare one.
const COMMON_WEIGHT: int = 4
const RARE_WEIGHT: int = 1
## What befell a card a Choice touched, as the scene writes it across its face.
const LOST: String = "lost"
const HEXED: String = "hexed"
const MODIFIED: String = "modified"
const GAINED: String = "gained"

var dilemma: Dilemma
## The Tier it was drawn at, which grows its gold.
var tier: int = 1
## For each Choice, the fall it will bring.
var falls: Array[int] = []
## For each Choice, for each Consequence of its fall, what was drawn for it: a card's identity
## in the Collection for a card lost or given a Mod or Hex at random (-1 for none), a Card
## Definition for a card gained at random, an Item for an Item gained at random, or null.
var drawn: Array[Array] = []
## The Choice made, or -1 while the Dilemma is unanswered.
var chosen: int = -1
## What the Choice made touched, each {"card": DeckbuilderCard, "what": LOST, HEXED, MODIFIED
## or GAINED}: a card as it is after, or as it was when lost.
var touched: Array[Dictionary] = []
## The Items the Choice made gained.
var items_gained: Array[Resource] = []


## A Dilemma drawn from [param dilemmas] for a Chaos Node of [param tier], from [param random]'s
## Chaos Node stream (DR2): only those allowed at the Tier and for which [param can_take] says
## some Choice can be taken; among them, those not in [param seen] while any is left, a Rare one
## a quarter as often as a Common one; otherwise the seen ones evenly, but never the last one
## seen. Null when none can be drawn.
static func draw(dilemmas: Array[Dilemma], tier: int, seen: Array[Dilemma], can_take: Callable,
		random: RunRandom) -> Dilemma:
	var allowed: Array[Dilemma] = []
	for dilemma: Dilemma in dilemmas:
		if dilemma.is_allowed_at(tier) and bool(can_take.call(dilemma)):
			allowed.append(dilemma)
	var unseen: Array[Dilemma] = allowed.filter(func(each: Dilemma) -> bool: return not seen.has(each))
	if not unseen.is_empty():
		var total: int = 0
		for dilemma: Dilemma in unseen:
			total += RARE_WEIGHT if dilemma.is_rare else COMMON_WEIGHT
		var ticket: int = random.pick(RunRandom.CHAOS, total)
		for dilemma: Dilemma in unseen:
			ticket -= RARE_WEIGHT if dilemma.is_rare else COMMON_WEIGHT
			if ticket < 0:
				return dilemma
	var last: Dilemma = seen.back() if not seen.is_empty() else null
	var again: Array[Dilemma] = allowed.filter(func(each: Dilemma) -> bool: return each != last)
	if again.is_empty():
		return null
	return again[random.pick(RunRandom.CHAOS, again.size())]


## [param dilemma] as the Hero arrives at a Chaos Node of [param tier] (ADR 0110): how each
## Choice falls, and what each Consequence of its fall touching a random card or Item touches,
## drawn from [param random]'s Chaos Node stream. A card lost or given a Mod at random is one of
## [param active], the cards of the Active Deck; a card gained at random one of [param pool], the
## Tier's Store Pool; an Item gained at random one of [param potions], [param mods] or
## [param armor], rolled as a Boss's Spoils Item is.
static func fix(dilemma: Dilemma, tier: int, active: Array[DeckbuilderCard], random: RunRandom,
		pool: Array[MmCardDefinition], potions: Array[MmCardDefinition], mods: Array[Mod],
		armor: Array[Armor]) -> ChaosVisit:
	var visit: ChaosVisit = ChaosVisit.new()
	visit.dilemma = dilemma
	visit.tier = tier
	for choice: DilemmaChoice in dilemma.choices:
		var fall: int = _fall_of(choice, random)
		visit.falls.append(fall)
		var for_fall: Array = []
		var lost: Array[int] = []
		var modded: Array[int] = []
		for consequence: Consequence in choice.falls[fall].consequences:
			for_fall.append(_draw_for(consequence, tier, active, lost, modded, random, pool, potions, mods, armor))
		visit.drawn.append(for_fall)
	return visit


## Whether the Dilemma is still to be answered.
func is_unanswered() -> bool:
	return chosen == -1


## The fall the Choice at [param index] brings.
func fall_of(index: int) -> DilemmaFall:
	return dilemma.choices[index].falls[falls[index]]


## The fall of the Choice made, or null while unanswered.
func chosen_fall() -> DilemmaFall:
	return fall_of(chosen) if chosen != -1 else null


## The Dilemma's words, its stand-ins filled at its Tier.
func words() -> String:
	return dilemma.fill(dilemma.words, tier)


## What the Choice made says happened, its stand-ins filled, or "" while unanswered.
func told() -> String:
	return dilemma.fill(chosen_fall().words, tier) if chosen != -1 else ""


## The visit as plain data, for a saved run (ADR 0074): the Dilemma by its path, each fall,
## what was drawn for each Consequence, the Choice made and what it touched.
func to_data() -> Dictionary:
	var saved_drawn: Array = []
	for for_fall: Array in drawn:
		var saved: Array = []
		for each: Variant in for_fall:
			if each is int:
				saved.append({"card": each})
			elif each is Resource:
				saved.append({"path": SavedRun.path_of(each as Resource)})
			else:
				saved.append(null)
		saved_drawn.append(saved)
	var saved_touched: Array = []
	for each: Dictionary in touched:
		var card: DeckbuilderCard = each["card"]
		saved_touched.append({
			"what": each["what"], "id": card.id, "base": SavedRun.path_of(card.run_card.base),
			"mods": SavedRun.paths_of(card.mods),
		})
	return {
		"dilemma": SavedRun.path_of(dilemma), "tier": tier, "falls": falls.duplicate(), "drawn": saved_drawn,
		"chosen": chosen, "touched": saved_touched, "items_gained": SavedRun.paths_of(items_gained),
	}


## The visit [param data] holds, as to_data() made it.
static func from_data(data: Dictionary) -> ChaosVisit:
	var visit: ChaosVisit = ChaosVisit.new()
	visit.dilemma = SavedRun.content_at(str(data["dilemma"])) as Dilemma
	visit.tier = int(data["tier"])
	for fall: Variant in data["falls"]:
		visit.falls.append(int(fall))
	for saved: Array in data["drawn"]:
		var for_fall: Array = []
		for each: Variant in saved:
			if each == null:
				for_fall.append(null)
			elif (each as Dictionary).has("card"):
				for_fall.append(int(each["card"]))
			else:
				for_fall.append(SavedRun.content_at(str(each["path"])))
		visit.drawn.append(for_fall)
	visit.chosen = int(data["chosen"])
	for each: Dictionary in data["touched"]:
		var run_card: MmRunCard = MmRunCard.new()
		run_card.base = SavedRun.content_at(str(each["base"])) as MmCardDefinition
		var card: DeckbuilderCard = DeckbuilderCard.new(int(each["id"]), run_card)
		for path: Variant in each["mods"]:
			card.attach(SavedRun.content_at(str(path)) as Mod)
		visit.touched.append({"card": card, "what": str(each["what"])})
	for path: Variant in data["items_gained"]:
		visit.items_gained.append(SavedRun.content_at(str(path)))
	return visit


static func _fall_of(choice: DilemmaChoice, random: RunRandom) -> int:
	if not choice.is_left_to_chance():
		return 0
	var total: int = 0
	for fall: DilemmaFall in choice.falls:
		total += fall.odds
	var ticket: int = random.pick(RunRandom.CHAOS, maxi(total, 1))
	for index: int in choice.falls.size():
		ticket -= choice.falls[index].odds
		if ticket < 0:
			return index
	return choice.falls.size() - 1


## What is drawn for [param consequence], or null when it touches nothing random. A card lost
## at random is never one another loss of the same fall has drawn, held in [param lost], and a
## card given a Mod or Hex at random is never one lost or given another of the same fall's, held
## in [param modded].
static func _draw_for(consequence: Consequence, tier: int, active: Array[DeckbuilderCard], lost: Array[int],
		modded: Array[int], random: RunRandom, pool: Array[MmCardDefinition], potions: Array[MmCardDefinition],
		mods: Array[Mod], armor: Array[Armor]) -> Variant:
	if not consequence.is_random_card() and not (consequence.kind == Consequence.Kind.ITEM_GAINED and consequence.item == null):
		return null
	match consequence.kind:
		Consequence.Kind.CARD_LOST:
			var left: Array[DeckbuilderCard] = active.filter(func(card: DeckbuilderCard) -> bool: return not lost.has(card.id))
			if left.is_empty():
				return -1
			var id: int = left[random.pick(RunRandom.CHAOS, left.size())].id
			lost.append(id)
			return id
		Consequence.Kind.MOD_ON_CARD:
			var takers: Array[DeckbuilderCard] = active.filter(func(card: DeckbuilderCard) -> bool:
				return not lost.has(card.id) and not modded.has(card.id) and consequence.mod.is_applicable_to(card))
			if takers.is_empty():
				return -1
			var id: int = takers[random.pick(RunRandom.CHAOS, takers.size())].id
			modded.append(id)
			return id
		Consequence.Kind.CARD_GAINED:
			if pool.is_empty():
				return null
			return pool[random.pick(RunRandom.CHAOS, pool.size())]
		Consequence.Kind.ITEM_GAINED:
			return ItemRoll.draw(clampi(tier, 1, Villain.TIERS), random, RunRandom.CHAOS, potions, mods, armor)
	return null
