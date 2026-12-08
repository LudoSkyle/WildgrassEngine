@tool
## The Studio layer as an import module: found by the engine, it plugs a
## Pokémon Studio project in (`studio.gd`). `Wildgrass.module(&"studio")`.
extends WgImportModule

const _Studio := preload("res://addons/wildgrass/studio/studio.gd")

## The Studio layer; null until `start()`.
var service: _Studio


func _init() -> void:
	id = &"studio"


## A Studio project's data folder (`data`) and its root (`studio`).
func path_defaults() -> Dictionary[StringName, String]:
	return {&"data": "res://Data/", &"studio": "res://"}


## Makes the layer (a game may replace it: the setting
## `wildgrass/services/studio`) and installs it on a Studio project.
func start(services: WgServices) -> void:
	service = (
		services.make(
			&"studio", _Studio, [services.paths, services.log, services.config, services.hooks]
		)
		as _Studio
	)
	if service.is_project():
		service.install(services)


func is_installed() -> bool:
	return service != null and service.installed


func stop() -> void:
	if service != null:
		service.uninstall()
