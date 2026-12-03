class_name AddManaEffect
extends MmEffect
## "Add [amount] mana of [type]" to the controller's mana pool (CR 106.3), "Add one mana of
## any color", "Add {U}, {B}, or {R}" or "Add one mana of any of this creature's colors",
## whose color is chosen as its ability is activated (ADR 0072).

@export var mana_type: MmMana.Type = MmMana.Type.COLORLESS
@export var amount: MmValue
## "Of any color" (CR 106.1a), as a Treasure's "Add one mana of any color": the color is the
## one chosen as the ability was activated, carried on the effect context, and
## [member mana_type] is not read. A mana ability resolves at once (CR 605.3a), so fixing
## the color as it is activated is choosing it as it resolves.
@export var is_any_color: bool = false
## "Add {U}, {B}, or {R}", as on Crumbling Necropolis: the color is one of these, in the
## order printed, chosen as the ability was activated as mana of any color's is (ADR 0072),
## and [member mana_type] is not read. Empty for every other mana.
@export var color_choices: Array[MmMana.Type] = []
## "Of any of this creature's colors", as the Mod Druidic's "Add one mana of any of this
## creature's colors": the color is one of its source's colors as the ability is activated,
## chosen as mana of any color's is, and [member mana_type] is not read (ADR 0072's
## addendum). A colorless source has none to choose, so it adds no mana (CR 106.5).
@export var is_source_colors: bool = false


func numbers(state: MmGameState, context: MmEffectContext) -> Array[int]:
	var worked_out: Array[int] = [amount.evaluate(state, context)]
	return worked_out


func next_batch(state: MmGameState, context: MmEffectContext, step: int, worked_out: Array[int]) -> Array[MmEvent]:
	if step > 0 or worked_out[0] <= 0:
		return []
	var type: int = type_added(context, state)
	if type == MmMana.NO_TYPE and is_source_colors:
		return []  # CR 106.5: its source has no color to choose, so it adds no mana.
	# Later: a spell, or an ability that uses the stack, that adds mana of a chosen color
	# asks its color as it resolves, with a decision of its own (ADR 0072).
	assert(type != MmMana.NO_TYPE, "Mana of a chosen color resolved with no color chosen.")
	return [ManaAddedEvent.new(context.controller_id, type as MmMana.Type, worked_out[0], context.source_object_id)]


## Whether its color is chosen as its ability is activated, rather than fixed: mana of any
## color, of one of some colors, or of any of its source's colors.
func is_color_chosen() -> bool:
	return is_any_color or is_source_colors or not color_choices.is_empty()


## The colors its color is chosen among, in WUBRG order: all five for mana of any color,
## [member color_choices] for mana of one of some colors, the colors of [param source] in
## [param state] for mana of any of its source's colors, and none when its type is fixed.
## Without a source it knows no colors of its source, so it has none.
func colors_to_choose(state: MmGameState = null, source: MmGameObject = null) -> Array[MmMana.Type]:
	if is_any_color:
		return MmMana.COLORS.duplicate()
	var colors: Array[MmMana.Type] = []
	if is_source_colors:
		if state == null or source == null:
			return colors
		for color: MmCardTypes.CardColor in state.characteristics_of(source).colors:
			colors.append(MmMana.of_color(color))
		return colors
	for color: MmMana.Type in MmMana.COLORS:
		if color_choices.has(color):
			colors.append(color)
	return colors


## The type of mana this effect adds in [param context]: [member mana_type], or for mana of
## a chosen color the color chosen as its ability was activated, which is MmMana.NO_TYPE
## when none was or it is not one of [method colors_to_choose]. Mana of any of its source's
## colors reads its source in [param state].
func type_added(context: MmEffectContext, state: MmGameState = null) -> int:
	if not is_color_chosen():
		return mana_type
	var source: MmGameObject = state.object(context.source_object_id) if state != null else null
	var colors: Array[MmMana.Type] = colors_to_choose(state, source)
	return context.chosen_mana_type if colors.has(context.chosen_mana_type) else MmMana.NO_TYPE


## Every type of mana this effect could add: [method colors_to_choose] for mana of a chosen
## color, which for mana of its source's colors reads [param source] in [param state] and
## may be none, otherwise its one type.
func possible_types(state: MmGameState = null, source: MmGameObject = null) -> Array[MmMana.Type]:
	if is_color_chosen():
		return colors_to_choose(state, source)
	var only: Array[MmMana.Type] = [mana_type]
	return only


func adds_mana() -> bool:
	return true
