extends GdUnitTestSuite

# Rough Skin and Iron Barbs (design 39, batch 5); Pluck's user knocked out
# by them eats nothing.

const World := preload("res://tests/support/battle_world.gd")

const ABILITIES: Array[StringName] = [&"rough_skin", &"iron_barbs"]

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var berry := WgItem.new()
	berry.id = &"oran_berry"
	berry.kind = &"heal"
	berry.name = "Oran Berry"
	berry.battle_usable = true
	berry.data = {"berry": {}, "hp": 10}
	_world.items.register(berry)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle: the player's Plainmon knowing `moves` (with `more`)
## against a Toximon with `ability` holding `item`, using Splash; started,
## the player's faster.
func _battle(moves: Array, ability: StringName, more := {}, item := &"") -> WgBattle:
	var battle := _world.battle(
		[_world.make(&"plainmon", moves, 50, more)],
		[_world.make(&"toximon", [&"splash"], 50, {"ability": ability, "held_item": item})],
		1,
		&"wild"
	)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's first move used: what is said and shown.
func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return World.said(events)


func test_a_contact_move_s_user_loses_an_eighth_after_the_banner() -> void:
	for ability in ABILITIES:
		var battle := _battle([&"jab"], ability)
		var own: WgBattler = battle.sides[0][0]
		var said := _turn(battle)
		var banner := said.find("ability toximon")
		assert_int(banner).is_greater(0)
		assert_array(said.slice(banner - 1, banner + 3)).is_equal(
			["hp toximon", "ability toximon", "hp plainmon", "wg.battle.rough_skin"]
		)
		@warning_ignore("integer_division")
		assert_int(own.hp).is_equal(own.max_hp - own.max_hp / 8)


func test_a_wild_user_s_line_is_the_wild_one_at_least_one_hp() -> void:
	var battle := _world.battle(
		[_world.make(&"toximon", [&"splash"], 50, {"ability": &"rough_skin"})],
		[_world.make(&"plainmon", [&"jab"], 50)],
		1,
		&"wild"
	)
	battle.start()
	var foe: WgBattler = battle.sides[1][0]
	foe.max_hp = 7
	foe.hp = 7
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.rough_skin.wild"])
	assert_int(foe.hp).is_equal(6)


func test_no_contact_its_holder_s_own_blow_or_a_user_with_magic_guard_nothing() -> void:
	var battle := _battle([&"tackle"], &"rough_skin")
	var own: WgBattler = battle.sides[0][0]
	assert_array(_turn(battle)).not_contains(["ability toximon", "wg.battle.rough_skin"])
	assert_int(own.hp).is_equal(own.max_hp)
	battle = _battle([&"jab"], &"", {"ability": &"rough_skin"})
	own = battle.sides[0][0]
	assert_array(_turn(battle)).not_contains(["wg.battle.rough_skin"])
	assert_int(own.hp).is_equal(own.max_hp)
	battle = _battle([&"jab"], &"rough_skin", {"ability": &"magic_guard"})
	own = battle.sides[0][0]
	assert_array(_turn(battle)).not_contains(["ability toximon", "wg.battle.rough_skin"])
	assert_int(own.hp).is_equal(own.max_hp)


func test_it_may_knock_the_user_out_and_works_from_a_holder_knocked_out() -> void:
	var battle := _battle([&"jab"], &"iron_barbs")
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	var said := _turn(battle)
	assert_bool(own.is_alive()).is_false()
	assert_int(said.find("faint plainmon")).is_greater(said.find("wg.battle.rough_skin"))
	assert_int(said.find("wg.battle.rough_skin")).is_greater(-1)
	battle = _battle([&"jab"], &"rough_skin")
	own = battle.sides[0][0]
	battle.sides[1][0].hp = 1
	assert_array(_turn(battle)).contains(["wg.battle.rough_skin"])
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(own.max_hp - own.max_hp / 8)


func test_pluck_s_user_knocked_out_by_it_eats_nothing() -> void:
	var battle := _battle([&"pluck"], &"rough_skin", {}, &"oran_berry")
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	var said := _turn(battle)
	assert_bool(own.is_alive()).is_false()
	assert_array(said).not_contains(["wg.battle.ate_berry"])
	assert_str(String(battle.sides[1][0].held_item)).is_equal("oran_berry")
	# Standing after its blow, it eats the berry.
	battle = _battle([&"pluck"], &"rough_skin", {}, &"oran_berry")
	assert_array(_turn(battle)).contains(["wg.battle.ate_berry"])
