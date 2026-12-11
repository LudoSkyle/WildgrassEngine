## The player's sheets (feature 24): one for each state it knows (`walk`,
## `run`; a pose's too, as `pokecenter`), for a boy and for a girl;
## `Wildgrass.player_look` shows the one of its state and of the trainer
## played. `card` is the trainer card's picture (feature 35), not a sheet.
class_name WgPlayerLook
extends Resource

## A state with no sheet shows the one it falls back on.
const FALLBACKS: Dictionary[StringName, StringName] = {
	&"wheelie_start": &"wheelie", &"wheelie": &"acro_bike"
}

@export var boy: Dictionary[StringName, Texture2D] = {}
@export var girl: Dictionary[StringName, Texture2D] = {}


## The sheet of `state` for a girl or a boy; a `_stop` state with none, its
## moving one's (`bike` for `bike_stop`); a wheelie's with none, the next one
## back (`wheelie_start`, `wheelie`, `acro_bike`); else its walk's.
func sheet(girl_played: bool, state: StringName) -> Texture2D:
	var sheets := girl if girl_played else boy
	if not sheets.has(state) and String(state).ends_with("_stop"):
		state = StringName(String(state).trim_suffix("_stop"))
	while not sheets.has(state) and FALLBACKS.has(state):
		state = FALLBACKS[state]
	return sheets.get(state, sheets.get(&"walk"))


## The sheet of `state` for a girl or a boy; null if it has none.
func own_sheet(girl_played: bool, state: StringName) -> Texture2D:
	return (girl if girl_played else boy).get(state)
