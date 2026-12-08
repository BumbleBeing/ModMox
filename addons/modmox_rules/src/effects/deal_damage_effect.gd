class_name DealDamageEffect
extends MmEffect
## "[source] deals [amount] damage to [recipients]" (CR 120), with the spell or ability's
## own source as the source of the damage unless [member source] names another, such as
## "it" for the creature whose entering triggered the ability. A source that has left the
## battlefield deals it as it last existed (CR 608.2h). Damage to several recipients is
## dealt at once, as one batch (A144). With [member is_each_source] it is "[source] each deal
## damage equal to their power to [recipients]", as Coordinated Clobbering's "They each deal
## damage equal to their power" (CR 120, engine ADR 0014's third addendum): every object
## [member source] finds deals damage equal to its own power, read as the effect begins, all
## in one batch, and [member amount] is not read. With [member is_divided] it is "deals [the
## amount divided] damage divided as you choose among [recipients]" (CR 601.2d, engine
## ADR 0115): each recipient is dealt the share it was given as the spell was cast, all in one
## batch, and [member amount] is not read either. Overloaded, each one found is dealt all of
## what was to be divided, read as it was cast (engine ADR 0115's addendum). The damage is
## dealt by the spell or ability resolving, which keeps any excess damage it deals, for a later
## "if excess damage was dealt this way" (engine ADR 0128).

@export var amount: MmValue
@export var recipients: MmSelection
## What deals the damage, or null for the spell or ability's own source. The first object
## it selects as the effect begins deals it; none deals no damage.
@export var source: MmSelection = null
## Whether each object [member source] finds deals damage equal to its own power.
@export var is_each_source: bool = false
## Whether each recipient is dealt its share of what its target requirement divides.
@export var is_divided: bool = false


## The amount, then the ID of the object dealing it (0 for none); with
## [member is_each_source], an amount and an ID for each object dealing damage.
func numbers(state: MmGameState, context: MmEffectContext) -> Array[int]:
	if not is_each_source:
		var worked_out: Array[int] = [1 if is_divided else amount.evaluate(state, context), _source_id(state, context)]
		return worked_out
	var each: Array[int] = []
	for found: MmReference in source.select(state, context):
		var dealing: MmGameObject = state.object_or_last_known(found.id) if found.is_object() else null
		if dealing != null:
			each.append_array([state.characteristics_of(dealing).power, dealing.id])  # CR 608.2h
	return each


func next_batch(state: MmGameState, context: MmEffectContext, step: int, worked_out: Array[int]) -> Array[MmEvent]:
	var events: Array[MmEvent] = []
	if step > 0:
		return events
	for pair: int in range(0, worked_out.size(), 2):
		if worked_out[pair] <= 0 or worked_out[pair + 1] == 0:
			continue  # CR 120.8: 0 damage is not dealt; CR 107.1b: nor is a negative amount.
		for recipient: MmReference in recipients.select(state, context):
			var dealt: int = context.divided_share_of(recipients, recipient) if is_divided else worked_out[pair]
			if dealt > 0 and (recipient.is_player() or _is_creature_on_battlefield(state, recipient.id)):
				var damage: DamageEvent = DamageEvent.new(worked_out[pair + 1], recipient, dealt)
				damage.resolving_object_id = context.own_object_id  # Engine ADR 0128: dealt "this way".
				events.append(damage)
	return events


func selections() -> Array[MmSelection]:
	if source == null:
		return [recipients]
	return [recipients, source]


func _source_id(state: MmGameState, context: MmEffectContext) -> int:
	if source == null:
		return context.source_object_id
	for found: MmReference in source.select(state, context):
		if found.is_object():
			return found.id
	return 0


## Only players and creatures can be dealt damage here; there are no planeswalkers or
## battles (ADR 0001).
func _is_creature_on_battlefield(state: MmGameState, object_id: int) -> bool:
	var game_object: MmGameObject = state.object(object_id)
	return game_object != null and game_object.zone() == state.battlefield \
		and state.characteristics_of(game_object).has_card_type(MmCardTypes.CardType.CREATURE)
