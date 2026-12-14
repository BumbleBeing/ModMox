# Card Definitions are written as Card Specs, plain text the engine reads

A Card Definition saved as a `.tres` could not be read or written by a person. Lightning Bolt took 58 lines of numbered sub-resources, script ids and `ExtResource` links, and its choices were bare numbers, so a card could only be composed in a throwaway script and saved (ADR 0002, game ADR 0040). The user wanted a person to read and write a whole new card with ease. So every Card Definition in Content that is a file of its own, cards, Potions, Emblems and Token Definitions alike, is now a **Card Spec**: a `.card` text file of indented `field: value` lines, which the engine reads into the same Resources it ran before and writes from them. Lightning Bolt is now 16 lines:

```
name: Lightning Bolt
mana_cost: {R}
types: Instant
rarity: common

ability: Spell
  target:
    filter: AnyOf
      filter: IsPlayer
        whose: any
      filter: HasCardType
        card_type: creature
    among: players_and_permanents
  effect: DealDamage
    amount: 3
    recipients: Target
```

Across the 758 cards, 56,389 lines of `.tres` became 16,220 lines of Card Spec, and the median card went from 72 lines to 21. "Card Text" was its working name, but the game's glossary already uses that name for the rules text a card's face prints.

**The spelling is the engine's own, found by reflection.** `CardSpec` writes and reads any primitive from the global class list and each class's stored fields, so a primitive added to the engine is written and read with no change to it. A part is named by its class less the suffix its slot implies (`DealDamage` for a `DealDamageEffect` in an effect slot), and its class is left unsaid when the part is exactly the slot's own class, as a `TargetRequirement` is under `target:`. A field is named by its own name less any `is_`, and a list of parts repeats the field's singular name, one line for each part (`ability:`, `effect:`, `filter:`). A choice is its enum constant in lower case. A name of more than one word that names one thing is one word joined by underscores (`mana_cost`, `plus_one_plus_one`), so it never reads as several entries, and the reader refuses the spaced form and says how to write it. Four spellings are shorthand: a mana cost is `{1}{W}`, a `ConstantValue` is a bare number, a Script is its class name, and a card's supertypes, card types and subtypes share one type line. `#` starts a comment.

**Every choice is written; any other field only when it says something.** An enum field is written even at its default, so no choice is left to a default a reader cannot see, and a changed default can never change a card unnoticed. The reader holds a hand-written file to this as well: it refuses a part that leaves a choice out, naming the choices it may take, and a part in a slot of many kinds (an effect, a filter, an ability) that names no kind. Any other field is written only when it differs from what a reader would already have there: a fresh instance, with each field written before it applied in order. That leaves out the parts a setter builds, such as a `ReconfigureAbility`'s target and effect, which are built again as its fields are read.

**A part in a file of its own is linked by its path.** A Token Definition is written `token: res://content/tokens/treasure.card` and read with `load()`, so every card that makes it shares the one loaded file, as ADR 0044 requires. Every other part is written inside the card and read as a part of its own, so no two Card Definitions can share one, and the test that checked they did not is gone.

**The `.card` file replaces the `.tres`; nothing is compiled.** `CardSpecLoader`, a `ResourceFormatLoader`, loads a `.card` through Godot's cache, so `load()` and a deck's or Pack's links reach it exactly as they reached a `.tres`: one shared, read-only definition for each path, its `resource_path` set (ADR 0004). `CardSpecSaver` lets `ResourceSaver` write one. Writing Card Specs and compiling them to `.tres` for the game was rejected: there would be two files for every card, a step to forget, and a test to catch the two drifting apart. Reading costs nothing worth weighing: with each class's fields worked out once, reading all 850 Card Specs is quicker than loading the same `.tres` files was.

**It lives in the engine.** ADR 0002 is where the engine says what a card is made of, and the Card Spec is that made readable. The engine's own tests build their cards in code and check that each primitive survives a Card Spec as it survives a `.tres`, which Mods still use for the parts they hold. The engine names no Content path.

**A `.card` file has no UID; Content is named by its path.** Everything the game keeps names Content by its path: a saved run and a Run Log (game ADR 0074), the Store Pools (game ADR 0071), the Oracle Data and the art manifest, which use the file's name. The loader answers no UID, so Godot writes no `.card.uid` beside each file and a hand-written file holds nothing a person must not touch. The `uid=` on the links decks and Packs held were removed with the migration. No tool moves a file: one is moved by rewriting by hand every link to it, in Card Specs, in `.tres` Content and in the Store Pools, and the Content tests name any link left pointing at nothing.

**Consequences.**
- The names in a Card Spec are the engine's names, so renaming a class, an `@export` field or an enum constant means rewriting every Card Spec that names it. The reader refuses a name it does not know, with its line and what it might have meant, so a missed one fails loudly and is never misread. Reordering an enum no longer harms a Card Spec, but its values stay append-only for the `.tres` Content that remains (Mods hold primitives too).
- A `.card` is exported as it is, never remapped as a `.tres` is, so the export carries `*.card` in its include filter and anything that lists Card Definition files looks for `.card` alone.
- Godot registers the loader after a `-s` script's `_init()` and before its `_initialize()`, so a tool loads no Card Spec before `_initialize()`.
- A saved run or a Run Log written before names cards, Potions and Emblems by their old `.tres` paths. `SavedRun.content_at()` reads such a path as its `.card`, so they load and replay as they were (game ADR 0074).
- Decks, Packs, Villains, Stages, Heroes, Armor, Mods and Dilemmas stay `.tres`: they are mostly links to other Content, written by tools. A Villain's own Emblems are written inside its Villain file (game ADR 0112), so they stay part of that `.tres`; no Villain has one yet. An Armor's and a Dilemma's link a Card Spec in `content/emblems/`.

## Addendum: the loader and the saver name no other class (game ADR 0132)

Godot registers `CardSpecLoader` and `CardSpecSaver` as it starts, before anything else is loaded, and whatever a script names is loaded with it and kept for the whole session: a pack loaded later, as a game's Patch is, could then never change `CardSpec`, `MmCardDefinition` or anything they name. So neither names another class but the saver the loader's constants, and neither loads anything as it is registered (conventions, hard rule 11). The loader loads `CardSpec` by its path (`CardSpecLoader.CARD_SPEC_PATH`) when it first reads a card, and the saver does the same when it first saves one and knows a Card Definition by its class's name. A test fails any resource loader or saver that names another class or loads a file as it is registered. So `card_spec.gd` stays at that path and `MmCardDefinition` keeps its name.
