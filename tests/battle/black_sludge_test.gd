extends GdUnitTestSuite

# Black Sludge (design 39, batch 4).

const World := preload("res://tests/support/battle_world.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var item := WgItem.new()
	item.id = &"black_sludge"
	item.name = "Black Sludge"
	_world.items.register(item)


func after_test() -> void:
	_world.cleanup()


## A wild battle, the player's `species` (with `ability`) holding Black
## Sludge, both using Splash; started, nothing said yet.
func _battle(species: StringName, ability := &"") -> WgBattle:
	var battle := _world.battle(
		[_world.make(species, [&"splash"], 50, {"ability": ability, "held_item": &"black_sludge"})],
		[_world.make(&"plainmon", [&"splash"], 50)],
		1,
		&"wild"
	)
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn: the messages' keys, the banners ("item 0 black_sludge") and the
## HP ("hp 0").
func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind in [&"item", &"ability"]:
			found.append("%s %d %s" % [event.kind, event.battler.side, event.what])
		elif event.kind == &"hp":
			found.append("hp %d" % event.battler.side)
	return found


func test_a_poison_holder_gets_a_sixteenth_back_its_banner_then_its_words() -> void:
	var battle := _battle(&"toximon")
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	var told := _turn(battle)
	var banner := told.find("item 0 black_sludge")
	assert_int(banner).is_greater(-1)
	assert_array(told.slice(banner, banner + 3)).is_equal(
		["item 0 black_sludge", "hp 0", "wg.battle.hp_restored"]
	)
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(1 + maxi(own.max_hp / 16, 1))


func test_a_poison_holder_at_full_hp_or_under_heal_block_nothing() -> void:
	var battle := _battle(&"toximon")
	var own: WgBattler = battle.sides[0][0]
	var told := _turn(battle)
	assert_array(told).not_contains(["item 0 black_sludge", "hp 0"])
	own.hp = 1
	own.add_effect(HealBlock.new())
	told = _turn(battle)
	assert_array(told).not_contains(["item 0 black_sludge", "hp 0", "wg.battle.heal_prevented"])
	assert_int(own.hp).is_equal(1)


func test_another_holder_loses_an_eighth_its_words_no_banner() -> void:
	var battle := _battle(&"plainmon")
	var own: WgBattler = battle.sides[0][0]
	var told := _turn(battle)
	var hurt := told.find("wg.battle.hurt_by_item")
	assert_int(hurt).is_greater(0)
	assert_str(told[hurt - 1]).is_equal("hp 0")
	assert_array(told).not_contains(["item 0 black_sludge"])
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(own.max_hp - own.max_hp / 8)


func test_its_words_name_the_item_and_may_knock_the_holder_out() -> void:
	var battle := _battle(&"plainmon")
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	var said: WgBattleEvent = null
	for event in events:
		if event.kind == &"message" and event.key == "wg.battle.hurt_by_item":
			said = event
	assert_dict(said.values).is_equal({"pokemon": "Plainmon", "item": "Black Sludge"})
	assert_bool(own.is_alive()).is_false()


func test_magic_guard_keeps_its_damage_off() -> void:
	var battle := _battle(&"plainmon", &"magic_guard")
	var own: WgBattler = battle.sides[0][0]
	assert_array(_turn(battle)).not_contains(["wg.battle.hurt_by_item", "hp 0"])
	assert_int(own.hp).is_equal(own.max_hp)


func test_a_poison_type_no_more_is_hurt() -> void:
	var battle := _battle(&"toximon")
	var own: WgBattler = battle.sides[0][0]
	own.types.assign([&"water"])
	_turn(battle)
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(own.max_hp - own.max_hp / 8)


func test_at_least_one_hp_either_way() -> void:
	var battle := _battle(&"plainmon")
	var own: WgBattler = battle.sides[0][0]
	own.max_hp = 7
	own.hp = 7
	_turn(battle)
	assert_int(own.hp).is_equal(6)
	battle = _battle(&"toximon")
	own = battle.sides[0][0]
	own.max_hp = 15
	own.hp = 1
	_turn(battle)
	assert_int(own.hp).is_equal(2)
