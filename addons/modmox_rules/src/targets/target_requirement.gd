class_name TargetRequirement
extends Resource
## One target requirement of a spell or ability: one instance of the word "target"
## (CR 115.1), with a Filter saying what may be chosen. Effects refer to the chosen target
## through a TargetSelection with this requirement's index (ADR 0014). "Up to two target
## creatures" is one requirement too, choosing from none to two different objects
## (CR 115.1d, 115.3, 601.2c), and its TargetSelection selects each one chosen. "Any number
## of target creatures you control" is an "up to" with no number (engine ADR 0014's second
## addendum). "One or two target creatures" is an "up to two" with [member least] 1 (engine
## ADR 0014's third addendum).

## Where the targets are. Saved in Content, so values are explicit and only ever added.
## SPELLS is "target spell": a spell on the stack, never an ability (CR 115.1, 112.1).
## GRAVEYARD_CARDS is "target card in a graveyard", narrowed by the Filter to "creature
## card in your graveyard". ABILITIES is "target activated or triggered ability": an
## ability on the stack, never a spell, and never a mana ability, which does not use the
## stack (CR 605.3a).
enum Among { PLAYERS_AND_PERMANENTS = 0, SPELLS = 1, GRAVEYARD_CARDS = 2, ABILITIES = 3 }

## What may be chosen. Null for anything, as in "target spell".
@export var filter: MmFilter
@export var among: Among = Among.PLAYERS_AND_PERMANENTS
## How many different objects this one word "target" may choose (CR 115.3). More than one
## only with [member is_up_to]: "two target creatures", exactly, waits for a card (ADR 0001).
@export var most: int = 1
## "Up to [member most] target ...": any number from none to [member most] may be chosen
## (CR 601.2c), so it can always be chosen, even with nothing to target.
@export var is_up_to: bool = false
## With [member is_up_to], "any number of target ...", as Rabid Attack's: from none to every
## legal target, and [member most] is not read. It takes ANY_NUMBER_PLACES places, more than
## an encounter ever has legal targets, since a stack object's places are fixed (ADR 0014).
@export var is_any_number: bool = false
## With [member is_up_to], the least number that must be chosen: 1 for "one or two target
## creatures" (CR 601.2c). 0 for a plain "up to", which may choose none.
@export var least: int = 0
## "[amount] divided among" this requirement's targets, as "Distribute four +1/+1 counters
## among up to four target creatures you control" (CR 601.2d, engine ADR 0115): read once its
## targets are chosen, and divided then among them by the caster, each given at least one, so
## no more targets may be chosen than it is. A divided PutCountersEffect or DealDamageEffect
## gives each target its share, a player as well as a permanent, as Forked Bolt's "2 damage
## divided as you choose among one or two targets" (engine ADR 0115's third addendum). Null
## for anything not divided.
@export var divided: MmValue = null
# Later: whether a spell can be cast at all counts the targets its earlier requirements
# would take, once a card could have too few to choose from; every "any target" has both
# players.
## "Any other target", as Arc Trail's second (CR 115.3, engine ADR 0014's fifth addendum):
## never a target already chosen for the same spell or ability.
@export var is_other: bool = false

## The places an "any number" requirement takes, and so the most it may choose.
const ANY_NUMBER_PLACES: int = 64


## How many places this requirement takes in a stack object's targets: one for each object
## it may choose (ADR 0014).
func place_count() -> int:
	assert(most >= 1 and (most == 1 or is_up_to), "Only \"up to\" may choose more than one target (ADR 0001).")
	assert(not is_any_number or is_up_to, "\"Any number\" is an \"up to\" with no number.")
	assert(least == 0 or (is_up_to and least <= most), "A least number of targets belongs to an \"up to\" (ADR 0014).")
	assert(divided == null or is_up_to, "Later: dividing among an exact number of targets, when a card needs it (ADR 0001).")
	# Blood Fountain's "up to two target creature cards from your graveyard" (ADR 0014's addendum).
	assert(not is_up_to or among == Among.PLAYERS_AND_PERMANENTS or among == Among.GRAVEYARD_CARDS,
		"Later: \"up to\" spells or abilities, when a card needs them.")
	return ANY_NUMBER_PLACES if is_any_number else most


## The most targets it may choose from [param legal_count] legal ones: [member most], or for
## "any number" every one, though never fewer than one, so its choice still says "up to one"
## with none to choose.
func most_to_choose(legal_count: int) -> int:
	return clampi(legal_count, 1, ANY_NUMBER_PLACES) if is_any_number else most


## Whether its targets can be chosen right now: there is a legal target, or it is "up to"
## and may choose none (CR 601.2c, 603.3d, 700.2a), or there are as many as its
## [member least].
func can_be_chosen(state: MmGameState, context: MmEffectContext) -> bool:
	if is_up_to and least <= 0:
		return true
	return legal_targets(state, context).size() >= maxi(least, 1)


## Whether every one of [param requirements] can be chosen right now.
static func all_can_be_chosen(requirements: Array[TargetRequirement], state: MmGameState, context: MmEffectContext) -> bool:
	for requirement: TargetRequirement in requirements:
		if not requirement.can_be_chosen(state, context):
			return false
	return true


## The place of requirement [param index]'s first target in a stack object's targets: after
## every place of the requirements before it.
static func first_place(requirements: Array[TargetRequirement], index: int) -> int:
	var place: int = 0
	for earlier: int in index:
		place += requirements[earlier].place_count()
	return place


## How many places each of [param requirements] takes, in order.
static func place_counts(requirements: Array[TargetRequirement]) -> Array[int]:
	var counts: Array[int] = []
	for requirement: TargetRequirement in requirements:
		counts.append(requirement.place_count())
	return counts


## Every legal choice right now. Players and permanents: players first, each in ID order;
## "target creature" means a creature on the battlefield (CR 115.4). Spells and abilities:
## top of the stack first, leaving out the spell this requirement belongs to (CR 115.5).
## Cards in graveyards: each player's graveyard in player ID order, in the zone's order.
func legal_targets(state: MmGameState, context: MmEffectContext) -> Array[MmReference]:
	var result: Array[MmReference] = []
	for candidate: MmReference in _candidates(state, context):
		if _matches(state, candidate, context):
			result.append(candidate)
	return result


## What this requirement finds once an overload has changed its "target" to "each"
## (CR 702.96b, ADR 0014): everything it could choose right now, in the same order, however
## many [member most] allows. Nothing is targeted, so protection keeps nothing out
## (CR 702.16b), but the spell it belongs to is still never among them (CR 115.5).
func found_when_overloaded(state: MmGameState, context: MmEffectContext) -> Array[MmReference]:
	var result: Array[MmReference] = []
	for candidate: MmReference in _candidates(state, context):
		if filter == null or filter.matches(state, candidate, context):
			result.append(candidate)
	return result


## Whether [param target] is still a legal choice, as rechecked on resolution (CR 608.2b).
## A target that changed zones is a new object and so no longer exists (ADR 0008).
func is_still_legal(state: MmGameState, target: MmReference, context: MmEffectContext) -> bool:
	if target == null:
		return false
	if among == Among.PLAYERS_AND_PERMANENTS:
		if target.is_object():
			var game_object: MmGameObject = state.object(target.id)
			if game_object == null or game_object.zone() != state.battlefield:
				return false
		return _matches(state, target, context)
	return target.is_object() and _is_in_place(state, target.id) and _matches(state, target, context)


## Every player and permanent that could be a target, players first, each in ID order.
static func candidates(state: MmGameState) -> Array[MmReference]:
	var result: Array[MmReference] = []
	for player: MmPlayer in state.players:
		result.append(MmReference.to_player(player.id))
	var permanent_ids: Array[int] = state.battlefield.object_ids()
	permanent_ids.sort()
	for id: int in permanent_ids:
		result.append(MmReference.to_object(id))
	return result


func _candidates(state: MmGameState, context: MmEffectContext) -> Array[MmReference]:
	var result: Array[MmReference] = []
	match among:
		Among.PLAYERS_AND_PERMANENTS:
			return candidates(state)
		Among.GRAVEYARD_CARDS:
			for player: MmPlayer in state.players:
				for id: int in player.graveyard.object_ids():
					result.append(MmReference.to_object(id))
		_:
			var on_stack: Array[MmGameObject] = state.stack.objects()
			for index: int in range(on_stack.size() - 1, -1, -1):
				# CR 115.5: a spell or ability on the stack can't target itself.
				if _is_in_place(state, on_stack[index].id) and on_stack[index].id != context.own_object_id:
					result.append(MmReference.to_object(on_stack[index].id))
	return result


## Whether [param object_id] is where this requirement looks, when that is not the
## battlefield: a spell or an ability on the stack, or a card in a graveyard.
func _is_in_place(state: MmGameState, object_id: int) -> bool:
	var game_object: MmGameObject = state.object(object_id)
	if game_object == null or game_object.zone() == null:
		return false
	if among == Among.GRAVEYARD_CARDS:
		return game_object.zone().kind == MmZone.Kind.GRAVEYARD
	return game_object.zone() == state.stack and game_object.is_card_or_copy() == (among == Among.SPELLS)


func _matches(state: MmGameState, candidate: MmReference, context: MmEffectContext) -> bool:
	if filter != null and not filter.matches(state, candidate, context):
		return false
	return not _is_protected(state, candidate, context)


## CR 702.16b: a permanent can't be the target of a spell, or an ability from a source, that
## it has protection from. The context's source is the spell itself or the ability's source.
## CR 702.11b: nor of one an opponent controls while it has hexproof; the context's
## controller is the spell's or the ability's.
func _is_protected(state: MmGameState, candidate: MmReference, context: MmEffectContext) -> bool:
	# CR 113.6: protection and hexproof work only on the battlefield, so a spell, an ability
	# on the stack and a card in a graveyard are never protected.
	if not candidate.is_object() or among != Among.PLAYERS_AND_PERMANENTS:
		return false
	var permanent: MmGameObject = state.object(candidate.id)
	return ProtectionRules.protects(state, permanent, context.source_object_id) \
		or HexproofRules.shields(state, permanent, context.controller_id)
