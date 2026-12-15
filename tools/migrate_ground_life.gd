## Moves a game from the engine's former footprints and tall grass to the
## particles of the ground (feature 36): a TileSet's `footprints`,
## `front_source` and `rustle` data become `step_particle` data and the
## particles they name.
##
##     godot --headless --path <game> -s res://<engine>/tools/migrate_ground_life.gd -- \
##         <tile set .tres> [<footprints config .json>] [<particles folder>]
##
## - A tile with `footprints` names eight prints (`footprint_<way>_<foot>`), a
##   print (`step_print`) left on foot only (`no_bike_particle`). The config's
##   picture, life and darkness make the game's own prints, in the particles
##   folder (`res://particles/` by default); with none, the engine draws its
##   own.
## - A tile with `rustle` or `front_source` names a particle of tall grass
##   (`tall_grass`, then `tall_grass_2`...), one for each front strip and
##   rustle: the tuft turning through its rustle, its front strip over the
##   walker in it. The tiles it turns through name it too.
## - Every tile decides the particles of its ground (`decides`), as the top
##   tile did.
## - The former data layers go.
extends SceneTree

const Prints := preload("res://addons/wildgrass/particles/prints.gd")

## How long a rustle's frame lasts, in ticks of 60 a second.
const RUSTLE_TICKS := 4
## The data the particles of a ground are.
const GROUND_DATA: Array[String] = ["step_particle", "step_print", "no_bike_particle"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("usage: -- <tile set .tres> [<footprints .json>] [<particles folder>]")
		quit(1)
		return
	var tile_set := load(args[0]) as TileSet
	if tile_set == null:
		printerr("no tile set at %s" % args[0])
		quit(1)
		return
	var footprints := {}
	if args.size() > 1 and not args[1].is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
		footprints = parsed if parsed is Dictionary else {}
	var folder := args[2] if args.size() > 2 else "res://particles/"
	var report := migrate(tile_set, footprints, folder)
	var saved := ResourceSaver.save(tile_set, args[0])
	report.append("tile set saved: %s" % error_string(saved))
	for line in report:
		print(line)
	quit(0 if saved == OK else 1)


## Moves `tile_set` over, writing its particles in `folder`; what was done.
static func migrate(tile_set: TileSet, footprints: Dictionary, folder: String) -> PackedStringArray:
	var report := PackedStringArray()
	for data: Array in [
		["step_particle", TYPE_PACKED_STRING_ARRAY],
		["step_print", TYPE_BOOL],
		["no_bike_particle", TYPE_BOOL],
		["decides", TYPE_PACKED_STRING_ARRAY],
	]:
		if not tile_set.has_custom_data_layer_by_name(data[0]):
			tile_set.add_custom_data_layer()
			var index := tile_set.get_custom_data_layers_count() - 1
			tile_set.set_custom_data_layer_name(index, data[0])
			tile_set.set_custom_data_layer_type(index, data[1])
	var names := PackedStringArray()
	for way in Prints.WAY_NAMES:
		names.append_array(["footprint_%s_0" % way, "footprint_%s_1" % way])
	var own_prints := footprints.has("texture") or footprints.has("life_seconds")
	own_prints = own_prints or footprints.has("darkness") or footprints.has("cell")
	if own_prints:
		report.append_array(write_prints(Prints.make(footprints, tile_set.tile_size.x), folder))
	var grasses: Dictionary[String, String] = {}
	var printed := 0
	var tufts := 0
	for source_index in tile_set.get_source_count():
		var source_id := tile_set.get_source_id(source_index)
		var source := tile_set.get_source(source_id) as TileSetAtlasSource
		if source == null:
			continue
		for tile_index in source.get_tiles_count():
			var coords := source.get_tile_id(tile_index)
			for alternative_index in source.get_alternative_tiles_count(coords):
				var alternative := source.get_alternative_tile_id(coords, alternative_index)
				var tile := source.get_tile_data(coords, alternative)
				if _read(tile_set, tile, "footprints", false) == true:
					tile.set_custom_data("step_particle", names)
					tile.set_custom_data("step_print", true)
					tile.set_custom_data("no_bike_particle", true)
					printed += 1
				var front := int(_read(tile_set, tile, "front_source", 0))
				var rustle: Variant = _read(tile_set, tile, "rustle", [])
				var frames: Array = rustle if rustle is Array else []
				if front > 0 or not frames.is_empty():
					var key := "%d|%s" % [front, _offsets(frames, coords)]
					if not grasses.has(key):
						var grass_name := (
							"tall_grass"
							if grasses.is_empty()
							else "tall_grass_%d" % (grasses.size() + 1)
						)
						grasses[key] = grass_name
						report.append(
							_write(
								grass(front, _offsets(frames, coords), tile_set.tile_size.y),
								folder,
								grass_name
							)
						)
					_name_grass(source, coords, frames, grasses[key])
					tufts += 1
	for source_index in tile_set.get_source_count():
		var source := (
			tile_set.get_source(tile_set.get_source_id(source_index)) as TileSetAtlasSource
		)
		if source == null:
			continue
		for tile_index in source.get_tiles_count():
			var coords := source.get_tile_id(tile_index)
			for alternative_index in source.get_alternative_tiles_count(coords):
				var tile := source.get_tile_data(
					coords, source.get_alternative_tile_id(coords, alternative_index)
				)
				var decides := PackedStringArray(tile.get_custom_data("decides"))
				for data_name in GROUND_DATA:
					if not data_name in decides:
						decides.append(data_name)
				tile.set_custom_data("decides", decides)
	for data_name: String in ["footprints", "front_source", "rustle"]:
		var index := tile_set.get_custom_data_layer_by_name(data_name)
		if index != -1:
			tile_set.remove_custom_data_layer(index)
	report.append("%d tiles of prints, %d of tall grass" % [printed, tufts])
	return report


## Writes `particles` in `folder`; what was written.
static func write_prints(
	particles: Dictionary[String, WgParticle], folder: String
) -> PackedStringArray:
	var report := PackedStringArray()
	for particle_name in particles:
		report.append(_write(particles[particle_name], folder, particle_name))
	return report


## The particle of tall grass: its front strip from source `front` (0: none)
## over its walker, the tuft turning through `offsets` from its own tile,
## halfway into its cell, for cells `size` pixels high.
static func grass(front: int, offsets: Array[Vector2i], size: int) -> WgParticle:
	var made := WgParticle.new()
	var strip := (
		{"tile": {"source": front}, "place": &"center", "z": maxf(1.0, roundf(size / 8.0))}
		if front > 0
		else {}
	)
	var first := {"wait": 7}
	first.merge(strip)
	var actions: Array = [first]
	for offset in offsets:
		actions.append({"ground_tile": offset})
		for _tick in RUSTLE_TICKS - 1:
			actions.append(null)
	actions.append({"ground_tile": Vector2i.ZERO})
	made.enter = _state(actions.size(), actions)
	# Put there, its walker has the strip at once.
	made.stay = _state(1, [strip] if front > 0 else [], true)
	# The front strip over its walker for one more step, as it leaves.
	made.leave = _state(15 if front > 0 else 1, [])
	return made


static func _state(ticks: int, actions: Array, loop := false) -> WgParticleState:
	var made := WgParticleState.new()
	made.ticks = ticks
	made.actions = actions
	made.loop = loop
	return made


## The rustle's frames as moves from the tuft's own tile.
static func _offsets(frames: Array, coords: Vector2i) -> Array[Vector2i]:
	var moves: Array[Vector2i] = []
	for frame: Variant in frames:
		if frame is Vector2i:
			moves.append((frame as Vector2i) - coords)
	return moves


## The tuft at `coords` and the tiles it turns through name `grass_name`.
static func _name_grass(
	source: TileSetAtlasSource, coords: Vector2i, frames: Array, grass_name: String
) -> void:
	for at: Variant in [coords] + frames:
		if at is Vector2i and source.has_tile(at):
			for alternative_index in source.get_alternative_tiles_count(at):
				(
					source
					. get_tile_data(at, source.get_alternative_tile_id(at, alternative_index))
					. set_custom_data("step_particle", PackedStringArray([grass_name]))
				)


static func _read(
	tile_set: TileSet, tile: TileData, data_name: String, fallback: Variant
) -> Variant:
	return (
		tile.get_custom_data(data_name)
		if tile_set.has_custom_data_layer_by_name(data_name)
		else fallback
	)


static func _write(particle: WgParticle, folder: String, particle_name: String) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var path := folder.path_join(particle_name + ".tres")
	var saved := ResourceSaver.save(particle, path)
	return "%s: %s" % [path, error_string(saved)]
