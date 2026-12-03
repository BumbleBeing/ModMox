extends GutTest
## Every Dilemma in Content is well shaped (DR11) and drawable (milestone 27): every picture it
## names has art or a Portrait, its file is named after its title, and no Choice leads to a
## second set of Choices. /add-dilemma runs this after saving one.


func test_every_dilemma_in_content_is_well_shaped() -> void:
	var dilemmas: Array[Dilemma] = ContentDilemmas.all()
	if dilemmas.is_empty():
		pass_test("No Dilemma is authored yet.")
	for dilemma: Dilemma in dilemmas:
		assert_not_null(dilemma, "a Dilemma")
		if dilemma != null:
			assert_eq(dilemma.problems(), [] as Array[String], dilemma.resource_path)


func test_every_picture_a_dilemma_names_has_art() -> void:
	var dilemmas: Array[Dilemma] = ContentDilemmas.all()
	if dilemmas.is_empty():
		pass_test("No Dilemma is authored yet.")
	for dilemma: Dilemma in dilemmas:
		_assert_has_picture(dilemma.art, dilemma.portrait, dilemma.resource_path)
		for choice: DilemmaChoice in dilemma.choices:
			for fall: DilemmaFall in choice.falls:
				if fall.has_picture():
					_assert_has_picture(fall.art, fall.portrait, "%s, after \"%s\"" % [dilemma.resource_path, choice.words])


func test_every_dilemma_is_titled_as_its_file_is_named() -> void:
	for dilemma: Dilemma in ContentDilemmas.all():
		var expected: String = ArtLibrary.card_key(dilemma.title) + ".tres"
		assert_eq(dilemma.resource_path.get_file(), expected, dilemma.title)
	pass_test("Checked every Dilemma's file name.")


func _assert_has_picture(art: String, portrait: Villain, where: String) -> void:
	if art != "":
		assert_true(ArtLibrary.shared().has_image(ArtLibrary.card_key(art)), "%s: the art of %s is fetched" % [where, art])
	elif portrait != null:
		assert_true(portrait.sprite != null or portrait.copies_hero, "%s: %s has a Portrait" % [where, portrait.name])
