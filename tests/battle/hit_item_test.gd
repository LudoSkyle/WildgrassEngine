extends GdUnitTestSuite

# The held items a blow sets off (held items, batch 4): Air Balloon,
# Weakness Policy, Luminous Moss, Snowball, Absorb Bulb, Cell Battery,
# Focus Band, Shell Bell.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const AbsorbItem := preload("res://addons/wildgrass/battle/items/absorb_item.gd")

const ITEMS: Array[StringName] = [
	&"air_balloon",
	&"weakness_policy",
	&"luminous_moss",
	&"snowball",
	&"absorb_bulb",
	&"cell_battery",
	&"focus_band",
	&"shell_bell",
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


## A started wild battle, no critical hit, the random factor at 100, the
## player's Pokémon faster; its start's events kept in `started`.
func _battle(own: Array, foe: Array, started: Array[WgBattleEvent] = []) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	started.append_array(battle.start())
	started.append_array(battle.events)
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


func _turn(battle: WgBattle) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return events


## The messages' keys, the banners ("item 0 shell_bell") and the HP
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


## The move Tackle played as `type`.
func _played(type: StringName) -> WgMove:
	var move := _move(&"tackle").duplicate() as WgMove
	move.type = type
	return move


## Holds `battler` on the ground, as Smack Down.
static func _grounded(battler: WgBattler) -> void:
	var down := WgBattleEffect.new()
	down.name = &"smack_down"
	battler.add_effect(down)


# --- Air Balloon -----------------------------------------------------------------


func test_air_balloon_is_said_as_its_holder_comes_out_off_the_ground() -> void:
	var started: Array[WgBattleEvent] = []
	var battle := _battle([_mon(&"air_balloon")], [_mon(&"", [&"splash"], &"birdmon")], started)
	assert_array(_told(started)).contains(["wg.battle.air_balloon"])
	var own := _own(battle)
	var balloon := BattleField.item_of(battle, own)
	balloon.on_switch_event(battle, null, _foe(battle))
	assert_array(battle.events).is_empty()
	_grounded(own)
	balloon.on_switch_event(battle, null, own)
	assert_array(battle.events).is_empty()


func test_air_balloon_keeps_ground_moves_off_but_status_ones_and_on_the_ground() -> void:
	var battle := _battle([_mon(&"air_balloon")], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var balloon := BattleField.item_of(battle, own)
	var quake := _played(&"ground")
	assert_bool(balloon.on_move_ability_immunity(battle, foe, own, quake)).is_true()
	assert_bool(balloon.on_move_ability_immunity(battle, own, foe, quake)).is_false()
	assert_bool(balloon.on_move_ability_immunity(battle, foe, own, _played(&"fire"))).is_false()
	var status := _played(&"ground")
	status.category = WgMove.Category.STATUS
	assert_bool(balloon.on_move_ability_immunity(battle, foe, own, status)).is_false()
	var arrows := _played(&"ground")
	arrows.id = &"thousand_arrows"
	assert_bool(balloon.on_move_ability_immunity(battle, foe, own, arrows)).is_false()
	foe.ability = &"mold_breaker"
	assert_bool(balloon.on_move_ability_immunity(battle, foe, own, quake)).is_true()
	_grounded(own)
	assert_bool(balloon.on_move_ability_immunity(battle, foe, own, quake)).is_false()


func test_a_mud_slap_does_not_touch_the_holder_of_an_air_balloon() -> void:
	var battle := _battle([_mon(&"", [&"mud_slap"])], [_mon(&"air_balloon")])
	var foe := _foe(battle)
	_turn(battle)
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_str(foe.held_item).is_equal("air_balloon")


func test_the_first_blow_pops_the_air_balloon_after_the_hp_fall() -> void:
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon(&"air_balloon")])
	var foe := _foe(battle)
	var told := _told(_turn(battle))
	var fall := told.find("hp 1 %d" % (foe.hp - foe.max_hp))
	assert_int(told.find("wg.battle.air_balloon_popped.wild")).is_greater(fall)
	assert_int(fall).is_greater(-1)
	assert_str(foe.held_item).is_equal("")
	assert_str(foe.kept_item).is_equal("")


func test_the_air_balloon_pops_on_a_knock_out_unless_the_battle_ends() -> void:
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon(&"air_balloon"), _mon()])
	var foe := _foe(battle)
	foe.hp = 1
	var told := _told(_turn(battle))
	assert_array(told).contains(["wg.battle.air_balloon_popped.wild"])
	battle = _battle([_mon(&"", [&"tackle"])], [_mon(&"air_balloon")])
	foe = _foe(battle)
	foe.hp = 1
	told = _told(_turn(battle))
	assert_array(told).not_contains(["wg.battle.air_balloon_popped.wild"])


func test_the_air_balloon_stays_on_a_blow_of_no_move_or_of_its_own() -> void:
	var battle := _battle([_mon(&"air_balloon")], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var balloon := BattleField.item_of(battle, own)
	balloon.on_post_damage(battle, own, 10, foe, null)
	balloon.on_post_damage(battle, own, 10, null, _move(&"tackle"))
	foe.held_item = &"air_balloon"
	balloon.on_post_damage(battle, foe, 10, own, _move(&"tackle"))
	assert_str(own.held_item).is_equal("air_balloon")
	assert_str(foe.held_item).is_equal("air_balloon")
	assert_array(battle.events).is_empty()


# --- Weakness Policy -------------------------------------------------------------


func test_weakness_policy_raises_both_attacks_two_stages_on_a_super_effective_blow() -> void:
	var battle := _battle(
		[_mon(&"", [&"water_gun"])], [_mon(&"weakness_policy", [&"splash"], &"flamon")]
	)
	var foe := _foe(battle)
	var told := _told(_turn(battle))
	assert_int(foe.stages[&"attack"]).is_equal(2)
	assert_int(foe.stages[&"special_attack"]).is_equal(2)
	assert_str(foe.held_item).is_equal("")
	var banner := told.find("item 1 weakness_policy")
	assert_int(banner).is_greater(told.find("hp 1 %d" % (foe.hp - foe.max_hp)))


func test_weakness_policy_is_kept_on_a_blow_not_super_effective() -> void:
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon(&"weakness_policy")])
	var foe := _foe(battle)
	_turn(battle)
	assert_int(foe.stages[&"attack"]).is_equal(0)
	assert_str(foe.held_item).is_equal("weakness_policy")
	var policy := BattleField.item_of(battle, foe)
	battle.blows.append({"target": foe, "critical": false, "effectiveness": 2.0, "last": true})
	policy.on_post_damage(battle, foe, 10, null, _move(&"tackle"))
	policy.on_post_damage(battle, foe, 10, _own(battle), null)
	assert_str(foe.held_item).is_equal("weakness_policy")
	battle.blows.append(
		{"target": _own(battle), "critical": false, "effectiveness": 1.0, "last": true}
	)
	policy.on_post_damage(battle, foe, 10, _own(battle), _move(&"tackle"))
	assert_str(foe.held_item).is_equal("")


# --- Luminous Moss, Snowball, Absorb Bulb, Cell Battery --------------------------


func test_each_absorbing_item_raises_its_stat_on_a_blow_of_its_type_then_is_used_up() -> void:
	var expected := {
		&"luminous_moss": [&"water", &"special_defense"],
		&"snowball": [&"ice", &"attack"],
		&"absorb_bulb": [&"water", &"special_attack"],
		&"cell_battery": [&"electric", &"attack"],
	}
	assert_dict(AbsorbItem.TYPES).has_size(4)
	for id: StringName in expected:
		var battle := _battle([_mon()], [_mon(id)])
		var foe := _foe(battle)
		var item := BattleField.item_of(battle, foe)
		var type: StringName = expected[id][0]
		var stat: StringName = expected[id][1]
		item.on_post_damage(battle, foe, 10, _own(battle), _played(&"fire"))
		assert_str(foe.held_item).is_equal(id)
		item.on_post_damage(battle, foe, 10, _own(battle), _played(type))
		assert_int(foe.stages[stat]).is_equal(1)
		assert_str(foe.held_item).is_equal("")
		assert_array(_told(battle.events)).contains(["item 1 %s" % id])


func test_an_absorbing_item_is_kept_when_its_stat_cannot_change() -> void:
	var battle := _battle([_mon()], [_mon(&"snowball")])
	var foe := _foe(battle)
	var item := BattleField.item_of(battle, foe)
	foe.stages[&"attack"] = 6
	item.on_post_damage(battle, foe, 10, _own(battle), _played(&"ice"))
	assert_str(foe.held_item).is_equal("snowball")
	assert_array(battle.events).is_empty()
	foe.stages[&"attack"] = -6
	foe.ability = &"contrary"
	item.on_post_damage(battle, foe, 10, _own(battle), _played(&"ice"))
	assert_str(foe.held_item).is_equal("snowball")
	foe.stages[&"attack"] = 6
	item.on_post_damage(battle, foe, 10, _own(battle), _played(&"ice"))
	assert_int(foe.stages[&"attack"]).is_equal(5)
	assert_str(foe.held_item).is_equal("")


# --- Focus Band ------------------------------------------------------------------


func test_focus_band_holds_a_knocking_out_blow_one_time_in_ten_and_is_kept() -> void:
	var battle := _battle([_mon()], [_mon(&"focus_band")])
	var foe := _foe(battle)
	var own := _own(battle)
	var band := BattleField.item_of(battle, foe)
	var tackle := _move(&"tackle")
	var said: Array[WgBattleEvent] = []
	foe.hp = 50
	var held := 0
	for draw in 1000:
		var amount := band.damage_from_move(battle, foe, 80, own, tackle, said)
		if amount == 49:
			held += 1
		else:
			assert_int(amount).is_equal(80)
	assert_int(held).is_between(60, 140)
	assert_array(said).is_empty()
	assert_str(foe.held_item).is_equal("focus_band")


func test_focus_band_lets_through_a_blow_that_does_not_knock_out_or_is_no_move_s() -> void:
	var battle := _battle([_mon()], [_mon(&"focus_band")])
	var foe := _foe(battle)
	var own := _own(battle)
	var band := BattleField.item_of(battle, foe)
	var tackle := _move(&"tackle")
	var said: Array[WgBattleEvent] = []
	foe.hp = 50
	for draw in 200:
		assert_int(band.damage_from_move(battle, foe, 30, own, tackle, said)).is_equal(30)
		assert_int(band.damage_from_move(battle, foe, 80, own, null, said)).is_equal(80)
		assert_int(band.damage_from_move(battle, foe, 80, null, tackle, said)).is_equal(80)
		assert_int(band.damage_from_move(battle, own, 200, foe, tackle, said)).is_equal(200)


# --- Shell Bell ------------------------------------------------------------------


func test_shell_bell_gives_back_an_eighth_of_the_hp_taken_at_least_1() -> void:
	var battle := _battle([_mon(&"shell_bell", [&"tackle"])], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var bell := BattleField.item_of(battle, own)
	var tackle := _move(&"tackle")
	own.hp = 10
	bell.on_post_damage(battle, foe, 40, own, tackle)
	assert_int(own.hp).is_equal(15)
	assert_array(_told(battle.events)).is_equal(["item 0 shell_bell", "hp 0 5"])
	bell.on_post_damage(battle, foe, 4, own, tackle)
	assert_int(own.hp).is_equal(16)
	bell.on_post_damage_death(battle, foe, 16, own, tackle)
	assert_int(own.hp).is_equal(18)


func test_shell_bell_gives_nothing_at_full_hp_on_itself_or_under_sheer_force() -> void:
	var battle := _battle([_mon(&"shell_bell", [&"tackle"])], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var bell := BattleField.item_of(battle, own)
	var tackle := _move(&"tackle")
	bell.on_post_damage(battle, foe, 40, own, tackle)
	own.hp = 10
	bell.on_post_damage(battle, own, 40, own, tackle)
	bell.on_post_damage(battle, own, 40, foe, tackle)
	bell.on_post_damage(battle, foe, 40, foe, tackle)
	bell.on_post_damage(battle, foe, 0, own, tackle)
	bell.on_post_damage(battle, foe, 40, own, null)
	own.ability = &"sheer_force"
	bell.on_post_damage(battle, foe, 40, own, _move(&"ember"))
	assert_int(own.hp).is_equal(10)
	assert_array(battle.events).is_empty()
	bell.on_post_damage(battle, foe, 40, own, tackle)
	assert_int(own.hp).is_equal(15)


func test_shell_bell_heals_its_holder_after_its_blow_in_a_turn() -> void:
	var battle := _battle([_mon(&"shell_bell", [&"tackle"])], [_mon()])
	var own := _own(battle)
	own.hp = 10
	var told := _told(_turn(battle))
	assert_array(told).contains(["item 0 shell_bell"])
	assert_int(own.hp).is_greater(10)
