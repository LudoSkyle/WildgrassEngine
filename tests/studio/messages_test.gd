extends GdUnitTestSuite

# The words of Studio's events (feature 10 quater): dialog files, codes and
# a colour picture written by the tests.

const Sandbox := preload("res://tests/support/sandbox.gd")
const DialogFiles := preload("res://addons/wildgrass/studio/studio_dialog_files.gd")
const StudioMessages := preload("res://addons/wildgrass/studio/studio_messages.gd")
const StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const Events := preload("res://tests/studio/events_test.gd")
const MarshalWriter := preload("res://tests/support/marshal_writer.gd")

var _sandbox: Sandbox
var _messages: StudioMessages


func before_test() -> void:
	_sandbox = Sandbox.new()
	(
		_sandbox
		. write(
			"Data/Text/Dialogs/3.csv",
			(
				(
					"\n"
					. join(
						[
							"en,fr,kana",
							(
								'":[name=Ann,2]:Hi \\c[2]there\\c[0].",":[name=Anne,2]:Salut '
								+ '\\c[2]toi\\c[0].",x'
							),
							'"Wait...[WAIT 30] done",[~ 4],x',
							'"Line one\\nlline two","Ligne un\\nlligne deux",x',
						]
					)
				)
				+ "\n"
			)
		)
	)
	_sandbox.write("Data/Text/Dialogs/100011.csv", 'en,fr\nYes,Oui\n"\\c[2]No","\\c[2]Non"\n')
	var colors := Image.create(4, 3, false, Image.FORMAT_RGBA8)
	colors.set_pixel(2, 1, Color8(255, 0, 0))
	DirAccess.make_dir_recursive_absolute(_sandbox.root + "graphics/windowskins")
	colors.save_png(_sandbox.root + "graphics/windowskins/_colors.png")
	_messages = StudioMessages.new(_sandbox.root + "Data")


func after_test() -> void:
	_sandbox.cleanup()


func _converted(text: String) -> String:
	return _messages.convert_text(text, "en")


func test_a_message_naming_a_dialog_line_is_a_key_its_words_in_each_language() -> void:
	assert_array(_messages.languages()).is_equal(["en", "fr"])
	assert_str(_messages.text_of("3, 0 :[name=Ann]:Hi there.")).is_equal("dialogs.3.0")
	(
		assert_dict(_messages.translations["dialogs.3.0"])
		. is_equal(
			{
				"en": "[speaker=Ann][speaker_color=#ff0000]Hi [color=#ff0000]there[/color].",
				"fr": "[speaker=Anne][speaker_color=#ff0000]Salut [color=#ff0000]toi[/color].",
			}
		)
	)
	# An untranslated cell takes the fallback language's words.
	assert_str(_messages.text_of("3,1")).is_equal("dialogs.3.1")
	assert_str(_messages.translations["dialogs.3.1"]["fr"]).is_equal("Wait…[pause=0.5] done")
	assert_str(_messages.translations[_messages.text_of("3, 2")]["en"]).is_equal(
		"Line one\nline two"
	)
	# A choice that is a whole `\t[11, 1]` is a key of file 100011.
	assert_str(_messages.text_of("\\t[11, 1]")).is_equal("dialogs.100011.1")
	assert_str(_messages.translations["dialogs.100011.1"]["fr"]).is_equal(
		"[color=#ff0000]Non[/color]"
	)
	# The fallback language's words, not the first column's.
	_sandbox.write("Data/Text/Dialogs/5.csv", "fr,en,es\nBonjour,Hello,[~ 1]\n")
	assert_str(_messages.line(5, 0, "es")).is_equal("Hello")
	# Written in the event itself: converted, no key.
	assert_str(_messages.text_of("Plain [words].")).is_equal("Plain [lb]words].")


func test_a_column_the_studio_config_maps_is_that_locale_s_words() -> void:
	# Without the game's config, `kana` is no language Godot knows: left out.
	assert_dict(_messages.columns).is_empty()
	_sandbox.set_setting("wildgrass/paths/config", _sandbox.root + "config/")
	_sandbox.write("config/studio.json", '{"columns": {"ja": "kana"}}')
	_sandbox.write("Data/Text/Dialogs/100011.csv", "en,fr,kana\nYes,Oui,はい\n")
	var mapped := StudioMessages.new(_sandbox.root + "Data")
	assert_dict(mapped.columns).is_equal({"ja": "kana"})
	assert_array(mapped.languages()).is_equal(["en", "fr", "ja"])
	mapped.text_of("3, 0")
	assert_str(mapped.translations["dialogs.3.0"]["ja"]).is_equal("x")
	assert_str(mapped.line(3, 2, "ja")).is_equal("x")
	# A locale mapped to no column of the file: the fallback language's.
	# Studio's headers are read lower case, a config's column in any case.
	assert_str(DialogFiles.locale_of("kana", {"ja": "Kana"})).is_equal("ja")
	assert_str(DialogFiles.locale_of("ko", {"ja": "kana"})).is_equal("ko")
	mapped.columns = {"ja": "kanji"}
	assert_str(mapped.line(3, 2, "ja")).is_equal("Line one\nline two")


func test_a_dialog_file_is_read_as_the_game_reads_it_index_first_empty_lines_kept() -> void:
	# An index first, as Studio writes some files: not a language, never
	# words; the header read in any case.
	_sandbox.write("Data/Text/Dialogs/8999.csv", "Index,EN,fr\n0,,Bonjour\n1,Bye,Au revoir\n")
	assert_str(_messages.line(8999, 0, "en")).is_equal("Bonjour")
	assert_str(_messages.line(8999, 1, "en")).is_equal("Bye")
	# An empty line keeps its number: the lines after it are not shifted.
	_sandbox.write("Data/Text/Dialogs/9000.csv", "en\nFirst\n\nThird\n")
	assert_str(_messages.line(9000, 1, "en")).is_empty()
	assert_str(_messages.line(9000, 2, "en")).is_equal("Third")
	assert_dict(_messages.counts).is_empty()
	assert_str(_messages.line(9000, 3, "en")).is_empty()
	assert_dict(_messages.counts).is_equal({"message: no line 3 in Studio's file 9000": 1})


func test_studio_s_codes_become_the_engine_s_placeholders_and_tags() -> void:
	_messages.text_variables.append("[POKE]")
	assert_str(_converted("\\v[5] \\N[1] \\n[2] \\E \\f[she§he] \\k[a] \\P[1]")).is_equal(
		(
			"{value:variable_5} {player}  {flag:switch_1?e|} "
			+ "{flag:switch_1?she|he} {key:ui_accept} {party:1}"
		)
	)
	# The project has no actors: the actor's name is counted, the party's is
	# the engine's.
	assert_dict(_messages.counts).is_equal({"message: an actor's name": 1})
	assert_str(_converted("Got \\t[11, 0]! [POKE] [VAR PKNAME(0002)] [VAR 0000] 5 $")).is_equal(
		"Got Yes! {poke} {pkname_2}  5\u00a0$"
	)
	assert_str(_converted("\\s[b]bold\\s[bi]both\\s[r] plain")).is_equal(
		"[b]bold[/b][b][i]both[/i][/b] plain"
	)
	assert_str(_converted(":[align=center;lookto=3]:Look. \\\\v")).is_equal(
		"[align=center][look_to=3]Look. \\v"
	)
	# `\t` is read before the colours: its own codes are read too.
	assert_str(_converted("\\t[11, 1]")).is_equal("[color=#ff0000]No[/color]")


func test_a_message_of_studio_s_lines_one_a_row_is_one_key_their_words_joined() -> void:
	var key := _messages.text_of("\\t[11, 0]\n\\t[11, 1]")
	assert_str(key).is_equal("dialogs.100011.0+1")
	assert_str(_messages.translations[key]["en"]).is_equal("Yes\n[color=#ff0000]No[/color]")
	assert_str(_messages.text_of("\\t[11, 0]\nand words")).is_equal("Yes\nand words")


func test_studio_s_plural_branches_and_item_plural_marks_as_the_reference_reads_them() -> void:
	(
		assert_str(
			_converted(
				(
					"Took [VAR NUM2(0003)] Berr[VAR NUMBRNCH(0003,0301)]yies "
					+ "from [VAR ITEMPLUR0][VAR ITEM2(0001)]!"
				)
			)
		)
		. is_equal("Took {num2_3} Berr{plural_3?ies|y} from {item2_1}!")
	)
	(
		assert_str(
			_converted(
				(
					"Baie[VAR NUMBRNCH(0003,0100)]s récoltée[VAR "
					+ "NUMBRNCH(0003,0100)]s [VAR ITEMPLUR1]ici"
				)
			)
		)
		. is_equal("Baie{plural_3?s|} récoltée{plural_3?s|} ici")
	)
	assert_str(_converted("A[VAR NUMBRNCH(000A,0201)]xyz.")).is_equal("A{plural_10?yz|x}.")
	# A gender branch, as the game's own texts read it: the boy's letters
	# first, then the girl's.
	assert_str(_converted("Go, [VAR GENDBR(00FF,0806)]fistonma fille!")).is_equal(
		"Go, {flag:switch_1?ma fille|fiston}!"
	)
	assert_str(_converted("Planted [VAR iCOLOR2(0001)][VAR ITEM2(0001)]!")).is_equal(
		"Planted {item2_1}!"
	)


func test_a_face_becomes_a_portrait_its_picture_kept_to_copy() -> void:
	_sandbox.write(
		"Data/Text/Dialogs/4.csv",
		(
			'en\n":[name=Ann ;face=160,steven_sma]:Hi."\n'
			+ '":[face=-40, ann,300,true;face=1,bob,7,false]:Yo."\n":[face=5]:No."\n'
		)
	)
	var said: Array[String] = []
	for at in 3:
		said.append(_messages.translations[_messages.text_of("4, %d" % at)]["en"])
	# The name first, the engine's mirror for the reference's "true", the
	# opacity held within 0 and 255.
	var expected: Array[String] = [
		"[speaker=Ann ][portrait=battlers/steven_sma,160]Hi.",
		"[portrait=battlers/ann,-40,255,mirror][portrait=battlers/bob,1,7]Yo.",
		"No.",
	]
	assert_array(said).is_equal(expected)
	var pictures := _messages.pictures.keys()
	pictures.sort()
	assert_array(pictures).is_equal(["battlers/ann", "battlers/bob", "battlers/steven_sma"])
	assert_dict(_messages.counts).is_equal({"message: a face without a picture": 1})


func test_a_picture_in_the_text_becomes_the_engine_s_its_folder_from_its_cache() -> void:
	_sandbox.write(
		"Data/Text/Dialogs/4.csv",
		(
			'en\n"a \\img[pocket-keys,picture]Key"\n" \\img[713,icon]Bike"\n'
			+ '"\\img[x]\\img[y,icon,4,-2]\\img[z,battler,1]"\n'
			+ '"Thanks to \\\\img[...], pictures."\n'
		)
	)
	var said: Array[String] = []
	for at in 4:
		said.append(_messages.translations[_messages.text_of("4, %d" % at)]["en"])
	(
		assert_array(said)
		. is_equal(
			[
				"a [picture=pictures/pocket-keys]Key",
				" [picture=icons/713]Bike",
				"[picture=pictures/x][picture=icons/y,4,-2][picture=battlers/z,1,0]",
				"Thanks to \\img[lb]…], pictures.",
			]
		)
	)
	assert_array(_messages.pictures.keys()).is_equal(
		["pictures/pocket-keys", "icons/713", "pictures/x", "icons/y", "battlers/z"]
	)
	assert_dict(_messages.counts).is_empty()


func test_a_city_becomes_an_inset_its_picture_kept_to_copy() -> void:
	_sandbox.write(
		"Data/Text/Dialogs/4.csv",
		'en\n":[city=city/library]:\\c[18]Library"\n":[city=]:No."\n"Mine: [city=]."\n'
	)
	var said: Array[String] = []
	for at in 3:
		said.append(_messages.translations[_messages.text_of("4, %d" % at)]["en"])
	assert_str(said[0]).starts_with("[inset=pictures/city/library]")
	assert_array(said.slice(1)).is_equal(["No.", "Mine: [lb]city=]."])
	assert_array(_messages.pictures.keys()).is_equal(["pictures/city/library"])
	assert_dict(_messages.counts).is_equal({"message: a city without a picture": 1})


func test_the_money_window_s_code_shows_the_money_beside_the_box() -> void:
	_sandbox.write("Data/Text/Dialogs/4.csv", 'en,fr\n"Hi\\g there, \\\\g","\\GSalut"\n')
	var key := _messages.text_of("4, 0")
	assert_str(_messages.translations[key]["en"]).is_equal("[money]Hi there, \\g")
	assert_str(_messages.translations[key]["fr"]).is_equal("[money]Salut")
	assert_dict(_messages.counts).is_empty()


func test_what_the_engine_cannot_show_yet_is_counted_once_never_kept_as_code() -> void:
	_sandbox.write(
		"Data/Text/Dialogs/4.csv",
		'en,fr\n"\\G:[shake]:Cash\\^ \\img[a,b,0,0] \\k[home]","\\GSous"\n'
	)
	var key := _messages.text_of("4, 0")
	assert_str(_messages.translations[key]["en"]).is_equal("[money]Cash  ")
	(
		assert_dict(_messages.counts)
		. is_equal(
			{
				"message: shake": 1,
				"message: big text": 1,
				"message: a picture from b": 1,
				"message: the key home": 1,
			}
		)
	)


func test_a_message_that_may_be_walked_away_from_in_its_own_skin() -> void:
	assert_str(_converted(":[can_skip;windowskin=m_22]:Bye.")).is_equal(
		"[walk_away][style=m_22]Bye."
	)
	assert_str(_converted(":[windowskin=]:Bye.")).is_equal("Bye.")
	assert_dict(_messages.counts).is_equal({"message: a windowskin without a name": 1})


func test_a_day_care_pokemon_s_name_reads_the_day_care_its_variable_names() -> void:
	assert_str(_converted("\\d[46,1] \\d[ 7 , 0 ]")).is_equal(
		"{daycare:variable_46,1} {daycare:variable_7,0}"
	)
	assert_dict(_messages.counts).is_empty()
	# One that names none is taken out and counted.
	assert_str(_converted("a\\d[46]b\\d[x,1]c")).is_equal("abc")
	assert_dict(_messages.counts).is_equal({"message: a day care's Pokémon": 2})


func test_studio_s_shoulder_keys_are_the_engine_s_actions() -> void:
	assert_str(_converted("\\k[L] \\k[r] \\k[L2] \\k[R2] \\k[start]")).is_equal(
		"{key:button_l} {key:button_r} {key:button_l2} {key:button_r2} {key:ui_menu}"
	)
	assert_dict(_messages.counts).is_empty()


func test_an_actor_s_name_is_its_name_in_the_project() -> void:
	var actors := [
		null,
		{"class": "RPG::Actor", "id": 1, "name": "Red"},
		{"class": "RPG::Actor", "id": 2, "name": "Blue[1]"},
		{"class": "RPG::Actor", "id": 3, "name": ""},
		{"class": "RPG::Actor", "id": 5, "name": "Green"},
	]
	var file := FileAccess.open(_sandbox.root + "Data/Actors.rxdata", FileAccess.WRITE)
	file.store_buffer(MarshalWriter.bytes_of(actors))
	file.close()
	assert_str(_converted("\\N[1], \\n[2], \\N[3], \\N[9], \\N[5]")).is_equal(
		"{player}, Blue[lb]1], , , {value:studio_actor_5_name,Green}"
	)
	assert_dict(_messages.counts).is_equal({"message: an actor's name": 2})


func test_the_reference_s_picture_caches_are_their_folders() -> void:
	var shown := _converted(
		(
			"\\img[a,autotile]\\img[b,tileset]\\img[c,foot_print]\\img[d,b_icon]"
			+ "\\img[e,poke_front]\\img[f,poke_back]"
		)
	)
	assert_str(shown).is_equal(
		(
			"[picture=autotiles/a][picture=tilesets/b][picture=pokedex/footprints/c]"
			+ "[picture=pokedex/pokeicon/d][picture=pokedex/pokefront/e]"
			+ "[picture=pokedex/pokeback/f]"
		)
	)
	assert_dict(_messages.counts).is_empty()


func test_big_text_is_its_font_1_s_size_to_the_end_around_the_colour_and_styles() -> void:
	_sandbox.write(
		"Data/configs/texts_config.json",
		'{"fonts": {"ttfFiles": [{"id": 0, "size": 13}, {"id": 1, "size": 26}]}}'
	)
	_sandbox.write(
		"Data/Text/Dialogs/4.csv",
		'en\n":[align=center]:\\^AAAAH!!!"\n"\\c[2]Hi \\s[b]so\\^big\\^ \\s[r]end"\n'
	)
	var said: Array[String] = []
	for at in 2:
		said.append(_messages.translations[_messages.text_of("4, %d" % at)]["en"])
	assert_str(said[0]).ends_with("[font_size=26]AAAAH!!![/font_size]")
	assert_str(said[1]).is_equal(
		(
			"[color=#ff0000]Hi [b]so[/b][/color][font_size=26][color=#ff0000][b]big [/b]end"
			+ "[/color][/font_size]"
		)
	)
	assert_dict(_messages.counts).is_empty()


func test_studio_s_speed_is_its_letters_a_second_none_the_player_s_again() -> void:
	_sandbox.write(
		"Data/Text/Dialogs/4.csv", 'en\n"So, \\spd[1]slowly\\spd[3] fast\\spd[0] mine."\n'
	)
	var key := _messages.text_of("4, 0")
	assert_str(_messages.translations[key]["en"]).is_equal(
		"So, [speed=60/s]slowly[speed=180/s] fast[speed] mine."
	)
	assert_dict(_messages.counts).is_empty()


func test_some_maps_imported_keep_the_other_maps_words_all_imported_write_anew() -> void:
	var path := _sandbox.root + "maps/dialogs.csv"
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var old := FileAccess.open(path, FileAccess.WRITE)
	old.store_csv_line(PackedStringArray(["keys", "en", "fr"]))
	old.store_csv_line(PackedStringArray(["dialogs.9.1", "Elsewhere", "Ailleurs"]))
	old.store_csv_line(PackedStringArray(["dialogs.3.0", "Stale", "Vieux"]))
	old.close()
	_messages.text_of("3, 0")
	assert_bool(_messages.write_translations(path, true)).is_true()
	var rows := _rows(path)
	(
		assert_array(rows.map(func(row: Array) -> String: return row[0]))
		. is_equal(["dialogs.3.0", "dialogs.9.1"])
	)
	# The words written now win; the other map's stay, in every language.
	assert_str(rows[0][1]).is_not_equal("Stale")
	assert_array(rows[1]).is_equal(["dialogs.9.1", "Elsewhere", "Ailleurs"])
	assert_bool(_messages.write_translations(path)).is_true()
	(
		assert_array(_rows(path).map(func(row: Array) -> String: return row[0]))
		. is_equal(["dialogs.3.0"])
	)


func _rows(path: String) -> Array:
	var file := FileAccess.open(path, FileAccess.READ)
	file.get_csv_line()
	var rows := []
	while file.get_position() < file.get_length():
		rows.append(Array(file.get_csv_line()))
	return rows


func test_the_translation_file_holds_every_key_and_takes_the_words_as_written() -> void:
	_messages.text_of("3, 0")
	_messages.text_of(":[name=X]:\\t[11, 0]")
	_messages.text_of("\\t[11, 1]")
	var path := _sandbox.root + "maps/dialogs.csv"
	assert_bool(_messages.write_translations(path)).is_true()
	var file := FileAccess.open(path, FileAccess.READ)
	assert_array(Array(file.get_csv_line())).is_equal(["keys", "en", "fr"])
	var rows: Array[PackedStringArray] = []
	while file.get_position() < file.get_length():
		rows.append(file.get_csv_line())
	# Every key once, in order, and nothing else: the inline name makes none.
	(
		assert_array(rows.map(func(row: PackedStringArray) -> String: return row[0]))
		. is_equal(["dialogs.3.0", "dialogs.100011.1"])
	)
	assert_array(Array(rows[0]).slice(0, 2)).is_equal(
		["dialogs.3.0", "[speaker=Ann][speaker_color=#ff0000]Hi [color=#ff0000]there[/color]."]
	)
	assert_array(Array(rows[1])).is_equal(
		["dialogs.100011.1", "[color=#ff0000]No[/color]", "[color=#ff0000]Non[/color]"]
	)
	var settings := ConfigFile.new()
	settings.load(path + ".import")
	(
		assert_array(
			[
				settings.get_value("params", "unescape_translations"),
				settings.get_value("params", "unescape_keys"),
				settings.get_value("remap", "importer")
			]
		)
		. is_equal([false, false, "csv_translation"])
	)


func test_messages_choices_numbers_and_text_options_are_the_engine_s_commands() -> void:
	var events := StudioEvents.new(_sandbox.root + "Data")
	events.gather_text_variables([[Events.command(355, ['set_variable("[POKE]", name)'])]])
	assert_array(events.messages.text_variables).is_equal(["[POKE]"])
	var built := (
		events
		. build_commands(
			[
				Events.command(101, ["Hello [POKE],"]),
				Events.command(401, ["there."]),
				Events.command(102, [["\\t[11, 0]", "Maybe"], 5]),
				Events.command(402, [1, "Maybe"]),
				Events.command(403, []),
				Events.command(103, [7, 3]),
				Events.command(104, [0, 1]),
				Events.command(131, ["m_22"]),
				Events.command(131, [""]),
			]
		)
	)
	assert_str((built[0] as WgEventSay).text).is_equal("Hello {poke},\nthere.")
	var asked := built[1] as WgEventChoices
	assert_array([asked.choices, asked.cancel]).is_equal([["dialogs.100011.0", "Maybe"], 5])
	assert_int((built[2] as WgEventWhen).choice).is_equal(1)
	assert_object(built[3]).is_instanceof(WgEventWhenCancel)
	var number := built[4] as WgEventInputNumber
	assert_array([number.variable, number.digits]).is_equal([7, 3])
	var options := built[5] as WgEventTextOptions
	assert_array([options.place, options.frame]).is_equal([WgEventTextOptions.Place.TOP, false])
	# Change Windowskin: the frame until changed, empty the player's.
	assert_str((built[6] as WgEventMessageStyle).style).is_equal("m_22")
	assert_str((built[7] as WgEventMessageStyle).style).is_empty()


func test_the_item_messages_are_keys_the_count_kept_and_the_palette_read() -> void:
	var rows := PackedStringArray(["en,fr"])
	for at in 8:
		rows.append(
			(
				(
					'"[VAR TRNAME(0000)] got [VAR 1402(0001)][VAR '
					+ 'BD00(0007,0000,0000)][VAR ITEM2(0001)][VAR BD01] %d!","[VAR '
					+ 'TRNAME(0000)] a [VAR 1402(0001)][VAR ITEM2(0001)] %d !"'
				)
				% [at, at]
			)
		)
	_sandbox.write("Data/Text/Dialogs/100041.csv", "\n".join(rows) + "\n")
	_messages.item_keys()
	assert_array(_messages.translations.keys()).is_equal(
		[
			"dialogs.100041.0",
			"dialogs.100041.1",
			"dialogs.100041.3",
			"dialogs.100041.4",
			"dialogs.100041.6",
			"dialogs.100041.7"
		]
	)
	assert_dict(_messages.translations["dialogs.100041.4"]).is_equal(
		{
			"en": "{trname_0} got {count_1}{bd00_7}{item2_1}{bd01} 4!",
			"fr": "{trname_0} a {count_1}{item2_1} 4 !"
		}
	)
	# Elsewhere a code of digits shows nothing, its argument too.
	assert_str(_converted("[VAR 1402(0001)][VAR ITEM2(0001)][VAR 1900]")).is_equal("{item2_1}")
	assert_array(_messages.palette()).is_equal(["#000000", "#000000", "#ff0000", "#000000"])
	assert_array(StudioMessages.new(_sandbox.root + "Elsewhere/Data").palette()).is_empty()
