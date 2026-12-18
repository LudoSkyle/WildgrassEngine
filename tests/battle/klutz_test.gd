extends GdUnitTestSuite

# Klutz (design 39, batch 6): its holder's item works not (`active_item()`),
# its effect nor a direct read; it still holds it (Thief takes it).

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const AbilitySuppressed := preload("res://addons/wildgrass/battle/effects/ability_suppressed.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id: StringName in [&"leftovers", &"air_balloon", &"iron_ball"]:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A Plainmon knowing `moves`, with `ability`, holding `item`.
func _mon(moves: Array, ability: StringName, item: StringName) -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"ability": ability, "held_item": item})


## A trainer battle: `own` against `foe`; started, the player's faster,
## nothing said yet.
func _battle(own: WgPokemon, foe: WgPokemon) -> WgBattle:
	var battle := _world.battle([own], [foe], 1, &"trainer")
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's first move: what is said.
func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return World.said(events)


func test_its_item_s_effect_works_not_but_once_klutz_is_suppressed() -> void:
	var battle := _battle(_mon([&"splash"], &"klutz", &"leftovers"), _mon([&"splash"], &"", &""))
	var own: WgBattler = battle.sides[0][0]
	own.hp = own.max_hp / 2
	assert_that(own.active_item(battle)).is_equal(&"")
	assert_object(BattleField.item_of(battle, own)).is_null()
	_turn(battle)
	assert_int(own.hp).is_equal(own.max_hp / 2)
	# Suppressed (Gastro Acid), its Leftovers work again.
	own.add_effect(AbilitySuppressed.new())
	assert_that(own.active_item(battle)).is_equal(&"leftovers")
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.restored_with_item"])
	assert_int(own.hp).is_greater(own.max_hp / 2)
	# Its Klutz back, they work not again.
	own.effects.clear()
	own.hp = own.max_hp / 2
	_turn(battle)
	assert_int(own.hp).is_equal(own.max_hp / 2)


func test_a_direct_read_goes_without_it_too() -> void:
	var battle := _battle(_mon([&"splash"], &"klutz", &"air_balloon"), _mon([&"splash"], &"", &""))
	var own: WgBattler = battle.sides[0][0]
	assert_bool(BattleField.is_grounded(battle, own)).is_true()
	own.add_effect(AbilitySuppressed.new())
	assert_bool(BattleField.is_grounded(battle, own)).is_false()
	# An Iron Ball grounds it not under Klutz.
	battle = _battle(_mon([&"splash"], &"klutz", &"iron_ball"), _mon([&"splash"], &"", &""))
	own = battle.sides[0][0]
	own.types.assign([&"flying"])
	assert_bool(BattleField.is_grounded(battle, own)).is_false()
	own.add_effect(AbilitySuppressed.new())
	assert_bool(BattleField.is_grounded(battle, own)).is_true()


func test_it_still_holds_it_thief_takes_it() -> void:
	var battle := _battle(_mon([&"thief"], &"", &""), _mon([&"splash"], &"klutz", &"leftovers"))
	var said := _turn(battle)
	(
		assert_bool(said.any(func(key: String) -> bool: return key.begins_with("wg.battle.stole")))
		. is_true()
	)
	assert_that(battle.sides[0][0].held_item).is_equal(&"leftovers")
	assert_that(battle.sides[1][0].held_item).is_equal(&"")
