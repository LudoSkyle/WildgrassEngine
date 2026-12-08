@tool
## A module that reads another tool's projects and plugs them into the
## engine, as the Studio layer does. The engine finds it by its file,
## `wildgrass_module.gd` (see `core/modules/modules.gd`), and names none:
## removing a module's folder leaves an engine that works.
class_name WgImportModule
extends RefCounted

## Its name, as `Wildgrass.module()` finds it.
var id: StringName = &""


## The kinds of folder it adds to the engine's paths, with their defaults:
## `{kind: "res://…/"}`. A project setting `wildgrass/paths/<kind>` moves one.
func path_defaults() -> Dictionary[StringName, String]:
	return {}


## Called once the engine's services are built, before the data is read:
## plugs the project in if it is this module's.
func start(_services: WgServices) -> void:
	pass


## True once the project is plugged in.
func is_installed() -> bool:
	return false


## Takes back what `start()` plugged in: tests, a project switched.
func stop() -> void:
	pass
