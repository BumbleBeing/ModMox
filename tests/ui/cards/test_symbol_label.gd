extends GutTest
## A Symbol Label: a line of interface text whose {X} symbols are drawn from the mana
## symbol images, as a Card Face's rules text draws them.


func test_a_braced_symbol_is_drawn_as_its_image_and_never_as_text() -> void:
	var label: SymbolLabel = _label("{2}{U}, {T}: Draw a card.")

	assert_eq(label.symbols(), ["2", "u", "t"] as Array[String])
	assert_eq(label.get_parsed_text(), "    ,   : Draw a card.", "An image stands as a space in the parsed text.")
	assert_eq(label.written(), "{2}{U}, {T}: Draw a card.", "What was written is kept as written.")


func test_writing_again_replaces_what_was_written() -> void:
	var label: SymbolLabel = _label("{R}")

	label.write("{G}{G}")

	assert_eq(label.symbols(), ["g", "g"] as Array[String])


func _label(text: String) -> SymbolLabel:
	var label: SymbolLabel = SymbolLabel.new()
	add_child_autofree(label)
	label.write(text)
	return label
