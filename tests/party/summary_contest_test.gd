extends GdUnitTestSuite

# A Pokémon's summary's contest and ribbons pages (feature 26, step 2): the
# pages the config shows, the conditions, the moves' appeal, the ribbons
# picked and the title given; keys simulated.

const World := preload("res://tests/support/walking_world.gd")

var _world: World
var _words := Translation.new()
## The sounds asked for, and how many keys sounded (not taken quietly).
var _played: Array[StringName] = []
var _sounded: Array[int] = [0]


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_world.screens.register(&"summary", "res://addons/wildgrass/party/summary_screen.tscn")
	_world.services.audio = PlayingAudio.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root, _played
	)
	_played.clear()
	_sounded[0] = 0
	var sounded := _sounded
	_world.screens.input_taken.connect(
		func(event: InputEvent) -> void: sounded[0] += 0 if event.has_meta(&"quiet") else 1
	)
	_words.locale = "en"
	for pair: Array in [
		["species.pichu", "Pichu"],
		["move.cut", "Cut"],
		["move.growl", "Growl"],
		["move.growl.contest", "Lowers the others' spirit."],
		["ribbon.champion", "Champion Ribbon"],
		["ribbon.champion.text", "For beating the Champion."],
		["ribbon.champion.title", "the Champion"],
		["ribbon.effort", "Effort Ribbon"],
		["ribbon.effort.text", "For hard work."]
	]:
		_words.add_message(pair[0], pair[1])
	TranslationServer.add_translation(_words)
	var species := WgSpecies.new()
	species.id = &"pichu"
	species.number = 172
	species.name = "species.pichu"
	var form := WgSpeciesForm.new()
	form.abilities.assign([&"static", &"static", &"static"])
	form.growth_rate = WgExperience.Growth.NORMAL
	species.forms.append(form)
	_world.species.register(species)
	for row: Array in [[&"cut", &"cool", 4, 0], [&"growl", &"cute", 2, 3]]:
		var move := WgMove.new()
		move.id = row[0]
		move.name = "move.%s" % row[0]
		move.contest_condition = row[1]
		move.appeal = row[2]
		move.jam = row[3]
		move.contest_description = "move.%s.contest" % row[0]
		move.pp = 30
		_world.moves.register(move)
	for row: Array in [[&"champion", "ribbon.champion.title"], [&"effort", ""]]:
		var ribbon := WgRibbon.new()
		ribbon.id = row[0]
		ribbon.name = "ribbon.%s" % row[0]
		ribbon.description = "ribbon.%s.text" % row[0]
		ribbon.title = row[1]
		_world.services.ribbons.register(ribbon)
	_world.sandbox.write_json("config/summary.json", {"contest_page": true, "ribbons_page": true})


func after_test() -> void:
	TranslationServer.remove_translation(_words)
	_world.root.free()
	_world.cleanup()


## Records the sounds asked for by role.
class PlayingAudio:
	extends WgAudioService
	var played: Array[StringName]

	func _init(
		paths: WgPathsService,
		logger: WgLogService,
		config: WgConfigService,
		species: WgSpeciesService,
		parent: Node,
		into: Array[StringName]
	) -> void:
		super(paths, logger, config, species, parent)
		played = into

	func play(role: StringName) -> void:
		played.append(role)

	func cry(_species: StringName, _form := 0, _volume := 1.0, _force := false) -> bool:
		return true


func _made(options := {}) -> WgPokemon:
	var made := _world.pokemon.make(&"pichu", 10, {"moves": options.get("moves", [&"cut"])})
	made.conditions.assign(options.get("conditions", {}))
	made.ribbons.assign(options.get("ribbons", []))
	return made


func _open(shown: WgPokemon, args := {}) -> WgSummaryScreen:
	var given := {"pokemon": shown, "list": [shown]}
	given.merge(args)
	return _world.screens.open(&"summary", given) as WgSummaryScreen


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _on(screen: WgSummaryScreen, page: StringName) -> void:
	while screen.page_shown != page:
		_press("ui_right")


## The page's texts, in the order written.
func _page(screen: WgSummaryScreen) -> Array[String]:
	var shown: Array[String] = []
	for child in screen.get_node("Page").get_children():
		if child is Label and (child as Label).visible:
			shown.append((child as Label).text)
	return shown


func _keys(screen: WgSummaryScreen) -> String:
	return (screen.get_node("Keys") as Label).text


func _ribbons(count: int) -> Array[StringName]:
	var worn: Array[StringName] = []
	for at in count:
		worn.append(&"champion" if at % 2 == 0 else &"effort")
	return worn


func test_the_config_shows_the_contest_and_ribbons_pages_never_in_a_battle() -> void:
	var config := WgSummaryConfig.new()
	var base: Array[StringName] = [&"memo", &"stats", &"moves"]
	assert_array(WgSummaryScreen.shown_pages(config, false)).is_equal(base)
	config.ribbons_page = true
	assert_array(WgSummaryScreen.shown_pages(config, false)).is_equal(base + [&"ribbons"])
	config.contest_page = true
	config.ribbons_page = false
	assert_array(WgSummaryScreen.shown_pages(config, false)).is_equal(base + [&"contest"])
	config.ribbons_page = true
	assert_array(WgSummaryScreen.shown_pages(config, false)).is_equal(
		base + [&"contest", &"ribbons"]
	)
	assert_array(WgSummaryScreen.shown_pages(config, true)).is_equal(base)


func test_the_pages_turn_through_contest_and_ribbons_and_a_battle_skips_them() -> void:
	var pichu := _made()
	var screen := _open(pichu)
	assert_str(_keys(screen)).is_equal("< Ribbons  Stats >  Cancel: quit")
	var seen: Array[StringName] = []
	for _turn in 5:
		_press("ui_right")
		seen.append(screen.page_shown)
	assert_array(seen).is_equal([&"stats", &"moves", &"contest", &"ribbons", &"memo"])
	_press("ui_left")
	assert_str(_keys(screen)).is_equal("< Contest  Memo >  Cancel: quit")
	screen.close()
	var fighting := _open(pichu, {"battle": true})
	assert_bool(fighting.battle).is_true()
	assert_str(_keys(fighting)).is_equal("< Moves  Stats >  Cancel: quit")


func test_the_contest_page_shows_the_conditions_and_the_moves_kinds() -> void:
	var pichu := _made(
		{
			"moves": [&"cut", &"growl"],
			"conditions": {&"cool": 12, &"cute": 255, &"tough": 1, &"sheen": 40}
		}
	)
	var screen := _open(pichu)
	_on(screen, &"contest")
	assert_array(_page(screen)).is_equal(
		[
			"Cut",
			"COOL",
			"PP 30/30",
			"Growl",
			"CUTE",
			"PP 30/30",
			"COOL",
			"12",
			"BEAUTIFUL",
			"0",
			"CUTE",
			"255",
			"CLEVER",
			"0",
			"TOUGH",
			"1",
			"Sheen",
			"40"
		]
	)
	assert_str(_keys(screen)).is_equal("< Moves  Ribbons >  Confirm: select  Cancel: quit")


func test_picking_on_contest_shows_the_move_s_appeal_jamming_and_contest_text() -> void:
	var screen := _open(_made({"moves": [&"cut", &"growl"]}))
	_on(screen, &"contest")
	_press("ui_accept")
	_press("ui_right")
	assert_bool(screen.picking).is_true()
	assert_array(_page(screen).slice(6)).is_equal(
		["Condition", "CUTE", "Appeal", "2", "Jamming", "3", "Lowers the others' spirit."]
	)
	assert_str(_page(screen)[3]).is_equal("> Growl")
	assert_str(_keys(screen)).is_equal("Confirm: switch  Cancel: cancel")
	# The cursor is the Moves page's: picking there starts on Growl.
	_press("ui_cancel")
	_press("ui_left")
	_press("ui_accept")
	assert_array([screen.page_shown, screen.move_cursor]).is_equal([&"moves", 1])


func test_a_move_of_no_contest_condition_shows_no_word() -> void:
	var cut := _world.moves.find(&"cut")
	cut.contest_condition = &"sour"
	var screen := _open(_made())
	_on(screen, &"contest")
	assert_array(_page(screen).slice(0, 3)).is_equal(["Cut", "", "PP 30/30"])
	_press("ui_accept")
	assert_array(_page(screen).slice(3, 5)).is_equal(["Condition", "Appeal"])


func test_no_ribbon_says_so_and_confirm_buzzes_without_the_key_s_sound() -> void:
	var screen := _open(_made())
	_on(screen, &"ribbons")
	assert_array(_page(screen)).is_equal(["No ribbons to display."])
	assert_str(_keys(screen)).is_equal("< Contest  Memo >  Cancel: quit")
	var sounded := _sounded[0]
	_press("ui_accept")
	assert_array([screen.picking_ribbon, _sounded[0], _played]).is_equal(
		[false, sounded, [&"buzzer"]]
	)


func test_cancel_sounds_once_on_the_moves_and_the_ribbons_pages() -> void:
	var screen := _open(_made({"moves": [&"cut", &"growl"], "ribbons": [&"effort"]}))
	_on(screen, &"moves")
	_press("ui_accept")
	_press("ui_accept")
	# Lets the move go, then stops picking: the key's sound once each, the
	# screen playing none of its own.
	var sounded := _sounded[0]
	_press("ui_cancel")
	assert_array([screen.picking, screen.move_held, _sounded[0]]).is_equal([true, -1, sounded + 1])
	_press("ui_cancel")
	assert_array([screen.picking, _sounded[0]]).is_equal([false, sounded + 2])
	_on(screen, &"ribbons")
	_press("ui_accept")
	sounded = _sounded[0]
	_press("ui_cancel")
	assert_array([screen.picking_ribbon, _sounded[0], _played]).is_equal([false, sounded + 1, []])


func test_the_ribbons_show_twelve_at_a_time_and_confirm_picks_the_first() -> void:
	var pichu := _made({"ribbons": _ribbons(13)})
	pichu.title_ribbon = &"champion"
	var screen := _open(pichu)
	_on(screen, &"ribbons")
	assert_str(_keys(screen)).is_equal("< Contest  Memo >  Confirm: select  Cancel: quit")
	var shown := _page(screen)
	assert_int(shown.size()).is_equal(12)
	assert_array([shown[0], shown[1], shown[11]]).is_equal(
		["* Champion Ribbon", "Effort Ribbon", "Effort Ribbon"]
	)
	_press("ui_accept")
	assert_array([screen.picking_ribbon, screen.ribbon_cursor]).is_equal([true, 0])
	assert_array(_page(screen).slice(0, 2) + _page(screen).slice(12)).is_equal(
		[
			"> * Champion Ribbon",
			"Effort Ribbon",
			"Champion Ribbon",
			"For beating the Champion.",
			"Title: Pichu the Champion"
		]
	)
	assert_str(_keys(screen)).is_equal("Confirm: title  Cancel: cancel")


func test_the_ribbon_cursor_moves_by_one_and_by_a_row_kept_within_the_ribbons() -> void:
	var screen := _open(_made({"ribbons": _ribbons(14)}))
	_on(screen, &"ribbons")
	_press("ui_accept")
	var at: Array = []
	for action: String in [
		"ui_left", "ui_up", "ui_right", "ui_down", "ui_down", "ui_down", "ui_down", "ui_left"
	]:
		_press(action)
		at.append([screen.ribbon_cursor, screen.ribbon_offset])
	# Past the first: stays. The third row reached: a row on. Past the last:
	# the last.
	assert_array(at).is_equal([[0, 0], [0, 0], [1, 0], [5, 0], [9, 4], [13, 8], [13, 8], [12, 8]])
	assert_str(_page(screen)[4]).is_equal("> Champion Ribbon")
	for action: String in ["ui_up", "ui_up", "ui_up"]:
		_press(action)
		at.append([screen.ribbon_cursor, screen.ribbon_offset])
	assert_array(at.slice(8)).is_equal([[8, 8], [4, 4], [0, 0]])


func test_a_ribbon_cursor_that_cannot_move_is_silent() -> void:
	var screen := _open(_made({"ribbons": _ribbons(2)}))
	_on(screen, &"ribbons")
	_press("ui_accept")
	var sounded := _sounded[0]
	for action: String in ["ui_left", "ui_up"]:
		_press(action)
	assert_int(_sounded[0]).is_equal(sounded)
	# A row down, past the last: on the last, sounded.
	_press("ui_down")
	assert_array([screen.ribbon_cursor, _sounded[0]]).is_equal([1, sounded + 1])
	for action: String in ["ui_right", "ui_down"]:
		_press(action)
	assert_array([screen.ribbon_cursor, _sounded[0]]).is_equal([1, sounded + 1])


func test_the_rows_shown_follow_the_cursor_a_row_at_a_time() -> void:
	assert_int(WgSummaryScreen.rows_shown_from(7, 0)).is_equal(0)
	assert_int(WgSummaryScreen.rows_shown_from(8, 0)).is_equal(4)
	assert_int(WgSummaryScreen.rows_shown_from(11, 4)).is_equal(4)
	assert_int(WgSummaryScreen.rows_shown_from(12, 4)).is_equal(8)
	assert_int(WgSummaryScreen.rows_shown_from(4, 4)).is_equal(4)
	assert_int(WgSummaryScreen.rows_shown_from(3, 4)).is_equal(0)
	assert_int(WgSummaryScreen.rows_shown_from(0, 0)).is_equal(0)


func test_confirm_gives_the_ribbon_s_title_and_takes_it_back() -> void:
	var pichu := _made({"ribbons": [&"effort", &"champion"]})
	var screen := _open(pichu)
	_on(screen, &"ribbons")
	_press("ui_accept")
	_press("ui_right")
	_press("ui_accept")
	assert_str(pichu.title_ribbon).is_equal("champion")
	assert_str(_page(screen)[1]).is_equal("> * Champion Ribbon")
	_press("ui_accept")
	assert_str(pichu.title_ribbon).is_equal("")
	assert_array(_played).is_empty()


func test_a_ribbon_without_a_title_says_so_hides_the_key_and_buzzes() -> void:
	var pichu := _made({"ribbons": [&"effort", &"champion"]})
	pichu.title_ribbon = &"champion"
	var screen := _open(pichu)
	_on(screen, &"ribbons")
	_press("ui_accept")
	assert_str(_page(screen)[-1]).is_equal("Title: No associated title")
	assert_str(_keys(screen)).is_equal("Cancel: cancel")
	var sounded := _sounded[0]
	_press("ui_accept")
	assert_array([pichu.title_ribbon, _sounded[0], _played]).is_equal(
		[&"champion", sounded, [&"buzzer"]]
	)


func test_cancel_stops_picking_and_an_unknown_ribbon_shows_its_id() -> void:
	var screen := _open(_made({"ribbons": [&"lost", &"effort"]}))
	_on(screen, &"ribbons")
	assert_str(_page(screen)[0]).is_equal("lost")
	_press("ui_accept")
	# An unknown ribbon: nothing told of it, no title to give.
	assert_array(_page(screen)).is_equal(["> lost", "Effort Ribbon"])
	assert_str(_keys(screen)).is_equal("Cancel: cancel")
	_press("ui_cancel")
	assert_array([screen.picking_ribbon, screen.ribbon_cursor, screen.page_shown]).is_equal(
		[false, -1, &"ribbons"]
	)
	assert_array(_page(screen)).is_equal(["lost", "Effort Ribbon"])


func test_the_party_screen_opens_it_as_in_a_battle_from_its_battle_modes() -> void:
	var pichu := _made()
	_world.party.add(pichu)
	_world.screens.open(&"party", {"mode": &"battle", "out": 0, "leave": false})
	_press("ui_accept")
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)
	_press("ui_down")
	_press("ui_accept")
	for _frame in 3:
		await get_tree().process_frame
	var screen := _world.screens.top() as WgSummaryScreen
	assert_object(screen).is_not_null()
	assert_array([screen.battle, screen.pages.size()]).is_equal([true, 3])
