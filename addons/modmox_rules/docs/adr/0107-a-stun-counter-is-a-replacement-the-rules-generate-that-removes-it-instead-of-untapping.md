# A stun counter is a replacement the rules generate, which removes it instead of untapping

Galvanic Giant says "Whenever you cast a spell with mana value 5 or greater, tap target creature an opponent controls and put a stun counter on it." and Impede Momentum "Tap target creature and put three stun counters on it." CR 122.1d: "If a permanent with a stun counter on it would become untapped, instead remove a stun counter from it."

**A stun counter is a third counter kind, `MmCounter.Kind.STUN = 2`,** put by `PutCountersEffect` as the others are (ADR 0018) and kept on the Game Object with them. It changes neither power nor toughness (`power_toughness_change()` is 0), so layer 7c adds nothing for it, and +1/+1 and -1/-1 counters still cancel only each other (CR 704.5q). A permanent with one is modified (CR 700.9), since `ModifiedFilter` counts every kind. Everything that copies, fingerprints or shows counters goes through `MmCounter.KINDS`, so a Simulation Copy, a replay and both players' Object Views have them.

**What it does is a replacement effect the game rules generate (CR 614.1, ADR 0019), `StunReplacementEffect`.** No ability makes it. `ReplacementRules` adds one for an `UntapEvent` of a permanent with a stun counter, beside the effects created by spells and those static abilities generate, and it replaces the untap with a `CountersRemovedEvent` of one stun counter. It is made by `ActiveReplacementEffect.of_rule()`, locked to the permanent and keyed by the rule and the permanent, so it applies once to each event (CR 616.2). Because every untap is an event, it covers the untap step and an `UntapEffect` alike, and whatever untaps later. It is the only effect that replaces an untap, so no replacement choice is ever asked, and the untap step, which cannot stop for one, stays synchronous.

**Only an untap that would happen is replaced.** An untapped permanent is never untapped, so it keeps its stun counters through its untap steps. A permanent its controller's untap step leaves tapped, exerted or marked by Niblis of Frost (ADR 0092), is not untapped either, so the mark is used up and the stun counter stays for the next untap step. Three counters keep a permanent tapped through three.

Two alternatives were rejected. Checking for stun counters where the untap step and `UntapEffect` untap would have been two copies of one rule, missing any later way to untap. Treating it as a rule of the untap step, as exert and the Skipped Untap are, would miss untap effects, which CR 122.1d covers.

**The Agent reads putting a stun counter as a tap** (`AiTiming.taps()`): it is harmful, aimed at the other player's creatures, and its targets are scored once the turn is over, where the simulation sees the creature stay tapped through its untap step. Galvanic Giant's and Impede Momentum's effects tap as well, so nothing else changed for them.

`AbilityText` says "put a stun counter on it" from `MmCounter.label()`, as for the other kinds. How a stun counter is drawn is game ADR 0108.

Left out until a card needs them (ADR 0001): counters of other kinds, and counters on players. The Hex Sleepy puts one on a permanent the same effect does not tap: "Whenever this creature becomes tapped, put a stun counter on this creature."
