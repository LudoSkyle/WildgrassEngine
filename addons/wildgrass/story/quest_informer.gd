## Tells the player each quest started, finished or failed (feature 7) on
## the banner of the screen `quest_banner`, as soon as the map shows: nothing
## covers it but a message (a battle, a menu, a transition, a map changing
## make it wait). The banner is made the first time, on the screens' layer
## but never on their stack.
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")

## The words before the quest's name, by state.
const WORDS: Dictionary[StringName, String] = {
	&"started": "wg.quests.started",
	&"finished": "wg.quests.finished",
	&"failed": "wg.quests.failed",
}

@warning_ignore("shadowed_global_identifier") var log: _Log
## Given to the banner as it is made.
var config: WgConfigService
var audio: WgAudioService
## The banner, once made.
var banner: WgQuestBanner

var _quests: WgQuestsService
var _maps: WgMapsService
var _screens: WgScreensService
var _texts: WgTextsService
var _layer: Node
## [state, quest id] waiting for the map to show.
var _pending: Array[Array] = []


func _init(
	logger: _Log,
	quests: WgQuestsService,
	maps: WgMapsService,
	screens: WgScreensService,
	texts: WgTextsService,
	layer: Node
) -> void:
	log = logger
	_quests = quests
	_maps = maps
	_screens = screens
	_texts = texts
	_layer = layer
	quests.started.connect(_tell.bind(&"started"))
	quests.finished.connect(_tell.bind(&"finished"))
	quests.failed.connect(_tell.bind(&"failed"))
	quests.checked_up.connect(show_pending)
	maps.map_changed.connect(_on_map_changed)
	maps.cleared.connect(clear)
	screens.screen_closed.connect(_on_screen_closed)


## How many lines wait for the map to show.
func waiting() -> int:
	return _pending.size()


## Shows what waits, if the map shows.
func show_pending() -> void:
	if _pending.is_empty() or not can_show():
		return
	if banner == null or not is_instance_valid(banner):
		banner = _make_banner()
		if banner == null:
			_pending.clear()
			return
	var shown := _pending.duplicate()
	_pending.clear()
	for entry: Array in shown:
		var quest := _quests.quest(entry[1])
		var quest_name := _texts.label(quest.name) if quest != null else str(entry[1])
		banner.inform(_texts.label(WORDS[entry[0]]), quest_name, entry[0])


## True while the map shows: a map, not changing, nothing over it but a
## message.
func can_show() -> bool:
	return (
		_maps.current != null
		and not _maps.is_changing
		and _screens.stack().all(func(screen: WgScreen) -> bool: return screen is WgMessageBox)
	)


## Forgets what waits: back to the title, a new game.
func clear() -> void:
	_pending.clear()


func _tell(id: StringName, state: StringName) -> void:
	_pending.append([state, id])
	show_pending()


func _on_map_changed(_map: WgMap) -> void:
	show_pending()


func _on_screen_closed(_screen_name: StringName) -> void:
	show_pending()


func _make_banner() -> WgQuestBanner:
	var path := _screens.scene_path(&"quest_banner")
	var scene := (
		load(path) as PackedScene if not path.is_empty() and ResourceLoader.exists(path) else null
	)
	var node := scene.instantiate() if scene != null else null
	var made := node as WgQuestBanner
	if made == null:
		log.error(&"quests", "quest_banner: no WgQuestBanner at '%s'" % path)
		if node != null:
			node.free()
		return null
	made.config = config
	made.audio = audio
	# Under every screen: a message covers it.
	_layer.add_child(made)
	_layer.move_child(made, 0)
	return made
