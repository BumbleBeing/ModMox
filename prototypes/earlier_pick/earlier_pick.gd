extends Control
## PROTOTYPE (card track: Accursed Marauder, and the Mod Cataclysmic): throwaway. How the
## player who chooses second is shown what was chosen before them when each player
## sacrifices in turn (CR 101.4, 101.4b; engine ADR 0088's addendum "each player
## sacrificing"): Accursed Marauder's "each player sacrifices a nontoken creature", and the
## Mod Cataclysmic's "each player chooses a creature they control, then sacrifices the
## rest". On a mock board with no engine, built from the real UI pieces. Nothing here is
## ported as it is; what the user signs off on is rebuilt test-first in ui/encounter/.
##
## Accursed Marauder is not in Content yet, so its face borrows Scathe Zombies' art. Its
## trigger is built from the engine's own effects, and Cataclysmic's is read from the Mod,
## so the stack and the Info Panel word them as AbilityText and InfoPrompt do.
##
## The board: the Hero, Elspeth, has Savannah Lions (h0), White Knight (h1), Pearled Unicorn
## (h2), Serra Angel (h3) and a Human Soldier token (h4). The Villain, Rankle, Master of
## Pranks (a mock: no Villain in Content is black), has Black Knight (v0), Drudge Skeletons
## (v1), Frozen Shade (v2), a Rat token (v3) and, in the first situation, Accursed Marauder
## (v4), just entered.
##
## Three situations, switched with S:
## - marauder: Rankle's turn. Accursed Marauder's trigger resolves. Rankle chose first and
##   sacrificed the Marauder itself, as its CHEAP Agent would (P picks another; O leaves
##   Rankle only the Marauder and the Rat, so the Marauder goes unasked). The Hero is asked
##   "Accursed Marauder: sacrifice a nontoken creature".
## - keep: Rankle's turn. Cataclysmic Black Knight entered and Rankle kept it (P keeps
##   another). The Hero is asked which creature to keep.
## - hero_first: Elspeth's turn. Cataclysmic Serra Angel entered. The Hero keeps one first;
##   then Rankle thinks; then, as an optional pause, Rankle's keep is shown before everything
##   is sacrificed.
##
## Four variants, keys 0 to 3:
##   0. Today: nothing shows the earlier pick.
##   A. What goes is marked: a solid mark in the target color, as game ADR 0120 marks what
##      odd or even would exile, on everything the effect is bound to sacrifice: the earlier
##      pick, the rest beside a creature kept, what a player with no choice loses. Pointing
##      at one of the Hero's candidates adds what that click would sacrifice.
##   B. The trigger's own mark: the trigger's dashed Stack Mark, in its Stack Color, on the
##      earlier pick (the one sacrificed, or the one kept), as a "you may" marks its target
##      (game ADR 0060).
##   C. Picked, and said: the white Glow of a pick on the earlier pick, and a line under the
##      Info Panel's prompt naming it.
## W puts C's line under A's or B's prompt too. In every variant but 0 the Hero's own pick
## stays shown while Rankle thinks. In every variant the Pass Button is gray and blank while
## the choice is asked, the fix the user chose for its "Tap 1".
## Pointing at the trigger's Stack Window entry shows it in full in the Info Panel and marks
## its source, as the screen does, unless the source already carries A's or B's mark.
##
## Run: godot --path . res://prototypes/earlier_pick/earlier_pick.tscn
## Keys: 0 to 3 pick the variant, S switches the situation, N goes to the next step, P
##   changes Rankle's pick, O leaves Rankle only the Marauder (marauder), W toggles the line
##   on A or B, R resets. A click on a glowing creature answers.
## For a picture: add -- --situation=marauder|keep|hero_first --variant=0|A|B|C
##   [--step=asked|waiting|beat|after] [--point=h0] [--on-entry] [--villain-pick=v4]
##   [--hero-pick=h3] [--no-choice] [--line] --shot=/absolute/path.png
##   In a picture only the flags point at anything: the real cursor is ignored.

const SITUATIONS: Array[String] = ["marauder", "keep", "hero_first"]
const SITUATION_NAMES: Dictionary[String, String] = {
	"marauder": "Accursed Marauder, Rankle first",
	"keep": "Cataclysmic Black Knight, Rankle first",
	"hero_first": "Cataclysmic Serra Angel, Elspeth first",
}
const VARIANTS: Array[String] = ["0", "A", "B", "C"]
const VARIANT_NAMES: Dictionary[String, String] = {
	"0": "Today",
	"A": "What goes is marked",
	"B": "The trigger's own mark",
	"C": "Picked, and said",
}
const STEP_NAMES: Dictionary[String, String] = {
	"asked": "asked",
	"waiting": "Rankle thinking",
	"beat": "optional pause",
	"after": "after",
}
const SCREEN: Vector2 = Vector2(1920, 1080)
const CARDS: String = "res://content/cards/"
const TOKENS: String = "res://content/tokens/"
const PORTRAITS: String = "res://ui/sprites/portraits/"
const CATACLYSMIC: String = "res://content/mods/cataclysmic.tres"
const LIBRARY_COUNT: int = 29

const HERO_NAME: String = "Elspeth"
const VILLAIN_NAME: String = "Rankle, Master of Pranks"
const HERO_PORTRAIT: String = "elspeth_suns_champion.png"
const VILLAIN_PORTRAIT: String = "rankle_master_of_pranks.png"
const MARAUDER_NAME: String = "Accursed Marauder"
const MARAUDER_ART: String = "scathe_zombies"
const MOD_NAME: String = "Cataclysmic"

# The words this prototype adds, approved by the user: the line under the prompt, in C, or
# in A or B with W. "Rankle, Master of Pranks chose Accursed Marauder to sacrifice."
const CHOSE_FORMAT: String = "%s chose %s to %s."
const SACRIFICE_VERB: String = "sacrifice"
const KEEP_VERB: String = "keep"
# Words the game already has.
const SACRIFICE_FORMAT: String = "%s: sacrifice %s"  # InfoPrompt (engine ADR 0088).
const KEEP_FORMAT: String = "%s: choose %s to keep"  # InfoPrompt (its addendum).
const COUNTED_FORMAT: String = "%s (%d of %d)"  # The screen's count of permanents picked.
const ABILITY_FORMAT: String = "%s ability — %s"  # StackItem's full text.
const PRIORITY_PROMPT: String = "Your priority\nMain 1, your turn"

const HERO_FILES: Array[String] = ["alpha/savannah_lions", "alpha/white_knight", "alpha/pearled_unicorn", "alpha/serra_angel"]
const HERO_TOKEN: String = "human_soldier_1_1_white"
const VILLAIN_FILES: Array[String] = ["alpha/black_knight", "alpha/drudge_skeletons", "alpha/frozen_shade"]
const VILLAIN_TOKEN: String = "rat_1_1_black_cant_block"
const HERO_LANDS: Array[String] = ["alpha/plains", "alpha/plains", "alpha/plains", "alpha/plains", "alpha/plains"]
const VILLAIN_LANDS: Array[String] = ["alpha/swamp", "alpha/swamp", "alpha/swamp", "alpha/swamp", "alpha/swamp"]
const HAND: Array[String] = ["alpha/samite_healer", "alpha/ivory_tower", "alpha/plains"]
const HERO_TOKEN_KEY: String = "h4"
const VILLAIN_TOKEN_KEY: String = "v3"
const MARAUDER_KEY: String = "v4"

const STACK_WIDTH: float = 400.0
const STACK_ROOM: float = 420.0
const FACE_GAP: float = 16.0
const MOST_FACES: int = 5
const BAR_WIDTH: float = 900.0
## Which of the eight Stack Colors the trigger has, as its ID would give it one.
const TRIGGER_HUE: int = 1

var _situation: String = "marauder"
var _variant: String = "A"
var _step: String = "asked"
## Rankle's pick and the Hero's, by key; "" for the one each situation starts with.
var _villain_pick: String = ""
var _hero_pick: String = ""
## The Hero's candidate under the cursor, by key, or "".
var _pointed: String = ""
var _is_on_entry: bool = false
## W: the line under the prompt in A or B.
var _has_line: bool = false
## O: Rankle controls no nontoken creature but the Marauder, so has no choice.
var _is_alone: bool = false
var _is_picture: bool = false

var _regions: Dictionary[String, Rect2] = {}
var _names: PlayerNames = PlayerNames.new(HERO_NAME, VILLAIN_NAME)
var _layer: Control
var _faces: Dictionary[String, BattlefieldFace] = {}
var _prompt: SymbolLabel
var _hint: Label
var _option: SymbolLabel
var _marauder: TriggeredAbility
var _cataclysmic: TriggeredAbility


func _ready() -> void:
	_regions = EncounterLayout.regions(SCREEN)
	_marauder = _marauder_ability()
	_cataclysmic = ((load(CATACLYSMIC) as Mod).augmentation[0] as AddAbilityModification).ability as TriggeredAbility
	var shot: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shot="):
			shot = argument.trim_prefix("--shot=")
		elif argument.begins_with("--situation="):
			_situation = argument.trim_prefix("--situation=")
		elif argument.begins_with("--variant="):
			_variant = argument.trim_prefix("--variant=")
		elif argument.begins_with("--step="):
			_step = argument.trim_prefix("--step=")
		elif argument.begins_with("--point="):
			_pointed = argument.trim_prefix("--point=")
		elif argument == "--on-entry":
			_is_on_entry = true
		elif argument.begins_with("--villain-pick="):
			_villain_pick = argument.trim_prefix("--villain-pick=")
		elif argument.begins_with("--hero-pick="):
			_hero_pick = argument.trim_prefix("--hero-pick=")
		elif argument == "--no-choice":
			_is_alone = true
		elif argument == "--line":
			_has_line = true
	_is_picture = shot != ""
	if _is_picture:
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	_rebuild()
	if _is_picture:
		await get_tree().create_timer(0.8).timeout
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or _is_picture:
		return
	match key.keycode:
		KEY_0, KEY_1, KEY_2, KEY_3:
			_variant = VARIANTS[key.keycode - KEY_0]
			if _variant == "0" and _step == "beat":
				_step = "waiting"
			_rebuild()
		KEY_S:
			_situation = SITUATIONS[(SITUATIONS.find(_situation) + 1) % SITUATIONS.size()]
			_is_alone = false
			_reset()
		KEY_N:
			_next_step()
		KEY_P:
			var candidates: Array[String] = _candidates(_villain_keys())
			_villain_pick = candidates[(candidates.find(_villain_choice()) + 1) % candidates.size()]
			_rebuild()
		KEY_O:
			if _situation == "marauder":
				_is_alone = not _is_alone
				_reset()
		KEY_W:
			_has_line = not _has_line
			_rebuild()
		KEY_R:
			_reset()


func _reset() -> void:
	_step = "asked"
	_villain_pick = ""
	_hero_pick = ""
	_pointed = ""
	_is_on_entry = false
	_rebuild()


## Asked, then (Elspeth first) Rankle thinking and the optional pause, then after. Today has
## no pause.
func _next_step() -> void:
	match _step:
		"asked":
			_step = "waiting" if _situation == "hero_first" else "after"
		"waiting":
			_step = "after" if _variant == "0" else "beat"
		"beat":
			_step = "after"
		_:
			return
	_pointed = ""
	_is_on_entry = false
	_rebuild()


func _rebuild() -> void:
	if _layer != null:
		_layer.queue_free()
	_layer = Control.new()
	_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_layer)
	_faces.clear()
	_build_board()
	_build_panels()
	_build_piles()
	_build_hand()
	_build_stack()
	_build_info()
	_build_switcher()
	_mark_board()


# Who chooses what ----------------------------------------------------------------------------

## The Villain's creatures before anything is sacrificed, by key.
func _villain_keys() -> Array[String]:
	if _situation != "marauder":
		return ["v0", "v1", "v2", "v3"] as Array[String]
	if _is_alone:
		return [VILLAIN_TOKEN_KEY, MARAUDER_KEY] as Array[String]
	return ["v0", "v1", "v2", "v3", MARAUDER_KEY] as Array[String]


func _hero_keys() -> Array[String]:
	return ["h0", "h1", "h2", "h3", HERO_TOKEN_KEY] as Array[String]


func _is_token(key: String) -> bool:
	return key == HERO_TOKEN_KEY or key == VILLAIN_TOKEN_KEY


## What a player may choose among, of [param keys]: nontoken creatures for the Marauder,
## every creature for Cataclysmic.
func _candidates(keys: Array[String]) -> Array[String]:
	var found: Array[String] = []
	for key: String in keys:
		if _situation != "marauder" or not _is_token(key):
			found.append(key)
	return found


## Whether Rankle had a choice to make: more candidates than the one chosen.
func _villain_has_choice() -> bool:
	return _candidates(_villain_keys()).size() > 1


func _villain_choice() -> String:
	var candidates: Array[String] = _candidates(_villain_keys())
	if candidates.has(_villain_pick):
		return _villain_pick
	var wanted: String = MARAUDER_KEY if _situation == "marauder" else "v0"
	return wanted if candidates.has(wanted) else candidates[0]


func _hero_choice() -> String:
	if _candidates(_hero_keys()).has(_hero_pick):
		return _hero_pick
	return "h0" if _situation == "marauder" else "h3"


## What choosing [param picked] among [param candidates] sacrifices: the one picked for the
## Marauder, the rest for Cataclysmic. A player with no choice sacrifices every candidate to
## the Marauder, and keeps their one to Cataclysmic.
func _goes(candidates: Array[String], picked: String) -> Array[String]:
	if candidates.size() <= 1:
		var all_or_none: Array[String] = []
		if _situation == "marauder":
			all_or_none.assign(candidates)
		return all_or_none
	if _situation == "marauder":
		return [picked] as Array[String]
	var rest: Array[String] = candidates.duplicate()
	rest.erase(picked)
	return rest


func _villain_goes() -> Array[String]:
	return _goes(_candidates(_villain_keys()), _villain_choice())


func _hero_goes() -> Array[String]:
	return _goes(_candidates(_hero_keys()), _hero_choice())


## Whether what Rankle chose is settled and the screen may show it: before the Hero is asked
## when Rankle chooses first, and only in the optional pause when Rankle chooses second.
func _is_villain_settled() -> bool:
	if _situation == "hero_first":
		return _step == "beat"
	return _step == "asked"


## Whether the Hero has chosen and is waiting on Rankle (Elspeth first).
func _is_hero_settled() -> bool:
	return _situation == "hero_first" and (_step == "waiting" or _step == "beat")


## Everything sacrificed once both have chosen.
func _sacrificed() -> Array[String]:
	var gone: Array[String] = _villain_goes()
	gone.append_array(_hero_goes())
	return gone


## The creature whose trigger is resolving.
func _source_key() -> String:
	match _situation:
		"keep":
			return "v0"
		"hero_first":
			return "h3"
	return MARAUDER_KEY


## The creature the Mod Cataclysmic is on, just entered, or "".
func _modded_key() -> String:
	match _situation:
		"keep":
			return "v0"
		"hero_first":
			return "h3"
	return ""


func _ability() -> TriggeredAbility:
	return _marauder if _situation == "marauder" else _cataclysmic


# The board ------------------------------------------------------------------------------

func _build_board() -> void:
	var back: ColorRect = ColorRect.new()
	back.color = Color("#161a21")
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(back)
	for row: String in ["villain_lands", "villain_nonlands", "hero_nonlands", "hero_lands"]:
		_panel(_regions[row], Color("#1c212a"), Color("#2a303b"))
	var land_height: float = _regions["hero_lands"].size.y - 24.0
	_place_faces(_looks_of(VILLAIN_LANDS), _regions["villain_lands"], land_height)
	_place_faces(_looks_of(HERO_LANDS), _regions["hero_lands"], land_height)
	# The creatures keep clear of the Stack Window at the right of the battlefield.
	var clear: Vector2 = Vector2(STACK_ROOM, 0)
	var villain_row: Rect2 = Rect2(_regions["villain_nonlands"].position, _regions["villain_nonlands"].size - clear)
	var hero_row: Rect2 = Rect2(_regions["hero_nonlands"].position, _regions["hero_nonlands"].size - clear)
	var height: float = minf(villain_row.size.y - 24.0,
		floorf((villain_row.size.x - FACE_GAP * (MOST_FACES - 1)) / (MOST_FACES * CardGeometry.FIELD_ASPECT)))
	_place_creatures(_villain_keys(), villain_row, height)
	_place_creatures(_hero_keys(), hero_row, height)


## Places the creatures of [param keys] still on the battlefield, keys each face, and gives
## it its Glow and, while the Hero is asked, its click.
func _place_creatures(keys: Array[String], row: Rect2, height: float) -> void:
	var shown: Array[String] = []
	var looks: Array[CardLook] = []
	var gone: Array[String] = []
	if _step == "after":
		gone = _sacrificed()
	for key: String in keys:
		if not gone.has(key):
			shown.append(key)
			looks.append(_look_of(key))
	var placed: Array[BattlefieldFace] = _place_faces(looks, row, height)
	var candidates: Array[String] = _candidates(_hero_keys())
	var white: Array[String] = _white_picks()
	for index: int in placed.size():
		var key: String = shown[index]
		var face: BattlefieldFace = placed[index]
		_faces[key] = face
		if white.has(key):
			BorderEffects.add_glow(face, face.size, Color.WHITE)
		if _step != "asked" or not candidates.has(key):
			continue
		BorderEffects.add_glow(face, face.size, DecisionClicks.color_of(DecisionClicks.Kind.OTHER))
		if _is_picture:
			# The real cursor is ignored: --point says what it is on.
			if key == _pointed:
				face.modulate = ClickCatcher.BRIGHT
			continue
		var catcher: ClickCatcher = ClickCatcher.add(face, face.size)
		catcher.clicked.connect(_answer.bind(key))
		catcher.mouse_entered.connect(_point.bind(key))
		catcher.mouse_exited.connect(_point.bind(""))


## C: the picks shown with a pick's white Glow, Rankle's and the Hero's own.
func _white_picks() -> Array[String]:
	var picks: Array[String] = []
	if _variant != "C" or _step == "after":
		return picks
	if _is_villain_settled() and _villain_has_choice():
		picks.append(_villain_choice())
	if _is_hero_settled():
		picks.append(_hero_choice())
	return picks


func _place_faces(looks: Array[CardLook], row: Rect2, height: float) -> Array[BattlefieldFace]:
	var placed: Array[BattlefieldFace] = []
	var face_size: Vector2 = BattlefieldFace.size_for(height)
	var total: float = looks.size() * face_size.x + maxf(0.0, looks.size() - 1.0) * FACE_GAP
	var x: float = row.position.x + (row.size.x - total) / 2.0
	for look: CardLook in looks:
		var face: BattlefieldFace = BattlefieldFace.new()
		face.setup(look, height)
		face.position = Vector2(x, row.position.y + (row.size.y - face_size.y) / 2.0)
		_layer.add_child(face)
		placed.append(face)
		x += face_size.x + FACE_GAP
	return placed


func _build_panels() -> void:
	for side: String in ["villain", "hero"]:
		var box: Rect2 = _regions[side + "_panel"]
		_panel(box)
		var parts: Dictionary[String, Rect2] = EncounterLayout.panel(box)
		var player_id: int = PlayerNames.VILLAIN if side == "villain" else PlayerNames.HERO
		# The real panel glides a long name; here it is made small enough to fit.
		var name_size: int = UiText.fitting_line_size(_names.of(player_id), get_theme_default_font(), parts["name"].size.x, 24, 14)
		var name_label: Label = _label(_names.of(player_id), name_size, Color.WHITE, parts["name"].position)
		name_label.size.x = parts["name"].size.x
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_layer.add_child(name_label)
		var portrait: TextureRect = CardShapes.image(load(PORTRAITS + (VILLAIN_PORTRAIT if side == "villain" else HERO_PORTRAIT)) as Texture2D,
			parts["portrait"])
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_layer.add_child(portrait)
		_panel(parts["life"], Color(0.05, 0.06, 0.08, 0.85), Color(0, 0, 0, 0))
		var life: Label = _label("20", 34, Color.WHITE, parts["life"].position)
		life.size = parts["life"].size
		life.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		life.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_layer.add_child(life)
		for type: int in 6:
			_mana_button(parts["mana_%d" % type], type)
		if side == "villain" and _is_villain_thinking():
			# Where and how the Villain's panel says it, under its Emblems button.
			var thinking: Label = _label("", 16 + UiText.RAISE, Color.WHITE, parts["potions"].position)
			thinking.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			thinking.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			thinking.text = PlayerPanel.THINKING_FORMAT % _names.starting(PlayerNames.VILLAIN)
			thinking.size = Vector2(parts["potions"].size.x, 80)
			thinking.modulate = Color(1, 0.85, 0.4)
			_layer.add_child(thinking)


## Whether Rankle is thinking: after the Hero chose first, and with priority on Rankle's turn
## once everything is sacrificed.
func _is_villain_thinking() -> bool:
	if _situation == "hero_first":
		return _step == "waiting"
	return _step == "after"


## A mana button as the Player Panel draws it, with none of its color.
func _mana_button(box: Rect2, type: int) -> void:
	var button: Button = Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.position = box.position
	button.size = box.size
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = PlayerPanel.PLAIN_COLOR
		style.set_corner_radius_all(5)
		button.add_theme_stylebox_override(state, style)
	var pip: float = minf(box.size.x - 6.0, 24.0)
	button.add_child(CardShapes.image(ManaSymbols.texture((MmMana.SYMBOLS[type] as String).to_lower()),
			Rect2((box.size.x - pip) / 2.0, 5, pip, pip)))
	var count: Label = _label("(0)", 14, Color.WHITE, Vector2(0, 30))
	count.size.x = box.size.x
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_child(count)
	button.modulate = Color(1, 1, 1, 0.55)
	_layer.add_child(button)


## The six piles. Once everything is sacrificed, each graveyard shows its top card; a token
## that was sacrificed ceases to exist.
func _build_piles() -> void:
	for pile: String in ["villain_exile", "villain_graveyard", "villain_library", "hero_library", "hero_graveyard", "hero_exile"]:
		var rect: Rect2 = _regions[pile]
		_panel(EncounterLayout.zone_plates(_regions)[pile], Color("#1c212a"), Color("#2a303b"))
		var card: Rect2 = _pile_card(pile)
		var count: int = 0
		if pile.ends_with("library"):
			count = LIBRARY_COUNT
			var back: Panel = CardBack.make(card.size.y)
			back.position = card.position
			_layer.add_child(back)
		elif pile.ends_with("graveyard"):
			var cards: Array[String] = _graveyard_of("v" if pile.begins_with("villain") else "h")
			count = cards.size()
			if cards.is_empty():
				_panel(card, Color("#161a21"), Color("#2a303b"))
			else:
				var face: CardFace = CardFace.new()
				face.setup(_look_of(cards.back()), card.size.y)
				face.position = card.position
				face.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_layer.add_child(face)
		else:
			_panel(card, Color("#161a21"), Color("#2a303b"))
		var label: Label = _label("%s (%d)" % [pile.get_slice("_", 1).capitalize(), count], 15, Color(1, 1, 1, 0.55),
			Vector2(rect.position.x, card.end.y + 1))
		label.size.x = rect.size.x
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_layer.add_child(label)


## The cards of the side starting with [param side] sacrificed into its graveyard.
func _graveyard_of(side: String) -> Array[String]:
	var cards: Array[String] = []
	if _step != "after":
		return cards
	for key: String in _sacrificed():
		if key.begins_with(side) and not _is_token(key):
			cards.append(key)
	return cards


func _pile_card(pile: String) -> Rect2:
	var rect: Rect2 = _regions[pile]
	var width: float = EncounterLayout.PILE_HEIGHT * CardGeometry.ASPECT
	return Rect2(rect.get_center().x - width / 2.0, rect.position.y, width, EncounterLayout.PILE_HEIGHT)


func _build_hand() -> void:
	var looks: Array[CardLook] = _looks_of(HAND)
	var hand: Rect2 = _regions["hero_hand"]
	var height: float = EncounterLayout.HAND_CARD_HEIGHT
	var width: float = height * CardGeometry.ASPECT
	var step: float = minf(width + 10.0, (hand.size.x - width) / maxf(1.0, looks.size() - 1.0))
	var x: float = hand.get_center().x - ((looks.size() - 1) * step + width) / 2.0
	for look: CardLook in looks:
		var face: CardFace = CardFace.new()
		face.setup(look, height)
		face.position = Vector2(x, SCREEN.y - height * EncounterLayout.HAND_SHOWN)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(face)
		x += step


## The Stack Window, holding the trigger while it resolves: both choices are asked with it
## still on the stack.
func _build_stack() -> void:
	if _step == "after":
		return
	var window: ZoneWindow = ZoneWindow.new("Stack", false, StackColors.PLAIN)
	window.size = Vector2(STACK_WIDTH, 54.0 + 76.0)
	window.position = Vector2(_regions["battlefield"].end.x - STACK_WIDTH - 10.0, _regions["villain_nonlands"].position.y + 20.0)
	_layer.add_child(window)
	window.show_title("Stack (1)")
	window.open()
	var controller: int = PlayerNames.HERO if _situation == "hero_first" else PlayerNames.VILLAIN
	var source: CardLook = _look_of(_source_key())
	var entry: StackEntry = StackEntry.new(source.art_key, _entry_line(), _names.of(controller), StackColors.HUES[TRIGGER_HUE])
	window.body().add_child(entry)
	if _is_picture:
		entry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		entry.hovered.connect(_on_entry_hovered)


## What the trigger does, as AbilityText words it for the stack.
func _entry_line() -> String:
	return AbilityText.effect_of(_ability(), "this creature")


## The trigger in full, as the Info Panel shows its entry under the cursor.
func _entry_text() -> String:
	var source: String = _look_of(_source_key()).name
	return ABILITY_FORMAT % [source + ("'" if source.ends_with("s") else "'s"), _entry_line()]


# The Info Panel and the Pass Button --------------------------------------------------------

func _build_info() -> void:
	var box: Rect2 = _regions["info"]
	var info: Control = Control.new()
	info.position = box.position
	info.size = box.size
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(info)
	var text: String = _prompt_text()
	var back: Panel = Panel.new()
	back.size = box.size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	back.add_theme_stylebox_override("panel", DitherShading.plate(InfoPanel.FILL.lightened(0.06),
		InfoPanel.FILL.darkened(0.3), InfoPanel.BORDER, 8, 2, 0, maxi(1, int(box.size.y))))
	# Dim and empty while nothing is asked of the Hero.
	back.modulate.a = 1.0 if text != "" else InfoPanel.DIM
	info.add_child(back)
	# The prompt keeps to two lines, smaller where it and the line under it need the room,
	# as the panel writes it.
	var inside: float = box.size.x - InfoPanel.INSET * 2.0
	var room: float = box.size.y - InfoPanel.INSET - InfoPanel.ROW_HEIGHT - InfoPanel.ROW_GAP - InfoPanel.TOP
	var font: Font = get_theme_default_font()
	var hint: String = _hint_text()
	var hint_size: int = InfoPanel.SMALL_FONT + UiText.RAISE
	var hint_room: float = 0.0 if hint == "" else UiText.line_count(hint, font, inside, hint_size) * font.get_height(hint_size) + 2.0
	var prompt_size: int = InfoPanel.PROMPT_FONT \
		if UiText.line_count(text, font, inside, InfoPanel.PROMPT_FONT + UiText.RAISE) <= InfoPanel.PROMPT_LINES \
		else InfoPanel.SMALL_PROMPT_FONT
	prompt_size = UiText.fitting_size(text, font, Vector2(inside, room - hint_room), prompt_size + UiText.RAISE,
		InfoPanel.LEAST_FONT + UiText.RAISE) - UiText.RAISE
	_prompt = _words(Rect2(InfoPanel.INSET, InfoPanel.TOP, inside, room))
	_prompt.set_font_size(prompt_size + UiText.RAISE)
	_prompt.write(text)
	info.add_child(_prompt)
	_hint = Label.new()
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", hint_size)
	_hint.add_theme_color_override("font_color", InfoPanel.MUTED)
	_hint.text = hint
	_hint.position = Vector2(InfoPanel.INSET, InfoPanel.TOP
		+ UiText.line_count(text, font, inside, prompt_size + UiText.RAISE) * font.get_height(prompt_size + UiText.RAISE) + 2.0)
	_hint.size = Vector2(inside, 44)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(_hint)
	_option = _words(Rect2(InfoPanel.INSET, InfoPanel.TOP, inside, box.size.y - InfoPanel.TOP - InfoPanel.INSET))
	info.add_child(_option)
	_show_option()
	var pass_button: PassButton = PassButton.new()
	pass_button.place(_regions["pass"])
	pass_button.show_key("SPACE")
	if _is_picture:
		pass_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(pass_button)
	# Gray and blank while the choice is asked and while Rankle thinks; it passes once the
	# Hero has priority again.
	pass_button.show_pass(_step == "after" and _situation == "hero_first")


func _prompt_text() -> String:
	match _step:
		"asked":
			var source: String = _look_of(_source_key()).name
			var asked: String = ""
			if _situation == "marauder":
				asked = SACRIFICE_FORMAT % [source, AbilityText.how_many_words(1, (_marauder.effects[0] as SacrificeEffect).filter)]
			else:
				asked = KEEP_FORMAT % [source,
					AbilityText.how_many_words(1, (_cataclysmic.effects[0] as SacrificeTheRestEffect).filter)]
			return COUNTED_FORMAT % [asked, 0, 1]
		"after":
			return PRIORITY_PROMPT if _situation == "hero_first" else ""
	return ""


## The line under the prompt naming what Rankle chose: C's, or A's or B's with W. A player
## with no choice chose nothing, so there is none for them.
func _hint_text() -> String:
	if _step != "asked" or not _is_villain_settled() or not _villain_has_choice():
		return ""
	if not (_variant == "C" or (_has_line and (_variant == "A" or _variant == "B"))):
		return ""
	return CHOSE_FORMAT % [_names.starting(PlayerNames.VILLAIN), _look_of(_villain_choice()).name,
		SACRIFICE_VERB if _situation == "marauder" else KEEP_VERB]


## Shows the trigger in full in place of everything else while the cursor is on its entry.
func _show_option() -> void:
	var text: String = _entry_text() if _is_on_entry and _step != "after" else ""
	if text != "":
		_option.set_font_size(UiText.fitting_size(text, get_theme_default_font(), _option.size,
			InfoPanel.PROMPT_FONT + UiText.RAISE, InfoPanel.LEAST_FONT + UiText.RAISE))
	_option.write(text)
	_option.visible = text != ""
	_prompt.visible = text == ""
	_hint.visible = text == "" and _hint.text != ""


## Centered words that keep to [param box], as the panel's prompt is drawn.
func _words(box: Rect2) -> SymbolLabel:
	var line: SymbolLabel = SymbolLabel.new()
	line.set_font_size(InfoPanel.PROMPT_FONT + UiText.RAISE)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.fit_content = false
	line.clip_contents = true
	line.position = box.position
	line.size = box.size
	return line


# Marks ------------------------------------------------------------------------------------

## Marks the board for the variant: A what is bound to be sacrificed, B the picks with the
## trigger's dashed mark. C's white Glows are drawn with the faces. The entry under the
## cursor marks its source, unless the source already carries the variant's mark.
func _mark_board() -> void:
	for key: String in _faces:
		BorderEffects.remove_mark(_faces[key])
	if _step == "after":
		return
	var marked: Array[String] = []
	match _variant:
		"A":
			var going: Array[String] = []
			if _is_villain_settled():
				going.append_array(_villain_goes())
			if _is_hero_settled():
				going.append_array(_hero_goes())
			elif _step == "asked" and _candidates(_hero_keys()).has(_pointed):
				going.append_array(_goes(_candidates(_hero_keys()), _pointed))
			for key: String in going:
				_mark(key, DecisionClicks.color_of(DecisionClicks.Kind.TARGET), false)
				marked.append(key)
		"B":
			var picks: Array[String] = []
			if _is_villain_settled() and _villain_has_choice():
				picks.append(_villain_choice())
			if _is_hero_settled():
				picks.append(_hero_choice())
			for key: String in picks:
				_mark(key, StackColors.HUES[TRIGGER_HUE], true)
				marked.append(key)
	if _is_on_entry and not marked.has(_source_key()):
		_mark(_source_key(), StackColors.HUES[TRIGGER_HUE], false)


func _mark(key: String, color: Color, is_dashed: bool) -> void:
	if _faces.has(key):
		BorderEffects.add_mark(_faces[key], _faces[key].size, color, is_dashed)


## The cursor came over the Hero's candidate [param key], or left ("").
func _point(key: String) -> void:
	if key == _pointed:
		return
	_pointed = key
	_mark_board()


func _on_entry_hovered(is_over: bool) -> void:
	_is_on_entry = is_over
	_mark_board()
	_show_option()


## The Hero picked [param key]: everything is sacrificed, or (Elspeth first) Rankle thinks.
func _answer(key: String) -> void:
	_hero_pick = key
	_step = "waiting" if _situation == "hero_first" else "after"
	_pointed = ""
	_is_on_entry = false
	_rebuild()


func _build_switcher() -> void:
	var bar: Panel = _panel(Rect2(_regions["hold"].position, Vector2(BAR_WIDTH, 64)), Color("#3a2a10"), Color("#f1dc9a"))
	var line: String = "   W: the line %s" % ("on" if _has_line else "off") if _variant == "A" or _variant == "B" else ""
	var alone: String = "   O: only the Marauder" if _situation == "marauder" else ""
	bar.add_child(_label("PROTOTYPE  %s. %s  (keys 0–3)%s\n%s  (S)   Step: %s  (N)   P: Rankle's pick%s   R: reset" % [
		_variant, VARIANT_NAMES[_variant], line, SITUATION_NAMES[_situation], STEP_NAMES[_step], alone],
		14, Color("#f1dc9a"), Vector2(10, 6)))


# Helpers ------------------------------------------------------------------------------------

## The look of the creature or card [param key]: one of the Hero's or Rankle's, the
## Marauder, or a token; the one Cataclysmic is on has its Modded Name and has just entered.
func _look_of(key: String) -> CardLook:
	if key == HERO_TOKEN_KEY:
		return _token_look(HERO_TOKEN)
	if key == VILLAIN_TOKEN_KEY:
		return _token_look(VILLAIN_TOKEN)
	if key == MARAUDER_KEY:
		return _marauder_look()
	var files: Array[String] = HERO_FILES if key.begins_with("h") else VILLAIN_FILES
	var look: CardLook = _look(files[int(key.substr(1))])
	if key == _modded_key():
		look.name = "%s %s" % [MOD_NAME, look.name]
		look.is_summoning_sick = true
	return look


func _look(file: String) -> CardLook:
	return CardLook.of_definition(load(CARDS + file + ".card") as MmCardDefinition)


func _looks_of(files: Array[String]) -> Array[CardLook]:
	var looks: Array[CardLook] = []
	for file: String in files:
		looks.append(_look(file))
	return looks


func _token_look(file: String) -> CardLook:
	var look: CardLook = CardLook.of_definition(load(TOKENS + file + ".card") as MmCardDefinition)
	look.is_token = true
	look.art_key = ArtLibrary.token_key(file)
	return look


## Accursed Marauder, just entered: a 2/1 Zombie Warrior for {1}{B}, with Scathe Zombies'
## art until it is in Content.
func _marauder_look() -> CardLook:
	var marauder: MmCardDefinition = MmCardDefinition.new()
	marauder.name = MARAUDER_NAME
	var cost: MmManaCost = MmManaCost.new()
	cost.generic = 1
	cost.symbols = [MmMana.Type.BLACK] as Array[MmMana.Type]
	marauder.mana_cost = cost
	marauder.card_types = [MmCardTypes.CardType.CREATURE] as Array[MmCardTypes.CardType]
	marauder.subtypes = ["Zombie", "Warrior"] as Array[String]
	marauder.power = 2
	marauder.toughness = 1
	marauder.abilities = [_marauder] as Array[MmAbility]
	var look: CardLook = CardLook.of_characteristics(MmCharacteristics.printed(marauder), MARAUDER_ART)
	look.is_summoning_sick = true
	return look


## "When this creature enters, each player sacrifices a nontoken creature.", built as the
## engine's tests build Accursed Marauder's.
func _marauder_ability() -> TriggeredAbility:
	var creature: HasCardTypeFilter = HasCardTypeFilter.new()
	creature.card_type = MmCardTypes.CardType.CREATURE
	var nontoken: NotFilter = NotFilter.new()
	nontoken.filter = IsTokenFilter.new()
	var nontoken_creature: AllOfFilter = AllOfFilter.new()
	nontoken_creature.filters = [creature, nontoken] as Array[MmFilter]
	var players: EachSelection = EachSelection.new()
	players.filter = IsPlayerFilter.new()
	var sacrifice: SacrificeEffect = SacrificeEffect.new()
	sacrifice.players = players
	sacrifice.filter = nontoken_creature
	sacrifice.count = 1
	var enters: ZoneChangeTrigger = ZoneChangeTrigger.new()
	enters.destination = ZoneChangeTrigger.Zone.BATTLEFIELD
	enters.filter = IsSourceFilter.new()
	var ability: TriggeredAbility = TriggeredAbility.new()
	ability.trigger = enters
	ability.effects = [sacrifice] as Array[MmEffect]
	return ability


func _panel(box: Rect2, fill: Color = Color("#20252e"), border: Color = Color("#3a414d")) -> Panel:
	var panel: Panel = Panel.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	panel.position = box.position
	panel.size = box.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(panel)
	return panel


func _label(text: String, font_size: int, color: Color, at: Vector2) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
