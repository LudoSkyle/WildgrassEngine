extends GdUnitTestSuite

# The healing berries (design 39): eaten once low after a blow or at a
# turn's end, their HP through `heal()` (Heal Block), the confusing ones,
# Enigma Berry, and what keeps them uneaten.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")
const HealingBerry := preload("res://addons/wildgrass/battle/items/healing_berry.gd")

const BERRIES: Array[StringName] = [
	&"oran_berry",
	&"sitrus_berry",
	&"berry_juice",
	&"figy_berry",
	&"wiki_berry",
	&"mago_berry",
	&"aguav_berry",
	&"iapapa_berry",
	&"enigma_berry",
]

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id in BERRIES:
		var item := WgItem.new()
		item.id = id
		item.kind = &"heal"
		item.name = String(id).capitalize()
		item.battle_usable = true
		item.data = {"berry": {}, "hp": 10}
		_world.items.register(item)
	var modest := WgNature.new()
	modest.id = &"modest"
	modest.number = 1
	modest.disliked_flavor = &"spicy"
	_world.natures.register(modest)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle: the player's Pokémon knowing `moves` (`ability`), the
## foe of level 100 knowing Splash, holding `berry`, with `more`; started,
## no critical hit, the player's faster, nothing said yet.
func _battle(
	berry: StringName, more := {}, moves: Array = [&"splash", &"tackle"], ability := &""
) -> WgBattle:
	var held := {"held_item": berry}
	held.merge(more)
	var own := _world.make(&"plainmon", moves, 50, {"ability": ability})
	var battle := _world.battle([own], [_world.make(&"plainmon", [&"splash"], 100, held)], 1)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 6
	battle.events.clear()
	return battle


func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return World.said(events)


## The foe at `hp`, a turn of Splash played: what is said.
func _ended_at(battle: WgBattle, hp: int) -> Array[String]:
	battle.active(1, 0).hp = hp
	return _turn(battle)


func test_each_gives_its_hp_at_a_turn_s_end_once_low_with_its_words_used_up() -> void:
	for case: Array in [
		[&"oran_berry", {}, 10],
		[&"berry_juice", {}, 20],
		[&"sitrus_berry", {}, 4],
		[&"figy_berry", {}, 3],
	]:
		var battle := _battle(case[0], case[1])
		var foe := battle.active(1, 0)
		var low := foe.max_hp / 4
		var said := _ended_at(battle, low)
		var gain: int = (
			case[2] if case[0] in [&"oran_berry", &"berry_juice"] else foe.max_hp / case[2]
		)
		assert_int(foe.hp).override_failure_message(str(case)).is_equal(low + gain)
		assert_array(said).contains(["wg.battle.restored_with_item.wild"])
		assert_str(String(foe.held_item)).is_empty()
		assert_object(foe.effect(&"confusion")).is_null()


func test_it_is_eaten_at_half_its_hp_a_confusing_one_at_a_quarter_or_half_with_gluttony() -> void:
	for case: Array in [
		[&"oran_berry", &"", 2, true],
		[&"figy_berry", &"", 2, false],
		[&"figy_berry", &"", 4, true],
		[&"figy_berry", &"gluttony", 2, true],
	]:
		var battle := _battle(case[0], {"ability": case[1]})
		var foe := battle.active(1, 0)
		_ended_at(battle, foe.max_hp / case[2])
		var eaten := String(foe.held_item).is_empty()
		assert_bool(eaten).override_failure_message(str(case)).is_equal(case[3])
	var above := _battle(&"oran_berry")
	var full := above.active(1, 0)
	_ended_at(above, full.max_hp / 2 + 1)
	assert_str(String(full.held_item)).is_equal("oran_berry")
	var half := _battle(&"oran_berry")
	var even := half.active(1, 0)
	even.max_hp -= even.max_hp % 2
	_ended_at(half, even.max_hp / 2)
	assert_str(String(even.held_item)).is_empty()


func test_a_berry_the_game_does_not_list_stays_held() -> void:
	_world.cleanup()
	_world = World.new(self)
	var battle := _battle(&"oran_berry", {"ability": &"cheek_pouch"})
	var foe := battle.active(1, 0)
	var said := _ended_at(battle, 10)
	assert_int(foe.hp).is_equal(10)
	assert_array(said).not_contains(["wg.battle.restored_with_item.wild", "ability plainmon"])
	assert_str(String(foe.held_item)).is_equal("oran_berry")


func test_a_blow_leaving_its_holder_low_makes_it_eat_at_once() -> void:
	var battle := _battle(&"oran_berry")
	var foe := battle.active(1, 0)
	foe.hp = foe.max_hp / 2 + 1
	var said := _turn(battle, 1)
	var eaten := said.find("wg.battle.restored_with_item.wild")
	assert_int(eaten).is_greater(said.find("wg.battle.used"))
	assert_int(eaten).is_less(said.find("wg.battle.used.wild"))
	assert_str(String(foe.held_item)).is_empty()


func test_its_holder_s_own_blow_leaves_it_to_the_turn_s_end() -> void:
	var own := _world.make(&"plainmon", [&"tackle"], 50, {"held_item": &"oran_berry"})
	var battle := _world.battle([own], [_world.make(&"plainmon", [&"splash"], 100)], 1)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 6
	var holder := battle.active(0, 0)
	holder.hp = 1
	var said := _turn(battle)
	assert_int(said.find("wg.battle.restored_with_item")).is_greater(
		said.find("wg.battle.used.wild")
	)
	assert_str(String(holder.held_item)).is_empty()


func test_a_disliked_flavor_confuses_its_holder_after_the_heal() -> void:
	for nature: StringName in [&"modest", &"hardy"]:
		var battle := _battle(&"figy_berry", {"nature": nature})
		var foe := battle.active(1, 0)
		var said := _ended_at(battle, 1)
		var confused := foe.effect(&"confusion") != null
		assert_bool(confused).override_failure_message(str(nature)).is_equal(nature == &"modest")
		if confused:
			assert_int(said.find("wg.battle.confused.wild")).is_greater(
				said.find("wg.battle.restored_with_item.wild")
			)
	var wiki := _battle(&"wiki_berry", {"nature": &"modest"})
	_ended_at(wiki, 1)
	assert_object(wiki.active(1, 0).effect(&"confusion")).is_null()


func test_ripen_doubles_it_enigma_berry_s_too() -> void:
	var battle := _battle(&"oran_berry", {"ability": &"ripen"})
	var foe := battle.active(1, 0)
	_ended_at(battle, 10)
	assert_int(foe.hp).is_equal(30)
	var sitrus := _battle(&"sitrus_berry", {"ability": &"ripen"})
	var holder := sitrus.active(1, 0)
	_ended_at(sitrus, 1)
	assert_int(holder.hp).is_equal(1 + holder.max_hp * 2 / 4)
	var enigma := _battle(&"enigma_berry", {"ability": &"ripen"})
	var eater := enigma.active(1, 0)
	var effect := BattleField.item_of(enigma, eater) as HealingBerry
	assert_int(effect.healed()).is_equal(eater.max_hp * 2 / 4)


func test_under_heal_block_it_is_eaten_its_hp_not_given_as_the_reference() -> void:
	var battle := _battle(&"oran_berry")
	var foe := battle.active(1, 0)
	foe.add_effect(HealBlock.new())
	var said := _ended_at(battle, 10)
	assert_int(foe.hp).is_equal(10)
	assert_array(said).contains(["wg.battle.heal_prevented.wild"])
	assert_array(said).not_contains(["wg.battle.restored_with_item.wild"])
	assert_str(String(foe.held_item)).is_empty()


func test_a_foe_with_unnerve_or_as_one_keeps_it_uneaten() -> void:
	for ability: StringName in [&"unnerve", &"as_one"]:
		var battle := _battle(&"oran_berry", {}, [&"splash"], ability)
		var foe := battle.active(1, 0)
		_ended_at(battle, 10)
		assert_int(foe.hp).override_failure_message(str(ability)).is_equal(10)
		assert_str(String(foe.held_item)).is_equal("oran_berry")


func test_cheek_pouch_heals_its_eater_too() -> void:
	var battle := _battle(&"oran_berry", {"ability": &"cheek_pouch"})
	var foe := battle.active(1, 0)
	var said := _ended_at(battle, 10)
	assert_int(foe.hp).is_equal(20 + foe.max_hp / 3)
	assert_array(said).contains(["ability plainmon"])


func test_pluck_s_blow_leaves_it_for_pluck() -> void:
	var battle := _battle(&"oran_berry", {}, [&"pluck"])
	var foe := battle.active(1, 0)
	foe.hp = foe.max_hp / 2 + 1
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.restored_with_item.wild"])
	assert_array(said).contains(["wg.battle.ate_berry"])


func test_enigma_berry_is_eaten_after_a_super_effective_blow_only() -> void:
	var held := {"held_item": &"enigma_berry"}
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"splash", &"tackle", &"water_gun"])],
		[_world.make(&"flamon", [&"splash"], 100, held)],
		1
	)
	battle.config.critical_rates.assign([0])
	battle.start()
	var foe := battle.active(1, 0)
	_turn(battle, 1)
	assert_str(String(foe.held_item)).is_equal("enigma_berry")
	_ended_at(battle, 5)
	assert_str(String(foe.held_item)).is_equal("enigma_berry")
	foe.hp = foe.max_hp
	var said := _turn(battle, 2)
	assert_array(said).contains(["wg.battle.restored_with_item.wild"])
	assert_str(String(foe.held_item)).is_empty()
	var own := _world.make(&"plainmon", [&"water_gun"], 50, held)
	var hitting := _world.battle([own], [_world.make(&"flamon", [&"splash"], 100)], 1)
	hitting.config.critical_rates.assign([0])
	hitting.start()
	_turn(hitting)
	assert_str(String(hitting.active(0, 0).held_item)).is_equal("enigma_berry")


func test_a_one_hit_knockout_held_back_leaves_enigma_berry_uneaten() -> void:
	var held := {"held_item": &"enigma_berry"}
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"guillotine"], 100)],
		[_world.make(&"flamon", [&"endure"], 100, held)],
		1
	)
	battle.config.ohko_chance = 100
	battle.start()
	var foe := battle.active(1, 0)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.endured.wild"])
	assert_int(foe.hp).is_equal(1)
	assert_str(String(foe.held_item)).is_equal("enigma_berry")


## A plainmon knowing Pluck (`more`) against a level-100 foe holding
## `berry` (`foe_more`), started, the player's faster.
func _plucked(berry: StringName, more := {}, foe_more := {}) -> WgBattle:
	var held := {"held_item": berry}
	held.merge(foe_more)
	var own := _world.make(&"plainmon", [&"pluck"], 50, more)
	var battle := _world.battle([own], [_world.make(&"plainmon", [&"splash"], 100, held)], 1)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 6
	return battle


func test_a_plucked_healing_berry_heals_its_user_by_its_own_rule() -> void:
	var battle := _plucked(&"figy_berry", {"nature": &"modest"})
	var user := battle.active(0, 0)
	user.hp = user.max_hp - user.max_hp / 3 - 1
	var said := _turn(battle)
	assert_int(user.hp).is_equal(user.max_hp - 1)
	var eaten := said.find("wg.battle.ate_berry")
	assert_int(said.find("wg.battle.restored_with_item")).is_greater(eaten)
	assert_int(said.find("wg.battle.confused")).is_greater(
		said.find("wg.battle.restored_with_item")
	)
	assert_str(String(battle.active(1, 0).held_item)).is_empty()


func test_a_plucked_berry_heals_whatever_the_hp_unnerve_or_not_with_ripen() -> void:
	var battle := _plucked(&"oran_berry", {"ability": &"ripen"}, {"ability": &"unnerve"})
	var user := battle.active(0, 0)
	user.hp = user.max_hp - 25
	_turn(battle)
	assert_int(user.hp).is_equal(user.max_hp - 5)
	var full := _plucked(&"sitrus_berry")
	var said := _turn(full)
	assert_array(said).contains(["wg.battle.ate_berry"])
	assert_array(said).not_contains(["wg.battle.restored_with_item"])
	assert_str(String(full.active(1, 0).held_item)).is_empty()


func test_a_plucked_enigma_berry_heals_with_no_super_effective_blow() -> void:
	var battle := _plucked(&"enigma_berry")
	var user := battle.active(0, 0)
	user.hp = 1
	_turn(battle)
	assert_int(user.hp).is_equal(1 + user.max_hp / 4)


func test_the_plucker_s_own_item_stays_but_the_same_berry_as_the_reference() -> void:
	var other := _plucked(&"oran_berry", {"held_item": &"sitrus_berry"})
	_turn(other)
	assert_str(String(other.active(0, 0).held_item)).is_equal("sitrus_berry")
	var same := _plucked(&"oran_berry", {"held_item": &"oran_berry"})
	same.active(0, 0).hp = same.active(0, 0).max_hp
	_turn(same)
	assert_str(String(same.active(0, 0).held_item)).is_empty()
