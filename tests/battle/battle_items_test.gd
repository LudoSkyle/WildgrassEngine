extends GdUnitTestSuite

# Items in a battle (feature 33, step 4): chosen from the bag, refused or
# used on the battler in the items' place of the turn, each kind's effect.

const World := preload("res://tests/support/battle_world.gd")
const BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _item(id: StringName, kind: StringName, data := {}, count := 3) -> WgItem:
	var item := WgItem.new()
	item.id = id
	item.kind = kind
	item.name = String(id).capitalize()
	item.battle_usable = true
	item.data = data
	_world.items.register(item)
	_world.bag.add(id, count)
	return item


func _battle(own: Array, foe_moves: Array = [&"splash"], kind := &"wild") -> WgBattle:
	var battle := _world.battle(own, [_world.make(&"flamon", foe_moves)], 1, kind)
	battle.config.critical_rates.assign([0])
	battle.setup.player = "Red"
	battle.start()
	return battle


func _turn(battle: WgBattle, choice: WgBattleChoice) -> Array[WgBattleEvent]:
	var events := battle.choose(choice)
	events.append_array(battle.play_turn())
	return events


func test_a_potion_heals_the_battler_before_the_foe_s_quicker_move_its_pokemon_at_the_end() -> void:
	_item(&"potion", &"heal", {"hp": 20})
	var own := _world.make(&"plainmon")
	var battle := _battle([own], [&"quick_attack"])
	battle.sides[0][0].hp -= 50
	var hp: int = battle.sides[0][0].hp
	var events := _turn(battle, WgBattleChoice.use_item(&"potion", 0))
	assert_array(World.said(events).slice(0, 4)).is_equal(
		["wg.battle.item.used", "hp plainmon", "wg.battle.hp_restored", "wg.battle.used.wild"]
	)
	assert_dict(events[0].values).is_equal({"player": "Red", "item": "Potion"})
	assert_array([events[1].from, events[1].to]).is_equal([hp, hp + 20])
	assert_int(_world.bag.count(&"potion")).is_equal(2)
	# Its Pokémon changes at the end only.
	assert_int(own.hp).is_equal(own.max_hp())
	battle.flee_tries = 99  # A sure escape.
	battle.choose(WgBattleChoice.run())
	assert_int(own.hp).is_less(own.max_hp())


func test_refused_an_item_not_for_battles_one_not_in_the_bag_one_without_effect() -> void:
	_item(&"potion", &"heal", {"hp": 20})
	var plain := _item(&"red_flute", &"")
	var lure := _item(&"lure", &"repel", {"steps": 100})
	lure.battle_usable = false
	var battle := _battle([_world.make(&"plainmon")])
	assert_str(BattleBag.item_refusal(battle, &"red_flute")).is_equal("wg.bag.not_now")
	assert_str(BattleBag.item_refusal(battle, &"lure")).is_equal("wg.bag.not_now")
	assert_str(BattleBag.item_refusal(battle, &"ether")).is_equal("wg.bag.not_now")
	# The bag may show it; the Pokémon at full HP cannot take it.
	assert_str(BattleBag.item_refusal(battle, &"potion")).is_equal("")
	assert_str(BattleBag.item_refusal(battle, &"potion", 0)).is_equal("wg.bag.no_effect")
	var events := battle.choose(WgBattleChoice.use_item(&"potion", 0))
	assert_array(World.keys(events)).is_equal(["wg.bag.no_effect"])
	assert_bool(battle.has_chosen()).is_false()
	assert_int(_world.bag.count(&"potion")).is_equal(3)
	assert_int(_world.bag.count(plain.id)).is_equal(3)


func test_a_revive_only_on_a_fainted_one_back_on_the_bench() -> void:
	_item(&"revive", &"heal", {"hp_rate": 0.5, "statuses": [&"fainted"]})
	var fainted := _world.make(&"aquamon")
	fainted.hp = 0
	var battle := _battle([_world.make(&"plainmon"), fainted])
	assert_str(BattleBag.item_refusal(battle, &"revive", 0)).is_equal("wg.bag.no_effect")
	assert_str(BattleBag.item_refusal(battle, &"revive", 1)).is_equal("")
	_turn(battle, WgBattleChoice.use_item(&"revive", 1))
	var revived: WgBattler = battle.sides[0][1]
	assert_int(revived.hp).is_equal(revived.max_hp / 2)
	assert_bool(revived.on_field()).is_false()


func test_the_bag_and_a_battle_read_one_rule_of_healing() -> void:
	var items: Array[WgItem] = [
		_item(&"potion", &"heal", {"hp": 20}),
		_item(&"antidote", &"heal", {"statuses": [&"poison"]}),
		_item(&"revive", &"heal", {"hp_rate": 0.5, "statuses": [&"fainted"]}),
		# A revive giving no HP leaves it fainted: no effect, in a battle too.
		_item(&"bare_revive", &"heal", {"statuses": [&"fainted"]}),
	]
	var battle := _battle([_world.make(&"plainmon")])
	var own: WgBattler = battle.sides[0][0]
	var states: Array[Array] = [
		[own.max_hp, &""], [own.max_hp - 1, &""], [own.max_hp, &"poison"], [0, &""]
	]
	var in_battle: Array[Array] = []
	var on_the_map: Array[Array] = []
	for state in states:
		own.hp = state[0]
		own.status = state[1]
		own.pokemon.hp = state[0]
		own.pokemon.status = state[1]
		var answers: Array[bool] = []
		var map_answers: Array[bool] = []
		for item in items:
			answers.append(BattleBag.item_refusal(battle, item.id, 0).is_empty())
			var use := _world.items.pokemon_use_of(item)
			map_answers.append(bool((use["can"] as Callable).call(item, own.pokemon)))
		in_battle.append(answers)
		on_the_map.append(map_answers)
	(
		assert_array(in_battle)
		. is_equal(
			[
				[false, false, false, false],
				[true, false, false, false],
				[false, true, false, false],
				[false, false, true, false],
			]
		)
	)
	assert_array(on_the_map).is_equal(in_battle)


func test_a_full_restore_heals_cures_with_its_words_and_ends_confusion() -> void:
	_item(
		&"full_restore", &"heal", {"hp_rate": 1.0, "statuses": [&"poison", &"burn", &"confusion"]}
	)
	var battle := _battle([_world.make(&"plainmon")])
	var own: WgBattler = battle.sides[0][0]
	BattleStatuses.give_status(battle, own, &"burn")
	BattleStatuses.give_status(battle, own, &"confusion")
	own.hp -= 30
	var events := _turn(battle, WgBattleChoice.use_item(&"full_restore", 0))
	events = events.filter(
		func(event: WgBattleEvent) -> bool:
			return event.key not in ["wg.battle.status.burn", "wg.battle.confused"]
	)
	assert_array(World.keys(events).slice(0, 4)).is_equal(
		[
			"wg.battle.item.used",
			"wg.battle.hp_restored",
			"wg.battle.cured.burn",
			"wg.battle.snapped_out"
		]
	)
	assert_array([own.hp, own.status, own.effect(&"confusion")]).is_equal([own.max_hp, &"", null])
	# A status it does not cure and full HP: nothing to do.
	BattleStatuses.give_status(battle, own, &"paralysis")
	assert_str(BattleBag.item_refusal(battle, &"full_restore", 0)).is_equal("wg.bag.no_effect")
	# Confusion alone is reason enough; not on a fainted one.
	BattleStatuses.give_status(battle, own, &"confusion")
	var refusals := [BattleBag.item_refusal(battle, &"full_restore", 0)]
	own.hp = 0
	refusals.append(BattleBag.item_refusal(battle, &"full_restore", 0))
	assert_array(refusals).is_equal(["", "wg.bag.no_effect"])


func test_an_ether_gives_pp_to_the_move_chosen() -> void:
	_item(&"ether", &"pp", {"pp": 10})
	var battle := _battle([_world.make(&"plainmon", [&"tackle", &"growl"])])
	var own: WgBattler = battle.sides[0][0]
	own.moves[1].pp = 2
	var events := _turn(battle, WgBattleChoice.use_item(&"ether", 0, 1))
	assert_array(World.keys(events).slice(0, 2)).is_equal(["wg.battle.item.used", "wg.use.pp"])
	assert_str(events[1].values["move"]).is_equal("Growl")
	assert_int(own.moves[1].pp).is_equal(own.moves[1].max_pp)


func test_an_ether_on_a_full_move_has_no_effect_and_goes_back() -> void:
	_item(&"ether", &"pp", {"pp": 10})
	var battle := _battle([_world.make(&"plainmon", [&"tackle", &"growl"])])
	battle.sides[0][0].moves[1].pp = 2
	var events := _turn(battle, WgBattleChoice.use_item(&"ether", 0, 0))
	assert_array(World.keys(events).slice(0, 2)).is_equal(
		["wg.battle.item.used", "wg.battle.item.no_effect"]
	)
	assert_int(_world.bag.count(&"ether")).is_equal(3)


func test_an_x_attack_raises_its_stat_by_its_count_never_past_6() -> void:
	_item(&"x_attack", &"stat_boost", {"stat": &"attack", "count": 2, "friendship": 1})
	var own := _world.make(&"plainmon")
	var friendship := own.friendship
	var battle := _battle([own, _world.make(&"aquamon")])
	var events := _turn(battle, WgBattleChoice.use_item(&"x_attack", 0))
	assert_array(World.keys(events).slice(0, 2)).is_equal(
		["wg.battle.item.used", "wg.battle.stat.attack.rose_sharply"]
	)
	assert_int(battle.sides[0][0].stages[&"attack"]).is_equal(2)
	assert_int(own.friendship).is_equal(friendship + 1)
	battle.sides[0][0].stages[&"attack"] = 6
	assert_str(BattleBag.item_refusal(battle, &"x_attack", 0)).is_equal("wg.bag.no_effect")
	# Not on the field: nothing to raise.
	assert_str(BattleBag.item_refusal(battle, &"x_attack", 1)).is_equal("wg.bag.no_effect")


func test_a_dire_hit_raises_the_critical_stage_by_2_once() -> void:
	_item(&"dire_hit", &"focus")
	var battle := _battle([_world.make(&"plainmon")])
	var own: WgBattler = battle.sides[0][0]
	var events := _turn(battle, WgBattleChoice.use_item(&"dire_hit", 0))
	assert_array(World.keys(events).slice(0, 2)).is_equal(
		["wg.battle.item.used", "wg.battle.pumped"]
	)
	(
		assert_int(own.effect(&"focus_energy").critical_count_modifier(own, battle.active(1), null))
		. is_equal(2)
	)
	assert_str(BattleBag.item_refusal(battle, &"dire_hit", 0)).is_equal("wg.bag.no_effect")


func test_a_guard_spec_keeps_the_foe_from_lowering_stats_for_5_turns() -> void:
	_item(&"guard_spec", &"mist")
	var battle := _battle([_world.make(&"plainmon", [&"splash"])], [&"growl"])
	var events := _turn(battle, WgBattleChoice.use_item(&"guard_spec", 0))
	assert_array(World.keys(events)).contains(["wg.battle.mist", "wg.battle.mist.protected"])
	assert_int(battle.sides[0][0].stages[&"attack"]).is_equal(0)
	# Its own side still lowers its own stats.
	(
		assert_bool(
			BattleStatuses.change_stage(
				battle, battle.sides[0][0], &"defense", -1, battle.sides[0][0]
			)
		)
		. is_true()
	)
	assert_str(BattleBag.item_refusal(battle, &"guard_spec", 0)).is_equal("wg.bag.no_effect")
	var said: Array[String] = []
	for turn in 4:
		said.append_array(World.keys(_turn(battle, WgBattleChoice.use(0))))
	assert_array(said).contains(["wg.battle.mist.ended"])
	assert_object(BattleStatuses.side_effect(battle, 0, &"mist")).is_null()
	_turn(battle, WgBattleChoice.use(0))
	assert_int(battle.sides[0][0].stages[&"attack"]).is_equal(-1)


func test_a_poke_doll_runs_away_at_once_never_from_a_trainer() -> void:
	_item(&"poke_doll", &"fleeing")
	var battle := _battle([_world.make(&"plainmon")])
	var events := battle.choose(WgBattleChoice.use_item(&"poke_doll"))
	assert_array(World.said(events)).is_equal(
		["wg.battle.item.fled", "sound escape", "wg.battle.got_away"]
	)
	assert_dict(events[0].values).is_equal({"player": "Red", "item": "Poke Doll"})
	assert_str(battle.result).is_equal("fled")
	assert_int(_world.bag.count(&"poke_doll")).is_equal(2)
	var trainer := _battle([_world.make(&"plainmon")], [&"splash"], &"trainer")
	assert_str(BattleBag.item_refusal(trainer, &"poke_doll")).is_equal("wg.bag.not_now")
	trainer.setup.kind = &"wild"
	trainer.setup.can_flee = false
	assert_str(BattleBag.item_refusal(trainer, &"poke_doll")).is_equal("wg.bag.not_now")


func test_the_player_s_last_item_used_a_ball_or_a_doll_as_chosen_another_as_used() -> void:
	_item(&"potion", &"heal", {"hp": 20})
	_item(&"poke_doll", &"fleeing")
	_item(&"poke_ball", &"ball")
	var battle := _battle([_world.make(&"plainmon")])
	# Taken back, or refused: none.
	battle.choose(WgBattleChoice.use_item(&"potion", 0))
	battle.take_back()
	battle.choose(WgBattleChoice.use_item(&"rare_candy", 0))
	assert_str(_world.bag.last_battle_item()).is_empty()
	battle.sides[0][0].hp -= 50
	_turn(battle, WgBattleChoice.use_item(&"potion", 0))
	assert_str(_world.bag.last_battle_item()).is_equal("potion")
	battle.choose(WgBattleChoice.use_item(&"poke_ball"))
	assert_str(_world.bag.last_battle_item()).is_equal("poke_ball")
	_battle([_world.make(&"plainmon")]).choose(WgBattleChoice.use_item(&"poke_doll"))
	assert_str(_world.bag.last_battle_item()).is_equal("poke_doll")


func test_an_item_not_used_up_stays_in_the_bag() -> void:
	var flute := _item(&"blue_flute", &"heal", {"statuses": [&"sleep"]}, 1)
	flute.consumed = false
	var battle := _battle([_world.make(&"plainmon")])
	BattleStatuses.give_status(battle, battle.sides[0][0], &"sleep")
	var events := _turn(battle, WgBattleChoice.use_item(&"blue_flute", 0))
	assert_array(World.keys(events)).contains(["wg.battle.woke_up"])
	assert_int(_world.bag.count(&"blue_flute")).is_equal(1)


func test_where_each_item_goes_none_the_active_battler_or_a_pokemon_of_the_party() -> void:
	_item(&"poke_ball", &"ball")
	_item(&"poke_doll", &"fleeing")
	_item(&"x_attack", &"stat_boost", {"stat": "attack"})
	_item(&"potion", &"heal", {"hp": 20})
	_item(&"ether", &"pp", {"pp": 10})
	var battle := _battle([_world.make(&"plainmon")])
	(
		assert_array(
			[&"poke_ball", &"poke_doll", &"x_attack", &"potion", &"ether"].map(
				func(id: StringName) -> StringName: return BattleBag.item_target(battle, id)
			)
		)
		. is_equal([&"none", &"none", &"active", &"party", &"party"])
	)
	(
		assert_array(
			[
				BattleBag.item_asks_move(battle, &"ether"),
				BattleBag.item_asks_move(battle, &"potion"),
				BattleBag.item_asks_move(battle, &"unknown")
			]
		)
		. is_equal([true, false, false])
	)
