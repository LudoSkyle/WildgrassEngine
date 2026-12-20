extends GdUnitTestSuite

# Abilities given, copied or swapped (design 41, batch 22): Entrainment,
# Simple Beam, Worry Seed, Role Play, Skill Swap, Power of Alchemy and
# Receiver; changing an ability and its lists.

const World := preload("res://tests/support/battle_world.gd")
const BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const AbilityChange := preload("res://addons/wildgrass/battle/procedures/ability_change.gd")
const Suppressed := preload("res://addons/wildgrass/battle/effects/ability_suppressed.gd")
const MagicCoatMark := preload("res://addons/wildgrass/battle/effects/magic_coat.gd")
const MoreProcedures := preload("res://addons/wildgrass/battle/more_procedures.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

var _world: World
var _said: Array[WgBattleEvent] = []


func before_test() -> void:
	_world = World.new(self)
	var intimidate := WgAbility.new()
	intimidate.id = &"intimidate"
	intimidate.name = "Intimidate"
	_world.abilities.register(intimidate)
	var status := WgMove.Category.STATUS
	var given := {"flags": [&"protectable", &"reflectable"]}
	for id: StringName in [&"entrainment", &"simple_beam", &"worry_seed"]:
		_world._move(id, &"normal", status, 0, given.merged({"effect": id}))
	var copy := {"accuracy": 0, "flags": [&"bypasses_substitute"]}
	for id: StringName in [&"role_play", &"skill_swap"]:
		_world._move(id, &"psychic", status, 0, copy.merged({"effect": id}))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array, ability := &"") -> WgPokemon:
	return _world.make(&"plainmon", known, 50, {"ability": ability})


## A wild battle started, no critical hit: the player's `own` against
## `foe`, the player's first Pokémon faster unless `faster` is false.
func _battle(own: Array, foe: Array, faster := true) -> WgBattle:
	var battle := _world.battle(own, foe)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	_own(battle).stages[&"speed"] = 6 if faster else -6
	return battle


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


## A turn, the player's first Pokémon using its move in `slot`: the keys
## said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	_said = events
	return World.keys(events)


## The values of the first event said with `key` in the last turn or by
## `battle` since.
func _values(battle: WgBattle, key: String) -> Dictionary:
	for event in _said + battle.events:
		if event.key == key:
			return event.values
	return {}


## The abilities shown by banners in the last turn or by `battle` since,
## each with its holder's side.
func _banners(battle: WgBattle) -> Array[String]:
	var shown: Array[String] = []
	for event in _said + battle.events:
		if event.kind == &"ability":
			shown.append("%d %s" % [event.battler.side, event.what])
	return shown


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


func test_the_batch_s_procedures_are_given_to_the_service() -> void:
	for id: StringName in [&"entrainment", &"simple_beam", &"worry_seed", &"role_play"]:
		var move := WgMove.new()
		move.effect = id
		assert_object(_world.battles.procedure_for(move).get_script()).is_same(AbilityChange)
	var swap := WgMove.new()
	swap.effect = &"skill_swap"
	assert_object(_world.battles.procedure_for(swap).get_script()).is_same(
		MoreProcedures.PROCEDURES[&"skill_swap"]
	)


# --- The lists -----------------------------------------------------------------


func test_the_lists_are_the_reference_s() -> void:
	assert_int(BattleAbilities.UNRECEIVABLE.size()).is_equal(31)
	assert_bool(&"wonder_guard" in BattleAbilities.UNRECEIVABLE).is_true()
	assert_bool(&"trace" in BattleAbilities.UNRECEIVABLE).is_true()
	assert_bool(&"illusion" in BattleAbilities.UNCHANGEABLE).is_false()
	assert_array(BattleAbilities.KEPT_FROM[&"entrainment"]).is_equal([&"truant"])
	assert_array(BattleAbilities.KEPT_FROM[&"simple_beam"]).is_equal([&"simple", &"truant"])
	assert_array(BattleAbilities.KEPT_FROM[&"worry_seed"]).is_equal([&"insomnia", &"truant"])


func test_can_change_tests_the_giver_the_receiver_and_the_move() -> void:
	var battle := _battle([_mon([&"splash"], &"intimidate")], [_mon([&"splash"], &"blaze")])
	var own := _own(battle)
	var foe := _foe(battle)
	assert_bool(BattleAbilities.can_change(foe, own)).is_true()
	assert_bool(BattleAbilities.can_change(foe, null, &"simple_beam")).is_true()
	foe.ability = &"truant"
	assert_bool(BattleAbilities.can_change(foe, own)).is_true()
	assert_bool(BattleAbilities.can_change(foe, own, &"entrainment")).is_false()
	foe.ability = &"multitype"
	assert_bool(BattleAbilities.can_change(foe, null)).is_false()
	foe.ability = &"blaze"
	own.ability = &"wonder_guard"
	assert_bool(BattleAbilities.can_change(foe, own)).is_false()
	own.ability = &""
	assert_bool(BattleAbilities.can_change(foe, own)).is_false()


# --- Entrainment, Simple Beam, Worry Seed --------------------------------------


func test_entrainment_gives_its_user_s_ability_which_comes_in() -> void:
	var battle := _battle([_mon([&"entrainment"], &"intimidate")], [_mon([&"splash"], &"blaze")])
	var said := _turn(battle)
	assert_str(String(_foe(battle).ability)).is_equal("intimidate")
	assert_array(said).contains(["wg.battle.acquired.wild"])
	assert_dict(_values(battle, "wg.battle.acquired.wild")).is_equal(
		{"pokemon": _foe(battle).name(), "ability": "Intimidate"}
	)
	assert_array(_banners(battle)).contains_exactly(["1 blaze", "1 intimidate", "1 intimidate"])
	assert_int(_own(battle).stages[&"attack"]).is_equal(-1)
	assert_str(String(_foe(battle).own_ability)).is_equal("blaze")


func test_entrainment_fails_on_a_target_left_out() -> void:
	for pair: Array in [
		[&"intimidate", &"intimidate"],
		[&"intimidate", &"truant"],
		[&"intimidate", &"multitype"],
		[&"trace", &"blaze"],
		[&"", &"blaze"],
	]:
		var battle := _battle([_mon([&"entrainment"], pair[0])], [_mon([&"splash"], pair[1])])
		assert_array(_turn(battle)).contains(["wg.battle.failed"])
		assert_str(String(_foe(battle).ability)).is_equal(String(pair[1]))
		assert_bool(_own(battle).history[-1]["success"]).is_false()


func test_entrainment_from_a_suppressed_user_fails() -> void:
	var battle := _battle([_mon([&"entrainment"], &"intimidate")], [_mon([&"splash"], &"blaze")])
	_own(battle).add_effect(Suppressed.new())
	assert_array(_turn(battle)).contains(["wg.battle.failed"])


func test_simple_beam_gives_simple_even_from_a_suppressed_user() -> void:
	var battle := _battle([_mon([&"simple_beam"], &"intimidate")], [_mon([&"splash"], &"blaze")])
	_own(battle).add_effect(Suppressed.new())
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.acquired.wild"])
	assert_str(String(_foe(battle).ability)).is_equal("simple")


func test_simple_beam_fails_on_simple_or_truant() -> void:
	for ability: StringName in [&"simple", &"truant"]:
		var battle := _battle([_mon([&"simple_beam"])], [_mon([&"splash"], ability)])
		assert_array(_turn(battle)).contains(["wg.battle.failed"])
		assert_str(String(_foe(battle).ability)).is_equal(String(ability))


func test_worry_seed_gives_insomnia_waking_its_target() -> void:
	var battle := _battle([_mon([&"worry_seed"])], [_mon([&"splash"], &"blaze")])
	var foe := _foe(battle)
	foe.status = &"sleep"
	foe.status_count = 3
	_turn(battle)
	assert_str(String(foe.ability)).is_equal("insomnia")
	assert_str(String(foe.status)).is_empty()


func test_a_suppressed_target_takes_the_ability_underneath_still_suppressed() -> void:
	var battle := _battle([_mon([&"worry_seed"])], [_mon([&"splash"], &"blaze")])
	var foe := _foe(battle)
	foe.add_effect(Suppressed.new())
	foe.status = &"sleep"
	foe.status_count = 3
	_turn(battle)
	assert_str(String(foe.ability)).is_empty()
	assert_array(_banners(battle)).is_empty()
	foe.effect(&"ability_suppressed").kill()
	foe.effects.erase(foe.effect(&"ability_suppressed"))
	assert_str(String(foe.ability)).is_equal("insomnia")
	assert_str(String(foe.status)).is_equal("sleep")


func test_a_move_sent_back_gives_the_ability_the_other_way() -> void:
	var battle := _battle([_mon([&"entrainment"], &"intimidate")], [_mon([&"splash"], &"blaze")])
	_foe(battle).add_effect(MagicCoatMark.new())
	_turn(battle)
	assert_str(String(_own(battle).ability)).is_equal("blaze")
	assert_str(String(_foe(battle).ability)).is_equal("blaze")


func test_a_move_sent_back_tests_its_new_target() -> void:
	var battle := _battle([_mon([&"simple_beam"], &"truant")], [_mon([&"splash"], &"blaze")])
	_foe(battle).add_effect(MagicCoatMark.new())
	_turn(battle)
	assert_str(String(_own(battle).ability)).is_equal("truant")
	assert_str(String(_foe(battle).ability)).is_equal("blaze")


# --- Role Play, Skill Swap -----------------------------------------------------


func test_role_play_copies_its_target_s_ability() -> void:
	var battle := _battle([_mon([&"role_play"], &"blaze")], [_mon([&"splash"], &"intimidate")])
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.acquired"])
	assert_str(String(_own(battle).ability)).is_equal("intimidate")
	assert_int(_foe(battle).stages[&"attack"]).is_equal(-1)


func test_role_play_fails_on_an_ability_left_out() -> void:
	for pair: Array in [[&"blaze", &"wonder_guard"], [&"multitype", &"blaze"]]:
		var battle := _battle([_mon([&"role_play"], pair[0])], [_mon([&"splash"], pair[1])])
		assert_array(_turn(battle)).contains(["wg.battle.failed"])
		assert_str(String(_own(battle).ability)).is_equal(String(pair[0]))


func test_skill_swap_swaps_then_each_comes_in_the_user_first() -> void:
	var battle := _battle(
		[_mon([&"skill_swap"], &"intimidate")], [_mon([&"splash"], &"clear_body")]
	)
	var said := _turn(battle)
	assert_str(String(_own(battle).ability)).is_equal("clear_body")
	assert_str(String(_foe(battle).ability)).is_equal("intimidate")
	assert_array(said).contains(["wg.battle.swapped_abilities", "wg.battle.stats_not_lowered"])
	assert_int(_own(battle).stages[&"attack"]).is_equal(0)
	assert_array(_banners(battle).slice(0, 4)).is_equal(
		["0 intimidate", "1 clear_body", "0 clear_body", "1 intimidate"]
	)
	var both := _battle([_mon([&"skill_swap"], &"intimidate")], [_mon([&"splash"], &"drizzle")])
	both.weather = null
	_turn(both)
	assert_array(_banners(both).slice(4, 6)).is_equal(["0 drizzle", "1 intimidate"])


func test_skill_swap_fails_on_an_ability_left_out_on_either_side() -> void:
	for pair: Array in [
		[&"blaze", &"blaze"], [&"wonder_guard", &"blaze"], [&"blaze", &"wonder_guard"]
	]:
		var battle := _battle([_mon([&"skill_swap"], pair[0])], [_mon([&"splash"], pair[1])])
		assert_array(_turn(battle)).contains(["wg.battle.failed"])
	var suppressed := _battle([_mon([&"skill_swap"], &"blaze")], [_mon([&"splash"], &"torrent")])
	_foe(suppressed).add_effect(Suppressed.new())
	assert_array(_turn(suppressed)).contains(["wg.battle.failed"])


func test_no_move_changes_its_user_s_own_ability() -> void:
	var battle := _battle([_mon([&"splash"], &"intimidate")], [_mon([&"splash"])])
	var own := _own(battle)
	for id: StringName in [&"entrainment", &"role_play", &"skill_swap", &"simple_beam"]:
		assert_bool(AbilityChange.works(own, own, _move(id))).is_false()


# --- The change ----------------------------------------------------------------


func test_an_ability_given_back_as_its_own_does_not_come_in_again() -> void:
	var battle := _battle([_mon([&"splash"], &"blaze")], [_mon([&"splash"], &"intimidate")])
	var foe := _foe(battle)
	_own(battle).reset_stages()
	foe.ability = &"simple"
	BattleAbilities.give_ability(battle, foe, &"intimidate", "wg.battle.acquired", {})
	assert_int(_own(battle).stages[&"attack"]).is_equal(0)
	assert_str(String(foe.ability)).is_equal("intimidate")


func test_swapped_back_its_own_does_not_come_in_again() -> void:
	var battle := _battle([_mon([&"splash"], &"intimidate")], [_mon([&"splash"], &"simple")])
	var own := _own(battle)
	var foe := _foe(battle)
	foe.reset_stages()
	BattleAbilities.swap_abilities(battle, own, foe)
	assert_int(own.stages[&"attack"]).is_equal(-2)
	BattleAbilities.swap_abilities(battle, own, foe)
	assert_int(foe.stages[&"attack"]).is_equal(0)
	assert_str(String(own.ability)).is_equal("intimidate")


func test_a_weather_lock_given_or_taken_is_told() -> void:
	var battle := _battle([_mon([&"splash"], &"blaze")], [_mon([&"splash"], &"torrent")])
	battle.weather = Weather.new(&"rain", -1)
	BattleField.tell_weather(battle)
	BattleAbilities.give_ability(battle, _foe(battle), &"air_lock", "wg.battle.acquired", {})
	assert_str(String(battle.weather_told)).is_empty()
	BattleAbilities.give_ability(battle, _foe(battle), &"blaze", "wg.battle.acquired", {})
	assert_str(String(battle.weather_told)).is_equal("rain")


# --- Power of Alchemy, Receiver ------------------------------------------------


## A double battle: the player's holder of `ability` beside a partner of
## `partner_ability`, 1 HP and poisoned, against two foes.
func _alchemy(ability: StringName, partner_ability: StringName) -> WgBattle:
	var battle := _world.battle(
		[_mon([&"splash"], ability), _mon([&"splash"], partner_ability)],
		[_mon([&"splash"]), _mon([&"splash"])]
	)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	battle.start()
	(battle.sides[0][0] as WgBattler).pokemon.nickname = "Heir"
	var partner: WgBattler = battle.sides[0][1]
	partner.hp = 1
	BattleStatuses.give_status(battle, partner, &"poison")
	return battle


## A turn of a double battle, both of the player's using their first move:
## the keys said.
func _double_turn(battle: WgBattle) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	_said = events
	return World.keys(events)


func test_receiver_takes_a_fainted_ally_s_ability() -> void:
	for ability: StringName in [&"receiver", &"power_of_alchemy"]:
		var battle := _alchemy(ability, &"intimidate")
		var said := _double_turn(battle)
		var own := _own(battle)
		assert_str(String(own.ability)).is_equal("intimidate")
		assert_array(said).contains(["wg.battle.taken_over"])
		assert_dict(_values(battle, "wg.battle.taken_over")).is_equal(
			{"pokemon": own.name(), "ability": "Intimidate"}
		)
		assert_int(said.find("wg.battle.taken_over")).is_less(said.find("wg.battle.fainted"))


func test_receiver_takes_no_ability_left_out_nor_a_suppressed_one() -> void:
	var guarded := _alchemy(&"receiver", &"wonder_guard")
	_double_turn(guarded)
	assert_str(String(_own(guarded).ability)).is_equal("receiver")
	var suppressed := _alchemy(&"receiver", &"intimidate")
	(suppressed.sides[0][1] as WgBattler).add_effect(Suppressed.new())
	_double_turn(suppressed)
	assert_str(String(_own(suppressed).ability)).is_equal("receiver")


func test_receiver_takes_nothing_from_a_foe_itself_or_once_the_battle_is_won() -> void:
	var battle := _alchemy(&"receiver", &"intimidate")
	var own := _own(battle)
	var heir := BattleField.ability_of(battle, own)
	var foe := _foe(battle)
	foe.ability = &"blaze"
	heir.on_battler_fainted(battle, foe)
	heir.on_battler_fainted(battle, own)
	assert_str(String(own.ability)).is_equal("receiver")
	for other: WgBattler in battle.sides[1]:
		other.hp = 0
	heir.on_battler_fainted(battle, battle.sides[0][1])
	assert_str(String(own.ability)).is_equal("receiver")
	assert_bool(battle.goes_on()).is_false()
	for other: WgBattler in battle.sides[1]:
		other.hp = 1
	assert_bool(battle.goes_on()).is_true()
	for other: WgBattler in battle.sides[0]:
		other.hp = 0
	assert_bool(battle.goes_on()).is_false()
