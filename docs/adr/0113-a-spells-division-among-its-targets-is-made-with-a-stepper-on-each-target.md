# A spell's division among its targets is made with a stepper on each target

A spell that divides counters or damage among its targets asks its caster how to divide them once the targets are chosen (engine ADR 0115). A prototype, `prototypes/divide_among_targets/`, tried four ways on screen: steppers on the targets once picked, steppers on every creature that could be a target, a click on a creature for each one given, and a window listing the targets. The user chose the first, with nothing under the Info Panel's prompt.

**Targets are chosen as they always are**, with the Pass Button's "Confirm targets". Then each target carries a Damage Stepper on its face, the white outline of something being answered for, and the division is already made:

- counters one to each target, then one at a time from the first chosen;
- damage one to each, then lethal to each in the order chosen, with the rest onto the first still alive, or onto the first of all.

No stepper goes below one, and none goes up while nothing is left (CR 601.2d).

**The Info Panel says only what is divided:** "Distribute four +1/+1 counters among your targets", or "Divide 6 damage among your targets", the user's words, with no hint under it. Its Answer Row holds the chip saying how much is left, "0 left", on its left, and Cancel on its right, as an X's stepper and Cancel stand.

**The Pass Button reads "Distribute counters" or "Assign damage"** and gives the division only once nothing is left. Until then it is grayed out, and Space does nothing.

**Each target's face shows what it would be given:** the counters, with its power and toughness raised by +1/+1 counters, or the damage on its Damage Chip, red once lethal on its stepper, as combat damage is.

**Once the spell is on the stack, each target shows its share beside its Stack Mark.** This is a chip on its face, "+2" for counters or "3" for damage. The chip comes and goes with the dashed mark: while the cursor is on the spell's Stack Window entry, or while a "you may" of it is asked. The Villain's spells show them too.

The selection is the `CombatSelection`, which already divided combat damage with these steppers, so both are answered the same way. The Encounter Screen asks it which side of the division it holds.

## Addendum: a target player's share is set on their portrait (engine ADR 0115's third addendum)

Forked Bolt may divide its damage between a creature and a player. A target player's Damage Stepper is on their portrait, exactly where trample puts the attacked player's, with the white outline each target of a division has, and its number is red once it is lethal, which for a player is the life they have. Nothing previews their life total going down, as nothing does for trample. Once the spell is on the stack, a target player's Share Chip is on their portrait beside its dashed Stack Mark, and comes and goes with it as a face's does. The default division still goes in the order the targets were chosen. Forked Bolt's two targets are each given one, so the Pass Button's "Assign damage" can be pressed as soon as it is asked.
