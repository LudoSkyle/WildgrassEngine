## The `display` config: window size, fullscreen, vsync and the pointer.
class_name WgDisplayConfig
extends WgConfig

## Game resolution, in game pixels.
@export var resolution := Vector2i(320, 240)
## Window size at launch, as a multiple of the resolution.
@export var window_scale := 2
@export var fullscreen := false
## Off: the screen is drawn without waiting for the display's refresh; on:
## as Godot's project settings say.
@export var vsync := true
## A picture shown in place of the system's pointer, in game pixels, its
## top left corner on the pointer's tip; empty: the system's.
@export var pointer := ""
## The mouse off: no pointer shown, and nothing on screen reads it.
@export var pointer_off := false


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if resolution.x < 1 or resolution.y < 1:
		problems.append("resolution must be positive, got %s; using 320 x 240" % resolution)
		resolution = Vector2i(320, 240)
	if window_scale < 1:
		problems.append("window_scale must be at least 1, got %d; using 1" % window_scale)
		window_scale = 1
	if (
		not pointer.is_empty()
		and not ResourceLoader.exists(pointer)
		and not FileAccess.file_exists(pointer)
	):
		problems.append("pointer: no picture at %s; the system's shown" % pointer)
		pointer = ""
	return problems
