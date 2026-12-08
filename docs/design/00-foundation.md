# Feature 0 — Foundation

Status: implemented.

Nothing on screen. Gives every other feature a way to be extensible: config,
replaceable screens, hooks, conventional paths, a logger, a game clock.

## Layout

```
addons/wildgrass/          the addon, the only thing a game installs
├── plugin.cfg, plugin.gd  editor plugin: autoload, shader global, path settings
├── wildgrass.gd           the "Wildgrass" autoload
└── core/
    ├── clock/  config/  display/  hooks/  log/  paths/  screens/  services/
tests/                     gdUnit4 tests
tools/                     install_gdunit4.sh, run_tests.sh
```

## Autoload

```gdscript
Wildgrass.paths  .log  .config  .display  .hooks  .clock  .screens
```

- Built in that order, and linked to each other, by one builder:
  `WgServices.build()` (`core/services/`, feature 0 bis). The autoload holds
  a `WgServices`; `Wildgrass.party` gives `services.party`. The tests' world
  calls the same builder.
- Each service has a class name ending in `Service` (`WgPartyService`): a
  game types it as `var party: WgPartyService = Wildgrass.party`.
- Replace one with a subclass: project setting `wildgrass/services/<name>`
  (e.g. `wildgrass/services/display`). A script that does not extend the
  service is refused.
- `engine_ready` hooks, then the `ready_for_game` signal, run once every
  autoload and the main scene are ready, so they can add hooks first.
- From Kotlin or C#: `getNode("/root/Wildgrass")`, then `call()`.

## Config

One file per system in the `config` folder (paths, `res://config/`): a
resource (`display.tres`, a `WgConfig` edited in the inspector) or JSON
(`display.json`), the resource winning. A game only sets what it changes.

```gdscript
class_name WgDisplayConfig
extends WgConfig

@export var resolution := Vector2i(320, 240)
@export var window_scale := 2
@export var fullscreen := false
```

- A field is an `@export` variable. JSON keys are its own name
  (`window_scale`).
- Read: `bool`, `int` (whole numbers only), `float`, `String`, `StringName`,
  `Vector2`, `Vector2i` (`{"x", "y"}`), `Color` (`"#rrggbb"`), typed arrays and
  dictionaries, enums by name, sub-configs (an exported `WgConfig` with a
  default instance).
- Missing key: default kept. Unknown key, wrong type, wrong element: logged,
  value kept. `_validate()` then resets impossible values; its messages name
  the field (`window_scale must be at least 1`).

```gdscript
Wildgrass.config.register(&"display", WgDisplayConfig, "display")
var display := Wildgrass.config.get_config(&"display") as WgDisplayConfig
Wildgrass.config.add_source(&"display", func() -> Dictionary: return {"window_scale": 3})
```

- Loaded once, on first access. Unknown name: `null`, logged.
- Order: the defaults, then what sources give (a plugin reading another
  tool's files, as the Studio layer, feature 10 bis), then the project's own
  file, field by field. `is_given(name)`: a file or a source gives values.
- A game extends an engine config by registering a subclass under the same
  name. A script that does not extend the registered one is refused.

## Import modules

A module reads another tool's projects and plugs them into the engine: the
Studio layer (feature 10 bis) is one. The engine never names one; removing
a module's folder leaves an engine that builds and runs.

- A module declares itself by its file: `wildgrass_module.gd`, a script
  extending `WgImportModule`, in a folder of `res://addons/wildgrass/` or
  of `res://addons/`, one folder deep. Another script there is left out,
  with an error.
- The engine finds them as it starts (`core/modules/modules.gd`), adds
  their kinds of folder to the paths (`path_defaults()`), and calls
  `start(services)` once the services are built, before the data is read:
  the module plugs the project in if it is its own, through the services'
  public API (config sources, data sources, hooks, translations).
  `is_installed()` says it did; `stop()` takes it back (tests).
- `Wildgrass.modules` lists them; `Wildgrass.module(&"studio")` finds one by
  its `id`.
- Its editor side is `wildgrass_editor.gd`, next to it, extending
  `WgModuleEditor` (`enter(plugin)`, `leave(plugin)`): only the engine's
  editor plugin loads it, so the game never does.
- A module's tests live in their own folder (`tests/studio/`): the engine's
  tests pass without any module.

**Writing one.** Drop a folder in `res://addons/` (say `res://addons/maker/`)
with its `wildgrass_module.gd`; nothing else registers it:

```gdscript
@tool
extends WgImportModule

var _installed := false


func _init() -> void:
	id = &"maker"


## Its own kind of folder, moved by the setting `wildgrass/paths/maker`.
func path_defaults() -> Dictionary[StringName, String]:
	return {&"maker": "res://maker_project/"}


## Plugs a Maker project in through the services' public API.
func start(services: WgServices) -> void:
	if not FileAccess.file_exists(services.paths.resolve(&"maker", "game.json")):
		return
	services.items.add_source(_read_item, _item_ids)
	_installed = true


func is_installed() -> bool:
	return _installed


## An item of its files, made as the engine's (`WgItem`); null if none.
func _read_item(id: StringName) -> WgItem:
	return null


## The ids of its items.
func _item_ids() -> Array[StringName]:
	return []
```

The game then finds it as `Wildgrass.module(&"maker")`. Its editor side,
if it needs one, is a `wildgrass_editor.gd` beside it, extending
`WgModuleEditor`.

## Display

The `display` config is applied at start: the one given (a file or a
source), else its defaults, 320 × 240 game pixels in a window twice as
large. A project that gives none but chose its window in Godot's own
settings (viewport size, window size override, window mode, stretch mode,
aspect or scale) keeps that window: the engine leaves it alone.
Then:

- window = resolution × window scale, in the screen's points, or
  fullscreen. Godot counts a window in pixels: on a screen of scale 2
  (Retina) the engine asks twice as many, so the window looks the same
  size everywhere, then centres it;
- the game works in game pixels but is drawn at window size (`canvas_items`):
  a `Node2D` at x = 10.25 lands on screen pixel 41, so movement stays smooth
  at any refresh rate. Controls stay snapped to game pixels;
- aspect ratio kept, height filled, bars on the sides; nearest filtering.

## Performance

The engine is never slower than the reference, and faster where it can be.
A feature's design says how the reference handles it, not only what it
shows: when it reads each thing it uses (as the game starts, once then
kept, or each time), how many objects it makes (its Pokédex keeps six
buttons and fills them as the list scrolls), what it does again each time;
the engine does at least as well.
Nothing heavy is read again each time it is used: fonts, pictures, themes
and the like are read once and kept. Godot's `load()` keeps a resource only
while something holds it: what must stay, the engine holds. A frame's cost
is measured the first time, in a fresh game, and judged on the worst
frame, not the average.

## Data

A game reads its data once, at start, as the reference does: every item,
species, move, ability, nature and type (`Wildgrass.data`, the data
loader). The folders' files are asked of Godot's threads as the engine
starts, while the splash and the title show; what a source gives (a Studio
project's) is read after them, a little each frame (4 ms, one at least).
Each catalog keeps what is read; one registered by the game wins. A
catalog lists its folder once: a game writes no data while it runs, and
listing a thousand files took 20 to 30 ms each time.

- `Wildgrass.data.is_loaded()`, signal `loaded`, `await
  Wildgrass.data.wait()`. A new game and a continued one wait for it
  (feature 11); a game that starts its own way awaits it.
- A game that ends while files are read (closed at the splash, a script
  quitting at once) ends cleanly: the engine takes back every file still in
  Godot's threads as it goes (`Wildgrass.data.stop()`). Godot cannot end
  with one being read: it reports broken files, leaks, may crash or hang.
- Measured on the sample (2746 resources): read 0.56 s after start, the
  title showing; a full bag then opens in 31 ms.
- Exported, Godot turns the text resources into binary ones, faster to
  read again.

## Screens

```gdscript
Wildgrass.screens.register(&"bag", "res://addons/wildgrass/bag/bag.tscn")
var bag := Wildgrass.screens.open(&"bag", {"pocket": &"items"})
if bag and not bag.is_closed():
	await bag.closed
```

- Scene used, first match wins: `set_scene()` during play, project setting
  `wildgrass/screens/<name>`, the registered default.
- `open()` returns `null`, logged, if the name is unknown, the scene missing,
  or its root not a `WgScreen`.
- **A screen opens at once, however full what it lists.** The data it lists
  is read at start (above); a screen reads nothing more of it as it opens,
  and anything heavier it shows (a picture of each entry) a little each
  frame. Its first opening is measured in a fresh game, the list full: the
  bag with every item, the species view with every species.
- **Every screen is ready before it first opens.** As the engine starts
  (after the `engine_ready` hooks), the scene of every screen known
  (registered, set, or in the settings) is read in a thread of the engine,
  one after the other, and kept for the game (`prepare_all()`). Not asked
  of Godot's threads: as they compile a scene's scripts, Godot 4.7 can
  drop its last hold on a load record without freeing it, one object
  leaked at exit each time. A scene read, its screen's static
  `_prepare(services)` runs (the place's banner's too, though no screen),
  one screen a frame, while the title shows: it
  builds what each opening would (Studio's look: its fonts, frames and
  themes). A screen opened before its scene is read waits for it then.
  The game ending waits for the scene being read and reads no other
  (`stop()`). The reference
  reads its fonts as it starts and keeps its pictures; we keep the
  screens too. Measured on the sample, headless: the first message box
  from 21–126 ms to 2 ms, the first menu from 18–43 ms to 2.5 ms; the
  title gains one frame of 12–60 ms, about two seconds in.
- A screen with `keep_on_close` is hidden and stopped as it closes, kept
  in the tree, not freed; `reopen(screen, args)` opens it again on top, as
  `open()` a new one (the message box, feature 4).
- `WgScreen`: override `_prepare(services)` (static), `_on_open(args)`,
  `_on_close()`, `_on_input(event)`, `_repeats(key)` (false keeps a held
  key from going again, feature 4); call `close()`; signal `closed`, emitted once. A screen freed or removed
  without `close()` still closes. One that closes in `_on_open` comes back
  closed and is not announced.
- **Crossfades** (`crossfade`, seconds, counted in ticks of 1/60 s; 0 by
  default: at once). A screen with one opens over a still of the picture
  shown before it, faded away over that time, and goes the same way: the
  picture of it shown as it closes faded into what it uncovers (at 60
  frames a second, the first frame shown already a step on, as the
  reference's first after its freeze: 15 frames mixed of 16, the 16th
  whole; at another rate the steps follow the time: at 120, the first
  frame whole, the step on the next, 1/60 s in as there), `closed` emitted
  once the fade ends; until then it is the top screen, hidden,
  `is_closed()` false, and the player waits. The reference's frozen screen
  and its transition, mixed as it mixes them, rather than the screen's own
  opacity, which would show its background through its texts. The screen
  beneath may give its own length back to it, `crossfade_back` (Studio's
  menu: 8 ticks). None over a screen hidden for it (a menu gone its own
  way), none going while hidden or under another, nor for one closing in
  `_on_open`. Nothing reaches the screens meanwhile: every key is taken,
  by none, without a sound, the top screen gets no mouse or focus. With
  no picture to read (headless: none is asked for), the same time passes,
  nothing shown. A crossfade starting ends the one under way, its screen
  closed at once. `is_crossfading()` while one runs; the engine moves it
  each frame (`advance(delta)`).
  Not the box's fades (`WgMessageBox.fade_in`, `fade_out`, feature 4: its
  text and windows, the whole box after a conversation), nor the events'
  `freeze()` and `transition()` (feature 21, drawn under the screens), nor
  a change of map (`WgTransition`). `picture_shown(viewport)` reads the
  picture all three fade from.
- Screens stack. Only the top one gets `_on_input`, mouse and focus; a key
  it does not take goes to the one beneath if it lets keys through
  (`_lets_input_through()`: a message held on screen, feature 29).
- `took_input()`: true in the frame a screen handled an input event, even if
  it closed since; the game does not act on that press too.
- Signals `screen_opened(name, screen)`, `screen_closed(name)`,
  `input_taken(event)` (the top screen took it: sound, feature 15).

## Hooks

Signals notify. Hooks let others take part, in order, and be replaced by name.

```gdscript
Wildgrass.hooks.add(&"new_game", &"bag", _init_bag)         # priority 0
Wildgrass.hooks.add(&"new_game", &"bag", _my_bag)           # replaces it, same place
Wildgrass.hooks.remove(&"new_game", &"bag")
Wildgrass.hooks.run(&"new_game", [state])
var rate := Wildgrass.hooks.filter(&"encounter_rate", 10, [map])
```

- Order: priority (lowest first), then first insertion.
- Changes made while running apply from the next run.
- A handler whose object was freed is dropped.
- Foundation hook: `engine_ready`.

## Paths

| Key | Default |
|---|---|
| `config` | `res://config/` |
| `graphics` | `res://graphics/` |
| `audio` | `res://audio/` |
| `maps` | `res://maps/` (feature 1) |
| `saves` | `user://` (feature 9) |
| `items`, `quests` | `res://items/`, `res://quests/` (features 8, 7) |
| `pokemon`, `types` | `res://pokemon/`, `res://types/` (feature 12) |
| `moves`, `abilities`, `natures` | `res://moves/`, `res://abilities/`, `res://natures/` (feature 23) |
| `ribbons` | `res://ribbons/` (feature 26) |
| `dex` | `res://dex/` (feature 13) |
| `encounters` | `res://encounters/` (feature 14) |
| `weather` | `res://weather/` (feature 17) |
| `zones` | `res://zones/` (feature 18) |

- Settings `wildgrass/paths/<key>`; a game can add keys. An import module
  adds its own with their defaults (`WgPathsService.add_default()`): the
  Studio layer's `data` (`res://Data/`) and `studio` (`res://`).
- `resolve(key, relative)`, `exists(path)`.
- `report_missing(path, requester)`: logged once per path. A missing asset is
  never an error.
- `user_file(name)`: player files; `test_` prefix when launched with
  `-- --test`.

## Log

```gdscript
Wildgrass.log.info(&"screens", "Opening bag")
```

- Levels `debug`, `info`, `warn`, `error`; each message has a channel.
- Minimum level, globally and per channel: `config/log.json`
  (`{"level": "info", "channels": {"screens": "debug"}}`).
- Signal `logged(level, channel, message)`.

## Clock

- `seconds`: game time, from frame deltas. Stops while the tree is paused.
- `speed`: `Engine.time_scale`, so movement and timers stay in step. Never
  negative.
- Shader global `game_time`, declared by the plugin (or at start if missing).
  Day and night adds `day_tint` and `night_light` (feature 16).

## Tests

- No asset needed: tests write their JSON files and scenes to `user://` and
  delete them.
- gdUnit4 is not committed: `tools/install_gdunit4.sh` downloads a pinned,
  checksummed version.
- `tools/run_tests.sh` never hangs on a script error, and does not import
  while an editor is open on the project. Stopped (Ctrl-C, a time limit's
  alarm), it stops its Godot too. It passes Godot's output and exit code
  through, and fails a run whose last lines report objects leaked at exit.
  Its tests drive it with a shell script standing in for Godot.
