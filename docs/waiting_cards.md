# Waiting cards

The real cards `/add-card` triaged and has not added yet (ADR 0040), grouped by what each one waits on. A bare `/add-card` starts here, with the Ready group first.

- **Ready**: the primitives are there; they were over a session's 20.
- **Blocked**: new primitives, under a heading for each.
- **Set Aside**: something new on screen, which starts with a GUI prototype.
- **Unsuited**: can never mean anything here, and is never proposed.

Every card here but Feat of Resistance and Settle Beyond Reality was triaged on 2026-12-02 as the mainboard of the Starting Pool cube (`content/starting_pool/`) that Content lacked. Each joins its Starting Pool list once it is added.

## Ready

None now. A Ready card goes under the Starting Pool list it would join, which goes by the card's own colors: an Adventurer card's are its creature's or artifact's.

## Blocked

### Creating a token tapped

`CreateTokenEffect` has no `tapped`: its tokens enter untapped, attacking ones too.

- **Melded Moxite** (Edge of Eternities, common): "{3}, Sacrifice this artifact: Create a tapped 2/2 colorless Robot artifact creature token."
- **War Effort** (Tarkir: Dragonstorm, uncommon): "Whenever you attack, create a 1/1 red Warrior creature token that's tapped and attacking. Sacrifice it at the beginning of the next end step." It also needs a Token Definition, a 1/1 red Warrior.

### Choosing a target other than an earlier one

As a cast or a trigger asks each target requirement in turn, the context its choices are filtered in holds none of the targets already chosen (`CastProcedure._context()`), so a filter leaving out "the first target" sees it only as the spell resolves. The first target could be chosen again, and the second damage would then be lost.

- **Arc Trail** (Scars of Mirrodin, uncommon): "Arc Trail deals 2 damage to any target and 1 damage to any other target."

### Can't be blocked by some creatures

A static ability "can't be blocked by [filter]", a restriction on each blocker as skulk is; "except by [filter]" is the same with a `NotFilter`.

- **Brushfire Elemental** (Zendikar Rising, uncommon): "This creature can't be blocked by creatures with power 2 or less."
- **Gingerbrute** (Throne of Eldraine, common): "{1}: This creature can't be blocked this turn except by creatures with haste." Given until end of turn by its own activated ability.

### Can't be blocked by more than one creature

A restriction on the whole declaration of blockers, as menace is, the other way round.

- **Wolfrider's Saddle** (Core Set 2020, uncommon): "Equipped creature gets +1/+1 and can't be blocked by more than one creature."

### Can block only creatures with flying

A restriction on its own blocks, for a Token Definition.

- **Station Monitor** (Edge of Eternities, uncommon): "create a 1/1 colorless Drone artifact creature token with flying and "This token can block only creatures with flying.""

### Counts of what happened this turn

A Value for the creatures that died under a player's control this turn, which the game state keeps (`MmGameState.died_this_turn()`). The spells a player cast and the permanents they sacrificed this turn are counted already (`SpellsCastThisTurnValue`, `PermanentsSacrificedThisTurnValue`, engine ADR 0095's addenda).

- **Callous Sell-Sword** (Wilds of Eldraine, uncommon): "This creature enters with a +1/+1 counter on it for each creature that died under your control this turn." Its Adventure, Burn Together, also waits on choosing a target other than an earlier one, above: "Target creature you control deals damage equal to its power to any other target. Then sacrifice it."

### A trigger for each creature that attacks

`AttackersDeclaredTrigger` triggers once however many creatures match; this triggers once for each.

- **Raid Bombardment** (Rise of the Eldrazi, common): "Whenever a creature you control with power 2 or less attacks, this enchantment deals 1 damage to the player or planeswalker that creature is attacking."

### Becomes blocked

A trigger "whenever [filter] becomes blocked", once however many creatures block it (CR 509.3c).

- **Tormentor's Helm** (Kaldheim, common): "Whenever equipped creature becomes blocked, it deals 1 damage to defending player."

### A Role for each of several targets

`CreateTokenEffect` with `attached_to` creates its tokens only when it finds exactly one permanent.

- **Become Brutes** (Wilds of Eldraine, uncommon): "One or two target creatures each gain haste until end of turn. For each of those creatures, create a Monster Role token attached to it."

### Choosing up to two permanents without targeting

`ChosenSelection` chooses exactly one.

- **Cloud of Faeries** (Urza's Legacy, common): "When this creature enters, untap up to two lands."

### Unearth

The keyword: return it from the graveyard with haste, exiled at the next end step or if it would leave the battlefield.

- **Scrapwork Mutt** (The Brothers' War, common): "Unearth {1}{R}"

### Whenever you sacrifice something

A trigger on a player sacrificing a permanent that matches a filter.

- **Ulvenwald Mysteries** (Shadows over Innistrad, uncommon): "Whenever you sacrifice a Clue, create a 1/1 white Human Soldier creature token."

### Countering into exile

`CounterEffect` always puts a spell into its owner's graveyard.

- **No More Lies** (Murders at Karlov Manor, uncommon): "Counter target spell unless its controller pays {3}. If that spell is countered this way, exile it instead of putting it into its owner's graveyard."

### Returning a spell to its owner's hand

`ReturnToHandEffect` returns cards from a graveyard and permanents, not spells on the stack.

- **Spellscorn Coven** (Wilds of Eldraine, uncommon): "Take It Back: Return target spell to its owner's hand."

### When the enchanted permanent is put into a graveyard

`AttachedToSelection` finds nothing once what it was attached to has left, so a trigger can't name it as it last existed.

- **Tezzeret's Touch** (Aether Revolt, uncommon): "When enchanted artifact is put into a graveyard, return that card to its owner's hand."

### Delirium

A value for the number of card types among cards in a graveyard.

- **Wildfire Wickerfolk** (Duskmourn: House of Horror, uncommon): "Delirium — This creature gets +1/+1 and has trample as long as there are four or more card types among cards in your graveyard."

### Removing a counter from a creature you control

`RemoveCountersCost` removes counters from its own source only.

- **Bolrac-Clan Crusher** (Ravnica Allegiance, uncommon): "{T}, Remove a +1/+1 counter from a creature you control: This creature deals 2 damage to any target."

### Putting a card from your hand onto the battlefield

No effect moves a card from a hand to the battlefield.

- **Murasa Rootgrazer** (Zendikar Rising, uncommon): "{T}: You may put a basic land card from your hand onto the battlefield."

### Revolt

A condition: a permanent left the battlefield under your control this turn. `DiedThisTurnCondition` sees only dying.

- **Renegade Rallier** (Aether Revolt, uncommon): "Revolt — When this creature enters, if a permanent left the battlefield under your control this turn, return target permanent card with mana value 2 or less from your graveyard to the battlefield."

### During your end step

A condition on the step it is now, for a cost reduction.

- **Closing Statement** (Strixhaven: School of Mages, uncommon): "This spell costs {2} less to cast during your end step."

### If this creature would die, exile it instead

A static replacement of its own; `ExileInsteadOfDyingEffect` makes one only for a turn.

- **Gloomshrieker** (Kamigawa: Neon Dynasty, uncommon): "If this creature would die, exile it instead."

### Multicolored

A filter for an object of two or more colors.

- **Mage Tower Referee** (Secrets of Strixhaven, common): "Whenever you cast a multicolored spell, put a +1/+1 counter on this creature."

### The same name as another creature you control

A filter comparing a card's name with the names of the creatures its searcher controls.

- **Pattern Matcher** (Core Set 2020, uncommon): "When this creature enters, you may search your library for a card with the same name as another creature you control, reveal it, put it into your hand, then shuffle."

## Set Aside

### Choosing a color

- **Feat of Resistance** (Khans of Tarkir, common): "Put a +1/+1 counter on target creature you control. It gains protection from the color of your choice until end of turn." It needs a choose-a-color decision on screen. `ProtectionAbility` with a `HasColorFilter` of the chosen color is already there.

### Choosing more than one mode

- **Settle Beyond Reality** (Modern Horizons, common): "Choose one or both —", "• Exile target creature you don't control." and "• Exile target creature you control, then return it to the battlefield under its owner's control." ADR 0046 left choosing more than one mode out. It needs a way on screen to choose one mode or both, and the Agent choosing between them.

### Choosing odd or even

- **Extinction Event** (Ikoria: Lair of Behemoths, rare): "Choose odd or even. Exile each creature with mana value of the chosen quality." It needs a choose-odd-or-even decision on screen, and a filter for a mana value of the chosen quality.
