class_name DeckbuilderScreen
extends Control
## The deckbuilder: the Collection, the Working Deck in its eight columns, an inspector and
## a top bar. It only draws what the Working Deck and the Collection Filter say and places
## it where the DeckbuilderLayout works out.
##
## A left press picks a card up once the cursor has moved a little: dropped on a column it
## is added or moved there, at the place in the pile the cursor is over, and a Deck card
## dropped anywhere else is removed. The piles are free: nothing sorts them but the Sort
## button. A double-click
## adds a Collection card to its own column or takes a card out of the Deck. Nothing is
## rebuilt for any of this: faces are kept and moved.
##
## A left-click, a press let go before the cursor has moved that little, selects a card,
## and one on a selected card lets it go: the Selected cards (game glossary). Dragging any
## one of them carries them all, those the filter hides too: on a column they all go in,
## together where they are dropped and in the order they were selected, and anywhere else
## those in the Deck leave it. Once dropped, none is selected. A card that is not selected
## is dragged alone, and a double-click moves only its own card and leaves it unselected. A
## click on bare space of the Collection pane or the deck strip lets them all go.
##
## The inspector and the windows ease as the encounter's do (Easing, Pacing.EASE_SECONDS): a
## change of card eases the old one out and the new one in, and the Satchel and the
## unsaved-changes prompt fade in and out.
##
## Movement is eased, never snapped: a held card glides to the cursor and, dropped on a
## column, on to its place there, the cards of a column slide to make room, the card under
## the cursor gains a glowing border, and the column a held card would drop into lights up.
##
## A right-click pins a card, the Pinned card, which holds it in the inspector; a second
## right-click on it, one on empty space, or Escape lets it go. While a card is pinned the
## inspector shows only that card; with none pinned it shows the card under the cursor. It
## has nothing to do with the Selected cards: one card can be both. Every card shows its Mod
## Slots on its face, a basic land too.
##
## Satchel, in the top bar, opens the Satchel over the screen, where a held Mod is applied
## from its entry (ADR 0029, amended on 2026-12-07). A Mod applied there is used up and
## changes the card at once, wherever it shows; it has nothing to do with saving. A free basic
## land that takes one there becomes a card of the Collection's, which shows in the Collection
## and is in no Deck until it is put in one (A558).
##
## The name box renames the Working Deck. Save writes it to the Deckbox, legal or not, and
## stays on the screen; it refuses only a name that is empty or taken. Exit goes back to
## the main menu, asking first if there are unsaved changes.
##
## Escape closes the unsaved-changes prompt or the Satchel, or puts the cards that are held
## back where they were, or lets the Selected cards and the Pinned card go together, and
## otherwise opens the Pause Menu (milestone 28), whose Quit with unsaved changes asks
## first. While it is open the screen takes no clicks.
##
## Steps 2 to 8 of the prototype.
## Add --screenshot=/absolute/path.png to save a picture and quit, and --pin="Card Name"
## to have that Deck card pinned in it, --satchel to open the Satchel on its Mods page, with
## --apply=<Mod name> to open the Collection Window there for that held Mod, and
## --divider=<height> to move the Divider (0 for its highest, 9999 for its lowest).

const BACKGROUND: Color = DeckbuilderLook.BENCH
const PANE: Color = DeckbuilderLook.PANE
const PANE_BORDER: Color = DeckbuilderLook.PANE_BORDER
const MUTED: Color = DeckbuilderLook.MUTED
const ILLEGAL: Color = Color("#e5484d")
## A Collection card that is already in the Deck is drawn this faint.
const IN_DECK_DIM: float = 0.5
## The face a held card was lifted from is drawn this faint until it is put down.
const LIFTED_DIM: float = 0.25
## How far the cursor must move with the button down before a card is picked up.
const DRAG_START: float = 6.0
const DROP_BORDER: Color = Color("#e8cf8a")
## The glowing border of the card under the cursor.
const HOVER_GLOW: Color = Color("#ffe9a8")
## How quickly a held card closes on the cursor, and a glow or a column border fades in or
## out: the share of the distance left that is covered each second, as an exponent.
const CARRY_RATE: float = 22.0
const GLOW_RATE: float = 14.0
## A held face is drawn over everything on the screen, and the faces behind it under it.
const HELD_Z: int = 9
## How many of the cards held with the one taken hold of are drawn behind it, and how far
## each stands from the one before it. The number on them counts every card that is held.
const MOST_BEHIND: int = 6
const STACK_STEP: Vector2 = Vector2(12, 10)
const MENU: String = "res://ui/menu/main_menu.tscn"
## What the Pause Menu's Quit says is lost when the Working Deck has unsaved changes.
const QUIT_WARNING: String = "Your changes to this deck will be lost."
## The answers the unsaved-changes prompt offers, in order.
enum ExitAnswer { SAVE_AND_EXIT, EXIT_WITHOUT_SAVING, KEEP_BUILDING }
## How long a notice shows, and how long it takes to fade at the end, in seconds.
const NOTICE_TIME: float = 3.0
const NOTICE_FADE: float = 0.5
## The deckbuilder eases half again as slowly as the encounter does.
const EASE_STRETCH: float = 1.5
## How solid the white plate behind a basic land button's name and count is.
const LAND_PLATE_ALPHA: float = 0.25
## The land buttons keep this many pixels clear at their right for their counts.
const LAND_MARGIN_RIGHT: int = 44
## The Divider's grip: two short lines, a gap between them, gray as a pane's edge and
## lighter while it is hovered or dragged.
const GRIP_LINE: Vector2 = Vector2(48, 2)
const GRIP_LINE_GAP: float = 2.0
const GRIP: Color = DeckbuilderLook.PANEL_EDGE
const GRIP_LIT: Color = DeckbuilderLook.MUTED
const COLUMN_TITLES: Array[String] = ["0", "1", "2", "3", "4", "5", "6+", "Lands"]
## Each basic land's button color, in the order the buttons stand. The Plains' is dark
## enough for the white plate behind its name to show on it.
const LAND_COLORS: Dictionary[String, Color] = {
	"Plains": Color("#b3a97c"), "Island": Color("#2f6fb5"), "Swamp": Color("#544a5e"),
	"Mountain": Color("#b8452f"), "Forest": Color("#2f7d4a"),
}
## How long making the Collection's faces near the view may take in a frame, in milliseconds:
## a face loads its card's art, which off a cold disk takes a few.
const FACE_BUDGET_MSEC: int = 6

## Whether the deckbuilder has been left for the main menu in this run of the game. The
## menu's --deckbuilder shortcut works only until then, so that Exit does not bounce back.
static var has_left: bool = false

## How long the inspector takes to change cards and a window to ease in or out, in seconds:
## the encounter's Pacing.EASE_SECONDS, stretched, when the screen starts itself, and none in tests and
## pictures, where everything comes and goes at once (as Easing has it).
var ease_seconds: float = 0.0
## Whether the screen makes its own sample run when it is ready. Tests hand it one.
var starts_itself: bool = true
## How the screen opens another scene. Tests replace it.
var navigate: Callable = func(scene: String) -> void:
	DeckbuilderScreen.has_left = true
	SceneFade.change_scene(get_tree(), scene)
## The Pause Menu over the screen (milestone 28).
var run_pause: RunPause = null

var _run: Run = null
var _working_deck: WorkingDeck = null
var _filter: CollectionFilter = CollectionFilter.new()
## The Pinned card, which a right-click pinned, or null.
var _pinned: DeckbuilderCard = null
## The Selected cards, in the order they were selected.
var _selected_cards: Array[DeckbuilderCard] = []
## The card under the cursor, or null.
var _hovered_card: DeckbuilderCard = null
## The inspector's pane, the card it is showing (or null), and what that card's Mod Slots
## held when it was drawn, so it is redrawn only when one of them changes.
var _inspector_pane: Panel = null
var _top_bar_pane: Panel = null
var _inspector_shown: DeckbuilderCard = null
var _inspector_slots: int = -1
var _inspector: DeckbuilderInspector = null
## The Satchel, which the top bar's Satchel button opens over the screen.
var _satchel: SatchelWindow = null
var _satchel_button: Button = null
## Whether the last mouse press went to a window open over the screen, the Satchel or the
## unsaved-changes prompt.
var _is_window_press: bool = false
var _save_button: Button = null
var _exit_button: Button = null
## The unsaved-changes prompt while it is open, or null.
var _exit_prompt: ChoicePrompt = null
## The line that says what Save just did, and how long it has left to show.
var _notice: Label = null
var _notice_left: float = 0.0
var _root: Control = null
var _column_faces: Dictionary[int, CardFace] = {}
var _column_panes: Array[Panel] = []
var _column_scrolls: Array[ScrollContainer] = []
var _column_fans: Array[Control] = []
var _column_counts: Array[Label] = []
var _land_buttons: Dictionary[String, Button] = {}
var _sort_button: Button = null
var _zoom_slider: HSlider = null
## The gray plate Zoom and the two sliders stand on.
var _zoom_panel: PanelContainer = null
var _deck_zoom_slider: HSlider = null
## How large the columns' cards are drawn, and the zoom their faces were last built at.
var _deck_zoom: float = 1.0
var _deck_built_zoom: float = 1.0
var _deck_scroll: ScrollContainer = null
var _land_counts: Dictionary[String, Label] = {}
## How tall a Collection card is drawn, set by the zoom slider.
var _collection_card_height: float = DeckbuilderLayout.COLLECTION_CARD_HEIGHT
## The height the Collection faces were last built at. While the slider is being dragged
## they are only scaled from it; they are rebuilt sharp when it is let go.
var _collection_built_height: float = DeckbuilderLayout.COLLECTION_CARD_HEIGHT
## The card under a left press that has not been released, and where it was pressed.
var _pressed: DeckbuilderCard = null
var _press_point: Vector2 = Vector2.ZERO
## Whether that press may still be a click: the cursor has not moved far enough to drag.
var _is_click: bool = false
## The face following the cursor while a card is held, or null.
var _held: CardFace = null
## The cards that are held, in the order they will land: the Selected cards, or the one
## card dragged alone. Empty while none is held.
var _held_cards: Array[DeckbuilderCard] = []
## The faces drawn behind the held face, by card id, nearest first, and the number on them
## while more than one card is held.
var _behind: Dictionary[int, CardFace] = {}
var _held_count: Label = null
## Where the held face is gliding to: its top left when centered on the cursor.
var _held_target: Vector2 = Vector2.ZERO
## The face under the cursor, or null, and every face whose glow is showing or fading.
var _hovered: CardFace = null
var _glowing: Array[CardFace] = []
## Where each Deck card's face is easing to inside its column's fan, by card id.
var _fan_places: Dictionary[int, Vector2] = {}
## The faces gliding from where a card was dropped to its place in a column, by card id.
## The card's own face in the column is unseen until its flyer lands.
var _flyers: Dictionary[int, CardFace] = {}
## How lit each column's border is, from 0 to 1.
var _column_lit: Array[float] = []
## The column the held card would drop into, or NO_COLUMN.
var _drop_column: int = WorkingDeck.NO_COLUMN
## The place in that column it would drop to: above the card now at this place.
var _drop_place: int = 0
var _collection_faces: Dictionary[int, CardFace] = {}
## The Collection's cards the filter lets through, in the order they are laid out.
var _collection_shown: Array[DeckbuilderCard] = []
## The shown cards near the view whose faces are still to be made, a few each frame.
var _faces_to_make: Array[DeckbuilderCard] = []
var _count_label: Label = null
var _name_box: LineEdit = null
var _filter_bar: FilterBar = null
var _collection_scroll: ScrollContainer = null
var _collection_grid: Control = null
var _collection_pane: Panel = null
## How tall the Collection pane is, where the Divider was left. It is kept through redraws.
var _collection_height: float = DeckbuilderLayout.DEFAULT_COLLECTION_HEIGHT
## The Divider, the two lines of its grip, whether it is being dragged or is under the
## cursor, and how far below the Collection's bottom it was taken hold of.
var _divider: Control = null
var _grip_lines: Array[ColorRect] = []
var _is_dividing: bool = false
var _is_divider_hovered: bool = false
var _divider_hold: float = 0.0
## What the columns stand on in the strip, and each column's box inside its pane.
var _floor_under: Control = null
var _column_boxes: Array[VBoxContainer] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = DeckbuilderLook.theme()
	resized.connect(_redraw)
	if not starts_itself:
		return
	if RunFlow.is_editing:
		begin(RunFlow.run, RunFlow.deck_to_edit)
	else:
		var sample: Run = DeckbuilderSample.make()
		begin(sample, sample.deckbox.active())
	_pin_named(OS.get_cmdline_user_args())
	_divide_as_named(OS.get_cmdline_user_args())
	_open_satchel_as_named(OS.get_cmdline_user_args())
	var picture: String = EncounterScreen.screenshot_path(OS.get_cmdline_user_args())
	if picture == "":
		ease_seconds = Pacing.EASE_SECONDS * EASE_STRETCH
	EncounterScreen.save_picture_and_quit(self, picture, SatchelWindow.picture_frames(OS.get_cmdline_user_args(), 4))


## Moves the Divider to the Collection height given by --divider= among [param arguments],
## if there is one, for pictures: 0 for its highest, 9999 for its lowest.
func _divide_as_named(arguments: PackedStringArray) -> void:
	for argument: String in arguments:
		if argument.begins_with("--divider="):
			move_divider(argument.trim_prefix("--divider=").to_float())


## Pins the Deck card named by --pin= among [param arguments], if there is one, so that a
## picture can show the inspector at work.
func _pin_named(arguments: PackedStringArray) -> void:
	for argument: String in arguments:
		if not argument.begins_with("--pin="):
			continue
		for card: DeckbuilderCard in _working_deck.cards():
			if card.card_name() == argument.trim_prefix("--pin="):
				_pinned = card
				_show_marks()
				_show_inspector()
				return


## Opens the Satchel on its Mods page if --satchel is among [param arguments], and with
## --apply=<Mod name> the Collection Window there for that held Mod, for pictures.
func _open_satchel_as_named(arguments: PackedStringArray) -> void:
	if not arguments.has(SatchelWindow.FLAG):
		return
	open_satchel()
	_satchel.show_page(SatchelEntries.Page.MODS)
	for argument: String in arguments:
		if not argument.begins_with(SatchelWindow.APPLY_FLAG):
			continue
		for mod: Mod in _run.held_mods.kinds():
			if mod.name == argument.trim_prefix(SatchelWindow.APPLY_FLAG):
				_satchel.open_apply(mod)


## Opens the deckbuilder on [param run]'s saved [param deck], or on a new Deck if it is
## null.
func begin(run: Run, deck: Deck) -> void:
	_run = run
	_working_deck = WorkingDeck.new(run.collection, run.deckbox, run.basic_lands, deck)
	_pinned = null
	_selected_cards.clear()
	_make_basic_lands_ready()
	# Over the screen and under the Pause Menu. A Mod applied in it changes the cards drawn here.
	if _satchel != null:
		_satchel.queue_free()
	_satchel = SatchelWindow.over(self, run)
	if run_pause != null:
		move_child(_satchel, run_pause.get_index())
	_satchel.z_index = 10
	_satchel.working_deck = _working_deck
	_satchel.mod_applied.connect(_on_mod_applied)
	_redraw()
	if run_pause == null:
		run_pause = RunPause.over(self, func(scene: String) -> void: navigate.call(scene),
			GameSettings.PATH if starts_itself else "")
		run_pause.quit_warning = func() -> String:
			return QUIT_WARNING if _working_deck.has_unsaved_changes() else ""


## Draws each basic land once and throws the face away, so that its frame and art are
## already made when the first one is added: baking a frame takes a fifth of a second.
func _make_basic_lands_ready() -> void:
	for land: MmCardDefinition in _run.basic_lands:
		var face: CardFace = CardFace.new()
		face.setup(CardLook.of_characteristics(MmCharacteristics.printed(land), land.resource_path.get_file().get_basename()), 100.0)
		face.free()


func layout() -> DeckbuilderLayout:
	var places: DeckbuilderLayout = DeckbuilderLayout.new(size)
	places.collection_card_height = _collection_card_height
	places.deck_zoom = _deck_zoom
	places.collection_height = _collection_height
	return places


## The face of a card in the columns, or null if it is not in the Deck.
func column_face(card: DeckbuilderCard) -> CardFace:
	return _column_faces.get(card.id, null) as CardFace


## The face of a card in the Collection pane, made now if it was not yet, or null if it is
## filtered out.
func collection_face(card: DeckbuilderCard) -> CardFace:
	if not _collection_faces.has(card.id):
		var index: int = _collection_shown.find(card)
		if index == -1:
			return null
		_make_collection_face(card, index, layout())
	var face: CardFace = _collection_faces[card.id]
	return null if not face.visible else face


## The Collection's cards the filter lets through, in the order they are laid out.
func shown_cards() -> Array[DeckbuilderCard]:
	return _collection_shown.duplicate()


func working_deck() -> WorkingDeck:
	return _working_deck


## The face following the cursor while a card is held, or null.
func held_face() -> CardFace:
	return _held


## The cards that are held, in the order they will land: the Selected cards, or the one
## card dragged alone.
func held_cards() -> Array[DeckbuilderCard]:
	return _held_cards.duplicate()


## The Selected cards, in the order they were selected.
func selected_cards() -> Array[DeckbuilderCard]:
	return _selected_cards.duplicate()


## The button that adds the basic land named [param land].
func land_button(land: String) -> Button:
	return _land_buttons.get(land, null) as Button


func sort_button() -> Button:
	return _sort_button


## The Pinned card, which a right-click pinned, or null.
func pinned() -> DeckbuilderCard:
	return _pinned


## The card the inspector is showing: the Pinned card, or with none pinned the one under
## the cursor. The Pinned card holds the inspector, whatever the cursor is over.
func inspected() -> DeckbuilderCard:
	return _pinned if _pinned != null else _hovered_card


func inspector() -> DeckbuilderInspector:
	return _inspector


## The pane the inspector stands on.
func inspector_pane() -> Panel:
	return _inspector_pane


## The pane the top bar stands on.
func top_bar_pane() -> Panel:
	return _top_bar_pane


## The pane of the Deck's column [param column].
func column_pane(column: int) -> Panel:
	return _column_panes[column]


## What [param column]'s cards scroll up and down in.
func column_scroll(column: int) -> ScrollContainer:
	return _column_scrolls[column]


## The Card Face in the inspector, or null when it shows no card.
func inspector_face() -> CardFace:
	return _inspector.face()


## The top bar's Satchel button.
func satchel_button() -> Button:
	return _satchel_button


## The Satchel, which the Satchel button opens over the screen.
func satchel() -> SatchelWindow:
	return _satchel


func save_button() -> Button:
	return _save_button


func exit_button() -> Button:
	return _exit_button


## The unsaved-changes prompt while it is open, or null.
func exit_prompt() -> ChoicePrompt:
	return _exit_prompt


## What the notice under the top bar says, or "" when none is showing.
func notice() -> String:
	return _notice.text if _notice != null and _notice.visible else ""


## Writes the Working Deck to the Deckbox and says so, or says why it was refused. True if
## it was saved.
func save() -> bool:
	var refusal: String = _working_deck.save()
	if refusal != "":
		_show_notice(refusal, true)
		return false
	_name_box.text = _working_deck.name
	_show_notice("Saved to the Deckbox.", false)
	_show_save()
	return true


## Leaves for the Deckbox, or the main menu, asking first if there are unsaved changes.
func exit() -> void:
	if _exit_prompt != null:
		return
	if not _working_deck.has_unsaved_changes():
		navigate.call(_exit_scene())
		return
	_put_down()
	_exit_prompt = ChoicePrompt.new()
	_exit_prompt.z_index = 10
	_exit_prompt.setup("Unsaved changes", "This Deck has changes that have not been saved to the Deckbox.",
			["Save and exit", "Exit without saving", "Keep building"] as Array[String])
	_exit_prompt.chosen.connect(_on_exit_answer)
	_add_under_pause(_exit_prompt)
	Easing.fade_in(_exit_prompt, ease_seconds)


func _on_exit_answer(answer: int) -> void:
	Easing.fade_out_and_free(_exit_prompt, ease_seconds)
	_exit_prompt = null
	if answer == ExitAnswer.KEEP_BUILDING:
		return
	if answer == ExitAnswer.SAVE_AND_EXIT and not save():
		return
	navigate.call(_exit_scene())


## What Escape does before it opens the Pause Menu: answers the unsaved-changes prompt with
## Keep building, closes the Satchel, or the Collection Window open over it, puts the cards
## that are held back where they were, or lets the Selected cards and the Pinned card go
## together, and says whether it did.
func _close_first() -> bool:
	if _exit_prompt != null:
		_on_exit_answer(ExitAnswer.KEEP_BUILDING)
	elif _satchel.is_open():
		_satchel.close()
	elif _held != null:
		_call_off()
	elif _pinned != null or not _selected_cards.is_empty():
		_selected_cards.clear()
		unpin()
	else:
		return false
	return true


## Adds [param child] under the Satchel and the Pause Menu, which stay over everything.
func _add_under_pause(child: Node) -> void:
	add_child(child)
	if _satchel != null:
		move_child(child, _satchel.get_index())
	elif run_pause != null:
		move_child(child, run_pause.get_index())


## Where Exit leads: back to the Deckbox it was opened from, or to the main menu when the
## deckbuilder was opened on its own.
func _exit_scene() -> String:
	return Screens.scene(RunFlow.finish_editing()) if RunFlow.is_editing else MENU


func _on_name_changed(text: String) -> void:
	_working_deck.name = text
	_show_save()


## Save is there to press only while there is something to save.
func _show_save() -> void:
	var is_changed: bool = _working_deck.has_unsaved_changes()
	_save_button.disabled = not is_changed
	_save_button.tooltip_text = "Save this Deck to the Deckbox." if is_changed else "There is nothing new to save."


func _show_notice(text: String, is_refusal: bool) -> void:
	_notice.text = text
	_notice.add_theme_color_override("font_color", ILLEGAL if is_refusal else DeckbuilderLook.TEXT)
	_notice.visible = true
	_notice.modulate.a = 1.0
	_notice_left = NOTICE_TIME


## Opens the Satchel over the screen, which takes no clicks while it is open.
func open_satchel() -> void:
	if _satchel.is_open() or _exit_prompt != null:
		return
	_put_down()
	_hovered_card = null
	_hover(null)
	_satchel.ease_seconds = ease_seconds
	_satchel.open()


## A held Mod went on [param card] for good, in the Satchel. Its faces are made again, since
## the card reads differently now, and it stays in the column it was in. A free basic land that
## took the Mod is a card of the Collection's from now on, with a face there, and in no Deck.
func _on_mod_applied(card: DeckbuilderCard) -> void:
	if _collection_faces.has(card.id):
		# Made again as it is now when it is next near the view.
		_forget(_collection_faces[card.id])
		_collection_faces[card.id].queue_free()
		_collection_faces.erase(card.id)
	if _column_faces.has(card.id):
		var old: CardFace = _column_faces[card.id]
		var fresh: CardFace = _new_face(card, old.size.y)
		fresh.position = old.position
		old.add_sibling(fresh)
		_forget(old)
		old.get_parent().remove_child(old)
		old.queue_free()
		_column_faces[card.id] = fresh
	_lay_out_collection(false)
	_show_deck()
	# The Pinned card reads differently now, if it is the one.
	_show_inspector()
	_filter_bar.show_count(_filter.apply(_run.collection.cards()).size(), _run.collection.cards().size())


## Whether [param face] wears the Pinned card's ring.
func is_ringed(face: CardFace) -> bool:
	return DeckbuilderFace.is_pinned_on(face)


## A right-click at [param point]: the card there is pinned, or let go if it already was.
## On empty space the Pinned card is let go. Nothing happens while a card is held.
func right_click_at(point: Vector2) -> void:
	if _held != null:
		return
	var card: DeckbuilderCard = card_at(point)
	_pinned = null if card == _pinned else card
	_show_marks()
	_show_inspector()


## Lets the Pinned card go.
func unpin() -> void:
	_pinned = null
	_show_marks()
	_show_inspector()


func collection_pane() -> Panel:
	return _collection_pane


func collection_scroll() -> ScrollContainer:
	return _collection_scroll


## What the Collection's faces are laid out on, inside its scroll.
func collection_grid() -> Control:
	return _collection_grid


## The Divider between the Collection and the deck strip.
func divider() -> Control:
	return _divider


## The color the Divider's grip is drawn in now: brighter while hovered or dragged.
func divider_grip_color() -> Color:
	return _grip_lines[0].color


func zoom_slider() -> HSlider:
	return _zoom_slider


func deck_zoom_slider() -> HSlider:
	return _deck_zoom_slider


## The strip the columns stand in, which scrolls sideways when they are too wide for it.
func deck_scroll() -> ScrollContainer:
	return _deck_scroll


## The number on the button that adds the basic land named [param land].
func zoom_panel() -> PanelContainer:
	return _zoom_panel


## The pale plate behind a basic land button's name and count.
func land_name_plate(land: String) -> Panel:
	return _land_buttons[land].get_node("NamePlate") as Panel


func land_count_label(land: String) -> Label:
	return _land_counts.get(land, null) as Label


## The place in the drop column a held card would drop to.
func drop_place() -> int:
	return _drop_place


## Draws the columns' cards at [param zoom] times the size that fills the strip. While the
## slider is still being dragged ([param is_settled] false) the faces are only scaled.
func zoom_deck(zoom: float, is_settled: bool = true) -> void:
	_deck_zoom = clampf(zoom, DeckbuilderLayout.DECK_ZOOM_SMALLEST, DeckbuilderLayout.DECK_ZOOM_LARGEST)
	for face: CardFace in _column_faces.values():
		if face.get_parent() != null:
			face.get_parent().remove_child(face)
		if is_settled and _deck_built_zoom != _deck_zoom:
			_forget(face)
			face.queue_free()
	if is_settled and _deck_built_zoom != _deck_zoom:
		_column_faces.clear()
		_fan_places.clear()
		_deck_built_zoom = _deck_zoom
	_draw_deck(layout())


## Moves the Divider so that the Collection pane is [param height] tall, or as near it as
## the limits allow, and the deck strip takes the rest. The panes are resized and nothing is
## rebuilt: no card changes size.
func move_divider(height: float) -> void:
	var places: DeckbuilderLayout = layout()
	places.collection_height = height
	_collection_height = places.collection_height
	_collection_pane.size = places.collection().size
	_collection_scroll.size = _collection_pane.size - 2.0 * Vector2(DeckbuilderLayout.PAD, DeckbuilderLayout.PAD)
	_build_near_view()
	_divider.position = places.divider_grab().position
	var strip: Rect2 = places.deck()
	_deck_scroll.position = strip.position
	_deck_scroll.size = strip.size
	_floor_under.custom_minimum_size.y = places.column(0).size.y
	for column: int in _column_panes.size():
		_column_panes[column].size.y = places.column(column).size.y
		_column_boxes[column].size.y = _column_panes[column].size.y - 2.0 * DeckbuilderLayout.COLUMN_PAD


## The face under the cursor, whose border glows, or null.
func hovered_face() -> CardFace:
	return _hovered


## How strongly [param face]'s border glows, from 0 to 1.
func glow_of(face: CardFace) -> float:
	var glow: Panel = face.get_node_or_null("Glow") as Panel
	return 0.0 if glow == null else glow.modulate.a


## The face gliding to [param card]'s place in a column, or null once it has landed.
func flyer(card: DeckbuilderCard) -> CardFace:
	return _flyers.get(card.id, null) as CardFace


## How lit [param column]'s border is, from 0 to 1.
func column_light(column: int) -> float:
	return _column_lit[column]


## Draws the Collection's cards [param height] tall. While the slider is still being
## dragged ([param is_settled] false) the faces are only scaled, which is quick but soft.
func zoom_collection(height: float, is_settled: bool = true) -> void:
	_collection_card_height = clampf(height, DeckbuilderLayout.COLLECTION_CARD_SMALLEST,
			DeckbuilderLayout.COLLECTION_CARD_LARGEST)
	if is_settled and _collection_built_height != _collection_card_height:
		_build_collection_faces()
	_lay_out_collection(false)


## The column a held card would drop into, or NO_COLUMN.
func drop_column() -> int:
	return _drop_column


## The card whose face is showing at [param point], or null. In a column it is the card
## whose face is on top there.
func card_at(point: Vector2) -> DeckbuilderCard:
	var column: int = column_at(point)
	if column != WorkingDeck.NO_COLUMN:
		if not _column_scrolls[column].get_global_rect().has_point(point):
			return null
		var cards: Array[DeckbuilderCard] = _working_deck.cards_in(column)
		for index: int in range(cards.size() - 1, -1, -1):
			if _column_faces[cards[index].id].get_global_rect().has_point(point):
				return cards[index]
		return null
	if _collection_scroll.get_global_rect().has_point(point):
		for card: DeckbuilderCard in _run.collection.cards():
			# A face not made yet is far from the view, and so not under the point.
			var face: CardFace = _collection_faces.get(card.id, null) as CardFace
			if face != null and face.visible and face.get_global_rect().has_point(point):
				return card
	return null


## The column a card released at [param point] goes to, or NO_COLUMN outside the columns.
func column_at(point: Vector2) -> int:
	if not layout().deck().has_point(point):
		return WorkingDeck.NO_COLUMN
	for column: int in _column_panes.size():
		var pane: Rect2 = _column_panes[column].get_global_rect().grow_individual(
				DeckbuilderLayout.COLUMN_GAP / 2.0, 0.0, DeckbuilderLayout.COLUMN_GAP / 2.0, 0.0)
		if point.x >= pane.position.x and point.x < pane.end.x:
			return column
	return WorkingDeck.NO_COLUMN


## The place in [param column] cards released at [param point] go to: above the card whose
## name strip is nearest, counting the cards without those that are held.
func place_at(column: int, point: Vector2) -> int:
	var count: int = 0
	for card: DeckbuilderCard in _working_deck.cards_in(column):
		if not _held_cards.has(card):
			count += 1
	return layout().fan_place_at(point.y - _column_fans[column].global_position.y, count)


## The left button goes down at [param point].
func press_at(point: Vector2) -> void:
	if _name_box.has_focus() and not _name_box.get_global_rect().has_point(point):
		_name_box.release_focus()
	_put_down()
	if layout().divider_grab().has_point(point):
		# The Divider lies over the edges of both panes: a press there takes hold of it.
		_is_dividing = true
		_divider_hold = point.y - _collection_height
		for pane: Panel in _column_panes + [_collection_pane]:
			InspectorParts.hold_shading(pane, true)
		_show_divider()
		return
	_pressed = card_at(point)
	_press_point = point
	_is_click = true


## The cursor moves to [param point]. With a card pressed, this picks it up once it has
## moved far enough, and with it the other Selected cards if it is one of them, and then
## carries what is held. With none, the card under the cursor glows.
func drag_to(point: Vector2) -> void:
	if _is_dividing:
		move_divider(point.y - _divider_hold)
		return
	_is_divider_hovered = _held == null and layout().divider_grab().has_point(point)
	_show_divider()
	if _is_click and point.distance_to(_press_point) >= DRAG_START:
		# A press that has moved this far is a drag, whether or not it picks anything up.
		_is_click = false
		if _pressed != null and not _lift():
			_pressed = null
	_hovered_card = card_at(point) if _held == null else null
	_hover(_face_at(point) if _held == null else null)
	_show_inspector()
	if _held == null:
		return
	_held_target = point - _held.size / 2.0
	var column: int = column_at(point)
	_show_drop(column, 0 if column == WorkingDeck.NO_COLUMN else place_at(column, point))


## The left button comes up at [param point]: the cards that are held are dropped there.
## With none held, a press that never became a drag was a click: on a card it selects it, or
## lets it go if it was selected, and on bare space of the Collection pane or the deck strip
## it lets every Selected card go.
func release_at(point: Vector2) -> void:
	if _is_dividing:
		_is_dividing = false
		_is_divider_hovered = layout().divider_grab().has_point(point)
		for pane: Panel in _column_panes + [_collection_pane]:
			InspectorParts.hold_shading(pane, false)
		_show_divider()
		return
	if _held != null:
		_drop(point)
		return
	var was_click: bool = _is_click
	var card: DeckbuilderCard = _pressed
	_is_click = false
	_pressed = null
	if not was_click:
		return
	if card == null:
		if not _is_bare(_press_point):
			return
		_selected_cards.clear()
	elif _selected_cards.has(card):
		_selected_cards.erase(card)
	else:
		_selected_cards.append(card)
	_show_marks()


## Drops the cards that are held at [param point]: on a column they all go into it, together
## at the place the cursor is over and in the order they are held, and anywhere else those in
## the Deck leave it. If they were the Selected cards, none is selected afterwards.
func _drop(point: Vector2) -> void:
	var column: int = column_at(point)
	if column != WorkingDeck.NO_COLUMN:
		_working_deck.put_together(_held_cards, column, place_at(column, point))
		_fly_held(_held_cards)
	else:
		for card: DeckbuilderCard in _held_cards:
			_working_deck.remove(card)
	if _selected_cards.has(_pressed):
		_selected_cards.clear()
	_put_down()


## Escape while cards are held: each stays where it was, those in the Deck gliding back to
## their places, and the Selected cards stay selected.
func _call_off() -> void:
	_fly_held(_held_cards.filter(func(card: DeckbuilderCard) -> bool: return _working_deck.contains(card)))
	_put_down()


## Whether [param point] is bare space of the Collection pane or the deck strip: not on a
## card, a scroll bar or the Divider.
func _is_bare(point: Vector2) -> bool:
	if card_at(point) != null or layout().divider_grab().has_point(point):
		return false
	var bars: Array[ScrollBar] = [_collection_scroll.get_v_scroll_bar(), _deck_scroll.get_h_scroll_bar()]
	for scroll: ScrollContainer in _column_scrolls:
		bars.append(scroll.get_v_scroll_bar())
	for bar: ScrollBar in bars:
		if bar.is_visible_in_tree() and bar.get_global_rect().has_point(point):
			return false
	return _collection_pane.get_global_rect().has_point(point) or layout().deck().has_point(point)


## A double-click at [param point]: a Collection card joins the Deck in its own column, and
## a card in the Deck leaves it. It moves only that card, and leaves it unselected.
func double_click_at(point: Vector2) -> void:
	_put_down()
	if layout().divider_grab().has_point(point):
		move_divider(DeckbuilderLayout.DEFAULT_COLLECTION_HEIGHT)
		return
	var card: DeckbuilderCard = card_at(point)
	if card == null:
		return
	_selected_cards.erase(card)
	if _working_deck.contains(card):
		_working_deck.remove(card)
	else:
		_working_deck.add_to_own_column(card)
		var source: CardFace = collection_face(card)
		var copy: CardFace = _new_face(card, source.size.y)
		_root.add_child(copy)
		copy.scale = source.scale
		copy.global_position = source.global_position
		_fly(card, copy)
	_show_deck()


func _input(event: InputEvent) -> void:
	if _working_deck == null or run_pause != null and run_pause.is_open():
		return
	# Escape answers the prompt with Keep building, closes the Satchel, puts held cards back
	# or lets the Selected cards and the Pinned card go; with none of them, it goes on to
	# open the Pause Menu.
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		if _close_first():
			get_viewport().set_input_as_handled()
			return
		# The Pause Menu opens and takes the release of a press that is down, which would
		# otherwise pick its card up at the first move of the mouse once the menu closed.
		_pressed = null
		_is_click = false
	var button: InputEventMouseButton = event as InputEventMouseButton
	if _satchel.is_open() or _exit_prompt != null:
		# A window has the screen.
		if button != null and button.pressed:
			_is_window_press = true
		return
	if button != null and button.pressed:
		# The second press of a double-click whose first closed a window is that window's too.
		var is_windows: bool = _is_window_press and button.double_click
		_is_window_press = false
		if is_windows:
			return
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if not button.pressed:
			release_at(button.position)
		elif button.double_click:
			double_click_at(button.position)
		else:
			press_at(button.position)
	if button != null and button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
		right_click_at(button.position)
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		drag_to(motion.position)


func _process(delta: float) -> void:
	_make_faces_near_view()
	if _notice != null and _notice.visible:
		_notice_left -= delta
		_notice.modulate.a = clampf(_notice_left / NOTICE_FADE, 0.0, 1.0)
		_notice.visible = _notice_left > 0.0
	if _held != null:
		_carry(_eased(CARRY_RATE, delta))
	_land_flyers(delta)
	for id: int in _column_faces:
		var seat: CardFace = _column_faces[id]
		seat.position = seat.position.lerp(_fan_places[id], _eased(CARRY_RATE, delta))
	for face: CardFace in _glowing.duplicate():
		var glow: Panel = _glow_on(face)
		glow.modulate.a = lerpf(glow.modulate.a, 1.0 if face == _hovered else 0.0, _eased(GLOW_RATE, delta))
		if face != _hovered and glow.modulate.a < 0.01:
			glow.queue_free()
			_glowing.erase(face)
	for column: int in _column_panes.size():
		var lit: float = lerpf(_column_lit[column], 1.0 if column == _drop_column else 0.0, _eased(GLOW_RATE, delta))
		_column_lit[column] = lit
		var edge: Panel = _column_panes[column].get_node("Edge") as Panel
		# A column's edge is gray, and turns to the drop color while a held card is over it.
		(edge.get_theme_stylebox("panel") as StyleBoxFlat).border_color = DeckbuilderLook.PANEL_EDGE.lerp(DROP_BORDER, lit)


## Moves the held face [param step] of the way to the cursor, the faces behind it to their
## places in the stack under it, and the number to its top right corner.
func _carry(step: float) -> void:
	_held.position = _held.position.lerp(_held_target, step)
	var depth: int = 0
	for face: CardFace in _behind.values():
		depth += 1
		face.position = face.position.lerp(_held_target + STACK_STEP * depth, step)
		face.scale = face.scale.lerp(_held.scale, step)
	if _held_count != null:
		_held_count.position = _held.position + Vector2(
				_held.size.x * _held.scale.x - _held_count.size.x * 0.6, -_held_count.size.y * 0.4)


## Sends the faces that follow the cursor for [param cards], which are held and in the Deck,
## gliding to their places in the columns. A card too deep in the stack to have a face there
## flies out from under the held face.
func _fly_held(cards: Array[DeckbuilderCard]) -> void:
	var top: CardFace = _held
	for card: DeckbuilderCard in cards:
		var face: CardFace = top if card == _pressed else _behind.get(card.id, null) as CardFace
		if face == null:
			face = _new_face(card, top.size.y)
			_root.add_child(face)
			face.scale = top.scale
			face.position = top.position
		elif face == top:
			_held = null
		else:
			_behind.erase(card.id)
		_fly(card, face)


## Sends [param face], which is on the screen and not in any pane, gliding to [param card]'s
## place in its column.
func _fly(card: DeckbuilderCard, face: CardFace) -> void:
	if _flyers.has(card.id):
		_flyers[card.id].queue_free()
	face.z_index = 2
	_flyers[card.id] = face


## Moves each flyer toward its card's face in the column, shrinking or growing it to that
## face's size, and swaps it for that face when it arrives.
func _land_flyers(delta: float) -> void:
	for id: int in _flyers.keys():
		var flying: CardFace = _flyers[id]
		var seat: CardFace = _column_faces.get(id, null) as CardFace
		if seat != null:
			var step: float = _eased(CARRY_RATE, delta)
			var goal: Vector2 = seat.get_parent_control().global_position + _fan_places[id]
			flying.global_position = flying.global_position.lerp(goal, step)
			flying.scale = flying.scale.lerp(seat.scale * (seat.size.y / flying.size.y), step)
			if flying.global_position.distance_to(goal) > 1.0:
				continue
			seat.modulate.a = 1.0
		flying.queue_free()
		_flyers.erase(id)


## Forgets [param face], which is about to be freed, so that nothing is left pointing at it.
func _forget(face: CardFace) -> void:
	_glowing.erase(face)
	if _hovered == face:
		_hovered = null
	face.z_index = 0


## The share of the way to cover this frame, so that easing looks the same at any frame rate.
func _eased(rate: float, delta: float) -> float:
	return 1.0 - exp(-rate * delta)


## The face showing at [param point], or null.
func _face_at(point: Vector2) -> CardFace:
	var card: DeckbuilderCard = card_at(point)
	if card == null:
		return null
	return _column_faces[card.id] if column_at(point) != WorkingDeck.NO_COLUMN else collection_face(card)


## [param face]'s glowing border, made unseen the first time it is asked for.
func _glow_on(face: CardFace) -> Panel:
	var glow: Panel = face.get_node_or_null("Glow") as Panel
	if glow != null:
		return glow
	glow = Panel.new()
	glow.name = "Glow"
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = HOVER_GLOW
	style.set_border_width_all(2)
	style.set_corner_radius_all(roundi(face.size.x * CardGeometry.CORNER))
	style.shadow_color = Color(HOVER_GLOW, 0.55)
	style.shadow_size = 7
	glow.add_theme_stylebox_override("panel", style)
	glow.size = face.size
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.modulate.a = 0.0
	face.add_child(glow)
	return glow


## Picks the pressed card up, and with it every Selected card if it is one of them. False
## if it cannot be: a Collection card that is already in the Deck is moved from its column,
## not from the Collection pane.
func _lift() -> bool:
	var source: CardFace = _source_face(_pressed, _press_point)
	if source == null:
		return false
	if _selected_cards.has(_pressed):
		_held_cards.assign(_selected_cards)
	else:
		_held_cards.assign([_pressed])
	_held = _new_face(_pressed, source.size.y)
	_held.z_index = HELD_Z
	_root.add_child(_held)
	_held.scale = source.scale
	_held.global_position = source.global_position
	_held_target = _held.position
	for card: DeckbuilderCard in _held_cards:
		if card != _pressed and _behind.size() < MOST_BEHIND:
			_behind[card.id] = _face_behind(card, _behind.size() + 1)
		if _collection_faces.has(card.id):
			_collection_faces[card.id].modulate.a = _collection_dim(card)
	_show_held_count()
	_lay_out_columns()
	return true


## A face for [param card], which is held with the card taken hold of, the [param depth]th
## behind the held face. It starts where the card stands, if it shows anywhere, and
## gathers to the cursor from there.
func _face_behind(card: DeckbuilderCard, depth: int) -> CardFace:
	var face: CardFace = _new_face(card, _held.size.y)
	face.z_index = HELD_Z - depth
	_root.add_child(face)
	var faces: Dictionary[int, CardFace] = _column_faces if _working_deck.contains(card) else _collection_faces
	var from: CardFace = faces.get(card.id, null) as CardFace
	if from != null and from.visible:
		face.scale = from.scale * (from.size.y / face.size.y)
		face.global_position = from.global_position
	else:
		face.scale = _held.scale
		face.position = _held.position
	return face


## Puts the number of cards that are held on the held face, when there is more than one.
func _show_held_count() -> void:
	if _held_cards.size() < 2:
		return
	_held_count = Label.new()
	_held_count.text = str(_held_cards.size())
	_held_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_held_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_held_count.add_theme_font_size_override("font_size", 28)
	_held_count.add_theme_color_override("font_color", Color.WHITE)
	var pill: StyleBoxFlat = StyleBoxFlat.new()
	pill.bg_color = Color(0, 0, 0, 0.85)
	pill.set_corner_radius_all(16)
	pill.content_margin_left = 12.0
	pill.content_margin_right = 12.0
	pill.content_margin_top = 1.0
	pill.content_margin_bottom = 1.0
	_held_count.add_theme_stylebox_override("normal", pill)
	_held_count.z_index = HELD_Z
	_held_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_held_count)
	_held_count.size = _held_count.get_minimum_size()
	_held_count.position = _held.position


## The face the pressed card is lifted from, or null if it may not be lifted from there.
func _source_face(card: DeckbuilderCard, point: Vector2) -> CardFace:
	if not _working_deck.contains(card):
		return collection_face(card)
	return _column_faces[card.id] if column_at(point) != WorkingDeck.NO_COLUMN else null


## Ends a press and frees the faces that follow the cursor. If cards were held, the faces
## in the panes are put right by _show_deck().
func _put_down() -> void:
	_pressed = null
	_is_click = false
	_drop_column = WorkingDeck.NO_COLUMN
	_drop_place = 0
	if _held_cards.is_empty():
		return
	_held_cards.clear()
	if _held != null:
		_held.queue_free()
		_held = null
	for face: CardFace in _behind.values():
		face.queue_free()
	_behind.clear()
	if _held_count != null:
		_held_count.queue_free()
		_held_count = null
	_show_deck()


## Marks the column and the place in it that the held cards would drop to. The column's
## border eases in, and the cards from that place down slide to leave a gap there, one
## seat however many cards are held.
func _show_drop(column: int, place: int) -> void:
	if column == _drop_column and place == _drop_place:
		return
	_drop_column = column
	_drop_place = place
	_lay_out_columns()


## Makes [param face] the one under the cursor: it glows, and in a column it is drawn over
## the cards after it so that the whole of it can be read.
func _hover(face: CardFace) -> void:
	if face == _hovered:
		return
	if _hovered != null:
		_hovered.z_index = 0
	_hovered = face
	if face == null:
		return
	if _column_faces.values().has(face):
		face.z_index = 1
	if not _glowing.has(face):
		_glowing.append(face)


## Shows the Working Deck as it is now: the columns, which Collection cards are dimmed,
## and the size in the top bar. Faces are kept; nothing is rebuilt.
func _show_deck() -> void:
	_show_save()
	# A basic land with a Mod is a card of the Collection's, and stays pinned out of the Deck.
	if _pinned != null and not _run.collection.owns(_pinned) and not _working_deck.contains(_pinned):
		_pinned = null
	if _hovered_card != null and not _run.collection.owns(_hovered_card) and not _working_deck.contains(_hovered_card):
		_hovered_card = null
	_lay_out_columns()
	_lay_out_collection(false)
	_show_count()
	_show_marks()
	_show_inspector()


## Puts the Selected cards' mark and the Pinned card's ring on their faces, in the Collection
## and in the columns, and takes them off every other face. It is called whenever either
## changes; a face made later is marked as it is made.
func _show_marks() -> void:
	for card: DeckbuilderCard in _run.collection.cards():
		if _collection_faces.has(card.id):
			_mark(_collection_faces[card.id], card)
	for card: DeckbuilderCard in _working_deck.cards():
		if _column_faces.has(card.id):
			_mark(_column_faces[card.id], card)


## Marks [param face], a face of [param card] in a pane, if it is one of the Selected cards
## or the Pinned card.
func _mark(face: CardFace, card: DeckbuilderCard) -> void:
	DeckbuilderFace.mark(face, _selected_cards.has(card), card == _pinned)


## A Card Face for [param card], [param height] tall, that takes no clicks.
func _new_face(card: DeckbuilderCard, height: float) -> CardFace:
	return DeckbuilderFace.make(card, height)


func _show_count() -> void:
	_count_label.text = "%d / %d cards" % [_working_deck.size(), WorkingDeck.MINIMUM_SIZE]
	_count_label.add_theme_color_override("font_color", DeckbuilderLook.TEXT if _working_deck.is_legal() else ILLEGAL)
	for land: String in _land_counts:
		_land_counts[land].text = str(_working_deck.basic_land_count(land))


func count_label() -> Label:
	return _count_label


func name_box() -> LineEdit:
	return _name_box


func filter_bar() -> FilterBar:
	return _filter_bar


## The search, filters and sort order the Collection pane is showing.
func collection_filter() -> CollectionFilter:
	return _filter


## Shows [param filter] in the bar and the Collection pane.
func show_filter(filter: CollectionFilter) -> void:
	_filter = filter
	_redraw()


func _redraw() -> void:
	if _exit_prompt != null:
		_exit_prompt.queue_free()
		_exit_prompt = null
	if _root != null:
		_root.queue_free()
	_column_faces.clear()
	_collection_faces.clear()
	_column_panes.clear()
	_column_scrolls.clear()
	_column_fans.clear()
	_column_counts.clear()
	_land_buttons.clear()
	_land_counts.clear()
	_pressed = null
	_is_click = false
	_held = null
	_held_cards.clear()
	_behind.clear()
	_held_count = null
	_hovered = null
	_hovered_card = null
	_inspector_pane = null
	_inspector_shown = null
	_inspector_slots = -1
	_inspector = null
	_glowing.clear()
	_fan_places.clear()
	_flyers.clear()
	_column_lit.clear()
	_drop_column = WorkingDeck.NO_COLUMN
	_drop_place = 0
	_deck_scroll = null
	_deck_built_zoom = _deck_zoom
	_divider = null
	_grip_lines.clear()
	_is_dividing = false
	_is_divider_hovered = false
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_under_pause(_root)
	var background: ColorRect = ColorRect.new()
	background.color = BACKGROUND
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(background)
	if _working_deck == null:
		return
	var places: DeckbuilderLayout = layout()
	_draw_top_bar(places.top_bar())
	_inspector_pane = _pane(places.inspector())
	_inspector = DeckbuilderInspector.new()
	_fill(_inspector_pane, _inspector)
	_shade_pane(_inspector_pane, _inspector, PANE)
	_draw_filter_bar(places.filter_bar())
	_draw_collection(places)
	_draw_deck(places)
	_draw_divider(places)
	_show_inspector()


## Draws the strip the columns stand in and the eight columns, in place of any there, and
## puts the Deck's cards in them. The strip scrolls sideways when the deck zoom makes the
## columns too wide for it.
func _draw_deck(places: DeckbuilderLayout) -> void:
	if _deck_scroll != null:
		_deck_scroll.queue_free()
	_column_panes.clear()
	_column_scrolls.clear()
	_column_fans.clear()
	_column_counts.clear()
	_column_lit.clear()
	_column_boxes.clear()
	var strip: Rect2 = places.deck()
	_deck_scroll = ScrollContainer.new()
	_deck_scroll.position = strip.position
	_deck_scroll.size = strip.size
	_deck_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_deck_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_deck_scroll.gui_input.connect(_keep_wheel_off_strip)
	_root.add_child(_deck_scroll)
	if _divider != null:
		# Drawn again, the strip stays under the Divider, which reaches over its top edge.
		_root.move_child(_deck_scroll, _divider.get_index())
	_floor_under = Control.new()
	_floor_under.custom_minimum_size = Vector2(places.columns_width(), places.column(0).size.y)
	_floor_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deck_scroll.add_child(_floor_under)
	for column: int in WorkingDeck.COLUMN_COUNT:
		_draw_column(places, column, _floor_under)
	_lay_out_columns()


## Takes the mouse wheel and a touchpad's pan before the strip can use them to scroll
## sideways: a wheel scrolls only the column under the cursor, which has it first. The
## strip still scrolls by its scroll bar.
func _keep_wheel_off_strip(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	var is_wheel: bool = button != null and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN,
			MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]
	if is_wheel or event is InputEventPanGesture:
		_deck_scroll.accept_event()


## Draws the Divider in the gutter between the Collection and the strip, reaching a little
## over both: flat, with a grip of two short lines in its middle.
func _draw_divider(places: DeckbuilderLayout) -> void:
	_divider = Control.new()
	_divider.name = "Divider"
	var grab: Rect2 = places.divider_grab()
	_divider.position = grab.position
	_divider.size = grab.size
	_divider.mouse_filter = Control.MOUSE_FILTER_PASS
	_divider.mouse_default_cursor_shape = Control.CURSOR_VSIZE
	_root.add_child(_divider)
	var middle: Vector2 = places.divider().get_center() - grab.position
	for offset: float in [-GRIP_LINE_GAP / 2.0 - GRIP_LINE.y, GRIP_LINE_GAP / 2.0]:
		var line: ColorRect = ColorRect.new()
		line.size = GRIP_LINE
		line.position = Vector2(middle.x - GRIP_LINE.x / 2.0, middle.y + offset)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_divider.add_child(line)
		_grip_lines.append(line)
	_show_divider()


## Lights the Divider's grip while it is under the cursor or being dragged.
func _show_divider() -> void:
	if _divider == null:
		return
	var color: Color = GRIP_LIT if _is_dividing or _is_divider_hovered else GRIP
	for line: ColorRect in _grip_lines:
		line.color = color


func _draw_top_bar(place: Rect2) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_top_bar_pane = _pane(place)
	_fill(_top_bar_pane, row)
	_shade_pane(_top_bar_pane, row, PANE)
	_name_box = LineEdit.new()
	_name_box.text = _working_deck.name
	_name_box.placeholder_text = "Deck name"
	_name_box.custom_minimum_size = Vector2(220, 0)
	_name_box.add_theme_font_size_override("font_size", 22)
	_name_box.max_length = 40
	_name_box.text_changed.connect(_on_name_changed)
	_name_box.text_submitted.connect(func(_text: String) -> void: _name_box.release_focus())
	row.add_child(_name_box)
	_count_label = _label("", 22)
	_count_label.custom_minimum_size = Vector2(150, 0)
	row.add_child(_count_label)
	_show_count()
	row.add_child(_spacer())
	for land: String in LAND_COLORS:
		var button: Button = _button("+" + land)
		button.tooltip_text = "Add a %s to the Deck. The number is how many are in it." % land
		_color(button, LAND_COLORS[land])
		_land_counts[land] = _count_badge(button)
		_make_live(button)
		button.pressed.connect(_on_land_pressed.bind(land))
		row.add_child(button)
		_land_buttons[land] = button
	row.add_child(_spacer())
	_zoom_panel = PanelContainer.new()
	var plate_style: StyleBoxFlat = StyleBoxFlat.new()
	plate_style.bg_color = DeckbuilderLook.BAR_PANEL
	plate_style.border_color = DeckbuilderLook.BUTTON_EDGE
	plate_style.set_border_width_all(1)
	plate_style.set_corner_radius_all(DeckbuilderLook.PANEL_RADIUS)
	plate_style.content_margin_left = 12.0
	plate_style.content_margin_right = 12.0
	_zoom_panel.add_theme_stylebox_override("panel", plate_style)
	row.add_child(_zoom_panel)
	var zoom: HBoxContainer = HBoxContainer.new()
	zoom.add_theme_constant_override("separation", 10)
	_zoom_panel.add_child(zoom)
	zoom.add_child(_label("Collection", 17))
	_zoom_slider = _slider(DeckbuilderLayout.COLLECTION_CARD_SMALLEST, DeckbuilderLayout.COLLECTION_CARD_LARGEST,
			1.0, _collection_card_height, "How large the Collection's cards are drawn.")
	_zoom_slider.value_changed.connect(_on_zoom_changed)
	_zoom_slider.drag_ended.connect(_on_zoom_let_go)
	zoom.add_child(_zoom_slider)
	zoom.add_child(_label("Deck", 17))
	_deck_zoom_slider = _slider(DeckbuilderLayout.DECK_ZOOM_SMALLEST, DeckbuilderLayout.DECK_ZOOM_LARGEST,
			0.01, _deck_zoom, "How large the Deck's cards are drawn. Larger, the columns scroll sideways.")
	_deck_zoom_slider.value_changed.connect(_on_deck_zoom_changed)
	_deck_zoom_slider.drag_ended.connect(_on_deck_zoom_let_go)
	zoom.add_child(_deck_zoom_slider)
	_satchel_button = _button("Satchel")
	_shade(_satchel_button, DeckbuilderLook.BUTTON)
	_make_live(_satchel_button)
	_satchel_button.pressed.connect(open_satchel)
	row.add_child(_satchel_button)
	_sort_button = _button("Sort")
	_shade(_sort_button, DeckbuilderLook.BUTTON)
	_sort_button.tooltip_text = "Put every card back in its own column."
	_make_live(_sort_button)
	_sort_button.pressed.connect(_on_sort_pressed)
	row.add_child(_sort_button)
	_save_button = _button("Save")
	_shade(_save_button, DeckbuilderLook.BUTTON)
	_make_live(_save_button)
	_save_button.pressed.connect(save)
	row.add_child(_save_button)
	_exit_button = _button("Exit")
	_shade(_exit_button, DeckbuilderLook.BUTTON)
	_exit_button.tooltip_text = "Go back to the main menu."
	_make_live(_exit_button)
	_exit_button.pressed.connect(exit)
	row.add_child(_exit_button)
	_show_count()
	_show_save()
	_notice = _label("", 20)
	_notice.visible = false
	_notice.z_index = 5
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = DeckbuilderLook.HOLLOW
	plate.border_color = PANE_BORDER
	plate.set_border_width_all(1)
	plate.set_corner_radius_all(DeckbuilderLook.PANEL_RADIUS)
	plate.set_content_margin_all(10)
	_notice.add_theme_stylebox_override("normal", plate)
	_notice.position = Vector2(place.position.x, place.end.y + 6.0)
	_notice.custom_minimum_size = Vector2(DeckbuilderLayout.INSPECTOR_WIDTH, 0)
	_root.add_child(_notice)


func _on_land_pressed(land: String) -> void:
	_working_deck.add_basic_land(land)
	_show_deck()


func _on_zoom_changed(height: float) -> void:
	zoom_collection(height, false)


func _on_zoom_let_go(_has_changed: bool) -> void:
	zoom_collection(_zoom_slider.value)


func _on_deck_zoom_changed(zoom: float) -> void:
	zoom_deck(zoom, false)


func _on_deck_zoom_let_go(_has_changed: bool) -> void:
	zoom_deck(_deck_zoom_slider.value)


func _slider(smallest: float, largest: float, step: float, value: float, tip: String) -> HSlider:
	var slider: HSlider = HSlider.new()
	slider.min_value = smallest
	slider.max_value = largest
	slider.step = step
	slider.value = value
	slider.custom_minimum_size = Vector2(110, 0)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	slider.tooltip_text = tip
	return slider


func _on_sort_pressed() -> void:
	_working_deck.sort()
	_show_deck()


## Shows the Pinned card, or with none pinned the one under the cursor, in the inspector.
## Redrawn only when the card or its Mods change.
func _show_inspector() -> void:
	var card: DeckbuilderCard = inspected()
	var slots: int = -1 if card == null else card.mods.size()
	if card != _inspector_shown or slots != _inspector_slots or (card != null and _inspector.face() == null):
		_inspector_shown = card
		_inspector_slots = slots
		_inspector.show_card(card, layout().inspector_card_height(), ease_seconds)


func _draw_filter_bar(place: Rect2) -> void:
	var owned: Array[DeckbuilderCard] = _run.collection.cards()
	_filter_bar = FilterBar.new()
	_filter_bar.setup(_filter, _filter.apply(owned).size(), owned.size())
	_filter_bar.changed.connect(_on_filter_changed)
	var pane: Panel = _pane(place)
	_fill(pane, _filter_bar, 8.0)
	_shade_pane(pane, _filter_bar, PANE)


## Only the Collection pane changes with the filter, and its faces are kept: the bar is not
## rebuilt, so typing a search never loses the cursor.
func _on_filter_changed() -> void:
	var shown: int = _lay_out_collection(true)
	_filter_bar.show_count(shown, _run.collection.cards().size())


func _draw_collection(places: DeckbuilderLayout) -> void:
	_collection_scroll = ScrollContainer.new()
	_collection_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_collection_pane = _pane(places.collection())
	_fill(_collection_pane, _collection_scroll)
	_shade_pane(_collection_pane, _collection_scroll, DeckbuilderLook.COLUMN)
	_collection_grid = Control.new()
	_collection_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_collection_scroll.add_child(_collection_grid)
	_collection_scroll.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void: _build_near_view())
	_build_collection_faces()
	_lay_out_collection(true)


## Throws every Collection face away, to be made again at the size the zoom asks for as each
## comes near the view.
func _build_collection_faces() -> void:
	for face: CardFace in _collection_faces.values():
		_forget(face)
		face.queue_free()
	_collection_faces.clear()
	_collection_built_height = _collection_card_height


## Shows the faces the filter lets through, in its order, and hides the rest. Returns how
## many are showing. A change of filter goes back to the top; a change of Deck stays put.
## Only the faces near the view are made: a face loads its card's art, and making one for
## every card of a Collection of hundreds took seconds.
func _lay_out_collection(resets_scroll: bool) -> int:
	var places: DeckbuilderLayout = layout()
	_collection_shown = _filter.apply(_run.collection.cards())
	for face: CardFace in _collection_faces.values():
		face.visible = false
	for index: int in _collection_shown.size():
		if _collection_faces.has(_collection_shown[index].id):
			_place_collection_face(_collection_shown[index], index, places)
	_collection_grid.custom_minimum_size = Vector2(0, places.collection_grid_height(_collection_shown.size()))
	if resets_scroll:
		_collection_scroll.scroll_vertical = 0
	_build_near_view()
	return _collection_shown.size()


## Makes the faces of the shown cards in view that are not made yet, each in its cell, and
## puts those near the view in line to be made a few each frame. The art of them all is
## asked for first, so worker threads load it side by side: the faces in view wait for
## theirs, and the faces in line are made as theirs is ready.
func _build_near_view() -> void:
	if _collection_grid == null:
		return
	var places: DeckbuilderLayout = layout()
	var top: float = _collection_scroll.scroll_vertical
	var view: float = _collection_scroll.size.y
	var in_view: Vector2i = places.collection_cells_near(top, view, _collection_shown.size(), 0.0)
	var near: Vector2i = places.collection_cells_near(top, view, _collection_shown.size())
	_faces_to_make.clear()
	var unmade_in_view: Array[int] = []
	for index: int in range(near.x, near.y):
		if _collection_faces.has(_collection_shown[index].id):
			continue
		if index >= in_view.x and index < in_view.y:
			unmade_in_view.append(index)
		else:
			_faces_to_make.append(_collection_shown[index])
	# Those in view first: theirs is the art waited for.
	for index: int in unmade_in_view:
		ArtLibrary.shared().request(_collection_shown[index].art_key())
	_request_art(_faces_to_make)
	for index: int in unmade_in_view:
		_make_collection_face(_collection_shown[index], index, places)


## Asks for the art of [param cards], for worker threads to load before their faces are made.
func _request_art(cards: Array[DeckbuilderCard]) -> void:
	for card: DeckbuilderCard in cards:
		ArtLibrary.shared().request(card.art_key())


## Makes faces put in line by _build_near_view() for as long as FACE_BUDGET_MSEC allows this
## frame, so making them never stalls a frame for long. A face is made once its art is
## ready, and waits in line until then. One at least is made each frame, waiting for its
## art if none is ready.
func _make_faces_near_view() -> void:
	if _faces_to_make.is_empty():
		return
	var started: int = Time.get_ticks_msec()
	var places: DeckbuilderLayout = layout()
	var art: ArtLibrary = ArtLibrary.shared()
	var still_in_line: Array[DeckbuilderCard] = []
	var has_made: bool = false
	for card: DeckbuilderCard in _faces_to_make:
		var index: int = _collection_shown.find(card)
		if index == -1 or _collection_faces.has(card.id):
			continue
		var is_out_of_time: bool = has_made and Time.get_ticks_msec() - started >= FACE_BUDGET_MSEC
		if is_out_of_time or not art.is_ready(card.art_key()):
			still_in_line.append(card)
			continue
		_make_collection_face(card, index, places)
		has_made = true
	if not has_made and not still_in_line.is_empty():
		var first: DeckbuilderCard = still_in_line.pop_front()
		_make_collection_face(first, _collection_shown.find(first), places)
	_faces_to_make = still_in_line


## Makes [param card]'s face in the Collection grid, in the cell of [param index].
func _make_collection_face(card: DeckbuilderCard, index: int, places: DeckbuilderLayout) -> void:
	var face: CardFace = _new_face(card, _collection_built_height)
	_collection_grid.add_child(face)
	_collection_faces[card.id] = face
	_mark(face, card)
	_place_collection_face(card, index, places)


## Shows [param card]'s face in the cell of [param index], dimmed while it is in the Deck.
func _place_collection_face(card: DeckbuilderCard, index: int, places: DeckbuilderLayout) -> void:
	var face: CardFace = _collection_faces[card.id]
	face.visible = true
	face.scale = Vector2.ONE * (_collection_card_height / _collection_built_height)
	face.position = places.collection_cell(index).position
	face.modulate.a = _collection_dim(card)


## How solid [param card]'s face is drawn in the Collection: dimmed while it is in the Deck,
## and fainter still while it is held, lifted out of the pane.
func _collection_dim(card: DeckbuilderCard) -> float:
	if _working_deck.contains(card):
		return IN_DECK_DIM
	return LIFTED_DIM if _held_cards.has(card) else 1.0


## Draws a column's pane, heading and the scrolling fan its cards go in, on the strip's
## [param floor_under].
func _draw_column(places: DeckbuilderLayout, column: int, floor_under: Control) -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var place: Rect2 = places.column(column)
	place.position -= places.deck().position
	var pane: Panel = _pane(place, floor_under)
	_fill(pane, box, DeckbuilderLayout.COLUMN_PAD)
	var header: HBoxContainer = HBoxContainer.new()
	header.custom_minimum_size = Vector2(0, DeckbuilderLayout.COLUMN_HEADER - 4.0)
	box.add_child(header)
	header.add_child(_label(COLUMN_TITLES[column], 22, DeckbuilderLook.COLUMN_TEXT))
	header.add_child(_spacer())
	var count: Label = _label("", 20, DeckbuilderLook.COLUMN_MUTED)
	header.add_child(count)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var fan: Control = Control.new()
	fan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(fan)
	_shade_pane(pane, box, DeckbuilderLook.COLUMN)
	# Its edge is drawn again over the shading, so that it can ease to the drop color
	# without the shading being painted again each frame.
	var edge: Panel = Panel.new()
	edge.name = "Edge"
	var line: StyleBoxFlat = StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = DeckbuilderLook.PANEL_EDGE
	line.set_border_width_all(DeckbuilderLook.PANEL_EDGE_WIDTH)
	line.set_corner_radius_all(DeckbuilderLook.PANEL_RADIUS)
	edge.add_theme_stylebox_override("panel", line)
	edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.add_child(edge)
	pane.move_child(edge, 0)
	_column_panes.append(pane)
	_column_lit.append(0.0)
	_column_scrolls.append(scroll)
	_column_fans.append(fan)
	_column_counts.append(count)
	_column_boxes.append(box)


## Puts every Deck card's face in its column's fan, in order, making a face for a card that
## has just come in and freeing the face of one that has left. While cards are held they
## have no seats, and the column they are over leaves a gap of one seat where they would drop.
func _lay_out_columns() -> void:
	var places: DeckbuilderLayout = layout()
	var is_holding: bool = not _held_cards.is_empty()
	var in_deck: Dictionary[int, bool] = {}
	# Worker threads load the art of every card new to the Deck side by side.
	_request_art(_working_deck.cards().filter(
			func(card: DeckbuilderCard) -> bool: return not _column_faces.has(card.id)))
	for column: int in WorkingDeck.COLUMN_COUNT:
		var cards: Array[DeckbuilderCard] = _working_deck.cards_in(column)
		var fan: Control = _column_fans[column]
		var seats: int = 0
		for index: int in cards.size():
			var card: DeckbuilderCard = cards[index]
			in_deck[card.id] = true
			var face: CardFace = _column_faces.get(card.id, null) as CardFace
			if face == null:
				face = _new_face(card, places.column_card_height())
				_column_faces[card.id] = face
				_mark(face, card)
			face.scale = Vector2.ONE * (places.column_card_height() / face.size.y)
			var is_new_here: bool = face.get_parent() != fan
			if is_new_here:
				if face.get_parent() != null:
					face.get_parent().remove_child(face)
				fan.add_child(face)
			fan.move_child(face, index)
			if _held_cards.has(card):
				# A held card has left its seat: the others close up without it.
				face.modulate.a = 0.0
				continue
			if column == _drop_column and is_holding and seats == _drop_place:
				seats += 1
			_fan_places[card.id] = Vector2(places.fan_left(), places.fan_offset(seats))
			seats += 1
			if is_new_here or not _fan_places.has(card.id):
				# New to this column, it starts in its place: its flyer does the gliding.
				face.position = _fan_places[card.id]
			face.modulate.a = 0.0 if _flyers.has(card.id) else 1.0
		if column == _drop_column and is_holding and seats == _drop_place:
			seats += 1
		fan.custom_minimum_size = Vector2(0, places.fan_height(seats))
		_column_counts[column].text = str(cards.size())
	for id: int in _column_faces.keys():
		if not in_deck.has(id):
			_forget(_column_faces[id])
			_column_faces[id].queue_free()
			_column_faces.erase(id)
			_fan_places.erase(id)


## A bordered pane at [param place], added to [param parent] or else to the screen.
func _pane(place: Rect2, parent: Control = null) -> Panel:
	var pane: Panel = Panel.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = PANE
	style.border_color = DeckbuilderLook.PANEL_EDGE
	style.set_border_width_all(DeckbuilderLook.PANEL_EDGE_WIDTH)
	style.set_corner_radius_all(DeckbuilderLook.PANEL_RADIUS)
	pane.add_theme_stylebox_override("panel", style)
	pane.position = place.position
	pane.size = place.size
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_root if parent == null else parent).add_child(pane)
	return pane


## Dither Shades [param pane] in [param fill] for its own height, edged as every pane is;
## [param content] on it is drawn as before.
func _shade_pane(pane: Panel, content: CanvasItem, fill: Color) -> void:
	InspectorParts.shade_background(pane, content, fill, DeckbuilderLook.PANEL_EDGE, DeckbuilderLook.PANEL_EDGE_WIDTH,
		DeckbuilderLook.PANEL_RADIUS)


## Puts [param content] inside [param pane], [param pad] in from every edge.
func _fill(pane: Panel, content: Control, pad: float = DeckbuilderLayout.PAD) -> void:
	content.position = Vector2(pad, pad)
	content.size = pane.size - 2.0 * Vector2(pad, pad)
	pane.add_child(content)


func _label(text: String, font_size: int, color: Color = DeckbuilderLook.TEXT) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


## Paints [param button] in [param color], Dither Shaded, with lettering that reads against it.
func _color(button: Button, color: Color) -> void:
	_shade(button, color, LAND_MARGIN_RIGHT)
	# The button's own lettering is hidden: its name is written again on a pale plate that
	# also holds its count, so
	# that it reads against any land's color. Every one is lettered in the same near-black.
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Color.TRANSPARENT)
	# Its hidden lettering is bold too, so that the button is wide enough for the plate's.
	button.add_theme_font_override("font", DeckbuilderLook.bold())
	var plate: Panel = Panel.new()
	plate.name = "NamePlate"
	var pale: StyleBoxFlat = StyleBoxFlat.new()
	pale.bg_color = Color(1, 1, 1, LAND_PLATE_ALPHA)
	pale.set_corner_radius_all(5)
	plate.add_theme_stylebox_override("panel", pale)
	plate.anchor_right = 1.0
	plate.anchor_bottom = 1.0
	plate.offset_left = 6.0
	plate.offset_top = 6.0
	plate.offset_right = -6.0
	plate.offset_bottom = -9.0
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(plate)
	var lettering: Label = _label(button.text, 20, Color("#1a1d22"))
	lettering.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lettering.set_anchors_preset(Control.PRESET_FULL_RECT)
	# The count's pill is on the plate too, at its right; the name is centered in the rest.
	lettering.offset_right = -36.0
	lettering.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lettering.add_theme_font_override("font", DeckbuilderLook.bold())
	plate.add_child(lettering)


## Dither Shades [param button] in [param fill] (grayed while disabled), painted again for
## its own height whenever that changes, so its blocks are never stretched. Its lettering
## keeps [param margin_right] pixels clear at its right.
func _shade(button: Button, fill: Color, margin_right: int = 10) -> void:
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.resized.connect(_paint_shade.bind(button, fill, margin_right))
	_paint_shade(button, fill, margin_right)


func _paint_shade(button: Button, fill: Color, margin_right: int) -> void:
	var height: int = maxi(1, int(button.size.y))
	# In the Steel Frame every button has (game ADR 0066); a copy, as its margin is its own.
	for state: String in ButtonShading.STATES:
		var face: StyleBoxTexture = SteelFrame.roomy_plate(fill, state, height, DeckbuilderLook.BUTTON_DISABLED).duplicate() as StyleBoxTexture
		face.content_margin_right = margin_right
		button.add_theme_stylebox_override(state, face)


## A small dark pill at the right of [param button] for a number.
func _count_badge(button: Button) -> Label:
	var badge: Label = Label.new()
	badge.name = "Count"
	badge.text = "0"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 17)
	badge.add_theme_color_override("font_color", Color.WHITE)
	var pill: StyleBoxFlat = StyleBoxFlat.new()
	pill.bg_color = Color(0, 0, 0, 0.6)
	pill.set_corner_radius_all(10)
	badge.add_theme_stylebox_override("normal", pill)
	badge.anchor_left = 1.0
	badge.anchor_right = 1.0
	badge.anchor_top = 0.5
	badge.anchor_bottom = 0.5
	badge.offset_left = -38.0
	badge.offset_right = -8.0
	badge.offset_top = -12.0
	badge.offset_bottom = 12.0
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(badge)
	return badge


## Lets a button made by _button() take clicks.
func _make_live(button: Button) -> void:
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.focus_mode = Control.FOCUS_NONE


## A button that looks live but takes no clicks yet.
func _button(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(84, 0)
	button.add_theme_font_size_override("font_size", 20)
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return button


func _spacer() -> Control:
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer
