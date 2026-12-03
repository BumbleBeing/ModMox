class_name UnearthAbility
extends ActivatedAbility
## The keyword "Unearth [cost]" (CR 702.84a), as Scrapwork Mutt has it: "[Cost]: Return this
## card from your graveyard to the battlefield. It gains haste. Exile it at the beginning of
## the next end step. If it would leave the battlefield, exile it instead of putting it
## anywhere else. Activate only as a sorcery." It works only while its card is in its
## owner's graveyard (CR 113.6k, engine ADR 0094). Authored with its [member mana_cost]
## alone: it is made with its four effects, [member is_activated_from_graveyard] and
## [member is_sorcery_speed], which are saved with it like any activated ability's, so a
## Modification changes them the same way, as cycling's are. "It" is the card returned,
## remembered by the return (MovedCardsSelection, engine ADR 0080); the end step's exile is a
## delayed trigger bound to it (engine ADR 0103), and "next" is either player's.


func _init() -> void:
	is_activated_from_graveyard = true
	is_sorcery_speed = true
	var back: ReturnToBattlefieldEffect = ReturnToBattlefieldEffect.new()
	back.selection = SourceSelection.new()
	var haste: GainAbilitiesContinuousEffect = GainAbilitiesContinuousEffect.new()
	haste.abilities = [HasteAbility.new()]
	haste.affected = MovedCardsSelection.new()
	var gains: CreateContinuousEffect = CreateContinuousEffect.new()
	gains.continuous = haste
	gains.duration = CreateContinuousEffect.Duration.INDEFINITELY
	var exile: ExileEffect = ExileEffect.new()
	exile.selection = MovedCardsSelection.new()
	exile.links_to_source = false
	var end_step: StepBeganTrigger = StepBeganTrigger.new()
	end_step.step = MmTurn.Step.END
	end_step.whose = MmTrigger.Whose.ANY
	var later: TriggeredAbility = TriggeredAbility.new()
	later.trigger = end_step
	later.effects = [exile]
	var delayed: CreateDelayedTriggerEffect = CreateDelayedTriggerEffect.new()
	delayed.ability = later
	var instead: ExileIfItWouldLeaveEffect = ExileIfItWouldLeaveEffect.new()
	instead.affected = MovedCardsSelection.new()
	effects = [back, gains, delayed, instead]


func describe() -> String:
	return "unearth"
