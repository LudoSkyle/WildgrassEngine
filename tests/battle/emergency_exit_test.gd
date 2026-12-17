extends GdUnitTestSuite

# Emergency Exit and Wimp Out (design 39, batch 5); U-turn into them.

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


## A Toximon with `ability` (Emergency Exit unless said), using `move`.
func _holder(move := &"growl", more := {}) -> WgPokemon:
	return _world.make(&"toximon", [move], 50, {"ability": &"emergency_exit"}.merged(more))


## A battle of `kind`: the player's `own` against `foe`; started, the
## player's faster unless `own_first` is false, nothing said yet.
func _battle(own: Array, foe: Array, kind := &"trainer", own_first := true) -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1 if own_first else -1
	battle.events.clear()
	return battle


## Just above half its HP.
static func _above_half(battler: WgBattler) -> void:
	@warning_ignore("integer_division")
	battler.hp = battler.max_hp / 2 + 1


## A turn, the player's first move used unless forced: what is said and shown.
func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	if not battle.has_chosen():
		events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return World.said(events)


func test_a_trainer_s_holder_brought_to_half_leaves_its_move_lost() -> void:
	for ability: StringName in [&"emergency_exit", &"wimp_out"]:
		var foes := [_holder(&"growl", {"ability": ability})] + _party([&"splash"], 1)
		var battle := _battle(_party([&"tackle"], 1), foes)
		var holder: WgBattler = battle.sides[1][0]
		_above_half(holder)
		var said := _turn(battle)
		var banner := said.find("ability toximon")
		assert_int(banner).is_greater(said.find("hp toximon"))
		assert_array(said).not_contains(["wg.battle.used.foe"])
		assert_bool(holder.on_field()).is_false()
		assert_bool((battle.sides[1][1] as WgBattler).on_field()).is_true()


func test_the_player_s_holder_brought_to_half_leaves_the_player_choosing() -> void:
	var battle := _battle(
		[_holder()] + _party([&"growl"], 1), _party([&"tackle"], 2), &"trainer", false
	)
	var own: WgBattler = battle.sides[0][0]
	_above_half(own)
	assert_array(_turn(battle)).contains(["ability toximon"])
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
	var after := World.said(battle.replace(1))
	assert_bool(own.on_field()).is_false()
	assert_array(after).not_contains(["wg.battle.used"])


func test_a_wild_holder_flees_and_the_battle_is_over() -> void:
	var battle := _battle(_party([&"tackle"], 1), [_holder()], &"wild")
	_above_half(battle.sides[1][0])
	var said := _turn(battle)
	assert_int(said.find("wg.battle.fled.wild")).is_greater(said.find("ability toximon"))
	assert_str(String(battle.result)).is_equal("foe_fled")
	# The player's own, in a wild battle, flees too, as the reference's.
	battle = _battle([_holder()] + _party([&"splash"], 1), _party([&"tackle"], 1), &"wild", false)
	_above_half(battle.sides[0][0])
	assert_array(_turn(battle)).contains(["ability toximon", "wg.battle.fled"])
	assert_str(String(battle.result)).is_equal("fled")


func test_only_a_blow_bringing_it_from_above_half_counts() -> void:
	# Already at half.
	var foes := [_holder()] + _party([&"splash"], 1)
	var battle := _battle(_party([&"tackle"], 1), foes)
	var holder: WgBattler = battle.sides[1][0]
	@warning_ignore("integer_division")
	holder.hp = holder.max_hp / 2
	assert_array(_turn(battle)).not_contains(["ability toximon"])
	assert_bool(holder.on_field()).is_true()
	# Still above half after the blow.
	foes = [_holder()] + _party([&"splash"], 1)
	battle = _battle(_party([&"tackle"], 1), foes)
	assert_array(_turn(battle)).not_contains(["ability toximon"])


func test_a_multi_hit_move_counts_its_blows_together_asked_after_the_last() -> void:
	var foes := [_holder()] + _party([&"splash"], 1)
	var battle := _battle(_party([&"double_kick"], 1), foes)
	_above_half(battle.sides[1][0])
	var said := _turn(battle)
	assert_int(said.count("ability toximon")).is_equal(1)
	assert_int(said.find("ability toximon")).is_greater(said.find("wg.battle.hit_times"))


func test_no_one_to_come_or_a_rampage_keeps_it_in() -> void:
	var battle := _battle(_party([&"tackle"], 1), [_holder()])
	_above_half(battle.sides[1][0])
	assert_array(_turn(battle)).not_contains(["ability toximon"])
	battle = _battle([_holder(&"outrage")] + _party([&"splash"], 1), _party([&"tackle"], 1))
	battle.config.rampage_turns.assign([3])
	_above_half(battle.sides[0][0])
	assert_array(_turn(battle)).not_contains(["ability toximon"])
	assert_bool((battle.sides[0][0] as WgBattler).on_field()).is_true()


func test_an_eject_button_or_dragon_tail_makes_it_leave_their_way_only() -> void:
	var foes := [_holder(&"growl", {"held_item": &"eject_button"})] + _party([&"splash"], 1)
	var battle := _battle(_party([&"tackle"], 1), foes)
	_above_half(battle.sides[1][0])
	var said := _turn(battle)
	assert_array(said).contains(["item toximon"])
	assert_array(said).not_contains(["ability toximon"])
	foes = [_holder()] + _party([&"splash"], 1)
	battle = _battle(_party([&"dragon_tail"], 1), foes)
	_above_half(battle.sides[1][0])
	said = _turn(battle)
	assert_array(said).contains(["wg.battle.dragged_out.foe"])
	assert_array(said).not_contains(["ability toximon"])


func test_sheer_force_taking_off_an_added_effect_keeps_it_in() -> void:
	var foes := [_holder()] + _party([&"splash"], 1)
	var battle := _battle(_party([&"ember"], 1, {"ability": &"sheer_force"}), foes)
	_above_half(battle.sides[1][0])
	assert_array(_turn(battle)).not_contains(["ability toximon"])
	foes = [_holder()] + _party([&"splash"], 1)
	battle = _battle(_party([&"tackle"], 1, {"ability": &"sheer_force"}), foes)
	_above_half(battle.sides[1][0])
	assert_array(_turn(battle)).contains(["ability toximon"])
	foes = [_holder()] + _party([&"splash"], 1)
	battle = _battle(_party([&"ember"], 1), foes)
	_above_half(battle.sides[1][0])
	assert_array(_turn(battle)).contains(["ability toximon"])


func test_out_of_reach_it_stays() -> void:
	var battle := _battle(
		[_holder(&"dig")] + _party([&"splash"], 1),
		[_world.make(&"plainmon", [&"earthquake"], 5)],
		&"wild"
	)
	var own: WgBattler = battle.sides[0][0]
	_above_half(own)
	var said := _turn(battle)
	assert_bool(own.hp * 2 <= own.max_hp).is_true()
	assert_array(said).not_contains(["ability toximon"])
	assert_bool(battle.is_over()).is_false()


func test_once_in_a_battle() -> void:
	var battle := _battle(
		[_holder()] + _party([&"growl"], 1), _party([&"tackle"], 2), &"trainer", false
	)
	var own: WgBattler = battle.sides[0][0]
	_above_half(own)
	_turn(battle)
	battle.replace(1)
	battle.choose(WgBattleChoice.switch_to(0))
	battle.play_turn()
	assert_bool(own.on_field()).is_true()
	own.hp = own.max_hp
	_above_half(own)
	own.stages[&"speed"] = -1
	assert_array(_turn(battle)).not_contains(["ability toximon"])
	assert_bool(own.on_field()).is_true()


func test_u_turn_into_it_the_holder_leaves_and_the_user_stays() -> void:
	for ability: StringName in [&"emergency_exit", &"wimp_out"]:
		var foes := [_holder(&"growl", {"ability": ability})] + _party([&"splash"], 1)
		var battle := _battle(_party([&"u_turn"], 2), foes)
		_above_half(battle.sides[1][0])
		assert_array(_turn(battle)).contains(["ability toximon"])
		assert_bool((battle.sides[0][0] as WgBattler).on_field()).is_true()
		assert_str(String(battle.needs().get("kind", ""))).is_not_equal("replace")
	# Not brought to half: the user leaves.
	var battle := _battle(_party([&"u_turn"], 2), [_holder()] + _party([&"splash"], 1))
	_turn(battle)
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
	# A wild one flees: the battle is over, no one asked.
	battle = _battle(_party([&"u_turn"], 2), [_holder()], &"wild")
	_above_half(battle.sides[1][0])
	_turn(battle)
	assert_str(String(battle.result)).is_equal("foe_fled")


func test_not_the_holder_s_own_blow_nor_a_blow_from_half_after_an_earlier_one() -> void:
	var battle := _battle([_holder(&"tackle")] + _party([&"splash"], 1), _party([&"splash"], 2))
	var own: WgBattler = battle.sides[0][0]
	@warning_ignore("integer_division")
	own.hp = own.max_hp / 2
	assert_array(_turn(battle)).not_contains(["ability toximon"])
	# A first blow leaving it above half, then one from half.
	var foes := [_holder()] + _party([&"splash"], 1)
	battle = _battle(_party([&"tackle"], 1), foes)
	var holder: WgBattler = battle.sides[1][0]
	_turn(battle)
	assert_bool(holder.on_field()).is_true()
	@warning_ignore("integer_division")
	holder.hp = holder.max_hp / 2
	assert_array(_turn(battle)).not_contains(["ability toximon"])


func test_dragon_tail_s_blow_on_a_rooted_holder_keeps_it_in() -> void:
	var foes := [_holder()] + _party([&"splash"], 1)
	var battle := _battle(_party([&"dragon_tail"], 1), foes)
	var holder: WgBattler = battle.sides[1][0]
	var ingrain := WgBattleEffect.new()
	ingrain.name = &"ingrain"
	holder.add_effect(ingrain)
	_above_half(holder)
	assert_array(_turn(battle)).not_contains(["ability toximon"])
	assert_bool(holder.on_field()).is_true()


func test_a_wild_holder_with_an_eject_button_does_not_flee() -> void:
	var holder := _holder(&"growl", {"held_item": &"eject_button"})
	var battle := _battle(_party([&"tackle"], 1), [holder], &"wild")
	_above_half(battle.sides[1][0])
	assert_array(_turn(battle)).not_contains(["ability toximon"])
	assert_bool(battle.is_over()).is_false()


func test_a_battle_already_over_is_not_fled() -> void:
	var battle := _battle(_party([&"double_edge"], 1), [_holder()], &"wild")
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	_above_half(battle.sides[1][0])
	var said := _turn(battle)
	assert_array(said).not_contains(["ability toximon", "wg.battle.fled.wild"])
	assert_str(String(battle.result)).is_equal("lost")


func test_u_turn_knocking_it_out_leaves_as_any() -> void:
	var foes := [_world.make(&"toximon", [&"growl"], 5, {"ability": &"emergency_exit"})]
	foes += _party([&"splash"], 1)
	var battle := _battle(_party([&"u_turn"], 2), foes)
	_above_half(battle.sides[1][0])
	_turn(battle)
	assert_bool((battle.sides[1][0] as WgBattler).is_alive()).is_false()
	assert_str(String(battle.needs()["kind"])).is_equal("replace")


func test_knocked_out_by_a_later_blow_brought_back_at_half_it_stays() -> void:
	var battle := _battle(
		[_holder()] + _party([&"growl"], 1), _party([&"double_kick"], 2), &"trainer", false
	)
	var own: WgBattler = battle.sides[0][0]
	# Double Kick takes 22 a blow: 31 of 60, then 9, then none.
	own.max_hp = 60
	own.hp = 31
	_turn(battle)
	assert_bool(own.is_alive()).is_false()
	battle.replace(1)
	@warning_ignore("integer_division")
	own.hp = own.max_hp / 2
	battle.choose(WgBattleChoice.switch_to(0))
	assert_array(World.said(battle.play_turn())).not_contains(["ability toximon"])
	assert_bool(own.on_field()).is_true()
