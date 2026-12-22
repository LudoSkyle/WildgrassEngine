extends GdUnitTestSuite

# The player's picture from behind in a Studio battle (feature 33, step 9),
# read as the battle starts as the reference reads it: the back a script
# gave (`set_player_back`), actor 1's battler, else the appearance set a
# script gave, else the battle config's, else `dp_back_03`; each
# `graphics/battlers/<name>.png`.

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const Writer := preload("res://tests/support/marshal_writer.gd")
const BattlePlayer := preload("res://addons/wildgrass/studio/studio_battle_player.gd")

var _world: World
var _studio: StudioProject.Studio
var _battle: WgBattle


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	_studio = StudioProject.install(_world)
	_battle = _world.wild(_world.make(&"flamon"))
	# Each picture as high as its name is long, to tell them apart.
	for picture_name: String in ["dp_back_03", "hero_01", "player", "config"]:
		_picture(picture_name)


func after_test() -> void:
	_studio.uninstall()
	_world.root.free()
	_world.cleanup()


## `graphics/battlers/<picture_name>.png`, as wide as its name is long.
func _picture(picture_name: String) -> String:
	var folder := _world.paths.resolve(&"graphics", "battlers/")
	DirAccess.make_dir_recursive_absolute(folder)
	Image.create(picture_name.length(), 8, false, Image.FORMAT_RGBA8).save_png(
		folder + picture_name + ".png"
	)
	return folder + picture_name + ".png"


## `Data/Actors.rxdata`, actor 1's battler `battler`.
func _actors(battler: String) -> void:
	_write_actors([null, {"class": "RPG::Actor", "name": "Red", "battler_name": battler}])


## `Data/Actors.rxdata`, holding `actors`.
func _write_actors(actors: Array) -> void:
	var data := _world.paths.resolve(&"data", "")
	DirAccess.make_dir_recursive_absolute(data)
	var file := FileAccess.open(data + "Actors.rxdata", FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of(actors))
	file.close()


## The width of the battle's player picture: which it is.
func _read() -> int:
	var picture := _world.battles.player_picture(_battle)
	return picture.get_width() if picture != null else 0


func test_actor_1_s_battler_else_the_look_set_else_the_config_s_else_the_reference_s() -> void:
	# None: the reference's.
	assert_int(_read()).is_equal("dp_back_03".length())
	_world.battles.config().player_picture = _picture("config")
	assert_int(_read()).is_equal("config".length())
	_world.story.set_value(BattlePlayer.APPEARANCE_SET, "player")
	assert_int(_read()).is_equal("player".length())
	_actors("hero_01")
	assert_int(_read()).is_equal("hero_01".length())


func test_a_name_with_no_picture_is_passed_over() -> void:
	_actors("nobody")
	_world.story.set_value(BattlePlayer.APPEARANCE_SET, "nobody")
	assert_int(_read()).is_equal("dp_back_03".length())
	# Actor 1 with no battler: passed over too.
	_actors("")
	assert_int(_read()).is_equal("dp_back_03".length())
	# Not even the reference's: none.
	DirAccess.remove_absolute(_world.paths.resolve(&"graphics", "battlers/dp_back_03.png"))
	assert_object(_world.battles.player_picture(_battle)).is_null()


func test_actor_1_s_battler_and_the_look_set_none_if_unread() -> void:
	var read := BattlePlayer.new(_world.paths, _world.story)
	assert_str(read.appearance_set()).is_empty()
	# No actor 1, or not an actor.
	for actors: Array in [[null], [null, "Red"]]:
		_write_actors(actors)
		assert_str(read.actor_battler()).is_empty()


func test_the_back_a_script_gave_comes_before_actor_1_s_battler_emptied_passed_over() -> void:
	_actors("hero_01")
	_world.story.set_value(BattlePlayer.APPEARANCE_SET, "config")
	_world.story.set_value(BattlePlayer.BACK, "player")
	assert_int(_read()).is_equal("player".length())
	_world.story.set_value(BattlePlayer.BACK, "")
	assert_int(_read()).is_equal("hero_01".length())
