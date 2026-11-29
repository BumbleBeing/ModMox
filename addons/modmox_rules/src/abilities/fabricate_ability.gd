class_name FabricateAbility
extends TriggeredAbility
## The keyword "Fabricate [count]" (CR 702.123a): "When this permanent enters, you may put
## [count] +1/+1 counters on it. If you don't, create [count] 1/1 colorless Servo artifact
## creature tokens." Authored with its [member count] and [member servo] alone: it is made with
## its trigger and its effects, which are saved with it like any triggered ability's, so a
## Modification changes them the same way, as WardAbility is. The "you may" is asked only while
## this permanent is still on the battlefield as the ability resolves: one that has left can't
## have counters put on it, so its Servos are created unasked, as the rulings say. Each
## instance triggers on its own (CR 702.123b).

## How many counters, or how many Servos.
@export var count: int = 1:
	set(value):
		count = value
		if _is_as_made():
			_made_counters.amount.value = value
			_made_servos.amount = value
## The Servo's Token Definition, the game's content/tokens/servo_1_1_colorless.tres: the
## engine never loads game Content, so the card names it.
@export var servo: MmCardDefinition = null:
	set(value):
		servo = value
		if _is_as_made():
			_made_servos.token = value

var _made_counters: PutCountersEffect = null
var _made_servos: CreateTokenEffect = null
var _made_effects: Array[MmEffect] = []


func _init() -> void:
	var enters: ZoneChangeTrigger = ZoneChangeTrigger.new()
	enters.filter = IsSourceFilter.new()
	trigger = enters
	var amount: ConstantValue = ConstantValue.new()
	amount.value = count
	_made_counters = PutCountersEffect.new()
	_made_counters.kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
	_made_counters.amount = amount
	_made_counters.recipients = SourceSelection.new()
	var may: MayEffect = MayEffect.new()
	may.effect = _made_counters
	# SourceSelection finds nothing once this permanent has left the battlefield.
	var still_here: SelectionMatchesCondition = SelectionMatchesCondition.new()
	still_here.selection = SourceSelection.new()
	still_here.filter = AllOfFilter.new()
	var if_here: IfEffect = IfEffect.new()
	if_here.condition = still_here
	if_here.effect = may
	_made_servos = CreateTokenEffect.new()
	_made_servos.token = servo
	_made_servos.amount = count
	# YouDidCondition is false when the "you may" was never asked, so a permanent that has
	# left makes its Servos.
	var unless_you_did: IfEffect = IfEffect.new()
	unless_you_did.condition = YouDidCondition.new()
	unless_you_did.is_unless = true
	unless_you_did.effect = _made_servos
	_made_effects = [if_here, unless_you_did]
	effects = _made_effects.duplicate()


func describe() -> String:
	return "fabricate"


## Whether its effects are still the ones it was made with, rather than ones saved with it.
func _is_as_made() -> bool:
	return _made_counters != null and effects.size() == 2 and effects[0] == _made_effects[0] \
		and effects[1] == _made_effects[1]
