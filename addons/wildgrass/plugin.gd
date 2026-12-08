@tool
extends EditorPlugin

const AUTOLOAD_NAME := "Wildgrass"
const AUTOLOAD_PATH := "res://addons/wildgrass/wildgrass.gd"
const SHADER_GLOBAL := "shader_globals/game_time"
const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Modules := preload("res://addons/wildgrass/core/modules/modules.gd")
const _GifImport := preload("res://addons/wildgrass/screen/gif_import.gd")

## The editor's side of each import module found.
var _editors: Array[WgModuleEditor] = []
var _gif_import: EditorImportPlugin


func _enable_plugin() -> void:
	add_autoload_singleton(AUTOLOAD_NAME, AUTOLOAD_PATH)
	if not ProjectSettings.has_setting(SHADER_GLOBAL):
		ProjectSettings.set_setting(SHADER_GLOBAL, {"type": "float", "value": 0.0})
		ProjectSettings.save()


func _disable_plugin() -> void:
	remove_autoload_singleton(AUTOLOAD_NAME)


## Shows the path settings in Project Settings, with their defaults, the
## import modules' too; they are saved only once changed. A GIF is imported
## as an animated picture. Then each module's editor side enters.
func _enter_tree() -> void:
	_gif_import = _GifImport.new()
	add_import_plugin(_gif_import)
	_Modules.find()
	var defaults := _Paths.defaults()
	for kind: StringName in defaults:
		var key := _Paths.SETTING_PREFIX + kind
		if not ProjectSettings.has_setting(key):
			ProjectSettings.set_setting(key, defaults[kind])
		ProjectSettings.set_initial_value(key, defaults[kind])
		ProjectSettings.add_property_info(
			{"name": key, "type": TYPE_STRING, "hint": PROPERTY_HINT_DIR}
		)
		ProjectSettings.set_as_basic(key, true)
	for folder in _Modules.folders():
		var path := folder + _Modules.EDITOR_FILE
		var script := load(path) as GDScript if ResourceLoader.exists(path) else null
		var made: Variant = script.new() if script != null and script.can_instantiate() else null
		if made is WgModuleEditor:
			_editors.append(made)
			(made as WgModuleEditor).enter(self)
		elif script != null:
			push_error("Wildgrass: %s does not extend WgModuleEditor" % path)


func _exit_tree() -> void:
	remove_import_plugin(_gif_import)
	_gif_import = null
	for editor in _editors:
		editor.leave(self)
	_editors.clear()
