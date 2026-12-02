## The stats of a Pokémon that grew a level (feature 29): its icon and name,
## then each stat of `WgPokemon.GROWN_STATS` as "new (+gain)", as the
## reference shows them; confirm closes it, and only confirm. The engine's
## scene uses Godot's default theme; a game points
## `wildgrass/screens/level_up` to its own.
##
## `Wildgrass.screens.open(&"level_up", {pokemon, before, after})`: the
## Pokémon, its stats before and after (`WgPokemon.level_up()`); `texts`,
## `dialogue` (its confirm action), the services (the engine's).
class_name WgLevelUpScreen
extends WgScreen

const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")

## The words of each stat, in `WgPokemon.GROWN_STATS`'s order.
@export var stat_texts: Array[String] = ["wg.level_up.hp", "wg.level_up.attack", "wg.level_up.defense", "wg.level_up.special_attack", "wg.level_up.special_defense", "wg.level_up.speed"]

@export_group("Nodes")
@export var icon: NodePath = ^"Panel/Rows/Head/Icon"
@export var pokemon_name: NodePath = ^"Panel/Rows/Head/Name"
## Its rows, one a stat, each a `Name` and a `Value` label.
@export var stats: NodePath = ^"Panel/Rows/Stats"

var texts: _Texts
var dialogue: _Dialogue
var pokemon: WgPokemon
var before: Array = []
var after: Array = []


func _on_open(args: Dictionary) -> void:
	texts = _service(args, &"texts")
	dialogue = _service(args, &"dialogue")
	pokemon = args.get("pokemon")
	before = args.get("before", [])
	after = args.get("after", [])
	if pokemon == null or before.size() != after.size():
		close()
		return
	show_stats()


## Each stat's words and "new (+gain)", the icon and the name.
func show_stats() -> void:
	var named := get_node_or_null(pokemon_name) as Label
	if named != null:
		named.text = _label(pokemon.display_name())
	var shown := get_node_or_null(icon) as TextureRect
	var form := pokemon.form_data()
	if shown != null and form != null:
		shown.texture = first_drawing(form.picture(&"icon", pokemon.is_shiny(), pokemon.gender == WgPokemon.Gender.FEMALE))
	var rows := get_node_or_null(stats)
	for at in mini(after.size(), stat_texts.size()):
		var row: Node = rows.get_child(at) if rows != null and at < rows.get_child_count() else null
		if row == null:
			continue
		(row.get_node("Name") as Label).text = _label(stat_texts[at])
		(row.get_node("Value") as Label).text = gain(int(after[at]), int(before[at]))


## The first of an icon's drawings, side by side, each as wide as tall.
static func first_drawing(sheet: Texture2D) -> Texture2D:
	if sheet == null or sheet.get_width() <= sheet.get_height():
		return sheet
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	cut.region = Rect2(0, 0, sheet.get_height(), sheet.get_height())
	return cut


## "new (+gain)", as the reference writes it.
static func gain(new_value: int, old_value: int) -> String:
	return "%d (+%d)" % [new_value, new_value - old_value]


func _on_input(event: InputEvent) -> bool:
	var confirmed := dialogue.is_action(event, "confirm") if dialogue != null else event.is_action_pressed(&"ui_accept")
	if confirmed:
		close()
	return true


func _label(text: String) -> String:
	return texts.label(text) if texts != null else text


func _service(args: Dictionary, key: StringName) -> Variant:
	if args.has(key):
		return args[key]
	var engine := get_node_or_null(^"/root/Wildgrass")
	return engine.get(key) if engine != null else null
