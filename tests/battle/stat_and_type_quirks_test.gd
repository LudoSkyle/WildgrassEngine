extends GdUnitTestSuite

# The target's or the higher stat, a second type, an extra after the blow
# (design 41, batch 9): Foul Play, Photon Geyser, Flying Press, Fell
# Stinger, Flame Burst, Relic Song. Tri Attack's draw: status_test.gd.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	# Meloetta's kind: Aria, then Pirouette, stronger.
	var made := WgSpecies.new()
	made.id = &"meloetta"
	made.name = "Meloetta"
	for at in 2:
		var form := WgSpeciesForm.new()
		form.form = at
		form.types.assign([&"normal", &"psychic"] if at == 0 else [&"normal", &"fighting"])
		for stat in WgPokemon.STATS:
			form.base_stats[stat] = 100 + 20 * at
		form.female_rate = -1.0
		made.forms.append(form)
	_world.species.register(made)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle started, no critical hit: the player's `species` of
## `ability` at `level`, knowing `known`, against a `foe` knowing Splash.
func _battle(
	known: Array, species := &"plainmon", foe := &"plainmon", ability := &"", level := 50
) -> WgBattle:
	var battle := _world.battle(
		[_world.make(species, known, level, {"ability": ability}), _world.make(&"plainmon")],
		[_world.make(foe, [&"splash"], 50)]
	)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


## A trainer's battle started: the player's plainmon of `ability`, level
## 100, knowing `known`, against two plainmon of level 2.
func _trainer(known: Array, ability := &"") -> WgBattle:
	var foes := [_world.make(&"plainmon", [&"splash"], 2), _world.make(&"plainmon", [&"splash"], 2)]
	var battle := _world.battle(
		[_world.make(&"plainmon", known, 100, {"ability": ability})], foes, 1, &"trainer"
	)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


func _procedure(battle: WgBattle, move: WgMove) -> WgMoveProcedure:
	return battle.procedures.procedure_for(move)


## `id` as a plain move of the same type, category and power (`basic`).
func _plain(id: StringName) -> WgMove:
	var plain := _move(id).duplicate() as WgMove
	plain.effect = &"basic"
	return plain


## The move the player's Pokémon plays as it uses `id`.
func _played(battle: WgBattle, id: StringName) -> WgMove:
	var targets: Array[WgBattler] = [battle.sides[1][0]]
	return BattleField.played(
		battle, _procedure(battle, _move(id)), battle.sides[0][0], _move(id), targets
	)


## A turn, the player's move in slot `slot` chosen: its events.
func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return events


# --- Foul Play -----------------------------------------------------------------


func test_foul_play_hits_with_the_target_s_attack_and_its_stages() -> void:
	var battle := _battle([&"foul_play"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var foul := _procedure(battle, _move(&"foul_play"))
	var plain := _plain(&"foul_play")
	var basic := _procedure(battle, plain)
	foe._basis[&"attack"] = 200
	foe.stages[&"attack"] = 2
	own.stages[&"attack"] = -6
	var dealt := foul.damage_of(battle, own, foe, _move(&"foul_play"), false)
	own._basis[&"attack"] = 200
	own.stages[&"attack"] = 2
	assert_int(dealt).is_equal(basic.damage_of(battle, own, foe, plain, false))


func test_foul_play_s_critical_hit_leaves_the_target_s_stages_out_raised_or_lowered() -> void:
	var battle := _battle([&"foul_play"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var foul := _procedure(battle, _move(&"foul_play"))
	var plain := _plain(&"foul_play")
	var basic := _procedure(battle, plain)
	var unraised := basic.damage_of(battle, own, foe, plain, true)
	for stage: int in [2, -2]:
		foe.stages[&"attack"] = stage
		assert_int(foul.damage_of(battle, own, foe, _move(&"foul_play"), true)).is_equal(unraised)
	# Its own raised Attack still counts on another move's critical hit.
	foe.stages[&"attack"] = 0
	own.stages[&"attack"] = 2
	assert_int(basic.damage_of(battle, own, foe, plain, true)).is_greater(unraised)


# --- Photon Geyser -------------------------------------------------------------


func test_photon_geyser_is_physical_when_its_user_s_attack_beats_its_special_attack() -> void:
	var battle := _battle([&"photon_geyser"])
	var own: WgBattler = battle.sides[0][0]
	assert_int(_played(battle, &"photon_geyser").category).is_equal(WgMove.Category.SPECIAL)
	own.stages[&"attack"] = 1
	assert_int(_played(battle, &"photon_geyser").category).is_equal(WgMove.Category.PHYSICAL)
	own.stages[&"attack"] = 0
	own._basis[&"attack"] = own.basis(&"special_attack") + 1
	assert_int(_played(battle, &"photon_geyser").category).is_equal(WgMove.Category.PHYSICAL)
	own.stages[&"special_attack"] = 1
	assert_int(_played(battle, &"photon_geyser").category).is_equal(WgMove.Category.SPECIAL)
	# The move known stays special.
	assert_int(_move(&"photon_geyser").category).is_equal(WgMove.Category.SPECIAL)


func test_photon_geyser_hits_on_the_defense_its_category_reads() -> void:
	var battle := _battle([&"photon_geyser"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.stages[&"defense"] = 6
	own.stages[&"attack"] = 1
	var hp := foe.hp
	_turn(battle)
	var physical := hp - foe.hp
	foe.hp = hp
	own.stages[&"attack"] = 0
	_turn(battle)
	assert_int(hp - foe.hp).is_greater(physical)


func test_photon_geyser_goes_past_its_target_s_ability() -> void:
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"photon_geyser"], 100)],
		[_world.make(&"plainmon", [&"splash"], 5, {"ability": &"sturdy"})]
	)
	battle.config.critical_rates.assign([0])
	battle.start()
	_turn(battle)
	assert_bool((battle.sides[1][0] as WgBattler).is_alive()).is_false()


# --- Flying Press --------------------------------------------------------------


func test_flying_press_adds_flying_s_factor_to_its_own() -> void:
	_world.types.find(&"flying").damage[&"grass"] = 2.0
	var battle := _battle([&"flying_press"], &"plainmon", &"leafmon")
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var procedure := _procedure(battle, _move(&"flying_press"))
	var move := _move(&"flying_press")
	assert_array(procedure.type_factors_of(battle, own, foe, move)).is_equal([1.0, 2.0])
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.super_effective.wild"])


func test_flying_press_cannot_touch_a_ghost() -> void:
	var battle := _battle([&"flying_press"], &"plainmon", &"spookmon")
	var foe: WgBattler = battle.sides[1][0]
	var hp := foe.hp
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.no_effect.wild"])
	assert_int(foe.hp).is_equal(hp)


func test_flying_press_hits_a_minimized_target_twice_as_hard_and_surely() -> void:
	var battle := _battle([&"flying_press"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var procedure := _procedure(battle, _move(&"flying_press"))
	var minimize := WgBattleEffect.new()
	minimize.name = &"minimize"
	foe.add_effect(minimize)
	assert_int(procedure.power_of(battle, own, foe, _move(&"flying_press"))).is_equal(200)
	_move(&"flying_press").accuracy = 1
	foe.stages[&"evasion"] = 6
	var hp := foe.hp
	_turn(battle)
	assert_int(foe.hp).is_less(hp)


# --- Fell Stinger --------------------------------------------------------------


func test_fell_stinger_raises_attack_by_3_when_its_blow_makes_a_target_faint() -> void:
	var battle := _trainer([&"fell_stinger"])
	var own: WgBattler = battle.sides[0][0]
	_turn(battle)
	assert_bool((battle.sides[1][0] as WgBattler).is_alive()).is_false()
	assert_int(own.stages[&"attack"]).is_equal(3)
	var standing := _battle([&"fell_stinger"])
	_turn(standing)
	assert_bool((standing.sides[1][0] as WgBattler).is_alive()).is_true()
	assert_int((standing.sides[0][0] as WgBattler).stages[&"attack"]).is_equal(0)


func test_fell_stinger_counts_only_the_targets_that_fainted() -> void:
	_move(&"fell_stinger").target = &"adjacent_all_foe"
	var foes := [_world.make(&"plainmon", [&"splash"], 2), _world.make(&"plainmon", [&"splash"])]
	foes.append(_world.make(&"plainmon", [&"splash"], 2))
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"fell_stinger"], 100, {"ability": &"moxie"})],
		foes,
		1,
		&"trainer"
	)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	var side: Array = battle.sides[1]
	var standing: WgBattler = side[1]
	standing.max_hp = 999
	standing.hp = 999
	_turn(battle)
	assert_bool((side[0] as WgBattler).is_alive()).is_false()
	assert_bool(standing.is_alive()).is_true()
	assert_int(own.stages[&"attack"]).is_equal(4)
	# Its stages read each target's faint, whoever is handed over.
	own.stages[&"attack"] = 0
	var both: Array[WgBattler] = [side[0], standing]
	_procedure(battle, _move(&"fell_stinger")).deal_stats(battle, own, _move(&"fell_stinger"), both)
	assert_int(own.stages[&"attack"]).is_equal(4)


func test_fell_stinger_raises_attack_before_moxie_does() -> void:
	var battle := _trainer([&"fell_stinger"], &"moxie")
	var own: WgBattler = battle.sides[0][0]
	_turn(battle)
	assert_int(own.stages[&"attack"]).is_equal(4)
	var capped := _trainer([&"fell_stinger"], &"moxie")
	own = capped.sides[0][0]
	own.stages[&"attack"] = 3
	var said := World.said(_turn(capped))
	assert_int(own.stages[&"attack"]).is_equal(6)
	assert_array(said).not_contains(["ability plainmon"])


# --- Flame Burst ---------------------------------------------------------------


func test_flame_burst_hurts_each_ally_next_to_its_target_by_a_sixteenth() -> void:
	var foes := []
	for at in 3:
		foes.append(_world.make(&"plainmon", [&"splash"], 50))
	var own := [_world.make(&"flamon", [&"flame_burst"]), _world.make(&"plainmon")]
	own.append(_world.make(&"plainmon"))
	var battle := _world.battle(own, foes)
	battle.setup.triple = true
	battle.config.critical_rates.assign([0])
	battle.start()
	var user: WgBattler = battle.sides[0][0]
	var side: Array = battle.sides[1]
	var near: WgBattler = side[1]
	var far: WgBattler = side[2]
	var targets: Array[WgBattler] = [side[0]]
	var procedure := _procedure(battle, _move(&"flame_burst"))
	procedure.proceed(battle, user, _move(&"flame_burst"), targets)
	@warning_ignore("integer_division")
	assert_int(near.hp).is_equal(near.max_hp - near.max_hp / 16)
	assert_int(far.hp).is_equal(far.max_hp)
	# Past a doll, at least 1; not with Magic Guard.
	(side[0] as WgBattler).add_effect(Substitute.new(battle, side[0]))
	near.max_hp = 10
	near.hp = 10
	procedure.proceed(battle, user, _move(&"flame_burst"), targets)
	assert_int(near.hp).is_equal(9)
	near.ability = &"magic_guard"
	procedure.proceed(battle, user, _move(&"flame_burst"), targets)
	assert_int(near.hp).is_equal(9)


# --- Relic Song ----------------------------------------------------------------


func test_relic_song_turns_meloetta_to_pirouette_and_back() -> void:
	var battle := _battle([&"relic_song"], &"meloetta")
	var own: WgBattler = battle.sides[0][0]
	var said := World.said(_turn(battle))
	assert_int(own.form).is_equal(1)
	assert_array(own.types).is_equal([&"normal", &"fighting"])
	assert_array(said).contains(["form meloetta", "wg.battle.changed_form"])
	_turn(battle)
	assert_int(own.form).is_equal(0)
	assert_int(own.pokemon.form).is_equal(0)


func test_relic_song_turns_no_other_species_nor_under_sheer_force() -> void:
	var battle := _battle([&"relic_song"])
	assert_array(World.keys(_turn(battle))).not_contains(["wg.battle.changed_form"])
	var forced := _battle([&"relic_song"], &"meloetta", &"plainmon", &"sheer_force")
	assert_array(World.keys(_turn(forced))).not_contains(["wg.battle.changed_form"])
	assert_int((forced.sides[0][0] as WgBattler).form).is_equal(0)


func test_meloetta_takes_aria_back_as_it_leaves_the_field() -> void:
	var battle := _battle([&"relic_song"], &"meloetta")
	var own: WgBattler = battle.sides[0][0]
	_turn(battle)
	assert_int(own.form).is_equal(1)
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	assert_bool(own.on_field()).is_false()
	assert_int(own.form).is_equal(0)
	assert_array(own.types).is_equal([&"normal", &"psychic"])


func test_another_species_keeps_its_form_as_it_leaves_the_field() -> void:
	var battle := _battle([&"splash"], &"schoolmon")
	var own: WgBattler = battle.sides[0][0]
	own.change_form(1)
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	assert_int(own.form).is_equal(1)


func test_each_move_of_the_batch_has_its_procedure() -> void:
	for id: StringName in [
		&"foul_play",
		&"photon_geyser",
		&"flying_press",
		&"fell_stinger",
		&"flame_burst",
		&"relic_song",
		&"tri_attack",
	]:
		assert_bool(_world.battles.has_procedure(id)).is_true()
