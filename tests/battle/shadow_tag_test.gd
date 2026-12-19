extends GdUnitTestSuite

# Shadow Tag (design 41, batch 41): a foe kept from switching out or
# running away, as Arena Trap.

const World := preload("res://tests/support/battle_world.gd")
const BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(ability := &"", species := &"plainmon") -> WgPokemon:
	return _world.make(species, [&"splash"], 50, {"ability": ability})


## A wild battle started.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.start()
	return battle


## The messages' keys and the banners ("ability shadow_tag").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.what)
	return found


func test_shadow_tag_keeps_a_foe_from_switching_out_its_holder_named() -> void:
	var battle := _battle([_mon(), _mon()], [_mon(&"shadow_tag", &"leafmon")])
	var foe: WgBattler = battle.sides[1][0]
	var events := battle.choose(WgBattleChoice.switch_to(1))
	assert_array(_told(events)).is_equal(["ability shadow_tag", "wg.battle.shadow_tag.wild"])
	assert_str(events[1].values["pokemon"]).is_equal(foe.name())
	assert_str(events[1].values["ability"]).is_equal(
		BattleAbilities.ability_name(battle, &"shadow_tag")
	)
	assert_bool(battle.has_chosen()).is_false()


func test_shadow_tag_keeps_a_foe_from_running_away_as_arena_trap() -> void:
	var battle := _battle([_mon()], [_mon(&"shadow_tag")])
	assert_array(_told(battle.choose(WgBattleChoice.run()))).is_equal(
		["ability shadow_tag", "wg.battle.cant_escape"]
	)
	assert_bool(battle.is_over()).is_false()


func test_shadow_tag_lets_a_ghost_or_another_holder_go() -> void:
	var ghost := _battle([_mon(&"", &"spookmon")], [_mon(&"shadow_tag")])
	assert_array(_told(ghost.choose(WgBattleChoice.run()))).not_contains(
		["ability shadow_tag", "wg.battle.cant_escape"]
	)
	var tagged := _battle([_mon(&"shadow_tag")], [_mon(&"shadow_tag")])
	assert_array(_told(tagged.choose(WgBattleChoice.run()))).not_contains(
		["ability shadow_tag", "wg.battle.cant_escape"]
	)


func test_shadow_tag_holds_only_a_foe_while_on_the_field_and_standing() -> void:
	var battle := _battle([_mon()], [_mon(&"shadow_tag"), _mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var tag := BattleField.ability_of(battle, foe)
	assert_bool(tag.escape_refusal(battle, battle.sides[1][1], false)).is_false()
	assert_bool(tag.escape_refusal(battle, own, true)).is_true()
	foe.position = -1
	assert_bool(tag.escape_refusal(battle, own, true)).is_false()
	foe.position = 0
	foe.hp = 0
	assert_bool(tag.escape_refusal(battle, own, true)).is_false()
