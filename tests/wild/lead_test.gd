extends GdUnitTestSuite

# What the lead changes (feature 31): the steps between encounters by its
# ability and held item, the Pokémon favoured by its ability, their level,
# their nature, those it scares off; the lead the first not fainted nor an
# egg.

const World := preload("res://tests/support/walking_world.gd")

var _world: World
var _node: WgEncounters
var _lead: WgPokemon


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	for row: Array in [
		[&"pichu", [&"electric"], 50.0, []],
		[
			&"rattata",
			[&"normal"],
			50.0,
			[
				{"item": &"never", "chance": 0},
				{"item": &"oran_berry", "chance": 10},
				{"item": &"sitrus_berry", "chance": 11}
			]
		],
		[
			&"magnemite",
			[&"electric", &"steel"],
			-1.0,
			[{"item": &"metal_coat", "chance": 50}, {"item": &"magnet", "chance": 50}]
		]
	]:
		var species := WgSpecies.new()
		species.id = row[0]
		var form := WgSpeciesForm.new()
		form.types.assign(row[1])
		form.female_rate = row[2]
		form.base_stats.assign(
			{
				&"hp": 40,
				&"attack": 40,
				&"defense": 40,
				&"speed": 40,
				&"special_attack": 40,
				&"special_defense": 40
			}
		)
		form.abilities.assign([&"run_away"])
		form.held_items.assign(row[3])
		species.forms.append(form)
		_world.species.register(species)
	for at in 2:
		var nature := WgNature.new()
		nature.id = [&"hardy", &"modest"][at]
		nature.number = at
		_world.natures.register(nature)
	var map := _world.map()
	_node = WgEncounters.new()
	_node.steps = 30
	var table := WgEncounterTable.new()
	table.id = &"route"
	table.pokemon.assign(
		[
			{"species": &"rattata", "min_level": 10, "max_level": 20},
			{"species": &"magnemite", "min_level": 10, "max_level": 20}
		]
	)
	_node.tables.append(table)
	map.add_child(_node)
	_lead = _world.pokemon.make(&"pichu", 20, {"nature": &"modest"})
	_world.party.add(_lead)
	_world.encounters.seed(3)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Over `count` draws: how many of each species, at their highest, scared
## off, with the lead's nature, of the other gender.
func _draws(count: int) -> Dictionary:
	var seen := {
		"rattata": 0, "magnemite": 0, "highest": 0, "none": 0, "nature": 0, "other gender": 0
	}
	for _draw in count:
		var pokemon := _world.encounters.draw(&"grass")
		if pokemon.is_empty():
			seen["none"] += 1
			continue
		seen[String(pokemon["species"])] += 1
		seen["highest"] += 1 if pokemon["level"] == 20 else 0
		seen["nature"] += 1 if pokemon.get("nature") == 1 else 0
		seen["other gender"] += (
			1 if pokemon["species"] == &"rattata" and pokemon["gender"] != _lead.gender else 0
		)
	return seen


func test_the_lead_is_the_first_not_fainted_nor_an_egg() -> void:
	assert_object(_world.encounters.lead()).is_same(_lead)
	var egg := _world.pokemon.make(&"pichu", 5)
	egg.steps_left = 10
	_world.party.add(egg)
	_world.party.swap(0, 1)
	_lead.set_hp(0)
	assert_object(_world.encounters.lead()).is_null()
	var other := _world.pokemon.make(&"rattata", 5)
	_world.party.add(other)
	assert_object(_world.encounters.lead()).is_same(other)


func test_its_ability_and_item_change_the_steps_the_ability_winning_when_opposite() -> void:
	var rows := [
		[&"run_away", &"", 1.0],
		[&"no_guard", &"", 0.5],
		[&"stench", &"", 2.0],
		[&"run_away", &"cleanse_tag", 1.5],
		[&"stench", &"cleanse_tag", 3.0],
		[&"no_guard", &"cleanse_tag", 0.5],
		[&"snow_cloak", &"", 1.0],
	]
	var got := []
	for row: Array in rows:
		_lead.ability = row[0]
		_lead.held_item = row[1]
		got.append(_world.encounters.frequency_factor())
	_world.weather.current = &"snow"
	_lead.ability = &"snow_cloak"
	_lead.held_item = &""
	got.append(_world.encounters.frequency_factor())
	assert_array(got).is_equal([1.0, 0.5, 2.0, 1.5, 3.0, 0.5, 1.0, 2.0])
	# The countdown drawn times it: Stench, 2 to 118.
	_lead.ability = &"stench"
	_world.weather.current = &"none"
	var drawn: Array[int] = []
	for seed_value in 300:
		_world.encounters.seed(seed_value)
		_world.encounters.redraw()
		drawn.append(_world.encounters.countdown(&"grass"))
	assert_array([drawn.min() >= 2, drawn.max() <= 118, drawn.max() > 70]).is_equal(
		[true, true, true]
	)


func test_its_ability_favours_a_type_or_the_other_gender() -> void:
	_lead.ability = &"run_away"
	var plain := _draws(2000)
	_lead.ability = &"magnet_pull"
	var steel := _draws(2000)
	# Even, then magnemite 1.5 to 1: 60 %.
	assert_int(plain["magnemite"]).is_between(900, 1100)
	assert_int(steel["magnemite"]).is_between(1100, 1300)
	_lead.ability = &"cute_charm"
	_lead.gender = WgPokemon.Gender.MALE
	var charmed := _draws(4000)
	# Rattata of the other gender: a half of rattata; charmed, it weighs 1.5
	# against magnemite's 1 (picked 3 in 5) where the same gender weighs 1
	# (1 in 2), so 0.3 against 0.25: 6 in 11 of the rattata.
	assert_float(float(plain["other gender"]) / plain["rattata"]).is_between(0.45, 0.53)
	assert_float(float(charmed["other gender"]) / charmed["rattata"]).is_between(0.52, 0.58)


func test_hustle_its_highest_level_synchronize_its_nature_keen_eye_scares_the_weak() -> void:
	_lead.ability = &"run_away"
	assert_int(_draws(1000)["highest"]).is_between(60, 140)
	_lead.ability = &"hustle"
	assert_int(_draws(1000)["highest"]).is_between(500, 620)
	_lead.ability = &"synchronize"
	assert_int(_draws(1000)["nature"]).is_between(400, 600)
	# Levels 10 to 15 are 5 or more below 20: half of those scared off.
	_lead.ability = &"keen_eye"
	var scared := _draws(2000)
	assert_int(scared["none"]).is_between(450, 650)
	_lead.level = 10
	assert_int(_draws(1000)["none"]).is_equal(0)


func test_a_double_s_second_has_the_lead_s_effects_each_drawn_on_its_own() -> void:
	_node.tables[0].count = 2
	var pairs := {}
	for ability: StringName in [&"hustle", &"synchronize", &"compound_eyes"]:
		_lead.ability = ability
		for _draw in 1000:
			var pokemon := _world.encounters.draw(&"grass")
			var other: Dictionary = pokemon["others"][0]
			var key := "%s %s %s" % [ability, pokemon["level"] == 20, other["level"] == 20]
			if ability == &"synchronize":
				key = "%s %s %s" % [ability, pokemon.get("nature") == 1, other.get("nature") == 1]
			elif ability == &"compound_eyes":
				# Magnemite always holds one: drawn for the second too.
				key = "%s %s" % [ability, other["species"] != &"magnemite" or other["held_item"]]
			pairs[key] = int(pairs.get(key, 0)) + 1
	# Hustle: the highest for both or for neither (each 1 in 11 otherwise).
	assert_int(pairs["hustle true true"]).is_between(440, 570)
	assert_int(pairs.get("hustle true false", 0) + pairs.get("hustle false true", 0)).is_between(
		40, 130
	)
	# Synchronize: half the time each.
	for key: String in ["true true", "true false", "false true", "false false"]:
		assert_int(pairs["synchronize " + key]).is_between(190, 310)
	assert_dict(pairs).contains_key_value("compound_eyes true", 1000)
	# Keen Eye: one weak among them (each 6 in 11) scares both off, half
	# the time: 39.7 % (27.3 % by the first alone).
	_lead.ability = &"keen_eye"
	assert_int(_draws(2000)["none"]).is_between(710, 880)


func test_a_favour_of_zero_keeps_the_favoured_away() -> void:
	_world.encounters.config().favour = 0.0
	_lead.ability = &"magnet_pull"
	assert_int(_draws(300)["magnemite"]).is_equal(0)
	_node.tables[0].pokemon.reverse()
	assert_int(_draws(300)["magnemite"]).is_equal(0)
	_node.tables[0].pokemon.pop_back()
	assert_dict(_world.encounters.draw(&"grass")).is_empty()


## Over `count` draws, the held items each species came out with: "none"
## if it holds nothing, "-" if the draw left it to the maker.
func _items(count: int) -> Dictionary:
	var seen := {}
	for _draw in count:
		var pokemon := _world.encounters.draw(&"grass")
		var key := "%s %s" % [pokemon["species"], pokemon.get("held_item", "-")]
		seen[key] = int(seen.get(key, 0)) + 1
	return seen


func test_compound_eyes_and_super_luck_raise_the_held_items_chances_in_one_draw() -> void:
	_lead.ability = &"run_away"
	assert_array(_items(200).keys()).contains_exactly_in_any_order(["rattata -", "magnemite -"])
	for ability: StringName in [&"compound_eyes", &"super_luck"]:
		_lead.ability = ability
		var seen := _items(4000)
		# Rattata, 2000: 10 % then 11 %, as 40 % and 13.2 %.
		assert_int(seen.get("rattata oran_berry", 0)).is_between(700, 900)
		assert_int(seen.get("rattata sitrus_berry", 0)).is_between(190, 340)
		assert_int(seen.get("rattata ", 0)).is_between(830, 1040)
		assert_int(seen.get("rattata never", 0)).is_equal(0)
		# Magnemite, 2000: 50 % and 50 %, as 60 % and what is left, 40 %.
		assert_int(seen.get("magnemite metal_coat", 0)).is_between(1100, 1300)
		assert_int(seen.get("magnemite magnet", 0)).is_between(700, 900)
		assert_int(seen.get("magnemite ", 0)).is_equal(0)


func test_what_was_drawn_reaches_the_wild_battle_s_pokemon() -> void:
	var recorder := Recorder.new(
		_world.logger,
		_world.config,
		_world.species,
		_world.natures,
		_world.moves,
		_world.bag,
		_world.trainer,
		_world.zones
	)
	_world.battles.maker = recorder
	await _world.battles.start_wild({"species": &"rattata", "level": 5, "held_item": &"magnet"})
	# None drawn under the lead's ability: none, not the maker's own draw;
	# without that ability, the maker's (Magnemite always holds one).
	await _world.battles.start_wild({"species": &"magnemite", "level": 5, "held_item": &""})
	await _world.battles.start_wild({"species": &"magnemite", "level": 5})
	# Its nature and its shininess's rate, made by the maker.
	await _world.battles.start_wild(
		{"species": &"rattata", "level": 5, "nature": &"modest", "shiny_rate": 1}
	)
	var held: Array = recorder.made.map(func(made: Array) -> StringName: return made[0])
	assert_array(held.slice(0, 2)).is_equal([&"magnet", &""])
	assert_array([&"metal_coat", &"magnet"]).contains([held[2]])
	assert_array(recorder.made[3].slice(1)).is_equal([1, true])


class Recorder:
	extends WgPokemonService
	## Each made: its item, its nature, shiny or not.
	var made: Array[Array] = []

	func make(species_id: StringName, level: int, options := {}) -> WgPokemon:
		var pokemon := super.make(species_id, level, options)
		made.append([pokemon.held_item, pokemon.nature, pokemon.is_shiny()])
		return null


func test_an_entry_s_setup_reaches_the_wild_battle_s_pokemon() -> void:
	(
		(_node.tables[0] as WgEncounterTable)
		. pokemon
		. assign(
			[
				{
					"species": &"rattata",
					"min_level": 10,
					"shiny_chance": 0.5,
					"setup":
					{
						"gender": WgPokemon.Gender.FEMALE,
						"nickname": "Rat",
						"nature": &"modest",
						"held_item": &"oran_berry",
						"friendship": 70,
						"ball": &"great_ball",
						"ability": &"guts",
						"ivs": {&"hp": 3},
						"evs": {&"attack": 4},
						"trainer_name": "Ann",
						"trainer_id": 7,
					}
				}
			]
		)
	)
	var drawn := _world.encounters.draw(&"grass")
	assert_float(drawn["shiny_chance"]).is_equal(0.5)
	var made := _world.battles._wild_pokemon(drawn)
	(
		assert_array(
			[
				made.gender,
				made.nickname,
				made.nature,
				made.held_item,
				made.friendship,
				made.ball,
				made.ability,
				made.ivs[&"hp"],
				made.evs[&"attack"],
				made.trainer_name,
				made.trainer_id,
			]
		)
		. is_equal(
			[
				WgPokemon.Gender.FEMALE,
				"Rat",
				1,
				&"oran_berry",
				70,
				&"great_ball",
				&"guts",
				3,
				4,
				"Ann",
				7,
			]
		)
	)


func test_the_lead_s_effects_win_over_an_entry_s_setup() -> void:
	(_node.tables[0] as WgEncounterTable).pokemon.assign(
		[{"species": &"rattata", "min_level": 10, "setup": {"nature": &"hardy"}}]
	)
	_lead.ability = &"synchronize"
	# The lead's nature half the time, the entry's otherwise.
	var leads := 0
	var own := 0
	for _draw in 400:
		var nature: Variant = _world.encounters.draw(&"grass")["nature"]
		leads += 1 if nature is int and nature == _lead.nature else 0
		own += 1 if nature is StringName and nature == &"hardy" else 0
	assert_array([leads + own, leads > 150 and leads < 250]).is_equal([400, true])
