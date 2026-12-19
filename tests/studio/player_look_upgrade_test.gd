extends GdUnitTestSuite

# A saved game's player look found again from its appearance set as the game
# is loaded (feature 24): the Studio layer's `save_upgrade` hook where
# Studio's scripts run (`module_test.gd`), so a sheet taken up since the game
# was saved (the surf's) shows.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const _StudioBattlePlayer := preload("res://addons/wildgrass/studio/studio_battle_player.gd")
const _StudioPlayerLook := preload("res://addons/wildgrass/studio/studio_player_look.gd")

var _world: World
var _folder: String


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	_folder = _world.sandbox.root + "graphics/characters/"
	DirAccess.make_dir_recursive_absolute(_folder)
	for name: String in ["hero_m_walk", "hero_m_run", "hero_m_surf", "hero_f_walk", "hero_f_surf"]:
		Image.create(64, 64, false, Image.FORMAT_RGBA8).save_png(_folder + name + ".png")
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "graphics/interface/tcard/")
	for card: String in ["hero", "hero_m"]:
		Image.create(8, 8, false, Image.FORMAT_RGBA8).save_png(
			_world.sandbox.root + "graphics/interface/tcard/%s.png" % card
		)
	_world.hooks.add(&"save_upgrade", &"wildgrass_studio_look", _StudioPlayerLook.upgrade)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A game saved with the look of `walk` (the boy's and the girl's) and run
## only, and `kept` in the story as its appearance set ("": none).
func _parts(walk: String, kept := "") -> Dictionary:
	var values := {}
	if not kept.is_empty():
		values[String(_StudioBattlePlayer.APPEARANCE_SET)] = kept
	return {
		"story": {"flags": [], "values": values},
		"look":
		{
			"graphic_set": false,
			"graphic": "",
			"boy": {"walk": _folder + walk + "_m_walk.png", "run": _folder + walk + "_m_run.png"},
			"girl": {"walk": _folder + walk + "_f_walk.png"}
		}
	}


func _upgraded(parts: Dictionary) -> Dictionary:
	return _world.hooks.filter(&"save_upgrade", parts, ["1.0"])


func test_an_older_look_takes_the_sheets_of_its_walk_s_appearance_set() -> void:
	var parts := _upgraded(_parts("hero"))
	var cards := _world.sandbox.root + "graphics/interface/tcard/"
	assert_dict(parts["look"]["boy"]).is_equal(
		{
			"walk": _folder + "hero_m_walk.png",
			"run": _folder + "hero_m_run.png",
			"surf": _folder + "hero_m_surf.png",
			"card": cards + "hero_m.png"
		}
	)
	assert_dict(parts["look"]["girl"]).is_equal(
		{
			"walk": _folder + "hero_f_walk.png",
			"surf": _folder + "hero_f_surf.png",
			"card": cards + "hero.png"
		}
	)
	assert_str(str(parts["story"]["values"][_StudioBattlePlayer.APPEARANCE_SET])).is_equal("hero")
	assert_bool(parts["look"]["graphic_set"]).is_false()


func test_the_look_of_the_appearance_set_kept_takes_its_sheets_too() -> void:
	var parts := _upgraded(_parts("hero", "hero"))
	var boy: Dictionary = parts["look"]["boy"]
	assert_array(boy.keys()).contains_exactly(["walk", "run", "surf", "card"])


func test_a_sheet_saved_stays_only_those_lacking_are_found() -> void:
	var parts := _parts("hero")
	parts["look"]["boy"]["run"] = "res://elsewhere/sprint.png"
	var boy: Dictionary = _upgraded(parts)["look"]["boy"]
	assert_array([boy["run"], boy["surf"]]).is_equal(
		["res://elsewhere/sprint.png", _folder + "hero_m_surf.png"]
	)


func test_a_girl_s_walk_alone_gives_the_appearance_set() -> void:
	var parts := _parts("hero")
	parts["look"]["boy"] = {}
	var girl: Dictionary = _upgraded(parts)["look"]["girl"]
	assert_array(girl.keys()).contains_exactly(["walk", "surf", "card"])


func test_another_look_or_another_base_than_the_story_s_is_left_as_saved() -> void:
	var custom := _parts("hero")
	custom["look"]["boy"]["walk"] = "res://elsewhere/hero_m_walk.png"
	custom["look"]["girl"]["walk"] = "res://elsewhere/hero_f_walk.png"
	for parts: Dictionary in [custom, _parts("hero", "knight")]:
		var saved: Dictionary = parts.duplicate(true)
		assert_dict(_upgraded(parts)).is_equal(saved)
	var none := {"look": {"graphic_set": false, "graphic": ""}, "story": {"flags": []}}
	assert_dict(_upgraded(none.duplicate(true))).is_equal(none)
	assert_dict(_upgraded({"story": {"flags": []}})).is_equal({"story": {"flags": []}})


func test_a_game_loaded_keeps_its_look_s_appearance_set_in_the_story() -> void:
	var game := {"format": 1, "game_version": "", "parts": _parts("hero")}
	DirAccess.make_dir_recursive_absolute(_world.save.path_of(1).get_base_dir())
	var file := FileAccess.open(_world.save.path_of(1), FileAccess.WRITE)
	file.store_string(JSON.stringify(game))
	file.close()
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_str(str(_world.story.value(_StudioBattlePlayer.APPEARANCE_SET))).is_equal("hero")
