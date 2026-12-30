This page covers hooks: adding your code at the engine's extension points, every hook the engine runs, its arguments, and what your handler returns.

> **Example:** a game writes the player's stars on every save card, keeps the broken bridge closed until the flag `bridge_fixed` is set, and gives each new game 3000 money.

## Principle

A hook is a named point where the engine calls every handler added to it. `Wildgrass.hooks` (a `WgHooksService`) keeps them.

- **Run hooks** say something happened: the handler gets the arguments and returns nothing.
- **Filter hooks** pass a value through each handler in turn: a handler gets the value first, then the arguments, and **returns the value**, changed or not. Always return it, even when your handler has nothing to say.
- A handler has a name. Adding one under a name already there **replaces** it, in its place. The engine's own handlers are named `wildgrass_…`: adding yours under that name replaces the engine's.
- Handlers run by `priority`, lowest first (0 by default), then in the order they were added.
- **A hook does not wait.** A handler that awaits is not waited for: start a long task (a message, a screen) from a signal or an event instead.
- A handler whose object was freed is dropped.

## Where things go

| What | Where | Format |
|---|---|---|
| Your handlers | any script: your main scene, an autoload of yours | methods, added with `Wildgrass.hooks.add()` |

## Steps

1. **Add the handlers early.** In the `_ready()` of your main scene or of an autoload of yours: they run before the engine starts, so `engine_ready` reaches them. List your autoload after `Wildgrass` in *Project Settings → Globals → Autoload*: its `_ready()` then finds the engine's options and keys in place.

   ```gdscript
   func _ready() -> void:
   	Wildgrass.hooks.add(&"save_summary", &"my_game_stars", _add_stars)
   	Wildgrass.hooks.add(&"can_step", &"my_game_bridge", _bridge)
   	Wildgrass.hooks.add(&"new_game", &"my_game_money", _starting_money)
   ```

2. **Write a filter handler.** It takes the value, then the hook's arguments, and returns the value:

   ```gdscript
   func _add_stars(summary: Dictionary, _slot: int) -> Dictionary:
   	summary["stars"] = Wildgrass.story.value(&"stars")
   	return summary


   func _bridge(allowed: bool, cell: Vector2i, direction: Vector2i, _level: int, _walker: Node) -> bool:
   	if cell + direction == Vector2i(12, 4) and not Wildgrass.story.has(&"bridge_fixed"):
   		return false
   	return allowed
   ```

3. **Write a run handler.** It takes the arguments, returns nothing:

   ```gdscript
   func _starting_money(_slot: int) -> void:
   	Wildgrass.bag.add_money(3000)
   ```

4. **Order it** if needed: `Wildgrass.hooks.add(&"can_step", &"my_game_bridge", _bridge, 10)` runs after the handlers of priority 0.

## Run hooks

| Hook | Arguments | When |
|---|---|---|
| `engine_ready` | none | once, when the engine has started: after every autoload and the main scene are ready. The title shows after it when the `title` config's `show_at_start` opens it, before it when your main scene's `_ready()` calls `Wildgrass.title.start()`: add a choice to the title before that call |
| `new_game` | `slot: int` | a new game: every part of the game reset, before the player reaches the first map |
| `game_loaded` | `slot: int` | a saved game is back, every part restored, the map shown |
| `map_built` | `map: WgMap`, `map_id: StringName` | a map's scene was made, before it enters the tree |
| `map_loaded` | `map: WgMap` | a map entered the tree: the current one, or a linked one shown beside it |
| `map_leaving` | `map: WgMap` | a map is about to be freed |
| `blacked_out` | `battle: WgBattle` | the player lost a battle it may not lose, its screen done, before it is sent back to its return point (see [Tune battles](Tune-battles)); null when poison on the map knocked the last Pokémon out (see [Make Pokémon grow](Make-Pokemon-grow)) |

## Filter hooks

| Hook | Value, then arguments | Return |
|---|---|---|
| `text_value` | `value: Variant`, `name: StringName` | the value of `{name}` in a text; null if none (see [Translate your game](Translate-your-game)) |
| `text_tokens` | `text: String` | the text, rewritten before its placeholders are read |
| `key_name` | `shown: String`, `action: String` | what `{key:action}` shows: a key's name, or a button's glyph |
| `message_text` | `text: String`, `options: Dictionary` | a message's text, translated and filled, before it shows (see [Show a message](Show-a-message)) |
| `story_term` | `value: Variant` (null), `term: String`, `node: Node` | true or false for a condition term of yours; the value unchanged for any other term (see [Set story flags](Set-story-flags)) |
| `save_summary` | `summary: Dictionary`, `slot: int` | the save card's summary, your fields added; JSON values only (see [Save the game](Save-the-game)) |
| `save_upgrade` | `parts: Dictionary`, `game_version: String` | a saved game's parts, upgraded from an older version of your game; anything but a dictionary refuses the load |
| `save_lost_map` | `map_id: StringName` (empty), `lost: String`, `state: Dictionary` | the id of a map to start on when the saved map `lost` no longer exists; empty refuses the load |
| `can_step` | `allowed: bool`, `cell: Vector2i`, `direction: Vector2i`, `level: int`, `walker: Node` | whether a walker may step from `cell` toward `direction` (see [Set up tiles](Set-up-tiles)) |
| `step_pace` | `pace: float`, `walker: WgWalker`, `direction: Vector2i`, `running: bool` | the step's pace, in cells per second |
| `hold_seconds` | `seconds: float`, `walker: WgWalker` | how long the player holds a direction before it steps; a shorter tap only turns |
| `can_run` | `can: bool`, `walker: WgWalker` | whether the player runs when the run key is held (or `auto_run`) |
| `walker_animation` | `state: String`, `walker: WgWalker` | the animation a walker shows: `idle`, `walk`, `run`, `jump`, `turn`, or one of yours |
| `path_cost` | `cost: int` (10), `cell: Vector2i`, `walker: Node` | what stepping on a cell costs a path search (see [Make an NPC move](Make-an-NPC-move)) |
| `interact` | `handled: bool`, `cell: Vector2i`, `walker: WgWalker` | after the player interacted with what it faces: return true if you handled it, so that handlers after yours leave it (the ride starts surfing there) |
| `bump` | `taken: bool`, `walker: WgWalker`, `direction: Vector2i` | the player's step was refused, once a push: return true to take it, a moment of yours instead of the bump (no sound, no `bumped`) (see [Surf and ride a bike](Surf-and-ride-a-bike)) |
| `map_move_usable` | `usable: bool`, `pokemon: WgPokemon`, `common_event: int` | whether a move used from the party may run its common event; false: "It won't have any effect.", the party screen stays (see [Surf and ride a bike](Surf-and-ride-a-bike)) |
| `followers_shown` | `shown: bool`, `map: WgMap` | whether the followers show on this map (see [Add a follower](Add-a-follower)) |
| `followers_placed` | `how: StringName`, `map: WgMap`, `why: StringName` | where the followers stand: `behind`, `kept` or `waiting`; `why` is `arrived` (after a warp) or `shown` (the line turned on again) (see [Add a follower](Add-a-follower)) |
| `command_player` | `player: WgWalker`, `event: WgEvent` | the character an event's command means by the player (-1): a route, a place, an animation on it; Studio's variable 21 names a follower |
| `slide_facing` | `facing: Vector2i`, `walker: WgWalker` | where a walker pushed by a current faces as it slides on (the current's way by default) |
| `slope_holds` | `holds: bool`, `walker: WgWalker`, `slope: Vector2i` | true holds a walker on a slope instead of sliding down it (the ride holds the player on the bike pressing up) (see [Surf and ride a bike](Surf-and-ride-a-bike)) |
| `step_taken` | `taken: bool`, `walker: WgWalker`, `direction: Vector2i` | the player's input is about to step `direction`: return true to take the step, nothing walked (the Acro Bike hops instead, or waits to) |
| `walker_facing` | `way: Vector2i`, `walker: WgWalker` | the way a walker faces as it turns, steps or jumps toward `way`; return another to keep it from turning so (the ride keeps the player on a rail facing along it) |
| `wild_encounter` | `pokemon: Dictionary` | the wild Pokémon about to appear, changed; `{}` cancels it (see [Add wild Pokémon](Add-wild-Pokemon)) |
| `roamer_move` | `map: StringName`, `roamer: WgRoamer`, `here: StringName` | the map a roaming Pokémon goes to, the player on `here`; the engine's `wildgrass_roaming` is the reference's rule (see [Make a Pokémon roam](Make-a-Pokemon-roam)) |
| `quest_match` | `matches: bool`, `objective: WgQuestObjective`, `target: Variant` | whether what was recorded counts toward the objective (see [Set up a quest](Set-up-a-quest)) |
| `battle_player_picture` | `picture: Texture2D`, `battle: WgBattle` | the player's picture from behind as a battle plays, the `battle` config's `player_picture` or null; another for a hero whose look changed (see [Tune battles](Tune-battles)) |
| `battle_experience` | `shares: Array`, `battle: WgBattle`, `foe: WgBattler` | who gains what from `foe`, knocked out or caught: `[receiver: WgBattler, amount: int, boosted: bool]` each (see [Tune battles](Tune-battles)) |
| `evolution_check` | `value: Variant` (null), `pokemon: WgPokemon`, `condition: Dictionary` | true or false for an evolution condition the engine does not know; the value unchanged otherwise (see [Make Pokémon grow](Make-Pokemon-grow)) |

## The engine's own handlers

Add yours under one of these names to replace the engine's. Each hook's are in the order they run.

| Hook | Handlers |
|---|---|
| `new_game` | `wildgrass_pc` (the items a new game's PC holds), `wildgrass_menu` (the pause menu may open again) |
| `game_loaded` | `wildgrass_menu` |
| `map_built` | `wildgrass_tiles`, `wildgrass_story`, `wildgrass_walkers`, `wildgrass_events` |
| `map_loaded` | `wildgrass_events` (where its events start), `wildgrass_ground_particles` (the grass under its walkers) |
| `map_leaving` | `wildgrass_tiles`, `wildgrass_followers` |
| `blacked_out` | `wildgrass_safari` (the visit over), `wildgrass_ride` (off the bike) |
| `text_value` | `wildgrass_story` (story values as `{name}`) |
| `story_term` | `wildgrass_daytime`, `wildgrass_maps`, `wildgrass_quests`, `wildgrass_bag`, `wildgrass_pc` (`stored:…`), `wildgrass_mystery_gifts` (`mystery_gift:…`), `wildgrass_trainer` (`badge:…`, `badges:…`), `wildgrass_walkers`, `wildgrass_ride`, `wildgrass_party` |
| `save_summary` | `wildgrass_clock` (play time), `wildgrass_map`, `wildgrass_pokedex`, `wildgrass_zone`, `wildgrass_trainer`, `wildgrass_party`, `wildgrass_look` |
| `can_step` | `wildgrass_walkers` (walkers do not walk into each other), `wildgrass_ride` (the water), `wildgrass_ride_rails` (the rails), `wildgrass_debug_walls` (priority 1000), `wildgrass_debug_held_walls` (priority 1001) |
| `step_pace` | `wildgrass_ride` (the ride's paces), `wildgrass_player_look` (priority 1), `wildgrass_debug_speed` (priority 1000) |
| `step_taken` | `wildgrass_doorways` (a door opening before the step onto it), `wildgrass_ride` (the Acro Bike hopping) |
| `interact`, `bump`, `map_move_usable` | `wildgrass_ride` (surfing and landing) |
| `hold_seconds`, `can_run`, `followers_shown`, `slide_facing`, `slope_holds`, `walker_facing` | `wildgrass_ride` (no running, the line hidden, the player turning on rapids, the bike held on a slope, the player facing along a rail) |
| `wild_encounter` | `wildgrass_debug_held_walls` (none while the debug tools' key is held) |
| `roamer_move` | `wildgrass_roaming` (the reference's rule, see [Make a Pokémon roam](Make-a-Pokemon-roam)) |

### The Studio module's handlers

The first two are there only in a Studio project read in place; the others also in a game made from one, whose script context is Studio's.

| Hook | Handlers |
|---|---|
| `text_tokens` | `wildgrass_studio` (Studio's codes in a text) |
| `battle_player_picture` | `wildgrass_studio` |
| `path_cost` | `wildgrass_studio_bindings` (what Studio's paths cost) |
| `interact` | `wildgrass_studio_dive` (priority -1: diving, Headbutt), `wildgrass_studio` (talking to the follower) |
| `command_player`, `followers_placed` | `wildgrass_studio_followers` (variable 21; switches 18 and 22) |
| `save_upgrade` | `wildgrass_studio_look` (the player's look in an older save) |

## The hooks in code

| Call | Does |
|---|---|
| `add(hook, name, callable, priority = 0)` | adds a handler, or replaces the one of that name |
| `remove(hook, name)` | takes it away; false if there was none |
| `has(hook, name)`, `names(hook)` | whether a handler is there; the handlers' names, in run order |
| `run(hook, args)` | calls every handler: your own run hooks |
| `filter(hook, value, args)` | passes `value` through every handler and returns it: your own filter hooks |

Signals tell; hooks let you change what happens. Each service also has signals (`Wildgrass.save.written`, `Wildgrass.title.game_started`…) for what only needs to be told.

## Check it

`Wildgrass.hooks.names(&"save_summary")` lists the handlers of a hook in the order they run: yours among the engine's. Log a line in a handler (`Wildgrass.log.info(&"my_game", "new game")`) and play: it shows in the Output panel when the hook runs (see [Read the log](Read-the-log)).

## See also

- [Configure the engine](Configure-the-engine): replace a whole service instead.
- [Save the game](Save-the-game): `save_summary` and `save_upgrade` at work.
- [Replace a screen](Replace-a-screen): change how a screen looks.
