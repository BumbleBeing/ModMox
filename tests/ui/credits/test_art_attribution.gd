extends GutTest
## Art Attribution (milestone 19, signed off as step 3 of prototypes/run_ends): the artist of
## every picture the game borrows, grouped as card art (tokens among it), Emblem art and
## Portraits, each group sorted by name.


func _lines_of(groups: Array[ArtAttribution.Group], heading: String) -> Array[String]:
	for group: ArtAttribution.Group in groups:
		if group.heading == heading:
			return group.lines
	return []


## Every card and token with art is credited, once.
func test_every_picture_in_the_card_manifest_is_credited_once() -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ArtLibrary.MANIFEST))
	var cards: Array[String] = _lines_of(ArtAttribution.groups(), "Card Art")
	var seen: Dictionary[String, bool] = {}
	for line: String in cards:
		assert_false(seen.has(line), line)
		seen[line] = true

	assert_eq(cards.size(), manifest.size())


## The Portraits' credits are gathered from their grids, and the file is not stale.
func test_the_portrait_credits_match_the_grids() -> void:
	var credits: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ArtAttribution.PORTRAIT_MANIFEST))
	var grids: int = 0
	for file: String in DirAccess.get_files_at("res://tools/sprites/portraits/"):
		if file.ends_with(".txt") and FileAccess.get_file_as_string("res://tools/sprites/portraits/" + file).contains(
				"Drawn after the art of"):
			grids += 1
			assert_true(credits.has(file.get_basename()), file + ": run tools/sprites/gather_portrait_credits.sh")

	assert_eq(credits.size(), grids)
