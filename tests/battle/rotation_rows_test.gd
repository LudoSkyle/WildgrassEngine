extends GdUnitTestSuite

# Rotation battles' rows of design 46 not proven before: a move on several
# reaching only the front, Metronome calling Acupressure, Slow Start's
# count, an ability's weather, Flower Gift, the Choice items' lock and
# Encore kept, an item from the bag on one at the back, Attract and Leech
# Seed as the one tied to them rotates out.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const EncoreMark := preload("res://addons/wildgrass/battle/effects/encore.gd")


## The foe's choice, aimed at the player's front, whatever it may do.
class Chosen:
	extends WgBattleScript

	var chosen: WgBattleChoice

	func choice_of(_battle: WgBattle, battler: WgBattler) -> WgBattleChoice:
		if chosen == null or battler.side != 1:
			return null
		chosen.target_side = 0
		chosen.target_position = 0
		return chosen


var _world: World


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	var around := {"target": &"adjacent_all_pokemon"}
	_world._move(&"wave", &"water", WgMove.Category.SPECIAL, 60, around)
	_world._move(&"metronome", &"normal", status, 0, {"effect": &"metronome", "accuracy": 0})
	var pressing := {"accuracy": 0, "target": &"user_or_adjacent_ally", "effect": &"acupressure"}
	_world._move(&"acupressure", &"normal", status, 0, pressing)
	for id: StringName in [&"choice_band"]:
		var held := WgItem.new()
		held.id = id
		held.name = String(id).capitalize()
		_world.items.register(held)
	var potion := WgItem.new()
	potion.id = &"potion"
	potion.kind = &"heal"
	potion.name = "Potion"
	potion.battle_usable = true
	potion.consumed = true
	potion.data = {"hp": 20}
	_world.items.register(potion)
	var cherry := WgSpecies.new()
	cherry.id = &"cherrymon"
	cherry.name = "Cherrymon"
	for form_id: int in [0, 1]:
		var shape := WgSpeciesForm.new()
		shape.form = form_id
		shape.types.assign([&"grass"])
		for stat in WgPokemon.STATS:
			shape.base_stats[stat] = 50
		shape.female_rate = -1.0
		cherry.forms.append(shape)
	_world.species.register(cherry)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(species: StringName, known: Array = [&"splash"], more := {}) -> WgPokemon:
	return _world.make(species, known, 50, more)


## Amy's `foe` against Red's `own`, in rotation, started; no critical hit,
## the damage's roll at its top.
func _rotation(own: Array, foe: Array, seed := 1) -> WgBattle:
	var setup := WgBattleSetup.wild(own, foe)
	setup.kind = &"trainer"
	setup.rotation = true
	setup.player = "Red"
	var amy := WgTrainer.new()
	amy.id = &"amy"
	amy.name = "Amy"
	setup.trainers.assign([amy])
	setup.trainer_bags.append({})
	var battle := _world.battles.create(setup)
	battle.seed_all(seed)
	battle.config.random_min = 100
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


## Red's three, the front's, the left one's and the right one's moves.
func _own(front: Array, left: Array = [&"splash"], right: Array = [&"splash"]) -> Array:
	return [_mon(&"plainmon", front), _mon(&"leafmon", left), _mon(&"birdmon", right)]


## Amy's three, all of `known`.
func _foes(known: Array = [&"splash"]) -> Array:
	return [_mon(&"flamon", known), _mon(&"aquamon", known), _mon(&"icemon", known)]


## The move `index` of the one at the back on the `way` side, rotated in.
static func _rotating(way: StringName, index := 0) -> WgBattleChoice:
	var choice := WgBattleChoice.use(index)
	choice.rotate = way
	return choice


static func _turn(battle: WgBattle, choice: WgBattleChoice) -> Array[String]:
	battle.choose(choice)
	return World.said(battle.play_turn())


## Every one of `battlers` at its max HP.
static func _unhurt(battlers: Array) -> bool:
	return battlers.all(func(each: WgBattler) -> bool: return each.hp == each.max_hp)


func test_a_move_on_every_one_around_reaches_only_the_foe_s_front() -> void:
	var battle := _rotation(_own([&"wave"]), _foes())
	var foe := battle.active(1)
	_turn(battle, WgBattleChoice.use(0))
	assert_int(foe.hp).is_less(foe.max_hp)
	assert_bool(_unhurt(battle.sides[0])).is_true()
	assert_bool(_unhurt([battle.sides[1][1], battle.sides[1][2]])).is_true()


func test_metronome_calling_acupressure_raises_its_user_never_one_at_the_back() -> void:
	var battle := _rotation(_own([&"metronome"]), _foes())
	battle.config.calling.metronome_excluded.clear()
	for id in battle.moves.ids():
		if id != &"acupressure":
			battle.config.calling.metronome_excluded.append(String(id))
	var own := battle.active(0)
	_turn(battle, WgBattleChoice.use(0))
	assert_int(_raised(own)).is_equal(2)
	for back: WgBattler in [battle.sides[0][1], battle.sides[0][2]]:
		assert_int(_raised(back)).is_equal(0)


## The stages `battler` rose, summed.
static func _raised(battler: WgBattler) -> int:
	var sum := 0
	for stat: StringName in battler.stages:
		sum += battler.stages[stat]
	return sum


func test_slow_start_counts_the_turns_at_the_back_and_a_rotation_does_not_restart_it() -> void:
	var own := _own([&"splash"])
	own[1] = _mon(&"leafmon", [&"splash"], {"ability": &"slow_start"})
	var battle := _rotation(own, _foes())
	var leaf: WgBattler = battle.sides[0][1]
	for _turn_index in 4:
		_turn(battle, WgBattleChoice.use(0))
	_turn(battle, _rotating(&"left"))
	assert_object(battle.active(0)).is_same(leaf)
	assert_float(BattleField.ability_of(battle, leaf).stat_modifier(&"attack")).is_equal(1.0)


func test_slow_start_rotated_out_and_back_goes_on_counting() -> void:
	var own := _own([&"splash"])
	own[0] = _mon(&"plainmon", [&"splash"], {"ability": &"slow_start"})
	var battle := _rotation(own, _foes())
	var plain := battle.active(0)
	_turn(battle, _rotating(&"left"))
	assert_object(battle.active(0)).is_not_same(plain)
	_turn(battle, _rotating(&"right"))
	assert_object(battle.active(0)).is_same(plain)
	var start := BattleField.ability_of(battle, plain)
	# Counted from the start, the turn at the back too: halved till turn 5.
	assert_float(start.stat_modifier(&"attack")).is_equal(0.5)
	_turn(battle, WgBattleChoice.use(0))
	_turn(battle, WgBattleChoice.use(0))
	assert_float(start.stat_modifier(&"attack")).is_equal(0.5)
	_turn(battle, WgBattleChoice.use(0))
	assert_float(start.stat_modifier(&"attack")).is_equal(1.0)


func test_an_ability_s_weather_stays_as_its_user_rotates_out() -> void:
	var own := _own([&"splash"])
	own[0] = _mon(&"plainmon", [&"splash"], {"ability": &"drizzle"})
	var battle := _rotation(own, _foes())
	assert_str(String(BattleField.weather_felt(battle))).is_equal("rain")
	_turn(battle, _rotating(&"left"))
	assert_str(String(BattleField.weather_felt(battle))).is_equal("rain")


func test_flower_gift_at_the_back_raises_no_one_nor_takes_its_form() -> void:
	var own := _own([&"splash"])
	own[1] = _mon(&"cherrymon", [&"splash"], {"ability": &"flower_gift"})
	var battle := _rotation(own, _foes())
	var front := battle.active(0)
	var cherry: WgBattler = battle.sides[0][1]
	var attack := BattleFormulas.stat_of(battle, front, &"attack")
	Weather.start(battle, &"sunny", null)
	assert_int(BattleFormulas.stat_of(battle, front, &"attack")).is_equal(attack)
	assert_int(cherry.look_form()).is_equal(0)


func test_flower_gift_rotated_in_in_the_sun_takes_its_form_and_raises_itself() -> void:
	var own := _own([&"splash"])
	own[1] = _mon(&"cherrymon", [&"splash"], {"ability": &"flower_gift"})
	var battle := _rotation(own, _foes())
	var cherry: WgBattler = battle.sides[0][1]
	var attack := BattleFormulas.stat_of(battle, cherry, &"attack")
	Weather.start(battle, &"sunny", null)
	var said := _turn(battle, _rotating(&"left"))
	assert_object(battle.active(0)).is_same(cherry)
	assert_int(BattleFormulas.stat_of(battle, cherry, &"attack")).is_equal(floori(attack * 1.5))
	assert_int(cherry.look_form()).is_equal(1)
	# Its banner then its form, once it stands at the front.
	var rotated := said.find("rotate leafmon")
	assert_int(said.find("ability cherrymon")).is_greater(rotated)
	assert_int(said.find("form cherrymon")).is_greater(said.find("ability cherrymon"))


func test_a_choice_item_s_lock_is_kept_through_a_rotation() -> void:
	var own := _own([&"splash"], [&"tackle", &"scratch"])
	(own[1] as WgPokemon).held_item = "choice_band"
	var battle := _rotation(own, _foes())
	var leaf: WgBattler = battle.sides[0][1]
	_turn(battle, _rotating(&"left"))
	_turn(battle, _rotating(&"right"))
	assert_object(battle.active(0)).is_not_same(leaf)
	# At the back, locked into Tackle: Scratch refused as it is chosen.
	assert_array(battle.usable_moves(leaf)).is_equal([0])
	var told := World.keys(battle.choose(_rotating(&"left", 1)))
	assert_bool(battle.has_chosen()).is_false()
	assert_array(told).contains(["wg.battle.cannot_use"])


func test_encore_is_kept_through_a_rotation_its_turns_paused_at_the_back() -> void:
	var battle := _rotation(_own([&"tackle", &"scratch"]), _foes())
	var plain := battle.active(0)
	_turn(battle, WgBattleChoice.use(0))
	plain.add_effect(EncoreMark.new(battle.moves.find(&"tackle"), 3))
	var encore := plain.effect(&"encore")
	var left := encore.counter
	_turn(battle, _rotating(&"left"))
	_turn(battle, WgBattleChoice.use(0))
	assert_bool(encore.is_dead()).is_false()
	assert_int(encore.counter).is_equal(left)
	assert_array(battle.usable_moves(plain)).is_equal([0])
	battle.choose(_rotating(&"right", 1))
	assert_bool(battle.has_chosen()).is_false()


func test_an_item_from_the_bag_heals_one_at_the_back() -> void:
	_world.bag.add(&"potion", 1)
	var battle := _rotation(_own([&"splash"]), _foes())
	var leaf: WgBattler = battle.sides[0][1]
	leaf.hp -= 30
	_turn(battle, WgBattleChoice.use_item(&"potion", 1))
	assert_int(leaf.hp).is_equal(leaf.max_hp - 10)
	assert_int(_world.bag.count(&"potion")).is_equal(0)
	assert_object(battle.active(0)).is_same(battle.sides[0][0])


func test_attract_ends_as_the_one_loved_rotates_out_and_stays_ended() -> void:
	var own := _own([&"attract"])
	(own[0] as WgPokemon).gender = WgPokemon.Gender.MALE
	var foes := _foes()
	(foes[0] as WgPokemon).gender = WgPokemon.Gender.FEMALE
	var battle := _rotation(own, foes)
	var foe := battle.active(1)
	_turn(battle, WgBattleChoice.use(0))
	var love := foe.effect(&"attract")
	assert_object(love).is_not_null()
	assert_bool(love.is_dead()).is_false()
	_turn(battle, _rotating(&"left"))
	assert_bool(love.is_dead()).is_true()
	_turn(battle, _rotating(&"right"))
	assert_object(battle.active(0)).is_same(battle.sides[0][0])
	assert_bool(love.is_dead()).is_true()


func test_leech_seed_drains_to_the_one_rotated_in_at_its_seeder_s_place() -> void:
	var battle := _rotation(_own([&"leech_seed"]), _foes())
	var plain := battle.active(0)
	var leaf: WgBattler = battle.sides[0][1]
	_turn(battle, WgBattleChoice.use(0))
	var foe := battle.active(1)
	assert_object(foe.effect(&"leech_seed")).is_not_null()
	plain.hp -= 40
	leaf.hp -= 40
	var drained := foe.hp
	_turn(battle, _rotating(&"left"))
	assert_int(foe.hp).is_less(drained)
	assert_int(leaf.hp).is_greater(leaf.max_hp - 40)
	assert_int(plain.hp).is_equal(plain.max_hp - 40)
