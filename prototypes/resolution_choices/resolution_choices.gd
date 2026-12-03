extends Control
## PROTOTYPE (card track: Feat of Resistance, Extinction Event, Settle Beyond Reality):
## throwaway. How the Hero makes the three choices these cards bring: a color as a spell
## resolves, odd or even as a spell resolves, and one mode or both as a spell is cast. On a
## mock board with no engine, built from the real UI pieces. Nothing here is ported as it
## is; what the user signs off on is rebuilt test-first in ui/encounter/.
##
## The three cards are not in Content yet, so their faces and entries borrow the art of cards
## that are: Indomitable Will for Feat of Resistance, Malicious Malfunction for Extinction
## Event and Planar Incision for Settle Beyond Reality.
##
## The board: the Hero (white and black) has Savannah Lions (1), White Knight (2), Pearled
## Unicorn (3) and Serra Angel (5); the Villain (red and green) has Goblin Balloon Brigade
## (1), Grizzly Bears (2), Gray Ogre (3) and Hill Giant (4). Mana values in brackets.
##
## Three situations, switched with S:
## - Feat of Resistance resolving. The Villain cast Lightning Bolt at Savannah Lions and the
##   Hero answered with Feat of Resistance on the Lions. It resolves now and asks a color.
##   A. Info Panel: a pip for each color across the Answer Row. A click gives it; Left and
##      Right select, and the Pass Button or Space gives the color selected.
##   B. Color window: the mode window, titled "Feat of Resistance: choose a color", with an
##      entry for each color, its mana symbol and its name. One click gives it.
##   C. Option Menu: opened at Feat of Resistance on the stack, a row for each color.
## - Extinction Event resolving, in the Hero's main phase. It asks odd or even.
##   A. Info Panel: "Odd" and "Even" in the Answer Row. Pointing at one marks each creature
##      it would exile. A click gives it; Left and Right select, Space gives.
##   B. Choice window: the mode window with an entry for each, its art and its word.
##      Pointing marks the same creatures; one click gives it.
## - Casting Settle Beyond Reality, in the Hero's main phase. The mode window asks one mode
##   or both; pointing at a mode marks what it could target and shows it in full.
##   A. Pick and confirm: a click picks a mode or lets it go, and the Pass Button ("Confirm
##      modes") or Space gives the modes picked.
##   B. Both as an entry: a third entry, "Both", with both modes' words. One click gives it.
##   Either way Cancel, or X, takes the cast back. Once chosen, the stack says the modes and
##   the cast goes on to the first target.
##
## Run: godot --path . res://prototypes/resolution_choices/resolution_choices.tscn
## Keys: 1 to 3 pick the variant, S switches the situation, R resets.
## For a picture: add -- --situation=feat|parity|modes --variant=A [--point=N] [--pick=N]
##   [--modes=0,1] [--chosen=N] --shot=/absolute/path.png
##   (--chosen for modes: 0 the first, 1 the second, 2 both.)

const SITUATIONS: Array[String] = ["feat", "parity", "modes"]
const SITUATION_NAMES: Dictionary[String, String] = {
	"feat": "Feat of Resistance resolving",
	"parity": "Extinction Event resolving",
	"modes": "Casting Settle Beyond Reality",
}
const VARIANT_NAMES: Dictionary[String, Dictionary] = {
	"feat": {"A": "Info Panel", "B": "Color window", "C": "Option Menu"},
	"parity": {"A": "Info Panel", "B": "Choice window"},
	"modes": {"A": "Pick and confirm", "B": "Both as an entry"},
}
const SCREEN: Vector2 = Vector2(1920, 1080)
const CARDS: String = "res://content/cards/"
const PORTRAITS: String = "res://ui/sprites/portraits/"
const LIBRARY_COUNT: int = 29

## The five colors in WUBRG order, as MmMana.Type and CardColor number them.
const PIPS: Array[String] = ["W", "U", "B", "R", "G"]
const COLOR_NAMES: Array[String] = ["White", "Blue", "Black", "Red", "Green"]
const RED: int = 3

const FEAT_ART: String = "indomitable_will"
const EXTINCTION_ART: String = "malicious_malfunction"
const SETTLE_ART: String = "planar_incision"
const FEAT_TEXT: String = "Put a +1/+1 counter on target creature you control. It gains protection from the color of your choice until end of turn."
const EXTINCTION_TEXT: String = "Choose odd or even. Exile each creature with mana value of the chosen quality."
const MODE_TEXTS: Array[String] = [
	"Exile target creature you don't control.",
	"Exile target creature you control, then return it to the battlefield under its owner's control.",
]
const BOTH: String = "Both"
const PARITIES: Array[String] = ["Odd", "Even"]

# The words this prototype adds, as proposed.
const FEAT_PROMPT: String = "Choose a color for Feat of Resistance"
const FEAT_TITLE: String = "Feat of Resistance: choose a color"
const PARITY_PROMPT: String = "Choose odd or even for Extinction Event"
const PARITY_TITLE: String = "Extinction Event: choose odd or even"
const MODES_PROMPT: String = "Choose one or both for Settle Beyond Reality"
const MODES_TITLE: String = "Settle Beyond Reality: choose one or both"
const CONFIRM_MODES: String = "Confirm modes"
# Words the game already has.
const CHOOSE_ANSWER: String = "Choose an answer"
const TARGET_PROMPT: String = "Choose a target for Settle Beyond Reality"
const PRIORITY_PROMPT: String = "Your priority\nMain 1, your turn"

const HERO_CREATURES: Array[String] = ["alpha/savannah_lions", "alpha/white_knight", "alpha/pearled_unicorn", "alpha/serra_angel"]
const VILLAIN_CREATURES: Array[String] = ["alpha/goblin_balloon_brigade", "alpha/grizzly_bears", "alpha/gray_ogre", "alpha/hill_giant"]
const HERO_LANDS: Array[String] = ["alpha/plains", "alpha/plains", "alpha/plains", "alpha/swamp", "alpha/swamp"]
const VILLAIN_LANDS: Array[String] = ["alpha/mountain", "alpha/mountain", "alpha/forest", "alpha/forest"]
const LIONS: int = 0

const WINDOW_PAD: float = 20.0
const ENTRY_HEIGHT: float = 82.0
const MODE_WINDOW_WIDTH: float = 520.0
const COLOR_WINDOW_WIDTH: float = 360.0
const BOTH_ENTRY_HEIGHT: float = 150.0
const MENU_WIDTH: float = 220.0
const STACK_ROOM: float = 480.0

var _situation: String = "feat"
var _variant: String = "A"
## The answer under the cursor, for a picture: a color, Odd (0) or Even (1), or a mode
## (2 for Both); -1 for none.
var _pointed: int = -1
## The Selected Answer of an Info Panel question, by key; -1 for none.
var _picked: int = -1
## Settle A: the modes picked so far, in printed order.
var _picked_modes: Array[int] = []
## The answer given, or -1 while the question stands: a color, Odd (0) or Even (1), or the
## modes (0, 1, or 2 for both).
var _chosen: int = -1
## Settle: the cast was taken back.
var _is_canceled: bool = false
var _is_picture: bool = false

var _regions: Dictionary[String, Rect2] = {}
var _layer: Control
## "h0".."h3" and "v0".."v3": each creature's face, the Hero's then the Villain's.
var _faces: Dictionary[String, BattlefieldFace] = {}
## The look each of those faces was drawn from.
var _face_looks: Dictionary[String, CardLook] = {}
var _prompt: SymbolLabel
var _info: Control
var _pass_button: PassButton
var _stack_window: ZoneWindow
var _choice: Control


func _ready() -> void:
	_regions = EncounterLayout.regions(SCREEN)
	var shot: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shot="):
			shot = argument.trim_prefix("--shot=")
		elif argument.begins_with("--situation="):
			_situation = argument.trim_prefix("--situation=")
		elif argument.begins_with("--variant="):
			_variant = argument.trim_prefix("--variant=")
		elif argument.begins_with("--point="):
			_pointed = int(argument.trim_prefix("--point="))
		elif argument.begins_with("--pick="):
			_picked = int(argument.trim_prefix("--pick="))
		elif argument.begins_with("--modes="):
			for mode: String in argument.trim_prefix("--modes=").split(","):
				_picked_modes.append(int(mode))
		elif argument.begins_with("--chosen="):
			_chosen = int(argument.trim_prefix("--chosen="))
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
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3:
			var variants: Array = VARIANT_NAMES[_situation].keys()
			var index: int = key.keycode - KEY_1
			if index < variants.size():
				_variant = variants[index]
				_reset()
		KEY_S:
			_situation = SITUATIONS[(SITUATIONS.find(_situation) + 1) % SITUATIONS.size()]
			_variant = "A"
			_reset()
		KEY_R:
			_reset()
		KEY_X:
			if _situation == "modes" and not _is_canceled:
				_cancel()
		KEY_LEFT, KEY_RIGHT:
			if _is_asking_in_panel():
				var step: int = -1 if key.keycode == KEY_LEFT else 1
				_picked = 0 if _picked < 0 else clampi(_picked + step, 0, _panel_answer_count() - 1)
				_pointed = _picked
				_rebuild()
		KEY_SPACE:
			if _is_asking_in_panel() and _picked >= 0:
				_give(_picked)
			elif _is_picking_modes() and not _picked_modes.is_empty():
				_give(2 if _picked_modes.size() == 2 else _picked_modes[0])


func _reset() -> void:
	_pointed = -1
	_picked = -1
	_picked_modes.clear()
	_chosen = -1
	_is_canceled = false
	_rebuild()


## Whether the question stands and is answered in the Info Panel's Answer Row.
func _is_asking_in_panel() -> bool:
	return _chosen < 0 and _variant == "A" and (_situation == "feat" or _situation == "parity")


## Whether Settle's modes are being picked one at a time.
func _is_picking_modes() -> bool:
	return _situation == "modes" and _variant == "A" and _chosen < 0 and not _is_canceled


func _panel_answer_count() -> int:
	return PIPS.size() if _situation == "feat" else PARITIES.size()


func _rebuild() -> void:
	if _layer != null:
		_layer.queue_free()
	_layer = Control.new()
	_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_layer)
	_faces.clear()
	_face_looks.clear()
	_choice = null
	_build_board()
	_build_panels()
	_build_piles()
	_build_hand()
	_build_stack()
	_build_info()
	_build_switcher()
	if _chosen < 0 and not _is_canceled:
		_build_choice()
	_mark_pointed()


# The board ------------------------------------------------------------------------------

func _build_board() -> void:
	var back: ColorRect = ColorRect.new()
	back.color = Color("#161a21")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(back)
	for row: String in ["villain_lands", "villain_nonlands", "hero_nonlands", "hero_lands"]:
		_panel(_regions[row], Color("#1c212a"), Color("#2a303b"))
	_place_row(_looks(VILLAIN_LANDS), _regions["villain_lands"])
	_place_row(_looks(HERO_LANDS), _regions["hero_lands"])
	# The creatures keep clear of the stack window at the right of the battlefield.
	var clear: Vector2 = Vector2(STACK_ROOM, 0)
	_place_creatures("v", VILLAIN_CREATURES, Rect2(_regions["villain_nonlands"].position, _regions["villain_nonlands"].size - clear))
	_place_creatures("h", HERO_CREATURES, Rect2(_regions["hero_nonlands"].position, _regions["hero_nonlands"].size - clear))


## Places one side's creatures, leaving out those Extinction Event exiled, and keys each face.
func _place_creatures(side: String, files: Array[String], row: Rect2) -> void:
	var looks: Array[CardLook] = []
	var keys: Array[String] = []
	for index: int in files.size():
		var look: CardLook = _look(files[index])
		if _situation == "parity" and _chosen >= 0 and _is_exiled_by(look, _chosen):
			continue
		if _situation == "feat" and side == "h" and index == LIONS and _chosen >= 0:
			_shield(look, _chosen)
		looks.append(look)
		keys.append("%s%d" % [side, index])
	var placed: Array[BattlefieldFace] = _place_row(looks, row)
	for index: int in placed.size():
		_faces[keys[index]] = placed[index]
		_face_looks[keys[index]] = looks[index]


## Feat of Resistance resolved: a +1/+1 counter, and protection from [param color].
func _shield(look: CardLook, color: int) -> void:
	look.counters[MmCounter.Kind.PLUS_ONE_PLUS_ONE] = 1
	look.power += 1
	look.toughness += 1
	var protection: ProtectionAbility = ProtectionAbility.new()
	var of_color: HasColorFilter = HasColorFilter.new()
	of_color.color = color as MmCardTypes.CardColor
	protection.from = of_color
	look.abilities.append(protection)


## Whether choosing [param parity] (0 odd, 1 even) exiles the creature of [param look].
func _is_exiled_by(look: CardLook, parity: int) -> bool:
	var mana_value: int = look.mana_cost.mana_value() if look.mana_cost != null else 0
	return mana_value % 2 == (1 if parity == 0 else 0)


func _place_row(looks: Array[CardLook], row: Rect2) -> Array[BattlefieldFace]:
	var placed: Array[BattlefieldFace] = []
	var height: float = row.size.y - 24.0
	var face_size: Vector2 = BattlefieldFace.size_for(height)
	var total: float = looks.size() * face_size.x + maxf(0.0, looks.size() - 1.0) * 16.0
	var x: float = row.position.x + (row.size.x - total) / 2.0
	for look: CardLook in looks:
		var face: BattlefieldFace = BattlefieldFace.new()
		face.setup(look, height)
		face.position = Vector2(x, row.position.y + (row.size.y - face_size.y) / 2.0)
		_layer.add_child(face)
		placed.append(face)
		x += face_size.x + 16.0
	return placed


func _build_panels() -> void:
	for side: String in ["villain", "hero"]:
		var box: Rect2 = _regions[side + "_panel"]
		_panel(box)
		var parts: Dictionary[String, Rect2] = EncounterLayout.panel(box)
		var name_label: Label = _label("Frondland Felidar" if side == "villain" else "Hero", 24, Color.WHITE, parts["name"].position)
		name_label.size.x = parts["name"].size.x
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_layer.add_child(name_label)
		var portrait: TextureRect = CardShapes.image(load(PORTRAITS + ("frondland_felidar.png" if side == "villain" else "white_wizard.png")) as Texture2D, parts["portrait"])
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


## A mana button as the Player Panel draws it, with none of its color.
func _mana_button(box: Rect2, type: int) -> void:
	var button: Button = Button.new()
	button.focus_mode = Control.FOCUS_NONE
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
		else:
			_panel(card, Color("#161a21"), Color("#2a303b"))
		var label: Label = _label("%s (%d)" % [pile.get_slice("_", 1).capitalize(), count], 15, Color(1, 1, 1, 0.55),
			Vector2(rect.position.x, card.end.y + 1))
		label.size.x = rect.size.x
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_layer.add_child(label)


func _pile_card(pile: String) -> Rect2:
	var rect: Rect2 = _regions[pile]
	var width: float = EncounterLayout.PILE_HEIGHT * CardGeometry.ASPECT
	return Rect2(rect.get_center().x - width / 2.0, rect.position.y, width, EncounterLayout.PILE_HEIGHT)


## The Hero's hand: the two new cards not in play here, and a Swamp. Settle is back in it
## once its cast is taken back.
func _build_hand() -> void:
	var looks: Array[CardLook] = []
	if _situation != "feat":
		looks.append(_feat_look())
	if _situation != "parity":
		looks.append(_extinction_look())
	if _situation == "feat" or _is_canceled:
		looks.append(_settle_look())
	looks.append(_look("alpha/swamp"))
	var hand: Rect2 = _regions["hero_hand"]
	var height: float = EncounterLayout.HAND_CARD_HEIGHT
	var width: float = height * CardGeometry.ASPECT
	var step: float = minf(width + 10.0, (hand.size.x - width) / maxf(1.0, looks.size() - 1.0))
	var x: float = hand.get_center().x - ((looks.size() - 1) * step + width) / 2.0
	for look: CardLook in looks:
		var face: CardFace = CardFace.new()
		face.setup(look, height)
		face.position = Vector2(x, SCREEN.y - height * 0.42)
		_layer.add_child(face)
		x += step


## The stack: what resolves, or the spell being cast, on top.
func _build_stack() -> void:
	var entries: Array[StackEntry] = []
	match _situation:
		"feat":
			if _chosen < 0:
				entries.append(StackEntry.new(FEAT_ART, "Feat of Resistance", "Targets Savannah Lions", StackColors.HUES[2]))
			entries.append(StackEntry.new("lightning_bolt", "Lightning Bolt", "Targets Savannah Lions", StackColors.HUES[4]))
		"parity":
			if _chosen < 0:
				entries.append(StackEntry.new(EXTINCTION_ART, "Extinction Event", "", StackColors.HUES[2]))
		"modes":
			if not _is_canceled:
				entries.append(StackEntry.new(SETTLE_ART, "Settle Beyond Reality", _chosen_modes_text(), StackColors.HUES[2]))
	if entries.is_empty():
		_stack_window = null
		return
	var window: ZoneWindow = ZoneWindow.new("Stack", false, StackColors.PLAIN)
	window.size = Vector2(460, 54.0 + 76.0 * entries.size())
	window.position = Vector2(_regions["battlefield"].end.x - 480.0, _regions["villain_nonlands"].position.y + 20.0)
	_layer.add_child(window)
	window.show_title("Stack (%d)" % entries.size())
	window.open()
	for entry: StackEntry in entries:
		window.body().add_child(entry)
	_stack_window = window


## What the stack says of Settle once its modes are chosen: each one's words.
func _chosen_modes_text() -> String:
	if _chosen < 0:
		return ""
	if _chosen == 2:
		return "\n".join(MODE_TEXTS)
	return MODE_TEXTS[_chosen]


# The Info Panel and the Pass Button --------------------------------------------------------

func _build_info() -> void:
	var box: Rect2 = _regions["info"]
	var info: Control = Control.new()
	info.position = box.position
	info.size = box.size
	_layer.add_child(info)
	_info = info
	var back: Panel = Panel.new()
	back.size = box.size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	back.add_theme_stylebox_override("panel", DitherShading.plate(InfoPanel.FILL.lightened(0.06),
		InfoPanel.FILL.darkened(0.3), InfoPanel.BORDER, 8, 2, 0, maxi(1, int(box.size.y))))
	info.add_child(back)
	_prompt = SymbolLabel.new()
	_prompt.set_font_size(InfoPanel.PROMPT_FONT)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.position = Vector2(InfoPanel.INSET, InfoPanel.TOP)
	_prompt.size = Vector2(box.size.x - InfoPanel.INSET * 2.0, 0)
	info.add_child(_prompt)
	var row: Rect2 = Rect2(InfoPanel.INSET, box.size.y - InfoPanel.INSET - InfoPanel.ROW_HEIGHT,
		box.size.x - InfoPanel.INSET * 2.0, InfoPanel.ROW_HEIGHT)
	var pass_button: PassButton = PassButton.new()
	_pass_button = pass_button
	pass_button.place(_regions["pass"])
	pass_button.show_key("SPACE")
	_layer.add_child(pass_button)
	_prompt.write(_prompt_text())
	match _situation:
		"feat", "parity":
			if _chosen >= 0:
				pass_button.show_pass(false)
			elif _variant == "A":
				_build_panel_answers(info, row)
				if _picked < 0:
					pass_button.show_confirm(CHOOSE_ANSWER, false, false)
				else:
					pass_button.show_confirm(_panel_answer_word(_picked), true, true)
					pass_button.pressed.connect(func() -> void: _give(_picked))
			else:
				pass_button.show_pass(false)
		"modes":
			if _is_canceled:
				pass_button.show_pass(true)
				return
			_answer_button(info, row, InfoPanel.CANCEL_FORMAT % "X", false).pressed.connect(_cancel)
			if _chosen < 0 and _variant == "A":
				pass_button.show_confirm(CONFIRM_MODES, not _picked_modes.is_empty(), true)
				pass_button.pressed.connect(func() -> void:
					_give(2 if _picked_modes.size() == 2 else _picked_modes[0]))
			else:
				pass_button.show_pass(false)


func _prompt_text() -> String:
	match _situation:
		"feat":
			return FEAT_PROMPT if _chosen < 0 else ""
		"parity":
			return PARITY_PROMPT if _chosen < 0 else PRIORITY_PROMPT
		"modes":
			if _is_canceled:
				return PRIORITY_PROMPT
			if _chosen >= 0:
				return TARGET_PROMPT
			if _pointed >= 0 and _pointed < MODE_TEXTS.size():
				return _mode_in_full(_pointed)
			return MODES_PROMPT
	return ""


## A mode written out in full, as the Info Panel shows the one under the cursor. Both are
## too long for it together, so pointing at Both leaves the question as it was.
func _mode_in_full(mode: int) -> String:
	return MODE_TEXTS[mode]


## The word the Pass Button reads for Selected Answer [param answer]: "Red", or "Odd".
func _panel_answer_word(answer: int) -> String:
	return COLOR_NAMES[answer] if _situation == "feat" else PARITIES[answer]


## A for Feat and Extinction Event: the answers across the Answer Row.
func _build_panel_answers(info: Control, row: Rect2) -> void:
	var count: int = _panel_answer_count()
	var gap: float = InfoPanel.ROW_GAP
	var width: float = (row.size.x - gap * (count - 1)) / count
	for answer: int in count:
		var box: Rect2 = Rect2(row.position + Vector2((width + gap) * answer, 0), Vector2(width, row.size.y))
		var words: String = "" if _situation == "feat" else PARITIES[answer]
		var button: Button = _answer_button(info, box, words, answer == _picked)
		if _situation == "feat":
			var pip: float = 30.0
			var face: float = SteelFrame.face_height(box.size.y)
			button.add_child(CardShapes.image(ManaSymbols.texture(PIPS[answer].to_lower()),
				Rect2((box.size.x - pip) / 2.0, (face - pip) / 2.0, pip, pip)))
		button.pressed.connect(_give.bind(answer))
		if _situation == "parity":
			button.mouse_entered.connect(_point.bind(answer))
			if not _is_picture:
				button.mouse_exited.connect(_point.bind(-1))


## A button of the Answer Row, framed as the Info Panel frames its own.
func _answer_button(info: Control, box: Rect2, words: String, is_lit: bool) -> Button:
	var button: Button = Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.position = box.position
	button.size = box.size
	button.text = words
	button.add_theme_font_size_override("font_size", InfoPanel.BUTTON_FONT + UiText.RAISE)
	SteelFrame.apply(button, InfoPanel.SELECTED if is_lit else InfoPanel.BUTTON, is_lit)
	info.add_child(button)
	return button


# The choices ------------------------------------------------------------------------------

func _build_choice() -> void:
	match [_situation, _variant]:
		["feat", "B"]:
			_build_color_window()
		["feat", "C"]:
			_build_color_menu()
		["parity", "B"]:
			_build_parity_window()
		["modes", "A"], ["modes", "B"]:
			_build_mode_window()


## A window as the mode window is drawn: titled, [param width] wide, in the middle of the
## battlefield, sized to [param body_height] of entries.
func _choice_window(title: String, width: float, body_height: float) -> ZoneWindow:
	var window: ZoneWindow = ZoneWindow.new("Choice", false, StackColors.PLAIN)
	window.size = Vector2(width, ZoneWindow.BAR_HEIGHT + WINDOW_PAD + body_height)
	window.position = _regions["battlefield"].get_center() - window.size / 2.0
	_layer.add_child(window)
	window.show_title(title)
	window.open()
	_choice = window
	return window


## Feat B: an entry for each color, its mana symbol where the art goes and its name.
func _build_color_window() -> void:
	var window: ZoneWindow = _choice_window(FEAT_TITLE, COLOR_WINDOW_WIDTH, ENTRY_HEIGHT * PIPS.size())
	for color: int in PIPS.size():
		var entry: ZoneEntry = ZoneEntry.new("", "", COLOR_NAMES[color], StackColors.PLAIN)
		var pip: TextureRect = TextureRect.new()
		pip.texture = ManaSymbols.texture(PIPS[color].to_lower())
		pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		entry.show_picture(pip)
		window.body().add_child(entry)
		_make_choosable(entry, color)


## Feat C: the Option Menu, opened at Feat of Resistance on the stack, a row for each color.
func _build_color_menu() -> void:
	var rows: int = PIPS.size()
	var menu: Vector2 = Vector2(MENU_WIDTH,
		rows * EncounterLayout.MENU_ROW + (rows - 1) * EncounterLayout.MENU_GAP + EncounterLayout.MENU_PAD * 2.0)
	var box: Panel = Panel.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.1, 0.13, 0.98)
	style.border_color = InfoPanel.BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	box.add_theme_stylebox_override("panel", style)
	# At the top entry of the stack, where Feat of Resistance is.
	box.position = _stack_window.position + Vector2(-menu.x + 40.0, ZoneWindow.BAR_HEIGHT + 30.0)
	box.size = menu
	_layer.add_child(box)
	_choice = box
	for color: int in rows:
		var row: Button = Button.new()
		row.focus_mode = Control.FOCUS_NONE
		row.position = Vector2(EncounterLayout.MENU_PAD, EncounterLayout.MENU_PAD + color * (EncounterLayout.MENU_ROW + EncounterLayout.MENU_GAP))
		row.size = Vector2(menu.x - EncounterLayout.MENU_PAD * 2.0, EncounterLayout.MENU_ROW)
		for state: String in ["normal", "hover", "pressed"]:
			var flat: StyleBoxFlat = StyleBoxFlat.new()
			var is_lit: bool = state != "normal" or color == _pointed
			flat.bg_color = PlayerPanel.PLAIN_COLOR.lightened(0.22) if is_lit else PlayerPanel.PLAIN_COLOR
			flat.set_corner_radius_all(4)
			row.add_theme_stylebox_override(state, flat)
		var words: SymbolLabel = SymbolLabel.new()
		words.set_font_size(18)
		words.position = Vector2(10, 7)
		words.size = Vector2(row.size.x - 20, 0)
		words.write("{%s} %s" % [PIPS[color], COLOR_NAMES[color]])
		row.add_child(words)
		row.pressed.connect(_give.bind(color))
		box.add_child(row)


## Extinction Event B: an entry for odd and one for even, each its art and its word.
func _build_parity_window() -> void:
	var window: ZoneWindow = _choice_window(PARITY_TITLE, COLOR_WINDOW_WIDTH, ENTRY_HEIGHT * PARITIES.size())
	for parity: int in PARITIES.size():
		var entry: ZoneEntry = ZoneEntry.new(EXTINCTION_ART, "", PARITIES[parity], StackColors.PLAIN)
		window.body().add_child(entry)
		_make_choosable(entry, parity)


## Settle: an entry for each mode, its art and its words, and in B one for both.
func _build_mode_window() -> void:
	var count: int = MODE_TEXTS.size()
	var height: float = ENTRY_HEIGHT * count + (BOTH_ENTRY_HEIGHT if _variant == "B" else 0.0)
	var window: ZoneWindow = _choice_window(MODES_TITLE, MODE_WINDOW_WIDTH, height)
	for mode: int in count:
		var entry: ZoneEntry = ZoneEntry.new(SETTLE_ART, "", MODE_TEXTS[mode], StackColors.PLAIN)
		window.body().add_child(entry)
		if _variant == "A":
			_make_pickable(entry, mode)
		else:
			_make_choosable(entry, mode)
	if _variant == "B":
		var both: ZoneEntry = ZoneEntry.new(SETTLE_ART, BOTH, "• %s\n• %s" % [MODE_TEXTS[0], MODE_TEXTS[1]], StackColors.PLAIN)
		window.body().add_child(both)
		_make_choosable(both, 2)


## One click on [param entry] gives [param answer]; pointing at it marks what it reaches.
func _make_choosable(entry: ZoneEntry, answer: int) -> void:
	var catcher: ClickCatcher = entry.make_usable()
	catcher.clicked.connect(_give.bind(answer))
	catcher.mouse_entered.connect(_point.bind(answer))
	if not _is_picture:
		catcher.mouse_exited.connect(_point.bind(-1))
	if answer == _pointed:
		entry.modulate = Color(1.15, 1.15, 1.15)


## Settle A: a click on [param entry] picks mode [param mode] or lets it go. A picked mode is
## ringed white.
func _make_pickable(entry: ZoneEntry, mode: int) -> void:
	var catcher: ClickCatcher = entry.make_usable()
	catcher.clicked.connect(func() -> void:
		if _picked_modes.has(mode):
			_picked_modes.erase(mode)
		else:
			_picked_modes.append(mode)
			_picked_modes.sort()
		_rebuild())
	catcher.mouse_entered.connect(_point.bind(mode))
	if not _is_picture:
		catcher.mouse_exited.connect(_point.bind(-1))
	if _picked_modes.has(mode):
		# A prototype reaches into the entry's border: a mark added to a PanelContainer is
		# laid out inside it and does not show.
		entry._style.border_color = Color.WHITE
		entry._style.set_border_width_all(4)
		entry._style.shadow_color = Color(Color.WHITE, 0.5)
		entry._style.bg_color = Color("#3a4250")
	if mode == _pointed:
		entry.modulate = Color(1.15, 1.15, 1.15)


# Answers ------------------------------------------------------------------------------------

## The cursor came over answer [param answer], or left (-1).
func _point(answer: int) -> void:
	if answer == _pointed:
		return
	_pointed = answer
	if _situation == "modes":
		_prompt.write(_prompt_text())
	_mark_pointed()


## Marks what the answer under the cursor reaches: the creatures odd or even would exile, or
## what a mode could target. After Settle's modes are chosen, its first target glows.
func _mark_pointed() -> void:
	var color: Color = DecisionClicks.color_of(DecisionClicks.Kind.TARGET)
	for key: String in _faces:
		BorderEffects.remove_mark(_faces[key])
	if _situation == "modes" and _chosen >= 0:
		var side: String = "h" if _chosen == 1 else "v"
		for key: String in _faces:
			if key.begins_with(side):
				BorderEffects.add_glow(_faces[key], _faces[key].size, color)
		return
	if _pointed < 0 or _chosen >= 0:
		return
	for key: String in _faces:
		var face: BattlefieldFace = _faces[key]
		var is_reached: bool = false
		match _situation:
			"parity":
				is_reached = _is_exiled_by(_face_looks[key], _pointed)
			"modes":
				is_reached = _pointed == 2 or (key.begins_with("v") == (_pointed == 0))
		if is_reached:
			BorderEffects.add_mark(face, face.size, color, false)


## The question is answered with [param answer].
func _give(answer: int) -> void:
	_chosen = answer
	_pointed = -1
	_picked = -1
	_rebuild()


## Settle's cast is taken back: the window closes and the card is in hand again.
func _cancel() -> void:
	_is_canceled = true
	_pointed = -1
	_picked_modes.clear()
	_rebuild()


func _build_switcher() -> void:
	var bar: Panel = _panel(Rect2(_regions["hold"].position, Vector2(_regions["hold"].size.x, 64)), Color("#3a2a10"), Color("#f1dc9a"))
	var names: Dictionary = VARIANT_NAMES[_situation]
	bar.add_child(_label("PROTOTYPE  %s. %s  (keys 1–%d)\n%s  (S)   R: reset" % [_variant, names[_variant], names.size(),
		SITUATION_NAMES[_situation]], 14, Color("#f1dc9a"), Vector2(10, 6)))


# Helpers ------------------------------------------------------------------------------------

## Calls [param call] once the containers have laid out what was just added.
func _after_layout(call: Callable) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	call.call()


func _look(file: String) -> CardLook:
	return CardLook.of_definition(load(CARDS + file + ".tres") as MmCardDefinition)


func _looks(files: Array[String]) -> Array[CardLook]:
	var looks: Array[CardLook] = []
	for file: String in files:
		looks.append(_look(file))
	return looks


func _feat_look() -> CardLook:
	return _new_look("Feat of Resistance", _cost(1, MmMana.Type.WHITE), MmCardTypes.CardType.INSTANT,
		MmCardTypes.CardColor.WHITE, FEAT_TEXT, FEAT_ART)


func _extinction_look() -> CardLook:
	return _new_look("Extinction Event", _cost(3, MmMana.Type.BLACK), MmCardTypes.CardType.SORCERY,
		MmCardTypes.CardColor.BLACK, EXTINCTION_TEXT, EXTINCTION_ART)


func _settle_look() -> CardLook:
	return _new_look("Settle Beyond Reality", _cost(4, MmMana.Type.WHITE), MmCardTypes.CardType.SORCERY,
		MmCardTypes.CardColor.WHITE, "Choose one or both —\n• %s\n• %s" % [MODE_TEXTS[0], MODE_TEXTS[1]], SETTLE_ART)


## The look of a card not in Content yet, with another card's art.
func _new_look(card_name: String, cost: MmManaCost, card_type: MmCardTypes.CardType,
		color: MmCardTypes.CardColor, rules: String, art_key: String) -> CardLook:
	var look: CardLook = CardLook.new()
	look.name = card_name
	look.mana_cost = cost
	look.card_types.append(card_type)
	look.colors.append(color)
	look.rules_text = rules
	look.art_key = art_key
	return look


func _cost(generic: int, symbol: MmMana.Type) -> MmManaCost:
	var cost: MmManaCost = MmManaCost.new()
	cost.generic = generic
	cost.symbols = [symbol] as Array[MmMana.Type]
	return cost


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
