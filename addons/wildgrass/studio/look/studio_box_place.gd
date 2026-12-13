## One place of Studio's PC (feature 37), drawn as the reference draws it,
## 32 × 32: the Pokémon's icon over its shadow, both where the reference
## puts them; picked (moved or marked), the icon raised 4 pixels over its
## shadow and the frame `pc/select` around it. In the item view, the icon
## half faded, grey when it holds nothing, its item's icon over it: read in
## Godot's threads the first time, shown once read.
class_name WgStudioBoxPlace
extends WgBoxPlace

const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _ToneShader := preload("res://addons/wildgrass/screen/tone.gdshader")
const _ShadowShader := preload("res://addons/wildgrass/studio/look/studio_shadow.gdshader")

const SIZE := Vector2(32, 32)
## A picked icon stands this much higher, its shadow left showing.
const RAISED := 4.0
## The icon's opacity in the item view (the reference's 128).
const ITEM_VIEW_ALPHA := 128.0 / 255.0
## The shadow's colour, as the reference's.
const SHADOW_COLOR := Color8(57, 59, 67)

static var _grey: ShaderMaterial
static var _shadow_look: ShaderMaterial
## The item icons asked of Godot's threads, by path: the places waiting.
static var _asked: Dictionary[String, Array] = {}
## The item icons Godot's threads have read (or failed to), by path.
static var _read: Dictionary[String, bool] = {}

## The items read for their icons (the screen's).
var items: WgItemsService
## Reads a picture in Godot's threads (`Wildgrass.boxes.fetch`); none: at
## once.
var fetch := Callable()

var _frame: _Frame
var _shadow: TextureRect
## Its frame and its item's icon, made as they first show.
var _select: TextureRect
var _item_icon: TextureRect
var _set_up := false


## Builds its pictures with `frame`, the screen's, once; its frame and its
## item's icon as they first show.
func setup(frame: _Frame, items_service: WgItemsService, fetcher := Callable()) -> void:
	items = items_service
	fetch = fetcher
	if _set_up:
		return
	_set_up = true
	_frame = frame
	add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shadow = frame.sprite(self, "", Vector2.ZERO)
	_shadow.name = "Shadow"
	_shadow.size = SIZE
	_shadow.material = shadow_material()
	var shown := frame.sprite(self, "", Vector2.ZERO)
	shown.name = "Icon"
	shown.size = SIZE
	icon = ^"Icon"
	held = ^"None"
	refresh()


## Makes its item's icon, hidden, if not made yet (once set up).
func make_item_icon() -> void:
	if _item_icon != null or not _set_up:
		return
	_item_icon = _frame.sprite(self, "", Vector2.ZERO)
	_item_icon.name = "ItemIcon"
	_item_icon.visible = false


## The reference's grey (its tone shader, gray 255): one for every place.
static func grey_material() -> ShaderMaterial:
	if _grey == null:
		_grey = ShaderMaterial.new()
		_grey.shader = _ToneShader
		_grey.set_shader_parameter(&"tone", Vector4(0, 0, 0, 255))
	return _grey


static func shadow_material() -> ShaderMaterial:
	if _shadow_look == null:
		_shadow_look = ShaderMaterial.new()
		_shadow_look.shader = _ShadowShader
		_shadow_look.set_shader_parameter(&"shadow", SHADOW_COLOR)
	return _shadow_look


func refresh() -> void:
	super.refresh()
	_dim()


func _show_drawing() -> void:
	super._show_drawing()
	var shown := get_node_or_null(icon) as TextureRect
	if _shadow != null and shown != null:
		_shadow.texture = shown.texture


func _dim() -> void:
	var shown := get_node_or_null(icon) as TextureRect
	if shown == null or not _set_up:
		return
	var holds := pokemon != null and not pokemon.is_egg() and not pokemon.held_item.is_empty()
	shown.modulate.a = ITEM_VIEW_ALPHA if dimmed else 1.0
	shown.material = grey_material() if dimmed and not holds else null
	if dimmed and holds:
		make_item_icon()
	if _item_icon == null:
		return
	_item_icon.visible = dimmed and holds
	if _item_icon.visible:
		var item := items.item(pokemon.held_item) if items != null else null
		_item_icon.texture = _item_picture(item)
		if _item_icon.texture != null:
			_item_icon.size = _item_icon.texture.get_size()


## `item`'s icon: read already, or read in Godot's threads and null till
## then (each place waiting shown again once read).
func _item_picture(item: WgItem) -> Texture2D:
	if item == null:
		return null
	var path := item.icon_path
	if path.is_empty() or _read.has(path) or ResourceLoader.has_cached(path):
		return item.icon
	if not fetch.is_valid():
		return item.icon
	if _asked.has(path):
		if not self in _asked[path]:
			_asked[path].append(self)
		return null
	_asked[path] = [self]
	var asked: bool = fetch.call(path, _icon_read.bind(item, path))
	if not asked:
		_asked.erase(path)
		return item.icon
	return null


## An item's icon read: given to the item, the places waiting for it shown
## again (none read: they read it at once, reported if missing).
static func _icon_read(read: Variant, item: WgItem, path: String) -> void:
	if read is Texture2D:
		item.icon = read
	_read[path] = true
	var waiting: Array = _asked.get(path, [])
	_asked.erase(path)
	for place: Variant in waiting:
		if is_instance_valid(place):
			(place as WgStudioBoxPlace)._dim()


func _paint() -> void:
	var shown := get_node_or_null(icon) as Control
	if shown == null or not _set_up:
		return
	if _select == null and picked:
		_select = _frame.sprite(self, "pc/select", Vector2(-1, -1))
		_select.name = "Select"
		move_child(_select, 0)
	if _select != null:
		_select.visible = picked
	shown.position.y = -RAISED if picked else 0.0
