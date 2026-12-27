class_name AiTiming
extends RefCounted
## Timing Tags (glossary "Timing Tag"): when a spell or ability is worth considering,
## derived from what its effects do and never authored (ADR 0002, A164). A tag decides
## when to look at a play, not whether it is good; simulation decides that.

enum Tag {
	## Considered whenever it may legally be played.
	NONE,
	## Only "until end of turn" changes, prevention or regeneration: worth something only
	## in a fight, so considered once blockers are declared or in response to a spell.
	COMBAT_TRICK,
	## Only grants abilities until end of turn, such as flying: it can change who may block
	## whom, so it is considered from the declare attackers step, and in response to a spell.
	EVASION,
	## Deals damage, fights, destroys, exiles, shuffles into a library or puts -1/-1 counters:
	## considered in its controller's main phases, once blockers are declared, in response to a
	## spell, and in the other player's end step.
	REMOVAL,
	## Counters a spell or an ability, or returns a target spell to its owner's hand
	## (returns_a_spell()): considered only with the other player's spell or ability on top
	## of the stack, never to counter its own.
	COUNTER,
	## Only draws cards or searches for them into its owner's hand, from an activated ability
	## not restricted to sorcery timing, such as cycling, basic landcycling (ADR 0059) or
	## Jodah's Codex's "{5}, {T}: Draw a card": worth the mana left over, so considered only
	## in the other player's end step, when that mana would go unused, and in response to the
	## other player's spell or ability. An ability whose cost exerts its creature (CR 701.43),
	## such as Pride Sovereign's, and which is otherwise NONE, is considered then too: its
	## creature was free to block first, and it skips the same untap step either way.
	SPARE_MANA,
	## A permanent spell whose own "enters" ability works only if its controller attacked
	## this turn, as Mardu Skullhunter's raid does (engine ADR 0095's addendum), or only if
	## an opponent lost life this turn, as Bat Whisperer's does (engine ADR 0082's second
	## addendum): considered only in its controller's postcombat main phase, once any attack
	## has been made.
	AFTER_ATTACKING,
	## Unearth (CR 702.84a, engine ADR 0094's second addendum): its creature returns with
	## haste and is exiled at the next end step, so it is worth its mana only while it can
	## still attack: considered only in its controller's precombat main phase.
	BEFORE_ATTACKING,
}

const COMBAT_STEPS: Array[MmTurn.Step] = [
	MmTurn.Step.BEGINNING_OF_COMBAT, MmTurn.Step.DECLARE_ATTACKERS,
	MmTurn.Step.DECLARE_BLOCKERS, MmTurn.Step.COMBAT_DAMAGE,
]


## [param effects] with each "you may" (MayEffect), "you may pay {X}" (MayPayXEffect,
## ADR 0061), "you may [cost]" (MayPayEffect, ADR 0076) and "if [condition]" (IfEffect)
## replaced by the effect it offers, so a spell or ability is read as doing what it may do
## (CR 603.5). "[effect]. If [condition], [instead] instead." (InsteadEffect) is replaced by
## the one that would happen in [param state], for a [param context] read from the stack, and
## without a state by its plain effect, whose Timing Tag is the same on every card so far.
static func unwrapped(effects: Array[MmEffect], state: MmGameState = null, context: MmEffectContext = null) -> Array[MmEffect]:
	var found: Array[MmEffect] = []
	for effect: MmEffect in effects:
		var offered: MmEffect = effect
		while offered is MayEffect or offered is MayPayXEffect or offered is MayPayEffect or offered is IfEffect \
				or offered is InsteadEffect:
			if offered is IfEffect:
				offered = (offered as IfEffect).effect
			elif offered is InsteadEffect:
				var either: InsteadEffect = offered as InsteadEffect
				offered = either.effect if state == null else either.happening(state, context)
			elif offered is MayPayEffect:
				offered = (offered as MayPayEffect).effect
			else:
				offered = (offered as MayEffect).effect if offered is MayEffect else (offered as MayPayXEffect).effect
		found.append(offered)
	return found


## The tag of a spell or ability whose effects are [param effects].
static func tag_of_effects(wrapped: Array[MmEffect]) -> Tag:
	var effects: Array[MmEffect] = unwrapped(wrapped)
	if effects.is_empty():
		return Tag.NONE
	var is_trick: bool = true
	var is_evasion: bool = true
	for effect: MmEffect in effects:
		if effect is CounterEffect:
			return Tag.COUNTER
	for effect: MmEffect in effects:
		if effect is DealDamageEffect or effect is FightEffect or effect is DestroyEffect or effect is ExileEffect \
				or effect is ShuffleIntoLibraryEffect or _shrinks_for_good(effect) or _takes_control(effect):
			return Tag.REMOVAL
		var lasts_the_turn: bool = effect is CreateContinuousEffect \
			and (effect as CreateContinuousEffect).duration == CreateContinuousEffect.Duration.UNTIL_END_OF_TURN
		if not (lasts_the_turn or effect is PreventDamageEffect or effect is RegenerateEffect):
			is_trick = false
		if not (lasts_the_turn and (effect as CreateContinuousEffect).continuous is GainAbilitiesContinuousEffect):
			is_evasion = false
	if not is_trick:
		return Tag.NONE
	return Tag.EVASION if is_evasion else Tag.COMBAT_TRICK


## Whether any of [param effects] creates an effect that lasts until end of turn, as
## Defiant Strike's +1/+0 does beside its draw: worth something only while it lasts, so a
## play with one is judged once the Game Turn is over (ADR 0020's addendum of 2026-12-06).
static func lasts_the_turn(effects: Array[MmEffect]) -> bool:
	for effect: MmEffect in unwrapped(effects):
		var created: CreateContinuousEffect = effect as CreateContinuousEffect
		if created != null and created.duration == CreateContinuousEffect.Duration.UNTIL_END_OF_TURN:
			return true
	return false


## Whether [param effects] harm what they reach, so they are aimed at the other player's
## permanents: removal, a counter, or a tap, which keeps a creature from blocking or
## attacking. So is taking power or toughness away from the target of requirement
## [param target_index], or of any with -1, as Grasp of Darkness does, and making the player it
## targets sacrifice, as Chainer's Edict does. Those and a tap keep their tag: they are not
## removal. Returning a permanent to its owner's hand depends on whose it may be
## (returns_target()).
static func is_harmful(effects: Array[MmEffect], target_index: int = -1) -> bool:
	var tag: Tag = tag_of_effects(effects)
	if tag == Tag.REMOVAL or tag == Tag.COUNTER or taps(effects):
		return true
	if shrinks_target(effects, target_index):
		return true
	for effect: MmEffect in unwrapped(effects):
		var forced: SacrificeEffect = effect as SacrificeEffect
		if forced != null and _reaches_target(forced.players, target_index):
			return true
	return false


## Whether [param effects] only take power or toughness away (shrinks()) from the target of
## requirement [param target_index], or of any with -1.
static func shrinks_target(effects: Array[MmEffect], target_index: int = -1) -> bool:
	for effect: MmEffect in unwrapped(effects):
		var created: CreateContinuousEffect = effect as CreateContinuousEffect
		if created != null and shrinks(created.continuous) and _reaches_target(created.continuous.affected, target_index):
			return true
	return false


## Whether [param effects] return the target of requirement [param target_index], or of any
## with -1, to its owner's hand. A permanent returned is a loss for whoever controls it, and a
## card returned from a graveyard, as by Raise Dead, a gain, so what it is worth is read from
## what may be chosen (AiAgent._returns_a_permanent()).
static func returns_target(effects: Array[MmEffect], target_index: int = -1) -> bool:
	for effect: MmEffect in unwrapped(effects):
		var returning: ReturnToHandEffect = effect as ReturnToHandEffect
		if returning != null and _reaches_target(returning.selection, target_index):
			return true
	return false


## Whether [param selection] is the target chosen for requirement [param target_index], or
## for any with -1.
static func _reaches_target(selection: MmSelection, target_index: int) -> bool:
	var targeted: TargetSelection = selection as TargetSelection
	return targeted != null and (target_index == -1 or targeted.target_index == target_index)


## Whether [param continuous] only takes power or toughness away (layer 7c, CR 613.4c), as
## -4/-4 and -2/-0 do. +1/-1, as Desperate Measures gives, is a trade that may be for its
## controller's own creature.
static func shrinks(continuous: MmContinuousEffect) -> bool:
	var change: ModifyPowerToughnessContinuousEffect = continuous as ModifyPowerToughnessContinuousEffect
	if change == null:
		return false
	var power: int = _direction_of(change.power)
	var toughness: int = _direction_of(change.toughness)
	return mini(power, toughness) < 0 and maxi(power, toughness) <= 0


## Whether adding [param value] lowers a number (-1), leaves it as it is (0) or raises it (1).
## "-X", as in Black Sun's Twilight, is 0 minus a value (DifferenceValue).
static func _direction_of(value: MmValue) -> int:
	if value is ConstantValue:
		return signi((value as ConstantValue).value)
	var difference: DifferenceValue = value as DifferenceValue
	return -1 if difference != null and _direction_of(difference.minuend) <= 0 else 1


## Whether any of [param effects] taps: worth something only in a fight this turn or the
## next, so its targets are scored once the turn is over. "Can't block this turn"
## (CantBlockThisTurnEffect, CR 509.1a) is read as a tap: it keeps a creature out of this
## turn's combat, and is wasted on one already tapped. So is putting a stun counter
## (CR 122.1d, ADR 0107): it keeps a creature tapped, and is aimed at the other player's.
static func taps(effects: Array[MmEffect]) -> bool:
	for effect: MmEffect in unwrapped(effects):
		if effect is TapEffect or effect is CantBlockThisTurnEffect or _stuns(effect):
			return true
	return false


## Whether any of [param effects] untaps: worth something, as a tap is, only in a fight
## this turn or the next, so its targets are scored once the turn is over too. It helps what
## it reaches, so it is aimed at the Agent's own permanents.
static func untaps(effects: Array[MmEffect]) -> bool:
	for effect: MmEffect in unwrapped(effects):
		if effect is UntapEffect:
			return true
	return false


## Whether [param effect] puts stun counters.
static func _stuns(effect: MmEffect) -> bool:
	var put: PutCountersEffect = effect as PutCountersEffect
	return put != null and put.kind == MmCounter.Kind.STUN


## Whether [param effect] gains control of what it reaches (ADR 0109): it takes a creature
## from the other player, so it is aimed like removal.
static func _takes_control(effect: MmEffect) -> bool:
	var created: CreateContinuousEffect = effect as CreateContinuousEffect
	return created != null and created.continuous is ChangeControlContinuousEffect


## Whether [param effect] puts -1/-1 counters: harm that lasts, aimed like removal.
static func _shrinks_for_good(effect: MmEffect) -> bool:
	var put: PutCountersEffect = effect as PutCountersEffect
	return put != null and put.kind == MmCounter.Kind.MINUS_ONE_MINUS_ONE


## Whether [param tag] marks a play that lasts only until end of turn.
static func is_trick(tag: Tag) -> bool:
	return tag == Tag.COMBAT_TRICK or tag == Tag.EVASION


## The tag of a priority [param action], read from [param state].
static func tag_of_action(state: MmGameState, action: MmAction) -> Tag:
	var spell: SpellAbility = modal_spell_of_action(state, action)
	if spell != null:
		return tag_of_spell(spell)
	var returning: SpellAbility = spell_of_action(state, action)
	if returning != null and returns_a_spell(returning):
		return Tag.COUNTER
	var flashed: Tag = _tag_of_flash_permanent(state, action)
	if flashed != Tag.NONE:
		return flashed
	if _enters_after_attacking(state, action):
		return Tag.AFTER_ATTACKING
	var effects: Array[MmEffect] = effects_of_action(state, action)
	var activated: ActivatedAbility = activated_ability_of(state, action)
	if activated is UnearthAbility:
		return Tag.BEFORE_ATTACKING
	if activated != null and not activated.is_sorcery_speed \
			and (_only_draws_or_searches_into_the_hand(effects) or _only_returns_its_card_to_the_hand(activated)):
		return Tag.SPARE_MANA
	if activated is EquipAbility and not _at_sorcery_timing(state, state.object((action as ActivateAbilityAction).object_id).controller_id):
		# Equip offered at instant speed (InstantSpeedEquipAbility) is worth it in a fight:
		# moved after blockers are declared, or onto a creature a spell would kill.
		return Tag.COMBAT_TRICK
	var tag: Tag = tag_of_effects(effects)
	if tag == Tag.NONE and activated != null and not activated.is_sorcery_speed and _exerts(activated):
		return Tag.SPARE_MANA
	return tag


## For casting a permanent spell with flash: the tag of its own "enters" triggered
## abilities when that is removal or a trick, as Leyline Binding's exile is, so it is held
## for the moments those are; otherwise NONE, and it is cast as any permanent is (ADR 0065).
static func _tag_of_flash_permanent(state: MmGameState, action: MmAction) -> Tag:
	var cast: CastSpellAction = action as CastSpellAction
	if cast == null:
		return Tag.NONE
	var characteristics: MmCharacteristics = characteristics_of_cast(state, cast)
	if not characteristics.is_permanent() or not characteristics.has_ability(FlashAbility):
		return Tag.NONE
	var effects: Array[MmEffect] = []
	for ability: MmAbility in characteristics.abilities:
		var triggered: TriggeredAbility = ability as TriggeredAbility
		if triggered != null and _is_own_enters(triggered.trigger):
			effects.append_array(triggered.effects)
	var tag: Tag = tag_of_effects(effects)
	return tag if tag == Tag.REMOVAL or is_trick(tag) else Tag.NONE


## Whether [param action] casts a permanent spell with an "enters" triggered ability of its
## own that works only if its controller attacked this turn (raid), or only if an opponent
## lost life this turn, which an attack is the likeliest way to bring about.
static func _enters_after_attacking(state: MmGameState, action: MmAction) -> bool:
	var cast: CastSpellAction = action as CastSpellAction
	if cast == null:
		return false
	var characteristics: MmCharacteristics = characteristics_of_cast(state, cast)
	if not characteristics.is_permanent():
		return false
	for ability: MmAbility in characteristics.abilities:
		var triggered: TriggeredAbility = ability as TriggeredAbility
		if triggered != null and _is_own_enters(triggered.trigger) and _waits_for_an_attack(triggered.condition):
			return true
	return false


## Whether [param condition] is one an attack makes true: "if you attacked this turn", or
## "if an opponent lost life this turn".
static func _waits_for_an_attack(condition: MmCondition) -> bool:
	if condition is AttackedThisTurnCondition:
		return true
	var lost: LostLifeThisTurnCondition = condition as LostLifeThisTurnCondition
	return lost != null and lost.whose == MmTrigger.Whose.OPPONENT


## Whether [param trigger] is "when this enters": the source itself arriving on the
## battlefield.
static func _is_own_enters(trigger: MmTrigger) -> bool:
	var zone_change: ZoneChangeTrigger = trigger as ZoneChangeTrigger
	return zone_change != null and zone_change.destination == ZoneChangeTrigger.Zone.BATTLEFIELD \
		and zone_change.filter is IsSourceFilter


## Whether paying for [param ability] exerts its source (CR 701.43).
static func _exerts(ability: ActivatedAbility) -> bool:
	for cost: MmCost in ability.costs:
		if cost is ExertCost:
			return true
	return false


## Whether [param player_id] has sorcery timing (CR 307.1): their own main phase, with an
## empty stack.
static func _at_sorcery_timing(state: MmGameState, player_id: int) -> bool:
	var main_phase: bool = state.step == MmTurn.Step.PRECOMBAT_MAIN or state.step == MmTurn.Step.POSTCOMBAT_MAIN
	return state.active_player_id == player_id and main_phase and state.stack.is_empty()


## Whether [param effects] do nothing but draw cards or search for cards into the hand.
static func _only_draws_or_searches_into_the_hand(effects: Array[MmEffect]) -> bool:
	for effect: MmEffect in effects:
		var search: SearchLibraryEffect = effect as SearchLibraryEffect
		var searches_into_the_hand: bool = search != null and search.destination == MmZone.Kind.HAND
		if not (effect is DrawCardsEffect or searches_into_the_hand):
			return false
	return not effects.is_empty()


## Whether [param activated] works from the graveyard and only returns its own card to its
## owner's hand, as Sanitarium Skeleton's does (engine ADR 0094): a card back in hand for
## mana that would otherwise go unused, as cycling is.
static func _only_returns_its_card_to_the_hand(activated: ActivatedAbility) -> bool:
	if not activated.is_activated_from_graveyard or activated.effects.is_empty():
		return false
	for effect: MmEffect in activated.effects:
		var returning: ReturnToHandEffect = effect as ReturnToHandEffect
		if returning == null or not (returning.selection is SourceSelection):
			return false
	return true


## The tag of [param spell]. A modal spell's modes share their tag when they agree;
## otherwise it is considered whenever it may be cast (NONE), since some mode may be worth
## it at any time.
static func tag_of_spell(spell: SpellAbility) -> Tag:
	if not spell.is_modal():
		return Tag.COUNTER if returns_a_spell(spell) else tag_of_effects(spell.effects)
	var shared: Tag = tag_of_effects(spell.modes[0].effects)
	for mode: AbilityMode in spell.modes:
		if tag_of_effects(mode.effects) != shared:
			return Tag.NONE
	return shared


## The characteristics of what [param cast] casts: its card's, its Adventure's when it
## casts the card as one (CR 715.3b, engine ADR 0078), an Aura's when it casts the card
## bestowed (CR 702.103b, engine ADR 0089), or a spell with every "target" made "each" when
## it casts the card overloaded (CR 702.96a, engine ADR 0126).
static func characteristics_of_cast(state: MmGameState, cast: CastSpellAction) -> MmCharacteristics:
	if cast.is_bestowed:
		return BestowRules.as_bestowed(state, state.object(cast.object_id))
	if cast.is_overloaded:
		return OverloadRules.as_overloaded(state, state.object(cast.object_id))
	var characteristics: MmCharacteristics = state.characteristics_of(state.object(cast.object_id))
	return characteristics.adventure if cast.as_adventure and characteristics.adventure != null else characteristics


## Whether [param spell] returns a target spell to its owner's hand, as Spellscorn Coven's
## Take It Back does (engine ADR 0014's seventh addendum). That stops the spell as a counter
## does, though nothing is countered, so it is tagged COUNTER and aimed at the other player's.
static func returns_a_spell(spell: SpellAbility) -> bool:
	if spell.is_modal():
		return false
	for effect: MmEffect in unwrapped(spell.effects):
		var returning: ReturnToHandEffect = effect as ReturnToHandEffect
		if returning == null or not (returning.selection is TargetSelection):
			continue
		var index: int = (returning.selection as TargetSelection).target_index
		if index < spell.targets.size() and spell.targets[index].among == TargetRequirement.Among.SPELLS:
			return true
	return false


## The spell ability of the instant or sorcery [param action] casts, or null if it casts none.
static func spell_of_action(state: MmGameState, action: MmAction) -> SpellAbility:
	var cast: CastSpellAction = action as CastSpellAction
	if cast == null:
		return null
	for ability: MmAbility in characteristics_of_cast(state, cast).abilities:
		if ability is SpellAbility:
			return ability as SpellAbility
	return null


## The modal spell [param action] casts, or null if it casts none.
static func modal_spell_of_action(state: MmGameState, action: MmAction) -> SpellAbility:
	var cast: CastSpellAction = action as CastSpellAction
	if cast == null:
		return null
	for ability: MmAbility in characteristics_of_cast(state, cast).abilities:
		var spell: SpellAbility = ability as SpellAbility
		if spell != null and spell.is_modal():
			return spell
	return null


## What [param action] would do: a spell's effects (every mode's, for a modal spell), or an
## activated ability's, each "you may" read as what it offers. A permanent spell does
## nothing when it resolves but enter, so it has none.
static func effects_of_action(state: MmGameState, action: MmAction) -> Array[MmEffect]:
	var effects: Array[MmEffect] = []
	var cast: CastSpellAction = action as CastSpellAction
	if cast != null:
		var characteristics: MmCharacteristics = characteristics_of_cast(state, cast)
		if characteristics.is_permanent():
			return effects
		for ability: MmAbility in characteristics.abilities:
			var spell: SpellAbility = ability as SpellAbility
			if spell == null:
				continue
			effects.append_array(spell.effects)
			for mode: AbilityMode in spell.modes:
				effects.append_array(mode.effects)
		return unwrapped(effects)
	var activated: ActivatedAbility = activated_ability_of(state, action)
	if activated != null:
		effects.append_array(activated.effects)
	return unwrapped(effects)


## Whether [param effects] do nothing but add mana, and there is at least one.
static func only_adds_mana(effects: Array[MmEffect]) -> bool:
	for effect: MmEffect in effects:
		if not effect is AddManaEffect:
			return false
	return not effects.is_empty()


## The ability [param action] activates, or null if it activates none.
static func activated_ability_of(state: MmGameState, action: MmAction) -> ActivatedAbility:
	var activate: ActivateAbilityAction = action as ActivateAbilityAction
	if activate == null:
		return null
	var abilities: Array[MmAbility] = state.characteristics_of(state.object(activate.object_id)).abilities
	return abilities[activate.ability_index] as ActivatedAbility


## Whether [param tag] is worth considering for [param player_id] now.
static func is_in_window(state: MmGameState, player_id: int, tag: Tag) -> bool:
	if tag == Tag.NONE:
		return true
	if _opposing_object_on_top(state, player_id):
		return true
	if tag == Tag.COUNTER:
		return false
	if tag == Tag.SPARE_MANA:
		return state.active_player_id != player_id and state.step == MmTurn.Step.END
	if tag == Tag.AFTER_ATTACKING:
		return state.active_player_id == player_id and state.step == MmTurn.Step.POSTCOMBAT_MAIN
	if tag == Tag.BEFORE_ATTACKING:
		return state.active_player_id == player_id and state.step == MmTurn.Step.PRECOMBAT_MAIN
	if state.step == MmTurn.Step.DECLARE_BLOCKERS:
		return true
	if tag == Tag.EVASION:
		return state.step == MmTurn.Step.DECLARE_ATTACKERS
	if tag == Tag.REMOVAL:
		var my_turn: bool = state.active_player_id == player_id
		var main_phase: bool = state.step == MmTurn.Step.PRECOMBAT_MAIN or state.step == MmTurn.Step.POSTCOMBAT_MAIN
		return (my_turn and main_phase and state.stack.is_empty()) or (not my_turn and state.step == MmTurn.Step.END)
	return false


## Whether [param action] would put an ability on top of its own earlier activation: the
## same ability of the same permanent is the top object of the stack. Letting the first one
## resolve loses nothing, and one answer to the permanent then wastes only one activation.
## (Later: an ability whose first resolution would kill its own source wants to be stacked.)
static func is_on_top_of_itself(state: MmGameState, action: MmAction) -> bool:
	var activate: ActivateAbilityAction = action as ActivateAbilityAction
	if activate == null or state.stack.is_empty():
		return false
	var top: MmGameObject = state.stack.objects().back()
	return top.ability != null and top.source_object_id == activate.object_id \
		and top.ability == activated_ability_of(state, action)


static func _opposing_object_on_top(state: MmGameState, player_id: int) -> bool:
	# The top of the stack is the last object in the zone.
	return not state.stack.is_empty() and (state.stack.objects().back() as MmGameObject).controller_id != player_id
