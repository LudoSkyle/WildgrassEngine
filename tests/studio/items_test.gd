extends GdUnitTestSuite

const StudioItems := preload("res://addons/wildgrass/studio/studio_items.gd")

const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")

var _world: World
var _missing: Array[String] = []
var _studio: StudioProject.Studio


func before_test() -> void:
	_world = World.new(self)
	_missing = []
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	_world.paths.asset_missing.connect(
		func(path: String, requester: String) -> void:
			_missing.append("%s %s" % [path.get_file(), requester])
	)
	(
		_world
		. sandbox
		. write_json(
			"Data/Studio/items/potion.json",
			{
				"id": 17,
				"dbSymbol": "potion",
				"icon": "017",
				"price": 200,
				"socket": 6,
				"position": 1,
				"isBattleUsable": true,
				"isMapUsable": true,
				"isLimited": true,
				"isHoldable": true,
				"isAllowingMega": false,
				"flingPower": 30,
				"klass": "ConstantHealItem",
				"loyaltyMalus": 0,
				"hpCount": 20,
				"isBerry": false,
			}
		)
	)
	(
		_world
		. sandbox
		. write_json(
			"Data/Studio/items/tm56.json",
			{
				"id": 383,
				"dbSymbol": "tm56",
				"icon": "383",
				"price": 0,
				"socket": 3,
				"position": 0,
				"isBattleUsable": false,
				"isMapUsable": true,
				"isLimited": false,
				"klass": "TechItem",
				"isHm": false,
				"move": "fling",
			}
		)
	)
	_world.sandbox.write_json(
		"Data/Studio/moves/fling.json", {"klass": "Move", "id": 374, "dbSymbol": "fling"}
	)
	_world.sandbox.write(
		"Data/Text/Dialogs/100006.csv",
		"en,fr\n" + "Move,Capacité\n".repeat(374) + "Fling,Dégommage\n"
	)
	_world.sandbox.write_json(
		"Data/Studio/items/rare_candy.json",
		{
			"id": 50,
			"dbSymbol": "rare_candy",
			"socket": 6,
			"isMapUsable": true,
			"isLimited": true,
			"klass": "LevelIncreaseItem",
			"loyaltyMalus": -5,
			"levelCount": 2
		}
	)
	_world.sandbox.write_json(
		"Data/Studio/items/letter.json",
		{"id": 9, "dbSymbol": "letter", "socket": 7, "klass": "Item"}
	)
	_world.sandbox.write(
		"Data/Text/Dialogs/100012.csv", "en,fr\n" + "Thing,Chose\n".repeat(17) + "Potion,Potion\n"
	)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "graphics/icons")
	Image.create(4, 4, false, Image.FORMAT_RGBA8).save_png(
		_world.sandbox.root + "graphics/icons/017.png"
	)
	_studio = StudioProject.install(_world)


func after_test() -> void:
	_studio.uninstall()
	_world.root.free()
	_world.cleanup()


func test_a_studio_item_is_read_as_it_is_the_first_time_it_is_asked_for() -> void:
	var potion := _world.items.item(&"potion")
	assert_str(potion.kind).is_equal("heal")
	assert_str(potion.pocket).is_equal("medicine")
	assert_int(potion.position).is_equal(1)
	assert_int(potion.price).is_equal(200)
	assert_bool(potion.consumed).is_true()
	assert_bool(potion.usable).is_true()
	assert_that(potion.data["hp_count"]).is_equal(20.0)
	assert_bool(potion.holdable).is_true()
	assert_bool(potion.data.has("is_holdable")).is_false()
	assert_str(_world.texts.format(potion.name)).is_equal("Potion")
	assert_str(potion.description).is_equal("{text:100013:17}")
	assert_str(potion.plural).is_equal("{text:9001:17}")
	var tm := _world.items.item(&"tm56")
	assert_str(tm.kind).is_equal("tech")
	assert_str(tm.pocket).is_equal("tms")
	assert_bool(tm.consumed).is_false()
	_world.sandbox.write_json(
		"Data/Studio/items/repel.json",
		{
			"id": 79,
			"dbSymbol": "repel",
			"socket": 1,
			"isMapUsable": true,
			"isLimited": true,
			"klass": "RepelItem",
			"repelCount": 100
		}
	)
	var repel := _world.items.item(&"repel")
	assert_array([repel.kind, repel.data["steps"]]).is_equal([&"repel", 100])
	var candy := _world.items.item(&"rare_candy")
	assert_array([candy.kind, candy.data["levels"], candy.data["friendship"]]).is_equal(
		[&"level_increase", 2, 5]
	)
	# Its name, then its move's, as the reference's.
	assert_str(tm.name).is_equal("{text:100012:383} {text:100006:374}")
	assert_str(_world.items.item(&"letter").pocket).is_empty()
	assert_str(_world.items.item(&"letter").kind).is_empty()
	# An item allowing Mega Evolution says so (feature 33, step 11); others
	# do not.
	assert_bool(potion.data.has("allows_mega")).is_false()
	assert_bool(potion.data.has("is_allowing_mega")).is_false()
	_world.sandbox.write_json(
		"Data/Studio/items/mega_bracelet.json",
		{
			"id": 700,
			"dbSymbol": "mega_bracelet",
			"socket": 5,
			"klass": "Item",
			"isAllowingMega": true
		}
	)
	assert_bool(_world.items.item(&"mega_bracelet").data.get("allows_mega", false)).is_true()


func test_an_icon_loads_when_it_shows_and_a_missing_one_is_reported_once() -> void:
	var potion := _world.items.item(&"potion")
	assert_str(potion.icon_path.get_file()).is_equal("017.png")
	assert_int(potion.icon.get_width()).is_equal(4)
	assert_object(potion.icon).is_same(potion.icon)
	var tm := _world.items.item(&"tm56")
	assert_object(tm.icon).is_null()
	assert_object(tm.icon).is_null()
	assert_array(_missing).is_equal(["383.png item tm56"])


func test_a_game_item_wins_and_an_unknown_one_is_logged_once() -> void:
	var own := WgItem.new()
	own.id = &"potion"
	own.name = "Bottle"
	_world.items.register(own)
	assert_str(_world.items.item(&"potion").name).is_equal("Bottle")
	assert_object(_world.items.item(&"nope")).is_null()
	assert_object(_world.items.item(&"nope")).is_null()
	assert_bool(_world.items.has(&"tm56")).is_true()
	assert_bool(_world.items.has(&"nope")).is_false()
	_world.items.register(WgItem.new())
	_world.sandbox.write_json("Data/Studio/items/odd.json", {"dbSymbol": "other"})
	assert_object(_world.items.item(&"odd")).is_null()
	(
		assert_array(_world.logged)
		. is_equal(
			[
				"ERROR unknown item 'nope'",
				"ERROR an item needs an id",
				"ERROR %sData/Studio/items/odd.json: not a Studio item" % _world.sandbox.root,
				"ERROR unknown item 'odd'",
			]
		)
	)


func test_the_project_s_items_are_listed_by_their_files() -> void:
	assert_array(_world.items.ids()).contains([&"potion", &"tm56", &"letter"])


func test_the_project_s_items_are_listed_numbers_counted() -> void:
	for id: String in ["tm100", "tm99"]:
		_world.sandbox.write_json(
			"Data/Studio/items/%s.json" % id, {"id": 1, "dbSymbol": id, "klass": "TechItem"}
		)
	var ids := _world.items.ids()
	var places := [ids.find(&"tm56"), ids.find(&"tm99"), ids.find(&"tm100")]
	assert_bool(places[0] >= 0 and places[0] < places[1] and places[1] < places[2]).is_true()


func test_the_debug_tools_fill_the_bag_with_the_project_s_items() -> void:
	_world.debug_tools.fill_bag()
	assert_int(_world.bag.count(&"potion")).is_greater(0)


func test_studio_s_kinds_that_work_on_a_pokemon_are_read_as_the_engine_s() -> void:
	var potion := _world.items.item(&"potion")
	(
		assert_array(
			[
				potion.kind,
				potion.data["hp"],
				potion.data["hp_rate"],
				potion.data["statuses"],
				potion.data["friendship"],
				potion.data["hp_count"]
			]
		)
		. is_equal([&"heal", 20, 0.0, [], 0, 20.0])
	)
	assert_bool(_world.items.pokemon_use_of(potion).has("can")).is_true()
	assert_array([potion.battle_usable, _world.items.item(&"tm56").battle_usable]).is_equal(
		[true, false]
	)
	(
		assert_dict(
			StudioItems.effect(
				&"status_rate_heal",
				&"revive",
				{
					"hp_rate": 1,
					"status_list": ["POISONED", "CONFUSED", "TOXIC", "DEATH"],
					"loyalty_malus": 5
				}
			)
		)
		. is_equal(
			{
				"kind": &"heal",
				"fields":
				{
					"hp": 0,
					"hp_rate": 1.0,
					"statuses":
					[&"poison", &"confusion", &"toxic", &"fainted"] as Array[StringName],
					"friendship": -5
				}
			}
		)
	)
	var fields := {"pp_count": 10, "is_max": true, "stat": "DFS", "count": -10, "loyalty_malus": -2}
	assert_dict(StudioItems.effect(&"pp_heal", &"ether", fields)).is_equal(
		{"kind": &"pp", "fields": {"pp": 10, "friendship": 2}}
	)
	assert_dict(StudioItems.effect(&"all_pp_heal", &"elixir", fields)).is_equal(
		{"kind": &"all_pp", "fields": {"pp": 10, "friendship": 2}}
	)
	assert_dict(StudioItems.effect(&"pp_increase", &"pp_max", fields)).is_equal(
		{"kind": &"pp_up", "fields": {"max": true, "friendship": 2}}
	)
	assert_dict(StudioItems.effect(&"ev_boost", &"carbos", fields)).is_equal(
		{"kind": &"ev", "fields": {"stat": &"special_defense", "count": -10, "friendship": 2}}
	)
	assert_dict(StudioItems.effect(&"", &"timid_mint", {})).is_equal(
		{"kind": &"nature", "fields": {"nature": &"timid"}}
	)
	assert_dict(StudioItems.effect(&"", &"spearmint", {})).is_empty()
	assert_dict(StudioItems.effect(&"", &"rare_mint", {})).is_empty()
	assert_dict(StudioItems.effect(&"tech", &"tm56", fields)).is_empty()
	# A battle's (feature 33).
	(
		assert_dict(
			StudioItems.effect(
				&"stat_boost", &"x_accuracy", {"stat": "ACC_STAGE", "count": 2, "loyalty_malus": -1}
			)
		)
		. is_equal(
			{"kind": &"stat_boost", "fields": {"stat": &"accuracy", "count": 2, "friendship": 1}}
		)
	)
	assert_dict(StudioItems.effect(&"fleeing", &"poke_doll", {})).is_equal(
		{"kind": &"fleeing", "fields": {}}
	)
	assert_dict(StudioItems.effect(&"healing", &"dire_hit", {"loyalty_malus": -1})).is_equal(
		{"kind": &"focus", "fields": {"friendship": 1}}
	)
	assert_dict(StudioItems.effect(&"healing", &"guard_spec", {})).is_equal(
		{"kind": &"mist", "fields": {"friendship": 0}}
	)


func test_studio_s_items_the_reference_works_by_id_are_the_engine_s_kinds() -> void:
	var ash := {"hp_rate": 1, "status_list": ["DEATH"]}
	assert_dict(StudioItems.effect(&"status_rate_heal", &"sacred_ash", ash)).is_equal(
		{"kind": &"revive_all", "fields": {"pp": false}}
	)
	assert_dict(StudioItems.effect(&"", &"honey", {})).is_equal({"kind": &"honey", "fields": {}})
	assert_dict(StudioItems.effect(&"", &"ability_capsule", {})).is_equal(
		{
			"kind": &"ability",
			"fields": {"swap": "first", "refused": ["zygarde", "greninja", "rockruff:own_tempo"]}
		}
	)
	assert_dict(StudioItems.effect(&"", &"ability_patch", {})).is_equal(
		{"kind": &"ability", "fields": {"swap": "hidden"}}
	)
	var gracidea := {
		"species": ["shaymin"],
		"form": 1,
		"moments": ["dawn", "day"],
		"not_frozen": true,
		"not_fainted": true,
	}
	assert_dict(StudioItems.effect(&"", &"gracidea", {})).is_equal(
		{"kind": &"form", "fields": gracidea}
	)
	var glass: Dictionary = StudioItems.effect(&"", &"reveal_glass", {})["fields"]
	assert_array([glass["species"], glass["back"]]).is_equal(
		[["tornadus", "thundurus", "landorus", "enamorus"], true]
	)
	assert_dict(StudioItems.effect(&"", &"prison_bottle", {})).is_equal(
		{"kind": &"form", "fields": {"species": ["hoopa"], "form": 1, "back": true, "days": 3}}
	)
	# Each read its own, which the importer may change.
	var read := StudioItems.effect(&"", &"ability_capsule", {})
	var refused: Array = read["fields"]["refused"]
	assert_array([read.is_read_only(), refused.is_read_only()]).is_equal([false, false])


func test_studio_s_balls_get_their_rule_their_rate_and_what_they_do() -> void:
	assert_dict(StudioItems.ball(&"poke_ball", {"catch_rate": 1})).is_equal({"catch_rate": 1.0})
	assert_dict(StudioItems.ball(&"master_ball", {"catch_rate": 255})).is_equal(
		{"catch_rate": 255.0, "always": true}
	)
	assert_dict(StudioItems.ball(&"dive_ball", {"catch_rate": 3.5})).is_equal(
		{"catch_rate": 1.0, "catch_rule": &"dive"}
	)
	assert_dict(StudioItems.ball(&"dream_ball", {"catch_rate": 255})).is_equal(
		{"catch_rate": 1.0, "catch_rule": &"dream"}
	)
	assert_dict(StudioItems.ball(&"net_ball", {"catch_rate": 1})).is_equal(
		{"catch_rate": 1.0, "catch_rule": &"net"}
	)
	assert_dict(StudioItems.ball(&"beast_ball", {"catch_rate": 1})).is_equal(
		{"catch_rate": 1.0, "catch_rule": &"beast"}
	)
	assert_dict(StudioItems.ball(&"friend_ball", {"catch_rate": 1})).is_equal(
		{"catch_rate": 1.0, "caught_friendship": 200}
	)
	assert_dict(StudioItems.ball(&"heal_ball", {"catch_rate": 1})).is_equal(
		{"catch_rate": 1.0, "caught_heal": true}
	)
	assert_dict(StudioItems.ball(&"rocket_ball", {})).is_equal({"catch_rate": 1.0, "thief": true})


func test_studio_s_event_items_start_their_common_event_on_the_reference_s_condition() -> void:
	for made: Array in [
		["old_rod", 445, 22, false],
		["bike", 450, 11, false],
		["acro_bike", 719, 33, false],
		["escape_rope", 78, 13, true],
		["town_map", 442, 6, false]
	]:
		_world.sandbox.write_json(
			"Data/Studio/items/%s.json" % made[0],
			{
				"id": made[1],
				"dbSymbol": made[0],
				"socket": 5,
				"isMapUsable": true,
				"isLimited": made[3],
				"klass": "EventItem",
				"eventId": made[2]
			}
		)
	var read := func(id: StringName) -> Array:
		var item := _world.items.item(id)
		return [item.kind, item.data["common_event"], item.data["condition"], item.consumed]
	assert_array(read.call(&"old_rod")).is_equal([&"event", 22, StudioItems.FACING_WATER, false])
	assert_array(read.call(&"bike")).is_equal(
		[&"event", 11, "!ride:surf,switch_23|switch_20|switch_21", false]
	)
	assert_array(read.call(&"acro_bike")).is_equal(
		[&"event", 33, "!ride:surf,switch_17|switch_20|switch_21", false]
	)
	assert_array(read.call(&"escape_rope")).is_equal([&"event", 13, "switch_21", true])
	assert_array(read.call(&"town_map")).is_equal([&"event", 6, "", false])
	assert_dict(StudioItems.effect(&"event", &"dig", {"event_id": 14.0})).is_equal(
		{"kind": &"event", "fields": {"common_event": 14, "condition": "switch_21"}}
	)
	for number: int in [23, 24]:
		(
			assert_str(
				StudioItems.effect(&"event", &"rod", {"event_id": number})["fields"]["condition"]
			)
			. is_equal(StudioItems.FACING_WATER)
		)
	assert_str(StudioItems.FACING_WATER).is_equal(
		(
			"faces:system_tag=pond|faces:system_tag=sea|"
			+ "faces:system_tag=rapids_left|faces:system_tag=rapids_right|"
			+ "faces:system_tag=rapids_up|faces:system_tag=rapids_down"
		)
	)
	# On the bike, outdoors or in a cave, as the reference reads it; never
	# surfing.
	var bike: String = _world.items.item(&"bike").data["condition"]
	assert_bool(_world.story.check(bike)).is_false()
	for on: StringName in [&"switch_23", &"switch_20", &"switch_21"]:
		_world.story.set_flag(on)
		assert_bool(_world.story.check(bike)).override_failure_message(on).is_true()
		_world.services.ride.restore({"mode": "surf"})
		assert_bool(_world.story.check(bike)).override_failure_message(on).is_false()
		_world.services.ride.reset()
		_world.story.clear_flag(on)


func test_a_berry_s_natural_gift_type_and_power_are_kept_but_an_undefined_type() -> void:
	for made: Array in [["oran_berry", 155, "poison"], ["roseli_berry", 686, "__undef__"]]:
		_world.sandbox.write_json(
			"Data/Studio/items/%s.json" % made[0],
			{
				"id": made[1],
				"dbSymbol": made[0],
				"socket": 4,
				"klass": "Item",
				"isBerry": true,
				"berryData": {"naturalGiftType": made[2], "naturalGiftPower": 80}
			}
		)
	var oran: Dictionary = _world.items.item(&"oran_berry").data["berry"]
	assert_str(str(oran["natural_gift_type"])).is_equal("poison")
	assert_int(int(oran["natural_gift_power"])).is_equal(80)
	var roseli: Dictionary = _world.items.item(&"roseli_berry").data["berry"]
	assert_bool(roseli.has("natural_gift_type")).is_false()
	assert_int(int(roseli["natural_gift_power"])).is_equal(80)


func test_a_berry_s_growth_and_yields_and_studio_s_watering_can_are_the_engine_s() -> void:
	_world.sandbox.write_json(
		"Data/Studio/items/oran_berry.json",
		{
			"id": 155,
			"dbSymbol": "oran_berry",
			"socket": 4,
			"klass": "ConstantHealItem",
			"hpCount": 10,
			"isBerry": true,
			"berryData": {"minYield": 2, "maxYield": 5, "growth": 16, "drainRate": 7}
		}
	)
	_world.sandbox.write_json(
		"Data/Studio/items/roseli_berry.json",
		{
			"id": 686,
			"dbSymbol": "roseli_berry",
			"socket": 4,
			"klass": "Item",
			"isBerry": true,
			"berryData": {}
		}
	)
	_world.sandbox.write_json(
		"Data/Studio/items/sprayduck.json",
		{
			"id": 448,
			"dbSymbol": "sprayduck",
			"socket": 5,
			"klass": "Item",
			"isLimited": false,
			"isMapUsable": true
		}
	)
	_world.sandbox.write(
		"Data/Text/Dialogs/100040.csv", "en,fr\nCheri,Ceriz\n" + "x,x\n".repeat(5) + "Oran,Oran\n"
	)
	var oran := _world.items.item(&"oran_berry")
	assert_dict(oran.data["berry"]).is_equal(
		{
			"growth_hours": 16.0,
			"drain_hours": 7.0,
			"min_yield": 2,
			"max_yield": 5,
			"tag": "{text:100040:6}"
		}
	)
	assert_str(_world.texts.format(oran.data["berry"]["tag"])).is_equal("Oran")
	assert_str(oran.kind).is_equal("heal")
	assert_dict(_world.items.item(&"roseli_berry").data["berry"]).is_equal(
		{
			"growth_hours": 0.0,
			"drain_hours": 0.0,
			"min_yield": 1,
			"max_yield": 1,
			"tag": "{text:100040:64}"
		}
	)
	assert_bool(_world.items.item(&"potion").data.has("berry")).is_false()
	_world.sandbox.write_json(
		"Data/Studio/items/fake_berry.json",
		{
			"id": 900,
			"dbSymbol": "fake_berry",
			"socket": 4,
			"klass": "Item",
			"isBerry": false,
			"berryData": {"growth": 3}
		}
	)
	assert_bool(_world.items.item(&"fake_berry").data.has("berry")).is_false()
	var can := _world.items.item(&"sprayduck")
	assert_array([can.kind, can.usable, can.consumed]).is_equal([&"watering_can", true, false])
	(
		assert_array(
			[
				StudioItems.berry_line(149),
				StudioItems.berry_line(212),
				StudioItems.berry_line(213),
				StudioItems.berry_line(685),
				StudioItems.berry_line(686),
				StudioItems.berry_line(700)
			]
		)
		. is_equal([0, 63, 0, 0, 64, 78])
	)


func test_an_experience_item_gives_its_count() -> void:
	_world.sandbox.write_json(
		"Data/Studio/items/exp_candy_xs.json",
		{
			"id": 1128,
			"dbSymbol": "exp_candy_xs",
			"socket": 1,
			"isMapUsable": true,
			"klass": "ExpGiveItem",
			"expCount": 100
		}
	)
	var candy := _world.items.item(&"exp_candy_xs")
	assert_array([candy.kind, candy.data["experience"]]).is_equal([&"experience", 100])
	assert_bool(_world.items.pokemon_use_of(candy).is_empty()).is_false()


func test_a_ball_names_its_sheet_in_battle_a_missing_one_reported() -> void:
	var sheet := _world.sandbox.root + "graphics/ball/ball_1.png"
	DirAccess.make_dir_recursive_absolute(sheet.get_base_dir())
	Image.create(64, 2048, false, Image.FORMAT_RGBA8).save_png(sheet)
	for named: Array in [
		["poke_ball", 4, {"spriteFilename": "ball_1"}],
		["odd_ball", 5, {}],
		["lost_ball", 6, {"spriteFilename": "ball_9"}]
	]:
		var data := {"id": named[1], "dbSymbol": named[0], "socket": 3, "klass": "BallItem"}
		data.merge(named[2])
		_world.sandbox.write_json("Data/Studio/items/%s.json" % named[0], data)
	var ball := _world.items.item(&"poke_ball")
	assert_str(ball.kind).is_equal("ball")
	assert_str(str(ball.data["ball_sheet"])).ends_with("graphics/ball/ball_1.png")
	for none: StringName in [&"odd_ball", &"lost_ball"]:
		assert_bool(_world.items.item(none).data.has("ball_sheet")).is_false()
	assert_array(_missing).is_equal(["ball_9.png ball lost_ball"])
