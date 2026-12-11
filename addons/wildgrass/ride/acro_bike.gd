## The Acro Bike's tricks (feature 36), as the reference's: the wheelie, the
## hops and the hop spots. The ride owns it and tells it its mode and
## config each frame.
##
## The movement's `run` action held (the reference's B) rears the player up
## onto its back wheel, held still `wheelie_seconds` meanwhile; released,
## not hopping nor in the air, it comes down the same way. Still and held
## `hop_wait`, it hops in place, then again each `hop_every` on the ground
## while held. Hopping, a way pressed hops a cell that way where a step could
## go or onto a hop spot, two over a ledge; onto ice, a current or a slope
## it steps. On a hop spot (tile data `hop`), standing, it hops in place by
## itself each `hop_every`, held on the bike meanwhile (`on_spot`). Above
## the ground, it hops onto a rail any way (`rails.gd`).
extends RefCounted

const _Tiles := preload("res://addons/wildgrass/tiles/tiles.gd")
const _Walkers := preload("res://addons/wildgrass/walking/walkers.gd")
const _Rails := preload("res://addons/wildgrass/ride/rails.gd")

## `&""` on both wheels, `&"rising"` onto the back one, `&"up"` on it,
## `&"lowering"` back down.
var wheelie := &""
## True while the player stands on a hop spot on the Acro Bike: the ride
## holds it on the bike.
var on_spot := false

var _tiles: _Tiles
var _walkers: _Walkers
var _rails: _Rails
## Hopping (the reference's bunny hop): a way pressed hops.
var _hopping := false
## Seconds counted toward the next hop.
var _count := 0.0
var _wheel_time := 0.0
## The hold keeping the player still while it rears up or comes down.
var _hold := 0


func _init(tiles: _Tiles, walkers: _Walkers, rails: _Rails) -> void:
	_tiles = tiles
	_walkers = walkers
	_rails = rails


## Each frame: `mode` is the ride's. Off the Acro Bike, all ends.
func advance(player: WgWalker, mode: StringName, rules: WgRideConfig, delta: float) -> void:
	if mode != &"acro_bike" or player == null:
		reset(player)
		return
	if wheelie == &"rising" or wheelie == &"lowering":
		_wheel_time += delta
		if _wheel_time < rules.wheelie_seconds:
			return
		_walkers.release(player, _hold)
		_hold = 0
		wheelie = &"up" if wheelie == &"rising" else &""
	if not _acts(player):
		return
	var run := _walkers.is_held("run")
	if _way_pressed() == Vector2i.ZERO:
		on_spot = _tiles.data(player.cell, &"hop") == true
		if on_spot:
			_hop_in_place(player, delta, rules.hop_every, rules)
		elif run:
			if _hop_in_place(player, delta, rules.hop_every if _hopping else rules.hop_wait, rules):
				_hopping = true
		else:
			_hopping = false
	elif _hopping:
		_count += delta
	# The wheelie follows the run action, once the player moved or not.
	if wheelie.is_empty() and run:
		_turn_wheel(player, &"rising")
	elif wheelie == &"up" and not run and not player.is_jumping and not _hopping:
		_turn_wheel(player, &"lowering")


## The `step_taken` filter, for the player on the Acro Bike, at each cell
## it rides on: the run action pressed or released rears it up or brings it
## down there instead (true: taken). Hopping, its step `direction` is a hop
## once it waited `hop_every` on the ground (true: taken, a hop or a wait);
## where it cannot hop, it steps (false).
func take_step(player: WgWalker, direction: Vector2i, rules: WgRideConfig) -> bool:
	var run := _walkers.is_held("run")
	if wheelie.is_empty() and run:
		_turn_wheel(player, &"rising")
		return true
	if wheelie == &"up" and not run and not _hopping:
		_turn_wheel(player, &"lowering")
		return true
	if not _hopping:
		return false
	var cells := _hop_cells(player, direction)
	if cells == 0:
		return false
	if _count < rules.hop_every:
		return true
	_count = 0.0
	var spot: bool = cells == 1 and _tiles.data(player.cell + direction, &"hop") == true
	player.jump_by(direction * cells, rules.hop_seconds[cells], 0.0, spot)
	return true


## Back on both wheels, not hopping, off any hop spot; the player let go.
func reset(player: WgWalker) -> void:
	if _hold != 0 and player != null:
		_walkers.release(player, _hold)
	_hold = 0
	wheelie = &""
	on_spot = false
	_hopping = false
	_count = 0.0
	_wheel_time = 0.0


## Counts `delta` toward a hop in place after `wait`; true if it hopped.
## None on ice, a current or a slope.
func _hop_in_place(player: WgWalker, delta: float, wait: float, rules: WgRideConfig) -> bool:
	if _slippery(player.cell):
		return false
	_count += delta
	if _count < wait:
		return false
	_count = 0.0
	return player.jump_by(Vector2i.ZERO, rules.hop_seconds[0])


## The cells a hop `direction` goes: two over a ledge it may jump, one onto
## a hop spot (on the ground), a rail (above it) or a cell it could step
## onto on its level; 0 where it cannot hop, onto ice, a current or a slope.
func _hop_cells(player: WgWalker, direction: Vector2i) -> int:
	var cell := player.cell
	var level := player.level
	if direction == Vector2i.ZERO or _slippery(cell + direction):
		return 0
	if _rails.can_hop_onto(cell, direction, level):
		return 1
	if _tiles.is_ledge(cell, direction, level):
		return 2 if _tiles.can_jump(cell, direction, level, player) else 0
	if _tiles.level_after(cell, direction, level) != level:
		return 0
	if level == 0 and _tiles.data(cell + direction, &"hop") == true:
		return 1
	return 1 if _tiles.can_step(cell, direction, level, player) else 0


func _slippery(cell: Vector2i) -> bool:
	return (
		_tiles.data(cell, &"ice") == true
		or (
			_tiles.data(cell, &"current") is Vector2i
			and _tiles.data(cell, &"current") != Vector2i.ZERO
		)
		or _tiles.data(cell, &"slope") is Vector2i and _tiles.data(cell, &"slope") != Vector2i.ZERO
	)


func _turn_wheel(player: WgWalker, phase: StringName) -> void:
	wheelie = phase
	_wheel_time = 0.0
	_hold = _walkers.occupy(player, self)


## True if the player acts by its own input now, standing: not moving nor
## sliding, no script walking it, nothing holding it, no warp under way, no
## screen open.
func _acts(player: WgWalker) -> bool:
	return (
		not player.is_moving
		and not player.is_sliding
		and not player.passes_walls
		and not _walkers.is_scripted(player)
		and not _walkers.is_busy(player)
		and not _walkers.maps.is_changing
		and (_walkers.screens == null or _walkers.screens.stack().is_empty())
	)


## The way the player presses now; zero: none.
func _way_pressed() -> Vector2i:
	for action_key: String in WgPlayerInput.DIRECTIONS:
		if _walkers.is_held(action_key):
			return WgPlayerInput.DIRECTIONS[action_key]
	return Vector2i.ZERO
