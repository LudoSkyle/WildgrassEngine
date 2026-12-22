## A walker in line behind another: it replays its leader's steps, one
## behind, through anything. The followers service sets its leader. A
## Pokémon's shows its species' `character` sheet.
class_name WgFollower
extends WgWalker

## The Pokémon it shows, if one: set by the followers service.
var species: StringName = &""
var form := 0
var shiny := false
var female := false
## The party's Pokémon it is, if one (`WgFollowersService.follow_party`).
var party_pokemon: WgPokemon
## False: the saved game leaves it out, whoever added it adding it again.
var saved := true
## True: it stays where it is as its leader steps
## (`WgFollowersService.held`). No longer, it stays until its leader's next
## step.
var held := false:
	set(value):
		if held == value:
			return
		held = value
		if not held and is_instance_valid(leader):
			_stray_cue = leader.step_count

## Who it follows: the traveller, or the follower before it in the line.
var leader: WgWalker:
	set(value):
		if leader == value:
			return
		if is_instance_valid(leader) and leader.step_started.is_connected(_on_leader_step):
			leader.step_started.disconnect(_on_leader_step)
		leader = value
		_last = {}
		if leader != null:
			leader.step_started.connect(_on_leader_step)
			process_priority = leader.process_priority + 1

## The leader's last step: {from, to, level, direction, run, jump, slide}.
var _last := {}
## The leader's step its replay keeps pace with.
var _cue := -1
## Its own step that replays the leader's: another step (a script's) is no
## replay.
var _replay_step := -1
var _replaying := false
var _sliding_replay := false
## The leader's step count when a script first stepped it out of the line;
## -1: in line.
var _stray_cue := -1


func _init() -> void:
	through = true
	step_started.connect(_on_own_step)


## Moves on with its leader: a replay keeps exactly to the leader's step.
func advance(delta: float) -> void:
	_replaying = _replaying and is_moving and step_count == _replay_step
	if _replaying:
		if is_instance_valid(leader) and leader.is_moving and leader.step_count == _cue:
			delta = maxf(0.0, (leader.step_progress - _progress) * _length / _pace)
		else:
			delta = maxf(delta, (1.0 - _progress) * _length / _pace)
	super.advance(delta)
	_replaying = _replaying and is_moving and step_count == _replay_step
	if not is_moving:
		_keep_in_place()


## Shows `species_form`'s `character` sheet on its sprite, if it is a
## WgCharacterSprite; a game's follower with another sprite overrides it.
## Returns false without a sheet.
func _dress(species_form: WgSpeciesForm, is_shiny: bool, is_female: bool) -> bool:
	var sheet := species_form.picture(&"character", is_shiny, is_female)
	var drawn := get_node_or_null(sprite) as WgCharacterSprite
	if sheet == null or drawn == null:
		return false
	drawn.sheet = sheet
	return true


## Ends its step where it goes and shows: out of the line.
func stop() -> void:
	if is_moving:
		_progress = 1.0
		_move(0.0)
	_replaying = false
	show()


## Puts it on `at` hidden, where it shows once its leader steps off.
func wait_at(at: Vector2i, on_level: int, direction: Vector2i) -> void:
	_replaying = false
	_last = {}
	_stray_cue = -1
	# Hidden first: put there, it shows nothing of the ground.
	hide()
	_place(at, on_level, direction)


## Puts it on `at`, shown, facing `direction`, as if it had just stepped
## there behind its leader on `ahead`: its leader's next step, it steps onto
## `ahead`.
func stand_at(at: Vector2i, ahead: Vector2i, on_level: int, direction: Vector2i) -> void:
	_replaying = false
	_stray_cue = -1
	_place(at, on_level, direction)
	show()
	var way := ahead - at
	_last = {
		"from": at,
		"to": ahead,
		"level": on_level,
		"direction": Vector2i(signi(way.x), signi(way.y)),
		"run": false,
		"jump": false,
		"slide": false,
	}


## Puts it on `at`, shown, out of the line: it stays there until its
## leader's next step, as one a script moved.
func stay_at(at: Vector2i, on_level := level, direction := Vector2i.ZERO) -> void:
	_replaying = false
	_last = {}
	place_at(at, on_level, direction)
	show()
	if is_instance_valid(leader):
		_stray_cue = leader.step_count


func _on_leader_step(from: Vector2i, to: Vector2i) -> void:
	if held:
		_last = {}
		return
	var previous := _last
	_last = {
		"from": from,
		"to": to,
		"level": leader.destination_level,
		"direction": leader.heading,
		"run": leader.is_running,
		"jump": leader.is_jumping,
		"slide": leader._legs_still(),
	}
	if not is_inside_tree() or walkers.is_scripted(self):
		return
	_stray_cue = -1
	if is_moving:
		_progress = 1.0
		_move(0.0)
	if _cell == from:
		show()
		return
	if visible and previous.get("to") == from and previous.get("from") == _cell:
		_replay(previous, leader.step_seconds)
		return
	# Out of place: it goes where its leader steps off, as on arrival.
	_place(from, leader.level, leader.facing)
	show()


## Starts the step `step` of its leader, lasting `seconds`.
func _replay(step: Dictionary, seconds: float) -> void:
	var to: Vector2i = step["to"]
	var direction: Vector2i = step["direction"]
	var tiles := walkers.tiles
	_face(direction)
	is_moving = true
	step_count += 1
	_entered = false
	walkers.walker_left.emit(self, _cell, direction, step["run"])
	is_jumping = step["jump"]
	is_running = step["run"]
	_sliding_replay = step["slide"]
	_length = maxi(1, absi(to.x - _cell.x) + absi(to.y - _cell.y))
	_pace = _length / maxf(seconds, 0.001)
	_progress = 0.0
	_heading = direction
	_from = tiles.center_of(_cell)
	_to = tiles.center_of(to)
	_to_cell = to
	_to_level = step["level"]
	walkers.hold(self, to, _to_level)
	if is_jumping and _shadow != null:
		_shadow.show()
	_replaying = true
	_replay_step = step_count
	_cue = leader.step_count
	step_started.emit(_cell, to)
	walkers.walker_moved.emit(self, to, &"jump" if is_jumping else &"step")


## Standing still beside its leader standing still, it faces it; elsewhere,
## out of place, it waits on its leader's cell.
func _keep_in_place() -> void:
	if (
		held
		or not is_instance_valid(leader)
		or leader.is_moving
		or not is_inside_tree()
		or walkers.is_scripted(self)
	):
		return
	# Its leader still where it was when a script stepped it away: it stays
	# where the script left it, as the reference's follower a route moved.
	if _stray_cue >= 0 and leader.step_count == _stray_cue:
		return
	var at := leader.cell
	if _cell == at:
		# Waiting there: on its leader's level, as a loaded game puts it.
		if not visible and level != leader.level:
			_place(at, leader.level, leader.facing)
		return
	if not (_last.get("to") == at and _last.get("from") == _cell):
		wait_at(at, leader.level, leader.facing)
		return
	if visible:
		turn_toward(leader)


## A step of its own, not a replay: the first takes it out of the line,
## shown.
func _on_own_step(_from: Vector2i, _to: Vector2i) -> void:
	var replay := _replaying and step_count == _replay_step
	if not replay and _stray_cue < 0 and is_instance_valid(leader):
		_stray_cue = leader.step_count
		show()


func _legs_still() -> bool:
	return is_sliding or (_replaying and _sliding_replay)


## Puts it on `at` as `place_at` does, at its leader's height.
func _place(at: Vector2i, on_level: int, direction: Vector2i) -> void:
	if leader != null:
		height = leader.height
	place_at(at, on_level, direction)
