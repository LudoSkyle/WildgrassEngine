## A character that walks cell by cell: the root of a character scene. Its
## origin is the centre of its cell.
class_name WgWalker
extends Node2D

## The walker now faces `direction`.
signal turned(direction: Vector2i)
## A step from cell `from` to cell `to` began.
signal step_started(from: Vector2i, to: Vector2i)
## A step ended on `cell`.
signal step_finished(cell: Vector2i)
## The walker started pushing against something in `direction`.
signal bumped(direction: Vector2i)
## The walker was put on `at` at once (`place_at`).
signal placed(at: Vector2i)

const _Engine := preload("res://addons/wildgrass/wildgrass.gd")
const _Walkers := preload("res://addons/wildgrass/walking/walkers.gd")
const _WalkerSheet := preload("res://addons/wildgrass/walking/walker_sheet.gd")
## The z index of a walker drawn on top.
const ON_TOP_Z := 100
## A tick of a sheet animation: RPG Maker's 60 a second.
const SHEET_TICK := _WalkerSheet.TICK
const DIRECTION_NAMES: Dictionary[Vector2i, String] = {
	Vector2i.DOWN: "down",
	Vector2i.UP: "up",
	Vector2i.LEFT: "left",
	Vector2i.RIGHT: "right",
}

@export var facing := Vector2i.DOWN
## 0 is the ground; see the tiles' levels and bridges.
@export var level := 0
## The AnimatedSprite2D, if any.
@export var sprite: NodePath = ^"Sprite"
## Shown while jumping, if present.
@export var shadow: NodePath = ^"Shadow"
## Jumps ledges.
@export var jumps := true
## False: no shadow ever shows under it, its own `Shadow` nor the
## `movement` config's (a Studio event named `§…`).
@export var casts_shadow := true
## Swims: steps onto water (the tile data `water`) and never off it, but
## onto a ledge it jumps (feature 36). The player while surfing. No shadow
## shows under a swimmer.
@export var swims := false
## Slides on ice, down the currents of rapids and down slopes (feature 36).
@export var slides := true
## Blocks no one, and no character blocks it.
@export var through := false
## Walking pace in cells per second; 0: the config's. Running keeps the
## config's.
@export var pace := 0.0
## Shows its reflection over water; off for a Pokémon flying.
@export var reflects := true
## Its ground line below its origin, in pixels: its feet, where water mirrors
## it. -1: it follows the cell, half the map's cell, 8 for cells of 16
## (`ground_line()`). Any other negative is refused: a problem logged, -1's
## used.
@export var ground_offset := -1.0
## Leaves prints: shows the particles of the ground that are prints (tile
## data `step_print`), as the reference's `can_make_footprint`.
@export var prints := true
## On a bike: shows none of the particles of a ground that has none for a
## bike (tile data `no_bike_particle`), as the reference's sand. The player
## while it rides one.
@export var cycles := false
## Shows the particles of the ground it comes onto (tile data
## `step_particle`) and the dust of its landings.
@export var ground_particles := true
## Its walk plays all the time, standing too, at the same cadence whatever its
## pace, as Pokémon do on the map; still while it slides.
@export var always_stepping := false
## Goes through walls (any tile, edge or ledge) as long as there is a map,
## as RPG Maker's `through`; set `through` too to go through walkers.
@export var passes_walls := false
## Keeps its facing when it steps or turns (RPG Maker's direction fix).
@export var fixed_direction := false
## Moves its legs when it walks; else it glides.
@export var walk_animation := true
## Drawn over the map's tiles and walkers.
@export var on_top := false:
	set(value):
		on_top = value
		_place_z()
## Drawn under the walkers of its level, over its ground: something lying
## on the floor (an escalator's steps, a light), whoever walks over it shown
## above. `on_top` wins.
@export var below := false:
	set(value):
		below = value
		_place_z()

## Moves what it shows, its cell unchanged, in game pixels: a scene lifting
## it off the ground.
var look_offset := Vector2.ZERO:
	set(value):
		look_offset = value
		if is_node_ready():
			_lift()
## Moves what it shows too, added to `look_offset`, in game pixels: the
## ride's bob (feature 36), never saved.
var bob_offset := Vector2.ZERO:
	set(value):
		bob_offset = value
		if is_node_ready():
			_lift()
## Moves its shadow, in game pixels.
var shadow_offset := Vector2.ZERO:
	set(value):
		shadow_offset = value
		if is_node_ready():
			_lift()
## False: its shadow never shows.
var shadow_shown := true:
	set(value):
		shadow_shown = value
		if is_node_ready():
			_lift()
## How deep the swamp it steps into is, read from the cell's tile data
## `swamp` as each step or jump starts, as the reference's: 0 out of one, 1
## its border, 2 the deep swamp. Its shadow does not show meanwhile.
var swamp := 0
## True: it takes no step of its own, imposed or not, while a sheet
## animation that ends runs (see `animate_sheet`); false again once one ends.
var wait_for_sheet := false
## How far what it shows is moved from its rest, in game pixels:
## `look_offset`, the ride's bob and the height of a jump under way.
var lifted: Vector2:
	get:
		return _lifted()

## The walkers service: the engine's, unless set before entering the tree.
var walkers: _Walkers
## Decides the next step: the first WgWalkerController child, unless set.
var controller: WgWalkerController
## The cell it stands in, or is stepping from.
var cell: Vector2i:
	get:
		return _cell
var is_moving := false
var is_running := false
var is_jumping := false
var is_sliding := false
## The cell it ends on: the one its step goes to, else its own.
var destination: Vector2i:
	get:
		return _to_cell if is_moving else _cell
## The direction of the step under way; zero at rest.
var heading: Vector2i:
	get:
		return _heading if is_moving else Vector2i.ZERO
## The level its step under way reaches; its own at rest.
var destination_level: int:
	get:
		return _to_level if is_moving else level
## How far its step under way has gone, 0 to 1; 0 at rest.
var step_progress: float:
	get:
		return _progress if is_moving else 0.0
## The pace of its step under way, in cells a second; 0 at rest.
var step_pace: float:
	get:
		return _pace if is_moving else 0.0
## True while `WgWalkers.lead()` starts its step after its leader's, at
## the leader's pace: stairs do not slow it again.
var led_step := false
## How long its step under way lasts, in seconds; 0 at rest.
var step_seconds: float:
	get:
		return _length / _pace if is_moving and _pace > 0.0 else 0.0
## Steps started since it was made.
var step_count := 0

var _cell := Vector2i.ZERO
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _to_cell := Vector2i.ZERO
var _to_level := 0
var _length := 1
var _progress := 0.0
var _pace := 0.0
## The pace its legs keep: its pace out of the swamp it walks in.
var _stride_pace := 0.0
## True: the step under way waits while a sheet animation that ends runs.
var _step_held := false
var _heading := Vector2i.ZERO
## The way down of the slope it stands on (tile data `slope`); zero: none.
var _slope := Vector2i.ZERO
var _pushing := false
var _pushed := false
## True once the step reached halfway into its last cell.
var _entered := false
var _turning := false
var _crossing := false
var _sprite: AnimatedSprite2D
var _shadow: CanvasItem
## The top of the jump under way, px; 0: the config's.
var _jump_height := 0.0
var _sprite_rest := Vector2.ZERO
var _shadow_rest := Vector2.ZERO
## The sheet animation (`animate_sheet`) and the cell it holds.
var _sheet_animation := _WalkerSheet.new(_show_sheet_cell, _rest_on, _sheet_ended)
## Its sheet and the way it faced before a pose (`animate_sheet`'s `sheet`);
## empty: none.
var _before_pose := {}
## The frame its next step from rest starts on: one foot, then the other.
var _next_foot := 1


func _ready() -> void:
	if walkers == null:
		var engine := get_node_or_null(^"/root/Wildgrass") as _Engine
		if engine != null:
			walkers = engine.walkers
	if walkers == null:
		push_error("%s: no walkers service" % name)
		set_process(false)
		return
	_sprite = get_node_or_null(sprite) as AnimatedSprite2D
	if _sprite != null:
		_sprite_rest = _sprite.position
	_shadow = get_node_or_null(shadow) as CanvasItem
	if _shadow != null:
		_shadow.hide()
		if _shadow is Node2D:
			_shadow_rest = (_shadow as Node2D).position
	add_to_group(_Walkers.GROUP)
	walkers.dress(self)
	_lift()
	if controller == null:
		for child: Node in get_children():
			if child is WgWalkerController:
				controller = child
				break
	walkers.maps.traveller_arrived.connect(_on_traveller_arrived)
	walkers.maps.map_changed.connect(_on_map_changed)
	_settle()
	_animate()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and walkers != null:
		walkers.forget(self)


func _process(delta: float) -> void:
	advance(delta)


## Moves on by `delta` seconds: the step under way, then the next ones that a
## slide or the controller starts, with the time left.
func advance(delta: float) -> void:
	# Held while the animation runs as the frame starts: it moves on the next.
	_step_held = _step_held and is_sheet_animation_ending()
	_sheet_animation.advance(delta)
	var left := delta
	for _round in 64:
		if not is_moving:
			if is_sliding:
				if not _slide():
					is_sliding = false
			elif _slides_down(_slope) and _start_step(_slope, _step_pace(_slope, false), false):
				# Standing on a slope: pushed down it, facing as it did.
				is_sliding = true
			elif walkers.is_scripted(self):
				walkers.drive_script(self, left)
			elif controller != null and not waits_for_sheet() and walkers.may_act(self):
				controller._drive(self, left)
			if not is_moving:
				break
		left = _move(left)
		# A step that ended right at the frame's end is followed in this
		# frame too, as the reference's player whose next move starts before
		# it is drawn again: never a frame standing between two steps.
		if left <= 0.0 and is_moving:
			break
	# A scripted walk whose last step just ended ends now, not next frame.
	if not is_moving and walkers.is_scripted(self):
		walkers.drive_script(self, 0.0)
	_pushing = _pushed
	_pushed = false
	_animate()


## Shows `cells` of its sheet in turn (`Vector2i(column, row)`, the rows in
## its sprite's order), each for `ticks` of RPG Maker's 60 a second, the
## first at once; its walking animation is held meanwhile, it faces each
## cell's row. Options: `repeat` (true: for ever; n: n times; else once),
## `last_frame_delay` (the last cell holds its ticks too, when it repeats),
## `reset_at_end` (the first cell shown at the end; else the last stays,
## its column the one it shows at rest), `hold_last` (the last cell shown
## at the end, kept while it stands, until it moves or another animation
## starts or stops: a pose held, as the reference's player fishing),
## `sheet` (a pose: that sheet shown meanwhile, its own and the way it
## faced back at the end). Not saved.
func animate_sheet(cells: Array[Vector2i], ticks: int, options := {}) -> void:
	if cells.is_empty():
		stop_sheet_animation()
		return
	_end_pose()
	var pose := options.get("sheet") as Texture2D
	var shown := _sprite as WgCharacterSprite
	if pose != null and shown != null:
		_before_pose = {"sheet": shown.sheet, "facing": facing}
		shown.sheet = pose
	_sheet_animation.start(cells, ticks, options)
	if is_node_ready():
		_animate()


## Holds the step under way where it is while the sheet animation that ends
## runs (`animate_sheet`), as the reference's player rising out of the deep
## swamp; the step goes on once it ends.
func hold_step_for_sheet() -> void:
	_step_held = true


## True while a sheet animation runs.
func is_sheet_animating() -> bool:
	return _sheet_animation.is_running()


## True while a sheet animation runs that ends: not one repeating for ever.
func is_sheet_animation_ending() -> bool:
	return _sheet_animation.is_ending()


## True while it shows a pose (`animate_sheet`'s `sheet`).
func is_posing() -> bool:
	return not _before_pose.is_empty()


## Ends the sheet animation where it is: its walking animation back.
func stop_sheet_animation() -> void:
	_sheet_animation.stop()
	_end_pose()
	if is_node_ready():
		_animate()


## A pose ended: its own sheet and the way it faced back.
func _end_pose() -> void:
	if _before_pose.is_empty():
		return
	var before := _before_pose
	_before_pose = {}
	var shown := _sprite as WgCharacterSprite
	if shown != null:
		shown.sheet = before["sheet"]
	facing = before["facing"]


## True while it keeps walking into something.
func is_pushing() -> bool:
	return _pushing or _pushed


## Turns in place, if not moving, as the `walker_facing` filter hook lets
## it.
func turn(direction: Vector2i) -> void:
	if not _valid(direction) or is_moving:
		return
	if facing != direction and _facing_for(direction) == direction:
		_turning = true
	_face(direction)


## Faces `target`'s cell (`direction_toward()`); on the walker's own cell,
## stays as it is.
func turn_toward(target: Node2D) -> void:
	var way := direction_toward(walkers.tiles.cell_of(target.global_position))
	if way != Vector2i.ZERO:
		turn(way)


## The way toward `cell`, along the axis it is furthest on, the vertical on
## a tie, as the reference; ZERO on the walker's own cell.
func direction_toward(cell: Vector2i) -> Vector2i:
	var offset := cell - _cell
	if absi(offset.x) > absi(offset.y):
		return Vector2i(signi(offset.x), 0)
	return Vector2i(0, signi(offset.y))


## Its ground line below its origin, in pixels: `ground_offset`, or half the
## map's cell while that is -1.
func ground_line() -> float:
	return walkers.tiles.length(ground_offset, 0.5, "%s's ground_offset" % name)


## The depth of the swamp on `at`: its tile data `swamp`; 0 for none.
func swamp_at(at: Vector2i) -> int:
	var depth: Variant = walkers.tiles.data(at, &"swamp")
	return depth if depth is int else 0


## True if a step in `direction` would start now: free, or a ledge to jump.
func can_step(direction: Vector2i) -> bool:
	var tiles := walkers.tiles
	if jumps and tiles.is_ledge(_cell, direction, level):
		return tiles.can_jump(_cell, direction, level, self)
	return tiles.can_step(_cell, direction, level, self)


## Starts a step in `direction`, running or not, facing it unless `face` is
## false. A diagonal step goes where either way round the corner is free,
## facing to the side only when it faced the other side, as RPG Maker's.
## Across side stairs (tile data `stairs`), a step sideways goes up or down them
## diagonally; onto stairs going on nowhere above, it is refused, no bump.
## Returns false if refused: moving already, a warp under way, or something
## in the way (then `bumped`, unless the `bump` filter hook takes it).
func step(direction: Vector2i, run := false, face := true) -> bool:
	if not _valid(direction, true) or is_moving or walkers.maps.is_changing:
		return false
	if face:
		_face(direction)
	if _is_traveller():
		var door := walkers.door_at(_cell)
		if door != null and door.kind == WgDoor.Kind.EXIT and door.direction == direction:
			walkers.maps.use(door)
			return true
	var way := _across_stairs(direction)
	if way != direction:
		return way != Vector2i.ZERO and _start_step(way, _step_pace(way, run), run)
	if _start_step(direction, _step_pace(direction, run), run):
		return true
	if _is_traveller() and walkers.events != null:
		walkers.events.triggers.touch_there(self, direction)
	if not _pushing and not _pushed and not _bump_taken(direction):
		bumped.emit(direction)
	_pushed = true
	return false


## The pace of a step `direction`: into a swamp, the swamp's (the
## `movement` config's `swamp_paces`), else running, its own, else the
## config's, on stairs slowed (MVE-132), as the `step_pace` filter hook says.
func _step_pace(direction: Vector2i, run: bool) -> float:
	var config := walkers.movement()
	var base := config.run_pace if run else (pace if pace > 0.0 else config.walk_pace)
	_stride_pace = base
	var swamped := config.swamp_pace(swamp_at(_cell + direction))
	if swamped > 0.0:
		base = swamped
	elif not led_step and base > config.stairs_slowest and _slowed_on_stairs(direction):
		base *= config.stairs_factor
	return float(walkers.hooks.filter(&"step_pace", base, [self, direction, run]))


## True if the `bump` filter hook takes the traveller's refused step: a
## moment starts instead of the bump (feature 36), and `bumped` is not sent.
func _bump_taken(direction: Vector2i) -> bool:
	return _is_traveller() and bool(walkers.hooks.filter(&"bump", false, [self, direction]))


func _start_step(direction: Vector2i, pace: float, run: bool) -> bool:
	var tiles := walkers.tiles
	var landing := _cell + direction
	var length := 1
	var next_level := level
	_jump_height = 0.0
	if passes_walls:
		if walkers.maps.map_at(tiles.center_of(landing)) == null:
			return false
	elif direction.x != 0 and direction.y != 0:
		var via := _diagonal_via(direction)
		if via == Vector2i.ZERO:
			return false
		next_level = tiles.level_after(
			_cell + via, direction - via, tiles.level_after(_cell, via, level)
		)
	elif jumps and tiles.is_ledge(_cell, direction, level):
		# A ledge is jumped, never walked onto that way: with nowhere to
		# land, the step is refused.
		if not tiles.can_jump(_cell, direction, level, self):
			return false
		landing += direction
		length = 2
		next_level = tiles.level_after(_cell + direction, direction, level)
		pace = walkers.movement().jump_pace
	elif tiles.can_step(_cell, direction, level, self):
		next_level = tiles.level_after(_cell, direction, level)
	else:
		return false
	is_moving = true
	step_count += 1
	_entered = false
	walkers.walker_left.emit(self, _cell, direction, run and length == 1)
	is_jumping = length == 2
	is_running = run and not is_jumping
	_length = length
	_pace = pace
	_progress = 0.0
	_heading = direction
	_from = tiles.center_of(_cell)
	_to = tiles.center_of(landing)
	_to_cell = landing
	_to_level = next_level
	walkers.hold(self, landing, next_level)
	if (
		slides
		and (
			tiles.data(landing, &"ice") == true
			or current_at(landing) != Vector2i.ZERO
			or _slides_down(slope_at(landing))
		)
	):
		is_sliding = true
	swamp = swamp_at(landing)
	if is_jumping and _shadow != null and _shadow_may_show():
		_shadow.show()
	step_started.emit(_cell, landing)
	walkers.walker_moved.emit(self, landing, &"jump" if is_jumping else &"step")
	return true


## Moves the step on by `delta`; returns the time left once it ends, else 0.
func _move(delta: float) -> float:
	if _step_held:
		return 0.0
	_progress += delta * _pace / _length
	if not _entered and _progress >= 1.0 - 0.5 / _length:
		_entered = true
		walkers.walker_entered.emit(self, _to_cell)
	if _progress < 1.0:
		global_position = _from.lerp(_to, _progress)
		_lift()
		return 0.0
	var left := (_progress - 1.0) * _length / _pace
	_finish_step()
	return left


func _finish_step() -> void:
	# A jump or a slide brings out no wild Pokémon, nor counts (feature 31).
	var counted := not is_jumping and not is_sliding
	# A hop in place is no move: nothing on its cell reacts again.
	var moved := _to_cell != _cell
	var landed := is_jumping
	_cell = _to_cell
	level = _to_level
	_place_z()
	global_position = _to
	is_moving = false
	is_jumping = false
	_lift()
	walkers.settle(self, _cell, level)
	_slope = slope_at(_cell)
	if (
		is_sliding
		and walkers.tiles.data(_cell, &"ice") != true
		and current_at(_cell) == Vector2i.ZERO
		and _slope == Vector2i.ZERO
	):
		is_sliding = false
	step_finished.emit(_cell)
	if _is_traveller():
		walkers.traveller_moved(self, counted, landed)
	if landed:
		walkers.walker_moved.emit(self, _cell, &"landed")
	if _is_traveller() and moved:
		_crossing = true
		walkers.maps.cross()
		_crossing = false
		var door := walkers.door_at(_cell)
		if door != null and door.kind == WgDoor.Kind.CONTACT:
			is_sliding = false
			walkers.maps.use(door)
		elif walkers.events != null and walkers.events.triggers.touch_here(self):
			is_sliding = false
		else:
			walkers.trigger_at(self)
			walkers.encounter_at(self, counted)


## The way a current pushes a walker on `at` (its tile data `current`, as
## rapids, feature 36); zero: none.
func current_at(at: Vector2i) -> Vector2i:
	var found: Variant = walkers.tiles.data(at, &"current")
	return found if found is Vector2i else Vector2i.ZERO


## The way side stairs on `at` go up (its tile data `stairs`, left or
## right); zero: none.
func _stairs_at(at: Vector2i) -> Vector2i:
	var found: Variant = walkers.tiles.data(at, &"stairs")
	return found if found is Vector2i else Vector2i.ZERO


## Where a step `direction` goes across side stairs, as the reference's: a
## step sideways onto stairs going up that way climbs them diagonally,
## refused (zero) unless they go on above; one off stairs going up the other
## way goes down diagonally. Any other step, a step up or down too, its own
## way.
func _across_stairs(direction: Vector2i) -> Vector2i:
	if direction.y != 0:
		return direction
	if _stairs_at(_cell + direction) == direction:
		var up := direction + Vector2i.UP
		return up if _stairs_at(_cell + up) == direction else Vector2i.ZERO
	if _stairs_at(_cell) == -direction:
		return direction + Vector2i.DOWN
	return direction


## True if a step `way` is slowed by stairs, as the reference's: sideways
## (its left or right part), onto stairs going up that way or beside stairs
## going up the other way, as it climbs or comes down them; up or down, onto
## stairs going up or down.
func _slowed_on_stairs(way: Vector2i) -> bool:
	var to := _cell + way
	if way.x == 0:
		return _stairs_at(to).y != 0
	var side := Vector2i(signi(way.x), 0)
	return _stairs_at(to) == side or _stairs_at(to - side) == -side


## The way down a slope on `at` (its tile data `slope`, feature 36); zero:
## none.
func slope_at(at: Vector2i) -> Vector2i:
	var found: Variant = walkers.tiles.data(at, &"slope")
	return found if found is Vector2i else Vector2i.ZERO


## True if a walker that slides is pushed down `slope` (not zero): unless
## the `slope_holds` filter hook holds it there (the player on the bike
## pressing the way up, feature 36).
func _slides_down(slope: Vector2i) -> bool:
	return (
		slides
		and slope != Vector2i.ZERO
		and not bool(walkers.hooks.filter(&"slope_holds", false, [self, slope]))
	)


## A slide's next step: a current's way, facing as the `slide_facing`
## filter hook says (that way by default); a slope's way down, facing it;
## off both, on the way it went.
func _slide() -> bool:
	var push := current_at(_cell)
	if push == Vector2i.ZERO and _slope != Vector2i.ZERO:
		_face(_slope)
		return _start_step(_slope, _pace, false)
	if push == Vector2i.ZERO:
		return _start_step(_heading, _pace, false)
	var facing: Variant = walkers.hooks.filter(&"slide_facing", push, [self])
	_face(facing if facing is Vector2i else push)
	return _start_step(push, _pace, false)


## Puts the walker on `at` of the current map's grid, at once, on `on_level`,
## facing `direction` if not zero: a loaded game, a scene.
func place_at(at: Vector2i, on_level := level, direction := Vector2i.ZERO) -> void:
	level = on_level
	global_position = walkers.tiles.center_of(at)
	_settle()
	if direction != Vector2i.ZERO:
		_face(direction)
	placed.emit(_cell)
	walkers.walker_moved.emit(self, _cell, &"placed")


## Its `z_index`: `ON_TOP_Z` on top, else twice its level, one less below
## its level's walkers (a deck's: drawn after it if later in the tree).
func _place_z() -> void:
	z_index = ON_TOP_Z if on_top else level * 2 - (1 if below else 0)


## Stops any step and takes the cell under the walker, at its centre.
func _settle() -> void:
	is_moving = false
	is_jumping = false
	is_sliding = false
	_lift()
	_cell = walkers.tiles.cell_of(global_position)
	global_position = walkers.tiles.center_of(_cell)
	_place_z()
	walkers.settle(self, _cell, level)
	_slope = slope_at(_cell)


func _on_traveller_arrived(direction: Vector2i, _point: Node2D) -> void:
	if not _is_traveller():
		return
	_settle()
	_face(direction)
	walkers.walker_moved.emit(self, _cell, &"placed")


func _on_map_changed(_map: WgMap) -> void:
	if _is_traveller() and not _crossing:
		_settle()


func _is_traveller() -> bool:
	return walkers.maps.traveller == self


## Jumps by `offset` cells, none for a hop in place, as RPG Maker's jump:
## it faces the way it jumps furthest, and lands on a cell it may stand on,
## else does not jump; `onto_solid` lands on a solid cell too (an Acro Bike
## hop spot, feature 36). `seconds` in the air, `height` px at the top (0:
## the config's). A hop in place sets off nothing under it once landed.
## Returns false if it does not jump.
func jump_by(offset: Vector2i, seconds: float, height := 0.0, onto_solid := false) -> bool:
	if is_moving or walkers.maps.is_changing or seconds <= 0.0:
		return false
	var tiles := walkers.tiles
	var landing := _cell + offset
	if offset != Vector2i.ZERO:
		_face(
			(
				Vector2i(signi(offset.x), 0)
				if absi(offset.x) > absi(offset.y)
				else Vector2i(0, signi(offset.y))
			)
		)
		if walkers.maps.map_at(tiles.center_of(landing)) == null:
			return false
		if not passes_walls and not onto_solid and tiles.is_solid(landing, level):
			return false
		var other := walkers.at(landing, level)
		if not through and other != null and other != self:
			return false
	is_moving = true
	is_jumping = true
	is_running = false
	step_count += 1
	_entered = false
	_length = 1
	_pace = 1.0 / seconds
	_stride_pace = _pace
	_progress = 0.0
	_jump_height = height
	_heading = Vector2i(signi(offset.x), signi(offset.y))
	_from = tiles.center_of(_cell)
	_to = tiles.center_of(landing)
	_to_cell = landing
	_to_level = level
	walkers.hold(self, landing, level)
	swamp = swamp_at(landing)
	if _shadow != null and _shadow_may_show():
		_shadow.show()
	step_started.emit(_cell, landing)
	walkers.walker_moved.emit(self, landing, &"jump")
	return true


func _face(direction: Vector2i) -> void:
	if fixed_direction:
		return
	var way := direction
	if way.x != 0 and way.y != 0:
		if facing == Vector2i(-way.x, 0):
			way = Vector2i(way.x, 0)
		elif facing == Vector2i(0, -way.y):
			way = Vector2i(0, way.y)
		else:
			return
	way = _facing_for(way)
	if facing == way:
		return
	facing = way
	turned.emit(way)


## The way the walker faces when it turns to `way`: the `walker_facing`
## filter hook's say (the ride keeps the player on a rail along it,
## feature 36).
func _facing_for(way: Vector2i) -> Vector2i:
	var wanted: Variant = walkers.hooks.filter(&"walker_facing", way, [self])
	return wanted if wanted is Vector2i else way


func _valid(direction: Vector2i, diagonal := false) -> bool:
	if (
		DIRECTION_NAMES.has(direction)
		or (diagonal and absi(direction.x) == 1 and absi(direction.y) == 1)
	):
		return true
	walkers.log.error(
		&"walking",
		(
			(
				"%s is not a step to a cell around"
				if diagonal
				else "%s is not up, down, left or right"
			)
			% direction
		)
	)
	return false


## The first way round the corner of diagonal `direction` that is free (the
## vertical first, as RPG Maker's), or zero.
func _diagonal_via(direction: Vector2i) -> Vector2i:
	var tiles := walkers.tiles
	for via: Vector2i in [Vector2i(0, direction.y), Vector2i(direction.x, 0)]:
		var rest := direction - via
		if (
			tiles.can_step(_cell, via, level, self)
			and tiles.can_step(_cell + via, rest, tiles.level_after(_cell, via, level), self)
		):
			return via
	return Vector2i.ZERO


func _lifted() -> Vector2:
	var height := 0.0
	if is_jumping:
		height = (
			(_jump_height if _jump_height > 0.0 else walkers.movement().jump_height)
			* 4.0
			* _progress
			* (1.0 - _progress)
		)
	return look_offset + bob_offset - Vector2(0.0, height)


## True if its own `Shadow` may show: it casts one, it is not hidden by a
## script, it neither swims nor sinks in a swamp, it wears no other (the
## `movement` config's, `WgWornShadow`).
func _shadow_may_show() -> bool:
	return (
		casts_shadow and shadow_shown and not swims and swamp == 0 and not has_node(^"WornShadow")
	)


## Raises the sprite along the jump's arc; shows the shadow while in the air.
func _lift() -> void:
	if _sprite != null:
		_sprite.position = _sprite_rest + lifted
	if _shadow != null:
		if _shadow is Node2D:
			(_shadow as Node2D).position = _shadow_rest + shadow_offset
		if not is_jumping or not _shadow_may_show():
			_shadow.hide()


func _animate() -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	if is_sheet_animating():
		_show_cell(_sheet_animation.cell)
		return
	if _sheet_animation.held_cell.x >= 0:
		if not is_moving and not is_jumping:
			_show_cell(_sheet_animation.held_cell)
			return
		_sheet_animation.held_cell = Vector2i(-1, -1)
	var state := "idle"
	if is_jumping:
		state = "jump"
	elif is_moving and walk_animation:
		state = "run" if is_running else "walk"
	elif _pushing:
		state = "walk"
	elif _turning:
		state = "turn"
	if always_stepping and state != "jump":
		_turning = false
		state = "walk"
	state = str(walkers.hooks.filter(&"walker_animation", state, [self]))
	var suffix := "_" + DIRECTION_NAMES[facing]
	var frames := _sprite.sprite_frames
	if state == "turn":
		var turn_name := "turn" + suffix
		if (
			frames.has_animation(turn_name)
			and not (_sprite.animation == turn_name and not _sprite.is_playing())
		):
			_play(turn_name, 1.0)
			return
		_turning = false
		state = "idle"
	if frames.has_animation(state + suffix):
		var scale := 1.0
		if is_moving and not always_stepping:
			scale = _cadence(
				state + suffix,
				(
					_legs_pace()
					/ (
						walkers.movement().run_pace
						if state == "run"
						else walkers.movement().walk_pace
					)
				)
			)
		_play(state + suffix, scale)
	elif state == "idle":
		if frames.has_animation("walk" + suffix):
			_sprite.animation = "walk" + suffix
			_sprite.frame = 0
			_sprite.pause()
	elif frames.has_animation("walk" + suffix):
		_play(
			"walk" + suffix,
			(
				_cadence("walk" + suffix, _legs_pace() / walkers.movement().walk_pace)
				if is_moving and not always_stepping
				else 1.0
			)
		)
	if _legs_still():
		_sprite.pause()


## True while it takes no step of its own: `wait_for_sheet` and a sheet
## animation that ends under way.
func waits_for_sheet() -> bool:
	return wait_for_sheet and is_sheet_animation_ending()


## A sheet animation ended: its step and its own sheet back.
func _sheet_ended() -> void:
	wait_for_sheet = false
	_end_pose()


## Shows `sheet_cell` from now: it faces its row.
func _show_sheet_cell(sheet_cell: Vector2i) -> void:
	var direction := _row_direction(sheet_cell.y)
	if direction != Vector2i.ZERO:
		facing = direction
	if is_node_ready() and _sprite != null and _sprite.sprite_frames != null:
		_show_cell(sheet_cell)


## The direction of row `row` of its sheet, or zero.
func _row_direction(row: int) -> Vector2i:
	var rows: Array[String] = ["down", "left", "right", "up"]
	if _sprite is WgCharacterSprite:
		rows = (_sprite as WgCharacterSprite).rows_order
	if row < 0 or row >= rows.size():
		return Vector2i.ZERO
	return (
		DIRECTION_NAMES.find_key(rows[row])
		if DIRECTION_NAMES.values().has(rows[row])
		else Vector2i.ZERO
	)


## Shows column `sheet_cell.x` of its walk facing its row's way.
func _show_cell(sheet_cell: Vector2i) -> void:
	var direction := _row_direction(sheet_cell.y)
	var walk := "walk_" + DIRECTION_NAMES[direction if direction != Vector2i.ZERO else facing]
	if (
		_sprite.sprite_frames.has_animation(walk)
		and sheet_cell.x < _sprite.sprite_frames.get_frame_count(walk)
	):
		_sprite.animation = walk
		_sprite.frame = sheet_cell.x
		_sprite.pause()


## A sheet animation ended on column `column`: the one it shows at rest,
## for a walker that has one.
func _rest_on(_column: int) -> void:
	pass


## The pace its legs keep: in a swamp, the one it would have out of it, as
## the reference's, whose drawings go by the walker's own speed.
func _legs_pace() -> float:
	return _stride_pace if swamp > 0 and _stride_pace > 0.0 else _pace


## The speed `animation_name` plays at while moving: the movement config's
## cadence at its pace, else `scale` (the pace's ratio to the walk's).
func _cadence(animation_name: String, scale: float) -> float:
	var drawings := walkers.movement().drawings_at(_legs_pace())
	var own := _sprite.sprite_frames.get_animation_speed(animation_name)
	return drawings / own if drawings > 0.0 and own > 0.0 else scale


## True while its legs stay still: sliding.
func _legs_still() -> bool:
	return is_sliding


## Plays `animation_name` at `speed`. A step's animation (walk, run)
## started from rest starts on a foot, the other one than last time, not on
## the standing drawing the cycle begins with: the reference's character
## stands still a moment at each step's start, as if it slid. One started
## while another step's plays (a turn, walk to run) goes on where it was.
func _play(animation_name: String, speed: float) -> void:
	_sprite.speed_scale = speed
	if _sprite.animation == animation_name and _sprite.is_playing():
		return
	var was_stepping := _sprite.is_playing() and _is_step(_sprite.animation)
	var kept_frame := _sprite.frame
	var kept_progress := _sprite.frame_progress
	_sprite.play(animation_name)
	var count := _sprite.sprite_frames.get_frame_count(animation_name)
	if always_stepping or not _is_step(animation_name) or count < 4:
		return
	if was_stepping:
		_sprite.set_frame_and_progress(kept_frame % count, kept_progress)
	else:
		_sprite.frame = _next_foot
		_next_foot = 4 - _next_foot


static func _is_step(animation_name: StringName) -> bool:
	return animation_name.begins_with("walk_") or animation_name.begins_with("run_")
