# Stun counters are dizzy stars turning above the art

A stun counter (engine ADR 0107) changes nothing a Battlefield Face shows: not power or toughness, which the Counter Chip's sign stands for, and not whether the permanent is tapped, since it is put on a tapped one. A prototype (kept on the branch `prototype/stun-counters`) showed three ways to draw it: the Counter Chip's bead in yellow with the number and no sign, the yellow bead with a lightning bolt and a small number past one, and a ring of dizzy stars turning round the middle of the art. The user chose the stars, with one star for each counter however many there are.

**The Stun Stars are a ring of pixel-art stars, one for each stun counter.** `StunStars` draws them on a flat ring above the middle of the art, spread evenly, the first at the front of the ring as its loop starts, turning once every 2.4 seconds; the ring and the stars are sized from the art's shorter side, so they fit a tapped face too. The star is 9 × 9 pixels, built from `tools/sprites/stun_star.txt` into `ui/sprites/encounter/stun_star.png`, and drawn at the largest whole multiple of its size that is at most 22 percent of the art's shorter side, with hard edges.

**They behave as the Sickness Spiral does.** Every ring reads the same clock, the time since the game started, so a redraw never starts one again and all of them turn together, and it keeps that time at every Game Speed: it says what the permanent is, not the game's pace. They cover the art, are turned back about its middle as the card turns so the ring stays level on a tapped face, and are drawn over the gray of a dimmed face, just under the spiral, which is still over everything. A face drawn attached shows none, since its art is hidden. A noncreature shows them as a creature does.

**A stun counter has no Counter Chip.** The chip is drawn only for +1/+1 and -1/-1 counters (`CounterChip.KINDS`), so a permanent with both kinds shows its chip and its stars.

**The Inspector's State List has an entry for them**, after the other counters, in the user's words: "Stun Counters", "Currently has 2 stun counters. If it would untap, a stun counter is removed from it instead."
