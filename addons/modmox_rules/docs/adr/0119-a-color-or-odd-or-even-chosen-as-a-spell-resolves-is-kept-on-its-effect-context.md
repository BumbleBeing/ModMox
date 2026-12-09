# A color or odd or even chosen as a spell resolves is kept on its Effect Context

Two cards of the Starting Pool make a choice as they resolve that the words after it read (the Starting Pool is since retired for Packs, game ADR 0124; both cards stay in Content):

- Feat of Resistance: "Put a +1/+1 counter on target creature you control. It gains protection from the color of your choice until end of turn."
- Extinction Event: "Choose odd or even. Exile each creature with mana value of the chosen quality."

Each is the spell's controller choosing as an effect begins (CR 608.2d), as a "you may" or a search already does.

**The choice is an effect of its own: `ChooseColorEffect` or `ChooseOddOrEvenEffect`.** As it begins it asks its controller a `ChooseColorDecision` or a `ChooseOddOrEvenDecision`:

- a color is answered with an index into the decision's `colors`, the five in WUBRG order;
- odd or even with a `Choice`, `ODD` or `EVEN`.

The answer is the effect's one number, and the resolution keeps it as it keeps a search's. Neither effect does anything else, and nothing is recorded by an event: the choice is made and read inside one resolution, and nobody can respond to it. Feat's "the color of your choice" is written as a `ChooseColorEffect` before the protection. `AbilityText` reads the two as one sentence, "It gains protection from the color of your choice until end of turn."

**The effects after it read the choice from the Effect Context.** `MmEffectContext` gained `chosen_color` and `chosen_parity`, each `-1` (`NO_COLOR`, `NO_PARITY`) until chosen. `MmEffect` gained `with_choice_made(context, worked_out)`. The resolution calls it on each effect right after the effect's numbers are worked out, and keeps the context it returns. The two choice effects return the context with their choice in it; every other effect returns the context unchanged. Recording the choice on the stack object, as a mode is (ADR 0046), was rejected: a mode is announced as the spell is cast, while this choice lasts only the resolution, and the Effect Context is already what every effect reads.

**What reads the choice:**

- **`ProtectionFromChosenColorContinuousEffect`**, in the layer abilities are added in (CR 613.1f), gives what it affects a `ProtectionAbility` from a `HasColorFilter` of the chosen color. A continuous effect works out its numbers once, as it is created, so the color stays chosen after the spell is gone.
- **`ManaValueFilter.is_of_chosen_parity`** matches a mana value of the chosen quality. Zero is even. It matches nothing while no quality has been chosen.

**`ChooseOddOrEvenDecision.reached` says what each answer would do.** For each answer it lists the objects the effects after the choice would reach were it chosen now, worked out by the resolution with that answer in the Effect Context. The screen marks them (game ADR 0120), and the Agent weighs them.

**The Agent:**

- It chooses **the other player's color** (Reason `THEIR_COLOR`): first, the color of the other player's spell or ability nearest below the one asking on the stack, such as a Lightning Bolt the Feat answers. Otherwise, the color most common among the other player's creatures, then among all their permanents. Otherwise, white.
- For **odd or even**, a CHEAP Agent takes the answer whose `reached` takes the most from the other player, less what it takes from the Agent, by the Board Evaluator's worth of each permanent; odd on a tie. A FULL Agent simulates both answers.

Left out until a card needs it (ADR 0001):

- a color chosen as a permanent enters and remembered while it is there ("As this enters, choose a color");
- choosing a number, a card name or a player as a spell resolves;
- protection from more than one chosen color.
