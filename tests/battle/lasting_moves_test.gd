extends GdUnitTestSuite

# The moves that hold, wear down, coat, leave a doll or revive (spec MOV-438
# to MOV-445, BTL-310): Jaw Lock, No Retreat, Octolock, Salt Cure, Syrup
# Bomb, Tar Shot, Shed Tail, Revival Blessing.

const World := preload("res://tests/support/battle_world.gd")
const BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const BattleRevive := preload("res://addons/wildgrass/battle/battle_revive.gd")
const Held := preload("res://addons/wildgrass/battle/effects/held.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

const FAILED := "wg.battle.failed"
const HELD := "wg.battle.cant_escape_now"
const REVIVED := "wg.battle.revived"

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	var physical := WgMove.Category.PHYSICAL
	var on_user := {"accuracy": 0, "target": &"user"}
	_world._move(&"jaw_lock", &"dark", physical, 40, {"effect": &"jaw_lock"})
	var raised := {"stat_changes": [{"stat": &"attack", "stages": 1}], "effect": &"no_retreat"}
	_world._move(&"no_retreat", &"fighting", status, 0, on_user.merged(raised))
	_world._move(&"octolock", &"fighting", status, 0, {"accuracy": 0, "effect": &"octolock"})
	_world._move(&"salt_cure", &"normal", physical, 10, {"effect": &"salt_cure"})
	_world._move(&"syrup_bomb", &"grass", physical, 10, {"effect": &"syrup_bomb"})
	var tar := {"stat_changes": [{"stat": &"speed", "stages": -1}], "effect": &"tar_shot"}
	_world._move(&"tar_shot", &"rock", status, 0, {"accuracy": 0}.merged(tar))
	for id: StringName in [&"shed_tail", &"revival_blessing"]:
		_world._move(id, &"normal", status, 0, on_user.merged({"effect": id}))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array, more := {}, species := &"plainmon", level := 50) -> WgPokemon:
	return _world.make(species, known, level, more)


## A battle started, no critical hit, the player's first Pokémon first.
func _battle(own: Array, foe: Array, double := false) -> WgBattle:
	var battle := _world.battle(own, foe)
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	_own(battle).set_basis(&"speed", 500)
	return battle


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _ally(battle: WgBattle) -> WgBattler:
	return battle.sides[0][1]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


func _bare(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for key in World.keys(events):
		found.append(key.trim_suffix(".wild").trim_suffix(".foe"))
	return found


## A turn, the player's first Pokémon using its move in `slot`: the keys
## said, a foe's as the player's.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var said := battle.choose(WgBattleChoice.use(slot))
	if battle.places() > 1 and not battle.has_chosen():
		said.append_array(battle.choose(WgBattleChoice.use(0)))
	said.append_array(battle.play_turn())
	return _bare(said)


## True if the player's Pokémon may not switch out.
func _is_held(battle: WgBattle) -> bool:
	var said := _bare(battle.choose(WgBattleChoice.switch_to(1)))
	battle.take_back()
	return not said.is_empty()


func _hp_lost(battler: WgBattler, part: int) -> int:
	@warning_ignore("integer_division")
	return maxi(battler.max_hp / part, 1)


## Has the battle's foe a trainer's of AI 1.
func _train(battle: WgBattle) -> void:
	var trainer := WgTrainer.new()
	trainer.id = &"joey"
	trainer.name = "Joey"
	trainer.ai = 1
	battle.setup.trainers.assign([trainer])
	battle.setup.trainer_bags.assign([{}])


## The foe's weight for its move `id`, in a trainer's battle of AI 1.
func _weight(battle: WgBattle, id: StringName) -> float:
	_train(battle)
	var foe := _foe(battle)
	var move := _world.moves.find(id)
	return BattleAi.move_weight(battle, move, foe, BattleAi.aim(battle, move, foe))


# --- Jaw Lock, No Retreat, Octolock --------------------------------------------


func test_jaw_lock_holds_its_user_and_its_target() -> void:
	var battle := _battle([_mon([&"jaw_lock"]), _mon([&"splash"])], [_mon([&"splash"])])
	var said := _turn(battle)
	assert_int(said.count(HELD)).is_equal(2)
	assert_object((_own(battle).effect(&"cant_escape") as Held).user).is_same(_foe(battle))
	assert_object((_foe(battle).effect(&"cant_escape") as Held).user).is_same(_own(battle))
	assert_bool(_is_held(battle)).is_true()
	# Again: both held already.
	assert_int(_turn(battle).count(HELD)).is_equal(0)


func test_jaw_lock_holds_neither_when_one_is_held_already() -> void:
	for first: bool in [true, false]:
		var battle := _battle([_mon([&"jaw_lock"])], [_mon([&"splash"])])
		var one := _own(battle) if first else _foe(battle)
		var other := _foe(battle) if first else _own(battle)
		one.add_effect(Held.new(other))
		assert_int(_turn(battle).count(HELD)).is_equal(0)
		assert_object(other.effect(&"cant_escape")).is_null()


func test_jaw_lock_s_user_is_free_once_its_target_is_gone() -> void:
	var battle := _battle(
		[_mon([&"jaw_lock"]), _mon([&"splash"])], [_mon([&"splash"]), _mon([&"splash"])]
	)
	_turn(battle)
	battle._recall(_foe(battle))
	assert_object(_own(battle).effect(&"cant_escape")).is_null()


func test_jaw_lock_holds_no_one_when_its_target_faints_or_has_a_doll() -> void:
	for doll: bool in [true, false]:
		var battle := _battle([_mon([&"jaw_lock"])], [_mon([&"splash"]), _mon([&"splash"])])
		if doll:
			_foe(battle).add_effect(Substitute.new(battle, _foe(battle)))
		else:
			_foe(battle).hp = 1
		assert_int(_turn(battle).count(HELD)).is_equal(0)
		assert_object(_own(battle).effect(&"cant_escape")).is_null()


func test_no_retreat_raises_its_user_holds_it_and_works_once() -> void:
	var battle := _battle([_mon([&"no_retreat"]), _mon([&"splash"])], [_mon([&"splash"])])
	assert_array(_turn(battle)).not_contains([FAILED])
	assert_int(_own(battle).stages[&"attack"]).is_equal(1)
	assert_bool(_is_held(battle)).is_true()
	assert_array(_turn(battle)).contains([FAILED])
	assert_int(_own(battle).stages[&"attack"]).is_equal(1)


func test_no_retreat_again_and_again_for_a_ghost_or_one_held_already() -> void:
	for ghost: bool in [true, false]:
		var battle := _battle(
			[_mon([&"no_retreat"], {}, &"spookmon" if ghost else &"plainmon")], [_mon([&"splash"])]
		)
		if not ghost:
			_own(battle).add_effect(Held.new(_foe(battle)))
		for time: int in [1, 2]:
			_turn(battle)
			assert_int(_own(battle).stages[&"attack"]).is_equal(time)
		assert_object(_own(battle).effect(&"no_retreat")).is_null()


func test_no_retreat_s_hold_is_not_passed_on() -> void:
	var battle := _battle(
		[_mon([&"no_retreat", &"baton_pass"]), _mon([&"splash"])], [_mon([&"splash"])]
	)
	_turn(battle)
	_turn(battle, 1)
	battle.replace(1)
	assert_int(_ally(battle).stages[&"attack"]).is_equal(1)
	assert_array(_ally(battle).effects).is_empty()


func test_octolock_holds_its_target_and_wears_it_down_each_turn() -> void:
	var battle := _battle([_mon([&"splash"]), _mon([&"splash"])], [_mon([&"octolock"])])
	var own := _own(battle)
	for turn: int in [1, 2]:
		var said := _turn(battle)
		assert_array(said).contains(["wg.battle.octolock"])
		assert_int(own.stages[&"defense"]).is_equal(-turn)
		assert_int(own.stages[&"special_defense"]).is_equal(-turn)
		# The second time: held already.
		assert_bool(FAILED in said).is_equal(turn == 2)
	assert_int(own.hp).is_equal(own.max_hp)
	assert_bool(_is_held(battle)).is_true()


func test_octolock_ends_with_its_user_gone() -> void:
	var battle := _battle([_mon([&"octolock"])], [_mon([&"splash"])])
	_turn(battle)
	assert_object(_foe(battle).effect(&"bind")).is_not_null()
	battle._recall(_own(battle))
	assert_object(_foe(battle).effect(&"bind")).is_null()


# --- Salt Cure, Syrup Bomb, Tar Shot -------------------------------------------


func test_salt_cure_hurts_each_turn_twice_as_much_water_and_steel() -> void:
	for made: Array in [[&"plainmon", 8], [&"aquamon", 4], [&"ironmon", 4]]:
		var battle := _battle([_mon([&"salt_cure", &"splash"])], [_mon([&"splash"], {}, made[0])])
		var foe := _foe(battle)
		var said := _turn(battle)
		assert_int(said.count("wg.battle.salt_cure")).is_equal(1)
		assert_int(said.count("wg.battle.hurt_by")).is_equal(1)
		var before := foe.hp
		_turn(battle, 1)
		assert_int(before - foe.hp).is_equal(_hp_lost(foe, made[1]))
		# Again: coated already, unsaid.
		assert_array(_turn(battle)).not_contains(["wg.battle.salt_cure"])


func test_salt_cure_leaves_magic_guard_and_a_doll_s_holder_alone() -> void:
	var battle := _battle(
		[_mon([&"salt_cure", &"splash"])], [_mon([&"splash"], {"ability": &"magic_guard"})]
	)
	_turn(battle)
	var before := _foe(battle).hp
	assert_array(_turn(battle, 1)).not_contains(["wg.battle.hurt_by"])
	assert_int(_foe(battle).hp).is_equal(before)
	for id: StringName in [&"salt_cure", &"syrup_bomb"]:
		battle = _battle([_mon([id])], [_mon([&"splash"])])
		_foe(battle).add_effect(Substitute.new(battle, _foe(battle)))
		_turn(battle)
		assert_object(_foe(battle).effect(id)).is_null()


func test_syrup_bomb_lowers_speed_for_three_turns() -> void:
	var battle := _battle([_mon([&"syrup_bomb", &"splash"])], [_mon([&"splash"])])
	var foe := _foe(battle)
	assert_int(_turn(battle).count("wg.battle.syrup_bomb")).is_equal(1)
	assert_int(foe.stages[&"speed"]).is_equal(-1)
	# Again before its end: not put again.
	assert_array(_turn(battle)).not_contains(["wg.battle.syrup_bomb"])
	assert_int(foe.stages[&"speed"]).is_equal(-2)
	for _turn_left: int in 3:
		_turn(battle, 1)
	assert_int(foe.stages[&"speed"]).is_equal(-3)
	assert_object(foe.effect(&"syrup_bomb")).is_null()


func test_tar_shot_doubles_the_fire_type_once() -> void:
	# Neutral, resisted, weak, and a weakness on the second type only.
	for types: Array in [[&"normal"], [&"water"], [&"grass"], [&"normal", &"grass"]]:
		var battle := _battle([_mon([&"tar_shot"])], [_mon([&"splash"])])
		var foe := _foe(battle)
		foe.types.assign(types)
		var before := BattleFormulas.type_factor(battle, &"fire", foe)
		_turn(battle)
		assert_int(foe.stages[&"speed"]).is_equal(-1)
		assert_float(BattleFormulas.type_factor(battle, &"fire", foe)).is_equal(before * 2.0)
		assert_float(BattleFormulas.type_factor(battle, &"normal", foe)).is_equal(1.0)
		_turn(battle)
		assert_int(foe.stages[&"speed"]).is_equal(-2)
		assert_float(BattleFormulas.type_factor(battle, &"fire", foe)).is_equal(before * 2.0)


func test_tar_shot_leaves_fire_neutral_on_a_target_of_no_type() -> void:
	var battle := _battle([_mon([&"tar_shot"])], [_mon([&"splash"])])
	_foe(battle).types.clear()
	_turn(battle)
	assert_object(_foe(battle).effect(&"tar_shot")).is_not_null()
	assert_float(BattleFormulas.type_factor(battle, &"fire", _foe(battle))).is_equal(1.0)


func test_tar_shot_does_nothing_to_a_doll_s_holder() -> void:
	# With its stages, refused with words; with none of its own, unsaid.
	for staged: bool in [true, false]:
		if not staged:
			_world.moves.find(&"tar_shot").stat_changes.clear()
		var battle := _battle([_mon([&"tar_shot"])], [_mon([&"splash"])])
		_foe(battle).add_effect(Substitute.new(battle, _foe(battle)))
		assert_bool(FAILED in _turn(battle)).is_equal(staged)
		assert_int(_foe(battle).stages[&"speed"]).is_equal(0)
		assert_object(_foe(battle).effect(&"tar_shot")).is_null()


func test_a_covert_cloak_keeps_salt_sappy_seed_and_eerie_spell_off() -> void:
	var cloak := WgItem.new()
	cloak.id = &"covert_cloak"
	cloak.name = "Covert Cloak"
	_world.items.register(cloak)
	for id: StringName in [&"sappy_seed", &"eerie_spell"]:
		_world._move(id, &"normal", WgMove.Category.SPECIAL, 10, {"effect": id})
	for worn: bool in [true, false]:
		var held := {"held_item": &"covert_cloak" if worn else &""}
		var battle := _battle(
			[_mon([&"salt_cure", &"sappy_seed", &"eerie_spell"])], [_mon([&"splash"], held)]
		)
		var foe := _foe(battle)
		foe.set_basis(&"speed", 900)
		for slot: int in 3:
			_turn(battle, slot)
		assert_bool(foe.effect(&"salt_cure") == null).is_equal(worn)
		assert_bool(foe.effect(&"leech_seed") == null).is_equal(worn)
		# Its three Splashes, and Eerie Spell's 3.
		assert_int(foe.moves[0].pp).is_equal(7 if worn else 4)


func test_a_covert_cloak_does_not_stop_the_syrup() -> void:
	var cloak := WgItem.new()
	cloak.id = &"covert_cloak"
	_world.items.register(cloak)
	var foe := _mon([&"splash"], {"held_item": &"covert_cloak"})
	var battle := _battle([_mon([&"syrup_bomb"])], [foe])
	_turn(battle)
	assert_int(_foe(battle).stages[&"speed"]).is_equal(-1)


# --- Shed Tail -----------------------------------------------------------------


func test_shed_tail_leaves_its_doll_to_the_one_the_player_sends() -> void:
	var battle := _battle(
		[_mon([&"shed_tail"]), _mon([&"splash"], {}, &"plainmon", 80)], [_mon([&"tackle"])]
	)
	var own := _own(battle)
	# Held in or not.
	own.add_effect(Held.new(_foe(battle)))
	own.stages[&"attack"] = 2
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.substitute.put_in"])
	assert_int(own.max_hp - own.hp).is_equal(_hp_lost(own, 2))
	assert_str(battle.needs()["kind"]).is_equal("replace")
	var events := battle.replace(1)
	var next := _ally(battle)
	assert_bool(next.on_field()).is_true()
	# The foe's Tackle, the turn going on, met the doll.
	assert_array(_bare(events)).contains(["wg.battle.substitute.took"])
	assert_int(next.hp).is_equal(next.max_hp)
	var doll := next.effect(&"substitute") as Substitute
	assert_int(doll.hp).is_between(1, _hp_lost(next, 4) - 1)
	assert_int(next.stages[&"attack"]).is_equal(0)
	assert_array(battle.place_effects_at(0, 0)).is_empty()


func test_shed_tail_s_doll_does_not_stop_the_hazards() -> void:
	for fainting: bool in [false, true]:
		var battle := _battle(
			[_mon([&"shed_tail"]), _mon([&"splash"]), _mon([&"splash"])], [_mon([&"stealth_rock"])]
		)
		_own(battle).set_basis(&"speed", 1)
		var next := _ally(battle)
		if fainting:
			next.hp = 1
		_turn(battle)
		battle.replace(1)
		assert_int(next.hp).is_less(next.max_hp)
		assert_bool(next.is_alive()).is_not_equal(fainting)
		assert_bool(next.effect(&"substitute") != null).is_not_equal(fainting)


func test_shed_tail_fails_with_no_one_to_come_too_little_hp_or_a_doll() -> void:
	var team := [_mon([&"shed_tail"]), _mon([&"splash"])]
	var battle := _battle([team[0]], [_mon([&"splash"])])
	assert_array(_turn(battle)).contains([FAILED])
	assert_int(_own(battle).hp).is_equal(_own(battle).max_hp)
	battle = _battle(team, [_mon([&"splash"])])
	_own(battle).max_hp = 100
	_own(battle).hp = 50
	assert_array(_turn(battle)).contains(["wg.battle.substitute.weak"])
	_own(battle).hp = 100
	_own(battle).add_effect(Substitute.new(battle, _own(battle)))
	assert_array(_turn(battle)).contains(["wg.battle.substitute.already"])
	assert_int(_own(battle).hp).is_equal(100)
	assert_str(battle.needs()["kind"]).is_equal("choice")


# --- Revival Blessing ----------------------------------------------------------


func test_revival_blessing_waits_for_the_player_to_choose_a_fainted_one() -> void:
	var battle := _battle(
		[_mon([&"revival_blessing"]), _mon([&"splash"]), _mon([&"splash"])], [_mon([&"tackle"])]
	)
	for index: int in [1, 2]:
		(battle.sides[0][index] as WgBattler).hp = 0
	_turn(battle)
	assert_dict(battle.needs()).is_equal({"kind": &"revive", "battler": _own(battle)})
	assert_array(battle.choose(WgBattleChoice.use(0))).is_empty()
	# Not one standing, nor no one.
	for index: int in [0, -1]:
		assert_array(battle.replace(index)).is_empty()
	var said := _bare(battle.replace(2))
	assert_int(said.find(REVIVED)).is_equal(0)
	# The turn goes on: the foe's Tackle, then the next choice.
	assert_array(said).contains(["wg.battle.used"])
	assert_str(battle.needs()["kind"]).is_equal("choice")
	var back: WgBattler = battle.sides[0][2]
	assert_int(back.hp).is_equal(_hp_lost(back, 2))
	assert_bool(back.on_field()).is_false()
	assert_bool(_ally(battle).is_alive()).is_false()
	assert_bool(_own(battle).on_field()).is_true()


func test_revival_blessing_fails_with_no_one_fainted_or_a_nuzlocke_s() -> void:
	for nuzlocke: bool in [false, true]:
		var battle := _battle([_mon([&"revival_blessing"]), _mon([&"splash"])], [_mon([&"splash"])])
		battle.setup.nuzlocke = nuzlocke
		if nuzlocke:
			_ally(battle).hp = 0
		assert_array(_turn(battle)).contains([FAILED])
		assert_str(battle.needs()["kind"]).is_equal("choice")


func test_a_trainer_s_revives_its_highest_level() -> void:
	var battle := _battle(
		[_mon([&"splash"])],
		[
			_mon([&"revival_blessing"]),
			_mon([&"splash"], {}, &"plainmon", 20),
			_mon([&"splash"], {}, &"plainmon", 40),
			_mon([&"splash"], {}, &"plainmon", 60),
			_mon([&"splash"], {}, &"plainmon", 30),
		]
	)
	_train(battle)
	battle.setup.kind = &"trainer"
	battle.setup.nuzlocke = true
	for index: int in [1, 2, 4]:
		(battle.sides[1][index] as WgBattler).hp = 0
	assert_int(_turn(battle).count(REVIVED)).is_equal(1)
	var alive := battle.sides[1].map(func(foe: WgBattler) -> bool: return foe.is_alive())
	assert_array(alive).is_equal([true, false, true, true, false])


func test_one_revived_on_its_empty_place_is_back_its_action_lost() -> void:
	var battle := _battle(
		[_mon([&"revival_blessing"]), _mon([&"tackle"])],
		[_mon([&"tackle"]), _mon([&"splash"])],
		true
	)
	var ally := _ally(battle)
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	# Knocked out this turn, before its Tackle.
	ally.hp = 0
	var events := battle.play_turn()
	assert_str(battle.needs()["kind"]).is_equal("revive")
	events = battle.replace(1)
	var kinds := World.said(events)
	assert_array(kinds).contains(["send_out plainmon"])
	assert_int(ally.position).is_equal(1)
	for event in events:
		if event.kind == &"message" and event.key.begins_with("wg.battle.used"):
			assert_object(event.battler).is_not_same(ally)


func test_an_egg_is_not_fainted() -> void:
	var egg := _mon([&"splash"])
	var battle := _battle([_mon([&"revival_blessing"]), egg], [_mon([&"splash"])])
	_ally(battle).hp = 0
	assert_int(BattleRevive.fainted(battle, _own(battle)).size()).is_equal(1)
	egg.steps_left = 100
	assert_bool(egg.is_egg()).is_true()
	assert_array(BattleRevive.fainted(battle, _own(battle))).is_empty()


# --- The AI --------------------------------------------------------------------


func test_the_ai_weighs_low_those_that_would_fail() -> void:
	var team := [_mon([&"splash"]), _mon([&"splash"])]
	var battle := _battle([_mon([&"splash"])], team)
	var foe := _foe(battle)
	var no_retreat := _weight(battle, &"no_retreat")
	var octolock := _weight(battle, &"octolock")
	var shed_tail := _weight(battle, &"shed_tail")
	var nothing_to_do := _weight(battle, &"revival_blessing")
	_world.moves.find(&"no_retreat").stat_changes.clear()
	var first: WgMove = _world.moves.find(&"octolock")
	var here: Array[WgBattler] = [_own(battle)]
	_world.battles.procedure_for(first).deal_effect(battle, foe, first, here)
	here[0] = foe
	var second: WgMove = _world.moves.find(&"no_retreat")
	_world.battles.procedure_for(second).deal_effect(battle, foe, second, here)
	foe.hp = 1
	battle.sides[1][1].hp = 0
	assert_float(_weight(battle, &"no_retreat")).is_less(no_retreat)
	assert_float(_weight(battle, &"octolock")).is_less(octolock)
	assert_float(_weight(battle, &"shed_tail")).is_less(shed_tail)
	assert_float(_weight(battle, &"revival_blessing")).is_greater(nothing_to_do)
