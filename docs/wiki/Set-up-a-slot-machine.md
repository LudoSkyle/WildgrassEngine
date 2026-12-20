This page covers the slot machine: three reels of seven symbols, a bet of 1 to 3 coins, and rows that pay.

> **Example:** in the Game Corner, the player sits at a machine with 30 coins in their coin case. They bet 3, spin, stop each reel in turn, and three sevens on a diagonal pay 300 coins.

## Principle

The screen `slot_machine` (a `WgSlotMachineScreen`) plays the machine, as the reference's casino. Open it with `coins`, the story value holding the player's coins; it pays the bets from that value and adds the wins to it, then closes when the player leaves or has no coin left.

- **The reels:** each is the seven symbols in an order drawn as the machine opens, and keeps it. They turn `speed` pixels a frame (2 by default); a reel stopped goes on down to its next symbol.
- **The keys:** up and down set the bet, 1 to 3, round; confirm pays it and spins the reels; left, up and right then stop the first, second and third reel. Cancel, the quit button or the mouse's right button leaves while no reel turns; the wheel does nothing. A bet the coins cannot pay sounds the buzzer.
- **The rows played:** a bet of 1 plays the middle row, 2 the three rows, 3 the two diagonals too. The machine pays the best of them: a full row first, then a free spin, then the best of the other rows.
- **The wins**, symbols counted from 0:

  | Row | Pays |
  |---|---|
  | three of symbol 1 | 3 |
  | three of symbol 2, or of symbol 6 (the sevens) | 300 |
  | three of symbol 3 | 12 |
  | three of symbol 4 | 6 |
  | three of symbol 0 | the reels spin again for free, unless another full row pays |
  | three cherries (symbol 5) | nothing |
  | otherwise, one cherry | 2 |
  | otherwise, two cherries | 4 |
  | otherwise, two of one seven and one of the other | 90 |

  These are the scene's exports (`full_pays`, `replay_symbol`, `cherry`, `one_cherry_pays`, `two_cherries_pay`, `sevens`, `mixed_sevens_pay`, `most_bet`): change them on your own scene.
- **The numbers:** the coins and, beside them, the bet roll to their new values 3 a frame. Once the last reel stops, the win shows there and rolls back to the bet while the coins roll up; a new bet waits until both are still.

## Where things go

| What | Where | Format |
|---|---|---|
| The coins | a story value | a number |
| The sounds | the `audio` config | the engine's roles `cursor`, `confirm`, `buzzer`, `cancel` |
| The quit button's words | the key `wg.slot_machine.quit` | a text |

## Steps

1. **Give the player coins** in a story value, here `coins`.
2. **Open the machine** from an event's script and wait until it closes:

   ```gdscript
   if value(&"coins") > 0:
   	var screen := Wildgrass.screens.open(&"slot_machine", {"coins": &"coins", "speed": 3})
   	await screen.closed
   ```

   Opened without a coin, it closes at once. Pass `random`, a `RandomNumberGenerator`, to shuffle the reels as you wish (a new one by default).

## Its look

The engine's own screen draws, in Godot's theme, each reel's three symbols seen as numbers 1 to 7, the middle row framed, the coins and the bet below, and a button with the quit text. To draw your own, replace the screen `slot_machine` (see [Replace a screen](Replace-a-screen)) with a scene whose script extends `WgSlotMachineScreen` and overrides `_show_reels()`, reading `turns` and `symbol(reel, row)`, `_show_numbers()`, reading `coins_shown` and `number_shown`, and `_build_quit()`, its button calling `click_quit()`.

## In a Studio project

A script's `casino(&"slotmachine", speed)` does what the reference does: nothing while the coin case, variable 41, is empty; else the machine on it (see [Write scripts by hand](Studio-Write-scripts-by-hand)). The import copies the `casino` pictures of `graphics/interface/`. Studio's look draws the machine as the reference: the screen `slot_machine` set to `studio_slot_machine_screen` (see [Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)).
