extends GdUnitTestSuite

# Rapid Spin (design 39, batch 5): its damage, then its user freed and the
# hazards on its side taken away.

const World := preload("res://tests/support/battle_world.gd")
const Spikes := preload("res://addons/wildgrass/battle/effects/spikes.gd")
const ToxicSpikes := preload("res://addons/wildgrass/battle/effects/toxic_spikes.gd")
const StealthRock := preload("res://addons/wildgrass/battle/effects/stealth_rock.gd")
const StickyWeb := preload("res://addons/wildgrass/battle/effects/sticky_web.gd")
const Mist := preload("res://addons/wildgrass/battle/effects/mist.gd")

const GONE: Array[String] = [
	"wg.battle.spikes.gone",
	"wg.battle.toxic_spikes.gone",
	"wg.battle.stealth_rock.gone",
	"wg.battle.sticky_web.gone",
]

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


## The four hazards on `side`, in that order.
static func _lay_all(battle: WgBattle, side: int) -> void:
	for made: WgBattleEffect in [
		Spikes.new(side), ToxicSpikes.new(side), StealthRock.new(side), StickyWeb.new(side)
	]:
		battle.side_effects[side].append(made)


func test_it_takes_the_hazards_off_its_side_after_its_damage_each_with_its_words() -> void:
	var battle := _battle(_party([&"rapid_spin"], 1), _party([&"splash"], 1, {}))
	_lay_all(battle, 0)
	_lay_all(battle, 1)
	battle.side_effects[0].append(Mist.new(battle, 0))
	var said := _turn(battle)
	var last := said.find("hp plainmon")
	assert_int(last).is_greater(-1)
	for key in GONE:
		var at := said.find(key)
		assert_int(at).override_failure_message(key).is_greater(last)
		last = at
	assert_array(battle.side_effects[0]).has_size(1)
	assert_bool(battle.side_effects[0][0] is Mist).is_true()
	# The foe's side kept.
	assert_array(battle.side_effects[1]).has_size(4)
	# The foe's, on its side.
	battle = _battle(_party([&"splash"], 1), _party([&"rapid_spin"], 1))
	_lay_all(battle, 1)
	said = _turn(battle)
	for key in GONE:
		assert_array(said).contains([key + ".foe"])
	assert_array(battle.side_effects[1]).is_empty()


func test_it_frees_its_user_from_a_bind_and_leech_seed() -> void:
	var battle := _battle(_party([&"rapid_spin"], 1), _party([&"wrap"], 1), &"trainer", false)
	var said := _turn(battle)
	var own: WgBattler = battle.sides[0][0]
	assert_int(said.find("wg.battle.freed")).is_greater(said.find("moved plainmon"))
	assert_object(own.effect(&"bind")).is_null()
	battle = _battle(_party([&"rapid_spin"], 1), _party([&"leech_seed"], 1), &"trainer", false)
	said = _turn(battle)
	own = battle.sides[0][0]
	assert_object(own.effect(&"leech_seed")).is_null()
	assert_array(said).not_contains(["wg.battle.leech_seed.sapped"])


func test_nothing_taken_off_when_its_blow_lands_on_none_or_on_a_doll() -> void:
	var foes: Array[WgPokemon] = [
		_world.make(&"spookmon", [&"splash"]),
		_world.make(&"plainmon", [&"protect"]),
		_world.make(&"plainmon", [&"substitute"]),
	]
	for foe in foes:
		var own_first := foe.species == &"spookmon"
		var battle := _battle(_party([&"rapid_spin"], 1), [foe], &"trainer", own_first)
		_lay_all(battle, 0)
		var said := _turn(battle)
		assert_array(said).override_failure_message(str(foe.moves[0].move)).not_contains(GONE)
		assert_array(battle.side_effects[0]).has_size(4)


func test_each_hazard_laid_by_its_move_is_taken_off_with_its_side_s_words() -> void:
	var moves := [&"spikes", &"toxic_spikes", &"stealth_rock", &"sticky_web"]
	var battle := _battle([_world.make(&"plainmon", moves)], _party([&"rapid_spin"], 1, {}))
	for index in moves.size():
		battle.choose(WgBattleChoice.use(index))
		var said := World.said(battle.play_turn())
		assert_array(said).contains([GONE[index] + ".foe"])
		assert_array(battle.side_effects[1]).is_empty()
