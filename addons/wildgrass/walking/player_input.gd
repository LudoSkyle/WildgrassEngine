## Drives its walker from the input actions of the `movement` config: tap to
## turn, hold to walk, the last direction pressed wins, run while held (or
## always, with `auto_run`); the filter hooks `hold_seconds` and `can_run`
## have their say (a ride's, feature 36), running only while the `movement`
## config's `run_condition` holds, and `step_taken` may take the step
## (the Acro Bike hopping instead); stuck in the deep swamp, it only turns
## until enough turns free it (the `movement` config's `swamp_stuck_chance`
## and `swamp_stuck_turns`, at each step into it, as the reference's); the
## interact action talks to what the walker faces, the menu action opens the
## pause menu, the shortcuts action the registered items' shortcuts; a
## click on the walker's drawing opens the menu too (`player_pointer.gd`).
class_name WgPlayerInput
extends WgWalkerController

const _PlayerPointer := preload("res://addons/wildgrass/walking/player_pointer.gd")

const DIRECTIONS: Dictionary[String, Vector2i] = {
	"up": Vector2i.UP,
	"down": Vector2i.DOWN,
	"left": Vector2i.LEFT,
	"right": Vector2i.RIGHT,
}

## Directions held, in the order they were pressed.
var _held: Array[Vector2i] = []
## The direction acted on; zero at a standstill.
var _active := Vector2i.ZERO
var _held_for := 0.0
## Ignored until released: the way back through the door just used.
var _blocked := Vector2i.ZERO
var _walker: WgWalker
## Turns still needed to free the walker stuck in the deep swamp.
var _stuck := 0
## The walker's steps when it was last checked for the deep swamp.
var _steps := -1


## Stops `walker` running: the rest of the step under way walked, at its
## walking pace and look, as the reference's player a trainer spots. Held,
## the run key runs again from the next step.
static func walk_on(walker: WgWalker) -> void:
	if not walker.is_running:
		return
	walker.is_running = false
	if walker.is_moving:
		walker._pace = walker._step_pace(walker._heading, false)


func _drive(walker: WgWalker, delta: float) -> void:
	_listen(walker)
	var walkers := walker.walkers
	if walkers.is_busy(walker):
		_active = Vector2i.ZERO
		_held_for = 0.0
		return
	for action_key: String in DIRECTIONS:
		var direction := DIRECTIONS[action_key]
		if walkers.is_held(action_key):
			if direction not in _held:
				_held.append(direction)
		else:
			_held.erase(direction)
	if _blocked != Vector2i.ZERO and _blocked not in _held:
		_blocked = Vector2i.ZERO
	var wanted := Vector2i.ZERO
	for index in range(_held.size() - 1, -1, -1):
		if _held[index] != _blocked:
			wanted = _held[index]
			break
	_check_swamp(walker)
	if _hands_over(walker) or wanted == Vector2i.ZERO:
		_active = Vector2i.ZERO
		_held_for = 0.0
		return
	if _stuck > 0:
		# Stuck: a direction it does not face counts a turn, and only turns it.
		if wanted != walker.facing:
			_stuck -= 1
			walker.turn(wanted)
		_active = Vector2i.ZERO
		_held_for = 0.0
		return
	var hold := float(
		walkers.hooks.filter(&"hold_seconds", walkers.movement().hold_seconds, [walker])
	)
	if wanted != _active:
		if _active == Vector2i.ZERO or _held_for < hold:
			walker.turn(wanted)
		if _active == Vector2i.ZERO:
			_held_for = 0.0
		_active = wanted
	_held_for += delta
	if _held_for >= hold:
		if bool(walkers.hooks.filter(&"step_taken", false, [walker, _active])):
			return
		var run := (walkers.auto_run or walkers.is_held("run")) and _may_run(walkers)
		walker.step(_active, run and bool(walkers.hooks.filter(&"can_run", true, [walker])))


func _unhandled_input(event: InputEvent) -> void:
	var walker := get_parent() as WgWalker
	if walker != null and _PlayerPointer.click(event, walker):
		get_viewport().set_input_as_handled()


## True if the `movement` config's `run_condition` holds now (empty:
## always): held or always on, running waits for it.
func _may_run(walkers: WgWalkersService) -> bool:
	var condition := walkers.movement().run_condition
	return condition.is_empty() or walkers.story != null and walkers.story.check(condition)


## At each step into the deep swamp, whether it holds the walker, and for
## how many turns, by the walkers' chance; out of it, free.
func _check_swamp(walker: WgWalker) -> void:
	if walker.step_count == _steps:
		return
	var first := _steps < 0
	_steps = walker.step_count
	_stuck = 0
	if first:
		return
	var movement := walker.walkers.movement()
	var random := walker.walkers.random
	if walker.swamp == 2 and random.randf() < movement.swamp_stuck_chance:
		var turns := movement.swamp_stuck_turns
		_stuck = random.randi_range(turns.x, turns.y)


## Ignores `direction` until its key is released: the way back into a passage
## the player was turned away from.
func block(direction: Vector2i) -> void:
	_blocked = direction
	if _active == direction:
		_active = Vector2i.ZERO
		_held_for = 0.0


## True if the keys go elsewhere this frame: a map changing, a screen open or
## that took them, or the key pressed opens what it stands for (the walker's
## interaction, the menu, the shortcuts, a menu entry). Stops the walker
## before it interacts.
func _hands_over(walker: WgWalker) -> bool:
	var walkers := walker.walkers
	if (
		walkers.maps.is_changing
		or not walkers.screens.stack().is_empty()
		or walkers.screens.took_input()
	):
		return true
	if walkers.is_pressed("interact"):
		_active = Vector2i.ZERO
		_held_for = 0.0
		walkers.interact(walker)
		return true
	if walkers.menu == null:
		return false
	if walkers.is_pressed("menu") and walkers.menu.open() != null:
		return true
	if (
		walkers.is_pressed("shortcuts")
		and (
			walkers.menu.open_shortcuts({"close_action": walkers.movement().actions["shortcuts"]})
			!= null
		)
	):
		return true
	return walkers.menu.open_entry(walkers.menu.pressed_entry())


func _listen(walker: WgWalker) -> void:
	if _walker == walker:
		return
	_walker = walker
	walker.walkers.maps.traveller_arrived.connect(_on_traveller_arrived)


func _on_traveller_arrived(direction: Vector2i, point: Node2D) -> void:
	if _walker.walkers.maps.traveller != _walker or not point is WgDoor:
		return
	_blocked = -direction
	if _active == _blocked:
		_active = Vector2i.ZERO
		_held_for = 0.0
