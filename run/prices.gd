class_name Prices
extends RefCounted
## What everything costs at a shop, a Store or a Workshop, and what a shop pays (ADR 0070):
## one price for each kind of good and Rarity, worked out by one formula and never varied. A card's Store price
## starts from its Rarity's price, each Hex on it takes 40% off what is left, then half of each
## Mod's Workshop price is added, rounded to the nearest 5 and never below 5. A Unique Mod has
## no price: it adds nothing to its card's, and no shop buys one. An Armor has no
## Rarity and carries its own price. Either shop buys an Item at a third of what a shop sells
## it for, and a card at a quarter of its Store price, each rounded down. A Removal is one flat
## price, and a Duplication costs the card's Store price as it is. The numbers are
## placeholders (roadmap, milestones 24 and 25) and do not change with the Tier.

## From Common to Mythic: lowered from 25, 50, 100 and 150 when a run's first Deck became two
## Packs and 200 gold (game ADR 0124).
const CARD: Array[int] = [25, 50, 75, 100]
const POTION: Array[int] = [20, 35, 60, 100]
## What the Workshop sells a Mod for (milestone 25); a Mod on a card adds half of it.
const MOD: Array[int] = [40, 75, 125, 160]
## What each Hex takes off a card's price, of what is left.
const HEX_DISCOUNT: float = 0.4
const LOWEST: int = 5
## What a shop pays for an Item is its price divided by this, rounded down.
const SALE_DIVISOR: int = 3
## What a shop pays for a card is its Store price divided by this, rounded down (a third until
## the change after milestone 29).
const CARD_SALE_DIVISOR: int = 4
## What a Workshop asks for a Removal, whatever it takes off (milestone 25).
const REMOVAL: int = 60


## What a Store asks for [param card] as it is. A Power-9 card is never for sale and is priced
## as a Mythic, should anything ask.
static func of_card(card: DeckbuilderCard) -> int:
	var price: float = CARD[mini(card.run_card.base.rarity, CARD.size() - 1)]
	# The Hexes discount the card before any Mod is added, so a Hex never discounts a Mod.
	for mod: Mod in card.mods:
		if mod.is_hex:
			price *= 1.0 - HEX_DISCOUNT
	for mod: Mod in card.mods:
		if not mod.is_hex:
			price += of_mod(mod) / 2.0
	return maxi(LOWEST, roundi(price / LOWEST) * LOWEST)


static func of_potion(potion: MmCardDefinition) -> int:
	return POTION[mini(potion.rarity, POTION.size() - 1)]


static func of_armor(armor: Armor) -> int:
	return armor.price


## What the Workshop asks for [param mod], or 0 for a Unique Mod, which has no price: no shop
## sells or buys one, and a card that carries one is priced as if it did not (ADR 0070).
static func of_mod(mod: Mod) -> int:
	return 0 if mod.rarity == Mod.Rarity.UNIQUE else MOD[mod.rarity]


## What a shop pays for an Item it would sell for [param price].
static func sale_of(price: int) -> int:
	return price / SALE_DIVISOR


## What a shop asks for [param item], a Mod, a Potion or an Armor.
static func of_item(item: Resource) -> int:
	if item is Mod:
		return of_mod(item as Mod)
	if item is Armor:
		return of_armor(item as Armor)
	return of_potion(item as MmCardDefinition)


## What a shop pays for [param item] from the Satchel: a third of what the shop that sells it
## asks (milestone 25). No shop buys a Unique Mod (Run.can_sell_item()).
static func sale_of_item(item: Resource) -> int:
	return sale_of(of_item(item))


## What a shop pays for [param card] as it is, its Mods going with it: a quarter of its Store
## price, rounded down.
static func sale_of_card(card: DeckbuilderCard) -> int:
	return of_card(card) / CARD_SALE_DIVISOR


## Whether a shop buys [param card]: never a Power-9 card, which has no price, nor a basic
## land, which a Deck counts for free (ADR 0028), with a Mod or without.
static func can_be_sold(card: DeckbuilderCard) -> bool:
	return card.run_card.base.rarity != MmCardDefinition.Rarity.POWER_NINE and not card.is_basic_land()


## Whether a Workshop duplicates [param card]: never a Power-9 card, a card with a Unique Mod,
## or a plain basic land, which a Deck counts for free (milestone 25). A basic land with a Mod
## is duplicated as any card is.
static func can_be_duplicated(card: DeckbuilderCard) -> bool:
	if card.run_card.base.rarity == MmCardDefinition.Rarity.POWER_NINE:
		return false
	if card.mods.any(func(mod: Mod) -> bool: return mod.rarity == Mod.Rarity.UNIQUE):
		return false
	return not (card.is_basic_land() and not card.is_modified())
