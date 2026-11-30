# Waiting cards

The real cards `/add-card` triaged and has not added yet (ADR 0040), grouped by what each one waits on. A bare `/add-card` starts here, with the Ready group first.

- **Ready**: nothing; they were over a session's 20.
- **Blocked**: new primitives, under a heading for each.
- **Set Aside**: something new on screen, which starts with a GUI prototype.
- **Unsuited**: can never mean anything here, and is never proposed.

## Blocked

### A tapped token, the Powerstone, and mana with a spending restriction

- **Geology Enthusiast** (The Brothers' War, rare): "At the beginning of your end step, create a tapped Powerstone token. (It's an artifact with "{T}: Add {C}. This mana can't be spent to cast a nonartifact spell.")" and "{6}: Draw a card and put a +1/+1 counter on this creature." The end step trigger and the {6} ability are there. It needs three things: `CreateTokenEffect` creating its token tapped; a Powerstone Token Definition in `content/tokens/`; and mana that can't be spent to cast a nonartifact spell (CR 106.6), carried on each `MmMana` unit (ADR 0013) and refused by `ManaPayment` and the Agent's affordability check for a nonartifact spell, though spent freely on abilities. Proposed and not taken up yet: whether a Powerstone's {C} should look different in the Mana Pool is the user's question, and if it should, the card is Set Aside for a GUI prototype instead.

## Set Aside

### Choosing a color

- **Feat of Resistance** (Khans of Tarkir, common): "Put a +1/+1 counter on target creature you control. It gains protection from the color of your choice until end of turn." It needs a choose-a-color decision on screen. `ProtectionAbility` with a `HasColorFilter` of the chosen color is already there.

### Choosing more than one mode

- **Settle Beyond Reality** (Modern Horizons, common): "Choose one or both —", "• Exile target creature you don't control." and "• Exile target creature you control, then return it to the battlefield under its owner's control." ADR 0046 left choosing more than one mode out. It needs a way on screen to choose one mode or both, and the Agent choosing between them.
