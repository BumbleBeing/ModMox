extends GutTest
## The Modify Window: every kind of held Mod with its count, the inapplicable ones gray, the
## card as it would become beside the card as it is, and Apply asking once more.

const Fixture: GDScript = preload("res://tests/ui/deckbuilder/support/deckbuilder_fixture.gd")

var _fixture: Fixture
var _ember: Mod
var _rename: Mod
var _modify_window: ModifyWindow


func before_each() -> void:
	_fixture = Fixture.new()
	_ember = DeckbuilderSample.cycling_mod("Ember", MmMana.Type.RED)
	_rename = Fixture.rename_mod("Mox-Touched")
	_fixture.held_mods.add(_ember)
	_fixture.held_mods.add(_ember)
	_fixture.held_mods.add(_rename)


func after_each() -> void:
	await wait_process_frames(2)


func test_a_card_with_a_mod_is_a_copy_and_the_card_is_not_changed() -> void:
	var bears: DeckbuilderCard = _fixture.own("grizzly_bears")

	var copy: DeckbuilderCard = bears.with_mod(_ember)

	assert_eq(copy.mana_value(), 3)
	assert_eq(copy.mods, [_ember] as Array[Mod])
	assert_eq(bears.mana_value(), 2)
	assert_eq(bears.mods, [] as Array[Mod])
	assert_eq(bears.run_card.modifications.size(), 0)


func test_there_is_a_tile_for_each_kind_of_held_mod_with_its_count() -> void:
	_open(_fixture.own("grizzly_bears"))

	assert_string_contains(_modify_window.tile_words(_ember).written(), "×2")
	assert_string_contains(_modify_window.tile_words(_ember).written(), _ember.name)
	assert_string_contains(_modify_window.tile_words(_rename).written(), "×1")
	assert_false(_modify_window.tile(_ember).disabled)
	assert_null(_modify_window.tile(Fixture.rename_mod("Not held")))


func test_what_a_held_mod_does_is_written_from_it_with_its_costs_as_symbols() -> void:
	var violent: Mod = Fixture.violent()
	_fixture.held_mods.add(violent)
	_open(_fixture.own("grizzly_bears"))

	assert_eq(_modify_window.tile_words(_ember).symbols(), ["r", "r"] as Array[String])
	assert_eq(_modify_window.tile_words(violent).symbols(), ["1"] as Array[String])
	assert_string_contains(_modify_window.tile_words(violent).written(), ModText.of(violent))
	for mod: Mod in [_ember, violent, _rename]:
		assert_false(_modify_window.tile_words(mod).get_parsed_text().contains("{"), "No braces are shown as text.")
		assert_eq(_modify_window.tile(mod).text, "", "The tile's words are drawn by its Symbol Label alone.")


func test_a_mod_that_is_not_applicable_is_gray_and_cannot_be_chosen() -> void:
	_open(_fixture.own("forest"))

	assert_true(_modify_window.tile(_ember).disabled, "A land has no mana cost.")
	assert_false(_modify_window.tile(_rename).disabled, "A basic land takes a Mod that fits it.")

	_modify_window.hover(_ember)
	_modify_window.choose(_ember)

	assert_null(_modify_window.previewed())
	assert_null(_modify_window.chosen())
	assert_eq(_modify_window.state(), ModifyWindow.State.CHOOSING)


func test_hovering_over_a_mod_shows_the_card_as_it_would_become_beside_the_card_as_it_is() -> void:
	_open(_fixture.own("grizzly_bears"))
	assert_null(_modify_window.after_face())
	assert_eq(_modify_window.before_face().title_text().shown_text(), "Grizzly Bears")

	_modify_window.hover(_rename)
	assert_eq(_modify_window.previewed(), _rename)
	assert_eq(_modify_window.after_face().title_text().shown_text(), "Mox-Touched")
	assert_null(DeckbuilderFace.mod_slots_on(_modify_window.after_face()), "The faces here show no Mod Slots.")
	assert_null(DeckbuilderFace.mod_slots_on(_modify_window.before_face()))
	assert_eq(_modify_window.before_face().title_text().shown_text(), "Grizzly Bears")

	_modify_window.hover(null)
	assert_null(_modify_window.previewed())
	assert_null(_modify_window.after_face())


func test_clicking_a_mod_offers_apply_and_cancel_and_holds_its_preview() -> void:
	_open(_fixture.own("grizzly_bears"))
	assert_not_null(_modify_window.button("close"))
	assert_true(_modify_window.button("apply").disabled, "Apply is there, gray, until a Mod is clicked.")
	_modify_window.button("apply").pressed.emit()
	assert_eq(_modify_window.state(), ModifyWindow.State.CHOOSING)

	_modify_window.choose(_ember)

	assert_eq(_modify_window.state(), ModifyWindow.State.CHOSEN)
	assert_eq(_modify_window.chosen(), _ember)
	assert_false(_modify_window.button("apply").disabled)
	assert_not_null(_modify_window.button("cancel"))
	_modify_window.hover(_rename)
	assert_eq(_modify_window.previewed(), _ember, "Hovering no longer changes the preview.")

	_modify_window.choose(_rename)
	assert_eq(_modify_window.chosen(), _rename, "Clicking another Mod chooses that one instead.")

	_modify_window.button("cancel").pressed.emit()
	assert_eq(_modify_window.state(), ModifyWindow.State.CHOOSING)
	assert_null(_modify_window.chosen())
	assert_null(_modify_window.previewed())


func test_apply_asks_are_you_sure_and_only_yes_applies() -> void:
	_open(_fixture.own("grizzly_bears"))
	watch_signals(_modify_window)
	_modify_window.choose(_ember)

	_modify_window.button("apply").pressed.emit()
	assert_eq(_modify_window.state(), ModifyWindow.State.CONFIRMING)
	assert_string_contains(_modify_window.question(), "Are you sure?")
	assert_string_contains(_modify_window.question(), "Grizzly Bears")
	assert_true(_modify_window.tile(_rename).disabled, "Nothing else can be chosen while it asks.")
	assert_signal_not_emitted(_modify_window, "applied")

	_modify_window.button("no").pressed.emit()
	assert_eq(_modify_window.state(), ModifyWindow.State.CHOSEN)
	assert_eq(_modify_window.chosen(), _ember)
	assert_signal_not_emitted(_modify_window, "applied")

	_modify_window.button("apply").pressed.emit()
	_modify_window.button("yes").pressed.emit()
	assert_signal_emitted_with_parameters(_modify_window, "applied", [_ember])


func test_the_pop_up_changes_nothing_itself() -> void:
	var bears: DeckbuilderCard = _fixture.own("grizzly_bears")
	_open(bears)

	_modify_window.choose(_ember)
	_modify_window.button("apply").pressed.emit()
	_modify_window.button("yes").pressed.emit()

	assert_eq(bears.mods.size(), 0)
	assert_eq(_fixture.held_mods.count_of(_ember), 2)


func test_close_reports_closed() -> void:
	_open(_fixture.own("grizzly_bears"))
	watch_signals(_modify_window)

	_modify_window.button("close").pressed.emit()

	assert_signal_emitted(_modify_window, "closed")


func test_with_no_mods_held_it_says_so() -> void:
	_fixture.held_mods = HeldMods.new()

	_open(_fixture.own("grizzly_bears"))

	assert_null(_modify_window.tile(_ember))
	assert_not_null(_modify_window.button("close"))


func _open(card: DeckbuilderCard) -> void:
	_modify_window = ModifyWindow.new()
	_modify_window.setup(card, _fixture.held_mods)
	add_child_autofree(_modify_window)
