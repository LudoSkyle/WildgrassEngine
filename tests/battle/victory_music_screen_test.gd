extends GdUnitTestSuite

# When the victory music starts on the battle screen, the engine's look
# (BTL-143): once the turn is all played, as the reference's: after a drain
# or a heal shown after the last foe fainted, before the coins picked up
# after a wild battle, before the trainer's picture comes back. Studio's
# look: tests/studio/victory_music_look_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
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


## Plainmon, level 100, at 10 HP, knowing Giga Drain.
func _drainer() -> WgPokemon:
	var plainmon := _world.make(&"plainmon", [&"giga_drain"], 100)
	plainmon.hp = 10
	_world.add_party([plainmon])
	return plainmon


func test_wild_the_victory_music_waits_for_the_drain_after_the_last_foe_faints() -> void:
	_drainer()
	var foe := _world.make(&"flamon", [&"tackle"], 5)
	foe.hp = 1
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _world.play(_world.wild(foe))).is_equal("won")
	var played := _world.fake_audio.played
	var faint := played.find("play faint")
	var drained := _first(played, "energy drained")
	assert_int(faint).override_failure_message(str(played)).is_greater(0)
	assert_int(drained).override_failure_message(str(played)).is_greater(faint)
	assert_int(played.find("play wild_victory")).is_greater(drained)
	assert_int(played.count("play wild_victory")).is_equal(1)
	assert_str(played[-1]).is_equal("restore")


func test_wild_the_victory_music_starts_before_the_coins_picked_up() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.coins = 50
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _world.play(battle)).is_equal("won")
	var played := _world.fake_audio.played
	var music := played.find("play wild_victory")
	var picked := _first(played, "picked up $50")
	assert_int(music).override_failure_message(str(played)).is_greater(played.find("play faint"))
	assert_int(picked).is_greater(music)
	assert_int(played.count("play wild_victory")).is_equal(1)


func test_a_trainer_s_victory_music_after_the_drain_as_its_picture_comes_back() -> void:
	_drainer()
	var joey := WgTrainer.new()
	joey.id = &"joey"
	joey.title = "Youngster"
	joey.name = "Joey"
	joey.party.assign([{"species": &"flamon", "level": 2, "moves": [&"tackle"]}])
	_world.battles.trainers.register(joey)
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var result: StringName = await _world.run(
		func() -> StringName: return await _world.battles.start_trainer(&"joey")
	)
	assert_str(result).is_equal("won")
	var played := _world.fake_audio.played
	var drained := _first(played, "energy drained")
	var music := played.find("play trainer_victory")
	assert_int(drained).override_failure_message(str(played)).is_greater(0)
	assert_int(music).is_greater(drained)
	assert_int(_first(played, "You defeated")).is_greater(music)
	assert_int(played.count("play trainer_victory")).is_equal(1)


func test_lost_with_the_last_foe_fainting_too_no_victory_music() -> void:
	# Double-Edge knocks the foe's last out, its recoil the player's last.
	var plainmon := _world.make(&"plainmon", [&"double_edge"], 50)
	plainmon.hp = 1
	_world.add_party([plainmon])
	var foe := _world.make(&"flamon", [&"tackle"], 5)
	foe.hp = 1
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var battle := _world.wild(foe)
	battle.setup.can_lose = true
	assert_str(await _world.play(battle)).is_equal("lost")
	var played := _world.fake_audio.played
	assert_int(played.count("play faint")).override_failure_message(str(played)).is_equal(2)
	assert_array(played).not_contains(["play wild_victory"])
