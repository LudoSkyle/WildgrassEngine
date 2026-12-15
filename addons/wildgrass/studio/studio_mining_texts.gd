## The mining game's words in Studio's lines: each key of its words and its
## line, as `texts.md` lists them, and the text variables Studio's lines
## name the engine's placeholders.
extends RefCounted

const LABELS: Dictionary[String, String] = {
	"wg.mining.ask_wall": "9005:0",
	"wg.mining.wall": "9005:1",
	"wg.mining.ask_rock": "9005:2",
	"wg.mining.rock": "9005:3",
	"wg.mining.ping": "9005:4",
	"wg.mining.kit": "9005:6",
	"wg.mining.kit_motto": "9005:7",
	"wg.mining.kit_tools": "9005:8",
	"wg.mining.kit_dynamite": "9005:9",
	"wg.mining.kit_use": "9005:10",
	"wg.mining.kit_hurry": "9005:11",
	"wg.mining.kit_luck": "9005:12",
	"wg.mining.fallen": "9005:13",
	"wg.mining.dug_out": "9005:14",
	"wg.mining.obtained": "9005:15",
}
## The text variables (`PFM::Text.set_variable`'s) of a label's line, and
## the engine's placeholder each is.
const VARIABLES: Dictionary[String, Dictionary] = {
	"wg.mining.ping": {"[NB_ITEM]": "{count}", "[Nb_ITEM]": "{count}"},
	"wg.mining.obtained": {"[NAME_ITEM]": "{item}", "[NAME ITEM]": "{item}"},
}


## `line`, label `label`'s, with its text variables as the engine's
## placeholders.
static func said(label: String, line: String) -> String:
	var named: Dictionary = VARIABLES.get(label, {})
	var shown := line
	for variable: String in named:
		shown = shown.replace(variable, named[variable])
	return shown
