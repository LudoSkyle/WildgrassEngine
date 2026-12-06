## What a character sees of the player (feature 21): a trainer's sight, as
## RPG Maker's trainers see, and where the player stands from a character.
## The events service owns it; it holds the service weakly.
extends RefCounted

var _service: WeakRef


func _init(service: WgEventsService) -> void:
	_service = weakref(service)


## True if `watcher` sees the player, as RPG Maker's trainers do: the
## player within `reach` cells ahead of it (its own cell counted) on its
## level, and the first cell it could not step from, going ahead, next to
## the player's. `side`: in a band that wide on each side, the way blocked
## somewhere or the watcher through. The action key, pressed by the player
## facing it, is seen too.
func sees_player(watcher: WgWalker, reach: int, side := 0) -> bool:
	var player := _events().maps.traveller as WgWalker
	if player == null or watcher == null or player == watcher:
		return false
	var off := watcher.cell - player.cell
	if absi(off.x) > reach or absi(off.y) > reach or watcher.level != player.level:
		return false
	if Input.is_action_just_pressed(&"ui_accept") and player.cell + player.facing == watcher.cell:
		return true
	var cells := _cells_ahead(watcher, reach, side)
	if not player.cell in cells:
		return false
	return _sight_reaches(watcher, player, cells, side)


## True if the player is on the line `direction` from `watcher`, at most
## `reach` cells, whatever stands between.
func player_in_line(watcher: WgWalker, reach: int, direction: Vector2i) -> bool:
	var off: Variant = _player_offset(watcher)
	if off == null:
		return false
	var along: int = off.x * direction.x + off.y * direction.y
	return off - direction * along == Vector2i.ZERO and along >= 0 and along <= reach


## True if the player is at most `size.x` cells across and `size.y` along
## from `watcher`.
func player_in_rect(watcher: WgWalker, size: Vector2i) -> bool:
	var off: Variant = _player_offset(watcher)
	return off != null and absi(off.x) <= size.x and absi(off.y) <= size.y


## True if the player's distance to `watcher`, squared, is at most
## `distance_squared`.
func player_in_circle(watcher: WgWalker, distance_squared: int) -> bool:
	var off: Variant = _player_offset(watcher)
	return off != null and off.x * off.x + off.y * off.y <= distance_squared


## The cells `watcher` looks over: `reach` cells ahead of it, its own
## counted, on each line of a band `side` wide on each side.
func _cells_ahead(watcher: WgWalker, reach: int, side: int) -> Array[Vector2i]:
	var ahead := watcher.facing
	var across := Vector2i(ahead.y, ahead.x)
	var cells: Array[Vector2i] = []
	for line in range(-side, side + 1):
		for step in reach + 1:
			cells.append(watcher.cell + across * line + ahead * step)
	return cells


## True if the way ahead of `watcher`, `cells` in order, lets it see
## `player` standing on one of them: on a line, the first cell it could not
## step from next to the player's; in a band, the way blocked somewhere.
## A watcher going through walls sees through all.
func _sight_reaches(watcher: WgWalker, player: WgWalker, cells: Array[Vector2i], side: int) -> bool:
	var tiles := _events().tiles
	var through := watcher.through and watcher.passes_walls
	var blocked := -1
	for index in cells.size():
		if not through and not tiles.can_step(cells[index], watcher.facing, watcher.level, watcher):
			blocked = index
			break
	if side > 0:
		return blocked >= 0 or through
	if blocked < 0:
		return false
	var gap := cells[blocked] - player.cell
	return absi(gap.x) <= 1 and absi(gap.y) <= 1


## The player's cell less `watcher`'s, or null if either is missing.
func _player_offset(watcher: WgWalker) -> Variant:
	var player := _events().maps.traveller as WgWalker
	if player == null or watcher == null:
		return null
	return player.cell - watcher.cell


func _events() -> WgEventsService:
	return _service.get_ref() as WgEventsService
