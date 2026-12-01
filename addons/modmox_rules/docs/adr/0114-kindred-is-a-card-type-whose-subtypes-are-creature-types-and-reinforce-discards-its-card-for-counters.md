# Kindred is a card type whose subtypes are creature types, and reinforce discards its card for counters

Hunting Triad is a Kindred Sorcery — Elf: "Create three 1/1 green Elf Warrior creature tokens." and "Reinforce 3—{3}{G}". It brought two things at once.

**Kindred is a card type, `MmCardTypes.CardType.KINDRED`**, numbered 6, after every type a saved card already uses (CR 308). It always stands beside another card type, which says how the card is cast and whether it is a permanent: a Kindred Sorcery is a sorcery and no permanent. Its subtypes are creature types (CR 308.3, 205.3d), so Hunting Triad is an Elf card wherever it is, and anything that asks for Elves finds it, as the rules say. Where a type-changing effect keeps a subtype only with its own card type (`SetCardTypesContinuousEffect`, CR 205.1a), creature types stay with Kindred as they do with Creature. The card tool reads "Kindred" from a type line, and the Card Face writes it first, "Kindred Sorcery — Elf". No Mod accepts Kindred alone: a Mod is for the card's other type, so an Omni Mod still reads Omni and a Sorcery Mod fits a Kindred Sorcery. The deckbuilder sorts and filters it by its other type.

**Reinforce is `ReinforceAbility`, an `ActivatedAbility`** (CR 702.77a): "Reinforce N—[cost]" means "[Cost], Discard this card: Put N +1/+1 counters on target creature." It is cycling's kin (ADR 0059): authored with its `mana_cost` and `count` alone, it is made with `DiscardThisCardCost`, "target creature", a `PutCountersEffect` of `count` counters on it, and `is_activated_from_hand`, which are saved with it like any activated ability's, so a Modification changes them the same way. It works only while its card is in its owner's hand, whenever they have priority. Discarding the card is a cost, so it is gone even if its target is.

`AbilityText` prints "Reinforce 3—{3}{G}", its count and cost alone, as "Cycling {2}" prints. It has no Keyword Chip, the user's choice, as cycling has none.

**The Agent** needed nothing. Putting counters on a creature has no Timing Tag, so the Agent weighs reinforcing at any priority by its one-step simulation against keeping the card, and in a fight it pays: a blocked creature is reinforced to win.

Left out until a card needs them (ADR 0001): a Kindred permanent's type changes beyond the rule above, and changeling on a Kindred card.
