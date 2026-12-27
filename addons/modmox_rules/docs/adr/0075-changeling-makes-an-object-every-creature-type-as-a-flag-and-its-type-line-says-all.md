# Changeling makes an object every creature type as a flag, and its type line says (All)

Universal Automaton brings changeling: "Changeling (This card is every creature type.)" (CR 702.73a). It is the first ability that gives an object every creature type at once, and there are 377 of them (`CreatureTypes.ALL`, CR 205.3m).

**Every creature type is a flag, not a list.** `ChangelingAbility` is a keyword with no fields. `MmCharacteristics.is_every_creature_type` says the object has every creature type besides its own `subtypes`, which keep only what it would have without changeling, so Universal Automaton's still say "Shapeshifter". Rules code asks `MmCharacteristics.has_subtype()`, which answers yes for any subtype in the list and, while the flag is set, for any creature type. `HasSubtypeFilter`, `IsOfChosenTypeFilter`, the Agent's creature-type count and the creature-type choice on screen ask it that way. Writing all 377 types into `subtypes` was rejected: every Player View, CardLook and snapshot would copy them, and a type line would list them.

**It is a characteristic-defining ability** (CR 604.3), so `MmCharacteristics.printed()` sets the flag from the card's abilities. That makes it hold in every zone, on a deck screen as in a library search, and first in layer 4, before the layer's continuous effects (CR 613.3). It applied before layer 6, so an object that then loses all its abilities is still every creature type. Reconfigure's "isn't a creature" clears it along with the creature types it takes away (CR 702.151b, 205.1b).

**Its type line says (All).** `CardLook.type_line_texts()` gives the type line in runs: any subtypes that are not creature types, then "(All)" in a run of its own, drawn in `CardLook.EVERY_CREATURE_TYPE_COLOR` rather than black, as the user asked. Universal Automaton reads "Artifact Creature — (All)": Shapeshifter is a creature type, so it is part of the All. Changeling needs no Keyword Chip, by the user's choice, so it has no Keyword Icon and no Reminder. It prints "Changeling" in the rules text.

Left out until a card needs it (ADR 0001): an effect that gives an object every creature type, or changeling, for a while (Amoeboid Changeling, Maskwood Nexus), which would be a layer 4 continuous effect that sets the flag (built for the Mutable Mod: see the addendum on every creature type for a while); and Kindred cards with changeling (Kindred has been a card type since ADR 0114).


## Addendum: devoid

The Mythic Mod Null gives "+1/+1 and devoid", the first object that is colorless whatever its mana cost says.

**Devoid is `DevoidAbility`, a keyword with no fields** (CR 702.114a: "This object is colorless."). It is a characteristic-defining ability (CR 604.3), so it works as changeling does: `MmCharacteristics.printed()` clears the colors it worked out from the mana cost and color indicator when the card has it. It holds in every zone, on a deck screen too, so the deckbuilder's card frame, the Collection's color filter and the Deckbox see a colorless card with nothing of their own. Since it applies first in layer 5 (CR 613.3), an effect that sets colors, as `SetColorsContinuousEffect`, still does, and an object that loses all its abilities in layer 6 stays colorless. The mana cost itself is untouched, so its mana value and the mana it takes to cast are what they were. A Mod adds it to the card itself, so it is the card's own ability, as a characteristic-defining ability must be (CR 604.3a).

`AbilityText` says "Devoid". It has no Keyword Chip, as changeling and evolve have none, and by the user's choice the Inspector lists it with no icon: "Devoid: This card has no color."

Left out until something needs it (ADR 0001): devoid given for a while by another object's effect, which as a granted ability would not change the color at all (CR 604.3a).


## Addendum: every creature type for a while

The Mythic land Mod Mutable was asked for as "{1}: This land becomes a 2/2 creature with changeling until end of turn." Changeling given by an effect is no characteristic-defining ability (CR 604.3a), and it would be gained in layer 6, after layer 4 has set the creature types, so the land would have the keyword and no creature type at all, as devoid given that way would leave the colors alone. The user agreed to word it as Mutavault does instead: "{1}: This land becomes a 2/2 creature with all creature types until end of turn."

**`EveryCreatureTypeContinuousEffect` is the layer 4 effect this ADR left out.** It has no fields but what it affects, and it sets `MmCharacteristics.is_every_creature_type`, the flag changeling sets, so the object keeps its own subtypes and `has_subtype()` answers yes for any creature type while it lasts. It applies in timestamp order among the layer's effects (CR 613.7): a later `SetCreatureTypesContinuousEffect` clears the flag as it would clear changeling's. It is no ability, so an object that loses all abilities in layer 6 is still every creature type. A Player View shows the flag as it shows changeling's, and the type line says (All).

`AbilityText` says it only inside a "becomes" clause, after the card types and any subtypes and before the base power and toughness, as Mutavault's "with all creature types". Said alone, as Amoeboid Changeling's "Target creature gains all creature types until end of turn", it waits until a card needs it.
