extends GutTest
## The words of the replacement choice (A340): what is about to happen, and what each
## effect that could apply first does and came from.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const VILLAIN: int = MmEncounterSetup.VILLAIN_PLAYER_ID
const BEARS: int = 7
const HEALER: int = 8


func test_a_shield_says_how_much_it_has_left_and_whom_it_protects() -> void:
	var shield: ActiveReplacementEffect = ActiveReplacementEffect.created(PreventDamageReplacementEffect.new(), 5, HERO, HEALER, 108,
		[MmReference.to_object(BEARS)] as Array[MmReference], 1, 0)
	var for_player: ActiveReplacementEffect = ActiveReplacementEffect.created(PreventDamageReplacementEffect.new(), 5, HERO, HEALER, 108,
		[MmReference.to_player(VILLAIN)] as Array[MmReference], 3, 0)

	assert_eq(ReplacementText.effect_text(shield, _view()), "Prevent the next 1 damage that would be dealt to Grizzly Bears this turn.")
	assert_eq(ReplacementText.effect_text(for_player, _view()), "Prevent the next 3 damage that would be dealt to Villain this turn.")


func test_a_fog_prevents_all_combat_damage() -> void:
	var fog: PreventDamageReplacementEffect = PreventDamageReplacementEffect.new()
	fog.combat_only = true
	var active: ActiveReplacementEffect = ActiveReplacementEffect.created(fog, 5, HERO, 40, 140, [] as Array[MmReference],
		ActiveReplacementEffect.UNLIMITED, 0)

	assert_eq(ReplacementText.effect_text(active, _view()), "Prevent all combat damage that would be dealt this turn.")


func test_prevention_from_some_sources_names_them() -> void:
	var ward: PreventDamageReplacementEffect = PreventDamageReplacementEffect.new()
	ward.sources = Scenario.of_color(MmCardTypes.CardColor.BLACK)
	var active: ActiveReplacementEffect = ActiveReplacementEffect.created(ward, 5, HERO, HEALER, 108,
		[MmReference.to_object(BEARS)] as Array[MmReference], ActiveReplacementEffect.UNLIMITED, 0)

	assert_eq(ReplacementText.effect_text(active, _view()), "Prevent all damage that would be dealt to Grizzly Bears by black permanents this turn.")


func test_prevention_to_and_by_a_creature_names_it_once() -> void:
	var truce: PreventDamageReplacementEffect = PreventDamageReplacementEffect.new()
	truce.prevents_damage_they_deal = true
	var active: ActiveReplacementEffect = ActiveReplacementEffect.created(truce, 5, HERO, 40, 140,
		[MmReference.to_object(BEARS)] as Array[MmReference], ActiveReplacementEffect.UNLIMITED, 0)

	assert_eq(ReplacementText.effect_text(active, _view()), "Prevent all damage that would be dealt to and dealt by Grizzly Bears this turn.")


func test_a_regeneration_shield_names_what_it_saves() -> void:
	var active: ActiveReplacementEffect = ActiveReplacementEffect.created(RegenerationReplacementEffect.new(), 5, HERO, BEARS, 107,
		[MmReference.to_object(BEARS)] as Array[MmReference], 1, 0)

	assert_eq(ReplacementText.effect_text(active, _view()), "The next time Grizzly Bears would be destroyed this turn, it regenerates instead.")


func test_a_damage_increase_says_how_much_more_its_source_deals() -> void:
	var increase: DamageIncreaseReplacementEffect = DamageIncreaseReplacementEffect.new()
	increase.amount = 1
	var active: ActiveReplacementEffect = ActiveReplacementEffect.created(increase, 5, HERO, 40, MmGameObject.NO_CARD,
		[] as Array[MmReference], ActiveReplacementEffect.UNLIMITED, 0)

	assert_eq(ReplacementText.effect_text(active, _view()), "It deals that much damage plus 1 instead.")


func test_an_effects_source_is_found_on_the_battlefield_or_by_its_card_once_it_has_moved() -> void:
	var view: MmPlayerView = _view()
	var salve: MmObjectView = MmObjectView.new()
	salve.id = 55
	salve.card_id = 140
	salve.name = "Healing Salve"
	view.graveyards[HERO] = [salve]
	var from_healer: ActiveReplacementEffect = ActiveReplacementEffect.created(PreventDamageReplacementEffect.new(), 5, HERO, HEALER, 108,
		[] as Array[MmReference], 1, 0)
	var from_spell: ActiveReplacementEffect = ActiveReplacementEffect.created(PreventDamageReplacementEffect.new(), 5, HERO, 40, 140,
		[] as Array[MmReference], 1, 0)
	var from_nowhere: ActiveReplacementEffect = ActiveReplacementEffect.created(PreventDamageReplacementEffect.new(), 5, HERO, 41, 141,
		[] as Array[MmReference], 1, 0)

	assert_eq(ReplacementText.source_of(from_healer, view).id, HEALER)
	assert_eq(ReplacementText.source_name(from_healer, view), "Samite Healer")
	assert_eq(ReplacementText.source_of(from_spell, view).id, 55, "The card it came from, now in the graveyard.")
	assert_eq(ReplacementText.source_name(from_spell, view), "Healing Salve")
	assert_null(ReplacementText.source_of(from_nowhere, view))
	var ability: MmObjectView = MmObjectView.new()
	ability.id = 60
	ability.card_id = MmGameObject.NO_CARD
	view.stack = [ability]
	var from_emblem: ActiveReplacementEffect = ActiveReplacementEffect.created(PreventDamageReplacementEffect.new(), 5, HERO, 42,
		MmGameObject.NO_CARD, [] as Array[MmReference], 1, 0)
	assert_null(ReplacementText.source_of(from_emblem, view), "Having no card is not having the same card.")
	assert_null(ReplacementText.source_of(from_nowhere, view))
	assert_eq(ReplacementText.source_name(from_nowhere, view), "An effect")


func _view() -> MmPlayerView:
	var view: MmPlayerView = MmPlayerView.new()
	view.viewer_id = HERO
	var bears: MmObjectView = MmObjectView.new()
	bears.id = BEARS
	bears.card_id = 107
	bears.name = "Grizzly Bears"
	var healer: MmObjectView = MmObjectView.new()
	healer.id = HEALER
	healer.card_id = 108
	healer.name = "Samite Healer"
	view.battlefield = [bears, healer]
	return view
