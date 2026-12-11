## The pause menu: its entries, in order, each shown while its story condition
## holds, and the `menu` screen that lists them.
class_name WgMenuService
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ScreenRegistry := preload("res://addons/wildgrass/core/screens/screen_registry.gd")
const _Story := preload("res://addons/wildgrass/story/story.gd")
const _Entries := preload("res://addons/wildgrass/menu/entries.gd")
const _Bag := preload("res://addons/wildgrass/bag/bag.gd")

@warning_ignore("shadowed_global_identifier") var log: _Log
## False keeps the menu shut: a scene sets it back. Not saved: a new game,
## a game loaded and back to the title open it again (`unlock()`). The
## story flag `menu_disabled` shuts it too, saved with the game.
var enabled := true
## False puts the cursor back on the first entry at each opening (the
## `menu` config's `keep_cursor`).
var keep_cursor := true
## The entry under the cursor, kept from one opening to the next.
var cursor: StringName = &""
## The bag whose shortcuts the menu opens: given by the engine.
var bag: WgBagService
## The menu's screen while it is open.
var screen: WgScreen
## Entry id -> Godot action opening it from the map (the `menu` config's
## `keys`).
var keys: Dictionary[String, String] = {}

var _screens: _ScreenRegistry
var _entries: _Entries
var _story: _Story
var _missing_actions: Array[String] = []


func _init(logger: _Log, screen_registry: _ScreenRegistry, story: _Story) -> void:
	log = logger
	_screens = screen_registry
	_story = story
	_entries = _Entries.new(story)


## Adds an entry before `before` (the last one if it is not there). Its
## callable is awaited and returns true to close the menu. An id taken
## again replaces that entry where it stands.
func add_entry(
	id: StringName, text: String, callable: Callable, condition := "", before: StringName = &"exit"
) -> void:
	_entries.add(id, text, callable, condition, before)


func remove_entry(id: StringName) -> bool:
	return _entries.remove(id)


## Every entry's id, in order.
func entries() -> Array[StringName]:
	return _entries.ids()


## The entries whose condition holds now, in order.
func shown() -> Array[Dictionary]:
	return _entries.shown()


## True in a frame where a screen took a key: the pointer waits.
func took_key() -> bool:
	return _screens.took_input()


## True while the menu is shut: `enabled` false, or the story flag
## `menu_disabled`.
func is_shut() -> bool:
	return not enabled or _story.check("menu_disabled")


## Opens the `menu` screen, unless it is shut or a screen is open. Null if not.
func open() -> WgScreen:
	if is_shut() or not _screens.stack().is_empty():
		return null
	if not keep_cursor:
		cursor = &""
	screen = _screens.open(&"menu")
	return screen


## Opens the menu again: a scene's lock does not outlive its game.
func unlock() -> void:
	enabled = true


## The entry whose key (`keys`) was just pressed; "" if none. An action
## Godot does not have is logged once.
func pressed_entry() -> StringName:
	for id: String in keys:
		var action := keys[id]
		if action.is_empty():
			continue
		if not InputMap.has_action(action):
			if action not in _missing_actions:
				_missing_actions.append(action)
				log.warn(&"menu", "no input action '%s' (menu config, keys.%s)" % [action, id])
			continue
		if Input.is_action_just_pressed(action):
			return StringName(id)
	return &""


## Runs entry `id` straight from the map, as if chosen in the menu, the menu
## not shown: not while it is shut or a screen is open, nor for an entry not
## there or not shown now (its condition). False if not.
func open_entry(id: StringName) -> bool:
	if is_shut() or not _screens.stack().is_empty():
		return false
	for entry: Dictionary in shown():
		var callable: Callable = entry["callable"]
		if entry["id"] == id and callable.is_valid():
			callable.call()
			return true
	return false


## Opens the `shortcuts` screen, the items registered on the keys, as the
## menu opens: not while it is shut or a screen is open, nor with the bag
## locked (`bag_locked`) or a bag config without `register`. Null if not.
## `args` go to the screen.
func open_shortcuts(args := {}) -> WgScreen:
	if is_shut() or not _screens.stack().is_empty() or _story.check("bag_locked"):
		return null
	if bag == null or not bag.config().register:
		return null
	return _screens.open(&"shortcuts", args)


## Hides the menu, then opens a screen and waits until it closes: an
## entry's work. The menu shows again once its entry is done.
func show_screen(screen_name: StringName, args := {}) -> WgScreen:
	await _hide_menu()
	var opened := _screens.open(screen_name, args)
	await _while_open(opened)
	return opened


## The menu's screen hidden, as it hides for an entry's screen.
func _hide_menu() -> void:
	var shown := screen as WgMenuScreen if is_instance_valid(screen) else null
	if shown != null and not shown.is_closed():
		await shown.hide_for_entry()


func _while_open(opened: WgScreen) -> void:
	if opened != null and not opened.is_closed():
		await opened.closed


## The engine's entries. The bag closes the menu after a use that starts a
## common event (feature 32): back to the map.
func open_bag() -> bool:
	var opened := await show_screen(&"bag")
	var bag_screen := opened as WgBagScreen if is_instance_valid(opened) else null
	return bag_screen != null and bag_screen.left_for_map


func open_options() -> bool:
	await show_screen(&"options")
	return false


func open_save() -> bool:
	var saved := [false]
	await _hide_menu()
	var opened := _screens.open(&"save")
	if opened == null:
		return false
	# A game's own screen may say it saved by the same signal.
	if opened.has_signal(&"done"):
		opened.connect(&"done", func(written: bool) -> void: saved[0] = written)
	await _while_open(opened)
	return saved[0]


func exit() -> bool:
	return true
