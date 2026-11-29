## The player's sheets (feature 24): one for each state it knows (`walk`,
## `run`), for a boy and for a girl; `Wildgrass.player_look` shows the one
## of its state and of the trainer played.
class_name WgPlayerLook
extends Resource

@export var boy: Dictionary[StringName, Texture2D] = {}
@export var girl: Dictionary[StringName, Texture2D] = {}


## The sheet of `state` for a girl or a boy; its walk's if it has none.
func sheet(girl_played: bool, state: StringName) -> Texture2D:
	var sheets := girl if girl_played else boy
	return sheets.get(state, sheets.get(&"walk"))
