## Draws `Wildgrass.screen` each frame (feature 21, step 2): the map's tone
## (a scene's added to the day's) over the map, the pictures above it, the
## flash over both, the still of a frozen screen over all but the screens;
## the shake and the scroll as the camera's. An animated picture (step 4) is
## drawn on one texture of its own, its frame's changed part laid on it as
## the frame changes. Made by the engine; a game does not place it.
extends Node

const _Screen := preload("res://addons/wildgrass/screen/screen.gd")
const _ToneShader := preload("res://addons/wildgrass/screen/tone.gdshader")
const _TransitionShader := preload("res://addons/wildgrass/screen/transition.gdshader")

## The canvas layers, above the maps (0), under the screens.
const TONE_LAYER := 10
const PICTURE_LAYER := 20
const FLASH_LAYER := 30
const STILL_LAYER := 90
## A canvas layer in this group, drawn by the window's viewport, is in the
## map's picture (`WgScreenService.picture_of_map`): a copy of it is drawn
## there. The tone, the pictures and the flash are; a game's or a later
## layer over the map joins it where it is made.
const IN_PICTURE := &"wg_in_picture"

var screen: _Screen
## Takes what shows, for a frozen screen; a test gives its own.
var capture := Callable()
## Reads the map's picture from the viewport drawing it off screen, given
## it (a coroutine); a test gives its own.
var read_picture := Callable()

var _tone: ColorRect
var _pictures: Node2D
var _sprites: Dictionary[int, Sprite2D] = {}
var _playing: Dictionary[int, _Playing] = {}
var _flash: ColorRect
var _still: TextureRect
var _was_frozen := false
var _materials: Dictionary[int, Shader] = {}
var _camera: Camera2D


func _init(shown: _Screen) -> void:
	screen = shown
	name = "ScreenEffects"
	_tone = _full_rect(ColorRect.new())
	var tone_material := ShaderMaterial.new()
	tone_material.shader = _ToneShader
	tone_material.set_shader_parameter(&"use_screen", true)
	_tone.material = tone_material
	_layer(TONE_LAYER, "Tone", true).add_child(_tone)
	_pictures = Node2D.new()
	_pictures.name = "Pictures"
	_layer(PICTURE_LAYER, "Pictures", true).add_child(_pictures)
	_flash = _full_rect(ColorRect.new())
	_layer(FLASH_LAYER, "Flash", true).add_child(_flash)
	_still = _full_rect(TextureRect.new())
	# The still is the window's size: it is drawn at the screen's, never its own.
	_still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_still.stretch_mode = TextureRect.STRETCH_SCALE
	var still_material := ShaderMaterial.new()
	still_material.shader = _TransitionShader
	_still.material = still_material
	_layer(STILL_LAYER, "Still").add_child(_still)
	screen.clamp_scroll = _clamp_scroll
	screen.take_picture = _take_picture


func _process(_delta: float) -> void:
	draw()


## Shows the screen's state now.
func draw() -> void:
	var tone := screen.tone + screen.day_tone
	tone.w = clampf(tone.w, 0.0, 255.0)
	_tone.visible = tone != Vector4.ZERO
	if _tone.visible:
		(_tone.material as ShaderMaterial).set_shader_parameter(&"tone", tone)
	_flash.visible = screen.flash_color.a > 0.0
	_flash.color = Color(
		screen.flash_color.r, screen.flash_color.g, screen.flash_color.b, screen.flash_color.a
	)
	_draw_pictures()
	_draw_still()
	_place_camera()


func _draw_pictures() -> void:
	var numbers := screen.picture_numbers()
	for number: int in _sprites.keys():
		if number not in numbers:
			_sprites[number].queue_free()
			_sprites.erase(number)
			_playing.erase(number)
	for number in numbers:
		var shown := screen.picture(number)
		var sprite: Sprite2D = _sprites.get(number)
		if sprite == null:
			sprite = Sprite2D.new()
			sprite.name = "Picture%d" % number
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.material = ShaderMaterial.new()
			_pictures.add_child(sprite)
			_sprites[number] = sprite
		sprite.z_index = number
		sprite.texture = _texture(number, shown)
		sprite.centered = shown["origin"] == _Screen.Origin.CENTER
		sprite.position = shown["position"]
		sprite.scale = shown["zoom"] / 100.0
		sprite.rotation = -deg_to_rad(shown["angle"])
		sprite.modulate = Color(1, 1, 1, clampf(shown["opacity"] / 255.0, 0.0, 1.0))
		var material := sprite.material as ShaderMaterial
		material.shader = _blend_shader(shown["blend"])
		material.set_shader_parameter(&"tone", shown["tone"])


## What picture `number` shows: its texture, or its animation's frame.
func _texture(number: int, shown: Dictionary) -> Texture2D:
	var animation: WgAnimatedPicture = shown.get("animation")
	if animation == null:
		_playing.erase(number)
		return shown["texture"]
	var playing: _Playing = _playing.get(number)
	if playing == null or playing.animation != animation:
		playing = _Playing.new(animation)
		_playing[number] = playing
	playing.show(shown["frame"])
	return playing.texture


## The tone shader drawn as `blend` blends.
func _blend_shader(blend: int) -> Shader:
	if not _materials.has(blend):
		var made := Shader.new()
		var mode := (
			"blend_add"
			if blend == _Screen.Blend.ADD
			else ("blend_sub" if blend == _Screen.Blend.SUBTRACT else "blend_mix")
		)
		made.code = _ToneShader.code.replace(
			"shader_type canvas_item;", "shader_type canvas_item;\nrender_mode %s;" % mode
		)
		_materials[blend] = made
	return _materials[blend]


func _draw_still() -> void:
	if screen.frozen and not _was_frozen:
		_still.texture = capture.call() if capture.is_valid() else _capture()
	_was_frozen = screen.frozen
	_still.visible = screen.frozen and _still.texture != null
	if not _still.visible:
		return
	var material := _still.material as ShaderMaterial
	material.set_shader_parameter(&"progress", screen.transition_progress)
	material.set_shader_parameter(&"use_mask", screen.transition_texture != null)
	material.set_shader_parameter(&"mask", screen.transition_texture)


## What shows now, as a texture; null where it cannot be read (headless).
func _capture() -> Texture2D:
	return WgScreensService.picture_shown(get_viewport()) if is_inside_tree() else null


## The map as it shows, drawn once off screen at the game's resolution: a
## viewport of the same world, size and canvas transform, with the tone,
## the pictures and the flash, not the screens nor a frozen screen's still,
## which only the window's viewport draws; read once drawn. Null out of the
## tree, or where nothing can be read (headless).
func _take_picture() -> Image:
	if not is_inside_tree():
		return null
	var rig := _picture_viewport(get_viewport())
	var image: Image = null
	if read_picture.is_valid():
		image = await read_picture.call(rig)
	else:
		image = await _read_picture(rig)
	rig.queue_free()
	return image


## A viewport drawing what `shown` draws of the map, once, off screen: a
## copy of each layer of `IN_PICTURE` that `shown` draws. A child of this
## view: its canvas transform reaches the world's canvas once in the tree.
func _picture_viewport(shown: Viewport) -> SubViewport:
	var rig := SubViewport.new()
	rig.name = "MapPicture"
	rig.world_2d = shown.world_2d
	rig.size = Vector2i(shown.get_visible_rect().size)
	rig.canvas_item_default_texture_filter = shown.canvas_item_default_texture_filter
	rig.snap_2d_transforms_to_pixel = shown.snap_2d_transforms_to_pixel
	rig.snap_2d_vertices_to_pixel = shown.snap_2d_vertices_to_pixel
	rig.render_target_update_mode = SubViewport.UPDATE_ONCE
	for layer: Node in get_tree().get_nodes_in_group(IN_PICTURE):
		if layer is CanvasLayer and layer.get_viewport() == shown:
			rig.add_child(layer.duplicate())
	add_child(rig)
	rig.canvas_transform = shown.canvas_transform
	return rig


## `rig`'s picture once drawn; null headless.
func _read_picture(rig: SubViewport) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	await RenderingServer.frame_post_draw
	return rig.get_texture().get_image()


## The shake moves the view sideways past the map's edges, as the
## reference's; the scroll moves it within them.
func _place_camera() -> void:
	var camera := get_viewport().get_camera_2d() if is_inside_tree() else null
	if camera != _camera and is_instance_valid(_camera):
		_camera.position = Vector2.ZERO
		_camera.offset = Vector2.ZERO
	_camera = camera
	if camera == null:
		return
	camera.position = screen.scroll_offset
	camera.offset = Vector2(screen.shake, 0.0)


## `wanted`, the scroll offset, where the camera's limits let the view go.
func _clamp_scroll(wanted: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_2d() if is_inside_tree() else null
	if camera == null or camera.get_parent() == null:
		return wanted
	var centre := (
		(camera.get_parent() as Node2D).global_position
		if camera.get_parent() is Node2D
		else Vector2.ZERO
	)
	var half := camera.get_viewport_rect().size / camera.zoom / 2.0
	var low := Vector2(camera.limit_left, camera.limit_top) + half
	var high := Vector2(camera.limit_right, camera.limit_bottom) - half
	var shown := centre + wanted
	for axis in 2:
		if low[axis] <= high[axis]:
			shown[axis] = clampf(shown[axis], low[axis], high[axis])
		else:
			shown[axis] = (low[axis] + high[axis]) / 2.0
	return shown - centre


func _layer(at: int, layer_name: String, in_picture := false) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = at
	layer.name = layer_name
	if in_picture:
		layer.add_to_group(IN_PICTURE)
	add_child(layer)
	return layer


static func _full_rect(control: Control) -> Control:
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.visible = false
	return control


## An animated picture drawn: the image of the frame shown and its texture.
class _Playing:
	extends RefCounted

	var animation: WgAnimatedPicture
	var canvas: Image
	var texture: ImageTexture
	var frame := -1

	func _init(played: WgAnimatedPicture) -> void:
		animation = played
		canvas = Image.create_empty(played.size.x, played.size.y, false, Image.FORMAT_RGBA8)
		texture = ImageTexture.create_from_image(canvas)

	## Shows frame `index`: the parts from the frame shown to it laid, or
	## from the first, which is whole, when it goes back.
	func show(index: int) -> void:
		if index == frame:
			return
		for laid in range(frame + 1 if index > frame else 0, index + 1):
			animation.lay(canvas, laid)
		frame = index
		texture.update(canvas)
