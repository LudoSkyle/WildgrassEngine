This page covers the player's look: its sheets as it walks and runs, for a boy and for a girl, and a sheet shown for a while by a scene.

> **Example:** the player chose to play a girl: she walks with `girl_walk.png` and switches to `girl_run.png` while the run key is held. In a dream scene, the player is shown as a ghost until the scene sets the look back.

## Principle

`Wildgrass.player_look` (a `WgPlayerLookService`) sets the `sheet` of the player's `Sprite`, a `WgCharacterSprite`, each frame once every walker has moved. It shows, in this order of priority:

1. **a sheet a scene set** (`show_graphic()`), until a look is set or, with a look, until the player's state changes (it starts or stops running, a state is held or let go);
2. **a state a script holds** (`hold()`), until it lets it go (`release()`): its sheet over the walk's, the swamp's and the ride's, and, with a pace, the player's steps at that pace, over its ride's;
3. **the look** (`set_look()`), a `WgPlayerLook` resource: the sheet of the player's state, `walk` or `run`, or riding `surf`, `bike`, `acro_bike` and a bike standing `bike_stop`, `acro_bike_stop`, the Acro Bike's `wheelie` and `wheelie_start` ([Surf and ride a bike](Surf-and-ride-a-bike)), in a swamp `swamp`, `swamp_run` and, deep, `sinking` (its four drawings played sinking in and rising out, [Make the player walk](Make-the-player-walk)), for the trainer played, `Wildgrass.trainer.girl` ([Set up the introduction](Set-up-the-introduction)); a state with no sheet shows the `walk` one;
4. **the player scene's own sheet**, with no look.

- The player runs only while it moves running: standing, it shows its `walk` sheet.
- Changing sheet keeps the animation, its frame and progress: the feet do not jump.
- The look and the sheet set are saved with the game (the part `look`); a new game shows the scene's own sheet.
- A held state is not saved: the script that holds it lets it go as it runs. A new game or a load lets it go.
- The player's `Sprite` must be a `WgCharacterSprite` ([Make the player walk](Make-the-player-walk)); with any other sprite, nothing changes.

## Where things go

| What | Where | Format |
|---|---|---|
| A look | `res://graphics/characters/player_look.tres` (any path) | `WgPlayerLook` resource |
| Its sheets | `res://graphics/characters/` (any path) | 4×4 character sheets, as the player's |

## Steps

1. **Make the look.** In the FileSystem dock, right-click a folder, *New Resource…*, choose `WgPlayerLook`, save it as `player_look.tres`.
2. **Fill its sheets.** In `boy`, add the key `walk` with the boy's walking sheet, `run` with his running sheet. In `girl`, the same with hers. A key of your own (`pokecenter`) holds a pose's sheet. The key `card` holds the trainer card's picture, not a sheet (see [Show the trainer card](Show-the-trainer-card)).
3. **Set it**, as the new game starts or once the player has chosen:

   ```gdscript
   Wildgrass.player_look.set_look(load("res://graphics/characters/player_look.tres"))
   ```

   From now on the player shows the sheet of its state and of `Wildgrass.trainer.girl`, as soon as either changes.
4. **Show another sheet for a scene**, then go back:

   ```gdscript
   Wildgrass.player_look.show_graphic(load("res://graphics/characters/ghost.png"))
   # … the scene …
   Wildgrass.player_look.set_look(Wildgrass.player_look.look)
   ```

   `show_graphic(null)` shows nothing at all. An event does the same with the command `WgEventPlayerGraphic` ([Event commands](Event-commands)).
5. **Hold a state for a scene**, a climb up a rocky wall for instance, then let it go:

   ```gdscript
   Wildgrass.player_look.hold(&"climb_up", 15.0)  # its sheet, its steps at 15 cells a second
   # … the climb's steps …
   Wildgrass.player_look.release()
   ```

   The look needs a sheet for that state (`climb_up` in `boy` and `girl`); without one it shows the `walk` sheet.

   A pose plays its drawings and lets go once they end, as the player fishing:

   ```gdscript
   Wildgrass.player_look.hold(&"fish")
   Wildgrass.player_look.play([0, 1, 2, 3], 6, true)  # a drawing each 6 ticks, the last kept
   # … the bite …
   Wildgrass.player_look.play([3, 2, 1, 0, 0], 6)
   Wildgrass.player_look.release(true, func() -> void: print("back on its feet"))
   ```

## The look in code

| Call or field | Does |
|---|---|
| `set_look(look)` | shows `look` from now (null: the scene's own sheet); a sheet a scene set goes |
| `show_graphic(sheet)` | shows `sheet` (null: nothing) until a look is set or, with a look, the state changes |
| `hold(state, pace)` | shows `state` over every other until `release()`; `pace` above 0: the player's steps at it, over its ride's |
| `release(after_sheet, then)` | lets the held state go, then calls `then`; `after_sheet`: once the drawings playing end. A `hold()` meanwhile, a new game or a load calls it off, `then` never called |
| `play(columns, ticks, hold_last)` | plays those drawings of the held state's sheet, `ticks` of 60 a second each; `hold_last`: the last kept while the player stands. Nothing without a held state and a sheet for it |
| `look`, `graphic`, `graphic_set`, `held` | the look; the sheet set and whether one is; the state held, empty for none |
| `set_transparent(on)`, `transparent` | the player not drawn (`on`), still there and walking; saved. An event's `WgEventPlayerTransparent` does it |
| `apply()` | shows now the sheet it should |
| `WgPlayerLook.sheet(girl, state)` | the sheet of a state; a `_stop` state with none, its ride's; else the `walk` one |
| `WgPlayerLook.own_sheet(girl, state)` | the sheet of a state, or null |
| `card_picture()` | the trainer card's picture of the trainer played, or null |

To show a pose's sheet while a character animates, pass it as the `sheet` option of `animate_sheet()` ([Make an NPC move](Make-an-NPC-move)): the look waits until the pose ends.

A saved game's card shows the player's walking sheet (the `save_summary` hook, `character`): see [Save the game](Save-the-game). The trainer card shows the look's `card` picture (`Wildgrass.player_look.card_picture()`, null without one): see [Show the trainer card](Show-the-trainer-card).

## See also

- [Set up the introduction](Set-up-the-introduction): choosing to play a boy or a girl.
- [Add an NPC](Add-an-NPC): `WgCharacterSprite` and its sheet.
- [Studio: write scripts by hand](Studio-Write-scripts-by-hand): in a Studio project, `$game_player.set_appearance_set` makes the look, its card picture too.
