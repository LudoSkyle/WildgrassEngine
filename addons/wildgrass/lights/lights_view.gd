## Draws `Wildgrass.lights` each frame (feature 40), as the reference: the
## lights on a black screen of their own, laid on the map with the
## reference's blend (`lights_mask.gdshader`), between the screen's tone
## and its pictures; each colour picture drawn in the map. Made by the
## engine; a game does not place it.
extends Node

const _Lights := preload("res://addons/wildgrass/lights/lights.gd")
const _ScreenView := preload("res://addons/wildgrass/screen/screen_view.gd")
const _Walkers := preload("res://addons/wildgrass/walking/walkers.gd")
const _MaskShader := preload("res://addons/wildgrass/lights/lights_mask.gdshader")

## The canvas layer of the dark: over the screen's tone, under its pictures.
const LAYER := 15
## How far above its character's foot a light is drawn, in game pixels.
const NORMAL_RAISE := 8
const DIRECTION_RAISE := 12
## How far a `normal` kind's colour picture is drawn under its centre.
const COLOR_DROP := 8
## A `direction` light's turn, clockwise, by the way its character faces.
const TURNS: Dictionary[Vector2i, float] = {
	Vector2i.UP: 0.0,
	Vector2i.DOWN: PI,
	Vector2i.LEFT: -PI / 2.0,
	Vector2i.RIGHT: PI / 2.0,
}

var lights: _Lights
## The lights' own screen, black but where they shine.
var screen: SubViewport
## That screen laid on the map.
var mask: TextureRect

var _black: ColorRect
var _held: Node2D
var _drawn: Array[WgLight] = []
var _masks: Array[Sprite2D] = []
## Each light's colour picture in the map, once shown; null before, or
## where its kind has none. Freed with its map, it is made again.
var _colors: Array = []
var _color_textures: Array[Texture2D] = []


func _init(shown: _Lights) -> void:
	lights = shown
	name = "Lights"
	# After the walkers' moves and the lights' ticks (`AfterWalkers`).
	process_priority = 1 << 20
	screen = SubViewport.new()
	screen.name = "LightsScreen"
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_black = ColorRect.new()
	_black.color = Color.BLACK
	screen.add_child(_black)
	_held = Node2D.new()
	_held.name = "Held"
	screen.add_child(_held)
	add_child(screen)
	var layer := CanvasLayer.new()
	layer.name = "Dark"
	layer.layer = LAYER
	layer.add_to_group(_ScreenView.IN_PICTURE)
	mask = TextureRect.new()
	mask.set_anchors_preset(Control.PRESET_FULL_RECT)
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mask.stretch_mode = TextureRect.STRETCH_SCALE
	var material := ShaderMaterial.new()
	material.shader = _MaskShader
	mask.material = material
	mask.texture = screen.get_texture()
	mask.visible = false
	layer.add_child(mask)
	add_child(layer)


func _exit_tree() -> void:
	_clear()


func _process(_delta: float) -> void:
	draw()


## Shows the lights as they are now.
func draw() -> void:
	var shown := lights.is_shown()
	mask.visible = shown
	screen.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if shown else SubViewport.UPDATE_DISABLED
	)
	if _drawn != lights.lights():
		_make()
	if is_inside_tree():
		screen.size = Vector2i(get_viewport().get_visible_rect().size)
		_black.size = Vector2(screen.size)
	for number in _drawn.size():
		_place(number)


## Each light's place, zoom, opacity and turn, as its character is now;
## hidden while it is off or its character is gone. Held where it is while
## the lights hold still.
func _place(number: int) -> void:
	var light := _drawn[number]
	var light_mask := _masks[number]
	var walker := lights.walker_of(light.character)
	var seen := light.on and walker != null
	light_mask.visible = seen
	if is_instance_valid(_colors[number]):
		(_colors[number] as Sprite2D).visible = seen
	if not seen or lights.is_still():
		return
	var direction := str(lights.config().kinds[light.kind]["mode"]) == "direction"
	var turn: float = TURNS.get(walker.facing, 0.0) if direction else 0.0
	var raise := Vector2(0.0, DIRECTION_RAISE if direction else NORMAL_RAISE)
	var foot := lights.foot_of(walker)
	var canvas := walker.get_canvas_transform()
	light_mask.position = (canvas * foot).floor() - raise * canvas.get_scale()
	light_mask.scale = Vector2.ONE * light.zoom * canvas.get_scale()
	light_mask.rotation = turn
	light_mask.modulate.a = light.opacity / 255.0
	var texture := _color_textures[number]
	if texture == null:
		return
	var map := _Walkers.map_of(walker)
	var place: Node = map.entities_node() if map != null else walker.get_parent()
	if not is_instance_valid(_colors[number]):
		# Made as it first shows, and again once freed with its map.
		var made := Node2D.new()
		made.name = "LightColor"
		made.add_child(_sprite(texture, direction, COLOR_DROP))
		place.add_child(made)
		_colors[number] = made.get_child(0)
	var color := _colors[number] as Sprite2D
	var holder := color.get_parent() as Node2D
	if holder.get_parent() != place:
		holder.reparent(place, false)
	# Facing up, or centred, it is just under its character; else over
	# everything on the map, as the reference's.
	var under := turn == 0.0
	holder.z_index = walker.z_index if under else WgWalker.ON_TOP_Z
	holder.global_position = Vector2(foot.x, walker.global_position.y - (0.5 if under else 0.0))
	color.global_position = foot - raise
	color.scale = Vector2.ONE * light.zoom
	color.rotation = turn
	color.visible = true


## A sprite for each light, made again as lights are added or cleared.
func _make() -> void:
	_clear()
	_drawn = lights.lights().duplicate()
	for light in _drawn:
		var kind := lights.config().kinds[light.kind]
		var direction := str(kind["mode"]) == "direction"
		var light_mask := _sprite(lights.texture(str(kind["mask"])), direction, 0)
		_held.add_child(light_mask)
		_masks.append(light_mask)
		_color_textures.append(lights.texture(str(kind.get("color", ""))))
		_colors.append(null)


func _clear() -> void:
	for sprite in _masks:
		sprite.queue_free()
	for color: Variant in _colors:
		if is_instance_valid(color):
			(color as Node).get_parent().queue_free()
	_masks.clear()
	_colors.clear()
	_color_textures.clear()
	_drawn.clear()


## A sprite of `texture` drawn from its bottom middle for a `direction`
## kind, else from its centre, `drop` pixels lower.
static func _sprite(texture: Texture2D, direction: bool, drop: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if texture != null:
		sprite.offset = Vector2(0.0, -texture.get_height() / 2.0 if direction else drop)
	return sprite
