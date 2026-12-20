extends GdUnitTestSuite

# Reckless, Pure Power, Fur Coat, Flare Boost, Mega Launcher, Filter, Solid
# Rock, Prism Armor, Neuroforce, Fluffy and Shadow Shield (design 41,
# batch 35): rows in the factor scripts, no banner.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(ability := &"", moves: Array = [&"splash"], species := &"plainmon") -> WgPokemon:
	return _world.make(species, moves, 50, {"ability": ability})


## A wild battle started, no critical hit, the damage's random factor at
## 100, the player's Pokémon faster.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	return battle


func _ability(battle: WgBattle, battler: WgBattler) -> WgAbilityEffect:
	return BattleField.ability_of(battle, battler)


## A copy of `id` with `changes` set on it.
func _made(id: StringName, changes := {}) -> WgMove:
	var move := _world.moves.find(id).duplicate() as WgMove
	for key: String in changes:
		move.set(key, changes[key])
	return move


## The HP the foe loses from the player's first move, `own` and `foe`
## holding these abilities.
func _lost(own: WgPokemon, foe: WgPokemon) -> int:
	var battle := _battle([own], [foe])
	var target: WgBattler = battle.sides[1][0]
	var hp := target.hp
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	return hp - target.hp


# --- The power -------------------------------------------------------------------------


func test_reckless_strengthens_its_recoil_moves_and_struggle_by_a_fifth() -> void:
	var battle := _battle([_mon(&"reckless")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var reckless := _ability(battle, own)
	var edge := _world.moves.find(&"double_edge")
	var struggle := _made(&"tackle", {"effect": &"struggle"})
	assert_float(reckless.base_power_multiplier(own, foe, edge, 120)).is_equal(1.2)
	assert_float(reckless.base_power_multiplier(own, foe, struggle, 50)).is_equal(1.2)
	assert_float(reckless.base_power_multiplier(own, foe, _made(&"tackle"), 40)).is_equal(1.0)
	assert_float(reckless.base_power_multiplier(foe, own, edge, 120)).is_equal(1.0)


func test_a_reckless_double_edge_hits_harder() -> void:
	var plain := _lost(_mon(&"", [&"double_edge"]), _mon(&"", [&"splash"], &"mudmon"))
	var reckless := _lost(_mon(&"reckless", [&"double_edge"]), _mon(&"", [&"splash"], &"mudmon"))
	assert_int(plain).is_greater(0)
	assert_int(reckless).is_between(floori(plain * 1.15), ceili(plain * 1.25))


func test_shadow_shield_halves_a_move_at_full_hp_as_multiscale() -> void:
	var battle := _battle([_mon()], [_mon(&"shadow_shield")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var shield := _ability(battle, foe)
	var tackle := _made(&"tackle")
	assert_float(shield.base_power_multiplier(own, foe, tackle, 40)).is_equal(0.5)
	assert_float(shield.base_power_multiplier(foe, own, tackle, 40)).is_equal(1.0)
	foe.hp -= 1
	assert_float(shield.base_power_multiplier(own, foe, tackle, 40)).is_equal(1.0)
	foe.hp = foe.max_hp
	own.ability = &"mold_breaker"
	assert_float(shield.base_power_multiplier(own, foe, tackle, 40)).is_equal(1.0)


func test_fluffy_halves_contact_and_doubles_fire_on_its_holder() -> void:
	var battle := _battle([_mon()], [_mon(&"fluffy")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var fluffy := _ability(battle, foe)
	var contact := _made(&"tackle", {"flags": [&"contact"] as Array[StringName]})
	var fire := _world.moves.find(&"flame_wheel")
	var fire_contact := _made(&"flame_wheel", {"flags": [&"contact"] as Array[StringName]})
	assert_float(fluffy.base_power_multiplier(own, foe, contact, 40)).is_equal(0.5)
	assert_float(fluffy.base_power_multiplier(own, foe, fire, 60)).is_equal(2.0)
	assert_float(fluffy.base_power_multiplier(own, foe, fire_contact, 60)).is_equal(0.5)
	assert_float(fluffy.base_power_multiplier(own, foe, _made(&"tackle"), 40)).is_equal(1.0)
	assert_float(fluffy.base_power_multiplier(foe, own, fire, 60)).is_equal(1.0)
	own.ability = &"mold_breaker"
	assert_float(fluffy.base_power_multiplier(own, foe, contact, 40)).is_equal(1.0)
	assert_float(fluffy.base_power_multiplier(own, foe, fire_contact, 60)).is_equal(2.0)


# --- The stats -------------------------------------------------------------------------


func test_pure_power_doubles_the_attack() -> void:
	var battle := _battle([_mon(&"pure_power")], [_mon()])
	var power := _ability(battle, battle.sides[0][0])
	assert_float(power.stat_modifier(&"attack")).is_equal(2.0)
	assert_float(power.stat_modifier(&"special_attack")).is_equal(1.0)


func test_fur_coat_doubles_the_defense_a_move_hits_but_from_a_mold_breaker() -> void:
	var battle := _battle([_mon()], [_mon(&"fur_coat")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var coat := _ability(battle, foe)
	var tackle := _made(&"tackle")
	assert_float(coat.defense_multiplier(own, foe, tackle, &"defense")).is_equal(2.0)
	assert_float(coat.defense_multiplier(own, foe, tackle, &"special_defense")).is_equal(1.0)
	assert_float(coat.defense_multiplier(foe, own, tackle, &"defense")).is_equal(1.0)
	own.ability = &"mold_breaker"
	assert_float(coat.defense_multiplier(own, foe, tackle, &"defense")).is_equal(1.0)


func test_a_fur_coat_halves_a_physical_blow() -> void:
	var plain := _lost(_mon(&"", [&"slash"]), _mon())
	var coat := _lost(_mon(&"", [&"slash"]), _mon(&"fur_coat"))
	assert_int(plain).is_greater(0)
	assert_int(coat).is_between(floori(plain * 0.4), ceili(plain * 0.6))


func test_flare_boost_raises_its_special_moves_attack_by_half_while_burned() -> void:
	var battle := _battle([_mon(&"flare_boost")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var boost := _ability(battle, own)
	var special := _world.moves.find(&"water_gun")
	var physical := _made(&"tackle")
	assert_float(boost.attack_multiplier(own, foe, special, &"special_attack")).is_equal(1.0)
	own.status = &"burn"
	assert_float(boost.attack_multiplier(own, foe, special, &"special_attack")).is_equal(1.5)
	assert_float(boost.attack_multiplier(own, foe, physical, &"attack")).is_equal(1.0)
	assert_float(boost.attack_multiplier(foe, own, special, &"special_attack")).is_equal(1.0)
	own.status = &"poison"
	assert_float(boost.attack_multiplier(own, foe, special, &"special_attack")).is_equal(1.0)


# --- The damage's last modifier --------------------------------------------------------


func test_mega_launcher_strengthens_its_pulse_moves_by_half() -> void:
	var battle := _battle([_mon(&"mega_launcher")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var launcher := _ability(battle, own)
	var pulse := _made(&"water_gun", {"flags": [&"pulse"] as Array[StringName]})
	assert_float(launcher.mod3_multiplier(own, foe, pulse, 1.0)).is_equal(1.5)
	assert_float(launcher.mod3_multiplier(own, foe, _made(&"water_gun"), 1.0)).is_equal(1.0)
	assert_float(launcher.mod3_multiplier(foe, own, pulse, 1.0)).is_equal(1.0)


func test_neuroforce_strengthens_its_super_effective_moves_by_a_quarter() -> void:
	var battle := _battle([_mon(&"neuroforce")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var force := _ability(battle, own)
	var move := _made(&"water_gun")
	assert_float(force.mod3_multiplier(own, foe, move, 2.0)).is_equal(1.25)
	assert_float(force.mod3_multiplier(own, foe, move, 4.0)).is_equal(1.25)
	assert_float(force.mod3_multiplier(own, foe, move, 1.0)).is_equal(1.0)
	assert_float(force.mod3_multiplier(foe, own, move, 2.0)).is_equal(1.0)


func test_filter_solid_rock_and_prism_armor_soften_a_super_effective_blow() -> void:
	for ability: StringName in [&"filter", &"solid_rock", &"prism_armor"]:
		var battle := _battle([_mon()], [_mon(ability)])
		var own: WgBattler = battle.sides[0][0]
		var foe: WgBattler = battle.sides[1][0]
		var armor := _ability(battle, foe)
		var move := _made(&"water_gun")
		assert_float(armor.mod3_multiplier(own, foe, move, 2.0)).is_equal(0.75)
		assert_float(armor.mod3_multiplier(own, foe, move, 4.0)).is_equal(0.75)
		assert_float(armor.mod3_multiplier(own, foe, move, 1.0)).is_equal(1.0)
		assert_float(armor.mod3_multiplier(foe, own, move, 2.0)).is_equal(1.0)
		own.ability = &"mold_breaker"
		assert_float(armor.mod3_multiplier(own, foe, move, 2.0)).is_equal(1.0)


func test_a_solid_rock_softens_a_super_effective_blow_by_a_quarter() -> void:
	var plain := _lost(_mon(&"", [&"flame_wheel"]), _mon(&"", [&"splash"], &"leafmon"))
	var rock := _lost(_mon(&"", [&"flame_wheel"]), _mon(&"solid_rock", [&"splash"], &"leafmon"))
	assert_int(plain).is_greater(0)
	assert_int(rock).is_between(floori(plain * 0.7), ceili(plain * 0.8))
