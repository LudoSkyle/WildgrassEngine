extends GdUnitTestSuite

# Abilities reaching allies (design 41, batch 31): the allies' abilities
# asked with a battler's effects, Dark Aura, Fairy Aura, Aura Break and
# Victory Star.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id: StringName in [&"dark", &"fairy"]:
		var type := WgType.new()
		type.id = id
		type.name = String(id)
		_world.types.register(type)
		var move := WgMove.new()
		move.id = StringName(String(id) + "_blow")
		move.type = id
		move.category = WgMove.Category.SPECIAL
		move.power = 40
		move.accuracy = 100
		move.pp = 10
		_world.moves.register(move)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(ability := &"", species := &"plainmon") -> WgPokemon:
	return _world.make(species, [&"splash"], 50, {"ability": ability})


## A wild battle (a double if `double`) started; its start's events kept in
## `battle.events`.
func _battle(own: Array, foe: Array, double := false) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.setup.double = double
	battle.events.append_array(battle.start())
	return battle


## The factor the effects asked give `move`'s power from `user` on `target`.
static func _power(battle: WgBattle, user: WgBattler, target: WgBattler, id: StringName) -> float:
	var move := battle.moves.find(id)
	var factor := 1.0
	for effect in battle.each_effects([user, target]):
		factor *= effect.base_power_multiplier(user, target, move, move.power)
	return factor


static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.what)
	return found


# --- Allies' abilities ----------------------------------------------------------------


func test_a_battler_s_effects_take_its_allies_abilities_that_reach_allies_once() -> void:
	var battle := _battle(
		[_mon(), _mon(&"victory_star"), _mon(&"fairy_aura")], [_mon(), _mon(&"dark_aura")], true
	)
	var own: WgBattler = battle.sides[0][0]
	var star: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var dark: WgBattler = battle.sides[1][1]
	var asked := battle.each_effects([own, foe])
	var star_effect := BattleField.ability_of(battle, star)
	var dark_effect := BattleField.ability_of(battle, dark)
	assert_array(asked).contains([star_effect, dark_effect])
	assert_int(asked.count(star_effect)).is_equal(1)
	# The bench's are not asked; an ally asked itself is asked once.
	assert_array(asked).not_contains([BattleField.ability_of(battle, battle.sides[0][2])])
	assert_int(battle.each_effects([own, star]).count(star_effect)).is_equal(1)
	# A battler off the field takes no ally's.
	assert_array(battle.each_effects([battle.sides[0][2]])).not_contains([star_effect])


func test_in_a_triple_an_ally_of_two_asked_is_asked_once() -> void:
	var battle := _world.battle(
		[_mon(), _mon(&"victory_star"), _mon()], [_mon(), _mon(), _mon()], 1, &"wild"
	)
	battle.setup.double = true
	battle.setup.triple = true
	battle.start()
	var star := BattleField.ability_of(battle, battle.sides[0][1])
	var asked := battle.each_effects([battle.sides[0][0], battle.sides[0][2]])
	assert_int(asked.count(star)).is_equal(1)


func test_an_ally_s_ability_that_does_not_reach_allies_is_not_asked() -> void:
	var battle := _battle([_mon(), _mon(&"intimidate")], [_mon(), _mon()], true)
	var partner := BattleField.ability_of(battle, battle.sides[0][1])
	assert_array(battle.each_effects([battle.sides[0][0]])).not_contains([partner])


# --- The auras ------------------------------------------------------------------------


func test_each_aura_shows_its_banner_and_words_as_its_holder_comes_in() -> void:
	for case: Array in [
		[&"dark_aura", "wg.battle.dark_aura"],
		[&"fairy_aura", "wg.battle.fairy_aura"],
		[&"aura_break", "wg.battle.aura_break"]
	]:
		var battle := _battle([_mon(case[0])], [_mon()])
		var said := _told(battle.events)
		var banner := said.find("ability %s" % case[0])
		assert_array(said.slice(banner, banner + 2)).contains_exactly(
			["ability %s" % case[0], case[1]]
		)
		var wild := _battle([_mon()], [_mon(case[0])])
		assert_array(_told(wild.events)).contains([case[1] + ".wild"])


func test_an_aura_says_nothing_as_its_partner_comes_in() -> void:
	var battle := _battle([_mon(), _mon(&"dark_aura"), _mon()], [_mon(), _mon()], true)
	battle.events.clear()
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.switch_to(2)))
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	assert_object(battle.sides[0][0]).is_not_same(battle.sides[0][2])
	var said := _told(events)
	assert_array(said).contains(["wg.battle.go"])
	assert_array(said).not_contains(["ability dark_aura", "wg.battle.dark_aura"])


func test_an_aura_strengthens_its_type_by_a_third_whoever_holds_it_on_the_field() -> void:
	var battle := _battle([_mon(&"dark_aura")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_float(_power(battle, own, foe, &"dark_blow")).is_equal_approx(1.33, 0.0001)
	assert_float(_power(battle, foe, own, &"dark_blow")).is_equal_approx(1.33, 0.0001)
	assert_float(_power(battle, own, foe, &"fairy_blow")).is_equal(1.0)
	assert_float(_power(battle, own, foe, &"tackle")).is_equal(1.0)
	# Each aura on the field asked strengthens, the other kind too, as the
	# reference's.
	var both := _battle([_mon(&"dark_aura")], [_mon(&"fairy_aura")])
	var user: WgBattler = both.sides[0][0]
	assert_float(_power(both, user, both.sides[1][0], &"fairy_blow")).is_equal_approx(
		1.33 * 1.33, 0.0001
	)


func test_an_ally_s_aura_strengthens_its_partner_s_move() -> void:
	var battle := _battle([_mon(), _mon(&"dark_aura")], [_mon(), _mon()], true)
	var own: WgBattler = battle.sides[0][0]
	assert_float(_power(battle, own, battle.sides[1][0], &"dark_blow")).is_equal_approx(
		1.33, 0.0001
	)


func test_two_holders_on_the_field_strengthen_twice_as_the_reference() -> void:
	var battle := _battle([_mon(&"dark_aura"), _mon(&"dark_aura")], [_mon(), _mon()], true)
	var own: WgBattler = battle.sides[0][0]
	assert_float(_power(battle, own, battle.sides[1][0], &"dark_blow")).is_equal_approx(
		1.33 * 1.33, 0.0001
	)


func test_aura_break_anywhere_weakens_an_aura_s_type_and_alone_does_nothing() -> void:
	var battle := _battle([_mon(&"fairy_aura")], [_mon(), _mon(&"aura_break")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_float(_power(battle, own, foe, &"fairy_blow")).is_equal(0.75)
	assert_float(_power(battle, own, foe, &"dark_blow")).is_equal(1.0)
	var alone := _battle([_mon(&"aura_break")], [_mon()])
	var breaker: WgBattler = alone.sides[0][0]
	assert_float(_power(alone, breaker, alone.sides[1][0], &"dark_blow")).is_equal(1.0)


func test_an_aura_on_the_bench_counts_only_through_a_holder_on_the_field() -> void:
	var battle := _battle([_mon(), _mon(&"dark_aura")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_float(_power(battle, own, foe, &"dark_blow")).is_equal(1.0)
	var broken := _battle([_mon(&"aura_break"), _mon(&"dark_aura")], [_mon()])
	var breaker: WgBattler = broken.sides[0][0]
	assert_float(_power(broken, breaker, broken.sides[1][0], &"dark_blow")).is_equal(0.75)


# --- Victory Star -----------------------------------------------------------------------


func test_victory_star_raises_its_side_s_accuracy_by_a_tenth() -> void:
	var battle := _battle([_mon(), _mon(&"victory_star")], [_mon(), _mon()], true)
	var own: WgBattler = battle.sides[0][0]
	var star: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var move := battle.moves.find(&"tackle")
	var plain := BattleFormulas.chance_of_hit(battle, foe, own, move)
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, move)).is_equal_approx(
		plain * 1.1, 0.0001
	)
	assert_float(BattleFormulas.chance_of_hit(battle, star, foe, move)).is_equal_approx(
		plain * 1.1, 0.0001
	)
	assert_float(BattleFormulas.chance_of_hit(battle, foe, star, move)).is_equal(plain)
