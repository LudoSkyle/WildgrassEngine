extends GdUnitTestSuite

# Held-item moves (design 41, batch 13): Fling, Bestow, Recycle, Belch; the
# item used up.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")
const HealingBerry := preload("res://addons/wildgrass/battle/items/healing_berry.gd")
const Fling := preload("res://addons/wildgrass/battle/procedures/fling.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for made: Array in [
		[&"leftovers", {"fling_power": 10}],
		[&"iron_ball", {"fling_power": 130}],
		[&"flame_orb", {"fling_power": 30}],
		[&"toxic_orb", {"fling_power": 30}],
		[&"poison_barb", {"fling_power": 70}],
		[&"light_ball", {"fling_power": 30}],
		[&"king_s_rock", {"fling_power": 30}],
		[&"white_herb", {"fling_power": 10}],
		[&"mental_herb", {"fling_power": 10}],
		[&"electric_gem", {}],
		[&"mail", {"fling_power": 0}],
		[&"sitrus_berry", {"berry": {}, "hp": 30, "fling_power": 10}],
		[&"persim_berry", {"berry": {}, "statuses": [&"confusion"]}],
		[&"leppa_berry", {"berry": {}, "pp": 10}, &"pp"],
	]:
		var data: Dictionary = made[1]
		var item := WgItem.new()
		item.id = made[0]
		item.kind = made[2] if made.size() > 2 else (&"heal" if data.has("berry") else &"")
		item.name = String(made[0]).capitalize()
		item.battle_usable = true
		item.data = data
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A battle started, no critical hit: the player's Pokémon (`own`: species,
## moves, level, more) against a foe (`foe`: the same).
func _battle(own: Array, foe: Array, kind := &"wild") -> WgBattle:
	var battle := _world.battle(
		[_world.make(own[0], own[1], own[2], own[3] if own.size() > 3 else {})],
		[_world.make(foe[0], foe[1], foe[2], foe[3] if foe.size() > 3 else {})],
		1,
		kind
	)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


## A turn, the player's move in slot `slot` chosen: what is said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return World.said(events)


## `user` uses `id` on `targets` straight through its procedure: what is said.
func _use(battle: WgBattle, user: WgBattler, id: StringName, targets: Array) -> Array[String]:
	var aimed: Array[WgBattler] = []
	aimed.assign(targets)
	var move := _move(id)
	var start := battle.events.size()
	battle.procedures.procedure_for(move).proceed(battle, user, move, aimed)
	return World.said(battle.events.slice(start))


## A battle where the player's Pokémon holds `item` and knows Fling; the foe
## (`foe`, holding nothing unless `more` says) uses Splash.
func _flinging(item: StringName, foe := &"plainmon", more := {}) -> WgBattle:
	return _battle(
		[&"plainmon", [&"fling", &"recycle", &"belch"], 50, {"held_item": item}],
		[foe, [&"splash"], 50, more]
	)


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


func test_their_effect_takes_no_draw_whatever_its_chance() -> void:
	var battle := _flinging(&"leftovers")
	var one: Array[WgBattler] = [_foe(battle)]
	for id: StringName in [&"fling", &"bestow", &"recycle"]:
		var move := _move(id).duplicate() as WgMove
		move.effect_chance = 1
		var sure := battle.procedures.procedure_for(move)
		for _try in 20:
			assert_bool(sure.effect_working(battle, _own(battle), move, one)).is_true()


func test_each_move_of_the_batch_has_its_procedure() -> void:
	for id: StringName in [&"fling", &"bestow", &"recycle", &"belch"]:
		assert_bool(_world.battles.has_procedure(id)).is_true()


# --- The item used up ----------------------------------------------------------


func test_an_item_lost_is_the_last_used_up_till_one_is_held_again() -> void:
	var battle := _flinging(&"leftovers")
	var own := _own(battle)
	assert_str(String(own.used_up_item)).is_empty()
	BattleItems.change_item(battle, own, &"", null, null)
	assert_str(String(own.used_up_item)).is_equal("leftovers")
	# Nothing more lost: the last kept.
	BattleItems.change_item(battle, own, &"", null, null)
	assert_str(String(own.used_up_item)).is_equal("leftovers")
	BattleItems.change_item(battle, own, &"iron_ball", null, null)
	assert_str(String(own.used_up_item)).is_empty()


# --- Fling ---------------------------------------------------------------------


func test_fling_hits_with_its_item_s_power_and_throws_it_away() -> void:
	var battle := _flinging(&"iron_ball")
	var own := _own(battle)
	var foe := _foe(battle)
	var fling := battle.procedures.procedure_for(_move(&"fling"))
	assert_int(fling.power_of(battle, own, foe, _move(&"fling"))).is_equal(130)
	_turn(battle)
	assert_int(foe.hp).is_less(foe.max_hp)
	assert_str(String(own.held_item)).is_empty()
	assert_str(String(own.kept_item)).is_empty()
	assert_str(String(own.used_up_item)).is_equal("iron_ball")
	assert_int(fling.power_of(battle, own, foe, _move(&"fling"))).is_equal(0)


func test_fling_fails_holding_nothing_or_an_item_of_no_power() -> void:
	for item: StringName in [&"", &"mail"]:
		var battle := _flinging(item)
		var foe := _foe(battle)
		var said := _turn(battle)
		assert_array(said).contains(["wg.battle.failed"])
		assert_int(foe.hp).is_equal(foe.max_hp)
		assert_str(String(_own(battle).held_item)).is_equal(String(item))


func test_fling_throws_through_klutz() -> void:
	var battle := _battle(
		[&"plainmon", [&"fling"], 50, {"held_item": &"iron_ball", "ability": &"klutz"}],
		[&"plainmon", [&"splash"], 50]
	)
	_turn(battle)
	assert_int(_foe(battle).hp).is_less(_foe(battle).max_hp)
	assert_str(String(_own(battle).held_item)).is_empty()


func test_fling_keeps_its_item_when_it_reaches_no_one() -> void:
	var battle := _battle(
		[&"plainmon", [&"fling"], 50, {"held_item": &"iron_ball"}], [&"plainmon", [&"protect"], 50]
	)
	_turn(battle)
	assert_str(String(_own(battle).held_item)).is_equal("iron_ball")


func test_fling_s_statuses_by_the_item_thrown() -> void:
	for thrown: Array in [
		[&"flame_orb", &"burn"],
		[&"toxic_orb", &"toxic"],
		[&"poison_barb", &"poison"],
		[&"light_ball", &"paralysis"],
	]:
		var battle := _flinging(thrown[0])
		var foe := _foe(battle)
		_use(battle, _own(battle), &"fling", [foe])
		assert_str(String(foe.status)).override_failure_message(str(thrown)).is_equal(
			String(thrown[1])
		)


func test_fling_s_status_keeps_the_rules_of_statuses() -> void:
	var fire := _flinging(&"flame_orb", &"flamon")
	_use(fire, _own(fire), &"fling", [_foe(fire)])
	assert_str(String(_foe(fire).status)).is_empty()
	var steel := _flinging(&"toxic_orb", &"ironmon")
	_use(steel, _own(steel), &"fling", [_foe(steel)])
	assert_str(String(_foe(steel).status)).is_empty()
	var held := _flinging(&"flame_orb")
	_foe(held).status = &"paralysis"
	_use(held, _own(held), &"fling", [_foe(held)])
	assert_str(String(_foe(held).status)).is_equal("paralysis")


func test_fling_s_king_s_rock_flinches_a_target_yet_to_act() -> void:
	var battle := _flinging(&"king_s_rock")
	var foe := _foe(battle)
	foe.attack_order = 1
	_use(battle, _own(battle), &"fling", [foe])
	assert_object(foe.effect(&"flinch")).is_not_null()


func test_fling_s_berry_is_eaten_by_its_target_and_counts_as_eaten_by_its_user() -> void:
	var battle := _flinging(&"sitrus_berry")
	var own := _own(battle)
	var foe := _foe(battle)
	foe.hp = 40
	var said := _use(battle, own, &"fling", [foe])
	assert_array(said).contains(["wg.battle.restored_with_item.wild"])
	assert_bool(own.ate_berry).is_true()
	assert_bool(foe.ate_berry).is_true()


func test_fling_throws_nothing_at_no_one_standing_and_feeds_no_fainted_target() -> void:
	var battle := _flinging(&"sitrus_berry")
	var own := _own(battle)
	var foe := _foe(battle)
	foe.hp = 0
	var aimed: Array[WgBattler] = [foe]
	var move := _move(&"fling")
	var fling := battle.procedures.procedure_for(move)
	assert_bool(fling.deal_damage(battle, own, move, aimed)).is_false()
	assert_str(String(own.held_item)).is_equal("sitrus_berry")
	var strong := _battle(
		[&"plainmon", [&"fling"], 100, {"held_item": &"sitrus_berry"}],
		[&"plainmon", [&"splash"], 50]
	)
	var weak := _foe(strong)
	weak.hp = 1
	_use(strong, _own(strong), &"fling", [weak])
	assert_bool(weak.is_alive()).is_false()
	assert_int(weak.hp).is_equal(0)


func test_fling_s_herbs_act_on_their_target() -> void:
	var white := _flinging(&"white_herb")
	var foe := _foe(white)
	foe.stages[&"attack"] = -2
	foe.stages[&"speed"] = 1
	_use(white, _own(white), &"fling", [foe])
	assert_int(foe.stages[&"attack"]).is_equal(0)
	assert_int(foe.stages[&"speed"]).is_equal(1)
	var mental := _flinging(&"mental_herb")
	var blocked := _foe(mental)
	blocked.add_effect(HealBlock.new())
	_use(mental, _own(mental), &"fling", [blocked])
	assert_object(blocked.effect(&"heal_block")).is_null()


func test_fling_s_other_item_does_nothing_more() -> void:
	var battle := _flinging(&"leftovers")
	var foe := _foe(battle)
	foe.hp = 10
	var said := _use(battle, _own(battle), &"fling", [foe])
	assert_int(foe.hp).is_less(10)
	assert_str(String(foe.status)).is_empty()
	assert_bool(foe.ate_berry).is_false()
	assert_array(said).not_contains(["wg.battle.failed"])
	assert_int(Fling.power_held(battle, _own(battle))).is_equal(0)


# --- Recycle -------------------------------------------------------------------


func test_recycle_brings_back_the_item_lost_last_for_after_the_battle() -> void:
	var battle := _flinging(&"leftovers")
	var own := _own(battle)
	_use(battle, own, &"fling", [_foe(battle)])
	var said := _use(battle, own, &"recycle", [own])
	assert_array(said).not_contains(["wg.battle.failed"])
	assert_str(String(own.held_item)).is_equal("leftovers")
	assert_str(String(own.kept_item)).is_equal("leftovers")
	assert_str(String(own.used_up_item)).is_empty()


func test_recycle_fails_with_nothing_lost() -> void:
	var battle := _flinging(&"leftovers")
	var own := _own(battle)
	var said := _use(battle, own, &"recycle", [own])
	assert_array(said).contains(["wg.battle.failed"])
	assert_str(String(own.held_item)).is_equal("leftovers")


func test_recycle_brings_back_a_gem_used_up() -> void:
	var battle := _battle(
		[&"plainmon", [&"plasma_fists", &"recycle"], 50, {"held_item": &"electric_gem"}],
		[&"plainmon", [&"splash"], 50]
	)
	var own := _own(battle)
	_turn(battle)
	assert_str(String(own.held_item)).is_empty()
	_turn(battle, 1)
	assert_str(String(own.held_item)).is_equal("electric_gem")


# --- Bestow --------------------------------------------------------------------


func test_bestow_gives_the_user_s_item_to_the_target_said() -> void:
	var battle := _battle(
		[&"plainmon", [&"bestow", &"recycle"], 50, {"held_item": &"leftovers"}],
		[&"plainmon", [&"splash"], 50]
	)
	var own := _own(battle)
	var foe := _foe(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.bestowed.wild"])
	assert_str(String(foe.held_item)).is_equal("leftovers")
	assert_str(String(own.held_item)).is_empty()
	# Given to a wild one: gone for good.
	assert_str(String(own.kept_item)).is_empty()
	# Lost, so brought back by Recycle, as the reference's.
	assert_str(String(own.used_up_item)).is_equal("leftovers")


func test_bestow_to_an_ally_or_of_an_item_not_its_own_keeps_its_own() -> void:
	var double := _world.battle(
		[
			_world.make(&"plainmon", [&"bestow"], 50, {"held_item": &"leftovers"}),
			_world.make(&"plainmon", [&"splash"], 50)
		],
		[_world.make(&"plainmon", [&"splash"], 50), _world.make(&"plainmon", [&"splash"], 50)]
	)
	double.setup.double = true
	double.start()
	var giver := _own(double)
	var ally: WgBattler = double.sides[0][1]
	_use(double, giver, &"bestow", [ally])
	assert_str(String(ally.held_item)).is_equal("leftovers")
	assert_str(String(giver.kept_item)).is_equal("leftovers")
	var battle := _battle(
		[&"plainmon", [&"bestow"], 50, {"held_item": &"iron_ball"}], [&"plainmon", [&"splash"], 50]
	)
	_own(battle).kept_item = &"leftovers"
	_turn(battle)
	assert_str(String(_foe(battle).held_item)).is_equal("iron_ball")
	assert_str(String(_own(battle).kept_item)).is_equal("leftovers")


func test_bestow_s_item_goes_back_after_a_trainer_s_battle() -> void:
	var battle := _battle(
		[&"plainmon", [&"bestow"], 50, {"held_item": &"leftovers"}],
		[&"plainmon", [&"splash"], 50],
		&"trainer"
	)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.bestowed.foe"])
	assert_str(String(_own(battle).kept_item)).is_equal("leftovers")


func test_bestow_fails_holding_nothing_on_a_target_holding_one_or_an_item_kept() -> void:
	for case: Array in [[&"", &""], [&"leftovers", &"iron_ball"]]:
		var battle := _battle(
			[&"plainmon", [&"bestow"], 50, {"held_item": case[0]}],
			[&"plainmon", [&"splash"], 50, {"held_item": case[1]}]
		)
		var said := _turn(battle)
		assert_array(said).contains(["wg.battle.failed"])
		assert_str(String(_foe(battle).held_item)).is_equal(String(case[1]))
	var kept := _battle(
		[&"plainmon", [&"bestow"], 50, {"held_item": &"leftovers"}], [&"plainmon", [&"splash"], 50]
	)
	kept.config.held_for_good.assign(["leftovers"])
	assert_array(_turn(kept)).contains(["wg.battle.failed"])
	assert_str(String(_own(kept).held_item)).is_equal("leftovers")


# --- Belch ---------------------------------------------------------------------


func test_belch_fails_till_its_user_ate_a_berry() -> void:
	var battle := _flinging(&"sitrus_berry")
	var own := _own(battle)
	var foe := _foe(battle)
	assert_array(_turn(battle, 2)).contains(["wg.battle.failed"])
	assert_int(foe.hp).is_equal(foe.max_hp)
	var berry := _world.items.item(&"sitrus_berry")
	BattleItems.eat(battle, own, berry)
	assert_bool(own.ate_berry).is_true()
	assert_array(_turn(battle, 2)).not_contains(["wg.battle.failed"])
	assert_int(foe.hp).is_less(foe.max_hp)


func test_a_berry_lost_uneaten_does_not_count_for_belch() -> void:
	var battle := _flinging(&"sitrus_berry")
	var own := _own(battle)
	BattleItems.change_item(battle, own, &"", null, null)
	assert_array(_turn(battle, 2)).contains(["wg.battle.failed"])


func test_its_own_berry_eaten_counts_for_belch() -> void:
	var battle := _flinging(&"sitrus_berry")
	var own := _own(battle)
	own.hp = 1
	var berry: HealingBerry = BattleField.item_effect_for(battle, &"sitrus_berry", own)
	berry.eat(battle)
	assert_bool(own.ate_berry).is_true()
	assert_str(String(own.used_up_item)).is_equal("sitrus_berry")


func test_persim_and_leppa_berries_eaten_count_for_belch() -> void:
	var persim := _battle(
		[&"plainmon", [&"splash"], 50, {"held_item": &"persim_berry"}],
		[&"plainmon", [&"confuse_ray"], 50]
	)
	_turn(persim)
	assert_str(String(_own(persim).held_item)).is_empty()
	assert_bool(_own(persim).ate_berry).is_true()
	var leppa := _battle(
		[&"plainmon", [&"splash", &"growl"], 50, {"held_item": &"leppa_berry"}],
		[&"plainmon", [&"splash"], 50]
	)
	_own(leppa).moves[1].pp = 0
	_turn(leppa)
	assert_str(String(_own(leppa).held_item)).is_empty()
	assert_bool(_own(leppa).ate_berry).is_true()
