extends GdUnitTestSuite

# A trainer described by hand, its ready Pokémon fought as copies, and a
# level-capped battle (feature 33, step 11): every Pokémon above the cap
# fights at it, its HP share kept, and the party is given nothing back.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World
## The battle the screen showed.
var _battle: WgBattle
## Each side's first battler's HP as the screen opened.
var _opening_hp: Array[int] = []


func before_test() -> void:
	_world = World.new(self)
	_battle = null
	_opening_hp.clear()
	_world.opened = func(screen: WgBattleScreen) -> void:
		_battle = screen.battle
		_opening_hp.assign([_battle.sides[0][0].hp, _battle.sides[1][0].hp])
	var species := WgSpecies.new()
	species.id = &"megamon"
	species.name = "Megamon"
	for form_id: int in [0, 30]:
		var form := WgSpeciesForm.new()
		form.form = form_id
		form.types.assign([&"normal"])
		for stat in WgPokemon.STATS:
			form.base_stats[stat] = 150 if form_id == 30 and stat == &"attack" else 100
		if form_id == 0:
			form.evolutions.append(
				{"species": &"", "form": 30, "conditions": [{"type": "mega", "value": "megastone"}]}
			)
		form.female_rate = -1.0
		species.forms.append(form)
	_world.species.register(species)
	for id: StringName in [&"mega_bracelet", &"megastone"]:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		item.data = {"allows_mega": id == &"mega_bracelet"}
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A trainer made by hand, in no folder, its party `party`'s rows.
static func _described(party: Array[Dictionary], money := 10) -> WgTrainer:
	var trainer := WgTrainer.new()
	trainer.title = "Scientist"
	trainer.name = "Marie"
	trainer.money = money
	trainer.party.assign(party)
	return trainer


## `pokemon` as it would be at `level`, a copy.
static func _at(pokemon: WgPokemon, level: int, form := 0) -> WgPokemon:
	var made := WgPokemon.from_data(pokemon.to_data())
	made.maker = pokemon.maker
	made.form = form
	made.set_level(level)
	return made


## `count` turns of FIGHT then the first move.
static func _turns(count: int) -> Array[String]:
	var pressed: Array[String] = []
	for _turn in count:
		pressed.append_array(["ui_accept", "ui_accept"])
	return pressed


func test_a_trainer_described_by_hand_is_fought_its_ready_pokemon_as_copies() -> void:
	var ready := _world.make(&"flamon", [&"tackle"], 5)
	var marie := _described([{"pokemon": ready}])
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(_turns(1))
	var result := await _world.run(
		func() -> StringName: return await _world.battles.start_trainer(marie)
	)
	assert_str(result).is_equal("won")
	assert_object(_battle.setup.trainers[0]).is_same(marie)
	assert_bool(_battle.sides[1][0].pokemon == ready).is_false()
	assert_int(ready.hp).is_equal(ready.max_hp())
	assert_int(_world.bag.money).is_equal(50)


func test_a_capped_battle_fights_at_the_cap_its_hp_share_kept() -> void:
	var own := _world.make(&"plainmon", [&"tackle"], 40)
	@warning_ignore("integer_division")
	own.hp = own.max_hp() / 2
	var share := float(own.hp) / own.max_hp()
	var before := own.to_data()
	var foe := _world.make(&"flamon", [&"splash"], 60)
	_world.add_party([own])
	_world.inputs.assign(_turns(30))
	await _world.run(
		func() -> StringName:
			return await (_world.battles.start_trainer(
				_described([{"pokemon": foe}]), {"max_level": 32, "can_lose": true}
			))
	)
	var mine: WgBattler = _battle.sides[0][0]
	var theirs: WgBattler = _battle.sides[1][0]
	var expected := _at(own, 32)
	assert_array([mine.level, theirs.level]).is_equal([32, 32])
	assert_int(mine.max_hp).is_equal(expected.max_hp())
	assert_int(mine.basis(&"attack")).is_equal(expected.stat(&"attack"))
	assert_int(_opening_hp[0]).is_equal(int(expected.max_hp() * share))
	assert_bool(_battle.setup.experience).is_false()
	assert_dict(own.to_data()).is_equal(before)


func test_a_capped_battle_writes_nothing_back() -> void:
	_world.bag.add(&"mega_bracelet")
	var own := _world.make(&"megamon", [&"tackle"], 40, {"held_item": &"megastone"})
	own.friendship = 70
	var before := own.to_data()
	_world.add_party([own])
	var foe := _world.make(&"flamon", [&"tackle"], 60)
	var pressed: Array[String] = ["ui_accept", "ui_focus_prev", "ui_accept"]
	pressed.append_array(_turns(30))
	_world.inputs.assign(pressed)
	await _world.run(
		func() -> StringName:
			return await (_world.battles.start_trainer(
				_described([{"pokemon": foe}]), {"max_level": 32, "can_lose": true}
			))
	)
	var mine: WgBattler = _battle.sides[0][0]
	assert_bool(mine.mega).is_true()
	assert_bool(mine.hp < mine.max_hp).is_true()
	assert_bool(mine.moves[0].pp < mine.moves[0].max_pp).is_true()
	assert_dict(own.to_data()).is_equal(before)
	assert_array(_world.party.all()).is_equal([own])


func test_a_capped_mega_evolution_has_the_mega_form_s_stats_at_the_cap() -> void:
	_world.bag.add(&"mega_bracelet")
	var own := _world.make(&"megamon", [&"tackle"], 40, {"held_item": &"megastone"})
	_world.add_party([own])
	var foe := _world.make(&"flamon", [&"tackle"], 60)
	var pressed: Array[String] = ["ui_accept", "ui_focus_prev", "ui_accept"]
	pressed.append_array(_turns(30))
	_world.inputs.assign(pressed)
	await _world.run(
		func() -> StringName:
			return await (_world.battles.start_trainer(
				_described([{"pokemon": foe}]), {"max_level": 32, "can_lose": true}
			))
	)
	var mine: WgBattler = _battle.sides[0][0]
	assert_array([mine.form, mine.level]).is_equal([30, 32])
	assert_int(mine.basis(&"attack")).is_equal(_at(own, 32, 30).stat(&"attack"))
