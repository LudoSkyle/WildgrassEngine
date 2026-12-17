extends GdUnitTestSuite

# Tidy Up (design 39, batch 5): its user's Attack and Speed up, then each
# Pokémon on the field freed, its doll gone, the hazards off each side.

const World := preload("res://tests/support/battle_world.gd")
const Spikes := preload("res://addons/wildgrass/battle/effects/spikes.gd")
const StealthRock := preload("res://addons/wildgrass/battle/effects/stealth_rock.gd")
const Mist := preload("res://addons/wildgrass/battle/effects/mist.gd")
const Wall := preload("res://addons/wildgrass/battle/effects/wall.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A trainer battle: a Plainmon knowing `own` against one knowing `foe`;
## started, the foe faster, nothing said yet.
func _battle(own: Array, foe: Array) -> WgBattle:
	var party := [_world.make(&"plainmon", own)]
	var battle := _world.battle(party, [_world.make(&"plainmon", foe)], 1, &"trainer")
	battle.start()
	battle.sides[1][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's move at `index`: what happened.
func _turn(battle: WgBattle, index := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(index)))
	events.append_array(battle.play_turn())
	return events


func test_its_stages_then_its_user_freed_its_side_then_the_foe_s() -> void:
	var battle := _battle([&"tidy_up"], [&"wrap"])
	battle.side_effects[0].append(Spikes.new(0))
	battle.side_effects[0].append(Mist.new(battle, 0))
	battle.side_effects[1].append(StealthRock.new(1))
	battle.side_effects[1].append(Wall.new(battle, &"reflect", 1, 5))
	var said := World.said(_turn(battle))
	var own: WgBattler = battle.sides[0][0]
	assert_int(own.stages[&"attack"]).is_equal(1)
	assert_int(own.stages[&"speed"]).is_equal(1)
	var freed := said.find("wg.battle.freed")
	assert_int(freed).is_greater(said.find("wg.battle.used"))
	var spikes := said.find("wg.battle.spikes.gone")
	assert_int(spikes).is_greater(freed)
	assert_int(said.find("wg.battle.stealth_rock.gone.foe")).is_greater(spikes)
	# Each one's words once: taken out at once, not again at the turn's end.
	assert_int(said.count("wg.battle.spikes.gone")).is_equal(1)
	assert_int(said.count("wg.battle.freed")).is_equal(1)
	assert_object(own.effect(&"bind")).is_null()
	# Mist and Reflect kept.
	assert_array(battle.side_effects[0]).has_size(1)
	assert_array(battle.side_effects[1]).has_size(1)


func test_it_frees_the_foe_too_and_takes_its_user_s_seed() -> void:
	var battle := _battle([&"wrap", &"tidy_up"], [&"leech_seed"])
	_turn(battle)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_object(foe.effect(&"bind")).is_not_null()
	assert_object(own.effect(&"leech_seed")).is_not_null()
	var said := World.said(_turn(battle, 1))
	assert_array(said).contains(["wg.battle.freed.foe"])
	assert_object(foe.effect(&"bind")).is_null()
	assert_object(own.effect(&"leech_seed")).is_null()
	assert_array(said).not_contains(["wg.battle.leech_seed.sapped"])


func test_it_takes_every_doll_away_silently_each_picture_back() -> void:
	var battle := _battle([&"substitute", &"tidy_up"], [&"substitute"])
	_turn(battle)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_object(own.effect(&"substitute")).is_not_null()
	assert_object(foe.effect(&"substitute")).is_not_null()
	var events := _turn(battle, 1)
	assert_object(own.effect(&"substitute")).is_null()
	assert_object(foe.effect(&"substitute")).is_null()
	assert_array(World.said(events)).not_contains(["wg.battle.substitute.faded"])
	# Each one's last picture its own.
	var last := {}
	for event in events:
		if event.kind == &"form":
			last[event.battler] = event.what
	assert_that(last.get(own)).is_equal(&"own")
	assert_that(last.get(foe)).is_equal(&"own")
