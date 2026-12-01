extends Control
## PROTOTYPE (card track, dividing among targets): throwaway. How the Hero divides a spell's
## counters or damage among its targets as it is cast (CR 601.2d: each target gets at least
## one), on a mock board with no engine, built from the real UI pieces. Two cards, switched
## with S:
## - Storm the Seedcore ({2}{G}{G}): "Distribute four +1/+1 counters among up to four target
##   creatures you control. Creatures you control gain vigilance and trample until end of
##   turn." The Hero's five creatures can be targets.
## - Monstrous Onslaught ({3}{G}{G}): "Monstrous Onslaught deals X damage divided as you
##   choose among any number of target creatures, where X is the greatest power among
##   creatures you control as you cast this spell." Craw Wurm makes X 6, so at most six
##   targets; every creature can be one.
## The spell is on the stack, dashed, while it is cast. Nothing here is ported as it is; what
## the user signs off on is rebuilt test-first in ui/encounter/.
##
## A. Pick, then divide: targets are chosen as today ("Confirm targets"); then each target
##    carries a stepper, already divided (counters evenly, damage lethal first in the order
##    picked), and the Info Panel says how many are left. As combat damage is divided.
## B. Steppers on all: one step. Every creature that can be a target carries a stepper at 0;
##    raising one past 0 makes it a target, lowering it to 0 takes it back.
## C. Click to drop: one step. Each click on a glowing creature gives it one more, shown in
##    a chip on it; a right click takes one back. All on one creature is four clicks.
## D. Divide window: targets are chosen as today; then a window lists them, each with its
##    art, its name and a stepper, already divided as in A. The faces carry nothing.
## The Info Panel says only the prompt, with no hint under it (the user's sign-off). In
## every variant the faces show what the division would make (the counters and the
## raised power and toughness, or the damage, red once lethal); P turns that off. The Pass
## Button gives the division once nothing is left; then the spell is cast, and each target
## carries the spell's dashed Stack Mark and a chip with its share.
##
## Run: godot --path . res://prototypes/divide_among_targets/divide_among_targets.tscn
## Keys: ← → switch variant, S switches the card, P the preview, R resets.
## For a picture: add -- --variant=A [--card=onslaught] [--step=targets|divide|cast]
##   [--picks=h1,h2,v0] [--shares=h1:2,h2:1] [--no-preview] [--point=h1] --shot=/absolute/path.png

const VARIANTS: Array[String] = ["A", "B", "C", "D"]
const VARIANT_NAMES: Dictionary[String, String] = {
	"A": "Pick, then divide",
	"B": "Steppers on all",
	"C": "Click to drop",
	"D": "Divide window",
}
const SCREEN: Vector2 = Vector2(1920, 1080)
const TARGET: Color = Color("#ff5a2a")
const PICKED: Color = Color.WHITE
const STACK_COLOR: Color = Color("#7be36a")
const COUNTER_LIGHT: Color = Color("#9be38a")
const CARDS: String = "res://content/cards/"
const FOREST: String = CARDS + "alpha/forest.tres"
const PLAINS: String = CARDS + "alpha/plains.tres"
const MOUNTAIN: String = CARDS + "alpha/mountain.tres"
const HERO_CREATURES: Array[String] = [CARDS + "alpha/llanowar_elves.tres", CARDS + "alpha/grizzly_bears.tres",
	CARDS + "alpha/ironroot_treefolk.tres", CARDS + "alpha/giant_spider.tres", CARDS + "alpha/craw_wurm.tres"]
const VILLAIN_CREATURES: Array[String] = [CARDS + "alpha/serra_angel.tres", CARDS + "alpha/hill_giant.tres",
	CARDS + "alpha/savannah_lions.tres", CARDS + "alpha/white_knight.tres"]
const HAND: Array[String] = [CARDS + "alpha/giant_growth.tres", CARDS + "alpha/forest.tres"]
const LIBRARY_COUNT: int = 29
const STORM: Dictionary = {
	"name": "Storm the Seedcore", "cost": "{2}{G}{G}", "is_damage": false, "amount": 4, "most": 4,
	"prompt": "Distribute four +1/+1 counters", "confirm": "Distribute counters",
}
const ONSLAUGHT: Dictionary = {
	"name": "Monstrous Onslaught", "cost": "{3}{G}{G}", "is_damage": true, "amount": 6, "most": 6,
	"prompt": "Divide 6 damage", "confirm": "Assign damage",
}
const NUMBER_WORDS: Array[String] = ["zero", "one", "two", "three", "four", "five", "six"]

var _variant: String = "A"
var _card: Dictionary = STORM
## "targets" (A and D only), "divide" or "cast".
var _step: String = "targets"
## The creatures picked, in the order picked: "h2" is the Hero's third, "v0" the Villain's
## first.
var _picks: Array[String] = []
## How much each creature is given; a creature not listed is given none.
var _shares: Dictionary[String, int] = {}
var _is_preview: bool = true
## The creature the cursor is on, for a picture: it brightens as under the real cursor.
var _pointed: String = ""

var _regions: Dictionary[String, Rect2] = {}
var _layer: Control
var _faces: Dictionary[String, BattlefieldFace] = {}


func _ready() -> void:
	_regions = EncounterLayout.regions(SCREEN)
	var shot: String = ""
	var step: String = ""
	var given_shares: bool = false
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shot="):
			shot = argument.trim_prefix("--shot=")
		elif argument.begins_with("--variant="):
			_variant = argument.trim_prefix("--variant=")
		elif argument == "--card=onslaught":
			_card = ONSLAUGHT
		elif argument.begins_with("--step="):
			step = argument.trim_prefix("--step=")
		elif argument.begins_with("--picks="):
			for key: String in argument.trim_prefix("--picks=").split(","):
				_picks.append(key)
		elif argument.begins_with("--shares="):
			given_shares = true
			for pair: String in argument.trim_prefix("--shares=").split(","):
				_shares[pair.get_slice(":", 0)] = int(pair.get_slice(":", 1))
				if not _picks.has(pair.get_slice(":", 0)):
					_picks.append(pair.get_slice(":", 0))
		elif argument == "--no-preview":
			_is_preview = false
		elif argument.begins_with("--point="):
			_pointed = argument.trim_prefix("--point=")
	if shot != "":
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	_step = _first_step()
	if step != "":
		_step = step
	if _step != "targets" and _picks_first() and not given_shares:
		_split()
	_rebuild()
	if shot != "":
		await get_tree().create_timer(0.8).timeout
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_LEFT, KEY_RIGHT:
			var step: int = -1 if key.keycode == KEY_LEFT else 1
			_variant = VARIANTS[(VARIANTS.find(_variant) + step + VARIANTS.size()) % VARIANTS.size()]
			_reset()
		KEY_S:
			_card = ONSLAUGHT if _card == STORM else STORM
			_reset()
		KEY_P:
			_is_preview = not _is_preview
			_rebuild()
		KEY_R:
			_reset()


func _reset() -> void:
	_picks.clear()
	_shares.clear()
	_step = _first_step()
	_rebuild()


## Whether this variant picks the targets before dividing.
func _picks_first() -> bool:
	return _variant == "A" or _variant == "D"


func _first_step() -> String:
	return "targets" if _picks_first() else "divide"


# The division ---------------------------------------------------------------------------

func _amount() -> int:
	return _card["amount"]


func _most() -> int:
	return _card["most"]


func _is_damage() -> bool:
	return _card["is_damage"]


func _left() -> int:
	var given: int = 0
	for key: String in _shares:
		given += _shares[key]
	return _amount() - given


func _share(key: String) -> int:
	return _shares.get(key, 0)


## The creatures given some, in the order picked: the targets, in B and C.
func _targets() -> Array[String]:
	var found: Array[String] = []
	for key: String in _picks:
		if _share(key) > 0 or _step == "targets" or _picks_first():
			found.append(key)
	return found


## Whether the creature [param key] can be a target: Storm the Seedcore's are the Hero's own.
func _can_target(key: String) -> bool:
	return _is_damage() or key.begins_with("h")


## How the division starts once the targets are picked (A and D): one to each, then
## counters evenly, from the first picked; damage lethal to each in the order picked, and
## what is left to the first one still alive, as combat damage starts (CombatSelection).
func _split() -> void:
	_shares.clear()
	if _picks.is_empty():
		return
	for key: String in _picks:
		_shares[key] = 1
	var left: int = _amount() - _picks.size()
	if not _is_damage():
		var index: int = 0
		while left > 0:
			_shares[_picks[index % _picks.size()]] += 1
			left -= 1
			index += 1
		return
	for key: String in _picks:
		var lethal: int = _toughness(key)
		var more: int = mini(maxi(lethal - _shares[key], 0), left)
		_shares[key] += more
		left -= more
	if left > 0:
		var onto: String = _picks[0]
		for key: String in _picks:
			if _shares[key] < _toughness(key):
				onto = key
				break
		_shares[onto] += left


func _is_lethal(key: String) -> bool:
	return _is_damage() and _share(key) >= _toughness(key)


func _toughness(key: String) -> int:
	return _base_look(key).toughness


func _can_lower(key: String) -> bool:
	# Once picked, a target keeps at least one (CR 601.2d); in B it may go back to none.
	return _share(key) > (1 if _picks_first() else 0)


func _can_raise(key: String) -> bool:
	if _left() <= 0:
		return false
	return _share(key) > 0 or _picks_first() or _targets().size() < _most()


func _change(key: String, by: int) -> void:
	if by < 0 and not _can_lower(key) or by > 0 and not _can_raise(key):
		return
	_shares[key] = _share(key) + by
	if _shares[key] == 0:
		_shares.erase(key)
		if not _picks_first():
			_picks.erase(key)
	elif not _picks.has(key):
		_picks.append(key)
	_rebuild()


func _toggle_pick(key: String) -> void:
	if _picks.has(key):
		_picks.erase(key)
	elif _picks.size() < _most():
		_picks.append(key)
	_rebuild()


func _confirm_targets() -> void:
	if _picks.is_empty():
		return
	_split()
	_step = "divide"
	_rebuild()


func _confirm_division() -> void:
	if _left() == 0:
		_step = "cast"
		_rebuild()


# Building -------------------------------------------------------------------------------

func _rebuild() -> void:
	if _layer != null:
		_layer.queue_free()
	_layer = Control.new()
	_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_layer)
	_faces.clear()
	_build_board()
	_build_panels()
	_build_piles()
	_build_hand()
	_build_stack()
	_build_info()
	if _variant == "D" and _step == "divide":
		_build_divide_window()
	_build_switcher()


func _build_board() -> void:
	var back: ColorRect = ColorRect.new()
	back.color = Color("#161a21")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(back)
	for row: String in ["villain_lands", "villain_nonlands", "hero_nonlands", "hero_lands"]:
		_panel(_regions[row], Color("#1c212a"), Color("#2a303b"))
	_place_lands([MOUNTAIN, MOUNTAIN, PLAINS, PLAINS, PLAINS], _regions["villain_lands"], 0)
	var forests: Array[String] = []
	forests.resize(6)
	forests.fill(FOREST)
	_place_lands(forests, _regions["hero_lands"], 4 if _card == STORM else 5)
	_place_creatures("v", VILLAIN_CREATURES, _regions["villain_nonlands"])
	_place_creatures("h", HERO_CREATURES, _regions["hero_nonlands"])


func _place_lands(files: Array[String], row: Rect2, tapped: int) -> void:
	var height: float = row.size.y - 24.0
	var face_size: Vector2 = BattlefieldFace.size_for(height)
	var x: float = _row_start(files.size(), face_size.x, row)
	for index: int in files.size():
		var face: BattlefieldFace = BattlefieldFace.new()
		face.setup(_look(files[index]), height)
		face.position = Vector2(x, row.position.y + (row.size.y - face_size.y) / 2.0)
		_layer.add_child(face)
		face.show_turn(1.0 if index < tapped and _step == "cast" else 0.0)
		x += face_size.x + 16.0


func _place_creatures(side: String, files: Array[String], row: Rect2) -> void:
	var height: float = row.size.y - 24.0
	var face_size: Vector2 = BattlefieldFace.size_for(height)
	var x: float = _row_start(files.size(), face_size.x, row)
	for index: int in files.size():
		var key: String = side + str(index)
		var face: BattlefieldFace = BattlefieldFace.new()
		face.setup(_shown_look(key), height)
		face.position = Vector2(x, row.position.y + (row.size.y - face_size.y) / 2.0)
		_layer.add_child(face)
		_faces[key] = face
		_mark(key, face, face_size)
		x += face_size.x + 16.0


func _row_start(count: int, width: float, row: Rect2) -> float:
	return row.position.x + (row.size.x - (count * width + (count - 1) * 16.0)) / 2.0


## The creature as drawn: with the counters or damage it would be given, while dividing.
func _shown_look(key: String) -> CardLook:
	var look: CardLook = _base_look(key)
	var share: int = _share(key)
	if not _is_preview or _step != "divide" or share == 0:
		return look
	if _is_damage():
		look.damage_marked = share
	else:
		look.counters[MmCounter.Kind.PLUS_ONE_PLUS_ONE] = share
		look.power += share
		look.toughness += share
	return look


func _base_look(key: String) -> CardLook:
	var files: Array[String] = HERO_CREATURES if key.begins_with("h") else VILLAIN_CREATURES
	return _look(files[int(key.substr(1))])


## What the decision draws on creature [param key].
func _mark(key: String, face: BattlefieldFace, face_size: Vector2) -> void:
	if not _can_target(key):
		return
	var is_picked: bool = _picks.has(key) and (_step == "targets" or _picks_first() or _share(key) > 0)
	if key == _pointed:
		face.modulate = ClickCatcher.BRIGHT
	match _step:
		"targets":
			BorderEffects.add_glow(face, face_size, PICKED if is_picked else TARGET)
			ClickCatcher.add(face, face_size).clicked.connect(_toggle_pick.bind(key))
		"divide":
			match _variant:
				"A":
					if is_picked:
						BorderEffects.add_pointer(face, face_size)
						_add_stepper(face, EncounterLayout.stepper_rect(face_size), key)
				"B":
					BorderEffects.add_glow(face, face_size, PICKED if is_picked else TARGET)
					_add_stepper(face, EncounterLayout.stepper_rect(face_size), key)
				"C":
					var can_take: bool = _can_raise(key)
					if is_picked or can_take:
						BorderEffects.add_glow(face, face_size, PICKED if is_picked else TARGET)
					if is_picked:
						face.add_child(_share_chip(key, EncounterLayout.stepper_rect(face_size)))
					var catcher: DropCatcher = DropCatcher.new()
					catcher.size = face_size
					catcher.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_take or is_picked else Control.CURSOR_ARROW
					catcher.added.connect(_change.bind(key, 1))
					catcher.taken.connect(_change.bind(key, -1))
					face.add_child(catcher)
				"D":
					if is_picked:
						BorderEffects.add_pointer(face, face_size)
		"cast":
			if _share(key) > 0:
				BorderEffects.add_mark(face, face_size, STACK_COLOR, true)
				face.add_child(_share_chip(key, EncounterLayout.stepper_rect(face_size)))


func _add_stepper(host: Control, box: Rect2, key: String) -> void:
	var stepper: DamageStepper = DamageStepper.new(box, _share(key), _is_lethal(key), _can_lower(key), _can_raise(key))
	stepper.lowered.connect(_change.bind(key, -1))
	stepper.raised.connect(_change.bind(key, 1))
	host.add_child(stepper)


## The chip with creature [param key]'s share: "+2" counters, or "3" damage, red once lethal.
func _share_chip(key: String, box: Rect2) -> Control:
	var width: float = 56.0
	var chip: Panel = CardShapes.rounded(Vector2(width, box.size.y), 7, Color(0, 0, 0, 0.82))
	chip.position = Vector2(box.position.x + (box.size.x - width) / 2.0, box.position.y)
	var text: Label = _label(("%d" if _is_damage() else "+%d") % _share(key), 24,
		DamageStepper.LETHAL if _is_lethal(key) else (Color.WHITE if _is_damage() else COUNTER_LIGHT), Vector2.ZERO)
	text.size = chip.size
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(text)
	return chip


func _build_panels() -> void:
	for side: String in ["villain", "hero"]:
		var box: Rect2 = _regions[side + "_panel"]
		var panel: Panel = _panel(box)
		var parts: Dictionary[String, Rect2] = EncounterLayout.panel(box)
		panel.add_child(_label("Ajani, Strength of the Pride" if side == "villain" else "Jackson", 22, Color.WHITE,
			parts["name"].position - box.position + Vector2(20, 0)))
		var portrait: Panel = _panel(parts["portrait"], Color("#2b3140"))
		portrait.add_child(_label("(portrait)", 16, Color(1, 1, 1, 0.3), Vector2(40, 80)))
		_layer.add_child(_label("20", 34, Color.WHITE, parts["life"].position))


func _build_piles() -> void:
	for pile: String in ["villain_exile", "villain_graveyard", "villain_library", "hero_library", "hero_graveyard", "hero_exile"]:
		var rect: Rect2 = _regions[pile]
		_panel(EncounterLayout.zone_plates(_regions)[pile], Color("#1c212a"), Color("#2a303b"))
		var width: float = EncounterLayout.PILE_HEIGHT * CardGeometry.ASPECT
		var card: Rect2 = Rect2(rect.get_center().x - width / 2.0, rect.position.y, width, EncounterLayout.PILE_HEIGHT)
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


func _build_hand() -> void:
	var hand: Rect2 = _regions["hero_hand"]
	var height: float = EncounterLayout.HAND_CARD_HEIGHT
	var width: float = height * CardGeometry.ASPECT
	var x: float = hand.get_center().x - (HAND.size() * width + (HAND.size() - 1) * 10.0) / 2.0
	for file: String in HAND:
		var face: CardFace = CardFace.new()
		face.setup(_look(file), height)
		face.position = Vector2(x, SCREEN.y - height * EncounterLayout.HAND_HIDDEN)
		_layer.add_child(face)
		x += width + 10.0


## The spell is on the stack while it is cast (CR 601.2a): dashed until it is.
func _build_stack() -> void:
	var window: ZoneWindow = ZoneWindow.new("Stack", false, Color("#8a93a6"))
	window.size = Vector2(460, 140)
	window.position = Vector2(_regions["battlefield"].end.x - 480.0, 110)
	_layer.add_child(window)
	window.show_title("Stack (1)")
	window.open()
	var detail: String = "Your sorcery" if _step == "cast" else "Being cast"
	window.body().add_child(StackEntry.new("", _card["name"], detail, STACK_COLOR, _step != "cast"))


# The question -----------------------------------------------------------------------------

func _build_info() -> void:
	var box: Rect2 = _regions["info"]
	var info: Control = Control.new()
	info.position = box.position
	info.size = box.size
	_layer.add_child(info)
	info.add_child(CardShapes.rounded(box.size, 8, Color("#2c323c")))
	info.add_child(CardShapes.outline(box.size, 8, 2, InfoPanel.BORDER))
	var inside: float = box.size.x - 24.0
	var prompt: SymbolLabel = SymbolLabel.new()
	prompt.set_font_size(18)
	prompt.position = Vector2(12, 8)
	prompt.size = Vector2(inside, 50)
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(prompt)
	var pass_button: PassButton = PassButton.new()
	pass_button.place(_regions["pass"])
	_layer.add_child(pass_button)
	match _step:
		"targets":
			prompt.write("Choose up to %s targets for %s (%d of %d)" % [NUMBER_WORDS[_most()], _card["name"], _picks.size(), _most()])
			pass_button.show_confirm("Confirm targets", not _picks.is_empty())
			pass_button.pressed.connect(_confirm_targets)
		"divide":
			var among: String = " among your targets" if _picks_first() else " for " + _card["name"]
			prompt.write(_card["prompt"] + among)
			info.add_child(DamageStepper.left_chip(Rect2(12, box.size.y - 44, 112, 36), _left()))
			pass_button.show_confirm(_card["confirm"], _left() == 0)
			pass_button.pressed.connect(_confirm_division)
		"cast":
			prompt.write("Your priority\nMain 1, your turn")
			pass_button.show_pass(true)
	_add_cancel(info, box)


## While cast, the Hero can still go back on it (CR 601.2 is undone), as with any target.
func _add_cancel(info: Control, box: Rect2) -> void:
	if _step == "cast":
		return
	var cancel: Button = Button.new()
	cancel.text = "Cancel"
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.position = Vector2(box.size.x - 12 - 104, box.size.y - 44)
	cancel.size = Vector2(104, 36)
	cancel.add_theme_font_size_override("font_size", 18)
	cancel.pressed.connect(_reset)
	info.add_child(cancel)


## D: the targets in a window, each with its art, name and stepper.
func _build_divide_window() -> void:
	var window: ZoneWindow = ZoneWindow.new("Divide", false, Color("#8a93a6"))
	var row_height: float = 64.0
	window.size = Vector2(460, ZoneWindow.BAR_HEIGHT + 20.0 + _picks.size() * (row_height + 6.0))
	window.position = Vector2(_regions["battlefield"].end.x - 480.0, 270)
	_layer.add_child(window)
	window.show_title("%s: %s" % [_card["name"], "%d counters" % _amount() if not _is_damage() else "%d damage" % _amount()])
	window.open()
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	window.body().add_child(rows)
	for key: String in _picks:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.custom_minimum_size = Vector2(0, row_height)
		rows.add_child(row)
		var look: CardLook = _base_look(key)
		var art: TextureRect = TextureRect.new()
		art.texture = ArtLibrary.shared().cropped(look.art_key, Vector2(row_height, row_height))
		art.custom_minimum_size = Vector2(row_height, row_height)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		row.add_child(art)
		var words: Label = _label("%s  %d/%d" % [look.name, look.power, look.toughness], 18, Color.WHITE, Vector2.ZERO)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		words.custom_minimum_size = Vector2(0, row_height)
		row.add_child(words)
		var holder: Control = Control.new()
		holder.custom_minimum_size = Vector2(EncounterLayout.STEPPER.x, row_height)
		row.add_child(holder)
		_add_stepper(holder, Rect2(Vector2(0, (row_height - EncounterLayout.STEPPER.y) / 2.0), EncounterLayout.STEPPER), key)


func _build_switcher() -> void:
	var bar: Panel = _panel(Rect2(_regions["hold"].position, Vector2(_regions["hold"].size.x, 64)), Color("#3a2a10"), Color("#f1dc9a"))
	bar.add_child(_label("PROTOTYPE ◀ %s ▶ %s\nS: %s  P: preview %s  R: reset" % [_variant, VARIANT_NAMES[_variant],
		_card["name"], "on" if _is_preview else "off"], 14, Color("#f1dc9a"), Vector2(10, 6)))


# Helpers ----------------------------------------------------------------------------------

func _look(file: String) -> CardLook:
	return CardLook.of_definition(load(file) as MmCardDefinition)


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


## C: a left click adds one, a right click takes one back.
class DropCatcher:
	extends Control

	signal added
	signal taken

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click == null or not click.pressed:
			return
		if click.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			added.emit()
		elif click.button_index == MOUSE_BUTTON_RIGHT:
			accept_event()
			taken.emit()
