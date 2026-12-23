extends GdUnitTestSuite

# The abilities of step 6e (feature 33) that keep something off: statuses
# (Immunity, Insomnia, Vital Spirit; Corrosion and Early Bird around
# them), a stat (Hyper Cutter), moves (Bulletproof, Soundproof, Prankster's
# Dark targets, Damp).

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Explosion := preload("res://addons/wildgrass/battle/procedures/explosion.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(species := &"plainmon", more := {}, moves: Array = [&"splash"], level := 50) -> WgPokemon:
	return _world.make(species, moves, level, more)


## A wild battle started, no critical hit, the damage's random factor at
## 100.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	return battle


func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return events


## The messages' keys and the banners ("ability plainmon").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.battler.pokemon.species)
	return found


## What `hook` adds to the battle's events.
func _told_by(battle: WgBattle, hook: Callable) -> Array[String]:
	battle.events.clear()
	hook.call()
	return _told(battle.events)


func _move(battle: WgBattle, id: StringName) -> WgMove:
	return battle.moves.find(id)


## A move made here, with `flags`.
static func _flagged(category: WgMove.Category, flags: Array[StringName]) -> WgMove:
	var made := WgMove.new()
	made.id = &"flagged"
	made.name = "Flagged"
	made.type = &"normal"
	made.category = category
	made.power = 0 if category == WgMove.Category.STATUS else 40
	made.accuracy = 100
	made.flags.assign(flags)
	return made


# --- Statuses --------------------------------------------------------------------------


func test_immunity_keeps_poison_off_and_insomnia_sleep() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"immunity"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var give := func(status: StringName, launcher: WgBattler) -> void:
		Statuses.give_status(battle, foe, status, launcher, _move(battle, &"toxic"))
	assert_array(_told_by(battle, give.bind(&"toxic", own))).is_equal(
		["ability plainmon", "wg.battle.cannot.poison.wild"]
	)
	assert_array(_told_by(battle, give.bind(&"poison", null))).is_equal(
		["ability plainmon", "wg.battle.cannot.poison.wild"]
	)
	assert_str(foe.status).is_empty()
	# Another status, or another one's: given.
	var immune := BattleField.ability_of(battle, foe)
	assert_str(immune.on_status_prevention(battle, own, &"poison", foe, null)).is_empty()
	Statuses.give_status(battle, own, &"poison", foe)
	assert_str(own.status).is_equal(&"poison")
	assert_bool(Statuses.give_status(battle, foe, &"paralysis", own)).is_true()
	battle.cure(foe)
	# Insomnia and Vital Spirit: sleep.
	for kept: StringName in [&"insomnia", &"vital_spirit"]:
		foe.ability = kept
		assert_array(_told_by(battle, give.bind(&"sleep", own))).is_equal(
			["ability plainmon", "wg.battle.stays_awake.wild"]
		)
		assert_bool(Statuses.give_status(battle, foe, &"poison", own)).is_true()
		battle.cure(foe)


func test_a_mold_breaker_gives_the_status_then_it_is_cured_after_the_action() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {"ability": &"mold_breaker"}, [&"hypnosis"])],
		[_mon(&"plainmon", {"ability": &"insomnia"})]
	)
	_move(battle, &"hypnosis").accuracy = 0
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	var given := told.find("wg.battle.status.sleep.wild")
	assert_int(given).is_greater(-1)
	assert_array(told.slice(given + 1, given + 3)).is_equal(
		["ability plainmon", "wg.battle.woke_up.wild"]
	)
	assert_str(foe.status).is_empty()


func test_immunity_cures_its_poison_on_entering() -> void:
	var poisoned := _mon(&"plainmon", {"ability": &"immunity"})
	var battle := _battle([_mon(), poisoned], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var other: WgBattler = battle.sides[0][1]
	var immune := BattleField.ability_of(battle, other)
	other.status = &"poison"
	# Another entering, or another status: nothing.
	assert_array(_told_by(battle, immune.on_switch_event.bind(battle, other, own))).is_empty()
	other.status = &"burn"
	assert_array(_told_by(battle, immune.on_switch_event.bind(battle, own, other))).is_empty()
	other.status = &"poison"
	assert_array(_told_by(battle, immune.on_switch_event.bind(battle, own, other))).is_equal(
		["ability plainmon", "wg.battle.cured.poison"]
	)
	assert_str(other.status).is_empty()
	# Fainted: nothing.
	other.status = &"toxic"
	other.hp = 0
	assert_array(_told_by(battle, immune.on_post_action_event.bind(battle))).is_empty()
	assert_str(other.status).is_equal(&"toxic")


func test_corrosion_poisons_poison_and_steel_types_but_not_one_with_a_status() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {"ability": &"corrosion"})], [_mon(&"toximon"), _mon(&"ironmon")]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var steel: WgBattler = battle.sides[1][1]
	assert_bool(Statuses.give_status(battle, foe, &"toxic", own)).is_true()
	assert_bool(Statuses.give_status(battle, steel, &"poison", own)).is_true()
	battle.cure(foe)
	# Another status, or with no launcher of Corrosion: refused.
	assert_bool(Statuses.give_status(battle, foe, &"poison", null)).is_false()
	assert_bool(Statuses.give_status(battle, steel, &"burn", own)).is_false()
	steel.status = &""
	assert_bool(Statuses.give_status(battle, foe, &"poison", steel)).is_false()
	var fire: WgBattler = battle.sides[1][1]
	fire.types.assign([&"fire"])
	assert_bool(Statuses.give_status(battle, fire, &"burn", own)).is_false()


func test_early_bird_sleeps_half_as_long() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"early_bird"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	battle.config.sleep_min = 5
	battle.config.sleep_max = 5
	Statuses.give_status(battle, foe, &"sleep", own)
	assert_int(foe.status_count).is_equal(2)
	Statuses.give_status(battle, own, &"sleep", foe)
	assert_int(own.status_count).is_equal(5)


# --- A stat ----------------------------------------------------------------------------


func test_hyper_cutter_keeps_its_attack() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"growl"])], [_mon(&"plainmon", {"ability": &"hyper_cutter"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	assert_int(foe.stages[&"attack"]).is_equal(0)
	assert_array(told).contains(["ability plainmon", "wg.battle.attack_not_lowered.wild"])
	# Another stat, no launcher, itself: lowered.
	assert_bool(Statuses.change_stage(battle, foe, &"defense", -1, own)).is_true()
	assert_bool(Statuses.change_stage(battle, foe, &"attack", -1)).is_true()
	assert_bool(Statuses.change_stage(battle, foe, &"attack", -1, foe)).is_true()
	assert_int(foe.stages[&"attack"]).is_equal(-2)
	# A mold breaker lowers it.
	own.ability = &"mold_breaker"
	assert_bool(Statuses.change_stage(battle, foe, &"attack", -1, own)).is_true()
	# Keen Eye keeps accuracy only.
	foe.ability = &"keen_eye"
	own.ability = &""
	assert_bool(Statuses.change_stage(battle, foe, &"attack", -1, own)).is_true()
	assert_bool(Statuses.change_stage(battle, foe, &"accuracy", -1, own)).is_false()


# --- Moves kept off --------------------------------------------------------------------


func test_bulletproof_and_soundproof_keep_their_moves_off() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"bulletproof"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var ball := _flagged(WgMove.Category.PHYSICAL, [&"ballistic"])
	var sound := _flagged(WgMove.Category.STATUS, [&"sound"])
	var immune := func(user: WgBattler, target: WgBattler, move: WgMove) -> bool:
		var guard := BattleField.ability_of(battle, foe)
		return guard.on_move_ability_immunity(battle, user, target, move)
	var told := _told_by(battle, func() -> void: assert_bool(immune.call(own, foe, ball)).is_true())
	assert_array(told).is_equal(["ability plainmon"])
	assert_bool(immune.call(own, foe, sound)).is_false()
	assert_bool(immune.call(foe, own, ball)).is_false()
	foe.ability = &"soundproof"
	assert_bool(immune.call(own, foe, sound)).is_true()
	assert_bool(immune.call(own, foe, ball)).is_false()
	own.ability = &"mold_breaker"
	assert_bool(immune.call(own, foe, sound)).is_false()
	# In a turn: "It doesn't affect…".
	own.ability = &""
	var procedure := battle.procedures.procedure_for(sound)
	told = _told_by(battle, func() -> void: procedure.reach(battle, own, foe, sound))
	assert_array(told).is_equal(["ability plainmon", "wg.battle.no_effect.wild"])


func test_prankster_hastens_status_moves_that_don_t_affect_a_dark_foe() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {"ability": &"prankster"}, [&"growl", &"tackle"])], [_mon(), _mon()]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var growl := _move(battle, &"growl")
	var tackle := _move(battle, &"tackle")
	assert_int(BattleField.priority_of(battle, own, growl)).is_equal(1)
	assert_int(BattleField.priority_of(battle, own, tackle)).is_equal(0)
	assert_int(BattleField.priority_of(battle, foe, growl)).is_equal(0)
	var prank := BattleField.ability_of(battle, own)
	assert_int(prank.move_priority(foe, growl, 0)).is_equal(0)
	var procedure := battle.procedures.procedure_for(growl)
	assert_bool(procedure.is_immune(battle, own, foe, growl)).is_false()
	foe.types.assign([&"dark"])
	assert_bool(procedure.is_immune(battle, own, foe, growl)).is_true()
	assert_bool(procedure.is_immune(battle, foe, own, growl)).is_false()
	# Not its damaging moves; not without Prankster; not on its own side.
	(
		assert_bool(battle.procedures.procedure_for(tackle).is_immune(battle, own, foe, tackle))
		. is_false()
	)
	own.ability = &""
	assert_bool(procedure.is_immune(battle, own, foe, growl)).is_false()
	own.ability = &"prankster"
	own.types.assign([&"dark"])
	var other: WgBattler = battle.sides[1][1]
	other.types.assign([&"dark"])
	foe.ability = &"prankster"
	assert_bool(procedure.is_immune(battle, foe, other, growl)).is_false()
	var told := _told(_turn(battle))
	assert_array(told).contains(["wg.battle.no_effect.wild"])


func test_damp_keeps_explosion_from_going_off() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"explosion"])], [_mon(&"plainmon", {"ability": &"damp"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	assert_array(told).contains(["wg.battle.failed"])
	assert_array(told).not_contains(["ability plainmon"])
	assert_int(own.hp).is_equal(own.max_hp)
	assert_int(foe.hp).is_equal(foe.max_hp)
	# Its own Damp too; not a fainted one's.
	assert_bool(Explosion._damp(battle, battle.sides[0][0])).is_true()
	foe.ability = &""
	assert_bool(Explosion._damp(battle, battle.sides[0][0])).is_false()
	own.ability = &"damp"
	assert_bool(Explosion._damp(battle, battle.sides[0][0])).is_true()
	own.ability = &""
	foe.ability = &"damp"
	foe.hp = 0
	assert_bool(Explosion._damp(battle, battle.sides[0][0])).is_false()
	foe.hp = foe.max_hp
	# A mold breaker's goes off.
	var explosion := _move(battle, &"explosion")
	var procedure := battle.procedures.procedure_for(explosion)
	own.ability = &"mold_breaker"
	assert_bool(procedure.proceed(battle, own, explosion, [foe] as Array[WgBattler])).is_true()
	assert_int(own.hp).is_equal(0)


func test_damp_of_one_off_the_field_does_nothing() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"explosion"]), _mon(&"plainmon", {"ability": &"damp"})], [_mon()]
	)
	assert_bool(Explosion._damp(battle, battle.sides[0][0])).is_false()
	_turn(battle)
	assert_int(battle.sides[0][0].hp).is_equal(0)
