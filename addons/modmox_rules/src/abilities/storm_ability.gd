class_name StormAbility
extends TriggeredAbility
## The keyword storm (CR 702.40a): "When you cast this spell, copy it for each other spell
## that was cast before it this turn. If the spell has any targets, you may choose new targets
## for any of the copies." Authored with nothing: it is made with its trigger and its effect,
## which are saved with it like any triggered ability's, as ProwessAbility is. It triggers on
## the stack, as its own spell becomes cast (engine ADR 0083), so a copy, which is not cast
## (CR 707.10), never triggers it. It counts every spell cast before its spell this turn, by
## either player, a countered one too (SpellsCastBeforeItValue), and copies the spell even if
## it has left the stack by then, as it last existed, with its choices (engine ADR 0083's
## addendum). Each copy's controller may keep each of its targets or choose a new one
## (CR 707.10c). Each instance triggers on its own (CR 702.40b).


func _init() -> void:
	var cast: SpellCastTrigger = SpellCastTrigger.new()
	cast.filter = IsSourceFilter.new()
	cast.whose = MmTrigger.Whose.YOU
	trigger = cast
	var copy: CopySpellEffect = CopySpellEffect.new()
	var it: SourceSelection = SourceSelection.new()
	it.is_as_it_last_existed = true
	copy.selection = it
	copy.amount = SpellsCastBeforeItValue.new()
	copy.may_choose_new_targets = true
	effects = [copy]
