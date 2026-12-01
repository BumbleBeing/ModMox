extends GutTest
## CH14 (milestone 22): the demo's six Named Heroes in Content, one file each in
## content/heroes/, each with its name, its Hero Color or none, and its Portrait with its
## Pain and Blink Portraits, listed in the order Choose your Hero steps through them.

const WHITE: int = MmCardTypes.CardColor.WHITE
const BLUE: int = MmCardTypes.CardColor.BLUE
const BLACK: int = MmCardTypes.CardColor.BLACK
const RED: int = MmCardTypes.CardColor.RED
const GREEN: int = MmCardTypes.CardColor.GREEN


func test_content_holds_the_six_heroes_in_the_order_they_are_chosen_from() -> void:
	var names: Array[String] = []
	for hero: NamedHero in ContentHeroes.all():
		names.append(hero.name)

	assert_eq(names, ["Elspeth", "Jace", "Liliana", "Koth", "Nissa", "Urza"] as Array[String])


func test_each_hero_has_its_hero_color_and_urza_has_none() -> void:
	var colors: Dictionary[String, int] = {}
	for hero: NamedHero in ContentHeroes.all():
		colors[hero.name] = hero.hero_color

	assert_eq(colors, {
		"Elspeth": WHITE, "Jace": BLUE, "Liliana": BLACK, "Koth": RED, "Nissa": GREEN,
		"Urza": NamedHero.NO_HERO_COLOR,
	} as Dictionary[String, int])
	assert_false(ContentHeroes.urza().has_hero_color())
	assert_true(ContentHeroes.all()[0].has_hero_color())


func test_each_hero_has_its_portrait_with_its_pain_and_blink_portraits() -> void:
	for hero: NamedHero in ContentHeroes.all():
		assert_not_null(hero.portrait, "%s has a Portrait." % hero.name)
		assert_not_null(hero.pain_portrait, "%s has a Pain Portrait." % hero.name)
		if hero.portrait == null:
			continue
		assert_eq(hero.portrait.get_size(), Vector2(32, 32), hero.name)
		assert_true(ResourceLoader.exists(hero.blink_path()), "%s has a Blink Portrait." % hero.name)


func test_every_hero_is_well_shaped() -> void:
	for hero: NamedHero in ContentHeroes.all():
		assert_eq(hero.problems(), [] as Array[String], hero.name)


func test_a_hero_with_no_name_or_portrait_is_not_well_shaped() -> void:
	var hero: NamedHero = NamedHero.new()

	assert_eq(hero.problems(), ["A Hero needs a name.", "A Hero needs a Portrait.", "A Hero needs a Pain Portrait."] as Array[String])


func test_urza_is_found_by_file_name() -> void:
	assert_eq(ContentHeroes.urza().name, "Urza")
	assert_eq(ContentHeroes.named("koth").name, "Koth")
	assert_null(ContentHeroes.named("garruk"))
