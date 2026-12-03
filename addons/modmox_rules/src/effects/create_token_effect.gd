class_name CreateTokenEffect
extends MmEffect
## "Create [amount] [token]" (CR 111.2): puts that many tokens made from the Token
## Definition [member token] onto the battlefield, all at once, under the control of the
## player whose spell or ability created them. Each is a new object (ADR 0008), so it enters
## untapped, with summoning sickness, and its own "enters" abilities trigger.
## "[players] create(s) [token]" with [member players], as "each opponent creates a 1/1 white
## and black Spirit creature token with flying": each player found creates that many, so owns
## and controls them (CR 111.2, engine ADR 0044's fourth addendum).
##
## "... that's attacking" (CR 508.4) with [member attacking]: each token enters attacking the
## player the combat's attackers attack, never declared as an attacker (ADR 0044).
## "... that's blocking that creature" (CR 509.7) with [member blocking]: each token enters
## blocking the creature it names, never declared as a blocker (ADR 0044).
## "... attached to [attached_to]" (CR 303.4) with [member attached_to], as Price of Beauty's
## "Create a Wicked Role token attached to target creature you control": each Aura token
## enters already attached, and one that could not legally be attached is never created
## (CR 303.4g, engine ADR 0044's addendum). "Create a tapped [token]" with [member tapped],
## as Melded Moxite's Robot, or "... that's tapped and attacking", as War Effort's Warrior:
## each token is tapped as it arrives (CR 110.5b, engine ADR 0044's second addendum).
## The spell or ability remembers the tokens it created, so a later effect of it can say
## "it", as Harried Dronesmith's "It gains haste until end of turn" does (MovedCardsSelection,
## engine ADR 0080's third addendum).

## The steps in which blockers have been declared, if there are any attackers to block.
const BLOCKS_DECLARED_STEPS: Array[MmTurn.Step] = [
	MmTurn.Step.DECLARE_BLOCKERS, MmTurn.Step.COMBAT_DAMAGE, MmTurn.Step.END_OF_COMBAT,
]

## The Token Definition: the token's name, color, types, power and toughness and abilities
## (CR 111.3), kept in its own file under content/tokens/.
@export var token: MmCardDefinition
@export var amount: int = 1
## "that's attacking": the tokens are put onto the battlefield attacking (CR 508.4).
@export var attacking: bool = false
## "that's blocking [blocking]": the tokens are put onto the battlefield blocking the
## creature this finds (CR 509.7), such as "that creature" (TriggeringObjectSelection) for
## Brimaz, King of Oreskos. Null when they don't enter blocking. Never set with
## [member attacking]: one creature can't be on both sides.
@export var blocking: MmSelection = null
## "attached to [attached_to]": the tokens enter the battlefield attached to the one
## permanent this finds (CR 303.4), such as a target. Null when they enter unattached. With
## nothing found, or more than one, none is created, unless [member is_for_each_attached].
@export var attached_to: MmSelection = null
## "For each of those creatures, create [token] attached to it", as Become Brutes says: the
## tokens are created once for each permanent [member attached_to] finds, each attached to
## its own, all at once (engine ADR 0044's third addendum).
@export var is_for_each_attached: bool = false
## "a tapped [token]", or "that's tapped and attacking": the tokens are put onto the
## battlefield tapped (CR 110.5b).
@export var tapped: bool = false
## "[players] create(s)": the players who create the tokens, each its own, as "each opponent"
## or "target opponent". Null for the player whose spell or ability it is, as plain "create".
@export var players: MmSelection = null


func next_batch(state: MmGameState, context: MmEffectContext, step: int, _numbers: Array[int]) -> Array[MmEvent]:
	var events: Array[MmEvent] = []
	if step > 0:
		return events
	var attached_ids: Array[int] = [0]
	if attached_to != null:
		attached_ids = _attached_ids(state, context)
	for creator_id: int in _creator_ids(state, context):
		var enters_attacking: bool = attacking and _may_enter_attacking(state, creator_id)
		var blocked_id: int = _attacker_to_block(state, context, creator_id)
		for attached_id: int in attached_ids:
			for index: int in amount:
				var created: TokenCreatedEvent = TokenCreatedEvent.new(token, creator_id)
				created.attacking_on_arrival = enters_attacking
				created.tapped_on_arrival = tapped
				created.blocking_on_arrival = blocked_id
				created.attached_to_on_arrival = attached_id
				events.append(created)
	return events


func remembers_moved_cards() -> bool:
	return true


func selections() -> Array[MmSelection]:
	var used: Array[MmSelection] = []
	if players != null:
		used.append(players)
	if blocking != null:
		used.append(blocking)
	if attached_to != null:
		used.append(attached_to)
	return used


## The players who create the tokens, in the order [member players] finds them: the spell's
## or ability's controller when it is null.
func _creator_ids(state: MmGameState, context: MmEffectContext) -> Array[int]:
	var ids: Array[int] = []
	if players == null:
		ids.append(context.controller_id)
		return ids
	for creator: MmReference in players.select(state, context):
		if creator.is_player():
			ids.append(creator.id)
	return ids


## The permanents the tokens enter attached to: the one [member attached_to] finds, or with
## [member is_for_each_attached] each it finds. None when there is nothing to enter attached
## to, so nothing is created (CR 303.4g).
func _attached_ids(state: MmGameState, context: MmEffectContext) -> Array[int]:
	var ids: Array[int] = []
	var found: Array[MmReference] = attached_to.select(state, context)
	if not is_for_each_attached and found.size() != 1:
		return ids
	for reference: MmReference in found:
		if reference.is_object():
			ids.append(reference.id)
	return ids


## CR 506.3b: a token put onto the battlefield attacking under the control of a player who
## isn't the attacking player just enters; outside combat no player is attacking (CR 506.2).
## [param controller_id] is the player who creates it.
## One on one there is only one defending player and nothing else to attack (game ADR
## 0040), so CR 508.4 leaves nothing to choose.
## Later: CR 506.2 has it attacking from the beginning of combat step, before attackers are
## declared; until a card can create one then, it just enters there.
func _may_enter_attacking(state: MmGameState, controller_id: int) -> bool:
	return state.combat.has_declared_attackers() and controller_id == state.active_player_id


## The attacker the tokens enter blocking, or 0 if they just enter. CR 506.3c: only under the
## control of the defending player, [param creator_id] being the one who creates them, and
## only blocking a creature that is still attacking: one that has left the battlefield or
## been removed from combat since "that creature" was named can't be blocked (CR 506.4). The effect names it; no block restriction is checked,
## since those are about declaring blockers (CR 509.1b-c).
## Later: before blockers are declared, in the declare attackers step, it just enters, as
## otherwise the blockers decision would offer it as a blocker again; until a card can
## create one then.
func _attacker_to_block(state: MmGameState, context: MmEffectContext, creator_id: int) -> int:
	if blocking == null or not BLOCKS_DECLARED_STEPS.has(state.step) \
			or creator_id != state.combat.defending_player_id:
		return 0
	var found: Array[MmReference] = blocking.select(state, context)
	if found.size() != 1 or not found[0].is_object() or not state.combat.attackers(state).has(found[0].id):
		return 0
	return found[0].id
