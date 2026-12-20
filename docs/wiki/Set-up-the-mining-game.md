This page covers the mining game: a wall of earth hiding items, dug with a pickaxe, a mace and the dynamite before it collapses, its record kept with the game.

> **Example:** in a cave, a bulging wall asks "Try digging into it?". The player has the Explorer Kit and says yes: a Fire Stone and a Heart Scale ping inside; the pickaxe bares them both before the wall gives, and they go to the bag.

## Principle

`Wildgrass.mining` (a `WgMiningService`) plays a game: `await Wildgrass.mining.play(wanted, music)` remembers the map's music, fades it in 0.2 s, opens the screen `mining` (a `WgMiningScreen`), and brings the music back once it closes.

- **The wall** (a `WgMiningGrid`) is 16 × 13 cells of 0 to 6 layers of earth, laid in patches of 6, 4 and 2 layers (4, 3 and 6 in the hard mode). It hides 2 to 5 items and 4 to 7 irons (each a `WgMiningPiece`), laid largest first, turned at random.
- **`wanted`**: nothing, items drawn by their chance; a number, that many (held between 2 and 5); a list of item ids, those (the first five; an id the config does not know is left out).
- **A blow** takes layers off the cell under the cursor and its four neighbours, and costs the wall points: the pickaxe 2 and 1, for 1 point; the mace 2 and 2, for 2; the dynamite 6 and 4, for 8. A bare cell hit costs all the same. At 61 points the wall collapses.
- **The keys:** the arrows move the cursor (from the middle, held at the edges, never repeating), confirm hits, the view key (`ui_focus_next`) takes the next tool. The mouse does the same: hovering a cell puts the cursor there, a click hits it, a click on a tool's name or button takes that tool, with its sound even if held. There is no cancel: a game ends when every item is dug out, or the wall collapses. Either way, each item dug out is said and goes to the bag.
- **The first game** explains the Explorer Kit, a second after the ping; the dynamite is a tool only once `dynamite_unlocked` is on.
- **The record** is saved with the game (part `mining`): `first_time`, `dynamite_unlocked`, `hard_mode`, `launched`, `won`, `lost`, `items_dug`, and `hits`, the blows of each tool.

## Where things go

| What | Where | Format |
|---|---|---|
| The wall, its items and irons, the tools | `res://config/mining.json` or `.tres` | `WgMiningConfig` |
| The music and sounds | the `audio` config | roles below |
| The words | your translations | keys `wg.mining.*` |

## Steps

1. **Offer a game.** In a wall's event script, check the item that lets the player dig, then play:

   ```gdscript
   if not Wildgrass.bag.has(&"explorer_kit"):
   	await say("The wall is bulging slightly.")
   elif await ask("The wall is bulging slightly. Try digging into it?", ["Yes", "No"]) == 0:
   	await Wildgrass.mining.play([&"fire_stone", &"heart_scale"])
   ```

   `play()` returns once the game is over and the map's music is back. Read `Wildgrass.mining.won` before and after to know how it ended.
2. **Give it its sounds.** Add these roles to the `audio` config (see [Play music and sounds](Play-music-and-sounds)):

   | Role | Kind | When |
   |---|---|---|
   | `mining` | music | the game's music, unless `play()` names another |
   | `mining_ping` | effect | the game opens |
   | `mining_pickaxe`, `mining_mace`, `mining_dynamite` | effect | a blow of that tool |
   | `mining_iron` | effect | a blow on an iron already bare |
   | `mining_reveal` | effect | 0.10 s after a blow baring an item under the cursor |
   | `mining_dug` | effect | 0.07 s after, an item dug out |
   | `mining_win`, `mining_fall` | effect | every item dug out; the wall collapsed |
   | `mining_tool` | effect | another tool taken |

3. **Change the wall** if you wish, in `res://config/mining.json`: `width`, `height`, `least_items`, `most_items`, `least_irons`, `most_irons`, `layers`, `hard_layers`, `wall` (the points it takes), `tools` (each `cost`, `center`, `side`, and `locked` for one given only with `dynamite_unlocked`), and `items` and `irons`, by id:

   ```json
   {
       "items": {
           "fire_stone": {"chance": 1, "layout": ["xxx", "xxx", "xxx"], "turns": 0},
           "heart_scale": {"chance": 20, "layout": ["xo", "xx"], "turns": 0, "repeats": true}
       }
   }
   ```

   `layout` draws the piece's cells (`x`) row by row; `turns` is how many quarter turns it may take; `repeats` lets it be drawn twice. The engine's items and irons are the reference's 52 and 7.
4. **Set the modes** from a script: `Wildgrass.mining.hard_mode = true` lays harder earth; `Wildgrass.mining.dynamite_unlocked = true` gives the dynamite.

## Its look

The engine's own screen draws the wall in shades by layers, a bare item blue and a bare iron grey, the wall's give as a bar, the tools' names (`wg.mining.pickaxe`…) and the cursor's frame. To draw your own, replace the screen `mining` (see [Replace a screen](Replace-a-screen)) with a scene whose script extends `WgMiningScreen` and overrides its hooks: `_opening()`, `_show_wall()`, `_show_cursor()`, `_show_tool(changed)`, `_show_hit(blow)` (awaited: the keys wait for it), `_show_fall()`, and `_tool_rect(index)`, where a click finds tool `index`'s button.

## In a Studio project

A script's `mining_game(wanted, music, {"delete_after": false})` does what the reference does: without the Explorer Kit, the wall's words (a rock's when the event's name holds `miningrock`); with it, the question, the game, and the event erased for good unless `delete_after` is false. `mining` reads and sets the record by Studio's names (see [Write scripts by hand](Studio-Write-scripts-by-hand)). The import gives the roles above the reference's own files, and file 9005's lines become the `wg.mining.*` words. Studio's look draws the game as the reference: the screen `mining` set to `studio_mining_screen`, its pictures the `mining_game` folder's, copied by the import (see [Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)).
