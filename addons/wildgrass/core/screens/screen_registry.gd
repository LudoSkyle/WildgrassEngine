## Screens by name. Which scene opens, first match wins: a scene set with
## `set_scene()`, the project setting `wildgrass/screens/<name>`, the default
## given to `register()`. Open screens stack; only the top one gets input.
## Every screen's scene is read as the game starts and kept (`prepare_all()`).
class_name WgScreensService
extends RefCounted

signal screen_opened(screen_name: StringName, screen: WgScreen)
signal screen_closed(screen_name: StringName)
## The top screen took `event`.
signal input_taken(event: InputEvent)

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const SETTING_PREFIX := "wildgrass/screens/"

## The engine's services, given to every screen it opens (feature 0 bis);
## held weakly: they hold the registry. None for a registry made alone.
var services: WgServices:
	get:
		return _services.get_ref() as WgServices if _services != null else null
	set(value):
		_services = weakref(value) if value != null else null

var _log: _Log
var _layer: Node
var _defaults: Dictionary[StringName, String] = {}
var _overrides: Dictionary[StringName, String] = {}
var _stack: Array[WgScreen] = []
var _took_frame := -1
## Scenes `prepare_all()` asked and not kept yet, by path.
var _requested: Dictionary[String, bool] = {}
## Scenes read, kept for the game, by path.
var _kept: Dictionary[String, PackedScene] = {}
## Scenes read whose screen is still to prepare, first read first.
var _to_prepare: Array[String] = []
var _services: WeakRef
## The engine's thread reading the scenes asked, one after the other, and
## what it shares with the game's thread under `_mutex`: the scenes still
## to read and those read (`[path, scene]`).
var _reader: Thread
var _mutex := Mutex.new()
var _to_read: Array[String] = []
var _read: Array[Array] = []


## Screens are added as children of `layer`.
func _init(logger: _Log, layer: Node) -> void:
	_log = logger
	_layer = layer


## Declares a screen and its default scene.
func register(screen_name: StringName, path: String) -> void:
	_defaults[screen_name] = path


## Sets the scene of a screen during play. An empty path removes the override.
func set_scene(screen_name: StringName, path: String) -> void:
	if path.is_empty():
		_overrides.erase(screen_name)
	else:
		_overrides[screen_name] = path


## The scene that `open()` would use, or "".
func scene_path(screen_name: StringName) -> String:
	if _overrides.has(screen_name):
		return _overrides[screen_name]
	var setting := str(ProjectSettings.get_setting(SETTING_PREFIX + screen_name, ""))
	if not setting.is_empty():
		return setting
	return _defaults.get(screen_name, "")


## Reads the scene of every screen known (registered, set, or in the
## settings) in a thread of the engine and keeps it for the game; once a
## scene is read, its screen's `_prepare(services)` runs, one screen a frame
## (`advance()`). The engine calls it as it starts: no screen is read as it
## first opens. The scenes are read with `load()`, one after the other, not
## asked of Godot's threads: a scene whose scripts compile in those threads
## can leave Godot's own load records behind, leaked as the game ends.
func prepare_all() -> void:
	var names: Dictionary[StringName, bool] = {}
	for screen_name: StringName in _defaults.keys() + _overrides.keys():
		names[screen_name] = true
	for property: Dictionary in ProjectSettings.get_property_list():
		var setting := str(property["name"])
		if setting.begins_with(SETTING_PREFIX):
			names[StringName(setting.trim_prefix(SETTING_PREFIX))] = true
	for screen_name: StringName in names:
		var path := scene_path(screen_name)
		if (
			path.is_empty()
			or _requested.has(path)
			or _kept.has(path)
			or not ResourceLoader.exists(path)
		):
			continue
		_requested[path] = true
		_mutex.lock()
		_to_read.append(path)
		_mutex.unlock()
	_start_reader()


## Starts the engine's thread if a scene is left to read and none runs.
func _start_reader() -> void:
	if _reader != null:
		return
	_mutex.lock()
	var left := not _to_read.is_empty()
	_mutex.unlock()
	if left:
		_reader = Thread.new()
		_reader.start(_read_all)


## The engine's thread: reads each scene asked, one after the other, until
## none is left or the game ends.
func _read_all() -> void:
	while true:
		_mutex.lock()
		if _to_read.is_empty():
			_mutex.unlock()
			return
		var path: String = _to_read.pop_front()
		_mutex.unlock()
		var read := load(path) as PackedScene
		_mutex.lock()
		_read.append([path, read])
		_mutex.unlock()


## Keeps the scenes the engine's thread has read, then prepares one screen.
## The engine calls it each frame.
func advance() -> void:
	_mutex.lock()
	var read := _read.duplicate()
	_read.clear()
	_mutex.unlock()
	for entry: Array in read:
		_keep(entry[0], entry[1])
	if _reader != null and not _reader.is_alive():
		_reader.wait_to_finish()
		_reader = null
		# Asked again as it ended.
		_start_reader()
	if not _to_prepare.is_empty():
		_prepare(_kept.get(_to_prepare.pop_front()))


## Stops reading, as the game ends: the scene being read is waited for
## (Godot cannot end with one being read), no other is read; none is
## prepared.
func stop() -> void:
	_mutex.lock()
	_to_read.clear()
	_mutex.unlock()
	if _reader != null:
		_reader.wait_to_finish()
		_reader = null
	_requested.clear()
	_to_prepare.clear()


## True once every scene asked is read and every screen prepared.
func is_prepared() -> bool:
	return _requested.is_empty() and _to_prepare.is_empty()


## The scene at `path`: kept, else read now (and kept); null if none. One
## asked and not given yet is read now (Godot waits if the engine's thread
## is reading it); what the thread gives of it later is dropped.
func _scene(path: String) -> PackedScene:
	if _requested.has(path):
		_keep(path, load(path) as PackedScene)
	if not _kept.has(path):
		var read := load(path) as PackedScene if ResourceLoader.exists(path) else null
		if read == null:
			return null
		_kept[path] = read
	return _kept[path]


## Keeps a scene asked and read, to prepare; one no longer asked (opened
## before the engine's thread gave it) is already kept.
func _keep(path: String, read: PackedScene) -> void:
	if not _requested.has(path):
		return
	_requested.erase(path)
	if read != null:
		_kept[path] = read
		_to_prepare.append(path)


func _prepare(scene: PackedScene) -> void:
	var script := _root_script(scene)
	if script != null and _preparable(script):
		script.call(&"_prepare", services)


## True if `script` is a screen's, or the place's banner's (feature 30):
## those the engine prepares.
static func _preparable(script: Script) -> bool:
	var current := script
	while current != null:
		if current == WgScreen or current == WgLocationBanner:
			return true
		current = current.get_base_script()
	return false


## The script of a scene's root, looked for down the scenes it inherits.
static func _root_script(scene: PackedScene) -> Script:
	var current := scene
	while current != null:
		var state := current.get_state()
		if state.get_node_count() == 0:
			return null
		for index in state.get_node_property_count(0):
			if state.get_node_property_name(0, index) == &"script":
				return state.get_node_property_value(0, index) as Script
		current = state.get_node_instance(0)
	return null


## Opens a screen on top of the others. Null, with an error logged, if it
## cannot be opened. A screen that closes itself in `_on_open` is returned
## already closed and never announced.
func open(screen_name: StringName, args: Dictionary = {}) -> WgScreen:
	var path := scene_path(screen_name)
	if path.is_empty():
		_log.error(&"screens", "unknown screen '%s'" % screen_name)
		return null
	var scene := _scene(path)
	if scene == null:
		_log.error(&"screens", "%s: no scene at %s" % [screen_name, path])
		return null
	var node := scene.instantiate()
	if not node is WgScreen:
		_log.error(&"screens", "%s: the root of %s is not a WgScreen" % [screen_name, path])
		node.free()
		return null
	var screen := node as WgScreen
	screen.screen_name = screen_name
	screen.services = services
	screen.closed.connect(_on_screen_closed.bind(screen))
	_layer.add_child(screen)
	return _show(screen, args)


## Opens again a screen kept on close (`WgScreen.keep_on_close`), on top of
## the others, as `open()` would a new one; null, logged, if it cannot be.
func reopen(screen: WgScreen, args: Dictionary = {}) -> WgScreen:
	if not is_instance_valid(screen) or not screen.is_closed() or screen.get_parent() != _layer:
		_log.error(&"screens", "only a screen kept on close can be opened again")
		return null
	screen._closed = false
	screen.services = services
	screen.process_mode = Node.PROCESS_MODE_INHERIT
	screen.show()
	_layer.move_child(screen, -1)
	return _show(screen, args)


func _show(screen: WgScreen, args: Dictionary) -> WgScreen:
	if not _stack.is_empty():
		_set_active(_stack.back(), false)
	_set_active(screen, true)
	_stack.append(screen)
	screen._on_open(args)
	if not screen.is_closed():
		screen_opened.emit(screen.screen_name, screen)
	return screen


## The top screen, or null.
func top() -> WgScreen:
	return null if _stack.is_empty() else _stack.back()


## Open screens, bottom first.
func stack() -> Array[WgScreen]:
	return _stack.duplicate()


func is_open(screen_name: StringName) -> bool:
	return _stack.any(func(screen: WgScreen) -> bool: return screen.screen_name == screen_name)


## Gives `event` to the top screen; one that does not take it and lets keys
## through (`_lets_input_through()`) passes it to the one beneath. Returns
## true if one handled it. An event the screen took quietly carries the
## meta `quiet`: no sound for it.
func handle_input(event: InputEvent) -> bool:
	var screens := stack()
	var screen: WgScreen = null
	for at in range(screens.size() - 1, -1, -1):
		var tried := screens[at]
		tried._quiet = false
		if tried._on_input(event):
			screen = tried
			break
		if not tried._lets_input_through():
			break
	if screen == null:
		return false
	if screen._quiet:
		event.set_meta(&"quiet", true)
	_took_frame = Engine.get_process_frames()
	input_taken.emit(event)
	return true


## True in the frame a screen handled an input event, even if it closed since:
## the game does not act on that press too.
func took_input() -> bool:
	return _took_frame == Engine.get_process_frames()


func _on_screen_closed(screen: WgScreen) -> void:
	var was_top := screen == top()
	_stack.erase(screen)
	if was_top and not _stack.is_empty():
		_set_active(_stack.back(), true)
	screen_closed.emit(screen.screen_name)


## Mouse and focus reach the top screen only.
static func _set_active(screen: WgScreen, active: bool) -> void:
	screen.mouse_behavior_recursive = (
		Control.MOUSE_BEHAVIOR_INHERITED if active else Control.MOUSE_BEHAVIOR_DISABLED
	)
	screen.focus_behavior_recursive = (
		Control.FOCUS_BEHAVIOR_INHERITED if active else Control.FOCUS_BEHAVIOR_DISABLED
	)
