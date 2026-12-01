extends GutTest
## The fonts cards are printed in stay loaded once they have been asked for. Loading the
## three of them takes about 2 ms, and nothing else holds them between one face and the
## next: a face made while no other was showing loaded all three again.

const STYLES: Array[String] = ["bold", "regular", "italic"]


func test_a_font_asked_for_stays_loaded_when_nothing_is_drawn_in_it() -> void:
	CardFonts.title()
	CardFonts.body()
	CardFonts.italic()

	for style: String in STYLES:
		assert_true(ResourceLoader.has_cached(CardFonts.FOLDER % style), style)


func test_each_style_is_its_own_font() -> void:
	assert_eq(CardFonts.title().resource_path, CardFonts.FOLDER % "bold")
	assert_eq(CardFonts.body().resource_path, CardFonts.FOLDER % "regular")
	assert_eq(CardFonts.italic().resource_path, CardFonts.FOLDER % "italic")
