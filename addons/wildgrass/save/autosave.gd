## The game saving itself (feature 9): at each change of map, a warp or a
## crossing, the game's `save` config `autosave` on and the player's option
## `autosave` on, it writes the game's slot quietly (`written_quietly`, no
## sound). It waits until the player is free (no main list running, no
## screen open): a game file keeps no running list, and a scene going on
## after its warp would be lost. A wait over many changes writes once.
##
## It never writes in a battle, while the story flag `save_disabled` is
## set, or before the game played is in its file (saved by the player once,
## or loaded): a new game never overwrites another's file. It logs nothing
## then. The map a game is loaded on, a new game's first map
## and a reload of the same map are no change.
class_name WgAutosave
extends RefCounted

## True while a change waits for the player to be free.
var waiting := false

var _save: WgSaveService
var _maps: WgMapsService
var _events: WgEventsService
var _screens: WgScreensService
var _story: WgStoryService
var _options: WgOptionsService
## The map the player was last on; empty after the title.
var _last_map: StringName = &""
## True once the game played is in its file: saved by the player or
## with a gift, or loaded. A new game in a slot holding another game's file is not.
var _in_file := false


func _init(
	save: WgSaveService,
	maps: WgMapsService,
	events: WgEventsService,
	screens: WgScreensService,
	story: WgStoryService,
	options: WgOptionsService
) -> void:
	_save = save
	_maps = maps
	_events = events
	_screens = screens
	_story = story
	_options = options
	maps.map_changed.connect(_on_map_changed)
	maps.cleared.connect(_on_cleared)
	save.written.connect(_on_in_file)
	save.loaded.connect(_on_in_file)
	save.new_game_started.connect(_on_new_game)


## True when the game and the player both want the game saved.
func is_on() -> bool:
	return _save.config().autosave and _options.value(&"autosave") == true


## True when the player is free: no main list running, no screen open.
func player_free() -> bool:
	return not _events.main.is_running() and _screens.stack().is_empty()


## True when the game may be written now, quietly: not in a battle, saving
## not off, the game saved once in its slot.
func may_write() -> bool:
	return (
		_in_file
		and _save.slot > 0
		and _save.has(_save.slot)
		and not _save.refused_now.call()
		and not _story.has(&"save_disabled")
	)


## Writes the game at once in its slot, whatever the autosave's settings, for
## what must be neither lost nor had twice (a mystery gift). No sound; the slot
## is this game's from then on, as if the player had saved. False, nothing
## written: `save_disabled` is set, the slot holds another game's file, a
## battle is open, or the file cannot be written.
func write_now() -> bool:
	if _story.has(&"save_disabled") or (_save.has(_save.slot) and not _in_file):
		return false
	if not _save.write(_save.slot, true):
		return false
	_in_file = true
	return true


## Called each frame (by the engine's node): while waiting, writes once the
## player is free, if it still may.
func advance() -> void:
	if not waiting or not player_free():
		return
	waiting = false
	if is_on() and may_write():
		_save.write_quietly(_save.slot)


func _on_map_changed(_map: WgMap) -> void:
	var now := _maps.current_id
	var changed := not _last_map.is_empty() and now != _last_map and not _save.is_loading
	_last_map = now
	if changed and is_on():
		waiting = true


func _on_cleared() -> void:
	_last_map = &""
	waiting = false


func _on_in_file(_slot: int) -> void:
	_in_file = true


func _on_new_game(_slot: int) -> void:
	_last_map = &""
	_in_file = false
