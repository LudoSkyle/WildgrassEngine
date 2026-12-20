extends GdUnitTestSuite

# Parental Bond (design 41, section 38c): a damaging move on one target
# strikes twice, the second a quarter as hard.

const World := preload("res://tests/support/battle_world.gd")
const BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const ParentalBond := preload("res://addons/wildgrass/battle/abilities/parental_bond.gd")

var _world: World


## An effect giving the Pokémon that hits its holder another ability
## (as Mummy would), once.
class Swapping:
	extends WgBattleEffect

	func on_post_damage(
		battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, _move: WgMove
	) -> void:
		if target == holder and launcher.ability != &"intimidate":
			BattleAbilities.change_ability(battle, launcher, &"intimidate")


func before_test() -> void:
	_world = World.new(self)
	var berry := WgItem.new()
	berry.id = &"razz_berry"
	berry.name = "Razz Berry"
	berry.data = {"berry": {"natural_gift_type": "water", "natural_gift_power": 80}}
	_world.items.register(berry)
	var spread := {"target": &"adjacent_all_foe"}
	_world._move(&"wide_hit", &"normal", WgMove.Category.PHYSICAL, 40, spread)
	var beat_up := {"accuracy": 100, "target": &"adjacent_pokemon", "effect": &"beat_up"}
	_world._move(&"beat_up", &"normal", WgMove.Category.PHYSICAL, 0, beat_up)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array, species := &"plainmon", more := {}) -> WgPokemon:
	return _world.make(species, known, 50, more)


## The player's Parental Bond holder knowing `known`, holding `item`.
func _bond(known: Array, item := &"") -> WgPokemon:
	return _mon(known, &"plainmon", {"ability": &"parental_bond", "held_item": item})


## A started battle, no critical hit, the damage's random factor at 100,
## the player's first faster.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	for battler: WgBattler in battle.fighting():
		battler.set_basis(&"speed", 500 if battler.side == 0 else 100)
	return battle


## A turn, the player using its move in `slot`: the events.
func _play(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return events


## The messages' keys and the banners ("ability parental_bond").
func _said(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.what)
	return found


## What each blow took from `battler`, in order.
func _losses(events: Array[WgBattleEvent], battler: WgBattler) -> Array[int]:
	var found: Array[int] = []
	for event in events:
		if event.kind == &"hp" and event.battler == battler and event.to < event.from:
			found.append(event.from - event.to)
	return found


## The value `key` was said with.
func _value(events: Array[WgBattleEvent], key: String, value: String) -> Variant:
	for event in events:
		if event.key == key:
			return event.values[value]
	return null


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


func _bulky(battler: WgBattler) -> void:
	battler.max_hp = 999
	battler.hp = 999


func test_a_damaging_move_strikes_twice_the_second_a_quarter_as_hard() -> void:
	var battle := _battle([_bond([&"tackle"])], [_mon([&"splash"])])
	var foe := battle.active(1)
	_bulky(foe)
	var events := _play(battle)
	var lost := _losses(events, foe)
	assert_int(lost.size()).is_equal(2)
	assert_int(lost[1]).is_between(lost[0] / 4 - 1, lost[0] / 4 + 1)
	var said := _said(events)
	var banner := said.find("ability parental_bond")
	assert_int(banner).is_greater(-1)
	assert_int(said.count("ability parental_bond")).is_equal(1)
	assert_int(said.find("wg.battle.hit_times")).is_greater(banner)
	assert_int(_value(events, "wg.battle.hit_times", "count")).is_equal(2)
	# Its blows over, its effect gone: the next blows whole.
	var bond := battle.active(0).ability_effect as ParentalBond
	assert_int(bond.blow).is_equal(0)
	var procedure := battle.procedures.procedure_for(_move(&"tackle"))
	assert_int(procedure.struck).is_equal(0)
	assert_int(procedure.strikes).is_equal(1)
	assert_float(bond.mod3_multiplier(battle.active(0), foe, _move(&"tackle"), 1.0)).is_equal(1.0)


func test_a_fixed_damage_strikes_twice_in_full_another_formula_a_quarter() -> void:
	var battle := _battle([_bond([&"sonic_boom", &"psyshock"])], [_mon([&"splash"])])
	var foe := battle.active(1)
	_bulky(foe)
	assert_array(_losses(_play(battle), foe)).is_equal([20, 20])
	var lost := _losses(_play(battle, 1), foe)
	assert_int(lost.size()).is_equal(2)
	assert_int(lost[1]).is_less(lost[0] / 2)


func test_a_status_move_a_multi_hit_or_one_striking_once_strike_alone() -> void:
	var battle := _battle(
		[_bond([&"growl", &"double_kick", &"relic_song", &"explosion"])], [_mon([&"splash"])]
	)
	var foe := battle.active(1)
	_bulky(foe)
	for slot: int in 3:
		var events := _play(battle, slot)
		assert_array(_said(events)).not_contains(["ability parental_bond"])
	assert_int(foe.stages[&"attack"]).is_equal(-1)
	var events := _play(battle, 3)
	assert_int(_losses(events, foe).size()).is_equal(1)
	assert_array(_said(events)).not_contains(["ability parental_bond", "wg.battle.hit_times"])


func test_triple_kick_strikes_its_own_blows_alone() -> void:
	var battle := _battle([_bond([&"triple_kick"])], [_mon([&"splash"])])
	var foe := battle.active(1)
	_bulky(foe)
	battle.active(0).stages[&"accuracy"] = 6
	var events := _play(battle)
	assert_int(_losses(events, foe).size()).is_equal(3)
	assert_array(_said(events)).not_contains(["ability parental_bond"])


func test_beat_up_strikes_again_whole_at_the_second_blow() -> void:
	var battle := _battle([_bond([&"beat_up"]), _mon([&"splash"])], [_mon([&"splash"])])
	var foe := battle.active(1)
	_bulky(foe)
	var events := _play(battle)
	var lost := _losses(events, foe)
	assert_int(lost.size()).is_equal(4)
	assert_int(lost[2]).is_between(lost[0] / 4 - 1, lost[0] / 4 + 1)
	assert_int(_said(events).count("ability parental_bond")).is_equal(1)


func test_sky_drop_and_future_sight_strike_once() -> void:
	var battle := _battle([_bond([&"sky_drop"])], [_mon([&"tackle"], &"leafmon")])
	var foe := battle.active(1)
	_bulky(foe)
	var events := _play(battle)
	assert_object(foe.effect(&"out_of_reach")).is_not_null()
	assert_array(_losses(events, foe)).is_empty()
	events = battle.play_turn()
	assert_int(_losses(events, foe).size()).is_equal(1)
	assert_array(_said(events)).not_contains(["ability parental_bond", "wg.battle.hit_times"])
	battle = _battle([_bond([&"future_sight"])], [_mon([&"splash"])])
	events = _play(battle)
	assert_int(_said(events).count("wg.battle.foresaw")).is_equal(1)
	assert_array(_said(events)).not_contains(["wg.battle.failed", "ability parental_bond"])


func test_echoed_voice_grows_once_a_turn_for_both_blows() -> void:
	var battle := _battle([_bond([&"echoed_voice"])], [_mon([&"splash"])])
	var foe := battle.active(1)
	_bulky(foe)
	var first := _losses(_play(battle), foe)
	var next := _losses(_play(battle), foe)
	assert_int(first.size()).is_equal(2)
	assert_int(next.size()).is_equal(2)
	# 80 power the next turn, not 120: twice as hard, give or take.
	assert_int(next[0]).is_between(first[0] * 2 - 3, first[0] * 2 + 3)


func test_a_spread_move_strikes_twice_only_one_target_standing() -> void:
	var battle := _battle([_bond([&"wide_hit"])], [_mon([&"splash"])])
	_bulky(battle.active(1))
	assert_int(_losses(_play(battle), battle.active(1)).size()).is_equal(2)
	battle = _world.battle(
		[_bond([&"wide_hit"]), _mon([&"splash"])], [_mon([&"splash"]), _mon([&"splash"])]
	)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	battle.start()
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	assert_array(_said(events)).not_contains(["ability parental_bond"])
	assert_int(_losses(events, battle.sides[1][0]).size()).is_equal(1)


func test_its_target_fainting_at_the_first_blow_hit_once_said_no_banner() -> void:
	var battle := _battle([_bond([&"tackle"])], [_mon([&"splash"])])
	var foe := battle.active(1)
	foe.hp = 1
	var events := _play(battle)
	assert_int(_losses(events, foe).size()).is_equal(1)
	assert_array(_said(events)).not_contains(["ability parental_bond"])
	assert_int(_said(events).count("wg.battle.hit_times")).is_equal(1)
	assert_int(_value(events, "wg.battle.hit_times", "count")).is_equal(1)
	assert_bool(_value(events, "wg.battle.hit_times", "plural")).is_false()


func test_its_user_fainting_at_the_first_blow_strikes_no_second() -> void:
	var battle := _battle(
		[_bond([&"tackle"])], [_mon([&"splash"], &"plainmon", {"ability": &"rough_skin"})]
	)
	_move(&"tackle").flags.append(&"contact")
	var own := battle.active(0)
	own.hp = 1
	var foe := battle.active(1)
	var events := _play(battle)
	assert_bool(own.is_alive()).is_false()
	assert_int(_losses(events, foe).size()).is_equal(1)
	assert_array(_said(events)).not_contains(["ability parental_bond"])


func test_its_ability_lost_at_the_first_blow_strikes_no_second() -> void:
	var battle := _battle([_bond([&"tackle"])], [_mon([&"splash"])])
	var foe := battle.active(1)
	_bulky(foe)
	foe.add_effect(Swapping.new())
	var events := _play(battle)
	assert_str(String(battle.active(0).ability)).is_equal("intimidate")
	assert_int(_losses(events, foe).size()).is_equal(1)
	assert_int(_value(events, "wg.battle.hit_times", "count")).is_equal(1)


func test_a_second_only_effect_comes_once_at_the_second_blow() -> void:
	# U-turn: both blows, then the choice of who comes.
	var battle := _battle([_bond([&"u_turn"]), _mon([&"splash"])], [_mon([&"splash"])])
	var foe := battle.active(1)
	_bulky(foe)
	var events := _play(battle)
	assert_int(_losses(events, foe).size()).is_equal(2)
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
	# Fury Cutter: counted once a use.
	battle = _battle([_bond([&"fury_cutter"])], [_mon([&"splash"])])
	_bulky(battle.active(1))
	_play(battle)
	var row: Variant = battle.active(0).effect(&"fury_cutter")
	assert_int(row.uses).is_equal(1)
	# Its target fainting at the first blow: no second, U-turn's user stays.
	battle = _world.battle(
		[_bond([&"u_turn"]), _mon([&"splash"])],
		[_mon([&"splash"]), _mon([&"splash"])],
		1,
		&"trainer"
	)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.active(0).set_basis(&"speed", 500)
	battle.active(1).hp = 1
	var own := battle.active(0)
	_play(battle)
	assert_bool(battle.is_over()).is_false()
	assert_str(String(battle.needs()["kind"])).is_equal("choice")
	assert_object(battle.active(0)).is_same(own)
	# Without Parental Bond, its one blow does it.
	battle = _battle([_mon([&"u_turn"]), _mon([&"splash"])], [_mon([&"splash"])])
	_bulky(battle.active(1))
	_play(battle)
	assert_str(String(battle.needs()["kind"])).is_equal("replace")


func test_knock_off_s_second_blow_still_strong_its_item_knocked_off_once() -> void:
	var battle := _battle(
		[_bond([&"knock_off"])], [_mon([&"splash"], &"plainmon", {"held_item": &"razz_berry"})]
	)
	var foe := battle.active(1)
	_bulky(foe)
	var events := _play(battle)
	var lost := _losses(events, foe)
	assert_int(lost.size()).is_equal(2)
	assert_str(String(foe.held_item)).is_empty()
	var plain := _battle([_bond([&"knock_off"])], [_mon([&"splash"])])
	_bulky(plain.active(1))
	var weaker := _losses(_play(plain), plain.active(1))
	assert_int(lost[1]).is_greater(weaker[1])


func test_its_recoil_comes_once_after_the_second_blow_for_both() -> void:
	var battle := _battle([_bond([&"double_edge"])], [_mon([&"splash"])])
	var own := battle.active(0)
	_bulky(own)
	var foe := battle.active(1)
	_bulky(foe)
	var events := _play(battle)
	var dealt := _losses(events, foe)
	var recoil := _losses(events, own)
	assert_int(recoil.size()).is_equal(1)
	assert_int(recoil[0]).is_equal(floori((dealt[0] + dealt[1]) / _factor(battle)))
	var said := _said(events)
	assert_int(said.find("wg.battle.recoil")).is_greater(said.rfind("ability parental_bond"))


func test_its_recoil_with_no_second_blow_comes_at_once_not_at_the_next_move() -> void:
	var battle := _world.battle(
		[_bond([&"double_edge"])], [_mon([&"splash"]), _mon([&"splash"])], 1, &"trainer"
	)
	battle.config.critical_rates.assign([0])
	battle.start()
	var own := battle.active(0)
	_bulky(own)
	var first := battle.active(1)
	first.hp = 1
	var events := _play(battle)
	assert_bool(first.is_alive()).is_false()
	assert_int(_losses(events, own).size()).is_equal(1)
	assert_int(_value(events, "wg.battle.hit_times", "count")).is_equal(1)
	# The next one's recoil its own blows'.
	var next := battle.active(1)
	assert_object(next).is_not_same(first)
	_bulky(next)
	events = _play(battle)
	var dealt := _losses(events, next)
	assert_int(dealt.size()).is_equal(2)
	assert_int(_losses(events, own)[0]).is_equal(floori((dealt[0] + dealt[1]) / _factor(battle)))


## Double-Edge's recoil factor.
func _factor(battle: WgBattle) -> float:
	return battle.config.recoil_factors.get("double_edge", battle.config.recoil_factor)


func test_natural_gift_s_berry_goes_at_the_first_blow_the_second_as_strong() -> void:
	var battle := _battle([_bond([&"natural_gift"], &"razz_berry")], [_mon([&"splash"], &"flamon")])
	var own := battle.active(0)
	var foe := battle.active(1)
	_bulky(foe)
	var events := _play(battle)
	var lost := _losses(events, foe)
	assert_int(lost.size()).is_equal(2)
	assert_int(lost[0]).is_greater(20)
	assert_int(lost[1]).is_between(lost[0] / 4 - 1, lost[0] / 4 + 1)
	assert_int(_said(events).count("wg.battle.super_effective.wild")).is_equal(2)
	assert_str(String(own.held_item)).is_empty()


func test_natural_gift_s_berry_given_by_symbiosis_at_the_second_blow_is_kept() -> void:
	var battle := _world.battle(
		[
			_bond([&"natural_gift"], &"razz_berry"),
			_mon([&"splash"], &"plainmon", {"ability": &"symbiosis", "held_item": &"razz_berry"})
		],
		[_mon([&"splash"], &"flamon"), _mon([&"splash"])]
	)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	battle.start()
	_bulky(battle.sides[1][0])
	var events := battle.choose(WgBattleChoice.use(0, 1, 0))
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	assert_int(_losses(events, battle.sides[1][0]).size()).is_equal(2)
	assert_str(String(battle.sides[0][0].held_item)).is_equal("razz_berry")
	assert_str(String(battle.sides[0][1].held_item)).is_empty()
