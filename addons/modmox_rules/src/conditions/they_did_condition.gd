class_name TheyDidCondition
extends MmCondition
## "If they do", after "unless its controller pays", as Divert Disaster's "Counter target
## spell unless its controller pays {2}. If they do, you create a Lander token.": true once
## the latest "unless [a player] pays" of the same spell or ability (MmEffect.is_unless_paid():
## a CounterEffect with an unless_paid cost, or one an IfEffect or InsteadEffect holds) was
## paid (MmEffectContext.unless_cost_paid). One who could not pay was never asked, so never
## paid (CR 118.3). Unlike YouDidCondition, which reads a "you may" of the spell's own
## controller, it reads the choice of whoever was asked to pay.


func is_true(_state: MmGameState, context: MmEffectContext) -> bool:
	return context.unless_cost_paid
