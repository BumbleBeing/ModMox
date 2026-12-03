# A color or odd or even is answered in the Answer Row, and one or both modes are picked, then confirmed

Feat of Resistance asks a color and Extinction Event odd or even as they resolve (engine ADR 0119), and Settle Beyond Reality asks one mode or both as it is cast (engine ADR 0046's addendum). A throwaway prototype, `prototypes/resolution_choices/`, showed each on a mock board:

- the color as pips in the Info Panel's Answer Row (A), in a window of the five colors (B), or in an Option Menu at the spell on the stack (C);
- odd or even in the Answer Row (A) or in a window of two (B);
- Settle's modes picked and then confirmed (A), or with a third "Both" entry that answers in one click (B).

The user chose A for all three, with Settle's mode window opened beside the Stack Window.

**The Answer Row holds a question's own answers when it has more than two.** `InfoPrompt.answers` lists them, and the row gives each an equal share of its width:

- a color is its mana symbol, 30 pixels, one for each of the five in WUBRG order;
- odd or even is its word, "Odd" and "Even".

It follows game ADR 0066 and its addendum:

- Nothing is selected at first, so the Pass Button reads "Choose an answer" and Space does nothing. No color or quality is the natural default.
- A click on an answer gives it at once.
- Left and Right select the answer before or after the Selected Answer, beginning with the first, and the Pass Button reads the answer selected ("Red", "Even") and gives it.

The Info Panel asks "Choose a color for Feat of Resistance" and "Choose odd or even for Extinction Event". A window (B) would have covered the board for a choice of a few words, and an Option Menu (C) is for what a card can do, not for a question asked of the Hero.

**Odd or even shows what each answer would exile.** Pointing at an answer, or selecting it with the keys, marks in the target color each creature `ChooseOddOrEvenDecision.reached` lists for it. With the cursor off the row, the Selected Answer's are marked. A window of two (B) hid some of the creatures it was marking.

**The modes of a spell that may choose more than one are picked, then confirmed.** The mode window (game ADR 0047) is titled "Settle Beyond Reality: choose one or both", and the Info Panel asks "Choose one or both for Settle Beyond Reality".

- A click on a mode picks it: its border turns white and wider over a lighter ground (`ZoneEntry.show_picked()`). A second click lets it go. No more can be picked than may be chosen.
- The Pass Button reads "Confirm modes", and gives the modes picked once one is. Cancel takes the cast back, as before.
- Pointing at a mode still marks what it could target and shows it in full in the Info Panel.

A "Both" entry (B) repeated both modes' words, and three modes would have needed seven entries. Picking works for any number.

**The window opens beside the Stack Window**, to its left, with the tops level, when the question is first asked. In the middle of the battlefield it sat over the creatures the modes target. A "choose one" window still opens where the window was last left, as before.

**On the stack, a spell with more than one mode chosen shows each mode's words**, one to a line, in printed order.

The words of the window's title extend ADR 0047's "Coordinated Maneuver: choose one".
