This page covers the engine's settings: the config files (JSON or `.tres`) and which one wins, the list of every config, the project settings under *wildgrass/*, the window, and the game clock.

> **Example:** a game drawn at 256 × 192 game pixels, three times larger on screen, keeps its maps in `res://world/maps/` and its own save rules in a subclass of the save service.

## Principle

A **config** is a set of fields the engine reads once, the first time a service asks for it. Each one has a name (`display`), a class (`WgDisplayConfig`, a `WgConfig`), and a file in the config folder. Its fields are the class's `@export` variables.

- **Only write what you change.** A field you leave out keeps its default.
- **What wins, field by field:** the class's defaults, then the values of the generation your game follows, if it names one (see [Choose a generation's rules](Choose-a-generation)), then what a source gives (a Studio project's files), then your own file.
- **Your file is a `.tres` or a `.json`**, never both: a `<name>.tres` hides the `<name>.json` beside it.
- A mistake (an unknown key, a wrong type, an impossible value) is logged on the `config` channel; the field keeps its value or goes back to its default.

**Project settings** under *wildgrass/* move folders, replace screens and replace services. They are read as the engine starts.

## Where things go

| What | Where | Format |
|---|---|---|
| A config | `res://config/<name>.json` | a JSON object: keys are the field names |
| The same config, edited in the Inspector | `res://config/<name>.tres` | a resource of the config's class |
| Folders, screens, services | *Project → Project Settings → General*, under *wildgrass/* | text settings, saved in `project.godot` |
| Your own config | `res://config/<name>.json` or `.tres` | your class extending `WgConfig` |

The config folder is the project setting *wildgrass/paths/config*.

## Steps

1. **Change a config as JSON.** Create `res://config/display.json`:

   ```json
   { "resolution": { "x": 256, "y": 192 }, "window_scale": 3 }
   ```

   JSON values: `true`/`false`, numbers, texts; a `Vector2i` or `Vector2` as `{"x": …, "y": …}`; a `Color` as `"#rrggbb"`; an enum by its name in snake case (`"debug"`); an array or object as a whole, which **replaces** the default array or object (it is not merged).
2. **Or change it in the Inspector.** In the FileSystem dock, right-click `res://config/`, *New Resource…*, choose `WgDisplayConfig`, save it as `display.tres`, and set its fields. A field left at its class default does not override what a source gave.
3. **Move a folder.** In *Project Settings → General*, the engine's plugin shows *wildgrass/paths/…* with their defaults (see the table below). Set *wildgrass/paths/maps* to `res://world/maps/`.
4. **Replace a service.** Write a script that extends the service's class and keeps its constructor's arguments:

   ```gdscript
   # res://game/my_save.gd
   extends WgSaveService


   func write(game_slot := 0) -> bool:
   	Wildgrass.log.info(&"my_game", "saving")
   	return super.write(game_slot)
   ```

   In *Project Settings → General*, type `wildgrass/services/save` in the *Add* field, type *String*, click *Add*, and set it to `res://game/my_save.gd`. `Wildgrass.save` is then your class. A script that does not extend the service is refused, logged, and the engine's kept. Assigning `Wildgrass.save = …` while the game runs is refused.
5. **Add a config of your own.**

   ```gdscript
   # res://game/challenge_config.gd
   class_name ChallengeConfig
   extends WgConfig

   @export var hard_mode := false
   @export var max_badges := 8
   ```

   Register it once, before reading it (in an `engine_ready` hook, see [Hook into the engine](Hook-into-the-engine)), then read it anywhere:

   ```gdscript
   Wildgrass.config.register(&"challenge", ChallengeConfig, "challenge")
   var challenge := Wildgrass.config.get_config(&"challenge") as ChallengeConfig
   ```

   `res://config/challenge.json` then sets it. Take a name the engine does not use (the list below). Registering a subclass of an engine config under the engine's name (`&"save"`) adds fields to it; a script that does not extend the registered class is refused.

The project settings end up in `project.godot`:

```
[wildgrass]

paths/maps="res://world/maps/"
services/save="res://game/my_save.gd"
screens/title="res://screens/title_screen.tscn"
```

## Every config

| Name | Class | Page |
|---|---|---|
| `display` | `WgDisplayConfig` | below |
| `log` | `WgLogConfig` | [Read the log](Read-the-log) |
| `language` | `WgLanguageConfig` | [Translate your game](Translate-your-game) |
| `title` | `WgTitleConfig` | [Set up the title screen](Set-up-the-title-screen) |
| `credits` | `WgCreditsConfig` | [Set up the title screen](Set-up-the-title-screen#the-credits-config) |
| `save` | `WgSaveConfig` | [Save the game](Save-the-game) |
| `menu` | `WgMenuConfig` | [Add a menu entry](Add-a-menu-entry) |
| `trainer` | `WgTrainerConfig` | [Give badges](Give-badges), [Show the trainer card](Show-the-trainer-card) |
| `options` | `WgOptionsConfig` | [Add an option](Add-an-option) |
| `controls` | `WgControlsConfig` | [Change the controls](Change-the-controls) |
| `debug` | `WgDebugConfig` | [Add a debug option](Add-a-debug-option) |
| `map` | `WgMapConfig` | [Add a map](Add-a-map) |
| `movement` | `WgMovementConfig` | [Make the player walk](Make-the-player-walk), [Change the controls](Change-the-controls) |
| `dialogue` | `WgDialogueConfig` | [Show a message](Show-a-message), [Change the controls](Change-the-controls) |
| `quest_banner` | `WgQuestBannerConfig` | [Set up a quest](Set-up-a-quest) |
| `bag` | `WgBagConfig` | [Set up the bag](Set-up-the-bag) |
| `shops` | `WgShopsConfig` | [Open a shop](Open-a-shop) |
| `berries` | `WgBerriesConfig` | [Plant berries](Plant-berries) |
| `mining` | `WgMiningConfig` | [Set up the mining game](Set-up-the-mining-game) |
| `audio` | `WgAudioConfig` | [Play music and sounds](Play-music-and-sounds) |
| `daytime` | `WgDaytimeConfig` | [Set up day and night](Set-up-day-and-night) |
| `weather` | `WgWeatherConfig` | [Add weather](Add-weather) |
| `reflections` | `WgReflectionsConfig` | [Add life to a map](Add-life-to-a-map) |
| `particles` | `WgParticlesConfig` | [Show an emotion](Show-an-emotion) |
| `lights` | `WgLightsConfig` | [Light a dark map](Light-a-dark-map) |
| `overlays` | `WgOverlaysConfig` | [Put an overlay on the map](Put-an-overlay-on-the-map) |
| `ride` | `WgRideConfig` | [Surf and ride a bike](Surf-and-ride-a-bike) |
| `pokemon` | `WgPokemonConfig` | [Make Pokémon grow](Make-Pokemon-grow) |
| `party` | `WgPartyConfig` | [Give the player a Pokémon](Give-the-player-a-Pokemon) |
| `boxes` | `WgBoxesConfig` | [Store Pokémon in boxes](Store-Pokemon-in-boxes) |
| `pc` | `WgPcConfig` | [Store items at the PC](Store-items-at-the-PC) |
| `mystery_gifts` | `WgMysteryGiftsConfig` | [Give mystery gifts](Give-mystery-gifts) |
| `summary` | `WgSummaryConfig` | [Show the party and summary](Show-the-party-and-summary) |
| `pokedex` | `WgPokedexConfig` | [Set up the Pokédex](Set-up-the-Pokedex) |
| `encounters` | `WgEncountersConfig` | [Add wild Pokémon](Add-wild-Pokemon) |
| `rules` | `WgRulesConfig` | [Choose a generation's rules](Choose-a-generation) |
| `battle` | `WgBattleConfig` | [Tune battles](Tune-battles) |
| `battle_animations` | `WgBattleAnimationsConfig` | [Animate moves in battle](Animate-moves-in-battle) |
| `nuzlocke` | `WgNuzlockeConfig` | [Tune battles](Tune-battles#the-nuzlocke-mode) |
| `safari` | `WgSafariConfig` | [Tune battles](Tune-battles#the-safari-config) |
| `studio` | `WgStudioConfig` | [Studio: import a project](Studio-Import-a-project) |
| `look` | `WgStudioLookConfig` | [Studio: draw screens as Studio](Studio-Draw-screens-as-Studio) |

The last two exist only with the Studio module. A Studio project gets most configs from its own files; your file still wins field by field (see [Studio: import a project](Studio-Import-a-project)).

## Every project setting

| Setting | Holds | Page |
|---|---|---|
| *wildgrass/paths/&lt;kind&gt;* | the folder of a kind of file (table below) | this page |
| *wildgrass/services/&lt;name&gt;* | a script replacing service `Wildgrass.<name>` | this page |
| *wildgrass/screens/&lt;id&gt;* | a scene replacing screen `<id>` | [Replace a screen](Replace-a-screen) |
| *wildgrass/events/script_context* | the class event scripts run in | [Write an event script](Write-an-event-script) |
| *wildgrass/followers/pokemon_scene* | the scene of the Pokémon that follows | [Add a follower](Add-a-follower) |
| *wildgrass/studio/enabled* | `auto`, `on`, `off` | [Studio: import a project](Studio-Import-a-project) |
| *wildgrass/studio/battle_scripts* | the folder of a Studio project's battle scripts, `res://studio/battle_scripts` by default | [Studio: write scripts by hand](Studio-Write-scripts-by-hand) |
| *shader_globals/game_time* | the game clock in shaders, added by the plugin | below |

## The folders

| Kind | Default | What goes there |
|---|---|---|
| `config` | `res://config/` | the configs |
| `graphics` | `res://graphics/` | pictures named by a short path (a message's pictures; a Studio project's) |
| `audio` | `res://audio/` | music, ambience, jingles, effects: [Play music and sounds](Play-music-and-sounds) |
| `maps` | `res://maps/` | the maps: [Add a map](Add-a-map) |
| `saves` | `user://` | the saved games: [Save the game](Save-the-game) |
| `items` | `res://items/` | [Add an item](Add-an-item) |
| `quests` | `res://quests/` | [Set up a quest](Set-up-a-quest) |
| `pokemon` | `res://pokemon/` | species: [Add a Pokémon](Add-a-Pokemon) |
| `types` | `res://types/` | [Add a type](Add-a-type) |
| `moves` | `res://moves/` | [Add a move](Add-a-move) |
| `abilities` | `res://abilities/` | [Add an ability](Add-an-ability) |
| `natures` | `res://natures/` | [Add a nature](Add-a-nature) |
| `ribbons` | `res://ribbons/` | [Add a ribbon](Add-a-ribbon) |
| `dex` | `res://dex/` | Pokédexes: [Set up the Pokédex](Set-up-the-Pokedex) |
| `encounters` | `res://encounters/` | encounter tables: [Add wild Pokémon](Add-wild-Pokemon) |
| `weather` | `res://weather/` | [Add weather](Add-weather) |
| `zones` | `res://zones/` | [Name places](Name-places) |
| `world_maps` | `res://world_maps/` | the world maps: [Name places](Name-places) |
| `common_events` | `res://common_events/` | [Add a common event](Add-a-common-event) |
| `particles` | `res://particles/` | [Show an emotion](Show-an-emotion) |
| `trainers` | `res://trainers/` | [Add a trainer](Add-a-trainer) |
| `videos` | `res://videos/` | videos named by a short path: [Play a video](Play-a-video) |

An import module adds its own kinds: the Studio module adds `data` (`res://Data/`) and `studio` (`res://`). In code, `Wildgrass.paths.resolve(&"maps", "town.tscn")` gives a file's full path, `Wildgrass.paths.root(&"maps")` the folder, and `Wildgrass.paths.texture(path)` a picture: the imported resource, else the PNG file read as it is (null if none, no error for a missing one).

## Every service

Each is `Wildgrass.<name>`, typed (`Wildgrass.party` is a `WgPartyService`). The whole set is a `WgServices`, `Wildgrass.services`; a screen reads it as `services`.

### Replaceable services

Through *wildgrass/services/&lt;name&gt;*:

`paths`, `log`, `config`, `display`, `hooks`, `clock`, `daytime`, `texts`, `screens`, `maps`, `zones`, `weather`, `screen`, `tiles`, `story`, `quests`, `items`, `species`, `types`, `moves`, `abilities`, `natures`, `ribbons`, `battles`, `nuzlocke`, `mining`, `pokedex`, `bag`, `pc`, `trainer`, `pokemon`, `party`, `boxes`, `mystery_gifts`, `daycare`, `hall_of_fame`, `walkers`, `safari`, `dialogue`, `encounters`, `events`, `berries`, `shops`, `followers`, `particles`, `lights`, `overlays`, `player_look`, `protagonists`, `ride`, `reflections`, `audio`, `save`, `menu`, `options`, `controls`, `title`, `debug`, `data`, `studio`

- The service `data` (`WgDataService`) reads every resource at start.
- The service `studio` (`WgStudioService`) is the Studio module's: it is no `Wildgrass.<name>`, but `Wildgrass.module(&"studio")` gives it (see [Studio: import a project](Studio-Import-a-project#the-layer-in-code)).

### Services not replaceable

`item_effects`, `field_steps`, `pokerus`, `temporary_forms`, `honey_trees`, `debug_tools`, `field_moves`, `autosave`, `quest_informer`, `radar_view`

The last three are reached through `Wildgrass.services` only (`Wildgrass.services.autosave`). A setting for one of these names, or for a name misspelled, is warned of as the engine starts, on the `engine` channel.

## The window

The `display` config (`WgDisplayConfig`):

| Field | Default | Meaning |
|---|---|---|
| `resolution` | `{"x": 320, "y": 240}` | the game's size, in game pixels |
| `window_scale` | `2` | the window at launch: the resolution times this |
| `fullscreen` | `false` | fullscreen at launch |
| `vsync` | `true` | off: the screen is drawn without waiting for the display; on: as Godot's project settings say |
| `pointer` | empty | a picture shown in place of the system's pointer, in game pixels, its top left corner on the tip; empty: the system's |
| `pointer_off` | `false` | the mouse off: no pointer, and nothing on screen reads it |

- The game is drawn at the window's size, keeping its proportions (bars on the sides), with nearest filtering. Nodes move by fractions of a game pixel, so movement stays smooth.
- `Wildgrass.display` (a `WgDisplayService`) applies it at start. The window counts the screen's points: on a Retina screen it gets twice the pixels, and looks the same size. `Wildgrass.display.screen_scale` (0: the screen's own) forces a scale.
- **Without a display config**, a project that changed Godot's own window settings (*display/window/size/…*, *display/window/stretch/…*) keeps its window: the engine leaves it alone.

To change the window while the game runs:

```gdscript
var display := Wildgrass.config.get_config(&"display") as WgDisplayConfig
display.window_scale = 3
Wildgrass.display.apply(display, get_window())
```

## The game clock

`Wildgrass.clock` (a `WgClockService`) counts game time: it advances with each frame, stops while the game is paused, and is saved with the game (the play time a save card shows).

| Call | Gives |
|---|---|
| `seconds` | the game time, in seconds |
| `msec()` | the same, in milliseconds |
| `speed` | the game's speed: Godot's `Engine.time_scale` (1 by default; never below 0) |

Shaders read it as the global `game_time`: enabling the plugin adds *shader_globals/game_time* to the project settings, and a shader declares `global uniform float game_time;`.

## The configs in code

`Wildgrass.config` is a `WgConfigService`.

| Call | Does |
|---|---|
| `Wildgrass.config.get_config(name)` | the config, read on first use; null, logged, for an unknown name |
| `register(name, script, file)` | declares a config and its file name; a subclass may replace a registered one |
| `add_source(name, callable)` | a source of fields (`callable` returns a dictionary), applied over the defaults, before your file |
| `is_given(name)` | true if your file or a source gives values |
| `file_path(name)`, `has_file(name)`, `is_registered(name)` | your file's path, whether it exists, whether the name is known |

## Check it

Play with the Output panel open. A file the engine cannot use is logged on the `config` channel, `display.json: not a JSON object, using defaults`, and so is each field it refuses, its default kept. A game that plays with no `config` line reads every file as written.

## See also

- [Install the engine](Install-the-engine): the plugin, the autoload, a game's folders.
- [Read the log](Read-the-log): where config mistakes are said.
- [Replace a screen](Replace-a-screen): the *wildgrass/screens/* settings.
- [Write an import module](Write-an-import-module): config sources and new kinds of folder.
