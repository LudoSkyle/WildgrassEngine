## One place of the PC's box screen (feature 37): a box's or the party's.
## Its Pokémon's icon, its drawings moving as on the party screen (slower
## with less HP or a status, still asleep or fainted; an egg's still), a
## mark when it holds an item. Empty, it shows nothing and does not run.
## Its look says picked (being moved or marked) or not; its icon dims in
## the screen's item view. The engine's scene draws it in
## Godot's theme; a game's box screen may use its own
## (`WgBoxesScreen.place_scene`).
class_name WgBoxPlace
extends Panel

@export_group("Nodes")
## The `TextureRect` of its icon.
@export var icon: NodePath = ^"Icon"
## Shown when it holds an item: no text, a place enters the screen at once.
@export var held: NodePath = ^"Held"

@export_group("Look")
## The panel's color, picked or not.
@export var normal_color := Color(0.2, 0.32, 0.5)
@export var picked_color := Color(0.55, 0.4, 0.15)
## The icon's opacity while dimmed.
@export var dimmed_alpha := 0.4

## Its Pokémon; null: an empty place.
var pokemon: WgPokemon
## Picked: being moved, or marked.
var picked := false:
	set(value):
		picked = value
		_paint()
## Dimmed: its icon faded, its item shown over it (the item view).
var dimmed := false:
	set(value):
		dimmed = value
		_dim()

## Drawings of the icon side by side, and the time of each (0: still).
var _drawings := 1
var _step := 0.0
var _clock := 0.0
var _drawing := 0
var _sheet: Texture2D
## Its panel's look, colored picked or not.
var _look: StyleBoxFlat


func _ready() -> void:
	refresh()


## Shows `shown` (null: nothing).
func show_pokemon(shown: WgPokemon) -> void:
	pokemon = shown
	refresh()


## Shows its Pokémon again, as it is now.
func refresh() -> void:
	var held_node := get_node_or_null(held) as CanvasItem
	if held_node != null:
		held_node.visible = (
			pokemon != null and not pokemon.is_egg() and not pokemon.held_item.is_empty()
		)
	_set_icon()
	_paint()


## True while its icon moves.
func is_moving() -> bool:
	return is_processing()


func _process(delta: float) -> void:
	_clock += delta
	while _clock >= _step:
		_clock -= _step
		_drawing = (_drawing + 1) % _drawings
		_show_drawing()


func _set_icon() -> void:
	_sheet = pokemon.picture(&"icon") if pokemon != null else null
	_drawings = 1
	if _sheet != null and _sheet.get_height() > 0:
		_drawings = maxi(_sheet.get_width() / _sheet.get_height(), 1)
	_step = WgPartyPlace.icon_step(pokemon) if pokemon != null else 0.0
	_drawing = 0
	_clock = 0.0
	set_process(_step > 0.0 and _drawings > 1)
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


func _dim() -> void:
	var icon_node := get_node_or_null(icon) as CanvasItem
	if icon_node != null:
		icon_node.modulate.a = dimmed_alpha if dimmed else 1.0


## Colors its panel, a flat one: its own, made once.
func _paint() -> void:
	if _look == null:
		_look = get_theme_stylebox(&"panel").duplicate() as StyleBoxFlat
		if _look == null:
			return
		add_theme_stylebox_override(&"panel", _look)
	_look.bg_color = picked_color if picked else normal_color
