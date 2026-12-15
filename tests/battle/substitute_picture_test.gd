extends GdUnitTestSuite

# A doll's picture (Substitute, design 39): the battle config's, read by
# `play()`, shown on the battle screen in the Pokémon's place, its own when
# none; Studio's from the project's graphics folder.

const World := preload("res://tests/support/battle_screen_world.gd")
const ScreenPictures := preload("res://addons/wildgrass/battle/battle_screen_pictures.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const StudioBattleConfig := preload("res://addons/wildgrass/studio/studio_battle_config.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _texture(width: int) -> ImageTexture:
	return ImageTexture.create_from_image(Image.create(width, 8, false, Image.FORMAT_RGBA8))


func test_a_doll_shows_the_battle_s_doll_picture_its_own_when_none() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": battle})
	var own_picture := screen._textures[foe]
	# None: its own, the words still said.
	screen._change_form(Substitute.picture(foe, true))
	assert_object(screen._textures[foe]).is_same(own_picture)
	var front := _texture(9)
	var back := _texture(10)
	battle.setup.substitute_front = front
	battle.setup.substitute_back = back
	screen._change_form(Substitute.picture(foe, true))
	assert_object(screen._textures[foe]).is_same(front)
	screen._shown[0] = own
	screen._change_form(Substitute.picture(own, true))
	assert_object(screen._textures[own]).is_same(back)
	assert_object(screen._picture(0).texture).is_same(back)
	await screen._play([Substitute.picture(own, false)])
	assert_object(screen._picture(0).texture).is_same(own.picture(&"back"))
	assert_object(ScreenPictures.picture(screen, foe)).is_same(own_picture)


func test_play_reads_the_doll_s_pictures_from_the_battle_config() -> void:
	var paths: Array[String] = []
	for width: int in [9, 10]:
		var path := _world.sandbox.root + "doll_%d.png" % width
		Image.create(width, 8, false, Image.FORMAT_RGBA8).save_png(path)
		paths.append(path)
	_world.battles.config().substitute_front = paths[0]
	_world.battles.config().substitute_back = paths[1]
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var read: Array[Texture2D] = []
	_world.opened = func(screen: WgBattleScreen) -> void:
		read.assign([screen.battle.setup.substitute_front, screen.battle.setup.substitute_back])
	# RUN: the cursor down then right.
	_world.inputs.assign(["ui_down", "ui_right", "ui_accept"])
	await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))
	assert_int(read.size()).is_equal(2)
	assert_int(read[0].get_width()).is_equal(9)
	assert_int(read[1].get_width()).is_equal(10)
	# The battle's own come first.
	var own := _texture(11)
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.setup.substitute_front = own
	_world.inputs.assign(["ui_down", "ui_right", "ui_accept"])
	await _world.play(battle)
	assert_object(read[0]).is_same(own)
	assert_int(read[1].get_width()).is_equal(10)


func test_studio_s_doll_is_its_project_s_pokemon_pictures_substitute() -> void:
	var paths := WgPathsService.new(true)
	var given := StudioBattleConfig.battle(paths)
	var graphics := paths.root(&"graphics")
	assert_str(str(given["substitute_front"])).is_equal(
		graphics + "pokedex/pokefront/substitute.png"
	)
	assert_str(str(given["substitute_back"])).is_equal(graphics + "pokedex/pokeback/substitute.png")
	assert_str(str(given["no_escape_flag"])).is_equal("switch_41")
	assert_bool(StudioBattleConfig.BATTLE.has("substitute_front")).is_false()
