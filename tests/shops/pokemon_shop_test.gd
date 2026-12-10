extends GdUnitTestSuite

# The Pokémon shop (feature 34): its lines, the limited Pokémon shops'
# stocks and their save, and buying on the shop screen: the money, then
# room in the party or the boxes, Yes or No, the Pokémon received.

const World := preload("res://tests/support/shop_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.pokemon_species()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Confirms on the good under the cursor and writes what is asked.
func _confirm() -> void:
	_world.press("ui_accept")
	_world.write()


## Each line's species, form, level, price and count.
func _shown(lines: Array[Dictionary]) -> Array:
	return lines.map(
		func(line: Dictionary) -> Array:
			return [line["species"], line["form"], line["level"], line["price"], line["count"]]
	)


## The party filled with six Pokémon.
func _full_party() -> void:
	for slot in 6:
		_world.party.add(_world.pokemon.make(&"eevee", 5))


func test_a_pokemon_shop_shows_its_known_species_at_their_prices_or_those_given() -> void:
	var goods := [
		{"species": &"pikachu", "price": 2500, "level": 50},
		{"species": "meowth", "price": 500, "level": 15, "form": 1},
		{"species": &"missingno", "price": 100},
		{"id": &"eevee", "price": 0},
	]
	assert_array(_shown(_world.shops.pokemon_lines(goods))).is_equal(
		[[&"pikachu", 0, 50, 2500, -1], [&"meowth", 1, 15, 500, -1]]
	)
	assert_bool(_world.logged.any(func(line: String) -> bool: return "missingno" in line)).is_true()
	# A price given by species; 0 leaves it out, one given brings it in.
	(
		assert_array(
			_shown(_world.shops.pokemon_lines(goods, {&"pikachu": 2000, "meowth": 0, &"eevee": 9}))
		)
		. is_equal([[&"pikachu", 0, 50, 2000, -1], [&"eevee", 0, 5, 9, -1]])
	)


func test_a_limited_pokemon_shop_adds_counts_one_per_species_and_form_sorted_by_number() -> void:
	var changed: Array[StringName] = []
	_world.shops.changed.connect(func(shop: StringName) -> void: changed.append(shop))
	assert_bool(_world.shops.has_pokemon(&"daycare")).is_false()
	(
		_world
		. shops
		. stock_pokemon(
			&"daycare",
			[
				{"species": &"eevee", "price": 1000, "level": 10},
				{"species": &"meowth", "price": 500, "form": 1, "count": 2},
				{"species": &"pikachu", "price": 2500, "level": 50, "count": 2},
				{"species": &"missingno", "price": 1},
			]
		)
	)
	# Stocked again: only its count; another form, an entry of its own.
	_world.shops.stock_pokemon(
		&"daycare",
		[{"species": &"pikachu", "price": 9, "count": 3}, {"species": &"meowth", "price": 400}]
	)
	assert_bool(_world.shops.has_pokemon(&"daycare")).is_true()
	assert_bool(_world.shops.has(&"daycare")).is_false()
	(
		assert_array(_shown(_world.shops.pokemon_stock_of(&"daycare")))
		. is_equal(
			[
				[&"pikachu", 0, 50, 2500, 5],
				[&"meowth", 0, 5, 400, 1],
				[&"meowth", 1, 5, 500, 2],
				[&"eevee", 0, 10, 1000, 1],
			]
		)
	)
	# Taken away: a count, or all with none; at 0 it leaves.
	(
		_world
		. shops
		. unstock_pokemon(
			&"daycare",
			[
				{"species": &"pikachu", "count": 4},
				{"species": &"meowth", "form": 1},
				{"species": &"eevee", "count": 1},
				{"species": &"missingno"},
			]
		)
	)
	assert_array(_shown(_world.shops.pokemon_stock_of(&"daycare"))).is_equal(
		[[&"pikachu", 0, 50, 2500, 1], [&"meowth", 0, 5, 400, 1]]
	)
	_world.shops.stock_pokemon(&"daycare", [{"species": &"eevee", "price": 7}], true)
	assert_array(_shown(_world.shops.pokemon_stock_of(&"daycare"))).is_equal(
		[[&"eevee", 0, 5, 7, 1]]
	)
	assert_int(changed.size()).is_equal(4)


func test_a_price_given_leaves_a_limited_shop_s_own_and_its_entries_are_copies() -> void:
	_world.shops.stock_pokemon(&"daycare", [{"species": &"pikachu", "price": 2500}])
	var lines := _world.shops.pokemon_lines(&"daycare", {&"pikachu": 10})
	assert_int(lines[0]["price"]).is_equal(10)
	lines[0]["count"] = 99
	_world.shops.pokemon_stock_of(&"daycare")[0]["count"] = 99
	assert_array(_shown(_world.shops.pokemon_lines(&"daycare"))).is_equal(
		[[&"pikachu", 0, 5, 2500, 1]]
	)


func test_the_pokemon_stocks_are_saved_and_a_save_without_them_has_none() -> void:
	_world.shops.stock(&"collector", {&"potion": 2})
	_world.shops.stock_pokemon(
		&"daycare", [{"species": &"meowth", "price": 500, "form": 1, "level": 15, "shiny": true}]
	)
	var written := JSON.parse_string(JSON.stringify(_world.shops.state())) as Dictionary
	_world.shops.reset()
	assert_bool(_world.shops.has_pokemon(&"daycare")).is_false()
	_world.shops.restore(written)
	assert_dict(_world.shops.stock_of(&"collector")).is_equal({&"potion": 2})
	assert_array(_world.shops.pokemon_stock_of(&"daycare")).is_equal(
		[{"species": &"meowth", "price": 500, "form": 1, "level": 15, "count": 1, "shiny": true}]
	)
	# Bought from the shop restored: as stocked.
	_world.bag.add_money(500)
	_world.shops.open_pokemon(&"daycare")
	_confirm()
	_world.press("ui_accept")
	_world.write()
	_world.press("ui_accept")
	var bought := _world.party.all()[0]
	assert_array([bought.species, bought.form, bought.level, bought.is_shiny()]).is_equal(
		[&"meowth", 1, 15, true]
	)
	# A save of the item shops only, or broken.
	_world.shops.restore({"stocks": {}})
	assert_bool(_world.shops.has_pokemon(&"daycare")).is_false()
	_world.shops.restore({"pokemon": {"daycare": "broken"}})
	assert_array(_world.shops.pokemon_stock_of(&"daycare")).is_empty()


func test_the_pokemon_shop_shows_each_one_s_icon_name_price_level_and_genus() -> void:
	_world.bag.add_money(3000)
	var screen := _world.shops.open_pokemon(
		[{"species": &"pikachu", "price": 2500, "level": 50}, {"species": &"eevee", "price": 800}],
		{"prices": {&"eevee": 700}}
	)
	assert_bool(screen.pokemon).is_true()
	assert_array(_world.goods_rows(screen)).is_equal([["Pikachu", "$2,500"], ["Eevee", "$700"]])
	var lines: Array[String] = []
	for label: String in ["Name", "Description", "Held"]:
		lines.append(_world.text_of(screen, "Box/Details/Lines/" + label))
	assert_array(lines).is_equal(["Pikachu", "Lv. 50", "Mouse Pokémon"])
	var icon := screen.get_node("Box/Details/Icon") as TextureRect
	assert_object(icon.texture).is_same(_world.pikachu_icon)
	assert_bool((screen.get_node("Box/Details/Lines/Stock") as CanvasItem).visible).is_false()
	_world.press("ui_down")
	assert_str(_world.text_of(screen, "Box/Details/Lines/Description")).is_equal("Lv. 5")
	assert_object(icon.texture).is_null()


func test_a_pokemon_bought_says_its_count_and_price_then_joins_the_party_seen_and_caught() -> void:
	_world.bag.add_money(3000)
	var screen := _world.shops.open_pokemon(
		[{"species": &"pikachu", "price": 2500, "level": 50, "nickname": "Sparky"}]
	)
	_confirm()
	assert_str(_world.box_text()).is_equal("1 Pikachu for $2,500?")
	_world.press("ui_accept")
	_world.write()
	assert_str(_world.box_text()).is_equal("Thank you.")
	assert_int(_world.bag.money).is_equal(3000)
	_world.press("ui_accept")
	var bought := _world.party.all()[0]
	assert_array([bought.species, bought.level, bought.nickname]).is_equal(
		[&"pikachu", 50, "Sparky"]
	)
	assert_array([_world.bag.money, _world.pokedex.is_caught(&"pikachu")]).is_equal([500, true])
	assert_bool(_world.buy_playing()).is_false()
	# No: nothing.
	await get_tree().process_frame
	_world.bag.add_money(2000)
	_confirm()
	_world.pick(1)
	assert_array([_world.party.all().size(), _world.bag.money]).is_equal([1, 2500])
	screen.close()
	assert_array(screen.bought).is_equal([&"pikachu"])


func test_the_party_full_it_goes_to_a_box_with_no_box_either_nothing_is_taken() -> void:
	_full_party()
	_world.bag.add_money(1000)
	_world.shops.open_pokemon([{"species": &"pikachu", "price": 300}])
	_confirm()
	_world.press("ui_accept")
	_world.write()
	_world.press("ui_accept")
	assert_int(_world.boxes.filled(0)).is_equal(1)
	assert_bool(_world.pokedex.is_caught(&"pikachu")).is_true()
	assert_int(_world.bag.money).is_equal(700)
	# The boxes full too: no room said, nothing taken.
	var boxes := _world.boxes.config()
	boxes.grows = false
	boxes.count = 1
	boxes.size = 1
	await get_tree().process_frame
	_confirm()
	assert_str(_world.box_text()).is_equal("There's no room for another Pokémon.")
	_world.press("ui_accept")
	assert_int(_world.bag.money).is_equal(700)
	# Money short as well: the money is said first.
	_world.bag.spend(500)
	await get_tree().process_frame
	_confirm()
	assert_str(_world.box_text()).is_equal("Not enough money.")


func test_no_room_left_while_thanking_takes_nothing() -> void:
	_full_party()
	_world.bag.add_money(1000)
	_world.shops.open_pokemon([{"species": &"pikachu", "price": 300}])
	_confirm()
	_world.press("ui_accept")
	_world.write()
	assert_str(_world.box_text()).is_equal("Thank you.")
	var boxes := _world.boxes.config()
	boxes.grows = false
	boxes.count = 0
	_world.press("ui_accept")
	assert_array([_world.bag.money, _world.boxes.filled(0)]).is_equal([1000, 0])


func test_a_limited_pokemon_shop_counts_down_and_closes_sold_out_each_species_bought_once() -> void:
	_world.bag.add_money(5000)
	_world.shops.stock_pokemon(
		&"daycare",
		[{"species": &"pikachu", "price": 1000, "count": 2}, {"species": &"eevee", "price": 500}]
	)
	var screen := _world.shops.open_pokemon(&"daycare")
	var stock := screen.get_node("Box/Details/Lines/Stock") as Label
	assert_array([stock.visible, stock.text]).is_equal([true, "Left: 2"])
	for time in 2:
		_confirm()
		_world.press("ui_accept")
		_world.write()
		_world.press("ui_accept")
		await get_tree().process_frame
	assert_array(_world.goods_rows(screen)).is_equal([["Eevee", "$500"]])
	_confirm()
	_world.press("ui_accept")
	_world.write()
	_world.press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	assert_array([screen.bought, screen.sold_out]).is_equal([[&"pikachu", &"eevee"], true])
	assert_bool(_world.shops.has_pokemon(&"daycare")).is_true()
	assert_array(_world.shops.pokemon_stock_of(&"daycare")).is_empty()


func test_a_pokemon_shop_unknown_or_with_nothing_to_show_opens_nothing() -> void:
	assert_object(_world.shops.open_pokemon(&"daycare")).is_null()
	assert_array(_world.logged).is_equal(
		["ERROR no Pokémon shop 'daycare' to open: stock_pokemon() makes it"]
	)
	assert_object(_world.shops.open_pokemon([{"species": &"eevee"}])).is_null()
	assert_array(_world.screens.stack()).is_empty()
