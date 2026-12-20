This page covers Voltorb Flip: a board of 25 cards face down, each a Voltorb or worth 1 to 3 points, whose points multiply the round's coins.

> **Example:** in the Game Corner, the player sits at a Voltorb Flip table with 30 coins in their coin case. Level 1: they turn a 3 and a 2 up, the round's coins reach 6, every card worth 2 or 3 is up, the round is won and their case holds 36 coins.

## Principle

The screen `voltorb_flip` (a `WgVoltorbFlipScreen`) plays the game, as the reference's. Open it with `coins`, the story value holding the player's coins; it adds the coins of each round won or left to it, and closes when the player leaves.

- **The board** (a `WgVoltorbFlipBoard`): 5 × 5 cards, drawn at the level, 1 to 5. Its Voltorbs first, `5 + 2 × level` at most, never more than 4 in a column or a row; then 24 points spread on the other cards, a card worth 2 taking a third point only by the level's chance. Below each column and beside each row, its points and its Voltorbs.
- **Asking to play:** the game welcomes the player, then asks to play at its level, with *Play*, *Info* (the rules, the clues, the memo) and *Leave*. The level is 1 each time the game opens.
- **The keys:** a direction held moves the cursor a cell every 10 frames, right first; confirm turns the card up. Column 5 is the memo, row 5 the quit button; cancel asks to quit too. Every key is read each frame and taken quietly.
- **The mouse:** hovering a card, a memo row or the quit button puts the cursor there at once; a click there does what confirm does, read with the keys, so lost while a card turns, as a key's press. The right button is cancel; the wheel does nothing.
- **A card turned:** in 16 frames; its points play, then the round's coins, 1 from the first card, are multiplied by them in 20 frames.
- **A Voltorb:** its blast, the music fading; the round's coins are lost, every card turns up, and the level goes down to the cards worth points the player turned, if fewer, never under 1.
- **The suspense:** a card whose column and row hide 5 Voltorbs or more turns only after a pause, the music fading and the suspense playing.
- **The round won:** every card worth 2 or 3 turned up. The round's coins go to the player and the level goes up, 5 at most.
- **Quitting:** the round's coins go to the player; the level goes down as after a Voltorb.
- **The memo:** choose one of its four marks, then confirm on a card face down to mark it or take the mark off; its fifth row puts it away. A card turned up loses its marks.

The rules are the scene's exports (`voltorbs`, `voltorbs_per_level`, `points`, `most_in_line`, `three_chances`, `highest_level`): change them on your own scene.

## Where things go

| What | Where | Format |
|---|---|---|
| The coins | a story value | a number |
| The sounds | the `audio` config | the named sounds `voltorb_points`, `voltorb_blast`, `voltorb_lost`, `voltorb_suspense`, `voltorb_won` |
| The words | the keys `wg.voltorb.*` | texts; `{level}` and `{coins}` the values |

## Steps

1. **Give the player coins** in a story value, here `coins`.
2. **Open the game** from an event's script and wait until it closes:

   ```gdscript
   var screen := Wildgrass.screens.open(&"voltorb_flip", {"coins": &"coins"})
   await screen.closed
   ```

   Pass `random`, a `RandomNumberGenerator`, to draw the boards as you wish (a new one by default).

## Its look

The engine's own screen draws, in Godot's theme, each card as `?` face down and its points or `V` face up, each line's points and Voltorbs, the cursor's frame, the coins, and a veil while asking to play. To draw your own, replace the screen `voltorb_flip` (see [Replace a screen](Replace-a-screen)) with a scene whose script extends `WgVoltorbFlipScreen` and overrides `_show()`, reading `board`, `faces`, `turning`, `marks`, `memo`, `cursor`, `coins_shown`, `gain_shown`, `level_shown`, `effect` and `veiled`, and `_cell_rect(cell)`, where the mouse finds a card, a memo row (column 5) or the quit button (row 5).

## In a Studio project

A script's `casino()` does what the reference does: nothing while the coin case, variable 41, is empty; else Voltorb Flip on it (see [Write scripts by hand](Studio-Write-scripts-by-hand)). Its lines are Studio's, their `%d` the level or the coins, and its sounds the reference's own files. Its look is Studio's (`WgStudioVoltorbFlipScreen`, see [Draw screens as Studio](Studio-Draw-screens-as-Studio)): the import copies its pictures and shows the setting to point `wildgrass/screens/voltorb_flip` to. The mouse finds each card, memo row and button on its picture, as the reference's.
