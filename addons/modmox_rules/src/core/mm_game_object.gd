class_name MmGameObject
extends RefCounted
## An object inside an encounter: a card in a zone, a spell or ability on the stack, or a
## token (CR 111), which is not a card and has no Card Identity. A card that changes zones becomes a new Game Object with a new
## [member id] (ADR 0008, CR 400.7). An ability on the stack is a Game Object that is not a
## card (CR 113.7a): it has no definition and no Card Identity.

## Card Identity of an object that is not a card, such as an ability on the stack.
const NO_CARD: int = -1
## The potion_index of anything that is not a Potion.
const NOT_A_POTION: int = -1
## The source_ability_index of anything that is not an ability on the stack.
const NO_ABILITY: int = -1
## [member cast_from_zone_kind] of anything that was never cast.
const NOT_CAST: int = -1
## The last Game Turn of a card in exile that may be played until the end of its player's
## next turn, before that turn has begun: no Game Turn comes after it, and the turn fixes it
## to its own Game Turn as it begins, an extra turn or not (engine ADR 0100's addendum).
const THROUGH_NEXT_TURN: int = 1 << 30

## This object's identity. Every stored, logged or answered reference uses it.
var id: int
## When it entered its zone, which is its ID (CR 613.7d), or for an Aura or Equipment when it
## last became attached (CR 613.7e). Its static abilities' effects have it (CR 613.7a), so
## within a layer they apply after everything older (engine ADR 0018's addendum on attaching).
var timestamp: int
## The physical card's identity, which survives zone changes. Used only to relate the
## object back to its Run Card for presentation and rewards; rules code never uses it.
var card_id: int
var owner_id: int
## Starts as the owner (CR 110.2), or as the player it entered the battlefield under.
## Control-changing effects change it in layer 2, and ControlRules keeps it up to date with a
## ControlChangedEvent (ADR 0109).
var controller_id: int
## The player a permanent entered the battlefield under, who controls it while no control
## effect says otherwise (CR 110.2): its owner, unless an effect put it there "under your
## control".
var default_controller_id: int
## Meaningful for permanents (CR 110.5). A new object always starts untapped.
var is_tapped: bool = false
## Damage marked on this permanent (CR 120.3e), until the cleanup step removes it.
var damage_marked: int = 0
## How many counters of each kind are on this permanent (CR 122). A kind it has none of is
## not listed.
var counters: Dictionary[MmCounter.Kind, int] = {}
## CR 704.5h: dealt damage by a source with deathtouch since state-based actions were last
## checked, so it is destroyed at the next check. Cleared when it regenerates, or by that
## check when it can't be destroyed.
var was_dealt_deathtouch_damage: bool = false
## The Game Turn in which this permanent's current controller began controlling it. With
## each player's latest_turn_game_turn it tells summoning sickness (CR 302.6).
var controlled_since_game_turn: int = 0
## The flattened definition, or null for an ability on the stack. Rules code reads
## characteristics through MmGameState.characteristics_of(), never from here (ADR 0009).
var definition: MmCardDefinition
## For a spell or ability on the stack: the chosen targets of its target requirements, in
## order, a place for each target a requirement may choose, so "up to two target creatures"
## takes two (ADR 0014). An entry is null until that target is chosen, and stays null for
## one an "up to" requirement left unchosen.
var targets: Array[MmReference] = []
## For a modal spell or modal triggered ability on the stack: the chosen mode (CR 700.2),
## an index into its spell ability's or triggered ability's modes. SpellAbility.NO_MODE for
## anything else, or until it is chosen.
var chosen_mode: int = SpellAbility.NO_MODE
## Every mode chosen, in printed order (CR 608.2c): [[member chosen_mode]] alone for one, and
## more for a spell that may choose more than one, as "Choose one or both —" (engine ADR
## 0046's addendum). Empty with no mode chosen.
var chosen_modes: Array[int] = []
## For a spell on the stack with {X} in its mana cost: the X chosen as it was cast (CR 107.3a,
## ADR 0076). 0 for anything else.
var chosen_x: int = 0
## For a spell or ability on the stack that divides an amount among its targets: each
## target's share, in the place of that target in [member targets] (CR 601.2d, engine
## ADR 0115), 0 in every other place. Empty for anything else.
var divided_shares: Array[int] = []
## For an overloaded spell on the stack: for each overloaded requirement that would have
## divided among its targets, the whole it would have divided, read as it was cast, which each
## object it finds gets all of (engine ADR 0115's addendum); 0 for one that divides nothing.
## Empty for anything else.
var overloaded_amounts: Array[int] = []
## For a spell or ability on the stack: the permanents sacrificed to pay its cost, by the IDs
## they had on the battlefield, so "the sacrificed creature" finds them as they last existed
## (CR 608.2h, engine ADR 0098). Empty for anything else.
var sacrificed_object_ids: Array[int] = []
## For a spell or ability on the stack: the excess damage (CR 120.10) its own effects have
## dealt so far as it resolves, for "if excess damage was dealt this way"
## (ExcessDamageDealtThisWayCondition, engine ADR 0128). 0 for anything else.
var excess_damage_dealt: int = 0
## For a delayed triggered ability on the stack: what the ability that created it
## remembered, so "it" (MovedCardsSelection) finds that token (engine ADR 0103). Empty for
## anything else.
var moved_object_ids: Array[int] = []
## For a reflexive triggered ability on the stack: the X paid for the "you may pay {X}" that
## held it, so its "X" (PaidXValue) reads what was paid (engine ADR 0088's fifth addendum).
## MmEffectContext.NONE_PAID for anything else.
var paid_x: int = MmEffectContext.NONE_PAID
## For a spell on the stack: cast from a graveyard for its flashback cost, so it is exiled
## instead of going anywhere else as it leaves the stack (CR 702.34a).
var cast_with_flashback: bool = false
## For a spell on the stack: cast paying its optional additional cost, "you may [costs]" or
## kicker, so it was kicked (CR 702.33d, engine ADR 0086's third addendum).
var paid_optional_additional_cost: bool = false
## For a spell on the stack: cast by an effect that exiles it if it would be put into its
## owner's graveyard, as Goblin Dark-Dwellers' does (engine ADR 0104). Unlike flashback's,
## it changes only a move to the graveyard.
var exiled_instead_of_graveyard: bool = false
## For a spell on the stack: an Adventurer card cast as its Adventure (CR 715.3), so it has
## only its Adventure's characteristics and, if it resolves, is exiled on an adventure.
var is_adventure_spell: bool = false
## For a card in exile: exiled on an adventure as its Adventure resolved (CR 715.3d), so its
## owner may cast it as the creature while it stays there (engine ADR 0078).
var is_on_adventure: bool = false
## For a spell cast bestowed, or the Aura it resolves into (CR 702.103b, engine ADR 0089):
## an Aura enchantment with enchant creature that is no creature, until it ceases to be
## bestowed, which it does once it becomes unattached (CR 702.103f).
var is_bestowed: bool = false
## For a spell on the stack: cast for its overload cost, or a copy of one (CR 702.96a,
## 707.10, engine ADR 0126), so its characteristics have every "target" made "each"
## (MmGameState.overloaded_of()). Once it leaves the stack it is a new object (ADR 0008).
var is_overloaded: bool = false
## For a spell on the stack: cast from the top of its owner's library with a
## CastFromTopOfLibraryAbility's permission (ADR 0054). Both players see it.
var cast_from_library: bool = false
## For a spell on the stack: the MmZone.Kind it was moved to the stack from as it was cast
## (CR 601.2a), as "If this spell was cast from a graveyard" asks (CastFromZoneCondition);
## NOT_CAST for a copy of a spell (CR 707.10) and anything else.
var cast_from_zone_kind: int = NOT_CAST
## For a permanent that a spell its controller cast became as it resolved (CR 608.3): the ID
## that spell had on the stack, by which the game state keeps it among the spells cast this
## turn (MmGameState.cast_spell_of()), so "if it was the second spell you cast this turn"
## reads how it was cast (engine ADR 0083's fifth addendum). 0 for a permanent that was never
## cast, the token a copy of a spell becomes among them (CR 707.10), and for anything else.
## Like everything else, the permanent forgets it once it leaves (ADR 0008).
var cast_spell_object_id: int = 0
## For a spell cast from the top of a library: true from the moment it is put on the stack
## until it becomes cast (CR 601.2i), while its owner does not yet see the new top card.
var is_being_cast_from_library: bool = false
## For an ability on the stack: the ability, the object it came from, and that object's
## name when it was activated (the source may have left the battlefield since).
var ability: MmAbility = null
var source_object_id: int = 0
var source_name: String = ""
## For an ability on the stack: its place among its source's abilities as it was put on the
## stack, so "this ability" is known after the source has left (ADR 0056); NO_ABILITY for
## anything else.
var source_ability_index: int = NO_ABILITY
## For an ability on the stack: its source's Card Identity, so the GUI can find the card
## even after it changed zones; NO_CARD for an Emblem's ability.
var source_card_id: int = NO_CARD
## For an ability on the stack whose source is a Potion: that Potion's potion_index, since
## the Potion itself is gone once its cost is paid (ADR 0036). NOT_A_POTION otherwise.
var source_potion_index: int = NOT_A_POTION
## For a triggered ability on the stack: what its event was about ("that player", "that
## creature"); MmGameState.NO_PLAYER and 0 when nothing.
var triggering_player_id: int = -1
var triggering_object_id: int = 0
## Set once this object has left the battlefield: its characteristics as it last existed
## there (CR 608.2h). The object never changes after that.
var last_known_characteristics: MmCharacteristics = null
## Set as it leaves the battlefield or a graveyard: the batch it left in, so what left with
## it can be told from what left before, as "modified" asks of the Auras that were on a
## creature that died (CR 603.10a, engine ADR 0102).
var departed_in_batch: int = 0
## For a card in a library: the players who know which card this is, in the order they
## learned it. Empty anywhere else, where the zone itself says who may see a card.
var known_to_player_ids: Array[int] = []
## For a Potion (ADR 0036): its place in its owner's list of Potions in the Encounter Setup,
## which is how the game knows which Item it was. NOT_A_POTION for anything else.
var potion_index: int = NOT_A_POTION
## The once-each-game abilities of this object that have been activated (Spent), by their
## place among its abilities, in the order they were activated (CR 602.5b).
var spent_ability_indexes: Array[int] = []
## The once-each-turn cast permissions of this object that have been used, by their place
## among its abilities: the Game Turn each was last used in, and the name of the spell it
## cast, for presentation (ADR 0054). A permission is Spent while its Game Turn is the
## current one, so nothing has to clear it as a turn begins.
var permission_used_game_turn: Dictionary[int, int] = {}
var permission_used_spell_name: Dictionary[int, String] = {}
## The once-each-turn triggered abilities of this object that have triggered, by their
## place among its abilities: the Game Turn each last triggered in (ADR 0054's addendum),
## or, for one whose "you may" is done only once each turn, was done in (its second
## addendum). One is Spent while its Game Turn is the current one, as a permission is.
var triggered_game_turn: Dictionary[int, int] = {}
## The once-each-turn activated abilities of this object that have been activated, by their
## place among its abilities: the Game Turn each was last activated in (CR 602.5b, ADR
## 0036's addendum). One is Spent while its Game Turn is the current one.
var activated_game_turn: Dictionary[int, int] = {}
## The players who have made this object the target of a spell or ability they control, by
## player ID: the Game Turn each last did, for "becomes the target of a spell or ability you
## control for the first time each turn" (engine ADR 0062's addendum). Its first time has
## passed for a player while their Game Turn is the current one, so nothing has to clear it
## as a turn begins.
var targeted_game_turn: Dictionary[int, int] = {}
## For a card in exile: the object whose ability exiled it, so that object's linked ability
## can find "the exiled card" (CR 607.2a); 0 for anything else. The object that exiled it
## may have left the battlefield since, and is then known only by this ID.
var exiled_with_object_id: int = 0
## For a card in exile: true when it was exiled "until [that object] leaves the
## battlefield" (CR 610.3, ADR 0065), so it comes back once that object has left.
var returns_when_exiler_leaves: bool = false
## For an object that has left its zone: the ID of the new object it became where it went
## (ADR 0008), so "return it" in a "dies" ability finds the card in the graveyard (engine
## ADR 0096); 0 while it has not moved.
var became_object_id: int = 0
## For a permanent attached to another, such as an Equipment (CR 301.5): the ID of the
## permanent it is attached to; 0 when it is attached to nothing. That permanent may have
## left the battlefield since, until state-based actions unattach this one (CR 704.5n).
var attached_to_object_id: int = 0
## Whether this is a token (CR 111.1): made by an effect from a Token Definition, which is
## its [member definition]. It is never a card, so its card_id is NO_CARD, and it ceases to
## exist once it is anywhere but the battlefield (CR 704.5d).
var is_token: bool = false
## Whether this is a copy of a spell (CR 707.10): a spell on the stack with no card, made by
## an effect from the copied spell's copiable values, which are its [member definition]. It
## was never cast. A copy of a permanent spell becomes a token as it resolves (CR 608.3f),
## and is a copy no longer; one anywhere else but the stack ceases to exist (CR 704.5e).
var is_copy: bool = false
## For a permanent with "As this enters, choose a creature type": the type chosen as it
## entered (CR 614.12, ADR 0052), or "". Public, like the permanent.
var chosen_creature_type: String = ""
## For an exerted permanent (CR 701.43): the player who exerted it, whose next untap step it
## won't untap in; MmGameState.NO_PLAYER for one not exerted. That untap step ends it, and a
## zone change leaves it behind with the old object (ADR 0008). Public, like the permanent.
var exerted_by_player_id: int = MmGameState.NO_PLAYER
## Whether it won't untap during its controller's next untap step (CR 502.3), as a
## DoesntUntapEffect says. That untap step ends it, and a zone change leaves it behind with
## the old object (ADR 0008). Public, like the permanent.
var skips_next_untap: bool = false
## The Game Turn it can't block in (CR 509.1a), as a CantBlockThisTurnEffect says, or 0. A
## later turn ends it by passing, and a zone change leaves it behind with the old object
## (ADR 0008). Public, like the permanent.
var cant_block_in_game_turn: int = 0
## For a card in exile: the player who may play it, as MayPlayExiledEffect says (engine ADR
## 0100), or MmGameState.NO_PLAYER; and the last Game Turn they may, which ends it, or
## THROUGH_NEXT_TURN until that player's next turn begins (engine ADR 0100's addendum). A
## zone change leaves it behind with the old object (ADR 0008). Public, like exile.
var playable_by_player_id: int = MmGameState.NO_PLAYER
var playable_through_game_turn: int = 0
## Weak, because the zone already holds this object strongly; a strong reference both ways
## is a cycle that reference counting never frees.
var _zone_ref: WeakRef = null


func _init(object_id: int, object_card_id: int, object_owner_id: int, object_definition: MmCardDefinition) -> void:
	id = object_id
	timestamp = object_id
	card_id = object_card_id
	owner_id = object_owner_id
	controller_id = object_owner_id
	default_controller_id = object_owner_id
	definition = object_definition


## Sorts [param objects] into ID order, the engine's defined order (conventions, hard rule
## 5), and returns the same Array.
static func sort_by_id(objects: Array[MmGameObject]) -> Array[MmGameObject]:
	objects.sort_custom(func(a: MmGameObject, b: MmGameObject) -> bool: return a.id < b.id)
	return objects


## A copy of this object, not yet in any zone.
func duplicate_object() -> MmGameObject:
	var copy: MmGameObject = MmGameObject.new(id, card_id, owner_id, definition)
	copy.timestamp = timestamp
	copy.controller_id = controller_id
	copy.default_controller_id = default_controller_id
	copy.is_tapped = is_tapped
	copy.damage_marked = damage_marked
	copy.counters = counters.duplicate()
	copy.was_dealt_deathtouch_damage = was_dealt_deathtouch_damage
	copy.controlled_since_game_turn = controlled_since_game_turn
	copy.targets = targets.duplicate()  # MmReferences never change, so sharing them is safe.
	copy.chosen_mode = chosen_mode
	copy.chosen_modes = chosen_modes.duplicate()
	copy.chosen_x = chosen_x
	copy.divided_shares = divided_shares.duplicate()
	copy.overloaded_amounts = overloaded_amounts.duplicate()
	copy.sacrificed_object_ids = sacrificed_object_ids.duplicate()
	copy.excess_damage_dealt = excess_damage_dealt
	copy.moved_object_ids = moved_object_ids.duplicate()
	copy.paid_x = paid_x
	copy.cast_with_flashback = cast_with_flashback
	copy.paid_optional_additional_cost = paid_optional_additional_cost
	copy.exiled_instead_of_graveyard = exiled_instead_of_graveyard
	copy.is_adventure_spell = is_adventure_spell
	copy.is_on_adventure = is_on_adventure
	copy.is_bestowed = is_bestowed
	copy.is_overloaded = is_overloaded
	copy.cast_from_library = cast_from_library
	copy.cast_from_zone_kind = cast_from_zone_kind
	copy.cast_spell_object_id = cast_spell_object_id
	copy.is_being_cast_from_library = is_being_cast_from_library
	copy.ability = ability
	copy.source_object_id = source_object_id
	copy.source_name = source_name
	copy.source_ability_index = source_ability_index
	copy.source_card_id = source_card_id
	copy.source_potion_index = source_potion_index
	copy.triggering_player_id = triggering_player_id
	copy.triggering_object_id = triggering_object_id
	copy.last_known_characteristics = last_known_characteristics  # Read-only, so shared.
	copy.departed_in_batch = departed_in_batch
	copy.known_to_player_ids = known_to_player_ids.duplicate()
	copy.potion_index = potion_index
	copy.spent_ability_indexes = spent_ability_indexes.duplicate()
	copy.permission_used_game_turn = permission_used_game_turn.duplicate()
	copy.permission_used_spell_name = permission_used_spell_name.duplicate()
	copy.triggered_game_turn = triggered_game_turn.duplicate()
	copy.activated_game_turn = activated_game_turn.duplicate()
	copy.targeted_game_turn = targeted_game_turn.duplicate()
	copy.exiled_with_object_id = exiled_with_object_id
	copy.became_object_id = became_object_id
	copy.returns_when_exiler_leaves = returns_when_exiler_leaves
	copy.attached_to_object_id = attached_to_object_id
	copy.is_token = is_token
	copy.is_copy = is_copy
	copy.chosen_creature_type = chosen_creature_type
	copy.exerted_by_player_id = exerted_by_player_id
	copy.skips_next_untap = skips_next_untap
	copy.cant_block_in_game_turn = cant_block_in_game_turn
	copy.playable_by_player_id = playable_by_player_id
	copy.playable_through_game_turn = playable_through_game_turn
	return copy


## Whether this object is a card: not an ability on the stack, a token, an Emblem or a
## Potion.
func is_card() -> bool:
	return card_id != NO_CARD


## Whether this object is a card or a copy of a spell: on the stack, a spell rather than an
## ability (CR 112.1, 707.10).
func is_card_or_copy() -> bool:
	return is_card() or is_copy


## Whether this object is a Potion (ADR 0036).
func is_potion() -> bool:
	return potion_index != NOT_A_POTION


## Whether the once-each-game ability at [param ability_index] has been activated.
func is_ability_spent(ability_index: int) -> bool:
	return spent_ability_indexes.has(ability_index)


## Whether the cast permission at [param ability_index] was used in [param game_turn].
func is_permission_used_in(ability_index: int, game_turn: int) -> bool:
	return permission_used_game_turn.get(ability_index, -1) == game_turn


## Whether the once-each-turn triggered ability at [param ability_index] triggered in
## [param game_turn].
func has_triggered_in(ability_index: int, game_turn: int) -> bool:
	return triggered_game_turn.get(ability_index, -1) == game_turn


## Whether the once-each-turn activated ability at [param ability_index] was activated in
## [param game_turn].
func has_activated_in(ability_index: int, game_turn: int) -> bool:
	return activated_game_turn.get(ability_index, -1) == game_turn


## Whether [param player_id] made this object the target of a spell or ability they control
## in [param game_turn].
func was_targeted_by_in(player_id: int, game_turn: int) -> bool:
	return targeted_game_turn.get(player_id, -1) == game_turn


## The zone holding this object, or null while it is between zones.
func zone() -> MmZone:
	return null if _zone_ref == null else _zone_ref.get_ref() as MmZone


## Whether [param player_id] knows which card this is while it is in a library.
func is_known_to(player_id: int) -> bool:
	return known_to_player_ids.has(player_id)


## How many counters of [param kind] are on this permanent.
func counters_of(kind: MmCounter.Kind) -> int:
	return counters.get(kind, 0)


## Zone-only: records which zone now holds this object (null when removed).
func attach_to_zone(holder: MmZone) -> void:
	_zone_ref = null if holder == null else weakref(holder)


## Event-only: makes this object a token (CR 111.1).
func become_token() -> void:
	is_token = true


## Event-only: makes this object a copy of a spell (CR 707.10).
func become_copy() -> void:
	is_copy = true


## Event-only: gives this copy of a spell the choices [param original] was cast with: its
## mode, its X, its targets and their division, whether its optional additional cost was paid,
## and whether it was overloaded (CR 707.10, engine ADR 0126).
## Later: whether it is an Adventure (CR 715.3), once a card can copy one (engine ADR 0078).
func record_copied_choices(original: MmGameObject) -> void:
	chosen_mode = original.chosen_mode
	chosen_modes = original.chosen_modes.duplicate()
	chosen_x = original.chosen_x
	divided_shares = original.divided_shares.duplicate()
	overloaded_amounts = original.overloaded_amounts.duplicate()
	paid_optional_additional_cost = original.paid_optional_additional_cost
	is_overloaded = original.is_overloaded
	targets = original.targets.duplicate()  # MmReferences never change, so sharing them is safe.


## Event-only: attaches this permanent to [param object_id], or to nothing for 0.
func attach_to(object_id: int) -> void:
	attached_to_object_id = object_id


## Event-only: this permanent receives [param new_timestamp], as an Aura or Equipment does
## each time it becomes attached (CR 613.7e).
func receive_timestamp(new_timestamp: int) -> void:
	timestamp = new_timestamp


## Event-only: taps or untaps this permanent.
func set_tapped(tapped: bool) -> void:
	is_tapped = tapped


## Event-only: exerts this permanent for [param player_id]'s next untap step.
func exert(player_id: int) -> void:
	exerted_by_player_id = player_id


## Event-only: the untap step this permanent was exerted for has come.
func end_exertion() -> void:
	exerted_by_player_id = MmGameState.NO_PLAYER


## Event-only: this permanent won't untap during its controller's next untap step.
func skip_next_untap() -> void:
	skips_next_untap = true


## Event-only: this permanent can't block in Game Turn [param game_turn] (CR 509.1a).
func forbid_blocking_in(game_turn: int) -> void:
	cant_block_in_game_turn = game_turn


## Event-only: [param player_id] may play this card in exile through Game Turn
## [param game_turn], or THROUGH_NEXT_TURN (engine ADR 0100 and its addendum).
func permit_playing(player_id: int, game_turn: int) -> void:
	playable_by_player_id = player_id
	playable_through_game_turn = game_turn


## Whether [param player_id] may play this card from exile in Game Turn [param game_turn]
## (engine ADR 0100). The caller checks that it is in exile.
func may_be_played_by(player_id: int, game_turn: int) -> bool:
	return playable_by_player_id == player_id and game_turn <= playable_through_game_turn


## Event-only: the untap step this permanent was to skip has come.
func end_skipping_untap() -> void:
	skips_next_untap = false


## Event-only: marks [param amount] more damage on this permanent.
func mark_damage(amount: int) -> void:
	damage_marked += amount


## Event-only: records damage from a source with deathtouch (CR 704.5h).
func mark_deathtouch_damage() -> void:
	was_dealt_deathtouch_damage = true


## Event-only: CR 704.5h asks only about deathtouch damage since the last check.
func clear_deathtouch_damage() -> void:
	was_dealt_deathtouch_damage = false


## Event-only: removes all damage marked on this permanent.
func remove_damage() -> void:
	damage_marked = 0


## Event-only: puts [param amount] more counters of [param kind] on this permanent.
func put_counters(kind: MmCounter.Kind, amount: int) -> void:
	counters[kind] = counters_of(kind) + amount


## Event-only: removes [param amount] counters of [param kind], or all of them if it has
## fewer.
func remove_counters(kind: MmCounter.Kind, amount: int) -> void:
	var left: int = counters_of(kind) - amount
	if left > 0:
		counters[kind] = left
	else:
		counters.erase(kind)


## Event-only: records that the current controller began controlling this permanent in
## [param game_turn].
func record_control_since(game_turn: int) -> void:
	controlled_since_game_turn = game_turn


## Event-only: this permanent enters the battlefield under [param player_id]'s control
## (CR 110.2).
func enter_under(player_id: int) -> void:
	default_controller_id = player_id
	controller_id = player_id


## Event-only: [param player_id] begins controlling this permanent in [param game_turn]
## (CR 302.6).
func change_controller(player_id: int, game_turn: int) -> void:
	controller_id = player_id
	controlled_since_game_turn = game_turn


## Event-only: freezes this object's last-known information as it leaves the battlefield, or
## as a Potion is used up (ADR 0036's addendum).
func freeze_last_known(characteristics: MmCharacteristics) -> void:
	last_known_characteristics = characteristics


## Event-only: records the new object [param object_id] this one became as it moved
## (ADR 0008, engine ADR 0096).
func record_became(object_id: int) -> void:
	became_object_id = object_id


## Event-only: marks a spell as cast as its Adventure (CR 715.3), as it is put on the stack.
func record_cast_as_adventure() -> void:
	is_adventure_spell = true


## Event-only: marks a spell cast bestowed, or the Aura it resolves into (CR 702.103b).
func record_bestowed() -> void:
	is_bestowed = true


## Event-only: marks a spell cast for its overload cost (CR 702.96a), as it is put on the
## stack.
func record_overloaded() -> void:
	is_overloaded = true


## Event-only: it ceases to be bestowed (CR 702.103e-f).
func end_bestowed() -> void:
	is_bestowed = false


## Event-only: marks a card exiled on an adventure (CR 715.3d), as it arrives in exile.
func record_on_adventure() -> void:
	is_on_adventure = true


## Event-only: marks a spell as cast with flashback (CR 702.34a), as it is put on the stack.
func record_cast_with_flashback() -> void:
	cast_with_flashback = true


## Event-only: marks a spell as cast paying its optional additional cost (CR 702.33d, engine
## ADR 0086's third addendum), as it is put on the stack.
func record_paid_optional_additional_cost() -> void:
	paid_optional_additional_cost = true


## Event-only: marks a spell as exiled if it would be put into its owner's graveyard (engine
## ADR 0104), as it is put on the stack.
func record_exiled_instead_of_graveyard() -> void:
	exiled_instead_of_graveyard = true


## Event-only: marks a spell as cast from the top of a library (ADR 0054), as it is put on
## the stack; it is being cast until finish_cast_from_library().
func record_cast_from_library() -> void:
	cast_from_library = true
	is_being_cast_from_library = true


## Event-only: records the zone this spell was moved to the stack from as it was cast
## (CR 601.2a).
func record_cast_from(zone_kind: MmZone.Kind) -> void:
	cast_from_zone_kind = zone_kind


## Event-only: records that this permanent is what the cast spell [param spell_id] became as
## it resolved (CR 608.3, engine ADR 0083's fifth addendum).
func record_cast_spell(spell_id: int) -> void:
	cast_spell_object_id = spell_id


## Event-only: the spell cast from the top of a library has become cast (CR 601.2i).
func finish_cast_from_library() -> void:
	is_being_cast_from_library = false


## Event-only: the cast permission at [param ability_index] was used in [param game_turn]
## to cast [param spell_name].
func record_permission_used(ability_index: int, game_turn: int, spell_name: String) -> void:
	permission_used_game_turn[ability_index] = game_turn
	permission_used_spell_name[ability_index] = spell_name


## Event-only: the once-each-turn triggered ability at [param ability_index] triggered in
## [param game_turn].
func record_triggered(ability_index: int, game_turn: int) -> void:
	triggered_game_turn[ability_index] = game_turn


## Event-only: the once-each-turn activated ability at [param ability_index] was activated
## in [param game_turn].
func record_activated(ability_index: int, game_turn: int) -> void:
	activated_game_turn[ability_index] = game_turn


## Event-only: [param player_id] made this object the target of a spell or ability they
## control in [param game_turn].
func record_targeted(player_id: int, game_turn: int) -> void:
	targeted_game_turn[player_id] = game_turn


## Event-only: records the creature type chosen as this permanent entered (CR 614.12).
func record_chosen_creature_type(creature_type: String) -> void:
	chosen_creature_type = creature_type


## Event-only: records the modes chosen for a modal spell or triggered ability (CR 601.2b,
## 603.3c), in printed order: the first is [member chosen_mode].
func set_chosen_modes(mode_indexes: Array[int]) -> void:
	chosen_modes = mode_indexes.duplicate()
	chosen_mode = SpellAbility.NO_MODE if chosen_modes.is_empty() else chosen_modes[0]


func set_chosen_x(x: int) -> void:
	chosen_x = x


## Event-only: records [param amounts], one for each overloaded requirement (engine ADR
## 0115's addendum).
func set_overloaded_amounts(amounts: Array[int]) -> void:
	overloaded_amounts = amounts.duplicate()


## Event-only: records [param shares], one for each target from place [param first_place] on
## (engine ADR 0115).
func set_divided_shares(first_place: int, shares: Array[int]) -> void:
	while divided_shares.size() < first_place + shares.size():
		divided_shares.append(0)
	for index: int in shares.size():
		divided_shares[first_place + index] = shares[index]


## Event-only: records [param ids] as permanents sacrificed to pay this spell's or ability's
## cost (engine ADR 0098).
func record_sacrificed(ids: Array[int]) -> void:
	sacrificed_object_ids.append_array(ids)


## Event-only: records [param amount] more excess damage dealt by this spell's or ability's
## own effects (CR 120.10, engine ADR 0128).
func record_excess_damage(amount: int) -> void:
	excess_damage_dealt += amount


## Event-only: records the target chosen for place [param index] of the targets.
func set_target(index: int, target: MmReference) -> void:
	while targets.size() <= index:
		targets.append(null)
	targets[index] = target


## Event-only: [param player_id] saw this card go into a library, or saw it revealed
## as it went into a hand (ADR 0057), or kept it on top of their library with a surveil
## (ADR 0068).
func make_known_to(player_id: int) -> void:
	if not known_to_player_ids.has(player_id):
		known_to_player_ids.append(player_id)


## Event-only: its library was shuffled, or a card left its hand for the library unseen
## (ADR 0057), so nobody knows which card it is.
func forget_who_knows() -> void:
	known_to_player_ids.clear()


## Event-only: an ability of the object [param object_id] exiled this card (CR 607.2a),
## until that object leaves the battlefield when [param until_it_leaves] (CR 610.3).
func record_exiled_with(object_id: int, until_it_leaves: bool = false) -> void:
	exiled_with_object_id = object_id
	returns_when_exiler_leaves = until_it_leaves


## Event-only: the once-each-game ability at [param ability_index] was activated.
func mark_ability_spent(ability_index: int) -> void:
	if not spent_ability_indexes.has(ability_index):
		spent_ability_indexes.append(ability_index)
