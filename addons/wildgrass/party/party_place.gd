## One Pokémon's place on the party screen (feature 25): its icon, name,
## gender, level, HP and status, a mark when it holds an item, the item's
## name on demand. Its look says normal, fainted or egg, picked or not. The
## engine's scene draws it in Godot's theme; a game's party screen may use
## its own (`WgPartyScreen.place_scene`).
class_name WgPartyPlace
extends Panel

const _StatusWords := preload("res://addons/wildgrass/party/status_words.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _Items := preload("res://addons/wildgrass/bag/items.gd")

@export_group("Nodes")
## The `TextureRect` of its icon.
@export var icon: NodePath = ^"Icon"
@export var name_label: NodePath = ^"Name"
@export var gender: NodePath = ^"Gender"
@export var level: NodePath = ^"Level"
## A `Control` holding the HP bar: its width is the full bar's.
@export var bar: NodePath = ^"Bar"
## The `ColorRect` filled as the HP left.
@export var fill: NodePath = ^"Bar/Fill"
@export var hp: NodePath = ^"Hp"
@export var status: NodePath = ^"Status"
## Shown when it holds an item.
@export var held: NodePath = ^"Held"
## The held item's name, shown while items are moved.
@export var item_name: NodePath = ^"Item"

@export_group("Look")
## The panel's color for each state: `normal`, `fainted`, `egg`, each with
## `_picked`.
@export var colors: Dictionary[String, Color] = {
	"normal": Color(0.2, 0.32, 0.5),
	"normal_picked": Color(0.55, 0.4, 0.15),
	"fainted": Color(0.42, 0.2, 0.2),
	"fainted_picked": Color(0.6, 0.3, 0.2),
	"egg": Color(0.3, 0.3, 0.3),
	"egg_picked": Color(0.5, 0.45, 0.3),
}
## The bar's color under a third of its HP, under two thirds, above: the
## reference's three states.
@export
var bar_colors: Array[Color] = [Color(0.85, 0.2, 0.2), Color(0.9, 0.75, 0.2), Color(0.3, 0.8, 0.35)]

@export_group("Texts")
## `{level}`.
@export var level_text := "wg.party.level"
## `{hp}`, `{max}`.
@export var hp_text := "wg.party.hp"
@export var male_text := "wg.party.male"
@export var female_text := "wg.party.female"
## Each status's short name; one not named here: `wg.status.<status>`.
@export var status_texts: Dictionary[StringName, String] = {
	&"poison": "wg.status.poison",
	&"toxic": "wg.status.toxic",
	&"paralysis": "wg.status.paralysis",
	&"burn": "wg.status.burn",
	&"sleep": "wg.status.sleep",
	&"freeze": "wg.status.freeze",
}

var pokemon: WgPokemon
var texts: _Texts
var items: _Items
## Picked: being moved, or entered in a team.
var picked := false:
	set(value):
		picked = value
		_paint()
## The kind of the note shown (`show_note`); empty when the held item shows.
var note_kind: StringName = &""

## Drawings of the icon side by side, and the time of each (0: still).
var _drawings := 1
var _step := 0.0
var _clock := 0.0
var _drawing := 0
var _sheet: Texture2D


## Shows `shown` (null: nothing).
func show_pokemon(shown: WgPokemon) -> void:
	pokemon = shown
	refresh()


## Shows its Pokémon again, as it is now.
func refresh() -> void:
	if pokemon == null:
		hide()
		return
	show()
	var egg := pokemon.is_egg()
	_set_text(name_label, _label(pokemon.display_name()))
	_set_text(gender, "" if egg else _gender_text())
	_set_text(level, "" if egg else _label(level_text, {"level": pokemon.level}))
	var most := maxi(pokemon.max_hp(), 1)
	_set_text(hp, "" if egg else _label(hp_text, {"hp": pokemon.hp, "max": most}))
	_set_text(
		status,
		(
			""
			if egg or pokemon.status.is_empty()
			else _StatusWords.short(texts, pokemon.status, status_texts)
		)
	)
	var bar_node := get_node_or_null(bar) as Control
	if bar_node != null:
		bar_node.visible = not egg
		var rate := clampf(float(pokemon.hp) / most, 0.0, 1.0)
		var fill_node := get_node_or_null(fill) as ColorRect
		if fill_node != null:
			fill_node.size.x = ceilf(bar_node.size.x * rate) if rate > 0.0 else 0.0
			fill_node.color = (
				bar_colors[bar_state(rate)] if bar_colors.size() >= 3 else fill_node.color
			)
	var held_node := get_node_or_null(held) as CanvasItem
	if held_node != null:
		held_node.visible = not egg and not pokemon.held_item.is_empty()
	var item_node := get_node_or_null(item_name) as Label
	if item_node != null and items != null:
		var item := items.item(pokemon.held_item) if not pokemon.held_item.is_empty() else null
		item_node.text = _label(item.name) if item != null else ""
	_set_icon()
	_paint()


## Shows or hides the held item's name (never an egg's).
func show_item(shown: bool) -> void:
	note_kind = &""
	var item_node := get_node_or_null(item_name) as CanvasItem
	if item_node != null:
		item_node.visible = shown and pokemon != null and not pokemon.is_egg()


## Shows `note` where the held item's name shows (a team's rank). `kind`
## says which: `able`, `unable`, `learned` (a TM's move known), `rank`,
## `banned`, `none`; a look colors it.
func show_note(note: String, kind: StringName = &"none") -> void:
	note_kind = kind
	var item_node := get_node_or_null(item_name) as Label
	if item_node != null:
		item_node.text = note
		item_node.visible = true


## The bar's state for an HP rate: 0 under a third, 1 under two thirds,
## else 2, as the reference's bar of three states.
static func bar_state(rate: float) -> int:
	return clampi(int(rate * 3.0), 0, 2)


## Seconds each drawing of `shown`'s icon stays, as the reference: slower
## with less HP, slower again with a status; 0 (still) asleep or fainted.
static func icon_step(shown: WgPokemon) -> float:
	return icon_step_of(
		shown.status, clampf(float(shown.hp) / maxi(shown.max_hp(), 1), 0.0, 1.0), shown.is_alive()
	)


## `icon_step()` from a status, the HP's rate left and whether it lives (a
## game's card, from its summary).
static func icon_step_of(status: StringName, hp_rate: float, alive: bool) -> float:
	if status == &"sleep" or not alive:
		return 0.0
	var lost := 1.0 - clampf(hp_rate, 0.0, 1.0)
	if not status.is_empty():
		return (20.0 + lost * 120.0) / 60.0
	return (10.0 + lost * 60.0) / 60.0


func _process(delta: float) -> void:
	if _step <= 0.0 or _drawings <= 1:
		return
	_clock += delta
	while _clock >= _step:
		_clock -= _step
		_drawing = (_drawing + 1) % _drawings
		_show_drawing()


func _set_icon() -> void:
	var icon_node := get_node_or_null(icon) as TextureRect
	if icon_node == null:
		return
	_sheet = pokemon.picture(&"icon")
	_drawings = 1
	if _sheet != null and _sheet.get_height() > 0:
		_drawings = maxi(_sheet.get_width() / _sheet.get_height(), 1)
	_step = icon_step(pokemon) if not pokemon.is_egg() else 0.0
	_drawing = 0
	_clock = 0.0
	_show_drawing()


func _show_drawing() -> void:
	var icon_node := get_node_or_null(icon) as TextureRect
	if icon_node == null:
		return
	if _sheet == null or _drawings <= 1:
		icon_node.texture = _sheet
		return
	var cut := icon_node.texture as AtlasTexture
	if cut == null or cut.atlas != _sheet:
		cut = AtlasTexture.new()
		cut.atlas = _sheet
	var side := _sheet.get_height()
	cut.region = Rect2(_drawing * side, 0, side, side)
	icon_node.texture = cut


func _paint() -> void:
	if pokemon == null:
		return
	var state := "egg" if pokemon.is_egg() else ("fainted" if not pokemon.is_alive() else "normal")
	if picked:
		state += "_picked"
	if not colors.has(state):
		return
	var style := get_theme_stylebox(&"panel").duplicate() as StyleBox
	if style is StyleBoxFlat:
		(style as StyleBoxFlat).bg_color = colors[state]
	add_theme_stylebox_override(&"panel", style)


func _gender_text() -> String:
	match pokemon.gender:
		WgPokemon.Gender.MALE:
			return _label(male_text)
		WgPokemon.Gender.FEMALE:
			return _label(female_text)
	return ""


func _label(text: String, values := {}) -> String:
	return texts.label(text, values) if texts != null else text


func _set_text(path: NodePath, text: String) -> void:
	var node := get_node_or_null(path) as Label
	if node != null:
		node.text = text
