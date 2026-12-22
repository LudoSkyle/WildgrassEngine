## How the player looks (feature 24): its own sheet, a `WgPlayerLook` (the
## sheet of its state, `walk` or `run`, or its ride's, `surf`, `bike`,
## `acro_bike`, a bike standing `bike_stop`, `acro_bike_stop`, the Acro
## Bike's wheelie `wheelie`, rearing up or coming down `wheelie_start` (its
## four drawings played one way or back), in a swamp `swamp`, `swamp_run`
## or, deep, `sinking` (sinking into it at its first step, its drawings 3 to
## 0; rising out of it at the step out, its drawings 0 to 3, the step
## waiting, as the reference's), a state a script holds (`hold()`), and of
## the trainer played, again whenever either changes), or a sheet a list set
## (RPG Maker's Change Actor Graphic: shown until a look is set, or, with a
## look, until its state changes, as the reference's). Kept by the save.
class_name WgPlayerLookService
extends RefCounted

const _Maps := preload("res://addons/wildgrass/maps/maps.gd")

## The look, or null: the player's own sheet.
var look: WgPlayerLook
## The player's ride: its state is the ride's while it rides (feature 36).
var ride: WgRideService
## The sheet a list set, while `graphic_set`; null: nothing shown.
var graphic: Texture2D
var graphic_set := false
## The state a script holds (`hold()`), shown over every other; empty: none.
var held: StringName = &""
## True: the player is not drawn (RPG Maker's Change Transparent Flag),
## though it walks and meets events. Saved.
var transparent := false

var _maps: _Maps
var _trainer: WgTrainerService
## The traveller whose own sheet `_own` is.
var _owner: WgWalker
var _own: Texture2D
var _state: StringName = &"walk"
## The swamp's depth the look shows: into the deep swamp, the one it came
## from until it arrives.
var _depth := 0
## The pace of the player's steps while a state is held; 0: theirs.
var _held_pace := 0.0
## A release waiting for the sheet animation under way to end, and what it
## calls then.
var _release_waits := false
var _then := Callable()


func _init(maps: _Maps, trainer: WgTrainerService) -> void:
	_maps = maps
	_trainer = trainer


## Shows `made` from now (null: the player's own sheet); a sheet a list set
## goes.
func set_look(made: WgPlayerLook) -> void:
	look = made
	graphic = null
	graphic_set = false
	apply()


## Shows `sheet` (null: nothing) until a look is set or, with a look, its
## state changes.
func show_graphic(sheet: Texture2D) -> void:
	graphic = sheet
	graphic_set = true
	apply()


## Holds `state` until `release()`, as the reference's player states a
## script enters and leaves (climbing a rocky wall): its sheet over the
## walk's, the swamp's and the ride's, and, `pace` above 0, the player's
## steps at `pace` cells a second, over its ride's. It changes the state: a
## sheet a list set before goes, one set while it is held shows until the
## state changes again. Not saved: the script that holds it lets it go as
## it runs; a new game or a load lets it go. A release waiting
## (`release(true)`) is called off: it never lets this one go.
func hold(state: StringName, pace := 0.0) -> void:
	held = state
	_held_pace = pace
	_release_waits = false
	_then = Callable()
	advance()


## Lets the held state go: the walk's, the swamp's or the ride's again, at
## their pace, then calls `then` (if valid). `after_sheet`: once the sheet
## animation under way on the player ends (`play()`), at once if none runs;
## a `hold()` meanwhile calls it off, `then` never called. Nothing to let go
## if none is held.
func release(after_sheet := false, then := Callable()) -> void:
	var player := _maps.traveller as WgWalker
	if after_sheet and player != null and player.is_sheet_animating():
		_release_waits = true
		_then = then
		return
	_let_go(then)


## Plays `columns` of the held state's sheet on the row the player faces,
## `ticks` of 60 a second each, if a state is held and the look has a sheet
## of its own for it; `hold_last`: its last drawing kept while the player
## stands (`WgWalker.animate_sheet`).
func play(columns: Array, ticks: int, hold_last := false) -> void:
	var player := _maps.traveller as WgWalker
	if player != null and not held.is_empty() and _has_own(held):
		_play_columns(player, columns, ticks, {"hold_last": hold_last})


## The `step_pace` filter, after the ride's: the player's steps at the held
## pace.
func held_pace(pace: float, walker: WgWalker, _direction: Vector2i, _running: bool) -> float:
	return _held_pace if _held_pace > 0.0 and walker == _maps.traveller else pace


## Each frame, once every walker has moved: its state from the player's
## step, its sheet shown.
func advance() -> void:
	var player := _maps.traveller as WgWalker
	if player == null:
		return
	if _release_waits and not player.is_sheet_animating():
		_let_go(_then)
		return
	# Running only while it runs: stopped, it stands as it walks.
	var state: StringName = &"run" if player.is_running and player.is_moving else &"walk"
	var depth := player.swamp
	if depth == 2 and player.is_moving and _state != &"sinking":
		depth = _depth
	_depth = depth
	if depth == 1:
		state = &"swamp_run" if state == &"run" else &"swamp"
	elif depth == 2:
		state = &"sinking"
	# Riding: the ride's state; a bike standing, its `_stop` one. Surfing
	# has one state: a sheet a list set stays as the player swims.
	if ride != null and not ride.mode.is_empty():
		state = (
			ride.mode if ride.surfing() or player.is_moving else StringName(ride.mode + "_stop")
		)
		if ride.wheelie == &"up":
			state = &"wheelie"
		elif not ride.wheelie.is_empty():
			state = &"wheelie_start"
	if not held.is_empty():
		state = held
	if state == _state:
		apply()
		return
	var was := _state
	_state = state
	if look != null:
		graphic_set = false
	apply()
	if state == &"wheelie_start" and _has_own(&"wheelie_start"):
		_roll_wheel(player, ride.wheelie == &"lowering", ride.config().wheelie_seconds)
	elif was == &"wheelie_start":
		player.stop_sheet_animation()
	elif state == &"sinking" and _has_own(&"sinking"):
		# Sinking in, its drawings 3 to 0, a step each 6 ticks; it waits.
		_play_columns(player, [3, 2, 1, 0, 0], 6)
		player.wait_for_sheet = true


## Draws the player (false) or not (`transparent`), from now.
func set_transparent(on: bool) -> void:
	transparent = on
	apply()


## Shows the sheet it should on the player's sprite now, drawn unless
## `transparent`.
func apply() -> void:
	var sprite := _sprite()
	var player := _maps.traveller as WgWalker
	if player != null and player.visible == transparent:
		player.visible = not transparent
	if sprite == null or player != null and player.is_posing():
		return
	var wanted := _own
	if graphic_set:
		wanted = graphic
	elif look != null:
		wanted = look.sheet(bool(_trainer.girl) if _trainer != null else false, _state)
	if sprite.sheet != wanted:
		sprite.sheet = wanted


## The trainer card's picture of the one played: the look's `card`; null
## without one.
func card_picture() -> Texture2D:
	if look == null:
		return null
	return look.own_sheet(bool(_trainer.girl) if _trainer != null else false, &"card")


## The `save_summary` hook: a game's card shows the player's sheet as it
## walks (a sheet a list set while it shows), its path; none: "".
func save_summary(summary: Dictionary, _slot: int) -> Dictionary:
	_sprite()
	var shown := _own
	if graphic_set:
		shown = graphic
	elif look != null:
		shown = look.sheet(bool(_trainer.girl) if _trainer != null else false, &"walk")
	summary["character"] = _path(shown)
	return summary


## The `look` part of a saved game: the look's sheets, the sheet set and
## `transparent`.
func state() -> Dictionary:
	var saved := {"graphic_set": graphic_set, "graphic": _path(graphic), "transparent": transparent}
	if look != null:
		for who: String in ["boy", "girl"]:
			var sheets := {}
			var given: Dictionary = look.get(who)
			for state_name: StringName in given:
				sheets[str(state_name)] = _path(given[state_name])
			saved[who] = sheets
	return saved


func restore(saved: Dictionary) -> void:
	look = null
	held = &""
	_held_pace = 0.0
	_release_waits = false
	_then = Callable()
	if saved.get("boy") is Dictionary or saved.get("girl") is Dictionary:
		look = WgPlayerLook.new()
		for who: String in ["boy", "girl"]:
			var given: Variant = saved.get(who, {})
			var sheets: Dictionary[StringName, Texture2D] = {}
			if given is Dictionary:
				for state_name: Variant in given:
					var sheet := _load(str(given[state_name]))
					if sheet != null:
						sheets[StringName(str(state_name))] = sheet
			look.set(who, sheets)
	graphic_set = bool(saved.get("graphic_set", false))
	graphic = _load(str(saved.get("graphic", "")))
	transparent = bool(saved.get("transparent", false))
	apply()


## A new game: the player's own sheet.
func reset() -> void:
	look = null
	graphic = null
	graphic_set = false
	held = &""
	_held_pace = 0.0
	_release_waits = false
	_then = Callable()
	_state = &"walk"
	transparent = false
	apply()


func _let_go(then: Callable) -> void:
	held = &""
	_held_pace = 0.0
	_release_waits = false
	_then = Callable()
	advance()
	if then.is_valid():
		then.call()


## True if the look has a sheet of its own for `state`.
func _has_own(state: StringName) -> bool:
	return (
		look != null
		and look.own_sheet(bool(_trainer.girl) if _trainer != null else false, state) != null
	)


## Plays the four drawings of the rearing sheet across `seconds`, on the row
## the player faces; backwards, coming down. Its last drawing holds till the
## end.
func _roll_wheel(player: WgWalker, backwards: bool, seconds: float) -> void:
	var ticks := maxi(roundi(seconds / 4.0 / WgWalker.SHEET_TICK), 1)
	_play_columns(player, [3, 2, 1, 0, 0] if backwards else [0, 1, 2, 3, 3], ticks)


## The step out of the deep swamp waits while the player rises out of it on
## its `sinking` sheet, its drawings 0 to 3, a step each 6 ticks.
func _on_step_started(from: Vector2i, _to: Vector2i) -> void:
	var player := _owner
	if player == null or player.swamp == 2 or player.swamp_at(from) != 2:
		return
	if not _has_own(&"sinking"):
		return
	var girl := bool(_trainer.girl) if _trainer != null else false
	_play_columns(player, [0, 1, 2, 3, 3], 6, {"sheet": look.sheet(girl, &"sinking")})
	player.hold_step_for_sheet()


## Plays `columns` of the player's sheet on the row it faces, `ticks` each.
func _play_columns(player: WgWalker, columns: Array, ticks: int, options := {}) -> void:
	var shown := player.get_node_or_null(player.sprite) as WgCharacterSprite
	if shown == null:
		return
	var row := shown.rows_order.find(WgWalker.DIRECTION_NAMES[player.facing])
	var cells: Array[Vector2i] = []
	for column: int in columns:
		cells.append(Vector2i(column, maxi(row, 0)))
	player.animate_sheet(cells, ticks, options)


func _sprite() -> WgCharacterSprite:
	var player := _maps.traveller as WgWalker
	if player == null:
		return null
	var sprite := player.get_node_or_null(player.sprite) as WgCharacterSprite
	if player != _owner:
		if is_instance_valid(_owner) and _owner.step_started.is_connected(_on_step_started):
			_owner.step_started.disconnect(_on_step_started)
		_owner = player
		_own = sprite.sheet if sprite != null else null
		player.step_started.connect(_on_step_started)
	return sprite


static func _path(texture: Texture2D) -> String:
	return texture.resource_path if texture != null else ""


static func _load(path: String) -> Texture2D:
	return load(path) as Texture2D if not path.is_empty() and ResourceLoader.exists(path) else null
