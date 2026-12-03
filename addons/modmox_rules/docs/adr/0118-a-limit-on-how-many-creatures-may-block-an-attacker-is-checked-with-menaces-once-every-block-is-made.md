# A limit on how many creatures may block an attacker is checked with menace's, once every block is made

Wolfrider's Saddle says "Equipped creature gets +1/+1 and can't be blocked by more than one creature." Menace already says how few creatures may block an attacker (CR 702.111b). This is the first card that says how many may.

**"This creature can't be blocked by more than one creature" is `CantBeBlockedByMoreThanOneAbility`**, a static ability with no fields. It is not a keyword. An Aura or Equipment gives it with a `GainAbilitiesContinuousEffect`, as the Saddle does.

**It limits the whole declaration of blockers (CR 509.1b), as menace does, and not each blocker**, as skulk and "can't be blocked by" do. Each blocker can still block the creature. Only a second blocker breaks the limit, so the limit is checked once every block is made.

- `DeclareBlockersDecision` keeps the limits in `most_blockers_by_attacker`, beside menace's `least_blockers_by_attacker`.
- `most_blockers_of()` gives an attacker left out as many blockers as there are creatures that could block.
- `validate()` refuses an answer with too many blockers on one attacker, as it refuses one with too few.
- `CombatProcedure` fills the limits as blockers are declared, with the characteristics the attackers have then.

**An attacker that needs more blockers than it may have can't be blocked at all** (CR 509.1b): with menace and this ability, no number of blockers obeys both. `CombatProcedure` leaves that attacker out of what each creature can block, as it does for one that can't be blocked. Nobody is asked for a declaration no answer could satisfy.

**On screen, blocking works as before.** A blocker can be paired with an attacker only while the attacker has room for another blocker. When a group is picked up, each blocker after the first that would go over the limit is refused, and the refusal names that blocker and the attacker, as for any blocker that can't block.

**The Agent never puts two blockers on it.** The Block Planner never gang-blocks an attacker that may have only one blocker. A FULL Agent's simulation would refuse that block anyway. The Board Evaluator counts the ability as evasion, as it counts menace.

`AbilityText` says "This creature can't be blocked by more than one creature." When an Aura or Equipment gives the ability, it says what Oracle says, "Equipped creature can't be blocked by more than one creature.", not that the creature has an ability.

Left out until a card needs them (ADR 0001): a limit other than one, and one that names which creatures may block together.
