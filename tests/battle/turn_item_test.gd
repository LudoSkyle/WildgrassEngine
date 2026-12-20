extends GdUnitTestSuite

# The held items of the turn's end, of a flinch, of running away and of a
# blow's reach (held items, batch 4): Flame Orb, Toxic Orb, Sticky Barb,
# King's Rock, Razor Fang, Smoke Ball, Protective Pads, Ring Target.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

const ITEMS: Array[StringName] = [
	&"flame_orb",
	&"toxic_orb",
	&"sticky_barb",
	&"king_s_rock",
	&"razor_fang",
	&"smoke_ball",
	&"protective_pads",
	&"ring_target",
]

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id in ITEMS:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		_world.items.register(item)


func after_test() -> void:
	_world.cleanup()


func _mon(
	item := &"", moves: Array = [&"splash"], species := &"plainmon", ability := &""
) -> WgPokemon:
	return _world.make(species, moves, 50, {"held_item": item, "ability": ability})


## A started battle (`kind`), no critical hit, the random factor at 100,
## the player's Pokémon faster; nothing said yet.
func _battle(own: Array, foe: Array, kind := &"wild") -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return events


## The messages' keys, the banners ("item 0 king_s_rock") and the HP
## changes ("hp 0 -12").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"item":
			found.append("item %d %s" % [event.battler.side, event.what])
		elif event.kind == &"hp":
			found.append("hp %d %d" % [event.battler.side, event.to - event.from])
	return found


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


# --- Flame Orb, Toxic Orb ----------------------------------------------------------


func test_each_orb_gives_its_holder_its_status_at_the_turn_s_end_said_twice() -> void:
	var cases := {
		&"flame_orb": [&"burn", "wg.battle.flame_orb", "wg.battle.status.burn"],
		&"toxic_orb": [&"toxic", "wg.battle.toxic_orb", "wg.battle.status.toxic"],
	}
	for orb: StringName in cases:
		var battle := _battle([_mon(orb)], [_mon()])
		var own := _own(battle)
		var told := _told(_turn(battle))
		var expected: Array = cases[orb]
		assert_str(own.status).is_equal(expected[0])
		var said := told.find(expected[1])
		assert_int(said).is_greater(-1)
		assert_int(told.find(expected[2])).is_greater(said)
		assert_str(own.held_item).is_equal(orb)


func test_an_orb_gives_nothing_to_a_holder_it_cannot_reach_or_with_magic_guard() -> void:
	var battle := _battle([_mon(&"flame_orb", [&"splash"], &"flamon")], [_mon()])
	assert_array(_told(_turn(battle))).not_contains(["wg.battle.flame_orb"])
	assert_str(_own(battle).status).is_equal("")
	battle = _battle([_mon(&"toxic_orb", [&"splash"], &"plainmon", &"magic_guard")], [_mon()])
	_turn(battle)
	assert_str(_own(battle).status).is_equal("")
	battle = _battle([_mon(), _mon(&"flame_orb")], [_mon()])
	_turn(battle)
	assert_str(battle.sides[0][1].status).is_equal("")
	battle = _battle([_mon(&"flame_orb")], [_mon()])
	_own(battle).status = &"paralysis"
	assert_array(_told(_turn(battle))).not_contains(["wg.battle.flame_orb"])
	assert_str(_own(battle).status).is_equal("paralysis")


# --- Sticky Barb -------------------------------------------------------------------


func test_sticky_barb_hurts_its_holder_by_an_eighth_at_the_turn_s_end() -> void:
	var battle := _battle([_mon(&"sticky_barb")], [_mon()])
	var own := _own(battle)
	var told := _told(_turn(battle))
	@warning_ignore("integer_division")
	var lost := -maxi(own.max_hp / 8, 1)
	var fall := told.find("hp 0 %d" % lost)
	assert_int(fall).is_greater(-1)
	assert_str(told[fall + 1]).is_equal("wg.battle.hurt_by_item")
	assert_int(own.hp).is_equal(own.max_hp + lost)
	battle = _battle([_mon(&"sticky_barb", [&"splash"], &"plainmon", &"magic_guard")], [_mon()])
	_turn(battle)
	assert_int(_own(battle).hp).is_equal(_own(battle).max_hp)


func test_sticky_barb_goes_to_the_user_of_a_contact_blow_holding_nothing() -> void:
	var battle := _battle([_mon(&"", [&"tackle"]), _mon()], [_mon(&"sticky_barb")])
	var own := _own(battle)
	var foe := _foe(battle)
	var barb := BattleField.item_of(battle, foe)
	var tackle := _move(&"tackle")
	var contact := tackle.duplicate(true) as WgMove
	contact.flags.assign([&"contact"])
	barb.on_post_damage(battle, foe, 10, own, tackle)
	assert_str(foe.held_item).is_equal("sticky_barb")
	barb.on_post_damage(battle, foe, 10, own, null)
	barb.on_post_damage(battle, own, 10, foe, contact)
	barb.on_post_damage(battle, foe, 10, foe, contact)
	barb.on_post_damage(battle, own, 10, battle.sides[0][1], contact)
	assert_str(battle.sides[0][1].held_item).is_equal("")
	assert_str(foe.held_item).is_equal("sticky_barb")
	own.held_item = &"ring_target"
	barb.on_post_damage(battle, foe, 10, own, contact)
	assert_str(foe.held_item).is_equal("sticky_barb")
	own.held_item = &""
	own.ability = &"long_reach"
	barb.on_post_damage(battle, foe, 10, own, contact)
	assert_str(foe.held_item).is_equal("sticky_barb")
	own.ability = &""
	barb.on_post_damage_death(battle, foe, 10, own, contact)
	assert_str(own.held_item).is_equal("sticky_barb")
	assert_str(foe.held_item).is_equal("")


func test_sticky_barb_stays_on_a_blow_that_ends_the_battle() -> void:
	var battle := _battle([_mon()], [_mon(&"sticky_barb")])
	var own := _own(battle)
	var foe := _foe(battle)
	var barb := BattleField.item_of(battle, foe)
	var contact := _move(&"tackle").duplicate(true) as WgMove
	contact.flags.assign([&"contact"])
	foe.hp = 0
	barb.on_post_damage_death(battle, foe, 10, own, contact)
	assert_str(foe.held_item).is_equal("sticky_barb")
	assert_str(own.held_item).is_equal("")


# --- King's Rock, Razor Fang -------------------------------------------------------


func test_king_s_rock_and_razor_fang_make_the_target_flinch_one_time_in_ten() -> void:
	for item: StringName in [&"king_s_rock", &"razor_fang"]:
		var battle := _battle([_mon(item)], [_mon()])
		var own := _own(battle)
		var foe := _foe(battle)
		var rock := BattleField.item_of(battle, own)
		var flagged := _move(&"tackle").duplicate(true) as WgMove
		flagged.flags.assign([&"flinch_item"])
		foe.attack_order = 1
		var flinched := 0
		for draw in 1000:
			var flinch := foe.effect(&"flinch")
			if flinch != null:
				foe.effects.erase(flinch)
			rock.on_post_damage(battle, foe, 10, own, flagged)
			if foe.effect(&"flinch") != null:
				flinched += 1
		assert_int(flinched).is_between(60, 140)
		assert_array(_told(battle.events)).contains(["item 0 %s" % item])


func test_serene_grace_makes_it_one_time_in_five_and_the_flag_is_needed() -> void:
	var battle := _battle(
		[_mon(&"king_s_rock", [&"splash"], &"plainmon", &"serene_grace")], [_mon()]
	)
	var own := _own(battle)
	var foe := _foe(battle)
	var rock := BattleField.item_of(battle, own)
	var flagged := _move(&"tackle").duplicate(true) as WgMove
	flagged.flags.assign([&"flinch_item"])
	foe.attack_order = 1
	var flinched := 0
	for draw in 1000:
		var flinch := foe.effect(&"flinch")
		if flinch != null:
			foe.effects.erase(flinch)
		rock.on_post_damage(battle, foe, 10, own, flagged)
		if foe.effect(&"flinch") != null:
			flinched += 1
	assert_int(flinched).is_between(150, 250)
	battle.events.clear()
	for draw in 200:
		rock.on_post_damage(battle, foe, 10, own, _move(&"tackle"))
		rock.on_post_damage(battle, foe, 10, foe, flagged)
		rock.on_post_damage(battle, own, 10, own, flagged)
		rock.on_post_damage(battle, foe, 10, own, null)
	assert_array(battle.events).is_empty()


# --- Smoke Ball --------------------------------------------------------------------


func test_smoke_ball_always_runs_away_from_a_wild_battle_with_its_words() -> void:
	var battle := _battle([_mon(&"smoke_ball")], [_mon()])
	_own(battle).stages[&"speed"] = -6
	_foe(battle).stages[&"speed"] = 6
	var told := _told(_turn(battle, WgBattleChoice.run()))
	assert_array(told).contains(["wg.battle.smoke_ball"])
	assert_bool(battle.is_over()).is_true()
	var ball := BattleField.item_of(battle, _own(battle))
	assert_bool(ball.on_flee_passthrough(battle, _foe(battle))).is_false()


func test_smoke_ball_does_not_run_from_a_trainer() -> void:
	var battle := _battle([_mon(&"smoke_ball")], [_mon()], &"trainer")
	var told := _told(_turn(battle, WgBattleChoice.run()))
	assert_array(told).not_contains(["wg.battle.smoke_ball"])


# --- Protective Pads ---------------------------------------------------------------


func test_protective_pads_keep_its_holder_s_moves_from_making_contact() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := _own(battle)
	var contact := _move(&"tackle").duplicate(true) as WgMove
	contact.flags.assign([&"contact"])
	assert_bool(BattleField.makes_contact(own, contact)).is_true()
	own.held_item = &"protective_pads"
	assert_bool(BattleField.makes_contact(own, contact)).is_false()
	own.ability = &"klutz"
	assert_bool(BattleField.makes_contact(own, contact)).is_true()


# --- Ring Target -------------------------------------------------------------------


func test_ring_target_lets_a_type_touch_its_holder_s_immune_type() -> void:
	var battle := _battle([_mon()], [_mon(&"ring_target", [&"splash"], &"birdmon")])
	var foe := _foe(battle)
	var own := _own(battle)
	assert_float(BattleFormulas.type_factor(battle, &"ground", foe, own)).is_equal(1.0)
	assert_float(BattleFormulas.type_factor(battle, &"electric", foe, own)).is_equal(
		battle.types.factor(&"electric", [&"flying"])
	)
	foe.held_item = &""
	assert_float(BattleFormulas.type_factor(battle, &"ground", foe, own)).is_equal(0.0)
	battle = _battle([_mon()], [_mon(&"ring_target", [&"splash"], &"shademon")])
	# Normal on a Ghost and Rock type: the Ghost touched as neutral, the Rock
	# still resisting.
	(
		assert_float(BattleFormulas.type_factor(battle, &"normal", _foe(battle), _own(battle)))
		. is_equal(0.5)
	)
