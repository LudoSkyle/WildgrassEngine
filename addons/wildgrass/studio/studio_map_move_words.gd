## Studio's words for events' scripts of the moves used on the map (feature
## 36), of the move reminder (feature 29) and of the camera: the script
## context extends it, its own file being full. The Studio layer's; nothing
## of the engine depends on it.
extends "res://addons/wildgrass/studio/studio_screen_words.gd"

const _Pokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")
const _Party := preload("res://addons/wildgrass/studio/studio_party.gd")
const _Input := preload("res://addons/wildgrass/studio/studio_input.gd")
const _Character := preload("res://addons/wildgrass/studio/studio_character.gd")
## Studio's variable of the Pokémon chosen in the party menu (`Party_Menu_Sel`).
const CHOSEN := &"variable_43"
## Studio's switch and variable of a transfer's own transition, as the
## Studio layer's map config reads them (MAP-068, MAP-069).
const ZOOM_FLAG := &"switch_15"
const TRANSITION_VALUE := &"variable_32"
## The reference's camera moves' `distortion:`, the share of the way gone at
## each share of the time: steady, or slow at both ends.
const CAMERA_DISTORTIONS: Array[StringName] = [&"UNICITY_DISTORTION", &"SMOOTH_DISTORTION"]
## The screen's meta holding the camera's move under way.
const CAMERA_MOVE := &"studio_camera_move"

## Studio's keys, as its scripts read them (`Input`): `input.press(&"B")`,
## `input.trigger(&"UP")`.
var input: _Input:
	get:
		return _Input.new(_events())


## The reference's `pokemon_index`: the Pokémon chosen in the party menu
## (variable 43) unless below 0, else the index `method` of the party's words
## gives: `has_skill`, the first one knowing the move `argument`. -1 if none.
## Variable 43 never set is none chosen (the reference's reads 0: the first).
## For `has_skill`, the one chosen counts only if it knows the move: the
## reference's keeps any earlier choice (a move taught by a tutor), and a
## Pokémon not knowing Surf surfed.
func pokemon_index(method: StringName, argument: Variant = null, _index: Variant = true) -> int:
	var chosen := int(value(CHOSEN)) if _story().has_value(CHOSEN) else -1
	if method == &"has_skill":
		var words := _Party.new(party, null, _events().moves)
		if words.knows(chosen, argument):
			return chosen
		var found: Variant = words.has_skill(argument, true)
		return int(found) if found is int else -1
	if chosen >= 0:
		return chosen
	_unsupported("pokemon_index with %s" % method)
	return -1


## The reference's `hm_bar_animation_on_map`: the field move bar (screen
## `field_move`) for `pokemon` (as Studio's scripts see it, or the engine's),
## the script waiting until it closes. Without a Pokémon it closes at once.
func hm_bar_animation_on_map(pokemon: Variant) -> void:
	var shown: Variant = pokemon
	if shown is _Pokemon:
		shown = (shown as _Pokemon).pokemon
	var events := _events()
	var screens: WgScreensService = (
		events.walkers.screens if events != null and events.walkers != null else null
	)
	if screens == null:
		_unsupported("the field move bar (no screens)")
		return
	var screen := screens.open(&"field_move", {"pokemon": shown as WgPokemon})
	if screen != null and not screen.is_closed():
		await screen.closed


## The reference's `set_appearance`, in a route's step: the character moving
## (else this event) shows the game's character sheet `character_name` (see
## `studio_character.gd`).
func set_appearance(character_name: String, character_hue := 0) -> void:
	var found: WgWalker = moving if moving != null else this
	if found != null:
		_Character.new(found, _events()).set_appearance(character_name, character_hue)


## The reference's `move_reminder` (`maitre_capacites`): the move reminder
## (`WgPartyService.remind()`) for `pokemon` (as Studio's scripts see it,
## or the engine's), by default the one chosen in the party menu (variable
## 43; never set, the first); `mode` 1 adds the moves from an egg and by
## evolving, 2 those of every level too. Then two frames. True if a move
## was learnt. No such Pokémon: logged, false.
func move_reminder(pokemon: Variant = null, mode := 0) -> bool:
	var seen := _StudioPokemon.engine_of(pokemon) if pokemon != null else _chosen()
	if seen == null or party == null:
		_events().log.error(&"events", "move_reminder: no Pokémon %s" % str(pokemon))
		return false
	var learnt := await party.remind(seen, mode)
	wait_after(2.0 / 60.0)
	return learnt


## The reference's `can_move_reminder_be_called?`
## (`maitre_capacites_appelable?`): the Pokémon chosen in the party menu
## (variable 43) is in the party, no egg, and has a move to be reminded of
## (`WgPokemon.remindable_moves(mode)`).
func can_move_reminder_be_called(mode := 0) -> bool:
	var seen := _chosen()
	return seen != null and not seen.is_egg() and not seen.remindable_moves(mode).is_empty()


## `move_reminder`, by its French name.
func maitre_capacites(pokemon: Variant = null, mode := 0) -> bool:
	return await move_reminder(pokemon, mode)


## `can_move_reminder_be_called`, by its French name.
func maitre_capacites_appelable(mode := 0) -> bool:
	return can_move_reminder_be_called(mode)


## The reference's `Util::Warp.to`: takes the player to event
## `name_or_id` (its number, or its name) of map `map_id`, plus `offset_x`
## and `offset_y` cells (one below, by default), facing `direction` (2, 4, 6
## or 8; 0: as it faces), with no transition. `transition_type` above 0 goes
## through the transition the map config's `transitions` number (1 the
## circle, 2 the sweep); below 0, the zoom where the map may not be warped
## out of. An event not on the map is taken as standing on its first cell,
## as the reference's, and logged.
func to(
	map_id: int,
	name_or_id: Variant,
	transition_type := 0,
	offset_x := 0,
	offset_y := 1,
	direction := 0
) -> void:
	var maps := _events().maps
	var named := maps.map_of_number(map_id)
	if named.is_empty():
		_events().log.error(
			&"events", "no map numbered %d: give it in the map config's numbers" % map_id
		)
		return
	var cell: Variant = event_cell(
		maps.maps_folder().path_join("%s.tscn" % named), name_or_id, maps.tile_size()
	)
	if cell == null:
		_events().log.error(&"events", "map %s has no event %s" % [named, name_or_id])
		cell = Vector2i.ZERO
	if transition_type < 0:
		_story().set_flag(ZOOM_FLAG)
	elif transition_type > 0:
		_story().set_value(TRANSITION_VALUE, transition_type)
	await maps.transfer(
		named,
		(cell as Vector2i) + Vector2i(offset_x, offset_y),
		_Character.DIRECTIONS.get(direction, Vector2i.ZERO),
		&"none"
	)


## The cell of event `name_or_id` (its number, or its name) in the map scene
## at `path`, read unbuilt, its cells `cell_size` wide; null if it has none.
static func event_cell(path: String, name_or_id: Variant, cell_size: int) -> Variant:
	var packed := load(path) as PackedScene if ResourceLoader.exists(path) else null
	if packed == null:
		return null
	var state := packed.get_state()
	for node in state.get_node_count():
		var read := {}
		for index in state.get_node_property_count(node):
			read[state.get_node_property_name(node, index)] = state.get_node_property_value(
				node, index
			)
		if not read.has(&"event_id"):
			continue
		var found: bool = (
			read.get(&"title", "") == name_or_id
			if name_or_id is String
			else read[&"event_id"] == name_or_id
		)
		if found:
			var place: Vector2 = read.get(&"position", Vector2.ZERO)
			return Vector2i((place / cell_size).floor())
	return null


## The reference's `fast_travel`: the player finds its way to cell
## (`to_x`, `to_y`) of its map or, with no `to_y`, to its map's edge `to_x`
## (`:north`, `:south`, `:east`, `:west`; a character's `find_path`). It
## runs: the reference's sets its speed to `_move_speed` instead, 5 by
## default.
func fast_travel(to_x: Variant, to_y: Variant = null, _move_speed := 5) -> void:
	if player == null:
		return
	var walking := _Character.new(player, _events())
	if to_y == null:
		walking.find_path({"to": to_x, "type": &"Border", "running": true})
	else:
		walking.find_path({"to": [to_x, to_y], "running": true})


## The reference's `move_camera_to_event`: over `duration` seconds the view
## slides until event `event_id` (-1 the player) is at its centre, held
## within the map, then stays so as the player walks; the script waits
## unless `block_interpreter` is false. `options`, Ruby's keyword argument
## `distortion` (`CAMERA_DISTORTIONS`). Event 0 or one missing: nothing.
func move_camera_to_event(
	event_id: int, duration: float, block_interpreter: Variant = true, options := {}
) -> void:
	if block_interpreter is Dictionary:
		options = block_interpreter
		block_interpreter = true
	var target: WgWalker = character(event_id) if event_id != 0 else null
	if target != null:
		await _move_camera(target.global_position, duration, bool(block_interpreter), options)


## The reference's `move_camera_to_tiles`: as `move_camera_to_event()`, to
## the cell (`x`, `y`) of the map shown, counted from its origin.
func move_camera_to_tiles(
	x: int, y: int, duration: float, block_interpreter: Variant = true, options := {}
) -> void:
	if block_interpreter is Dictionary:
		options = block_interpreter
		block_interpreter = true
	var events := _events()
	var player := events.maps.traveller as WgWalker
	if player == null:
		return
	var cell := events.map_origin_of(player) + Vector2i(x, y)
	await _move_camera(events.tiles.center_of(cell), duration, bool(block_interpreter), options)


## The party's Pokémon chosen in the party menu (variable 43, never set:
## 0); null out of the party.
func _chosen() -> WgPokemon:
	var index := int(value(CHOSEN)) if _story().has_value(CHOSEN) else 0
	return party.at(index) if party != null else null


## The view slides to `place` (game pixels) over `seconds`, the move under
## way stopped.
func _move_camera(place: Vector2, seconds: float, blocks: bool, options: Dictionary) -> void:
	var events := _events()
	var screen: WgScreenService = events.screen
	var player := events.maps.traveller as WgWalker
	if screen == null or player == null:
		_unsupported("moving the camera (no screen)")
		return
	var kind := StringName(str(options.get("distortion", options.get(&"distortion", ""))))
	if kind.is_empty():
		kind = CAMERA_DISTORTIONS[0]
	if not kind in CAMERA_DISTORTIONS:
		_unsupported("the camera's %s" % kind)
		kind = CAMERA_DISTORTIONS[0]
	var from := screen.scroll_offset
	var to := place - player.global_position
	var slide := func(share: float) -> void:
		screen.scroll_by(from.lerp(to, _distorted(kind, share)) - screen.scroll_offset)
	# A new move takes the last one's place, as the reference's.
	var last: Variant = screen.get_meta(CAMERA_MOVE, null)
	if last is Tween and (last as Tween).is_valid():
		(last as Tween).kill()
	var tween := player.create_tween()
	screen.set_meta(CAMERA_MOVE, tween)
	tween.tween_method(slide, 0.0, 1.0, maxf(seconds, 0.0))
	if blocks:
		await tween.finished


## The share of the way gone at `share` of the time, as `kind` distorts it.
static func _distorted(kind: StringName, share: float) -> float:
	if kind == &"SMOOTH_DISTORTION":
		return 1.0 - pow(cos(PI / 2.0 * pow(share, 1.5)), 5.0)
	return share
