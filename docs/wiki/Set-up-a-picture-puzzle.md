This page covers the picture puzzle: a picture cut into 4 × 4 pieces, scattered around a frame, put back in its middle with the arrows and the confirm key.

> **Example:** in a ruin, a stone slab asks "Try the puzzle?". The player says yes: the slab's picture lies in sixteen pieces around the frame; they carry each one to its place, a jingle plays, and the wall behind opens.

## Principle

The screen `picture_puzzle` (a `WgPicturePuzzleScreen`) plays one puzzle, as the reference's ruins puzzle. Open it with `picture`, a texture or a picture's path; it closes once won or given up, and its `won` says which.

- **The frame** is 6 × 6 cells of 24 pixels. The pieces start on its edge: the two side columns and the top row between them, each piece in turn on a side drawn, then a cell drawn in it. Their place is the 4 × 4 middle, piece by piece as the picture is cut.
- **The keys:** the arrows move the cursor, one cell a step, never repeating; down to the bottom row only from the side columns, and never left or right along it. Confirm takes the piece under the cursor, or lays the one held on an empty cell. Cancel gives up at once.
- **The waits:** a step sounds at once and moves the cursor 7 frames later; a piece is taken or laid 6 frames after confirm. No key is read meanwhile.
- **The cursor** blinks while no piece is held, hidden from the 20th frame, shown again at the 41st.
- **Won**, every piece on its place: the jingle, two seconds, then confirm or cancel closes the puzzle.
- **The mouse:** hovering a cell the arrows reach puts the cursor there at once, with the step's sound; a click there takes or lays a piece as confirm does. Won, a click anywhere closes the puzzle. The right button gives up; the wheel does nothing.

## Where things go

| What | Where | Format |
|---|---|---|
| The picture | anywhere in your project | a 96 × 96 picture |
| The sounds | the `audio` config | roles below |

## Steps

1. **Open the puzzle** from an event's script and wait until it closes:

   ```gdscript
   var screen := Wildgrass.screens.open(&"picture_puzzle", {"picture": "res://graphics/slab.png"})
   await screen.closed
   if (screen as WgPicturePuzzleScreen).won:
   	set_flag(&"ruins_open")
   ```

   Pass `random`, a `RandomNumberGenerator`, to scatter the pieces as you wish (a new one by default).
2. **Give it its sounds.** Add these roles to the `audio` config (see [Play music and sounds](Play-music-and-sounds)):

   | Role | Kind | When |
   |---|---|---|
   | `puzzle_step` | effect | a step without a piece |
   | `puzzle_carry` | effect | a step with a piece |
   | `puzzle_lay` | effect | a piece laid |
   | `puzzle_won` | jingle | the puzzle won |

   A piece taken has no sound; set `take_sound` on your scene to give it one.

## Its look

The engine's own screen draws the frame's cells in Godot's theme, its middle brown, each piece its square of the picture, and the cursor's frame, yellow while a piece is held. To draw your own, replace the screen `picture_puzzle` (see [Replace a screen](Replace-a-screen)) with a scene whose script extends `WgPicturePuzzleScreen` and overrides `_show_pieces()` and `_show_cursor()`, reading `cells`, `cursor`, `held` and `cursor_shown`; `frame_at` and `cell_size` place the frame.

## In a Studio project

A script's `puzzle_alpha(id, switch)` does what the reference does: switch `switch` (97 by default) off, the puzzle on the interface picture `puzzle_ruines <id>` (1 by default), and the switch on once won (see [Write scripts by hand](Studio-Write-scripts-by-hand)). The import copies every `puzzle_ruines` picture of `graphics/interface/` and gives the roles above the reference's own files. Studio's look draws the puzzle as the reference: the screen `picture_puzzle` set to `studio_picture_puzzle_screen`, its pictures `puzzle_ruines fond`, `fond2`, `curseur` and `curseur_b` (see [Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)).
