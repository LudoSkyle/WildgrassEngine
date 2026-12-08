This page covers import modules: plugging another tool's files into the engine, the way the Studio layer does, with a folder the engine finds by itself, and the places a module plugs its data into.

> **Example:** a team keeps its items in a sheet its own tool exports as `res://ledger/items.json`. A *ledger* module reads that file and gives the engine its items, no `.tres` written; the game finds it as `Wildgrass.module(&"ledger")`, and an editor menu entry reads the file again.

## Principle

An **import module** is a folder with a file named `wildgrass_module.gd`, a script that extends `WgImportModule`. The engine names no module: it looks one folder deep in `res://addons/wildgrass/` and `res://addons/`, and makes each module it finds, in folder order. Remove the folder, and the engine works without it.

As the game starts, once the services are built and **before the data is read**:

1. the module's `path_defaults()` adds its kinds of folder to the paths;
2. its `start(services)` is called: it looks for its files and, if they are there, plugs them in through the services' calls (a source of items, of species, of config fields…).

A module only adds: it never changes the engine's files. The Studio layer is one (`Wildgrass.module(&"studio")`, see [Studio: import a project](Studio-Import-a-project)).

A module may have an **editor side**: `wildgrass_editor.gd` beside it, extending `WgModuleEditor`. Only the engine's editor plugin loads it, so it may use the editor's classes.

## Where things go

| What | Where | Format |
|---|---|---|
| The module | `res://addons/<module>/wildgrass_module.gd` | GDScript, `@tool`, `extends WgImportModule` |
| Its editor side | `res://addons/<module>/wildgrass_editor.gd` | GDScript, `@tool`, `extends WgModuleEditor` |
| The files it reads | a kind of folder of its own (`res://ledger/`) | its tool's format |
| A folder moved | *Project Settings → wildgrass/paths/<kind>* | a path |

## Steps

1. **Make the folder** `res://addons/ledger/`, and in it, `wildgrass_module.gd`:

   ```gdscript
   @tool
   extends WgImportModule

   var _rows: Dictionary = {}
   var _installed := false


   func _init() -> void:
   	id = &"ledger"


   func path_defaults() -> Dictionary[StringName, String]:
   	return {&"ledger": "res://ledger/"}


   func start(services: WgServices) -> void:
   	var file := services.paths.resolve(&"ledger", "items.json")
   	if not FileAccess.file_exists(file):
   		return
   	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
   	if not read is Dictionary:
   		services.log.error(&"ledger", "items.json: not a JSON object")
   		return
   	_rows = read as Dictionary
   	services.items.add_source(_read_item, _item_ids)
   	services.config.add_source(&"bag", func() -> Dictionary: return {"max_count": 999})
   	_installed = true


   func is_installed() -> bool:
   	return _installed


   func stop() -> void:
   	_rows.clear()
   	_installed = false


   func _read_item(item_id: StringName) -> WgItem:
   	var row: Variant = _rows.get(String(item_id))
   	if not row is Dictionary:
   		return null
   	var fields := row as Dictionary
   	var item := WgItem.new()
   	item.id = item_id
   	item.name = str(fields.get("name", item_id))
   	item.price = int(fields.get("price", 0))
   	item.pocket = &"items"
   	return item


   func _item_ids() -> Array[StringName]:
   	var ids: Array[StringName] = []
   	for key: String in _rows:
   		ids.append(StringName(key))
   	return ids
   ```

   `@tool` is needed: the editor plugin makes the module too. A file in the folder that does not extend `WgImportModule` is left out, with an error in the Output panel.
2. **Give it its files:** `res://ledger/items.json`, `{"super_lure": {"name": "Super Lure", "price": 700}}`. The setting *wildgrass/paths/ledger* moves the folder.
3. **Play.** `Wildgrass.items.item(&"super_lure")` now reads it from the module; the bag holds 999 of each item. A `.tres` of the items folder with the same id comes first: the module gives only what the engine lacks.
4. **Find it from the game:**

   ```gdscript
   var ledger := Wildgrass.module(&"ledger")
   if ledger != null and ledger.is_installed():
   	Wildgrass.log.info(&"ledger", "items from the ledger")
   ```

5. **Add an editor side**, if the module has commands. `res://addons/ledger/wildgrass_editor.gd`:

   ```gdscript
   @tool
   extends WgModuleEditor

   const COMMAND := "Read the ledger again"


   func enter(plugin: EditorPlugin) -> void:
   	plugin.add_tool_menu_item(COMMAND, _read_again)


   func leave(plugin: EditorPlugin) -> void:
   	plugin.remove_tool_menu_item(COMMAND)


   func _read_again() -> void:
   	EditorInterface.get_resource_filesystem().scan()
   ```

   It shows in *Project → Tools* once the plugin is enabled again (*Project Settings → Plugins*, off then on).

## Where a module plugs in

Each is a call of the services `start()` is given (`services.items`, `services.config`…), the same as `Wildgrass.items`…

| To give | Call |
|---|---|
| A config's fields, over the defaults, under the project's file | `config.add_source(config_name, source)`: `source()` returns a dictionary of fields |
| Items | `items.add_source(source, lister = Callable())`: `source(id)` returns a `WgItem` or null; `lister()` its ids |
| Species, types, moves, abilities, natures, ribbons, Pokédexes, encounter tables, weathers, zones, trainers | `species`, `types`, `moves`, `abilities`, `natures`, `ribbons`, `pokedex`, `encounters`, `weather`, `zones`, `battles.trainers`: `add_source(read, ids = Callable())`, `read(id)` returning the engine's object or null |
| Quests | `quests.add_source(source)`: `source()` returns an `Array[WgQuest]`, asked once |
| What an item does | `items.add_use(id_or_kind, use)` |
| A kind of quest reward | `quests.add_earning(kind, giver, check = Callable())` |
| A message tag | `dialogue.add_tag(tag_name, callable, narrates = false)` |
| A placeholder in texts | `texts.add_placeholder(name, callable, given = Callable())` (see [Translate your game](Translate-your-game)) |
| Code at the engine's moments | `hooks.add(hook, handler_name, callable, priority = 0)` (see [Hook into the engine](Hook-into-the-engine)) |
| A screen of its own | `screens.set_scene(id, path)` (see [Replace a screen](Replace-a-screen)) |
| A service of its own | `services.make(service_name, default, args = [])`: a game may replace it by the setting *wildgrass/services/<name>* |

A source is asked only for what the engine does not have: the project's own files come first.

## The module in code

| Call | Does |
|---|---|
| `id` | its name, set in `_init()` |
| `path_defaults()` | its kinds of folder and their defaults, `{kind: "res://…/"}`; added through `WgPathsService.add_default(kind, folder)` |
| `start(services)` | plugs its files in, if they are there |
| `is_installed()` | true once it plugged them in |
| `stop()` | takes back what `start()` plugged in |
| `Wildgrass.modules`, `Wildgrass.module(id)` | the modules found; the one of that id, null if none |
| `WgModuleEditor.enter(plugin)`, `leave(plugin)` | the editor plugin enters the tree; leaves it |

## Check it

Play: `Wildgrass.module(&"ledger").is_installed()` is true, and the bag's debug tool *Fill the bag* puts in the ledger's items (see [Add a debug option](Add-a-debug-option)). Remove `items.json`: the game plays on, the module not installed.

## See also

- [Studio: import a project](Studio-Import-a-project): the import module the engine comes with.
- [Configure the engine](Configure-the-engine): configs, folders and services.
- [Hook into the engine](Hook-into-the-engine): the hooks a module may add.
