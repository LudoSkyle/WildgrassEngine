extends GdUnitTestSuite

# Disguise and Stance Change (design 41, batch 41): a form taken in
# battle, a blow kept off, a stance taken by the move used.

const World := preload("res://tests/support/battle_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A Schoolmon (form 0 Water, form 1 Ice) of `ability`.
func _school(ability: StringName, moves: Array = [&"splash"]) -> WgPokemon:
	return _world.make(&"schoolmon", moves, 50, {"ability": ability})


func _mon(moves: Array = [&"tackle"], ability := &"") -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"ability": ability})


## A wild battle started, nothing said yet, no critical hit.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


## The player's move in `slot` played for a turn: the turn's messages'
## keys, the banners ("ability schoolmon") and the forms ("form 1").
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	battle.events.clear()
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.what)
		elif event.kind == &"form":
			found.append("form %d" % event.battler.form)
	return found


# --- Disguise --------------------------------------------------------------------------


func test_disguise_keeps_a_blow_off_and_is_busted() -> void:
	var battle := _battle([_mon([&"thunder_shock"])], [_school(&"disguise")])
	var foe: WgBattler = battle.sides[1][0]
	var said := _turn(battle)
	var banner := said.find("ability disguise")
	assert_int(banner).is_greater(-1)
	assert_array(said.slice(banner, banner + 4)).contains_exactly(
		["ability disguise", "wg.battle.disguise", "form 1", "wg.battle.disguise.busted.wild"]
	)
	assert_array(said).not_contains(["wg.battle.super_effective.wild"])
	assert_int(foe.max_hp - foe.hp).is_equal(foe.max_hp / 8)
	assert_int(foe.form).is_equal(1)
	assert_array(foe.types).is_equal([&"ice"])
	assert_int(foe.pokemon.form).is_equal(0)


func test_a_busted_disguise_takes_the_next_blow() -> void:
	var battle := _battle([_mon()], [_school(&"disguise")])
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	var hp := foe.hp
	var said := _turn(battle)
	assert_array(said).not_contains(["ability disguise", "wg.battle.disguise"])
	assert_int(hp - foe.hp).is_greater(foe.max_hp / 8)


func test_disguise_lets_a_status_move_through() -> void:
	var battle := _battle([_mon([&"growl"])], [_school(&"disguise")])
	var foe: WgBattler = battle.sides[1][0]
	var said := _turn(battle)
	assert_array(said).not_contains(["ability disguise"])
	assert_int(foe.stages.get(&"attack", 0)).is_equal(-1)
	assert_int(foe.form).is_equal(0)


func test_nothing_comes_after_a_blow_kept_off() -> void:
	_world.moves.find(&"ember").effect_chance = 100
	var battle := _battle([_mon([&"ember", &"double_edge"])], [_school(&"disguise")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	assert_str(String(foe.status)).is_empty()
	foe.change_form(0)
	_turn(battle, 1)
	assert_int(own.hp).is_equal(own.max_hp)
	assert_int(foe.form).is_equal(1)


func test_disguise_does_not_hold_against_a_mold_breaker() -> void:
	var battle := _battle([_mon([&"tackle"], &"mold_breaker")], [_school(&"disguise")])
	var foe: WgBattler = battle.sides[1][0]
	var said := _turn(battle)
	assert_array(said).not_contains(["ability disguise", "wg.battle.disguise"])
	assert_int(foe.max_hp - foe.hp).is_greater(foe.max_hp / 8)
	assert_int(foe.form).is_equal(0)


func test_disguise_needs_its_species_second_form() -> void:
	var battle := _battle([_mon()], [_mon([&"splash"], &"disguise")])
	var foe: WgBattler = battle.sides[1][0]
	var said := _turn(battle)
	assert_array(said).not_contains(["ability disguise"])
	assert_int(foe.max_hp - foe.hp).is_greater(foe.max_hp / 8)


func test_a_busted_disguise_is_back_in_form_0_as_it_faints() -> void:
	var battle := _battle([_mon()], [_school(&"disguise"), _school(&"")])
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	foe.hp = 1
	_turn(battle)
	assert_bool(foe.is_alive()).is_false()
	assert_int(foe.form).is_equal(0)


# --- Stance Change ---------------------------------------------------------------------


func test_stance_change_takes_blade_for_a_damaging_move() -> void:
	var battle := _battle([_school(&"stance_change", [&"tackle"])], [_mon([&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	own.change_form(1)
	var said := _turn(battle)
	var banner := said.find("ability stance_change")
	assert_int(banner).is_greater(-1)
	assert_array(said.slice(banner, banner + 3)).contains_exactly(
		["ability stance_change", "form 0", "wg.battle.stance_change.blade"]
	)
	assert_int(banner).is_less(said.find("wg.battle.used"))
	assert_int(own.form).is_equal(0)


func test_stance_change_takes_shield_for_king_s_shield() -> void:
	var battle := _battle([_school(&"stance_change", [&"king_s_shield"])], [_mon([&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	var said := _turn(battle)
	assert_array(said).contains(
		["ability stance_change", "form 1", "wg.battle.stance_change.shield"]
	)
	assert_int(own.form).is_equal(1)


func test_stance_change_stays_as_it_is_otherwise() -> void:
	var battle := _battle([_school(&"stance_change", [&"tackle", &"splash"])], [_mon([&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	var said := _turn(battle)
	assert_array(said).not_contains(["ability stance_change"])
	own.change_form(1)
	said = _turn(battle, 1)
	assert_array(said).not_contains(["ability stance_change"])
	assert_int(own.form).is_equal(1)


func test_a_foe_s_stance_change_says_the_same() -> void:
	var battle := _battle([_mon([&"splash"])], [_school(&"stance_change", [&"tackle"])])
	var foe: WgBattler = battle.sides[1][0]
	foe.change_form(1)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.stance_change.blade"])
	assert_int(foe.form).is_equal(0)
