extends GdUnitTestSuite

# Eject Button (design 39, batch 5); U-turn and Dragon Tail into it.

const World := preload("res://tests/support/battle_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var button := WgItem.new()
	button.id = &"eject_button"
	button.name = "Eject Button"
	_world.items.register(button)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## `count` Plainmons knowing `moves` (with `more`).
func _party(moves: Array, count: int, more := {}) -> Array:
	var party := []
	for _index in count:
		party.append(_world.make(&"plainmon", moves, 50, more))
	return party


## A Toximon holding Eject Button, using `move`.
func _holder(move := &"splash", more := {}) -> WgPokemon:
	return _world.make(&"toximon", [move], 50, {"held_item": &"eject_button"}.merged(more))


## A battle of `kind`: the player's `own` against `foe`; started, the
## player's faster unless `own_first` is false, nothing said yet.
func _battle(own: Array, foe: Array, kind := &"wild", own_first := true) -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1 if own_first else -1
	battle.events.clear()
	return battle


## A turn, the player's first move used unless forced: what is said and shown.
func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	if not battle.has_chosen():
		events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return World.said(events)


func test_the_player_s_holder_hit_leaves_the_player_choosing_its_move_lost() -> void:
	var battle := _battle(
		[_holder(&"growl")] + _party([&"growl"], 1), _party([&"tackle"], 1), &"wild", false
	)
	var own: WgBattler = battle.sides[0][0]
	var said := _turn(battle)
	var banner := said.find("item toximon")
	assert_int(banner).is_greater(0)
	assert_str(said[banner - 1]).is_equal("hp toximon")
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
	assert_str(String(own.held_item)).is_equal("")
	var after := World.said(battle.replace(1))
	assert_bool(own.on_field()).is_false()
	assert_bool((battle.sides[0][1] as WgBattler).on_field()).is_true()
	assert_array(after).not_contains(["wg.battle.used"])
	assert_bool(battle.has_chosen()).is_false()


func test_a_trainer_s_holder_hit_leaves_its_trainer_choosing_its_move_lost() -> void:
	var battle := _battle(
		_party([&"tackle"], 1), [_holder(&"growl")] + _party([&"splash"], 1), &"trainer"
	)
	var holder: WgBattler = battle.sides[1][0]
	var said := _turn(battle)
	assert_array(said).contains(["item toximon"])
	assert_array(said).not_contains(["wg.battle.used.foe", "wg.battle.dragged_out.foe"])
	assert_bool(holder.on_field()).is_false()
	assert_bool((battle.sides[1][1] as WgBattler).on_field()).is_true()
	assert_str(String(holder.held_item)).is_equal("")


func test_with_no_one_to_come_nothing_the_button_kept() -> void:
	var battle := _battle(_party([&"tackle"], 1), [_holder()])
	assert_array(_turn(battle)).not_contains(["item toximon"])
	assert_str(String(battle.sides[1][0].held_item)).is_equal("eject_button")
	battle = _battle([_holder()], _party([&"tackle"], 1), &"wild", false)
	assert_array(_turn(battle)).not_contains(["item toximon"])
	assert_str(String(battle.needs().get("kind", ""))).is_not_equal("replace")


func test_not_a_status_move_nor_a_holder_knocked_out() -> void:
	var battle := _battle(
		[_holder()] + _party([&"splash"], 1), _party([&"growl"], 1), &"wild", false
	)
	assert_array(_turn(battle)).not_contains(["item toximon"])
	battle = _battle([_holder()] + _party([&"splash"], 1), _party([&"tackle"], 1), &"wild", false)
	battle.sides[0][0].hp = 1
	assert_array(_turn(battle)).not_contains(["item toximon"])
	assert_str(String(battle.sides[0][0].held_item)).is_equal("eject_button")


func test_sheer_force_taking_off_an_added_effect_keeps_it_from_acting() -> void:
	var foes := [_holder()] + _party([&"splash"], 1)
	var battle := _battle(_party([&"ember"], 1, {"ability": &"sheer_force"}), foes, &"trainer")
	assert_array(_turn(battle)).not_contains(["item toximon"])
	foes = [_holder()] + _party([&"splash"], 1)
	battle = _battle(_party([&"ember"], 1), foes, &"trainer")
	assert_array(_turn(battle)).contains(["item toximon"])
	foes = [_holder()] + _party([&"splash"], 1)
	battle = _battle(_party([&"tackle"], 1, {"ability": &"sheer_force"}), foes, &"trainer")
	assert_array(_turn(battle)).contains(["item toximon"])


func test_a_holder_in_the_middle_of_its_rampage_stays_the_button_kept() -> void:
	var battle := _battle([_holder(&"outrage")] + _party([&"splash"], 1), _party([&"tackle"], 1))
	battle.config.rampage_turns.assign([3])
	assert_array(_turn(battle)).not_contains(["item toximon"])
	assert_bool((battle.sides[0][0] as WgBattler).on_field()).is_true()
	assert_str(String(battle.sides[0][0].held_item)).is_equal("eject_button")


func test_a_holder_knocked_out_by_a_later_hit_is_replaced_once() -> void:
	var battle := _battle(
		[_holder()] + _party([&"splash"], 1), _party([&"double_kick"], 1), &"wild", false
	)
	var own: WgBattler = battle.sides[0][0]
	own.hp = 30
	var said := _turn(battle)
	assert_int(said.count("item toximon")).is_equal(1)
	assert_bool(own.is_alive()).is_false()
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
	battle.replace(1)
	assert_bool((battle.sides[0][1] as WgBattler).on_field()).is_true()
	assert_bool(battle.has_chosen()).is_false()


func test_u_turn_into_it_the_holder_leaves_and_the_user_stays() -> void:
	var foes := [_holder()] + _party([&"splash"], 1)
	var battle := _battle(_party([&"u_turn"], 2), foes, &"trainer")
	var own: WgBattler = battle.sides[0][0]
	var said := _turn(battle)
	assert_array(said).contains(["item toximon"])
	assert_bool((battle.sides[1][1] as WgBattler).on_field()).is_true()
	assert_bool(own.on_field()).is_true()
	assert_str(String(battle.needs().get("kind", ""))).is_not_equal("replace")


func test_u_turn_into_a_button_still_held_the_user_stays() -> void:
	# The trainer's last: no one to come, the button kept.
	var battle := _battle(_party([&"u_turn"], 2), [_holder()], &"trainer")
	assert_array(_turn(battle)).not_contains(["item toximon"])
	assert_str(String(battle.needs().get("kind", ""))).is_not_equal("replace")
	assert_bool((battle.sides[0][0] as WgBattler).on_field()).is_true()


func test_dragon_tail_into_it_the_holder_leaves_by_its_button_only() -> void:
	var foes := [_holder()] + _party([&"splash"], 2)
	var battle := _battle(_party([&"dragon_tail"], 1), foes, &"trainer")
	var said := _turn(battle)
	assert_array(said).contains(["item toximon"])
	assert_array(said).not_contains(["wg.battle.dragged_out.foe"])
	assert_bool((battle.sides[1][0] as WgBattler).on_field()).is_false()
	var out := 0
	for foe: WgBattler in battle.sides[1]:
		out += int(foe.on_field())
	assert_int(out).is_equal(1)


func test_in_a_double_both_of_the_player_s_holders_hit_by_one_move_leave_in_turn() -> void:
	var wave := WgMove.new()
	wave.id = &"wave"
	wave.name = "Wave"
	wave.type = &"water"
	wave.category = WgMove.Category.SPECIAL
	wave.power = 20
	wave.accuracy = 0
	wave.pp = 10
	wave.target = &"adjacent_all_foe"
	_world.moves.register(wave)
	var foes := [_world.make(&"plainmon", [&"wave"], 50), _world.make(&"plainmon", [&"splash"], 50)]
	var battle := _world.battle([_holder(), _holder()] + _party([&"growl"], 2), foes, 1)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	battle.start()
	for battler: WgBattler in battle.sides[1]:
		battler.stages[&"speed"] = 6
	var first := battle.active(0, 0)
	var second := battle.active(0, 1)
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	var said := World.said(battle.play_turn())
	assert_int(said.count("item toximon")).is_equal(2)
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
	assert_int(battle.needs().get("position", -1)).is_equal(0)
	battle.replace(2)
	assert_bool(first.on_field()).is_false()
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
	assert_int(battle.needs().get("position", -1)).is_equal(1)
	battle.replace(3)
	assert_bool(second.on_field()).is_false()
	assert_bool((battle.sides[0][2] as WgBattler).on_field()).is_true()
	assert_bool((battle.sides[0][3] as WgBattler).on_field()).is_true()
