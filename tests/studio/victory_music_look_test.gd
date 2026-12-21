extends GdUnitTestSuite

# When the victory music starts on Studio's look (BTL-143): once the turn
# is all played, the drain after the last foe fainted and the experience
# shown first, as the reference's. The engine's look:
# tests/battle/victory_music_screen_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	StudioBattleLook.prepare(_world)
	_world.species.find(&"plainmon").forms[0].growth_rate = WgExperience.Growth.NORMAL
	_world.species.find(&"flamon").forms[0].base_experience = 100
	# Each line the screen says, among the sounds and the musics.
	_world.opened = func(screen: WgBattleScreen) -> void:
		screen.said.connect(
			func(text: String) -> void: _world.fake_audio.played.append("said " + text)
		)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The first of `played` that has `part` in it; -1 if none.
static func _first(played: Array, part: String) -> int:
	for at in played.size():
		if str(played[at]).contains(part):
			return at
	return -1


func test_the_victory_music_after_the_drain_and_the_experience() -> void:
	var plainmon := _world.make(&"plainmon", [&"giga_drain"], 50)
	plainmon.experience = WgExperience.total(WgExperience.Growth.NORMAL, 50)
	plainmon.hp = 10
	_world.add_party([plainmon])
	var foe := _world.make(&"flamon", [&"tackle"], 5)
	foe.hp = 1
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _world.play(_world.wild(foe))).is_equal("won")
	var played := _world.fake_audio.played
	var drained := _first(played, "energy drained")
	var gained := _first(played, "gained")
	var music := played.find("play wild_victory")
	assert_int(drained).override_failure_message(str(played)).is_greater(played.find("play faint"))
	assert_int(gained).override_failure_message(str(played)).is_greater(drained)
	assert_int(music).is_greater(gained)
	assert_int(played.count("play wild_victory")).is_equal(1)
