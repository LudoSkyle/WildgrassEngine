extends GdUnitTestSuite

# Emergency Exit and Wimp Out (design 39, batch 5); U-turn into them.

const World := preload("res://tests/support/battle_world.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Spikes := preload("res://addons/wildgrass/battle/effects/spikes.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var button := WgItem.new()
	button.id = &"eject_button"
	button.name = "Eject Button"
	_world.items.register(button)
	var sludge := WgItem.new()
	sludge.id = &"black_sludge"
	sludge.name = "Black Sludge"
	_world.items.register(sludge)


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


## A Plainmon with Emergency Exit (and `more`), using `move`: no Poison type.
func _plain_holder(move := &"growl", more := {}) -> WgPokemon:
	return _world.make(&"plainmon", [move], 50, {"ability": &"emergency_exit"}.merged(more))


## Poisoned, just above half its HP after the poison's eighth.
static func _poisoned(battle: WgBattle, battler: WgBattler) -> void:
	Statuses.give_status(battle, battler, &"poison")
	@warning_ignore("integer_division")
	battler.hp = battler.max_hp / 2 + battler.max_hp / 8 - 1
	battle.events.clear()


func test_a_trainer_s_holder_brought_to_half_by_poison_leaves_at_the_end_of_the_turn() -> void:
	var battle := _battle(_party([&"splash"], 1), [_plain_holder()] + _party([&"splash"], 1))
	var holder: WgBattler = battle.sides[1][0]
	_poisoned(battle, holder)
	var said := _turn(battle)
	assert_int(said.find("ability plainmon")).is_greater(said.find("wg.battle.hurt_by_poison.foe"))
	assert_bool(holder.on_field()).is_false()
	assert_bool((battle.sides[1][1] as WgBattler).on_field()).is_true()
	assert_bool(battle.is_over()).is_false()


func test_the_player_s_holder_leaving_at_the_end_of_the_turn_plays_it_once() -> void:
	var battle := _battle(
		[_plain_holder()] + _party([&"splash"], 1), _party([&"splash"], 1, {"hp": 400})
	)
	var own: WgBattler = battle.sides[0][0]
	Statuses.give_status(battle, battle.sides[1][0], &"poison")
	_poisoned(battle, own)
	var said := _turn(battle)
	assert_int(said.count("wg.battle.hurt_by_poison")).is_equal(1)
	assert_int(said.count("wg.battle.hurt_by_poison.foe")).is_equal(1)
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
	var turn := battle.turn
	var after := World.said(battle.replace(1))
	assert_array(after).not_contains(["wg.battle.hurt_by_poison", "wg.battle.hurt_by_poison.foe"])
	assert_int(battle.turn).is_equal(turn)
	assert_bool(own.on_field()).is_false()
	assert_str(String(battle.needs()["kind"])).is_equal("choice")


func test_a_wild_holder_brought_to_half_by_poison_flees() -> void:
	var battle := _battle(_party([&"splash"], 1), [_plain_holder()], &"wild")
	_poisoned(battle, battle.sides[1][0])
	assert_array(_turn(battle)).contains(["ability plainmon", "wg.battle.fled.wild"])
	assert_str(String(battle.result)).is_equal("foe_fled")


func test_poison_from_half_or_out_of_reach_keeps_it_in() -> void:
	var battle := _battle(_party([&"splash"], 1), [_plain_holder()] + _party([&"splash"], 1))
	var holder: WgBattler = battle.sides[1][0]
	Statuses.give_status(battle, holder, &"poison")
	@warning_ignore("integer_division")
	holder.hp = holder.max_hp / 2
	assert_array(_turn(battle)).not_contains(["ability plainmon"])
	assert_bool(holder.on_field()).is_true()
	# Wild: its Dig keeps it from fleeing.
	battle = _battle([_plain_holder(&"dig")], _party([&"splash"], 1), &"wild")
	_poisoned(battle, battle.sides[0][0])
	assert_array(_turn(battle)).not_contains(["ability plainmon"])
	assert_bool(battle.is_over()).is_false()


func test_black_sludge_after_the_abilities_makes_it_leave_too() -> void:
	var foes := [_plain_holder(&"growl", {"held_item": &"black_sludge"})] + _party([&"splash"], 1)
	var battle := _battle(_party([&"splash"], 1), foes)
	var holder: WgBattler = battle.sides[1][0]
	@warning_ignore("integer_division")
	holder.hp = holder.max_hp / 2 + holder.max_hp / 8 - 1
	assert_array(_turn(battle)).contains(["ability plainmon"])
	assert_bool(holder.on_field()).is_false()


func test_its_own_recoil_or_doll_makes_it_leave_after_its_move() -> void:
	for move: StringName in [&"double_edge", &"substitute"]:
		var foes := [_plain_holder(move)] + _party([&"splash"], 1)
		var battle := _battle(_party([&"splash"], 1, {"hp": 400}), foes)
		var holder: WgBattler = battle.sides[1][0]
		@warning_ignore("integer_division")
		holder.hp = holder.max_hp / 2 + holder.max_hp / 8
		var said := _turn(battle)
		assert_int(said.find("ability plainmon")).is_greater(said.find("moved plainmon"))
		assert_bool(holder.on_field()).is_false()


func test_spikes_bringing_it_to_half_as_it_comes_in_make_it_leave_at_once() -> void:
	# Chosen: the turn goes on once the player has chosen who comes.
	# Chosen in its place, another holder leaves at once too.
	var battle := _battle(
		_party([&"splash"], 1) + [_plain_holder(), _plain_holder()] + _party([&"splash"], 1),
		_party([&"growl"], 1),
		&"trainer",
		false
	)
	var spikes := Spikes.new()
	spikes.layers = 3
	battle.side_effects[0].append(spikes)
	var holder: WgBattler = battle.sides[0][1]
	for index: int in [1, 2]:
		var each: WgBattler = battle.sides[0][index]
		@warning_ignore("integer_division")
		each.hp = each.max_hp / 2 + each.max_hp / 8
	battle.choose(WgBattleChoice.switch_to(1))
	assert_array(World.said(battle.play_turn())).contains(["ability plainmon"])
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
	var again := World.said(battle.replace(2))
	assert_array(again).contains(["ability plainmon"])
	assert_array(again).not_contains(["wg.battle.used.foe"])
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
	assert_array(World.said(battle.replace(3))).contains(["wg.battle.used.foe"])
	assert_bool(holder.on_field()).is_false()
	# In place of a fainted one: the player is asked again.
	battle = _battle(
		_party([&"splash"], 1) + [_plain_holder()] + _party([&"splash"], 1),
		_party([&"tackle"], 1),
		&"trainer",
		false
	)
	battle.side_effects[0].append(spikes)
	holder = battle.sides[0][1]
	@warning_ignore("integer_division")
	holder.hp = holder.max_hp / 2 + holder.max_hp / 8
	(battle.sides[0][0] as WgBattler).hp = 1
	_turn(battle)
	assert_array(World.said(battle.replace(1))).contains(["ability plainmon"])
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
	var turn := battle.turn
	assert_array(World.said(battle.replace(2))).not_contains(["wg.battle.used.foe"])
	assert_int(battle.turn).is_equal(turn)
	assert_str(String(battle.needs()["kind"])).is_equal("choice")


func test_a_trainer_s_holder_coming_in_on_spikes_leaves_and_another_comes() -> void:
	var foes := _party([&"splash"], 1)
	for _index in 2:
		foes.append(_plain_holder())
	var battle := _battle(_party([&"tackle"], 1), foes)
	var spikes := Spikes.new()
	spikes.layers = 3
	battle.side_effects[1].append(spikes)
	(battle.sides[1][0] as WgBattler).hp = 1
	for index: int in [1, 2]:
		var holder: WgBattler = battle.sides[1][index]
		@warning_ignore("integer_division")
		holder.hp = holder.max_hp / 2 + holder.max_hp / 8
	var said := _turn(battle)
	assert_int(said.count("ability plainmon")).is_equal(2)
	assert_bool(battle.is_over()).is_false()
	(
		assert_int(battle.sides[1].filter(func(b: WgBattler) -> bool: return b.on_field()).size())
		. is_equal(1)
	)


func test_knocked_out_by_a_later_blow_brought_back_whole_it_leaves_once_brought_to_half() -> void:
	var battle := _battle(
		[_holder()] + _party([&"growl"], 1), _party([&"double_kick"], 2), &"trainer", false
	)
	var own: WgBattler = battle.sides[0][0]
	# Double Kick takes 22 a blow: 31 of 60, then 9, then none.
	own.max_hp = 60
	own.hp = 31
	_turn(battle)
	battle.replace(1)
	own.hp = own.max_hp
	battle.choose(WgBattleChoice.switch_to(0))
	assert_array(World.said(battle.play_turn())).contains(["ability toximon"])
	assert_str(String(battle.needs()["kind"])).is_equal("replace")


func test_poison_then_a_sandstorm_knocking_it_out_brings_one_other() -> void:
	var foes := [_plain_holder()] + _party([&"splash"], 2)
	var battle := _battle(_party([&"splash"], 1), foes)
	battle.weather = Weather.new(&"sandstorm", 5)
	var holder: WgBattler = battle.sides[1][0]
	Statuses.give_status(battle, holder, &"poison")
	# Of 3: the poison takes 1 to half, the sandstorm the last.
	holder.max_hp = 3
	holder.hp = 2
	var said := _turn(battle)
	assert_array(said).contains(["ability plainmon", "faint plainmon"])
	assert_int(said.count("send_out plainmon")).is_equal(1)
	assert_bool(holder.is_alive()).is_false()
	var standing := battle.sides[1].filter(func(b: WgBattler) -> bool: return b.on_field())
	assert_int(standing.size()).is_equal(1)


func test_rough_skin_s_damage_on_it_waits_for_its_move_s_last_blow() -> void:
	(_world.moves.find(&"double_kick") as WgMove).flags.append(&"contact")
	var foes := [_world.make(&"toximon", [&"splash"], 50, {"ability": &"rough_skin"})]
	var battle := _battle([_plain_holder(&"double_kick")] + _party([&"splash"], 1), foes)
	var holder: WgBattler = battle.sides[0][0]
	@warning_ignore("integer_division")
	holder.hp = holder.max_hp / 2 + holder.max_hp / 8
	var said := _turn(battle)
	assert_int(said.find("ability plainmon")).is_greater(said.find("wg.battle.hit_times"))
	assert_str(String(battle.needs()["kind"])).is_equal("replace")


func test_a_trainer_s_holder_coming_in_on_spikes_as_the_player_says_no_leaves_at_once() -> void:
	var foes := _party([&"splash"], 1) + [_plain_holder(), _plain_holder()]
	var battle := _battle(_party([&"tackle"], 2), foes)
	var trainer := WgTrainer.new()
	trainer.title = "Youngster"
	trainer.name = "Joey"
	battle.setup.trainers.assign([trainer])
	var spikes := Spikes.new()
	spikes.layers = 3
	battle.side_effects[1].append(spikes)
	(battle.sides[1][0] as WgBattler).hp = 1
	for index: int in [1, 2]:
		var holder: WgBattler = battle.sides[1][index]
		@warning_ignore("integer_division")
		holder.hp = holder.max_hp / 2 + holder.max_hp / 8
	_turn(battle)
	assert_str(String(battle.needs()["kind"])).is_equal("offer")
	# The first leaves at once, the second stays, none to come.
	assert_int(World.said(battle.replace(-1)).count("ability plainmon")).is_equal(2)
	assert_bool(battle.is_over()).is_false()
