extends GdUnitTestSuite

# An item changed in battle (feature 33, step 6e'''a): `change_item()` and
# `steal()`, Sticky Hold, Pickpocket, Magician, Unburden.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const Unburden := preload("res://addons/wildgrass/battle/abilities/unburden.gd")

var _world: World


## An effect telling each item change it is asked about.
class Telling:
	extends WgBattleEffect

	var told: Array[String] = []

	func on_post_item_change(
		_battle: WgBattle, target: WgBattler, item: StringName, launcher: WgBattler, _move: WgMove
	) -> void:
		told.append("%s %s %s" % [target.side, item, launcher.side if launcher != null else -1])


func before_test() -> void:
	_world = World.new(self)
	for made: Array in [
		[&"leftovers", &""],
		[&"rocky_helmet", &""],
		[&"sticky_barb", &""],
		[&"oran_berry", &"heal"],
	]:
		var item := WgItem.new()
		item.id = made[0]
		item.kind = made[1]
		item.name = String(made[0]).capitalize()
		item.battle_usable = true
		item.data = {"berry": {}, "hp": 10} if made[0] == &"oran_berry" else {}
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A plainmon with `ability`, knowing `moves`, holding `item`.
func _mon(ability := &"", moves: Array = [&"splash"], item := &"", level := 50) -> WgPokemon:
	return _world.make(&"plainmon", moves, level, {"ability": ability, "held_item": item})


## A started battle, no critical hit, the damage's random factor at 100,
## the player's Pokémon faster unless said.
func _battle(own: WgPokemon, foe: WgPokemon, kind := &"wild", own_first := true) -> WgBattle:
	var battle := _world.battle([own], [foe], 1, kind)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.sides[0 if own_first else 1][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's first move chosen: the messages' keys and the
## banners ("ability 0": the player's side).
func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return _told(events)


static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %d" % event.battler.side)
	return found


## The first event said with `key`.
static func _said(events: Array[WgBattleEvent], key: String) -> WgBattleEvent:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event
	return null


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


# --- change_item() and steal() ------------------------------------------------


func test_change_item_tells_the_holder_s_effects_and_the_launcher_s_once() -> void:
	var battle := _battle(_mon(), _mon())
	var own := _own(battle)
	var foe := _foe(battle)
	var telling := Telling.new()
	own.add_effect(telling)
	var foe_telling := Telling.new()
	foe.add_effect(foe_telling)
	Items.change_item(battle, own, &"leftovers", foe, null)
	assert_str(own.held_item).is_equal("leftovers")
	assert_array(telling.told).is_equal(["0 leftovers 1"])
	assert_array(foe_telling.told).is_equal(["0 leftovers 1"])
	Items.change_item(battle, own, &"", own, null)
	assert_str(own.held_item).is_equal("")
	assert_array(telling.told).is_equal(["0 leftovers 1", "0  0"])
	assert_array(foe_telling.told).is_equal(["0 leftovers 1"])
	Items.change_item(battle, foe, &"leftovers", null, null)
	assert_array(foe_telling.told).is_equal(["0 leftovers 1", "1 leftovers -1"])


func test_steal_keeps_the_player_s_take_from_a_wild_one_only() -> void:
	var battle := _battle(_mon(), _mon(&"", [&"splash"], &"leftovers"))
	Items.steal(battle, _own(battle), _foe(battle), _own(battle), null)
	assert_str(_own(battle).held_item).is_equal("leftovers")
	assert_str(_foe(battle).held_item).is_equal("")
	assert_str(_own(battle).kept_item).is_equal("leftovers")
	assert_str(_foe(battle).kept_item).is_equal("")
	var trainer := _battle(_mon(), _mon(&"", [&"splash"], &"leftovers"), &"trainer")
	Items.steal(trainer, _own(trainer), _foe(trainer), _own(trainer), null)
	assert_str(_own(trainer).held_item).is_equal("leftovers")
	assert_str(_own(trainer).kept_item).is_equal("")
	assert_str(_foe(trainer).kept_item).is_equal("leftovers")
	var robbed := _battle(_mon(&"", [&"splash"], &"leftovers"), _mon())
	Items.steal(robbed, _foe(robbed), _own(robbed), _foe(robbed), null)
	assert_str(_own(robbed).held_item).is_equal("")
	assert_str(_own(robbed).kept_item).is_equal("leftovers")


# --- Sticky Hold --------------------------------------------------------------


func test_sticky_hold_keeps_its_item_from_another_unless_it_breaks_the_mold() -> void:
	var battle := _battle(_mon(), _mon(&"sticky_hold", [&"splash"], &"leftovers"))
	var foe := _foe(battle)
	assert_bool(Items.can_lose(battle, foe, _own(battle))).is_false()
	assert_bool(Items.can_lose(battle, foe, foe)).is_true()
	_own(battle).ability = &"mold_breaker"
	assert_bool(Items.can_lose(battle, foe, _own(battle))).is_true()
	foe.ability = &""
	_own(battle).ability = &""
	assert_bool(Items.can_lose(battle, foe, _own(battle))).is_true()


func test_thief_and_pluck_take_nothing_from_sticky_hold() -> void:
	var battle := _battle(_mon(&"", [&"thief"]), _mon(&"sticky_hold", [&"splash"], &"leftovers"))
	assert_array(_turn(battle)).not_contains(["wg.battle.stole"])
	assert_str(_foe(battle).held_item).is_equal("leftovers")
	var plucked := _battle(_mon(&"", [&"pluck"]), _mon(&"sticky_hold", [&"splash"], &"oran_berry"))
	assert_array(_turn(plucked)).not_contains(["wg.battle.ate_berry"])
	assert_str(_foe(plucked).held_item).is_equal("oran_berry")
	var broken := _battle(
		_mon(&"mold_breaker", [&"thief"]), _mon(&"sticky_hold", [&"splash"], &"leftovers")
	)
	assert_array(_turn(broken)).contains(["wg.battle.stole"])
	assert_str(_own(broken).held_item).is_equal("leftovers")


func test_a_sticky_hold_user_tricks_its_own_item_away_not_a_holder_s() -> void:
	var giving := _battle(_mon(&"sticky_hold", [&"trick"], &"leftovers"), _mon())
	assert_array(_turn(giving)).contains(["wg.battle.switched_items"])
	assert_str(_foe(giving).held_item).is_equal("leftovers")
	var kept := _battle(_mon(&"", [&"trick"]), _mon(&"sticky_hold", [&"splash"], &"leftovers"))
	assert_array(_turn(kept)).contains(["wg.battle.failed"])
	assert_str(_foe(kept).held_item).is_equal("leftovers")


# --- Pickpocket ---------------------------------------------------------------


func test_pickpocket_takes_the_item_of_a_contact_move_s_user() -> void:
	var battle := _battle(_mon(&"pickpocket"), _mon(&"", [&"jab"], &"leftovers"), &"wild", false)
	battle.choose(WgBattleChoice.use(0))
	var events := battle.play_turn()
	var told := _told(events)
	var at := told.find("ability 0")
	assert_int(at).is_greater(-1)
	assert_str(told[at + 1]).is_equal("wg.battle.pickpocketed.wild")
	var said := _said(events, "wg.battle.pickpocketed.wild")
	assert_dict(said.values).is_equal({"pokemon": "Plainmon", "item": "Leftovers"})
	assert_object(said.battler).is_same(_foe(battle))
	assert_str(_own(battle).held_item).is_equal("leftovers")
	assert_str(_foe(battle).held_item).is_equal("")
	# The player's Pokémon keeps what it took from a wild one.
	assert_str(_own(battle).kept_item).is_equal("leftovers")


func test_a_foe_s_pickpocket_takes_the_player_s_item_back_after() -> void:
	var battle := _battle(_mon(&"", [&"jab"], &"leftovers"), _mon(&"pickpocket"), &"trainer")
	assert_array(_turn(battle)).contains(["ability 1", "wg.battle.pickpocketed"])
	assert_str(_foe(battle).held_item).is_equal("leftovers")
	assert_str(_own(battle).held_item).is_equal("")
	assert_str(_own(battle).kept_item).is_equal("leftovers")


func test_pickpocket_takes_nothing_but_after_contact_and_holding_nothing() -> void:
	for case: Array in [
		# No contact.
		[&"", [&"tackle"], &"leftovers", &""],
		# Already holding one.
		[&"", [&"jab"], &"leftovers", &"rocky_helmet"],
		# Nothing to take.
		[&"", [&"jab"], &"", &""],
		# The user's Sticky Hold.
		[&"sticky_hold", [&"jab"], &"leftovers", &""],
		# The user's Sheer Force took the added effect off.
		[&"sheer_force", [&"rough_bite"], &"leftovers", &""],
	]:
		var battle := _battle(
			_mon(&"pickpocket", [&"splash"], case[3]), _mon(case[0], case[1], case[2])
		)
		assert_array(_turn(battle)).not_contains(["ability 0"])
		assert_str(_foe(battle).held_item).is_equal(case[2])
	# Sheer Force with a move it does not boost.
	var plain := _battle(_mon(&"pickpocket"), _mon(&"sheer_force", [&"jab"], &"leftovers"))
	assert_array(_turn(plain)).contains(["ability 0"])
	assert_str(_own(plain).held_item).is_equal("leftovers")


func test_pickpocket_takes_nothing_from_a_user_knocked_out() -> void:
	var battle := _battle(_mon(&"pickpocket"), _mon(&"", [&"jab"], &"leftovers"))
	var own := _own(battle)
	var foe := _foe(battle)
	var jab := battle.moves.find(&"jab")
	foe.hp = 0
	var effect := BattleField.ability_of(battle, own)
	effect.on_post_damage(battle, own, 10, foe, jab)
	assert_str(own.held_item).is_equal("")
	foe.hp = foe.max_hp
	effect.on_post_damage(battle, own, 10, foe, jab)
	assert_str(own.held_item).is_equal("leftovers")


func test_pickpocket_takes_once_from_a_move_hitting_many_times() -> void:
	var battle := _battle(_mon(&"pickpocket"), _mon(&"", [&"fury_jab"], &"leftovers"))
	var told := _turn(battle)
	assert_int(told.count("ability 0")).is_equal(1)
	assert_str(_own(battle).held_item).is_equal("leftovers")


# --- Magician -----------------------------------------------------------------


func test_magician_takes_the_item_of_the_one_its_move_hit() -> void:
	var battle := _battle(_mon(&"magician", [&"tackle"]), _mon(&"", [&"splash"], &"leftovers"))
	battle.choose(WgBattleChoice.use(0))
	var events := battle.play_turn()
	var told := _told(events)
	var at := told.find("ability 0")
	assert_int(at).is_greater(-1)
	assert_str(told[at + 1]).is_equal("wg.battle.stole")
	assert_dict(_said(events, "wg.battle.stole").values).is_equal(
		{"pokemon": "Plainmon", "target": "Plainmon", "item": "Leftovers"}
	)
	assert_str(_own(battle).held_item).is_equal("leftovers")
	assert_str(_foe(battle).held_item).is_equal("")
	assert_str(_own(battle).kept_item).is_equal("leftovers")


func test_magician_takes_once_from_a_move_hitting_many_times() -> void:
	var battle := _battle(_mon(&"magician", [&"fury_jab"]), _mon(&"", [&"splash"], &"leftovers"))
	assert_int(_turn(battle).count("ability 0")).is_equal(1)
	assert_str(_own(battle).held_item).is_equal("leftovers")


func test_magician_takes_nothing_holding_one_or_from_sticky_hold() -> void:
	var holding := _battle(
		_mon(&"magician", [&"tackle"], &"rocky_helmet"), _mon(&"", [&"splash"], &"leftovers")
	)
	assert_array(_turn(holding)).not_contains(["ability 0"])
	assert_str(_foe(holding).held_item).is_equal("leftovers")
	var sticky := _battle(
		_mon(&"magician", [&"tackle"]), _mon(&"sticky_hold", [&"splash"], &"leftovers")
	)
	assert_array(_turn(sticky)).not_contains(["ability 0"])
	assert_str(_foe(sticky).held_item).is_equal("leftovers")


func test_magician_takes_nothing_knocked_out() -> void:
	var battle := _battle(_mon(&"magician", [&"tackle"]), _mon(&"", [&"splash"], &"leftovers"))
	var own := _own(battle)
	own.hp = 0
	BattleField.ability_of(battle, own).on_post_damage(
		battle, _foe(battle), 10, own, battle.moves.find(&"tackle")
	)
	assert_str(own.held_item).is_equal("")


## Another blow than one on the holder (Pickpocket) or by it (Magician),
## a third battler hit: nothing taken.
func test_only_the_holder_s_own_blows_count() -> void:
	var battle := _battle(_mon(&"pickpocket"), _mon(&"", [&"jab"], &"leftovers"))
	var third := WgBattler.of(_mon(&"", [&"splash"], &"rocky_helmet"), 0, 1)
	var jab := battle.moves.find(&"jab")
	BattleField.ability_of(battle, _own(battle)).on_post_damage(
		battle, third, 10, _foe(battle), jab
	)
	assert_str(_own(battle).held_item).is_equal("")
	var magic := _battle(_mon(&"magician"), _mon(&"", [&"jab"]))
	var hit := WgBattler.of(_mon(&"", [&"splash"], &"leftovers"), 0, 1)
	BattleField.ability_of(magic, _own(magic)).on_post_damage(magic, hit, 10, _foe(magic), jab)
	assert_str(_own(magic).held_item).is_equal("")
	assert_str(hit.held_item).is_equal("leftovers")


func test_magician_takes_nothing_its_recoil_would_cost_it_everything_for() -> void:
	var battle := _battle(_mon(&"magician", [&"double_edge"]), _mon(&"", [&"splash"], &"leftovers"))
	var own := _own(battle)
	var foe := _foe(battle)
	var move := battle.moves.find(&"double_edge")
	var effect := BattleField.ability_of(battle, own)
	# 39 HP dealt, its recoil a third: 13.
	own.hp = 13
	effect.on_post_damage(battle, foe, 39, own, move)
	assert_str(own.held_item).is_equal("")
	own.hp = 14
	effect.on_post_damage(battle, foe, 39, own, move)
	assert_str(own.held_item).is_equal("leftovers")


func test_magician_s_contact_spares_a_sticky_barb_and_a_rocky_helmet_that_would_knock_it_out(
) -> void:
	var cases: Array[Array] = [
		[&"jab", &"sticky_barb", 1.0, false],
		[&"tackle", &"sticky_barb", 1.0, true],
		[&"jab", &"rocky_helmet", 1.0 / 6.0, false],
		[&"jab", &"rocky_helmet", 1.0, true],
		[&"tackle", &"rocky_helmet", 1.0 / 6.0, true],
	]
	for case in cases:
		var battle := _battle(_mon(&"magician", [case[0]]), _mon(&"", [&"splash"], case[1]))
		var own := _own(battle)
		own.hp = floori(own.max_hp * float(case[2]))
		BattleField.ability_of(battle, own).on_post_damage(
			battle, _foe(battle), 5, own, battle.moves.find(case[0])
		)
		assert_bool(own.held_item == case[1]).is_equal(case[3])


func test_magician_then_pickpocket_take_the_item_back_and_forth_by_speed() -> void:
	# The effects asked by raw Speed: the higher level first.
	var battle := _battle(
		_mon(&"magician", [&"jab"], &"", 60), _mon(&"pickpocket", [&"splash"], &"leftovers", 40)
	)
	var told := _turn(battle)
	var magic := told.find("ability 0")
	var picked := told.find("ability 1")
	assert_int(magic).is_greater(-1)
	assert_int(picked).is_greater(magic)
	assert_str(told[picked + 1]).is_equal("wg.battle.pickpocketed")
	assert_str(_foe(battle).held_item).is_equal("leftovers")
	assert_str(_own(battle).held_item).is_equal("")
	# The Pickpocket first: it holds an item, it does nothing.
	var slower := _battle(
		_mon(&"magician", [&"jab"], &"", 40), _mon(&"pickpocket", [&"splash"], &"leftovers", 60)
	)
	assert_int(_turn(slower).count("ability 1")).is_equal(0)
	assert_str(_own(slower).held_item).is_equal("leftovers")


# --- Unburden -----------------------------------------------------------------


func test_unburden_doubles_speed_once_its_item_is_taken() -> void:
	var battle := _battle(
		_mon(&"unburden", [&"splash"], &"leftovers"), _mon(&"", [&"thief"]), &"wild", false
	)
	var own := _own(battle)
	var speed := BattleFormulas.stat_of(battle, own, &"speed")
	var told := _turn(battle)
	assert_int(told.find("ability 0")).is_greater(told.find("wg.battle.stole.wild"))
	assert_int(BattleFormulas.stat_of(battle, own, &"speed")).is_equal(speed * 2)
	# Now faster than the foe at +1.
	_turn(battle)
	assert_int(own.attack_order).is_equal(0)


func test_unburden_after_trick_or_pluck_and_no_more_given_an_item() -> void:
	var tricked := _battle(_mon(&"unburden", [&"trick"], &"leftovers"), _mon())
	var own := _own(tricked)
	var effect := BattleField.ability_of(tricked, own) as Unburden
	assert_array(_turn(tricked)).contains(["ability 0"])
	assert_bool(effect.boosted).is_true()
	assert_float(effect.stat_modifier(&"speed")).is_equal(2.0)
	assert_float(effect.stat_modifier(&"attack")).is_equal(1.0)
	# The item back: no more.
	Items.change_item(tricked, own, &"leftovers", _foe(tricked), null)
	assert_bool(effect.boosted).is_false()
	assert_float(effect.stat_modifier(&"speed")).is_equal(1.0)
	# Both holding one: swapped, still holding one.
	var swapped := _battle(
		_mon(&"unburden", [&"trick"], &"leftovers"), _mon(&"", [&"splash"], &"rocky_helmet")
	)
	assert_array(_turn(swapped)).not_contains(["ability 0"])
	var plucked := _battle(_mon(&"", [&"pluck"]), _mon(&"unburden", [&"splash"], &"oran_berry"))
	assert_array(_turn(plucked)).contains(["ability 1"])
	# Its item taken by another's Trick.
	var robbed := _battle(_mon(&"", [&"trick"]), _mon(&"unburden", [&"splash"], &"leftovers"))
	assert_array(_turn(robbed)).contains(["ability 1"])
	assert_bool((BattleField.ability_of(robbed, _foe(robbed)) as Unburden).boosted).is_true()


func test_unburden_holder_taking_another_s_item_is_not_boosted() -> void:
	var battle := _battle(_mon(&"unburden", [&"thief"]), _mon(&"", [&"splash"], &"leftovers"))
	assert_array(_turn(battle)).not_contains(["ability 0"])
	var effect := BattleField.ability_of(battle, _own(battle)) as Unburden
	assert_bool(effect.boosted).is_false()


func test_unburden_ends_as_its_holder_leaves_the_field() -> void:
	var battle := _battle(_mon(&"unburden", [&"splash"], &"leftovers"), _mon())
	var own := _own(battle)
	var effect := BattleField.ability_of(battle, own) as Unburden
	Items.change_item(battle, own, &"", _foe(battle), null)
	assert_bool(effect.boosted).is_true()
	# Coming in, or another leaving: kept.
	effect.on_switch_event(battle, own, own)
	effect.on_switch_event(battle, _foe(battle), _own(battle))
	effect.on_switch_event(battle, _foe(battle), _foe(battle))
	assert_bool(effect.boosted).is_true()
	effect.on_switch_event(battle, own, _foe(battle))
	assert_bool(effect.boosted).is_false()
