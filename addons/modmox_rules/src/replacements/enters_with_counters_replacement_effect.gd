class_name EntersWithCountersReplacementEffect
extends MmReplacementEffect
## A permanent enters the battlefield with [member amount] more [member kind] counters on it
## (CR 614.1c, 122.6). EntersWithCountersAbility generates one for its own permanent, locked
## to it. EntersWithCountersEffect creates one with [member is_for_each_entering] that lasts
## the turn: it applies to each permanent of [member card_type] that would enter under its
## controller, a card as it moves and a token as it is created (ADR 0019's addendum). Once
## applied to an entering it is not applied to it again (CR 616.2).

var kind: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
## Card data, never changed. Worked out with the entering object as the source.
var amount: MmValue
## True for EntersWithCountersEffect's: each permanent of [member card_type] entering under
## its controller, rather than the one permanent it is locked to.
var is_for_each_entering: bool = false
var card_type: MmCardTypes.CardType = MmCardTypes.CardType.CREATURE


func applies_to(state: MmGameState, event: MmEvent, active: ActiveReplacementEffect) -> bool:
	var created: TokenCreatedEvent = event as TokenCreatedEvent
	if created != null:
		# CR 614.12: a token is seen as it would exist on the battlefield, which is as its
		# Token Definition makes it, under the player creating it.
		return is_for_each_entering and created.player_id == active.controller_id \
			and MmCharacteristics.printed(created.token).has_card_type(card_type)
	var entering: ZoneChangeEvent = event as ZoneChangeEvent
	if entering == null or entering.to_zone_kind != MmZone.Kind.BATTLEFIELD:
		return false
	var moving: MmGameObject = state.object(entering.object_id)
	if moving == null:
		return false
	if not is_for_each_entering:
		return active.is_locked_to(MmReference.to_object(entering.object_id))
	# CR 614.12: what it is as it would enter. A spell's controller, or a card's owner, is who
	# it enters under.
	# Later: a card put onto the battlefield under another player's control, once a card does that.
	return moving.controller_id == active.controller_id and state.characteristics_of(moving).has_card_type(card_type)


func replace(state: MmGameState, event: MmEvent, _active: ActiveReplacementEffect) -> Array[MmEvent]:
	var created: TokenCreatedEvent = event as TokenCreatedEvent
	if created != null:
		var made: TokenCreatedEvent = created.copy()
		var more_on_token: int = maxi(0, amount.evaluate(state, MmEffectContext.new(created.player_id, 0)))
		made.counters_on_arrival[kind] = made.counters_on_arrival.get(kind, 0) + more_on_token
		return [made]
	var entering: ZoneChangeEvent = event as ZoneChangeEvent
	var moving: MmGameObject = state.object(entering.object_id)
	var more: int = maxi(0, amount.evaluate(state, MmEffectContext.new(moving.controller_id, moving.id)))
	var with_counters: ZoneChangeEvent = entering.copy(state)
	with_counters.counters_on_arrival = entering.counters_on_arrival.duplicate()
	with_counters.counters_on_arrival[kind] = with_counters.counters_on_arrival.get(kind, 0) + more
	return [with_counters]


func content_key() -> String:
	var each: String = " each %d" % card_type if is_for_each_entering else ""
	return "enters with %d %s%s" % [kind, content_of(amount), each]


func describe() -> String:
	return "enters with counters"
