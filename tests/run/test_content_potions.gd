extends GutTest
## A Potion's shape (engine ADR 0036, game glossary "Potion"), as ContentPotions.problems_of()
## checks it for the content test and /add-potion: a name, a Rarity from Common to Mythic, no
## mana cost or card types, and one activated ability whose cost uses it up.


func test_a_named_potion_of_one_ability_that_uses_it_up_has_no_problems() -> void:
	assert_eq(ContentPotions.problems_of(_potion()), [] as Array[String])


func test_a_potion_needs_a_name() -> void:
	var potion: MmCardDefinition = _potion()
	potion.name = ""

	assert_eq(ContentPotions.problems_of(potion), ["A Potion needs a name."] as Array[String])


func test_a_potion_has_no_card_types() -> void:
	var potion: MmCardDefinition = _potion()
	potion.card_types = [MmCardTypes.CardType.ARTIFACT] as Array[MmCardTypes.CardType]

	assert_eq(ContentPotions.problems_of(potion), ["A Potion has no card types."] as Array[String])


func test_a_potion_has_no_mana_cost() -> void:
	var potion: MmCardDefinition = _potion()
	potion.mana_cost = MmManaCost.new()

	assert_eq(ContentPotions.problems_of(potion), ["A Potion has no mana cost."] as Array[String])


func test_a_potion_is_common_to_mythic_never_power_nine() -> void:
	var potion: MmCardDefinition = _potion()
	potion.rarity = MmCardDefinition.Rarity.MYTHIC
	assert_eq(ContentPotions.problems_of(potion), [] as Array[String])

	potion.rarity = MmCardDefinition.Rarity.POWER_NINE

	assert_eq(ContentPotions.problems_of(potion), ["A Potion is Common, Uncommon, Rare or Mythic."] as Array[String])


func test_a_potion_has_exactly_one_ability() -> void:
	var none: MmCardDefinition = _potion()
	none.abilities = [] as Array[MmAbility]
	var two: MmCardDefinition = _potion()
	two.abilities.append(_using_up())

	assert_eq(ContentPotions.problems_of(none), ["A Potion has one ability."] as Array[String])
	assert_eq(ContentPotions.problems_of(two), ["A Potion has one ability."] as Array[String])


func test_a_potions_ability_is_activated() -> void:
	var potion: MmCardDefinition = _potion()
	potion.abilities = [SpellAbility.new()] as Array[MmAbility]

	assert_eq(ContentPotions.problems_of(potion), ["A Potion's ability is an activated ability."] as Array[String])


func test_a_potions_ability_uses_it_up() -> void:
	var potion: MmCardDefinition = _potion()
	(potion.abilities[0] as ActivatedAbility).costs = [] as Array[MmCost]

	assert_eq(ContentPotions.problems_of(potion), ["A Potion's ability uses it up as a cost."] as Array[String])


## A Potion is gone once used, so a limit of once each game or turn could only be a mistake,
## such as one carried over from an Armor's Emblem.
func test_a_potions_ability_is_never_limited_to_once_each_game_or_turn() -> void:
	var each_game: MmCardDefinition = _potion()
	(each_game.abilities[0] as ActivatedAbility).is_once_each_game = true
	var each_turn: MmCardDefinition = _potion()
	(each_turn.abilities[0] as ActivatedAbility).is_once_each_turn = true
	var problem: String = "A Potion is gone once used, so its ability is never once each game or turn."

	assert_eq(ContentPotions.problems_of(each_game), [problem] as Array[String])
	assert_eq(ContentPotions.problems_of(each_turn), [problem] as Array[String])


func test_a_potion_is_found_by_its_file_name_and_one_not_in_content_is_null() -> void:
	assert_eq(ContentPotions.named("big_gulp").name, "Big Gulp")
	assert_null(ContentPotions.named("elixir_of_nothing"))


func _potion() -> MmCardDefinition:
	var potion: MmCardDefinition = MmCardDefinition.new()
	potion.name = "Test Tonic"
	potion.abilities = [_using_up()] as Array[MmAbility]
	return potion


func _using_up() -> ActivatedAbility:
	var ability: ActivatedAbility = ActivatedAbility.new()
	ability.costs = [UseUpCost.new()] as Array[MmCost]
	return ability
