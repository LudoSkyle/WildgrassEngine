extends GdUnitTestSuite

# Three held items of the earlier games: Berserk Gene, Adrenaline Orb,
# Float Stone.

const World := preload("res://tests/support/battle_world.gd")
const Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const SkyDrop := preload("res://addons/wildgrass/battle/procedures/sky_drop.gd")

const ITEMS: Array[StringName] = [&"berserk_gene", &"adrenaline_orb", &"float_stone"]

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id in ITEMS:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		_world.items.register(item)
	var rise := {"stat": &"speed", "stages": 2}
	_world._move(
		&"autotomize",
		&"steel",
		WgMove.Category.STATUS,
		0,
		{"accuracy": 0, "target": &"user", "effect": &"autotomize", "stat_changes": [rise]}
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(item := &"", ability := &"", moves: Array = [&"splash"]) -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"held_item": item, "ability": ability})


func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"trainer")
	battle.start()
	battle.events.clear()
	return battle


func _turn(battle: WgBattle, choice: WgBattleChoice = null) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice if choice != null else WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return events


## The messages' keys, the banners ("item 0 float_stone", "ability 1
## rattled") and the `effects` animations ("effects berserk_gene").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind in [&"item", &"ability"]:
			found.append("%s %d %s" % [event.kind, event.battler.side, event.what])
		elif event.kind == &"animation" and event.values.get("table") == &"effects":
			found.append("effects %s" % event.what)
	return found


func _power(battle: WgBattle, id: StringName, user: WgBattler, target: WgBattler) -> int:
	var move: WgMove = _world.moves.find(id)
	return _world.battles.procedure_for(move).power_of(battle, user, target, move)


# --- Berserk Gene --------------------------------------------------------------


func test_berserk_gene_raises_the_attack_and_confuses_its_holder_as_it_comes_in() -> void:
	var battle := _battle([_mon(), _mon(&"berserk_gene")], [_mon()])
	var told := _told(_turn(battle, WgBattleChoice.switch_to(1)))
	var own := battle.active(0)
	var banner := told.find("item 0 berserk_gene")
	assert_int(banner).is_greater_equal(0)
	assert_array(told.slice(banner + 1, banner + 4)).is_equal(
		["wg.battle.stat.attack.rose_sharply", "effects berserk_gene", "wg.battle.confused"]
	)
	assert_int(own.stages[&"attack"]).is_equal(2)
	assert_str(own.held_item).is_empty()
	assert_str(own.kept_item).is_empty()


func test_berserk_gene_confuses_for_256_turns_without_a_draw() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := battle.active(0)
	own.held_item = &"berserk_gene"
	var before := battle.random.state
	var effect := battle.procedures.effect_script(&"item", &"berserk_gene").new() as WgItemEffect
	effect.name = &"berserk_gene"
	effect.holder = own
	effect.on_switch_event(battle, null, battle.active(1))
	assert_object(own.effect(&"confusion")).is_null()
	assert_object(battle.active(1).effect(&"confusion")).is_null()
	effect.on_switch_event(battle, null, own)
	assert_int(own.effect(&"confusion").counter).is_equal(256)
	assert_int(battle.random.state).is_equal(before)


func test_berserk_gene_confuses_a_holder_with_own_tempo_at_the_battle_s_start() -> void:
	var battle := _battle([_mon(&"berserk_gene", &"own_tempo")], [_mon()])
	assert_object(battle.active(0).effect(&"confusion")).is_not_null()
	assert_int(battle.active(0).stages[&"attack"]).is_equal(2)


func test_berserk_gene_leaves_a_confusion_already_there() -> void:
	var battle := _battle([_mon(), _mon(&"berserk_gene")], [_mon()])
	var own := battle.active(0)
	var confusion := preload("res://addons/wildgrass/battle/effects/confusion.gd").new(
		battle, own, 7
	)
	own.add_effect(confusion)
	own.held_item = &"berserk_gene"
	var told := _entered(battle, own)
	assert_array(told).contains(["item 0 berserk_gene"])
	assert_array(told).not_contains(["wg.battle.confused", "effects berserk_gene"])
	assert_int(own.effect(&"confusion").counter).is_equal(7)
	assert_str(own.held_item).is_empty()


## What the item of `with` says as it comes in.
func _entered(battle: WgBattle, with: WgBattler) -> Array[String]:
	battle.events.clear()
	for effect in battle.each_effects([with]):
		effect.on_switch_event(battle, null, with)
	return _told(battle.events)


# --- Adrenaline Orb ------------------------------------------------------------


func test_adrenaline_orb_raises_the_speed_after_intimidate_then_is_used_up() -> void:
	var battle := _battle([_mon(), _mon(&"", &"intimidate")], [_mon(&"adrenaline_orb")])
	var foe := battle.active(1)
	var told := _told(_turn(battle, WgBattleChoice.switch_to(1)))
	var banner := told.find("item 1 adrenaline_orb")
	assert_str(told[banner - 1]).is_equal("wg.battle.stat.attack.fell.foe")
	assert_str(told[banner + 1]).is_equal("wg.battle.stat.speed.rose.foe")
	assert_int(foe.stages[&"speed"]).is_equal(1)
	assert_str(foe.held_item).is_empty()


func test_adrenaline_orb_is_kept_when_intimidate_does_not_reach_the_attack() -> void:
	for ability: StringName in [&"clear_body", &"own_tempo"]:
		var battle := _battle([_mon(&"", &"intimidate")], [_mon(&"adrenaline_orb", ability)])
		assert_str(battle.active(1).held_item).is_equal("adrenaline_orb")
		assert_int(battle.active(1).stages[&"speed"]).is_equal(0)


func test_adrenaline_orb_is_kept_when_another_thing_lowers_the_attack() -> void:
	var battle := _battle([_mon(&"", &"", [&"growl"])], [_mon(&"adrenaline_orb")])
	_turn(battle)
	assert_int(battle.active(1).stages[&"attack"]).is_equal(-1)
	assert_str(battle.active(1).held_item).is_equal("adrenaline_orb")


func test_adrenaline_orb_is_kept_while_its_holder_s_speed_can_t_change() -> void:
	for row: Array in [[&"", 6], [&"contrary", -6]]:
		var battle := _battle([_mon(), _mon(&"", &"intimidate")], [_mon(&"adrenaline_orb", row[0])])
		var foe := battle.active(1)
		foe.stages[&"speed"] = row[1]
		var told := _told(_turn(battle, WgBattleChoice.switch_to(1)))
		assert_int(foe.stages[&"attack"]).is_not_equal(0)
		assert_array(told).not_contains(["item 1 adrenaline_orb"])
		assert_str(foe.held_item).is_equal("adrenaline_orb")


func test_adrenaline_orb_comes_after_rattled_and_contrary_turns_it() -> void:
	var battle := _battle([_mon(), _mon(&"", &"intimidate")], [_mon(&"adrenaline_orb", &"rattled")])
	var told := _told(_turn(battle, WgBattleChoice.switch_to(1)))
	assert_int(told.find("item 1 adrenaline_orb")).is_greater(told.find("ability 1 rattled"))
	assert_int(battle.active(1).stages[&"speed"]).is_equal(2)
	battle = _battle([_mon(&"", &"intimidate")], [_mon(&"adrenaline_orb", &"contrary")])
	assert_int(battle.active(1).stages[&"attack"]).is_equal(1)
	assert_int(battle.active(1).stages[&"speed"]).is_equal(-1)
	assert_str(battle.active(1).held_item).is_empty()


# --- Float Stone ---------------------------------------------------------------


func test_float_stone_halves_the_weight_the_moves_read() -> void:
	var battle := _battle([_mon()], [_mon(&"float_stone")])
	var own := battle.active(0)
	var foe := battle.active(1)
	own.set_weight(200.0)
	foe.set_weight(200.0)
	# 100 kg: Low Kick 100, half of its user's: Heavy Slam 60.
	assert_int(_power(battle, &"low_kick", own, foe)).is_equal(100)
	assert_int(_power(battle, &"heavy_slam", own, foe)).is_equal(60)
	# As the user: twice its own weight in front.
	foe.set_weight(300.0)
	assert_int(_power(battle, &"heavy_slam", foe, own)).is_equal(40)
	assert_int(_power(battle, &"low_kick", foe, own)).is_equal(120)
	assert_bool(SkyDrop.can_lift(battle, own, foe)).is_true()
	foe.held_item = &""
	assert_bool(SkyDrop.can_lift(battle, own, foe)).is_false()
	assert_int(_power(battle, &"low_kick", own, foe)).is_equal(120)


func test_float_stone_as_its_user_s_item_weakens_its_heavy_slam() -> void:
	var battle := _battle([_mon(&"float_stone")], [_mon()])
	battle.active(0).set_weight(300.0)
	battle.active(1).set_weight(100.0)
	assert_int(_power(battle, &"heavy_slam", battle.active(0), battle.active(1))).is_equal(40)
	battle.active(0).held_item = &""
	assert_int(_power(battle, &"heavy_slam", battle.active(0), battle.active(1))).is_equal(80)


func test_float_stone_counts_with_the_weight_abilities_but_not_under_klutz() -> void:
	var weights := {&"": 50.0, &"light_metal": 25.0, &"heavy_metal": 100.0, &"klutz": 100.0}
	for ability: StringName in weights:
		var battle := _battle([_mon(&"float_stone", ability)], [_mon()])
		battle.active(0).set_weight(100.0)
		assert_float(Items.weight_of(battle, battle.active(0))).is_equal(weights[ability])
	var broken := _battle([_mon(&"float_stone", &"heavy_metal")], [_mon()])
	broken.active(0).set_weight(100.0)
	assert_float(Items.weight_of(broken, broken.active(0), false)).is_equal(50.0)


func test_float_stone_leaves_at_least_0_1_kg_and_autotomize_does_not_count_it() -> void:
	var battle := _battle([_mon(&"float_stone", &"", [&"autotomize"])], [_mon()])
	var own := battle.active(0)
	own.set_weight(300.0)
	_turn(battle)
	assert_float(own.weight()).is_equal(200.0)
	assert_float(Items.weight_of(battle, own)).is_equal(100.0)
	own.set_weight(0.1)
	assert_float(Items.weight_of(battle, own)).is_equal(0.1)
