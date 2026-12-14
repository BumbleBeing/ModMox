class_name CardSpec
extends RefCounted
## A Card Spec (ADR 0130): a Card Definition written as indented text, as a .card file holds
## it, and what reading that text gives: the Card Definition, or the problems that kept it
## from being read.
##
## It reaches every primitive by reflection on the global class list and each class's
## fields, so a primitive added to the engine is written and read with no change here. Four
## spellings are shorthand: a mana cost is written {1}{W}, a ConstantValue is a bare number,
## a Script is its class name, and a Card Definition's types are one type line.
##
## Writing rules:
## - A field is written when it differs from what a reader would already have there: a
##   fresh instance, with every field written before it applied in order (so a setter that
##   builds parts, as ReconfigureAbility's does, leaves those parts unsaid). An enum field
##   is always written, so no choice is left to an unseen default.
## - A class name drops the suffix its slot implies (ExileEffect in an effect slot is
##   Exile) and is left out entirely when the value is exactly the slot's own class.
## - A name of more than one word that names one thing is one word, joined by underscores:
##   a field (mana_cost, links_to_source) or a choice (plus_one_plus_one,
##   until_end_of_turn), so it never reads as several entries. Both are the engine's own
##   names: a field's, less any "is_", and an enum constant's, in lower case. Text that is
##   only text (a card's name, its subtypes) is written as it is, and a class name is
##   already one word. The reader refuses the spaced form and says how to write it.
## - A list of objects repeats its field's singular name, one line for each item.
## - A part saved in a file of its own, as a Token Definition is, is written as its path and
##   read with load(), so every card that links it shares the one loaded file.
##
## Reading builds its reflection tables once and keeps them, so it runs on the main thread.

const INDENT: String = "  "
## Splits a type line's types from its subtypes.
const DASH: String = "—"
const _CARD_CLASS: String = "MmCardDefinition"
const _JOINED: String = "a name of more than one word is written as one, joined by underscores"
## The card fields spelled by the card's own header, in the order they are written.
const _HEADER: Array[String] = ["name", "mana_cost", "card_types", "supertypes", "subtypes",
	"power", "toughness", "rarity", "abilities", "adventure"]

## The Card Definition the text spells, or null when there are [member problems].
var definition: MmCardDefinition = null
## What kept the text from being read, each starting with its line: "line 4: ...".
var problems: Array[String] = []

## Each global class's base class, and the path of its script.
static var _bases: Dictionary[String, String] = {}
static var _paths: Dictionary[String, String] = {}
## Each script's stored fields, and the key each is written under, by script path.
static var _fields_by_script: Dictionary[String, Array] = {}
static var _keys_by_script: Dictionary[String, Dictionary] = {}
## Each enum hint string's constant names, by value.
static var _enum_names_by_hint: Dictionary[String, Dictionary] = {}


## The Card Spec of [param card_definition].
static func write(card_definition: MmCardDefinition) -> String:
	_ensure_classes()
	var lines: PackedStringArray = []
	_write_card(card_definition, 0, lines)
	return "\n".join(lines) + "\n"


## What [param text] spells: the Card Definition, or the problems that kept it from being
## read.
static func read(text: String) -> CardSpec:
	_ensure_classes()
	var spec: CardSpec = new()
	spec._read(text)
	return spec


## Whether two values hold the same composition: the same classes and field values, all the
## way down. Below the top, a part in a file of its own matches only the same file. Object
## identity is not compared.
static func equal(a: Variant, b: Variant) -> bool:
	return _same(a, b, true)


## Every short class name that may fill [param slot], a class such as "MmEffect", sorted.
static func kinds(slot: String) -> PackedStringArray:
	_ensure_classes()
	var names: PackedStringArray = []
	for class_name_: String in _bases:
		if class_name_ != slot and _is_a(class_name_, slot):
			names.append(_short_name(class_name_, slot))
	names.sort()
	return names


# --- Writing ---------------------------------------------------------------------------

static func _write_card(card_definition: MmCardDefinition, depth: int, lines: PackedStringArray) -> void:
	var pad: String = INDENT.repeat(depth)
	var properties: Dictionary[String, Dictionary] = _properties_of(card_definition)
	lines.append(pad + "name: " + _string_text(card_definition.name, false))
	if card_definition.mana_cost != null:
		lines.append(pad + "mana_cost: " + card_definition.mana_cost.describe())
	var spaced: bool = card_definition.subtypes.any(func(subtype: String) -> bool: return subtype.contains(" "))
	if spaced:
		for field: String in ["supertypes", "card_types", "subtypes"]:
			if not (card_definition.get(field) as Array).is_empty():
				_write_value(_spoken(field), "", properties[field], card_definition.get(field), depth, lines)
	elif _has_types(card_definition):
		lines.append(pad + "types: " + _type_line(card_definition, properties))
	if card_definition.card_types.has(MmCardTypes.CardType.CREATURE) or card_definition.power != 0 \
			or card_definition.toughness != 0:
		lines.append(pad + "power: %d" % card_definition.power)
		lines.append(pad + "toughness: %d" % card_definition.toughness)
	_write_fields(card_definition, depth, lines, _HEADER)
	_write_value("rarity", "", properties["rarity"], card_definition.rarity, depth, lines)
	for ability: MmAbility in card_definition.abilities:
		if depth == 0:
			lines.append("")
		_write_object("ability", ability, "MmAbility", depth, lines)
	if card_definition.adventure != null:
		if depth == 0:
			lines.append("")
		lines.append(pad + "adventure:")
		_write_card(card_definition.adventure, depth + 1, lines)


static func _has_types(card_definition: MmCardDefinition) -> bool:
	return not (card_definition.supertypes.is_empty() and card_definition.card_types.is_empty()
		and card_definition.subtypes.is_empty())


static func _type_line(card_definition: MmCardDefinition, properties: Dictionary[String, Dictionary]) -> String:
	var words: PackedStringArray = []
	var super_names: Dictionary = _enum_names(_element(properties["supertypes"])["hint"] as String)
	var type_names: Dictionary = _enum_names(_element(properties["card_types"])["hint"] as String)
	for supertype: int in card_definition.supertypes:
		words.append(super_names[supertype])
	for card_type: int in card_definition.card_types:
		words.append(type_names[card_type])
	var line: String = " ".join(words)
	if not card_definition.subtypes.is_empty():
		line += (" " if line != "" else "") + DASH + " " + " ".join(card_definition.subtypes)
	return line


## Writes each field of [param object] a reader would not already have, in field order.
static func _write_fields(object: Object, depth: int, lines: PackedStringArray, skip: Array[String]) -> void:
	var baseline: Object = (object.get_script() as Script).new()
	var keys: Dictionary = _keys_of(object)
	for property: Dictionary in _fields(object):
		var field: String = property["name"]
		if skip.has(field):
			continue
		var value: Variant = object.get(field)
		if not _is_enum(property) and _same(value, baseline.get(field)):
			continue
		var key: Dictionary = keys[field]
		_write_value(key["key"] as String, key["item"] as String, property, value, depth, lines)
		baseline.set(field, _copy(value))


static func _write_value(key: String, item_key: String, property: Dictionary, value: Variant,
		depth: int, lines: PackedStringArray) -> void:
	var pad: String = INDENT.repeat(depth)
	match property["type"] as int:
		TYPE_BOOL:
			lines.append(pad + key + ": " + ("yes" if value else "no"))
		TYPE_INT:
			if _is_enum(property):
				lines.append(pad + key + ": " + _enum_word(property["hint_string"] as String, value as int))
			else:
				lines.append(pad + key + ": " + str(value))
		TYPE_STRING:
			lines.append(pad + key + ": " + _string_text(value as String, false))
		TYPE_OBJECT:
			if value == null:
				lines.append(pad + key + ": none")
			else:
				_write_object(key, value as Object, property["class_name"] as String, depth, lines)
		TYPE_ARRAY:
			var items: Array = value
			var element: Dictionary = _element(property)
			if items.is_empty():
				lines.append(pad + key + ": none")
			elif element["type"] == TYPE_OBJECT:
				for item: Object in items:
					_write_object(item_key if item_key != "" else key, item, element["class"] as String, depth, lines)
			else:
				var words: PackedStringArray = []
				for item: Variant in items:
					words.append(_scalar_text(element, item))
				lines.append(pad + key + ": " + ", ".join(words))
		_:
			push_error("A Card Spec cannot write %s, a value of type %s" % [property["name"],
				type_string(property["type"] as int)])


static func _write_object(key: String, object: Object, slot: String, depth: int, lines: PackedStringArray) -> void:
	var pad: String = INDENT.repeat(depth)
	if object is Script:
		lines.append(pad + key + ": " + String((object as Script).get_global_name()))
	elif _is_file(object):
		lines.append(pad + key + ": " + (object as Resource).resource_path)
	elif object is MmManaCost:
		lines.append(pad + key + ": " + (object as MmManaCost).describe())
	elif object is ConstantValue and _is_a("ConstantValue", slot):
		lines.append(pad + key + ": " + str((object as ConstantValue).value))
	elif object is MmCardDefinition:
		lines.append(pad + key + ":")
		_write_card(object as MmCardDefinition, depth + 1, lines)
	else:
		var class_name_: String = _class_of(object)
		var header: String = "" if class_name_ == slot else _short_name(class_name_, slot)
		lines.append(pad + key + ":" + ("" if header == "" else " " + header))
		_write_fields(object, depth + 1, lines, [])


static func _scalar_text(element: Dictionary, item: Variant) -> String:
	match element["type"] as int:
		TYPE_INT:
			if element["hint"] != "":
				return _enum_word(element["hint"] as String, item as int)
			return str(item)
		TYPE_STRING:
			return _string_text(item as String, true)
		TYPE_VECTOR2I:
			var pair: Vector2i = item
			return "%d %d" % [pair.x, pair.y]
	push_error("A Card Spec cannot write a list of %s" % type_string(element["type"] as int))
	return "?"


## [param text] as written: as it is, or quoted where it could be misread.
static func _string_text(text: String, in_list: bool) -> String:
	var plain: bool = text != "" and text == text.strip_edges() and not text.contains("\n") \
			and not text.contains("\"") and not text.begins_with("#") and not text.contains(" #") \
			and not text.contains("\t#") and text != "none" and not (in_list and text.contains(","))
	return text if plain else JSON.stringify(text)


## A copy a baseline can be given without sharing anything with the card being written.
static func _copy(value: Variant) -> Variant:
	if value is Script or value == null or _is_file(value):
		return value
	if value is Resource:
		return (value as Resource).duplicate(true)
	if value is Array:
		var copy: Array = (value as Array).duplicate(false)
		for index: int in copy.size():
			if copy[index] is Resource and not (copy[index] is Script) and not _is_file(copy[index]):
				copy[index] = (copy[index] as Resource).duplicate(true)
		return copy
	return value


# --- Reading ---------------------------------------------------------------------------

func _read(text: String) -> void:
	var root: Dictionary = _parse_tree(text)
	var read_definition: MmCardDefinition = MmCardDefinition.new()
	_apply_fields(read_definition, _CARD_CLASS, root["children"] as Array, 1)
	if read_definition.name == "" and problems.is_empty():
		problems.append("line 1: a card needs a name")
	definition = read_definition if problems.is_empty() else null


func _parse_tree(text: String) -> Dictionary:
	var root: Dictionary = {"depth": -1, "children": [], "line": 0, "key": "", "value": ""}
	var stack: Array[Dictionary] = [root]
	var number: int = 0
	for raw: String in text.split("\n"):
		number += 1
		var body: String = _without_comment(raw).strip_edges(false, true)
		if body.strip_edges() == "":
			continue
		var spaces: int = body.length() - body.strip_edges(true, false).length()
		if body.left(spaces).contains("\t"):
			problems.append("line %d: indent with spaces, not tabs" % number)
			continue
		if spaces % INDENT.length() != 0:
			problems.append("line %d: indent by two spaces at a time" % number)
		var depth: int = spaces / INDENT.length()
		body = body.strip_edges()
		var colon: int = body.find(":")
		if colon == -1:
			problems.append("line %d: expected \"field: value\", found \"%s\"" % [number, body])
			continue
		var node: Dictionary = {"depth": depth, "children": [], "line": number,
			"key": body.left(colon).strip_edges(), "value": body.substr(colon + 1).strip_edges()}
		while (stack.back()["depth"] as int) >= depth:
			stack.pop_back()
		if depth > (stack.back()["depth"] as int) + 1:
			problems.append("line %d: indented further than the line above it allows" % number)
			depth = (stack.back()["depth"] as int) + 1
			node["depth"] = depth
		(stack.back()["children"] as Array).append(node)
		stack.append(node)
	return root


static func _without_comment(line: String) -> String:
	var quoted: bool = false
	var escaped: bool = false
	for index: int in line.length():
		var character: String = line[index]
		if escaped:
			escaped = false
		elif quoted and character == "\\":
			escaped = true
		elif character == "\"":
			quoted = not quoted
		elif character == "#" and not quoted and (index == 0 or line[index - 1] == " " or line[index - 1] == "\t"):
			return line.left(index)
	return line


## Sets each field [param nodes] gives on [param object], in file order, so a setter sees
## every field written before its own. [param line] is the line that names the part.
func _apply_fields(object: Object, slot: String, nodes: Array, line: int) -> void:
	var keys: Dictionary[String, Dictionary] = {}
	var table: Dictionary = _keys_of(object)
	var properties: Dictionary[String, Dictionary] = _properties_of(object)
	for field: String in properties:
		var entry: Dictionary = table[field]
		keys[entry["key"] as String] = {"field": field, "item": false}
		if entry["item"] != "":
			keys[entry["item"] as String] = {"field": field, "item": true}
	var seen: Dictionary[String, bool] = {}
	for node: Dictionary in nodes:
		var key: String = node["key"]
		var node_line: int = node["line"]
		if object is MmCardDefinition and key == "types":
			_apply_type_line(object as MmCardDefinition, node, properties)
			continue
		if not keys.has(key) and keys.has(key.replace(" ", "_")):
			problems.append("line %d: write \"%s\" as %s: %s" % [node_line, key, key.replace(" ", "_"), _JOINED])
			continue
		if not keys.has(key):
			problems.append("line %d: %s has no field \"%s\". Its fields are: %s" % [node_line,
				_kind_name(object, slot), key, ", ".join(_spoken_keys(object))])
			continue
		var field: String = keys[key]["field"]
		var property: Dictionary = properties[field]
		var element: Dictionary = _element(property) if property["type"] == TYPE_ARRAY else {}
		if not element.is_empty() and element["type"] == TYPE_OBJECT:
			if not seen.has(field) or node["value"] == "none":
				var fresh: Array = (object.get(field) as Array).duplicate(false)
				fresh.clear()
				object.set(field, fresh)
			seen[field] = true
			if node["value"] == "none" and (node["children"] as Array).is_empty():
				continue
			var item: Object = _read_object(node, element["class"] as String)
			if item != null:
				(object.get(field) as Array).append(item)
			continue
		if seen.has(field):
			problems.append("line %d: \"%s\" is given twice" % [node_line, key])
			continue
		seen[field] = true
		var count: int = problems.size()
		var value: Variant = _read_value(node, property, object.get(field))
		if problems.size() == count:
			object.set(field, value)
	# ADR 0130: every choice is written, so none is left to a default a reader cannot see.
	for field: String in properties:
		if _is_enum(properties[field]) and not seen.has(field):
			problems.append("line %d: %s leaves out \"%s\", one of: %s. Every choice is written" % [line,
				"The card" if object is MmCardDefinition else _kind_name(object, slot), table[field]["key"],
				", ".join(_enum_values(properties[field]["hint_string"] as String).keys())])


func _read_value(node: Dictionary, property: Dictionary, current: Variant) -> Variant:
	var text: String = node["value"]
	var line: int = node["line"]
	var type: int = property["type"]
	if type != TYPE_OBJECT and not (node["children"] as Array).is_empty():
		problems.append("line %d: \"%s\" takes a value on its own line, with nothing under it" % [line, node["key"]])
		return null
	match type:
		TYPE_BOOL:
			if text == "yes" or text == "no":
				return text == "yes"
			problems.append("line %d: \"%s\" is yes or no, not \"%s\"" % [line, node["key"], text])
		TYPE_INT:
			if _is_enum(property):
				return _read_enum(property["hint_string"] as String, text, line, node["key"] as String)
			if text.is_valid_int():
				return text.to_int()
			problems.append("line %d: \"%s\" is a whole number, not \"%s\"" % [line, node["key"], text])
		TYPE_STRING:
			return _read_string(text, line)
		TYPE_OBJECT:
			if text == "none" and (node["children"] as Array).is_empty():
				return null
			return _read_object(node, property["class_name"] as String)
		TYPE_ARRAY:
			var items: Array = (current as Array).duplicate(false)
			items.clear()
			if text == "none":
				return items
			var element: Dictionary = _element(property)
			if not [TYPE_INT, TYPE_STRING, TYPE_VECTOR2I].has(element["type"] as int):
				problems.append("line %d: a Card Spec cannot read a list of %s" % [line, type_string(element["type"] as int)])
				return items
			for word: String in _split_list(text):
				if word == "":
					problems.append("line %d: \"%s\" has an empty item; an empty list is none" % [line, node["key"]])
					continue
				match element["type"] as int:
					TYPE_INT:
						if element["hint"] != "":
							items.append(_read_enum(element["hint"] as String, word, line, node["key"] as String))
						elif word.is_valid_int():
							items.append(word.to_int())
						else:
							problems.append("line %d: \"%s\" is not a whole number" % [line, word])
					TYPE_STRING:
						items.append(_read_string(word, line))
					TYPE_VECTOR2I:
						var pair: PackedStringArray = word.split(" ", false)
						if pair.size() == 2 and pair[0].is_valid_int() and pair[1].is_valid_int():
							items.append(Vector2i(pair[0].to_int(), pair[1].to_int()))
						else:
							problems.append("line %d: \"%s\" is two whole numbers" % [line, word])
			return items
		_:
			problems.append("line %d: a Card Spec cannot read \"%s\"" % [line, node["key"]])
	return null


func _read_object(node: Dictionary, slot: String) -> Object:
	var text: String = node["value"]
	var line: int = node["line"]
	var children: Array = node["children"]
	if text.begins_with("res://") or text.begins_with("user://"):
		return _read_link(text, line, children, slot)
	if slot == "MmManaCost":
		return _read_mana(text, line)
	if slot == "Script":
		if not _paths.has(text):
			problems.append("line %d: no class called \"%s\"" % [line, text])
			return null
		return load(_paths[text])
	if _is_a("ConstantValue", slot) and text.is_valid_int() and children.is_empty():
		var constant: ConstantValue = ConstantValue.new()
		constant.value = text.to_int()
		return constant
	if text == "" and _has_kinds(slot):
		problems.append("line %d: \"%s:\" names no kind of %s" % [line, node["key"], _slot_name(slot)])
		return null
	var class_name_: String = slot if text == "" else _resolve(text, slot)
	if class_name_ == "":
		problems.append("line %d: there is no %s called \"%s\".%s" % [line, _slot_name(slot), text,
			_suggestion(text, slot)])
		return null
	var object: Object = (load(_paths[class_name_]) as Script).new()
	_apply_fields(object, slot, children, line)
	if object is MmCardDefinition and (object as MmCardDefinition).name == "":
		problems.append("line %d: a card needs a name" % line)
	return object


## The file [param path] names, loaded, so every card that links it shares it.
func _read_link(path: String, line: int, children: Array, slot: String) -> Object:
	if not children.is_empty():
		problems.append("line %d: a file is linked by its path alone, with nothing under it" % line)
		return null
	if not ResourceLoader.exists(path):
		problems.append("line %d: there is no file %s" % [line, path])
		return null
	var linked: Resource = load(path)
	if linked == null:
		problems.append("line %d: %s could not be read" % [line, path])
		return null
	if linked.get_script() == null or not _is_a(_class_of(linked), slot):
		problems.append("line %d: %s is not a %s" % [line, path, _slot_name(slot)])
		return null
	return linked


func _apply_type_line(card_definition: MmCardDefinition, node: Dictionary,
		properties: Dictionary[String, Dictionary]) -> void:
	var line: int = node["line"]
	var halves: PackedStringArray = (node["value"] as String).split(DASH)
	var supertypes: Array = card_definition.supertypes.duplicate()
	var card_types: Array = card_definition.card_types.duplicate()
	var subtypes: Array = card_definition.subtypes.duplicate()
	var super_words: Dictionary[String, int] = _enum_values(_element(properties["supertypes"])["hint"] as String)
	var type_words: Dictionary[String, int] = _enum_values(_element(properties["card_types"])["hint"] as String)
	for word: String in halves[0].split(" ", false):
		if super_words.has(word.to_lower()):
			supertypes.append(super_words[word.to_lower()])
		elif type_words.has(word.to_lower()):
			card_types.append(type_words[word.to_lower()])
		else:
			problems.append("line %d: \"%s\" is not a card type or supertype (card types: %s; supertypes: %s)"
				% [line, word, ", ".join(type_words.keys()), ", ".join(super_words.keys())])
	if halves.size() > 1:
		for word: String in halves[1].split(" ", false):
			subtypes.append(word)
	card_definition.supertypes = supertypes
	card_definition.card_types = card_types
	card_definition.subtypes = subtypes


func _read_mana(text: String, line: int) -> MmManaCost:
	var cost: MmManaCost = MmManaCost.new()
	if text == "":
		problems.append("line %d: a mana cost is written in braces, as {1}{W}, or as none when there is none" % line)
		return cost
	var letters: Dictionary[String, int] = {}
	for type: int in MmMana.SYMBOLS:
		letters[MmMana.SYMBOLS[type]] = type
	var symbol: RegEx = RegEx.create_from_string("\\{([^{}]+)\\}")
	var consumed: String = ""
	var symbols: Array[MmMana.Type] = []
	var hybrids: Array[Vector2i] = []
	for found: RegExMatch in symbol.search_all(text):
		consumed += found.get_string()
		var inside: String = found.get_string(1).to_upper()
		if inside.is_valid_int():
			cost.generic += inside.to_int()
		elif inside == "X":
			cost.x_count += 1
		elif letters.has(inside):
			symbols.append(letters[inside] as MmMana.Type)
		elif inside.contains("/") and letters.has(inside.get_slice("/", 0)) and letters.has(inside.get_slice("/", 1)):
			hybrids.append(Vector2i(letters[inside.get_slice("/", 0)], letters[inside.get_slice("/", 1)]))
		else:
			problems.append("line %d: {%s} is not a mana symbol (use {2}, {X}, {W}, {U}, {B}, {R}, {G}, {C} or {W/U})"
				% [line, inside])
	if consumed != text.replace(" ", ""):
		problems.append("line %d: a mana cost is written in braces, as {1}{W}, not \"%s\"" % [line, text])
	cost.symbols = symbols
	cost.hybrid_symbols = hybrids
	return cost


func _read_enum(hint_string: String, word: String, line: int, key: String) -> int:
	var values: Dictionary[String, int] = _enum_values(hint_string)
	if values.has(word.to_lower()):
		return values[word.to_lower()]
	if values.has(word.to_lower().replace(" ", "_")):
		problems.append("line %d: write \"%s\" as %s: %s" % [line, word, word.to_lower().replace(" ", "_"), _JOINED])
		return 0
	problems.append("line %d: \"%s\" is one of: %s; not \"%s\"" % [line, key, ", ".join(values.keys()), word])
	return 0


func _read_string(text: String, line: int) -> String:
	if text.begins_with("\""):
		var parsed: Variant = JSON.parse_string(text)
		if parsed is String:
			return parsed
		problems.append("line %d: a quoted text needs its closing quote" % line)
		return ""
	return text


static func _split_list(text: String) -> PackedStringArray:
	var words: PackedStringArray = []
	var current: String = ""
	var quoted: bool = false
	var escaped: bool = false
	for character: String in text:
		if escaped:
			escaped = false
		elif quoted and character == "\\":
			escaped = true
		elif character == "\"":
			quoted = not quoted
		if character == "," and not quoted and not escaped:
			words.append(current.strip_edges())
			current = ""
		else:
			current += character
	words.append(current.strip_edges())
	return words


# --- Names -----------------------------------------------------------------------------

static func _ensure_classes() -> void:
	if not _bases.is_empty():
		return
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		_bases[String(entry["class"])] = String(entry["base"])
		_paths[String(entry["class"])] = String(entry["path"])


## Whether [param slot] is a family's base, as MmEffect is: a slot of many kinds, each a
## class that extends it, so a part in it always names its kind. A slot whose own class is the
## part, as TargetRequirement is, may leave its kind unsaid.
static func _has_kinds(slot: String) -> bool:
	if _suffix(slot) == slot:
		return false
	for class_name_: String in _bases:
		if class_name_ != slot and _is_a(class_name_, slot):
			return true
	return false


static func _is_a(class_name_: String, ancestor: String) -> bool:
	var current: String = class_name_
	while current != "":
		if current == ancestor:
			return true
		current = _bases.get(current, "")
	return false


## Whether [param value] is a Resource saved in a file of its own, as a Token Definition in
## content/tokens/ is: it is linked by its path, never copied into the card.
static func _is_file(value: Variant) -> bool:
	if not (value is Resource) or value is Script:
		return false
	var path: String = (value as Resource).resource_path
	return path != "" and not path.contains("::")


static func _class_of(object: Object) -> String:
	return String((object.get_script() as Script).get_global_name())


## The suffix a slot's class implies in the classes that fill it: MmEffect implies Effect.
static func _suffix(slot: String) -> String:
	if slot.begins_with("Mm") and slot.length() > 2 and slot[2] == slot[2].to_upper():
		return slot.substr(2)
	return slot


static func _short_name(class_name_: String, slot: String) -> String:
	var suffix: String = _suffix(slot)
	if class_name_.ends_with(suffix) and class_name_.length() > suffix.length():
		var short: String = class_name_.left(class_name_.length() - suffix.length())
		if _resolve(short, slot) == class_name_:
			return short
	return class_name_


static func _resolve(written_name: String, slot: String) -> String:
	for candidate: String in [written_name + _suffix(slot), written_name]:
		if _paths.has(candidate) and _is_a(candidate, slot):
			return candidate
	return ""


static func _suggestion(text: String, slot: String) -> String:
	var scored: Array[Array] = []
	for kind: String in kinds(slot):
		scored.append([kind.to_lower().similarity(text.to_lower()), kind])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as float) > (b[0] as float))
	var close: PackedStringArray = []
	for pair: Array in scored.slice(0, 3):
		if (pair[0] as float) > 0.4:
			close.append(pair[1] as String)
	return "" if close.is_empty() else " Did you mean %s?" % " or ".join(close)


static func _slot_name(slot: String) -> String:
	return _suffix(slot).capitalize().to_lower()


## How a problem names [param object]: by the short name its slot gives it.
static func _kind_name(object: Object, slot: String) -> String:
	var class_name_: String = _class_of(object)
	return "A card" if class_name_ == _CARD_CLASS else _short_name(class_name_, slot)


# --- Fields ----------------------------------------------------------------------------

## The stored fields of [param object]'s script, in declaration order.
static func _fields(object: Object) -> Array:
	var script_path: String = (object.get_script() as Script).resource_path
	if not _fields_by_script.has(script_path):
		var fields: Array[Dictionary] = []
		for property: Dictionary in object.get_property_list():
			var usage: int = property["usage"]
			if usage & PROPERTY_USAGE_SCRIPT_VARIABLE and usage & PROPERTY_USAGE_STORAGE:
				fields.append(property)
		_fields_by_script[script_path] = fields
	return _fields_by_script[script_path]


static func _properties_of(object: Object) -> Dictionary[String, Dictionary]:
	var properties: Dictionary[String, Dictionary] = {}
	for property: Dictionary in _fields(object):
		properties[property["name"] as String] = property
	return properties


static func _spoken(field: String) -> String:
	return field.trim_prefix("is_")


static func _spoken_keys(object: Object) -> PackedStringArray:
	var table: Dictionary = _keys_of(object)
	var spoken: PackedStringArray = []
	for property: Dictionary in _fields(object):
		var entry: Dictionary = table[property["name"] as String]
		spoken.append(entry["item"] if entry["item"] != "" else entry["key"])
	if object is MmCardDefinition:
		spoken.append("types")
	return spoken


## Each field's written key, and for a list of objects the singular key of one item.
static func _keys_of(object: Object) -> Dictionary:
	var script_path: String = (object.get_script() as Script).resource_path
	if _keys_by_script.has(script_path):
		return _keys_by_script[script_path]
	var fields: Array = _fields(object)
	var counts: Dictionary[String, int] = {}
	for property: Dictionary in fields:
		var spoken: String = _spoken(property["name"] as String)
		counts[spoken] = counts.get(spoken, 0) + 1
	var table: Dictionary[String, Dictionary] = {}
	var taken: Dictionary[String, bool] = {}
	for property: Dictionary in fields:
		var field: String = property["name"]
		var key: String = _spoken(field) if counts[_spoken(field)] == 1 else field
		table[field] = {"key": key, "item": ""}
		taken[key] = true
	for property: Dictionary in fields:
		if property["type"] != TYPE_ARRAY or _element(property)["type"] != TYPE_OBJECT:
			continue
		var key: String = table[property["name"] as String]["key"]
		var singular: String = ""
		if key.ends_with("ies"):
			singular = key.left(key.length() - 3) + "y"
		elif key.ends_with("s") and not key.ends_with("ss"):
			singular = key.left(key.length() - 1)
		if singular != "" and not taken.has(singular):
			table[property["name"] as String]["item"] = singular
			taken[singular] = true
	_keys_by_script[script_path] = table
	return table


static func _is_enum(property: Dictionary) -> bool:
	return property["type"] == TYPE_INT and property["hint"] == PROPERTY_HINT_ENUM


## A list field's element: its type, and its class (objects) or enum hint (enums).
static func _element(property: Dictionary) -> Dictionary:
	var hint_string: String = property["hint_string"]
	var colon: int = hint_string.find(":")
	var head: PackedStringArray = hint_string.left(colon).split("/")
	var tail: String = hint_string.substr(colon + 1)
	var type: int = head[0].to_int()
	var hint: int = head[1].to_int() if head.size() > 1 else 0
	return {"type": type, "class": tail if type == TYPE_OBJECT else "",
		"hint": tail if type == TYPE_INT and hint == PROPERTY_HINT_ENUM else ""}


## Each constant of the enum [param hint_string] describes, by value: its own name.
static func _enum_names(hint_string: String) -> Dictionary:
	if _enum_names_by_hint.has(hint_string):
		return _enum_names_by_hint[hint_string]
	var names: Dictionary[int, String] = {}
	var next_value: int = 0
	for part: String in hint_string.split(","):
		var pieces: PackedStringArray = part.split(":")
		var value: int = pieces[1].to_int() if pieces.size() > 1 else next_value
		# Godot names MmCounter.Kind.PLUS_ONE_PLUS_ONE "Plus One Plus One"; joined again it is
		# the constant's own name.
		names[value] = pieces[0].strip_edges().replace(" ", "_")
		next_value = value + 1
	_enum_names_by_hint[hint_string] = names
	return names


static func _enum_word(hint_string: String, value: int) -> String:
	var names: Dictionary = _enum_names(hint_string)
	return (names[value] as String).to_lower() if names.has(value) else str(value)


static func _enum_values(hint_string: String) -> Dictionary[String, int]:
	var values: Dictionary[String, int] = {}
	var names: Dictionary = _enum_names(hint_string)
	for value: int in names:
		values[(names[value] as String).to_lower()] = value
	return values


# --- Comparing -------------------------------------------------------------------------

static func _same(a: Variant, b: Variant, top: bool = false) -> bool:
	if typeof(a) != typeof(b):
		return false
	if a is Script or b is Script:
		return a == b
	if not top and (_is_file(a) or _is_file(b)):
		return _is_file(a) and _is_file(b) and (a as Resource).resource_path == (b as Resource).resource_path
	if a is Object:
		var left: Object = a
		var right: Object = b
		if left.get_script() != right.get_script():
			return false
		for property: Dictionary in _fields(left):
			if not _same(left.get(property["name"] as String), right.get(property["name"] as String)):
				return false
		return true
	if a is Array:
		var left_items: Array = a
		var right_items: Array = b
		if left_items.size() != right_items.size() \
				or left_items.get_typed_builtin() != right_items.get_typed_builtin() \
				or left_items.get_typed_class_name() != right_items.get_typed_class_name() \
				or left_items.get_typed_script() != right_items.get_typed_script():
			return false
		for index: int in left_items.size():
			if not _same(left_items[index], right_items[index]):
				return false
		return true
	return a == b
