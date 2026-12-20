extends GdUnitTestSuite

# Move mechanics as the reference plays them (lot 6): a doll's HP caps a
# blow, a powder move does nothing to a Grass type, a critical hit on
# several names its target, Damp's banner before Mind Blown fails, Yawn on
# Minior's Meteor form, Protean once the move is usable, moves on every
# ally but the user; Heal Bell and Soundproof, Mist and Sticky Web, the
# weather's blows by place, a Revive back on an empty place.

const World := preload("res://tests/support/battle_world.gd")
const Formulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const Targets := preload("res://addons/wildgrass/battle/battle_targets.gd")
const Field := preload("res://addons/wildgrass/battle/battle_field.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const Mist := preload("res://addons/wildgrass/battle/effects/mist.gd")
const StickyWeb := preload("res://addons/wildgrass/battle/effects/sticky_web.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	_move(&"mm_quake", &"ground", WgMove.Category.PHYSICAL, 100, {"target": &"adjacent_all_foe"})
	_move(&"mm_rock_slide", &"rock", WgMove.Category.PHYSICAL, 75, {"target": &"adjacent_all_foe"})
	var bell := {"accuracy": 0, "target": &"all_ally", "effect": &"heal_bell"}
	_move(&"mm_heal_bell", &"normal", status, 0, bell.merged({"flags": [&"sound"]}))
	_move(&"mm_aromatherapy", &"grass", status, 0, bell)
	_move(
		&"mm_coaching",
		&"fighting",
		status,
		0,
		{
			"accuracy": 0,
			"target": &"all_ally_but_user",
			"effect": &"stat",
			"stat_changes": [{"stat": &"attack", "stages": 1}]
		}
	)
	# Minior: its Meteor form first, then a core.
	var minior := WgSpecies.new()
	minior.id = &"minior"
	minior.name = "Minior"
	for form_id in 2:
		var shape := WgSpeciesForm.new()
		shape.form = form_id
		shape.types.assign([&"rock", &"flying"])
		for stat in WgPokemon.STATS:
			shape.base_stats[stat] = 60
		shape.female_rate = -1.0
		minior.forms.append(shape)
	_world.species.register(minior)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _move(
	id: StringName, type: StringName, category: WgMove.Category, power: int, more := {}
) -> void:
	var move := WgMove.new()
	move.id = id
	move.name = String(id).capitalize()
	move.type = type
	move.category = category
	move.power = power
	move.accuracy = 100
	move.pp = 10
	for key: String in more:
		if move.get(key) is Array:
			(move.get(key) as Array).assign(more[key])
		else:
			move.set(key, more[key])
	_world.moves.register(move)


func _mon(species := &"plainmon", moves: Array = [&"splash"], more := {}, level := 50) -> WgPokemon:
	return _world.make(species, moves, level, more)


## A battle started, no critical hit, a double if said.
func _battle(own: Array, foe: Array, double := false, kind := &"wild") -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


## A turn, each of the player's on the field using its move `slot`: what
## is said.
func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	while not battle.has_chosen():
		events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return events


## The species of each battler a message of `key` (any variant) is about.
static func _about(events: Array[WgBattleEvent], key: String) -> Array[StringName]:
	var found: Array[StringName] = []
	for event in events:
		if event.kind == &"message" and event.key.begins_with(key) and event.battler != null:
			found.append(event.battler.pokemon.species)
	return found


# --- Substitute ----------------------------------------------------------------------


func test_a_blow_on_a_doll_is_capped_at_the_doll_s_hp_not_its_holder_s() -> void:
	var battle := _battle([_mon(&"plainmon", [&"tackle"], {}, 100)], [_mon()])
	var user: WgBattler = battle.sides[0][0]
	var target: WgBattler = battle.sides[1][0]
	var tackle: WgMove = battle.moves.find(&"tackle")
	target.hp = 3
	assert_int(Formulas.damage(battle, user, target, tackle, false)).is_equal(3)
	var doll := Substitute.new(battle, target)
	target.add_effect(doll)
	var dealt := Formulas.damage(battle, user, target, tackle, false)
	assert_int(dealt).is_greater(3)
	assert_int(dealt).is_less_equal(doll.hp)
	# Past the doll (Infiltrator), its holder's HP again.
	user.ability = &"infiltrator"
	assert_int(Formulas.damage(battle, user, target, tackle, false)).is_equal(3)


# --- Powder --------------------------------------------------------------------------


func test_a_powder_move_doesn_t_affect_a_grass_type_at_all() -> void:
	var battle := _battle([_mon(&"plainmon", [&"cotton_spore"])], [_mon(&"leafmon")])
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.no_effect.wild"])
	assert_array(keys).not_contains(["wg.battle.unaffected.wild"])
	assert_int((battle.sides[1][0] as WgBattler).stages.get(&"speed", 0)).is_equal(0)
	# On its own user, a Grass type, it may.
	var spore: WgMove = battle.moves.find(&"cotton_spore")
	var leaf: WgBattler = battle.sides[1][0]
	var procedure := battle.procedures.procedure_for(spore)
	assert_bool(procedure.is_immune(battle, leaf, leaf, spore)).is_false()
	# Another type: its Speed falls.
	battle = _battle([_mon(&"plainmon", [&"cotton_spore"])], [_mon(&"aquamon")])
	_turn(battle)
	assert_int((battle.sides[1][0] as WgBattler).stages.get(&"speed", 0)).is_equal(-2)


# --- Critical hits ---------------------------------------------------------------------


func test_a_critical_hit_on_several_names_each_target() -> void:
	var battle := _battle(
		_pair(&"plainmon", [&"mm_rock_slide"]), _pair(&"aquamon", [&"splash"]), true
	)
	battle.config.critical_rates.assign([100000])
	var events := _turn(battle)
	var keys := World.keys(events)
	assert_int(keys.count("wg.battle.critical_on.wild")).is_equal(4)
	assert_array(keys).not_contains(["wg.battle.critical"])
	assert_array(_about(events, "wg.battle.critical_on")).contains_exactly(
		[&"aquamon", &"aquamon", &"aquamon", &"aquamon"]
	)


func test_a_critical_hit_on_one_reached_says_it_alone() -> void:
	# One target; then a move on several reaching one (the other immune).
	var battle := _battle(_pair(&"plainmon", [&"tackle"]), _pair(&"aquamon", [&"splash"]), true)
	battle.config.critical_rates.assign([100000])
	var keys := World.keys(_turn(battle))
	assert_int(keys.count("wg.battle.critical")).is_equal(2)
	assert_array(keys).not_contains(["wg.battle.critical_on.wild"])
	battle = _battle(
		[_mon(&"plainmon", [&"mm_quake"]), _mon()], [_mon(&"aquamon"), _mon(&"birdmon")], true
	)
	battle.config.critical_rates.assign([100000])
	keys = World.keys(_turn(battle))
	assert_int(keys.count("wg.battle.critical")).is_equal(1)
	assert_array(keys).not_contains(["wg.battle.critical_on.wild"])


func _pair(species: StringName, moves: Array) -> Array:
	return [_mon(species, moves), _mon(species, moves)]


# --- Teravolt and Turboblaze -------------------------------------------------------------


func test_teravolt_and_turboblaze_say_their_own_aura_as_they_come_in() -> void:
	var keys := {
		&"mold_breaker": "wg.battle.mold_breaker.wild",
		&"teravolt": "wg.battle.teravolt.wild",
		&"turboblaze": "wg.battle.turboblaze.wild",
	}
	for breaker: StringName in keys:
		var battle := _world.battle([_mon()], [_mon(&"flamon", [&"splash"], {"ability": breaker})])
		var said := World.said(battle.start())
		var at := said.find(keys[breaker])
		assert_int(at).is_greater(0)
		assert_str(said[at - 1]).is_equal("ability flamon")


# --- Damp and Mind Blown -------------------------------------------------------------------


func test_mind_blown_fails_on_damp_after_its_holder_s_banner() -> void:
	var battle := _battle(
		[_mon(&"plainmon", [&"mind_blown"])], [_mon(&"aquamon", [&"splash"], {"ability": &"damp"})]
	)
	var user: WgBattler = battle.sides[0][0]
	var said := World.said(_turn(battle))
	var at := said.find("ability aquamon")
	assert_int(at).is_greater(said.find("wg.battle.used"))
	assert_str(said[at + 1]).is_equal("wg.battle.failed")
	assert_int(user.hp).is_equal(user.max_hp)
	# Breaking the mold, it goes off.
	battle = _battle(
		[_mon(&"plainmon", [&"mind_blown"], {"ability": &"mold_breaker"})],
		[_mon(&"aquamon", [&"splash"], {"ability": &"damp"})]
	)
	battle.events.clear()
	said = World.said(_turn(battle))
	assert_array(said).not_contains(["wg.battle.failed"])


# --- Yawn on Minior -----------------------------------------------------------------------


func test_yawn_fails_to_affect_minior_in_its_meteor_form() -> void:
	var battle := _battle([_mon(&"plainmon", [&"yawn"])], [_mon(&"minior")])
	var minior: WgBattler = battle.sides[1][0]
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.yawn.failed_to_affect.wild"])
	assert_object(minior.effect(&"drowsiness")).is_null()
	# Its core: drowsy.
	battle = _battle([_mon(&"plainmon", [&"yawn"])], [_mon(&"minior")])
	minior = battle.sides[1][0]
	minior.form = 1
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.yawn.drowsy.wild"])
	assert_object(minior.effect(&"drowsiness")).is_not_null()


# --- Protean -----------------------------------------------------------------------------


func test_protean_changes_nothing_for_a_move_its_user_cannot_use() -> void:
	# Last Resort before its user used its other move: "But it failed!".
	var battle := _battle(
		[_mon(&"toximon", [&"last_resort", &"splash"], {"ability": &"protean"})], [_mon()]
	)
	var user: WgBattler = battle.sides[0][0]
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.failed"])
	assert_array(keys).not_contains(["wg.battle.protean"])
	assert_array(user.types).is_equal([&"poison"])
	# A move it can use: its type.
	battle = _battle([_mon(&"toximon", [&"tackle"], {"ability": &"protean"})], [_mon()])
	user = battle.sides[0][0]
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.protean"])
	assert_array(user.types).is_equal([&"normal"])


func test_whether_the_move_is_usable_is_asked_with_nothing_said_or_drawn() -> void:
	var battle := _battle([_mon(&"toximon", [&"protect"], {"ability": &"protean"})], [_mon()])
	var user: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var protect: WgMove = battle.moves.find(&"protect")
	var procedure := battle.procedures.procedure_for(protect)
	# Protect draws its odds once another acts after its user.
	user.attack_order = 0
	foe.attack_order = 1
	var targets: Array[WgBattler] = [user]
	battle.events.clear()
	var state := battle.random.state
	Field.played(battle, procedure, user, protect, targets)
	assert_int(battle.random.state).is_equal(state)
	assert_array(World.said(battle.events)).is_equal(["ability toximon", "wg.battle.protean"])


# --- Every ally but the user ----------------------------------------------------------------


func test_a_move_on_every_ally_but_its_user_reaches_its_partners_only() -> void:
	var battle := _battle(
		[_mon(&"plainmon", [&"mm_coaching"]), _mon(&"aquamon", [&"splash"])],
		_pair(&"flamon", [&"splash"]),
		true
	)
	var user: WgBattler = battle.active(0, 0)
	var partner: WgBattler = battle.active(0, 1)
	var coaching: WgMove = battle.moves.find(&"mm_coaching")
	assert_array(Targets.targets(battle, user, coaching, 1, 0)).contains_exactly([partner])
	assert_array(Targets.reachable(battle, user, coaching)).contains_exactly([partner])
	assert_array(Targets.choosable(battle, user, coaching)).is_empty()
	_turn(battle)
	assert_int(partner.stages.get(&"attack", 0)).is_equal(1)
	assert_int(user.stages.get(&"attack", 0)).is_equal(0)
	# Alone, it reaches no one.
	battle = _battle([_mon(&"plainmon", [&"mm_coaching"])], [_mon()])
	user = battle.sides[0][0]
	assert_array(Targets.targets(battle, user, coaching, 1, 0)).is_empty()


# --- Heal Bell and Soundproof ---------------------------------------------------------------


func test_heal_bell_leaves_a_soundproof_partner_on_the_field_uncured() -> void:
	var battle := _battle(
		[
			_mon(&"plainmon", [&"mm_heal_bell"]),
			_mon(&"aquamon", [&"splash"], {"ability": &"soundproof"}),
			_mon(&"leafmon")
		],
		_pair(&"flamon", [&"splash"]),
		true
	)
	var user: WgBattler = battle.active(0, 0)
	var partner: WgBattler = battle.active(0, 1)
	var benched: WgBattler = battle.sides[0][2]
	user.status = &"burn"
	partner.status = &"poison"
	benched.status = &"sleep"
	var said := World.said(_turn(battle))
	var banner := said.find("ability aquamon")
	assert_int(banner).is_greater(-1)
	assert_str(said[banner + 1]).is_equal("wg.battle.no_effect")
	assert_array(said).contains(["wg.battle.cured.burn", "wg.battle.woke_up"])
	assert_array(said).not_contains(["wg.battle.cured.poison"])
	assert_array([user.status, partner.status, benched.status]).is_equal([&"", &"poison", &""])


func test_heal_bell_cures_its_soundproof_user_and_aromatherapy_a_soundproof_partner() -> void:
	var battle := _battle(
		[_mon(&"plainmon", [&"mm_heal_bell"], {"ability": &"soundproof"})], [_mon()]
	)
	var user: WgBattler = battle.sides[0][0]
	user.status = &"burn"
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.cured.burn"])
	assert_str(String(user.status)).is_empty()
	battle = _battle(
		[
			_mon(&"plainmon", [&"mm_aromatherapy"]),
			_mon(&"aquamon", [&"splash"], {"ability": &"soundproof"})
		],
		_pair(&"flamon", [&"splash"]),
		true
	)
	var partner: WgBattler = battle.active(0, 1)
	partner.status = &"poison"
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.cured.poison"])
	assert_str(String(partner.status)).is_empty()


# --- Mist and Sticky Web ---------------------------------------------------------------------


func test_mist_keeps_sticky_web_s_drop_off() -> void:
	var battle := _battle([_mon(), _mon(&"aquamon")], [_mon()], false, &"trainer")
	battle.side_effects[0].append(StickyWeb.new(0))
	Statuses.add_side_effect(battle, 0, Mist.new(battle, 0))
	battle.choose(WgBattleChoice.switch_to(1))
	var said := World.said(battle.play_turn())
	var caught := said.find("wg.battle.sticky_web.caught")
	assert_int(caught).is_greater(-1)
	assert_str(said[caught + 1]).is_equal("wg.battle.mist.protected")
	assert_int((battle.sides[0][1] as WgBattler).stages.get(&"speed", 0)).is_equal(0)


# --- The weather's blows ---------------------------------------------------------------------


func test_a_sandstorm_hurts_by_place_the_player_s_side_first() -> void:
	# The foes faster, the player's second faster than its first.
	var battle := _battle(
		[_mon(&"plainmon", [&"splash"], {}, 5), _mon(&"toximon", [&"splash"], {}, 10)],
		[_mon(&"flamon", [&"splash"], {}, 90), _mon(&"aquamon", [&"splash"], {}, 100)],
		true
	)
	battle.weather = Weather.new(&"sandstorm", 5)
	var hurt := _about(_turn(battle), "wg.battle.sandstorm.buffeted")
	assert_array(hurt).is_equal([&"plainmon", &"toximon", &"flamon", &"aquamon"])
	# Places, not the party's order.
	var first: WgBattler = battle.sides[0][0]
	var second: WgBattler = battle.sides[0][1]
	first.position = 1
	second.position = 0
	hurt = _about(_turn(battle), "wg.battle.sandstorm.buffeted")
	assert_array(hurt).is_equal([&"toximon", &"plainmon", &"flamon", &"aquamon"])


# --- Revive -----------------------------------------------------------------------------------


func test_a_revive_puts_a_fainted_one_back_on_its_empty_place() -> void:
	var revive := WgItem.new()
	revive.id = &"revive"
	revive.kind = &"heal"
	revive.name = "Revive"
	revive.battle_usable = true
	revive.data = {"hp_rate": 0.5, "statuses": [&"fainted"]}
	_world.items.register(revive)
	_world.bag.add(&"revive", 1)
	var battle := _battle([_mon(), _mon(&"aquamon")], _pair(&"flamon", [&"splash"]), true)
	battle.active(0, 1).hp = 0
	assert_object(battle.needs()["battler"]).is_same(battle.active(0, 0))
	battle.choose(WgBattleChoice.use_item(&"revive", 1))
	var events := battle.play_turn()
	var said := World.said(events)
	var back := said.find("send_out aquamon")
	assert_int(back).is_greater(said.find("hp aquamon"))
	assert_int(int(events[back].values["position"])).is_equal(1)
	# It chooses again in its place.
	battle.choose(WgBattleChoice.use(0))
	assert_object(battle.needs().get("battler")).is_same(battle.active(0, 1))
	assert_bool(battle.active(0, 1).is_alive()).is_true()
	# One on the bench comes back there.
	_world.bag.add(&"revive", 1)
	battle = _battle([_mon(), _mon(&"aquamon")], [_mon(&"flamon")])
	battle.sides[0][1].hp = 0
	battle.choose(WgBattleChoice.use_item(&"revive", 1))
	said = World.said(battle.play_turn())
	assert_array(said).contains(["hp aquamon"])
	assert_array(said).not_contains(["send_out aquamon"])
