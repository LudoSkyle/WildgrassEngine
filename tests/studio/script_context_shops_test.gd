extends GdUnitTestSuite

# Studio's words for the shops in events' scripts (feature 34): `shop.`
# then the interpreter's commands and `PFM.game_state.shop`'s, on the
# engine's shops; each opening waited, `TMP1` written as the reference's.

const World := preload("res://tests/support/shop_world.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")
const _Studio := preload("res://addons/wildgrass/studio/studio.gd")

var _world: World
## The list the last script ran in.
var _run: _Run
## True once the last script started by `_start` ended.
var _ended := false


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.set_setting(WgScriptContext.SETTING, _Studio.SCRIPT_CONTEXT)
	(_world.items.item(&"potion") as WgItem).data["number"] = 17
	_ended = false


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Runs `source` as a list would and waits for it.
func _script(source: String) -> void:
	_run = _Run.new(_world.events)
	_run.setup([] as Array[WgEventCommand], null)
	await _run.run_script(source)
	_ended = true


## Starts `source`, which waits on a screen: the screen opened, or null.
func _start(source: String) -> WgScreen:
	_ended = false
	_script(source)
	var stack := _world.screens.stack()
	return stack.back() if not stack.is_empty() else null


## Waits a few frames for the script started to end.
func _end() -> void:
	for frame in 5:
		if _ended:
			return
		await get_tree().process_frame


## Whether `source` holds, as a list's condition.
func _holds(source: String) -> bool:
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], null)
	return run.check_script(source)


## True if the shop shows its background.
func _backdrop(screen: WgShopScreen) -> bool:
	return (screen.get_node("Panel") as CanvasItem).visible


func _tmp1() -> Variant:
	return _world.story.value(&"variable_26")


func test_a_shop_opens_on_symbols_and_numbers_at_the_prices_given_and_waits() -> void:
	var screen := (
		_start(
			(
				"await shop.open_shop([&'poke_ball', 17, &'antidote'], "
				+ "{&'poke_ball': 180, 17: 250}, {'show_background': false})"
			)
		)
		as WgShopScreen
	)
	assert_array(_world.goods_rows(screen)).is_equal([["Poké Ball", "$180"], ["Potion", "$250"]])
	assert_bool(_backdrop(screen)).is_false()
	await get_tree().process_frame
	assert_bool(_ended).is_false()
	_world.press("ui_cancel")
	await _end()
	assert_bool(_ended).is_true()
	assert_int(_tmp1()).is_equal(0)
	assert_float(_run.wait_left).is_equal_approx(2.0 / 60.0, 0.0001)
	# Studio's background unless told.
	screen = _start("await shop.open_shop([&'potion'])") as WgShopScreen
	assert_bool(_backdrop(screen)).is_true()
	screen.close()
	await _end()


func test_leaving_writes_tmp1_the_items_bought_or_sold_out_or_nothing_shown() -> void:
	var left := []
	for bought: Array in [[&"potion"], [&"potion", &"poke_ball", &"bell"]]:
		var screen := _start("await shop.open_shop([&'potion'])") as WgShopScreen
		screen.bought.assign(bought)
		screen.close()
		await _end()
		left.append(_tmp1())
	var sold := _start("await shop.open_shop([&'potion'])") as WgShopScreen
	sold.bought.assign([&"potion"])
	sold.sold_out = true
	sold.close()
	await _end()
	left.append(_tmp1())
	await _script("await shop.open_shop([&'antidote'])")
	left.append(_tmp1())
	assert_array(left).is_equal([1, 2, 3, -1])
	assert_array(_world.screens.stack()).is_empty()


func test_limited_shops_are_made_refilled_and_emptied_by_scripts() -> void:
	await _script("shop.add_limited_shop('shop_items', [&'potion', &'bell', &'poke_ball'], [2, 3])")
	assert_dict(_world.shops.stock_of(&"shop_items")).is_equal(
		{&"potion": 2, &"bell": 1, &"poke_ball": 1}
	)
	await _script("shop.add_items_to_limited_shop('shop_items', [17, &'potion'], [1])")
	assert_int(_world.shops.stock_of(&"shop_items")[&"potion"]).is_equal(4)
	await _script(
		"shop.remove_items_from_limited_shop('shop_items', [17, &'potion', &'poke_ball'], [2, 1])"
	)
	assert_dict(_world.shops.stock_of(&"shop_items")).is_equal({&"potion": 1, &"bell": 1})
	assert_bool(_holds("not shop.shop_list(&'shop_items').is_empty()")).is_true()
	assert_bool(_holds("shop.shop_list(&'unknown').is_empty()")).is_true()
	await _script(
		"shop.add_limited_shop('shop_items', [&'poke_ball'], [], {&'shop_rewrite': true})"
	)
	assert_dict(_world.shops.stock_of(&"shop_items")).is_equal({&"poke_ball": 1})
	var screen := _start("await shop.open_shop('shop_items')") as WgShopScreen
	assert_array(_world.goods_rows(screen)).is_equal([["Poké Ball", "$200"]])
	screen.close()
	await _end()


func test_a_pokemon_shop_opens_on_species_with_their_prices_and_params() -> void:
	_world.pokemon_species()
	var screen := (
		_start(
			(
				"await shop.pokemon_shop_open([25, &'eevee', 999, &'meowth', &'pikachu'], "
				+ "[750, 7000, 1, 500], [15, {'level': 20}, 3])"
			)
		)
		as WgShopScreen
	)
	assert_array(_world.goods_rows(screen)).is_equal([["Pikachu", "$750"], ["Eevee", "$7,000"]])
	assert_str(_world.text_of(screen, "Box/Details/Lines/Description")).is_equal("Lv. 15")
	_world.press("ui_down")
	assert_str(_world.text_of(screen, "Box/Details/Lines/Description")).is_equal("Lv. 20")
	assert_bool(_backdrop(screen)).is_true()
	screen.bought.assign([&"pikachu"])
	screen.close()
	await _end()
	assert_int(_tmp1()).is_equal(1)
	await _script("await shop.pokemon_shop_open('daycare')")
	assert_int(_tmp1()).is_equal(-1)


func test_limited_pokemon_shops_are_made_refilled_and_emptied_by_scripts() -> void:
	_world.pokemon_species()
	await _script(
		(
			"shop.create_new_pokemon_shop('farm', [52, &'pikachu'], [3500, 900], "
			+ "[25, {&'level': 30, 'shiny': true}], [2])"
		)
	)
	await _script("shop.add_pokemon_to_shop('farm', [&'meowth'], [2500], [{'form': 1}])")
	await _script(
		(
			"shop.refill_pokemon_shop('farm', [52], [800], [{'form': 1}], [3], "
			+ "{'pkm_rewrite': true})"
		)
	)
	var stocked := _world.shops.pokemon_stock_of(&"farm").map(
		func(entry: Dictionary) -> Array:
			return [entry["species"], entry["form"], entry["level"], entry["price"], entry["count"]]
	)
	assert_array(stocked).is_equal(
		[[&"pikachu", 0, 30, 900, 1], [&"meowth", 0, 25, 3500, 2], [&"meowth", 1, 5, 800, 3]]
	)
	assert_bool(_world.shops.pokemon_stock_of(&"farm")[0].get("shiny")).is_true()
	await _script(
		"shop.remove_pokemon_from_shop('farm', [&'meowth', 52], [{'form': 1}, 7], [null, 1])"
	)
	var counts := _world.shops.pokemon_stock_of(&"farm").map(
		func(entry: Dictionary) -> Array: return [entry["species"], entry["form"], entry["count"]]
	)
	assert_array(counts).is_equal([[&"pikachu", 0, 1], [&"meowth", 0, 1]])
	await _script(
		"shop.create_new_pokemon_shop('farm', [&'eevee'], [100], [5], [], {'shop_rewrite': true})"
	)
	assert_bool(_holds("shop.pokemon_shop_list('farm').size() == 1")).is_true()
	var screen := (
		_start("await shop.pokemon_shop_open('farm', {133: 90}, [], {&'show_background': false})")
		as WgShopScreen
	)
	assert_array(_world.goods_rows(screen)).is_equal([["Eevee", "$90"]])
	assert_bool(_backdrop(screen)).is_false()
	screen.close()
	await _end()


func test_selling_opens_the_bag_to_sell_and_waits_once_there_is_something_to_sell() -> void:
	_world.bag.add(&"antidote")
	assert_bool(_holds("shop.has_items_to_sell()")).is_false()
	_world.bag.add(&"bell")
	assert_bool(_holds("shop.has_items_to_sell()")).is_true()
	var screen := _start("await shop.sell_items()") as WgBagScreen
	assert_that(screen.mode).is_equal(&"sell")
	await get_tree().process_frame
	assert_bool(_ended).is_false()
	screen.close()
	await _end()
	assert_bool(_ended).is_true()


func test_the_shops_words_by_their_french_names_and_the_game_state_s() -> void:
	await _script("shop.ajouter_un_magasin_limite('mart', [&'potion', &'poke_ball'], [2, 3])")
	await _script("shop.ajouter_objets_magasin('mart', [17], [1])")
	await _script("shop.enlever_objets_magasin('mart', [&'poke_ball'], [1])")
	assert_dict(_world.shops.stock_of(&"mart")).is_equal({&"potion": 3, &"poke_ball": 2})
	await _script("shop.create_new_limited_shop('kiosk', [&'poke_ball'], [4])")
	await _script("shop.refill_limited_shop('kiosk', [&'potion'], [2])")
	await _script("shop.remove_from_limited_shop('kiosk', [&'poke_ball'], [3])")
	assert_dict(_world.shops.stock_of(&"kiosk")).is_equal({&"poke_ball": 1, &"potion": 2})
	_world.pokemon_species()
	await _script("shop.ajouter_nouveau_magasin_pokemon('farm', [52], [3500], [25], [2])")
	await _script("shop.ajouter_pokemon_au_magasin('farm', [&'pikachu'], [900], [10])")
	await _script("shop.enlever_pokemon_du_magasin('farm', [52], [], [1])")
	var counts := _world.shops.pokemon_stock_of(&"farm").map(
		func(entry: Dictionary) -> Array: return [entry["species"], entry["count"]]
	)
	assert_array(counts).is_equal([[&"pikachu", 1], [&"meowth", 1]])
	await _script("shop.remove_from_pokemon_shop('farm', [&'pikachu'])")
	assert_int(_world.shops.pokemon_stock_of(&"farm").size()).is_equal(1)
	var screen := _start("await shop.ouvrir_magasin([&'potion'], {&'potion': 50})") as WgShopScreen
	assert_array(_world.goods_rows(screen)).is_equal([["Potion", "$50"]])
	screen.close()
	await _end()
	assert_bool(_ended).is_true()
	screen = _start("await shop.ouvrir_magasin_pokemon('farm')") as WgShopScreen
	assert_array(_world.goods_rows(screen)).is_equal([["Meowth", "$3,500"]])
	screen.close()
	await _end()
	assert_bool(_ended).is_true()
