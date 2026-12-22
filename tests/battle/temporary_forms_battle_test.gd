extends GdUnitTestSuite

# The forms worn for a while in a battle: Shaymin's Sky Forme gone as it is
# frozen, and once fainted or frozen as the battle ends.

const World := preload("res://tests/support/battle_world.gd")
const BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id: StringName in [&"shaymin", &"hoopa"]:
		var species := WgSpecies.new()
		species.id = id
		species.name = String(id).capitalize()
		for number in 2:
			var form := WgSpeciesForm.new()
			form.form = number
			form.types.assign([&"grass"] if number == 0 else [&"grass", &"flying"])
			for stat in WgPokemon.STATS:
				form.base_stats[stat] = 50 + 10 * number
			form.female_rate = -1.0
			species.forms.append(form)
		_world.species.register(species)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(species := &"plainmon", form := 0) -> WgPokemon:
	return _world.make(species, [&"tackle"], 50, {"form": form})


func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.start()
	battle.events.clear()
	return battle


func test_a_sky_shaymin_frozen_in_battle_is_land_again_and_says_so() -> void:
	var sky := _mon(&"shaymin", 1)
	var battle := _battle([sky], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	assert_bool(BattleStatuses.give_status(battle, own, &"freeze")).is_true()
	assert_array([own.form, sky.form]).is_equal([0, 0])
	assert_array(own.types).is_equal([&"grass"])
	var said := World.said(battle.events)
	assert_array(said).contains(["form shaymin", "wg.battle.changed_form"])
	assert_int(said.find("wg.battle.changed_form")).is_greater(said.find("wg.battle.status.freeze"))
	assert_str(own.status).is_equal(&"freeze")


func test_frozen_a_land_shaymin_or_another_species_changes_nothing() -> void:
	var land := _mon(&"shaymin")
	var hoopa := _mon(&"hoopa", 1)
	var battle := _battle([land, hoopa], [_mon(&"shaymin", 1)])
	for battler: WgBattler in [battle.sides[0][0], battle.sides[0][1]]:
		BattleStatuses.give_status(battle, battler, &"freeze")
	assert_array([land.form, hoopa.form]).is_equal([0, 1])
	assert_array(World.keys(battle.events)).not_contains(["wg.battle.changed_form"])
	# Burnt, a Sky Shaymin stays so.
	var sky := _mon(&"shaymin", 1)
	var burnt := _battle([sky], [_mon()])
	BattleStatuses.give_status(burnt, burnt.sides[0][0], &"burn")
	assert_int(sky.form).is_equal(1)


func test_a_frozen_foe_shaymin_is_land_again_too() -> void:
	var foe := _mon(&"shaymin", 1)
	var battle := _battle([_mon()], [foe])
	BattleStatuses.give_status(battle, battle.sides[1][0], &"freeze")
	assert_int(foe.form).is_zero()


func test_as_a_battle_ends_the_player_s_fainted_sky_shaymin_is_land_again() -> void:
	var fainted := _mon(&"shaymin", 1)
	var standing := _mon(&"shaymin", 1)
	var foe := _mon(&"shaymin", 1)
	var ally := _mon(&"shaymin", 1)
	var battle := _battle([fainted, standing, ally], [foe])
	(battle.sides[0][0] as WgBattler).hp = 0
	(battle.sides[0][2] as WgBattler).hp = 0
	(battle.sides[0][2] as WgBattler).trainer_index = 1
	(battle.sides[1][0] as WgBattler).hp = 0
	foe.hp = 0
	BattleEnd.finish(battle, &"won")
	assert_array([fainted.hp, fainted.form]).is_equal([0, 0])
	assert_int(standing.form).is_equal(1)
	# The foe's and the ally's are not the player's.
	assert_array([foe.form, ally.form]).is_equal([1, 1])
