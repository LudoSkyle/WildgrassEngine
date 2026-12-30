This page covers the PC's box screen: opening it from an event or a script, moving Pokémon between the boxes and the party, one at a time, quickly or several together, their items, releasing them, and naming, decorating, adding, sorting and removing boxes.

> **Example:** in the Pokémon Center, the player turns on the PC, puts their hurt Pidgey in box 1, where it is healed, and takes out the Oddish they caught yesterday. Then they name box 2 "Water" and give it the third wallpaper.

## Principle

The `boxes` screen (`WgBoxesScreen`) shows a box of `Wildgrass.boxes` (see [Store Pokémon in boxes](Store-Pokemon-in-boxes)) on the left, its name above it, and the party's places on the right. It opens on the current box; the audio role `pc_on` plays as it opens, `pc_off` as it closes.

- **Moving around:** inside the box, left and right step, past an edge into the party's nearer column; down wraps to the top row; up from the top row goes to the box's name. On the name, left and right show another box, which becomes the current box. In the party, up and down wrap; sideways goes back to the box. No key repeats. Cancel stops a move or clears the marks, else leaves, whatever the way of choosing.
- **A Pokémon's choices** (confirm on it): Move, Summary (once a `summary` screen is there), Give, Take (with an item held), and, in a box while the party has an able Pokémon, Release. Release asks first; the Pokémon and its item are gone. A fused Kyurem is not released, as the reference's PC: it is said instead (the screen's `unreleasable_fused` lists the species). With the screen's `grey_impossible` on, Take, Release and Remove box stay in the list, greyed, when they can't be taken.
- **Move** lifts the Pokémon: the next confirm swaps it with the place under the cursor, in any box (go there by its name) or the party; on its own place, it is put back. A Pokémon laid in a box is healed, a Sky Shaymin or Hoopa Unbound back in its first form (see [Make Pokémon grow](Make-Pokemon-grow#forms-worn-for-a-while)); one laid on an empty party place comes after the last. A move that would take the party's last able Pokémon out, or empty it, is refused: "You need to keep a healthy Pokémon!".
- **Ways of choosing**, the `switch_mode` key going to the next: one at a time (the choices above), quick (confirm lifts a Pokémon, the next lays it down, no choices asked), grouped (confirm marks Pokémon of any box and the party, or unmarks one; `move_marked` lays them down from the cursor). One at a time with Pokémon marked, confirm asks what to do with them: Move, Summary, and Release while all are in boxes. The way changes while Pokémon are marked, the marks kept; not while something is moved.
- **Several Pokémon** are laid down together from the cursor, in the order of their places, boxes first: in a box, into the places empty or left by them, from the cursor on, wrapping, none swapped; in the party, after the last. Too few places, or more than the party holds: the buzzer, nothing moved. The last able Pokémon rule counts them all.
- **The item view**, the `switch_view` key going to it and back: the icons dim; confirm lifts the item of the Pokémon under the cursor, the next gives it to the Pokémon there, swapped with its own. A Pokémon without an item, an egg or an empty place buzzes. The view stays while Pokémon are marked or something is moved.
- **The battle view**, after the item view while the `boxes` config has battle boxes (see [Store Pokémon in boxes](Store-Pokemon-in-boxes)): a battle box in place of the party, its name above it; `previous_battle` and `next_battle` show another, which the screen opens on next time. Pokémon move, are marked and released there as in a box, healed as they come in.
- **The details panel**, the `details` key with the cursor in the box: the Pokémon under the cursor, its front, number, species, name, gender, level, types, shiny and Pokérus marks, nature, ability and item; an egg, its front and name only. It follows the cursor in the box and hides as the cursor leaves it; the screen opens with it hidden. Elsewhere the key buzzes. Its front is read in a thread and shows a frame or two later.
- **The box's choices** (confirm on its name): Name (the `naming` screen, 12 letters; a name left as shown stays the box's own key, said in the language played), Wallpaper (left and right show them, confirm keeps one, cancel puts back the old), Add box (after the last, then shown), Sort this box, Sort all boxes, Remove box (an empty box, never the last). A Pokémon being moved is put back first, the marks cleared.
- **With the mouse:** the pointer over a place or the box's name puts the cursor there, a click does what confirm does there, a click on the view's or the way's label goes to the next. The wheel shows the box before or after, or, while a wallpaper is chosen, the wallpaper before or after, a click keeping it. The right button is cancel. Studio's look also clicks its box arrows, its marks and the battle box's keys. Nothing is read while a question is open or, in Studio's look, while the hand glides.
- A Pokémon put back in the party (`Wildgrass.party.put()`) is not obtained again: the Pokédex and the quests counted it when it came.
- **Icons are read ahead**, in a thread: the party's as a game loads or a Pokémon joins it, a stored Pokémon's, and those of the current box and of the boxes either side of it, made a few each frame after the box changes. The screen opens and changes box within a frame, the first time too.

## Where things go

| What | Where | Format |
|---|---|---|
| The boxes: count, size, wallpapers | `res://config/boxes.json` or `.tres` (see [Store Pokémon in boxes](Store-Pokemon-in-boxes)) | `WgBoxesConfig` |
| The screen's keys | `res://config/boxes.json` or `.tres` (see [Change the controls](Change-the-controls)) | `actions`: `switch_view`, `switch_mode`, `move_marked`, `previous_battle`, `next_battle`, `details`, none by default |
| The PC's sounds | `res://config/audio.json` (see [Play music and sounds](Play-music-and-sounds)) | roles `pc_on`, `pc_off` |
| The screen | `wildgrass/screens/boxes` (see [Replace a screen](Replace-a-screen)) | a scene whose root extends `WgBoxesScreen`; its places a scene whose root extends `WgBoxPlace` |
| The words | your translations | keys `wg.pc.*`, `wg.box.battle_name`, the summary screen's `wg.summary.dex_number`, `level`, `shiny`, `pokerus`, `cured` for the details panel, and the party screen's `wg.party.move`, `summary`, `give`, `take`, `given`, `swapped_item`, `taken`, `egg_holds_nothing`, `move_item_where` |

In a Studio project (see [Studio: import a project](Studio-Import-a-project)), the computers' script `start_pc` opens it (`await start_pc()`, see [Studio: write scripts by hand](Studio-Write-scripts-by-hand)); the `boxes` config has the reference's 16 battle boxes of 6 and its keys (R2, L2, X, L, R, Y: L on F, R on G, L2 on R, R2 on T); `pcStart` and `pcShutdown` are `pc_on` and `pc_off`; the screen says Studio's lines. Its look, `wildgrass/screens/boxes` set to `res://addons/wildgrass/studio/look/studio_boxes_screen.tscn` (see [Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)), draws it as the reference: the pictures of `graphics/interface/pc` (copied by the import), the hand coloured by the view, the key bar, the details panel sliding up and turning its last line every 2 seconds; the choices that can't be taken are left out, as the bag's and the party's. Its first opening draws the box and the party at once and the key bar, the panel's texts and the item icons the frames after; its sounds are read as the game starts.

## Steps

1. Give an event on the computer the command `WgEventBoxes`: the list waits until the player leaves the PC (see [Event commands](Event-commands)). From a script: `await Wildgrass.pc.open()`. Both open the boxes at once, unless your game keeps items at the PC or adds a line to it: then it asks first (see [Store items at the PC](Store-items-at-the-PC)). `Wildgrass.screens.open(&"boxes")` always opens the boxes alone; with `{"start_sound": false}`, `pc_on` does not play, with `{"end_sound": false}`, `pc_off` does not.
2. Name the sounds `pc_on` and `pc_off` in `res://config/audio.json`.
3. Give the screen its keys, actions of the Input Map, in `res://config/boxes.json`, here the reference's R2, L2, X, L, R and Y, with its 16 battle boxes:

   ```json
   {
     "battle_boxes": 16,
     "actions": {
       "switch_view": "pc_view", "switch_mode": "pc_mode", "move_marked": "pc_move",
       "previous_battle": "pc_previous", "next_battle": "pc_next", "details": "pc_details"
     }
   }
   ```
4. To draw it your way, make a scene whose root extends `WgBoxesScreen`: its `columns`, `place_step` and `party_positions` lay the places out; override `_show_wallpaper(number)` to draw a wallpaper; point `place_scene` to your place. `WgBoxesScreen.pokemon_under_cursor()` says what the cursor is on. The details panel is a node of the scene whose script extends `WgBoxDetails`: override its `_show_details()` to show it your way, and the screen's `_show_details()` to slide it in and out (`details_shown` says whether it is shown).

## Check it works

Open the PC with a party of two and a Pokémon in box 1. Move the party's first Pokémon onto the box's: they swap, and the one now in the box has its HP full. Try to put the last able one in an empty place: refused. Name box 1, leave, open again: the name stayed. Go to the grouped way, mark two Pokémon, lay them down on an empty place: they fill it and the next free one.
