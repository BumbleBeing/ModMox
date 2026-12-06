# The Stage Map is looked along a row at a time, and the Stage Rail shows where

The Stage Map frames the Hero's row near the bottom and the two rows ahead, and until now it scrolled only after the Hero (milestone 17). A player could neither see what lay further ahead before choosing a Path nor look back along the Path walked. The Map View, an overlay of the whole map left for later in milestone 17, was meant to answer that.

A throwaway prototype, `prototypes/stage_map_scroll/` (kept on the branch `prototype/stage-map-scroll`), ran on the real Stage Map with three places for a button that brings the view back to the Hero:

- A, Corner: always in the bottom right corner, clear of every column of Nodes.
- B, Leading edge: on the edge of the screen the view moves toward to reach the Hero, in the Hero's column.
- C, Stage rail: a slim rail down the left showing the whole Stage, with the button at its foot.

In any of them a press moved the view one, two or three rows, with a quick (0.2 seconds), smooth (0.35) or slow (0.6) ease. The user chose C, the slow ease and one row a press, and asked for a click on the rail to move the view there, for the wheel to move it too, and for its keys to be Key Bindings.

**The view moves a row at a time, counted from the Hero.** Look ahead and Look back move the view one row up or down the Stage, and so does each notch of the wheel over the map. The view rests only a whole number of rows from the Hero (`StageMapLayout.looked_row()`), never past row 1 at the foot or row 8, which frames the Boss, at the top (ADR 0038). So looking back as far as ahead always stops on the Hero again, and a look past an end is not counted. Parts of a notch, as a touchpad gives them, add up to a row. Two and three rows a press were tried; one row lets every Node pass through view.

**A look eases over 0.6 seconds, slow at both ends, at every Game Speed.** The view is the player's, not the game's pace, as the view easing after the Hero never was scaled either. Scaled, the prototype's middle ease took 0.7 seconds at Normal and felt slow under a key. The return button fades at the Game Speed, as the hover label does.

**The Stage Rail always shows the whole Stage.** It is a rail 44 pixels wide down the left of the screen, from under the Run Bar to the return button, Dither Shaded in the hover label's slate. It has a box for each row, lit once a Node in it is visited, the Boss's Portrait at its top, the Hero's Portrait at their row, and a bracket over the rows in view that moves with the view. A click on a row's box moves the view so that row is framed where the Hero's is, at the foot of the view, or as near as an end allows; a click on the Hero's own row brings the view back to them. The box under the cursor grows from 8 pixels to 12, easing over 0.1 seconds as a button's hover does, to show it can be clicked, and only while a click there would move the view. Putting the clicked row in the middle of the view was offered and not chosen: it would have made the Hero's own row a look of its own. The rail takes only a press on it, so the wheel over it moves the map.

**The return button stands at the rail's foot.** It is the Hero's Portrait at twice its size, with an arrow the way the view moves to reach them (down while looking ahead, up while looking back), in the Steel Frame of the Run Bar's buttons. It eases in while the view is anywhere but on the Hero and out once it is, and a click brings the view back. It has no words. In the corner (A) it said nothing of where the view was; on the leading edge (B) its arrow pointed up while looking back with the Hero still on the screen below it.

**Setting off ends a look.** A click on a glowing Node in view while looking back sets the Hero off, and the view follows them as before. Nothing moves the view under the Satchel, the Trove's window or the Pause Menu, or while the Hero glides.

**Look ahead and Look back are Key Bindings, on Up and Down until rebound**, listed last on the Controls Page. Up and Down are also Raise X and Lower X in an encounter (game ADR 0066), so ADR 0034's red for a shared key now counts only actions of the same screen (its addendum). An encounter's key does only an encounter's action (`KeyBindings.pressed_action()`), and the Stage Map's only the map's (`map_action()`). The map takes their keys in `_input()`, before a button with the focus could move it with Up or Down; under the Pause Menu, the Satchel or the Trove's window no key is the map's. The Stage Map reads them from its Pause Menu's settings, so a key rebound there works at once.

**The Map View is dropped.** Looking along the Stage and the rail show what it was for: what lies ahead and the Path walked. It leaves the glossary and milestone 17's work left for later.
