extends GdUnitTestSuite

# Studio's moves in a battle (feature 33): as Studio writes them, their
# procedures, statuses, stages, flags and targets do what the engine's do.

const World := preload("res://tests/support/battle_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	if _studio != null:
		_studio.uninstall()
	_world.root.free()
	_world.cleanup()


## A move as Studio writes it: `more` over a status move of no flag.
func _studio_move(id: String, number: int, more: Dictionary) -> void:
	var data := {
		"klass": "Move",
		"id": number,
		"dbSymbol": id,
		"mapUse": 0,
		"battleEngineMethod": "s_status",
		"type": "normal",
		"power": 0,
		"accuracy": 0,
		"pp": 20,
		"category": "status",
		"movecriticalRate": 1,
		"priority": 0,
		"isUnfreeze": false,
		"isPowder": false,
		"battleEngineAimedTarget": "adjacent_pokemon",
		"battleStageMod": [],
		"moveStatus": [],
		"effectChance": 0,
	}
	data.merge(more, true)
	_world.sandbox.write_json("Data/Studio/moves/%s.json" % id, data)


func _install() -> void:
	_studio_move("glare", 137, {"moveStatus": [{"status": "PARALYZED", "luckRate": 100}]})
	_studio_move(
		"stun_spore",
		78,
		{
			"type": "grass",
			"isPowder": true,
			"moveStatus": [{"status": "PARALYZED", "luckRate": 100}]
		}
	)
	_studio_move(
		"leer",
		43,
		{
			"battleEngineMethod": "s_stat",
			"battleStageMod": [{"battleStage": "DFE_STAGE", "modificator": -1}]
		}
	)
	_studio_move(
		"bulk_up",
		339,
		{
			"battleEngineMethod": "s_self_stat",
			"battleEngineAimedTarget": "user",
			"battleStageMod":
			[
				{"battleStage": "ATK_STAGE", "modificator": 1},
				{"battleStage": "DFE_STAGE", "modificator": 1}
			]
		}
	)
	_studio_move(
		"sacred_fire",
		221,
		{
			"battleEngineMethod": "s_basic",
			"type": "fire",
			"power": 100,
			"category": "physical",
			"isUnfreeze": true,
			"effectChance": 100,
			"moveStatus": [{"status": "BURN", "luckRate": 50}]
		}
	)
	_studio_move(
		"double_kick",
		24,
		{"battleEngineMethod": "s_2hits", "type": "fighting", "power": 30, "category": "physical"}
	)
	_studio = StudioProject.install(_world)


func _battle(own_moves: Array, foe: StringName = &"plainmon") -> WgBattle:
	var battle := _world.battle(
		[_world.make(&"plainmon", own_moves)], [_world.make(foe, [&"swords_dance"])]
	)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	return battle


func _turn(battle: WgBattle, index := 0) -> Array[String]:
	battle.choose(WgBattleChoice.use(index))
	return World.keys(battle.play_turn())


func test_studio_s_statuses_and_stages_work_in_a_battle() -> void:
	_install()
	var battle := _battle([&"glare", &"leer", &"bulk_up"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_turn(battle)).contains(["wg.battle.status.paralysis.wild"])
	assert_str(foe.status).is_equal("paralysis")
	assert_array(_turn(battle, 1)).contains(["wg.battle.stat.defense.fell.wild"])
	assert_array(_turn(battle, 2)).contains(
		["wg.battle.stat.attack.rose", "wg.battle.stat.defense.rose"]
	)
	assert_array([foe.stages[&"defense"], own.stages[&"attack"], own.stages[&"defense"]]).is_equal(
		[-1, 1, 1]
	)


func test_studio_s_flags_work_in_a_battle() -> void:
	_install()
	var battle := _battle([&"stun_spore"], &"leafmon")
	assert_array(_turn(battle)).contains(["wg.battle.unaffected.wild"])
	battle = _battle([&"sacred_fire"])
	battle.config.thaw_chance = 0
	BattleStatuses.give_status(battle, battle.sides[0][0], &"freeze")
	var keys := _turn(battle)
	assert_array(keys).contains(["wg.battle.melted", "wg.battle.used"])
	# Its one status, at 50 of 100, is the only one: always given.
	assert_str(battle.sides[1][0].status).is_equal("burn")


func test_a_studio_procedure_the_engine_lacks_still_hits() -> void:
	# A battle method no engine will have, so that the move stays one it
	# lacks.
	_studio_move(
		"odd_blow",
		9001,
		{
			"battleEngineMethod": "s_odd_blow",
			"type": "normal",
			"power": 60,
			"category": "physical",
			"accuracy": 100
		}
	)
	_install()
	var battle := _battle([&"odd_blow"])
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	assert_int(foe.hp).is_less(foe.max_hp)
	(
		assert_array(
			_world.logged.filter(func(line: String) -> bool: return line.contains("'odd_blow'"))
		)
		. has_size(1)
	)
