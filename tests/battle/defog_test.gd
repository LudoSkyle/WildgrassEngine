extends GdUnitTestSuite

# Defog (design 39, batch 5): its target's evasion, then its user freed, the
# hazards on each side and its targets' walls blown away.

const World := preload("res://tests/support/battle_world.gd")
const Spikes := preload("res://addons/wildgrass/battle/effects/spikes.gd")
const ToxicSpikes := preload("res://addons/wildgrass/battle/effects/toxic_spikes.gd")
const StealthRock := preload("res://addons/wildgrass/battle/effects/stealth_rock.gd")
const StickyWeb := preload("res://addons/wildgrass/battle/effects/sticky_web.gd")
const Mist := preload("res://addons/wildgrass/battle/effects/mist.gd")
const Wall := preload("res://addons/wildgrass/battle/effects/wall.gd")
const Safeguard := preload("res://addons/wildgrass/battle/effects/safeguard.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

const GONE: Array[String] = [
	"wg.battle.spikes.gone",
	"wg.battle.toxic_spikes.gone",
	"wg.battle.stealth_rock.gone",
	"wg.battle.sticky_web.gone",
]
const ENDED: Array[String] = [
	"wg.battle.reflect.ended",
	"wg.battle.light_screen.ended",
	"wg.battle.aurora_veil.ended",
	"wg.battle.mist.ended",
	"wg.battle.safeguard.ended",
]

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## `count` Plainmons knowing `moves`.
func _party(moves: Array, count := 1) -> Array:
	var party := []
	for _index in count:
		party.append(_world.make(&"plainmon", moves))
	return party


## A battle: the player's `own` against `foe`; started, the player's faster
## unless `own_first` is false, nothing said yet.
func _battle(own: Array, foe: Array, own_first := true) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"trainer")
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


## The four hazards on `side`, then its walls, Mist and Safeguard, in that
## order.
static func _lay_all(battle: WgBattle, side: int) -> void:
	for made: WgBattleEffect in [
		Spikes.new(side),
		ToxicSpikes.new(side),
		StealthRock.new(side),
		StickyWeb.new(side),
		Wall.new(battle, &"reflect", side, 5),
		Wall.new(battle, &"light_screen", side, 5),
		Wall.new(battle, &"aurora_veil", side, 5),
		Mist.new(battle, side),
		Safeguard.new(side),
	]:
		battle.side_effects[side].append(made)


## Where each of `keys` (with `suffix`) is said after `from`, in order:
## the last place, -1 if one is missing or out of order.
static func _in_order(said: Array[String], keys: Array[String], suffix: String, from: int) -> int:
	var last := from
	for key in keys:
		var at := said.find(key + suffix)
		if at <= last:
			return -1
		last = at
	return last


func test_it_blows_the_hazards_off_each_side_and_the_walls_off_its_target_s() -> void:
	var battle := _battle(_party([&"defog"]), _party([&"splash"]))
	_lay_all(battle, 0)
	_lay_all(battle, 1)
	var said := _turn(battle)
	# Its Mist keeps its evasion.
	assert_int(battle.sides[1][0].stages[&"evasion"]).is_equal(0)
	# Its stages first, then each side, the player's first.
	var kept := said.find("wg.battle.mist.protected.foe")
	assert_int(kept).is_greater(said.find("wg.battle.used"))
	var last := _in_order(said, GONE, "", kept)
	assert_int(last).is_greater(-1)
	last = _in_order(said, GONE, ".foe", last)
	assert_int(last).is_greater(-1)
	assert_int(_in_order(said, ENDED, ".foe", said.find(GONE[3] + ".foe"))).is_greater(-1)
	assert_array(said).not_contains(ENDED)
	# Its own side keeps its walls, Mist and Safeguard.
	var own: Array[StringName] = []
	for effect: WgBattleEffect in battle.side_effects[0]:
		own.append(effect.name)
	assert_array(own).contains_exactly(
		[&"reflect", &"light_screen", &"aurora_veil", &"mist", &"safeguard"]
	)
	assert_array(battle.side_effects[1]).is_empty()


func test_the_foe_s_blows_the_player_s_walls_away_with_their_words() -> void:
	var battle := _battle(_party([&"splash"]), _party([&"defog"]))
	_lay_all(battle, 0)
	var said := _turn(battle)
	assert_int(_in_order(said, GONE + ENDED, "", -1)).is_greater(-1)
	assert_array(battle.side_effects[0]).is_empty()


func test_it_frees_its_user_from_a_bind_and_leech_seed() -> void:
	var battle := _battle(_party([&"defog"]), _party([&"wrap"]), false)
	var said := _turn(battle)
	assert_int(said.find("wg.battle.freed")).is_greater(said.find("moved plainmon"))
	var own: WgBattler = battle.sides[0][0]
	assert_object(own.effect(&"bind")).is_null()
	assert_int(battle.sides[1][0].stages[&"evasion"]).is_equal(-1)
	battle = _battle(_party([&"defog"]), _party([&"leech_seed"]), false)
	said = _turn(battle)
	own = battle.sides[0][0]
	assert_object(own.effect(&"leech_seed")).is_null()
	assert_array(said).not_contains(["wg.battle.leech_seed.sapped"])


func test_a_doll_or_mist_keeps_the_evasion_but_not_the_walls() -> void:
	# A doll: its evasion kept, its side's walls and hazards gone.
	var battle := _battle(_party([&"defog"]), _party([&"substitute"]), false)
	_lay_all(battle, 1)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_int(battle.sides[1][0].stages[&"evasion"]).is_equal(0)
	assert_array(battle.side_effects[1]).is_empty()
	# Mist: its evasion kept, then Mist gone with the rest.
	battle = _battle(_party([&"defog"]), _party([&"splash"]))
	battle.side_effects[1].append(Mist.new(battle, 1))
	said = _turn(battle)
	assert_int(battle.sides[1][0].stages[&"evasion"]).is_equal(0)
	var kept := said.find("wg.battle.mist.protected.foe")
	assert_int(kept).is_greater(-1)
	assert_int(said.find("wg.battle.mist.ended.foe")).is_greater(kept)


func test_nothing_blown_away_through_protect() -> void:
	var battle := _battle(_party([&"defog"]), _party([&"protect"]), false)
	_lay_all(battle, 0)
	_lay_all(battle, 1)
	var said := _turn(battle)
	assert_array(said).not_contains(GONE)
	assert_array(battle.side_effects[0]).has_size(9)
	assert_array(battle.side_effects[1]).has_size(9)


func test_it_lifts_the_fog_first_with_its_words() -> void:
	var battle := _battle(_party([&"defog"]), _party([&"splash"]))
	battle.weather = Weather.new(&"fog", -1)
	_lay_all(battle, 1)
	var said := _turn(battle)
	var lifted := said.find("wg.battle.fog.ended")
	assert_int(lifted).is_greater(said.find("wg.battle.used"))
	assert_int(said.find(GONE[0] + ".foe")).is_greater(lifted)
	assert_object(battle.weather).is_null()
	# Any other weather stays.
	battle = _battle(_party([&"defog"]), _party([&"splash"]))
	battle.weather = Weather.new(&"rain", 5)
	said = _turn(battle)
	assert_array(said).not_contains(["wg.battle.fog.ended", "wg.battle.rain.ended"])
	assert_str(String(battle.weather.name)).is_equal("rain")
