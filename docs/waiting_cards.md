# Waiting cards

The real cards `/add-card` triaged and has not added yet (ADR 0040), grouped by what each one waits on. A bare `/add-card` starts here, with the Ready group first.

- **Ready**: the primitives are there; they were over a session's 20.
- **Blocked**: new primitives, under a heading for each.
- **Set Aside**: something new on screen, which starts with a GUI prototype.
- **Unsuited**: can never mean anything here, and is never proposed.

The Starting Pool cube's whole mainboard (`content/starting_pool/`) is in Content: the last three, Feat of Resistance, Settle Beyond Reality and Extinction Event, were added on 2026-12-02. A card added later joins its Starting Pool list too.

## Ready

None now. A Ready card goes under the Starting Pool list it would join, which goes by the card's own colors: an Adventurer card's are its creature's or artifact's.

## Blocked

### Restricted mana

"Spend this mana only to [purpose]" (CR 106.6): the mana units an `AddManaEffect` adds carry a restriction, and pay only for what it allows. ADR 0013 left room on the mana unit for it. The proposal has to say how a restricted {U} is shown and spent beside a plain {U} in the Player Panel's pool, which has one button per mana type today, and how Auto-tap and the AI choose which unit to spend. That may make it Set Aside for a GUI prototype instead.

- Steelswarm Operator (Edge of Eternities, Uncommon): "Flying / {T}: Add {U}. Spend this mana only to cast an artifact spell. / {T}: Add {U}{U}. Spend this mana only to activate abilities of artifact sources." Without the restriction it would be a stronger card, a Rebalance. Triaged for the Robots Pack on 2026-12-06, and swapped out of it for Scrap Compactor.

## Set Aside

None now.
