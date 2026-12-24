## What a character sees of the player (feature 21): a trainer's sight, as
## RPG Maker's trainers see, and where the player stands from a character.
## The events service owns it; it holds the service weakly.
extends RefCounted

var _service: WeakRef
## The watcher the player last spoke to as it was seen (the action key), its
## instance id; 0: none, or that watcher saw the player ahead since.
var _spoken_to := 0


func _init(service: WgEventsService) -> void:
	_service = weakref(service)


## True if `watcher` sees the player, as RPG Maker's trainers do: the
## player within `reach` cells ahead of it (its own cell counted) on its
## level, in a band `side` wide on each side; the way across to the
## player's line clear, then nothing in the way ahead on it before the
## player. Walls and characters stop it, the watcher's going through or
## not (step 7d). The action key, pressed by the player facing it, is seen
## too. Mid-step, each counts on the cell it steps to: seen as its step onto
## the line starts, the player ends that step at its pace and stops there. A
## player with no Pokémon able to fight is seen, as the reference's (an
## event may stop one that has none), unless `able_to_fight`: a trainer's
## sight, no battle could start.
func sees_player(watcher: WgWalker, reach: int, side := 0, able_to_fight := false) -> bool:
	var events := _events()
	var player := events.maps.traveller as WgWalker
	if player == null or watcher == null or player == watcher:
		return false
	var off := player.destination - watcher.destination
	if (
		absi(off.x) > reach
		or absi(off.y) > reach
		or watcher.destination_level != player.destination_level
		or (able_to_fight and not _able(events.party))
	):
		return false
	if Input.is_action_just_pressed(&"ui_accept") and off == -player.facing:
		_spoken_to = watcher.get_instance_id()
		return true
	var ahead := watcher.facing
	var across := Vector2i(ahead.y, ahead.x)
	var along := off.x * ahead.x + off.y * ahead.y
	var aside := off.x * across.x + off.y * across.y
	if along < 0 or absi(aside) > side:
		return false
	var at := watcher.destination
	# Across to the player's line, then ahead on it: every step clear but
	# the last, into the player's cell.
	var path: Array[Vector2i] = []
	for _step in absi(aside):
		path.append(across * signi(aside))
	for _step in along:
		path.append(ahead)
	var tiles := events.tiles
	for index in path.size() - 1:
		if not tiles.can_step(at, path[index], watcher.destination_level, watcher):
			return false
		at += path[index]
	if _spoken_to == watcher.get_instance_id():
		_spoken_to = 0
	return true


## True if `watcher` last saw the player by the player speaking to it (the
## action key), not by its own sight: no surprise then.
func was_spoken_to(watcher: WgWalker) -> bool:
	return watcher != null and _spoken_to == watcher.get_instance_id()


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


## True if `party` has a Pokémon able to fight, or there is no party.
static func _able(party: WgPartyService) -> bool:
	return party == null or party.first_alive() != null


## The player's cell less `watcher`'s (the one each steps to, mid-step), or
## null if either is missing.
func _player_offset(watcher: WgWalker) -> Variant:
	var player := _events().maps.traveller as WgWalker
	if player == null or watcher == null:
		return null
	return player.destination - watcher.destination


func _events() -> WgEventsService:
	return _service.get_ref() as WgEventsService
