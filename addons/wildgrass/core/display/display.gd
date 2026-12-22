## Applies `display_config` to a window.
class_name WgDisplayService
extends RefCounted

const _Pointer := preload("res://addons/wildgrass/core/display/pointer.gd")

## Godot's window settings: a project that changed one of them chose its
## window there, and the display config's defaults leave it as it is.
const WINDOW_SETTINGS: Array[String] = [
	"display/window/size/viewport_width",
	"display/window/size/viewport_height",
	"display/window/size/window_width_override",
	"display/window/size/window_height_override",
	"display/window/size/mode",
	"display/window/stretch/mode",
	"display/window/stretch/aspect",
	"display/window/stretch/scale",
]

## The screen's scale, the pixels of a point; 0: the screens' own (2 on a
## Retina screen).
var screen_scale := 0.0
## Sets the pointer's mode: Godot's, replaced by the tests.
var set_mouse_mode := func(mode: Input.MouseMode) -> void: Input.mouse_mode = mode
## Sets the window's vsync mode: Godot's, replaced by the tests.
var set_vsync := func(mode: DisplayServer.VSyncMode) -> void:
	DisplayServer.window_set_vsync_mode(mode)


## Whether the project set its window in Godot's own settings.
static func project_sets_window() -> bool:
	for setting in WINDOW_SETTINGS:
		if ProjectSettings.get_setting(setting) != ProjectSettings.property_get_revert(setting):
			return true
	return false


## The game works in game pixels but is drawn at window size, keeping its
## aspect ratio, with nearest filtering. The window's size counts the
## screen's points, as the player sees them: on a screen of scale 2
## (Retina) it is twice as many pixels.
func apply(config: WgDisplayConfig, window: Window) -> void:
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	window.content_scale_size = config.resolution
	window.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	if not config.vsync:
		set_vsync.call(DisplayServer.VSYNC_DISABLED)
	if config.fullscreen:
		window.mode = Window.MODE_FULLSCREEN
	else:
		window.mode = Window.MODE_WINDOWED
		var scale := screen_scale if screen_scale > 0.0 else DisplayServer.screen_get_max_scale()
		window.size = (Vector2(config.resolution * config.window_scale) * scale).round()
		if window.is_inside_tree():
			window.move_to_center()


## Shows the `display` config's pointer: its picture over everything, the
## system's hidden; with `pointer_off`, none, and every mouse event dropped
## before anything on screen reads it. Added to `root`, last, once the frame
## ends: it reads the events first. Returns that node, or null.
func show_pointer(config: WgDisplayConfig, root: Node) -> Node:
	if config.pointer.is_empty() and not config.pointer_off:
		return null
	var pointer := _Pointer.new()
	pointer.off = config.pointer_off
	if not pointer.off:
		# Imported, or a plain file.
		pointer.picture = (
			load(config.pointer) as Texture2D
			if ResourceLoader.exists(config.pointer)
			else ImageTexture.create_from_image(Image.load_from_file(config.pointer))
		)
	root.add_child.call_deferred(pointer)
	set_mouse_mode.call(Input.MOUSE_MODE_HIDDEN)
	return pointer
