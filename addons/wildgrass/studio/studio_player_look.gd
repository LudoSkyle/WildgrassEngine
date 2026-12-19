## The player's look as the reference names its sheets (feature 24): for an
## appearance set `<base>`, the game's characters `<base>_<m or f>_<end>`
## (`_StudioEvents.LOOK_SHEETS`) and the trainer card's picture. The
## reference finds them again from the base at each change of state; a
## saved game keeps the look's sheets, so the Studio layer's `save_upgrade`
## hook finds them again from the base as the game is loaded: a sheet the
## engine or the game took up since (the surf's, the bike's) shows.
extends RefCounted

const _StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const _StudioBattlePlayer := preload("res://addons/wildgrass/studio/studio_battle_player.gd")


## The sheets of appearance set `base` there are, by state, for `boy` and
## `girl`: their paths in the `wildgrass/paths/graphics` folder's
## `characters/`, the card's `interface/tcard/<base>_<m or f>`, else
## `<base>` for both.
static func sheet_paths(base: String) -> Dictionary:
	var graphics := _graphics()
	var made := {}
	for who: String in ["boy", "girl"]:
		var gender := "f" if who == "girl" else "m"
		var sheets := {}
		for suffix: String in _StudioEvents.LOOK_SHEETS:
			var path := graphics + "/characters/%s_%s_%s.png" % [base, gender, suffix]
			for state: String in _StudioEvents.LOOK_SHEETS[suffix] if _exists(path) else []:
				sheets[state] = path
		for card: String in [
			graphics + "/interface/tcard/%s_%s.png" % [base, gender],
			graphics + "/interface/tcard/%s.png" % base
		]:
			if _exists(card):
				sheets["card"] = card
				break
		made[who] = sheets
	return made


## The `save_upgrade` hook: the sheets the saved look lacks found again
## from its appearance set, the base of its walk's (`<base>_m_walk`,
## `<base>_f_walk`), kept in the story too (a game saved before it was); a
## sheet saved stays. A look of other sheets, or another base than the
## story's, is left as saved.
static func upgrade(parts: Dictionary, _version: String) -> Dictionary:
	if not parts.get("look") is Dictionary:
		return parts
	var look: Dictionary = parts["look"]
	var base := _base_of(look)
	var story: Dictionary = parts.get("story") if parts.get("story") is Dictionary else {}
	var values: Dictionary = story.get("values") if story.get("values") is Dictionary else {}
	var kept := str(values.get(String(_StudioBattlePlayer.APPEARANCE_SET), ""))
	if base.is_empty() or not (kept.is_empty() or kept == base):
		return parts
	var paths := sheet_paths(base)
	for who: String in ["boy", "girl"]:
		var saved: Dictionary = look.get(who) if look.get(who) is Dictionary else {}
		var found: Dictionary = paths[who]
		for state: String in found:
			if not saved.has(state):
				saved[state] = found[state]
		look[who] = saved
	if parts.get("story") is Dictionary:
		values[String(_StudioBattlePlayer.APPEARANCE_SET)] = base
		story["values"] = values
	return parts


## The appearance set whose walk the saved look's boy or girl walks with;
## "" if none.
static func _base_of(look: Dictionary) -> String:
	var folder := _graphics() + "/characters/"
	for who: String in ["boy", "girl"]:
		var sheets: Dictionary = look.get(who) if look.get(who) is Dictionary else {}
		var walk := str(sheets.get("walk", ""))
		var end := "_%s_walk.png" % ("f" if who == "girl" else "m")
		if walk.begins_with(folder) and walk.ends_with(end):
			return walk.trim_prefix(folder).trim_suffix(end)
	return ""


static func _graphics() -> String:
	var setting := str(ProjectSettings.get_setting("wildgrass/paths/graphics", "res://graphics/"))
	return setting.trim_suffix("/")


static func _exists(path: String) -> bool:
	return ResourceLoader.exists(path) or FileAccess.file_exists(path)
