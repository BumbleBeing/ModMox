extends GutTest
## Every Card Definition in Content is a Card Spec (engine ADR 0130): a .card file in
## content/cards/, content/potions/, content/emblems/ or content/tokens/ that reads with no
## problems, every choice written, and reads as the same card once written again, and every
## Content file that links one names it by its path alone, since a .card has no uid.

## The folders that hold Content's Card Definitions.
const CARD_FOLDERS: Array[String] = ["res://content/cards/", "res://content/potions/", "res://content/emblems/",
	"res://content/tokens/"]
## The one file in them that is not a Card Definition: the Oracle Data (ADR 0040).
const ORACLE_DATA: String = "res://content/cards/oracle.json"
const CONTENT: String = "res://content/"
const EXT_RESOURCE: String = "[ext_resource "


func test_every_file_in_the_card_folders_is_a_card_spec_file() -> void:
	var files: Array[String] = _files_in_card_folders()

	var others: Array[String] = []
	for path: String in files:
		if path != ORACLE_DATA and path.get_extension() != CardSpecLoader.EXTENSION:
			others.append(path)

	assert_gt(files.size(), 0, "The scan found the cards.")
	assert_eq(others, [] as Array[String], "A Card Definition is a .card file, never a .tres, a .res or anything else.")


func test_every_card_spec_file_reads_with_no_problems_and_as_the_same_card_once_written_again() -> void:
	var paths: Array[String] = _card_spec_files()
	assert_gt(paths.size(), 0, "The scan found the Card Specs.")

	for path: String in paths:
		var spec: CardSpec = CardSpec.read(FileAccess.get_file_as_string(path))
		assert_eq(spec.problems, [] as Array[String], path)
		if spec.definition == null:
			continue
		var again: CardSpec = CardSpec.read(CardSpec.write(spec.definition))

		assert_eq(again.problems, [] as Array[String], "%s, written and read again" % path)
		assert_true(CardSpec.equal(spec.definition, again.definition), "%s reads as it did once written again." % path)


func test_every_content_file_that_links_a_card_names_an_existing_card_spec_file_with_no_uid() -> void:
	var links: int = 0

	for path: String in _resource_files_under(CONTENT):
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for index: int in lines.size():
			if not lines[index].begins_with(EXT_RESOURCE):
				continue
			var linked: String = _attribute(lines[index], "path")
			if not _is_in_card_folders(linked):
				continue
			links += 1
			var where: String = "%s, line %d" % [path, index + 1]

			assert_eq(linked.get_extension(), CardSpecLoader.EXTENSION, "%s links %s" % [where, linked])
			assert_true(FileAccess.file_exists(linked), "%s links %s, which is not there." % [where, linked])
			assert_eq(_attribute(lines[index], "uid"), "", "%s: a .card has no uid." % where)
	assert_gt(links, 0, "The scan found the links to cards.")


## Every file in the folders that hold Card Definitions, the folders inside them included.
func _files_in_card_folders() -> Array[String]:
	var found: Array[String] = []
	for folder: String in CARD_FOLDERS:
		found.append_array(_files_under(folder))
	return found


## Every Card Spec file (.card) in the folders that hold Card Definitions.
func _card_spec_files() -> Array[String]:
	var found: Array[String] = []
	for path: String in _files_in_card_folders():
		if path.get_extension() == CardSpecLoader.EXTENSION:
			found.append(path)
	return found


## Every resource file (.tres) and scene file (.tscn) under [param folder].
func _resource_files_under(folder: String) -> Array[String]:
	var found: Array[String] = []
	for path: String in _files_under(folder):
		if path.get_extension() in ["tres", "tscn"]:
			found.append(path)
	return found


## Every file under [param folder], each folder inside it first, then its own files.
func _files_under(folder: String) -> Array[String]:
	var found: Array[String] = []
	for sub: String in DirAccess.get_directories_at(folder):
		found.append_array(_files_under(folder + sub + "/"))
	for file: String in DirAccess.get_files_at(folder):
		found.append(folder + file)
	return found


## Whether [param path] is in one of the folders that hold Card Definitions.
func _is_in_card_folders(path: String) -> bool:
	for folder: String in CARD_FOLDERS:
		if path.begins_with(folder):
			return true
	return false


## The value of [param attribute] on a bracketed header [param line] of a resource file, as
## path="res://..." gives "res://...", or "" when the line has none.
func _attribute(line: String, attribute: String) -> String:
	var opening: String = " %s=\"" % attribute
	var start: int = line.find(opening)
	if start == -1:
		return ""
	start += opening.length()
	return line.substr(start, line.find("\"", start) - start)
