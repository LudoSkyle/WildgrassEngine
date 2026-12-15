## The mining game (`Wildgrass.mining`): the walls it builds, the player's
## record kept with the game, and a game played (`play()`), as the
## reference's: the music of the map kept and faded, the screen
## `mining` opened, the music back once it closes.
class_name WgMiningService
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")

## The seconds the map's music fades as a game opens, as the reference's.
const MUSIC_FADE := 0.2

var log: _Log
var screens: WgScreensService
var audio: WgAudioService
## True until the first game's explanations are given.
var first_time := true
## True once the dynamite is among the tools (`WgMiningConfig.tools`'s
## `locked`); the wall then has its second background, as the reference's.
var dynamite_unlocked := false
## True: the walls' layers are the hard mode's.
var hard_mode := false
## The games opened, won, lost; the items dug out.
var launched := 0
var won := 0
var lost := 0
var items_dug := 0
## The blows given with each tool, by its name.
var hits: Dictionary[StringName, int] = {}
## The reference's generators: the patches of earth, the items', the
## irons'; and the common one. Seed them for a wall known ahead.
var tiles_random := RandomNumberGenerator.new()
var items_random := RandomNumberGenerator.new()
var irons_random := RandomNumberGenerator.new()
var random := RandomNumberGenerator.new()

var _config: _ConfigRegistry


func _init(logger: _Log, config_registry: _ConfigRegistry) -> void:
	log = logger
	_config = config_registry


func config() -> WgMiningConfig:
	return _config.get_config(&"mining") as WgMiningConfig


## A wall: `wanted`, null for items drawn, a number of them (held within
## the config's), or their ids (the first ones, as many as the config's
## most, those it does not bury left out; none left: drawn).
func make_grid(wanted: Variant = null) -> WgMiningGrid:
	var settings := config()
	var grid := WgMiningGrid.new(settings, [tiles_random, items_random, irons_random, random])
	var ids: Array[StringName] = []
	var count := -1
	if wanted is int:
		count = wanted
	elif wanted is Array:
		for id: Variant in wanted:
			ids.append(StringName(str(id)))
	grid.build(settings, ids, count, hard_mode)
	return grid


## The tools held, in the order the view key turns them.
func tools() -> Array[StringName]:
	var held: Array[StringName] = []
	var listed := config().tools
	for tool: String in listed:
		if dynamite_unlocked or not bool(listed[tool].get("locked", false)):
			held.append(StringName(tool))
	return held


## Plays a game, as `make_grid(wanted)` builds its wall, to `music` (empty:
## the sound `mining`), and returns once its screen closed and the map's
## music is back. Without screens, nothing, logged.
func play(wanted: Variant = null, music := &"") -> void:
	if screens == null:
		log.error(&"mining", "no screens to play the mining game on")
		return
	if audio != null:
		audio.memorize()
		audio.fade_music(MUSIC_FADE)
	var screen := screens.open(&"mining", {"grid": make_grid(wanted), "music": music})
	if screen != null and not screen.is_closed():
		await screen.closed
	if audio != null:
		audio.restore()


## The `mining` part of a saved game: the record and the modes.
func state() -> Dictionary:
	var blows := {}
	for tool in hits:
		blows[str(tool)] = hits[tool]
	return {
		"first_time": first_time,
		"dynamite_unlocked": dynamite_unlocked,
		"hard_mode": hard_mode,
		"launched": launched,
		"won": won,
		"lost": lost,
		"items_dug": items_dug,
		"hits": blows,
	}


func restore(saved: Dictionary) -> void:
	reset()
	first_time = bool(saved.get("first_time", true))
	dynamite_unlocked = bool(saved.get("dynamite_unlocked", false))
	hard_mode = bool(saved.get("hard_mode", false))
	launched = int(saved.get("launched", 0))
	won = int(saved.get("won", 0))
	lost = int(saved.get("lost", 0))
	items_dug = int(saved.get("items_dug", 0))
	var blows: Variant = saved.get("hits", {})
	for tool: Variant in blows if blows is Dictionary else {}:
		hits[StringName(str(tool))] = int((blows as Dictionary)[tool])


## A new game: no game played, the dynamite locked, the normal mode.
func reset() -> void:
	first_time = true
	dynamite_unlocked = false
	hard_mode = false
	launched = 0
	won = 0
	lost = 0
	items_dug = 0
	hits.clear()
