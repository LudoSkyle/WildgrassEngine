extends GdUnitTestSuite

# The import of Studio's battle look (feature 33, step 9): the pictures
# the battle screen draws copied, a triple's `_3v3` ones too.

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	StudioBattleLook.prepare(_world)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_the_importer_copies_the_battle_screen_s_pictures() -> void:
	var importer := StudioMaps.new(_world.sandbox.root + "Data", _world.sandbox.root + "maps")
	importer.config_folder = _world.sandbox.root + "config"
	importer.fonts_folder = _world.sandbox.root + "game/fonts/"
	importer.skins_folder = _world.sandbox.root + "game/skins/"
	importer.interface_folder = _world.sandbox.root + "game/interface/"
	importer.write_look()
	(
		assert_array(Array(DirAccess.get_files_at(_world.sandbox.root + "game/interface/battle/")))
		. contains_exactly_in_any_order(
			[
				"ability_bar_actor.png",
				"ability_bar_ally.png",
				"ability_bar_enemy.png",
				"actions_en.png",
				"actions_fr.png",
				"actions_safari_en.png",
				"actions_safari_fr.png",
				"arrow.png",
				"background.png",
				"ball.png",
				"ball_dead.png",
				"ball_normal.png",
				"ball_null.png",
				"ball_sick.png",
				"ball_win_actor.png",
				"ball_win_enemy.png",
				"bars_exp.png",
				"bars_exp_distrib.png",
				"bars_hp.png",
				"battlebar_actor.png",
				"battlebar_ally.png",
				"battlebar_en.png",
				"battlebar_enemy.png",
				"battlebar_exp.png",
				"battlebar_fr.png",
				"button_mega.png",
				"button_mega_activated.png",
				"button_x.png",
				"button_y.png",
				"description_box.png",
				"exp_level_up.png",
				"exp_stats_bar.png",
				"expbar.png",
				"last_item_box.png",
				"pp_box.png",
				"target_bar_ally.png",
				"target_bar_enemy.png",
				"target_bar_player.png",
				"types.png",
				"bars_exp_3v3.png",
				"bars_hp_3v3.png",
				"battlebar_3v3_en.png",
				"battlebar_3v3_fr.png",
				"battlebar_actor_3v3.png",
				"battlebar_ally_3v3.png",
				"battlebar_enemy_3v3.png",
				"battlebar_exp_3v3.png",
				"target_bar_ally_3v3.png",
				"target_bar_enemy_3v3.png",
				"target_bar_player_3v3.png",
			]
		)
	)
