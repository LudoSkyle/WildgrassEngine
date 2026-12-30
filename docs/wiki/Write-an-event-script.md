This page covers event scripts: GDScript lines an event's list runs, a condition written as an expression, a route step's script, every word a script can use, and how to add words of your own.

> **Example:** the old fisherman gives a Good Rod only if the player has caught three Magikarp; a few script lines check the count, give the rod and set the flag, where commands alone would need a dozen.

## Principle

What commands cannot say, a script says. A script is GDScript written in the Inspector, in three places:

| Where | Field | What |
|---|---|---|
| `WgEventScript`, a command | `source` | statements; the list waits until they end (`await` allowed) |
| `WgEventIf`, `kind` `SCRIPT` | `source` | one expression, `true` or `false`; a branch's may `await` (a screen, a question): the list waits for its answer |
| `WgMoveStep`, `kind` `CALL` | `call` | statements, run at once; the route does not wait |

- The engine wraps a script in a class extending the **script context**, `WgScriptContext` by default, and compiles it once. Its words (`say`, `flag`, `give_item`…) are that class's methods.
- **The scripts of one list share one context**: `memory` carries what one script leaves for the next.
- A script that does not compile is logged once with its map, event, page and command, and skipped; a condition that does not compile, or answers neither `true` nor `false`, is false.
- **A branch's condition may wait**, as the reference's interpreter waits for a condition opening a screen: `not await ask("Teach it?", ["Yes", "No"])` runs once, its list holding until it answers, then the branch is taken; the other lists go on. Its event erased, its map left or a game loaded meanwhile, nothing is branched. Anywhere else (a term of `ALL` or `ANY`) a condition that waits is false, logged.
- A map's scripts are compiled together while its screen is covered by the transition, so their first run holds no frame.
- Typing warnings (untyped variables, unsafe calls) never stop a script.

## Where things go

| What | Where | Format |
|---|---|---|
| A script | `WgEventScript.source`, `WgEventIf.source`, `WgMoveStep.call` | GDScript text |
| Your words | `res://scripts/game_script_context.gd` | a script extending `WgScriptContext` |
| Which context the project uses | project setting *wildgrass/events/script_context* | the path of that script; empty: `WgScriptContext` |

## Steps

1. **Add the command.** In the event's page, `commands`, *Add Element*, *New WgEventScript*.
2. **Write its lines** in `source`, one statement a line, as inside a function:

   ```gdscript
   if value(&"magikarp_caught") >= 3 and not flag(&"good_rod"):
       await say("You did it! Take this.")
       give_item(&"good_rod")
       set_flag(&"good_rod")
   else:
       await say("Catch three Magikarp first.")
   ```

3. **Or test a condition.** A `WgEventIf` with `kind` `SCRIPT`, `source`:

   ```gdscript
   has_item(&"old_rod") and player.cell.x > 10
   ```

4. **Play the map** and start the event. A script that does not compile logs its place on the `events` channel; Godot's error gives its line plus 3.

## The words

| Word | Does |
|---|---|
| `this` | the event running the list (a common event called by `WgEventCallCommon` keeps its caller's); null in a common event started by itself or by `start_common()`, or after a transfer to another map |
| `player` | the player (`Wildgrass.maps.traveller`) |
| `moving` | in a route step's script: the walker that moves; null in a list |
| `character(number)` | a character as commands name them: -1 the player, 0 this event, else an event of its map |
| `event_titled(title)` | the first event, by number, of its map whose `title` is `title`, erased or not; null if none |
| `memory` | a `Dictionary` kept for the whole list |
| `party`, `trainer` | `Wildgrass.party`, `Wildgrass.trainer` |
| `engine` | the `Wildgrass` autoload: every service, for what has no word |
| `flag(name)`, `set_flag(name, on := true)` | a story flag |
| `value(name)`, `set_value(name, value)` | a story value; unset reads 0 |
| `local(letter, event := 0, map := &"")`, `set_local(letter, on := true, event := 0, map := &"")` | a local switch of this event, or of event `event` of `map` |
| `say(text)` | a message; `await` it |
| `ask(question, choices) -> int` | a question; `await` it; the index of the choice taken |
| `next_message_asks(choices, answered, cancel := -1)` | the list's next `WgEventSay` asks `choices`; `answered` gets the index taken |
| `say_after(text, options := {})` | says `text` once the script ends, the list waiting until it is read; the script goes on meanwhile |
| `give_item(id, count := 1)` | gives an item as any gift (its jingle); false if the bag cannot take it |
| `take_item(id, count := 1)`, `has_item(id, at_least := 1)`, `item_count(id)` | the bag |
| `store_item(id, count := 1)`, `stored_count(id)` | puts an item in the PC, false if it cannot take it; how many it holds (see [Store items at the PC](Store-items-at-the-PC)) |
| `give_pokemon(species, level, options := {})` | makes a Pokémon (`options` as `Wildgrass.pokemon.make()`) into the party, else a box; false if it cannot |
| `sees_player(reach, side := 0, watcher = this, able_to_fight := false)` | the watcher sees the player within `reach` cells ahead, nothing between; `able_to_fight`: only a player with a Pokémon able to fight |
| `player_in_line(reach, direction, watcher = this)`, `player_in_rect(size, watcher = this)`, `player_in_circle(distance_squared, watcher = this)` | where the player stands from the watcher |
| `wait(seconds)` | waits that many seconds of game time; `await` it |
| `wait_after(seconds)` | the list waits that long once the script ends |
| `do_after(action)` | calls `action` once the script ends, after its messages, the list waiting until it returns (`await`ed): a battle a word prepares |
| `transfer(map, cell, facing := Vector2i.ZERO, level := -1)` | takes the player to `cell` of `map` (empty: this map), with a dissolve, to stand on `level` (`-1`: as it was where a deck of that level is, else the ground); `await` it |
| `erase(event = this)`, `erase_forever(event = this)` | removes an event until its map is built again, or for good |
| `start_common(number)` | runs a common event as soon as no list holds the player |
| `moves_ended(number := -2)` | waits here, in the middle of the script, until the routes and paths imposed have ended: every one (-2), or character `number`'s; `await` it. In a route step it does not wait |
| `wait_for_moves(number := -2)` | the list waits, once the script ends, until the routes and paths imposed have ended: every one (-2), or character `number`'s |
| `wait_for_sheet(number := 0)` | the list waits, once the script ends, until character `number`'s sheet animation ends (-2: every one's); in a route step, the walker moving waits for its own |
| `show_particle(number, particle, options := {})` | shows a particle over character `number` (see [Show an emotion](Show-an-emotion)) |
| `play_effect(name, volume := 1.0, pitch := 1.0)` | plays a sound effect |
| `show_graveyard()` | shows the Nuzlocke mode's graveyard (see [Tune battles](Tune-battles#the-nuzlocke-mode)); `await` it to wait until it closes |

```gdscript
memory["asked"] = true
next_message_asks(["Rock", "Paper"], func(index: int) -> void: set_value(&"hand", index))
Wildgrass.events.walk_path(character(4), player.cell + Vector2i.LEFT)
wait_for_moves(4)
```

A scene in one script, each line after the walk it needs:

```gdscript
Wildgrass.events.walk_path(character(4), player.cell + Vector2i.LEFT)
Wildgrass.events.walk_path(character(5), player.cell + Vector2i.RIGHT)
await moves_ended()
await say("We were looking for you!")
```

## Words of your own

1. Create `res://scripts/game_script_context.gd`:

   ```gdscript
   extends WgScriptContext


   ## True if the first Pokémon of the party is at least `level`.
   func leader_at_least(level: int) -> bool:
       return party != null and party.size() > 0 and party.at(0).level >= level


   func heal_party() -> void:
       party.heal()
       await say("Your Pokémon are fit again!")
   ```

2. Open *Project → Project Settings*, turn *Advanced Settings* on. In the field at the top, type `wildgrass/events/script_context`, choose the type *String*, click *Add*. Set its value to `res://scripts/game_script_context.gd`.
3. Use the words in any script: `await heal_party()`, or a `SCRIPT` condition `leader_at_least(30)`.

A path that does not name a script extending `WgScriptContext` is logged once, and `WgScriptContext` is used. A Studio project names the Studio layer's context there (see [Studio: write scripts by hand](Studio-Write-scripts-by-hand)); extend that one instead to keep its words.

## Check it

`Wildgrass.events.scripts.context_script()` returns the context the project uses. A script error is logged on the `events` channel with its place (see [Read the log](Read-the-log)).

## See also

- [Event commands](Event-commands): what lists say without scripts.
- [Add an event](Add-an-event): where lists live.
- [Make an NPC move](Make-an-NPC-move): routes and their `CALL` steps.
- [Set story flags](Set-story-flags): flags and values the words read.
