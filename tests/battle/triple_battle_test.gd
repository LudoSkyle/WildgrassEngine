extends GdUnitTestSuite

# A triple battle in the logic (feature 33): three of each side, the places
# next to each other the only ones a move on an adjacent one reaches, a
# fallen target's next, the multi-place moves, a trainer's three, the
# places of a trainer beside the player.

const World := preload("res://tests/support/battle_world.gd")
const CenterOfAttention := preload("res://addons/wildgrass/battle/effects/center_of_attention.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Wall := preload("res://addons/wildgrass/battle/effects/wall.gd")
const BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const BattleShift := preload("res://addons/wildgrass/battle/battle_shift.gd")
const BattleMega := preload("res://addons/wildgrass/battle/battle_mega.gd")
const HelpingHand := preload("res://addons/wildgrass/battle/effects/helping_hand.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_move(&"pound", &"adjacent_pokemon")
	_move(&"jab", &"adjacent_foe")
	_move(&"aim", &"any_other_pokemon")
	_move(&"blast", &"all_foe")
	_move(&"surf", &"adjacent_all_pokemon")
	_move(&"quake", &"all_pokemon")
	_move(&"swarm", &"random_foe")
	_move(&"cheer", &"adjacent_ally", WgMove.Category.STATUS)
	_move(&"guard", &"user_or_adjacent_ally", WgMove.Category.STATUS)
	_move(&"helping_hand", &"adjacent_ally", WgMove.Category.STATUS, &"helping_hand")


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _move(
	id: StringName, target: StringName, category := WgMove.Category.PHYSICAL, effect := &""
) -> void:
	var move := WgMove.new()
	move.id = id
	move.name = String(id).capitalize()
	move.type = &"normal"
	move.category = category
	move.power = 0 if category == WgMove.Category.STATUS else 40
	move.accuracy = 0
	move.pp = 10
	move.target = target
	move.effect = effect
	_world.moves.register(move)


func _team(species: Array, known: Array = [&"tackle"], level := 50) -> Array:
	var made := []
	for id: StringName in species:
		made.append(_world.make(id, known, level))
	return made


## A wild triple: `own` against `foe`.
func _triple(own: Array, foe: Array, seed := 1) -> WgBattle:
	var battle := _world.battle(own, foe, seed)
	battle.setup.triple = true
	battle.config.critical_rates.assign([0])
	return battle


## Plainmon, Leafmon, Birdmon against Flamon, Aquamon, Icemon, started.
func _started() -> WgBattle:
	var battle := _triple(
		_team([&"plainmon", &"leafmon", &"birdmon"]), _team([&"flamon", &"aquamon", &"icemon"])
	)
	battle.start()
	return battle


## The species `move` of the player's at `place` reaches, aimed at
## `position` of `side`.
static func _reached(
	battle: WgBattle, move: WgMove, place: int, side := 1, position := 0
) -> Array[String]:
	var found: Array[String] = []
	for target in battle._targets(battle.active(0, place), move, side, position):
		found.append(String(target.pokemon.species))
	return found


static func _species(battlers: Array[WgBattler]) -> Array[String]:
	var found: Array[String] = []
	for battler in battlers:
		found.append(String(battler.pokemon.species))
	return found


func test_three_of_each_side_come_each_side_in_one_line() -> void:
	var battle := _triple(
		_team([&"plainmon", &"leafmon", &"birdmon", &"mudmon"]),
		_team([&"flamon", &"aquamon", &"icemon"])
	)
	var events := battle.start()
	assert_int(battle.places()).is_equal(3)
	(
		assert_array(World.said(events))
		. is_equal(
			[
				"send_out flamon",
				"send_out aquamon",
				"send_out icemon",
				"wg.wild.appeared.three",
				"send_out plainmon",
				"send_out leafmon",
				"send_out birdmon",
				"wg.battle.go.three",
			]
		)
	)
	assert_dict(events[3].values).is_equal(
		{"name": "Flamon", "other": "Aquamon", "third": "Icemon"}
	)
	assert_dict(events[7].values).is_equal(
		{"pokemon": "Plainmon", "other": "Leafmon", "third": "Birdmon"}
	)
	assert_int(battle.active(0, 2).position).is_equal(2)
	assert_object(battle.active(0, 2).pokemon.species).is_equal(&"birdmon")


func test_a_move_on_one_next_to_it_is_offered_the_places_next_to_its_user() -> void:
	var battle := _started()
	var expected := {
		&"pound":
		[
			["flamon", "aquamon", "leafmon"],
			["flamon", "aquamon", "icemon", "plainmon", "birdmon"],
			["aquamon", "icemon", "leafmon"]
		],
		&"jab": [["flamon", "aquamon"], ["flamon", "aquamon", "icemon"], ["aquamon", "icemon"]],
		&"aim":
		[
			["flamon", "aquamon", "icemon", "leafmon", "birdmon"],
			["flamon", "aquamon", "icemon", "plainmon", "birdmon"],
			["flamon", "aquamon", "icemon", "plainmon", "leafmon"]
		],
		# As the reference: every ally, not only those next to it.
		&"cheer": [["leafmon", "birdmon"], ["plainmon", "birdmon"], ["plainmon", "leafmon"]],
		&"guard":
		[["plainmon", "leafmon"], ["leafmon", "plainmon", "birdmon"], ["birdmon", "leafmon"]],
	}
	for id: StringName in expected:
		for place in 3:
			var offered := battle.choosable_targets(battle.active(0, place), _world.moves.find(id))
			assert_array(_species(offered)).is_equal(expected[id][place])


func test_a_move_on_several_reaches_those_next_to_its_user_or_all() -> void:
	var battle := _started()
	var surf := _world.moves.find(&"surf")
	assert_array(_reached(battle, surf, 0)).contains_exactly(["flamon", "aquamon", "leafmon"])
	assert_array(_reached(battle, surf, 2)).contains_exactly(["aquamon", "icemon", "leafmon"])
	assert_array(_reached(battle, surf, 1)).contains_exactly(
		["flamon", "aquamon", "icemon", "plainmon", "birdmon"]
	)
	var wave := _world.moves.find(&"wave")
	assert_array(_reached(battle, wave, 2)).contains_exactly(["aquamon", "icemon"])
	var blast := _world.moves.find(&"blast")
	assert_array(_reached(battle, blast, 0)).contains_exactly(["flamon", "aquamon", "icemon"])
	var quake := _world.moves.find(&"quake")
	assert_array(_reached(battle, quake, 0)).contains_exactly(
		["flamon", "aquamon", "icemon", "leafmon", "birdmon", "plainmon"]
	)
	var heal_bell := _world.moves.find(&"heal_bell")
	assert_array(_reached(battle, heal_bell, 2)).contains_exactly(
		["birdmon", "plainmon", "leafmon"]
	)
	# A random foe is drawn among all three.
	var drawn := {}
	for seed in 30:
		battle.random.seed = seed
		drawn[_reached(battle, _world.moves.find(&"swarm"), 0)[0]] = true
	assert_array(drawn.keys()).contains_exactly_in_any_order(["flamon", "aquamon", "icemon"])


func test_a_fallen_target_gives_way_to_the_one_next_to_its_place_then_any_in_reach() -> void:
	var battle := _started()
	var jab := _world.moves.find(&"jab")
	var aim := _world.moves.find(&"aim")
	assert_array(_reached(battle, jab, 1, 1, 2)).is_equal(["icemon"])
	battle.active(1, 2).hp = 0
	# The far end fallen: the place next to it, not the first.
	assert_array(_reached(battle, jab, 1, 1, 2)).is_equal(["aquamon"])
	battle.active(1, 2).hp = battle.active(1, 2).max_hp
	battle.active(1, 1).hp = 0
	# The middle fallen, its lower place first, whatever the party's order.
	assert_array(_reached(battle, jab, 1, 1, 1)).is_equal(["flamon"])
	var flamon := battle.active(1, 0)
	var icemon := battle.active(1, 2)
	flamon.position = 2
	icemon.position = 0
	assert_array(_reached(battle, jab, 1, 1, 1)).is_equal(["icemon"])
	flamon.position = 0
	icemon.position = 2
	battle.active(1, 0).hp = 0
	assert_array(_reached(battle, jab, 1, 1, 0)).is_equal(["icemon"])
	# From an end, the far end is out of reach: none.
	assert_array(_reached(battle, jab, 0, 1, 0)).is_empty()
	assert_array(_reached(battle, aim, 0, 1, 0)).is_equal(["icemon"])
	# An ally aimed at, fallen: the other, never a foe.
	battle.active(0, 1).hp = 0
	assert_array(_reached(battle, aim, 0, 0, 1)).is_equal(["birdmon"])
	assert_array(_reached(battle, _world.moves.find(&"cheer"), 0, 1, 2)).is_equal(["birdmon"])
	battle.active(0, 2).hp = 0
	assert_array(_reached(battle, aim, 0, 0, 1)).is_empty()


func test_the_center_of_attention_draws_only_the_moves_of_those_next_to_it() -> void:
	var battle := _started()
	battle.active(1, 2).add_effect(CenterOfAttention.new(_world.moves.find(&"follow_me")))
	var jab := _world.moves.find(&"jab")
	assert_array(_reached(battle, jab, 1, 1, 0)).is_equal(["icemon"])
	assert_array(_reached(battle, jab, 2, 1, 1)).is_equal(["icemon"])
	assert_array(_reached(battle, jab, 0, 1, 0)).is_equal(["flamon"])


func test_follow_me_and_helping_hand_work_in_a_triple_follow_me_once_beside() -> void:
	var battle := _triple(
		_team([&"plainmon", &"leafmon", &"birdmon"], [&"follow_me", &"helping_hand"]),
		_team([&"flamon", &"aquamon", &"icemon"], [&"splash"])
	)
	battle.start()
	var follow_me := _world.moves.find(&"follow_me")
	var ends: Array[WgBattler] = [battle.active(0, 0), battle.active(0, 2)]
	for each in ends:
		each.attack_order = 0
	battle.active(0, 1).attack_order = 1
	battle.active(1, 0).attack_order = 2
	battle.use_move(ends[0], follow_me, -1, 0, 0)
	assert_object(ends[0].effect(&"center_of_attention")).is_not_null()
	# The far end is not next to it: Follow Me works for it too.
	battle.use_move(ends[1], follow_me, -1, 0, 2)
	assert_object(ends[1].effect(&"center_of_attention")).is_not_null()
	# Next to both, the middle's fails.
	battle.use_move(battle.active(0, 1), follow_me, -1, 0, 1)
	assert_object(battle.active(0, 1).effect(&"center_of_attention")).is_null()
	battle.use_move(ends[0], _world.moves.find(&"helping_hand"), -1, 0, 2)
	# The far end helped: Helping Hand reaches every ally, as the reference.
	assert_object(ends[1].effect(HelpingHand.MARK)).is_not_null()


func test_reflect_in_a_triple_by_the_double_s_factor_aurora_veil_by_the_single_s() -> void:
	var battle := _started()
	var own := battle.active(0, 0)
	var foe := battle.active(1, 0)
	var tackle := _world.moves.find(&"tackle")
	var on_own := BattleFormulas.damage(battle, foe, own, tackle, false)
	var on_foe := BattleFormulas.damage(battle, own, foe, tackle, false)
	battle.config.wall_factor = 1.0
	battle.config.double_wall_factor = 0.5
	BattleStatuses.add_side_effect(battle, 0, Wall.new(battle, &"reflect", 0, 5))
	BattleStatuses.add_side_effect(battle, 1, Wall.new(battle, &"aurora_veil", 1, 5))
	assert_int(BattleFormulas.damage(battle, foe, own, tackle, false)).is_less(on_own)
	assert_int(BattleFormulas.damage(battle, own, foe, tackle, false)).is_equal(on_foe)


func test_a_foe_at_an_end_aims_only_at_the_places_next_to_it() -> void:
	var aimed := {}
	for seed in 30:
		var battle := _triple(
			_team([&"plainmon", &"leafmon", &"birdmon"], [&"splash"]),
			_team([&"flamon", &"aquamon", &"icemon"], [&"jab"], 5),
			seed
		)
		battle.start()
		for place in 3:
			battle.choose(WgBattleChoice.use(0))
		battle.play_turn()
		for own: WgBattler in battle.sides[0]:
			if own.hp < own.max_hp:
				aimed[own.pokemon.species] = true
	assert_array(aimed.keys()).contains_exactly_in_any_order([&"plainmon", &"leafmon", &"birdmon"])
	# Weighing a move, the AI at an end weighs it on a place it reaches.
	var started := _started()
	var far := started.active(1, 2)
	var weighed := BattleAi.aim(started, _world.moves.find(&"jab"), far)
	assert_int(weighed.position).is_equal(1)
	# Icemon, at the foe's far end, never reaches the player's first place.
	for seed in 30:
		var battle := _triple(
			_team([&"plainmon", &"leafmon", &"birdmon"], [&"splash"]),
			_team([&"icemon"], [&"jab"], 5),
			seed
		)
		battle.start()
		var icemon := battle.active(1, 0)
		icemon.position = 2
		for place in 3:
			battle.choose(WgBattleChoice.use(0))
		battle.play_turn()
		assert_int(battle.active(0, 0).hp).is_equal(battle.active(0, 0).max_hp)


func test_a_trainer_sends_three_in_one_line_and_wins_three_places_money() -> void:
	var trainer := WgTrainer.new()
	trainer.title = "Triplets"
	trainer.name = "Mia"
	trainer.money = 10
	var battle := _triple(
		_team([&"plainmon", &"leafmon", &"birdmon"], [&"splash"]),
		_team([&"flamon", &"aquamon", &"icemon"], [&"splash"], 5)
	)
	battle.setup.kind = &"trainer"
	battle.setup.trainers.assign([trainer])
	var events := battle.start()
	var said := World.keys(events)
	assert_bool("wg.battle.trainer.sent_out.three" in said).is_true()
	for event in events:
		if event.key == "wg.battle.trainer.sent_out.three":
			assert_dict(event.values).is_equal(
				{
					"title": "Triplets",
					"name": "Mia",
					"pokemon": "Flamon",
					"other": "Aquamon",
					"third": "Icemon"
				}
			)
	assert_int(BattleTrainer.prize(battle)).is_equal(10 * 5 * 3)


func test_two_allies_each_its_own_place_its_bag_its_mega() -> void:
	var lou := WgTrainer.new()
	lou.name = "Lou"
	var kim := WgTrainer.new()
	kim.name = "Kim"
	var own := _team([&"plainmon"])
	var setup := WgBattleSetup.wild(
		own + _team([&"aquamon"]) + _team([&"icemon"]), _team([&"flamon", &"mudmon", &"birdmon"])
	)
	setup.triple = true
	setup.allies.assign([lou, kim])
	setup.ally_bags.assign([{&"potion": 1}, {&"x_attack": 2}])
	setup.trainer_indexes[0].assign([0, 1, 2])
	var battle := _world.battles.create(setup)
	battle.start()
	var seen := []
	for place in 3:
		var battler := battle.active(0, place)
		var trainer := BattleTrainer.trainer_of(battle, battler)
		seen.append(
			[
				String(battler.pokemon.species),
				trainer.name if trainer != null else "",
				BattleTrainer.bag_of(battle, battler),
				BattleMega.trainer_key(battler)
			]
		)
	(
		assert_array(seen)
		. is_equal(
			[
				["plainmon", "", {}, &"player"],
				["aquamon", "Lou", {&"potion": 1}, &"ally"],
				["icemon", "Kim", {&"x_attack": 2}, &"ally2"],
			]
		)
	)


func test_an_ally_s_pokemon_shifted_to_an_end_fallen_its_own_next_comes() -> void:
	var ally := WgTrainer.new()
	ally.name = "Lou"
	var own := _team([&"plainmon", &"leafmon"])
	var beside := _team([&"aquamon", &"icemon"])
	var setup := WgBattleSetup.wild(own + beside, _team([&"flamon", &"mudmon", &"birdmon"]))
	setup.triple = true
	setup.allies.assign([ally])
	setup.trainer_indexes[0].assign([0, 0, 1, 1])
	var battle := _world.battles.create(setup)
	battle.start()
	var plainmon := battle.active(0, 0)
	BattleShift.shift(battle, plainmon)
	var aquamon := battle.active(0, 0)
	assert_str(String(aquamon.pokemon.species)).is_equal("aquamon")
	aquamon.hp = 0
	battle._end_turn()
	# At the end the player's stood at: the ally's next, not the player's.
	assert_str(String(battle.active(0, 0).pokemon.species)).is_equal("icemon")
	assert_object(battle.active(0, 1)).is_same(plainmon)


func test_beside_an_ally_the_places_are_dealt_in_turn_its_own_in_the_middle() -> void:
	var ally := WgTrainer.new()
	ally.title = "Ace"
	ally.name = "Lou"
	var own := _team([&"plainmon", &"leafmon"])
	var beside := _team([&"aquamon", &"icemon"])
	var setup := WgBattleSetup.wild(own + beside, _team([&"flamon", &"mudmon", &"birdmon"]))
	setup.triple = true
	setup.allies.assign([ally])
	setup.player = "Red"
	setup.trainer_indexes[0].assign([0, 0, 1, 1])
	var battle := _world.battles.create(setup)
	battle.start()
	var placed: Array[String] = []
	for place in 3:
		placed.append(String(battle.active(0, place).pokemon.species))
	assert_array(placed).is_equal(["plainmon", "aquamon", "leafmon"])
	(
		assert_array(
			[0, 1, 2].map(func(place: int) -> int: return BattleTrainer.owner_of(battle, 0, place))
		)
		. is_equal([0, 1, 0])
	)
	# Two trainers on the foe's side, the first has two places.
	var two := WgBattleSetup.wild(own, _team([&"flamon", &"mudmon", &"birdmon"]))
	two.triple = true
	two.trainer_indexes[1].assign([0, 0, 1])
	var foes := _world.battles.create(two)
	(
		assert_array(
			[0, 1, 2].map(func(place: int) -> int: return BattleTrainer.owner_of(foes, 1, place))
		)
		. is_equal([0, 1, 0])
	)
