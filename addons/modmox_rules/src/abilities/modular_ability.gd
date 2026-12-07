class_name ModularAbility
extends TriggeredAbility
## The keyword "Modular [count]" (CR 702.43a), both of the abilities it stands for: "This
## permanent enters with [count] +1/+1 counters on it" and "When this permanent is put into a
## graveyard from the battlefield, you may put a +1/+1 counter on target artifact creature for
## each +1/+1 counter on this permanent." Authored with its [member count] alone (engine ADR
## 0125). It is made with its trigger, its target and its effect, which are saved with it like
## any triggered ability's, so a Modification changes them the same way, as FabricateAbility
## is. Its static half is the replacement() it generates for its own permanent as it enters,
## which ReplacementRules gathers as it does EntersWithCountersAbility's (CR 614.1c, 614.12).
## The counters are counted on this permanent as it last existed (CR 608.2h), so they are
## still counted once its card has left the graveyard, and the target may be either player's.
## Each instance works on its own (CR 702.43b).

## How many +1/+1 counters it enters with. Read as it enters, so setting it changes nothing
## else.
@export var count: int = 1


func _init() -> void:
	var dies: ZoneChangeTrigger = ZoneChangeTrigger.new()
	dies.any_from_zone = false
	dies.from_zone = MmZone.Kind.BATTLEFIELD
	dies.to_zone = MmZone.Kind.GRAVEYARD
	dies.filter = IsSourceFilter.new()
	trigger = dies
	var artifact: HasCardTypeFilter = HasCardTypeFilter.new()
	artifact.card_type = MmCardTypes.CardType.ARTIFACT
	var creature: HasCardTypeFilter = HasCardTypeFilter.new()
	creature.card_type = MmCardTypes.CardType.CREATURE
	var artifact_creature: AllOfFilter = AllOfFilter.new()
	artifact_creature.filters = [artifact, creature]
	var requirement: TargetRequirement = TargetRequirement.new()
	requirement.filter = artifact_creature
	targets = [requirement]
	# "This permanent" as it last existed: a dies ability's source has left the battlefield.
	var itself: SourceSelection = SourceSelection.new()
	itself.is_as_it_last_existed = true
	var its_counters: CounterCountValue = CounterCountValue.new()
	its_counters.kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
	its_counters.selection = itself
	var chosen: TargetSelection = TargetSelection.new()
	chosen.target_index = 0
	var put: PutCountersEffect = PutCountersEffect.new()
	put.kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
	put.amount = its_counters
	put.recipients = chosen
	var may: MayEffect = MayEffect.new()
	may.effect = put
	effects = [may]


## The replacement effect its static half generates for its permanent as it enters: it
## enters with [member count] +1/+1 counters on it.
func replacement() -> EntersWithCountersReplacementEffect:
	var amount: ConstantValue = ConstantValue.new()
	amount.value = count
	var effect: EntersWithCountersReplacementEffect = EntersWithCountersReplacementEffect.new()
	effect.kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
	effect.amount = amount
	return effect


func describe() -> String:
	return "modular"
