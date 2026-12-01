class_name ReinforceAbility
extends ActivatedAbility
## The keyword "Reinforce [count]—[cost]" (CR 702.77a, engine ADR 0114): "[Cost], Discard
## this card: Put [count] +1/+1 counters on target creature.", activated only while its card
## is in its owner's hand, whenever its owner has priority, as cycling is (ADR 0059).
## Authored with its [member mana_cost] and [member count] alone: it is made with its discard
## cost, its target, its effect and [member is_activated_from_hand], which are saved with it
## like any activated ability's, so a Modification changes them the same way.

## How many +1/+1 counters it puts. Setting it remakes the effect, unless the effects were
## changed by other means, such as being loaded from a file after it.
@export var count: int = 1:
	set(value):
		count = value
		if effects.size() == 1 and effects[0] == _made_effect:
			_make_effect()

## The effect this ability last made for itself, so a later [member count] replaces it and
## nothing else.
var _made_effect: MmEffect = null


func _init() -> void:
	costs = [DiscardThisCardCost.new()]
	is_activated_from_hand = true
	var creature: HasCardTypeFilter = HasCardTypeFilter.new()
	creature.card_type = MmCardTypes.CardType.CREATURE
	var requirement: TargetRequirement = TargetRequirement.new()
	requirement.filter = creature
	targets = [requirement]
	_make_effect()


func describe() -> String:
	return "reinforce"


# "Put [count] +1/+1 counters on target creature."
func _make_effect() -> void:
	var amount: ConstantValue = ConstantValue.new()
	amount.value = count
	var putting: PutCountersEffect = PutCountersEffect.new()
	putting.kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
	putting.amount = amount
	putting.recipients = TargetSelection.new()
	_made_effect = putting
	effects = [_made_effect]
