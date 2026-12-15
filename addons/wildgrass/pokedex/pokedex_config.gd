## The `pokedex` config: the Pokédexes of a new game, the pause menu's
## entry and the screens' own keys.
class_name WgPokedexConfig
extends WgConfig

## The Pokédex screens' own keys: `list`, Studio's Y on the list; `forms`,
## Studio's X, `cry`, Studio's Y, and `habitat`, Studio's A, on the entry.
const DEFAULT_ACTIONS: Dictionary[String, String] = {
	"list": "ui_focus_prev",
	"forms": "ui_focus_next",
	"cry": "ui_focus_prev",
	"habitat": "ui_accept"
}

## The ids of the Pokédexes a new game has, in order; the first is shown.
@export var dexes: Array[String] = ["national"]
## The menu entry shows while this story condition holds; empty: always.
@export var condition := ""
## The input action showing the next Pokédex on the screen; empty: none.
@export var switch := ""
## The list opens on the species seen only, and its `list` key shows every
## species; false: it opens on every species.
@export var seen_only := false
## Input map action of each of the screens' own keys; empty: the key does
## nothing. Unset keys keep theirs.
@export var actions: Dictionary[String, String] = DEFAULT_ACTIONS.duplicate()


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if dexes.is_empty():
		problems.append("dexes needs a Pokédex; using national")
		dexes.assign(["national"])
	for key: String in actions.keys():
		if not DEFAULT_ACTIONS.has(key):
			problems.append("actions: unknown key '%s'" % key)
			actions.erase(key)
	for key: String in DEFAULT_ACTIONS:
		if not actions.has(key):
			actions[key] = DEFAULT_ACTIONS[key]
	return problems
