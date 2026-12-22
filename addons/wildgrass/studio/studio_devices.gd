## Studio's display, graphic and devices settings as the engine's `display`
## config: read from Studio's config files at its first use, or written by
## the import.
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")

## Where Studio's pointer pictures are, inside the graphics folder.
const POINTERS := "windowskins/"


## Studio's resolution, window scale and fullscreen, and its `devices()`,
## its pointer picture in the game's graphics when it is there. `read` gives
## a Studio config file by its name.
static func display_config(read: Callable, paths: _Paths) -> Dictionary:
	var given := _fields(
		read.call("display_config"),
		{
			"gameResolution": "resolution",
			"windowScale": "window_scale",
			"isFullscreen": "fullscreen"
		}
	)
	var picture_of := func(skin: String) -> String:
		var path := paths.resolve(&"graphics", POINTERS + "%s.png" % skin)
		return path if paths.exists(path) else ""
	given.merge(devices(read, picture_of))
	return given


## Studio's vsync, its mouse turned off, and its pointer picture
## (`mouseSkin`, a windowskin): `picture_of(skin)` gives its path, empty if
## none. Its smooth textures and its camera always on the player are not
## read: the reference reads neither as the game runs.
static func devices(read: Callable, picture_of: Callable) -> Dictionary:
	var given := _fields(read.call("graphic_config"), {"isVsyncEnabled": "vsync"})
	var settings: Dictionary = read.call("devices_config")
	given.merge(_fields(settings, {"isMouseDisabled": "pointer_off"}))
	var skin: Variant = settings.get("mouseSkin")
	if skin is String and not (skin as String).is_empty():
		var path: String = picture_of.call(skin)
		if not path.is_empty():
			given["pointer"] = path
	return given


static func _fields(data: Dictionary, names: Dictionary) -> Dictionary:
	var given := {}
	for key: String in names:
		if data.has(key):
			given[names[key]] = data[key]
	return given
