# A new run's first Deck is two Packs chosen from two offers of three

Until now, a new run's Collection was dealt from the Starting Pool (milestone 22): 90 Run Cards, the first 15 from the Hero Color's list, each card's Rarity rolled. The run began with no Deck, and the Hero built the first one through the Deckbox (ADR 0037). This decision replaces the deal with the formula of Wizards' Jumpstart. In Jumpstart, a pack is 20 cards built around a theme, and two packs shuffled together make a 40-card deck. MTG Arena's version, Jump In!, has the player take one packet from three and then one from three more. In ModMox, a run now begins with a Deck that works and is built from two themes, and choosing them is the run's first decision, in place of a pile of cards to build from.

**A Pack is an authored set of exactly 20 cards, the same cards every time.**
- About eight of its cards are basic lands. Nonbasic lands are allowed.
- It may hold any card but a Power-9 card. Mythics are allowed, and its Rarities are left to its author.
- Each Pack has one list. Jumpstart prints several versions of most themes; here, a second take on a theme is a Pack of its own with its own name.
- A Pack's basic lands become free basic lands in the Deck, never Run Cards. Every other card becomes a Run Card. So two Packs give the Collection about 25 Run Cards, and a card in both Packs gives two.
- Two Packs together are exactly 40 cards, the smallest legal Deck.

**A Pack shows its name, its colors and its Face Card, and nothing more until it is chosen.**
- Its colors are worked out from the cards in it that are not lands, never typed by hand, so they cannot disagree with what it holds. Most Packs are one color, some are two, and a Pack may be colorless.
- Its Face Card is one of its own cards, never a basic land. It is shown as its art alone, on the Pack's wrapper (see "How a Pack looks" below).
- Its list of cards is not shown on Choose your Packs. The Hero chooses a Pack by its theme, as with a sealed Jumpstart pack.

**Choose your Packs makes two offers of three.** It follows Begin Run on Choose your Hero.
- **The first offer** is three Packs that hold the Hero Color, whether one-color or two-color. A Hero with no Hero Color is offered three Packs of any colors.
- **The second offer** is three Packs of any colors, none of them already offered. It follows the first pick at once, and the chosen Pack is not opened.
- **How they're drawn:** the six Packs are all different. They are drawn evenly from a stream of the Run Seed that only this screen uses, with no other rule, so three Packs of one color can come up by chance.
- **No way out:** no offer can be rerolled or passed over, and there is no way back to Choose your Hero. The Pause Menu is there, as on every run screen, and quitting from it keeps the offers.
- **Rejected alternatives:**
  - Arena shapes the second offer by the colors of the first pick; that was not chosen.
  - Giving a Hero with no Hero Color three Packs of different colors was not chosen either.
- **The words:** the title reads "Choose your Packs" through both offers. The first Deck is named for the first Pack, " & ", then the second ("Goblins & Angels"). The screen's Hint, to be built with the roadmap's other Hints, reads "Each Pack holds 20 cards built around a theme. Choose one of these three, then one of three more: together they are your first Deck." Nothing else on the screen has words but the Packs' names.

**How a Pack looks, signed off from `prototypes/choose_packs/` (2026-12-06).**
- **The wrapper:** a Pack is drawn Tall, as a booster is, as a sealed wrapper in blocks of three pixels.
  - Crimped seals run across its top and bottom, tinted in its colors and split left and right for a two-color Pack.
  - Its Face Card's art fills the face under a faint sheen.
  - Its name sits on a dark band low on the face, with its pips on the band's top edge.
- **Cropping the art:** the Face Card's art is cropped around a focus point the Pack may carry for it, falling back to the card's own. The card's point is set for the card's landscape art window, so a Tall crop around it can miss: Llanowar Elves showed an ear. The card gallery tool gets a view of a Pack to set the point.
- **Taking a Pack:** a click on the Pack takes it, as a Trove's Item is taken, with nothing to confirm. A Pack rises three blocks under the cursor, over its shadow.
- **What follows a pick:** the taken Pack flies into the next of two slots under the row, shaped for a Pack, in 0.35 seconds. The other two fade out and the next three fade in, 0.2 seconds each. After the second pick, the screen holds for 0.6 seconds once the Pack's name has faded in, and the deckbuilder opens (agreed for the port, 2026-12-08).
- **The names of the Packs taken** stand beside their slots, as large as a Pack's own name: the first Pack's to the left of the first slot and the second's to the right of the second, each fading in as its Pack lands. The user asked for this after the sign-off, so the slots no longer stand without words.
- **Tried and not chosen:**
  - A Rim of the Steel Rim's steel, as on Choose your Hero, with the name in a plaque and the pips in a tray.
  - A Broad Pack, which shows more of the art, since card art is wider than it is tall.
  - A Take button under each Pack.
  - Plain steel seals.
  - A plain cut between offers.

**The two Packs are the run's first Deck, and the deckbuilder shows it once.**
- The run begins with that one Deck in the Deckbox, set as the Active Deck and named after its two Packs.
- After the second pick, the deckbuilder opens by itself on that Deck, and its Exit goes on to the first Stage Intro (ADR 0037, amended).

**The run is saved from Begin Run, and each pick is written to the Run Log.**
- Continue reopens Choose your Packs with the same offers and any first pick kept, so quitting can't reroll an offer.
- A replay of the Run Log makes the same picks.
- Once both Packs are taken, the run is in its first Stage: it is saved on the first Stage Intro as the second Pack is taken. The deckbuilder's Exit goes there, and so does Continue after quitting in the deckbuilder, without opening it again.
- A run saved before Choose your Packs existed still continues: the save keeps its format and reads the new parts as optional, so the run keeps the Collection it was dealt.
- A Run Log from before can't be replayed, since its new run began with a deal from the Starting Pool. The Run Log's format goes up, and the replay tool refuses the older logs.

**Gold takes the place of the cards a deal gave.**
- Every Hero begins a run with 200 gold.
- A card's Store price by Rarity goes from 25 / 50 / 100 / 150 to 25 / 50 / 75 / 100 (ADR 0070). What a shop pays for a card, what a Duplication costs, and what Mods and Hexes do to a price keep their own rules.
- Giving the Store's stock more to offer, so the Deck grows by the Hero's choices, is a roadmap entry of its own.
- Keeping a smaller random deal beside the Packs was considered and not chosen.

**The Starting Pool is retired.**
- Its lists in `content/starting_pool/`, `StartingPool` and its tests go. Its cards stay in Content and in the Store Pools, and the CubeCobra cube it came from no longer feeds anything.
- With one kind of Pool left, **Pool** folds into **Store Pool**, and a **Pool Addition** is only a Bazaar unlock's cards.
- Achievements unlock Packs where they used to add cards to the Starting Pool, and a locked Pack is never offered (milestone 36). Nothing the Bazaar sells is a Pack.
- The Hero Color now sets only the first offer.

**Packs are added with `/add-pack`.**
- It takes a Pack's name, its Face Card and its cards as "<count> <card name>" lines.
- It checks that there are exactly 20 cards, that the Face Card is one of them and not a basic land, and that there is no Power-9 card.
- It sends any card not yet in Content through `/add-card` first.
