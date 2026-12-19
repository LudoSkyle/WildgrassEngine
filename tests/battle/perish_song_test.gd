extends GdUnitTestSuite

# Perish Song (design 39): every Pokémon on the field, its user too, faints
# at the fourth end of turn, its count said at each.

const World := preload("res://tests/support/battle_world.gd")
const PerishSong := preload("res://addons/wildgrass/battle/effects/perish_song.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.cleanup()


## A wild battle, started, nothing said yet: the player's `own` (made, or
## plainmons knowing Perish Song and Splash), faster, against a plainmon
## with `foe_ability`.
func _battle(own: Array = [], foe_ability := &"", double := false) -> WgBattle:
	if own.is_empty():
		own = [_world.make(&"plainmon", [&"perish_song", &"splash"])]
	var foes := [_world.make(&"plainmon", [&"splash"], 50, {"ability": foe_ability})]
	if double:
		foes.append(_world.make(&"plainmon", [&"splash"]))
	var battle := _world.battle(own, foes, 1)
	battle.setup.double = double
	battle.start()
	battle.active(0).stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's `choice`: its events.
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return events


## The counts said in `events`, in order: each battler's species and count.
static func _counts(events: Array[WgBattleEvent]) -> Array:
	var found := []
	for event in events:
		if event.kind == &"message" and event.key.begins_with("wg.battle.perish_song.count"):
			found.append([String(event.battler.pokemon.species), event.values["count"]])
	return found


func test_every_pokemon_counts_3_2_1_0_then_faints() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"perish_song", &"splash"]), _world.make(&"leafmon")]
	)
	var own := battle.active(0)
	var foe := battle.active(1)
	var events := _turn(battle)
	var said := World.said(events)
	var sung := said.find("wg.battle.perish_song")
	assert_int(sung).is_greater(said.find("wg.battle.used"))
	assert_int(said.count("wg.battle.perish_song")).is_equal(1)
	assert_int(said.find("wg.battle.perish_song.count")).is_greater(sung)
	assert_array(_counts(events)).is_equal([["plainmon", 3], ["plainmon", 3]])
	assert_array(said).contains(["wg.battle.perish_song.count.wild"])
	assert_array(_counts(_turn(battle, WgBattleChoice.use(1)))).is_equal(
		[["plainmon", 2], ["plainmon", 2]]
	)
	assert_array(_counts(_turn(battle, WgBattleChoice.use(1)))).is_equal(
		[["plainmon", 1], ["plainmon", 1]]
	)
	assert_int(own.hp).is_equal(own.max_hp)
	events = _turn(battle, WgBattleChoice.use(1))
	assert_array(_counts(events)).is_equal([["plainmon", 0], ["plainmon", 0]])
	assert_bool(own.is_alive()).is_false()
	assert_bool(foe.is_alive()).is_false()
	# Its count, then its HP, then its faint.
	said = World.said(events)
	var counted := said.find("wg.battle.perish_song.count")
	assert_int(said.find("hp plainmon")).is_greater(counted)
	assert_int(said.find("wg.battle.fainted")).is_greater(said.find("hp plainmon"))


func test_it_fails_if_its_user_or_another_has_a_count() -> void:
	var battle := _battle()
	_turn(battle)
	var count := battle.active(0).effect(&"perish_song")
	var said := World.said(_turn(battle))
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.perish_song"])
	assert_object(battle.active(0).effect(&"perish_song")).is_same(count)
	# Only the foe with one: it fails all the same, as the reference's.
	battle = _battle()
	battle.active(1).add_effect(PerishSong.new())
	said = World.said(_turn(battle))
	assert_array(said).contains(["wg.battle.failed"])
	assert_object(battle.active(0).effect(&"perish_song")).is_null()


func test_in_a_double_its_user_its_ally_and_both_foes_hear_it() -> void:
	var own := [
		_world.make(&"plainmon", [&"perish_song", &"splash"]), _world.make(&"leafmon", [&"splash"])
	]
	var battle := _battle(own, &"", true)
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_int(battle.fighting().size()).is_equal(4)
	for battler in battle.fighting():
		assert_int(battler.effect(&"perish_song").counter).is_equal(3)


func test_a_soundproof_foe_is_spared_a_soundproof_user_not() -> void:
	var battle := _battle([], &"soundproof")
	var said := World.said(_turn(battle))
	assert_array(said).contains(["ability plainmon", "wg.battle.no_effect.wild"])
	assert_object(battle.active(1).effect(&"perish_song")).is_null()
	assert_object(battle.active(0).effect(&"perish_song")).is_not_null()
	battle = _battle([_world.make(&"plainmon", [&"perish_song"], 50, {"ability": &"soundproof"})])
	_turn(battle)
	assert_object(battle.active(0).effect(&"perish_song")).is_not_null()
	assert_object(battle.active(1).effect(&"perish_song")).is_not_null()


func test_a_foe_behind_a_doll_hears_it() -> void:
	var battle := _battle()
	var foe := battle.active(1)
	foe.add_effect(Substitute.new(battle, foe))
	_turn(battle)
	assert_object(foe.effect(&"perish_song")).is_not_null()


func test_nothing_keeps_the_faint_off() -> void:
	var own := _world.make(
		&"plainmon", [&"splash"], 50, {"ability": &"sturdy", "held_item": &"focus_sash"}
	)
	var battle := _battle([own, _world.make(&"leafmon")])
	var holder := battle.active(0)
	holder.add_effect(PerishSong.new(1))
	_turn(battle)
	assert_bool(holder.is_alive()).is_false()


func test_a_switch_takes_it_away() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"perish_song", &"splash"]), _world.make(&"leafmon")]
	)
	var own := battle.active(0)
	_turn(battle)
	_turn(battle, WgBattleChoice.switch_to(1))
	assert_object(own.effect(&"perish_song")).is_null()
	assert_object(battle.active(0).effect(&"perish_song")).is_null()


func test_baton_pass_passes_its_count_even_to_a_soundproof_one() -> void:
	var own := [
		_world.make(&"plainmon", [&"baton_pass"]),
		_world.make(&"leafmon", [&"splash"], 50, {"ability": &"soundproof"})
	]
	var battle := _battle(own)
	battle.active(0).add_effect(PerishSong.new(3))
	_turn(battle)
	battle.replace(1)
	var next := battle.active(0)
	assert_str(String(next.pokemon.species)).is_equal("leafmon")
	# Its count left (3), one less at this turn's end.
	assert_int(next.effect(&"perish_song").counter).is_equal(2)


func test_last_against_last_the_player_s_faints_first_and_loses() -> void:
	var battle := _battle()
	for battler in battle.fighting():
		battler.add_effect(PerishSong.new(1))
	_turn(battle, WgBattleChoice.use(1))
	assert_bool(battle.active(0).is_alive()).is_false()
	assert_str(String(battle.result)).is_equal("lost")


func test_last_against_last_the_foe_s_faints_first_and_the_player_still_loses() -> void:
	var battle := _battle([_world.make(&"plainmon", [&"perish_song", &"splash"], 5)])
	var own := battle.active(0)
	var foe := battle.active(1)
	assert_int(foe.basis(&"speed")).is_greater(own.basis(&"speed"))
	for battler in battle.fighting():
		battler.add_effect(PerishSong.new(1))
	var events := _turn(battle, WgBattleChoice.use(1))
	var fainted: Array[WgBattler] = []
	for event in events:
		if event.kind == &"faint":
			fainted.append(event.battler)
	assert_array(fainted).is_equal([foe, own])
	assert_str(String(battle.result)).is_equal("lost")


func test_last_against_a_trainer_s_both_fainted_it_sends_no_next() -> void:
	var own := [_world.make(&"plainmon", [&"perish_song", &"splash"], 5)]
	var foes := [_world.make(&"plainmon", [&"splash"]), _world.make(&"plainmon", [&"splash"])]
	var battle := _world.battle(own, foes, 1, &"trainer")
	battle.start()
	var first := battle.active(1)
	for battler in battle.fighting():
		battler.add_effect(PerishSong.new(1))
	_turn(battle, WgBattleChoice.use(1))
	assert_str(String(battle.result)).is_equal("lost")
	assert_object(battle.active(1)).is_same(first)
	assert_bool((battle.sides[1][1] as WgBattler).on_field()).is_false()
