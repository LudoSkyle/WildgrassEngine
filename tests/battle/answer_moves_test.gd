extends GdUnitTestSuite

# Moves answering the blows taken (design 41, batch 16): Destiny Bond,
# Focus Punch, Beak Blast, Shell Trap; the moves made ready at the start of
# the turn.

const World := preload("res://tests/support/battle_world.gd")
const BattleOrder := preload("res://addons/wildgrass/battle/battle_order.gd")
const AfterFaint := preload("res://addons/wildgrass/battle/effects/after_faint.gd")
const BeakBlast := preload("res://addons/wildgrass/battle/effects/beak_blast.gd")
const ShellTrap := preload("res://addons/wildgrass/battle/effects/shell_trap.gd")
const DestinyBond := preload("res://addons/wildgrass/battle/effects/destiny_bond.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const Counter := preload("res://addons/wildgrass/battle/procedures/counter.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var physical := WgMove.Category.PHYSICAL
	var punch := {"effect": &"focus_punch", "priority": -3, "flags": [&"contact", &"protectable"]}
	_world._move(&"focus_punch", &"fighting", physical, 150, punch)
	var beak := {"effect": &"beak_blast", "priority": -3, "flags": [&"protectable", &"ballistic"]}
	_world._move(&"beak_blast", &"flying", physical, 100, beak)
	var trap := {"effect": &"shell_trap", "priority": -3, "target": &"adjacent_all_foe"}
	_world._move(&"shell_trap", &"fire", WgMove.Category.SPECIAL, 150, trap)
	var bond := {"effect": &"destiny_bond", "accuracy": 0, "target": &"user"}
	_world._move(&"destiny_bond", &"ghost", WgMove.Category.STATUS, 0, bond)
	var back := {"effect": &"counter", "priority": -5, "flags": [&"contact"]}
	_world._move(&"counter", &"fighting", physical, 0, back)
	var coat := {"effect": &"mirror_coat", "priority": -5}
	_world._move(&"mirror_coat", &"psychic", WgMove.Category.SPECIAL, 0, coat)
	_world._move(
		&"metal_burst", &"steel", physical, 0, {"effect": &"metal_burst", "target": &"user"}
	)
	_world._move(&"wide_slam", &"normal", physical, 60, {"target": &"adjacent_all_foe"})
	_world._move(&"stare", &"normal", WgMove.Category.STATUS, 0)
	_world._move(&"jab", &"normal", WgMove.Category.PHYSICAL, 40, {"flags": [&"contact"]})
	var burning := {"flags": [&"contact"], "statuses": [{"status": &"burn", "chance": 100}]}
	burning["effect_chance"] = 10
	_world._move(&"hot_jab", &"fire", WgMove.Category.PHYSICAL, 40, burning)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Pokémon from `made`: each `[species, moves, level]`.
func _made(made: Array) -> Array:
	return made.map(func(one: Array) -> WgPokemon: return _world.make(one[0], one[1], one[2]))


## A battle started, no critical hit: the player's Pokémon against the
## foes, a double with two on each side; the foes' choices as `aimed`
## says (`Aimed`).
func _battle(own: Array, foe: Array, places := 1, aimed := {}) -> WgBattle:
	var battle := _world.battle(_made(own), _made(foe))
	battle.setup.double = places == 2
	battle.config.critical_rates.assign([0])
	if not aimed.is_empty():
		var script := Aimed.new()
		script.aimed = aimed
		battle.setup.battle_script = script
	battle.start()
	battle.events.clear()
	return battle


## A turn, the player's choices made in order: its events.
func _turn(battle: WgBattle, choices: Array) -> Array[WgBattleEvent]:
	for choice: WgBattleChoice in choices:
		battle.choose(choice)
	return battle.play_turn()


## Who used a move, in order.
func _users(events: Array[WgBattleEvent]) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	for event in events:
		if event.kind == &"message" and event.key.begins_with("wg.battle.used"):
			found.append(event.battler)
	return found


## The index of the first event of `kind` about `battler`; -1 if none.
func _index(events: Array[WgBattleEvent], kind: StringName, battler: WgBattler) -> int:
	for index in events.size():
		if events[index].kind == kind and events[index].battler == battler:
			return index
	return -1


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


## The HP `battler` lost so far.
func _lost(battler: WgBattler) -> int:
	return battler.max_hp - battler.hp


# Counter, Mirror Coat, Metal Burst


func test_counter_returns_a_physical_blow_doubled() -> void:
	var battle := _battle([[&"plainmon", [&"counter"], 50]], [[&"plainmon", [&"tackle"], 50]])
	_turn(battle, [WgBattleChoice.use(0)])
	assert_int(_lost(battle.sides[0][0])).is_greater(0)
	assert_int(_lost(battle.sides[1][0])).is_equal(2 * _lost(battle.sides[0][0]))


func test_mirror_coat_returns_a_special_blow_doubled_counter_does_not() -> void:
	var coated := _battle(
		[[&"plainmon", [&"mirror_coat"], 50]], [[&"plainmon", [&"water_gun"], 50]]
	)
	_turn(coated, [WgBattleChoice.use(0)])
	assert_int(_lost(coated.sides[1][0])).is_equal(2 * _lost(coated.sides[0][0]))
	var countered := _battle([[&"plainmon", [&"counter"], 50]], [[&"plainmon", [&"water_gun"], 50]])
	var keys := World.keys(_turn(countered, [WgBattleChoice.use(0)]))
	assert_array(keys).contains(["wg.battle.failed"])
	assert_int(_lost(countered.sides[1][0])).is_equal(0)


func test_metal_burst_returns_any_blow_by_one_and_a_half() -> void:
	var battle := _battle(
		[[&"plainmon", [&"metal_burst"], 30]], [[&"plainmon", [&"water_gun"], 50]]
	)
	_turn(battle, [WgBattleChoice.use(0)])
	var lost := _lost(battle.sides[0][0])
	assert_int(_lost(battle.sides[1][0])).is_equal(floori(lost * 1.5))


func test_metal_burst_fails_after_a_status_move() -> void:
	var battle := _battle([[&"plainmon", [&"metal_burst"], 30]], [[&"plainmon", [&"stare"], 50]])
	var keys := World.keys(_turn(battle, [WgBattleChoice.use(0)]))
	assert_array(keys).contains(["wg.battle.failed"])
	assert_int(_lost(battle.sides[1][0])).is_equal(0)


func test_counter_fails_when_its_user_s_doll_took_the_blow() -> void:
	var battle := _battle([[&"plainmon", [&"counter"], 50]], [[&"plainmon", [&"tackle"], 50]])
	var own: WgBattler = battle.sides[0][0]
	own.add_effect(Substitute.new(battle, own))
	var keys := World.keys(_turn(battle, [WgBattleChoice.use(0)]))
	assert_array(keys).contains(["wg.battle.failed"])
	assert_int(_lost(battle.sides[1][0])).is_equal(0)


func test_counter_fails_on_a_ghost_mirror_coat_on_a_dark_type() -> void:
	var ghost := _battle([[&"plainmon", [&"counter"], 50]], [[&"spookmon", [&"tackle"], 50]])
	assert_array(World.keys(_turn(ghost, [WgBattleChoice.use(0)]))).contains(["wg.battle.failed"])
	assert_int(_lost(ghost.sides[1][0])).is_equal(0)
	var dark := _battle([[&"plainmon", [&"mirror_coat"], 50]], [[&"plainmon", [&"water_gun"], 50]])
	var foe: WgBattler = dark.sides[1][0]
	foe.add_type(&"dark")
	assert_array(World.keys(_turn(dark, [WgBattleChoice.use(0)]))).contains(["wg.battle.failed"])
	assert_int(_lost(foe)).is_equal(0)


func test_counter_takes_its_user_s_share_of_a_spread_move_only() -> void:
	var battle := _battle(
		[[&"plainmon", [&"counter"], 50], [&"plainmon", [&"splash"], 50]],
		[[&"plainmon", [&"wide_slam"], 50], [&"plainmon", [&"splash"], 50]],
		2,
		{0: WgBattleChoice.use(0), 1: WgBattleChoice.use(0)}
	)
	_turn(battle, [WgBattleChoice.use(0, 1, 0), WgBattleChoice.use(0)])
	assert_int(_lost(battle.sides[0][1])).is_greater(0)
	assert_int(_lost(battle.sides[1][0])).is_equal(2 * _lost(battle.sides[0][0]))


func test_counter_hits_the_last_foe_that_hit_its_user_physically() -> void:
	var battle := _battle(
		[[&"plainmon", [&"counter"], 50], [&"plainmon", [&"splash"], 50]],
		[[&"plainmon", [&"tackle"], 60], [&"plainmon", [&"water_gun"], 55]],
		2,
		{0: WgBattleChoice.use(0, 0, 0), 1: WgBattleChoice.use(0, 0, 0)}
	)
	var own: WgBattler = battle.sides[0][0]
	_turn(battle, [WgBattleChoice.use(0, 1, 1), WgBattleChoice.use(0)])
	var tackled := int(own.damage_taken[0]["lost"])
	assert_int(_lost(battle.sides[1][0])).is_equal(2 * tackled)
	assert_int(_lost(battle.sides[1][1])).is_equal(0)


func test_the_blow_answered_is_the_last_of_its_kind_its_hits_added() -> void:
	var battle := _battle(
		[[&"plainmon", [&"counter"], 50], [&"plainmon", [&"splash"], 50]],
		[[&"plainmon", [&"splash"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	var own: WgBattler = battle.sides[0][0]
	var ally: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var other: WgBattler = battle.sides[1][1]
	var tackle := _move(&"tackle")
	var water := _move(&"water_gun")
	var counter := _move(&"counter")
	var turn := battle.turn
	own.take_damage(turn - 1, 9, foe, tackle)
	assert_dict(Counter.last_blow(battle, own, counter)).is_empty()
	assert_int(Counter.lost_to(battle, own, counter)).is_equal(0)
	own.take_damage(turn, 7, other, tackle)
	own.take_damage(turn, 5, foe, tackle)
	own.take_damage(turn, 4, foe, tackle)
	own.take_damage(turn, 6, ally, tackle)
	own.take_damage(turn, 0, other, tackle)
	own.take_damage(turn, 8, other, water)
	own.take_damage(turn, 2, foe)
	assert_object(WgBattler.dealer(Counter.last_blow(battle, own, counter))).is_same(foe)
	assert_int(Counter.lost_to(battle, own, counter)).is_equal(9)
	assert_int(Counter.lost_to(battle, own, _move(&"mirror_coat"))).is_equal(8)
	assert_int(Counter.lost_to(battle, own, _move(&"metal_burst"))).is_equal(8)
	ally.take_damage(turn - 1, 9, foe, tackle)
	ally.take_damage(turn, 3, foe, tackle)
	assert_int(Counter.lost_to(battle, ally, counter)).is_equal(3)
	other.take_damage(turn, 2, own, _move(&"jab"))
	other.take_damage(turn, 3, own, tackle)
	assert_int(Counter.lost_to(battle, other, counter)).is_equal(3)
	var burst := _move(&"metal_burst")
	other.take_damage(turn, 5, own, water)
	var bursting := Counter.new()
	assert_int(bursting.fixed(battle, other, own, burst)).is_equal(7)


# Made ready


func test_focus_punch_focuses_before_any_action_then_hits() -> void:
	var battle := _battle([[&"plainmon", [&"focus_punch"], 50]], [[&"plainmon", [&"splash"], 60]])
	var foe: WgBattler = battle.sides[1][0]
	var keys := World.keys(_turn(battle, [WgBattleChoice.use(0)]))
	assert_str(keys[0]).is_equal("wg.battle.focus_punch.focusing")
	assert_int(foe.hp).is_less(foe.max_hp)
	var own: WgBattler = battle.sides[0][0]
	assert_object(own.effect(&"focus_punch")).is_null()


func test_focus_punch_fails_once_its_user_was_hit() -> void:
	var battle := _battle([[&"plainmon", [&"focus_punch"], 50]], [[&"plainmon", [&"tackle"], 50]])
	var foe: WgBattler = battle.sides[1][0]
	var keys := World.keys(_turn(battle, [WgBattleChoice.use(0)]))
	assert_array(keys).contains(["wg.battle.used", "wg.battle.failed"])
	assert_int(foe.hp).is_equal(foe.max_hp)


func test_nothing_is_made_ready_asleep_or_frozen() -> void:
	var battle := _battle([[&"plainmon", [&"focus_punch"], 50]], [[&"plainmon", [&"splash"], 50]])
	var own: WgBattler = battle.sides[0][0]
	var move := _move(&"focus_punch")
	var punch := battle.procedures.procedure_for(move)
	for status: StringName in [&"sleep", &"freeze"]:
		own.status = status
		punch.prepare(battle, own, move)
		assert_object(own.effect(&"focus_punch")).is_null()
	assert_array(battle.events).is_empty()
	assert_bool(punch.usable(battle, own, move)).is_false()
	own.status = &""
	punch.prepare(battle, own, move)
	assert_bool(punch.usable(battle, own, move)).is_true()


func test_only_moves_are_made_ready() -> void:
	var battle := _battle([[&"plainmon", [&"focus_punch"], 50]], [[&"plainmon", [&"splash"], 50]])
	var own: WgBattler = battle.sides[0][0]
	var switch := BattleOrder.action(battle, own, WgBattleChoice.switch_to(1))
	switch["move"] = _move(&"focus_punch")
	var actions: Array[Dictionary] = [switch]
	BattleOrder.prepare(battle, actions)
	assert_object(own.effect(&"focus_punch")).is_null()


# Beak Blast


func test_beak_blast_burns_a_foe_touching_its_user_before_it_moves() -> void:
	var battle := _battle([[&"plainmon", [&"beak_blast"], 50]], [[&"plainmon", [&"jab"], 50]])
	var foe: WgBattler = battle.sides[1][0]
	var keys := World.keys(_turn(battle, [WgBattleChoice.use(0)]))
	assert_str(keys[0]).is_equal("wg.battle.beak_blast.heating")
	assert_array(keys).not_contains(["wg.battle.failed"])
	assert_str(foe.status).is_equal("burn")
	assert_int(foe.hp).is_less(foe.max_hp)


func test_beak_blast_leaves_a_move_without_contact_alone() -> void:
	var battle := _battle([[&"plainmon", [&"beak_blast"], 50]], [[&"plainmon", [&"tackle"], 50]])
	_turn(battle, [WgBattleChoice.use(0)])
	assert_str(battle.sides[1][0].status).is_empty()


func test_beak_blast_burns_no_more_once_its_user_moved() -> void:
	var battle := _battle([[&"plainmon", [&"beak_blast"], 50]], [[&"plainmon", [&"jab"], 50]])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var beak := BeakBlast.new()
	own.add_effect(beak)
	var jab := _move(&"jab")
	beak.on_post_damage(battle, foe, 10, foe, jab)
	beak.on_post_damage(battle, own, 10, own, jab)
	beak.on_post_damage(battle, own, 10, null, jab)
	beak.on_post_damage(battle, own, 10, foe, null)
	assert_str(foe.status).is_empty()
	assert_str(own.status).is_empty()
	own.remember(_move(&"beak_blast"), battle.turn, true)
	beak.on_post_damage(battle, own, 10, foe, jab)
	assert_str(foe.status).is_empty()
	own.history.clear()
	beak.on_post_damage(battle, own, 10, foe, jab)
	assert_str(foe.status).is_equal("burn")
	battle.events.clear()
	beak.on_post_damage(battle, own, 10, foe, jab)
	assert_array(battle.events).is_empty()
	foe.hp = 0
	foe.take_damage(battle.turn, 5, own, jab)
	beak.on_battler_fainted(battle, foe)
	assert_object(own.effect(&"after_faint")).is_null()


func test_beak_blast_burns_the_foe_knocking_its_user_out() -> void:
	var battle := _battle([[&"plainmon", [&"beak_blast"], 5]], [[&"plainmon", [&"jab"], 70]])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var events := _turn(battle, [WgBattleChoice.use(0)])
	assert_bool(own.is_alive()).is_false()
	assert_str(foe.status).is_equal("burn")
	assert_int(_index(events, &"faint", own)).is_less(_index(events, &"status", foe))
	assert_object(foe.effect(&"after_faint")).is_null()


# Shell Trap


func test_shell_trap_set_off_by_a_foe_s_physical_move_goes_next() -> void:
	var battle := _battle(
		[[&"plainmon", [&"shell_trap"], 50], [&"plainmon", [&"splash"], 45]],
		[[&"plainmon", [&"tackle"], 60], [&"plainmon", [&"splash"], 40]],
		2,
		{0: WgBattleChoice.use(0, 0, 0), 1: WgBattleChoice.use(0)}
	)
	var own: WgBattler = battle.sides[0][0]
	var events := _turn(battle, [WgBattleChoice.use(0), WgBattleChoice.use(0)])
	assert_str(World.keys(events)[0]).is_equal("wg.battle.shell_trap.set")
	var users := _users(events)
	assert_object(users[0]).is_same(battle.sides[1][0])
	assert_object(users[1]).is_same(own)
	assert_int(battle.sides[1][1].hp).is_less(battle.sides[1][1].max_hp)


func test_shell_trap_not_set_off_fails_unsaid_used() -> void:
	var battle := _battle([[&"plainmon", [&"shell_trap"], 50]], [[&"plainmon", [&"water_gun"], 50]])
	var own: WgBattler = battle.sides[0][0]
	var events := _turn(battle, [WgBattleChoice.use(0)])
	assert_array(World.keys(events)).contains(["wg.battle.shell_trap.failed"])
	assert_array(_users(events)).not_contains([own])
	assert_int(battle.sides[1][0].hp).is_equal(battle.sides[1][0].max_hp)


func test_shell_trap_is_not_set_off_by_an_ally_or_sheer_force() -> void:
	var battle := _battle(
		[[&"plainmon", [&"shell_trap"], 50], [&"plainmon", [&"tackle"], 50]],
		[[&"plainmon", [&"splash"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	var own: WgBattler = battle.sides[0][0]
	var ally: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var trap := ShellTrap.new()
	own.add_effect(trap)
	battle._rest.assign([BattleOrder.action(battle, own, WgBattleChoice.use(0))])
	trap.on_post_damage(battle, own, 10, ally, _move(&"tackle"))
	trap.on_post_damage(battle, own, 10, foe, _move(&"water_gun"))
	trap.on_post_damage(battle, own, 10, foe, null)
	trap.on_post_damage(battle, own, 10, null, _move(&"tackle"))
	trap.on_post_damage(battle, ally, 10, foe, _move(&"tackle"))
	foe.ability = &"sheer_force"
	trap.on_post_damage(battle, own, 10, foe, _move(&"hot_jab"))
	assert_bool(trap.sprung).is_false()
	trap.on_post_damage(battle, own, 10, foe, _move(&"jab"))
	assert_bool(trap.sprung).is_true()
	battle._rest.clear()
	var again := ShellTrap.new()
	again.holder = own
	again.on_post_damage(battle, own, 10, foe, _move(&"jab"))
	assert_bool(again.sprung).is_false()


# Destiny Bond


func test_destiny_bond_takes_down_the_foe_knocking_its_user_out() -> void:
	var battle := _battle(
		[[&"plainmon", [&"destiny_bond"], 50], [&"plainmon", [&"tackle"], 50]],
		[[&"plainmon", [&"jab"], 40]]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.hp = 1
	var events := _turn(battle, [WgBattleChoice.use(0)])
	var keys := World.keys(events)
	assert_array(keys).contains(["wg.battle.destiny_bond", "wg.battle.destiny_bond.taken"])
	assert_bool(foe.is_alive()).is_false()
	var said := -1
	for index in events.size():
		if events[index].key == "wg.battle.destiny_bond.taken":
			said = index
	assert_int(_index(events, &"faint", own)).is_less(said)
	assert_int(said).is_less(_index(events, &"faint", foe))
	assert_str(battle.result).is_equal("won")


func test_both_last_pokemon_down_by_destiny_bond_lose() -> void:
	var battle := _battle([[&"plainmon", [&"destiny_bond"], 50]], [[&"plainmon", [&"jab"], 40]])
	battle.sides[0][0].hp = 1
	_turn(battle, [WgBattleChoice.use(0)])
	var foe: WgBattler = battle.sides[1][0]
	assert_bool(foe.is_alive()).is_false()
	assert_str(battle.result).is_equal("lost")


func test_destiny_bond_ends_as_its_user_tries_a_move() -> void:
	var battle := _battle(
		[[&"plainmon", [&"destiny_bond", &"tackle"], 50], [&"plainmon", [&"tackle"], 50]],
		[[&"plainmon", [&"jab"], 40]]
	)
	var own: WgBattler = battle.sides[0][0]
	own.hp = own.max_hp
	_turn(battle, [WgBattleChoice.use(0)])
	assert_object(own.effect(&"destiny_bond")).is_not_null()
	own.hp = 1
	var keys := World.keys(_turn(battle, [WgBattleChoice.use(1)]))
	assert_bool(own.is_alive()).is_false()
	assert_array(keys).not_contains(["wg.battle.destiny_bond.taken"])
	var foe: WgBattler = battle.sides[1][0]
	assert_bool(foe.is_alive()).is_true()


func test_destiny_bond_fails_right_after_one_used_with_success() -> void:
	var battle := _battle(
		[[&"plainmon", [&"destiny_bond"], 50], [&"plainmon", [&"tackle"], 50]],
		[[&"plainmon", [&"splash"], 40]]
	)
	var own: WgBattler = battle.sides[0][0]
	var move := _move(&"destiny_bond")
	var bond := battle.procedures.procedure_for(move)
	battle.turn = 3
	own.came_out = 0
	assert_bool(bond.usable(battle, own, move)).is_true()
	own.remember(move, 2, false)
	assert_bool(bond.usable(battle, own, move)).is_true()
	own.remember(move, 1, true)
	own.remember(_move(&"tackle"), 2, true)
	assert_bool(bond.usable(battle, own, move)).is_true()
	own.remember(move, 2, true)
	assert_bool(bond.usable(battle, own, move)).is_false()
	own.came_out = 2
	assert_bool(bond.usable(battle, own, move)).is_true()
	own.came_out = 0
	own.history.clear()
	own.remember(move, 1, true)
	assert_bool(bond.usable(battle, own, move)).is_true()


func test_destiny_bond_spares_an_ally_and_what_is_no_move() -> void:
	var battle := _battle(
		[[&"plainmon", [&"destiny_bond"], 50], [&"plainmon", [&"tackle"], 50]],
		[[&"plainmon", [&"splash"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	var own: WgBattler = battle.sides[0][0]
	var ally: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	own.add_effect(DestinyBond.new())
	battle.hurt(own, own.hp, &"", [], ally, _move(&"tackle"))
	assert_object(ally.effect(&"after_faint")).is_null()
	var other: WgBattler = battle.sides[0][1]
	other.add_effect(DestinyBond.new())
	battle.hurt(other, other.hp)
	assert_bool(foe.is_alive()).is_true()


func test_destiny_bond_waits_for_its_own_user_s_faint() -> void:
	var battle := _battle([[&"plainmon", [&"tackle"], 50]], [[&"plainmon", [&"tackle"], 50]])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var bond := DestinyBond.new()
	own.add_effect(bond)
	foe.hp = 0
	foe.take_damage(battle.turn, 5, own, _move(&"tackle"))
	bond.on_battler_fainted(battle, foe)
	assert_object(own.effect(&"after_faint")).is_null()


func test_the_mark_after_a_faint_acts_once_for_its_pokemon_then_goes() -> void:
	var battle := _battle(
		[[&"plainmon", [&"tackle"], 50], [&"plainmon", [&"tackle"], 50]],
		[[&"plainmon", [&"tackle"], 50]],
		2
	)
	var own: WgBattler = battle.sides[0][0]
	var ally: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var tackle := _move(&"tackle")
	var mark := Asked.new(own)
	foe.add_effect(mark)
	mark.on_post_damage_death(battle, ally, 10, foe, tackle)
	assert_int(mark.times).is_equal(0)
	mark.on_post_damage_death(battle, own, 10, foe, tackle)
	assert_int(mark.times).is_equal(1)
	assert_bool(mark.is_dead()).is_true()
	AfterFaint.new(own).act(battle, own, foe, tackle)
	var other := AfterFaint.new(own)
	foe.add_effect(other)
	other.on_post_action_event(battle)
	assert_bool(other.is_dead()).is_true()


func test_the_pokemon_knocking_another_out_is_found_for_a_move_s_blow_only() -> void:
	var battle := _battle([[&"plainmon", [&"tackle"], 50]], [[&"plainmon", [&"tackle"], 50]])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var tackle := _move(&"tackle")
	assert_object(AfterFaint.dealer_of(battle, own)).is_null()
	own.take_damage(battle.turn, 5, foe, tackle)
	assert_object(AfterFaint.dealer_of(battle, own)).is_null()
	own.hp = 0
	own.take_damage(battle.turn - 1, 5, foe, tackle)
	assert_object(AfterFaint.dealer_of(battle, own)).is_null()
	own.take_damage(battle.turn, 5, foe)
	assert_object(AfterFaint.dealer_of(battle, own)).is_null()
	own.take_damage(battle.turn, 5, own, tackle)
	assert_object(AfterFaint.dealer_of(battle, own)).is_null()
	own.take_damage(battle.turn, 5, null, tackle)
	assert_object(AfterFaint.dealer_of(battle, own)).is_null()
	own.take_damage(battle.turn, 5, foe, tackle)
	assert_object(AfterFaint.dealer_of(battle, own)).is_same(foe)
	foe.hp = 0
	assert_object(AfterFaint.dealer_of(battle, own)).is_null()


func test_each_move_of_the_batch_has_its_procedure() -> void:
	for id: StringName in [
		&"counter",
		&"mirror_coat",
		&"metal_burst",
		&"destiny_bond",
		&"focus_punch",
		&"beak_blast",
		&"shell_trap"
	]:
		assert_bool(_world.battles.has_procedure(id)).is_true()


## A mark after a faint counting the times it acted.
class Asked:
	extends "res://addons/wildgrass/battle/effects/after_faint.gd"

	var times := 0

	func act(_battle: WgBattle, _fainted: WgBattler, _launcher: WgBattler, _move: WgMove) -> void:
		times += 1


## The foes' choices, by their place: `aimed[position]`.
class Aimed:
	extends WgBattleScript

	var aimed := {}

	func choice_of(_battle: WgBattle, battler: WgBattler) -> WgBattleChoice:
		return aimed.get(battler.position)
