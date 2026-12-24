## Studio's battle look on the battle screen's test world (feature 33, step
## 9): its pictures made, their sizes Studio's, the message box's skin, the
## colours' palette, the look's config, and Studio's battle screen.
extends RefCounted

const World := preload("res://tests/support/battle_screen_world.gd")
const SCENE := "res://addons/wildgrass/studio/look/studio_battle_screen.tscn"


## Prepares `world` for Studio's look.
static func prepare(world: World) -> void:
	var folder := world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		["battle/actions_en", 288, 27],
		["battle/actions_fr", 288, 27],
		["battle/actions_safari_en", 288, 27],
		["battle/actions_safari_fr", 288, 27],
		["battle/arrow", 16, 14],
		["battle/battlebar_actor", 134, 40],
		["battle/battlebar_ally", 134, 40],
		["battle/battlebar_enemy", 134, 32],
		["battle/battlebar_en", 108, 6],
		["battle/battlebar_fr", 108, 6],
		["battle/battlebar_exp", 90, 4],
		["battle/bars_hp", 92, 28],
		["battle/bars_exp", 88, 4],
		["battle/battlebar_actor_3v3", 104, 40],
		["battle/battlebar_ally_3v3", 104, 40],
		["battle/battlebar_enemy_3v3", 104, 32],
		["battle/battlebar_3v3_en", 79, 6],
		["battle/battlebar_3v3_fr", 79, 6],
		["battle/battlebar_exp_3v3", 60, 4],
		["battle/bars_hp_3v3", 63, 28],
		["battle/bars_exp_3v3", 58, 4],
		["battle/target_bar_enemy_3v3", 104, 72],
		["battle/target_bar_ally_3v3", 104, 72],
		["battle/target_bar_player_3v3", 104, 72],
		["battle/ball", 10, 10],
		["battlebar_gender", 21, 10],
		["statutsen", 25, 100],
		["shiny", 9, 9],
		["battle/types", 120, 513],
		["battle/pp_box", 49, 72],
		["battle/background", 320, 240],
		["battle/target_bar_enemy", 131, 53],
		["battle/target_bar_ally", 131, 53],
		["battle/target_bar_player", 131, 53],
		["battle/button_mega", 111, 30],
		["battle/button_mega_activated", 111, 30],
		["battle/button_x", 104, 24],
		["battle/button_y", 104, 24],
		["battle/description_box", 320, 119],
		["battle/last_item_box", 320, 119],
		["battle/ability_bar_actor", 141, 36],
		["battle/ability_bar_ally", 141, 36],
		["battle/ability_bar_enemy", 141, 36],
		["battle/ball_win_actor", 93, 7],
		["battle/ball_win_enemy", 93, 7],
		["battle/ball_normal", 13, 13],
		["battle/ball_sick", 13, 13],
		["battle/ball_dead", 13, 13],
		["battle/ball_null", 13, 13],
		["pokedex/key_short", 160, 80],
		["skill_categories", 32, 42],
		["battle/expbar", 141, 38],
		["battle/bars_exp_distrib", 79, 4],
		["battle/exp_level_up", 33, 22],
		["battle/exp_stats_bar", 320, 93],
		["transitions/battle_bg", 640, 480],
		["transitions/battle_deg", 320, 240],
		["transitions/battle_halo1", 320, 240],
		["transitions/battle_halo2", 640, 240],
	]:
		var path := folder + "%s.png" % picture[0]
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8).save_png(path)
	DirAccess.make_dir_recursive_absolute(world.sandbox.root + "skins")
	Image.create(320, 50, false, Image.FORMAT_RGBA8).save_png(
		world.sandbox.root + "skins/message_box.png"
	)
	var palette := Image.create(32, 3, false, Image.FORMAT_RGBA8)
	for id in 32:
		palette.set_pixel(id, 1, Color(id / 32.0, 0, 0))
		palette.set_pixel(id, 2, Color(0, 0, id / 32.0))
	palette.save_png(world.sandbox.root + "skins/_colors.png")
	world.config.register(&"look", WgStudioLookConfig, "look")
	world.sandbox.write_json(
		"config/look.json",
		{"interface_folder": folder, "skins_folder": world.sandbox.root + "skins/"}
	)
	world.screens.set_scene(&"battle", SCENE)
