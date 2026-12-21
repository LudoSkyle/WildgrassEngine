extends GdUnitTestSuite

# Rotation battles in the logic (feature 46): the front on the field, two
# at its back; rotating as a free action before the moves, the one brought
# in using the move chosen; what the back keeps and what it is not (the
# bench); a fainted front replaced from the back or the bench; the end.

const World := preload("res://tests/support/battle_world.gd")
const BattleOrder := preload("res://addons/wildgrass/battle/battle_order.gd")
const BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const Held := preload("res://addons/wildgrass/battle/effects/held.gd")
const Poison := preload("res://addons/wildgrass/battle/effects/poison.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _team(species: Array, known: Array = [&"splash"], level := 50) -> Array:
	var made := []
	for id: StringName in species:
		made.append(_world.make(id, known, level))
	return made


## Amy's `foe` against Red's `own`, in rotation, started.
func _rotation(own: Array, foe: Array, seed := 1) -> WgBattle:
	var setup := WgBattleSetup.wild(own, foe)
	setup.kind = &"trainer"
	setup.rotation = true
	setup.player = "Red"
	var amy := WgTrainer.new()
	amy.id = &"amy"
	amy.title = "Ace"
	amy.name = "Amy"
	setup.trainers.assign([amy])
	setup.trainer_bags.append({})
	var battle := _world.battles.create(setup)
	battle.seed_all(seed)
	battle.config.random_min = 100
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


## Plainmon (Splash), Leafmon (Tackle, Splash), Birdmon (Quick Attack)
## against Flamon, Aquamon, Icemon, all of `foe_moves`.
func _started(foe_moves: Array = [&"splash"]) -> WgBattle:
	var own := [
		_world.make(&"plainmon", [&"splash"]),
		_world.make(&"leafmon", [&"tackle", &"splash"]),
		_world.make(&"birdmon", [&"quick_attack"]),
	]
	return _rotation(own, _team([&"flamon", &"aquamon", &"icemon"], foe_moves))


## The move `index` of the one at the back on the `way` side, rotated in.
static func _rotating(way: StringName, index := 0) -> WgBattleChoice:
	var choice := WgBattleChoice.use(index)
	choice.rotate = way
	return choice


static func _species(three: Array[WgBattler]) -> Array[String]:
	var found: Array[String] = []
	for each in three:
		found.append(String(each.pokemon.species) if each != null else "")
	return found


static func _of(events: Array[WgBattleEvent], kind: StringName) -> Array[WgBattleEvent]:
	return events.filter(func(event: WgBattleEvent) -> bool: return event.kind == kind)


func test_the_first_three_come_out_together_the_first_at_the_front_two_at_its_back() -> void:
	var own := _team([&"plainmon", &"leafmon", &"birdmon", &"crowmon"])
	var foe := _team([&"flamon", &"aquamon", &"icemon"])
	var setup := WgBattleSetup.wild(own, foe)
	setup.kind = &"trainer"
	setup.rotation = true
	var amy := WgTrainer.new()
	amy.name = "Amy"
	setup.trainers.assign([amy])
	var battle := _world.battles.create(setup)
	var events := battle.start()
	assert_int(battle.places()).is_equal(1)
	assert_array(_species(battle.ring(0))).is_equal(["plainmon", "leafmon", "birdmon"])
	assert_array(_species(battle.ring(1))).is_equal(["flamon", "aquamon", "icemon"])
	var left: WgBattler = battle.sides[0][1]
	assert_str(left.ring).is_equal("left")
	assert_bool(left.on_field()).is_false()
	assert_bool(left.in_ball()).is_false()
	assert_bool((battle.sides[0][3] as WgBattler).in_ball()).is_true()
	# Only the front comes onto the field; the three in one line each side.
	assert_int(_of(events, &"send_out").size()).is_equal(2)
	var said := World.said(events)
	assert_array(said).contains(["wg.battle.trainer.sent_out.three", "wg.battle.go.three"])
	assert_bool(_world.pokedex.is_seen(&"icemon")).is_true()


func test_with_fewer_than_three_able_the_places_from_the_right_stay_empty() -> void:
	var own := _team([&"plainmon", &"leafmon", &"birdmon"])
	(own[1] as WgPokemon).hp = 0
	var battle := _rotation(own, _team([&"flamon"]))
	assert_array(_species(battle.ring(0))).is_equal(["plainmon", "birdmon", ""])
	assert_array(_species(battle.ring(1))).is_equal(["flamon", "", ""])
	assert_str(battle.sides[0][1].ring).is_empty()


func test_rotating_brings_the_back_one_in_which_uses_its_move_the_same_turn() -> void:
	var battle := _started()
	var foe := battle.active(1)
	battle.choose(_rotating(&"left"))
	var events := battle.play_turn()
	assert_array(_species(battle.ring(0))).is_equal(["leafmon", "birdmon", "plainmon"])
	var said := World.said(events)
	# The left one in: the front went to the right.
	var words := said.find("wg.battle.rotate.right")
	assert_int(words).is_greater_equal(0)
	assert_int(words).is_less(said.find("wg.battle.used"))
	assert_int(foe.hp).is_less(foe.max_hp)
	var message: WgBattleEvent = _of(events, &"message")[words]
	assert_dict(message.values).is_equal({"trainer": "Red"})
	var turned := _of(events, &"rotate")[0]
	assert_str(String(turned.battler.pokemon.species)).is_equal("leafmon")
	assert_str(turned.what).is_equal("left")
	assert_str(String((turned.values["gone"] as WgBattler).pokemon.species)).is_equal("plainmon")
	# Then the right one, Plainmon, back: the front to the left.
	battle.choose(_rotating(&"right"))
	said = World.said(battle.play_turn())
	assert_array(_species(battle.ring(0))).is_equal(["plainmon", "leafmon", "birdmon"])
	assert_array(said).contains(["wg.battle.rotate.left"])


func test_a_rotation_goes_with_the_switches_before_any_move_two_by_speed() -> void:
	var battle := _started()
	var own := battle.active(0)
	var foe := battle.active(1)
	var turning := WgBattleChoice.new()
	turning.kind = &"rotate"
	var rotation := BattleOrder.action(battle, own, turning)
	var quick := BattleOrder.action(battle, foe, WgBattleChoice.use(0))
	quick["priority"] = 5
	assert_bool(BattleOrder.before(rotation, quick)).is_true()
	assert_bool(BattleOrder.before(quick, rotation)).is_false()
	var other := BattleOrder.action(battle, foe, turning)
	other["speed"] = rotation["speed"] + 1
	assert_bool(BattleOrder.before(other, rotation)).is_true()
	var switch := BattleOrder.action(battle, foe, WgBattleChoice.switch_to(0))
	switch["speed"] = rotation["speed"] - 1
	assert_bool(BattleOrder.before(rotation, switch)).is_true()
	# Played: the rotation before a foe's Quick Attack, its user the one in.
	var played := _started([&"quick_attack"])
	played.choose(_rotating(&"right"))
	var events := played.play_turn()
	var said := World.said(events)
	assert_int(said.find("wg.battle.rotate.left")).is_less(said.find("wg.battle.used"))
	var birdmon: WgBattler = played.sides[0][2]
	assert_int(birdmon.hp).is_less(birdmon.max_hp)
	assert_int(played.sides[0][0].hp).is_equal(played.sides[0][0].max_hp)


func test_only_a_front_with_one_standing_that_way_may_rotate_nothing_holds_it_in() -> void:
	var battle := _rotation(
		_team([&"plainmon", &"leafmon", &"birdmon"]), _team([&"flamon", &"aquamon"])
	)
	var own := battle.active(0)
	assert_bool(battle.can_rotate(own, &"left")).is_true()
	assert_bool(battle.can_rotate(own, &"up")).is_false()
	assert_bool(battle.can_rotate(battle.sides[0][1], &"left")).is_false()
	assert_bool(battle.can_rotate(battle.active(1), &"right")).is_false()
	# Held in (Mean Look), it still may.
	own.add_effect(Held.new(battle.active(1)))
	assert_bool(battle.can_rotate(own, &"left")).is_true()
	(battle.sides[0][1] as WgBattler).hp = 0
	assert_bool(battle.can_rotate(own, &"left")).is_false()
	# Refused, it chooses again; nothing is said.
	assert_array(battle.choose(_rotating(&"left"))).is_empty()
	assert_object(battle.needs()["battler"]).is_same(own)
	assert_bool(battle.has_chosen()).is_false()
	# Out of a rotation battle, never.
	var single := _world.battle(_team([&"plainmon", &"leafmon"]), _team([&"flamon"]))
	single.start()
	assert_bool(single.can_rotate(single.active(0), &"left")).is_false()
	assert_array(_species(single.ring(0))).is_equal(["plainmon", "", ""])


func test_a_move_chosen_with_a_rotation_is_the_one_coming_s() -> void:
	var battle := _started()
	var leafmon: WgBattler = battle.sides[0][1]
	leafmon.moves[0].pp = 0
	battle.choose(_rotating(&"left"))
	assert_bool(battle.has_chosen()).is_false()
	leafmon.moves[0].pp = 5
	battle.choose(_rotating(&"left"))
	assert_bool(battle.has_chosen()).is_true()
	battle.play_turn()
	assert_int(leafmon.moves[0].pp).is_equal(4)


func test_rotating_keeps_the_stages_the_status_and_the_effects() -> void:
	var battle := _started()
	var own := battle.active(0)
	own.stages[&"attack"] = 2
	own.status = &"toxic"
	own.status_count = 3
	var held := Held.new(battle.active(1))
	own.add_effect(held)
	battle.choose(_rotating(&"left"))
	battle.play_turn()
	assert_int(own.stages[&"attack"]).is_equal(2)
	assert_str(own.status).is_equal("toxic")
	assert_int(own.status_count).is_equal(3)
	assert_array(own.effects).contains([held])


func test_at_the_back_nothing_counts_down_and_no_status_hurts() -> void:
	var battle := _started()
	var back: WgBattler = battle.sides[0][1]
	var timed := WgBattleEffect.new()
	timed.counter = 3
	back.add_effect(timed)
	back.status = &"poison"
	back.status_effect = Poison.new(battle, back)
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_int(timed.counter).is_equal(3)
	assert_int(back.hp).is_equal(back.max_hp)


func test_the_back_is_not_the_bench_a_switch_takes_one_in_its_ball() -> void:
	var battle := _rotation(
		_team([&"plainmon", &"leafmon", &"birdmon", &"crowmon"]), _team([&"flamon"])
	)
	var own := battle.active(0)
	assert_array(_species(BattleTrainer.bench(battle, own))).is_equal(["crowmon"])
	battle.choose(WgBattleChoice.switch_to(1))
	assert_bool(battle.has_chosen()).is_false()
	battle.choose(WgBattleChoice.switch_to(3))
	battle.play_turn()
	assert_array(_species(battle.ring(0))).is_equal(["crowmon", "leafmon", "birdmon"])
	assert_bool(own.in_ball()).is_true()
	# Never asked to switch: the style is Set.
	battle.setup.offers_switch = true
	assert_bool(BattleTrainer.asks_switch(battle)).is_false()


func test_a_fainted_front_is_replaced_from_the_bench_the_back_staying_there() -> void:
	var battle := _rotation(
		_team([&"plainmon", &"leafmon", &"birdmon", &"crowmon"], [&"splash"], 5),
		_team([&"flamon"], [&"tackle"], 100)
	)
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_bool((battle.sides[0][0] as WgBattler).is_alive()).is_false()
	# At the turn's end, none rotated in: the player chooses from the bench.
	assert_array(_species(battle.ring(0))).is_equal(["plainmon", "leafmon", "birdmon"])
	assert_dict(battle.needs()).is_equal({"kind": &"replace", "position": 0})
	# One at the back may not come: already out.
	assert_array(battle.replace(1)).is_empty()
	var said := World.said(battle.replace(3))
	assert_array(said).contains(["send_out crowmon"])
	assert_array(said).not_contains(["wg.battle.rotate.left", "wg.battle.rotate.right"])
	assert_array(_species(battle.ring(0))).is_equal(["crowmon", "leafmon", "birdmon"])


func test_with_no_bench_the_one_at_the_left_rotates_in_at_the_turn_s_end() -> void:
	var own := _team([&"plainmon", &"leafmon", &"birdmon"], [&"splash"], 5)
	var battle := _rotation(own, _team([&"flamon"], [&"tackle"], 100))
	battle.choose(WgBattleChoice.use(0))
	var said := World.said(battle.play_turn())
	assert_bool((battle.sides[0][0] as WgBattler).is_alive()).is_false()
	assert_array(said).contains(["wg.battle.rotate.right"])
	assert_array(_species(battle.ring(0))).is_equal(["leafmon", "birdmon", ""])
	assert_str(battle.sides[0][0].ring).is_empty()
	assert_dict(battle.needs()).is_equal({"kind": &"choice", "battler": battle.sides[0][1]})
	# The left one gone too: the right one, the front to the left.
	(battle.sides[0][2] as WgBattler).hp = 0
	battle.choose(WgBattleChoice.use(0))
	said = World.said(battle.play_turn())
	assert_bool(battle.is_over()).is_true()
	var two := _rotation(
		_team([&"plainmon", &"leafmon", &"birdmon"], [&"splash"], 5),
		_team([&"flamon"], [&"tackle"], 100)
	)
	(two.sides[0][1] as WgBattler).hp = 0
	two.choose(WgBattleChoice.use(0))
	said = World.said(two.play_turn())
	assert_array(said).contains(["wg.battle.rotate.left"])
	# The fainted ones off the ring.
	assert_array(_species(two.ring(0))).is_equal(["birdmon", "", ""])


func test_a_foe_s_fainted_front_is_replaced_from_its_bench_else_from_its_back() -> void:
	var own := [_world.make(&"plainmon", [&"tackle"], 100)]
	var benched := _rotation(
		own, _team([&"flamon", &"aquamon", &"icemon", &"leafmon"], [&"splash"], 5)
	)
	benched.choose(WgBattleChoice.use(0))
	var said := World.said(benched.play_turn())
	assert_array(said).contains(["send_out leafmon"])
	assert_array(_species(benched.ring(1))).is_equal(["leafmon", "aquamon", "icemon"])
	var battle := _rotation(
		[_world.make(&"plainmon", [&"tackle"], 100)], _team([&"flamon", &"aquamon"], [&"splash"], 5)
	)
	var foe := battle.active(1)
	battle.choose(WgBattleChoice.use(0))
	said = World.said(battle.play_turn())
	assert_bool(foe.is_alive()).is_false()
	assert_array(said).contains(["wg.battle.rotate.right"])
	assert_array(said).not_contains(["send_out aquamon"])
	assert_array(_species(battle.ring(1))).is_equal(["aquamon", "", ""])
	assert_bool(battle.is_over()).is_false()
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_str(battle.result).is_equal("won")


func test_the_one_rotated_in_fought_this_turn_the_back_shares_as_the_bench() -> void:
	var own := [
		_world.make(&"plainmon", [&"splash"], 50),
		_world.make(&"leafmon", [&"tackle"], 60),
		_world.make(&"birdmon", [&"splash"], 50),
	]
	var foe := _team([&"flamon", &"aquamon"], [&"splash"], 5)
	(foe[0] as WgPokemon).form_data().base_experience = 100
	var battle := _rotation(own, foe)
	var before: Array[int] = []
	for pokemon: WgPokemon in own:
		before.append(pokemon.experience)
	battle.choose(_rotating(&"left"))
	battle.play_turn()
	var gained: Array[int] = []
	for index in own.size():
		gained.append((own[index] as WgPokemon).experience - before[index])
	# Both at the front this turn fought: a whole share each.
	assert_int(gained[0]).is_greater(0)
	assert_int(gained[1]).is_equal(gained[0])
	# The one at the back, as the bench: the bench's share (here as big).
	assert_int(gained[2]).is_greater(0)
	assert_int(battle.sides[0][2].last_battle_turn).is_not_equal(battle.turn)
	assert_int(battle.sides[0][1].last_battle_turn).is_equal(battle.turn)


func test_at_the_end_its_trainer_calls_back_its_front_and_its_back_the_player_none() -> void:
	# Lost: Amy's front, then the one at its right; the fainted left one not.
	var battle := _rotation(
		_team([&"plainmon"], [&"splash"], 5),
		_team([&"flamon", &"aquamon", &"icemon"], [&"tackle"], 100)
	)
	(battle.sides[0][0] as WgBattler).hp = 1
	(battle.sides[1][1] as WgBattler).hp = 0
	battle.choose(WgBattleChoice.use(0))
	var said := World.said(battle.play_turn())
	assert_str(battle.result).is_equal("lost")
	var back := said.find("trainer back")
	assert_int(back).is_greater(1)
	assert_array(said.slice(back - 2, back)).override_failure_message(str(said)).is_equal(
		["recall flamon", "recall icemon"]
	)
	var recalls := said.filter(func(text: String) -> bool: return text.begins_with("recall"))
	assert_int(recalls.size()).is_equal(2)
	# Won: the player's three stay out.
	var won := _rotation(
		_team([&"plainmon", &"leafmon", &"birdmon"], [&"tackle"], 100),
		_team([&"flamon"], [&"splash"], 5)
	)
	(won.sides[1][0] as WgBattler).hp = 1
	won.choose(WgBattleChoice.use(0))
	said = World.said(won.play_turn())
	assert_str(won.result).is_equal("won")
	assert_array(said).contains(["trainer back"])
	(
		assert_array(said.filter(func(text: String) -> bool: return text.begins_with("recall")))
		. is_empty()
	)
