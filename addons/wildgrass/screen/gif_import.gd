@tool
## Imports a GIF file as a `WgAnimatedPicture` (feature 21, step 4): any
## game drops a GIF in and shows it as a picture. Added by the engine's
## editor plugin.
extends EditorImportPlugin

const _GifReader := preload("res://addons/wildgrass/screen/gif_reader.gd")


func _get_importer_name() -> String:
	return "wildgrass.animated_picture"


func _get_visible_name() -> String:
	return "Animated picture"


func _get_recognized_extensions() -> PackedStringArray:
	return PackedStringArray(["gif"])


func _get_save_extension() -> String:
	return "res"


func _get_resource_type() -> String:
	return "Resource"


func _get_preset_count() -> int:
	return 1


func _get_preset_name(_preset_index: int) -> String:
	return "Default"


func _get_import_options(_path: String, _preset_index: int) -> Array[Dictionary]:
	return []


func _get_option_visibility(_path: String, _option: StringName, _options: Dictionary) -> bool:
	return true


func _get_priority() -> float:
	return 1.0


func _get_import_order() -> int:
	return IMPORT_ORDER_DEFAULT


func _import(
	source_file: String,
	save_path: String,
	_options: Dictionary,
	_platform_variants: Array[String],
	_gen_files: Array[String]
) -> Error:
	return _GifReader.save(source_file, "%s.%s" % [save_path, _get_save_extension()])
