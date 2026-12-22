# gdlint: disable=max-public-methods
# Studio's script API: each public method is a word Studio's scripts call.
## A character's steps and turns as Studio's scripts call them on it
## (`Game_Character`): each the move route's step of that name
## (`WgMoveStep`), forced at once as a route of one step passed over when
## blocked (`Wildgrass.events.routes.force_route`); whether it goes through
## others, its lock while a list runs, the cell and the event it faces.
## `studio_character.gd` extends it. The Studio layer's; nothing of the
## engine depends on it.
extends RefCounted

## The engine's character.
var walker: WgWalker
## It goes through walls and characters (`through`), as its route's
## `THROUGH_ON` sets it.
var through: bool:
	get:
		return walker.through
	set(value):
		walker.through = value

var _events: WeakRef


func _init(moved: WgWalker, events: WgEventsService) -> void:
	walker = moved
	_events = weakref(events)


## A step down, left, right or up: turned that way first; with
## `turn_enabled` false, as it faces, stepping only if it can (`move_down`…).
func move_down(turn_enabled := true) -> void:
	_move(WgMoveStep.Kind.MOVE_DOWN, Vector2i.DOWN, turn_enabled)


func move_left(turn_enabled := true) -> void:
	_move(WgMoveStep.Kind.MOVE_LEFT, Vector2i.LEFT, turn_enabled)


func move_right(turn_enabled := true) -> void:
	_move(WgMoveStep.Kind.MOVE_RIGHT, Vector2i.RIGHT, turn_enabled)


func move_up(turn_enabled := true) -> void:
	_move(WgMoveStep.Kind.MOVE_UP, Vector2i.UP, turn_enabled)


## A step aslant (`move_lower_left`…), as a move route's.
func move_lower_left() -> void:
	_route(WgMoveStep.Kind.MOVE_LOWER_LEFT)


func move_lower_right() -> void:
	_route(WgMoveStep.Kind.MOVE_LOWER_RIGHT)


func move_upper_left() -> void:
	_route(WgMoveStep.Kind.MOVE_UPPER_LEFT)


func move_upper_right() -> void:
	_route(WgMoveStep.Kind.MOVE_UPPER_RIGHT)


## A step at random, away from the player, backward (`move_random`,
## `move_away_from_player`, `move_backward`), as a move route's.
func move_random() -> void:
	_route(WgMoveStep.Kind.MOVE_RANDOM)


func move_away_from_player() -> void:
	_route(WgMoveStep.Kind.MOVE_AWAY_FROM_PLAYER)


func move_backward() -> void:
	_route(WgMoveStep.Kind.MOVE_BACKWARD)


## A step the way it faces; nothing while it moves (the surf's own step).
func move_forward() -> void:
	walker.step(walker.facing)


## A step toward the player, as a move route's: along the longer way, either
## at random when they are as long; none on the player's cell.
func move_toward_player() -> void:
	_route(WgMoveStep.Kind.MOVE_TOWARD_PLAYER)


## A jump of `x_plus` columns and `y_plus` rows (`jump`), as a move route's;
## `follow_move`, the reference's followers jumping behind, is the engine's
## followers' own.
func jump(x_plus: int, y_plus: int, _follow_move := true) -> void:
	_route(WgMoveStep.Kind.JUMP, Vector2i(x_plus, y_plus))


## Turns down, left, right, up, a quarter right, left, either, half round,
## at random, toward or away from the player (`turn_down`…), as a move
## route's: not while its direction is fixed.
func turn_down() -> void:
	_route(WgMoveStep.Kind.TURN_DOWN)


func turn_left() -> void:
	_route(WgMoveStep.Kind.TURN_LEFT)


func turn_right() -> void:
	_route(WgMoveStep.Kind.TURN_RIGHT)


func turn_up() -> void:
	_route(WgMoveStep.Kind.TURN_UP)


func turn_right_90() -> void:
	_route(WgMoveStep.Kind.TURN_RIGHT_90)


func turn_left_90() -> void:
	_route(WgMoveStep.Kind.TURN_LEFT_90)


func turn_180() -> void:
	_route(WgMoveStep.Kind.TURN_180)


func turn_right_or_left_90() -> void:
	_route(WgMoveStep.Kind.TURN_RIGHT_OR_LEFT_90)


func turn_random() -> void:
	_route(WgMoveStep.Kind.TURN_RANDOM)


func turn_toward_player() -> void:
	_route(WgMoveStep.Kind.TURN_TOWARD_PLAYER)


func turn_away_from_player() -> void:
	_route(WgMoveStep.Kind.TURN_AWAY_FROM_PLAYER)


## Turns toward `character`, Studio's view of one or the engine's
## (`turn_toward_character`).
func turn_toward_character(character: Variant) -> void:
	var other := _walker_of(character)
	if other != null:
		walker.turn_toward(other)


## An event faces the player and keeps still while a list runs (`lock`):
## the engine's lock of an event; `unlock` turns it back. The player is
## never locked (`lock?` false).
func lock() -> void:
	var events: WgEventsService = _events.get_ref()
	if walker is WgEvent and events != null:
		(walker as WgEvent).lock(events.maps.traveller)


func unlock() -> void:
	if walker is WgEvent:
		(walker as WgEvent).unlock()


func locked() -> bool:
	return walker is WgEvent and (walker as WgEvent).is_locked()


## The cell it faces, `[x, y]` from its map's origin (`front_tile`).
func front_tile() -> Array[int]:
	var front := walker.cell + walker.facing - _origin()
	return [front.x, front.y]


## The event of its map on the cell it faces, at its level, Studio's view
## of it (`front_tile_event`); null if none.
func front_tile_event() -> Variant:
	var found := _front_event()
	return (get_script() as GDScript).new(found, _events.get_ref()) if found != null else null


## That event's number (`front_tile_event_id`); 0 if none.
func front_tile_event_id() -> int:
	var found := _front_event()
	return found.event_id if found != null else 0


## Turns toward the event the main list runs for (`look_this_event`), as
## the reference's; none, nothing.
func look_this_event() -> void:
	var events: WgEventsService = _events.get_ref()
	var running: WgEvent = events.main.event if events != null and events.main != null else null
	if running != null and running != walker:
		turn_toward_character(running)


static func _walker_of(character: Variant) -> WgWalker:
	if character is WgWalker:
		return character
	if character is RefCounted and (character as RefCounted).get(&"walker") is WgWalker:
		return (character as RefCounted).get(&"walker")
	return null


func _origin() -> Vector2i:
	var events: WgEventsService = _events.get_ref()
	return events.map_origin_of(walker) if events != null else Vector2i.ZERO


func _front_event() -> WgEvent:
	var events: WgEventsService = _events.get_ref()
	if events == null:
		return null
	var front := walker.cell + walker.facing
	for event in events.events_of(events.maps.current):
		if event.cell == front and event.level == walker.level:
			return event
	return null


func _move(kind: WgMoveStep.Kind, way: Vector2i, turn_enabled: bool) -> void:
	if turn_enabled:
		_route(kind)
	else:
		walker.step(way, false, false)


func _route(kind: WgMoveStep.Kind, offset := Vector2i.ZERO) -> void:
	var events: WgEventsService = _events.get_ref()
	if events == null:
		return
	var step := WgMoveStep.new()
	step.kind = kind
	step.offset = offset
	var route := WgMoveRoute.new()
	route.steps.append(step)
	route.skippable = true
	events.routes.force_route(walker, route)
