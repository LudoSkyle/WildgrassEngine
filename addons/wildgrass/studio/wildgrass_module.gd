@tool
## The Studio layer as an import module: found by the engine, it plugs a
## Pokémon Studio project in (`studio.gd`). `Wildgrass.module(&"studio")`.
extends WgImportModule

const _Studio := preload("res://addons/wildgrass/studio/studio.gd")
const _StudioUserData := preload("res://addons/wildgrass/studio/studio_user_data.gd")
const _StudioPlayerLook := preload("res://addons/wildgrass/studio/studio_player_look.gd")
const _StudioFollowers := preload("res://addons/wildgrass/studio/studio_followers.gd")
const _CONTEXT := "res://addons/wildgrass/studio/studio_script_context.gd"

## The Studio layer; null until `start()`.
var service: _Studio
## Studio's `$user_data`, kept as each battle against a roaming Pokémon
## leaves it, where Studio's scripts run (`runs_studio_scripts`); null
## elsewhere.
var user_data: _StudioUserData
var _fought: Signal
## The hooks the player's look's `save_upgrade` is in, where Studio's
## scripts run; null elsewhere.
var _hooks: WgHooksService
## Studio's followers on the engine's line (`studio_followers.gd`), in a
## game made of a Studio project; null elsewhere (a Studio project's layer
## binds its own).
var _followers: _StudioFollowers


func _init() -> void:
	id = &"studio"


## A Studio project's data folder (`data`) and its root (`studio`).
func path_defaults() -> Dictionary[StringName, String]:
	return {&"data": "res://Data/", &"studio": "res://"}


## Makes the layer (a game may replace it: the setting
## `wildgrass/services/studio`) and installs it on a Studio project; where
## Studio's scripts run, keeps their `$user_data` as each battle against a
## roaming Pokémon leaves it, and finds a loaded game's player look again
## from its appearance set (`save_upgrade`, `studio_player_look.gd`); in a
## game made of a Studio project, its events' switches 19 and 29 and
## variables 19 and 21 are the followers' line, as the layer binds them.
func start(services: WgServices) -> void:
	service = (
		services.make(
			&"studio", _Studio, [services.paths, services.log, services.config, services.hooks]
		)
		as _Studio
	)
	if service.is_project():
		service.install(services)
	if runs_studio_scripts() and services.encounters != null:
		user_data = _StudioUserData.new(services.events)
		_fought = services.encounters.roaming.fought
		_fought.connect(user_data.keep_roamer)
	if runs_studio_scripts():
		_hooks = services.hooks
		_hooks.add(&"save_upgrade", &"wildgrass_studio_look", _StudioPlayerLook.upgrade)
		if not is_installed() and services.followers != null:
			_followers = _StudioFollowers.new(services)


func is_installed() -> bool:
	return service != null and service.installed


func stop() -> void:
	if service != null:
		service.uninstall()
	if user_data != null and _fought.get_object() != null:
		_fought.disconnect(user_data.keep_roamer)
	user_data = null
	if _hooks != null:
		_hooks.remove(&"save_upgrade", &"wildgrass_studio_look")
	_hooks = null
	if _followers != null:
		_followers.release()
	_followers = null


## True if the game's events run Studio's scripts: its script context is
## Studio's, or one made from it (a Studio project, or a game made of one).
static func runs_studio_scripts() -> bool:
	var path := str(ProjectSettings.get_setting(WgScriptContext.SETTING, ""))
	var script: Script = load(path) as Script if ResourceLoader.exists(path) else null
	while script != null:
		if script.resource_path == _CONTEXT:
			return true
		script = script.get_base_script()
	return false
