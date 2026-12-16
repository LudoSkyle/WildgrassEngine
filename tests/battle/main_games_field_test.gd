extends GdUnitTestSuite

# Moves on the field, the sides and switches played as the main games where
# the reference differs: Haze, Ally Switch's row, Spotlight, the moves on
# an ally only, Psychic Terrain and an ally, Copycat, Fairy Lock, Binding
# Band and Grip Claw, Shed Shell, the moves lifting a protection,
# Celebrate's words.

const World := preload("res://tests/support/battle_world.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const ProtectEffect := preload("res://addons/wildgrass/battle/effects/protect.gd")
const Held := preload("res://addons/wildgrass/battle/effects/held.gd")
const BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	var physical := WgMove.Category.PHYSICAL
	_add(
		&"spotlight",
		&"normal",
		status,
		0,
		{"target": &"adjacent_pokemon", "priority": 3, "effect": &"follow_me"}
	)
	_add(&"ally_switch", &"psychic", status, 0, {"target": &"user", "priority": 2})
	(_world.moves.find(&"ally_switch") as WgMove).effect = &"ally_switch"
	var raising := [{"stat": &"special_defense", "stages": 1}]
	_add(
		&"aromatic_mist",
		&"fairy",
		status,
		0,
		{"target": &"adjacent_ally", "effect": &"stat", "stat_changes": raising}
	)
	raising = [{"stat": &"attack", "stages": 1}]
	_add(
		&"cheer",
		&"normal",
		status,
		0,
		{"target": &"adjacent_ally", "effect": &"stat", "stat_changes": raising}
	)
	_add(&"hold_hands", &"normal", status, 0, {"target": &"adjacent_ally", "effect": &"splash"})
	_add(&"fairy_lock", &"fairy", status, 0, {"target": &"all_pokemon", "effect": &"cantflee"})
	var charged := {"effect": &"2turns", "flags": [&"contact"]}
	# Not a Ghost move here, so it touches a plainmon.
	_add(&"phantom_force", &"dark", physical, 90, charged)
	var lowering := [{"stat": &"defense", "stages": -1}]
	_add(
		&"hyperspace_fury",
		&"dark",
		physical,
		100,
		{"effect": &"self_stat", "stat_changes": lowering}
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _add(
	id: StringName, type: StringName, category: WgMove.Category, power: int, more := {}
) -> void:
	var move := WgMove.new()
	move.id = id
	move.name = String(id).capitalize()
	move.type = type
	move.category = category
	move.power = power
	move.accuracy = 0
	move.pp = 10
	for key: String in more:
		if move.get(key) is Array:
			(move.get(key) as Array).assign(more[key])
		else:
			move.set(key, more[key])
	_world.moves.register(move)


## A wild battle started, no critical hit, the player's Pokémon faster.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 6
	return battle


## A wild double started: `own` against `foe`, each a list of species
## knowing `own_known` and `foe_known`.
func _double(own: Array, own_known: Array, foe: Array, foe_known: Array = [&"splash"]) -> WgBattle:
	var battle := _world.battle(_made(own, own_known), _made(foe, foe_known))
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


func _made(species: Array, known: Array) -> Array:
	var made := []
	for id: StringName in species:
		made.append(_world.make(id, known))
	return made


## A turn: the player's move `slot` chosen, unless an effect chooses.
func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	if not battle.has_chosen():
		events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return events


## The values of the message of `key` in `events`; null if none.
static func _said(events: Array[WgBattleEvent], key: String) -> Variant:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event.values
	return null


## The HP each battler of `events` lost, by its species.
static func _lost(events: Array[WgBattleEvent]) -> Dictionary:
	var lost := {}
	for event in events:
		if event.kind == &"hp" and event.to < event.from:
			var id := event.battler.pokemon.species
			lost[id] = int(lost.get(id, 0)) + event.from - event.to
	return lost


static func _flat(battler: WgBattler) -> bool:
	return battler.stages.values().all(func(stage: int) -> bool: return stage == 0)


# --- Haze -------------------------------------------------------------------


func test_haze_takes_the_stages_of_every_pokemon_away_its_allies_too() -> void:
	var battle := _double(
		[&"plainmon", &"leafmon"], [&"haze", &"splash"], [&"plainmon", &"plainmon"]
	)
	var ally: WgBattler = battle.sides[0][1]
	ally.stages[&"attack"] = 2
	battle.sides[1][0].stages[&"evasion"] = -1
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(1))
	battle.play_turn()
	for battler: WgBattler in battle.fighting():
		assert_bool(_flat(battler)).is_true()
	# Clear Smog still takes its target's only.
	battle = _battle(
		[_world.make(&"plainmon", [&"clear_smog"]), _world.make(&"leafmon")],
		[_world.make(&"plainmon", [&"splash"])]
	)
	(battle.sides[0][1] as WgBattler).stages[&"attack"] = 2
	_turn(battle)
	assert_int((battle.sides[0][1] as WgBattler).stages[&"attack"]).is_equal(2)


# --- Ally Switch ------------------------------------------------------------


func test_ally_switch_after_a_row_of_successes_is_drawn_as_protect() -> void:
	var battle := _double(
		[&"plainmon", &"leafmon"], [&"ally_switch", &"protect", &"splash"], [&"plainmon"] as Array
	)
	battle.config.protect_divisor = 1000000.0
	var user: WgBattler = battle.sides[0][0]
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(2))
	assert_object(_said(battle.play_turn(), "wg.battle.ally_switch")).is_not_null()
	battle.choose(WgBattleChoice.use(0) if user.position == 0 else WgBattleChoice.use(2))
	battle.choose(WgBattleChoice.use(2) if user.position == 0 else WgBattleChoice.use(0))
	var events := battle.play_turn()
	assert_object(_said(events, "wg.battle.ally_switch")).is_null()
	assert_object(_said(events, "wg.battle.failed")).is_not_null()
	assert_bool(user.last_used()["success"]).is_false()
	# Its row is its own: Protect after it is not drawn against.
	battle = _double(
		[&"plainmon", &"leafmon"], [&"ally_switch", &"protect"], [&"plainmon"] as Array
	)
	battle.config.protect_divisor = 1000000.0
	user = battle.sides[0][0]
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(1))
	battle.play_turn()
	battle.choose(WgBattleChoice.use(1))
	battle.choose(WgBattleChoice.use(1))
	battle.play_turn()
	assert_str(String(user.last_used()["move"].id)).is_equal("protect")
	assert_bool(user.last_used()["success"]).is_true()


# --- Spotlight --------------------------------------------------------------


func test_spotlight_makes_its_target_the_center_of_attention() -> void:
	var battle := _double(
		[&"aquamon", &"leafmon"], [&"spotlight", &"splash"], [&"plainmon", &"plainmon"], [&"tackle"]
	)
	battle.choose(WgBattleChoice.use(0, 0, 1))
	battle.choose(WgBattleChoice.use(1))
	var events := battle.play_turn()
	assert_that(_said(events, "wg.battle.center_of_attention")).is_equal({"pokemon": "Leafmon"})
	var lost := _lost(events)
	assert_bool(lost.has(&"leafmon")).is_true()
	assert_bool(lost.has(&"aquamon")).is_false()
	assert_object((battle.sides[0][0] as WgBattler).effect(&"center_of_attention")).is_null()


# --- On an ally only ----------------------------------------------------------


func test_aromatic_mist_and_hold_hands_fail_with_no_ally_next_to_their_user() -> void:
	for id: StringName in [&"aromatic_mist", &"hold_hands"]:
		var battle := _battle([_world.make(&"plainmon", [id])], [_world.make(&"plainmon")])
		var events := _turn(battle)
		assert_object(_said(events, "wg.battle.failed")).is_not_null()
		assert_object(_said(events, "wg.battle.nothing")).is_null()
		assert_bool(_flat(battle.sides[1][0])).is_true()
		assert_bool((battle.sides[0][0] as WgBattler).last_used()["success"]).is_false()
	# Another move on an ally still aims at the foe in a single battle.
	var cheered := _battle([_world.make(&"plainmon", [&"cheer"])], [_world.make(&"plainmon")])
	_turn(cheered)
	assert_int((cheered.sides[1][0] as WgBattler).stages[&"attack"]).is_equal(1)
	# With an ally next to it, Aromatic Mist raises its Special Defense.
	var double := _double([&"plainmon", &"leafmon"], [&"aromatic_mist"], [&"plainmon"] as Array)
	double.choose(WgBattleChoice.use(0, 0, 1))
	double.choose(WgBattleChoice.use(0, 0, 0))
	double.play_turn()
	assert_int((double.sides[0][1] as WgBattler).stages[&"special_defense"]).is_greater(0)


# --- Psychic Terrain ----------------------------------------------------------


func test_psychic_terrain_lets_an_ally_s_priority_move_through() -> void:
	var battle := _battle(
		[_world.make(&"plainmon"), _world.make(&"plainmon")], [_world.make(&"plainmon")]
	)
	var own: WgBattler = battle.sides[0][0]
	var ally: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var psychic := Terrain.new(&"psychic_terrain", 5, battle)
	var jet := _world.moves.find(&"aqua_jet")
	assert_bool(psychic.on_move_prevention_target(battle, foe, own, jet)).is_true()
	assert_bool(psychic.on_move_prevention_target(battle, ally, own, jet)).is_false()
	# Misty Terrain still keeps an ally's status move off.
	var misty := Terrain.new(&"misty_terrain", 5, battle)
	var hypnosis := _world.moves.find(&"hypnosis")
	assert_bool(misty.on_move_prevention_target(battle, ally, own, hypnosis)).is_true()


# --- Copycat --------------------------------------------------------------------


func test_copycat_copies_its_user_s_own_move_when_the_last_in_the_battle() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"jab", &"copycat"])], [_world.make(&"plainmon", [&"growl"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.stages[&"speed"] = -6
	_turn(battle, 0)
	own.stages[&"speed"] = 6
	var events := _turn(battle, 1)
	assert_bool(_lost(events).has(foe.pokemon.species)).is_true()
	var used: Array = own.history.map(
		func(entry: Dictionary) -> StringName: return entry["move"].id
	)
	assert_array(used).is_equal([&"jab", &"jab", &"copycat"])
	# A move Copycat called is the last one, not Copycat.
	own.stages[&"speed"] = -6
	_turn(battle, 1)
	own.stages[&"speed"] = 6
	events = _turn(battle, 1)
	assert_object(_said(events, "wg.battle.failed")).is_null()
	used = own.history.map(func(entry: Dictionary) -> StringName: return entry["move"].id)
	assert_array(used.slice(3)).is_equal([&"growl", &"copycat", &"growl", &"copycat"])
	# Mirror Move still takes its target's only.
	var mirror := _battle(
		[_world.make(&"plainmon", [&"jab", &"mirror_move"])], [_world.make(&"plainmon", [&"growl"])]
	)
	mirror.sides[0][0].stages[&"speed"] = -6
	_turn(mirror, 0)
	mirror.sides[0][0].stages[&"speed"] = 6
	assert_object(_said(_turn(mirror, 1), "wg.battle.failed")).is_not_null()


# --- Fairy Lock -----------------------------------------------------------------


func test_fairy_lock_keeps_every_pokemon_in_during_the_next_turn_only() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"fairy_lock", &"splash"]), _world.make(&"spookmon")],
		[_world.make(&"plainmon", [&"splash"])]
	)
	var foe: WgBattler = battle.sides[1][0]
	var events := _turn(battle)
	assert_object(_said(events, "wg.battle.fairy_lock")).is_not_null()
	assert_object(foe.effect(&"cant_escape")).is_null()
	for choice: WgBattleChoice in [WgBattleChoice.switch_to(1), WgBattleChoice.run()]:
		events = battle.choose(choice)
		assert_object(_said(events, "wg.battle.cant_escape")).is_not_null()
		assert_bool(battle.has_chosen()).is_false()
	_turn(battle, 1)
	# The turn after: free again.
	battle.choose(WgBattleChoice.switch_to(1))
	assert_bool(battle.has_chosen()).is_true()
	# Mean Look still holds its target alone.
	var held := _battle([_world.make(&"plainmon", [&"mean_look"])], [_world.make(&"plainmon")])
	_turn(held)
	assert_object((held.sides[1][0] as WgBattler).effect(&"cant_escape")).is_not_null()


# --- Bind's items -------------------------------------------------------------


func test_binding_band_and_grip_claw_make_a_binding_harder_and_longer() -> void:
	var cases := [[&"binding_band", 6], [&"grip_claw", 8], [&"", 8]]
	for case: Array in cases:
		var battle := _battle(
			[_world.make(&"plainmon", [&"wrap"], 50, {"held_item": case[0]})],
			[_world.make(&"plainmon", [&"splash"])]
		)
		battle.config.bind_turns.assign([4])
		var foe: WgBattler = battle.sides[1][0]
		foe.hp = foe.max_hp
		var events := _turn(battle)
		var end_turn := 0
		for event in events:
			if event.kind == &"hp" and event.battler == foe:
				end_turn = event.from - event.to
		assert_int(end_turn).is_equal(floori(foe.max_hp / float(case[1])))
		var turns := 7 if case[0] == &"grip_claw" else 4
		assert_int(foe.effect(&"bind").counter).is_equal(turns - 1)


# --- Shed Shell ---------------------------------------------------------------


func test_shed_shell_lets_its_holder_switch_out_held_not_run_away() -> void:
	var shell := {"held_item": &"shed_shell"}
	var battle := _battle(
		[_world.make(&"plainmon", [&"splash"], 50, shell), _world.make(&"plainmon")],
		[_world.make(&"plainmon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	own.add_effect(Held.new(battle.sides[1][0]))
	assert_object(_said(battle.choose(WgBattleChoice.run()), "wg.battle.cant_escape")).is_not_null()
	battle.choose(WgBattleChoice.switch_to(1))
	assert_bool(battle.has_chosen()).is_true()
	# A wild foe that runs away still cannot, held with one.
	var wild := _world.battle(
		[_world.make(&"plainmon", [&"splash"])], [_world.make(&"plainmon", [&"splash"], 50, shell)]
	)
	wild.setup.foe_flees = true
	wild.start()
	var foe := wild.active(1)
	foe.add_effect(Held.new(wild.active(0)))
	assert_str(String(BattleAi.choose(wild, foe).kind)).is_not_equal("run")
	BattleAi.run_away(wild, foe)
	assert_bool(wild.is_over()).is_false()
	# Its AI may switch it out.
	assert_bool(BattleAi.held_unsaid(wild, foe)).is_false()
	assert_bool(BattleAi.held_unsaid(wild, foe, true)).is_true()
	# Without it: held.
	battle = _battle(
		[_world.make(&"plainmon", [&"splash"]), _world.make(&"plainmon")],
		[_world.make(&"plainmon", [&"splash"])]
	)
	(battle.sides[0][0] as WgBattler).add_effect(Held.new(battle.sides[1][0]))
	battle.choose(WgBattleChoice.switch_to(1))
	assert_bool(battle.has_chosen()).is_false()


# --- A protection lifted ------------------------------------------------------


func test_phantom_force_and_hyperspace_fury_lift_their_target_s_protection() -> void:
	for id: StringName in [&"phantom_force", &"hyperspace_fury", &"surf"]:
		var battle := _battle(
			[_world.make(&"plainmon", [id])], [_world.make(&"plainmon", [&"splash"])]
		)
		# Any species may use Hyperspace Fury here (MOV-113 aside).
		battle.config.one_species_moves.clear()
		var own: WgBattler = battle.sides[0][0]
		var foe: WgBattler = battle.sides[1][0]
		var move := _world.moves.find(id)
		foe.add_effect(ProtectEffect.new(&"protect"))
		battle.blows.clear()
		if id == &"phantom_force":
			# Charging: nothing hit, nothing lifted.
			battle.use_move(own, move, -1, 1, 0)
			assert_object(foe.effect(&"protect")).is_not_null()
		battle.blows.clear()
		battle.use_move(own, move, -1, 1, 0)
		assert_int(foe.hp).is_less(foe.max_hp)
		if id == &"surf":
			assert_object(foe.effect(&"protect")).is_not_null()
		else:
			assert_object(foe.effect(&"protect")).is_null()
	# Wide Guard stays.
	var guarded := _battle(
		[_world.make(&"plainmon", [&"hyperspace_fury"])], [_world.make(&"plainmon", [&"splash"])]
	)
	guarded.config.one_species_moves.clear()
	var target: WgBattler = guarded.sides[1][0]
	target.add_effect(ProtectEffect.new(&"wide_guard"))
	guarded.blows.clear()
	guarded.use_move(guarded.sides[0][0], _world.moves.find(&"hyperspace_fury"), -1, 1, 0)
	assert_object(target.effect(&"protect")).is_not_null()


# --- Celebrate ------------------------------------------------------------------


func test_celebrate_congratulates_the_player_splash_says_nothing_happened() -> void:
	var battle := _battle([_world.make(&"plainmon", [&"celebrate"])], [_world.make(&"plainmon")])
	battle.setup.player = "Ash"
	var events := _turn(battle)
	assert_that(_said(events, "wg.battle.celebrate")).is_equal({"player": "Ash"})
	assert_object(_said(events, "wg.battle.nothing")).is_null()
	var splash := _battle([_world.make(&"plainmon", [&"splash"])], [_world.make(&"plainmon")])
	assert_object(_said(_turn(splash), "wg.battle.nothing")).is_not_null()


func test_the_config_s_binding_items_numbers_are_checked() -> void:
	var own := WgBattleConfig.new()
	own.binding_band_part = 0
	own.grip_claw_turns = 0
	var config := WgBattleConfig.new()
	assert_int(config.take_from(own, WgBattleConfig.new()).size()).is_equal(2)
	assert_int(config.binding_band_part).is_equal(6)
	assert_int(config.grip_claw_turns).is_equal(7)
