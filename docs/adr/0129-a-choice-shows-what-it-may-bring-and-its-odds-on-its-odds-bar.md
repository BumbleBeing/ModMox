# A Choice shows what it may bring, and its odds, on its Odds Bar

Until now a Dilemma's Choices read their own words alone and nothing of what they bring (milestone 27, CN3), and the game glossary said "No Choice shows its Consequences before it is made." A player could not tell a safe Choice from a gamble, or a gain from a loss, until it was too late, so a Choice was a guess rather than a decision. The user asked to make it clearer what clicking each Choice will do, and this reverses the earlier decision.

A throwaway prototype, `prototypes/chaos_outcomes/` (kept on the branch `prototype/chaos-outcomes`), showed four designs on the real Chaos Node scene, over every Dilemma in Content:

- **A. Hover Foretelling:** plain buttons; hovering one opened a parchment note beside it listing every outcome, its odds when left to chance, and why a Choice that is off is.
- **B. Gamble Orb and Chips:** the Chaos Node's "?" orb marked a Choice left to chance, and an icon and an amount for each Consequence stood at the button's right, a gamble's falls separated by "or".
- **C. Odds Bar:** a bar on each button split into the Choice's falls by their odds, each tinted by what it brings, with its odds and its icons.
- **D. Forecast in the Pane:** plain buttons; hovering one replaced the Dilemma's words with a full forecast, a Mod or Item written as the Satchel writes it.

The user chose C, always shown, with three changes made in the prototype: the Choice's words at the top of the button over the bar, the bar set in a frame of its own, and like Consequences counted as one chip ("−2", not "−1" twice).

## The Odds Bar

**Each Choice's button has its words at the top, centered, over its Odds Bar.** The bar is set in a dark tray, the picture frame's ground and edge with a faint light along its foot, so that it reads apart from the words.

**The bar has a part for each way the Choice may fall**, in the Choice's order and as wide as its odds. A part shows its odds ("40%") only when the Choice is left to chance; a Choice that can fall only one way is one part, with no odds. Each part is tinted by what its fall brings: green for a gain, red for a loss, amber for both, purple for a fight, gray for nothing.

**Each part holds a chip for each Consequence**, an icon and a word or two in the Consequence's own tint:

| Consequence | Icon | Words |
|---|---|---|
| Gold | coin | `+35` / `−25`, grown with the Tier as it is paid |
| Hearts | heart | `+1` / `−1` |
| A named card gained | Deckbox | the card's name |
| A random card gained | Deckbox | `+1` |
| A card lost, at random or picked | Deckbox | `−1` |
| A named Item gained | its own icon | its name |
| A random Item gained | Satchel | `+1` |
| An Item lost | its own icon | `−` and its name |
| A Mod or Hex on a card | its Mod Icon | its name; a gain for a Mod, a loss for a Hex |
| Next encounter's life | hourglass | `+10 life` / `−5 life` |
| Next encounter's opening hand | hourglass | `−1 starting hand size` |
| Next encounter's free mulligans | hourglass | `+1 mulligan` (`+2 mulligans`) |
| Next encounter's Emblem | hourglass | the Emblem's name |
| A fight | the Elite Encounter's icon | `Fight` |
| Nothing | none | `Nothing` |

**Like Consequences that can be counted are one chip**: gold, Hearts, random cards gained, cards lost at random, cards lost by pick, and random Items gained. Two cards lost at random are one "−2". Every icon is 32 pixels square, at a whole multiple of its pixels.

A Choice that cannot be taken is off as before, its words and its bar dimmed. Nothing on the bar takes the mouse, so a click anywhere on the button makes the Choice.

`OddsBar` works the bar out from a Choice and its Tier, headless; `ChaosScreen` draws it. Three Choices with their bars still fit under the picture, the room round and between them made smaller (4 and 8 pixels, where it was 24 and 12).

## What it does not show

The bar says what each fall brings and how likely it is, never which fall a Choice will bring, although that is fixed on arrival (game ADR 0110). Nor does it name the card a random loss or Hex will touch, also fixed on arrival: that would turn "a random card" into a named one, a change to the game rather than to the screen, and was left for another time.

## Rejected

A and D showed the most, but only to a player who hovers; one who does not learns nothing, which is the problem this solves. B put everything on the button too, but left odds out, so a 20% chance and an 80% one looked alike.
