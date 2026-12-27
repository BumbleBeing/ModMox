class_name ChooseYesOrNoDecision
extends MmPendingDecision
## A player says yes or no as an effect of a resolving spell or ability begins (CR 608.2d):
## its controller, whether to do what a "you may" offers (CR 603.5), or, with a [member cost],
## the player who may pay it, whether to pay it to keep a spell or ability from being
## countered, as for ward (CR 118.12, 702.21a, ADR 0062), or to have what a "you may pay {1}"
## offers, as for Myrsmith (MayPayEffect, ADR 0076's addendum). Its targets were chosen already, as
## it was put on the stack (CR 603.3d). Or, with an [member entry_cost], the player playing a
## land with an AsEntersPayOrEntersTappedAbility, or whose control an effect puts it onto the
## battlefield under, whether to pay it so that the land enters untapped, asked before it
## moves (CR 614.12, ADR 0052). Or, with [member enters_as_copy],
## the controller of a resolving permanent spell with an EntersAsCopyAbility, whether it
## enters as a copy, asked before it leaves the stack (engine ADR 0052's second addendum).
## Or, with a [member found_object_id], the searcher of a resolving search, whether the card
## they found goes to [member instead_zone_kind] instead, as Caravan Vigil's morbid offers
## (engine ADR 0057's third addendum).
## Answer: a Choice value; yes to a
## [member cost] is paid one PayManaDecision at a time, as a cast's mana is, and yes to an
## [member entry_cost] at once.

enum Choice { YES, NO }

## The spell or ability asking, or 0 for a question asked as a permanent enters.
var stack_object_id: int
## What the question is about, so that it can be put in words: what happens on yes for a
## "you may" or a "you may pay", and the effect that counters unless the cost is paid for
## ward's. Card data, never changed.
var effect: MmEffect
## What saying yes pays, or null for a "you may", where yes pays nothing. Card data, never
## changed.
var cost: MmManaCost
## The permanent asked about as it enters, still where it is coming from, or 0.
var entering_object_id: int = 0
## Every card moving in the same batch as [member entering_object_id], itself among them:
## those still in the deciding player's library are cards they have found, so they see them
## while they are asked.
var moving_object_ids: Array[int] = []
## What saying yes pays as that permanent enters, such as 2 life, or null. Card data, never
## changed.
var entry_cost: MmCost = null
## For a MayPayEffect: what saying yes pays at once, before what "if you do" offers happens,
## such as removing a counter (ADR 0076), or null. Card data, never changed.
var resolution_cost: MmCost = null
## Whether it asks if the spell [member stack_object_id] enters as a copy (EntersAsCopyAbility).
var enters_as_copy: bool = false
## The card a search found, still in its library, asked about, or 0.
var found_object_id: int = 0
## Where yes puts [member found_object_id] instead.
var instead_zone_kind: MmZone.Kind = MmZone.Kind.BATTLEFIELD


func _init(deciding_player_id: int, object_id: int, offered: MmEffect, to_pay: MmManaCost = null) -> void:
	super(deciding_player_id)
	stack_object_id = object_id
	effect = offered
	cost = to_pay


## Whether to pay [param to_pay] so that [param entering_id] enters untapped (ADR 0052), as
## it and the other cards of [param moving_ids] move together.
static func as_entering(deciding_player_id: int, entering_id: int, to_pay: MmCost,
		moving_ids: Array[int]) -> ChooseYesOrNoDecision:
	var asked: ChooseYesOrNoDecision = new(deciding_player_id, 0, null)
	asked.entering_object_id = entering_id
	asked.moving_object_ids = moving_ids
	asked.entry_cost = to_pay
	return asked


## Whether the permanent spell [param spell_id] enters as a copy (engine ADR 0052's second
## addendum).
static func as_entering_copy(deciding_player_id: int, spell_id: int) -> ChooseYesOrNoDecision:
	var asked: ChooseYesOrNoDecision = new(deciding_player_id, spell_id, null)
	asked.enters_as_copy = true
	return asked


## Whether the card [param found_id] that the search [param search] found goes to
## [param zone_kind] instead (engine ADR 0057's third addendum).
static func as_putting_instead(deciding_player_id: int, object_id: int, search: MmEffect, found_id: int,
		zone_kind: MmZone.Kind) -> ChooseYesOrNoDecision:
	var asked: ChooseYesOrNoDecision = new(deciding_player_id, object_id, search)
	asked.found_object_id = found_id
	asked.instead_zone_kind = zone_kind
	return asked


func validate(answer: Variant) -> String:
	return _check_choice(answer, Choice.size())


func describe() -> String:
	if entry_cost != null:
		return "player %d: pay or not as object %d enters" % [player_id, entering_object_id]
	if enters_as_copy:
		return "player %d: enter as a copy or not for object %d" % [player_id, stack_object_id]
	if found_object_id != 0:
		return "player %d: put object %d into zone %d instead or not for object %d" % [player_id, found_object_id,
			instead_zone_kind, stack_object_id]
	if cost != null:
		return "player %d: pay %s or not for object %d" % [player_id, cost.describe(), stack_object_id]
	return "player %d: yes or no for object %d" % [player_id, stack_object_id]
