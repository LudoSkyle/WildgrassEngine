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
		[&"pichu", [&"electric"], 50.0],
		[&"rattata", [&"normal"], 50.0],
		[&"magnemite", [&"electric", &"steel"], -1.0]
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
	var charmed := _draws(2000)
	# Rattata of the other gender: a half of rattata, then 1.5 to 1.
	assert_float(float(plain["other gender"]) / plain["rattata"]).is_between(0.45, 0.55)
	assert_float(float(charmed["other gender"]) / charmed["rattata"]).is_between(0.55, 0.65)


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
