class_name PackOffers
extends RefCounted
## What a new run's Choose your Packs offers (game ADR 0124): two offers of three Packs, and
## the Packs taken from them, one from each in turn. The first offer is three Packs that hold
## the Hero Color, or three of any colors for a Hero with none; the second is three of any
## colors, none of them already offered. All six are different, drawn evenly from a stream of
## the Run Seed of their own with no other rule, so three of one color can come up by chance.
## Later (milestone 36): a locked Pack is never offered.

## How many Packs each offer holds, and how many offers there are: one Pack is taken from each.
const PER_OFFER: int = 3
const OFFERS: int = 2

var _offers: Array[Array] = [[], []]
var _taken: Array[Pack] = []


## The offers drawn from [param packs] for [param hero], from [param random]'s Packs stream.
static func roll(packs: Array[Pack], hero: NamedHero, random: RunRandom) -> PackOffers:
	var made: PackOffers = PackOffers.new()
	var first: Array[Pack] = []
	for pack: Pack in packs:
		if not hero.has_hero_color() or pack.colors().has(hero.hero_color):
			first.append(pack)
	made._offers[0] = _draw(first, random)
	var rest: Array[Pack] = []
	for pack: Pack in packs:
		if not made._offers[0].has(pack):
			rest.append(pack)
	made._offers[1] = _draw(rest, random)
	return made


## Up to PER_OFFER different Packs of [param packs], each drawn evenly among those left.
static func _draw(packs: Array[Pack], random: RunRandom) -> Array[Pack]:
	var left: Array[Pack] = packs.duplicate()
	var drawn: Array[Pack] = []
	while drawn.size() < PER_OFFER and not left.is_empty():
		drawn.append(left.pop_at(random.pick(RunRandom.PACKS, left.size())))
	return drawn


func first_offer() -> Array[Pack]:
	return _offer(0)


func second_offer() -> Array[Pack]:
	return _offer(1)


## The three Packs to choose from now: the first offer, then the second once a Pack is taken,
## and none once both are.
func offer() -> Array[Pack]:
	if is_done():
		return []
	return _offer(_taken.size())


## The Packs taken so far, in the order taken.
func taken() -> Array[Pack]:
	return _taken.duplicate()


## Whether a Pack has been taken from each offer.
func is_done() -> bool:
	return _taken.size() >= OFFERS


## Takes the Pack at [param index] in the offer. Says why not, taking nothing, once both are
## taken or for a place the offer does not have.
func take(index: int) -> String:
	if is_done():
		return "Both Packs are already taken."
	var offered: Array[Pack] = offer()
	if index < 0 or index >= offered.size():
		return "The offer has no Pack %d." % index
	_taken.append(offered[index])
	return ""


## The offers and the Packs taken as plain data, for a saved run: each Pack by its path.
func to_data() -> Dictionary:
	return {
		"offers": [SavedRun.paths_of(_offers[0]), SavedRun.paths_of(_offers[1])],
		"taken": SavedRun.paths_of(_taken),
	}


## The offers and the Packs taken that [param data] holds, as to_data() made it.
static func from_data(data: Dictionary) -> PackOffers:
	var made: PackOffers = PackOffers.new()
	for index: int in OFFERS:
		made._offers[index] = _loaded(data["offers"][index])
	made._taken = _loaded(data["taken"])
	return made


static func _loaded(paths: Array) -> Array[Pack]:
	var packs: Array[Pack] = []
	for path: Variant in paths:
		packs.append(SavedRun.content_at(str(path)) as Pack)
	return packs


func _offer(index: int) -> Array[Pack]:
	var packs: Array[Pack] = []
	packs.assign(_offers[index])
	return packs
