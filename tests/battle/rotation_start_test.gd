extends GdUnitTestSuite

# Starting a rotation battle (feature 46): a trainer's own flag,
# `start_trainer()`'s option, the event command's field; unread beside
# another trainer. The battle itself: rotation_battle_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World
## The battle the screen showed.
var _battle: WgBattle


func before_test() -> void:
	_world = World.new(self)
	_battle = null
	_world.opened = func(screen: WgBattleScreen) -> void: _battle = screen.battle


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A trainer made by hand, its one Pokémon weak.
func _trainer(name: String, rotation := false) -> WgTrainer:
	var trainer := WgTrainer.new()
	trainer.title = "Ace"
	trainer.name = name
	trainer.money = 10
	trainer.rotation = rotation
	trainer.triple = true
	trainer.party.assign([{"pokemon": _world.make(&"flamon", [&"splash"], 5)}])
	return trainer


## Plays the trainer `id`'s battle, `options` given, the player's strong
## Pokémon using its first move each turn.
func _fight(id: Variant, options := {}) -> StringName:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var pressed: Array[String] = []
	for _press in 20:
		pressed.append("ui_accept")
	_world.inputs.assign(pressed)
	return await _world.run(
		func() -> StringName: return await _world.battles.start_trainer(id, options)
	)


func test_a_trainer_whose_rotation_is_on_fights_in_rotation_its_triple_unread() -> void:
	assert_str(await _fight(_trainer("Amy", true))).is_equal("won")
	assert_bool(_battle.setup.rotation).is_true()
	assert_bool(_battle.setup.triple).is_false()
	assert_bool(_battle.setup.double).is_false()
	assert_int(_battle.places()).is_equal(1)


func test_the_option_fights_one_battle_in_rotation_whatever_the_trainer_s_flag() -> void:
	assert_str(await _fight(_trainer("Amy"), {"rotation": true})).is_equal("won")
	assert_bool(_battle.setup.rotation).is_true()


func test_beside_another_trainer_rotation_is_unread() -> void:
	var lou := _trainer("Lou")
	await _fight(_trainer("Amy", true), {"rotation": true, "with": lou})
	assert_bool(_battle.setup.rotation).is_false()
	assert_bool(_battle.setup.double).is_true()


func test_the_event_command_asks_for_rotation_in_its_rules() -> void:
	var command := WgEventTrainerBattle.new()
	command.trainer = &"amy"
	assert_bool(command.rules(null)["rotation"]).is_false()
	command.rotation = true
	assert_bool(command.rules(null)["rotation"]).is_true()
