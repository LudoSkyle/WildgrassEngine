extends GdUnitTestSuite

# A trainer fighting beside the player in the logic (feature 33, step 8):
# its Pokémon in the second place, its own mind and bag, replaced from its
# own; the player choosing for their own alone, losing once their own are
# down, gaining alone. On the screen: double_trainers_screen_test.gd.

const World := preload("res://tests/support/battle_world.gd")
const BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const ScreenTrainer := preload("res://addons/wildgrass/battle/battle_screen_trainer.gd")
const BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")
const BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _trainer(title: String, name: String, ai := 0) -> WgTrainer:
	var trainer := WgTrainer.new()
	trainer.id = StringName(name.to_lower())
	trainer.title = title
	trainer.name = name
	trainer.money = 10
	trainer.ai = ai
	return trainer


func _team(species: Array, known: Array, level: int) -> Array:
	var made := []
	for id: StringName in species:
		made.append(_world.make(id, known, level))
	return made


## The player's `own` and Lou's `beside` against Amy's `foe`, a double.
func _beside(own: Array, beside: Array, foe: Array, ally_bag := {}) -> WgBattle:
	var setup := WgBattleSetup.wild(own + beside, foe)
	setup.kind = &"trainer"
	setup.double = true
	setup.player = "Red"
	setup.trainers.assign([_trainer("Twins", "Amy")])
	setup.trainer_bags.assign([{}])
	setup.allies.assign([_trainer("Ace", "Lou", 4)])
	setup.ally_bags.assign([ally_bag])
	for index in own.size() + beside.size():
		setup.trainer_indexes[0].append(0 if index < own.size() else 1)
	var battle := _world.battles.create(setup)
	battle.seed_all(1)
	battle.config.random_min = 100
	battle.config.critical_rates.assign([0])
	return battle


func _message(events: Array[WgBattleEvent], key: String) -> WgBattleEvent:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event
	return null


func test_the_player_s_first_and_the_ally_s_first_come_each_said_by_its_own() -> void:
	var battle := _beside(
		_team([&"plainmon", &"leafmon"], [&"splash"], 50),
		_team([&"aquamon"], [&"splash"], 50),
		_team([&"flamon", &"icemon"], [&"splash"], 5)
	)
	var events := battle.start()
	var said := World.said(events)
	(
		assert_array(said.slice(said.find("send_out plainmon")))
		. is_equal(
			[
				"send_out plainmon",
				"send_out aquamon",
				"wg.battle.player.sent_out",
				"wg.battle.trainer.sent_out",
			]
		)
	)
	assert_dict(_message(events, "wg.battle.player.sent_out").values).is_equal(
		{"player": "Red", "pokemon": "Plainmon"}
	)
	assert_dict(_message(events, "wg.battle.trainer.sent_out").values).is_equal(
		{"title": "Ace", "name": "Lou", "pokemon": "Aquamon"}
	)
	# One box, the ally's line under the player's.
	assert_str(_message(events, "wg.battle.player.sent_out").what).is_empty()
	assert_str(_message(events, "wg.battle.trainer.sent_out").what).is_equal("joined")
	assert_object(battle.active(0, 1).pokemon.species).is_equal(&"aquamon")
	# The ally's is seen in the Pokédex as it comes.
	assert_bool(_world.pokedex.is_seen(&"aquamon")).is_true()


func test_the_player_chooses_for_their_own_alone_the_ally_s_mind_chooses_its_own() -> void:
	var battle := _beside(
		_team([&"plainmon", &"leafmon"], [&"splash"], 50),
		_team([&"aquamon", &"birdmon"], [&"tackle"], 50),
		_team([&"flamon", &"icemon"], [&"splash"], 5)
	)
	battle.start()
	assert_object(battle.needs()["battler"]).is_same(battle.active(0, 0))
	battle.choose(WgBattleChoice.use(0))
	assert_bool(battle.has_chosen()).is_true()
	var events := battle.play_turn()
	assert_array(World.keys(events)).contains(["wg.battle.used"])
	var used: Array = events.filter(
		func(event: WgBattleEvent) -> bool:
			return event.kind == &"message" and event.key == "wg.battle.used"
	)
	(
		assert_bool(
			used.any(func(event: WgBattleEvent) -> bool: return event.values["move"] == "Tackle")
		)
		. is_true()
	)
	# The ally's own, on its bench, cannot be switched in by the player.
	battle.choose(WgBattleChoice.switch_to(3))
	assert_bool(battle.has_chosen()).is_false()


func test_the_ally_s_fallen_is_replaced_by_its_own_the_player_s_by_the_player() -> void:
	var battle := _beside(
		_team([&"plainmon", &"leafmon"], [&"splash"], 50),
		_team([&"aquamon", &"birdmon", &"icemon"], [&"splash"], 50),
		_team([&"flamon", &"icemon"], [&"splash"], 5)
	)
	battle.start()
	battle.active(0, 1).hp = 0
	battle.choose(WgBattleChoice.use(0))
	var events := battle.play_turn()
	var came := battle.active(0, 1)
	assert_int(came.trainer_index).is_equal(1)
	assert_object(came.pokemon.species).is_not_equal(&"aquamon")
	# The ally's still on its bench.
	var bench: WgBattler = battle.sides[0][3 if battle.sides[0][4] == came else 4]
	assert_str(_message(events, "wg.battle.trainer.sent_out").values["name"]).is_equal("Lou")
	assert_str(battle.needs()["kind"]).is_equal("choice")
	# The player's own fallen: theirs replace it, not the ally's.
	battle.active(0, 0).hp = 0
	assert_dict(battle.needs()).is_equal({"kind": &"replace", "position": 0})
	assert_array(battle.replace(bench.party_index)).is_empty()
	assert_array(World.said(battle.replace(1))).contains(["send_out leafmon"])
	# The ally's switched: its trainer's words, not the player's.
	battle.events.clear()
	battle._switch(came, bench)
	assert_array(World.keys(battle.events)).is_equal(
		["wg.battle.trainer.withdrew", "wg.battle.trainer.sent_out"]
	)
	# Fainting costs the ally's no friendship.
	bench.pokemon.friendship = 100
	battle._faint(bench)
	assert_int(bench.pokemon.friendship).is_equal(100)


func test_lost_once_the_player_s_own_are_down_whatever_the_ally_has() -> void:
	var battle := _beside(
		_team([&"plainmon"], [&"splash"], 50),
		_team([&"aquamon", &"birdmon"], [&"splash"], 50),
		_team([&"flamon", &"icemon"], [&"splash"], 5)
	)
	battle.start()
	# The ally's all down: the battle goes on.
	for at: int in [1, 2]:
		var ally_s: WgBattler = battle.sides[0][at]
		ally_s.hp = 0
	BattleEnd.check_over(battle)
	assert_str(battle.result).is_empty()
	for at: int in [1, 2]:
		var ally_s: WgBattler = battle.sides[0][at]
		ally_s.hp = 1
	battle.active(0, 0).hp = 0
	BattleEnd.check_over(battle)
	assert_str(battle.result).is_equal("lost")


func test_an_ally_that_may_win_alone_fights_on_once_the_player_s_own_are_down() -> void:
	var battle := _beside(
		_team([&"plainmon"], [&"splash"], 50),
		_team([&"aquamon"], [&"tackle"], 100),
		_team([&"flamon", &"icemon"], [&"splash"], 2)
	)
	battle.setup.ally_can_win = true
	battle.start()
	battle.active(0, 0).hp = 0
	BattleEnd.check_over(battle)
	assert_str(battle.result).is_empty()
	# Nothing for the player to choose: the turns play, the ally alone.
	assert_bool(battle.has_chosen()).is_true()
	for _turn in 6:
		if battle.is_over():
			break
		battle.play_turn()
	assert_str(battle.result).is_equal("won")
	# Lost once the ally's are down too.
	var other := _beside(
		_team([&"plainmon"], [&"splash"], 50),
		_team([&"aquamon"], [&"splash"], 50),
		_team([&"flamon"], [&"splash"], 2)
	)
	other.setup.ally_can_win = true
	other.start()
	other.active(0, 0).hp = 0
	BattleEnd.check_over(other)
	assert_str(other.result).is_empty()
	other.active(0, 1).hp = 0
	BattleEnd.check_over(other)
	assert_str(other.result).is_equal("lost")


func test_only_the_player_s_own_gain_and_find_honey() -> void:
	for id: StringName in [&"flamon", &"icemon"]:
		_world.species.find(id).forms[0].base_experience = 100
	var own := _team([&"plainmon"], [&"splash"], 30)
	var beside := _team([&"aquamon"], [&"splash"], 30)
	var experience: int = beside[0].experience
	var battle := _beside(own, beside, _team([&"flamon", &"icemon"], [&"splash"], 2))
	battle.start()
	battle.active(1, 0).hp = 0
	battle.active(1, 1).hp = 0
	battle.choose(WgBattleChoice.use(0))
	var events := battle.play_turn()
	assert_str(battle.result).is_equal("won")
	var gained: Array = events.filter(
		func(event: WgBattleEvent) -> bool: return event.kind == &"experience"
	)
	assert_bool(gained.is_empty()).is_false()
	for event: WgBattleEvent in gained:
		assert_int(event.battler.trainer_index).is_equal(0)
	assert_int(beside[0].experience).is_equal(experience)
	# Honey Gather: the player's own may find some, the ally's never.
	var player_s: WgBattler = battle.sides[0][0]
	var ally: WgBattler = battle.sides[0][1]
	var found := [0, 0]
	for _draw in 20:
		for at in 2:
			var each: WgBattler = [player_s, ally][at]
			each.pokemon.ability = &"honey_gather"
			each.level = 100
			each.kept_item = &""
		BattleItems.gather_honey(battle)
		for at in 2:
			var each: WgBattler = [player_s, ally][at]
			found[at] += 0 if each.kept_item.is_empty() else 1
	assert_int(found[0]).is_greater(0)
	assert_int(found[1]).is_equal(0)


func test_the_ally_uses_its_own_bag_by_its_name_none_back_in_the_player_s() -> void:
	var item := WgItem.new()
	item.id = &"x_attack"
	item.kind = &"stat_boost"
	item.name = "X Attack"
	item.battle_usable = true
	item.consumed = true
	item.data = {"stat": &"attack", "count": 2}
	_world.items.register(item)
	var battle := _beside(
		_team([&"plainmon"], [&"splash"], 50),
		_team([&"aquamon"], [&"splash"], 50),
		_team([&"flamon", &"icemon"], [&"splash"], 5),
		{&"x_attack": 1}
	)
	battle.start()
	var lou := battle.active(0, 1)
	assert_object(BattleTrainer.trainer_of(battle, lou)).is_same(battle.setup.allies[0])
	assert_object(BattleTrainer.trainer_of(battle, battle.active(0, 0))).is_null()
	battle.choose(WgBattleChoice.use(0))
	var events := battle.play_turn()
	assert_str(_message(events, "wg.battle.item.used").values["player"]).is_equal("Lou")
	assert_dict(battle.setup.ally_bags[0]).is_empty()
	# An item of its with no effect goes back to no one's bag.
	lou.stages[&"attack"] = 6
	BattleBag.use_item(battle, lou, WgBattleChoice.use_item(&"x_attack", lou.party_index))
	assert_int(_world.bag.count(&"x_attack")).is_equal(0)


func test_the_party_balls_show_the_player_s_own() -> void:
	var battle := _beside(
		_team([&"plainmon"], [&"splash"], 50),
		_team([&"aquamon", &"birdmon"], [&"splash"], 50),
		_team([&"flamon"], [&"splash"], 5)
	)
	battle.start()
	assert_array(ScreenTrainer.ball_states(battle, 0)).is_equal(
		[&"fine", &"none", &"none", &"none", &"none", &"none"]
	)
