extends GdUnitTestSuite

# A user fleeing or leaving, a blow from each of its side (design 41,
# batch 29): Teleport, Beat Up, Parting Shot.

const World := preload("res://tests/support/battle_world.gd")
const MoreProcedures := preload("res://addons/wildgrass/battle/more_procedures.gd")
const Teleport := preload("res://addons/wildgrass/battle/procedures/teleport.gd")
const BeatUp := preload("res://addons/wildgrass/battle/procedures/beat_up.gd")
const PartingShot := preload("res://addons/wildgrass/battle/procedures/parting_shot.gd")
const Ingrain := preload("res://addons/wildgrass/battle/effects/ingrain.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const Mist := preload("res://addons/wildgrass/battle/effects/mist.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	_world._move(&"teleport", &"psychic", status, 0, {"accuracy": 0, "target": &"user"})
	# Normal, this world having no Dark type.
	_world._move(
		&"beat_up",
		&"normal",
		WgMove.Category.PHYSICAL,
		0,
		{"accuracy": 100, "target": &"adjacent_pokemon", "flags": [&"protectable"]}
	)
	var down := [{"stat": &"attack", "stages": -1}, {"stat": &"special_attack", "stages": -1}]
	(
		_world
		. _move(
			&"parting_shot",
			&"dark",
			status,
			0,
			{
				"accuracy": 100,
				"target": &"adjacent_pokemon",
				"stat_changes": down,
				"flags": [&"sound", &"reflectable", &"protectable", &"bypasses_substitute"],
			}
		)
	)
	for id: StringName in [&"teleport", &"beat_up", &"parting_shot"]:
		_world.moves.find(id).effect = id


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array, species := &"plainmon", more := {}) -> WgPokemon:
	return _world.make(species, known, 50, more)


## `count` plainmons knowing `known`.
func _party(known: Array, count: int) -> Array:
	var party := []
	for _index in count:
		party.append(_mon(known))
	return party


## A started battle, no critical hit, the damage's random factor at 100,
## the player's first faster unless `own_first` is false.
func _battle(own: Array, foe: Array, kind := &"wild", own_first := true) -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	# A trainer's battle is never fled, as in play.
	battle.setup.can_flee = kind != &"trainer"
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.events.clear()
	for battler: WgBattler in battle.fighting():
		battler.set_basis(&"speed", 500 if (battler.side == 0) == own_first else 100)
	return battle


## A turn, the player using its move in `slot`: the events.
func _play(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return events


## A turn, the player using its move in `slot`: the keys said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	return World.keys(_play(battle, slot))


func _needs(battle: WgBattle) -> String:
	return String(battle.needs()["kind"])


func test_the_batch_s_procedures_are_given_to_the_service() -> void:
	var cases := {&"teleport": Teleport, &"beat_up": BeatUp, &"parting_shot": PartingShot}
	for id: StringName in cases:
		var move := WgMove.new()
		move.effect = id
		assert_object(_world.battles.procedure_for(move).get_script()).is_same(cases[id])
		assert_object(MoreProcedures.PROCEDURES[id]).is_same(cases[id])


# --- Teleport ---------------------------------------------------------------------


func test_teleport_flees_a_wild_battle_either_side_s() -> void:
	var battle := _battle([_mon([&"teleport"])], [_mon([&"splash"])])
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.fled"])
	assert_str(String(battle.result)).is_equal("fled")
	assert_bool(battle.is_over()).is_true()
	# The wild one's, first.
	battle = _battle([_mon([&"splash"])], [_mon([&"teleport"])], &"wild", false)
	said = _turn(battle)
	assert_array(said).contains(["wg.battle.fled.wild"])
	assert_array(said).not_contains(["wg.battle.used"])
	assert_str(String(battle.result)).is_equal("foe_fled")


func test_teleport_held_or_the_battle_not_fled_does_nothing_unsaid() -> void:
	var battle := _battle([_mon([&"teleport"])], [_mon([&"mean_look"])], &"wild", false)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.used"])
	assert_array(said).not_contains(["wg.battle.fled", "wg.battle.failed"])
	assert_bool(battle.is_over()).is_false()
	# A Shed Shell frees a switch only.
	var shell := _mon([&"teleport"], &"plainmon", {"held_item": &"shed_shell"})
	battle = _battle([shell], [_mon([&"mean_look"])], &"wild", false)
	_turn(battle)
	assert_bool(battle.is_over()).is_false()
	battle = _battle([_mon([&"teleport"])], [_mon([&"splash"])])
	battle.setup.can_flee = false
	said = _turn(battle)
	assert_array(said).not_contains(["wg.battle.fled", "wg.battle.failed"])
	assert_bool(battle.is_over()).is_false()


func test_teleport_leaves_held_with_a_smoke_ball_as_a_ghost_or_rooted() -> void:
	var smoke := _mon([&"teleport"], &"plainmon", {"held_item": &"smoke_ball"})
	var battle := _battle([smoke], [_mon([&"mean_look"])], &"wild", false)
	_turn(battle)
	assert_str(String(battle.result)).is_equal("fled")
	battle = _battle([_mon([&"teleport"], &"spookmon")], [_mon([&"mean_look"])], &"wild", false)
	_turn(battle)
	assert_str(String(battle.result)).is_equal("fled")
	# Its own roots don't hold it.
	battle = _battle([_mon([&"teleport"])], [_mon([&"splash"])])
	battle.active(0).add_effect(Ingrain.new())
	_turn(battle)
	assert_str(String(battle.result)).is_equal("fled")


func test_teleport_in_a_trainer_s_battle_switches_its_user() -> void:
	var battle := _battle(_party([&"teleport"], 2), _party([&"splash"], 1), &"trainer")
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.fled"])
	assert_bool(battle.is_over()).is_false()
	assert_str(_needs(battle)).is_equal("replace")
	battle.replace(1)
	assert_object(battle.active(0)).is_same(battle.sides[0][1])
	# A trainer's draws who comes, at once.
	battle = _battle(_party([&"splash"], 1), _party([&"teleport"], 2), &"trainer", false)
	var first: WgBattler = battle.sides[1][0]
	_turn(battle)
	assert_bool(first.on_field()).is_false()
	assert_object(battle.active(1)).is_same(battle.sides[1][1])


func test_teleport_with_no_one_to_come_or_held_stays_a_shed_shell_frees_it() -> void:
	var battle := _battle(_party([&"teleport"], 1), _party([&"splash"], 1), &"trainer")
	_turn(battle)
	assert_str(_needs(battle)).is_equal("choice")
	battle = _battle(_party([&"teleport"], 2), _party([&"mean_look"], 1), &"trainer", false)
	_turn(battle)
	assert_str(_needs(battle)).is_equal("choice")
	var shell := [_mon([&"teleport"], &"plainmon", {"held_item": &"shed_shell"}), _mon([&"splash"])]
	battle = _battle(shell, _party([&"mean_look"], 1), &"trainer", false)
	_turn(battle)
	assert_str(_needs(battle)).is_equal("replace")


# --- Beat Up ----------------------------------------------------------------------


func test_beat_up_strikes_once_for_each_standing_one_of_its_side_status_or_not() -> void:
	var party := _party([&"beat_up"], 5)
	var battle := _battle(party, [_mon([&"splash"])])
	(battle.sides[0][1] as WgBattler).hp = 0
	(battle.sides[0][2] as WgBattler).status = &"poison"
	(battle.sides[0][4] as WgBattler).pokemon.steps_left = 10
	var foe := battle.active(1)
	foe.max_hp = 999
	foe.hp = 999
	var events := _play(battle)
	var hurt := events.filter(
		func(event: WgBattleEvent) -> bool: return event.kind == &"hp" and event.battler == foe
	)
	assert_int(hurt.size()).is_equal(3)
	var count := events.filter(
		func(event: WgBattleEvent) -> bool: return event.key == "wg.battle.hit_times"
	)
	assert_int(count.size()).is_equal(1)
	assert_int(int(count[0].values["count"])).is_equal(3)
	assert_bool(count[0].values["plural"]).is_true()


func test_beat_up_s_blow_is_the_striker_s_base_attack_over_ten_plus_five() -> void:
	var battle := _battle([_mon([&"beat_up"]), _mon([], &"schoolmon")], [_mon([&"splash"])])
	var own := battle.active(0)
	var school: WgBattler = battle.sides[0][1]
	assert_int(BeatUp.strength(own)).is_equal(15)
	assert_int(BeatUp.strength(school)).is_equal(10)
	# Its form in battle (Schooling's), its Pokémon's own kept.
	school.form = 1
	assert_int(BeatUp.strength(school)).is_equal(25)
	assert_int(school.pokemon.form).is_equal(0)
	# Not the one it transformed into.
	own.transform_into(school)
	assert_int(BeatUp.strength(own)).is_equal(15)
	var procedure: WgMoveProcedure = _world.battles.procedure_for(_world.moves.find(&"beat_up"))
	var move := _world.moves.find(&"beat_up")
	assert_int(procedure.power_of(battle, own, battle.active(1), move)).is_equal(40)


func test_beat_up_s_blows_hurt_by_each_striker_s_power() -> void:
	var weak := _battle([_mon([&"beat_up"], &"schoolmon")], [_mon([&"splash"])])
	var strong := _battle([_mon([&"beat_up"], &"schoolmon")], [_mon([&"splash"])])
	strong.active(0).form = 1
	for battle: WgBattle in [weak, strong]:
		battle.active(0).set_basis(&"attack", 100)
		battle.active(1).set_basis(&"defense", 100)
	_turn(weak)
	_turn(strong)
	var weak_lost := weak.active(1).max_hp - weak.active(1).hp
	var strong_lost := strong.active(1).max_hp - strong.active(1).hp
	assert_int(weak_lost).is_greater(0)
	assert_int(strong_lost).is_greater(weak_lost * 2)
	# Two of 10: two blows of 10, not of 20; all together after the move.
	var pair := _battle(
		[_mon([&"beat_up"], &"schoolmon"), _mon([], &"schoolmon")], [_mon([&"splash"])]
	)
	pair.active(0).set_basis(&"attack", 100)
	pair.active(1).set_basis(&"defense", 100)
	_turn(pair)
	assert_int(pair.active(1).max_hp - pair.active(1).hp).is_equal(weak_lost * 2)
	var procedure: WgMoveProcedure = _world.battles.procedure_for(_world.moves.find(&"beat_up"))
	var move := _world.moves.find(&"beat_up")
	assert_int(procedure.power_of(pair, pair.active(0), pair.active(1), move)).is_equal(20)


func test_beat_up_stops_once_its_target_faints_its_effectiveness_said() -> void:
	_world.moves.find(&"beat_up").type = &"fire"
	var battle := _battle(_party([&"beat_up"], 3), [_mon([&"splash"], &"leafmon")])
	battle.active(1).hp = 1
	var events := _play(battle)
	assert_array(World.keys(events)).contains(["wg.battle.super_effective.wild"])
	var count := events.filter(
		func(event: WgBattleEvent) -> bool: return event.key == "wg.battle.hit_times"
	)
	assert_int(int(count[0].values["count"])).is_equal(1)
	assert_bool(count[0].values["plural"]).is_false()


func test_beat_up_on_several_targets_strikes_those_standing_till_none_does() -> void:
	var beat_up := _world.moves.find(&"beat_up")
	beat_up.target = &"adjacent_all_foe"
	beat_up.type = &"fire"
	var battle := _world.battle(
		[_mon([&"beat_up"]), _mon([&"splash"])],
		[_mon([&"splash"], &"leafmon"), _mon([&"splash"], &"leafmon")]
	)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	battle.start()
	var fainting: WgBattler = battle.sides[1][0]
	var standing: WgBattler = battle.sides[1][1]
	fainting.hp = 1
	standing.max_hp = 999
	standing.hp = 999
	# Beat Up last: its blows the turn's last kept.
	for battler: WgBattler in battle.fighting():
		battler.set_basis(&"speed", 500)
	battle.active(0).set_basis(&"speed", 10)
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	assert_int(_hits(events, fainting)).is_equal(1)
	assert_int(_hits(events, standing)).is_equal(2)
	# Said for the one fainting, then at the last blow.
	assert_int(World.keys(events).count("wg.battle.super_effective.wild")).is_equal(2)
	var on_fainting := battle.blows.filter(
		func(blow: Dictionary) -> bool: return blow["target"] == fainting
	)
	assert_int(on_fainting.size()).is_equal(1)


## How many times `events` hurt `foe`.
func _hits(events: Array[WgBattleEvent], foe: WgBattler) -> int:
	var count := 0
	for event in events:
		if event.kind == &"hp" and event.battler == foe:
			count += 1
	return count


func test_beat_up_s_effectiveness_is_said_at_its_last_blow_only() -> void:
	_world.moves.find(&"beat_up").type = &"fire"
	var battle := _battle(_party([&"beat_up"], 3), [_mon([&"splash"], &"leafmon")])
	var foe := battle.active(1)
	foe.max_hp = 999
	foe.hp = 999
	var events := _play(battle)
	var said := World.keys(events)
	assert_int(said.count("wg.battle.super_effective.wild")).is_equal(1)
	var effective := said.find("wg.battle.super_effective.wild")
	assert_int(effective).is_less(said.find("wg.battle.hit_times"))
	var hurt := events.filter(
		func(event: WgBattleEvent) -> bool: return event.kind == &"hp" and event.battler == foe
	)
	assert_int(hurt.size()).is_equal(3)


func test_beat_up_goes_on_past_a_doll_that_fades() -> void:
	var battle := _battle(_party([&"beat_up"], 3), [_mon([&"splash"])])
	var foe := battle.active(1)
	var doll := Substitute.new(battle, foe)
	doll.hp = 1
	foe.add_effect(doll)
	_turn(battle)
	assert_object(foe.effect(&"substitute")).is_null()
	assert_int(foe.hp).is_less(foe.max_hp)


# --- Parting Shot -----------------------------------------------------------------


func test_parting_shot_lowers_then_its_user_leaves() -> void:
	var battle := _battle(_party([&"parting_shot"], 2), [_mon([&"splash"])])
	var foe := battle.active(1)
	_turn(battle)
	assert_int(foe.stages[&"attack"]).is_equal(-1)
	assert_int(foe.stages[&"special_attack"]).is_equal(-1)
	assert_str(_needs(battle)).is_equal("replace")
	# A trainer's draws who comes.
	battle = _battle(_party([&"splash"], 1), _party([&"parting_shot"], 2), &"trainer", false)
	var first: WgBattler = battle.sides[1][0]
	_turn(battle)
	assert_bool(first.on_field()).is_false()
	assert_int(battle.active(0).stages[&"attack"]).is_equal(-1)


func test_parting_shot_s_user_stays_when_no_drop_can_land() -> void:
	var battle := _battle(_party([&"parting_shot"], 2), [_mon([&"splash"])])
	var foe := battle.active(1)
	foe.stages[&"attack"] = -6
	foe.stages[&"special_attack"] = -6
	_turn(battle)
	assert_str(_needs(battle)).is_equal("choice")
	# One that can land is enough.
	battle = _battle(_party([&"parting_shot"], 2), [_mon([&"splash"])])
	battle.active(1).stages[&"attack"] = -6
	_turn(battle)
	assert_str(_needs(battle)).is_equal("replace")
	assert_int(battle.active(1).stages[&"special_attack"]).is_equal(-1)


func test_parting_shot_reads_contrary_at_its_top_or_rising() -> void:
	var contrary := {"ability": &"contrary"}
	var battle := _battle(_party([&"parting_shot"], 2), [_mon([&"splash"], &"plainmon", contrary)])
	var foe := battle.active(1)
	foe.stages[&"attack"] = 6
	foe.stages[&"special_attack"] = 6
	_turn(battle)
	assert_str(_needs(battle)).is_equal("choice")
	battle = _battle(_party([&"parting_shot"], 2), [_mon([&"splash"], &"plainmon", contrary)])
	foe = battle.active(1)
	foe.stages[&"attack"] = -6
	foe.stages[&"special_attack"] = -6
	_turn(battle)
	assert_int(foe.stages[&"attack"]).is_equal(-5)
	assert_str(_needs(battle)).is_equal("replace")


func test_parting_shot_s_user_stays_when_clear_body_or_mist_keeps_its_drops_off() -> void:
	var battle := _battle(
		_party([&"parting_shot"], 2), [_mon([&"splash"], &"plainmon", {"ability": &"clear_body"})]
	)
	_turn(battle)
	assert_int(battle.active(1).stages[&"attack"]).is_equal(0)
	assert_str(_needs(battle)).is_equal("choice")
	# Breaking the mold, they land: it leaves.
	var breaker := [
		_mon([&"parting_shot"], &"plainmon", {"ability": &"mold_breaker"}), _mon([&"splash"])
	]
	battle = _battle(breaker, [_mon([&"splash"], &"plainmon", {"ability": &"clear_body"})])
	_turn(battle)
	assert_int(battle.active(1).stages[&"attack"]).is_equal(-1)
	assert_str(_needs(battle)).is_equal("replace")
	battle = _battle(_party([&"parting_shot"], 2), [_mon([&"splash"])])
	Statuses.add_side_effect(battle, 1, Mist.new(battle, 1))
	_turn(battle)
	assert_str(_needs(battle)).is_equal("choice")


func test_parting_shot_s_user_held_stays_a_ghost_leaves() -> void:
	var battle := _battle(_party([&"parting_shot"], 2), [_mon([&"mean_look"])], &"wild", false)
	_turn(battle)
	assert_int(battle.active(1).stages[&"attack"]).is_equal(-1)
	assert_str(_needs(battle)).is_equal("choice")
	var ghost := [_mon([&"parting_shot"], &"spookmon"), _mon([&"splash"])]
	battle = _battle(ghost, [_mon([&"mean_look"])], &"wild", false)
	_turn(battle)
	assert_str(_needs(battle)).is_equal("replace")


func test_parting_shot_sent_back_lowers_its_user_who_still_leaves() -> void:
	var battle := _battle(
		_party([&"parting_shot"], 2), [_mon([&"splash"], &"plainmon", {"ability": &"magic_bounce"})]
	)
	var own := battle.active(0)
	var foe := battle.active(1)
	_turn(battle)
	assert_int(own.stages[&"attack"]).is_equal(-1)
	assert_int(foe.stages[&"attack"]).is_equal(0)
	assert_str(_needs(battle)).is_equal("replace")
	assert_bool(foe.on_field()).is_true()
