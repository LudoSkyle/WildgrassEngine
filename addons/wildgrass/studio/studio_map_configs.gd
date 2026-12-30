## The game's configs the map importer fills from Studio's project (feature
## 10 ter): the map numbers, where a new game starts, the berry trees'
## sheets, the paces, the battles' switches, the options, the text colors
## and Studio's look. Each writes into the game's config folder, its other fields kept.
extends RefCounted

## The pictures Studio's screens use, as Studio's `graphics/` names them,
## and where they go in the look's `interface_folder`: copied by
## `write_look()`.
const INTERFACE_PICTURES: Dictionary[String, String] = {
	"interface/menu_button": "menu_button",
	"interface/menu_icons": "menu_icons",
	"interface/numin_bg": "numin_bg",
	"interface/bag/arrow": "bag/arrow",
	"interface/bag/bag": "bag/bag",
	"interface/bag/bag_girl": "bag/bag_girl",
	"interface/bag/button_list": "bag/button_list",
	"interface/bag/button_scroll": "bag/button_scroll",
	"interface/bag/icon_fav": "bag/icon_fav",
	"interface/bag/num_x": "bag/num_x",
	"interface/bag/overlay_en": "bag/overlay_en",
	"interface/bag/overlay_fr": "bag/overlay_fr",
	"interface/bag/pockets_active": "bag/pockets_active",
	"interface/bag/pockets_inactive": "bag/pockets_inactive",
	"interface/bag/scroll": "bag/scroll",
	"interface/bag/search_bar": "bag/search_bar",
	"interface/bag/selec_compact_shadow": "bag/selec_compact_shadow",
	"interface/bag/selec_wide_shadow": "bag/selec_wide_shadow",
	"interface/bag/win_info_compact": "bag/win_info_compact",
	"interface/bag/win_info_wide": "bag/win_info_wide",
	"interface/bag/win_pocket": "bag/win_pocket",
	"interface/shop/arrow": "shop/arrow",
	"interface/shop/banner_en": "shop/banner_en",
	"interface/shop/banner_fr": "shop/banner_fr",
	"interface/shop/button_list": "shop/button_list",
	"interface/shop/button_scroll": "shop/button_scroll",
	"interface/shop/img_item_in_bag": "shop/img_item_in_bag",
	"interface/shop/item_desc_window": "shop/item_desc_window",
	"interface/shop/money_window": "shop/money_window",
	"interface/shop/pkm_desc_window": "shop/pkm_desc_window",
	"interface/shop/pkm_scroll": "shop/pkm_scroll",
	"interface/shop/scroll": "shop/scroll",
	"interface/team/fond": "team/fond",
	"interface/team/select_button": "team/select_button",
	"interface/team/win_txt": "team/win_txt",
	"interface/team/but_partyen": "team/but_partyen",
	"interface/team/but_party": "team/but_party",
	"interface/team/frameen": "team/frameen",
	"interface/team/framefr": "team/framefr",
	"interface/team/cursors": "team/cursors",
	"interface/team/hpbars": "team/hpbars",
	"interface/team/item": "team/item",
	"interface/team/but_object": "team/but_object",
	"interface/team/dark1": "team/dark1",
	"interface/team/dark2": "team/dark2",
	"interface/team/dark3": "team/dark3",
	"interface/team/dark4": "team/dark4",
	"interface/team/dark5": "team/dark5",
	"interface/team/dark6": "team/dark6",
	"interface/statutsen": "statutsen",
	"interface/statutsfr": "statutsfr",
	"interface/battlebar_gender": "battlebar_gender",
	"interface/battle/ability_bar_actor": "battle/ability_bar_actor",
	"interface/battle/ability_bar_ally": "battle/ability_bar_ally",
	"interface/battle/ability_bar_enemy": "battle/ability_bar_enemy",
	"interface/battle/actions_en": "battle/actions_en",
	"interface/battle/actions_fr": "battle/actions_fr",
	"interface/battle/actions_safari_en": "battle/actions_safari_en",
	"interface/battle/actions_safari_fr": "battle/actions_safari_fr",
	"interface/battle/arrow": "battle/arrow",
	"interface/battle/background": "battle/background",
	"interface/battle/ball": "battle/ball",
	"interface/battle/ball_dead": "battle/ball_dead",
	"interface/battle/ball_normal": "battle/ball_normal",
	"interface/battle/ball_null": "battle/ball_null",
	"interface/battle/ball_sick": "battle/ball_sick",
	"interface/battle/ball_win_actor": "battle/ball_win_actor",
	"interface/battle/ball_win_enemy": "battle/ball_win_enemy",
	"interface/battle/bars_exp": "battle/bars_exp",
	"interface/battle/bars_exp_distrib": "battle/bars_exp_distrib",
	"interface/battle/bars_hp": "battle/bars_hp",
	"interface/battle/battlebar_actor": "battle/battlebar_actor",
	"interface/battle/battlebar_ally": "battle/battlebar_ally",
	"interface/battle/battlebar_en": "battle/battlebar_en",
	"interface/battle/battlebar_enemy": "battle/battlebar_enemy",
	"interface/battle/battlebar_exp": "battle/battlebar_exp",
	"interface/battle/battlebar_fr": "battle/battlebar_fr",
	"interface/battle/button_mega": "battle/button_mega",
	"interface/battle/button_mega_activated": "battle/button_mega_activated",
	"interface/battle/button_x": "battle/button_x",
	"interface/battle/button_y": "battle/button_y",
	"interface/battle/description_box": "battle/description_box",
	"interface/battle/exp_level_up": "battle/exp_level_up",
	"interface/battle/exp_stats_bar": "battle/exp_stats_bar",
	"interface/battle/expbar": "battle/expbar",
	"interface/battle/last_item_box": "battle/last_item_box",
	"interface/battle/pp_box": "battle/pp_box",
	"interface/battle/target_bar_ally": "battle/target_bar_ally",
	"interface/battle/target_bar_enemy": "battle/target_bar_enemy",
	"interface/battle/target_bar_player": "battle/target_bar_player",
	"interface/battle/types": "battle/types",
	"interface/battle/bars_exp_3v3": "battle/bars_exp_3v3",
	"interface/battle/bars_hp_3v3": "battle/bars_hp_3v3",
	"interface/battle/battlebar_3v3_en": "battle/battlebar_3v3_en",
	"interface/battle/battlebar_3v3_fr": "battle/battlebar_3v3_fr",
	"interface/battle/battlebar_actor_3v3": "battle/battlebar_actor_3v3",
	"interface/battle/battlebar_ally_3v3": "battle/battlebar_ally_3v3",
	"interface/battle/battlebar_enemy_3v3": "battle/battlebar_enemy_3v3",
	"interface/battle/battlebar_exp_3v3": "battle/battlebar_exp_3v3",
	"interface/battle/target_bar_ally_3v3": "battle/target_bar_ally_3v3",
	"interface/battle/target_bar_enemy_3v3": "battle/target_bar_enemy_3v3",
	"interface/battle/target_bar_player_3v3": "battle/target_bar_player_3v3",
	"interface/tcard/button_background": "tcard/button_background",
	"interface/summary/memo": "summary/memo",
	"interface/summary/stats": "summary/stats",
	"interface/summary/moves": "summary/moves",
	"interface/summary/move_selector": "summary/move_selector",
	"interface/summary/arrow_up": "summary/arrow_up",
	"interface/summary/arrow_down": "summary/arrow_down",
	"interface/summary/contest": "summary/contest",
	"interface/summary/ribbons": "summary/ribbons",
	"interface/summary/ribbon_selector": "summary/ribbon_selector",
	"interface/summary/title_ribbon_selector": "summary/title_ribbon_selector",
	"interface/summary/remind": "summary/remind",
	"interface/summary/remind_selector": "summary/remind_selector",
	"interface/casino/base": "casino/base",
	"interface/casino/n0": "casino/n0",
	"interface/casino/n1": "casino/n1",
	"interface/casino/n2": "casino/n2",
	"interface/casino/n3": "casino/n3",
	"interface/casino/n4": "casino/n4",
	"interface/casino/n5": "casino/n5",
	"interface/casino/n6": "casino/n6",
	"interface/casino/n7": "casino/n7",
	"interface/casino/n8": "casino/n8",
	"interface/casino/n9": "casino/n9",
	"interface/casino/v1": "casino/v1",
	"interface/casino/v2": "casino/v2",
	"interface/casino/v3": "casino/v3",
	"interface/casino/v4": "casino/v4",
	"interface/casino/v5": "casino/v5",
	"interface/casino/v6": "casino/v6",
	"interface/casino/v7": "casino/v7",
	"interface/voltorbflip/empty_board": "voltorbflip/empty_board",
	"interface/voltorbflip/tiles": "voltorbflip/tiles",
	"interface/voltorbflip/markers": "voltorbflip/markers",
	"interface/voltorbflip/memo_tiles": "voltorbflip/memo_tiles",
	"interface/voltorbflip/memo_button": "voltorbflip/memo_button",
	"interface/voltorbflip/numbers": "voltorbflip/numbers",
	"interface/transparent_black": "transparent_black",
	"animations/voltorbflip_number": "voltorbflip_number",
	"animations/voltorbflip_explode": "voltorbflip_explode",
	"interface/contest/star": "contest/star",
	"interface/contest/hearts": "contest/hearts",
	"interface/conditions": "conditions",
	"interface/conditions_en": "conditions_en",
	"interface/conditions_fr": "conditions_fr",
	"interface/exp_bar": "exp_bar",
	"interface/bar_exp": "bar_exp",
	"interface/menu_pokemon_hp": "menu_pokemon_hp",
	"interface/types": "types",
	"interface/types_en": "types_en",
	"interface/types_fr": "types_fr",
	"interface/types_es": "types_es",
	"interface/skill_categories": "skill_categories",
	"interface/skill_learn/skill_learn": "skill_learn/skill_learn",
	"interface/skill_learn/move_selector": "skill_learn/move_selector",
	"interface/skill_learn/new_move_selector": "skill_learn/new_move_selector",
	"interface/shiny": "shiny",
	"interface/icon_pokerus_affected": "icon_pokerus_affected",
	"interface/icon_pokerus_cured": "icon_pokerus_cured",
	"pokedex/buttons": "pokedex/buttons",
	"pokedex/key_short": "pokedex/key_short",
	"pokedex/key_short_xbox": "pokedex/key_short_xbox",
	"pokedex/arrow": "pokedex/arrow",
	"pokedex/but_list": "pokedex/but_list",
	"pokedex/but_listshadow": "pokedex/but_listshadow",
	"pokedex/but_scroll": "pokedex/but_scroll",
	"pokedex/catch": "pokedex/catch",
	"pokedex/frame": "pokedex/frame",
	"pokedex/frameinfos": "pokedex/frameinfos",
	"pokedex/scroll": "pokedex/scroll",
	"pokedex/wininfos": "pokedex/wininfos",
	"pokedex/winnum": "pokedex/winnum",
	"pokedex/winsprite": "pokedex/winsprite",
	"pokedex/types": "pokedex/types",
	"pokedex/types_en": "pokedex/types_en",
	"pokedex/types_fr": "pokedex/types_fr",
	"pokedex/types_es": "pokedex/types_es",
	"icons/return": "icons/return",
	"interface/options/description": "options/description",
	"interface/options/option": "options/option",
	"interface/options/arrow": "options/arrow",
	"interface/options/frame": "options/frame",
	"interface/key_binding/cadre": "key_binding/cadre",
	"interface/key_binding/overlay_en": "key_binding/overlay_en",
	"interface/key_binding/overlay_fr": "key_binding/overlay_fr",
	"interface/key_binding/selecteur_blue": "key_binding/selecteur_blue",
	"interface/key_binding/selecteur_red": "key_binding/selecteur_red",
	"interface/load/box_main": "load/box_main",
	"interface/load/box_new": "load/box_new",
	"interface/load/box_corrupted": "load/box_corrupted",
	"interface/load/cursor_main": "load/cursor_main",
	"interface/load/cursor_corrupted_new": "load/cursor_corrupted_new",
	"interface/load/frame_load": "load/frame_load",
	"interface/load/frame_save": "load/frame_save",
	"interface/quest/quest_bg": "quest/quest_bg",
	"interface/quest/frame": "quest/frame",
	"interface/quest/win_active": "quest/win_active",
	"interface/quest/win_finished": "quest/win_finished",
	"interface/quest/win_border": "quest/win_border",
	"interface/quest/win_cat": "quest/win_cat",
	"interface/quest/arrow_frame_l": "quest/arrow_frame_l",
	"interface/quest/arrow_frame_r": "quest/arrow_frame_r",
	"interface/quest/scroll": "quest/scroll",
	"interface/quest/button_scroll": "quest/button_scroll",
	"interface/quest/arrow": "quest/arrow",
	"interface/quest/arrow_choice": "quest/arrow_choice",
	"interface/quest/prize_back": "quest/prize_back",
	"interface/quest/prize_button": "quest/prize_button",
	"interface/worldmap/background_animated": "worldmap/background_animated",
	"interface/worldmap/background_map": "worldmap/background_map",
	"interface/worldmap/cursor": "worldmap/cursor",
	"interface/worldmap/frame": "worldmap/frame",
	"interface/worldmap/zones": "worldmap/zones",
	"transitions/spritesheets/rby_wild": "transitions/rby_wild",
	"transitions/spritesheets/gold_wild": "transitions/gold_wild",
	"transitions/spritesheets/crystal_wild": "transitions/crystal_wild",
	"transitions/spritesheets/heartgold_soulsilver_wild": "transitions/heartgold_soulsilver_wild",
	"transitions/spritesheets/heartgold_soulsilver_cave_wild":
	"transitions/heartgold_soulsilver_cave_wild",
	"transitions/shaders/rby_trainer": "transitions/rby_trainer",
	"transitions/pokeball_gold": "transitions/pokeball_gold",
	"battlebacks/vs_bar/vs_white": "transitions/vs_white",
	"battlebacks/vs_bar/vs_red_crossed": "transitions/vs_red_crossed",
	"transitions/assets/team_rocket/hgss_bg_1": "transitions/hgss_bg_1",
	"transitions/assets/team_rocket/hgss_bg_2": "transitions/hgss_bg_2",
	"transitions/assets/team_rocket/hgss_strobes": "transitions/hgss_strobes",
	"transitions/spritesheets/diamant_perle_trainer_01": "transitions/diamant_perle_trainer_01",
	"transitions/spritesheets/diamant_perle_trainer_02": "transitions/diamant_perle_trainer_02",
	"transitions/spritesheets/heartgold_soulsilver_trainer_01":
	"transitions/heartgold_soulsilver_trainer_01",
	"transitions/spritesheets/heartgold_soulsilver_trainer_02":
	"transitions/heartgold_soulsilver_trainer_02",
	"transitions/black_screen": "transitions/black_screen",
	"transitions/shaders/ruby_saphir_wild": "transitions/ruby_saphir_wild",
	"transitions/shaders/diamant_perle_wild": "transitions/diamant_perle_wild",
	"transitions/shaders/diamant_perle_sea_wild": "transitions/diamant_perle_sea_wild",
	"transitions/shaders/ruby_saphir_trainer": "transitions/ruby_saphir_trainer",
	"transitions/shaders/battle_frontier_vertical": "transitions/battle_frontier_vertical",
	"transitions/shaders/battle_frontier_horizontal": "transitions/battle_frontier_horizontal",
	"transitions/assets/heartgold_soulsilver_sea_wild_01":
	"transitions/heartgold_soulsilver_sea_wild_01",
	"transitions/assets/heartgold_soulsilver_sea_wild_02":
	"transitions/heartgold_soulsilver_sea_wild_02",
	"transitions/black_out00": "transitions/black_out00",
	"transitions/black_out01": "transitions/black_out01",
	"transitions/black_out02": "transitions/black_out02",
	"transitions/black_out03": "transitions/black_out03",
	"transitions/black_out04": "transitions/black_out04",
	"transitions/black_out05": "transitions/black_out05",
	"transitions/battle_bg": "transitions/battle_bg",
	"transitions/battle_deg": "transitions/battle_deg",
	"transitions/battle_halo1": "transitions/battle_halo1",
	"transitions/battle_halo2": "transitions/battle_halo2",
	"transitions/hidden_move_background_01": "transitions/hidden_move_background_01",
	"transitions/hidden_move_background_02": "transitions/hidden_move_background_02",
	"transitions/hidden_move_background_03": "transitions/hidden_move_background_03",
	"transitions/hidden_move_background_04": "transitions/hidden_move_background_04",
	"transitions/hidden_move_background_05": "transitions/hidden_move_background_05",
	"transitions/hidden_move_strobes_01": "transitions/hidden_move_strobes_01",
}

## Studio's old map links setting (display config), read by the start of
## its name: on, linked maps share `OLD_LINK_OVERLAP` cells along their side.
const OLD_LINKS_KEY_PREFIX := "isOldMap"
const OLD_LINK_OVERLAP := 3
const _StudioExtras := preload("res://addons/wildgrass/studio/studio_extras.gd")
const _Studio := preload("res://addons/wildgrass/studio/studio.gd")
const _StudioLookSource := preload("res://addons/wildgrass/studio/look/studio_look_source.gd")
const _Reader := preload("res://addons/wildgrass/studio/marshal_reader.gd")
const _StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const _StudioMapRecords := preload("res://addons/wildgrass/studio/studio_map_records.gd")
const _StudioMapMedia := preload("res://addons/wildgrass/studio/studio_map_media.gd")
const _StudioBattleConfig := preload("res://addons/wildgrass/studio/studio_battle_config.gd")
const _StudioTileData := preload("res://addons/wildgrass/studio/studio_tile_data.gd")
const _StudioQuests := preload("res://addons/wildgrass/studio/studio_quests.gd")

## Problems met, each a line: the importer's list, appended to.
var problems: Array[String] = []
## The fields the game sets itself, over Studio's; none by default.
var extras: _StudioExtras
## The Studio project's `Data` folder.
var data_folder := ""

var _records: _StudioMapRecords


func _init(data: String, problems_list: Array[String], records: _StudioMapRecords) -> void:
	data_folder = data
	problems = problems_list
	_records = records


## Writes each Studio map's number and id into the game's map config
## (`numbers`, its other fields kept), for transfers by variables, and the
## reference's warps out of a map (`_Studio.MAP`). Returns
## its path, or "" if it could not be written.
func write_map_numbers(config_folder: String) -> String:
	var path := config_folder.path_join("map.json")
	var data: Dictionary = {}
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary:
			problems.append("%s: not a JSON object, map numbers not written" % path)
			return ""
		data = parsed
	var numbers := {}
	for symbol in _records.map_symbols():
		var record := _records.map_record(symbol)
		if record.has("id"):
			numbers[str(int(record["id"]))] = symbol
	data["numbers"] = numbers
	# The warps out of a map: an imported game runs without the Studio layer.
	data.merge(_Studio.MAP.duplicate(true), true)
	data["link_overlap"] = OLD_LINK_OVERLAP if old_links() else 0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(config_folder))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		problems.append("%s: cannot be written" % path)
		return ""
	file.store_string(JSON.stringify(data, "\t") + "\n")
	return path


## True if Studio's old map links setting is on: in its display config's
## tilemap settings (or at its top), the first key starting with
## `OLD_LINKS_KEY_PREFIX` whose value is true or false.
func old_links() -> bool:
	var path := data_folder.path_join("configs/display_config.json")
	if not FileAccess.file_exists(path):
		return false
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not read is Dictionary:
		problems.append("%s: not a JSON object, old map links not read" % path)
		return false
	var display: Dictionary = read
	var settings: Variant = display.get("tilemapSettings", {})
	for where: Variant in [settings, display]:
		if not where is Dictionary:
			continue
		for key: Variant in (where as Dictionary).keys():
			var value: Variant = (where as Dictionary)[key]
			if str(key).begins_with(OLD_LINKS_KEY_PREFIX) and value is bool:
				return value
	return false


## Writes where a new game starts, Studio's (`System.rxdata`'s start map and
## cell), into the game's title config (`start_map`, `start_cell`,
## `start_direction` down; its other fields kept, a start point dropped).
## Returns its path, or "" if Studio's start is not one of its maps.
func write_start(config_folder: String) -> String:
	var read: Variant = _Reader.new().read_file(data_folder.path_join("System.rxdata"))
	if not read is Dictionary:
		problems.append("System.rxdata could not be read: the start not written")
		return ""
	var system: Dictionary = read
	var number := int(system.get("start_map_id", 0))
	var start := ""
	for symbol in _records.map_symbols():
		if int(_records.map_record(symbol).get("id", -1)) == number:
			start = symbol
	if start.is_empty():
		problems.append("Studio's start map %d is none of its maps: the start not written" % number)
		return ""
	var path := config_folder.path_join("title.json")
	var data: Dictionary = {}
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary:
			problems.append("%s: not a JSON object, the start not written" % path)
			return ""
		data = parsed
	data.erase("start_point")
	data["start_map"] = start
	data["start_cell"] = {"x": int(system.get("start_x", 0)), "y": int(system.get("start_y", 0))}
	data["start_direction"] = {"x": 0, "y": 1}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(config_folder))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		problems.append("%s: cannot be written" % path)
		return ""
	file.store_string(JSON.stringify(data, "\t") + "\n")
	return path


## Copies Studio's berry trees' sheets (`z_bp.png` planted, `z_b<number>.png`
## each berry's, found whatever their case) where `events` puts the
## characters' and writes the `berries` config naming them (feature 28).
## Returns its path, or "" without them.
func write_berries(events: _StudioEvents, config_folder: String) -> String:
	var folder := data_folder.path_join("../graphics/characters").simplify_path()
	var planted := ""
	var prefix := ""
	var berry := RegEx.create_from_string("^(?i)(z_b)\\d+\\.png$")
	for file in (
		DirAccess.get_files_at(folder)
		if DirAccess.dir_exists_absolute(folder)
		else PackedStringArray()
	):
		var found := berry.search(file)
		if file.to_lower() == "z_bp.png":
			planted = file.get_basename()
		elif found == null:
			continue
		elif prefix.is_empty():
			prefix = found.get_string(1)
		var target := events.sheet_path(file.get_basename())
		var kept := extras != null and extras.keeps_picture(target)
		if (
			not kept
			and not _StudioMapMedia.is_fresh(
				target, FileAccess.get_modified_time(folder.path_join(file))
			)
		):
			DirAccess.make_dir_recursive_absolute(
				ProjectSettings.globalize_path(target.get_base_dir())
			)
			DirAccess.copy_absolute(folder.path_join(file), ProjectSettings.globalize_path(target))
	if planted.is_empty() and prefix.is_empty():
		return ""
	var path := config_folder.path_join("berries.json")
	var given := {
		"planted_sheet": events.sheet_path(planted) if not planted.is_empty() else "",
		"sheets": events.sheet_path(prefix + "{number}") if not prefix.is_empty() else ""
	}
	return path if _write_json(path, given) else ""


## Writes Studio's paces and cadence (`_Studio.MOVEMENT`) and its swamps'
## (`_StudioTileData.GROUND_MOVEMENT`) into the game's movement config
## (`movement.json`, its other fields kept). Returns its path, or "".
func write_movement(config_folder: String) -> String:
	var given: Dictionary = _Studio.MOVEMENT.merged(_StudioTileData.GROUND_MOVEMENT)
	return _merge_config(config_folder, "movement.json", given, "the paces")


## Writes the reference's switches and variables for battles
## (`_StudioBattleConfig.BATTLE`: no escape, experience, the return point
## and common event 3, the ally in the wild) into the game's battle config
## (`battle.json`, its other fields kept): an imported game runs without
## the Studio layer. Returns its path, or "".
func write_battle(config_folder: String) -> String:
	return _merge_config(
		config_folder, "battle.json", _StudioBattleConfig.BATTLE, "the battles' switches"
	)


## Writes the reference's Nuzlocke switches (`_StudioBattleConfig.NUZLOCKE`:
## 16 turns it on, 46 allows a defeat) into the game's `nuzlocke.json`, its
## other fields kept. Returns its path, or "".
func write_nuzlocke(config_folder: String) -> String:
	return _merge_config(
		config_folder, "nuzlocke.json", _StudioBattleConfig.NUZLOCKE, "the Nuzlocke switches"
	)


## Writes the reference's battle mode (`_StudioBattleConfig.SAFARI_MODE`:
## variable 50, the Safari at 5) into the game's `safari.json`, its other
## fields kept. Returns its path, or "".
func write_safari(config_folder: String) -> String:
	return _merge_config(
		config_folder, "safari.json", _StudioBattleConfig.SAFARI_MODE, "the Safari's variable"
	)


## Writes the reference's surfing (`_Studio.RIDE`: its common events 9,
## 10, 26 and 28, switch 4) into the game's `ride` config, its other fields
## kept: an imported game runs without the Studio layer. Returns its path,
## or "".
func write_ride(config_folder: String) -> String:
	return _merge_config(config_folder, "ride.json", _Studio.RIDE, "the surfing events")


## Writes the reference's particles' set (`_StudioTileData.PARTICLES`:
## variable 9 names it, `terrain_N`) into the game's `particles` config, its
## other fields kept: an imported game runs without the Studio layer.
## Returns its path, or "".
func write_particles_config(config_folder: String) -> String:
	return _merge_config(
		config_folder, "particles.json", _StudioTileData.PARTICLES, "the particles' set"
	)


## Writes the reference's reflections (`_StudioTileData.REFLECTIONS`: under
## the tiles, off by switch 51) into the game's `reflections` config, its
## other fields kept. Returns its path, or "".
func write_reflections(config_folder: String) -> String:
	return _merge_config(
		config_folder, "reflections.json", _StudioTileData.REFLECTIONS, "the reflections"
	)


## Writes the reference's Flash (`_Studio.LIGHTS`: switch 55 grows the
## player's light) into the game's `lights` config, its other fields kept:
## an imported game runs without the Studio layer. Returns its path, or "".
func write_lights(config_folder: String) -> String:
	return _merge_config(config_folder, "lights.json", _Studio.LIGHTS, "Flash's switch")


## Writes the reference's Pokédex (`_Studio.POKEDEX`: the list of the
## species seen, the menu's switch) into the game's `pokedex` config, its
## other fields kept: an imported game runs without the Studio layer.
## Returns its path, or "".
func write_pokedex(config_folder: String) -> String:
	return _merge_config(config_folder, "pokedex.json", _Studio.POKEDEX, "the Pokédex")


## Writes Studio's options (`_Studio.options_config()`: its order, its one
## volume as three, its message speeds) into the game's options config
## (`options.json`), and its letters a second into the `dialogue` config,
## their other fields kept. Returns the options' path, or "".
func write_options(config_folder: String) -> String:
	var source := data_folder.path_join("configs/game_options_config.json")
	var parsed: Variant = (
		JSON.parse_string(FileAccess.get_file_as_string(source))
		if FileAccess.file_exists(source)
		else {}
	)
	if not parsed is Dictionary:
		problems.append("%s: not a JSON object, Studio's order not written" % source)
		parsed = {}
	var path := _merge_config(
		config_folder, "options.json", _Studio.options_config(parsed), "the options"
	)
	_merge_config(
		config_folder,
		"dialogue.json",
		{"letters_per_second": _Studio.LETTERS_PER_SECOND},
		"the letters a second"
	)
	return path


## Writes Studio's text colors, as `events` reads them, into the `dialogue`
## config (`colors`), the rest of it kept: a script's messages color their
## words at play time. Returns its path, or "" without a palette.
func write_text_colors(events: _StudioEvents, config_folder: String) -> String:
	var colors := events.messages.palette()
	if colors.is_empty():
		return ""
	var path := config_folder.path_join("dialogue.json")
	var data: Dictionary = {}
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary:
			problems.append("%s: not a JSON object, the colors not written" % path)
			return ""
		data = parsed
	data["colors"] = colors
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(config_folder))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		problems.append("%s: cannot be written" % path)
		return ""
	file.store_string(JSON.stringify(data, "\t") + "\n")
	return path


## Studio's look (feature 27): copies its fonts into `fonts_folder`, its
## windowskins into `skins_folder`, the interface pictures its screens
## use (`INTERFACE_PICTURES`) into `interface_folder`, every trainer
## card picture into its `tcard/` (feature 35), every PC picture into its
## `pc/` (feature 37), the world map's markers into its `worldmap/`
## (feature 38), every mining game picture into its `mining_game/`, every
## picture puzzle's (`puzzle_ruines *`) into it, and every battle background
## into `battlebacks/` beside it (feature 33), writes the `look`
## and `quest_banner` configs, and Studio's frames, scrolling advance and speed into the
## `dialogue` config, the rest of it kept. The look's fields the extras name
## are theirs: a game's frames and message kits, its frames the dialogue's
## too. Returns the look's path, or "".
func write_look(
	config_folder: String, fonts_folder: String, skins_folder: String, interface_folder: String
) -> String:
	var root := data_folder.path_join("..").simplify_path()
	for copied: Array in [
		[root.path_join("Fonts"), fonts_folder, ".ttf"],
		[root.path_join("graphics/windowskins"), skins_folder, ".png"],
		[root.path_join("graphics/interface/tcard"), interface_folder.path_join("tcard"), ".png"],
		# The PC's every picture: its 16 wallpapers and their names' (feature 37).
		[root.path_join("graphics/interface/pc"), interface_folder.path_join("pc"), ".png"],
		# The world map's markers: the player's, the roamers' and a script's
		# (feature 38).
		[
			root.path_join("graphics/interface/worldmap/player_icons"),
			interface_folder.path_join("worldmap/player_icons"),
			".png"
		],
		[
			root.path_join("graphics/interface/worldmap/pokemons_icons"),
			interface_folder.path_join("worldmap/pokemons_icons"),
			".png"
		],
		[
			root.path_join("graphics/interface/worldmap/icons"),
			interface_folder.path_join("worldmap/icons"),
			".png"
		],
		# The mining game's every picture, its items' and irons'.
		[
			root.path_join("graphics/interface/mining_game"),
			interface_folder.path_join("mining_game"),
			".png"
		],
		[
			root.path_join("graphics/interface/mining_game/items"),
			interface_folder.path_join("mining_game/items"),
			".png"
		],
		[
			root.path_join("graphics/interface/mining_game/irons"),
			interface_folder.path_join("mining_game/irons"),
			".png"
		],
		# The mystery gifts' screens.
		[
			root.path_join("graphics/interface/mystery_gift"),
			interface_folder.path_join("mystery_gift"),
			".png"
		],
		# The picture puzzles' every picture: their pictures, frame and cursors.
		[root.path_join("graphics/interface"), interface_folder, ".png", "puzzle_ruines "],
		# The Mega Evolution's animation (feature 33, step 11).
		[
			root.path_join("graphics/animations/mega-evolution"),
			interface_folder.path_join("../animations/mega-evolution").simplify_path(),
			".png"
		],
		# Every battle background, its times' and its trainers' too (feature 33).
		[
			root.path_join("graphics/battlebacks"),
			interface_folder.path_join("../battlebacks").simplify_path(),
			".png"
		],
		# Their GIFs, which play in their place.
		[
			root.path_join("graphics/battlebacks"),
			interface_folder.path_join("../battlebacks").simplify_path(),
			".gif"
		],
		# The dynamic lights' every picture, which no particle names (feature 40).
		[
			root.path_join("graphics/particles/dynamic_light"),
			interface_folder.path_join("../particles/dynamic_light").simplify_path(),
			".png"
		],
	]:
		if not DirAccess.dir_exists_absolute(copied[0]):
			continue
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(copied[1]))
		var prefix: String = copied[3] if copied.size() > 3 else ""
		for file: String in DirAccess.get_files_at(copied[0]):
			if file.to_lower().ends_with(copied[2]) and file.to_lower().begins_with(prefix):
				_copy_if_changed(str(copied[0]).path_join(file), str(copied[1]).path_join(file))
	for source: String in INTERFACE_PICTURES:
		var from := root.path_join("graphics").path_join(source + ".png")
		if FileAccess.file_exists(from):
			var target := (
				interface_folder.path_join(INTERFACE_PICTURES[source] + ".png").simplify_path()
			)
			DirAccess.make_dir_recursive_absolute(
				ProjectSettings.globalize_path(target.get_base_dir())
			)
			_copy_if_changed(from, target)
	var look := _StudioLookSource.read(data_folder, fonts_folder, skins_folder, interface_folder)
	if extras != null:
		look.merge(extras.config("look"), true)
	var path := config_folder.path_join("look.json")
	if not _write_json(path, look):
		return ""
	_write_json(config_folder.path_join("quest_banner.json"), _StudioQuests.banner_config(look))
	var dialogue_path := config_folder.path_join("dialogue.json")
	var dialogue: Dictionary = {}
	if FileAccess.file_exists(dialogue_path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(dialogue_path))
		if parsed is Dictionary:
			dialogue = parsed
	dialogue["frames"] = _StudioLookSource.dialogue_frames(look)
	var speaker_skin := _StudioLookSource.speaker_skin(data_folder)
	if not speaker_skin.is_empty():
		dialogue["speaker_style"] = speaker_skin
	# A full box scrolls a line up, 16 pixels in 16 frames.
	dialogue["advance"] = "scroll"
	dialogue["scroll_speed"] = 60.0
	_write_json(dialogue_path, dialogue)
	return path


## Studio's picture or font `from` as `target`, unless the same is there
## already or the game keeps its own (`extras`).
func _copy_if_changed(from: String, target: String) -> void:
	if extras != null and extras.keeps_picture(target):
		return
	if FileAccess.get_sha256(from) != FileAccess.get_sha256(target):
		DirAccess.copy_absolute(from, ProjectSettings.globalize_path(target))


## `given` written over the config file `file_name` of `config_folder`, its
## other fields kept; `what` names them in a problem. Returns its path, or
## "".
func _merge_config(
	config_folder: String, file_name: String, given: Dictionary, what: String
) -> String:
	var path := config_folder.path_join(file_name)
	var data: Dictionary = {}
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary:
			problems.append("%s: not a JSON object, %s not written" % [path, what])
			return ""
		data = parsed
	data.merge(given.duplicate(true), true)
	if extras != null:
		data.merge(extras.config(file_name.get_basename()), true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(config_folder))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		problems.append("%s: cannot be written" % path)
		return ""
	file.store_string(JSON.stringify(data, "\t") + "\n")
	return path


func _write_json(path: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		problems.append("%s: cannot be written" % path)
		return false
	file.store_string(JSON.stringify(data, "\t") + "\n")
	return true
