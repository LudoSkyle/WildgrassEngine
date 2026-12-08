@tool
## The Studio layer in the editor: Studio's text files stay as they are, not
## turned into translations.
extends WgModuleEditor

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _StudioTexts := preload("res://addons/wildgrass/studio/studio_texts.gd")
const _StudioImport := preload("res://addons/wildgrass/studio/studio_import.gd")


func enter(_plugin: EditorPlugin) -> void:
	EditorInterface.get_resource_filesystem().filesystem_changed.connect(_keep_studio_texts)


func leave(_plugin: EditorPlugin) -> void:
	EditorInterface.get_resource_filesystem().filesystem_changed.disconnect(_keep_studio_texts)


func _keep_studio_texts() -> void:
	var made: Array[String] = []
	var changed := _StudioImport.keep_files(
		_Paths.new(false).resolve(&"data", _StudioTexts.FOLDER), made
	)
	if changed.is_empty():
		return
	EditorInterface.get_resource_filesystem().reimport_files(changed)
	for path in made:
		DirAccess.remove_absolute(path)
	EditorInterface.get_resource_filesystem().scan()
