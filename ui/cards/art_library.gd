class_name ArtLibrary
extends RefCounted
## The card art shipped with the game for offline play (A226): one image per Card Definition
## in content/art/, named by the definition's file name, and one manifest holding each
## image's Scryfall credits and focus point (A233). Art belongs to the Card Definition, so a
## renamed Run Card keeps its art.
##
## Loading a picture takes about 7 ms, too long for a frame that makes several faces. So a
## picture asked for is kept loaded, up to KEPT of them, and a screen that is about to show
## cards can request() their art first: worker threads load it, and is_ready() says when a
## face can be made from it without waiting.

const FOLDER: String = "res://content/art/"
const MANIFEST: String = "res://content/art/art.json"
## Emblem art is put there by hand, named after the Emblem's file, with a manifest of its
## own holding each picture's artist and focus point (ADR 0033). An Emblem's key is its file
## name after EMBLEMS, "emblems/diviners_boon", so the same code finds its image.
const EMBLEMS: String = "emblems/"
const EMBLEM_MANIFEST: String = "res://content/art/emblems/art.json"
## Token art is fetched like card art, into content/art/tokens/, named after the Token
## Definition's file in content/tokens/ and kept in the card manifest under that key (game
## ADR 0045): "tokens/cat_1_1_white".
const TOKENS: String = "tokens/"
const MIDDLE: Vector2 = Vector2(0.5, 0.5)
## How many pictures are kept loaded. A screenful of the Collection and a Deck are about a
## hundred; a picture is about 1.5 MB loaded.
const KEPT: int = 128

## Card file name → {"set", "collector_number", "artist", "scryfall_id", "focus": [x, y]}.
var entries: Dictionary = {}
## The most pictures kept loaded. Tests replace it.
var kept_limit: int = KEPT

## Art key → its picture, kept loaded: the one asked for longest ago first.
var _kept: Dictionary[String, Texture2D] = {}
## The art keys a worker thread is loading, or has loaded and not yet handed over.
var _loading: Dictionary[String, bool] = {}

static var _shared: ArtLibrary = null


## The library the faces draw from, loaded once.
static func shared() -> ArtLibrary:
	if _shared == null:
		_shared = ArtLibrary.new()
	return _shared


func _init() -> void:
	entries = _read(MANIFEST)
	var emblems: Dictionary = _read(EMBLEM_MANIFEST)
	for key: String in emblems:
		entries[EMBLEMS + key] = emblems[key]


## The art for [param key], or null when the card has none (a Card Face then shows its name
## in the art window). It is kept loaded. Art a worker thread is still loading is waited for.
func texture(key: String) -> Texture2D:
	if _kept.has(key):
		var kept: Texture2D = _kept[key]
		# Asked for again, it is the last to be let go.
		_kept.erase(key)
		_kept[key] = kept
		return kept
	if not has_art(key):
		return null
	var art: Texture2D = null
	if _loading.has(key):
		_loading.erase(key)
		art = ResourceLoader.load_threaded_get(_path(key)) as Texture2D
	else:
		art = load(_path(key)) as Texture2D
	_keep(key, art)
	return art


## Starts loading [param key]'s art on a worker thread, unless it is kept, is loading
## already or the card has none. texture() then answers without loading once is_ready().
func request(key: String) -> void:
	if _kept.has(key) or _loading.has(key) or not has_art(key):
		return
	_take_loaded()
	if ResourceLoader.load_threaded_request(_path(key)) == OK:
		_loading[key] = true


## Whether texture() would answer for [param key] without loading or waiting: its art is
## kept, a worker thread has finished with it, or the card has none.
func is_ready(key: String) -> bool:
	if _kept.has(key):
		return true
	if _loading.has(key):
		return ResourceLoader.load_threaded_get_status(_path(key)) != ResourceLoader.THREAD_LOAD_IN_PROGRESS
	return not has_art(key)


## Takes every picture asked for and not yet handed over, waiting for those a worker thread
## is still loading, and keeps it.
func take_requested() -> void:
	for key: String in _loading.keys():
		_loading.erase(key)
		_keep(key, ResourceLoader.load_threaded_get(_path(key)) as Texture2D)


## Has the shared library, if one was made, take everything it asked for. Godot counts a
## picture asked for and never taken as leaked when it quits (conventions, "The run ends
## clean"), so a test run ends with this (tests/support/end_clean.gd).
static func take_shared_requests() -> void:
	if _shared != null:
		_shared.take_requested()


## Whether a worker thread is loading [param key]'s art, or has loaded it and no one has
## asked for it since.
func is_loading(key: String) -> bool:
	return _loading.has(key)


## Whether [param key]'s art is kept loaded.
func is_kept(key: String) -> bool:
	return _kept.has(key)


## How many pictures are kept loaded.
func kept_count() -> int:
	return _kept.size()


## Lets every kept picture go: each stays loaded only while something else holds it.
func forget_kept() -> void:
	_kept.clear()


## Whether [param key]'s image is in content/art/, imported or not.
func has_image(key: String) -> bool:
	return key != "" and FileAccess.file_exists(FOLDER + key + ".jpg")


## Whether [param key] has art that can be loaded.
func has_art(key: String) -> bool:
	return key != "" and ResourceLoader.exists(_path(key))


## The art key of the card named [param card_name]: what its Card Definition's file is
## named, its name in lower case with apostrophes left out and every other run of marks and
## spaces made one underscore. "Brimaz, King of Oreskos" is brimaz_king_of_oreskos.
static func card_key(card_name: String) -> String:
	var plain: String = card_name.to_lower().replace("'", "").replace("’", "")
	var words: PackedStringArray = []
	for found: RegExMatch in RegEx.create_from_string("[a-z0-9]+").search_all(plain):
		words.append(found.get_string())
	return "_".join(words)


## The art key of the Emblem authored in the file named [param file_name].
static func emblem_key(file_name: String) -> String:
	return EMBLEMS + file_name


## The art key of the token made from the Token Definition in the file [param file_name].
static func token_key(file_name: String) -> String:
	return TOKENS + file_name


func artist(key: String) -> String:
	return str((entries.get(key, {}) as Dictionary).get("artist", ""))


## The point of the art (0 to 1 on each axis) a crop keeps as near its middle as it can.
func focus(key: String) -> Vector2:
	var saved: Variant = (entries.get(key, {}) as Dictionary).get("focus", null)
	# Variant: a JSON array, or nothing when the focus was never set.
	if saved is Array and (saved as Array).size() == 2:
		return Vector2(float((saved as Array)[0]), float((saved as Array)[1]))
	return MIDDLE


## The art for [param key] cropped to cover a box of [param box_size] around its focus
## point, or null when the card has none.
func cropped(key: String, box_size: Vector2) -> Texture2D:
	var art: Texture2D = texture(key)
	if art == null:
		return null
	var size: Vector2 = art.get_size()
	var region: Rect2 = crop(size, box_size, focus(key))
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = art
	atlas.region = Rect2(region.position * size, region.size * size)
	return atlas


## Moves [param key]'s focus point. Call save() to keep it.
func set_focus(key: String, point: Vector2) -> void:
	var entry: Dictionary = entries.get(key, {})
	entry["focus"] = [snappedf(point.x, 0.001), snappedf(point.y, 0.001)]
	entries[key] = entry


func save() -> void:
	# Emblem art has its own manifest, kept by hand.
	var cards: Dictionary = {}
	for key: String in entries:
		if not key.begins_with(EMBLEMS):
			cards[key] = entries[key]
	var file: FileAccess = FileAccess.open(MANIFEST, FileAccess.WRITE)
	file.store_string(JSON.stringify(cards, "\t", true) + "\n")


## The part of an image of [param art_size] (in UV, 0 to 1) that covers a box of
## [param box_size] without stretching: centered on [param point] unless that would show
## past the art's edge, where it stops.
static func crop(art_size: Vector2, box_size: Vector2, point: Vector2) -> Rect2:
	var art_aspect: float = art_size.x / art_size.y
	var box_aspect: float = box_size.x / box_size.y
	var scale: Vector2 = Vector2(box_aspect / art_aspect, 1.0) if art_aspect > box_aspect else Vector2(1.0, art_aspect / box_aspect)
	var corner: Vector2 = (point - scale / 2.0).clamp(Vector2.ZERO, Vector2.ONE - scale)
	return Rect2(corner, scale)


func _path(key: String) -> String:
	return FOLDER + key + ".jpg"




## Keeps [param art] loaded as [param key]'s, and lets go of those asked for longest ago
## while there are more than kept_limit.
func _keep(key: String, art: Texture2D) -> void:
	if art == null:
		return
	_kept[key] = art
	while _kept.size() > kept_limit:
		_kept.erase(_kept.keys()[0])


## Takes from the worker threads the art they have finished loading, and keeps it. Art that
## no one came back for (its cards scrolled away) would otherwise stay loaded uncounted.
func _take_loaded() -> void:
	for key: String in _loading.keys():
		if ResourceLoader.load_threaded_get_status(_path(key)) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_loading.erase(key)
			_keep(key, ResourceLoader.load_threaded_get(_path(key)) as Texture2D)


## The manifest at [param path] as a Dictionary; empty if there is none or it is not one.
static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	# Variant: parsed JSON is open-ended until checked.
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}
