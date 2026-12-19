This page covers installing the engine in a Godot project: copying the addon, enabling it, the `Wildgrass` autoload, the first scene that starts the game, and where a game keeps its files.

> **Example:** a new Godot 4.7 project becomes a game: the addon is copied in, a player scene and a bedroom map are made, and pressing Play shows the title, then puts the player in the bedroom.

## Principle

The engine is one folder, `addons/wildgrass/`, a Godot editor plugin. Enabling it adds the autoload **`Wildgrass`**: everything goes through it (`Wildgrass.maps`, `Wildgrass.save`…). Each of these is a service, typed (`Wildgrass.save` is a `WgSaveService`).

- The engine ships no assets and no data: no species, no items, no words. Your game brings them.
- It finds your files by convention, in folders (`res://maps/`, `res://items/`…) you may move.
- Your main scene sets the player (the **traveller**) and starts the title. A new game then puts the traveller on the start map.
- The engine runs without Studio. A Studio project needs a few more steps: see [Studio: import a project](Studio-Import-a-project).

## Where things go

| What | Where | Format |
|---|---|---|
| The engine | `res://addons/wildgrass/` | the addon, copied as it is |
| The configs | `res://config/` | `<name>.json` or `<name>.tres` |
| The maps | `res://maps/` | `<id>.tscn`, root a `WgMap` |
| The player | `res://player.tscn` (any path) | a scene whose root is a `WgWalker` |
| The first scene | `res://main.tscn` (any path) | a `Node` with your script |
| Your texts | `res://locale/` (any path) | `.po` or `.csv`, listed in *Project Settings → Localization* |
| Pictures, sounds | `res://graphics/`, `res://audio/` | PNG; OGG, WAV, MP3 |
| Data | `res://items/`, `res://pokemon/`, `res://moves/`… | one `.tres` per entry |
| Saved games, options | `user://` | JSON, written by the engine |

Every folder and its setting: [Configure the engine](Configure-the-engine).

## Steps

1. **Copy the addon.** Copy `addons/wildgrass/` from the engine's repository into your project's `res://addons/`.
2. **Enable it.** *Project → Project Settings → Plugins*, tick **Wildgrass Engine**. This adds:
   - the autoload `Wildgrass` (`res://addons/wildgrass/wildgrass.gd`);
   - the shader global *shader_globals/game_time*;
   - the folder settings *wildgrass/paths/…* in *Project Settings → General*.
3. **Choose the run key, if not Shift.** The engine makes the `run` action as it starts, with *Shift* and the pad's B. For another key, *Project Settings → Input Map*: add an action `run` and bind it. The other keys are Godot's own `ui_*` actions (see [Change the controls](Change-the-controls)).
4. **Give the engine's words.** The engine shows text keys (`wg.menu.bag`), never English. Add a translation file with their texts: the engine's repository has all of them in English in [`tests/support/engine_words.en.po`](https://github.com/LudoSkyle/WildgrassEngine/blob/develop/tests/support/engine_words.en.po); copy it to `res://locale/en.po` and add it in *Project Settings → Localization → Translations* (see [Translate your game](Translate-your-game)).
5. **Make the player.** A scene whose root is a `WgWalker`, with a sprite, a camera and a `WgPlayerInput`: see [Make the player walk](Make-the-player-walk).
6. **Make the first map.** `res://maps/bedroom.tscn`, its root a `WgMap`, with a `WgSpawnPoint` named `Start`: see [Add a map](Add-a-map).
7. **Say where a new game starts.** `res://config/title.json`:

   ```json
   { "start_map": "bedroom", "start_point": "Start" }
   ```

8. **Write the first scene.** Create `res://main.tscn`: a `Node` named `Main`, with this script:

   ```gdscript
   extends Node

   const PLAYER := preload("res://player.tscn")


   func _ready() -> void:
   	Wildgrass.maps.traveller = PLAYER.instantiate()
   	Wildgrass.title.start()
   ```

   Set it as the main scene: *Project Settings → Application → Run → Main Scene*.
9. **Press Play.** The title shows; *Play* starts a new game in the bedroom. *Escape* (the `menu` action) opens the pause menu.

## What happens at start

1. The autoload builds every service, finds the import modules, and starts reading every data resource (items, species, moves…) in the background.
2. It applies the `display` config to the window, the language, the options kept on the player's machine.
3. Your main scene's `_ready()` runs: set the traveller, add your hooks.
4. Once every autoload and the main scene are ready: the `engine_ready` hooks run, every screen's scene is read, the signal `Wildgrass.ready_for_game` is emitted, and, if the `title` config's `show_at_start` is on, the title shows. Otherwise your scene calls `Wildgrass.title.start()` itself, as above.

A new game waits until every data resource is read (`Wildgrass.data.wait()`): a game that starts without the title awaits it too.

To skip the title while building a map:

```gdscript
func _ready() -> void:
	Wildgrass.maps.traveller = PLAYER.instantiate()
	await Wildgrass.data.wait()
	Wildgrass.save.new_game(1)
	await Wildgrass.maps.go_to(&"bedroom", &"Start")
```

## Check it

- The **Output** panel shows the engine's log: a missing file, a config key it does not know, a text key your translations lack (see [Read the log](Read-the-log)).
- In a debug build, the pause menu has a **Debug** entry: warp to any map, fill the bag… (see [Add a debug option](Add-a-debug-option)).

## See also

- [Configure the engine](Configure-the-engine): configs, folders, services, the window.
- [Set up the title screen](Set-up-the-title-screen): splashes, choices, the start map.
- [Hook into the engine](Hook-into-the-engine): add your code at the engine's extension points.
- [Studio: import a project](Studio-Import-a-project): run a Pokémon Studio project.
