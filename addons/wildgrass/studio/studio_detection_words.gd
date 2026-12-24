## Studio's words for events' scripts that look for the player: an event's
## or a trainer's sight ahead, in a band, on a line, in a rectangle or a
## circle, as the reference's, never while switch 75 (`Env_Detection`) is
## on; a sight, never in the Safari either (variable 50 at 5), and a player
## it spots stops running. The script context extends it, its own file
## being full. The Studio layer's; nothing of the engine depends on it.
extends "res://addons/wildgrass/studio/studio_pokemon_words.gd"

const _StudioCharacter := preload("res://addons/wildgrass/studio/studio_character.gd")
## Switch 75 (`Sw.Env_Detection`): while on, no detection word sees the
## player.
const DETECTION_OFF := &"switch_75"
## Variable 50 (`BT_Mode`) at 5: the Safari, where no trainer's sight
## spots the player.
const BATTLE_MODE := &"variable_50"
const SAFARI := 5
## Switch 52 (`EV_Run`): the player running; off once a sight spots it.
const RUNNING := &"switch_52"
## Studio's common event shown as a trainer appears (a player seen in a band).
const APPEARANCE := 2
## Studio's names of the directions.
const NAMED_DIRECTIONS: Dictionary[StringName, int] = {
	&"down": 2, &"left": 4, &"right": 6, &"up": 8
}


## True if this event sees the player within `reach` cells ahead, nothing
## between them (`player_spotted?`). As every detection word here, as the
## reference's: never while switch 75 (`Env_Detection`) is on. As every
## sight here: never in the Safari, and spotted, the player stops running
## (switch 52 off, its step ending at its pace, EVT-147).
func player_spotted(reach: int) -> bool:
	return _may_spot() and _spotted(sees_player(reach))


## As `player_spotted`, for a trainer: never a player with no Pokémon able
## to fight, whom no battle could start (the reference's sees it again and
## again).
func trainer_spotted(reach: int) -> bool:
	return _may_spot() and _spotted(sees_player(reach, 0, null, true))


## True if this event sees the player within `reach` cells ahead, in a band
## `side` cells wide on each side; then Studio's appearance common event
## starts (`player_spotted_rect?`).
func player_spotted_rect(reach: int, side: int) -> bool:
	return _spotted_rect(reach, side, false)


func trainer_spotted_rect(reach: int, side: int) -> bool:
	return _spotted_rect(reach, side, true)


## `player_spotted_directional?(up: 3, down: 4…)`: the reach of this event's
## facing, else the others' in Studio's order, else 1.
func player_spotted_directional(reaches: Dictionary) -> bool:
	if this == null or not _may_spot():
		return false
	var orders := {
		Vector2i.DOWN: [&"down", &"up", &"left", &"right"],
		Vector2i.UP: [&"up", &"down", &"left", &"right"],
		Vector2i.LEFT: [&"left", &"right", &"up", &"down"],
		Vector2i.RIGHT: [&"right", &"left", &"up", &"down"]
	}
	for key: StringName in orders.get(this.facing, []):
		if reaches.has(key) or reaches.has(String(key)):
			return _spotted(sees_player(int(reaches.get(key, reaches.get(String(key))))))
	return _spotted(sees_player(1))


## True if the player is on the line `direction` (`&"right"` or 6…) from
## this event, at most `reach` cells.
func detect_player(reach: int, direction: Variant) -> bool:
	var number: int = (
		NAMED_DIRECTIONS.get(StringName(direction), 8)
		if direction is String or direction is StringName
		else int(direction)
	)
	return (
		not flag(DETECTION_OFF)
		and player_in_line(reach, _StudioCharacter.DIRECTIONS.get(number, Vector2i.UP))
	)


func detect_player_rect(across: int, along: int) -> bool:
	return not flag(DETECTION_OFF) and player_in_rect(Vector2i(across, along))


func detect_player_circle(distance_squared: int) -> bool:
	return not flag(DETECTION_OFF) and player_in_circle(distance_squared)


## `player_spotted_rect`, `trainer_spotted_rect`: seen in the band, then
## Studio's appearance common event.
func _spotted_rect(reach: int, side: int, able_to_fight: bool) -> bool:
	var seen := _may_spot() and _spotted(sees_player(reach, side, null, able_to_fight))
	if seen:
		start_common(APPEARANCE)
	return seen


## True if a sight may spot the player: neither switch 75 on nor the Safari.
func _may_spot() -> bool:
	return not flag(DETECTION_OFF) and int(value(BATTLE_MODE)) != SAFARI


## `seen`; if so, switch 52 off, as the reference's player spotted walks.
func _spotted(seen: bool) -> bool:
	if seen:
		set_flag(RUNNING, false)
	return seen
