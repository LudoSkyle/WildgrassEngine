extends GdUnitTestSuite

# Dream Eater (design 41, batch 1): Absorb's drain, but a target that is
# not asleep is not affected.

const World := preload("res://tests/support/battle_world.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle started, no critical hit: the player's plainmon knowing
## Dream Eater, at 10 HP, against a `foe_species` of level 100 splashing
## about, asleep if `asleep`.
func _battle(asleep: bool, foe_species := &"plainmon") -> WgBattle:
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"dream_eater"])], [_world.make(foe_species, [&"splash"], 100)]
	)
	battle.config.critical_rates.assign([0])
	battle.config.sleep_min = 4
	battle.config.sleep_max = 4
	battle.start()
	battle.sides[0][0].hp = 10
	if asleep:
		Statuses.give_status(battle, battle.sides[1][0], &"sleep")
	battle.events.clear()
	return battle


## A turn, the player's Dream Eater chosen: its events.
func _turn(battle: WgBattle) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.play_turn())
	return events


## The HP events of `battler`, each `[from, to]`.
static func _hp(events: Array[WgBattleEvent], battler: WgBattler) -> Array:
	var found := []
	for event in events:
		if event.kind == &"hp" and event.battler == battler:
			found.append([event.from, event.to])
	return found


func test_it_drains_half_the_damage_of_a_sleeping_target() -> void:
	var battle := _battle(true)
	var events := _turn(battle)
	var lost: Array = _hp(events, battle.sides[1][0])
	assert_int(lost.size()).is_equal(1)
	var dealt: int = lost[0][0] - lost[0][1]
	assert_int(dealt).is_greater(0)
	assert_array(_hp(events, battle.sides[0][0])).is_equal([[10, 10 + dealt / 2]])
	assert_array(World.keys(events)).contains(["wg.battle.drained.wild"])


func test_it_doesn_t_affect_a_target_awake() -> void:
	var battle := _battle(false)
	var events := _turn(battle)
	assert_array(World.keys(events)).contains(["wg.battle.no_effect.wild"])
	assert_array(_hp(events, battle.sides[1][0])).is_empty()
	assert_array(_hp(events, battle.sides[0][0])).is_empty()


func test_a_sleeping_target_its_type_keeps_off_is_not_affected() -> void:
	var battle := _battle(true, &"spookmon")
	_world.moves.find(&"dream_eater").type = &"normal"
	var events := _turn(battle)
	assert_array(World.keys(events)).contains(["wg.battle.no_effect.wild"])
	assert_array(_hp(events, battle.sides[1][0])).is_empty()


func test_heal_block_refuses_it() -> void:
	var battle := _battle(true)
	var own: WgBattler = battle.sides[0][0]
	own.add_effect(HealBlock.new())
	assert_array(battle.usable_moves(own)).is_empty()


func test_acts_asleep_is_true_of_a_sleeping_pokemon_only() -> void:
	var battle := _battle(false)
	var foe: WgBattler = battle.sides[1][0]
	assert_bool(WgBattle.acts_asleep(foe)).is_false()
	foe.status = &"paralysis"
	assert_bool(WgBattle.acts_asleep(foe)).is_false()
	foe.status = &"sleep"
	assert_bool(WgBattle.acts_asleep(foe)).is_true()
