class_name AsEntersPayOrEntersTappedAbility
extends StaticAbility
## "As this land enters, you may pay 2 life. If you don't, it enters tapped." (CR 614.1c,
## 614.12), as on Temple Garden. It does nothing on the battlefield. Before its permanent is
## played or an effect puts it there, whoever will control it is asked whether to pay
## [member cost] (a ChooseYesOrNoDecision with an entry cost), while it is still where it is
## coming from; the zone change carries the answer (ADR 0052). Unless the move says the cost
## was paid, it generates an EntersTappedReplacementEffect for its own entering, as
## EntersTappedAbility does.
# Later: ask it of a card returned as its exiler leaves (ExileUntilRules, ADR 0065), once a
# card can exile a land that way.

## What paying lets it enter untapped: a PayLifeCost for Temple Garden. Card data, never
## changed.
@export var cost: MmCost


## The replacement effect this ability generates for its permanent as it enters unpaid.
func replacement() -> EntersTappedReplacementEffect:
	return EntersTappedReplacementEffect.new()


func describe() -> String:
	return "as enters, may pay or enters tapped"
