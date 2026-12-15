## Studio's words for events' scripts that open the engine's screens: the
## PC's (feature 37). The script context extends it, through the moves'
## words, its own file being full. The Studio layer's; nothing of the engine
## depends on it.
extends WgScriptContext

const _StudioStorage := preload("res://addons/wildgrass/studio/studio_storage.gd")

## The PC's boxes as Studio's scripts see them (`$storage`).
var storage: _StudioStorage:
	get:
		return _StudioStorage.new(
			party.boxes if party != null else null, _events().texts, _events().followers
		)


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
