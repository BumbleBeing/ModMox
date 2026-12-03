extends Control
## PROTOTYPE (milestone 27, the Chaos Node and its Dilemmas), steps 1 and 2: the layout, and
## making a Choice. It answers "how should a Chaos Node's scene look and answer?", and nothing
## else: only an in-memory debug run is changed, nothing is saved, and the three placeholder
## Dilemmas are made in this file, in the words the user agreed before it was built.
## Throwaway: it stays here until
## milestone 27's port, which is test-first in ui/, then goes to a throwaway branch,
## prototype/chaos-node, and is deleted.
##
## CHOSEN at step 1's review: side by side, the Choices in a column centered in the room under
## the picture, on the Workshop's rimmed pane, and The Doppelganger at shade 2. It opens so;
## the other switches are kept as the record of what was chosen over.
##
## Step 2, making a Choice: a click on a Choice that can be taken applies its Consequences at
## once, the Run Bar's gold counting to its new amount as the Store's does and its Hearts
## changing, a Heart never above three. The Dilemma's words give way to the Choice's own words
## telling what happened, its picture to the Choice's own where it has one (the Cart's first
## Choice shows Samite Healer's art), and its Choices to any Item gained, as the Satchel writes
## an entry, and one button, Leave. Leave stands for going back to the Stage Map: here it
## brings the Dilemma back unanswered, as the next Chaos Node would, keeping the gold and
## Hearts. A Choice is turned off that would cost gold not held or the last Heart. The Wager's
## roll falls as the W switch says; how a fall is shown is step 3's. The Satchel and Deckbox
## buttons open nothing here.
##
## Step 3, a roll's fall (V, or --reveal=at-once, beat or picture): how a Choice that leaves a
## Consequence to chance shows it falling, of three. At once; a beat, the chosen Choice
## glowing and the others dimming for ROLL_SECONDS while the roll is out; and a beat and a
## picture, the picture after it being the fall's own (the Wager won shows Treasure Dredger's
## art). CHOSEN at step 3's review: a beat and a picture, and, for every Choice and for Leave,
## a crossfade: the Consequences apply, and what the Choice brought fades in over what was on
## the pane as that fades out, both over FADE_SECONDS, the Run Bar's gold counting meanwhile.
## A fade out and then in was tried first and changed at the review. The beat and the
## crossfade are at Blazing, scaled by the Game Speed, and nothing takes a click or a key
## until they are over.
##
## Step 4, cards, Hexes, Mods and the next encounter (C, or --bring=cards or picks): what the
## placeholder Choices bring, of three, their words staying as agreed. Gold, Hearts and Items,
## as before; cards and Mods (Grizzly Bears gained, a random card of the Active Deck lost and a
## random card gained, Sharp put on a random card); and Hexes, picks and the next encounter (a
## card of the Hero's choice losing itself or taking Feeble, a made-up Hex giving -1/-0, in the
## Collection Window, Feeble put on a random card, and each kind of Starting Condition for the
## next encounter). A card a Choice touched shows as its face under the words, a lost one
## dimmed, with what befell it across its middle: "Lost", "Hexed", "Modified" or "Gained". A
## Choice that needs a card opens the Collection Window, titled "Lose a Card" or
## "Choose a Card for the Hex", whose button, "Lose" or "Confirm", makes the Choice; closing it
## leaves the Dilemma unanswered. A Starting Condition held for the next encounter is a
## placeholder hourglass on the Run Bar between the gold and Satchel, its sentence in a panel
## while the cursor is on it. R gives back a fresh debug run.
##
## godot --path . res://prototypes/chaos_node/chaos_node.tscn -- --run-seed=7 --stage=red
##
## The scene: the Stage's ground, the Stage Map's own Run Bar across the top, and under it the
## Dilemma's title, its picture and its words, with its Choices as buttons along the foot of
## the screen. Each button reads only the Choice's own words, in bold: what the Hero does, never
## what it brings (changed at step 4's start, at the user's asking; through step 3 the stated
## Consequences were written out under the words). Gold is its Tier 1 amount grown with the
## debug run's Tier (--tier=N) as the Spoils' gold is.
##
## Keys, or the pill at the bottom:
##   Left and Right, or 1 to 4: the Dilemma. The Overturned Cart (three Choices), The
##     Stranger's Wager (two), A Quiet Grove (one), and the Cart at its wordiest.
##   A: the arrangement. Stacked (the title, the picture and the words one under another) or
##     side by side (the picture at the left, the title and the words at its right).
##   B: the Choices, in a row along the foot or in a column centered in the room under the
##     picture.
##   S: what the Dilemma stands on: parchment, the Workshop's rimmed pane, or the bare ground.
##   P: the picture. The card's art; The Doppelganger's Portrait, the Hero's own flipped to
##     face them, darkened and breathing at half their Breath Rate; or a Villain's Portrait.
##   D: how dark The Doppelganger is, of three.
##   O: the first Choice turned off, as one that cannot be taken is.
##   G: the gold held, 140, 30 or 0. E: the Hearts left, 3, 2 or 1.
##   W: whether the Wager's roll is won or lost. V: how a roll's fall is shown, of three.
##   C: what the Choices bring, of three.
##   H: hides the pill. R puts everything back as it began.
##
## For a picture: --dilemma=cart (wager, grove or wordy), --arrangement=stacked, --buttons=row,
## --surface=paper (or bare), --picture=doppelganger (or villain), --shade=1, --off, --pill,
## --bring=cards (or picks), --pick (picks the first card the Collection Window takes, after
## --choose), --hover-marker (the cursor on the first marker),
## --gold=30, --hearts=1, --fall=lost, --reveal=beat (or at-once, or picture), --paced (the
## beat and the gold's count in a picture), --choose=2 (a real click on the second Choice),
## --wait=1.5 (seconds before the picture, for a breath or the gold's count), and
## --screenshot=/absolute/path.png, which saves the picture, without the pill unless --pill is
## given, and quits.

enum Arrangement { STACKED, SIDE_BY_SIDE }
enum Buttons { ROW, COLUMN }
enum Surface { PAPER, PANE, BARE }
enum Picture { ART, DOPPELGANGER, VILLAIN }
enum Reveal { AT_ONCE, BEAT, BEAT_AND_PICTURE }

## A Choice as the prototype holds it: its own words and its stated Consequences, each a
## Dictionary {"kind": ..., "amount": ...}. What is left to chance is not held here.
class Choice:
	var words: String
	var stated: Array[Dictionary]
	## Its words telling what happened, and those for a roll that was lost.
	var after: String = ""
	var after_lost: String = ""
	## The art its picture gives way to once it is made, or none.
	var art: String = ""
	## What a won roll gives besides what is stated; nothing is left to chance without it.
	var on_win: Array[Dictionary] = []
	## The art a won roll's picture fades in to, when a fall has a picture of its own.
	var art_won: String = ""

	func _init(choice_words: String, consequences: Array[Dictionary]) -> void:
		words = choice_words
		stated = consequences

	## Sets what is told once the Choice is made, and returns it.
	func told(after_words: String, art_key: String = "") -> Choice:
		after = after_words
		art = art_key
		return self

	## Sets what a won roll gives and what is told when the roll is lost, and returns it.
	func rolled(won: Array[Dictionary], lost_words: String, won_art: String = "") -> Choice:
		on_win = won
		after_lost = lost_words
		art_won = won_art
		return self


class ProtoDilemma:
	var title: String
	var art: String
	var words: String
	var choices: Array[Choice]

	func _init(dilemma_title: String, art_key: String, dilemma_words: String, offered: Array[Choice]) -> void:
		title = dilemma_title
		art = art_key
		words = dilemma_words
		choices = offered


## The Cart's words for what happened, which its wordiest version shares.
const CART_HELPED: String = "Together you heave the cart back onto its wheels. The peddler presses a stoppered vial into your hand."
const CART_ROBBED: String = "You fill your pockets while the peddler shouts for help. A passing guard's cudgel catches you as you flee."
const CART_LEFT: String = "You leave the peddler to the road."
## The Store's Collection Window, put to a Dilemma's use: its title and button word set after
## it is built, the cards it takes asked of [member accepts], and its button making the Choice
## with the card selected. The port gives the window these uses of its own.
class PickWindow extends CollectionWindow:
	var is_losing: bool = false
	var accepts: Callable = func(_card: DeckbuilderCard) -> bool: return true

	func set_words(title: String, word: String) -> void:
		_title.text = title
		((_confirm.get_node("Row") as Node).get_node("Word") as Label).text = word
		_show_foot()

	func _can_take(card: DeckbuilderCard) -> bool:
		return bool(accepts.call(card))

	func _show_foot() -> void:
		_decks_line.text = currently_in(_decks_of(_selected)) if is_losing and _selected != null else ""
		StoreLook.set_button_price(_confirm, -1, true, _selected != null)

	func _on_confirm() -> void:
		if _selected == null:
			return
		picked.emit(_selected)
		close()


enum Bring { ITEMS, CARDS, PICKS }

const DILEMMA_FLAGS: Array[String] = ["cart", "wager", "grove", "wordy"]
const BRING_NAMES: Dictionary[Bring, String] = {
	Bring.ITEMS: "gold, Hearts and Items", Bring.CARDS: "cards and Mods",
	Bring.PICKS: "Hexes, picks and the next encounter",
}
const BRING_FLAGS: Array[String] = ["items", "cards", "picks"]
const GRIZZLY_BEARS: String = "res://content/cards/alpha/grizzly_bears.tres"
const SHARP: String = "res://content/mods/sharp.tres"
const STRONG: String = "res://content/mods/strong.tres"
const SEERS_CUIRASS: String = "res://content/armor/seers_cuirass.tres"
## The words agreed at step 4's start.
const LOSE_TITLE: String = "Lose a Card"
const LOSE_WORD: String = "Lose"
const HEX_TITLE: String = "Choose a Card for the Hex"
const HEX_WORD: String = "Confirm"
## How tall a touched card's face stands under the words, 250 at first and a fifth larger
## at step 4's review.
const TOUCHED_HEIGHT: float = 300.0
const LOST_DIM: Color = Color(0.45, 0.45, 0.45)
## The word across a touched card's face, by what the Choice did to it, as the user gave them at
## step 4's review.
const STATUS_WORDS: Dictionary[String, String] = {
	"lost": "Lost", "hexed": "Hexed", "modified": "Modified", "gained": "Gained",
}
## The band the word stands on: the rim's near-black, a little see-through.
const STATUS_BAND: Color = Color(0.078, 0.09, 0.11, 0.85)
const STATUS_BAND_HEIGHT: float = 52.0
const STATUS_SIZE: int = 32
## The widest a marker's panel grows before its sentence wraps.
const MARKER_PANEL_MOST: float = 520.0
const ARRANGEMENT_NAMES: Dictionary[Arrangement, String] = {
	Arrangement.STACKED: "stacked", Arrangement.SIDE_BY_SIDE: "side by side",
}
const BUTTONS_NAMES: Dictionary[Buttons, String] = { Buttons.ROW: "row", Buttons.COLUMN: "column" }
const SURFACE_NAMES: Dictionary[Surface, String] = {
	Surface.PAPER: "parchment", Surface.PANE: "rimmed pane", Surface.BARE: "bare ground",
}
const REVEAL_NAMES: Dictionary[Reveal, String] = {
	Reveal.AT_ONCE: "at once", Reveal.BEAT: "a beat", Reveal.BEAT_AND_PICTURE: "a beat and a picture",
}
const REVEAL_FLAGS: Array[String] = ["at-once", "beat", "picture"]
## How long a roll is out before it falls, one pulse of the chosen Choice (two at first,
## shortened at step 3's review), and how long the crossfade takes, at Blazing.
const ROLL_SECONDS: float = 0.4
const FADE_SECONDS: float = 0.25
## How bright the chosen Choice glows at the top of its pulse while the roll is out, and how
## far the others dim.
const ROLL_GLOW: Color = Color(1.35, 1.35, 1.35)
const ROLL_DIM: float = 0.3
const PICTURE_NAMES: Dictionary[Picture, String] = {
	Picture.ART: "card art", Picture.DOPPELGANGER: "The Doppelganger", Picture.VILLAIN: "a Villain",
}
## Where the Dilemma stands: under the Run Bar, a margin in from every edge of the screen.
const SCREEN: Vector2 = Vector2(1920, 1080)
const MARGIN: Vector2 = Vector2(240, 32)
const PAD: int = 40
const TITLE_SIZE: int = 44
const WORDS_SIZE: int = 28
const CHOICE_SIZE: int = 24
const CONSEQUENCE_SIZE: int = 20
const GAP: int = 24
const BUTTON_GAP: int = 24
## A Choice is at most this wide in a row, and this wide in a column.
const ROW_BUTTON_MOST: int = 520
const COLUMN_BUTTON: int = 900
## The text on a Choice's plate is kept this far in from its edges; more at the foot, where
## the Steel Frame's lip is.
const BUTTON_SIDE_PAD: int = 24
const BUTTON_TOP_PAD: int = 12
const BUTTON_FOOT_PAD: int = 20
const TEXT: Color = StoreLook.TEXT
const CONSEQUENCE_TEXT: Color = Color8(206, 211, 222)
const INK: Color = StoreLook.INK
## The picture's set-in frame: the Satchel's slot ground and edge.
const FRAME_GROUND: Color = Color("#221c1c")
const FRAME_EDGE: Color = Color("#14171c")
const FRAME_WIDTH: int = 4
## The art's box, and a Portrait's side (whole multiples of its 32 pixels), for each
## arrangement and way of standing the Choices.
const ART_BOXES: Dictionary[String, Vector2] = {
	"stacked row": Vector2(560, 409), "stacked column": Vector2(384, 280),
	"side by side row": Vector2(760, 555), "side by side column": Vector2(720, 526),
}
const PORTRAIT_SIDES: Dictionary[String, int] = {
	"stacked row": 384, "stacked column": 288, "side by side row": 544, "side by side column": 512,
}
## Stacked, the words are kept to this width under the picture, so a long paragraph wraps
## into even lines.
const STACKED_WORDS_WIDTH: int = 1200
## The gold the debug run is shown holding, so the Run Bar reads as it would in a run.
const SHOWN_GOLD: int = 140
## The Hero is Urza until Heroes have their own (PlayerPortraits); a Villain's for the third
## picture.
const HERO_PORTRAIT: String = "res://ui/sprites/portraits/urza_academy_headmaster.png"
const VILLAIN_PORTRAIT: String = "res://ui/sprites/portraits/brimaz_king_of_oreskos.png"
## The Doppelganger breathes at this share of the Hero's Breath Rate.
const DOPPELGANGER_RATE: float = 0.5
## Three ways of darkening The Doppelganger, from dim to a shadow.
const SHADES: Array[Color] = [Color(0.62, 0.6, 0.7), Color(0.44, 0.42, 0.54), Color(0.3, 0.27, 0.4)]
## The starting life a breath is measured against; the Portrait is never hurt here.
const LIFE: int = 20
const LEAVE: String = "Leave"
const LEAVE_WIDTH: int = 360
const GOLD_STEPS: Array[int] = [140, 30, 0]
const MODS: String = "res://content/mods/"
const BIG_GULP: String = "res://content/potions/big_gulp.tres"
const GAINED_WIDTH: int = 900

var _dilemmas: Array[ProtoDilemma] = []
var _index: int = 0
var _arrangement: Arrangement = Arrangement.SIDE_BY_SIDE
var _buttons: Buttons = Buttons.COLUMN
var _surface: Surface = Surface.PANE
var _picture: Picture = Picture.ART
var _shade: int = 1
var _is_first_off: bool = false
var _is_pill_shown: bool = true
var _run: Run = null
var _tier: int = Run.FIRST_TIER
var _holder: Control = null
var _pill_layer: Control = null
var _state_label: Label = null
var _portrait: BreathingPortrait = null
var _breath: Breath = null
var _breath_values: BreathValues = null
var _bar: RunBar = null
## The Choice made, or -1 while the Dilemma is unanswered.
var _chosen: int = -1
var _is_fall_lost: bool = false
## The Items the Choice gave, as the Satchel writes them.
var _gained: Array[SatchelEntry] = []
var _choice_buttons: Array[Button] = []
var _leave_button: Button = null
var _times_left: int = 0
var _is_paced: bool = true
var _bring: Bring = Bring.ITEMS
var _arguments: PackedStringArray = []
## The card picked in the Collection Window for the Choice being made, or null.
var _picked: DeckbuilderCard = null
## The cards the Choice touched: {"card": DeckbuilderCard, "status": "lost", "hexed",
## "modified" or "gained"}.
var _touched: Array[Dictionary] = []
## The sentences of the Starting Conditions held for the next encounter, and their markers.
var _markers: Array[String] = []
var _marker_nodes: Array[Control] = []
var _marker_panel: PanelContainer = null
var _feeble: Mod = null
var _pick_window: PickWindow = null
var _reveal: Reveal = Reveal.BEAT_AND_PICTURE
var _speed: GameSpeed.Speed = GameSpeed.Speed.NORMAL
## Whether a Choice or Leave is being made: its beat and fades are under way, and nothing
## takes a click or a key.
var _is_rolling: bool = false
## What stands on the pane, which fades out and in after a Choice and after Leave.
var _content: Control = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var picture: String = EncounterScreen.screenshot_path(arguments)
	_is_pill_shown = picture == "" or arguments.has("--pill")
	for argument: String in arguments:
		if argument.begins_with("--dilemma="):
			_index = maxi(0, DILEMMA_FLAGS.find(argument.trim_prefix("--dilemma=")))
		elif argument == "--arrangement=stacked":
			_arrangement = Arrangement.STACKED
		elif argument == "--buttons=row":
			_buttons = Buttons.ROW
		elif argument == "--surface=paper":
			_surface = Surface.PAPER
		elif argument == "--surface=bare":
			_surface = Surface.BARE
		elif argument == "--picture=doppelganger":
			_picture = Picture.DOPPELGANGER
		elif argument == "--picture=villain":
			_picture = Picture.VILLAIN
		elif argument.begins_with("--shade="):
			_shade = clampi(int(argument.trim_prefix("--shade=")) - 1, 0, SHADES.size() - 1)
		elif argument == "--off":
			_is_first_off = true
		elif argument == "--fall=lost":
			_is_fall_lost = true
		elif argument.begins_with("--reveal="):
			_reveal = maxi(0, REVEAL_FLAGS.find(argument.trim_prefix("--reveal="))) as Reveal
		elif argument.begins_with("--bring="):
			_bring = maxi(0, BRING_FLAGS.find(argument.trim_prefix("--bring="))) as Bring
	_arguments = arguments
	_feeble = _made_up_hex()
	_speed = GameSettings.load_from(GameSettings.PATH).game_speed
	_is_paced = picture == "" or arguments.has("--paced")
	_run = StageMapScreen.debug_run_from(arguments)
	_run.gold = SHOWN_GOLD
	for argument: String in arguments:
		if argument.begins_with("--gold="):
			_run.gold = int(argument.trim_prefix("--gold="))
		elif argument.begins_with("--hearts="):
			_run.hearts = clampi(int(argument.trim_prefix("--hearts=")), 1, Run.STARTING_HEARTS)
	_tier = _run.stage_visit.stage.tier
	for argument: String in arguments:
		if argument.begins_with("--tier="):
			_tier = clampi(int(argument.trim_prefix("--tier=")), Run.FIRST_TIER, Run.LAST_TIER)
	_breath_values = BreathValues.load_from()
	_dilemmas = _placeholders()
	add_child(StageIntro.ground_panel(_run.stage_visit.stage))
	_holder = Control.new()
	_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	_bar = RunBar.new()
	_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(_bar)
	_bar.show_run(_run)
	_rebuild()
	for argument: String in arguments:
		if argument.begins_with("--choose="):
			for frame: int in 3:
				await get_tree().process_frame
			var index: int = clampi(int(argument.trim_prefix("--choose=")) - 1, 0, _choice_buttons.size() - 1)
			_click_at(_choice_buttons[index].get_global_rect().get_center())
	if arguments.has("--pick"):
		for frame: int in 12:
			await get_tree().process_frame
		if _pick_window != null:
			for card: DeckbuilderCard in _pick_window.shown_cards():
				if not _pick_window.is_gray(card) and _pick_window.cell_of(card) != null:
					_click_at(_pick_window.cell_of(card).get_global_rect().get_center())
					break
			for frame: int in 3:
				await get_tree().process_frame
			_click_at(_pick_window.confirm_button().get_global_rect().get_center())
	if arguments.has("--hover-marker"):
		for frame: int in 12:
			await get_tree().process_frame
		if not _marker_nodes.is_empty():
			var motion: InputEventMouseMotion = InputEventMouseMotion.new()
			motion.position = _marker_nodes[0].get_global_rect().get_center()
			motion.global_position = motion.position
			get_viewport().push_input(motion, true)
	if picture != "":
		for argument: String in arguments:
			if argument.begins_with("--wait="):
				await get_tree().create_timer(float(argument.trim_prefix("--wait="))).timeout
		for frame: int in 6:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(picture)
		get_tree().quit()


func _process(delta: float) -> void:
	if _portrait != null and _breath != null:
		_breath.advance(delta, LIFE, LIFE)
		_portrait.show_growth(_breath.growth())
	if _state_label != null:
		_state_label.text = _state_text()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or _is_rolling:
		return
	match key.keycode:
		KEY_LEFT:
			_index = posmod(_index - 1, _dilemmas.size())
			_unanswer()
		KEY_RIGHT:
			_index = posmod(_index + 1, _dilemmas.size())
			_unanswer()
		KEY_1, KEY_2, KEY_3, KEY_4:
			_index = key.keycode - KEY_1
			_unanswer()
		KEY_G:
			_run.gold = GOLD_STEPS[(GOLD_STEPS.find(_run.gold) + 1) % GOLD_STEPS.size()]
			_bar.show_run(_run)
		KEY_E:
			_run.hearts = posmod(_run.hearts - 2, Run.STARTING_HEARTS) + 1
			_bar.show_run(_run)
		KEY_W:
			_is_fall_lost = not _is_fall_lost
		KEY_V:
			_reveal = posmod(_reveal + 1, Reveal.size()) as Reveal
		KEY_C:
			_bring = posmod(_bring + 1, Bring.size()) as Bring
			_dilemmas = _placeholders()
			_unanswer()
		KEY_A:
			_arrangement = posmod(_arrangement + 1, Arrangement.size()) as Arrangement
		KEY_B:
			_buttons = posmod(_buttons + 1, Buttons.size()) as Buttons
		KEY_S:
			_surface = posmod(_surface + 1, Surface.size()) as Surface
		KEY_P:
			_picture = posmod(_picture + 1, Picture.size()) as Picture
		KEY_D:
			_shade = posmod(_shade + 1, SHADES.size())
		KEY_O:
			_is_first_off = not _is_first_off
		KEY_H:
			_is_pill_shown = not _is_pill_shown
		KEY_R:
			_unanswer()
			_run = StageMapScreen.debug_run_from(_arguments)
			_run.gold = SHOWN_GOLD
			_markers = []
			_refresh_markers()
			_bar.show_run(_run)
			_is_fall_lost = false
			_index = 0
			_arrangement = Arrangement.SIDE_BY_SIDE
			_buttons = Buttons.COLUMN
			_surface = Surface.PANE
			_picture = Picture.ART
			_shade = 1
			_is_first_off = false
		_:
			return
	get_viewport().set_input_as_handled()
	_rebuild()


## The three placeholder Dilemmas, and the Cart at its wordiest, in the words agreed.
func _placeholders() -> Array[ProtoDilemma]:
	var cart: ProtoDilemma = ProtoDilemma.new("The Overturned Cart", "salt_road_packbeast",
		"A peddler's cart lies on its side in the ditch, its wares scattered across the road. The peddler sits beside it, clutching a bleeding arm.",
		[
			Choice.new("Help them right the cart.", _by_bring([{"kind": "random_potion"}],
				[{"kind": "card_named", "card": GRIZZLY_BEARS}], [{"kind": "hex_picked"}])).told(CART_HELPED, "samite_healer"),
			Choice.new("Take what you can carry.", _by_bring([{"kind": "gold", "amount": 90}, {"kind": "hearts", "amount": -1}],
				[{"kind": "random_card_lost"}, {"kind": "random_card"}], [{"kind": "card_lost_picked"}])).told(CART_ROBBED),
			Choice.new("Walk on.", _by_bring([], [], [{"kind": "hex_random"}])).told(CART_LEFT),
		])
	var wager: ProtoDilemma = ProtoDilemma.new("The Stranger's Wager", "jewel_thief",
		"A cloaked stranger rattles three bone dice in a cup. \"Fifty gold says you can't beat me,\" she says. Her smile is friendly. Her dice look worn.",
		[
			Choice.new("Roll against her.", [{"kind": "gold", "amount": -50}])
				.told("Your dice come up sixes. The stranger laughs, pays in full, and is gone before you can ask for a rematch.")
				.rolled(_by_bring([{"kind": "gold", "amount": 150}], [{"kind": "random_card"}], [{"kind": "next_mulligan"}]),
					"Her dice come up sixes. Again. She pockets your gold with a wink.",
					"treasure_dredger"),
			Choice.new("Decline the wager.", []).told("The stranger shrugs and rattles the cup at the next traveler."),
		])
	var grove: ProtoDilemma = ProtoDilemma.new("A Quiet Grove", "radiant_grove",
		"The trees part around a still pool, and the noise of the road falls away. For a moment, nothing is asked of you.",
		[Choice.new("Rest a while.", _by_bring([{"kind": "hearts", "amount": 1}], [{"kind": "mod_random_card"}],
			[{"kind": "next_life", "amount": 5}])).told("You wake rested, the light already moving through the branches.")])
	var wordy: ProtoDilemma = ProtoDilemma.new("The Overturned Cart", "salt_road_packbeast",
		"A peddler's cart lies on its side in the ditch, one wheel still turning, its wares scattered across the road: bolts of cloth, cracked jars, a birdcage with its door hanging open. The peddler sits beside it, clutching a bleeding arm and staring at the treeline, where something large moved a moment ago and has not moved since.",
		[
			Choice.new("Help the peddler right the cart and gather the wares.",
				_by_bring([{"kind": "gold", "amount": -40}, {"kind": "random_potion"}, {"kind": "random_mod"}],
					[{"kind": "mod_random_card"}, {"kind": "card_named", "card": GRIZZLY_BEARS}],
					[{"kind": "next_emblem"}])).told(CART_HELPED, "samite_healer"),
			Choice.new("Fill your pockets while the peddler is looking the other way.",
				_by_bring([{"kind": "gold", "amount": 90}, {"kind": "hearts", "amount": -1}, {"kind": "random_card_lost"}],
					[{"kind": "random_card_lost"}], [{"kind": "next_hand", "amount": 1}])).told(CART_ROBBED),
			Choice.new("Leave the peddler to the road and whatever is in the trees.", []).told(CART_LEFT),
		])
	return [cart, wager, grove, wordy]


## Of three lists of Consequences, the one for what the Choices bring now.
func _by_bring(items: Array[Dictionary], cards: Array[Dictionary], picks: Array[Dictionary]) -> Array[Dictionary]:
	match _bring:
		Bring.CARDS:
			return cards
		Bring.PICKS:
			return picks
	return items


## Feeble, a Creature Hex giving -1/-0, made up in memory from Strong until milestone 25 authors
## the Hexes. Nothing is saved.
func _made_up_hex() -> Mod:
	var made: Mod = (load(STRONG) as Mod).duplicate(true) as Mod
	made.name = "Feeble"
	made.is_hex = true
	made.mod_cost = null
	(made.augmentation[0] as AddPowerToughnessModification).power = -1
	return made


## The cards of the Active Deck, as the Collection holds them.
func _active_cards() -> Array[DeckbuilderCard]:
	var cards: Array[DeckbuilderCard] = []
	for id: int in _run.deckbox.active().card_ids:
		cards.append(_run.collection.card(id))
	return cards


func _one_of(cards: Array[DeckbuilderCard], salt: String) -> DeckbuilderCard:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash([_run.run_seed, _times_left, _index, salt])
	return cards[random.randi_range(0, cards.size() - 1)]


## The Collection Window's use a Choice needs, or "" for none.
func _pick_kind(choice: Choice) -> String:
	for consequence: Dictionary in choice.stated:
		var kind: String = str(consequence["kind"])
		if kind == "card_lost_picked" or kind == "hex_picked":
			return kind
	return ""


## The sentence a Starting Condition for the next encounter reads, in the words agreed.
func _next_sentence(consequence: Dictionary) -> String:
	var amount: int = int(consequence.get("amount", 0))
	match str(consequence["kind"]):
		"next_life":
			return "You start your next encounter with %d %s life." % [absi(amount), "more" if amount > 0 else "less"]
		"next_hand":
			return "Your opening hand in your next encounter has one fewer card."
		"next_mulligan":
			return "You start your next encounter with an extra free mulligan."
		"next_emblem":
			var armor: Armor = load(SEERS_CUIRASS) as Armor
			var line: String = StartingConditionText.lines_of(armor.starting_conditions)[0]
			return "In your next encounter, %s." % line.trim_suffix(".").replace("You get", "you get")
	return ""


## A Choice's stated Consequences written out, one sentence each, in their order. No button
## shows them since step 4's start; kept for the words step 4 may show elsewhere.
func _consequence_text(choice: Choice) -> String:
	var sentences: Array[String] = []
	for consequence: Dictionary in choice.stated:
		var amount: int = int(consequence.get("amount", 0))
		match str(consequence["kind"]):
			"gold":
				var grown: int = _grown_gold(absi(amount))
				sentences.append(("Gain %d gold." if amount > 0 else "Lose %d gold.") % grown)
			"hearts":
				var hearts: String = "Heart" if absi(amount) == 1 else "Hearts"
				sentences.append(("Gain %d %s." if amount > 0 else "Lose %d %s.") % [absi(amount), hearts])
			"random_potion":
				sentences.append("Gain a random Potion.")
			"random_mod":
				sentences.append("Gain a random Mod.")
			"random_card_lost":
				sentences.append("Lose a random card from your Active Deck.")
	return " ".join(sentences)


## Gold written at its Tier 1 amount, grown as the Spoils' gold is: each Tier adds half.
func _grown_gold(amount: int) -> int:
	return roundi(amount * (1.0 + 0.5 * (_tier - Run.FIRST_TIER)))


func _rebuild() -> void:
	for child: Node in _holder.get_children():
		_holder.remove_child(child)
		child.queue_free()
	_portrait = null
	_breath = null
	_choice_buttons = []
	_leave_button = null
	var dilemma: ProtoDilemma = _dilemmas[_index]
	var choice: Choice = dilemma.choices[_chosen] if _chosen != -1 else null
	var words_now: String = dilemma.words if choice == null else _told(choice)
	var art_now: String = dilemma.art if choice == null or choice.art == "" else choice.art
	if choice != null and _has_fall_picture(choice) and not _is_fall_lost:
		art_now = choice.art_won
	var place: Rect2 = Rect2(Vector2(MARGIN.x, RunBar.HEIGHT + MARGIN.y),
		Vector2(SCREEN.x - MARGIN.x * 2, SCREEN.y - RunBar.HEIGHT - MARGIN.y * 2))
	var surface: PanelContainer = _surface_panel()
	surface.position = place.position
	surface.size = place.size
	surface.custom_minimum_size = place.size
	_holder.add_child(surface)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", GAP)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(column)
	_content = column
	var key: String = "%s %s" % [ARRANGEMENT_NAMES[_arrangement], BUTTONS_NAMES[_buttons]]
	var ink: Color = _ink()
	if _arrangement == Arrangement.STACKED:
		var title: Label = _text(dilemma.title, TITLE_SIZE, ink, true)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(title)
		var framed: Control = _framed_picture(art_now, key)
		framed.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(framed)
		var words: Label = _wrapped(words_now, WORDS_SIZE, ink, false)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.custom_minimum_size = Vector2(STACKED_WORDS_WIDTH, 0)
		words.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(words)
	else:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", PAD)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(row)
		var framed: Control = _framed_picture(art_now, key)
		framed.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(framed)
		var told: VBoxContainer = VBoxContainer.new()
		told.add_theme_constant_override("separation", GAP)
		told.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		told.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(told)
		told.add_child(_text(dilemma.title, TITLE_SIZE, ink, true))
		told.add_child(_wrapped(words_now, WORDS_SIZE, ink, false))
		# Side by side, an Item gained stands under the words, where there is room.
		if choice != null:
			var told_width: float = place.size.x - PAD * 3 - ART_BOXES[key].x - FRAME_WIDTH * 2
			for entry: SatchelEntry in _gained:
				told.add_child(_gained_entry(entry, told_width))
			if not _touched.is_empty():
				told.add_child(_touched_faces())
	# In a row the Choices stand along the foot; in a column, centered in the room left.
	column.add_child(_spacer())
	if choice == null:
		column.add_child(_choices(dilemma, place.size.x - PAD * 2))
	else:
		column.add_child(_answered())
	if _buttons == Buttons.COLUMN or choice != null:
		column.add_child(_spacer())
	_add_pill()


## Whether [param choice]'s fall shows a picture of its own as it falls.
func _has_fall_picture(choice: Choice) -> bool:
	return _reveal == Reveal.BEAT_AND_PICTURE and not choice.on_win.is_empty() and choice.art_won != ""


## Room that grows to fill what the column leaves, shared evenly with any other.
func _spacer() -> Control:
	var made: Control = Control.new()
	made.size_flags_vertical = Control.SIZE_EXPAND_FILL
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


## What the Dilemma stands on, PAD in from its edges.
func _surface_panel() -> PanelContainer:
	var made: PanelContainer = null
	match _surface:
		Surface.PAPER:
			made = StoreLook.paper(Vector2(PAD, PAD))
		Surface.PANE:
			made = PanelContainer.new()
			made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var paint: Callable = func() -> void:
				var height: int = maxi(int(made.size.y), 64)
				if made.get_meta(&"painted_height", -1) == height:
					return
				made.set_meta(&"painted_height", height)
				var plate: StyleBoxTexture = WindowLook.plate(height).duplicate() as StyleBoxTexture
				plate.set_content_margin_all(PAD)
				made.add_theme_stylebox_override("panel", plate)
			paint.call()
			made.resized.connect(paint)
		Surface.BARE:
			made = PanelContainer.new()
			var empty: StyleBoxEmpty = StyleBoxEmpty.new()
			empty.set_content_margin_all(PAD)
			made.add_theme_stylebox_override("panel", empty)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


## Ink on parchment, light text on the pane, and on the bare ground whichever shows on it.
func _ink() -> Color:
	match _surface:
		Surface.PAPER:
			return INK
		Surface.PANE:
			return TEXT
	return INK if StageIntro.ground_of(_run.stage_visit.stage).get_luminance() > 0.5 else TEXT


## The picture in its set-in frame: the card's art cropped to the arrangement's box, or a
## breathing Portrait in a square.
func _framed_picture(art_key: String, key: String) -> Control:
	var frame: PanelContainer = PanelContainer.new()
	var edge: StyleBoxFlat = StyleBoxFlat.new()
	edge.bg_color = FRAME_GROUND
	edge.border_color = FRAME_EDGE
	edge.set_border_width_all(FRAME_WIDTH)
	edge.set_content_margin_all(FRAME_WIDTH)
	frame.add_theme_stylebox_override("panel", edge)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _picture == Picture.ART:
		var box: Vector2 = ART_BOXES[key]
		var art: TextureRect = TextureRect.new()
		art.texture = ArtLibrary.shared().cropped(art_key, box)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_SCALE
		art.custom_minimum_size = box
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(art)
		return frame
	var side: int = PORTRAIT_SIDES[key]
	var square: Control = Control.new()
	square.custom_minimum_size = Vector2(side, side)
	square.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(square)
	var path: String = HERO_PORTRAIT if _picture == Picture.DOPPELGANGER else VILLAIN_PORTRAIT
	var texture: Texture2D = load(path) as Texture2D
	_portrait = BreathingPortrait.new(Rect2(Vector2.ZERO, Vector2(side, side)))
	_portrait.set_texture(texture)
	square.add_child(_portrait)
	var breath_key: String = BreathValues.key_of(texture)
	var rate: float = _breath_values.rate_of(breath_key)
	if _picture == Picture.DOPPELGANGER:
		rate *= DOPPELGANGER_RATE
		_portrait.picture().flip_h = true
		_portrait.picture().modulate = SHADES[_shade]
	_breath = Breath.new(rate, _breath_values.intensity_of(breath_key))
	_breath.phase = 0.25
	return frame


## The Choices along the foot: in a row, sharing the width up to ROW_BUTTON_MOST each and
## the height of the tallest, or in a column, each COLUMN_BUTTON wide.
func _choices(dilemma: ProtoDilemma, width: float) -> Control:
	var count: int = dilemma.choices.size()
	var holder: BoxContainer = null
	var button_width: float = COLUMN_BUTTON
	if _buttons == Buttons.ROW:
		holder = HBoxContainer.new()
		button_width = minf((width - BUTTON_GAP * (count - 1)) / count, ROW_BUTTON_MOST)
	else:
		holder = VBoxContainer.new()
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.add_theme_constant_override("separation", BUTTON_GAP if _buttons == Buttons.ROW else 12)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index: int in count:
		var made: Button = _choice_button(dilemma.choices[index], button_width)
		made.disabled = (_is_first_off and index == 0) or not _can_take(dilemma.choices[index])
		made.pressed.connect(_choose.bind(index))
		_choice_buttons.append(made)
		if made.disabled:
			for child: Node in made.get_children():
				(child as CanvasItem).modulate = Color(1, 1, 1, 0.5)
		if _buttons == Buttons.COLUMN:
			made.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		holder.add_child(made)
	return holder


## A Choice's button in the Steel Frame: its words in bold, as tall as they need, and nothing
## of what it brings.
func _choice_button(choice: Choice, width: float) -> Button:
	var made: Button = Button.new()
	made.focus_mode = Control.FOCUS_NONE
	made.custom_minimum_size = Vector2(width, 0)
	var pad: MarginContainer = MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", BUTTON_SIDE_PAD)
	pad.add_theme_constant_override("margin_right", BUTTON_SIDE_PAD)
	pad.add_theme_constant_override("margin_top", BUTTON_TOP_PAD)
	pad.add_theme_constant_override("margin_bottom", BUTTON_FOOT_PAD)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	made.add_child(pad)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override("separation", 2)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(lines)
	var words: Label = _wrapped(choice.words, CHOICE_SIZE, TEXT, true)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lines.add_child(words)
	var fit: Callable = func() -> void:
		made.custom_minimum_size = Vector2(width, pad.get_combined_minimum_size().y)
	pad.minimum_size_changed.connect(fit)
	fit.call()
	SteelFrame.frame_as_sized(made, RunBar.BUTTON_FILL)
	return made


## Whether [param choice] can be taken: not if it would cost gold not held or the last Heart.
func _can_take(choice: Choice) -> bool:
	for consequence: Dictionary in choice.stated:
		var amount: int = int(consequence.get("amount", 0))
		match str(consequence["kind"]):
			"gold":
				if amount < 0 and _run.gold < _grown_gold(-amount):
					return false
			"hearts":
				if amount < 0 and _run.hearts + amount < 1:
					return false
			"random_card_lost":
				if _active_cards().is_empty():
					return false
			"card_lost_picked":
				if _run.collection.cards().is_empty():
					return false
			"hex_random":
				if not _active_cards().any(_feeble.is_applicable_to):
					return false
			"hex_picked":
				if not _run.collection.cards().any(_feeble.is_applicable_to):
					return false
			"mod_random_card":
				if not _active_cards().any((load(SHARP) as Mod).is_applicable_to):
					return false
	return true


## Makes the Choice at [param index]: its Consequences apply at once, and the scene tells what
## happened.
func _choose(index: int) -> void:
	if _chosen != -1 or _is_rolling:
		return
	var choice: Choice = _dilemmas[_index].choices[index]
	if not _can_take(choice):
		return
	var pick: String = _pick_kind(choice)
	if pick != "" and _picked == null:
		_open_pick(pick, index)
		return
	_is_rolling = true
	if not choice.on_win.is_empty() and _reveal != Reveal.AT_ONCE and _is_paced:
		await _roll(index)
	var gold_before: int = _run.gold
	_gained = []
	_touched = []
	var applied: Array[Dictionary] = choice.stated.duplicate()
	if not _is_fall_lost:
		applied.append_array(choice.on_win)
	for consequence: Dictionary in applied:
		_apply(consequence)
	_chosen = index
	_picked = null
	_bar.show_run(_run)
	_refresh_markers()
	_count_gold(gold_before)
	await _crossfade_rebuild()
	_is_rolling = false


## Opens the Collection Window for a Choice that needs a card: picking one makes the Choice
## at [param index] with it, and closing it leaves the Dilemma unanswered.
func _open_pick(kind: String, index: int) -> void:
	var window: PickWindow = PickWindow.new()
	window._run = _run
	window._use = CollectionWindow.Use.SELL
	window._ease_seconds = GameSpeed.seconds(Pacing.EASE_SECONDS, _speed) if _is_paced else 0.0
	window._count_seconds = 0.0
	window.is_losing = kind == "card_lost_picked"
	if not window.is_losing:
		window.accepts = _feeble.is_applicable_to
	add_child(window)
	window._build()
	window.set_words(LOSE_TITLE if window.is_losing else HEX_TITLE, LOSE_WORD if window.is_losing else HEX_WORD)
	window.picked.connect(func(card: DeckbuilderCard) -> void:
		_picked = card
		_choose(index))
	window.closed.connect(func() -> void: _pick_window = null)
	_pick_window = window


## Builds the pane again, what was on it fading out over the new as that fades in, both over
## FADE_SECONDS at the Game Speed; at once when not paced. The old stands on top, lifted off
## its pane, which is the same as the new one's, and takes no clicks.
func _crossfade_rebuild() -> void:
	var old: Control = _content
	var place: Rect2 = old.get_global_rect()
	old.get_parent().remove_child(old)
	_rebuild()
	if not _is_paced:
		old.queue_free()
		return
	add_child(old)
	old.position = place.position
	old.size = place.size
	old.propagate_call("set_mouse_filter", [Control.MOUSE_FILTER_IGNORE])
	_content.modulate.a = 0.0
	var seconds: float = GameSpeed.seconds(FADE_SECONDS, _speed)
	var tween: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(old, "modulate:a", 0.0, seconds)
	tween.tween_property(_content, "modulate:a", 1.0, seconds)
	await tween.finished
	old.queue_free()


## While a roll is out: the chosen Choice glows in one pulse and the others dim, for
## ROLL_SECONDS.
func _roll(index: int) -> void:
	_is_rolling = true
	var half: float = GameSpeed.seconds(ROLL_SECONDS, _speed) / 2.0
	for other: int in _choice_buttons.size():
		var button: Button = _choice_buttons[other]
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if other != index:
			button.create_tween().tween_property(button, "modulate:a", ROLL_DIM, half)
	var chosen: Button = _choice_buttons[index]
	var pulse: Tween = chosen.create_tween().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(chosen, "modulate", ROLL_GLOW, half)
	pulse.tween_property(chosen, "modulate", Color.WHITE, half)
	await pulse.finished


func _apply(consequence: Dictionary) -> void:
	var amount: int = int(consequence.get("amount", 0))
	match str(consequence["kind"]):
		"gold":
			_run.gold = maxi(0, _run.gold + signi(amount) * _grown_gold(absi(amount)))
		"hearts":
			# A Heart given back never raises the Hero above three.
			_run.hearts = clampi(_run.hearts + amount, 1, Run.STARTING_HEARTS)
		"random_potion":
			var held: HeldPotions = HeldPotions.new()
			held.add(load(BIG_GULP) as MmCardDefinition)
			_gained.append(SatchelEntries.potions_of(held)[0])
		"random_mod":
			var held: HeldMods = HeldMods.new()
			held.add(_a_random_mod())
			_gained.append(SatchelEntries.mods_of(held)[0])
		"random_card_lost", "card_lost_picked":
			var lost: DeckbuilderCard = _picked if _picked != null else _one_of(_active_cards(), "lost")
			_run.collection.remove(lost)
			_run.deckbox.forget(lost.id)
			_touched.append({"card": lost, "status": "lost"})
		"card_named", "random_card":
			var fresh: MmRunCard = MmRunCard.new()
			if consequence.has("card"):
				fresh.base = load(str(consequence["card"])) as MmCardDefinition
			else:
				var pool: Array[MmCardDefinition] = []
				for definition: MmCardDefinition in ContentCards.all():
					if not definition.supertypes.has(MmCardTypes.Supertype.BASIC) and definition.rarity != MmCardDefinition.Rarity.POWER_NINE:
						pool.append(definition)
				var random: RandomNumberGenerator = RandomNumberGenerator.new()
				random.seed = hash([_run.run_seed, _times_left, _index, "card"])
				fresh.base = pool[random.randi_range(0, pool.size() - 1)]
			_touched.append({"card": _run.collection.add(fresh), "status": "gained"})
		"hex_random", "hex_picked", "mod_random_card":
			var mod: Mod = load(SHARP) as Mod if str(consequence["kind"]) == "mod_random_card" else _feeble
			var target: DeckbuilderCard = _picked
			if target == null:
				var fits: Array[DeckbuilderCard] = []
				for card: DeckbuilderCard in _active_cards():
					if mod.is_applicable_to(card):
						fits.append(card)
				target = _one_of(fits, str(consequence["kind"]))
			target.attach(mod)
			_touched.append({"card": target, "status": "hexed" if mod.is_hex else "modified"})
		"next_life", "next_hand", "next_mulligan", "next_emblem":
			_markers.append(_next_sentence(consequence))


## A Mod drawn evenly from Content's, never a Hex and never a Unique one.
func _a_random_mod() -> Mod:
	var mods: Array[Mod] = []
	for file: String in DirAccess.get_files_at(MODS):
		if file.ends_with(".tres"):
			var mod: Mod = load(MODS + file) as Mod
			if not mod.is_hex and mod.rarity != Mod.Rarity.UNIQUE:
				mods.append(mod)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash([_run.run_seed, _times_left, "prototype mod"])
	return mods[random.randi_range(0, mods.size() - 1)]


## The Run Bar's gold counted from [param before] to what is held now, as the Store counts it.
## The Run Bar has no way to count yet, so this reaches into it; the port gives it one.
func _count_gold(before: int) -> void:
	if not _is_paced or before == _run.gold:
		return
	var count: Label = _bar.get("_gold") as Label
	count.text = str(before)
	var speed: GameSpeed.Speed = GameSettings.load_from(GameSettings.PATH).game_speed
	StoreLook.count_gold(count, _run.gold, GameSpeed.seconds(StoreLook.COUNT_SECONDS, speed))


## The words telling what [param choice] did: those for a lost roll if it rolled and lost.
func _told(choice: Choice) -> String:
	if _is_fall_lost and choice.after_lost != "":
		return choice.after_lost
	return choice.after


## What stands where the Choices stood once one is made: Leave, and stacked, each Item gained
## as the Satchel writes an entry above it.
func _answered() -> Control:
	var holder: VBoxContainer = VBoxContainer.new()
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.add_theme_constant_override("separation", 12)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _arrangement == Arrangement.STACKED:
		for entry: SatchelEntry in _gained:
			var shown: Control = _gained_entry(entry, GAINED_WIDTH)
			shown.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			holder.add_child(shown)
	var leave: Button = _choice_button(Choice.new(LEAVE, []), LEAVE_WIDTH)
	leave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	leave.pressed.connect(_leave)
	_leave_button = leave
	holder.add_child(leave)
	return holder


## An Item gained, on parchment as the Satchel writes its entry: its picture, then its name,
## its type line and what it does.
func _gained_entry(entry: SatchelEntry, entry_width: float) -> Control:
	var panel: PanelContainer = StoreLook.paper(Vector2(14, 12))
	panel.custom_minimum_size = Vector2(entry_width, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var tile: Control = Control.new()
	tile.custom_minimum_size = Vector2(SatchelLook.TILE_SIDE, SatchelLook.TILE_SIDE)
	tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if entry.potion != null:
		tile.add_child(PotionArt.new(entry.potion.resource_path.get_file().get_basename(), SatchelLook.TILE_SIDE,
			false, entry.potion.rarity))
	else:
		var icon: TextureRect = ModIcon.still(entry.mod.rarity)
		icon.position = Vector2(SatchelLook.ICON_SCALE, SatchelLook.ICON_SCALE)
		icon.size = Vector2(SatchelLook.ICON_SIDE, SatchelLook.ICON_SIDE)
		tile.add_child(icon)
	row.add_child(tile)
	var writing: VBoxContainer = VBoxContainer.new()
	writing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	writing.add_theme_constant_override("separation", 2)
	writing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var width: float = entry_width - 28 - SatchelLook.TILE_SIDE - 14
	writing.add_child(StoreLook.wrapped(entry.name, 24, StoreLook.INK, true, width))
	writing.add_child(StoreLook.wrapped(entry.type_line, 18, StoreLook.INK_MUTED, false, width))
	for line: String in entry.lines:
		writing.add_child(StoreLook.words(line, 18, StoreLook.INK, width))
	row.add_child(writing)
	return panel


## The faces of the cards the Choice touched, side by side and centered under the words: a
## gained card as it is, one that took a Hex or Mod as it is now, and a lost one dimmed, each
## with its word across its middle.
func _touched_faces() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card_size: Vector2 = Vector2(roundf(TOUCHED_HEIGHT * CardGeometry.ASPECT), TOUCHED_HEIGHT)
	for touched: Dictionary in _touched:
		var holder: Control = Control.new()
		holder.custom_minimum_size = card_size
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var face: CardFace = DeckbuilderFace.make(touched["card"] as DeckbuilderCard, TOUCHED_HEIGHT)
		if str(touched["status"]) == "lost":
			face.modulate = LOST_DIM
		holder.add_child(face)
		holder.add_child(_status_band(STATUS_WORDS[str(touched["status"])]))
		row.add_child(holder)
	return row


## A band across the middle of a touched card's face, the width of the card, [param word] on it.
## It stands beside the face rather than in it, so a lost card's dimming leaves it bright.
func _status_band(word: String) -> PanelContainer:
	var band: PanelContainer = PanelContainer.new()
	var look: StyleBoxFlat = StyleBoxFlat.new()
	look.bg_color = STATUS_BAND
	band.add_theme_stylebox_override("panel", look)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.anchor_left = 0.0
	band.anchor_right = 1.0
	band.anchor_top = 0.5
	band.anchor_bottom = 0.5
	band.offset_top = -STATUS_BAND_HEIGHT / 2.0
	band.offset_bottom = STATUS_BAND_HEIGHT / 2.0
	var label: Label = _text(word, STATUS_SIZE, TEXT, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	band.add_child(label)
	return band


## Shows each Starting Condition held for the next encounter as a placeholder hourglass on the
## Run Bar, between the gold and the Satchel button, its sentence in a panel under it while the
## cursor is on it. The Run Bar has no room made for them yet, so this reaches into its row;
## the port gives it one.
func _refresh_markers() -> void:
	for node: Control in _marker_nodes:
		node.get_parent().remove_child(node)
		node.queue_free()
	_marker_nodes = []
	var row: HBoxContainer = _bar.get_child(0) as HBoxContainer
	for sentence: String in _markers:
		var marker: TextureRect = TextureRect.new()
		marker.texture = _hourglass()
		marker.custom_minimum_size = Vector2(32, 32)
		marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		marker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		marker.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		marker.mouse_filter = Control.MOUSE_FILTER_STOP
		marker.mouse_entered.connect(_show_marker_panel.bind(marker, sentence))
		marker.mouse_exited.connect(_hide_marker_panel)
		row.add_child(marker)
		row.move_child(marker, row.get_child_count() - 2)
		_marker_nodes.append(marker)


func _show_marker_panel(marker: Control, sentence: String) -> void:
	_hide_marker_panel()
	_marker_panel = PanelContainer.new()
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = RunBar.SLATE
	plate.border_color = RunBar.SLATE_BORDER
	plate.set_border_width_all(2)
	plate.set_corner_radius_all(6)
	plate.content_margin_left = 14
	plate.content_margin_right = 14
	plate.content_margin_top = 8
	plate.content_margin_bottom = 8
	_marker_panel.add_theme_stylebox_override("panel", plate)
	_marker_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words: Label = _text(sentence, 20, RunBar.TEXT, false)
	# A long sentence wraps, so the panel never runs off the screen.
	if words.get_minimum_size().x > MARKER_PANEL_MOST:
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size = Vector2(MARKER_PANEL_MOST, 0)
	_marker_panel.add_child(words)
	add_child(_marker_panel)
	_marker_panel.reset_size()
	var under: Rect2 = marker.get_global_rect()
	var width: float = _marker_panel.size.x
	_marker_panel.position = Vector2(clampf(under.get_center().x - width / 2.0, 16.0, SCREEN.x - width - 16.0),
		RunBar.HEIGHT + 6)


func _hide_marker_panel() -> void:
	if _marker_panel != null:
		_marker_panel.queue_free()
		_marker_panel = null


## A placeholder hourglass, 16 by 16: a dark frame, pale glass, and sand settled at its foot.
func _hourglass() -> Texture2D:
	var image: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	var wood: Color = Color("#8a5a32")
	var edge: Color = Color("#2a1f1a")
	var glass: Color = Color("#cfe3ea")
	var sand: Color = Color("#e2b45a")
	for x: int in range(2, 14):
		for y: int in [1, 2, 13, 14]:
			image.set_pixel(x, y, edge if y == 1 or y == 14 or x == 2 or x == 13 else wood)
	var half_widths: Array[int] = [5, 5, 4, 3, 1, 1, 3, 4, 5, 5]
	for row: int in half_widths.size():
		var y: int = row + 3
		var half: int = half_widths[row]
		for x: int in range(8 - half, 8 + half):
			var is_edge: bool = x == 8 - half or x == 7 + half
			var fill: Color = sand if y >= 10 or (y == 7 or y == 8) and x in [7, 8] else glass
			image.set_pixel(x, y, edge if is_edge else fill)
	return ImageTexture.create_from_image(image)


## Leave: here the Dilemma comes back unanswered, as the next Chaos Node would hold one.
func _leave() -> void:
	if _is_rolling:
		return
	_is_rolling = true
	_times_left += 1
	_unanswer()
	await _crossfade_rebuild()
	_is_rolling = false


func _unanswer() -> void:
	_chosen = -1
	_gained = []
	_touched = []
	_picked = null


## A real click at [param point], the cursor moved there first.
func _click_at(point: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	get_viewport().push_input(motion, true)
	for is_pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = is_pressed
		click.position = point
		click.global_position = point
		get_viewport().push_input(click, true)


func _text(written: String, font_size: int, color: Color, is_bold: bool) -> Label:
	var made: Label = Label.new()
	made.text = written
	made.add_theme_font_size_override("font_size", font_size)
	made.add_theme_color_override("font_color", color)
	if is_bold:
		made.add_theme_font_override("font", UiText.bold())
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return made


func _wrapped(written: String, font_size: int, color: Color, is_bold: bool) -> Label:
	var made: Label = _text(written, font_size, color, is_bold)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.custom_minimum_size = Vector2(1, 0)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return made


func _add_pill() -> void:
	if _pill_layer != null:
		remove_child(_pill_layer)
		_pill_layer.queue_free()
		_pill_layer = null
		_state_label = null
	if not _is_pill_shown:
		return
	_pill_layer = Control.new()
	_pill_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pill_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_pill_layer)
	var yellow: Color = Color(1, 0.85, 0.3)
	var pill: PanelContainer = PanelContainer.new()
	var black: StyleBoxFlat = StyleBoxFlat.new()
	black.bg_color = Color(0.04, 0.04, 0.06, 0.94)
	black.set_corner_radius_all(18)
	black.set_border_width_all(2)
	black.border_color = yellow
	black.content_margin_left = 12
	black.content_margin_right = 12
	black.content_margin_top = 4
	black.content_margin_bottom = 4
	pill.add_theme_stylebox_override("panel", black)
	pill.position = Vector2(12, SCREEN.y - 44)
	_pill_layer.add_child(pill)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	pill.add_child(row)
	row.add_child(_pill_button("<", func() -> void: _step(-1)))
	_state_label = _text(_state_text(), 16, yellow, true)
	_state_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_state_label)
	row.add_child(_pill_button(">", func() -> void: _step(1)))
	for switch: Array in [["A", KEY_A], ["B", KEY_B], ["S", KEY_S], ["P", KEY_P], ["D", KEY_D], ["O", KEY_O],
			["G", KEY_G], ["E", KEY_E], ["W", KEY_W], ["V", KEY_V], ["C", KEY_C], ["R", KEY_R]]:
		var keycode: Key = switch[1]
		row.add_child(_pill_button(str(switch[0]), func() -> void: _press(keycode)))


func _step(by: int) -> void:
	_index = posmod(_index + by, _dilemmas.size())
	_unanswer()
	_rebuild()


## Does what the key [param keycode] does, for the pill's buttons.
func _press(keycode: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	_unhandled_key_input(event)


func _pill_button(text: String, on_press: Callable) -> Button:
	var made: Button = Button.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	made.add_theme_font_size_override("font_size", 14)
	made.pressed.connect(on_press)
	return made


func _state_text() -> String:
	var shade: String = " (shade %d)" % (_shade + 1) if _picture == Picture.DOPPELGANGER else ""
	var answer: String = "unanswered" if _chosen == -1 else "Choice %d made" % (_chosen + 1)
	return "PROTOTYPE · step 4 · %d of %d: %s, %s · brings %s · %s · Choices in a %s · %s · %s%s%s · roll %s, shown %s · Tier %d · left %d" % [
		_index + 1, _dilemmas.size(), DILEMMA_FLAGS[_index], answer, BRING_NAMES[_bring], ARRANGEMENT_NAMES[_arrangement],
		BUTTONS_NAMES[_buttons], SURFACE_NAMES[_surface], PICTURE_NAMES[_picture], shade,
		" · first off" if _is_first_off else "", "lost" if _is_fall_lost else "won", REVEAL_NAMES[_reveal],
		_tier, _times_left]
