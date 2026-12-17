extends GdUnitTestSuite

# Sticky Web (design 39, batch 5): a web on the foes' side, slowing who
# comes in on the ground.

const World := preload("res://tests/support/battle_world.gd")
const StickyWeb := preload("res://addons/wildgrass/battle/effects/sticky_web.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## `count` Plainmons knowing `moves` (with `more`).
func _party(moves: Array, count: int, more := {}) -> Array:
	var party := []
	for _index in count:
		party.append(_world.make(&"plainmon", moves, 50, more))
	return party


## A battle of `kind`: the player's `own` against `foe`; started, the
## player's faster unless `own_first` is false, nothing said yet.
func _battle(own: Array, foe: Array, kind := &"trainer", own_first := true) -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1 if own_first else -1
	battle.events.clear()
	return battle


## A turn, the player's first move used unless forced: what is said.
func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	if not battle.has_chosen():
		events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return World.said(events)


## A sticky web on `side`.
static func _lay(battle: WgBattle, side: int) -> void:
	battle.side_effects[side].append(StickyWeb.new(side))


## The player's first switches to its second: what is said.
static func _switched_in(battle: WgBattle) -> Array[String]:
	battle.choose(WgBattleChoice.switch_to(1))
	return World.said(battle.play_turn())


## The player's Plainmon, then `species` with `more`, against a Plainmon;
## the web on the player's side.
func _coming(species: StringName, more := {}) -> WgBattle:
	var own := [_world.make(&"plainmon", [&"splash"]), _world.make(species, [&"splash"], 50, more)]
	var battle := _battle(own, _party([&"splash"], 1))
	_lay(battle, 0)
	return battle


func test_sticky_web_is_laid_once_on_the_foes_side() -> void:
	var battle := _battle(_party([&"sticky_web"], 1), _party([&"splash"], 1))
	assert_array(_turn(battle)).contains(["wg.battle.sticky_web.foe"])
	assert_array(battle.side_effects[1]).has_size(1)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.sticky_web.foe"])
	assert_array(battle.side_effects[1]).has_size(1)
	assert_array(battle.side_effects[0]).is_empty()
	# The foe's, on the player's side.
	battle = _battle(_party([&"splash"], 1), _party([&"sticky_web"], 1))
	assert_array(_turn(battle)).contains(["wg.battle.sticky_web"])
	assert_array(battle.side_effects[0]).has_size(1)
	assert_array(battle.side_effects[1]).is_empty()


func test_sticky_web_is_laid_whatever_the_foe_does() -> void:
	for move: StringName in [&"protect", &"dig", &"substitute"]:
		var battle := _battle(
			_party([&"sticky_web"], 1), [_world.make(&"plainmon", [move])], &"trainer", false
		)
		assert_array(_turn(battle)).contains(["wg.battle.sticky_web.foe"])
		assert_array(battle.side_effects[1]).has_size(1)


func test_one_coming_in_on_the_ground_is_caught_its_speed_lowered() -> void:
	var battle := _coming(&"plainmon")
	var said := _switched_in(battle)
	var caught := said.find("wg.battle.sticky_web.caught")
	assert_int(caught).is_greater(said.find("send_out plainmon"))
	assert_int(said.find("wg.battle.stat.speed.fell")).is_greater(caught)
	assert_int((battle.sides[0][1] as WgBattler).stages[&"speed"]).is_equal(-1)
	# On the foe's side: nothing.
	battle = _battle(_party([&"splash"], 2), _party([&"splash"], 1))
	_lay(battle, 1)
	assert_array(_switched_in(battle)).not_contains(["wg.battle.sticky_web.caught"])
	assert_int((battle.sides[0][1] as WgBattler).stages[&"speed"]).is_equal(0)
	# A trainer's next, on its side.
	battle = _battle(_party([&"tackle"], 1), _party([&"splash"], 2))
	(battle.sides[1][0] as WgBattler).hp = 1
	_lay(battle, 1)
	assert_array(_turn(battle)).contains(["wg.battle.sticky_web.caught.foe"])
	assert_int((battle.sides[1][1] as WgBattler).stages[&"speed"]).is_equal(-1)


func test_off_the_ground_or_with_heavy_duty_boots_it_is_not_caught() -> void:
	var cases: Array[Array] = [
		[&"birdmon", {}],
		[&"plainmon", {"ability": &"levitate"}],
		[&"plainmon", {"held_item": &"air_balloon"}],
		[&"plainmon", {"held_item": &"heavy_duty_boots"}],
	]
	for case in cases:
		var battle := _coming(case[0], case[1])
		assert_array(_switched_in(battle)).not_contains(["wg.battle.sticky_web.caught"])
		assert_int((battle.sides[0][1] as WgBattler).stages[&"speed"]).is_equal(0)
	# An Iron Ball holds a Flying type down; Magic Guard keeps no stage.
	var held: Array[Array] = [
		[&"birdmon", {"held_item": &"iron_ball"}], [&"plainmon", {"ability": &"magic_guard"}]
	]
	for case in held:
		var battle := _coming(case[0], case[1])
		_switched_in(battle)
		assert_int((battle.sides[0][1] as WgBattler).stages[&"speed"]).is_equal(-1)


func test_clear_body_keeps_its_speed_and_defiant_answers_it() -> void:
	var battle := _coming(&"plainmon", {"ability": &"clear_body"})
	var said := _switched_in(battle)
	assert_int(said.find("wg.battle.stats_not_lowered")).is_greater(
		said.find("wg.battle.sticky_web.caught")
	)
	assert_int((battle.sides[0][1] as WgBattler).stages[&"speed"]).is_equal(0)
	battle = _coming(&"plainmon", {"ability": &"defiant"})
	_switched_in(battle)
	var coming: WgBattler = battle.sides[0][1]
	assert_int(coming.stages[&"speed"]).is_equal(-1)
	assert_int(coming.stages[&"attack"]).is_equal(2)
