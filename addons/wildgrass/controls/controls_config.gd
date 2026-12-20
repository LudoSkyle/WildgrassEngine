## The `controls` config (feature 44): whether the engine gives the game its
## joypad buttons, and the rows of the controls screen.
class_name WgControlsConfig
extends WgConfig

const DEFAULT_NEEDED: Array[String] = [
	"ui_accept", "ui_cancel", "ui_up", "ui_down", "ui_left", "ui_right"
]

## True: as the engine starts, each action gets the joypad buttons it lacks
## (`pad_defaults.gd`), and `menu`, `run` and the PC's L, R, L2 and R2 are
## made if missing. False: the input map is the game's alone.
@export var joypad := true
## The controls screen's rows, in order: each an `action` of the input map,
## its `name` and `description` (text keys). A row whose action the input
## map lacks is not shown.
@export var rows: Array[Dictionary] = [
	{
		"action": "ui_accept",
		"name": "wg.controls.confirm",
		"description": "wg.controls.confirm_help"
	},
	{"action": "ui_cancel", "name": "wg.controls.cancel", "description": "wg.controls.cancel_help"},
	{"action": "ui_up", "name": "wg.controls.up", "description": "wg.controls.up_help"},
	{"action": "ui_down", "name": "wg.controls.down", "description": "wg.controls.down_help"},
	{"action": "ui_left", "name": "wg.controls.left", "description": "wg.controls.left_help"},
	{"action": "ui_right", "name": "wg.controls.right", "description": "wg.controls.right_help"},
	{"action": "run", "name": "wg.controls.run", "description": "wg.controls.run_help"},
	{"action": "menu", "name": "wg.controls.menu", "description": "wg.controls.menu_help"},
	{"action": "ui_focus_next", "name": "wg.controls.x", "description": "wg.controls.x_help"},
	{"action": "ui_focus_prev", "name": "wg.controls.y", "description": "wg.controls.y_help"},
	{"action": "button_l", "name": "wg.controls.l", "description": "wg.controls.l_help"},
	{"action": "button_r", "name": "wg.controls.r", "description": "wg.controls.r_help"},
	{"action": "button_l2", "name": "wg.controls.l2", "description": "wg.controls.l2_help"},
	{"action": "button_r2", "name": "wg.controls.r2", "description": "wg.controls.r2_help"},
]
## Actions that always keep a key or a button: the controls screen refuses
## a change that would leave one with none.
@export var needed: Array[String] = DEFAULT_NEEDED.duplicate()


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	var kept: Array[Dictionary] = []
	for row in rows:
		if str(row.get("action", "")).is_empty():
			problems.append("rows: a row needs an action, got %s; dropped" % row)
			continue
		kept.append(row)
	rows = kept
	return problems
