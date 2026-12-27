class_name StackItem
extends RefCounted
## What the Stack Window says about one spell or ability (A338, A341), worked out from the
## Player View: an ability leads with what it does and a spell with its name, then comes
## who controls it and what it targets. Also what hovering its entry marks on the board.

const NONE: int = 0
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID

var id: int = NONE
var first_line: String = ""
var second_line: String = ""
## Everything about it in full, for the Info Panel while its entry is hovered (A342).
var full_text: String = ""
## The permanents and players it targets, and the spells on the stack it targets.
var target_object_ids: Array[int] = []
var target_player_ids: Array[int] = []
var target_stack_ids: Array[int] = []
## For a spell or ability that divides among its targets (engine ADR 0115): each target
## permanent's share, by its ID, each target player's, by player ID, kept apart since a
## player's ID may be a Game Object's too (its third addendum), and whether damage is
## divided rather than counters.
var target_shares: Dictionary[int, int] = {}
var player_shares: Dictionary[int, int] = {}
var divides_damage: bool = false
## For an ability: the permanent or Emblem it came from, or NONE once that has gone.
var source_object_id: int = NONE


## What to say about [param seen], which [param view] shows on the stack, calling each
## player what [param names] does; without it they go by their parts.
static func of(seen: MmObjectView, view: MmPlayerView, names: PlayerNames = null) -> StackItem:
	var called: PlayerNames = names if names != null else PlayerNames.new()
	var item: StackItem = StackItem.new()
	item.id = seen.id
	if seen.ability != null:
		var source_name: String = name_of(seen)
		var source: MmObjectView = _find(seen.source_object_id, view.battlefield + view.command)
		if source != null:
			item.source_object_id = source.id
		# ADR 0046: a modal triggered ability does only what its chosen mode does.
		item.first_line = AbilityText.effect_of(seen.ability, noun_of(seen, view), seen.chosen_mode)
		item.full_text = "%s ability — %s" % [_possessive(source_name), item.first_line]
	else:
		item.first_line = seen.name
		var rules: String = AbilityText.of_card(seen.abilities, seen.card_types, seen.supertypes, seen.name)
		var spell: SpellAbility = spell_of(seen)
		if spell != null and spell.is_modal() and seen.chosen_mode != SpellAbility.NO_MODE:
			# ADR 0046: a modal spell on the stack does only what its chosen modes do, each on
			# a line of its own (its addendum).
			rules = _chosen_modes_text(spell, seen)
		item.full_text = seen.name if rules == "" else "%s — %s" % [seen.name, rules.replace("\n", " · ")]
		if seen.cast_with_flashback:
			# CR 702.34a, game ADR 0049: both players see it, and where it will go.
			item.first_line += " (flashback)"
			item.full_text += " · Cast with flashback: exiled as it leaves the stack."
		if seen.cast_from_library:
			# Game ADR 0055: both players see where it came from.
			item.first_line += " (top of library)"
		if seen.is_copy:
			# Engine ADR 0083: both players see it is a copy (CR 707.10), and that a copy of a
			# permanent spell becomes a token (CR 608.3f).
			item.first_line += " (copy)"
			item.full_text += " · A copy: it was not cast"
			item.full_text += ", and becomes a token as it resolves." if _is_permanent(seen) else "."

		if seen.is_adventure_spell and seen.adventurer != null:
			# Engine ADR 0078, game ADR 0079: both players see it, and what it leaves behind.
			item.first_line += " (Adventure)"
			item.full_text += " · Cast as an Adventure: exiled as it resolves, and %s may then be cast from exile." \
				% seen.adventurer.name
	item.second_line = called.of(seen.controller_id)
	var target_names: PackedStringArray = []
	for place: int in seen.targets.size():
		var target: MmReference = seen.targets[place]
		if target == null:
			continue
		if place < seen.divided_shares.size() and seen.divided_shares[place] > 0:
			if target.is_object():
				item.target_shares[target.id] = seen.divided_shares[place]
			else:
				item.player_shares[target.id] = seen.divided_shares[place]
		if target.is_player():
			item.target_player_ids.append(target.id)
			target_names.append(called.of(target.id))
			continue
		var on_stack: MmObjectView = _find(target.id, view.stack)
		var permanent: MmObjectView = _find(target.id, view.battlefield)
		if on_stack != null:
			item.target_stack_ids.append(target.id)
			target_names.append(on_stack.name)
		elif permanent != null:
			item.target_object_ids.append(target.id)
			target_names.append(permanent.name)
		else:
			# A card in a graveyard: named, with nothing on the board to mark.
			for player_id: int in view.graveyards:
				var card: MmObjectView = _find(target.id, view.graveyards[player_id])
				if card != null:
					target_names.append(card.name)
	if not target_names.is_empty():
		item.second_line += " → " + ", ".join(target_names)
	item.divides_damage = _divides_damage(seen)
	return item


## The words of the modes chosen for [param seen], a modal spell, in printed order, each
## on a line of its own (engine ADR 0046's addendum).
static func _chosen_modes_text(spell: SpellAbility, seen: MmObjectView) -> String:
	var texts: PackedStringArray = []
	for mode: int in _chosen_modes_of(seen):
		texts.append(AbilityText.mode_text(spell, mode, seen.name))
	return "\n".join(texts)


## The modes chosen for [param seen], in printed order: one, or each of a spell that may
## choose more than one (engine ADR 0046's addendum).
static func _chosen_modes_of(seen: MmObjectView) -> Array[int]:
	var modes: Array[int] = seen.chosen_modes.duplicate()
	if modes.is_empty():
		modes.append(seen.chosen_mode)
	return modes


## Whether [param seen] divides damage among its targets, rather than counters.
static func _divides_damage(seen: MmObjectView) -> bool:
	var effects: Array[MmEffect] = []
	if seen.ability is ActivatedAbility:
		effects = (seen.ability as ActivatedAbility).effects
	var spell: SpellAbility = spell_of(seen)
	if spell != null and spell.is_modal() and seen.chosen_mode != SpellAbility.NO_MODE:
		effects = []
		for mode: int in _chosen_modes_of(seen):
			effects.append_array(spell.modes[mode].effects)
	elif spell != null:
		effects = spell.effects
	for effect: MmEffect in effects:
		if effect is DealDamageEffect and (effect as DealDamageEffect).is_divided:
			return true
	return false


static func _find(object_id: int, among: Array) -> MmObjectView:
	for seen: MmObjectView in among:
		if seen.id == object_id:
			return seen
	return null


## Whether [param seen], a spell, is a permanent spell (CR 110.4a).
static func _is_permanent(seen: MmObjectView) -> bool:
	for card_type: MmCardTypes.CardType in MmCharacteristics.PERMANENT_TYPES:
		if seen.card_types.has(card_type):
			return true
	return false


static func _possessive(owner: String) -> String:
	return owner + ("'" if owner.ends_with("s") else "'s")


## What [param seen], a spell or ability on the stack, calls itself in its rules text: a
## spell its name, and an ability what its source calls itself ("this enchantment").
static func noun_of(seen: MmObjectView, view: MmPlayerView) -> String:
	if seen.ability == null:
		return seen.name
	var source: MmObjectView = _find(seen.source_object_id, view.battlefield + view.command)
	if source != null:
		# An Emblem has no card type to name itself by (ADR 0036).
		return CardLook.noun_of(CardLook.Kind.EMBLEM) if _find(seen.source_object_id, view.command) != null \
			else AbilityText.self_noun(source.card_types, source.name, source.abilities)
	if seen.source_potion_index != MmGameObject.NOT_A_POTION:
		# Its Potion was used up to pay for it, so nothing is left to find.
		return CardLook.noun_of(CardLook.Kind.POTION)
	return name_of(seen)


## The name of [param seen], a spell or ability on the stack: a spell's own, and an
## ability's source's, since the engine calls it "<its source's name> ability".
static func name_of(seen: MmObjectView) -> String:
	return seen.name.trim_suffix(" ability") if seen.ability != null else seen.name


## The ability of [param seen] that has modes: a modal spell's spell ability or a modal
## triggered ability (ADR 0046), or null when it has none.
static func modal_of(seen: MmObjectView) -> MmAbility:
	if seen.ability != null:
		return seen.ability if not seen.ability.modes_or_none().is_empty() else null
	var spell: SpellAbility = spell_of(seen)
	return spell if spell != null and spell.is_modal() else null


## The spell ability of [param seen], or null.
static func spell_of(seen: MmObjectView) -> SpellAbility:
	for ability: MmAbility in seen.abilities:
		if ability is SpellAbility:
			return ability as SpellAbility
	return null
