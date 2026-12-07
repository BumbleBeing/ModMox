class_name MmEffectContext
extends RefCounted
## Who and what an effect is resolving for: the controller of the spell or ability, its
## source, its targets, for a triggered ability what triggered it, what was chosen and
## paid as it resolves, and for a mana ability the color chosen as it was activated.

## [member paid_x] when no X has been paid (ADR 0061).
const NONE_PAID: int = -1
## [member chosen_color] when no color has been chosen (engine ADR 0119).
const NO_COLOR: int = -1
## [member chosen_parity] when neither odd nor even has been chosen (engine ADR 0119).
const NO_PARITY: int = -1

var controller_id: int
## "This": a spell itself, or the permanent, Emblem or Potion an ability came from.
var source_object_id: int
## The spell or ability's own object on the stack, which can't be its own target (CR 115.5);
## 0 while it is not on the stack.
var own_object_id: int = 0
## The chosen targets of the target requirements, in order, a place for each target one may
## choose (ADR 0014). An entry is null when that target was illegal on resolution
## (CR 608.2b), or was never chosen by an "up to" requirement.
var targets: Array[MmReference] = []
## How many places of [member targets] each requirement takes, in order. Empty means one
## each, as in a context made by hand.
var target_counts: Array[int] = []
## What each target requirement an overload changed to "each" found as the spell began to
## resolve (CR 702.96b, ADR 0014), one after another in the requirements' order, fixed then
## so that every effect finds the same.
var overloaded: Array[MmReference] = []
## How many of [member overloaded] each overloaded requirement found, in order.
var overloaded_counts: Array[int] = []
## For a triggered ability: what its event was about ("that player", "that creature").
var triggering_player_id: int = -1
var triggering_object_id: int = 0
## What was chosen as the spell or ability resolved, by choice index (CR 608.2d): the one
## permanent or card chosen, or for an "up to" choice those chosen (engine ADR 0014's sixth
## addendum), as an Array of MmReferences. A choice with nothing chosen is there as an empty
## Array.
var choices: Dictionary[int, Array] = {}
## The X paid for a "you may pay {X}" as the spell or ability resolved (ADR 0061), or
## NONE_PAID. Every effect after the payment reads it through PaidXValue.
var paid_x: int = NONE_PAID
## The color an "Add one mana of any color" adds: an MmMana.Type, chosen as its mana ability
## was activated (CR 605.3a, ADR 0072), or MmMana.NO_TYPE.
var chosen_mana_type: int = MmMana.NO_TYPE
## The new objects of the cards an earlier effect of this spell or ability moved and
## remembers, such as the cards milled: "them" (MovedCardsSelection, engine ADR 0080).
var moved_ids: Array[int] = []
## The permanents this spell or ability sacrificed, to pay its cost or by an earlier effect
## of its own, by the IDs they had on the battlefield: "the sacrificed creature"
## (SacrificedSelection, engine ADR 0098).
var sacrificed_ids: Array[int] = []
## The permanents an earlier effect of this spell or ability attached, by their IDs, in the
## order attached: what "one or more Equipment become attached to that creature this way"
## reads (AttachedThisWayCondition, engine ADR 0088's eighth addendum).
var attached_ids: Array[int] = []
## Whether the latest "you may" of this spell or ability, a MayEffect or MayPayEffect, was
## answered yes, its cost paid: "If you do" (YouDidCondition). False before any is asked.
var answered_yes: bool = false
## Whether the latest "unless [a player] pays" of this spell or ability was paid, as Divert
## Disaster's "unless its controller pays {2}": "If they do" (TheyDidCondition). False before
## any is asked.
var unless_cost_paid: bool = false
## Each target's share of what the spell or ability divides among its targets, in the place
## of that target in [member targets] (CR 601.2d, engine ADR 0115).
var divided_shares: Array[int] = []
## For an overloaded spell: the whole each overloaded requirement would have divided, by its
## number, read as the spell was cast (engine ADR 0115's addendum).
var overloaded_amounts: Array[int] = []
## The color chosen as the spell or ability resolved, an MmCardTypes.CardColor, for the
## effects after the ChooseColorEffect that chose it: "the color of your choice" (engine ADR
## 0119), or NO_COLOR.
var chosen_color: int = NO_COLOR
## Odd or even, a ChooseOddOrEvenDecision.Choice, chosen as the spell or ability resolved,
## for the effects after the ChooseOddOrEvenEffect that chose it: "the chosen quality"
## (engine ADR 0119), or NO_PARITY.
var chosen_parity: int = NO_PARITY
## Where the target requirements of the effects resolving now begin among the spell's: for
## a spell that chose more than one mode, the first requirement of the mode they belong to,
## so each mode numbers its own targets from 0 (engine ADR 0046's addendum), and 0 for
## anything else.
var first_requirement: int = 0


func _init(controlling_player_id: int, source_id: int, chosen_targets: Array[MmReference] = [],
		trigger_player_id: int = -1, trigger_object_id: int = 0) -> void:
	controller_id = controlling_player_id
	source_object_id = source_id
	targets = chosen_targets.duplicate()
	triggering_player_id = trigger_player_id
	triggering_object_id = trigger_object_id


## The context of [param stack_object], a spell or ability on the stack, as its targets are
## chosen and as it resolves: the same "this" both times, so a target chosen as "another"
## is still legal on resolution.
## [param counts] is how many places each requirement takes, as in [member target_counts].
static func of_stack_object(stack_object: MmGameObject, chosen_targets: Array[MmReference] = [],
		counts: Array[int] = []) -> MmEffectContext:
	var source_id: int = stack_object.id if stack_object.is_card_or_copy() else stack_object.source_object_id
	var context: MmEffectContext = MmEffectContext.new(stack_object.controller_id, source_id, chosen_targets,
		stack_object.triggering_player_id, stack_object.triggering_object_id)
	context.own_object_id = stack_object.id
	context.target_counts = counts.duplicate()
	context.sacrificed_ids = stack_object.sacrificed_object_ids.duplicate()
	context.moved_ids = stack_object.moved_object_ids.duplicate()  # Engine ADR 0103.
	context.paid_x = stack_object.paid_x  # Engine ADR 0088's fifth addendum.
	context.divided_shares = stack_object.divided_shares.duplicate()  # Engine ADR 0115.
	context.overloaded_amounts = stack_object.overloaded_amounts.duplicate()
	return context


## Every target of requirement [param requirement_index] that was chosen and is still legal,
## in the order chosen.
func targets_of(requirement_index: int) -> Array[MmReference]:
	requirement_index += first_requirement  # Engine ADR 0046's addendum.
	var first: int = requirement_index
	var count: int = 1
	if not target_counts.is_empty():
		if requirement_index >= target_counts.size():
			return []
		first = 0
		for earlier: int in requirement_index:
			first += target_counts[earlier]
		count = target_counts[requirement_index]
	var found: Array[MmReference] = []
	for place: int in range(first, mini(first + count, targets.size())):
		if targets[place] != null:
			found.append(targets[place])
	return found


## What [param recipient], found by a divided effect's [param recipients], is given: its
## share of the division (engine ADR 0115), or, where an overload made the targets "each",
## the whole amount.
func divided_share_of(recipients: MmSelection, recipient: MmReference) -> int:
	var overloaded: OverloadedSelection = recipients as OverloadedSelection
	if overloaded == null:
		return divided_share(recipient)
	# Engine ADR 0115's addendum, the user's ruling: overloaded, each one it finds gets all
	# of it, as though it were the only target chosen.
	var index: int = overloaded.overloaded_index
	return overloaded_amounts[index] if index < overloaded_amounts.size() else 0


## The share of what is divided among the targets that [param target] was given as the spell
## or ability was cast (engine ADR 0115), or 0 if it is not one of them.
func divided_share(target: MmReference) -> int:
	for place: int in mini(targets.size(), divided_shares.size()):
		if targets[place] != null and targets[place].equals(target):
			return divided_shares[place]
	return 0


## What overloaded requirement [param overloaded_index] found as the spell began to resolve,
## in order, whether or not each is still where it was.
func overloaded_of(overloaded_index: int) -> Array[MmReference]:
	if overloaded_index >= overloaded_counts.size():
		return []
	var first: int = 0
	for earlier: int in overloaded_index:
		first += overloaded_counts[earlier]
	return overloaded.slice(first, first + overloaded_counts[overloaded_index])


## This context with [param found] as what its overloaded requirements found, [param counts]
## of them each, a new context as with_choice() makes.
func with_overloaded(found: Array[MmReference], counts: Array[int]) -> MmEffectContext:
	var copy: MmEffectContext = _copy()
	copy.overloaded = found.duplicate()
	copy.overloaded_counts = counts.duplicate()
	return copy


## This context with [param chosen] as choice [param index]. A context is never changed
## once made, so a resolving spell or ability takes a new one for each choice.
func with_choice(index: int, chosen: MmReference) -> MmEffectContext:
	var chosen_ones: Array[MmReference] = []
	if chosen != null:
		chosen_ones.append(chosen)
	return with_choices(index, chosen_ones)


## This context with [param chosen] as choice [param index], an "up to" choice of several
## (engine ADR 0014's sixth addendum), a new context as with_choice() makes.
func with_choices(index: int, chosen: Array[MmReference]) -> MmEffectContext:
	var copy: MmEffectContext = _copy()
	copy.choices[index] = chosen.duplicate()
	return copy


## This context remembering [param ids] as "them" too, a new context as with_choice() makes.
func with_moved(ids: Array[int]) -> MmEffectContext:
	var copy: MmEffectContext = _copy()
	copy.moved_ids.append_array(ids)
	return copy


## This context remembering [param ids] as sacrificed too (engine ADR 0098), a new context
## as with_choice() makes.
func with_sacrificed(ids: Array[int]) -> MmEffectContext:
	var copy: MmEffectContext = _copy()
	copy.sacrificed_ids.append_array(ids)
	return copy


## This context remembering [param ids] as attached by this spell or ability too (engine ADR
## 0088's eighth addendum), a new context as with_choice() makes.
func with_attached(ids: Array[int]) -> MmEffectContext:
	var copy: MmEffectContext = _copy()
	copy.attached_ids.append_array(ids)
	return copy


## This context with [param is_yes] as the answer to its latest "you may" (YouDidCondition),
## a new context as with_choice() makes.
func with_answered_yes(is_yes: bool) -> MmEffectContext:
	var copy: MmEffectContext = _copy()
	copy.answered_yes = is_yes
	return copy


## This context with [param is_paid] as whether its latest "unless [a player] pays" was paid
## (TheyDidCondition), a new context as with_choice() makes.
func with_unless_cost_paid(is_paid: bool) -> MmEffectContext:
	var copy: MmEffectContext = _copy()
	copy.unless_cost_paid = is_paid
	return copy


## This context with [param x] as the X paid (ADR 0061), a new context as with_choice()
## makes.
func with_paid_x(x: int) -> MmEffectContext:
	var copy: MmEffectContext = _copy()
	copy.paid_x = x
	return copy


## This context with [param type], an MmMana.Type or MmMana.NO_TYPE, as the color chosen
## for mana of any color (ADR 0072), a new context as with_choice() makes.
func with_chosen_mana_type(type: int) -> MmEffectContext:
	var copy: MmEffectContext = _copy()
	copy.chosen_mana_type = type
	return copy


## This context with [param color], an MmCardTypes.CardColor, as the color chosen (engine
## ADR 0119), a new context as with_choice() makes.
func with_chosen_color(color: int) -> MmEffectContext:
	var copy: MmEffectContext = _copy()
	copy.chosen_color = color
	return copy


## This context with [param parity], a ChooseOddOrEvenDecision.Choice, as odd or even chosen
## (engine ADR 0119), a new context as with_choice() makes.
func with_chosen_parity(parity: int) -> MmEffectContext:
	var copy: MmEffectContext = _copy()
	copy.chosen_parity = parity
	return copy


## This context with its effects' target requirements beginning at the spell's requirement
## [param first] (engine ADR 0046's addendum), a new context as with_choice() makes.
func with_first_requirement(first: int) -> MmEffectContext:
	var copy: MmEffectContext = _copy()
	copy.first_requirement = first
	return copy


## A new context holding everything this one does.
func _copy() -> MmEffectContext:
	var copy: MmEffectContext = MmEffectContext.new(controller_id, source_object_id, targets,
		triggering_player_id, triggering_object_id)
	copy.own_object_id = own_object_id
	copy.target_counts = target_counts.duplicate()
	copy.choices = choices.duplicate()
	copy.paid_x = paid_x
	copy.chosen_mana_type = chosen_mana_type
	copy.moved_ids = moved_ids.duplicate()
	copy.sacrificed_ids = sacrificed_ids.duplicate()
	copy.attached_ids = attached_ids.duplicate()
	copy.answered_yes = answered_yes
	copy.unless_cost_paid = unless_cost_paid
	copy.divided_shares = divided_shares.duplicate()
	copy.overloaded_amounts = overloaded_amounts.duplicate()
	copy.overloaded = overloaded.duplicate()
	copy.overloaded_counts = overloaded_counts.duplicate()
	copy.chosen_color = chosen_color
	copy.chosen_parity = chosen_parity
	copy.first_requirement = first_requirement
	return copy
