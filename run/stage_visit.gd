class_name StageVisit
extends RefCounted
## The Hero's walk through one Stage: its Stage Map, its Boss, the Node they stand on,
## where they have been, and the Villain they are meeting there (milestone 17). Held by the
## Run, which hands it the run's randomness; it knows nothing of screens.
##
## The Hero moves one link at a time along a Path: forward and skip links onward,
## horizontal links either way, never to a visited Node. An encounter must be played
## before moving on; a lost one counts as passed, except the Boss Encounter, which is
## played again until it is won (ADR 0026). At a Trove, an Item must be taken before moving
## on (milestone 26), and at a Chaos Node its Dilemma answered (milestone 27, ADR 0110).

var stage: StageDefinition
## The run's Tier this Stage is played at, which is its own unless Next Stage drew it for
## another (ADR 0116). Its Spoils, its Stores' and Workshops' stock are rolled at this Tier;
## its Villains play the decks of the Stage's own.
var tier: int = 1
var map: StageMap
## Picked once on entering the Stage, and the same through every rematch (ADR 0024).
var boss: Villain
## The id of the Node the Hero stands on.
var current: int = 0
## The Villain of the encounter the Hero stands at and has not yet beaten or lost to, or
## null when there is none.
var meeting: Villain = null
## Whether the Boss has been beaten.
var is_won: bool = false
## Where each Node is drawn in its cell, by id: x and y each from -1 to 1, as a share of
## how far a Node may stray from its cell's center. Picked from the Run Seed, so the same
## run always draws its map alike.
var offsets: Dictionary[int, Vector2] = {}
## The seed the Stage Map places the Stage's Scenery from, drawn from the Run Seed
## (ADR 0038).
var scenery_seed: int = 0
## What the Store the Hero stands on has for sale and has sold, or null when they stand on no
## Store (milestone 24, ADR 0071). The Run rolls it as they arrive, and moving on forgets it.
var stock: StoreStock = null
## What the Workshop the Hero stands on has for sale and has sold, and whether its Duplication
## has been used, or null when they stand on no Workshop (milestone 25). The Run rolls it as
## they arrive, and moving on forgets it.
var workshop: WorkshopStock = null
## What the Trove the Hero stands on offers, or null when they stand on no Trove or have taken
## one of its Items (milestone 26). The Run rolls it as they arrive.
var trove: TroveOffer = null
## The Dilemma of the Chaos Node the Hero stands on, as fixed on arrival, answered or not, or
## null when they stand on no Chaos Node or it held none (milestone 27). The Run draws it as they
## arrive, and moving on forgets it.
var chaos: ChaosVisit = null

var _visited: Dictionary[int, bool] = {}
## Each link walked, as [lower id, higher id].
var _walked: Dictionary[Vector2i, bool] = {}


func _init(stage_entered: StageDefinition, stage_map: StageMap, stage_boss: Villain) -> void:
	stage = stage_entered
	tier = stage_entered.tier
	map = stage_map
	boss = stage_boss
	current = map.start().id
	_visited[current] = true


## The Node the Hero stands on.
func node() -> MapNode:
	return map.nodes[current]


## The ids of the Nodes the Hero may move to now, forward links first: none while an
## encounter here is still to be played, a Trove's Items are still offered, or a Dilemma is
## still to be answered.
func choices() -> Array[int]:
	var found: Array[int] = []
	if must_play() or must_take() or must_answer():
		return found
	var here: MapNode = node()
	for id: int in here.forward:
		if not _visited.has(id):
			found.append(id)
	if here.side != -1 and not _visited.has(here.side):
		found.append(here.side)
	return found


## Whether the Hero stands at an encounter they have not yet played (or, at the Boss, not
## yet won).
func must_play() -> bool:
	return meeting != null


## Whether the Hero stands on a Trove whose Items are offered and none taken.
func must_take() -> bool:
	return trove != null


## Whether the Hero stands on a Chaos Node whose Dilemma is still to be answered (ADR 0110).
func must_answer() -> bool:
	return chaos != null and chaos.is_unanswered()


## Moves the Hero to the Node [param id], meeting its Villain if it is an encounter, drawn
## from [param random]. Says why not, changing nothing, if a Path does not allow it.
func move_to(id: int, random: RunRandom) -> String:
	if not choices().has(id):
		return "The Hero cannot move from Node %d to Node %d." % [current, id]
	_walked[_link(current, id)] = true
	current = id
	stock = null
	workshop = null
	trove = null
	chaos = null
	_visited[id] = true
	var arrived: MapNode = node()
	if arrived.kind == StageMap.Kind.BOSS:
		meeting = boss
	elif StageMap.is_encounter(arrived):
		var villains: Array[Villain] = stage.villains_for(arrived.kind)
		meeting = villains[random.pick(RunRandom.VILLAINS, villains.size())]
	return ""


## Counts the end of the encounter here: [param won] or not, it is passed, except a lost
## Boss Encounter, which is met again.
func record(won: bool) -> void:
	if meeting == null:
		return
	if node().kind == StageMap.Kind.BOSS:
		is_won = won
		if not won:
			return
	meeting = null


## The walk as plain data, for a saved run (ADR 0074): its Stage, Boss and the Villain being
## met by their Content paths, the stock of the Store or the Workshop the Hero stands on, what
## the Trove they stand on offers, and the Dilemma of the Chaos Node they stand on.
func to_data() -> Dictionary:
	var saved_offsets: Dictionary = {}
	for id: int in offsets:
		saved_offsets[str(id)] = [offsets[id].x, offsets[id].y]
	var walked: Array = []
	for link: Vector2i in _walked:
		walked.append([link.x, link.y])
	return {
		"stage": SavedRun.path_of(stage), "tier": tier, "map": map.to_data(), "boss": SavedRun.path_of(boss),
		"current": current, "meeting": SavedRun.path_of(meeting) if meeting != null else "", "is_won": is_won,
		"offsets": saved_offsets, "scenery_seed": scenery_seed, "visited": _visited.keys(), "walked": walked,
		"stock": stock.to_data() if stock != null else null,
		"workshop": workshop.to_data() if workshop != null else null,
		"trove": trove.to_data() if trove != null else null,
		"chaos": chaos.to_data() if chaos != null else null,
	}


## The walk [param data] holds, as to_data() made it.
static func from_data(data: Dictionary) -> StageVisit:
	var visit: StageVisit = StageVisit.new(
		SavedRun.content_at(str(data["stage"])) as StageDefinition, StageMap.from_data(data["map"]), SavedRun.content_at(str(data["boss"])) as Villain)
	# A walk saved before milestone 29 played its Stage at the Stage's own Tier.
	visit.tier = int(data.get("tier", visit.stage.tier))
	visit.current = int(data["current"])
	visit.meeting = null if str(data["meeting"]) == "" else SavedRun.content_at(str(data["meeting"])) as Villain
	visit.is_won = bool(data["is_won"])
	visit.scenery_seed = int(data["scenery_seed"])
	var saved_offsets: Dictionary = data["offsets"]
	for id: String in saved_offsets:
		visit.offsets[int(id)] = Vector2(float(saved_offsets[id][0]), float(saved_offsets[id][1]))
	visit._visited.clear()
	for id: Variant in data["visited"]:
		visit._visited[int(id)] = true
	for link: Array in data["walked"]:
		visit._walked[Vector2i(int(link[0]), int(link[1]))] = true
	if data["stock"] != null:
		visit.stock = StoreStock.from_data(data["stock"])
	if data["workshop"] != null:
		visit.workshop = WorkshopStock.from_data(data["workshop"])
	# A walk saved before milestone 26 stands on no Trove that offers anything.
	if data.get("trove") != null:
		visit.trove = TroveOffer.from_data(data["trove"])
	# A walk saved before milestone 27 stands on no Chaos Node that holds a Dilemma.
	if data.get("chaos") != null:
		visit.chaos = ChaosVisit.from_data(data["chaos"])
	return visit


func is_visited(id: int) -> bool:
	return _visited.has(id)


## Whether the link between Nodes [param a] and [param b] has been walked, either way.
func is_walked(a: int, b: int) -> bool:
	return _walked.has(_link(a, b))


static func _link(a: int, b: int) -> Vector2i:
	return Vector2i(mini(a, b), maxi(a, b))
