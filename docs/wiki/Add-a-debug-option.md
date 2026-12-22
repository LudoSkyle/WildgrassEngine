This page covers the debug tools: the pause menu's Debug entry, the engine's tools, adding your own tools and pages, and the `debug` config.

> **Example:** while building the lighthouse quest, the game's maker adds a *Lighthouse* page to the debug tools, with a line per step of the quest, and a *Give the rod* tool; in the release build, none of it shows.

## Principle

`Wildgrass.debug` (a `WgDebugService`) keeps the tools, in **pages**. The pause menu's **Debug** entry opens them, in debug builds only by default. The first page has two lines:

- **Engine**: the engine's tools, which work in every game;
- **Game**: your tools, the page they go to by default; hidden while you have none (Debug then opens the Engine page at once).

A tool is an **id**, a **label**, and an **action** (a callable, awaited):

- the action returns **true to keep the page open** (a setting cycled in place, its label read again);
- it returns **`WgDebugService.BACK` to go up a page**, to the line it was opened from (a choice made on a page of choices);
- it returns **false to close the tools and the pause menu**: what it asked with `Wildgrass.debug.then()` (a message, a warp) then runs over the game.

A page lists its tools, then *Back*. Up and down move round, left and right ten lines at a time, confirm runs a line, cancel goes back a page.

What a tool forces outside the game's state (the hour, the speed, walls, encounters) lasts until changed or the game quits, and is never saved. What it changes in the game's state (the bag, the Pokédex, quests, the followers, the weather on) is saved with it.

## Where things go

| What | Where | Format |
|---|---|---|
| Your tools | a script of yours (your first scene, an autoload) | `Wildgrass.debug.add_tool()`, `add_page()` |
| When Debug shows, the tools' cycles | `res://config/debug.json` or `.tres` | `WgDebugConfig` |
| The engine's tools' words | your translations | keys `wg.debug.*`, `wg.menu.debug` |

## Steps

1. **Add a tool** to the Game page:

   ```gdscript
   func _ready() -> void:
   	Wildgrass.debug.add_tool(&"rod", "Give the rod", _give_rod)


   func _give_rod() -> bool:
   	Wildgrass.bag.add(&"old_rod")
   	Wildgrass.debug.then(func() -> void: await Wildgrass.dialogue.say("Got the rod."))
   	return false
   ```

2. **Add a tool whose label changes** (a setting cycled in place): give a callable as the label, and return true.

   ```gdscript
   var _lap := 1


   func _lap_label() -> String:
   	return "Lap: %d" % _lap


   func _next_lap() -> bool:
   	_lap = _lap % 3 + 1
   	return true
   ```

   ```gdscript
   Wildgrass.debug.add_tool(&"lap", _lap_label, _next_lap)
   ```

3. **Add a page** whose lines are made each time it opens:

   ```gdscript
   func _ready() -> void:
   	Wildgrass.debug.add_page(&"lighthouse", "Lighthouse", {"lines": _lighthouse_lines})


   func _lighthouse_lines() -> Array:
   	return [
   		{"label": "Before the storm", "action": _set_step.bind(1)},
   		{"label": "Lamp repaired", "action": _set_step.bind(2)},
   	]


   func _set_step(step: int) -> bool:
   	Wildgrass.story.set_value(&"lighthouse_step", step)
   	return false
   ```

   A line may also hold `"lines"` (a callable) instead of `"action"`: it opens a page of those lines.
4. **Place or hide it** with the options of `add_tool()` and `add_page()`: `page` (`&"game"` by default; `&"engine"`, or a page of yours), `before` (a tool of that page; empty: at the end), `shown` (a callable: false hides the line).

   ```gdscript
   Wildgrass.debug.add_tool(&"boss", "Skip the boss", _skip_boss, {"shown": _boss_here, "before": &"rod"})
   ```

5. **Remove an engine tool** you do not want: `Wildgrass.debug.remove_tool(&"speed")`.
6. **Open the tools from a key of yours** (anywhere, the pause menu shut): `Wildgrass.debug.open()`.

## The engine's tools

On the **Engine** page (`&"engine"`), in this order:

| Id | Line | Does |
|---|---|---|
| `fill_bag` | Fill the bag | adds every item but those of pockets that `reveal` (key items): 3 of the first, 4 of the next…, up to the bag's `max_count` |
| `quests` | Quests | a page: a line per quest; each opens *Start over*, *Next objective*, *Finish*; then the map reloads. Hidden with no quest |
| `hour` | Hour | cycles the config's `hours`, then the real hour again (`Wildgrass.daytime.forced_hour`) |
| `weather` | Weather | the next weather (`Wildgrass.weather.cycle()`); says the map's own when it has one |
| `species` | Species | the species view (below); hidden with no species |
| `fill_pokedex` | Fill the Pokédex | in the Pokédex shown: one species in three caught, the next seen, the next left as it was |
| `speed` | Speed | cycles the config's `speeds`: the player's steps that many times faster, its followers keeping up |
| `empty_bag` | Empty the bag | takes everything out |
| `empty_pokedex` | Empty the Pokédex | forgets every species seen |
| `warp` | Warp | a page: *To a cell* (a map, then its column and its row, counted from 0 from its top left corner, asked over the tools), then a line per map of the maps folder; warps to its first spawn point |
| `reload` | Reload the map | the map built again, its characters back where they start; hidden with no map |
| `walls` | Through walls | the player walks through tiles and characters; doors and triggers still work |
| `encounters` | Encounters | cycles chance, always, never (`Wildgrass.encounters.forced`) |
| `followers` | Followers | on or off (`Wildgrass.followers.enabled`) |
| `save_here` | Save here | writes the game in its slot, even where saving is off; hidden with no map |
| `story_state` | Flags and values | a page: each flag, on or off (choose it to turn it over; one turned off stays listed), then each value (a whole number is asked again once the tools close, 0 to 99999) |
| `test_battle` | Test a battle | a page: *Choose the foes* (below), then *A wild Pokémon here* (one of the player's ground, as Sweet Scent draws it), then a line per trainer; the battle starts once the tools close |
| `heal_party` | Heal the party | every Pokémon of the party healed: HP, PP, status |
| `give_pokemon` | Give a Pokémon | a page: a line per species; one given at the config's `give_level`, to the party, else to the PC. Hidden with no species |
| `edit_pokemon` | Edit a Pokémon | a page: a line per Pokémon of the party, then per box holding some; each opens what may be changed in it (below). Hidden with no Pokémon |
| `give_items` | Give items | a page: a line per pocket, each a page of its items with how many the bag holds; one chosen, the number it then holds is asked, from 0 to the bag's `max_count` (1 for an item kept once). Hidden with no item |
| `money` | Money | a page: $1,000, $10,000 or $100,000 more, the bag's `max_money`, none, or an amount asked |
| `badges` | Badges | a page: each badge of the `trainer` config, on or off; choose it to give it or take it back. Hidden with none |

**Choose the foes** starts a wild battle against one foe or two (a double), each of the species and the level you choose; lost, the player is not sent back.

**In a battle**, a key each ends it: *F4* won, *F5* lost, *F6* fled, *F7* the first foe caught, even with two standing (the buzzer in a trainer's battle, where balls are forbidden, for a species no ball catches, or with no room for it). Pressed while a turn plays, it acts at the next choice. Won so, a trainer gives its money but no Pokémon gains experience. They work only while the Debug entry shows.

**Edit a Pokémon** changes one thing at a time, and the change is the game's, saved with it: species, form (when it has several), level (up to the level limit), IVs (0 to 31), EVs (within the `pokemon` config's `max_ev` and `max_ev_total`), nature, ability (its form's first, then every other), each move, the item held (the bag is untouched), shiny or not. A new species keeps the level, the HP lost, the moves and the nickname; its ability and gender become ones it has. Its experience follows its level.

Hold the config's `walk_through_key` (*Ctrl* by default) while walking: the player goes through tiles and characters, bumps into nothing, and meets no wild Pokémon; events stepped on still start. It works only while the Debug entry shows.

`Wildgrass.debug_tools` (a `WgDebugToolsService`) holds them: a game may call them too (`Wildgrass.debug_tools.fill_bag()`, `warp_to(&"town")`, `warp_to_cell(&"town", Vector2i(12, 8))`, `through_walls`, `speed`; the tools from *Flags and values* to *Give a Pokémon* through `Wildgrass.debug_tools.play`: `heal()`, `give(&"pichu")`, `trainer_battle(&"joey")`, `is_held()`; a Pokémon changed through `Wildgrass.debug_tools.editor`: `set_species(pokemon, &"pichu")`, `set_level()`, `set_nature()`, `set_ability()`, `set_move()`, `set_item()`, `toggle_shiny()`; items, money and badges through `Wildgrass.debug_tools.gifts`: `set_count(&"potion", 20)`, `set_money(5000)`, `toggle_badge(&"badge_1")`; battles through `Wildgrass.debug_tools.fights`: `end_battle(&"won")`, `set_foe(0, &"pichu")`, `start()`).

## The debug config

`WgDebugConfig`:

| Field | Default | Meaning |
|---|---|---|
| `enabled` | `"auto"` | `"auto"`: the Debug entry in debug builds only; `true`, `false` |
| `hours` | `[["dawn", 6.5], ["day", 12.0], ["dusk", 19.0], ["night", 23.0]]` | the hours the Hour tool forces, each `[moment, hour]` |
| `speeds` | `[1.0, 2.0, 4.0]` | the speeds the Speed tool cycles, above 0, 4 at most |
| `walk_through_key` | `"Ctrl"` | the physical key held to walk through walls, as Godot names keys (`"Shift"`, `"F2"`) |
| `win_key`, `lose_key`, `flee_key`, `catch_key` | `"F4"`, `"F5"`, `"F6"`, `"F7"` | the physical keys that end a battle at once |
| `give_level` | `50` | the level of a Pokémon *Give a Pokémon* gives, 1 to 100 |

```json
{ "enabled": true, "speeds": [1.0, 3.0] }
```

## The screens

Each is replaceable as any screen (see [Replace a screen](Replace-a-screen)): a replacement for `debug` extends `WgDebugScreen`, and sets its `closed_by_tool`.

- `debug` (`WgDebugScreen`): a page at a time, its lines then *Back*, against the top left corner, scrolling with the cursor. Its nodes: `title` (`Panel/Margin/Column/Title`), `scroll`, `list`. `closed_by_tool` is true once a tool closed it. To draw the lines your own way, override `_draw_lines()`: make a control per line of `_shown` into `_buttons` (buttons or labels), then `_show_cursor()` to place your cursor. Studio's look has its own: `studio/look/studio_debug_screen.tscn` (see [Draw screens as Studio](Studio-Draw-screens-as-Studio)).
- `species_view` (`WgSpeciesViewScreen`), from *Species*: every species by national number. On the left the list (`lines_shown`, 12 at a time), a star by a species with something missing; on the right its card: icon, front picture, its `character` sheet turning (at `sheet_scale`, 2), number, types, height, weight, and its name and description in each language of the `language` config's `choosable`, what is missing in red. Up and down: one species; left and right: ten; cancel closes.

## The tools in code

| Call | Does |
|---|---|
| `add_tool(id, label, action, options = {})` | adds a tool; an id added again replaces it |
| `add_page(id, label, options = {})` | adds a page, and its line; options as a tool's, plus `lines` |
| `remove_tool(id)`, `has_tool(id)` | take a tool or page away; whether it is there |
| `then(callable)` | runs once the tools are closed |
| `open()` | opens the tools alone, unless they are open |
| `is_enabled()` | whether the Debug entry shows |
| `lines(page)`, `first_page()`, `title_of(page)`, `label_of(line, texts)` | what a page shows, for a screen of yours |

## Check it

Play from the editor (*F5*, a debug build), open the pause menu, then *Debug → Game*: your tools are there. An exported release build has no *Debug* entry while `enabled` is `"auto"`.

## See also

- [Add a menu entry](Add-a-menu-entry): the pause menu the Debug entry is in.
- [Set up a quest](Set-up-a-quest): the Quests page.
- [Add a Pokémon](Add-a-Pokemon): the data the species view checks.
- [Read the log](Read-the-log): the other tool for finding what is wrong.
