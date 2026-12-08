class_name CollectionWindow
extends Control
## The Collection Window (game glossary; milestone 24, signed off as prototypes/store_screen/
## step 3, and milestone 25, as prototypes/workshop_screen/ step 3): where a card of the
## Collection is chosen for a sale at either shop, or for a Removal or a Duplication at a
## Workshop.
## It stands over the shop, which it dims and which takes no clicks while it is open, nearly
## the whole screen,
## and lays the Collection out as the deckbuilder does: the deckbuilder's Inspector down its
## left, its filter bar over a scrolling grid of the Collection eight to a row, and along its
## foot the gold held, the Decks a card being sold is in, the button that confirms, with the
## coin and the price on it, and Close.
##
## A click on a card selects it, ringing it and holding it in the Inspector; a click on it
## again lets it go, and a right-click anywhere in the window lets every selected card go. With
## none selected the Inspector shows the card under the cursor. A card in a Deck carries a tag,
## "In 2 Decks". A card the window cannot take is gray and takes no clicks. Only the faces near
## the view are made, a few each frame, as in the deckbuilder.
##   Sell Cards: a card a shop does not buy, a Power-9 card or a basic land, is gray. A click
##   on each of several cards selects them all, the Inspector holding the last (changed after
##   milestone 29). Sell sells every selected card for a quarter of its Store price as it is:
##   they leave the Collection and their Decks, the rest close up, and the gold counts up here
##   and on the shop by what they sold for together.
##   Remove Mods/Hexes, and Duplicate a Card below, select one card at a time: a click on
##   another selects it in its place.
##   Remove Mods/Hexes: a card with no Mod and no Hex is gray. The selected card's are listed in
##   the Inspector's Mods panel under "Choose one to remove.", the panel taking the Card Text
##   panel's room; a click on one rings it, and Remove takes it off for the flat price, a Mod
##   into the Satchel and a Hex gone, the card staying selected while it has another. With
##   nothing to remove anywhere, the window says so in place of the cards.
##   Duplicate a Card: a card the Workshop does not duplicate, a Power-9 card or one with a
##   Unique Mod, is gray. Duplicate makes an exact second Run Card of the selected card for its
##   Store price as it is, and closes the window, since a visit has one Duplication.
##   Lose a Card and Choose a Card for the Hex (milestone 27): a Dilemma's Choice that has the
##   Hero pick a card. Any card may be lost, and the foot names the Decks the selected one is
##   in; a card the Hex is not applicable to is gray. Lose, or Confirm, hands the selected card
##   back and closes the window; Close leaves the Dilemma unanswered.
##   Apply a Mod (ADR 0029, amended on 2026-12-07): opened over the Satchel from a held Mod's
##   entry, headed "Apply" and the Mod's name with its Mod Icon turning beside it, and what the
##   Mod does on a line under that. It shows only the cards the Mod is applicable to, as they
##   are, and after them one free basic land of each type for a Mod that accepts lands, each
##   standing for a fresh copy; no card is gray. The Inspector shows the card under the cursor,
##   or the one selected, as the Mod would make it. Opened from the deckbuilder, a card in the
##   Working Deck is tagged "In this Deck" in place of its count of Decks. Apply puts the Mod
##   on the selected card for good, with no question after, and closes the window, even while
##   another copy of the Mod is held.

## Cards were sold, and the gold changed.
signal sold
## A Mod or Hex was taken off a card, and the gold changed.
signal removed
## A card was duplicated, and the gold changed; the window is closing.
signal duplicated
## Closed, by Close, by a Duplication or by a pick.
signal closed
## A card was picked for a Dilemma's Choice; the window is closing.
signal picked(card: DeckbuilderCard)
## The Mod was applied to a card; the window is closing.
signal applied(card: DeckbuilderCard)

## What the window is opened for.
enum Use { SELL, REMOVE, DUPLICATE, LOSE, HEX, APPLY }

const TITLES: Dictionary[Use, String] = {
	Use.SELL: "Sell Cards", Use.REMOVE: "Remove Mods/Hexes", Use.DUPLICATE: "Duplicate a Card",
	Use.LOSE: "Lose a Card", Use.HEX: "Choose a Card for the Hex", Use.APPLY: "Apply %s",
}
const CONFIRMS: Dictionary[Use, String] = {
	Use.SELL: "Sell", Use.REMOVE: "Remove", Use.DUPLICATE: "Duplicate", Use.LOSE: "Lose", Use.HEX: "Confirm",
	Use.APPLY: "Apply",
}
const CHOOSE_ONE: String = "Choose one to remove."
const NOTHING_TO_REMOVE: String = "None of your cards has a Mod or a Hex."
const CLOSE: String = "Close"
## The tag of a card in the Working Deck, when the window is opened from the deckbuilder.
const IN_THIS_DECK: String = "In this Deck"
## The room under the title for what the Mod being applied does.
const MOD_WORDS_HEIGHT: float = 34.0
const MOD_WORDS_SIZE: int = 22
const DIM: Color = Color(0, 0, 0, 0.6)
const WINDOW: Rect2 = Rect2(12, 12, 1896, 1056)
const PAD: float = 14.0
const TITLE_HEIGHT: float = 48.0
const FOOT_HEIGHT: float = 56.0
const GAP: float = 10.0
const INSPECTOR_WIDTH: float = StoreLayout.INSPECTOR_WIDTH
const FILTER_HEIGHT: float = 52.0
## As the deckbuilder's Collection has its cards before any zoom, less two pixels so that
## eight stand in a row here as they do there.
const CARD_HEIGHT: float = DeckbuilderLayout.COLLECTION_CARD_HEIGHT - 2.0
## Between two rows there is room for a tag to stand half above its card.
const CARD_GAP: Vector2 = Vector2(8, 22)
const GRID_PAD: Vector2 = Vector2(4, 16)
const GRAY: Color = Color(0.42, 0.42, 0.42, 0.6)
## The deckbuilder's ring round a selected card.
const SELECTED_RING: Color = Color("#7fd4ff")
const TAG_FILL: Color = Color("#23272e")
const TAG_EDGE: Color = Color("#aab2c2")
## Faces are made a few each frame, as in the deckbuilder, so opening never stalls.
const FACE_BUDGET_MSEC: int = 6
## How many rows beyond the view are made ahead of the scroll.
const ROWS_AHEAD: int = 2

var _run: Run = null
var _use: Use = Use.SELL
## For a pick, whether a card may be picked; any card when it is not set.
var _accepts: Callable = Callable()
## For applying a Mod: the Mod, the cards it could go on, a free basic land of each type last,
## and the Working Deck of the deckbuilder it was opened from, or null.
var _mod: Mod = null
var _candidates: Array[DeckbuilderCard] = []
var _working_deck: WorkingDeck = null
var _mod_icon: ModIcon = null
var _mod_words: SymbolLabel = null
var _ease_seconds: float = 0.0
var _count_seconds: float = 0.0
var _window: Panel = null
var _title: Label = null
var _filter: CollectionFilter = CollectionFilter.new()
var _filter_bar: FilterBar = null
var _scroll: ScrollContainer = null
var _grid: Control = null
var _columns: int = 1
var _card_size: Vector2 = Vector2.ZERO
## Each card's cell in the grid, and its face once it is made, by the card's identity.
var _cells: Dictionary[int, Control] = {}
var _faces: Dictionary[int, CardFace] = {}
var _rings: Dictionary[int, Panel] = {}
var _tags: Dictionary[int, String] = {}
var _shown: Array[DeckbuilderCard] = []
## The cards selected, in the order they were selected: as many as are clicked for a sale, and
## one at most for a Removal or a Duplication.
var _selection: Array[DeckbuilderCard] = []
## The last of them, which the Inspector holds, or null.
var _selected: DeckbuilderCard = null
var _hovered: DeckbuilderCard = null
var _inspected: DeckbuilderCard = null
var _inspector: DeckbuilderInspector = null
var _count: Label = null
var _decks_line: Label = null
var _confirm: Button = null
var _close: Button = null
## What the window says in place of the cards when there is nothing to remove, or null.
var _empty: Label = null


## A Collection Window for [param use] of [param run]'s cards, selling them unless it is said
## otherwise, laid over everything on [param host], easing over [param ease_seconds] and
## counting the gold over [param count_seconds].
static func over(host: Control, run: Run, ease_seconds: float, count_seconds: float, use: Use = Use.SELL) \
		-> CollectionWindow:
	var made: CollectionWindow = CollectionWindow.new()
	made._run = run
	made._use = use
	made._ease_seconds = ease_seconds
	made._count_seconds = count_seconds
	host.add_child(made)
	made._build()
	return made


## A Collection Window over everything on [param host] for a Dilemma's pick of one of
## [param run]'s cards, [param use] LOSE or HEX, taking only those [param accepts] says, easing
## over [param ease_seconds]. Its picked signal hands the card back.
static func for_pick(host: Control, run: Run, ease_seconds: float, use: Use, accepts: Callable) -> CollectionWindow:
	var made: CollectionWindow = CollectionWindow.new()
	made._run = run
	made._use = use
	made._accepts = accepts
	made._ease_seconds = ease_seconds
	host.add_child(made)
	made._build()
	return made


## A Collection Window over everything on [param host] for applying [param mod], which
## [param run] holds, to one of the cards it could go on (HeldMods.candidates()), easing over
## [param ease_seconds]. Opened from the deckbuilder, [param working_deck] is the Deck being
## built. Its applied signal hands back the card the Mod went on.
static func for_mod(host: Control, run: Run, ease_seconds: float, mod: Mod, working_deck: WorkingDeck = null) \
		-> CollectionWindow:
	var made: CollectionWindow = CollectionWindow.new()
	made._run = run
	made._use = Use.APPLY
	made._mod = mod
	made._working_deck = working_deck
	made._candidates = run.held_mods.candidates(mod, run.collection, run.basic_lands)
	made._ease_seconds = ease_seconds
	host.add_child(made)
	made._build()
	return made


## "Currently in Aggro", "Currently in Aggro and Control" or "Currently in Aggro, Control,
## and Midrange": the Decks a card being sold is in, or nothing for none.
static func currently_in(decks: Array[String]) -> String:
	match decks.size():
		0:
			return ""
		1:
			return "Currently in %s" % decks[0]
		2:
			return "Currently in %s and %s" % [decks[0], decks[1]]
	return "Currently in %s, and %s" % [", ".join(decks.slice(0, decks.size() - 1)), decks[decks.size() - 1]]


## A card's tag: how many Decks it is in.
static func deck_tag(count: int) -> String:
	return "In 1 Deck" if count == 1 else "In %d Decks" % count


func _init() -> void:
	name = "CollectionWindow"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Nothing under the window takes a click.
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = DeckbuilderLook.theme()


func _process(_delta: float) -> void:
	_follow_cursor()
	_make_faces_near_view()


## A right-click anywhere on the window, while nothing is over it, lets every selected card go.
## It is caught here, before any part of the window stops it.
func _input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_RIGHT or _selection.is_empty():
		return
	var hovered: Control = get_viewport().gui_get_hovered_control()
	if hovered != null and (hovered == self or is_ancestor_of(hovered)):
		_select([] as Array[DeckbuilderCard])


func title_text() -> String:
	return _title.text


## The Mod being applied, or null.
func mod() -> Mod:
	return _mod


## The Mod Icon beside the title while a Mod is being applied, or null.
func mod_icon() -> ModIcon:
	return _mod_icon


## What the Mod being applied does, as written under the title, or "".
func mod_words() -> String:
	return _mod_words.written() if _mod_words != null else ""


## What the window was opened for.
func use() -> Use:
	return _use


## What the window says in place of the cards, or "" while it shows them.
func empty_text() -> String:
	return _empty.text if _empty != null else ""


func window() -> Control:
	return _window


func inspector() -> DeckbuilderInspector:
	return _inspector


func filter_bar() -> FilterBar:
	return _filter_bar


func columns() -> int:
	return _columns


## The cards the filter lets through, in its order.
func shown_cards() -> Array[DeckbuilderCard]:
	return _shown.duplicate()


## What takes [param card]'s clicks, where it stands in the grid.
func cell_of(card: DeckbuilderCard) -> Control:
	return _cells[card.id].get_node("Cover") as Control


## The tag [param card] carries, or "" for none.
func tag_of(card: DeckbuilderCard) -> String:
	return _tags.get(card.id, "")


func is_gray(card: DeckbuilderCard) -> bool:
	return not _can_take(card)


## [param card]'s face in the grid, or null while it is not made.
func face_of(card: DeckbuilderCard) -> CardFace:
	return _faces.get(card.id, null) as CardFace


## For a Removal: the plate of each Mod and Hex on the selected card, in slot order, which a
## click chooses; none while no card is selected.
func mod_choices() -> Array[PanelContainer]:
	if _use != Use.REMOVE or _selected == null:
		return [] as Array[PanelContainer]
	return _inspector.mod_plates()


## The heading over the Mods to choose from, or "".
func choose_heading() -> String:
	return _inspector.choice_heading()


## The Mod Slot of the Mod or Hex chosen for a Removal, or -1.
func chosen_mod() -> int:
	return _inspector.chosen() if _selected != null else -1


func is_choice_ringed(index: int) -> bool:
	return _inspector.chosen() == index


## Whether the Inspector's Card Text panel is showing.
func is_card_text_shown() -> bool:
	return _inspector.panel_titles().has("Card Text")


## The card selected last, which the Inspector holds, or null.
func selected() -> DeckbuilderCard:
	return _selected


## Every card selected, in the order they were selected.
func selected_cards() -> Array[DeckbuilderCard]:
	return _selection.duplicate()


func is_ringed(card: DeckbuilderCard) -> bool:
	return _rings.has(card.id) and _rings[card.id].visible


## What the Inspector shows: the card selected last, or with none the one under the cursor.
func inspected() -> DeckbuilderCard:
	return _inspected


func confirm_button() -> Button:
	return _confirm


## What the button that confirms reads, and the price on it, or "" for none.
func confirm_words() -> String:
	return StoreLook.button_words(_confirm)


func confirm_price() -> String:
	return StoreLook.button_price(_confirm)


## "Currently in …", or "".
func decks_line() -> String:
	return _decks_line.text


func gold_text() -> String:
	return _count.text


func close_button() -> Button:
	return _close


func close() -> void:
	closed.emit()
	# A window that is fading out neither follows the cursor nor makes faces: a free basic land
	# that took the Mod has a new identity, which no cell here is kept under.
	set_process(false)
	Easing.fade_out_and_free(self, _ease_seconds)


func _build() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_window = Panel.new()
	_window.position = WINDOW.position
	_window.size = WINDOW.size
	_window.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.add_theme_stylebox_override("panel", WindowLook.plate(int(WINDOW.size.y)))
	add_child(_window)
	_title = StoreLook.text(TITLES[_use], 32, StoreLook.TEXT, true)
	_title.position = Vector2(0, 6)
	_title.size = Vector2(WINDOW.size.x, TITLE_HEIGHT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_window.add_child(_title)
	var top: float = TITLE_HEIGHT + 8.0
	if _use == Use.APPLY:
		_head_with_mod()
		top += MOD_WORDS_HEIGHT
	var body_height: float = WINDOW.size.y - top - PAD - FOOT_HEIGHT - GAP
	_inspector = StoreLook.add_inspector(_window, Rect2(PAD, top, INSPECTOR_WIDTH, body_height))
	var left: float = PAD + INSPECTOR_WIDTH + GAP
	var across: float = WINDOW.size.x - left - PAD
	_add_filter_bar(Rect2(left, top, across, FILTER_HEIGHT))
	_add_grid(Rect2(left, top + FILTER_HEIGHT + GAP, across, body_height - FILTER_HEIGHT - GAP))
	_add_foot(Rect2(PAD, WINDOW.size.y - PAD - FOOT_HEIGHT, WINDOW.size.x - 2.0 * PAD, FOOT_HEIGHT))
	_lay_out_grid(true)
	_show_foot()
	Easing.fade_in(self, _ease_seconds)


## Heads the window with the Mod being applied: "Apply" and its name, its Mod Icon turning at
## the left of them, and what it does on a line under them.
func _head_with_mod() -> void:
	_title.text = TITLES[Use.APPLY] % _mod.name
	_mod_icon = ModIcon.turning(_mod.rarity)
	var wide: float = _title.get_minimum_size().x
	_mod_icon.position = Vector2(roundf((WINDOW.size.x - wide) / 2.0) - ModIcon.SIZE - 12.0,
			6.0 + roundf((TITLE_HEIGHT - ModIcon.SIZE) / 2.0))
	_mod_icon.size = Vector2(ModIcon.SIZE, ModIcon.SIZE)
	_window.add_child(_mod_icon)
	_mod_words = SymbolLabel.new()
	_mod_words.set_font_size(MOD_WORDS_SIZE)
	_mod_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mod_words.position = Vector2(PAD, TITLE_HEIGHT + 2.0)
	_mod_words.size = Vector2(WINDOW.size.x - 2.0 * PAD, MOD_WORDS_HEIGHT)
	_mod_words.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mod_words.write_in(ModText.of(_mod), StoreLook.TEXT)
	_window.add_child(_mod_words)


## The cards the window is opened over: the Collection's, or for applying a Mod the cards it
## could go on.
func _cards() -> Array[DeckbuilderCard]:
	return _candidates.duplicate() if _use == Use.APPLY else _run.collection.cards()


## The card of the window's with identity [param id], or null.
func _card(id: int) -> DeckbuilderCard:
	if _use != Use.APPLY:
		return _run.collection.card(id)
	for candidate: DeckbuilderCard in _candidates:
		if candidate.id == id:
			return candidate
	return null


## The cards the filter lets through, in its order. Applying a Mod, the free basic lands it
## lets through come after the Collection's cards, in their own order.
func _filtered() -> Array[DeckbuilderCard]:
	if _use != Use.APPLY:
		return _filter.apply(_run.collection.cards())
	var owned: Array[DeckbuilderCard] = []
	var free: Array[DeckbuilderCard] = []
	for candidate: DeckbuilderCard in _candidates:
		if _run.collection.owns(candidate):
			owned.append(candidate)
		elif _filter.matches(candidate):
			free.append(candidate)
	return _filter.apply(owned) + free


## The deckbuilder's pane, shaded in [param fill].
func _pane(place: Rect2, fill: Color) -> Panel:
	var made: Panel = Panel.new()
	made.position = place.position
	made.size = place.size
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.add_child(made)
	InspectorParts.shade_background(made, null, fill, DeckbuilderLook.PANEL_EDGE, DeckbuilderLook.PANEL_EDGE_WIDTH,
			DeckbuilderLook.PANEL_RADIUS)
	return made


func _add_filter_bar(place: Rect2) -> void:
	var pane: Panel = _pane(place, DeckbuilderLook.PANE)
	_filter_bar = FilterBar.new()
	_filter_bar.setup(_filter, _filtered().size(), _cards().size())
	_filter_bar.changed.connect(func() -> void: _lay_out_grid(true))
	_filter_bar.position = Vector2(8, 8)
	_filter_bar.size = place.size - Vector2(16, 16)
	_filter_bar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pane.add_child(_filter_bar)


func _add_grid(place: Rect2) -> void:
	var pane: Panel = _pane(place, DeckbuilderLook.COLUMN)
	if _use == Use.REMOVE and not _run.collection.cards().any(func(card: DeckbuilderCard) -> bool:
			return card.is_modified()):
		_empty = StoreLook.text(NOTHING_TO_REMOVE, 28, StoreLook.TEXT, false)
		_empty.set_anchors_preset(Control.PRESET_FULL_RECT)
		_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_empty.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pane.add_child(_empty)
		return
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.position = Vector2(10, 4)
	_scroll.size = place.size - Vector2(20, 8)
	_scroll.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pane.add_child(_scroll)
	_grid = Control.new()
	_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_grid)
	_card_size = Vector2(roundf(CARD_HEIGHT * CardGeometry.ASPECT), CARD_HEIGHT)
	var room: float = _scroll.size.x - DeckbuilderLayout.SCROLL_BAR - 2.0 * GRID_PAD.x
	_columns = maxi(1, floori((room + CARD_GAP.x) / (_card_size.x + CARD_GAP.x)))


## The foot: the gold held at the left; at the right the Decks a card being sold is in, the
## button that confirms, and Close.
func _add_foot(place: Rect2) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.position = place.position
	row.size = place.size
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.add_child(row)
	var gold: Control = StoreLook.gold_panel(_run.gold)
	row.add_child(gold)
	_count = StoreLook.count_of(gold)
	var room: Control = Control.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(room)
	_decks_line = StoreLook.text("", 22, StoreLook.TEXT, false)
	_decks_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_decks_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_decks_line.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	row.add_child(_decks_line)
	_confirm = StoreLook.price_button(CONFIRMS[_use])
	_confirm.pressed.connect(_on_confirm)
	row.add_child(_confirm)
	_close = StoreLook.button(CLOSE)
	_close.pressed.connect(close)
	row.add_child(_close)


## Puts the cards the filter lets through in their cells, in its order, and hides the rest.
func _lay_out_grid(resets_scroll: bool) -> void:
	if _grid == null:
		return
	_shown = _filtered()
	for cell: Control in _cells.values():
		cell.visible = false
	for index: int in _shown.size():
		var card: DeckbuilderCard = _shown[index]
		if not _cells.has(card.id):
			_make_cell(card)
		var cell: Control = _cells[card.id]
		cell.visible = true
		cell.position = GRID_PAD + Vector2(index % _columns, index / _columns) * (_card_size + CARD_GAP)
	var rows: int = ceili(_shown.size() / float(_columns))
	_grid.custom_minimum_size = Vector2(0, 2.0 * GRID_PAD.y + rows * (_card_size.y + CARD_GAP.y) - CARD_GAP.y)
	if resets_scroll:
		_scroll.scroll_vertical = 0
	_filter_bar.show_count(_shown.size(), _cards().size())


## A card's cell: where its face goes, the ring it wears when it is selected, its tag if it is
## in a Deck, and over them all what takes the mouse.
func _make_cell(card: DeckbuilderCard) -> void:
	var cell: Control = Control.new()
	cell.size = _card_size
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.add_child(cell)
	_cells[card.id] = cell
	var ring: Panel = Panel.new()
	ring.position = Vector2(-4, -4)
	ring.size = _card_size + Vector2(8, 8)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring_style: StyleBoxFlat = StyleBoxFlat.new()
	ring_style.bg_color = Color(0, 0, 0, 0)
	ring_style.border_color = SELECTED_RING
	ring_style.set_border_width_all(3)
	ring_style.set_corner_radius_all(int(_card_size.x * CardGeometry.CORNER) + 4)
	ring.add_theme_stylebox_override("panel", ring_style)
	ring.visible = _selection.has(card)
	cell.add_child(ring)
	_rings[card.id] = ring
	var decks: int = _decks_of(card).size()
	if _working_deck != null and _working_deck.contains(card):
		_tags[card.id] = IN_THIS_DECK
	elif decks > 0:
		_tags[card.id] = deck_tag(decks)
	if _tags.has(card.id):
		cell.add_child(_tag(_tags[card.id]))
	var cover: Control = Control.new()
	cover.name = "Cover"
	cover.size = _card_size
	# Pass, not stop: the wheel over a card still scrolls the grid.
	cover.mouse_filter = Control.MOUSE_FILTER_PASS
	cover.set_meta(&"card_id", card.id)
	cover.gui_input.connect(func(event: InputEvent) -> void:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_on_click(card))
	cell.add_child(cover)
	_show_cell(card)


## Grays [param card]'s cell if the window cannot take it, as it is now.
func _show_cell(card: DeckbuilderCard) -> void:
	var cell: Control = _cells[card.id]
	var can_take: bool = _can_take(card)
	cell.modulate = Color.WHITE if can_take else GRAY
	(cell.get_node("Cover") as Control).mouse_default_cursor_shape = \
			Control.CURSOR_POINTING_HAND if can_take else Control.CURSOR_ARROW


## Whether the window can take [param card] for what it was opened for.
func _can_take(card: DeckbuilderCard) -> bool:
	match _use:
		Use.REMOVE:
			return card.is_modified()
		Use.DUPLICATE:
			return _run.can_duplicate(card)
		Use.LOSE, Use.HEX:
			return not _accepts.is_valid() or bool(_accepts.call(card))
		Use.APPLY:
			# Only the cards the Mod could go on are shown.
			return true
	return _run.can_sell(card)


## A tag standing half above its card, in the middle of its top edge.
func _tag(words: String) -> Control:
	var pill: PanelContainer = PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = TAG_FILL
	style.border_color = TAG_EDGE
	style.set_border_width_all(2)
	style.set_corner_radius_all(11)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 0
	style.content_margin_bottom = 1
	pill.add_theme_stylebox_override("panel", style)
	pill.add_child(StoreLook.text(words, 16, StoreLook.TEXT, true))
	pill.anchor_left = 0.5
	pill.anchor_right = 0.5
	pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pill.offset_top = -13
	return pill


## The names of the Decks [param card] is in, in the Deckbox's order.
func _decks_of(card: DeckbuilderCard) -> Array[String]:
	return _decks_holding([card] as Array[DeckbuilderCard])


## The names of the Decks any of [param cards] is in, in the Deckbox's order.
func _decks_holding(cards: Array[DeckbuilderCard]) -> Array[String]:
	var names: Array[String] = []
	for deck: Deck in _run.deckbox.decks():
		if cards.any(func(card: DeckbuilderCard) -> bool: return deck.card_ids.has(card.id)):
			names.append(deck.name)
	return names


## Makes the faces of the shown cards in view and a little beyond that are not made yet, for
## as long as FACE_BUDGET_MSEC allows this frame. Their art is asked for first, for worker
## threads to load, and a face is made once its art is ready. One face at least is made each
## frame, waiting for its art if none is ready.
func _make_faces_near_view() -> void:
	if _shown.is_empty():
		return
	var row_height: float = _card_size.y + CARD_GAP.y
	var first_row: int = maxi(0, floori((_scroll.scroll_vertical - GRID_PAD.y) / row_height) - ROWS_AHEAD)
	var last_row: int = ceili((_scroll.scroll_vertical + _scroll.size.y) / row_height) + ROWS_AHEAD
	var art: ArtLibrary = ArtLibrary.shared()
	var unmade: Array[DeckbuilderCard] = []
	for index: int in range(first_row * _columns, mini(_shown.size(), (last_row + 1) * _columns)):
		if not _faces.has(_shown[index].id):
			art.request(_shown[index].art_key())
			unmade.append(_shown[index])
	var started: int = Time.get_ticks_msec()
	var has_made: bool = false
	for card: DeckbuilderCard in unmade:
		if has_made and Time.get_ticks_msec() - started >= FACE_BUDGET_MSEC:
			return
		if art.is_ready(card.art_key()):
			_make_face(card)
			has_made = true
	if not has_made and not unmade.is_empty():
		_make_face(unmade[0])


## Makes [param card]'s face, under everything else in its cell.
func _make_face(card: DeckbuilderCard) -> void:
	var face: CardFace = DeckbuilderFace.make(card, CARD_HEIGHT)
	_cells[card.id].add_child(face)
	_cells[card.id].move_child(face, 0)
	_faces[card.id] = face


## The card under the cursor, asked each frame (conventions, "Ask where the cursor is each
## frame"), which the Inspector shows while none is selected.
func _follow_cursor() -> void:
	var hovered: Control = get_viewport().gui_get_hovered_control()
	var card: DeckbuilderCard = null
	if hovered != null and hovered.has_meta(&"card_id"):
		card = _card(hovered.get_meta(&"card_id") as int)
	if card != _hovered:
		_hovered = card
		_show_inspected()


## A click on a card the window can take lets it go if it is selected. Otherwise, for a sale,
## it joins the cards selected; for a Removal or a Duplication, it is selected in place of any
## other.
func _on_click(card: DeckbuilderCard) -> void:
	if not _can_take(card):
		return
	var cards: Array[DeckbuilderCard] = _selection.duplicate()
	if cards.has(card):
		cards.erase(card)
	elif _use == Use.SELL:
		cards.append(card)
	else:
		cards = [card]
	_select(cards)


## Selects [param cards] in place of whatever was selected, each ringed, the Inspector holding
## the last of them.
func _select(cards: Array[DeckbuilderCard]) -> void:
	_unring()
	_selection = cards
	_selected = cards.back() if not cards.is_empty() else null
	for card: DeckbuilderCard in cards:
		if _rings.has(card.id):
			_rings[card.id].visible = true
	_show_inspected(true)
	_show_foot()


## Takes the ring off every card selected.
func _unring() -> void:
	for card: DeckbuilderCard in _selection:
		if _rings.has(card.id):
			_rings[card.id].visible = false


## Shows the card selected last in the Inspector, or with none selected the one under the cursor,
## if that has changed or [param is_changed]. For a Removal the selected card's Mods and Hexes
## are offered there, made clickable as soon as they are listed, so nothing is eased.
func _show_inspected(is_changed: bool = false) -> void:
	var card: DeckbuilderCard = _selected if _selected != null else _hovered
	# Applying a Mod, a card reads the same selected or not, and is not read again.
	if card == _inspected and (not is_changed or _use == Use.APPLY):
		return
	_inspected = card
	# Applying a Mod, the Inspector shows the card as the Mod would make it.
	var read: DeckbuilderCard = card.with_mod(_mod) if _use == Use.APPLY and card != null else card
	_inspector.show_card(read, (INSPECTOR_WIDTH - 20.0) / CardGeometry.ASPECT,
			0.0 if _use == Use.REMOVE else _ease_seconds)
	if _use == Use.REMOVE and card != null and card == _selected:
		_offer_mods()


## Heads the Inspector's list of the selected card's Mods and Hexes with "Choose one to
## remove." and lets a click on one choose it.
func _offer_mods() -> void:
	_inspector.offer_mod_choice(CHOOSE_ONE)
	var plates: Array[PanelContainer] = _inspector.mod_plates()
	for index: int in plates.size():
		StoreLook.take_clicks(plates[index], func() -> void:
			_inspector.ring_choice(index)
			_show_foot())


## What the foot says now: the Decks the cards being sold are in, and on the button the price,
## what they sell for together for a sale, red when it cannot be paid, the button off until
## there is something to confirm.
func _show_foot() -> void:
	_decks_line.text = ""
	match _use:
		Use.SELL:
			var paid: int = 0
			for card: DeckbuilderCard in _selection:
				paid += Prices.sale_of_card(card)
			_decks_line.text = currently_in(_decks_holding(_selection))
			StoreLook.set_button_price(_confirm, paid if not _selection.is_empty() else -1, true,
					not _selection.is_empty())
		Use.REMOVE:
			var can_pay: bool = _run.gold >= Prices.REMOVAL
			StoreLook.set_button_price(_confirm, Prices.REMOVAL, can_pay, can_pay and chosen_mod() >= 0)
		Use.DUPLICATE:
			var price: int = Prices.of_card(_selected) if _selected != null else -1
			StoreLook.set_button_price(_confirm, price, _run.gold >= price, _selected != null and _run.gold >= price)
		Use.LOSE, Use.HEX:
			if _use == Use.LOSE and _selected != null:
				_decks_line.text = currently_in(_decks_of(_selected))
			StoreLook.set_button_price(_confirm, -1, true, _selected != null)
		Use.APPLY:
			StoreLook.set_button_price(_confirm, -1, true, _selected != null)


func _on_confirm() -> void:
	match _use:
		Use.SELL:
			_sell()
		Use.REMOVE:
			_remove()
		Use.DUPLICATE:
			_duplicate()
		Use.LOSE, Use.HEX:
			if _selected != null:
				var card: DeckbuilderCard = _selected
				close()
				picked.emit(card)
		Use.APPLY:
			_apply()


## Sells every selected card, in the order they were selected: they leave the Collection and
## every Deck, the rest close up, and the gold counts up once by what they sold for together.
func _sell() -> void:
	var sold_cards: Array[DeckbuilderCard] = []
	for card: DeckbuilderCard in _selection:
		if _run.sell(card) == "":
			sold_cards.append(card)
	if sold_cards.is_empty():
		return
	_take_out(sold_cards)
	StoreLook.count_gold(_count, _run.gold, _count_seconds)
	sold.emit()


## Takes the chosen Mod or Hex off the selected card: its face is drawn again and the gold
## counts down. The card stays selected while it has another; a basic land that has lost its
## last leaves the Collection, as a free basic land again.
func _remove() -> void:
	var card: DeckbuilderCard = _selected
	if card == null or _run.remove_mod(card, chosen_mod()) != "":
		return
	if not _run.collection.owns(card):
		_take_out([card] as Array[DeckbuilderCard])
	else:
		if _faces.has(card.id):
			_faces[card.id].queue_free()
			_faces.erase(card.id)
		_show_cell(card)
		# The card stays selected while it has another Mod or Hex to take off.
		var still: Array[DeckbuilderCard] = []
		if card.is_modified():
			still.append(card)
		_select(still)
	StoreLook.count_gold(_count, _run.gold, _count_seconds)
	removed.emit()


## Puts the Mod on the selected card for good, using one held copy up, and closes the window. A
## free basic land becomes the Collection's with it, in no Deck (A558, ADR 0029).
func _apply() -> void:
	var card: DeckbuilderCard = _selected
	if card == null or not _run.held_mods.apply(_mod, card, _run.collection):
		return
	close()
	applied.emit(card)


## Duplicates the selected card, which closes the window: a visit has one Duplication.
func _duplicate() -> void:
	if _selected == null or _run.duplicate_card(_selected) != "":
		return
	StoreLook.count_gold(_count, _run.gold, _count_seconds)
	duplicated.emit()
	close()


## Takes the cells of [param cards] out of the grid, the rest closing up, and lets every
## selected card go.
func _take_out(cards: Array[DeckbuilderCard]) -> void:
	_unring()
	for card: DeckbuilderCard in cards:
		var cell: Control = _cells[card.id]
		_cells.erase(card.id)
		_faces.erase(card.id)
		_rings.erase(card.id)
		_tags.erase(card.id)
		Easing.fade_out_and_free(cell, _ease_seconds)
	_selection.clear()
	_selected = null
	_hovered = null
	_inspected = null
	_inspector.show_card(null, (INSPECTOR_WIDTH - 20.0) / CardGeometry.ASPECT)
	_lay_out_grid(false)
	_show_foot()
