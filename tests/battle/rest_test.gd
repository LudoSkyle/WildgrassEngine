extends GdUnitTestSuite

# Rest (design 39, batch 3).

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.cleanup()


func _mon(moves: Array = [&"rest"], ability := &"") -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"ability": ability})


## A wild battle, started, nothing said yet, the player's Pokémon at 10 HP
## and faster; `double` two on each side.
func _battle(own: Array, foe: Array, double := false) -> WgBattle:
	var battle := _world.battle(own, foe, 1)
	battle.setup.double = double
	battle.start()
	_own(battle).hp = 10
	_own(battle).stages[&"speed"] = 1
	battle.events.clear()
	return battle


func _own(battle: WgBattle) -> WgBattler:
	return battle.active(0, 0)


## A turn, each of the player's Pokémon choosing its first move; what is
## said.
func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	for _own_one in battle.setup.sides[0].size() if battle.setup.double else 1:
		events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return World.said(events)


func test_its_user_falls_asleep_its_status_replaced_then_all_its_hp_back() -> void:
	var battle := _battle([_mon()], [_mon([&"splash"])])
	var own := _own(battle)
	own.status = &"poison"
	own.status_effect = WgBattle.STATUS_EFFECTS[&"poison"].new(battle, own)
	var said := _turn(battle)
	var fell := said.find("wg.battle.status.sleep")
	assert_int(fell).is_not_equal(-1)
	# Its status's animation (feature 47) between its event and its words.
	assert_array(said.slice(fell - 2, fell)).is_equal(["status plainmon", "animation plainmon"])
	assert_array(said.slice(fell + 1, fell + 3)).is_equal(["hp plainmon", "wg.battle.rest.healthy"])
	assert_int(own.hp).is_equal(own.max_hp)
	assert_str(String(own.status)).is_equal("sleep")
	assert_int(own.status_count).is_equal(3)


func test_asleep_two_turns_it_acts_on_the_third() -> void:
	var battle := _battle([_mon([&"rest", &"tackle"])], [_mon([&"splash"])])
	_turn(battle)
	var asleep := 0
	for turn in 3:
		var said := _turn(battle)
		if said.has("wg.battle.fast_asleep"):
			asleep += 1
		elif said.has("wg.battle.woke_up"):
			break
	assert_int(asleep).is_equal(2)
	assert_str(String(_own(battle).status)).is_empty()


func test_early_bird_keeps_it_asleep_one_turn_as_the_main_games() -> void:
	var battle := _battle([_mon([&"rest"], &"early_bird")], [_mon([&"splash"])])
	_turn(battle)
	assert_int(_own(battle).status_count).is_equal(2)
	assert_array(_turn(battle)).contains(["wg.battle.fast_asleep"])
	assert_array(_turn(battle)).contains(["wg.battle.woke_up"])


func test_at_full_hp_it_stays_awake_no_banner() -> void:
	var battle := _battle([_mon()], [_mon([&"splash"])])
	_own(battle).hp = _own(battle).max_hp
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.rest.stays_awake"])
	assert_array(said).not_contains(["ability plainmon", "wg.battle.status.sleep"])
	assert_str(String(_own(battle).status)).is_empty()


func test_insomnia_vital_spirit_or_sweet_veil_its_banner_then_it_stays_awake() -> void:
	for ability: StringName in [&"insomnia", &"vital_spirit", &"sweet_veil", &"comatose"]:
		var battle := _battle([_mon([&"rest"], ability)], [_mon([&"splash"])])
		var said := _turn(battle)
		var banner := said.find("ability plainmon")
		assert_int(banner).is_not_equal(-1)
		assert_str(said[banner + 1]).is_equal("wg.battle.rest.stays_awake")
		assert_int(_own(battle).hp).is_equal(10)
		assert_str(String(_own(battle).status)).is_empty()


func test_an_ally_s_sweet_veil_keeps_it_awake_as_the_main_games() -> void:
	var battle := _battle(
		[_mon(), _mon([&"splash"], &"sweet_veil")], [_mon([&"splash"]), _mon([&"splash"])], true
	)
	var said := _turn(battle)
	assert_array(said).contains(["ability plainmon", "wg.battle.rest.stays_awake"])
	assert_str(String(_own(battle).status)).is_empty()


func test_leaf_guard_in_the_sun_keeps_it_awake_as_the_main_games() -> void:
	for sunny: bool in [true, false]:
		var battle := _battle([_mon([&"rest"], &"leaf_guard")], [_mon([&"splash"])])
		battle.weather = Weather.new(&"sunny", 5) if sunny else null
		_turn(battle)
		assert_str(String(_own(battle).status)).is_equal("" if sunny else "sleep")


func test_on_electric_or_misty_terrain_it_fails_with_the_terrain_s_words() -> void:
	var words: Dictionary[StringName, String] = {
		&"electric_terrain": "wg.battle.electric_terrain.protected",
		&"misty_terrain": "wg.battle.mist.protected",
		&"psychic_terrain": "",
	}
	for terrain: StringName in words:
		var battle := _battle([_mon()], [_mon([&"splash"])])
		battle.terrain = Terrain.new(terrain, 5, battle)
		var said := _turn(battle)
		if words[terrain].is_empty():
			assert_str(String(_own(battle).status)).is_equal("sleep")
		else:
			assert_array(said).contains([words[terrain]])
			assert_str(String(_own(battle).status)).is_empty()


func test_heal_block_refuses_it() -> void:
	var battle := _battle([_mon()], [_mon([&"splash"])])
	_own(battle).add_effect(HealBlock.new())
	var refusal := BattleField.move_refusal(battle, _own(battle), _world.moves.find(&"rest"))
	assert_array(World.said(refusal)).contains(["wg.battle.heal_move_blocked"])
