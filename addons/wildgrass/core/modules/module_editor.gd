@tool
## The editor's side of an import module: `wildgrass_editor.gd`, next to
## its `wildgrass_module.gd`. Only the engine's editor plugin loads it, so
## it may use the editor's classes.
class_name WgModuleEditor
extends RefCounted


## The engine's editor plugin entered the tree.
func enter(_plugin: EditorPlugin) -> void:
	pass


## The engine's editor plugin leaves it.
func leave(_plugin: EditorPlugin) -> void:
	pass
