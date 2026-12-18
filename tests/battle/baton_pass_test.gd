extends GdUnitTestSuite

# Baton Pass (design 39): its user leaves, the one coming in takes its
# stages, its confusion and the effects that pass.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const AbilitySuppressed := preload("res://addons/wildgrass/battle/effects/ability_suppressed.gd")
const Embargo := preload("res://addons/wildgrass/battle/effects/embargo.gd")
const FocusEnergy := preload("res://addons/wildgrass/battle/effects/focus_energy.gd")
const Held := preload("res://addons/wildgrass/battle/effects/held.gd")
const LeechSeed := preload("res://addons/wildgrass/battle/effects/leech_seed.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")
const AquaRing := preload("res://addons/wildgrass/battle/effects/aqua_ring.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A started battle, no critical hit, no confusion's self-blow, the
## player's Pokémon faster unless `own_first` is false.
func _battle(own: Array, foe: Array, kind := &"wild", own_first := true) -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.config.confusion_chance = 0
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 6 if own_first else -6
	return battle


## `count` plainmons knowing `moves`, with `ability`.
func _party(moves: Array, count: int, ability := &"") -> Array:
	var party := []
	for _index in count:
		party.append(_world.make(&"plainmon", moves, 50, {"ability": ability}))
	return party


## A turn: the player's `choice`; the keys said.
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return World.keys(events)


func test_the_one_coming_takes_its_stages_and_its_confusion() -> void:
	var battle := _battle(_party([&"baton_pass"], 2), _party([&"splash"], 1))
	var own: WgBattler = battle.sides[0][0]
	var next: WgBattler = battle.sides[0][1]
	own.stages[&"attack"] = 2
	own.stages[&"evasion"] = -1
	BattleStatuses.give_status(battle, own, &"confusion")
	_turn(battle)
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
	var keys := World.keys(battle.replace(1))
	assert_bool(next.on_field()).is_true()
	assert_array([next.stages[&"attack"], next.stages[&"evasion"], next.stages[&"speed"]]).is_equal(
		[2, -1, 6]
	)
	assert_object(next.effect(&"confusion")).is_not_null()
	var go := keys.find_custom(func(key: String) -> bool: return key.begins_with("wg.battle.go"))
	assert_int(keys.find("wg.battle.confused")).is_greater(go)
	assert_int(own.stages[&"attack"]).is_equal(0)


func test_the_effects_that_pass_and_those_that_do_not() -> void:
	var battle := _battle(_party([&"baton_pass"], 2, &"speed_boost"), _party([&"splash"], 1))
	var own: WgBattler = battle.sides[0][0]
	var next: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var seeded := LeechSeed.new(foe, _world.moves.find(&"leech_seed"))
	seeded.position = 1  # Its place, not its seeder's now.
	own.add_effect(seeded)
	own.add_effect(Embargo.new(3))
	own.add_effect(FocusEnergy.new(battle, own))
	own.add_effect(Held.new(foe))
	own.add_effect(Substitute.new(battle, own))
	own.add_effect(HealBlock.new())
	own.add_effect(AquaRing.new())
	_turn(battle)
	# Held by Mean Look, it leaves all the same.
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
	var events := battle.replace(1)
	var seed := next.effect(&"leech_seed") as LeechSeed
	assert_object(seed).is_not_null()
	assert_object(seed.seeder).is_same(foe)
	assert_array([seed.side, seed.position]).is_equal([1, 1])
	# Its turns left (3), one less at this turn's end.
	assert_int(next.effect(&"embargo").counter).is_equal(2)
	assert_object(next.effect(&"focus_energy")).is_not_null()
	assert_object(next.effect(&"aqua_ring")).is_not_null()
	assert_object(next.effect(&"aqua_ring").holder).is_same(next)
	assert_object((next.effect(&"cant_escape") as Held).user).is_same(foe)
	# A new doll, a quarter of its own max HP, shown in its place.
	assert_int((next.effect(&"substitute") as Substitute).hp).is_equal(next.max_hp / 4)
	var shown := events.filter(
		func(event: WgBattleEvent) -> bool:
			return event.kind == &"form" and event.battler == next and event.what == &"substitute"
	)
	assert_int(shown.size()).is_equal(1)
	assert_object(next.effect(&"heal_block")).is_null()
	assert_object(next.effect(&"baton_pass")).is_null()
	assert_array(own.effects).is_empty()


func test_gastro_acid_s_suppression_passes_on() -> void:
	var battle := _battle(_party([&"baton_pass"], 2, &"speed_boost"), _party([&"splash"], 1))
	var own: WgBattler = battle.sides[0][0]
	own.add_effect(AbilitySuppressed.new())
	_turn(battle)
	battle.replace(1)
	var next: WgBattler = battle.sides[0][1]
	assert_that(next.ability).is_equal(&"")
	assert_that(next.own_ability).is_equal(&"speed_boost")


func test_it_fails_with_no_one_to_come_a_wild_one_s_too() -> void:
	var battle := _battle(_party([&"baton_pass"], 1), _party([&"splash"], 1))
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_str(String(battle.needs()["kind"])).is_equal("choice")
	battle = _battle(_party([&"splash"], 1), _party([&"baton_pass"], 1))
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_bool(battle.is_over()).is_false()


func test_a_trainer_s_baton_pass_draws_who_comes_at_once() -> void:
	var battle := _battle(_party([&"splash"], 1), _party([&"baton_pass"], 3), &"trainer", false)
	var first: WgBattler = battle.sides[1][0]
	first.stages[&"defense"] = 3
	_turn(battle)
	var came := battle.active(1)
	assert_object(came).is_not_same(first)
	assert_int(came.stages[&"defense"]).is_equal(3)


func test_a_switch_of_its_own_passes_nothing() -> void:
	var battle := _battle(_party([&"splash"], 2), _party([&"splash"], 1))
	var own: WgBattler = battle.sides[0][0]
	own.stages[&"attack"] = 2
	own.add_effect(Embargo.new(3))
	_turn(battle, WgBattleChoice.switch_to(1))
	var next: WgBattler = battle.sides[0][1]
	assert_bool(next.on_field()).is_true()
	assert_int(next.stages[&"attack"]).is_equal(0)
	assert_object(next.effect(&"embargo")).is_null()


func test_an_effect_ended_but_not_yet_taken_away_passes_not() -> void:
	var battle := _battle(_party([&"baton_pass"], 2), _party([&"splash"], 1))
	var own: WgBattler = battle.sides[0][0]
	var doll := Substitute.new(battle, own)
	own.add_effect(doll)
	doll.kill()
	_turn(battle)
	battle.replace(1)
	var next: WgBattler = battle.sides[0][1]
	assert_object(next.effect(&"substitute")).is_null()
