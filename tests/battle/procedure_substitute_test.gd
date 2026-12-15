extends GdUnitTestSuite

# Substitute (design 39, batch 1): the move, its doll taking the others'
# blows, what it keeps off, and after a blow it took: no recoil, as the
# reference's (`RECOIL_FROM_A_DOLL`), the doll's damage drained, as the main
# games (`DRAIN_FROM_A_DOLL`).

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id: StringName in [&"life_orb", &"leftovers"]:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(moves: Array = [&"splash"], more := {}, species := &"plainmon") -> WgPokemon:
	return _world.make(species, moves, 50, more)


## A started wild battle, no critical hit, the player's Pokémon faster.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's `choice` made: its events.
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return events


## `battler` behind a doll of `hp`: the doll.
func _doll(battle: WgBattle, battler: WgBattler, hp := 1000) -> Substitute:
	var doll := Substitute.new(battle, battler)
	doll.hp = hp
	battler.add_effect(doll)
	return doll


## The pictures the events show: each `form` event's `what`.
static func _forms(events: Array[WgBattleEvent]) -> Array[String]:
	var shown: Array[String] = []
	for event in events:
		if event.kind == &"form":
			shown.append(String(event.what))
	return shown


func test_substitute_trades_a_quarter_of_its_max_hp_for_a_doll_shown_in_its_place() -> void:
	var battle := _battle([_mon([&"substitute"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var events := _turn(battle)
	var doll := own.effect(&"substitute") as Substitute
	@warning_ignore("integer_division")
	var quarter := own.max_hp / 4
	assert_int(doll.hp).is_equal(quarter)
	assert_int(own.hp).is_equal(own.max_hp - quarter)
	assert_array(World.keys(events)).contains(["wg.battle.used", "wg.battle.substitute.put_in"])
	assert_array(_forms(events)).is_equal(["substitute"])


func test_substitute_ends_bind_on_its_user() -> void:
	var battle := _battle([_mon([&"substitute"])], [_mon([&"wrap"])])
	var own: WgBattler = battle.sides[0][0]
	own.stages[&"speed"] = -1
	_turn(battle)
	assert_object(own.effect(&"substitute")).is_not_null()
	assert_object(own.effect(&"bind")).is_null()


func test_substitute_fails_at_a_quarter_of_max_hp_left_or_with_a_doll_already() -> void:
	var battle := _battle([_mon([&"substitute"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	own.max_hp = 100
	own.hp = 25
	var said := World.keys(_turn(battle))
	assert_array(said).contains(["wg.battle.used", "wg.battle.substitute.weak"])
	assert_object(own.effect(&"substitute")).is_null()
	assert_int(own.hp).is_equal(25)
	own.hp = 26
	_turn(battle)
	assert_int(own.hp).is_equal(1)
	own.hp = 100
	said = World.keys(_turn(battle))
	assert_array(said).contains(["wg.battle.substitute.already"])
	assert_int(own.hp).is_equal(100)


func test_substitute_fails_below_4_max_hp() -> void:
	var battle := _battle([_mon([&"substitute"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	own.max_hp = 3
	own.hp = 3
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.used", "wg.battle.failed"])
	assert_object(own.effect(&"substitute")).is_null()
	own.max_hp = 4
	own.hp = 4
	_turn(battle)
	assert_object(own.effect(&"substitute")).is_not_null()


func test_the_doll_takes_the_others_blows_with_no_effectiveness_words() -> void:
	var battle := _battle([_mon([&"splash"], {}, &"flamon")], [_mon([&"water_gun"])])
	var own: WgBattler = battle.sides[0][0]
	var doll := _doll(battle, own)
	var said := World.keys(_turn(battle))
	assert_int(own.hp).is_equal(own.max_hp)
	assert_int(doll.hp).is_less(1000)
	assert_array(said).contains(["wg.battle.substitute.took"])
	for key in said:
		assert_bool("effective" in key).is_false()


func test_an_emptied_doll_fades_its_damage_at_most_its_hp_the_pokemon_shown() -> void:
	var battle := _battle([_mon()], [_mon([&"tackle"])])
	var own: WgBattler = battle.sides[0][0]
	own.stages[&"speed"] = -1
	_doll(battle, own, 1)
	var events := _turn(battle)
	assert_int(own.hp).is_equal(own.max_hp)
	assert_object(own.effect(&"substitute")).is_null()
	assert_array(World.keys(events)).contains(["wg.battle.substitute.faded"])
	assert_array(World.keys(events)).not_contains(["wg.battle.substitute.took"])
	assert_array(_forms(events)).is_equal(["own"])
	# The blow kept as the doll's: at most its HP.
	var doll := _doll(battle, own, 5)
	var tackle := _world.moves.find(&"tackle")
	BattleFormulas.hurt_by_move(battle, battle.sides[1][0], tackle, own, 50, false, 1.0)
	assert_dict(battle.blows.back()).contains_key_value("substitute", 5)
	assert_bool(doll.is_dead()).is_true()


func test_a_move_with_the_flag_or_an_infiltrator_hits_through_the_doll() -> void:
	var battle := _battle([_mon()], [_mon([&"tackle"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var doll := _doll(battle, own)
	foe.ability = &"infiltrator"
	_turn(battle)
	assert_int(own.hp).is_less(own.max_hp)
	assert_int(doll.hp).is_equal(1000)
	foe.ability = &""
	own.hp = own.max_hp
	_world.moves.find(&"tackle").flags.append(&"bypasses_substitute")
	_turn(battle)
	assert_int(own.hp).is_less(own.max_hp)
	assert_int(doll.hp).is_equal(1000)


func test_the_doll_s_test_meets_another_s_move_without_the_flag() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var tackle := _world.moves.find(&"tackle")
	assert_bool(Substitute.meets(foe, own, tackle)).is_false()
	_doll(battle, own)
	assert_bool(Substitute.meets(foe, own, tackle)).is_true()
	assert_bool(Substitute.meets(own, own, tackle)).is_false()
	assert_bool(Substitute.meets(foe, own, null)).is_false()
	assert_bool(Substitute.meets(foe, own, _world.moves.find(&"disable"))).is_false()


func test_the_doll_keeps_off_another_s_status_saying_so() -> void:
	var battle := _battle([_mon()], [_mon([&"thunder_wave"])])
	var own: WgBattler = battle.sides[0][0]
	_doll(battle, own)
	var said := World.keys(_turn(battle))
	assert_array(said).contains(["wg.battle.failed_to_affect"])
	assert_str(String(own.status)).is_empty()


func test_the_doll_keeps_off_another_s_stat_changes_its_holder_s_own_kept() -> void:
	var battle := _battle([_mon()], [_mon([&"growl"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_doll(battle, own)
	# A status move only changing stages fails on it, said.
	var said := World.keys(_turn(battle))
	assert_array(said).contains(["wg.battle.failed"])
	assert_int(own.stages[&"attack"]).is_equal(0)
	var growl := _world.moves.find(&"growl")
	assert_bool(BattleStatuses.change_stage(battle, own, &"attack", 1, foe, growl)).is_false()
	assert_bool(BattleStatuses.change_stage(battle, own, &"attack", 1, own, growl)).is_true()
	assert_bool(BattleStatuses.change_stage(battle, own, &"attack", -1, foe, null)).is_true()


func test_a_blow_the_doll_took_carries_neither_its_added_effect_nor_its_user_s_drop() -> void:
	var battle := _battle([_mon([&"ember", &"close_combat"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_world.moves.find(&"ember").effect_chance = 100
	_doll(battle, foe)
	_turn(battle)
	assert_str(String(foe.status)).is_empty()
	_turn(battle, WgBattleChoice.use(1))
	assert_int(own.stages[&"defense"]).is_equal(0)
	# Without the doll, both.
	foe.effect(&"substitute").kill()
	_turn(battle, WgBattleChoice.use(1))
	assert_int(own.stages[&"defense"]).is_equal(-1)


func test_dragon_tail_drags_and_smack_down_grounds_no_one_behind_a_doll() -> void:
	var battle := _battle(
		[_mon([&"dragon_tail", &"smack_down"])], [_mon([&"splash"], {}, &"birdmon")]
	)
	var foe: WgBattler = battle.sides[1][0]
	var doll := _doll(battle, foe)
	_turn(battle)
	assert_int(doll.hp).is_less(1000)
	assert_bool(battle.is_over()).is_false()
	_turn(battle, WgBattleChoice.use(1))
	assert_object(foe.effect(&"smack_down")).is_null()
	doll.kill()
	_turn(battle, WgBattleChoice.use(1))
	assert_object(foe.effect(&"smack_down")).is_not_null()


func test_u_turn_switches_no_one_after_a_blow_the_doll_took() -> void:
	var battle := _battle([_mon([&"u_turn"]), _mon()], [_mon()])
	_doll(battle, battle.sides[1][0])
	_turn(battle)
	assert_str(String(battle.needs()["kind"])).is_equal("choice")
	assert_bool((battle.sides[0][0] as WgBattler).on_field()).is_true()


func test_a_multi_hit_move_s_next_blows_hit_the_pokemon_once_its_doll_faded() -> void:
	var battle := _battle([_mon([&"double_slap"])], [_mon()])
	battle.config.multi_hit_counts.assign([3])
	var foe: WgBattler = battle.sides[1][0]
	_doll(battle, foe, 1)
	var said := World.keys(_turn(battle))
	assert_array(said).contains(["wg.battle.substitute.faded.wild", "wg.battle.hit_times"])
	assert_int(foe.hp).is_less(foe.max_hp)


func test_a_multi_hit_move_s_added_effect_still_meets_the_doll_as_the_reference() -> void:
	var battle := _battle([_mon([&"double_slap"])], [_mon()])
	battle.config.multi_hit_counts.assign([2])
	var slap := _world.moves.find(&"double_slap")
	slap.effect_chance = 100
	slap.statuses.assign([{"status": &"paralysis", "chance": 100}])
	var foe: WgBattler = battle.sides[1][0]
	_doll(battle, foe)
	var said := World.keys(_turn(battle))
	assert_array(said).contains(["wg.battle.failed_to_affect.wild"])
	assert_str(String(foe.status)).is_empty()
	assert_int(foe.hp).is_equal(foe.max_hp)


func test_the_doll_keeps_off_another_s_confusion() -> void:
	var battle := _battle([_mon()], [_mon([&"confuse_ray"])])
	var own: WgBattler = battle.sides[0][0]
	_doll(battle, own)
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed_to_affect"])
	assert_object(own.effect(&"confusion")).is_null()


func test_a_doll_s_holder_fainting_shows_its_own_picture_first() -> void:
	var battle := _battle([_mon(), _mon()], [_mon([&"tackle"])])
	var own: WgBattler = battle.sides[0][0]
	own.stages[&"speed"] = -1
	_world.moves.find(&"tackle").flags.append(&"bypasses_substitute")
	_doll(battle, own)
	own.hp = 1
	var shown: Array[String] = []
	for event in _turn(battle):
		if event.kind in [&"form", &"faint"] and event.battler == own:
			shown.append("%s %s" % [event.kind, event.what])
	assert_array(shown).is_equal(["form own", "faint "])


## The reference's choice, one line to change (`RECOIL_FROM_A_DOLL`): no
## recoil after a blow the doll took, Struggle's neither.
func test_no_recoil_after_a_blow_the_doll_took_as_the_reference() -> void:
	assert_bool(BattleFormulas.RECOIL_FROM_A_DOLL).is_false()
	var battle := _battle([_mon([&"double_edge"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	_doll(battle, battle.sides[1][0])
	_turn(battle)
	assert_int(own.hp).is_equal(own.max_hp)
	own.moves[0].pp = 0
	_turn(battle)
	assert_str(own.history.back()["move"].id).is_equal("struggle")
	assert_int(own.hp).is_equal(own.max_hp)


## The main games' choice, one line to change (`DRAIN_FROM_A_DOLL`): the
## doll's damage drained, half of it for Giga Drain.
func test_a_drain_after_a_blow_the_doll_took_heals_from_its_damage_as_the_main_games() -> void:
	assert_bool(BattleFormulas.DRAIN_FROM_A_DOLL).is_true()
	var battle := _battle([_mon([&"giga_drain"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var doll := _doll(battle, foe)
	own.hp = 1
	_turn(battle)
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_int(own.hp).is_equal(1 + maxi(1, (1000 - doll.hp) / 2))


func test_the_damage_a_recoil_or_a_drain_reads_after_a_doll() -> void:
	var battle := _battle([_mon()], [_mon()])
	battle.blows.append({"target": battle.sides[1][0]})
	assert_int(BattleFormulas.dealt_for(battle, 30, true)).is_equal(30)
	assert_bool(BattleFormulas.doll_took(battle)).is_false()
	battle.blows.append({"target": battle.sides[1][0], "substitute": 12})
	assert_bool(BattleFormulas.doll_took(battle)).is_true()
	assert_int(BattleFormulas.dealt_for(battle, 0, true)).is_equal(12)
	assert_int(BattleFormulas.dealt_for(battle, 0, false)).is_equal(0)


func test_a_one_hit_ko_on_the_doll_empties_it_only() -> void:
	var battle := _battle([_mon([&"guillotine"])], [_mon()])
	battle.config.ohko_chance = 100
	var foe: WgBattler = battle.sides[1][0]
	_doll(battle, foe, 10)
	var said := World.keys(_turn(battle))
	assert_bool(foe.is_alive()).is_true()
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_array(said).contains(["wg.battle.substitute.faded.wild"])


func test_heal_pulse_does_not_affect_another_behind_a_doll_recover_its_holder() -> void:
	var battle := _battle([_mon([&"heal_pulse", &"recover"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_doll(battle, foe)
	foe.hp = 1
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.no_effect.wild"])
	assert_int(foe.hp).is_equal(1)
	_doll(battle, own)
	own.hp = 1
	_turn(battle, WgBattleChoice.use(1))
	assert_int(own.hp).is_greater(1)
	# Only Heal Pulse and Floral Healing: another heal reaches the doll's holder.
	_world.moves.find(&"heal_pulse").id = &"life_dew"
	_turn(battle)
	assert_int(foe.hp).is_greater(1)


func test_no_other_takes_or_moves_an_item_from_behind_a_doll() -> void:
	var battle := _battle([_mon()], [_mon([&"splash"], {"held_item": &"leftovers"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_bool(Items.can_lose(battle, foe, own)).is_true()
	_doll(battle, foe)
	assert_bool(Items.can_lose(battle, foe, own)).is_false()
	assert_bool(Items.can_lose(battle, foe, foe)).is_true()


func test_life_orb_hurts_its_holder_after_a_blow_a_doll_took_as_the_main_games() -> void:
	var battle := _battle([_mon([&"tackle"], {"held_item": &"life_orb"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	_doll(battle, battle.sides[1][0])
	_turn(battle)
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(own.max_hp - own.max_hp / 10)


## No move, so the doll keeps nothing off, as the reference's.
func test_intimidate_lowers_a_foe_behind_a_doll_as_the_reference() -> void:
	var battle := _battle([_mon([&"splash"], {"ability": &"intimidate"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_doll(battle, foe)
	foe.stages[&"attack"] = 0
	BattleField.ability_of(battle, own).on_switch_event(battle, own, own)
	assert_int(foe.stages[&"attack"]).is_equal(-1)


func test_the_holder_s_own_move_shows_it_then_the_doll_and_leaving_ends_the_doll() -> void:
	var battle := _battle([_mon([&"tackle"]), _mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	_doll(battle, own)
	assert_array(_forms(_turn(battle))).is_equal(["own", "substitute"])
	var events := _turn(battle, WgBattleChoice.switch_to(1))
	assert_object(own.effect(&"substitute")).is_null()
	assert_array(_forms(events)).is_equal(["own"])
	assert_array(World.keys(events)).not_contains(["wg.battle.substitute.faded"])
