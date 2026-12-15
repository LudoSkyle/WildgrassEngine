## The particles of the ground (feature 22, step 6; feature 36), as the
## reference's splashes, prints and dust: what a cell shows on a walker
## that comes onto it, said by its tile data.
## - `step_particle` (PackedStringArray): the particle shown as a walker
##   steps, jumps or is put onto the cell; one name, or four by the way it
##   faces: down, left, right, up; or eight, two a way, the walker's leading
##   foot changing at each one shown.
## - `step_print` (bool): that particle is a print, left only by a walker
##   whose `prints` is on.
## - `no_bike_particle` (bool): none for a walker on a bike (`cycles`).
## - `landing_particle` (String): what a jump landing on the cell shows,
##   instead of the movement config's `landing_particle`.
## On water (`water`), only a swimmer shows them; a walker hidden, or whose
## `ground_particles` is off, none. A walker put on a cell (a map shown, an
## arrival) shows its particle already there: from its `stay`, silent.
extends RefCounted

const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _Walkers := preload("res://addons/wildgrass/walking/walkers.gd")
## The ways of a four-name `step_particle`, in its order.
const WAYS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]

## The particles service, held weakly: it holds this.
var _particles: WeakRef
var _walkers: _Walkers
## A walker's instance id -> true when its next print leads with the other
## foot.
var _feet: Dictionary[int, bool] = {}


func _init(particles: WgParticlesService, hooks: _Hooks, walkers: _Walkers) -> void:
	_particles = weakref(particles)
	_walkers = walkers
	walkers.walker_moved.connect(_on_walker_moved)
	hooks.add(&"map_loaded", &"wildgrass_ground_particles", _on_map_loaded)


## The particle `walker` shows coming onto `cell` (`how`, as the walkers'
## `walker_moved` says); empty: none.
func particle_for(walker: WgWalker, cell: Vector2i, how: StringName) -> StringName:
	var tiles := _walkers.tiles
	if (
		not walker.ground_particles
		or not walker.is_visible_in_tree()
		or (tiles.data(cell, &"water") == true and not walker.swims)
	):
		return &""
	if how == &"landed":
		var landing: Variant = tiles.data(cell, &"landing_particle")
		return StringName(
			(
				landing
				if landing is String and not (landing as String).is_empty()
				else _walkers.movement().landing_particle
			)
		)
	var names: Variant = tiles.data(cell, &"step_particle")
	var listed := PackedStringArray(names) if names is PackedStringArray else PackedStringArray()
	if (
		listed.is_empty()
		or (tiles.data(cell, &"step_print") == true and not walker.prints)
		or (tiles.data(cell, &"no_bike_particle") == true and walker.cycles)
	):
		return &""
	if listed.size() < WAYS.size():
		return StringName(listed[0])
	var way := maxi(WAYS.find(walker.facing), 0)
	if listed.size() < WAYS.size() * 2:
		return StringName(listed[way])
	return StringName(listed[way * 2 + (1 if _feet.get(walker.get_instance_id(), false) else 0)])


func _on_walker_moved(walker: WgWalker, cell: Vector2i, how: StringName) -> void:
	_show(walker, cell, how, &"stay" if how == &"placed" else &"enter")


## Each walker of `map` shows the particle of its cell, already there.
func _on_map_loaded(map: WgMap) -> void:
	for walker in _walkers.all():
		if _Walkers.map_of(walker) == map:
			_show(walker, walker.cell, &"placed", &"stay")


func _show(walker: WgWalker, cell: Vector2i, how: StringName, state: StringName) -> void:
	var particles := _particles.get_ref() as WgParticlesService
	var id := particle_for(walker, cell, how)
	if particles == null or id.is_empty():
		return
	if state == &"stay":
		# Put there again, it keeps the one it shows.
		for item in particles.shown:
			if (
				item.walker == walker
				and item.cell == cell
				and item.options.get("ground", false)
				and not item.ended
			):
				return
	var key := walker.get_instance_id()
	for gone: int in _feet.keys():
		if not is_instance_id_valid(gone):
			_feet.erase(gone)
	_feet[key] = not _feet.get(key, false)
	var layer := _walkers.tiles.layer_at(
		cell, &"landing_particle" if how == &"landed" else &"step_particle"
	)
	particles.show(walker, id, {"state": state, "ground": true, "layer": layer})
