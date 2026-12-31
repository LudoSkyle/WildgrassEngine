## What is seen, heard and said of the Poké Radar: the item used, its
## messages, the patches rustling on the map (`radar_grass`, `radar_shiny`:
## the game's particles, else the engine's own), their sounds, once as the
## grass starts to move, and the chain's counter if the game wants it.
## Nothing is made, drawn or counted while no patch rustles.
extends RefCounted

const _RadarParticles := preload("res://addons/wildgrass/wild/radar_particles.gd")

const GRASS := &"radar_grass"
const SHINY := &"radar_shiny"

## Said by the item used: its battery not full, nothing rustling here, not
## the moment.
var charging_text := "wg.radar.charging"
var nothing_text := "wg.field_moves.nothing_here"
var not_now_text := "wg.bag.not_now"
## The counter's words.
var chain_text := "wg.radar.chain"

var dialogue: WgDialogueService
var events: WgEventsService
var particles: WgParticlesService
var audio: WgAudioService
var texts: WgTextsService
var screens: WgScreensService
var tiles: WgTilesService
var config: WgConfigService
## Where the counter is put: the screens' layer.
var layer: Node
## The counter, once made.
var counter: WgRadarCounter

var _radar: WgPokeRadar
var _shown: Array[WgParticlesService.Shown] = []
## True from the patches found to the bag shut.
var _waiting := false
## The engine's own particles, by name, made once.
var _own: Dictionary[StringName, Array] = {}


func _init(radar: WgPokeRadar) -> void:
	_radar = radar
	radar.patches_changed.connect(show_patches)
	radar.chain_changed.connect(show_chain)


## The item used from the bag: it says why it cannot be, the bag still open;
## else, patches found, it shuts the bag and the menu, and they rustle once
## the map shows. False if not used.
func use_item(_id: StringName) -> bool:
	_waiting = true
	var answer := _radar.use()
	_waiting = answer == WgPokeRadar.USED
	match answer:
		WgPokeRadar.USED:
			events.commons.start_call(_start)
			return true
		WgPokeRadar.CHARGING:
			await dialogue.say(charging_text, {"values": {"steps": str(_radar.charge())}})
		WgPokeRadar.NOTHING:
			await dialogue.say(nothing_text)
		_:
			await dialogue.say(not_now_text)
	return false


## The patches as they are now, in place of those shown; those just found from
## the bag wait for it to shut.
func show_patches() -> void:
	if _waiting and not _radar.patches.is_empty():
		return
	_waiting = false
	for item in _shown:
		particles.let_go(item)
	_shown.clear()
	var shines := false
	for patch in _radar.patches:
		_show(patch, GRASS)
		if patch.shiny:
			_show(patch, SHINY)
			shines = true
	if audio == null or _radar.patches.is_empty():
		return
	audio.play(GRASS)
	if shines:
		audio.play(SHINY)


## The chain's counter, for a game that turns it on.
func show_chain(count: int) -> void:
	var rules := config.get_config(&"encounters") as WgEncountersConfig
	var wanted := count > 0 and rules.show_radar_chain
	if not is_instance_valid(counter):
		if not wanted:
			return
		counter = _make_counter()
		if counter == null:
			return
	counter.show_chain(
		count if wanted else 0, texts.label(chain_text, {"count": str(count)}) if wanted else ""
	)


func _start() -> void:
	_waiting = false
	show_patches()


func _show(patch: WgPokeRadar.Patch, id: StringName) -> void:
	var options := {"layer": _grass_layer(patch.cell)}
	var all: Array = [id]
	if not particles.has_own(id, patch.cell):
		if not _own.has(id):
			var size := tiles.tile_size()
			_own[id] = _RadarParticles.grass(size) if id == GRASS else _RadarParticles.shiny(size)
		all = _own[id]
	for what: Variant in all:
		var item := particles.show_at(patch.cell, what, options)
		if item != null:
			_shown.append(item)


## The tile layer whose tile is the grass seen in `cell`: the one naming its
## terrain; if it is hidden (an imported map's marks), the highest one seen
## there that is not drawn over the player.
func _grass_layer(cell: Vector2i) -> TileMapLayer:
	var naming := tiles.layer_at(cell, &"encounter")
	if naming != null and naming.is_visible_in_tree():
		return naming
	var player := _radar.walkers.maps.traveller
	for found in tiles.layers_at(cell):
		if (
			found.is_visible_in_tree()
			and tiles.tile_of(cell, found).x != -1
			and (player == null or found.z_index <= player.z_index)
		):
			return found
	return null


func _make_counter() -> WgRadarCounter:
	var path := screens.scene_path(&"radar_counter")
	var scene := (
		load(path) as PackedScene if not path.is_empty() and ResourceLoader.exists(path) else null
	)
	var node := scene.instantiate() if scene != null else null
	var made := node as WgRadarCounter
	if made == null:
		events.log.error(&"encounters", "radar_counter: no WgRadarCounter at '%s'" % path)
		if node != null:
			node.free()
		return null
	made.config = config
	# Under every screen: a message covers it.
	layer.add_child(made)
	layer.move_child(made, 0)
	return made
