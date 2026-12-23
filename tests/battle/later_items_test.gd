extends GdUnitTestSuite

# The held items of the later games: Covert Cloak, Clear Amulet, Room
# Service, Eject Pack, Throat Spray.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const StickyWeb := preload("res://addons/wildgrass/battle/effects/sticky_web.gd")
const TrickRoom := preload("res://addons/wildgrass/battle/effects/trick_room.gd")

const ITEMS: Array[StringName] = [
	&"covert_cloak", &"clear_amulet", &"room_service", &"eject_pack", &"throat_spray"
]

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id in ITEMS:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		_world.items.register(item)
	var status := WgMove.Category.STATUS
	_world._move(&"trick_room", &"psychic", status, 0, {"accuracy": 0, "effect": &"trick_room"})
	_world._move(
		&"overheat",
		&"fire",
		WgMove.Category.SPECIAL,
		10,
		{"effect": &"self_stat", "stat_changes": [{"stat": &"special_attack", "stages": -2}]}
	)
	_world._move(
		&"sing", &"normal", status, 0, {"accuracy": 0, "effect": &"splash", "flags": [&"sound"]}
	)
	for id: StringName in [&"sappy_seed", &"eerie_spell"]:
		_world._move(id, &"normal", WgMove.Category.PHYSICAL, 40, {"effect": id})
	var down := [{"stat": &"attack", "stages": -1}, {"stat": &"special_attack", "stages": -1}]
	_world._move(
		&"parting_shot", &"normal", status, 0, {"effect": &"parting_shot", "stat_changes": down}
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(item := &"", moves: Array = [&"splash"], ability := &"", level := 50) -> WgPokemon:
	return _world.make(&"plainmon", moves, level, {"held_item": item, "ability": ability})


## A started battle, no critical hit, the random factor at 100, the
## player's first faster.
func _battle(own: Array, foe: Array, kind := &"trainer") -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.events.clear()
	for battler: WgBattler in battle.fighting():
		battler.set_basis(&"speed", 500 if battler.side == 0 else 100)
	return battle


func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return _told(events)


## The messages' keys and the banners ("item 0 eject_pack").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"item":
			found.append("item %d %s" % [event.battler.side, event.what])
	return found


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


# --- Covert Cloak --------------------------------------------------------------


func test_covert_cloak_keeps_a_damaging_move_s_added_effects_off_its_holder() -> void:
	var battle := _battle([_mon()], [_mon(&"covert_cloak")], &"wild")
	var own := _own(battle)
	var foe := _foe(battle)
	for status: StringName in [&"burn", &"flinch", &"confusion"]:
		battle.events.clear()
		assert_bool(Statuses.give_status(battle, foe, status, own, _move(&"bite"))).is_false()
		assert_array(_told(battle.events)).is_equal(["item 1 covert_cloak"])
	battle.events.clear()
	var slap := _move(&"mud_slap")
	assert_bool(Statuses.change_stage(battle, foe, &"accuracy", -1, own, slap)).is_false()
	assert_array(_told(battle.events)).is_equal(["item 1 covert_cloak"])
	# A rise is let through, and another's drop is not its business.
	assert_bool(Statuses.change_stage(battle, foe, &"attack", 1, own, slap)).is_true()
	var cloak := BattleField.item_of(battle, foe)
	assert_str(cloak.on_status_prevention(battle, own, &"burn", foe, slap)).is_empty()
	assert_str(cloak.on_stat_decrease_prevention(battle, own, &"speed", -1, null, slap)).is_empty()
	var other: WgBattler = _battle([_mon()], [_mon()]).sides[1][0]
	assert_str(cloak.on_status_prevention(battle, other, &"burn", own, slap)).is_empty()


func test_covert_cloak_lets_status_moves_its_own_and_no_move_s_through() -> void:
	var battle := _battle([_mon()], [_mon(&"covert_cloak")], &"wild")
	var own := _own(battle)
	var foe := _foe(battle)
	assert_bool(Statuses.change_stage(battle, foe, &"attack", -1, own, _move(&"growl"))).is_true()
	assert_bool(Statuses.change_stage(battle, foe, &"attack", -1, foe, _move(&"bite"))).is_true()
	assert_bool(Statuses.change_stage(battle, foe, &"attack", -1, own)).is_true()
	assert_bool(Statuses.change_stage(battle, foe, &"speed", -1)).is_true()
	assert_bool(Statuses.give_status(battle, foe, &"paralysis", own, _move(&"growl"))).is_true()
	battle.cure(foe)
	assert_bool(Statuses.give_status(battle, foe, &"burn", null, _move(&"bite"))).is_true()
	battle.cure(foe)
	foe.ability = &"klutz"
	assert_bool(Statuses.give_status(battle, foe, &"burn", own, _move(&"bite"))).is_true()


func test_covert_cloak_keeps_psychic_noise_and_anchor_shot_from_acting() -> void:
	for worn: bool in [true, false]:
		var item := &"covert_cloak" if worn else &""
		var battle := _battle(
			[_mon(&"", [&"psychic_noise", &"anchor_shot", &"mean_look"])],
			[_mon(item, [&"splash"], &"", 100)],
			&"wild"
		)
		var foe := _foe(battle)
		var told := _turn(battle)
		assert_array(told).contains(["wg.battle.used"])
		assert_bool("wg.battle.heal_blocked.wild" in told).is_equal(not worn)
		assert_int(told.count("item 1 covert_cloak")).is_equal(1 if worn else 0)
		assert_int(foe.hp).is_less(foe.max_hp)
		told = _turn(battle, 1)
		assert_bool(foe.effect(&"cant_escape") == null).is_equal(worn)
		assert_int(told.count("item 1 covert_cloak")).is_equal(1 if worn else 0)
		# A status move holds it all the same.
		_turn(battle, 2)
		assert_object(foe.effect(&"cant_escape")).is_not_null()


func test_covert_cloak_keeps_sappy_seed_and_eerie_spell_from_acting() -> void:
	for worn: bool in [true, false]:
		var item := &"covert_cloak" if worn else &""
		var battle := _battle(
			[_mon(&"", [&"sappy_seed", &"eerie_spell"])],
			[_mon(item, [&"splash"], &"", 100)],
			&"wild"
		)
		var foe := _foe(battle)
		var told := _turn(battle)
		assert_bool(foe.effect(&"leech_seed") == null).is_equal(worn)
		assert_int(told.count("item 1 covert_cloak")).is_equal(1 if worn else 0)
		var left := foe.moves[0].pp
		told = _turn(battle, 1)
		# Its own Splash this turn costs one.
		assert_int(foe.moves[0].pp).is_equal(left - 1 if worn else left - 4)
		assert_int(told.count("item 1 covert_cloak")).is_equal(1 if worn else 0)


# --- Clear Amulet --------------------------------------------------------------


func test_clear_amulet_keeps_its_holder_s_stats_from_another_s_drops() -> void:
	var battle := _battle([_mon()], [_mon(&"clear_amulet")], &"wild")
	var own := _own(battle)
	var foe := _foe(battle)
	var kept := ["item 1 clear_amulet", "wg.battle.stats_not_lowered.wild"]
	assert_bool(Statuses.change_stage(battle, foe, &"attack", -1, own, _move(&"growl"))).is_false()
	assert_array(_told(battle.events)).is_equal(kept)
	battle.events.clear()
	# No one's (Sticky Web), then a mold breaker's.
	assert_bool(Statuses.change_stage(battle, foe, &"speed", -1)).is_false()
	own.ability = &"mold_breaker"
	assert_bool(Statuses.change_stage(battle, foe, &"attack", -1, own, _move(&"growl"))).is_false()
	assert_array(_told(battle.events)).is_equal(kept + kept)
	assert_int(foe.stages[&"attack"]).is_equal(0)


func test_clear_amulet_lets_its_holder_s_own_drops_rises_and_the_others_through() -> void:
	var battle := _battle([_mon()], [_mon(&"clear_amulet")], &"wild")
	var own := _own(battle)
	var foe := _foe(battle)
	assert_bool(Statuses.change_stage(battle, foe, &"attack", -1, foe)).is_true()
	assert_bool(Statuses.change_stage(battle, foe, &"attack", 1, own)).is_true()
	assert_bool(Statuses.change_stage(battle, own, &"attack", -1, foe)).is_true()
	var amulet := BattleField.item_of(battle, foe)
	assert_str(amulet.on_stat_decrease_prevention(battle, own, &"speed", -1, own, null)).is_empty()


func test_clear_amulet_keeps_an_intimidate_off() -> void:
	var battle := _world.battle(
		[_mon(&"", [&"splash"], &"intimidate")], [_mon(&"clear_amulet")], 1, &"wild"
	)
	assert_array(_told(battle.start())).contains(["item 1 clear_amulet"])
	assert_int(_foe(battle).stages[&"attack"]).is_equal(0)


# --- Room Service --------------------------------------------------------------


func test_room_service_lowers_the_speed_once_trick_room_starts_then_is_used_up() -> void:
	var battle := _battle([_mon(&"", [&"splash", &"trick_room"])], [_mon(&"room_service")])
	var foe := _foe(battle)
	assert_array(_turn(battle)).not_contains(["item 1 room_service"])
	var told := _turn(battle, 1)
	var banner := told.find("item 1 room_service")
	assert_int(banner).is_greater(told.find("wg.battle.trick_room"))
	assert_str(told[banner + 1]).is_equal("wg.battle.stat.speed.fell.foe")
	assert_int(foe.stages[&"speed"]).is_equal(-1)
	assert_str(foe.held_item + foe.kept_item).is_empty()


func test_room_service_acts_as_its_holder_comes_in_under_trick_room() -> void:
	var battle := _battle([_mon(), _mon(&"room_service")], [_mon()])
	battle.field_effects.append(TrickRoom.new())
	var next: WgBattler = battle.sides[0][1]
	battle._recall(_own(battle))
	battle._send_out(next, 0)
	BattleField.enter(battle, _own(battle), next)
	assert_int(next.stages[&"speed"]).is_equal(-1)
	assert_str(next.held_item).is_empty()


func test_room_service_is_kept_while_the_speed_can_t_fall_or_its_holder_is_out() -> void:
	var battle := _battle([_mon(&"room_service")], [_mon()])
	var own := _own(battle)
	battle.field_effects.append(TrickRoom.new())
	var effect := BattleField.item_of(battle, own)
	own.stages[&"speed"] = -6
	effect.on_post_action_event(battle)
	assert_str(own.held_item).is_equal("room_service")
	own.stages[&"speed"] = 0
	own.position = -1
	effect.on_post_action_event(battle)
	assert_str(own.held_item).is_equal("room_service")
	own.position = 0
	effect.on_post_action_event(battle)
	assert_str(own.held_item).is_empty()


# --- Eject Pack ----------------------------------------------------------------


func test_eject_pack_makes_its_holder_leave_once_a_foe_lowered_a_stat() -> void:
	var battle := _battle([_mon(&"", [&"growl"])], [_mon(&"eject_pack"), _mon()])
	var foe := _foe(battle)
	var told := _turn(battle)
	assert_int(told.count("item 1 eject_pack")).is_equal(1)
	var fell := told.find("wg.battle.stat.attack.fell.foe")
	assert_int(fell).is_greater(-1)
	assert_int(told.find("item 1 eject_pack")).is_greater(fell)
	assert_bool(foe.on_field()).is_false()
	assert_object(battle.active(1)).is_same(battle.sides[1][1])
	assert_str(foe.held_item + foe.kept_item).is_empty()


func test_eject_pack_asks_the_player_after_its_own_drop() -> void:
	var battle := _battle([_mon(&"eject_pack", [&"overheat"]), _mon()], [_mon()])
	assert_array(_turn(battle)).contains(["item 0 eject_pack"])
	assert_str(battle.needs()["kind"]).is_equal("replace")
	battle.replace(1)
	assert_object(battle.active(0)).is_same(battle.sides[0][1])
	assert_str(battle.needs()["kind"]).is_equal("choice")


func test_eject_pack_answers_an_intimidate_as_the_battle_starts() -> void:
	var battle := _world.battle(
		[_mon(&"eject_pack"), _mon()], [_mon(&"", [&"splash"], &"intimidate")], 1, &"trainer"
	)
	assert_array(_told(battle.start())).contains(["item 0 eject_pack"])
	assert_str(battle.needs()["kind"]).is_equal("replace")
	battle.replace(1)
	assert_object(battle.active(0)).is_same(battle.sides[0][1])
	assert_int(battle.turn).is_equal(0)
	assert_str(battle.needs()["kind"]).is_equal("choice")


func test_eject_pack_answers_an_intimidate_that_comes_in_during_the_battle() -> void:
	# In place of a fainted one, at the end of the turn: the player is asked.
	var scary := _mon(&"", [&"splash"], &"intimidate")
	var battle := _battle([_mon(&"eject_pack", [&"tackle"]), _mon()], [_mon(), scary])
	_foe(battle).hp = 1
	assert_array(_turn(battle)).contains(["item 0 eject_pack"])
	assert_str(battle.needs()["kind"]).is_equal("replace")
	battle.replace(1)
	assert_object(battle.active(0)).is_same(battle.sides[0][1])
	assert_str(battle.needs()["kind"]).is_equal("choice")
	# The player's, chosen in place of its fainted one: the foe leaves at once.
	battle = _battle([_mon(), scary], [_mon(&"eject_pack", [&"tackle"]), _mon()])
	_own(battle).hp = 1
	_turn(battle)
	battle.replace(1)
	assert_object(battle.active(1)).is_same(battle.sides[1][1])
	assert_array(battle.switch_requests).is_empty()
	assert_str(battle.needs()["kind"]).is_equal("choice")


func test_eject_pack_answers_a_sticky_web_as_its_holder_comes_in() -> void:
	var battle := _battle([_mon(), _mon(&"eject_pack"), _mon()], [_mon()])
	battle.side_effects[0].append(StickyWeb.new())
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	assert_str(battle.sides[0][1].held_item).is_empty()
	assert_str(battle.needs()["kind"]).is_equal("replace")
	battle.replace(2)
	assert_object(battle.active(0)).is_same(battle.sides[0][2])
	assert_str(battle.needs()["kind"]).is_equal("choice")


func test_eject_pack_is_kept_with_no_one_to_come_in_a_rampage_or_on_a_rise() -> void:
	var battle := _battle([_mon(&"", [&"growl"])], [_mon(&"eject_pack")])
	assert_array(_turn(battle)).not_contains(["item 1 eject_pack"])
	assert_str(_foe(battle).held_item).is_equal("eject_pack")
	battle = _battle([_mon()], [_mon(&"eject_pack"), _mon()])
	var foe := _foe(battle)
	Statuses.change_stage(battle, foe, &"attack", 1)
	Statuses.change_stage(battle, _own(battle), &"attack", -1)
	BattleField.item_of(battle, foe).on_stat_change_post(
		battle, _own(battle), &"attack", -1, null, null
	)
	assert_str(foe.held_item).is_equal("eject_pack")
	assert_array(battle.switch_requests).is_empty()
	var rampage := WgBattleEffect.new()
	rampage.name = &"forced_move"
	foe.add_effect(rampage)
	Statuses.change_stage(battle, foe, &"attack", -1)
	assert_str(foe.held_item).is_equal("eject_pack")
	# Freed since: the drop of before is forgotten.
	rampage.kill()
	BattleField.item_of(battle, foe).on_post_action_event(battle)
	assert_str(foe.held_item).is_equal("eject_pack")


func test_eject_pack_is_kept_when_parting_shot_s_user_already_leaves() -> void:
	var battle := _battle([_mon(&"", [&"parting_shot"]), _mon()], [_mon(&"eject_pack"), _mon()])
	assert_array(_turn(battle)).not_contains(["item 1 eject_pack"])
	assert_int(_foe(battle).stages[&"attack"]).is_equal(-1)
	assert_str(battle.needs()["kind"]).is_equal("replace")
	battle.replace(1)
	assert_bool(_foe(battle).on_field()).is_true()
	assert_str(_foe(battle).held_item).is_equal("eject_pack")


# --- Throat Spray --------------------------------------------------------------


func test_throat_spray_raises_the_special_attack_after_a_sound_move_then_is_used_up() -> void:
	for sound: StringName in [&"hyper_voice", &"sing"]:
		var battle := _battle([_mon(&"throat_spray", [sound])], [_mon(&"", [&"splash"], &"", 100)])
		var own := _own(battle)
		var told := _turn(battle)
		var banner := told.find("item 0 throat_spray")
		assert_int(banner).is_greater(told.find("wg.battle.used"))
		assert_str(told[banner + 1]).is_equal("wg.battle.throat_spray")
		assert_array(told).not_contains(["wg.battle.stat.special_attack.rose"])
		assert_int(own.stages[&"special_attack"]).is_equal(1)
		assert_str(own.held_item + own.kept_item).is_empty()


func test_throat_spray_is_kept_after_another_move_a_failure_or_a_foe_s_sound() -> void:
	var battle := _battle(
		[_mon(&"throat_spray", [&"tackle", &"hyper_voice"])],
		[_mon(&"", [&"hyper_voice"], &"", 100)]
	)
	var own := _own(battle)
	own.max_hp = 9999
	own.hp = 9999
	assert_array(_turn(battle)).not_contains(["item 0 throat_spray"])
	assert_str(own.held_item).is_equal("throat_spray")
	# No effect on a Ghost type: the move failed.
	var ghost: Array[StringName] = [&"ghost"]
	_foe(battle).set_types(ghost)
	var told := _turn(battle, 1)
	assert_array(told).contains(["wg.battle.no_effect.foe"])
	assert_array(told).not_contains(["item 0 throat_spray"])
	assert_str(own.held_item).is_equal("throat_spray")


func test_throat_spray_is_kept_once_the_battle_is_won_or_at_the_highest_stage() -> void:
	var voice := [&"hyper_voice"]
	var battle := _battle(
		[_mon(&"throat_spray", voice, &"", 100)], [_mon(&"", [&"splash"], &"", 2)]
	)
	assert_array(_turn(battle)).not_contains(["item 0 throat_spray"])
	assert_str(_own(battle).held_item).is_equal("throat_spray")
	battle = _battle([_mon(&"throat_spray", voice)], [_mon(&"", [&"splash"], &"", 100)])
	_own(battle).stages[&"special_attack"] = 6
	assert_array(_turn(battle)).not_contains(["item 0 throat_spray"])
	assert_str(_own(battle).held_item).is_equal("throat_spray")


func test_throat_spray_got_after_the_sound_move_waits_for_the_next() -> void:
	var battle := _battle([_mon(&"", [&"hyper_voice"])], [_mon(&"", [&"splash"], &"", 100)])
	var own := _own(battle)
	_turn(battle)
	own.held_item = &"throat_spray"
	BattleField.item_of(battle, own).on_post_action_event(battle)
	assert_str(own.held_item).is_equal("throat_spray")


func test_throat_spray_turned_by_contrary_says_the_stage_that_fell() -> void:
	var battle := _battle(
		[_mon(&"throat_spray", [&"hyper_voice"], &"contrary")], [_mon(&"", [&"splash"], &"", 100)]
	)
	var told := _turn(battle)
	assert_array(told).contains(["wg.battle.stat.special_attack.fell"])
	assert_array(told).not_contains(["wg.battle.throat_spray"])
	assert_int(_own(battle).stages[&"special_attack"]).is_equal(-1)
