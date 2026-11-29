class_name YouDidCondition
extends MmCondition
## "If you do", after a "you may" (CR 603.5, 608.2c), as Riddlesmith's "you may draw a card.
## If you do, discard a card.": true once the latest "you may" of the same spell or ability
## (MmEffect.is_you_may(): a MayEffect or MayPayEffect, or one an IfEffect holds) was answered
## yes, its cost paid (MmEffectContext.answered_yes). An IfEffect after the "you may" holds
## it, so the effect it wraps, and any decision of its own, happens only on yes; with the
## IfEffect's [member IfEffect.is_unless] it is "If you don't", as fabricate's is
## (FabricateAbility). Before any "you may" has been asked it is false, and a "you may" an
## IfEffect did not ask was never asked.


func is_true(_state: MmGameState, context: MmEffectContext) -> bool:
	return context.answered_yes
