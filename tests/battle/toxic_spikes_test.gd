extends GdUnitTestSuite

# Toxic Spikes (design 39, batch 5): layers on the foes' side, poisoning who
# comes in.

const World := preload("res://tests/support/battle_world.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const ToxicSpikes := preload("res://addons/wildgrass/battle/effects/toxic_spikes.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## `count` Plainmons knowing `moves` (with `more`).
func _party(moves: Array, count: int, more := {}) -> Array:
	var party := []
	for _index in count:
		party.append(_world.make(&"plainmon", moves, 50, more))
	return party


## A battle of `kind`: the player's `own` against `foe`; started, the
## player's faster unless `own_first` is false, nothing said yet.
func _battle(own: Array, foe: Array, kind := &"trainer", own_first := true) -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1 if own_first else -1
	battle.events.clear()
	return battle


## A turn, the player's first move used unless forced: what is said.
func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	if not battle.has_chosen():
		events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return World.said(events)


## `layers` of poison spikes on `side`.
static func _lay(battle: WgBattle, side: int, layers := 1) -> ToxicSpikes:
	var spikes := ToxicSpikes.new(side)
	spikes.layers = layers
	battle.side_effects[side].append(spikes)
	return spikes


## The player's first switches to its second: what is said.
static func _switched_in(battle: WgBattle) -> Array[String]:
	battle.choose(WgBattleChoice.switch_to(1))
	return World.said(battle.play_turn())


## The player's Plainmon, then `species` with `more`, against a Plainmon;
## `layers` on the player's side.
func _coming(species: StringName, more := {}, layers := 1) -> WgBattle:
	var own := [_world.make(&"plainmon", [&"splash"]), _world.make(species, [&"splash"], 50, more)]
	var battle := _battle(own, _party([&"splash"], 1))
	_lay(battle, 0, layers)
	return battle


func test_toxic_spikes_lay_up_to_two_layers_on_the_foes_side() -> void:
	var battle := _battle(_party([&"toxic_spikes"], 1), _party([&"splash"], 1))
	for layers in 2:
		assert_array(_turn(battle)).contains(["wg.battle.toxic_spikes.foe"])
		var spikes := battle.side_effects[1][0] as ToxicSpikes
		assert_int(spikes.layers).is_equal(layers + 1)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.toxic_spikes.foe"])
	assert_int((battle.side_effects[1][0] as ToxicSpikes).layers).is_equal(2)
	assert_array(battle.side_effects[0]).is_empty()
	# The foe's, on the player's side.
	battle = _battle(_party([&"splash"], 1), _party([&"toxic_spikes"], 1))
	assert_array(_turn(battle)).contains(["wg.battle.toxic_spikes"])
	assert_array(battle.side_effects[0]).has_size(1)
	assert_array(battle.side_effects[1]).is_empty()


func test_toxic_spikes_are_laid_whatever_the_foe_does() -> void:
	for move: StringName in [&"protect", &"dig", &"substitute"]:
		var battle := _battle(
			_party([&"toxic_spikes"], 1), [_world.make(&"plainmon", [move])], &"trainer", false
		)
		assert_array(_turn(battle)).contains(["wg.battle.toxic_spikes.foe"])
		assert_array(battle.side_effects[1]).has_size(1)


func test_one_layer_poisons_one_coming_in_two_badly() -> void:
	for layers: int in [1, 2]:
		var battle := _coming(&"plainmon", {}, layers)
		var status := &"poison" if layers == 1 else &"toxic"
		var said := _switched_in(battle)
		assert_str(String((battle.sides[0][1] as WgBattler).status)).is_equal(status)
		assert_int(said.find("wg.battle.status." + status)).is_greater(
			said.find("send_out plainmon")
		)
	# Spikes on the foe's side: nothing.
	var battle := _battle(_party([&"splash"], 2), _party([&"splash"], 1))
	_lay(battle, 1, 2)
	_switched_in(battle)
	assert_str(String((battle.sides[0][1] as WgBattler).status)).is_empty()


func test_off_the_ground_a_steel_type_or_heavy_duty_boots_keep_it_off() -> void:
	var cases: Array[Array] = [
		[&"birdmon", {}],
		[&"plainmon", {"ability": &"levitate"}],
		[&"plainmon", {"held_item": &"air_balloon"}],
		[&"ironmon", {}],
		[&"plainmon", {"held_item": &"heavy_duty_boots"}],
	]
	for case in cases:
		var battle := _coming(case[0], case[1])
		var said := _switched_in(battle)
		assert_str(String((battle.sides[0][1] as WgBattler).status)).is_empty()
		assert_array(said).not_contains(["wg.battle.cannot.poison"])
		assert_object(Statuses.side_effect(battle, 0, &"toxic_spikes")).is_not_null()
	# An Iron Ball holds a Flying type down; Magic Guard keeps no status off.
	for case: Array in [
		[&"birdmon", {"held_item": &"iron_ball"}], [&"plainmon", {"ability": &"magic_guard"}]
	]:
		var battle := _coming(case[0], case[1])
		_switched_in(battle)
		assert_str(String((battle.sides[0][1] as WgBattler).status)).is_equal("poison")


func test_a_grounded_poison_type_coming_in_takes_them_away() -> void:
	for more: Dictionary in [{}, {"held_item": &"heavy_duty_boots"}]:
		var battle := _coming(&"toximon", more, 2)
		var said := _switched_in(battle)
		assert_array(said).contains(["wg.battle.toxic_spikes.gone"])
		assert_array(said).not_contains(["wg.battle.cannot.poison"])
		assert_object(Statuses.side_effect(battle, 0, &"toxic_spikes")).is_null()
		assert_str(String((battle.sides[0][1] as WgBattler).status)).is_empty()
	# Off the ground, it leaves them.
	var battle := _coming(&"toximon", {"held_item": &"air_balloon"})
	assert_array(_switched_in(battle)).not_contains(["wg.battle.toxic_spikes.gone"])
	assert_object(Statuses.side_effect(battle, 0, &"toxic_spikes")).is_not_null()
	# A trainer's, on its side.
	var foes := _party([&"splash"], 1) + [_world.make(&"toximon", [&"splash"])]
	battle = _battle(_party([&"tackle"], 1), foes)
	(battle.sides[1][0] as WgBattler).hp = 1
	_lay(battle, 1)
	assert_array(_turn(battle)).contains(["wg.battle.toxic_spikes.gone.foe"])
	assert_object(Statuses.side_effect(battle, 1, &"toxic_spikes")).is_null()


func test_one_with_a_status_or_immunity_is_not_poisoned_with_its_words() -> void:
	var battle := _coming(&"plainmon")
	var coming: WgBattler = battle.sides[0][1]
	coming.status = &"burn"
	coming.pokemon.status = &"burn"
	assert_array(_switched_in(battle)).contains(["wg.battle.cannot.poison"])
	assert_str(String(coming.status)).is_equal("burn")
	battle = _coming(&"plainmon", {"ability": &"immunity"})
	var said := _switched_in(battle)
	assert_int(said.find("wg.battle.cannot.poison")).is_greater(said.find("ability plainmon"))
	assert_str(String((battle.sides[0][1] as WgBattler).status)).is_empty()


func test_emergency_exit_poisoned_coming_in_leaves_once_the_poison_brings_it_to_half() -> void:
	var own := [
		_world.make(&"plainmon", [&"splash"]),
		_world.make(&"plainmon", [&"splash"], 50, {"ability": &"emergency_exit"}),
		_world.make(&"plainmon", [&"splash"]),
	]
	var battle := _battle(own, _party([&"splash"], 1))
	_lay(battle, 0)
	var holder: WgBattler = battle.sides[0][1]
	@warning_ignore("integer_division")
	holder.hp = holder.max_hp / 2 + holder.max_hp / 8 - 1
	var said := _switched_in(battle)
	assert_int(said.find("ability plainmon")).is_greater(said.find("wg.battle.hurt_by_poison"))
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
