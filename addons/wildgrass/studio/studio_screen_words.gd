## Studio's words for events' scripts that open the engine's screens: the
## PC's (feature 37), the world map's (feature 38). The script context
## extends it, through the moves' words, its own file being full. The
## Studio layer's; nothing of the engine depends on it.
extends WgScriptContext

const _StudioStorage := preload("res://addons/wildgrass/studio/studio_storage.gd")
const _StudioEnv := preload("res://addons/wildgrass/studio/studio_env.gd")

## The PC's boxes as Studio's scripts see them (`$storage`).
var storage: _StudioStorage:
	get:
		return _StudioStorage.new(
			party.boxes if party != null else null, _events().texts, _events().followers
		)

## The player's place on the world map and a script's markers, as Studio's
## scripts set them (`$env`); null without zones.
var env: _StudioEnv:
	get:
		var zones: WgZonesService = _events().zones
		return _StudioEnv.new(zones) if zones != null else null


## Opens the PC's box screen (`start_pc`), its sounds its own (`pc_on`,
## `pc_off`, Studio's `pcStart` and `pcShutdown`), and waits until it
## closes. Without screens, reported.
func start_pc() -> void:
	await _open_boxes({})


## Opens the box screen as `GamePlay.open_pokemon_storage_system` does: only
## its closing sound (`pc_off`); waits until it closes.
func open_pokemon_storage_system() -> void:
	await _open_boxes({"start_sound": false})


func _open_boxes(args: Dictionary) -> void:
	var events := _events()
	var screens := events.walkers.screens if events.walkers != null else null
	if screens == null:
		_unsupported("the PC's boxes (no screens)")
		return
	var screen := screens.open(&"boxes", args)
	if screen != null and not screen.is_closed():
		await screen.closed


## Opens the world map in mode `view` (`world_map`, `carte_du_monde`) and
## waits until it closes, then two frames, as the reference. Mode `fly`, or
## a text of three letters, is Fly's, not built: reported, the map opened
## in view. `id`, a world map's number in Studio, opens that one; -1 the
## player's. Without screens, reported.
func world_map(mode: Variant = &"view", id := -1) -> void:
	var events := _events()
	var screens := events.walkers.screens if events.walkers != null else null
	if screens == null:
		_unsupported("the world map (no screens)")
		return
	if str(mode).to_utf8_buffer().size() == 3 if mode is String else mode == &"fly":
		_unsupported("the world map's fly mode")
	var args := {"mode": &"view"}
	if id >= 0 and env != null:
		args["world_map"] = env.id_of(id)
	var screen := screens.open(&"world_map", args)
	if screen != null and not screen.is_closed():
		await screen.closed
	wait_after(2.0 / 60.0)


## `world_map`, by its French name.
func carte_du_monde(mode: Variant = &"view", id := -1) -> void:
	await world_map(mode, id)
