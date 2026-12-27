extends SceneTree
## Writes every primitive's Card Spec keys, types, choices and defaults as JSON to the path it is given, for the
## Card Spec guide (tools/card_spec_guide/build.py). It asks [CardSpec]'s own private tables rather than keep a
## copy of them, so the guide's reference cannot say anything the reader does not do.

const FOLDERS: PackedStringArray = ["abilities", "conditions", "costs", "effects", "filters", "layers", "mana",
	"replacements", "selections", "targets", "triggers", "values", "cards"]


func _initialize() -> void:
	CardSpec._ensure_classes()
	var out: Dictionary = {"classes": {}, "slots": {}}
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		var cls: String = String(entry["class"])
		var path: String = String(entry["path"])
		if not path.begins_with("res://addons/modmox_rules/src/"):
			continue
		var folder: String = path.trim_prefix("res://addons/modmox_rules/src/").get_slice("/", 0)
		if not FOLDERS.has(folder):
			continue
		var script: Script = load(path)
		if script == null or not script.can_instantiate():
			continue
		var base: String = String(entry["base"])
		if not CardSpec._is_a(cls, "Resource"):
			continue
		var object: Object = script.new()
		if not (object is Resource):
			continue
		var keys: Dictionary = CardSpec._keys_of(object)
		var fields: Array = []
		for property: Dictionary in CardSpec._fields(object):
			var field: String = property["name"]
			var info: Dictionary = {"name": field, "key": keys[field]["key"], "item": keys[field]["item"]}
			var value: Variant = object.get(field)
			match property["type"] as int:
				TYPE_BOOL:
					info["type"] = "bool"
					info["default"] = "yes" if value else "no"
				TYPE_INT:
					if CardSpec._is_enum(property):
						info["type"] = "enum"
						info["choices"] = CardSpec._enum_values(property["hint_string"] as String).keys()
						info["default"] = CardSpec._enum_word(property["hint_string"] as String, value as int)
					else:
						info["type"] = "int"
						info["default"] = str(value)
				TYPE_STRING:
					info["type"] = "string"
					info["default"] = value
				TYPE_OBJECT:
					info["type"] = "object"
					info["slot"] = property["class_name"]
					if value == null:
						info["default"] = "none"
					elif value is ConstantValue:
						info["default"] = str((value as ConstantValue).value)
					else:
						info["default"] = "built"
				TYPE_ARRAY:
					var element: Dictionary = CardSpec._element(property)
					if element["type"] == TYPE_OBJECT:
						info["type"] = "object_list"
						info["slot"] = element["class"]
					elif element["type"] == TYPE_INT and element["hint"] != "":
						info["type"] = "enum_list"
						info["choices"] = CardSpec._enum_values(element["hint"] as String).keys()
					elif element["type"] == TYPE_INT:
						info["type"] = "int_list"
					elif element["type"] == TYPE_STRING:
						info["type"] = "string_list"
					elif element["type"] == TYPE_VECTOR2I:
						info["type"] = "pair_list"
					else:
						info["type"] = "list?%d" % (element["type"] as int)
					info["default"] = "none" if (value as Array).is_empty() else "built"
				_:
					info["type"] = "other:%d" % (property["type"] as int)
			fields.append(info)
		out["classes"][cls] = {"base": base, "folder": folder, "fields": fields}
	for slot: String in ["MmAbility", "MmEffect", "MmCost", "MmTrigger", "MmFilter", "MmSelection", "MmValue",
			"MmCondition", "MmContinuousEffect", "MmReplacementEffect", "TargetRequirement", "AbilityMode",
			"TriggeredAbility", "StaticAbility", "ActivatedAbility"]:
		var short: Dictionary = {}
		for cls: String in out["classes"]:
			if cls != slot and CardSpec._is_a(cls, slot):
				short[cls] = CardSpec._short_name(cls, slot)
		out["slots"][slot] = {"has_kinds": CardSpec._has_kinds(slot), "kinds": short}
	var file: FileAccess = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(out, "  "))
	file.close()
	quit()
