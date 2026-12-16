## Studio's title and credits as the engine's `title` and `credits`
## configs, read from Studio's config files at their first use.
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")

## The title's images, inside the graphics folder.
const TITLES := "titles/"


## Studio's splashes, its language at first launch, its controls' delay, its
## game's name, its title images when they exist; no prompt. `read` gives a
## Studio config file by its name.
static func title_config(read: Callable, paths: _Paths) -> Dictionary:
	var scene: Dictionary = read.call("scene_title_config")
	var given := _fields(
		scene,
		{"isLanguageSelectionEnabled": "choose_language", "controlWaitTime": "controls_delay"}
	)
	var splashes: Variant = scene.get("additionalSplashes")
	if splashes is Array:
		given["splashes"] = (splashes as Array).map(
			func(splash: Variant) -> String:
				return paths.resolve(&"graphics", TITLES + "%s.png" % splash)
		)
	given.merge(_fields(read.call("infos_config"), {"gameTitle": "name"}))
	given["show_prompt"] = false
	var music := str(scene.get("bgmName", ""))
	if not music.is_empty():
		given["music"] = paths.resolve(&"studio", music)
	for field: String in ["background", "logo"]:
		var path := paths.resolve(
			&"graphics", TITLES + ("title" if field == "logo" else field) + ".png"
		)
		if paths.exists(path):
			given[field] = path
	return given


## Studio's credits (its `credits_config`): its splash among the titles'
## images, its music, its chief and leaders, its text, its line height,
## scroll speed and leaders' spacing.
static func credits_config(read: Callable, paths: _Paths) -> Dictionary:
	var credits: Dictionary = read.call("credits_config")
	var given := _fields(
		credits,
		{
			"gameCredits": "text",
			"lineHeight": "line_height",
			"scrollSpeed": "speed",
			"leaderSpacing": "leader_spacing",
			"chiefProjectTitle": "chief_title",
			"chiefProjectName": "chief_name",
		}
	)
	var splash := str(credits.get("projectSplash", ""))
	if not splash.is_empty():
		given["splash"] = paths.resolve(&"graphics", TITLES + "%s.png" % splash)
	var music := str(credits.get("bgm", ""))
	if not music.is_empty():
		given["music"] = paths.resolve(&"studio", music)
	if credits.get("leaders") is Array:
		var leaders := []
		for leader: Variant in credits["leaders"]:
			if leader is Dictionary:
				var named: Dictionary = leader
				leaders.append(
					{"title": str(named.get("title", "")), "name": str(named.get("name", ""))}
				)
		given["leaders"] = leaders
	return given


## The fields of `data` the engine has a use for, renamed.
static func _fields(data: Dictionary, names: Dictionary) -> Dictionary:
	var given := {}
	for key: String in names:
		if data.has(key):
			given[names[key]] = data[key]
	return given
