extends GdUnitTestSuite

# Design 41, batch 40: answers to a blow (Berserk, Justified, Color Change,
# Stench, Mummy).

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _knowing(ability: StringName, known: Array, level := 50, species := &"plainmon") -> WgPokemon:
	return _world.make(species, known, level, {"ability": ability})


## A wild battle started, with no critical hit.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


## The events of a turn where the player uses its move of `slot`.
func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return events


## The messages' keys and the banners ("ability mummy").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.what)
	return found


func _ability(battle: WgBattle, battler: WgBattler) -> WgAbilityEffect:
	return BattleField.ability_of(battle, battler)


## Sets `battle`'s draws so its next `randf()` is under 0.1 or not.
static func _drawf(battle: WgBattle, under: bool) -> void:
	for seed in 1000:
		var probe := RandomNumberGenerator.new()
		probe.seed = seed
		if (probe.randf() < 0.1) == under:
			battle.random.seed = seed
			return


## A Berserk foe of level 100, its HP at `hp` (-1: half and one), hit by
## a level 5 user's `move`; its Sp. Atk stage after.
func _berserk_after(move: StringName, hp := -1, ability := &"") -> int:
	var battle := _battle([_knowing(ability, [move], 5)], [_knowing(&"berserk", [&"splash"], 100)])
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = foe.max_hp / 2 + 1 if hp < 0 else hp
	_turn(battle)
	assert_bool(foe.is_alive()).is_true()
	return foe.stages.get(&"special_attack", 0)


func test_berserk_raises_sp_atk_when_a_move_brings_it_to_half() -> void:
	var battle := _battle(
		[_knowing(&"", [&"scratch"], 5)], [_knowing(&"berserk", [&"splash"], 100)]
	)
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = foe.max_hp / 2 + 1
	var told := _told(_turn(battle))
	assert_int(foe.hp * 2).is_less_equal(foe.max_hp)
	assert_int(foe.stages.get(&"special_attack", 0)).is_equal(1)
	assert_bool(told.has("ability berserk")).is_true()


func test_berserk_stays_unsaid_already_at_half_or_under_sheer_force() -> void:
	var battle := _battle(
		[_knowing(&"", [&"scratch"], 5)], [_knowing(&"berserk", [&"splash"], 100)]
	)
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = foe.max_hp / 2
	assert_bool(_told(_turn(battle)).has("ability berserk")).is_false()
	assert_int(foe.stages.get(&"special_attack", 0)).is_equal(0)
	assert_int(_berserk_after(&"bite", -1, &"sheer_force")).is_equal(0)
	assert_int(_berserk_after(&"bite")).is_equal(1)


func test_berserk_reads_the_hp_before_a_multi_hit_move_at_its_last_blow() -> void:
	assert_int(_berserk_after(&"double_kick")).is_equal(1)
	var battle := _battle(
		[_knowing(&"", [&"double_kick"], 5)], [_knowing(&"berserk", [&"splash"], 100)]
	)
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = foe.max_hp / 2 + 1
	var told := _told(_turn(battle))
	assert_int(told.count("ability berserk")).is_equal(1)


func test_berserk_stays_unsaid_when_its_sp_atk_cannot_rise() -> void:
	var battle := _battle(
		[_knowing(&"", [&"scratch"], 5)], [_knowing(&"berserk", [&"splash"], 100)]
	)
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = foe.max_hp / 2 + 1
	foe.stages[&"special_attack"] = 6
	assert_bool(_told(_turn(battle)).has("ability berserk")).is_false()


func test_berserk_answers_a_last_blow_only() -> void:
	var battle := _battle([_knowing(&"", [&"scratch"])], [_knowing(&"berserk", [&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var ability := _ability(battle, foe)
	var scratch := battle.moves.find(&"scratch")
	foe.hp = foe.max_hp / 2
	battle.blows = [{"target": foe, "last": false}]
	ability.on_post_damage(battle, foe, 10, own, scratch)
	assert_int(foe.stages.get(&"special_attack", 0)).is_equal(0)
	battle.blows.append({"target": foe, "last": true})
	ability.on_post_damage(battle, foe, 1, own, scratch)
	assert_int(foe.stages.get(&"special_attack", 0)).is_equal(1)
	# Still above half: nothing.
	foe.hp = foe.max_hp / 2 + 1
	ability.on_post_damage(battle, foe, 10, own, scratch)
	assert_int(foe.stages.get(&"special_attack", 0)).is_equal(1)
	# Its own blow, or another's on another: nothing.
	battle.blows = [{"target": foe, "last": true}]
	ability.on_post_damage(battle, foe, 10, foe, scratch)
	ability.on_post_damage(battle, own, 10, own, scratch)
	assert_int(foe.stages.get(&"special_attack", 0)).is_equal(1)


func test_berserk_reads_the_hp_before_the_first_blow_past_a_doll() -> void:
	var battle := _battle([_knowing(&"", [&"scratch"])], [_knowing(&"berserk", [&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = foe.max_hp / 2
	battle.blows = [
		{"target": foe, "substitute": 5}, {"target": foe, "kept_off": true}, {"target": foe}
	]
	_ability(battle, foe).on_post_damage(battle, foe, 10, own, battle.moves.find(&"scratch"))
	assert_int(foe.stages.get(&"special_attack", 0)).is_equal(1)


func test_justified_raises_attack_when_a_dark_move_hits_it() -> void:
	var battle := _battle(
		[_knowing(&"", [&"crunch", &"scratch"], 5)], [_knowing(&"justified", [&"splash"], 100)]
	)
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	assert_bool(told.has("ability justified")).is_true()
	assert_int(foe.stages.get(&"attack", 0)).is_equal(1)
	assert_bool(_told(_turn(battle, 1)).has("ability justified")).is_false()
	assert_int(foe.stages.get(&"attack", 0)).is_equal(1)
	foe.stages[&"attack"] = 6
	assert_bool(_told(_turn(battle)).has("ability justified")).is_false()


func test_justified_answers_another_s_move_on_it_only() -> void:
	var battle := _battle([_knowing(&"", [&"crunch"])], [_knowing(&"justified", [&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var ability := _ability(battle, foe)
	var crunch := battle.moves.find(&"crunch")
	ability.on_post_damage(battle, foe, 1, foe, crunch)
	ability.on_post_damage(battle, own, 1, own, crunch)
	ability.on_post_damage(battle, foe, 1, null, crunch)
	ability.on_post_damage(battle, foe, 1, own, null)
	assert_int(foe.stages.get(&"attack", 0)).is_equal(0)


func test_color_change_takes_the_type_of_a_move_hitting_it() -> void:
	var battle := _battle(
		[_knowing(&"", [&"water_gun"], 5)], [_knowing(&"color_change", [&"splash"], 100)]
	)
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	var at := told.find("ability color_change")
	assert_int(at).is_greater_equal(0)
	assert_str(told[at + 1]).is_equal("wg.battle.type_changed.wild")
	assert_array(foe.types).is_equal([&"water"])
	# Of its type already: nothing.
	assert_bool(_told(_turn(battle)).has("ability color_change")).is_false()


func test_color_change_stays_unsaid_for_a_status_move_or_under_sheer_force() -> void:
	var battle := _battle(
		[_knowing(&"", [&"sand_attack"], 5)],
		[_knowing(&"color_change", [&"splash"], 100, &"aquamon")]
	)
	var foe: WgBattler = battle.sides[1][0]
	assert_bool(_told(_turn(battle)).has("ability color_change")).is_false()
	assert_array(foe.types).is_equal([&"water"])
	battle = _battle(
		[_knowing(&"sheer_force", [&"bite"], 5)],
		[_knowing(&"color_change", [&"splash"], 100, &"aquamon")]
	)
	foe = battle.sides[1][0]
	assert_bool(_told(_turn(battle)).has("ability color_change")).is_false()
	assert_array(foe.types).is_equal([&"water"])


func test_color_change_answers_another_s_last_blow_only() -> void:
	var battle := _battle([_knowing(&"", [&"water_gun"])], [_knowing(&"color_change", [&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var ability := _ability(battle, foe)
	var water_gun := battle.moves.find(&"water_gun")
	battle.blows = [{"target": foe, "last": false}]
	ability.on_post_damage(battle, foe, 1, own, water_gun)
	battle.blows = [{"target": foe, "last": true}]
	ability.on_post_damage(battle, foe, 1, foe, water_gun)
	ability.on_post_damage(battle, own, 1, own, water_gun)
	ability.on_post_damage(battle, foe, 1, null, water_gun)
	ability.on_post_damage(battle, foe, 1, own, null)
	var status := water_gun.duplicate() as WgMove
	status.category = WgMove.Category.STATUS
	ability.on_post_damage(battle, foe, 1, own, status)
	assert_array(foe.types).is_equal([&"normal"])
	ability.on_post_damage(battle, foe, 1, own, water_gun)
	assert_array(foe.types).is_equal([&"water"])
	# A typeless move: nothing.
	var typeless := water_gun.duplicate() as WgMove
	typeless.type = &""
	foe.types.assign([&"normal"])
	ability.on_post_damage(battle, foe, 1, own, typeless)
	assert_array(foe.types).is_equal([&"normal"])


func test_stench_makes_the_target_flinch_one_time_in_ten() -> void:
	var battle := _battle([_knowing(&"stench", [&"scratch"])], [_knowing(&"", [&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var ability := _ability(battle, own)
	var scratch := battle.moves.find(&"scratch")
	foe.attack_order = 1
	own.attack_order = 0
	_drawf(battle, false)
	ability.on_post_damage(battle, foe, 1, own, scratch)
	assert_object(foe.effect(&"flinch")).is_null()
	_drawf(battle, true)
	battle.events.clear()
	ability.on_post_damage(battle, foe, 1, own, scratch)
	assert_object(foe.effect(&"flinch")).is_not_null()
	assert_array(_told(battle.events)).contains(["ability stench"])


func test_stench_stays_unsaid_with_king_s_rock_razor_fang_or_fainted() -> void:
	var battle := _battle([_knowing(&"stench", [&"scratch"])], [_knowing(&"", [&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var ability := _ability(battle, own)
	var scratch := battle.moves.find(&"scratch")
	foe.attack_order = 1
	own.attack_order = 0
	for item: StringName in [&"king_s_rock", &"razor_fang"]:
		own.held_item = item
		_drawf(battle, true)
		ability.on_post_damage(battle, foe, 1, own, scratch)
	own.held_item = &""
	_drawf(battle, true)
	ability.on_post_damage(battle, own, 1, foe, scratch)
	ability.on_post_damage(battle, foe, 1, own, null)
	own.hp = 0
	_drawf(battle, true)
	ability.on_post_damage(battle, foe, 1, own, scratch)
	assert_object(foe.effect(&"flinch")).is_null()
	assert_object(own.effect(&"flinch")).is_null()


func test_mummy_gives_mummy_to_a_contact_move_s_user() -> void:
	var battle := _battle(
		[_knowing(&"overgrow", [&"scratch", &"tackle"], 5)], [_knowing(&"mummy", [&"splash"], 100)]
	)
	var own: WgBattler = battle.sides[0][0]
	var told := _told(_turn(battle, 1))
	assert_bool(told.has("ability mummy")).is_false()
	assert_str(own.ability).is_equal(&"overgrow")
	told = _told(_turn(battle))
	var at := told.find("ability mummy")
	assert_array(told.slice(at, at + 4)).is_equal(
		["ability mummy", "ability overgrow", "ability mummy", "wg.battle.mummy"]
	)
	assert_str(own.ability).is_equal(&"mummy")
	# Mummy already: nothing more.
	assert_int(_told(_turn(battle)).count("wg.battle.mummy")).is_equal(0)


func test_mummy_spreads_from_a_fainted_holder_while_the_battle_goes_on() -> void:
	var battle := _battle(
		[_knowing(&"overgrow", [&"scratch"])],
		[_knowing(&"mummy", [&"splash"], 5), _knowing(&"", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = 1
	var told := _told(_turn(battle))
	assert_bool(foe.is_alive()).is_false()
	assert_bool(told.has("wg.battle.mummy")).is_true()
	assert_str(own.ability).is_equal(&"mummy")


func test_mummy_stays_unsaid_when_the_battle_ends_or_the_ability_cannot_change() -> void:
	var battle := _battle(
		[_knowing(&"overgrow", [&"scratch"])], [_knowing(&"mummy", [&"splash"], 5)]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = 1
	assert_bool(_told(_turn(battle)).has("wg.battle.mummy")).is_false()
	assert_str(own.ability).is_equal(&"overgrow")
	battle = _battle(
		[_knowing(&"comatose", [&"scratch"], 5)], [_knowing(&"mummy", [&"splash"], 100)]
	)
	own = battle.sides[0][0]
	assert_bool(_told(_turn(battle)).has("wg.battle.mummy")).is_false()
	assert_str(own.ability).is_equal(&"comatose")


func test_mummy_answers_another_s_standing_user_only() -> void:
	var battle := _battle(
		[_knowing(&"overgrow", [&"scratch"]), _knowing(&"", [&"splash"])],
		[_knowing(&"mummy", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var ability := _ability(battle, foe)
	var scratch := battle.moves.find(&"scratch")
	ability.on_post_damage(battle, own, 1, own, scratch)
	ability.on_post_damage(battle, foe, 1, null, scratch)
	ability.on_post_damage(battle, foe, 1, own, null)
	own.hp = 0
	ability.on_post_damage(battle, foe, 1, own, scratch)
	assert_str(own.ability).is_equal(&"overgrow")
	own.hp = 1
	ability.on_post_damage_death(battle, foe, 1, own, scratch)
	assert_str(own.ability).is_equal(&"mummy")
