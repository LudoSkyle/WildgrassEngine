# Studio layer

This page states what the engine does with a Pokémon Studio project today:
the layer as an import module, the configs and words it gives the engine,
Studio's texts and the codes of its messages, the script words that dress
the box, items, moves and natures read as the engine's, the data it writes
into a game, and the words of Studio's scripts that no other page states;
and why where it chose. How to use it: the wiki's
[Studio: import a project](../wiki/Studio-Import-a-project.md),
[Studio: what runs](../wiki/Studio-What-runs.md) and
[Studio: write scripts by hand](../wiki/Studio-Write-scripts-by-hand.md).
Studio's maps are on the Studio maps' page; its sounds are on the sound's
page, its day and night on the time's, its species, party words and zones
on the Pokémon's, its trainers' words on the trainers', its events'
commands and most of its script words on the events' page.

## The layer as a module

### STU-001 A Studio project is recognised by its `project.studio` file unless the setting says otherwise

- **Given** a project with no `project.studio`, **when** it is asked
  about, **then** it is not Studio's; **given** the file, **then** it is;
  **given** the file and the setting `off`, **then** it is not; **given**
  no file and the setting `on`, **then** it is.

Tests: `tests/studio/layer_test.gd::test_a_studio_project_is_recognised_by_its_file_unless_the_setting_says_otherwise`

### STU-002 The engine finds the layer as an import module, with its folders' kinds

The layer is `addons/wildgrass/studio/`; the paths know its folders'
kinds, `data` (`res://Data/`) and `studio` (`res://`).

- **Given** the engine, **when** it lists its modules' folders, **then**
  the layer's folder is among them, and the paths know `data` and
  `studio`.

Tests: `tests/studio/module_test.gd::test_the_engine_finds_the_layer_with_its_folders`

### STU-003 A Studio project is read through the layer from the start; any other project never meets it

- **Given** a project with `project.studio` and a window scale of 4 in
  Studio's display config, **when** the engine starts, **then** the layer
  is installed and the display was set once, at scale 4.
- **Given** a project with no `project.studio`, **then** the layer is not
  installed, and the bag's label is the engine's own "Bag".

Tests: `tests/studio/module_test.gd::test_a_studio_project_is_read_through_the_layer_from_the_start`,
`tests/studio/module_test.gd::test_another_project_leaves_the_layer_uninstalled`,
`tests/studio/layer_test.gd::test_a_godot_project_never_meets_the_layer`

### STU-004 The layer is installed once only

- **Given** a project with a save key, **when** the layer is installed
  twice and the save config read, **then** it is installed and the save
  key's warning was reported once.

Tests: `tests/studio/layer_test.gd::test_installed_once_only`

### STU-005 The layer's public classes are all in its own folder

Its classes are those the test lists, from `WgStudioBagScreen` to
`WgStudioWorldMapScreen`, and no other global class has its file there.

- **Given** the project's global classes, **when** those whose file is in
  the layer's folder are listed, **then** they are exactly the test's list.

Tests: `tests/studio/module_test.gd::test_the_layer_declares_exactly_its_public_classes_in_its_folder`

Why: Studio is a module added to the engine, and deleting its folder
must leave an engine that works. Chosen by Ludovic, 2026-12-08.

### STU-093 No engine file outside the layer names it or one of its classes

So deleting `addons/wildgrass/studio/` leaves an engine that runs: no
script, scene or resource of the engine loads a path of the layer's or
names a class of it, comments aside.

- **Given** every `.gd`, `.tscn` and `.tres` under `addons/wildgrass/`
  outside the layer, **when** their lines are read, **then** none names
  `addons/wildgrass/studio` or one of the layer's classes (STU-005).

Tests: `tests/studio/module_test.gd::test_no_engine_file_outside_the_layer_names_it_or_one_of_its_classes`

Why: Chosen by Ludovic, 2026-12-08 (STU-005).

### STU-006 Nothing in the layer is called by name but the places kept, each with its reason

- **Given** the layer's scripts, **when** their calls and properties by
  name are listed, **then** each is one of the kept places, and each kept
  place is still there.

Tests: `tests/studio/by_name_test.gd::test_nothing_in_the_layer_is_called_by_name_but_the_kept_places`,
`tests/studio/by_name_test.gd::test_every_kept_place_is_still_in_the_layer`

### STU-007 The layer writes text keys only, each with its English and its line in the keys' list

- **Given** the keys the layer's scripts write, **when** they are checked,
  **then** each has English in the engine's or the layer's words and is in
  the list of keys, and no key of the layer's words has engine words too.

Tests: `tests/studio/words_test.gd::test_every_key_the_layer_writes_has_its_english_and_its_line_in_the_list`

## Configs

### STU-008 The project's own config wins over Studio's field by field

- **Given** Studio's save config with 3 slots and the project's
  `config/save.json` with 1, **when** the save config is read, **then** it
  has 1 slot and Studio's file name.

Tests: `tests/studio/layer_test.gd::test_the_project_s_own_config_wins_field_by_field`

### STU-250 Studio's vsync, mouse and pointer picture are the display config's

Its graphic config's `isVsyncEnabled` is `vsync`; its devices config's
`isMouseDisabled` is `pointer_off`, its `mouseSkin` the windowskin of that
name (`graphics/windowskins/<name>.png`) as `pointer` when it is there.
Its `isSmoothTexture` and its display config's `isPlayerAlwaysCentered`
are not read: the reference reads neither as the game runs. The data
import adds the three to the game's `display.json`, its own fields kept,
the picture copied into the game's graphics: an imported game runs
without the layer.

- **Given** vsync off, the mouse off and the skin `mouse` with its
  picture, **when** the display config is read, **then** it has vsync
  off, the mouse off and that picture.
- **Given** a skin with no picture, or none named (empty, null, a
  number), **when** it is read, **then** no pointer picture.
- **Given** a game's `display.json` with its window scale and vsync,
  **when** the data is imported, **then** it gets the mouse and the
  picture, copied, its own fields kept; imported again, nothing is
  written; a skin Studio has not, **then** no picture.

Tests: `tests/studio/devices_test.gd::test_studio_s_vsync_mouse_and_pointer_picture_are_the_display_config_s`,
`tests/studio/devices_test.gd::test_a_pointer_picture_studio_does_not_have_leaves_the_system_s`,
`tests/studio/devices_test.gd::test_no_pointer_named_leaves_the_system_s`,
`tests/studio/devices_test.gd::test_the_import_adds_them_to_the_game_s_display_config_the_picture_copied`

### STU-009 A save key is reported, as a broken config is

Games are written as JSON, not encrypted.

- **Given** a save key and a display config that is no JSON object, **when**
  the configs are read, **then** the report says
  "WARN save_config.json: saveKey is for Studio's binary saves; games are
  written as JSON, not encrypted" and
  "ERROR display_config.json: not a JSON object".

Tests: `tests/studio/layer_test.gd::test_a_save_key_is_logged_and_a_broken_config_too`

### STU-010 Studio's title config becomes the engine's, the project's own fields winning

Its splashes, its language choice, its controls' delay, the game's title
as its name with no prompt, and `title.png` as its logo.

- **Given** two extra splashes, the language choice on, a delay of 0.5,
  the game title "Mirage" and the project's own delay of 1.0, **when** the
  title config is read, **then** it has the two splashes, the language
  choice, a delay of 1.0, the name "Mirage", no prompt and the logo.

Tests: `tests/studio/layer_test.gd::test_studio_s_title_becomes_the_engine_s_the_project_s_own_winning`

### STU-265 Studio's introduction map and music length are the title's `intro_map` and `restart_seconds`

`introMovieMapId` names the Studio map of that number (its file's name,
the map's id in the game); a number no map has, or 0, gives none.
`bgmDuration`, in samples of the title's music, becomes seconds at its
file's rate (an OGG's or WAV's own), 44 100 a second when the file says
none. A music named without its folder (the credits' `bgm`) is in
Studio's `audio/bgm`.

- **Given** the introduction map 2 (the file `intro.json`), a duration of
  88 200 and a music not there, **when** the title config is read,
  **then** its `intro_map` is "intro" and its `restart_seconds` 2.
- **Given** a WAV at 22 050 a second, **then** its rate is 22 050; a
  file that is not there, 44 100.
- **Given** the credits' music "ending.ogg", **then** it is
  `audio/bgm/ending.ogg`.

Why: the reference looks for a music named without its folder at the
project's root, where Studio never puts it, and its credits stay silent;
the engine finds it where Studio lists it.

Tests: `tests/studio/layer_test.gd::test_studio_s_title_becomes_the_engine_s_the_project_s_own_winning`,
`tests/studio/title_import_test.gd::test_a_music_s_rate_is_its_file_s_else_44100`,
`tests/studio/title_import_test.gd::test_the_credits_music_named_without_its_folder_is_in_studio_s_bgm`,
`tests/studio/title_import_test.gd::test_a_studio_project_s_intro_map_is_its_map_of_that_number_none_if_it_has_none`

### STU-266 The data importer writes Studio's title and credits into the game, with their pictures and musics

`import_data.gd` merges the title config of STU-010 and STU-265 into the
game's `config/title.json` (the start the map importer writes there is
kept, Studio's fields win) and writes the credits config as
`config/credits.json`. The title's images (`graphics/titles/`: its
splashes, `background`, `title`) are copied into the game's graphics
folder, its music and the credits' into its music folder, named there
by its file, its extension its bytes' format. A splash or music missing is said, the rest
written; a game's `title.json` that is not a JSON object is kept and
said. The reference's own splash and its two buttons are not imported:
the title stays the engine's.

- **Given** a Studio project with a splash missing, **when** the data is
  imported, **then** the game's title config has the start it had,
  Studio's other splash, pictures, music, `restart_seconds` and
  `intro_map`, its credits config Studio's credits, the files copied, and
  the missing splash said.
- **Given** a project with no title, credits or music, **then** a title
  config with no prompt, empty credits, and the missing music said.

Why: a game made of a Studio project is not a Studio project when it
runs: it gets the title and the credits as it gets everything else, in its
own files, written once.

Tests: `tests/studio/title_import_test.gd::test_the_import_writes_studio_s_title_and_credits_into_the_game_its_start_kept`,
`tests/studio/title_import_test.gd::test_a_project_without_them_writes_empty_configs_its_missing_music_said`,
`tests/studio/title_import_test.gd::test_a_broken_title_config_of_the_game_is_kept_and_said`

### STU-011 Studio's highest level and effort limits are the Pokémon config's

- **Given** a highest level of 100 and effort limits of 100 a stat and 300
  in all, **when** the Pokémon config is read, **then** it has them;
  **given** a highest level of 120, **then** it has 120.

Tests: `tests/studio/layer_test.gd::test_studio_s_effort_limits_are_the_pokemon_config_s`,
`tests/studio/moves_abilities_natures_test.gd::test_the_max_level_is_studio_s`

### STU-012 Studio's berry trees' sheets are its characters' pictures

- **Given** a Studio project, **when** the berries config is read, **then**
  the planted sheet is `graphics/characters/z_bp.png` and a berry's is
  `z_b{number}.png`.

Tests: `tests/studio/layer_test.gd::test_studio_s_berry_trees_sheets_are_its_characters`

## Keys

### STU-013 Studio's keys are added to the engine's buttons, Godot's own kept once

C and the keypad's Enter accept; X, Backspace, Escape and left Shift
cancel; V, the menu key and the keypad's 3 are `ui_focus_next`; Tab, B,
the keypad's 1 and right Shift are `ui_focus_prev`; WASD and the keypad's
arrows move; the `menu` action is Studio's X (V, the menu key, the
keypad's 3) and Escape. C is placed by its physical place.

- **Given** accept with Enter and Space, **when** Studio's keys are added,
  **then** accept is Enter, Space, C by its place and the keypad's Enter;
  cancel is X, Backspace, Escape and left Shift.

Tests: `tests/studio/keys_test.gd::test_each_button_gets_studio_s_keys_by_their_place_godot_s_kept_once`

Why: in the reference Escape cancels and does not open the menu; Pokémon
Mirage, the Studio project the layer is made for, opens it with Escape
too.

### STU-091 Each of Studio's buttons gets the reference's joypad button, Godot's own kept once

The engine's buttons (CTL-001), which every game gets: A is the pad's A,
B its B, X its X (`ui_focus_next` and `menu`, START `menu` too), Y its Y;
the directions are the pad's directions and the left stick pushed that
way, as the reference reads them. The buttons only scripts read get the
reference's too, with Studio's keys alone: L3 and R3 the sticks pressed,
START, SELECT the pad's back; HOME none. A button or a stick side already there
is not added again.

- **Given** up with the pad's up and the stick pushed up at 0.8, **when**
  Studio's keys are added, **then** accept, cancel, `ui_focus_next`,
  `ui_focus_prev` and `menu` get A, B, X, Y, and X and START; up keeps its two and
  gets nothing more; down, left and right get the pad's direction and the
  stick that way.
- **Given** `button_l3`, `button_r3`, `button_start`, `button_select`
  (with the pad's back already) and `button_home`, **then** each has its
  one button, HOME none.
- **Given** the stick pushed up, **then** the stick pushed down is not
  already there, nor is A among the keys or beside B.

Tests: `tests/studio/keys_test.gd::test_each_button_gets_the_reference_s_joypad_button_and_the_stick_godot_s_kept_once`

Why: the reference plays with a joypad as well as the keyboard (its A is
joystick button 0, B 1, X 2, Y 3); Godot's `ui_accept` has no joypad
button.

### STU-014 A key already there is the same key on the same side, alone

- **Given** physical C, **when** asked whether C by place or by code is
  already there, **then** yes; **given** left Shift against right Shift,
  or C against Ctrl+C, **then** no.

Tests: `tests/studio/keys_test.gd::test_a_key_already_there_is_one_on_the_same_side_alone`

### STU-015 Studio's keys are added to Godot's input map once and taken back as they were

Uninstalling takes back what the layer gave Godot and the story: its
translations, the script context it named, its keys and the gender
switch it held. The configs, data sources and hooks it gave the services
stay until the services are built again: the movement config still
names `menu`.

- **Given** the input map, **when** Studio's keys are added, **then** the
  `menu` action exists with V, the menu key, the keypad's 3 and Escape,
  and C and the pad's A accept; added again,
  nothing more; taken back, `menu` is gone and accept is as it was, A no longer in it.
- **Given** a Studio project, **then** the movement's menu, run, shortcut
  and interact actions are `menu`, `ui_cancel`, `ui_focus_prev` and
  `ui_accept`; after the layer is uninstalled, `menu` is gone and V no
  longer is `ui_focus_next`, while the movement's menu is still `menu`.

Tests: `tests/studio/keys_test.gd::test_added_to_godot_s_input_map_then_taken_back_as_it_was`,
`tests/studio/layer_test.gd::test_studio_s_keys_and_its_map_s_menu_and_run_then_taken_back`

### STU-016 Studio's keys are written into a project's input settings once, its dead zones kept

- **Given** a project whose accept already has every key and whose cancel
  has a dead zone of 0.5, **when** the settings are made, **then** accept
  is not written, cancel keeps 0.5 with Studio's keys after its own, and
  `menu` has 0.2; merged in, the next settings are empty.

Tests: `tests/studio/keys_test.gd::test_written_into_a_project_s_input_settings_its_dead_zones_kept_once`

## Studio's words in the engine's labels

### STU-017 The engine's labels say Studio's words until the layer is uninstalled

A label in another language reads Studio's texts in that language; a
language Studio names another way is mapped in `config/studio.json`; a
key Studio has no line for reads as its key. A game's own text for a key,
given to Godot before the layer (as a project's translations are), wins
in the languages it gives.

- **Given** the bag's line "BAG/Sac/バッグ", **when** the menu's bag is
  labelled in English, French and Japanese, **then** it says "BAG", "Sac",
  "バッグ"; uninstalled, it says its key.
- **Given** English, **when** Bulbasaur's text is labelled in French,
  **then** it says "Bulbizarre".
- **Given** the game's English "Satchel" for the menu's bag, **when** it
  is labelled, **then** "Satchel" in English, the Pokédex Studio's
  "POKÉDEX", and in French Studio's "Sac".

Tests: `tests/studio/layer_test.gd::test_the_engine_s_labels_say_studio_s_words_until_uninstalled`,
`tests/studio/layer_test.gd::test_a_label_in_another_language_reads_studio_s_texts_in_it`,
`tests/studio/game_words_test.gd::test_a_game_s_own_text_for_a_key_wins_over_studio_s_line_in_its_language`

### STU-018 A Studio text is given in a language when its cell there is not empty

- **Given** "Egg,Œuf" and "Bulbasaur," **when** asked, **then** line 0 is
  given in French, line 1 is not, line 1 is in English, and a line past the
  file is not.

Tests: `tests/studio/layer_test.gd::test_a_studio_text_is_given_in_a_language_when_its_cell_is_not_empty`

### STU-019 The title's, the save files' and the naming screen's words are Studio's

Ruby's `%<name>s` is filled as the engine's placeholder.

- **Given** Studio's French, **when** the title and save files are
  labelled, **then** they say "JOUER", "APPUYEZ SUR START", "Quitter",
  "Nouvelle partie", "Continuer", "Effacer"; the naming screen says
  "Utilisez le clavier" and, for Max, "Comment renommer Max ?".

Tests: `tests/studio/layer_test.gd::test_the_title_s_words_are_studio_s`,
`tests/studio/layer_test.gd::test_the_naming_screen_s_words_are_studio_s_its_name_in_the_engine_s_way`

### STU-020 The bag's pockets come in Studio's order with Studio's names

- **Given** Studio's French pockets and "Favoris", **when** the bag's
  pockets are labelled, **then** they are "Objets", "Poké Balls", "Soins",
  "CT", "Objets rares", "Baies", "Favoris"; the key items are revealed and
  the favourites registered.

Tests: `tests/studio/layer_test.gd::test_studio_s_pockets_come_in_studio_s_order_with_its_names`,
`tests/studio/data_import_test.gd::test_the_bag_s_config_as_studio_s_bag_unless_the_game_has_its_own`

### STU-021 Running without the key says Studio's words

- **Given** Studio's French options, **when** the auto run option is
  labelled, **then** it says "Course Auto", "Courir sans la touche.",
  "Avec", "Sans".

Tests: `tests/studio/layer_test.gd::test_running_without_the_key_says_studio_s_words`

### STU-022 The party screen's and the summary's lines say Studio's codes as the engine's placeholders

A Studio code the engine does not take is dropped; the party config
takes Studio's chosen variable 43 and its four holding pockets.

- **Given** Pichu and a Potion, **when** the party's lines are labelled,
  **then** English says "Received the Potion from Pichu.", French
  "Pichu vous a remis Potion !" and "Pichu sélectionné.".
- **Given** a Lonely Pokémon met on 14/11/2023 on Route 1 at level 5,
  **then** English says "This Pokémon is pretty Lonely by nature." and
  "On 11/14/2023, Route 1! Lv. 5."; French "Solo de nature." and
  "Rencontré au N. 5 le 14/11/2023." then, on its own line,
  "Provenance : Route 1".

Tests: `tests/studio/layer_test.gd::test_the_party_screen_s_lines_say_studio_s_codes_as_the_engine_s_placeholders`,
`tests/studio/layer_test.gd::test_the_summary_s_nature_and_memo_lines_say_their_words_as_studio_s`

### STU-023 The Pokédex's words are Studio's, its weight and height taking the number Studio writes with printf

`%.2f` and `%d` are given the number already written in the language. A
weight line not ending in "kg", any case, is in pounds; a height line not
ending in "m" gives its first number the feet and its second the inches,
as the reference tells them (a full stop after the unit makes it
imperial there too).

- **Given** "Weight: %.2f kg" and "Taille : %d m", **when** 6.90 and 0,70
  are given, **then** "Weight: 6.90 kg", "Poids : 6,90 kg" and
  "Taille : 0,70 m".
- **Given** "Weight: %.2f lbs." and `Height: %d'%02d"`, **then** "Weight:
  15.22 lbs." and `Height: 2'03"`; "Poids : %.2f KG" and "Taille : %.2f M"
  stay in kilograms and metres.
- **Given** Studio's Pokédex lines, **then** its buttons, seen and caught
  are lines 6 to 21 of file 9000, and its number says "No. 007".

Tests: `tests/studio/pokedex_words_test.gd::test_the_pokedex_weight_and_height_take_the_number_studio_writes_with_printf`,
`tests/studio/pokedex_words_test.gd::test_a_weight_or_height_line_not_ending_in_its_unit_is_imperial_as_the_reference_tells`,
`tests/studio/layer_test.gd::test_the_pokedex_s_look_says_studio_s_words`

### STU-024 The money beside the box says Studio's words, each language its own

- **Given** "Money/Argent" and the amount line, **when** 300 is shown,
  **then** English says "Money" and "$300", French "Argent" and "300 $".

Tests: `tests/studio/layer_test.gd::test_the_money_beside_the_box_says_studio_s_words_each_language_its_own`

### STU-025 A word's `[WAIT n]` pauses n sixtieths of a second; a branch on a value not given keeps its forms

- **Given** a line with `[WAIT 20]`, `[WAIT 30]` and a plural branch on
  value 3, **when** it is labelled, **then** it pauses 0.333 s and 0.5 s,
  and "Points" stays as written.

Tests: `tests/studio/layer_test.gd::test_a_word_s_pauses_wait_as_studio_s_a_branch_it_does_not_name_keeps_its_forms`

### STU-026 A held item's battle words agree with the item, its wild line too

The item's article and the verb its line says follow its gender and its
number (STU-106).

- **Given** Studio's French lines with a plural branch, **when** a White
  Herb (`f'`) is named, **then** "L’Herbe Blanche de Pichu le fait revenir
  à la normale."; Leftovers (`mp`), "Les Restes de Pichu le font revenir à
  la normale."; for a wild Pichu's Quick Claw (`f`), "La Vive Griffe du
  Pichu sauvage lui permet d’agir en premier !"; a Silk Scarf with no
  gender, "Mouchoir Soie du Pichu sauvage lui permet d’agir en premier !";
  a Sitrus Berry (`f`) restoring Pichu, "La Baie Sitrus de Pichu restaure
  son énergie !", Leftovers, "Les Restes de Pichu restaurent son
  énergie !".
- **Given** Studio's Leppa Berry line (19:917), **when** a Leppa Berry
  (`f`) restores Pichu's Rugissement, **then** "La Baie Mepo de Pichu
  restaure les PP de sa capacité Rugissement !"; Leftovers, "Les Restes
  de Pichu restaurent les PP de sa capacité Rugissement !"; the wild line
  in English names the move.

Tests: `tests/studio/held_item_words_test.gd::test_a_held_item_s_words_agree_with_the_item_its_wild_line_too`,
`tests/studio/held_item_words_test.gd::test_leppa_berry_s_words_agree_with_the_item_and_name_the_move`

### STU-105 A Mega Evolution's words are Studio's, the stone and the tool with their articles

19:1165 to 1170 and 1247 to 1249, their `.wild` and `.foe` lines; the
wild line's item is the trainer's. The stone and the trainer's tool take
their articles (STU-106).

- **Given** Studio's lines, **when** Razor's Scizorite reacts to Red's
  Bracelet, **then** "Razor’s Scizorite is reacting to Red’s Bracelet!",
  the wild line "The wild Razor is reacting to Red’s Bracelet!", in
  French "La Scizorite de Razor réagit au Bracelet de Red !"; to Marie's
  Mega Glasses (`fp`), "… réagit aux Méga-Lunettes de Marie !".

Tests: `tests/studio/held_item_words_test.gd::test_a_mega_evolution_s_words_are_studio_s_the_stone_and_the_tool_with_their_articles`

### STU-106 In a Studio project, the French article codes before a name are said as its gender asks

In an engine word's Studio line, Studio's code 1400 to 1408 before a
value becomes `{article:<form>:<value>}` (TXT-021), 1400 and 1401 the
definite article (`definite`, `definite_capital`: le, la, l’, les), 1402
and 1403 the indefinite (`indefinite`, `indefinite_capital`: un, une,
des), 1404 and 1405 "à" with it (`to_definite`, `to_definite_capital`:
au, à la, à l’, aux), 1406 and 1407 "de" with it (`of_definite`,
`of_definite_capital`: du, de la, de l’, des). The even ones are written
inside a sentence, the odd ones open it. 1408 is "de" alone (`of`: de,
d’), said whatever the name's gender: before a nickname too, its target's
as its own. The words are the game's
`wg.article.<form>.…` keys. A plural branch on an item in a line said
for one follows the item's number. The game's own dialogs still say no
article.

The battle screen, the party and box screens and an item used from the
bag give their names' genders (`texts.named`); a game gives an item's
gender as `item.<id>.gender` in each language that has one.

- **Given** a line with each code 1400 to 1408 before an item, **when**
  it is said of the Scizorite (`f`), **then** "la Scizorite|La
  Scizorite|une Scizorite|Une Scizorite|à la Scizorite|À la Scizorite|de
  la Scizorite|De la Scizorite|de Scizorite"; of the Bracelet (`m`), "le
  Bracelet|…|au Bracelet|…|du Bracelet|…"; of the Elixir (`m`), "l’Élixir|…|à
  l’Élixir|…"; of the Mega Glasses (`fp`), "les Méga-Lunettes|…|aux
  Méga-Lunettes|…|des Méga-Lunettes|…"; of a Silk Scarf with no gender, no
  article, as the reference, but "de Mouchoir Soie"; code 1401 before a Pokémon's nickname, which
  has no gender, says nothing.

- **Given** "L’Attaque", code 1408, a Pokémon's name, "est renforcée !",
  **when** said of Pichu, Évoli, Hélédelle (`m'`) and Yanma (`m*`),
  **then** "de Pichu", "d’Évoli", "d’Hélédelle" and "de Yanma"; code
  1408 before the target's name (`PKNICK(0001)`), "Évoli corrode Orbe de
  Pichu !"; the game giving no words for `of`, "L’Attaque Pichu est
  renforcée !".

Tests: `tests/studio/held_item_words_test.gd::test_studio_s_article_codes_are_said_as_the_name_s_gender_asks`,
`tests/studio/later_words_test.gd::test_french_says_de_before_a_name_elided_before_a_vowel_the_target_s_too`

Why: Better than the reference: it erases these codes, and its French
lines lose their articles ("Cizayoxite de Razor réagit Méga-Bracelet de Red !").
Chosen by Ludovic, 2026-12-14. The reference keeps no gender; the game
gives it in its words.

## Studio's texts

### STU-027 A Studio text line is read in the current language, a regional locale in its language

A language Studio writes under another column is mapped in
`config/studio.json`.

- **Given** "Egg/Œuf/タマゴ", **when** line 0 is read in `fr_FR`, **then**
  "Œuf"; with Japanese mapped to the `kana` column, "タマゴ".

Tests: `tests/studio/texts_test.gd::test_a_line_is_read_in_the_current_language`,
`tests/studio/texts_test.gd::test_a_regional_locale_reads_its_language_and_a_mapped_one_its_column`

### STU-028 An empty cell falls back to the fallback language, then the first column; Studio's untranslated mark counts as empty

`\nl` in a cell is a new line; `[~ n]` is a cell Studio left
untranslated.

- **Given** an empty French cell, **when** it is read, **then** the
  English one; **given** an empty English one too, **then** the first
  column's.
- **Given** Italian `[~ 1]` and French "Les étages", **when** read in
  Italian, **then** "Les étages"; **given** `[~ 2]` everywhere, **then**
  nothing.

Tests: `tests/studio/texts_test.gd::test_an_empty_cell_falls_back_to_the_fallback_locale_then_the_first_column`,
`tests/studio/texts_test.gd::test_a_cell_studio_left_untranslated_falls_back_as_an_empty_one`

### STU-425 The `\r` Studio's lines keep after a word is not said

Studio's lines of the later games write it in full where those games break
theirs ("the Defense\r of\r all"). It goes, with a space before it, only
before a space or at the cell's end: the words stay apart, one space
between them. The engine breaks its lines itself.

- **Given** the Sword of Ruin's English line, **when** said of Pichu,
  **then** "Pichu weakened the Defense of all surrounding Pokémon!".
- **Given** "All\r of\r it \r here\nlor there\r", **when** the line is
  read, **then** "All of it here", a new line, "or there"; "\red \rx"
  stays as written.

Tests: `tests/studio/later_words_test.gd::test_the_return_marks_studio_s_lines_keep_are_not_said_the_spaces_single`

### STU-426 A line says its values whichever code its language writes them with

Studio writes one value with another code from one language to the next: an
item is `ITEM2`, `0109` or, in German, `0110`; a type `TYPE` or `0103`.
Each key names every code its lines use.

- **Given** the lines of a foe's item turned on it (Poltergeist), a type
  that follows the terrain (Mimicry), a blow that charges, a commander
  swallowed, an item used to flee and a powder that explodes, in English,
  French and German, **when** each is said, **then** no value is lost:
  "Pichu is about to be attacked by its Orb!", "The wild Pichu’s type
  changed to Fire!", "Being hit by Ember charged Pichu with power!",
  "Pichu was swallowed by Dondozo and became Dondozo’s commander!", "Du
  setzt Orb ein.", "Ember explodiert!".

Tests: `tests/studio/later_words_test.gd::test_no_value_of_a_line_is_lost_whichever_code_says_it`

### STU-450 A kanji of Studio's lines is said by its reading

Studio's Japanese lines of the later games write a kanji with its reading,
`{相手|あいて}`; the others are in kana alone. A reading is kana: anything
else between braces stays as written.

- **Given** `{相手|あいて}の　[VAR PKNICK(0000)]は ダメージを　{受|う}けた！`,
  **when** it is read, or imported with an event, **then**
  "あいての　Pichuは ダメージを　うけた！".
- **Given** `{a|b}`, `{ガ|が|ぎ}` and `{flag:switch_1?え|お}`, **when** each
  is read, **then** it stays as written.

Tests: `tests/studio/line_words_test.gd::test_a_kanji_is_said_by_its_reading_in_a_text_and_in_an_event`,
`tests/studio/line_words_test.gd::test_only_a_kana_reading_is_said_other_braces_stay`

Why: the reference has no rule for them and shows them as written. The
reading matches the kana of Studio's other Japanese lines. Chosen
2026-12-24.

### STU-451 A code that says nothing leaves one space, not two

An article of another language than French, a particle, an item's mark: the
code goes with one of the two spaces around it, or with the one after it at
a line's start; before a no-break space, the plain one goes. The double
spaces a line writes itself stay.

- **Given** "Du setzt [VAR 1606(0001,0000)] [VAR 0110(0001)] ein.",
  **when** said of an Orb, **then** "Du setzt Orb ein.".
- **Given** "One  two [VAR 1700(0001)] three", **when** it is read, **then**
  "One  two three"; "One  [VAR 1700(0001)] two" is "One  two".

Tests: `tests/studio/line_words_test.gd::test_an_item_used_to_flee_names_the_player_where_the_line_does_one_space_kept`,
`tests/studio/line_words_test.gd::test_a_code_said_nothing_leaves_one_space_the_line_s_own_stay`

Why: the reference erases the code alone and shows both spaces. Chosen
2026-12-24.

### STU-452 An item used to flee names the player where Studio's line does

Korean and Japanese say who used the item; the other languages say "you".

- **Given** Red using an Orb to flee, **when** it is said, **then** "Red
  Orb 썼다!" and "Redは Orbを　つかった！"; in English, "You used Orb.".

Tests: `tests/studio/line_words_test.gd::test_an_item_used_to_flee_names_the_player_where_the_line_does_one_space_kept`,
`tests/battle/battle_items_test.gd::test_a_poke_doll_runs_away_at_once_never_from_a_trainer`

Why: the reference gives this line the item alone, under a code these
languages do not use, and says neither. Chosen 2026-12-24.

### STU-029 A Studio text file is read once, whole or by line, and serves every language

- **Given** a file read in French, **when** it is changed on disk and read
  in English, **then** the English of the first reading; **given** French,
  **then** a whole file is its three lines.

Tests: `tests/studio/texts_test.gd::test_a_whole_file_is_given_in_the_current_language`,
`tests/studio/texts_test.gd::test_a_file_is_read_once_and_serves_every_language`

### STU-030 A missing file or line gives nothing, reported once

- **Given** a missing file and a line past the end, **when** each is read
  twice, **then** nothing is given and each is reported once:
  "WARN no Studio text file …Data/Text/Dialogs/100099.csv" and "WARN no
  line 3 in Studio text file 100000".

Tests: `tests/studio/texts_test.gd::test_a_missing_file_or_line_gives_nothing_logged_once`

### STU-031 Studio's text files are kept as files, not imported as Godot translations

- **Given** a folder with a CSV Godot imported as a translation and one
  with no import file, **when** they are set to keep, **then** both are
  kept as files and the translation made is listed to be removed; a
  second time, nothing to do.

Tests: `tests/studio/texts_test.gd::test_studio_text_files_are_set_to_keep_file`

### STU-032 `{text:file:line}` and Studio's codes show in any text

A value is escaped; a code the engine does not know is dropped; a bad
reference is left and reported.

- **Given** French, **when** "A wild {text:100000:1}!" is formatted,
  **then** "A wild Bulbizarre!".
- **Given** the wild Pokémon "[wait]Pikachu" and the trainer "Ludo",
  **when** Studio's codes for them are formatted, **then** the name's `[`
  is escaped, "Ludo" shows and an unknown code is dropped;
  "{text:abc:1}" stays and is reported.

Tests: `tests/studio/texts_test.gd::test_a_studio_text_and_studio_s_tokens_show_in_any_text`

## Studio's messages

### STU-033 A message naming a dialog line is a key, its words in each language

A cell Studio left untranslated takes the fallback language's words;
"..." becomes "…", `[WAIT 30]` half a second, `\nl` a new line; other
words are converted, not keyed.

- **Given** "3, 0 :[name=Ann]:Hi there.", **when** written, **then** the
  key `dialogs.3.0`, its speaker and colours in English and French.
- **Given** `\t[11, 1]`, **then** `dialogs.100011.1`.

Tests: `tests/studio/messages_test.gd::test_a_message_naming_a_dialog_line_is_a_key_its_words_in_each_language`

### STU-199 The import writes a column the `studio` config maps as that locale's words

The game's `studio` config (`columns`, `{"ja": "kana"}`) is read by the
import too: Studio's `kana` column, no code Godot knows, becomes the `ja`
language of the translation files the import writes, its lines read there.
Why: Studio names Japanese `kana`; without the map, the import left the
language out while the game's labels had it.

- **Given** no `studio` config, **when** the import reads the dialog
  files, **then** the `kana` column is left out; **given**
  `{"ja": "kana"}`, **then** the languages are en, fr and ja, a
  key's words have their `ja` text, and a line in `ja` is the `kana` cell;
  a column named in any case; a locale mapped to no column of the file
  takes the fallback language's words.

Tests: `tests/studio/messages_test.gd::test_a_column_the_studio_config_maps_is_that_locale_s_words`

### STU-034 A dialog file is read as the game reads it, its index first and empty lines kept

- **Given** "Index,EN,fr" with an empty English cell, **when** read in
  English, **then** the French; **given** an empty line, **then** it is
  kept, and a line past the end counted.

Tests: `tests/studio/messages_test.gd::test_a_dialog_file_is_read_as_the_game_reads_it_index_first_empty_lines_kept`

### STU-035 Studio's codes become the engine's placeholders and tags

`\v`, `\N`, `\n`, `\E`, `\f`, `\k`, `\P`, `\t`, `\s`, `\c`, and the
options before a line; a `[VAR]` with no value shows nothing; a space
before `$` does not break.

- **Given** `\v[5] \N[1] \n[2] \E \f[she§he] \k[a] \P[1]` and a
  project without actors, **when** converted, **then**
  `{value:variable_5} {player}  {flag:switch_1?e|} {flag:switch_1?she|he}
  {key:ui_accept} {party:1}`, and the actor's name is counted.
- **Given** `\s[b]bold\s[r]`, **then** `[b]bold[/b]`.

Tests: `tests/studio/messages_test.gd::test_studio_s_codes_become_the_engine_s_placeholders_and_tags`

### STU-036 A message of Studio's lines, one a row, is one key, their words joined

- **Given** `\t[11, 0]` and `\t[11, 1]` on two rows, **when** written,
  **then** `dialogs.100011.0+1`, "Yes" then "No" in red; with other words,
  no key.

Tests: `tests/studio/messages_test.gd::test_a_message_of_studio_s_lines_one_a_row_is_one_key_their_words_joined`

### STU-037 Studio's plural and gender branches and item marks are read as the reference reads them

- **Given** "Berr[VAR NUMBRNCH(0003,0301)]yies", **when** converted,
  **then** `Berr{plural_3?ies|y}`; given Studio's gender branch,
  `{flag:switch_1?ma fille|fiston}`; an item's plural or colour mark
  shows nothing.

Tests: `tests/studio/messages_test.gd::test_studio_s_plural_branches_and_item_plural_marks_as_the_reference_reads_them`

### STU-038 A face becomes a portrait, its picture kept to copy

An opacity past 255 is held to 255; a face with no picture is counted.

- **Given** `face=-40, ann,300,true`, **when** converted, **then**
  `[portrait=battlers/ann,-40,255,mirror]`.

Tests: `tests/studio/messages_test.gd::test_a_face_becomes_a_portrait_its_picture_kept_to_copy`

Why: the reference compares the word it reads with `true`, never equal,
so it never turns a face; a face marked `true` is turned here.

### STU-039 A picture in the text becomes the engine's, its folder from Studio's cache

- **Given** `\img[713,icon]` and `\img[y,icon,4,-2]`, **when** converted,
  **then** `[picture=icons/713]` and `[picture=icons/y,4,-2]`; an escaped
  `\\img` stays words.

Tests: `tests/studio/messages_test.gd::test_a_picture_in_the_text_becomes_the_engine_s_its_folder_from_its_cache`

### STU-040 A city becomes an inset, its picture kept to copy

- **Given** `:[city=city/library]:`, **when** converted, **then**
  `[inset=pictures/city/library]`; an empty city is counted.

Tests: `tests/studio/messages_test.gd::test_a_city_becomes_an_inset_its_picture_kept_to_copy`

### STU-041 The money window's code shows the money beside the box

- **Given** `Hi\g there` and `\GSalut`, **when** converted, **then**
  `[money]Hi there` and `[money]Salut`.

Tests: `tests/studio/messages_test.gd::test_the_money_window_s_code_shows_the_money_beside_the_box`

### STU-042 What the engine cannot show yet is counted, never kept as code

- **Given** an unknown property (`shake`), big text with no fonts, a
  picture from an unknown cache and a key with no action (`\k[home]`),
  **when** converted, **then** none shows and each is counted once.

Tests: `tests/studio/messages_test.gd::test_what_the_engine_cannot_show_yet_is_counted_once_never_kept_as_code`

### STU-043 Big text is font 1's size to the end, around the colour and styles

- **Given** fonts of 13 and 26 and `\c[2]Hi \s[b]so\^big\^ \s[r]end`,
  **when** converted, **then** the colour and bold close, the size 26 opens
  and they open again inside it to the end; the second `\^` adds nothing.

Tests: `tests/studio/messages_test.gd::test_big_text_is_its_font_1_s_size_to_the_end_around_the_colour_and_styles`

### STU-044 Studio's speed is its letters a second; none gives the player's again

- **Given** `\spd[1]`, `\spd[3]` and `\spd[0]`, **when** converted,
  **then** `[speed=60/s]`, `[speed=180/s]` and `[speed]`.

Tests: `tests/studio/messages_test.gd::test_studio_s_speed_is_its_letters_a_second_none_the_player_s_again`

### STU-267 A message's `can_skip` and `windowskin` are the engine's `[walk_away]` and `[style]`

The reference's `:[can_skip]:` lets the player walk away from the message
with a direction other than the one faced, as `walk_away`; its
`:[windowskin=X]:` shows that message in skin X, the engine's style X
(Studio's look draws a style as the skin of its name).

- **Given** `:[can_skip;windowskin=m_22]:Bye.`, **when** converted,
  **then** `[walk_away][style=m_22]Bye.`; **given** an empty windowskin,
  **then** nothing, and it is counted.

Tests: `tests/studio/messages_test.gd::test_a_message_that_may_be_walked_away_from_in_its_own_skin`

### STU-268 `\d[v,i]` is the day care's Pokémon its variable names

- **Given** `\d[46,1]` and `\d[ 7 , 0 ]`, **when** converted, **then**
  `{daycare:variable_46,1}` and `{daycare:variable_7,0}`, nothing
  counted (MSG-090 says what it shows).
- **Given** `\d[46]` or `\d[x,1]`, **when** converted, **then** it is taken
  out, and counted.

Tests: `tests/studio/messages_test.gd::test_a_day_care_pokemon_s_name_reads_the_day_care_its_variable_names`

### STU-269 `\k` names L, R, L2 and R2 as the engine's actions; a key with none is counted

- **Given** `\k[L] \k[r] \k[L2] \k[R2] \k[start]`, **when** converted,
  **then** `{key:button_l} {key:button_r} {key:button_l2}
  {key:button_r2} {key:ui_menu}`; `\k[home]`, L3 and R3, which have no
  action, show nothing and are counted (STU-042).

Tests: `tests/studio/messages_test.gd::test_studio_s_shoulder_keys_are_the_engine_s_actions`

### STU-270 `\N[n]` past the player is that actor's name in the project; the reference's picture caches are their folders

`\N[1]` is the player's name; another actor's is its name in
`Actors.rxdata`, or the one an event gave it (STU-419), the project's
written in the message as its value's words while unset
(`{value:studio_actor_5_name,Green}`); a name holding `{`, `}`, `?`, `|`
or `[` is written alone, a change not followed. An actor the project has not, or nameless, shows nothing and
is counted. `\img`'s caches autotile, tileset, foot_print, b_icon,
poke_front and poke_back are the folders the reference reads them from.

- **Given** actors 1 Red, 2 `Blue[1]`, 3 nameless and 5 Green, **when**
  `\N[1], \n[2], \N[3], \N[9], \N[5]` is converted, **then** `{player},
  Blue[lb]1], , , {value:studio_actor_5_name,Green}` and two actors
  counted.
- **Given** `\img[e,poke_front]`, **then** `[picture=pokedex/pokefront/e]`.

Tests: `tests/studio/messages_test.gd::test_an_actor_s_name_is_its_name_in_the_project`,
`tests/studio/messages_test.gd::test_the_reference_s_picture_caches_are_their_folders`

### STU-271 A script's text keeps Studio's colours

`\c[n]` in a script's text (a choice, a trainer's words) is colour n of
Studio's palette as the dialogue config has it, to the next `\c` or the
end; `\c[0]` ends it; a colour the palette has not shows none and is
reported once. A choice in a colour is that colour as a whole, as the
reference's window of choices.

- **Given** a palette of 19 colours and `choice(27, 2, "\c[30]Yes",
  "\c[18]No\c[0]")`, **when** asked, **then** "Yes" in the text's colour,
  "No" in colour 18, and the missing colour reported once.

Tests: `tests/studio/script_context_test.gd::test_a_choice_asked_by_the_next_message_into_its_variable`

### STU-045 The translation file holds every key and nothing else, and takes the words as written

- **Given** two keys written and a message with a name inline, **when**
  the file is made, **then** its header is keys, en, fr, then one row per
  key in order and nothing else, each with its words in both languages,
  and Godot imports it with no unescaping.

Tests: `tests/studio/messages_test.gd::test_the_translation_file_holds_every_key_and_takes_the_words_as_written`

### STU-046 Messages, choices, numbers, text options and the window's style are the engine's commands

A script's text variables are gathered first.

- **Given** "Hello [POKE]," and "there.", **when** written, **then** one
  message "Hello {poke},\nthere."; a choice with cancel 5, a number of 3
  digits, the text at the top with no frame, and command 131 a message
  style.

Tests: `tests/studio/messages_test.gd::test_messages_choices_numbers_and_text_options_are_the_engine_s_commands`

### STU-047 The item messages are keys, their count kept, and the palette read

- **Given** Studio's item lines, **when** keyed, **then** the count stays
  a placeholder and codes of digits show nothing; the palette's colours
  are read, none for no project.

Tests: `tests/studio/messages_test.gd::test_the_item_messages_are_keys_the_count_kept_and_the_palette_read`

## Studio's script words for the box

### STU-048 `game_system.windowskin_name` dresses the next messages until `nil` gives the player's frame back

It reads the player's frame until a script sets one; `""` empties it.

- **Given** "m_22" set, then `nil`, **when** three messages show, **then**
  the first two are in "m_22", the third in the player's "m_3", which the
  dialogue kept.

Tests: `tests/studio/script_context_game_system_test.gd::test_the_skin_holds_for_the_next_messages_until_nil_gives_the_player_s_back`,
`tests/studio/script_context_game_system_test.gd::test_read_back_the_skin_else_the_player_s_frame`

Why: the reference answers `'message'` for `nil` and writes the player's
frame into that same skin, so a script's `nil` loses the frame the player
chose; here the player's stays its own.

### STU-049 A script's window wins for one message, then the skin again; a question in between takes the skin

- **Given** "m_22" and a script's window "m_21", **when** two messages
  show, **then** "m_21" then "m_22"; the events' options give a question
  "m_22".

Tests: `tests/studio/script_context_game_system_test.gd::test_a_script_s_window_wins_for_one_message_then_the_skin_again`,
`tests/studio/script_context_game_system_test.gd::test_a_question_in_between_takes_the_skin`

### STU-050 Without its frame, a message's style is bare; stopping every list drops the skin

- **Given** "m_22" and the frame off, **when** the options are asked,
  **then** "transparent"; on, "m_22".
- **Given** every list stopped, **then** no style.

Tests: `tests/studio/script_context_game_system_test.gd::test_a_message_without_its_frame_stays_bare`,
`tests/studio/script_context_game_system_test.gd::test_stopping_every_list_drops_the_skin`

### STU-051 `scene.message_window` dresses the next message alone; one under way keeps its own

- **Given** the window "m_18", the name "m_2" and the top, **when** Alix
  says "Got it!", **then** it shows so, and the next is plain.
- **Given** "m_21" set while "Mine." shows, **then** "Mine." keeps its
  own and the next takes "m_21".
- **Given** the frame off, **then** the window's skin is dropped and the
  name's kept.

Tests: `tests/studio/script_context_message_window_test.gd::test_a_script_s_window_dresses_the_next_message_alone`,
`tests/studio/script_context_message_window_test.gd::test_a_message_under_way_keeps_its_own_the_next_takes_the_script_s`,
`tests/studio/script_context_message_window_test.gd::test_without_its_frame_the_window_s_skin_is_dropped_the_speaker_s_kept`

### STU-052 `auto_skip` goes on once a message is written; the next waits again

- **Given** `auto_skip` on, **when** the message is written, **then** it
  ends with no press; the next one still waits.

Tests: `tests/studio/script_context_message_window_test.gd::test_auto_skip_goes_on_once_written_the_next_message_waits_again`

### STU-053 A window on the left is at the bottom; the right and a point are reported, not followed

- **Given** the place `left`, **when** the next message shows, **then** it
  is at the bottom; **given** `right` or `[4, 8]`, **then** it has no place
  of its own, and each is reported.

Tests: `tests/studio/script_context_message_window_test.gd::test_left_is_the_bottom_the_right_and_a_point_are_said_not_followed`

### STU-054 With no dialogue, nothing is kept for a later message

- **Given** a script setting the window with no dialogue, **when** a
  message shows later, **then** it is plain.

Tests: `tests/studio/script_context_message_window_test.gd::test_with_no_dialogue_nothing_is_kept_for_a_later_message`

### STU-055 The window's font given again is the last; reset alone changes nothing

- **Given** the window's fonts 5 then 20, **when** the events' font is
  read, **then** 20; **given** `reset_font`, **then** none, and
  `reset_message_font` after it changes nothing and reports nothing.

Tests: `tests/studio/script_context_message_font_test.gd::test_the_window_s_font_given_again_is_the_last_reset_alone_changes_nothing`


### STU-092 Change Save Access and Change Menu Access are the scripts' `game_system.save_disabled` and `menu_disabled`

134 and 135 forbid with 0, allow with 1. `save_disabled` is the story
flag `save_disabled`, `menu_disabled` the story flag `menu_disabled`
(MNU-078); both read back the same way, the menu's own `enabled` left
alone. With no events, nothing changes and both read false.

- **Given** 134 and 135 with 0 then 1, **when** built, **then** scripts
  setting `save_disabled` and `menu_disabled` true then false, nothing
  kept raw.
- **Given** both set true by a script, **then** both flags are set and
  the menu shut, `enabled` still true, and a condition reads both back;
  set false, both are gone.

Tests: `tests/studio/events_test.gd::test_save_and_menu_access_are_the_scripts_game_system_words`,
`tests/studio/script_context_game_system_test.gd::test_save_and_menu_access_the_flag_and_the_menu_read_back`

Why: the reference saves both with the game; story flags are saved, as
the reference's.

## Items

### STU-056 A Studio item's icon loads when it shows; a missing one is reported once

- **Given** a Potion with its icon and a TM without one, **when** each
  icon is asked twice, **then** the Potion's is loaded once and the TM's
  is none, reported once as "383.png item tm56".

Tests: `tests/studio/items_test.gd::test_an_icon_loads_when_it_shows_and_a_missing_one_is_reported_once`

### STU-057 Every item in the project's files is listed; an item the game registers wins; an unknown one is reported once

An item is read the first time it is asked for; a TM's name is its name
then its move's, as the reference's.

- **Given** Studio's Potion, **when** it is asked for, **then** it is of
  kind `heal` (20 HP), in Medicine, consumed, usable and holdable.
- **Given** the game's own Potion named "Bottle", **when** it is asked
  for, **then** the game's; **given** an unknown item asked twice, **then**
  none, reported once; a file whose name is not its item is
  "not a Studio item".

Tests: `tests/studio/items_test.gd::test_a_game_item_wins_and_an_unknown_one_is_logged_once`,
`tests/studio/items_test.gd::test_the_project_s_items_are_listed_by_their_files`,
`tests/studio/items_test.gd::test_a_studio_item_is_read_as_it_is_the_first_time_it_is_asked_for`

### STU-058 Studio's kinds that work on a Pokémon are read as the engine's

Heals, revives, PP and PP Up, effort, mints, stat boosts, Poké Doll,
Dire Hit and Guard Spec; Studio's loyalty malus is the friendship given.

- **Given** a Potion, **when** read, **then** it heals 20 and works in
  battle; **given** a Revive's loyalty malus of 5, **then** it lowers
  friendship by 5; **given** a Timid Mint, **then** it sets a timid
  nature.

Tests: `tests/studio/items_test.gd::test_studio_s_kinds_that_work_on_a_pokemon_are_read_as_the_engine_s`

### STU-059 Studio's balls get their catch rule, rate and what they do

- **Given** a Master Ball, **when** read, **then** it always catches;
  Dive, Dream, Net and Beast Balls get their rule; a Friend Ball gives
  friendship 200, a Heal Ball heals, a Rocket Ball steals.

Tests: `tests/studio/items_test.gd::test_studio_s_balls_get_their_rule_their_rate_and_what_they_do`

Why: the reference counts the Dive Ball's bonus twice on water, and its
Dream Ball catches almost always. Chosen by Ludovic, 2026-12-06.

### STU-060 A berry's growth and yields and Studio's watering can are the engine's

- **Given** an Oran Berry, **when** read, **then** it grows in 16 hours,
  dries in 7, yields 2 to 5 and its short name says "Oran"; Studio's
  watering can is used and not consumed.

Tests: `tests/studio/items_test.gd::test_a_berry_s_growth_and_yields_and_studio_s_watering_can_are_the_engine_s`

### STU-164 A berry's Natural Gift type and power are the engine's

- **Given** Studio's Oran Berry, Natural Gift Poison and 80, **when**
  read, **then** its berry keeps both; an undefined type is left out.

Tests: `tests/studio/items_test.gd::test_a_berry_s_natural_gift_type_and_power_are_kept_but_an_undefined_type`

### STU-061 A Studio experience item is the engine's `experience`, its count its experience

- **Given** Studio's Exp. Candy XS, `expCount` 100, **when** read,
  **then** its kind is `experience`, 100 experience, used on a Pokémon.

Tests: `tests/studio/items_test.gd::test_an_experience_item_gives_its_count`

## Moves, abilities and natures

### STU-062 A Studio move becomes the engine's, each of its flags read

Its texts are Studio's lines by its number; its stat changes and statuses
by their engine names.

- **Given** Thunder Punch, **when** read, **then** number 9, power 75,
  accuracy 100, 15 PP, physical, contact, punch, flinch item, speed −1,
  evasion +2, 10 % paralysis, 20 % flinch, cool, appeal 4.
- **Given** every Studio flag on, **then** the move has every engine flag;
  Growl, a status move whose file names no flag, has none.

Tests: `tests/studio/moves_abilities_natures_test.gd::test_a_studio_move_becomes_the_engine_s`,
`tests/studio/moves_abilities_natures_test.gd::test_each_studio_flag_is_read`,
`tests/studio/moves_abilities_natures_test.gd::test_a_special_and_a_status_move`

### STU-063 An ability's texts follow its text id; a nature has its stats and flavours

- **Given** Levitate, number 26 with text id 30, **when** read, **then**
  its name and description are line 30's.
- **Given** Adamant, **then** attack 110 and special attack 90, liking
  spicy and disliking dry; Hardy likes and dislikes nothing.

Tests: `tests/studio/moves_abilities_natures_test.gd::test_an_ability_s_texts_follow_its_text_id`,
`tests/studio/moves_abilities_natures_test.gd::test_a_nature_s_stats_and_flavors`

### STU-064 Every move, ability and nature is listed; a game's own wins; a file not its own is refused

- **Given** the game's own Thunder Punch of power 90, **when** asked for,
  **then** 90.
- **Given** `tackle.json` naming pound, **then** no tackle, reported as
  "ERROR tackle.json: not a Studio move".

Tests: `tests/studio/moves_abilities_natures_test.gd::test_every_one_is_listed_and_a_game_s_wins`,
`tests/studio/moves_abilities_natures_test.gd::test_a_file_that_is_not_its_own_is_refused`

### STU-190 A Studio move takes the main games' values where Studio ships others, a project's own value kept

Twenty-one moves: Sonic Boom special; Aromatic Mist raises its ally's
Special Defense; Night Daze on one adjacent target; Psychic Fangs a biting
move; Blizzard, Gust and Whirlwind wind moves; False Swipe and Low Kick
moved by a King's Rock; Celebrate and Shore Up on their user; Ice Hammer lowering its
user's Speed (`self_stat`, as Hammer Arm); Secret Sword on the target's
Defense (`psyshock`); Recover, Soft-Boiled, Milk Drink and Slack Off of 5
PP; Luster Purge and Mist Ball of a power of 95; Tri Attack's 20 %
chance of a burn, paralysis or a freeze (`tri_attack`); Rototiller
raising Attack and Special Attack. Each fix holds only while the field
holds the value Studio ships.

- **Given** Studio's Ice Hammer, Aromatic Mist, Sonic Boom, Psychic Fangs,
  Night Daze, Shore Up, Rototiller, Recover, Mist Ball and Tri Attack,
  **when** read, **then** `self_stat`, special defense +1, special, a
  bite, one adjacent target, its user, Attack and Special Attack +1, 5
  PP, a power of 95, a 20 % chance of one of three statuses.
- **Given** an Aromatic Mist raising special attack by 2, an Ice Hammer of
  `recoil`, **when** read, **then** kept as they are; a move with no fix,
  as Studio ships it.

Tests: `tests/studio/moves_abilities_natures_test.gd::test_a_move_takes_the_main_games_values_where_studio_ships_others`,
`tests/studio/moves_abilities_natures_test.gd::test_a_project_s_own_value_is_kept`

Why: Better than the reference: its data keeps these values, which none of
the main games has (at least two of Bulbapedia, Poképédia and the Pokémon
fandom wiki saying so for the last game each move is in, none saying
otherwise; a fandom infobox giving an earlier generation's value with no
generation, the change dated by the other two, is behind, not against).

### STU-445 A game of a generation before the ninth keeps Studio's older values of six moves

Recover, Soft-Boiled, Milk Drink and Slack Off at 10 PP, Luster Purge and Mist
Ball at a power of 70, read in place or imported; the other fixes of STU-190
stay. A project gives no generation: the game says it (FND-060), before it
imports.

- **Given** generation 8, **when** Studio's Recover is read, **then** 10 PP;
  in the ninth, or none said, 5.

Tests: `tests/studio/moves_abilities_natures_test.gd::test_a_game_before_the_ninth_generation_keeps_studio_s_older_pp_and_powers`,
`tests/studio/data_import_test.gd::test_a_move_imported_has_the_values_of_the_game_s_generation`

## Moves' animations

### STU-209 Each move plays the animations the reference's two tables name; the generic hit is the default of a damaging move they leave out

The import writes the `battle_animations` config's `moves` from the
reference's tables in the project's `Data` folder: the target's
(`*_MTAT.dat`) and the user's (`*_MTAU.dat`). A move the target's table
names plays that animation on its target, none if it names nothing (with
no user's part either, an empty row: no default). The user's table names
the user's part. A move the target's table leaves out has no row; the
config's `defaults` name animation 1, the reference's generic hit, for
`physical` and `special` (BTL-240), nothing for `status` (the reference
plays animation 1 for every move it leaves out). A damaging one with a
user's part names animation 1 in its own row, a row being read whole. A
row already in the config is kept as it is; the others are added.

- **Given** Tackle named 2, Growl named nothing, Swing left out with the
  user's 3, New Hit and Calm Mind left out, **when** imported, **then**
  Tackle plays `002_fire.tres`, Swing `003_swing_user.tres` then
  `001_ecras_face.tres`, Growl has an empty row, New Hit and Calm Mind
  none; `defaults` names `001_ecras_face.tres` for `physical` and
  `special` only, and it is written.
- **Given** a project without the target's table, or without animation 1,
  **then** no default is written.
- **Given** a move naming an animation the project has not, **then** it is
  reported.
- **Given** the config naming Tackle's file already, **when** imported
  again, **then** Tackle's row kept, the others added, nothing written
  the second time.

Tests: `tests/studio/move_animations_test.gd::test_each_move_plays_its_tables_animations_an_unnamed_damaging_one_the_default_hit`,
`tests/studio/move_animations_test.gd::test_the_generic_hit_is_written_though_only_the_defaults_name_it`,
`tests/studio/move_animations_test.gd::test_without_the_target_s_table_no_move_plays_the_generic_hit`,
`tests/studio/move_animations_test.gd::test_its_sheets_sounds_animations_and_rows_are_written_a_row_there_kept`,
`tests/studio/move_animations_test.gd::test_a_config_not_an_object_is_left_and_reported`

### STU-395 The game's own rows of the `battle_animations` config are laid over the import's

What `extras.json` (STU-207) names under `configs`, `battle_animations`,
table by table, is written over the import's rows and those already in
the config, each import alike: a default by type, a move's own animation.
A table that is not an object is left out.

- **Given** `defaults` for `special` and `fire_special`, Tackle's row and
  a terrain's in the extras, **when** imported twice, **then** each is the
  extras', the import's other rows beside them, and nothing is written the
  second time.

Tests: `tests/studio/move_animations_test.gd::test_the_game_s_own_rows_are_laid_over_the_import_s_each_time`

Why: the import knows only the reference's one hit; a game made of a
Studio project keeps the defaults it chose through a fresh import.

### STU-210 An RPG Maker animation becomes a full form, its cells, picture and timings as the reference plays them

Each animation a move plays is written as
`graphics/animations/<number>_<name>.tres` (`_user` for its user's part,
which stands on the user), its sheet copied beside it, its sounds to the
effects. As the reference draws them:

- the sheet 5 cells across, 20 frames a second, its hue;
- `position` 0, 1, 2: the picture's top, middle, bottom; 3: the screen;
- the name's flags (`flags/name`): `N` never turned, else `M` mirrored,
  else `R` its cells turned too; another name turned;
- a cell's place halved rounding down, its zoom / 200, its opacity / 255,
  its blending 0 to 2 (another: normal); a cell whose pattern lies past
  its sheet left out, as the reference draws nothing there (without its
  sheet, kept);
- the 16th cell moves the Pokémon's picture (place halved, zoom / 100),
  after the other cells; on the next frames without it, the picture stays
  where it was moved, the other cells on it. On the screen, its place is
  a point of the screen, as the reference's (BTL-225);
- a timing for a miss is left out; a sound is its file in the game, its
  volume and pitch / 100; a flash lasts 2 frames at 60 a second a unit,
  of the picture, the screen, or the picture hidden.

- **Given** `M/ÉCRAS'FACE` on the screen, its picture cell at 136 then
  152, **when** written, **then** mirrored, its cells on the screen, its
  picture at (68, −36) then (76, −35), its sound at volume 0.8 and pitch 1.3.
- **Given** `R/Fire` at the picture's top, hue 390, a cell at (−3, 5),
  zoom 150, angle 45, mirrored, opacity 102, added, **then** its cells
  turned for a foe, hue 30, the cell at (−2, 2), zoom 0.75, opacity 0.4;
  its picture moved, then left there the next frame.
- **Given** `N/Swing` as a user's part, **then** never turned, on the
  user's picture's bottom.

Tests: `tests/studio/move_animations_test.gd::test_a_screen_animation_stands_on_the_screen_its_picture_put_at_a_point`,
`tests/studio/move_animations_test.gd::test_a_picture_animation_s_cells_halved_zoomed_turned_blended_and_its_flashes`,
`tests/studio/move_animations_test.gd::test_a_user_s_part_stands_on_its_user_and_a_narrow_table_moves_no_picture`,
`tests/studio/move_animations_test.gd::test_a_name_s_flags_turn_it_as_the_reference_reads_them`,
`tests/studio/move_animations_test.gd::test_a_sound_studio_has_not_is_reported`,
`tests/studio/move_animations_test.gd::test_the_effects_play_the_animations_the_reference_names_a_cell_past_its_sheet_left_out`

### STU-211 The effects play the RPG Maker animations the reference names; the other tables' rows are added, a row there kept

The import writes the config's `effects` with the animations the
reference plays for them, those the project has: `berserk_gene` 475,
`flinch` 476, `sand_spit` 494, `snow` 495, `strong_winds` 566, each
written as a move's (STU-210). It writes `statuses`, `stats`, `weathers`
and `terrains` too (STU-212, STU-213). In each table a row already there
is kept, the others added; a table that is not an object is reported and
left, the others written; an empty table is not written.

- **Given** animations 476 and 494, **when** imported, **then** `flinch`
  and `sand_spit` named, written, in the config.
- **Given** `statuses.burn` named already, **when** imported with burn
  and poison, **then** burn kept, poison added, no `effects`.
- **Given** `moves` a list, **then** reported and kept, `stats` added.

Tests: `tests/studio/move_animations_test.gd::test_the_effects_play_the_animations_the_reference_names_a_cell_past_its_sheet_left_out`,
`tests/studio/move_animations_test.gd::test_the_other_tables_rows_are_added_a_row_there_kept`

### STU-212 A status or stat sheet becomes a form standing on the Pokémon's foot, as the reference plays it

Each status sheet of `graphics/animations/status/` and the stat sheets
`stat_up.png` and `stat_down.png` are copied and written as a form
beside them (`status/poison.tres`, `stat_up.tres`), as the reference's:
its cells (across and down as the reference cuts it, their size from
the picture) each in turn but the last, over its seconds, anchored at
`FOOT` from the reference's offset, at its zoom, never turned; a status's
sound of `audio/se/moves` as it starts (the stats': the battle's own).

| Sheet | Cells | Seconds | Offset | Zoom | Sound |
|---|---|---|---|---|---|
| poison | 12 × 10 | 1.2 | (−3, 3) | 1 | poison |
| sleep-front, sleep-back | 12 × 10 | 1 | (−40, 3), (58, −15) | 1 | asleep |
| freeze | 16 × 15 | 1 | (−3, 31) | 1 | freeze |
| burn | 9 × 8 | 1 | (2, 44) | 1 | burn |
| paralysis | 10 × 8 | 1 | (0, 3) | 1 | paralysis |
| confusion | 12 × 12 | 2 | (−4, −29) | 0.5 | confusion |
| attract | 18 × 17 | 1 | (0, 0) | 1 | attract |
| stat_up, stat_down | 12 × 10 | 1.5 | (−2, 10) | 0.75 | — |

The rows: each status its sheet's, toxic poison's (as the reference's),
sleep `sleep-front`, `sleep_back` `sleep-back`; `rise` and `fall` the
stats'. A sheet or a sound the project lacks is reported.

- **Given** poison 120 × 100, **when** written, **then** cells of 10,
  119 frames over 1.2 seconds, the first at (−3, 3) on the foot, its
  sound `poison.mp3` at frame 0.
- **Given** confusion and `stat_up`, **then** zoomed 0.5 and 0.75, their
  cells cut from their picture, the stat's without a sound.
- **Given** poison and confusion, **then** their rows, toxic poison's.
- **Given** `stat_down` imported, **when** the foe's Growl lowers
  Plainmon's Attack, **then** the battle 1.5 seconds longer.

Tests: `tests/studio/animation_tables_test.gd::test_a_status_sheet_is_a_form_of_its_cells_on_the_foot_its_sound_first`,
`tests/studio/animation_tables_test.gd::test_confusion_and_the_stats_sheets_are_zoomed_their_cells_cut_from_their_picture`,
`tests/studio/animation_tables_test.gd::test_the_rows_name_what_studio_has_toxic_poison_s_and_the_harsh_sun_the_sun_s`,
`tests/studio/animation_tables_test.gd::test_its_sheets_pictures_sounds_forms_and_scenes_are_written_what_it_lacks_reported`,
`tests/studio/animation_tables_screen_test.gd::test_a_stat_s_sheet_holds_the_battle_its_1_5_seconds`

### STU-396 The shiny sheet becomes the sparkles' form, centred over the Pokémon's foot

`graphics/animations/shiny.png` is copied and written as `shiny.tres`,
the config's `effects.shiny` (BTL-241), as STU-212's: 12 × 10 cells, 1.5
seconds, zoom 1, never turned, no sound of its own (the `shiny` role's).
The reference centres each cell at (−5, −20) from the foot: its bottom,
its cells 150 high, 55 under it. The RPG Maker effects (STU-211) stay
beside it.

- **Given** `shiny.png` 1800 × 1500, **when** written, **then** cells of
  150, 119 frames over 1.5 seconds, their centre at (−5, −20).
- **Given** `flinch` and `sand_spit`, **when** the config is written with
  `shiny`, **then** the three in `effects`.

Tests: `tests/studio/animation_tables_test.gd::test_the_shiny_sheet_s_cells_are_centred_over_the_foot_its_sound_the_battle_s`,
`tests/studio/animation_tables_test.gd::test_the_rows_name_what_studio_has_toxic_poison_s_and_the_harsh_sun_the_sun_s`,
`tests/studio/move_animations_test.gd::test_the_effects_play_the_animations_the_reference_names_a_cell_past_its_sheet_left_out`

### STU-213 A weather's animation becomes a scene as the reference plays it; a terrain's picture, its veil

Rain, heavy rain, sun, sandstorm and hail are written as scenes
(`weather/rain.tscn`…), their pictures of `graphics/animations/weather/`
copied beside them, their sound of `audio/se` played as they start at
0.8, their random places the same at each import (the ids of the files a
form or a scene uses named after them), as the reference's:

- rain: 120 drops (heavy rain 200, the same picture) above the screen,
  falling (+100, +1440) as they fade, over 1.5 seconds;
- sun: 10 rays at (−64, 30), turned up to 30°, opening to 3 times after
  0.1 seconds, fading at 0.6; 7 hexagons crossing from (−64, 30) to (146,
  180) and growing from 0.3 to 1.5 times, one each 0.2 seconds after 0.1,
  seen at half for 0.6 seconds then fading; the screen towards
  (255, 255, 71) up to 96 of 255 over 0.6 seconds, held 1, back; 2.2
  seconds;
- sandstorm: 24 grains, their colour over the white grain, blowing
  1500 pixels across from 0.2 to 1.4 seconds; the screen towards
  (189, 148, 82) up to 164;
- hail: 32 stones at a quarter, falling (+150, +1440) and turning a
  quarter over 1.5 seconds, fading after 1.

The tone covers the screen over the pictures, last. The harsh sun plays
the sun's. Each terrain's picture of `graphics/battlebacks/terrain/` is
copied as `terrain/<name>.png`, its row: its veil (BTL-236). A weather
lacking a picture has no row; a sound the project lacks is reported.

- **Given** the rain, **when** written, **then** 120 drops, each
  falling and fading over 1.5 seconds, its sound at once; heavy rain 200.
- **Given** the sun, **then** 7 hexagons, the last done at 2.2 seconds,
  10 rays, its tone last.
- **Given** the sandstorm, **then** 24 grains blowing 1500 across, its
  tone up to 164; the hail 32 stones turning, its missing sound reported.
- **Given** a scene written twice, **then** the same file.
- **Given** the sun imported, **when** the foe's Sunny Day starts it,
  **then** its sound with its first tick, its tone under the bars, the
  battle 2.2 seconds longer; Electric Terrain's picture veils the
  background, the battle no longer.

Tests: `tests/studio/animation_tables_test.gd::test_the_rain_falls_and_fades_over_1_5_seconds_its_sound_first`,
`tests/studio/animation_tables_test.gd::test_the_sun_opens_its_rays_its_hexagons_cross_the_screen_yellows_then_back`,
`tests/studio/animation_tables_test.gd::test_the_sandstorm_blows_its_grains_across_the_screen_sandy_then_back`,
`tests/studio/animation_tables_test.gd::test_the_hail_falls_turning_a_quarter_its_missing_sound_reported`,
`tests/studio/animation_tables_test.gd::test_a_scene_is_the_same_at_each_import`,
`tests/studio/animation_tables_screen_test.gd::test_the_sun_s_scene_sounds_as_it_starts_its_tone_under_the_bars`,
`tests/studio/animation_tables_screen_test.gd::test_a_terrain_s_picture_veils_the_background_the_battle_not_waiting`,
`tests/studio/animation_tables_test.gd::test_the_rows_name_what_studio_has_toxic_poison_s_and_the_harsh_sun_the_sun_s`

## Quests' banner

### STU-065 The quests' banner looks as the reference draws it

Its colours and shadows are the palette's; with no palette or a palette too
small, none are given. Its style is the window (SCR-097, SSC-191); set to
`lines`, the reference's.

- **Given** the palette and font 0, **when** the banner is made, **then**
  `quest_bg.png`, PokemonDS at 13, a started quest green, a finished or
  failed one orange, the name white.

Tests: `tests/studio/quests_test.gd::test_the_banner_looks_as_the_reference_draws_it`,
`tests/studio/quests_test.gd::test_a_studio_project_gives_the_banner_its_look`

## What the import writes into the game

### STU-066 Moves, abilities and natures become the game's resources, their texts keys in a translation file

- **Given** Pound, **when** imported, **then** its resource has its
  number, power, type and contact flag, its name and description are
  `move.pound.name` and `move.pound.description`, and the translation file
  gives them in English and French.
- **Given** Levitate and Adamant, **then** their names are keys too.

Tests: `tests/studio/data_import_test.gd::test_moves_become_the_game_s_resources_their_texts_keys`,
`tests/studio/data_import_test.gd::test_abilities_and_natures_and_their_texts`

### STU-202 Studio's characters show the reference's shadow while switch 2 is on, not an event named `§…` or `¤…`

Studio's movement config (the layer's, and the one the import writes)
names `graphics/characters/0 ombre translucide.png`, its first of 4 × 4
cells, a pixel under the feet, shown while switch 2 is on as a map is
built (MVE-132); the import copies that sheet when the project has it. An
event whose name starts with `§`, or with `¤`, casts none, as the
reference.

- **Given** the sheet in the project, **when** the sheets are written,
  **then** it is copied, no problem told; without it, nothing; the
  movement config written names it, `switch_2`, 4 × 4, 1.
- **Given** events named `§ warp`, `¤Lamp`, `Swimmer §` and `Chansey`,
  **then** the first two cast no shadow.

Tests: `tests/studio/maps_data_test.gd::test_studio_s_characters_shadow_is_copied_if_the_project_has_it`,
`tests/studio/events_test.gd::test_an_event_named_starting_with_a_section_or_currency_sign_casts_no_shadow`

### STU-067 The game reads what was imported with no Studio file

- **Given** Pound imported, **when** its Studio file is deleted, **then**
  the game still finds it, power 40.

Tests: `tests/studio/data_import_test.gd::test_the_game_reads_them_with_no_studio_file`

### STU-068 Quests, items and ribbons become the game's, their texts keyed

An item keeps Studio's number and its icon is copied; a ball's sheet is
copied into the game's `graphics/ball/`, the item naming the game's path,
never Studio's project's; a berry's short name is keyed as its other
texts; a ribbon with no title has none.

- **Given** a quest, **when** imported, **then** its name and description
  are keys and the Pokémon it asks for is kept.
- **Given** Stardust, **then** its name, plural, pocket, price, number 90
  and copied icon; given HM03, a tech item teaching Surf.
- **Given** a Poké Ball whose sheet Studio has, **then** the sheet is
  copied and its path is the game's; a ball whose sheet Studio has not,
  none.
- **Given** Studio's 107 ribbons, **then** each is written, the Kalos
  Champion's with its picture, Champion's with no title.

Tests: `tests/studio/data_import_test.gd::test_quests_become_the_game_s_their_texts_keyed_the_pokemon_asked_kept`,
`tests/studio/data_import_test.gd::test_items_become_the_game_s_their_icons_copied_studio_s_number_kept`,
`tests/studio/data_import_test.gd::test_a_ball_s_sheet_is_copied_into_the_game_its_path_the_game_s`,
`tests/studio/data_import_test.gd::test_a_berry_s_short_name_is_keyed_as_the_item_s_other_texts`,
`tests/studio/data_import_test.gd::test_ribbons_become_the_game_s_their_texts_keyed_an_empty_title_none`

### STU-069 The party's, bag's and Pokémon's configs are written as Studio's unless the game has its own

A game's own config is kept as it is, and gets only the party's stored
switch and poison's switch or the bag's battle pockets when it lacks them;
then nothing is written.

- **Given** no party config, **when** imported, **then** the chosen
  variable 43, four holding pockets, Studio's evolution checks, the
  stored switch 9 and the poison's switch 77; **given** the game's own
  with a size of 3, **then** the size and switches 9 and 77 only.
- **Given** a bag of 999, **then** seven pockets, the key items revealed,
  the favourites registered; **given** the game's own count of 5, **then**
  that count and Studio's four battle pockets only.
- **Given** level 100 and limits 100 and 300, **then** the Pokémon config
  has all three.

Tests: `tests/studio/data_import_test.gd::test_the_party_screen_s_config_unless_the_game_has_its_own`,
`tests/studio/data_import_test.gd::test_the_bag_s_config_as_studio_s_bag_unless_the_game_has_its_own`,
`tests/studio/data_import_test.gd::test_the_effort_limits_go_with_the_highest_level`

### STU-070 A file that is not its own, or a species file that cannot be read, is a problem

- **Given** `pound.json` naming tackle, **when** imported, **then**
  nothing is written and the problem is "pound.json: not a Studio move".
- **Given** a broken species file, **then** it is left out of the index,
  "cannot be read, not in the index".

Tests: `tests/studio/data_import_test.gd::test_a_broken_file_is_a_problem`,
`tests/studio/data_import_test.gd::test_a_species_file_that_cannot_be_read_is_a_problem_left_out_of_the_index`

### STU-071 The species' index reads a species as written, not as read before

- **Given** Pichu written and held loaded, **when** its number changes to
  999 and it is imported again, **then** the index says 999.

Tests: `tests/studio/data_import_test.gd::test_the_index_reads_the_species_as_written_not_as_read_before`

### STU-072 A file the import saves names its built-in resources after where they sit

So writing it again gives the same bytes; a resource of a file of its own
keeps its names.

- **Given** a species whose form refers to another file's resource,
  **when** it is saved, **then** that resource's id is unchanged and the
  form's is `Resource_` and eight hex digits of "forms/0".
- **Given** Pichu imported, read, and imported again, **then** its file is
  the same text, its forms named by their place.

Tests: `tests/studio/studio_save_test.gd::test_a_resource_of_a_file_of_its_own_keeps_its_names`,
`tests/studio/data_import_test.gd::test_species_imported_twice_are_the_same_files_their_forms_named_by_place`

Why: Godot names built-in resources after what the run has read, so two
saves of one file in one run gave two names; named by their place, an
import run again changes no file. Chosen 2026-12-08.

## Studio's follower

### STU-094 Talked to, the line's Pokémon turns toward the player and common event 5 runs

As the reference's follower speech; a project without common event 5
leaves it silent, as the engine's Pokémon is.

- **Given** common event 5 and the line's Pokémon shown beside the
  player, **when** the player talks to it, **then** it turns toward the
  player and common event 5 is the one wanted next; facing away from it,
  nothing.
- **Given** no common event 5, **when** the player talks to it, **then**
  it does not turn and nothing starts; without the layer, nothing starts
  either.

Tests: `tests/studio/follower_talk_test.gd::test_talked_to_it_turns_toward_the_player_and_common_event_5_runs`,
`tests/studio/follower_talk_test.gd::test_without_common_event_5_it_says_nothing_and_without_the_layer_too`

### STU-130 Switches 19 and 29 are the line on and Let's Go mode; variable 19 its count

Both ways; variable 19 read as it is set, on a new game and on a load; a
new game turns the line off, as switch 19 starts.

- **Given** variable 19 at 2, **when** switch 29 turns on, **then**
  nobody follows until one is chosen.

Tests: `tests/studio/follow_me_words_test.gd::test_switches_19_and_29_are_the_line_and_let_s_go_variable_19_its_count`

### STU-201 A game made of a Studio project binds Studio's switches and variables as a Studio project does

A game whose events run Studio's scripts (its script context Studio's or
made from it), not a Studio project itself, gets the same bindings
(STU-214): its imported events turn switch 19 on and set variable 19, and
the line follows; they read the clock, the gender, the Pokédex's counts,
and the action key dives or shakes a tree. The layer takes them back when
it stops: switch 19 the story's own again, talking to the line's Pokémon,
diving, the paths' costs and the saved games no longer its.

- **Given** a game whose context is made from Studio's, **when** a new
  game starts, **then** the line is off and follows the party; switch 19
  on and variable 19 at 2, **then** it is on and two follow; switch 7 off
  and variable 10 at 9, **then** the clock says 9:00; switch 1 on, **then**
  a girl is played and variable 1 is her id; the layer stopped, **then**
  switch 19 no longer turns the line, and no hook of the layer is left.
- **Given** no context or the engine's own, **when** switch 19 turns on,
  **then** the line is as it was.
- **Given** a Studio project, **then** the layer binds them once; it
  stopped, **then** no binding listens to a new game.

Tests: `tests/studio/module_test.gd::test_in_a_game_made_of_a_studio_project_studio_s_switches_and_variables_are_bound`,
`tests/studio/module_test.gd::test_elsewhere_switch_19_is_only_the_story_s`,
`tests/studio/module_test.gd::test_a_studio_project_binds_the_followers_once_given_back_when_it_stops`

Why: the Sample, made of Studio's sample project, never showed a
follower, and its Timelord (map 019) changed no hour: the bindings came
only with a Studio project's layer, so its events turned on switches and
set variables nothing read.

### STU-214 Variables 1 to 3 are the player's id and the species seen and caught; switch 24 is off after a warp

As the reference keeps them: variable 1 the id of the one played, written
at a new game, on a load and as the gender switch turns; variables 2 and 3
the species seen and caught, any Pokédex, written at each first mark, at a
new game and on a load (a save made before the binding has them right
once loaded); switch 24, Strength in use (common event 12), turned off at
each warp. Released, nothing writes them.

- **Given** one species seen in two forms, **when** another two are
  caught, **then** variables 2 and 3 are 3 and 2.
- **Given** variable 2 at 0 and two species seen, **when** the game is
  loaded, **then** it is 2.
- **Given** a boy played, **when** switch 1 turns on, **then** variable 1
  is the girl's id; off, the boy's.
- **Given** switch 24 on, **when** the player warps, **then** it is off.
- **Given** the bindings released, **when** a species is seen or the
  player warps, **then** nothing is written; no hook nor signal of the
  layer is left.

Tests: `tests/studio/bindings_test.gd::test_variables_2_and_3_count_the_species_seen_and_caught_at_each_mark`,
`tests/studio/bindings_test.gd::test_variables_1_to_3_are_written_at_a_new_game_and_on_a_load`,
`tests/studio/bindings_test.gd::test_variable_1_is_the_id_of_the_one_played_as_the_gender_changes`,
`tests/studio/bindings_test.gd::test_strength_is_off_after_a_warp`,
`tests/studio/bindings_test.gd::test_the_clock_the_dive_and_the_paths_costs_are_bound`,
`tests/studio/bindings_test.gd::test_released_everything_is_given_back`

Why: Prof. Birch (the Sample's map 013) says `\v[2]` and gives his gift by
it: never written, he counted 0. After a first Strength, every boulder
moved with no question asked.

### STU-242 Under switch 47 the party screen offers the Move Reminder, before Follow and Give

The choice of Studio's text 9009:0 on a Pokémon not an egg with a move to
be reminded of (`remindable_moves()`), before the followers' Follow and
Give; taken, the move reminder opens on it (mode 0). Bound alike in a
Studio project and in a game made of one; released, gone.

- **Given** switch 47 off, **when** a Pokémon that has learnt Growl is
  confirmed, **then** no Move Reminder; on, it is offered; not on one with
  nothing to remind, nor on an egg.
- **Given** switch 29 on too, **then** the Move Reminder, then Follow.
- **Given** it taken, **then** the move reminder shows Growl for it.
- **Given** the bindings released, **then** it is not offered.

Tests: `tests/studio/bindings_test.gd::test_under_switch_47_the_party_screen_offers_the_move_reminder_before_follow_and_give`,
`tests/studio/bindings_test.gd::test_released_everything_is_given_back`

Why: the reference's party menu (`BT_Party_Menu_Reminder`); it greys the
choice with nothing to remind, the engine hides it (PTY-007).

### STU-215 After a warp, switch 22 keeps the line's places once, else switch 18 keeps it waiting

The `followers_placed` filter (MVE-138), as the reference's warp ends:
switch 22 (`Env_FM_REP`) on, the line keeps its places beside the player,
and the switch turns off; else switch 18 (`FM_NoReset`) on, the line
waits on the player's cell, and the switch turns off; else as the engine
says. The line turned on again (switch 19), switch 18 on puts it behind
the player inside too, as the reference's, and stays on. Released, the
switches say nothing.

- **Given** switches 22 and 18 on, **when** the line is placed, **then**
  it keeps its places and only switch 22 turns off; placed again, it
  waits and switch 18 turns off; again, it goes behind.
- **Given** switches 18 and 22 on, **when** the line is turned on,
  **then** it goes behind the player, both switches left on; switch 18
  off, as the engine says.

Why: the reference's switch 18 leaves its followers on the cells they had
on the map left; the engine has no such cells on the new map, so they
wait on the player's.

Tests: `tests/studio/follow_me_words_test.gd::test_after_a_warp_switch_22_keeps_the_line_s_places_once_else_switch_18_keeps_it_waiting`,
`tests/studio/follow_me_words_test.gd::test_the_line_turned_on_with_switch_18_on_goes_behind_the_player_inside_too`

### STU-131 In Let's Go mode the party screen offers Follow or Unfollow before Give

Follow (23:164) on a Pokémon not followed, Unfollow (23:165) on the one
followed, none on an egg.

- **Given** switch 29 on, **when** Follow is taken on the first, **then**
  it follows alone and is offered Unfollow.

Tests: `tests/studio/follow_me_words_test.gd::test_in_let_s_go_mode_the_party_screen_offers_follow_or_unfollow_before_give`

### STU-132 With variable 21 above 0, the player's commands move that follower

A route on the player (-1) moves the line's follower `n - 1`, the player
still; with none there, the player. The line follows the player no more
meanwhile (MVE-145), read again on a load.

- **Given** variable 21 at 2, **when** a route steps the player down,
  **then** the second follower steps down and stays there.

Tests: `tests/studio/follow_me_words_test.gd::test_with_variable_21_the_player_s_route_moves_that_follower_instead`,
`tests/studio/follow_me_words_test.gd::test_while_variable_21_is_set_the_line_does_not_follow_the_player`

### STU-410 Variable 18 has the project's actors from the second on follow, before the Pokémon

Each shows its character sheet, or the one a Change Actor Graphic gave
it, kept with the game. An actor the project has not is passed over; one
with no sheet has its place in the line, unseen. Read again on a new game
and on a load.

- **Given** actors 2 and 3 with their sheets, **when** variable 18 is 2,
  **then** both walk before the party's Pokémon; at 1, the first stays;
  an event gives actor 2 another sheet, **then** it shows it, after a load
  too.

Tests: `tests/studio/follow_me_words_test.gd::test_variable_18_has_the_project_s_actors_from_the_second_follow_before_the_pokemon`,
`tests/studio/events_test.gd::test_money_the_battles_music_and_the_player_s_graphic_are_the_engine_s`

### STU-411 A game made of a Studio project keeps its actors and their sheets

The import writes each actor's sheet name in `res://studio/actors.json`
and copies the sheets the project has.

- **Given** a game with no `Actors.rxdata`, its actors kept by the
  import, **when** variable 18 is 1, **then** actor 2 follows with its
  sheet.

Tests: `tests/studio/follow_me_words_test.gd::test_a_game_made_of_the_project_reads_its_actors_from_the_import`,
`tests/studio/maps_data_test.gd::test_the_sheets_of_the_project_s_actors_are_copied_for_the_line`

### STU-412 Variable 20 has the other party's Pokémon follow after the player's

The other party: the Pokémon set aside under no name (`steal_pokemon`,
`empty_and_save_party`). The first able to fight, as many as the variable
says, followed again as that party changes.

- **Given** variables 19 and 20 at 1, **when** a script takes two of the
  party away, **then** one of them follows after the player's; given back,
  **then** none does.

Why: the reference takes the first places and drops the fainted; here
the first able are counted, as the party's (MVE-119).

Tests: `tests/studio/follow_me_words_test.gd::test_variable_20_has_the_other_party_s_follow_after_the_player_s`

### STU-413 Studio's `follow_me` words set the line and reach each follower

`enabled`, `human_count`, `pokemon_count`, `other_pokemon_count`,
`selected_follower` (0 to the line's size) and `lets_go_mode` read and set
the switches and variables above. `get_follower(i)` (the player when none
is there), `each_follower(block)`, `is_player_follower(character)`,
`human_entities()`, `other_pokemon_entities()`,
`set_player_follower_particles(shown)`; `set_positions(places)` puts each
on its column and row, facing its direction, until its leader steps
(MVE-147). `save_follower_positions()` and
`reload_position_after_battle()` have nothing to do: the line keeps its
places through a battle.

- **Given** three in line, **when** `selected_follower = 9`, **then** it is
  3; `set_positions([[2, 3, 6], [4, 4, 8]])`, **then** the first stands on
  (2, 3) facing right and the second on (4, 4) facing up.

Tests: `tests/studio/follow_me_words_test.gd::test_the_follow_me_words_set_the_line_and_reach_each_follower`

## Studio's script words

The words below run in events' scripts with the layer installed; the
others are on the events', the Pokémon's and the trainers' pages.

### STU-160 A Pokémon's `character_name` names its sheet among the game's characters, shiny or female first

As the reference's: its form's shiny female sheet, shiny one, female one,
then its own, the first given; none, "000". `set_appearance` shows it,
as the player's team's script sets three events' looks.

- **Given** a form with no sheet, **then** "000"; given its own, female
  and shiny sheets, **then** "479"; female, "479f"; shiny female, "479s";
  given the shiny female one too, "479sf"; a sheet loaded, its file's
  name.
- **Given** a Pokémon kept in `user_data`, **when**
  `ge(4).set_appearance(user_data.value("player_team.0").character_name)`
  runs, **then** event 4 shows the sheet.

Tests: `tests/studio/script_context_user_data_test.gd::test_a_pokemon_s_character_name_its_shiny_or_female_sheet_first_else_000`,
`tests/studio/script_context_user_data_test.gd::test_a_kept_pokemon_s_sheet_shows_on_an_event`

### STU-073 `event_calling` tells whether an event starts by calling a common event

Comments and switches before the call do not count; a message does.

- **Given** event 4 calling common event 4 after a comment and switches,
  **when** asked, **then** yes; for common event 3, an event that says
  something first, one with no call or no event, no.

Tests: `tests/studio/script_context_test.gd::test_event_calling_tells_whether_an_event_starts_by_calling_a_common_event`,
`tests/studio/event_words_test.gd::test_event_calling_reads_an_event_by_its_number`

### STU-074 Text variables and plural branches fill messages until reset

- **Given** `[TEAM]` set to "Fire" and `[PKM1]` to 7, **when** "{team}
  {pkm1}" is formatted, **then** "Fire 7"; with `[PKM1]` unset, "Fire
  {pkm1}".
- **Given** plurals set on for value 7 only, **then** only its branch
  takes its plural; reset, variables and plurals are cleared.

Tests: `tests/studio/script_context_test.gd::test_text_variables_fill_messages_until_reset`,
`tests/studio/script_context_test.gd::test_coded_variables_and_plural_branches_as_messages_name_them`

### STU-159 `text.NUMXR` gives every number code its value, until reset

The reference's `Text::NUMXR` is a pattern matching every
`[VAR NUMn(000i)]`: set to a value, every number code of a message says
it. Here `NUM1` to `NUM7`, each index 0 to 7 (`{num1_0}` to `{num7_7}`),
as the importer writes them; `reset_variables()` and
`unset_variable(text.NUMXR)` take them all back.

- **Given** `text.set_variable(text.NUMXR, 1250)`, **when** the daycare's
  "costs {num5_1} $" is formatted, **then** "costs 1250 $"; `{num1_0}`
  and `{num7_7}` say 1250, `{num8_0}` and `{num1_8}` stay.
- **Given** the variables reset, **when** the next message is formatted,
  **then** `{num5_1}` stays.
- **Given** `NUMXR` and `[TEAM]` set, **when** `NUMXR` is unset, **then**
  the number codes stay, `{team}` says "Fire".

Tests: `tests/studio/script_context_test.gd::test_numxr_gives_every_number_code_its_value_until_reset`

### STU-075 `choice` asks with the next message into its variable; `ext_text` reads a dialog line by its key

A choice's value is its place from 1; Studio's colour codes are the
engine's colours (STU-271); a line with no key is that line of Studio's texts, in the
language shown, or `{text:file:line}` without the layer.

- **Given** `choice(26, -1, …)` then "Where?", **when** cancel, down and
  accept are pressed, **then** the choices showed with "Where?" and
  variable 26 is 2.
- **Given** `ext_text(3, 147)` with the key `dialogs.3.147`, **then**
  "South"; `ext_text(3, 148)` with none, `{text:3:148}`; with the layer
  and Studio's line 148 "North/Nord", "North", and "Nord" in French.

Tests: `tests/studio/script_context_test.gd::test_a_choice_asked_by_the_next_message_into_its_variable`,
`tests/studio/script_context_test.gd::test_ext_text_reads_studio_s_own_text_when_the_game_has_no_key`

### STU-076 Studio's berry tree words are the engine's on this event

- **Given** `init_berry(19, 12, &"oran_berry", 3)`, **when** the tree is
  read, **then** stage 3, number 155, tag "Oran"; after 240 minutes,
  `take_berries` gives 2 to the bag and the tree is empty; a bag too full
  takes none and the tree keeps them; `plant_berry(0, 155)` plants an Oran
  Berry.
- **Given** `choose_berry`, **then** the bag opens on its berries to
  plant; accept gives Studio's number 155, cancel −1.

Tests: `tests/studio/script_context_test.gd::test_studio_s_berry_trees_are_the_engine_s_on_this_event`,
`tests/studio/script_context_test.gd::test_choosing_a_berry_opens_the_bag_on_its_berries_studio_s_number_or_none`

### STU-077 Studio's bag words change and count it silently; past its limit they refuse and report it

- **Given** `bag.add_item` by symbol and by number, **when** run, **then**
  the counts are right, `remove_item` with no count removes all, and no
  box shows.
- **Given** 100 Stardust past the limit, **then** none is added and the
  report says "WARN stardust x100 does not fit in the bag".

Tests: `tests/studio/script_context_party_test.gd::test_studio_s_bag_is_changed_and_counted_silently_by_symbol_or_number`,
`tests/studio/script_context_party_test.gd::test_studio_s_bag_refuses_past_its_limit_and_says_so_in_the_log`

### STU-078 A bag locked by Studio's scripts hides the menu's bag

- **Given** `bag.locked = true`, **when** the menu is shown, **then** it
  has no bag and the story's `bag_locked` flag is set; `false` clears it.

Tests: `tests/studio/script_context_party_test.gd::test_a_bag_locked_by_studio_s_scripts_hides_the_menu_s_bag_until_unlocked`

### STU-107 Studio's Pokédex words mark a species seen, tell one caught, show a Pokédex, take one and count the species seen and caught

`pokedex.mark_seen(id, form, forced)` marks it while switch 100 is on and
the species is in the Pokédex shown or switch 99 is on, at any time when
forced. `pokedex.creature_caught(id, form)` tells whether it was caught,
any form unless one is given. `pokedex.variant = id` shows that Pokédex and gives it to the
player; an unknown one changes nothing. `pokedex.delete_seen_variant(id)`
takes one, the last left. `pokedex.pokemon_seen()` counts the species
seen in every Pokédex. `pokedex.creature_caught_count(id)` tells how many
of a species were caught, `pokedex.set_creature_caught_count(id, count)`
sets it.

- **Given** switch 100 off, **when** Latios is marked seen forced, form 1,
  **then** its form 1 is seen; Rattata, not forced, is not.
- **Given** switch 100 on and the regional Pokédex shown, **when** Latias,
  not in it, is marked seen, **then** it is not, until switch 99 is on.
- **Given** Latios's form 1 caught and Latias only seen, **then**
  `creature_caught` is true for Latios and its form 1, false for its form 0
  and for Latias.
- **Given** the variant set to `tower_dex`, **then** it is shown and the
  player has the regional one and it; the regional one deleted, it alone.
- **Given** Latias, Latios and Rattata seen, **then** `pokemon_seen()` is 3.
- **Given** one Latios caught, **then** `creature_caught_count` is 1; set
  to 4, it is 4.

Tests: `tests/studio/script_context_pokedex_test.gd::test_a_species_forced_is_seen_with_the_pokedex_off_or_out_of_the_one_shown`,
`tests/studio/script_context_pokedex_test.gd::test_a_species_not_forced_needs_the_pokedex_on_and_in_the_one_shown_or_switch_99`,
`tests/studio/script_context_pokedex_test.gd::test_the_variant_shown_becomes_the_player_s_an_unknown_one_changing_nothing`,
`tests/studio/script_context_pokedex_test.gd::test_a_variant_deleted_leaves_the_player_s_list_but_not_the_last`,
`tests/studio/script_context_pokedex_test.gd::test_a_species_caught_is_told_any_form_or_one`,
`tests/studio/script_context_pokedex_test.gd::test_the_species_seen_are_counted_in_every_pokedex`,
`tests/studio/script_context_pokedex_test.gd::test_the_species_caught_are_counted_and_set`

Why: `seen_variants.delete_if` becomes `delete_seen_variant`, a script's
list being a copy.

Why: Better than the reference: the player's last Pokédex stays, where the
reference may take it and leave none to show.

### STU-320 Switch 100 turns the Pokédex on; switch 99 opens every species, the national Pokédex shown

`pokedex.enable()`, `disable()` and `enabled()` are Studio's switch 100.
`pokedex.national = true` sets switch 99 and shows the national
Pokédex, the player's last; `false` clears the switch, takes the national
Pokédex back and shows the player's first. `creature_unlocked(id)` holds
for a species of the Pokédex shown, or any with switch 99 or the
national one shown.

- **Given** a new game, **when** the Pokédex is enabled then disabled,
  **then** switch 100 is set then cleared.
- **Given** the regional Pokédex, **when** `national` is set on, **then**
  switch 99 is set, the national Pokédex the player's and shown, Latias
  open; set off, the switch cleared, only the regional one, shown.

Tests: `tests/studio/pokedex_script_words_test.gd::test_the_pokedex_on_and_off_by_switch_100`,
`tests/studio/pokedex_script_words_test.gd::test_national_opens_every_species_and_shows_the_national_one_off_takes_it_back`

### STU-321 A species is marked caught when open, taken back by form or whole, its forms told as bits

`pokedex.mark_captured(id, form := 0)` marks a species open (STU-320)
caught, the Pokédex on or off. `unmark_captured(id, form := -1)` takes a
form back, or every form, the species still seen; `unmark_seen(id, form
:= -1)` takes it from what was seen and caught (DEX-050). `has_seen` and
`has_captured` ask with a form or not; `form_seen` (`get_forms`) and
`form_caught` give one bit per form. `pokemon_seen()` and
`pokemon_captured()` count every species.

- **Given** Latias out of the Pokédex shown, **when** marked caught,
  **then** nothing; Rattata's form 2 is caught with the Pokédex off.
- **Given** Rattata seen in forms 0 and 2 and caught in 2, **when**
  asked, **then** forms seen 5, caught 4; form 2 uncaught, still seen;
  form 0 unseen, form 2 left; every form unseen, not seen.

Tests: `tests/studio/pokedex_script_words_test.gd::test_a_species_marked_caught_when_open_taken_back_by_form_or_whole`

### STU-322 The species defeated and caught are counted while the Pokédex is on; a Pokédex's own counted

`increase_creature_fought(id)` (`pokemon_fought_inc`),
`set_creature_fought(id, count)` and `increase_creature_caught_count(id)`
(`pokemon_captured_inc`) count only while switch 100 is on;
`creature_fought(id)` reads it. `variant_creature_seen(dex := "")` and
`variant_creature_caught` count a Pokédex's species, the one shown with
none, an unknown one 0.

- **Given** the Pokédex off, **when** Rattata is defeated and caught,
  **then** nothing is counted; on, twice each, Latias set to 4.
- **Given** Rattata caught, Latias seen and Latios caught, **when** the
  regional and tower Pokédexes are counted, **then** 1 and 1, 2 and 1; an
  unknown one, 0.

Tests: `tests/studio/pokedex_script_words_test.gd::test_the_species_defeated_and_caught_counted_while_the_pokedex_is_on`,
`tests/studio/pokedex_script_words_test.gd::test_the_species_of_a_pokedex_seen_and_caught_counted`

### STU-198 A script shows a species' Pokédex page alone with `show_pokemon`, the list waiting

`show_pokemon(id, form)` takes a species' symbol or national number and a
form; `show_pokemon(pokemon)` a Pokémon, its form and gender. The list
waits until the page closes, then two frames. An unknown species is
logged, nothing shown.

- **Given** `show_pokemon(381, 1)`, **then** Latios's page alone, form 1;
  closed, the list goes on two frames later.
- **Given** a female Latias of form 1 in the party, **when**
  `show_pokemon(actors.at(0))` runs, **then** form 1, female; Rattata by
  its symbol; Mew, unknown, logged and the list goes on.

Tests: `tests/studio/script_context_pokedex_test.gd::test_show_pokemon_shows_a_species_page_alone_the_list_waiting_then_two_frames`,
`tests/studio/script_context_pokedex_test.gd::test_show_pokemon_of_a_pokemon_shows_its_form_and_gender_an_unknown_species_logged`

### STU-079 The player hands its Pokémon over and takes them back on its Pokémon centre sheet

With no such sheet, the player does not pose and it is reported.

- **Given** the player giving its Pokémon, **when** ticks pass, **then**
  it plays the pose sheet's frames facing down, turns left, then stands
  facing up, off the pose sheet.
- **Given** no Pokémon centre sheet, **then** "WARN not handled yet: the
  player's Pokémon centre pose (no pokecenter sheet)".

Tests: `tests/studio/script_context_characters_test.gd::test_the_player_hands_its_pokemon_over_and_takes_them_back_on_its_pokecenter_sheet`

### STU-080 The trainer's gender, name and the player's look are set as Studio's scripts set them

The gender is switch 1; `set_appearance_set` on the player gives the
sheets found for each gender.

- **Given** `game_trainer.define_gender(true)` and the name "Lyra",
  **when** read, **then** a girl named Lyra and switch 1 on;
  `set_gender(false)` turns it off.
- **Given** walking sheets for both and a running one for the girl,
  **when** the player's look is set to "player", **then** the boy walks
  and the girl walks and runs; on an event, nothing.

Tests: `tests/studio/script_context_characters_test.gd::test_the_trainer_and_the_player_s_look_as_studio_s_scripts_set_them`

### STU-081 Studio's surfing words are the ride's: the player enters it, another character swims

`gp.enter_in_surfing_state` surfs the player onto the water ahead, the
ride's surf with its step; `set_surfing` on the player changes nothing
(its surfing is the ride's), on another character it swims;
`leave_surfing_state` does nothing, the engine ending surfing on land;
`move_forward` steps the way the character faces, nothing while it moves.

- **Given** the player on a shore facing water, **when** a script calls
  `gp.enter_in_surfing_state()` then `gp.move_forward()`, **then** it
  surfs and takes one step, onto the water; `gp.surfing()` holds.
- **Given** an event, **when** `set_surfing` is called on it, **then** it
  swims and `surfing()` holds for it.

- **Given** the player surfing into the shore with the landing event 10,
  **when** its words run, `leave_surfing_state`, `gm.autoplay`,
  `move_forward`, **then** it steps ashore on foot, the ride's music role
  cleared.

Tests: `tests/studio/surfing_words_test.gd::test_the_player_enters_surfing_onto_the_water_ahead_another_character_swims`,
`tests/studio/surfing_words_test.gd::test_a_step_forward_goes_the_way_the_character_faces`,
`tests/studio/surfing_words_test.gd::test_studio_s_landing_event_brings_the_player_ashore_on_foot`

### STU-082 The Pokémon using a move on the map is the one chosen in the party menu if it knows the move, else the first knowing it

`pokemon_party.has_skill(move)` holds if a party member, not an egg, knows
the move; with `true`, it is the first one's index, false if none.
`pokemon_index(:has_skill, move)` gives variable 43 if that Pokémon is in
the party, not an egg, and knows the move, else that index; -1 if none.
Another method gives variable 43 unless below 0 or never set, else -1,
reported.

- **Given** the second Pokémon knowing Surf and variable 43 at -1,
  **when** `pokemon_index(:has_skill, :surf)`, **then** 1; with variable
  43 at 0, the first not knowing Surf, still 1; for Fly, -1.
- **Given** both knowing Surf, **then** variable 43 at 1 gives 1, and at 6,
  past the party's end, 0.
- **Given** an egg knowing Surf first and variable 43 never set, or at 0
  (the egg), **then** the index is the first Pokémon after it knowing Surf.

Tests: `tests/studio/surfing_words_test.gd::test_the_party_knowing_a_move_its_first_one_and_the_pokemon_chosen_knowing_it`,
`tests/studio/surfing_words_test.gd::test_an_egg_knowing_the_move_is_left_out_and_no_pokemon_is_chosen_before_the_menu`

Why: the reference counts an egg, which could then surf, and reads
variable 43 never set as 0, the first Pokémon, knowing the move or not.
It also keeps variable 43 from any earlier choice in the party menu: after
a tutor taught Whirlpool to a Pokémon chosen there, walking into water had
that Pokémon surf without knowing Surf.

### STU-083 A Pokémon's name is said in messages; the field move bar shows it, the script waiting

`text.set_pknick(pokemon, n)` fills `[VAR PKNICK(000n)]` with its name
(a Pokémon or a text) until the variables are reset.
`await hm_bar_animation_on_map(pokemon)` shows the field move bar; with no
Pokémon, nothing, and no wait.

- **Given** Lapras and Seel nicknamed Splash, **when** both are set at 0
  and 1, **then** messages say "Lapras Splash".
- **Given** the bar shown for Seel, **then** the script goes on only once
  it closes.

Tests: `tests/studio/surfing_words_test.gd::test_the_pokemon_s_name_said_in_messages_by_its_index`,
`tests/studio/surfing_words_test.gd::test_the_field_move_bar_shows_the_pokemon_and_the_script_waits`

### STU-084 `gm.autoplay` plays the map's sounds again; the player's look takes its surf and bike sheets

`set_appearance_set` reads `<base>_<m|f>_surf` for surfing,
`_cycle_roll` for both bikes moving and `_cycle_stop` for both standing,
`_cycle_roll_to_wheel` for the Acro Bike rearing up (`wheelie_start`) and
`_cycle_wheel` on its back wheel (`wheelie`), as the reference names them;
the import copies them with the walk's.

- **Given** a script calling `gm.autoplay()`, **then** the audio plays
  the map's sounds again.
- **Given** the sheets `hero_m_walk`, `_surf`, `_cycle_roll`,
  `_cycle_stop`, `_cycle_roll_to_wheel` and `_cycle_wheel`, **when** the
  look is set to "hero", **then** the boy has the walk, the surf, the bike
  and Acro Bike sheets, their standing ones and the two wheelie ones.

Tests: `tests/studio/surfing_words_test.gd::test_the_map_plays_its_sounds_again`,
`tests/studio/surfing_words_test.gd::test_the_look_takes_studio_s_surf_and_bike_sheets_for_the_rides`,
`tests/studio/events_test.gd::test_money_the_battles_music_and_the_player_s_graphic_are_the_engine_s`

### STU-200 A loaded game's look takes its appearance set's sheets again

Where Studio's scripts run (a Studio project, or a game made of one), the
Studio layer's `save_upgrade` hook: a saved look whose boy walks with
`characters/<base>_m_walk` (or whose girl walks with `<base>_f_walk`) in
the `wildgrass/paths/graphics` folder takes each sheet of `<base>` there
is that it lacks, as `set_appearance_set(base)` names them (a sheet saved
stays), and the story keeps `<base>` as its appearance set. A look of other sheets, or of another base than the
story's, is left as saved.

- **Given** a game saved with the look `hero_m_walk` and `hero_m_run`, and
  `hero_m_surf` among the game's characters, **when** it is loaded,
  **then** the boy surfs with `hero_m_surf`, and the story keeps `hero`.
- **Given** a look walking with another picture, or the story keeping
  `knight` for a `hero` look, **then** the look is left as saved; a `hero`
  look running with another picture keeps it.
- **Given** a game whose events run no Studio script, **then** no such
  hook; the layer stopped, it is taken away.

Tests: `tests/studio/player_look_upgrade_test.gd::test_an_older_look_takes_the_sheets_of_its_walk_s_appearance_set`,
`tests/studio/player_look_upgrade_test.gd::test_the_look_of_the_appearance_set_kept_takes_its_sheets_too`,
`tests/studio/player_look_upgrade_test.gd::test_a_girl_s_walk_alone_gives_the_appearance_set`,
`tests/studio/player_look_upgrade_test.gd::test_a_sheet_saved_stays_only_those_lacking_are_found`,
`tests/studio/player_look_upgrade_test.gd::test_another_look_or_another_base_than_the_story_s_is_left_as_saved`,
`tests/studio/player_look_upgrade_test.gd::test_a_game_loaded_keeps_its_look_s_appearance_set_in_the_story`,
`tests/studio/module_test.gd::test_where_studio_s_scripts_run_a_loaded_game_s_look_is_found_again`

Why: the reference finds the player's sheets from its appearance set at
each change of state; a saved game keeps the sheets themselves, so a game
saved before a ride's sheet was taken up surfed with its walk's, no mount
under it.

### STU-085 Studio's bike words are the ride's, the player's alone

`gp.cycling` holds while the player rides a bike, the Acro Bike too;
`enter_in_cycling_state` and `enter_in_acro_bike_state` get it on them;
`leave_cycling_state` and `leave_acro_bike_state` get it off, refused
while held on it, silent on foot. On another character they do nothing.

- **Given** an event, **when** a script gets it on the bike, **then** the
  player stays on foot; `gp.enter_in_cycling_state()` gets the player on
  the bike, `gp.cycling()` holds, `ge(4).cycling()` does not; leaving it,
  on foot.
- **Given** the player on the Acro Bike, **then** `gp.cycling()` holds,
  and `leave_acro_bike_state` gets it off.
- **Given** the player held on the bike, **when** a script leaves it,
  **then** it stays on; released, it gets off.
- **Given** the player on foot, or surfing, **when** a script leaves
  the bike, **then** it stays as it is and nothing is logged.

Tests: `tests/studio/bike_words_test.gd::test_the_player_gets_on_the_bike_and_off_it_another_character_never`,
`tests/studio/bike_words_test.gd::test_the_acro_bike_is_cycling_too_and_left_as_the_bike`,
`tests/studio/bike_words_test.gd::test_held_on_the_bike_the_player_stays_on_it`,
`tests/studio/bike_words_test.gd::test_leaving_the_bike_on_foot_or_surfing_logs_nothing`

### STU-140 The player climbs a rocky wall as the reference's climbing states

`gp.enter_in_climbing_up_state` and `enter_in_climbing_down_state` hold
the player's look's `climb_up` or `climb_down` (Studio's `_rockclimb_up`
and `_rockclimb_down` sheets), its steps at the reference's speed 5 (a
step in 4 frames: 15 cells a second), over its bike's. On a bike it stays
on it, as the reference's, which goes back to its ride's state.
`leave_climbing_state` lets it go, back to its walk's or ride's sheet and
pace; the shadow stays as the script set it, as the reference's. On
another character they do nothing; leaving without climbing changes
nothing.

- **Given** an event, **when** a script makes it climb, **then** nothing
  holds; `gp.enter_in_climbing_up_state()` holds `climb_up` at 15,
  `enter_in_climbing_down_state()` `climb_down`; left, nothing, at 3.75.
- **Given** the player on the bike, **when** it climbs, **then** at 15,
  still on the bike; left, at the bike's pace.
- **Given** the shadow hidden by the script and a sheet an event gave,
  **when** a script leaves the climb, **then** both stay, at 3.75.
- **Given** a look set from `hero`, **then** `hero_m_rockclimb_up` and
  `hero_m_rockclimb_down` are its `climb_up` and `climb_down`, and a list
  setting `player` copies them with the others.

Tests: `tests/studio/climb_words_test.gd::test_the_player_climbs_up_or_down_at_the_reference_s_speed_5_another_character_never`,
`tests/studio/climb_words_test.gd::test_on_a_bike_it_climbs_at_the_climb_s_pace_then_rides_on`,
`tests/studio/climb_words_test.gd::test_leaving_keeps_the_script_s_shadow_and_without_a_climb_changes_nothing`,
`tests/studio/surfing_words_test.gd::test_the_look_takes_studio_s_climbing_and_fishing_sheets`,
`tests/studio/events_test.gd::test_money_the_battles_music_and_the_player_s_graphic_are_the_engine_s`

### STU-141 `gm.system_tag_here` reads a cell's system tag from the map's origin

`gm.system_tag_here(x, y, SystemTags.RClimb)` holds if the current map's
cell (`x`, `y`) has that tag (the tile data `system_tag`).

- **Given** a rocky wall on (3, 4), **when** a script asks, **then** it
  holds there for `RClimb`, not on (4, 4), not for `TGrass`.

Tests: `tests/studio/climb_words_test.gd::test_a_cell_s_system_tag_is_read_from_the_map_s_origin`

### STU-142 `particles.add_particle` plays a particle on a character's cell

`particles.add_particle(gp, :rock_climb)` shows the particle on the cell
the character stands on (`Wildgrass.particles.show()`); anything but a
character shows nothing.

- **Given** the particle `rock_climb`, **when** a script adds it on `gp`,
  then on a number, **then** one shows, on the player's cell.

Tests: `tests/studio/climb_words_test.gd::test_a_particle_plays_on_the_character_s_cell`

### STU-143 The player fishes as the reference's fishing states

`gp.enter_in_fishing_state` holds the player's look's `fish` (`surf_fish`
while it surfs; Studio's `_fish` and `_surf_fish` sheets) and plays its
drawings 0, 1, 2, 3, one each 6 frames of 60 a second, the last held. On
foot, the player gets off its bike and stands 8 of Studio's screen units
lower (`offset_screen_y`, a quarter of a cell); surfing, it floats as it
is. `leave_fishing_state` plays 3, 2, 1, 0, one each 6 frames, then lets
the state go, back to its walk's or its surf's (the bike stays put away),
and stands the player at its cell (`offset_screen_y` 0), as the
reference's. A map change meanwhile changes nothing; a new game lets the
pose go and stands the player at its cell. On another character they do
nothing; leaving without fishing changes nothing.

- **Given** the player on foot, **when** a script fishes, **then** `fish`,
  4 px lower, its drawings 0, 1, 2, 3 at ticks 0, 6, 12, 18, 3 kept;
  left, 3, 2, 1, 0 at ticks 0, 6, 12, 18, then at tick 24 the walk, at
  its cell.
- **Given** the player surfing or on the bike, **when** it fishes and
  leaves, **then** `surf_fish` then the surf; off the bike, then the walk.
- **Given** a look set from `hero`, **then** `hero_m_fish` and
  `hero_m_surf_fish` are its `fish` and `surf_fish`.

Tests: `tests/studio/fishing_words_test.gd::test_on_foot_it_fishes_lower_its_drawings_0_to_3_each_6_frames_the_last_held`,
`tests/studio/fishing_words_test.gd::test_surfing_it_fishes_on_its_surf_fish_sheet_where_it_floats_then_surfs_on`,
`tests/studio/fishing_words_test.gd::test_on_a_bike_it_gets_off_to_fish_and_leaving_walks_on`,
`tests/studio/fishing_words_test.gd::test_another_character_never_fishes_and_leaving_unfished_changes_nothing`,
`tests/studio/fishing_words_test.gd::test_a_new_game_mid_pose_lets_it_go_and_stands_the_player_at_its_cell`,
`tests/studio/fishing_words_test.gd::test_a_map_change_mid_pose_keeps_it_and_the_leave_still_stands_it_up`,
`tests/studio/surfing_words_test.gd::test_the_look_takes_studio_s_climbing_and_fishing_sheets`

### STU-144 The action key with nothing answering dives, as the reference's common event 29

In a Studio project, the action key that no event answers runs common
event 29 (`DIVE`) when the player stands on terrain tag 6 whose system tag
is `TSea` or `TUnderWater`, surfing or not, or surfs over `TUnderWater`
off a bridge. It answers before the ride's surf (the reference's order:
dive, headbutt (STU-205), surf); a project without common event 29 never
dives.

- **Given** the player surfing over under water, **when** the action key
  is pressed, **then** common event 29 runs; on foot, on a bridge or over
  the sea, it does not.
- **Given** terrain tag 6 on the sea or under water, **when** the action
  key is pressed, surfing or not, **then** common event 29 runs; on the
  ground, or for another character, it does not.
- **Given** an event in front answering the key, **then** it alone runs.
- **Given** no common event 29, **then** nothing runs; with it, the
  `interact` filters after it see the key answered.

Tests: `tests/studio/dive_test.gd::test_surfing_over_under_water_the_action_key_runs_common_event_29`,
`tests/studio/dive_test.gd::test_on_terrain_tag_6_the_sea_or_under_water_the_player_dives_surfing_or_not`,
`tests/studio/dive_test.gd::test_an_event_answering_the_key_wins`,
`tests/studio/dive_test.gd::test_it_runs_before_the_ride_s_surf_and_without_common_event_29_never`

### STU-205 Facing a headbutt tree, the action key with nothing answering runs common event 20

In a Studio project, the action key that no event answers, when the
player does not dive (STU-144) and faces a cell of system tag HeadButt
(388, `headbutt`), runs common event 20 (`HEADBUTT`), before the ride's
surf, as the reference; a project without common event 20 never does.

- **Given** a headbutt tree in front of the player, **when** the action
  key is pressed, **then** common event 20 runs; without it, nothing;
  turned away from the tree, or standing on it, nothing.
- **Given** terrain tag 6 on the sea under the player and a tree in front,
  **then** the dive's common event 29 runs.
- **Given** another character facing the tree, **then** nothing runs.

Tests: `tests/studio/dive_test.gd::test_facing_a_headbutt_tree_the_action_key_runs_common_event_20_after_the_dive`

### STU-206 `honey_tree_event(id)` is the reference's honey tree: the scent, the Honey offered, the Pokémon fought

With a Pokémon in tree `id`, `wg.honey_tree.slathered` is said; once it
may be fought, it comes out for a wild battle once the script ends (as
`call_battle_wild`) and the tree is empty again. Otherwise, or with none
there (`wg.honey_tree.sweet_scent` said first), a player with the
`encounters` config's `honey_item` is asked `wg.honey_tree.slather`: yes
takes one and slathers the tree (ENC-062).

- **Given** no Pokémon and no Honey, **when** the tree is visited,
  **then** only the scent is said.
- **Given** two Honey, **when** no is answered, **then** both are kept;
  yes, one is taken and the tree slathered now.
- **Given** Heracross in tree 2, not ready, **when** it is visited,
  **then** the bark is said and
  the Honey offered again; ready, the bark is said, Heracross comes out
  and the tree is empty, the Honey kept.

Tests: `tests/studio/honey_tree_words_test.gd::test_with_no_pokemon_the_scent_is_said_and_without_honey_nothing_is_asked`,
`tests/studio/honey_tree_words_test.gd::test_with_honey_no_keeps_it_yes_slathers_the_tree_with_one`,
`tests/studio/honey_tree_words_test.gd::test_a_pokemon_not_ready_is_said_and_the_honey_offered_again_ready_it_comes_out`

Why: the reference's `Interpreter#honey_tree_event`, its messages its
own (no Studio line).

### STU-207 The import lays the game's extras over what it writes: a zone's fields, a map's own events, an event's pages, a config's fields, its pictures and credits

Feature 42. `res://studio/extras/extras.json` (version 1) names, per
zone, fields and their values as Godot writes them; per map, event scenes.
`write_zones` sets the fields on each zone it writes; `import_map` puts
each event among the map's events, its own nodes and pages, marked
`import_extra`, and gives an event of Studio's, by its number, the pages of
an event scene (`pages`), the rest of it Studio's. A config the import adds
Studio's fields to (`movement`, `battle`, `nuzlocke`, `ride`, `particles`,
`reflections`, `lights`, `pokedex`, `options`, `dialogue`, `look`) gets the fields `configs` names for it over Studio's; the look's `frames` are then the dialogue's too. Each import alike.
A picture the game has at a path `pictures` names (`*`: any characters)
stays when `import_maps.gd` copies Studio's; the game's `credits` come
before Studio's in `credits.json`.
Left out and noted: a zone the project has not, a field a zone has not, a
value of another type, a scene that is no event, a number an event of the
map has, another version, a file that is no object. No file: nothing.

- **Given** zone 2's weather, position, an unknown field and a wrong type,
  and zone 9, **when** the zones are written twice, **then** zone 2 has
  the rain at (3, 4), its banner Studio's, and both times the three left
  out are noted.
- **Given** two event scenes numbered 1000 and a missing one for map001,
  **when** it is imported twice, **then** it has one, its script kept,
  marked, its page its own; the second and the missing one noted.
- **Given** pages for map001's event and for 998, which it has not,
  **when** it is imported, **then** the event keeps its number and runs
  those pages; 998 is noted.
- **Given** the `movement` config's `stairs_factor` 0.8, **when** the paces
  are imported twice, **then** it is 0.8, the rest Studio's.
- **Given** the `look`'s `frames` and `message_kits`, **when** the look is
  written twice, **then** both are the game's, the folders Studio's, and
  the dialogue's frames are the game's.
- **Given** `back_*.png` among the `pictures`, the game's own `back_cave`
  and none for `back_sea`, **when** the look and the events' pictures are
  imported twice, **then** `back_cave` is the game's, `back_sea` and
  `ground_cave` Studio's.
- **Given** the game's `credits`, **when** the credits are imported twice,
  **then** they come once, before Studio's.
- **Given** no file, **then** nothing; version 2 or `[1]`, **then** left
  out, noted.

Tests: `tests/studio/extras_test.gd::test_a_zone_s_fields_are_laid_over_studio_s_each_import_the_wrong_ones_left_out`,
`tests/studio/extras_test.gd::test_a_map_gets_the_extras_events_as_its_own_once_each_import_a_taken_number_left_out`,
`tests/studio/extras_test.gd::test_an_event_of_studio_s_runs_the_extras_pages_an_unknown_one_noted`,
`tests/studio/extras_test.gd::test_a_config_s_fields_the_extras_name_are_laid_over_studio_s_each_import`,
`tests/studio/message_kit_look_test.gd::test_the_game_s_kits_and_frames_are_kept_through_each_import`,
`tests/studio/extras_test.gd::test_the_pictures_the_extras_name_stay_the_game_s_through_each_import`,
`tests/studio/extras_test.gd::test_an_event_s_picture_the_extras_name_stays_the_game_s`,
`tests/studio/extras_test.gd::test_the_character_sheets_the_extras_name_stay_the_game_s`,
`tests/studio/extras_test.gd::test_extras_of_another_type_keep_no_picture_and_add_no_credits`,
`tests/studio/title_import_test.gd::test_the_game_s_own_credits_come_before_studio_s_each_import`,
`tests/studio/extras_test.gd::test_no_file_adds_nothing_another_version_or_no_object_is_left_out_noted`

Why: a game made from a Studio project adds content of its own (the
Sample's fly points and honey tree) that a fresh import must not lose;
kept in the engine's shapes, not a second format.

### STU-465 The import notes each section and config of the extras it ignores

`extras.json` may name a section the import does not know, one of another
type, or under `configs` a config it writes whole or adds nothing of the
game's to (`bag`, `title`…): each is left out and noted, once an import. A
field named there would otherwise be lost without a word.

- **Given** `species`, `zones` a list, and the configs `bag`, `ride` (2)
  and `movement`, **when** two maps are imported, **then** the first four
  are noted once each, `movement` is not.

Tests: `tests/studio/extras_test.gd::test_each_section_and_config_the_import_ignores_is_noted_once`,
`tests/studio/extras_test.gd::test_extras_of_another_type_keep_no_picture_and_add_no_credits`,
`tests/studio/extras_test.gd::test_the_configs_listed_are_those_the_import_lays_fields_over`

### STU-145 `gp.system_tag` and `gp.terrain_tag` read the character's cell

`gp.system_tag` and `gp.terrain_tag` give the tags of the cell the
character stands on (0 where there is none); `gp.front_system_tag` and
`gm.system_tag_here` read their cells through the same reader.

- **Given** the player on under water of terrain tag 6, facing the sea,
  **when** a script asks, **then** the four words agree; on a cell with
  no tag, both give 0.

Tests: `tests/studio/dive_test.gd::test_a_cell_s_tags_read_by_every_word_alike`

### STU-086 Switches 23, 17, 76, 20, 21, 6 and variables 23 to 25 are the engine's, named by the Studio configs

The reference's switches 23 and 17 (on the bike, the Acro Bike) and 76
(held on it) are the `ride` config's `bike_flags` and `held_flag`; 20 and
21 (fly or dig out of the map) the `map` config's `fly_flag` and
`dig_flag`, read by its `bike_condition`; variables 23 to 25 its
`way_back_values` (RID-034, MAP-059, MAP-060); common event 15 its
`fly_event`, variables 26 to 28 its `fly_values` (MAP-063); switch 6 (the
links off) its `links_off_flag` (MAP-067). The layer gives them as
config sources; the import writes them into `ride.json` and `map.json`:
an imported game runs without the layer.

- **Given** the layer installed, **then** the `ride` config's
  `bike_condition` is `switch_20|switch_21`, its `bike_flags` 23 and 17,
  its `held_flag` 76; the `map` config's flags 20 and 21, its links off
  6, its way back variables 23 to 25, its fly event 15 and variables 26 to
  28.
- **Given** a game's `map.json` with its tile size, **when** the map
  numbers are imported, **then** its tile size stays and the flags and
  values are Studio's; `ride.json` likewise.

Tests: `tests/studio/surfing_test.gd::test_studio_s_surfing_events_are_the_ride_config_s`,
`tests/studio/maps_configs_test.gd::test_the_map_numbers_and_warps_out_go_into_the_game_s_map_config_its_other_fields_kept`,
`tests/studio/maps_configs_test.gd::test_the_surfing_events_go_into_the_ride_config_its_other_fields_kept`

### STU-251 Switch 15 and variable 32 choose a transfer's transition; `to` transfers onto an event

The reference's variable 32 is the `map` config's `transition_value`, 1
the circle and 2 the sweep (MAP-068), and its switch 15 its `zoom_flag`
(MAP-069); the import writes them into `map.json`. `to(map, event,
transition, offset_x, offset_y, direction)` takes the player to the event
numbered or named `event` of the map Studio numbers `map`, plus the offset
(one cell below by default), facing `direction` (2, 4, 6, 8; 0 as it
faces), with no transition: `transition` above 0 sets variable 32, below 0
turns switch 15 on. An event the map lacks is taken as standing on its
first cell, as the reference's, and logged; a map with no number is
logged and the player stays.

- **Given** the layer installed, **then** the `map` config's
  `transition_value` is variable 32, its `transitions` 1 the circle and 2
  the sweep, its `zoom_flag` switch 15; imported, `map.json` has them.
- **Given** event 3, "Nurse", on cell (4, 2) of map 20, **when** a script
  calls `to(20, 3, 1)`, **then** the player is on (4, 3) of map 20 and
  variable 32 is 1; `to(20, "Nurse", -1, 2, 0, 4)`, on (6, 2) facing left,
  switch 15 on.
- **Given** no event "Nobody", **then** `to(20, "Nobody")` lands on (0, 1)
  and logs it; `to(7, 3)` logs map 7 and the player stays.

Tests: `tests/studio/surfing_test.gd::test_studio_s_surfing_events_are_the_ride_config_s`,
`tests/studio/maps_configs_test.gd::test_the_map_numbers_and_warps_out_go_into_the_game_s_map_config_its_other_fields_kept`,
`tests/studio/warp_words_test.gd::test_to_takes_the_player_below_the_event_numbered_with_the_circle`,
`tests/studio/warp_words_test.gd::test_to_finds_the_event_by_its_name_and_turns_the_zoom_on`,
`tests/studio/warp_words_test.gd::test_to_an_event_the_map_lacks_lands_by_its_first_cell_and_is_logged`,
`tests/studio/warp_words_test.gd::test_to_a_map_with_no_number_is_logged_and_stays`

### STU-089 Before flying or an Escape Rope, the player is back on the ground, no more held

`fly_reset_attributes`, the reference's word before flying, an Escape
Rope or Teleport, puts the player back on level 0 and releases its hold
on the bike, which it keeps; surfing ends at once, back on the bike
ridden before it, as the reference's (`WgRideService.take_off()`, PTY-072).
On another character it does nothing.

- **Given** the player on a bridge, held on its bike, **when** an event
  calls it on itself, **then** nothing changes; on the player, it is on
  level 0, not held, still on its bike.
- **Given** the player surfing, the bike ridden before, **when** it is
  called, **then** the player is on the bike.

Tests: `tests/studio/bike_words_test.gd::test_before_flying_the_player_is_back_on_the_ground_not_held_still_on_its_bike`

### STU-090 Studio's hole words are the ride's; its holes are the reference's

`falling_hole_warp` takes the player down the holes of the map shown
(`WgRideService.hole_warp()`), the script waiting until it is there;
`player_move_on_cracked_floor_update` treads where it landed
(`tread()`). On another character they do nothing. Studio's `ride`
config gives the reference's only falling holes: map 7, 35 cells down
itself.

- **Given** the cave's holes leading 3 cells down it, **when** a script
  calls the warp on another character, **then** nothing moves; on the
  player, it is 3 cells down, facing as it faced; treading the cracked
  floor there makes a hole it falls through.

Tests: `tests/studio/bike_words_test.gd::test_the_player_falls_down_the_holes_then_treads_the_cracked_floor_it_lands_on`,
`tests/studio/surfing_test.gd::test_studio_s_surfing_events_are_the_ride_config_s`,
`tests/studio/maps_configs_test.gd::test_the_surfing_events_go_into_the_ride_config_its_other_fields_kept`

### STU-108 `front_event_calling` asks the event the player faces; a list run for no event then runs for it

The event on the cell the player faces that the player meets (MVE-140)
is asked as `event_calling` asks one. A list running for no event, a common event
the party menu started, then runs for that one: `ge()` is it, its local
switches are its own, erasing erases it. A list running for an event keeps
its own.

- **Given** the player facing an event that calls common event 21 after a
  comment and switches and variables set, **when** asked for 21, **then**
  yes; for 12, facing elsewhere, an event saying something first, one on another level,
  one raised to 5 or one erased, no; raised to 2, yes.
- **Given** a list run for no event, **when** it asks while the player
  faces event 4, **then** its local switch A is event 4's and `ge()` is
  it; a list run for event 7 still has event 7.

Tests: `tests/studio/event_words_test.gd::test_front_event_calling_finds_the_faced_event_past_comments_and_switches_set`,
`tests/studio/event_words_test.gd::test_front_event_calling_is_false_for_an_event_saying_first_on_another_level_or_too_high`,
`tests/studio/event_words_test.gd::test_a_list_run_for_no_event_then_runs_for_the_faced_one`,
`tests/studio/event_words_test.gd::test_a_list_run_for_an_event_keeps_it_when_another_is_faced`

Why: the reference's `front_tile_event` asks one of the player's very
height; the engine asks the one the player meets, as its keys start it.

### STU-109 An event's local variables are story values, 0 until set, saved with the game

`get_local_variable` reads and changes them, `set_local_variable` sets
one, named as the local switches are: by this event, another of the map by
its number, or one of the map Studio numbers. Its operations are Studio's;
a whole number divided rounds down. An unknown operation or map number is
logged and changes nothing.

- **Given** nothing set, **when** event 4 adds 1 twice to event 21's
  "boulders", **then** it holds 2, event 21 reading it as its own; event
  4's own is apart.
- **Given** 10, **when** taken 3, multiplied by 4, divided by 5 and so on,
  **then** each operation gives Studio's result: 7, 28, 5; -7 divided by 2
  is -4.
- **Given** operation "spin" or map 42 unnumbered, **then** an error is
  logged and nothing is set; a variable with no name is never set.

Tests: `tests/studio/event_words_test.gd::test_a_local_variable_counts_from_0_for_this_event_or_another_by_its_number`,
`tests/studio/event_words_test.gd::test_a_local_variable_s_operations_and_another_map_s_by_its_number`,
`tests/studio/event_words_test.gd::test_a_local_variable_s_unknown_operation_or_map_is_logged_and_changes_nothing`

### STU-110 `data_trainer` gives a trainer's name and class in the language shown

Studio's `class_name` is `trainer_class`, GDScript keeping the word.

- **Given** trainer 3, Youngster Joey, **when** a message says its class
  and its name, **then** "Youngster Joey"; an unknown trainer gives empty
  words.

Tests: `tests/studio/event_words_test.gd::test_a_trainer_s_data_gives_its_name_and_its_class_in_the_language_shown`

### STU-111 `enter_in_walking_state` puts the player on foot, walking; surfing goes on

The player stops running and gets off its bike, refused while held on it
as `leave_cycling_state` is. On another character it does nothing.

- **Given** the player running on its bike, **when** a script calls it on
  an event, **then** nothing changes; on the player, it walks, off its
  bike; surfing, it stops running and still surfs, nothing logged.

Tests: `tests/studio/event_words_test.gd::test_the_player_walks_again_off_its_bike_another_character_untouched`,
`tests/studio/event_words_test.gd::test_a_surfing_player_walks_again_still_surfing_nothing_logged`

Why: Better than the reference: it puts a surfing player in its walking
state over the water.

### STU-112 `trigger_event_in` turns an event's local switch off, and on once its minutes passed

Its time is counted in Studio's `current_time`; the clock turns the
switch on as TIM-062 says. `timed_event_remaining_time` tells the minutes
left, 0 for none; the same words name an event of the map and a map by
Studio's numbers.

- **Given** event 19 with its local switch B on, **when** its script
  asks at 0:05 for B in 60 minutes and for event 4 of map 19's C in 3,
  **then** B and that C are off, 60 minutes are left, none for event 4
  here; at 1:05, B is on, event 4's C waits for the player on map 19.

Tests: `tests/studio/event_words_test.gd::test_a_timed_event_turns_its_switch_off_then_on_once_its_minutes_passed`

### STU-113 `force_update_tone` shows the hour's tone at once

The word of Studio's `TJN.force_update_tone`, as TIM-063 says.

- **Given** the tone shown, **when** a script forces it, **then** the
  next one shows at once.

Tests: `tests/studio/event_words_test.gd::test_force_update_tone_shows_the_hour_s_tone_at_once`

### STU-114 `store_pokemon` sends a Pokémon to a box, the party having room

As `add_pokemon` makes it (a species and a level, or a Pokémon given);
the stored switch set, the Pokédex told. Null, logged, with a level out
of bounds or the boxes full.

- **Given** an empty party, **when** a script stores a level 30 Togepi,
  **then** it is in box 1, the party still empty, the stored switch on.

Tests: `tests/studio/pokemon_words_test.gd::test_store_pokemon_sends_one_to_a_box_with_room_in_the_party_the_switch_set`

### STU-115 `add_egg` gives an egg of a species, of Studio's hash or of a Pokémon given

It holds nothing and hatches after its form's steps; a hash keeps its
ability; it goes where `add_pokemon` sends one; received, or found as its
second argument says (`make_egg()`, PKM-160). Null for an unknown species.

- **Given** Studio's hash of a level 1 Togepi with Super Luck holding an
  Oran Berry, **when** a script adds it as an egg, **then** the party's
  first is an egg of 2560 steps with Super Luck, holding nothing, received
  now.
- **Given** `add_egg(&"porygon", &"found")`, **then** an egg found.

Tests: `tests/studio/pokemon_words_test.gd::test_add_egg_gives_an_egg_of_studio_s_hash_holding_nothing_its_steps_its_form_s`

### STU-240 A hash gives its egg's zone, day and how, its own catch rate and its Pokérus

`egg_in` (a zone's number), `egg_at`; `memo_text` [28, 31] received,
[28, 29] found, [28, 25] none, another said not handled; `rareness` its own
catch rate, 0 to 255; `force_pokerus` infects it, `pokerus_cured` or the
`force_pokerus_cured` Studio documents cure it, of `strain` (1 to 15) or
one drawn, its days `strain % 4 + 1`; `no_pokerus` wins over both.

- **Given** zone 4, **when** hashes say `egg_in: 4, egg_at: 99, memo_text:
  [28, 29], rareness: 300, force_pokerus, strain: 6`, then `[28, 31],
  rareness: 45, pokerus_cured, strain: 20`, then both cures and strain 0,
  then `no_pokerus`, **then** zone 4, 99, found, 255, 0x63; received, 45,
  0xF0; 0x10; 0.
- **Given** `memo_text: [28, 7]`, **then** logged not handled.
- **Given** no strain, **then** each of 1 to 15 drawn, its days its own.

Tests: `tests/studio/pokemon_words_test.gd::test_a_hash_gives_its_egg_s_zone_day_and_how_its_own_catch_rate_and_its_pokerus`

Why: the reference reads `pokerus_cured`, not the `force_pokerus_cured`
it documents; both are read here.

### STU-241 Studio's memo lines of an egg and of one hatched say the memo's values

Lines 28:29, 28:31 and 28:79 to 28:82: `NUM2(0000)`…`(0002)` the day met
(an egg's day for an egg), `NUM3(0003)` the level, `0105(0004)` its zone,
`NUM2(0005)`…`(0007)` its egg's day, `0105(0008)` its egg's zone; other
codes say nothing; broken before `Provenance :` and `Lieu :` as the met
memo is.

- **Given** Studio's lines 31, 79 and 80, **when** said in English and
  French, **then** "I received the Egg on 10/02/2023 from Day Care…",
  "Œuf de Pokémon mystérieux reçu le 02/10/2023.\nProvenance : Day Care".

Tests: `tests/studio/memo_words_test.gd::test_an_egg_s_and_a_hatched_one_s_memo_say_studio_s_lines_with_their_values`

### STU-116 `rename_pokemon` asks the nickname of the party's Pokémon at an index

On the naming screen, as `add_rename_pokemon` asks it, the letters given
at most; an index with no Pokémon is logged.

- **Given** a party of two, **when** a script renames the second with 5
  letters, **then** the naming screen takes 5 and the second is named.

Tests: `tests/studio/pokemon_words_test.gd::test_rename_pokemon_asks_the_nickname_of_the_party_s_pokemon_at_an_index`

### STU-117 `pokemon_hidden_power` reads the Hidden Power's type from the IVs

The lowest bit of each IV, HP first, Special Defense last, makes a number
0 to 63, scaled to the 16 types of the reference's table, Fighting to
Dark. Of the party's Pokémon at an index, or of a Pokémon given; empty if
none.

- **Given** IVs all even but Speed, **when** a script asks, **then**
  Flying; all odd, Dark; HP and Defense odd, Flying.

Tests: `tests/studio/pokemon_words_test.gd::test_the_hidden_power_s_type_read_from_each_iv_s_lowest_bit_hp_first`

### STU-118 A Pokémon's `forget_skill` forgets a move, and that it learnt it if asked

The moves after it move up; with `delete_from_learnt`, it is no longer
among the moves it has known.

- **Given** a Pokémon knowing Tackle, Growl, Surf and Dive, **when** a
  script makes it forget Surf, deleting it from the learnt, **then** it
  knows Tackle and Dive and has not learnt Surf.

Tests: `tests/studio/pokemon_words_test.gd::test_forget_skill_moves_the_next_ones_up_and_forgets_it_was_learnt_if_asked`

### STU-119 `storage.any_pokemon` asks of each Pokémon of the boxes, not the battle boxes

Each as Studio's view of it, as the reference's `any_pokemon?`.

- **Given** a Porygon in a battle box only, **when** a script asks for a
  Porygon, **then** false; one in a box, true.

Tests: `tests/studio/pokemon_words_test.gd::test_storage_any_pokemon_asks_of_each_one_of_the_boxes_not_the_battle_boxes`

### STU-323 `storage` stores a Pokémon and tells and sets the current box and battle box

`storage.store(pokemon)` puts one in the first free place from the
current box, true if it found one; `current_box` and
`current_battle_box` read and set the boxes'; `box_count()` (`max_box`)
counts the boxes. Without the boxes, the words answer nothing and do
nothing.

- **Given** the current box 2, **when** the party's Rattata is stored,
  **then** it is box 2's first, the answer true; none given, false.
- **Given** no boxes, **when** each word is called, **then** 0, null,
  empty or false.

Tests: `tests/studio/storage_words_test.gd::test_a_pokemon_stored_and_the_current_box_and_battle_box`,
`tests/studio/storage_words_test.gd::test_the_words_answer_nothing_without_the_boxes`

### STU-324 A box's Pokémon, name and wallpaper, its index wrapping

`get_box_content(index)` (`get_box`) gives each place of a box, null
where empty; `get_box_name`, `set_box_name`, `get_box_theme` and
`set_box_theme` read and set its name and wallpaper. An index past the
boxes wraps around them, a negative one from the last.

- **Given** 3 boxes of 4, Rattata in box 1 at place 2, **when** asked,
  **then** box 1 has 4 places, box 4 is box 1; box 4 renamed is box 1,
  box -1 given wallpaper 5 is box 2, wallpaper 9 refused.

Tests: `tests/studio/storage_words_test.gd::test_a_box_s_pokemon_name_and_wallpaper_its_index_wrapping`

### STU-325 A place of the current box is read, emptied and filled, never over a Pokémon

`info(slot)` and `slot_contain_pokemon(slot)` read a place of the
current box; `remove_pokemon_at(slot)` (`remove`) takes its Pokémon out
and gives it; `store_pokemon_at(pokemon, slot)` puts one in an empty
place, false on a taken one. `count_pokemon(include_dead := true)`
counts the boxes' Pokémon, `each_pokemon(block)` calls `block` with each
in order. `add_box(name)` adds a box; `delete_box(index)` removes an
empty one, never the last.

- **Given** Rattata at place 0 of the current box, **when** another is
  stored there, **then** false, Rattata kept; at place 3, stored; both
  taken out, the places empty.
- **Given** a fainted Rattata in box 0 and a level 9 one in box 2,
  **when** counted, **then** 2, 1 alive; gone through, 5 then 9.
- **Given** a Pokémon in box 0, **when** a box is added and 0 then 1
  removed, **then** 0 refused, 1 removed.

Tests: `tests/studio/storage_words_test.gd::test_a_place_of_the_current_box_read_emptied_and_filled_never_over_one`,
`tests/studio/storage_words_test.gd::test_the_pokemon_counted_alive_or_not_and_gone_through`,
`tests/studio/storage_words_test.gd::test_a_box_added_named_and_an_empty_one_removed_not_the_last`

### STU-120 `has_skill` knows a move by Studio's number too

- **Given** Dive, Studio's 291, known by the party's second, **when** a
  script asks for 291, **then** true, and its index 1, as
  `pokemon_index` finds it; a number no move has, false.

Tests: `tests/studio/pokemon_words_test.gd::test_has_skill_knows_a_move_by_studio_s_number_too`

### STU-137 `skill_learn` teaches the party's Pokémon at an index, or one given, as a level does

`skill_learn(index_or_pokemon, move)` (`enseigner_capacite`), as maps 3
and 7's teachers say it: through `WgPartyService.teach()`, its questions
and the move teaching screen; then two frames; true if learnt. An index
below 0 counts from the end; no such Pokémon, logged, false.

- **Given** two Pokémon of one move, **when** the second is taught Surf,
  **then** it learns it, "learned" said, true; the first keeps its own.
- **Given** the last at -1, the first as Studio sees it, the engine's
  Pokémon, **when** each is taught, **then** each learns it.
- **Given** four moves, **when** none is to be forgotten and the move
  given up, **then** nothing learnt, "did not learn" said, false.
- **Given** no Pokémon 4, **when** it is taught, **then** false, logged.

Tests: `tests/studio/move_lesson_words_test.gd::test_skill_learn_teaches_the_party_s_pokemon_at_an_index_and_says_so`,
`tests/studio/move_lesson_words_test.gd::test_skill_learn_counts_from_the_end_below_0_and_takes_a_pokemon_given`,
`tests/studio/move_lesson_words_test.gd::test_with_four_moves_skill_learn_asks_and_may_be_given_up`,
`tests/studio/move_lesson_words_test.gd::test_skill_learn_for_no_pokemon_is_logged_and_false`

### STU-138 A move known already is not learnt again, nothing said

- **Given** a Pokémon knowing Surf, **when** `skill_learn` teaches it
  Surf, **then** false, nothing said, its moves as they were.

Tests: `tests/studio/move_lesson_words_test.gd::test_a_move_known_already_is_not_learnt_again_nothing_said`

Why: Better than the reference: a move already known is not learnt
again; the reference says it is learnt, and with four moves offers to
forget one for it.

### STU-139 A Pokémon's `can_learn` answers true, false or null as the reference

`can_learn(move)` (`can_learn?`): null if it knows the move; false as an
egg, or for a move its form learns in no way but from an egg; else true.
A condition reads null as false.

- **Given** Togepi knowing Tackle, learning Surf from a tutor, Dive from a
  TM, Kiss from an egg, **when** each is asked, and Fly, **then** true,
  true, null for Tackle, false, false; an egg, false.
- **Given** variable 43 at 0, **when** the teacher's condition
  `gv(43) >= 0 and actors.at(gv(43)).can_learn(&"surf")` is checked,
  **then** it holds; for Tackle (null) or Kiss, not; at -1, not.

Tests: `tests/studio/move_lesson_words_test.gd::test_can_learn_is_true_false_or_null_as_the_reference_answers`,
`tests/studio/move_lesson_words_test.gd::test_a_condition_reads_can_learn_s_null_as_false`

### STU-154 `npc_trade_sequence` trades the party's Pokémon at an index for one a script made

As the reference: `npc_trade_sequence(index, pokemon)` trades the party's
Pokémon at `index` (below 0, from the end) for `pokemon` (PKM-097, its
line a key, `wg.party.traded`), then the evolution a trade makes, not to
be cancelled. No Pokémon at `index`: nothing, logged.

Why: Better than the reference: the line is a key, so it can be
translated; the reference's is in English only.

- **Given** two Boldore, the second Rocky, variable 43 at 1, **when** a
  script trades `gv(43)` for a Porygon made from Melon Husk's hash,
  **then** Porygon, Amogus, takes Rocky's place, the first stays, and
  "Rocky is being traded with Amogus!" is said.
- **Given** index -1, **then** the last is traded; index 5, nothing, logged.

Tests: `tests/studio/npc_trade_words_test.gd::test_the_pokemon_made_from_the_hash_takes_the_chosen_one_s_place`,
`tests/studio/npc_trade_words_test.gd::test_an_index_below_0_counts_from_the_end_and_none_there_is_logged`

### STU-155 A Pokémon's hash names the zone it was caught in by Studio's number

`captured_in` in `pokemon_from_hash`: the zone Studio numbers so (its
number kept on the zone imported, PKM-085); a number no zone has, none.
The hash's `trainer_id`, `trainer_name`, `given_name`, `captured_at`
(seconds, `Time.get_unix_time_from_datetime_dict`), `captured_level` and
`ability` are the Pokémon's.

- **Given** zones 3 and 11, **when** a hash says `captured_in: 11`, **then**
  the Pokémon was caught in zone 11, with the hash's trainer, name, date,
  level and ability; 99, nowhere.

Tests: `tests/studio/npc_trade_words_test.gd::test_the_pokemon_made_from_the_hash_takes_the_chosen_one_s_place`,
`tests/studio/npc_trade_words_test.gd::test_a_zone_number_no_zone_has_leaves_it_caught_nowhere`

### STU-156 `take_screenshot` writes a photo of the map in the game's folder

`take_screenshot(filename, scale)`, as map 3's technical demo says it:
the screen's picture of the map (EVT-142), `scale` times as large, a
whole number kept within 1 to 3 as the reference keeps it, another 1; a
PNG named `filename`, by default `map_screenshot%d.png`, `%d` the first
number from 0 no file has. The game's folder: from the editor, the
project's; exported, the executable's, on macOS the one holding the app.
A folder it cannot write to: `user://` instead, logged where; nothing to
read (headless): logged, nothing written. The script goes on.

- **Given** scales 0, 2, 4 and 2.0 of a 4 × 2 picture, **when** each is
  taken, **then** 4 × 2, 8 × 4, 12 × 6 and 4 × 2, nothing logged.
- **Given** scales 0, -1, 1, 3, 4, 2.0 and "2", **when** each is taken,
  **then** the screen is asked 1, 1, 1, 3, 3, 1 and 1 times as large.
- **Given** `shot1.png` there, **when** `shot%d.png` is taken twice,
  **then** `shot0.png` then `shot2.png`, `shot1.png` untouched.
- **Given** `shot.png` there, **when** `shot.png` is taken, **then** it is
  written over, as the reference does.
- **Given** a folder that is not there, **when** a photo is taken,
  **then** it is in `user://`, logged once.
- **Given** no picture, **when** one is taken, **then** nothing written,
  logged.
- **Given** the editor, an executable, an app on macOS, **when** the
  game's folder is asked, **then** the project's, the executable's, the
  one holding the app.

Tests: `tests/studio/screenshot_words_test.gd::test_the_photo_is_written_its_scale_kept_within_one_to_three`,
`tests/studio/screenshot_words_test.gd::test_the_scale_asked_of_the_screen_is_kept_within_one_to_three`,
`tests/studio/screenshot_words_test.gd::test_a_name_without_a_number_is_written_over`,
`tests/studio/screenshot_words_test.gd::test_its_number_is_the_first_from_zero_no_file_has`,
`tests/studio/screenshot_words_test.gd::test_a_folder_it_cannot_write_to_gives_way_to_user_s_logged`,
`tests/studio/screenshot_words_test.gd::test_with_nothing_to_read_nothing_is_written_logged`,
`tests/studio/screenshot_words_test.gd::test_the_game_s_folder_is_the_project_s_the_executable_s_or_the_one_holding_the_app`

Why: Better than the reference: the picture is written; the reference's
snapshot returns nothing and raises.

### STU-157 `move_reminder` reminds the Pokémon chosen in the party menu, or one given, of a move

`move_reminder(pokemon, mode)` (`maitre_capacites`), as map 3's Move
Reminder says it: `WgPartyService.remind()` (PKM-101); by default the
party's Pokémon at variable 43 (never set: the first, as the reference
reads 0); then two frames; true if a move was learnt. No such Pokémon:
logged, false.

- **Given** variable 43 at 1, **when** `move_reminder` runs and is
  cancelled, **then** the second Pokémon's moves were offered, false.
- **Given** variable 43 never set, then the second Pokémon as Studio
  sees it and mode 2, **when** each runs, **then** the first, then the
  second with every level's moves, from an egg and by evolving.
- **Given** Growl chosen and learnt, **then** true, Growl known.
- **Given** variable 43 at 3 and two Pokémon, **then** false, logged.

Tests: `tests/studio/move_reminder_words_test.gd::test_the_reminder_is_called_for_the_pokemon_chosen_in_the_party_menu`,
`tests/studio/move_reminder_words_test.gd::test_never_chosen_it_is_the_first_a_pokemon_given_or_a_mode_too`,
`tests/studio/move_reminder_words_test.gd::test_a_move_learnt_answers_true`,
`tests/studio/move_reminder_words_test.gd::test_no_pokemon_there_is_logged_and_false`

### STU-158 `can_move_reminder_be_called` holds for the Pokémon chosen, no egg, with a move to be reminded of

`can_move_reminder_be_called(mode)` (`can_move_reminder_be_called?`,
`maitre_capacites_appelable?`): variable 43 within the party, its Pokémon
no egg, and `remindable_moves(mode)` not empty.

- **Given** no party, then a Pichu at 1, one at 10 and an egg, **when**
  variable 43 is -1, 0, 1, 2, 3, **then** false, false, true, false,
  false; the Pichu at 1 holds in mode 1.

Tests: `tests/studio/move_reminder_words_test.gd::test_it_can_be_called_for_a_pokemon_chosen_with_a_move_to_remind`

### STU-121 `input.press` and `input.trigger` read Studio's buttons on their actions

Each button's action is `studio_keys.gd`'s: A `ui_accept`, B `ui_cancel`
(the run's too), X `ui_focus_next`, Y `ui_focus_prev`, the directions,
L, R, L2, R2, and L3, R3, START, SELECT, HOME on `button_l3`,
`button_r3`, `button_start`, `button_select`, `button_home` (the
reference's keys: 4, Y, F2; 5, U, F3; J, Insert; H, Pause; the semicolon,
Home; the pad's, STU-091); a name in either case. A name that is no button is
never held, said once in the log.

- **Given** `ui_up` just pressed, **when** a script asks, **then** UP is
  triggered and held; a frame on, held only; `button_start` held, START
  held and SELECT not; each of SELECT, L3, R3, HOME held on its action; Z
  never, logged once.

Tests: `tests/studio/forced_bike_words_test.gd::test_studio_s_buttons_read_on_their_actions_as_studio_s_keys_give_them`

### STU-122 `game_temp.message_window_showing` while a message's box is open

- **Given** a message said, **when** a script asks, **then** true; the
  box closed, false.

Tests: `tests/studio/forced_bike_words_test.gd::test_message_window_showing_while_a_message_s_box_is_open`

### STU-123 `gp.charset_base` is the player's appearance set

Empty until `set_appearance_set()`, and on any other character.

- **Given** `gp.set_appearance_set("player")`, **when** a script reads
  it, **then** "player"; an event's, empty.

Tests: `tests/studio/forced_bike_words_test.gd::test_charset_base_is_the_player_s_appearance_set_none_on_another`

### STU-124 `set_appearance` in a route's step shows a sheet; the player's own look's changes nothing

On the player, a sheet of its own look (`<charset_base>_<m or f>_<walk,
cycle_roll, cycle_stop…>`) is the one its look shows by its state and ride
already; another sheet is shown until its state changes. On an event, as a
route's Change Graphic, its direction kept; an empty name hides it.

- **Given** the player's look `player`, **when** a route's step sets
  `player_m_cycle_roll`, **then** nothing changes; `biker`, it is shown.

Tests: `tests/studio/forced_bike_words_test.gd::test_set_appearance_of_the_player_s_own_look_changes_nothing_another_sheet_shown`

### STU-133 `gm.data(x, y, z)` reads Studio's tile id on the map shown

`gm.data[x, y, z]` written by hand: the id the import kept (SMP-039), in
the map's own cells, `z` from 0 to 2; 0 off the map (the reference's nil)
and for a map kept without them.

- **Given** map 2 shown, **when** a script reads a cell's ids, **then**
  Studio's, by z; off the map, 0; with no map shown, 0.

Tests: `tests/studio/map_tiles_test.gd::test_the_import_keeps_each_cell_s_id_and_what_each_id_draws`,
`tests/studio/map_tiles_test.gd::test_off_the_map_gm_data_reads_0_and_set_data_does_nothing`

### STU-421 `gm.get_tile(x, y)` reads a cell's highest tile, `detect_invalid_tile` looks for one in a zone

`gm.get_tile(x, y)`: the id on layer 2, else 1, else 0; 0 with none or
off the map. `detect_invalid_tile(x, y, width, height, tile_id)`: true if
a cell of the zone, from its top left, has that id highest (a soot floor
not walked).

- **Given** cells of one, two and three layers, **when** read, **then**
  each its highest id; off the map, 0.
- **Given** a tile in the last cell of a zone of 2 by 2, **when** looked
  for, **then** true; the zone a column or a row less, false; a tile under
  another, false.

Tests: `tests/studio/map_tiles_test.gd::test_get_tile_reads_the_highest_tile_and_detect_invalid_tile_finds_it_in_a_zone`

### STU-134 `gm.set_data(x, y, z, id)` turns the cell into the id's, its pictures, passage and tags

`gm.data[x, y, z] = id` written by hand, as the soot floor of map 008:
the id is read at once; each picture of the old id on the cell becomes
the new id's on the layer showing it, as Studio stacks a cell's layers
into its tiles (the tiles above on the layers above, a tile's pictures
from its lowest layer up; a picture a tile repeats of one above, on the
layer showing it), and the special layers show the
passage and tags the cell's ids now give, as the reference reads them
(the passages together, a tag the top layer's first): each through
`WgTilesService.set_tile()` (MAP-062), as a cracked floor turns. The same
id again: nothing. Off the map: nothing.

- **Given** the ashen ground's id, **when** the next is set, **then** the
  ground's picture turns into the grass's and the id reads the new; the
  cell's other layer and its neighbours are left.
- **Given** a cell with a tag, a wall's passage or a terrain tag, **when**
  an id without them, or with another tag, is set, **then** the special
  layers follow: the wall goes, the cell walked; back to the first, the
  first tag again.
- **Given** two layers showing the same picture, one tile each, **when**
  the lower tile is set, **then** the lower layer turns; the upper tile,
  the upper layer.
- **Given** a tile of two pictures on two layers, **when** an id of the
  same pictures is set, **then** each layer stays; two pictures alike
  that one layer shows: it turns once, the other told.

Tests: `tests/studio/map_tiles_test.gd::test_set_data_turns_the_cell_s_picture_into_the_id_s_as_the_soot_floor`,
`tests/studio/map_tiles_test.gd::test_a_tile_below_turns_the_layer_below_one_above_the_layer_above`,
`tests/studio/map_tiles_test.gd::test_a_tile_s_pictures_turn_from_its_lowest_layer_up_each_on_its_own`,
`tests/studio/map_tiles_test.gd::test_a_tile_repeating_a_picture_of_those_above_turns_the_top_layer_left`,
`tests/studio/map_tiles_test.gd::test_set_data_turns_the_cell_s_passage_and_tags_with_its_pictures`,
`tests/studio/map_tiles_test.gd::test_off_the_map_gm_data_reads_0_and_set_data_does_nothing`

### STU-135 What `gm.set_data` cannot draw is told; the id read changes

A known gap, not a choice: the reference draws any id with its picture,
passage and priority together. Here an id the map has none of (Studio's
tiles are only those its cells use), a new id of another priority (its
picture stays at the old one's), more pictures than the old, an old
picture no layer shows any more, or a tag a bridge's layer gives: the id
read changes, what is drawn not wholly; each told once.

- **Given** each of those, **when** set, **then** the id reads the new,
  the picture as said, and each is told.

Tests: `tests/studio/map_tiles_test.gd::test_what_set_data_cannot_draw_is_reported_the_id_read_changed`

### STU-136 The map shown again has Studio's tiles back

As the reference reloads its map on a transfer to a map not linked and on
loading a game, and as a cracked floor: the ids set and their pictures go
with the map shown.

- **Given** an id set, **when** the map is shown again, **then** its ids
  and pictures are the import's.

Tests: `tests/studio/map_tiles_test.gd::test_the_map_shown_again_has_studio_s_tiles_back`

### STU-252 An event named with a height lies on the floor under 1, stands at that height from 2 up

`[z=N]` in an event's name is its height, as the reference reads it. Under
1 (`[z=0]`, a door, a platform lying flat), the event is drawn `below`:
under the walkers of its level, whoever walks over it shown above. The
reference puts such an event back to 1 at its first step; a still one, as
these are, keeps it. From 2 up, its `height` is N (MVE-140), its level
kept: drawn over its level's walkers, it meets (blocks, starts, is started
by) only a walker within 1 of it, while its tiles' passage stays the
ground's. 1, the ground's, changes nothing.

- **Given** events named `§[z=5] Blocker`, `[z=2]Ledge`, `[z=1] Lucie`,
  `[z=0]Door`, `[z=-1] Mat` and `Runner`, **when** imported, **then** the
  first two stand at heights 5 and 2, the next and the last at none, the
  door and the mat drawn below; all on level 0.

Why: The reference's hideout puts blockers and platforms named `[z=5]` on
a deck reached by height-6 ramps; at level 0 without their height, they
blocked the player walking under the deck.

Tests: `tests/studio/event_name_tags_test.gd::test_a_height_in_its_name_raises_it_from_2_draws_it_below_under_1`

### STU-414 An event named starting with `¤` is sorted 2 units further down

In Studio's screen units (32 a cell): it is drawn over a character
standing on its row, itself where it would be. It casts no shadow
(STU-202).

- **Given** cells of 16 and events named `¤Leaves` and
  `¤[offset_x=8][offset_y=-24] Wingull`, **when** imported, **then** each
  sprite is sorted by itself, 1 px under its cell's middle, its feet 8 px
  under it and 4 px over it; `Leaves¤` is sorted as any event.

Tests: `tests/studio/event_name_tags_test.gd::test_a_name_starting_with_the_reference_s_sup_sign_is_sorted_two_units_down`

### STU-415 An event's shadow goes aside with `[offset_x=N]`, not up or down with `[offset_y=N]`

- **Given** cells of 16 and `[offset_x=8][offset_y=-24] Wingull`, **when**
  imported, **then** its `shadow_offset` is (4, 0), kept in its map's
  scene.

Tests: `tests/studio/event_name_tags_test.gd::test_an_offset_aside_in_its_name_moves_its_shadow_too_not_one_down`

### STU-416 A script names an event by the alias in its name

`[alias=name]` (small letters, digits, `-` and `_`) in an event's name:
`get_character(&"name")` and `ge(&"name")` are that event, `&"player"` the
player. Two events of a map with the same alias: the last one.

- **Given** events 4 and 5 with the aliases `rival-1` and `guard`, **when**
  a script asks for each, for `player` and for `nobody`, **then** event 4,
  event 5, the player and null; **when** both are `rival-1`, **then**
  event 5.

Tests: `tests/studio/script_context_characters_test.gd::test_a_character_is_named_by_the_alias_in_its_event_s_name`

### STU-253 An event's offset in its name is read and set by a script as the reference's

`offset_screen_x` and `offset_screen_y` read an event's `[offset_x=N]` and
`[offset_y=N]` (SCR-035) with what a script added; set, they replace them:
`null` draws the event on its cell.

- **Given** `§[offset_x=-8][offset_y=32]Platform`, **when** a script
  reads its offsets, **then** -8 and 32; **when** it sets 40 and `null`,
  **then** it is drawn 40 units down, none across.

Tests: `tests/studio/event_offset_words_test.gd::test_an_event_s_offset_from_its_name_is_read_and_set_over`

### STU-150 `gp.search_item` finds an invisible event at most 10 columns and 7 rows away

The dowsing machine (common event 19 of the sample) asks `gp.search_item`,
as the reference: over the events of the maps shown (the map's first, by
number, then its neighbours'), the first invisible one whose column is at
most 10 from the player's and whose row at most 7 (both bounds included,
`dx <= 10 && dy <= 7`). Found, it plays the `dowsing` sound, turns the
player toward it (`turn_toward`, MVE-050: along the axis it is further
on, the rows on a tie), and holds; none found, it does not, nothing played. An event on the player's
own cell is found, the player not turned.

- **Given** an invisible event 10 columns right, left, or 7 rows down, up,
  or 10 and 7 away, **when** the player searches, **then** it is found,
  the player turned toward it, `dowsing` played; 11 columns or 8 rows
  away, it is not, nothing played.
- **Given** one 3 left and 2 down, 3 right and 3 down, 2 left and 2 up,
  **then** the player turns left, down, up; on the player's cell, the
  player stays as it was.
- **Given** event 1 asking `gp.search_item()` as a condition, **then** it
  holds only once one is in reach.

Tests: `tests/studio/dowsing_test.gd::test_an_invisible_event_10_columns_or_7_rows_away_is_found_not_11_or_8`,
`tests/studio/dowsing_test.gd::test_the_player_turns_toward_it_along_its_further_axis_the_rows_on_a_tie`,
`tests/studio/dowsing_test.gd::test_the_condition_holds_when_one_is_found`

### STU-151 The lowest number in reach is the one found, not the nearest

As the reference, which goes through the map's events by number and
takes the first in reach.

- **Given** event 3 five rows down and event 7 a column left, **when**
  the player searches, **then** event 3 is found, the player turned down.

Tests: `tests/studio/dowsing_test.gd::test_the_lowest_number_in_reach_is_the_one_found_not_the_nearest`

### STU-152 Only an invisible event, not one deleted for good, is found

Invisible: named `OBJ_INVISIBLE`, or with `invisible_` in its name. One
deleted for good (an item picked up, its local flag `deleted`) is not
found; one erased until the map is built again is, as the reference.

- **Given** an event named `Item` in reach, **when** the player
  searches, **then** nothing is found; with one named `OBJ_INVISIBLE`,
  then the first renamed `a invisible_coins` and numbered lower, **then**
  the second, then the first is found.
- **Given** an invisible event deleted for good, **when** the player
  searches, **then** nothing is found nor played; with one erased,
  **then** it is found.

Tests: `tests/studio/dowsing_test.gd::test_only_an_invisible_event_is_found_obj_invisible_or_tagged`,
`tests/studio/dowsing_test.gd::test_one_deleted_for_good_is_not_found_one_erased_for_now_is`

### STU-153 An event named `OBJ_INVISIBLE` is imported faced, never a blocker

As one with `invisible_` in its name: showing nothing, the player walks
over it and finds it facing it (EVT-146). The sample's map 020 has one
(event 15). The dowsing machine finds one under the player, who keeps its
way.

- **Given** events named `OBJ_INVISIBLE`, `invisible_coins`,
  `OBJ_INVISIBLE2` and `Coins`, **when** imported, **then** the first two
  are faced, none an invisible blocker.
- **Given** an invisible event under the player facing up, **when** it
  searches, **then** it is found, the sound plays, the player faces up.

Tests: `tests/studio/dowsing_test.gd::test_the_import_makes_obj_invisible_or_invisible_in_its_name_faced_never_a_blocker`,
`tests/studio/dowsing_test.gd::test_one_under_the_player_is_found_and_the_player_keeps_its_way`

Why: the reference's player passes an event showing nothing, invisible or
not; it starts only faced (its `over_trigger?` is false).

## Studio's event commands

The RPG Maker commands of a Studio event the engine got last, none of
them used by the sample project.

### STU-280 Studio's Control Timer is the engine's timer command

Command 124 becomes `WgEventTimer` (EVT-150): 0 starts it on its seconds,
1 stops it.

- **Given** `[0, 95]` and `[1, 95]`, **when** built, **then** a start on
  95 and a stop, none counted raw.

Tests: `tests/studio/event_commands_test.gd::test_control_timer_starts_on_its_seconds_or_stops`

### STU-281 Studio's Change Items is the engine's, its item by number

Command 126 becomes `WgEventChangeItems` (EVT-155): the item by its
database number, 1 takes, then a constant or a variable.

- **Given** `[4, 0, 0, 3]`, **when** built, **then** 3 of item 4 given;
  `[17, 1, 1, 9]`, item 17 taken by variable 9.

Tests: `tests/studio/event_commands_test.gd::test_change_items_gives_or_takes_its_item_by_number_an_amount_or_a_variable`

### STU-282 Studio's Change Encounter forbids on 0, allows on 1

Command 136 becomes `WgEventEncounters` (EVT-156).

- **Given** `[0]`, **when** built, **then** forbidden; `[1]`, allowed.

Tests: `tests/studio/event_commands_test.gd::test_change_encounter_forbids_on_0_and_allows_on_1`

### STU-283 Studio's Button Input listens to Studio's buttons by their numbers

Command 105 becomes `WgEventButtonInput` (EVT-157) on its variable, with
every button of Studio's keys and the reference's number: A 13, B 12, X
14, Y 15, L 17, R 18, the arrows 8, 2, 4, 6, L2 16, R2 25.

- **Given** `[7]`, **when** built, **then** variable 7 and those
  twelve, A first.

Tests: `tests/studio/event_commands_test.gd::test_button_input_listens_to_studio_s_buttons_by_their_numbers`

### STU-284 Studio's transparency, menu and save screen are the engine's; game over stays raw

Commands 208 (0 transparent), 351 and 352 become `WgEventPlayerTransparent`,
`WgEventOpenMenu` and `WgEventOpenSave` (EVT-158 to EVT-160). Game Over
(353) stays raw on purpose: the engine has no game over screen.

- **Given** 208 `[0]` and `[1]`, 351 and 352, **when** built, **then**
  transparent, opaque, the menu and the save screen, none raw.
- **Given** 353, **when** built, **then** raw, counted "Game Over".

Tests: `tests/studio/event_commands_test.gd::test_the_transparent_flag_the_menu_and_the_save_screen_are_the_engine_s`,
`tests/studio/event_commands_test.gd::test_game_over_stays_raw_counted`

### STU-285 Studio's actor and enemy values are the party Pokémon's at their index

Control Variables' actor (operand 4) and enemy (5) read the party's
Pokémon at `p[4]`, 0 the first, as the reference reads its party
(EVT-162). The actor's values by number: level, experience, HP, SP, max
HP, max SP, friendship, accuracy, speed, special attack, attack, defense,
special defense, evasion; the enemy's: HP, SP, max HP, max SP,
friendship, accuracy, speed, special attack, attack, defense, special
defense, evasion. SP, max SP and the accuracy and evasion stages are 0
out of battle, a constant 0, as is a number past them.

- **Given** an actor's or an enemy's value of each number, **when**
  built, **then** that value of the party's Pokémon at 2, or a constant
  0; none counted raw.

Tests: `tests/studio/event_commands_test.gd::test_an_actor_s_value_is_the_party_pokemon_s_at_its_index_sp_and_stages_0`,
`tests/studio/event_commands_test.gd::test_an_enemy_s_value_is_the_party_pokemon_s_too`

### STU-286 Studio's actor and enemy tests check the party Pokémon at their index

Conditional Branch's actor test (4) checks the party's Pokémon at `p[1]`:
0 alive, 1 named `p[3]`, 2 knowing the move, 3 holding the item, 4 with
the ability numbered `p[3]` (by their dbSymbol, else `move_<n>`,
`ability_<n>`), 5 with the status of the reference's number (0 none, 1
poison, 2 paralysis, 3 burn, 4 sleep, 5 freeze, 6 confusion, 7 flinch,
8 toxic, 9 KO; the last three never held out of battle). The enemy's (5):
0 alive, 1 the status, of the party's Pokémon too.

- **Given** each actor test, **when** built, **then** that check of the
  Pokémon at its index, the move, item and ability by name, an unknown
  number by its number.
- **Given** the enemy's tests at 3 and 1, **then** alive and poisoned.

Tests: `tests/studio/event_commands_test.gd::test_an_actor_condition_tests_the_party_pokemon_at_its_index`,
`tests/studio/event_commands_test.gd::test_the_reference_s_status_numbers`,
`tests/studio/event_commands_test.gd::test_an_enemy_condition_tests_the_party_pokemon_alive_or_its_status`

Why: the reference's actor test reads RPG Maker's actors, which have
none of these, and its enemy test asks a battle for a method it has not:
both fail in the reference. Its variables' actor and enemy both read the
party by index, so its tests read the same.

### STU-417 A weapon or an armor is never held

RPG Maker's Conditional Branch on a weapon (9) or an armor (10): false, as
in the reference, whose games have neither; nothing counted.

- **Given** each, **when** built, **then** a test that never holds.

Tests: `tests/studio/event_commands_test.gd::test_a_weapon_or_an_armor_is_never_held`

### STU-418 RPG Maker's commands on weapons, armors and battlers do nothing

127 and 128 (Change Weapons, Armor), 311 to 319 and 321 (HP, SP, state,
recovery, experience, level, parameters, skills, equipment, class) and 340
(Abort Battle) do nothing in the reference: each is a comment saying so,
not counted among what waits. Change Party Member (129) stays raw and
counted: the reference has RPG Maker's party beside the Pokémon's, seen
only by the player's look; the engine has none, and 322 changes the look.

- **Given** each of them, **when** built, **then** a comment naming the
  command, nothing counted.

Tests: `tests/studio/event_commands_test.gd::test_commands_doing_nothing_in_studio_are_comments_not_counted`

### STU-419 An actor's name is changed by its command, or asked of the player

Change Actor Name (320) on the first actor names the player; on another,
its name is kept in the story value `studio_actor_<n>_name`, which
`\N[n]` shows (STU-270). Name Input Processing (303) on another actor
asks that name on the naming screen, starting with the one it has, its
sheet beside it.

- **Given** 320 on actor 1 with Ann and on actor 3, **when** built,
  **then** the player's name is Ann, the value `studio_actor_3_name` the
  other's.
- **Given** 303 on actor 2, Blue, with 7 letters, **when** built, **then**
  7 letters, `studio_actor_2_name`, Blue and its sheet.

Tests: `tests/studio/event_commands_test.gd::test_an_actor_s_name_is_changed_in_the_story_the_player_s_as_its_name`,
`tests/studio/event_commands_test.gd::test_another_actor_is_named_from_its_own_name_beside_its_sheet`

### STU-420 Change Battle End ME is the music once a battle is won

133, its music looked for among Studio's `bgm`, where the reference reads
it, and copied as music (MNU-055, TRN-021).

- **Given** 133 with `fight` at 80%, **when** built, **then**
  `WgEventBattleMusic` with `won`, its file copied as music.

Tests: `tests/studio/sounds_test.gd::test_an_event_s_sound_music_and_route_s_sound_named_by_their_bytes`,
`tests/studio/events_test.gd::test_the_screen_and_sound_commands_are_written_as_the_engine_s`

### STU-287 A test or an operand the engine has not stays unsupported, counted by name

Another actor or enemy test, a condition or an operand of no kind:
unsupported, counted as `condition: actor condition 6`, `condition:
condition of type 13`, `operand: of type 9`.

- **Given** those, **when** built, **then** unsupported, each counted
  once by that name.

Tests: `tests/studio/event_commands_test.gd::test_tests_the_engine_has_not_stay_unsupported_counted_by_name`,
`tests/studio/event_commands_test.gd::test_an_operand_of_no_kind_stays_unsupported_by_its_number`

## Studio's `$pokemon_party`

The party's words of Studio's scripts (`pokemon_party`): a species is its
id or Studio's number, a move and an ability too. A word that answers an
index answers false when none is found, as the reference's.

### STU-300 The party is dead with none able to fight, its first alive and a species alive found

`dead()` holds for an empty party or one with none able to fight (no HP,
or an egg); `alive()` is its opposite; `first_pokemon_alive_index()` is
the first able to fight, null if none; `max_level()` the highest level, 0
if empty. `specific_alive(id, test)` holds if one of species `id` is able
to fight; with a callable `test`, given Studio's view of each, it holds
for it too, a null `id` meaning any species, as the reference's block.

- **Given** an empty party, **when** asked, **then** dead, the highest
  level 0, the first alive null, no species alive.
- **Given** Pikachu 12, a fainted Eevee 30 and an egg, **when** asked,
  **then** alive, the first alive 0, the highest level 30, Pikachu alive
  by number or id, Eevee not; a test on level 12 holds, on 11 not, and
  holds for any species.
- **Given** Pikachu fainted too, **then** dead, none alive; Eevee healed,
  the first alive is 1.

Tests: `tests/studio/party_words_test.gd::test_an_empty_party_is_dead_its_highest_level_0_its_first_alive_none`,
`tests/studio/party_words_test.gd::test_the_party_alive_or_dead_its_first_alive_and_a_species_alive`,
`tests/studio/party_words_test.gd::test_the_words_answer_nothing_once_the_game_is_gone`

### STU-301 `remove_pokemon` takes one out by index, or by species one or all; `switch_pokemon` swaps two

`remove_pokemon(which, by_id, all)` takes out the Pokémon at index
`which`; with `by_id`, the first of species `which`, every one with
`all`. `switch_pokemon(a, b)` swaps two; one index past the party's end,
the other Pokémon goes last, as the reference's.

- **Given** Eevee, Pikachu, Eevee, Pikachu, **when** index 0 is removed,
  then species 133 by id, **then** Pikachu, Pikachu; with an Eevee added,
  every Pikachu by id leaves Eevee.
- **Given** Pikachu, **when** `remove_pokemon(&"eevee")`, species 133 by
  id or index 7 are removed, **then** Pikachu stays.
- **Given** A, B, C, **when** 0 and 2 are switched, **then** C, B, A;
  then 0 and 9, B, A, C; 8 and 1, B, C, A; 8 and 9, or -1 and 0,
  nothing.

Tests: `tests/studio/party_words_test.gd::test_remove_pokemon_by_index_by_species_one_or_all`,
`tests/studio/party_words_test.gd::test_switch_pokemon_swaps_two_or_sends_one_last`

Why: the reference reads a species' id without `by_id` as an index, its
national number; here it is a species.

### STU-302 A species, a move or an ability is found in the party with its index; a Pokémon by its properties

`pokemon_index(id, level, form, shiny)`, `has_pokemon(…, index)` and
`contain_matching_pokemon` give the first such Pokémon's index;
`pokemon_skill_index(move)` the first knowing it; `has_ability(ability,
index)` and `pokemon_ability_index` the first with it; `can_learn(move,
index)` and `can_learn_index` the first that can learn it (one knowing
it, or an egg, cannot); `can_learn_or_learnt(move, index)` and
`can_learn_or_learnt_index` the first that can learn it or knows it.
`find_pokemon(criteria)` is the first whose properties, read on Studio's
view of it, are the criteria's values; none given, the first.

- **Given** Pikachu 12 and Eevee 10, **when** asked, **then** Pikachu's
  index is 0, an int; Eevee 10's 1; Eevee 11, false; Eevee found by
  `db_symbol` is level 10, not at level 12, nor by a property Studio has
  not; no criteria, Pikachu.
- **Given** Eevee (Run Away, 50) and Pikachu (Static, 9), **when** asked,
  **then** Static at 1, Run Away at 0, ability 77 nowhere; Tackle known at
  0; Thunderbolt (85) learnt by Pikachu at 1, Tackle by none, but known.
- **Given** Pikachu knowing Thunderbolt and Eevee an egg, **then** none
  can learn it; known or learnable, Pikachu for both.

Tests: `tests/studio/party_words_test.gd::test_a_species_index_and_a_pokemon_found_by_its_properties`,
`tests/studio/party_words_test.gd::test_a_move_known_or_learnable_and_an_ability_by_id_or_number_with_their_index`

### STU-303 A team can be chosen when the Pokémon not banned are at least variable 6

`has_enough_selectable_pokemon(banned)` (`contain_enough_selectable_pokemon`)
holds when variable 6 is 1 or more and no more than the Pokémon whose
species is not among `banned`.

- **Given** Pikachu and two Eevee and variable 6 at 2, **when** asked,
  **then** yes, Pikachu banned yes, Eevee banned no, both banned no; at
  0 or 4 no, at 3 yes.

Tests: `tests/studio/party_words_test.gd::test_a_team_can_be_chosen_with_enough_pokemon_not_banned`

Why: the reference's own raises before answering.

### STU-304 The level limit, the money, the Repel's steps and the steps are the engine's

`level_max_limit` is the Pokémon maker's `level_limit`; `money` the
bag's, `add_money(n)` and `lose_money(n)` change it within 0 and the
bag's most, a negative amount the other way; `repel_count`
(`set_repel_count`, `get_repel_count`) the encounters' `repel_steps`, set
without its sign; `steps` the field steps'.

- **Given** 500 money, 42 steps and 7 Repel steps, **when** asked,
  **then** limit 100, 500, 42, 7.
- **Given** the limit set to 50 and 25 added, **then** 50 and 525; 600
  lost, 0; 80 set, 80; -20 lost, 100; the Repel set to -150, 150.

Tests: `tests/studio/party_words_test.gd::test_the_level_limit_money_repel_and_steps_are_the_engine_s`

## Studio's words on a Pokémon

The words of Studio's view of a Pokémon (`actors.at(i)`, `PFM::Pokemon`),
each on the engine's `WgPokemon`.

### STU-310 A Pokémon's level is set within the limit, its experience read and set, a level gained

`level` set takes the level within 1 and the level limit, its experience
that level's, its HP as it was; `exp` reads its experience, set (never
below 0) its level stays, as the reference's; `exp_lvl` is the experience
its next level starts at. `level_up()` gains a level, the HP it had lost
still lost; false at the limit.

- **Given** Pikachu 10, **when** asked, **then** its experience is level
  10's, `exp_lvl` level 11's; set to 20, level 20, its experience that
  level's, its HP kept; to 500, 100; to 0, 1; `exp` 5000, level 1 still;
  -3, 0.
- **Given** Pikachu 10 with 3 HP lost, **when** `level_up()`, **then**
  true, level 11, 3 HP lost still; with the limit at 11, false, 11.

Tests: `tests/studio/pokemon_view_words_test.gd::test_its_level_set_within_the_limit_and_its_experience_as_studio_s`,
`tests/studio/pokemon_view_words_test.gd::test_level_up_gains_one_level_its_lost_hp_kept_none_at_the_limit`

Why: the reference's `level_up` fills the experience and leaves the level
to the next battle; here the level follows.

### STU-311 Its held item, gender, nature and ability are read and set as Studio's

`item_holding` and `item_db_symbol` are its held item's id, set its form
following; `gender` is 0, 1 or 2, set as the reference's (a letter "i",
"m", "f" too; the species' rate wins: one with no gender stays so, one
always male or female too), `genderless()`, `male()`, `female()`;
`nature_id` its nature's number, `nature_db_symbol` its id (empty if
unknown); `ability` and `ability_db_symbol` its ability's id.

- **Given** Pikachu, **when** its item, nature 15, ability and gender 2
  are set, **then** the Pokémon has them, Modest, female; "M" male; 7
  female; "x" genderless.
- **Given** a male-only Nidoran and a genderless Magnemite, **when** set
  female and male, **then** male and genderless.

Tests: `tests/studio/pokemon_view_words_test.gd::test_its_held_item_gender_nature_and_ability_read_and_set`

### STU-312 A move is learnt while it knows fewer than four; a ribbon given once

`learn_skill(move)` is true once learnt, null with four moves (nothing
learnt), false for a move it knows or an unknown one; `skill_learnt(move,
only_in_move_set)` (`has_skill`) holds for a move it knows, not as an
egg, with false a move it has known too. `add_ribbon`, `remove_ribbon`
and `ribbon(id)` give, take and ask a ribbon.

- **Given** Pikachu knowing Tackle, having known Growl, **when**
  Thunderbolt is learnt twice and an unknown move once, **then** true,
  false, false; Growl not known, known before; Surf neither.
- **Given** four moves, **when** Quick Attack is learnt, **then** null,
  four moves, not learnt; Growl, known, false; an egg knows none.
- **Given** a ribbon given twice, **then** it wears it once; taken, not.

Tests: `tests/studio/pokemon_view_words_test.gd::test_learn_skill_while_it_knows_fewer_than_four_and_skill_learnt`,
`tests/studio/pokemon_view_words_test.gd::test_ribbons_given_once_taken_and_asked`

### STU-313 `evolve_check` answers the party's evolution for Studio's reasons

`evolve_check(reason, extend_data)`: `level_up`, `trade`, `stone`
(`extend_data` the item), `tradeWith` (`extend_data` the Pokémon traded
with) as the party's `evolution_of` answers them: `[species, form]`,
false if none (an Everstone held, none). A view made without the party
(the PC's, the day care's) answers false.

- **Given** Pikachu 10 evolving by Thunder Stone into Raichu form 1, by
  trade with a Pichu into Pichu, at 30 into Raichu, **when** asked,
  **then** none by level, Raichu 1 by Thunder Stone, none by Fire Stone,
  Pichu traded with a Pichu, none by trade or an unknown reason; at 30,
  Raichu 0; holding an Everstone, none.

Tests: `tests/studio/pokemon_view_words_test.gd::test_evolve_check_answers_the_party_s_evolution_for_studio_s_reasons`

### STU-314 A status is taken with none or forced, alive only, and asked

`status_poison`, `status_paralyze`, `status_burn`, `status_frozen`,
`status_sleep(forcing, turns)` give it a status when it has none or with
`forcing`, alive only: true if it took; `status_toxic` is forced unless
told not to, its count from 0; a sleep lasts `turns`, else 2 to 5 drawn,
halved with Early Bird. `poisoned()`, `paralyzed()`, `burn()` (`burnt`),
`asleep()`, `frozen()`, `toxic()`, `has_status()` ask; `status` and
`status_count` read and set; `fully_heal()` heals all.
`can_be_poisoned()` (not Poison nor Steel), `can_be_paralyzed()` (not
Electric), `can_be_burn()` (not Fire), `can_be_asleep()`,
`can_be_frozen(skill_type)` (not Ice against Studio's type 6) hold with no
status.

- **Given** Pikachu with no status, **when** asked, **then** none holds; poisoned,
  poisoned; burnt only forced; toxic not unforced, forced with count 0;
  paralysis, freeze, sleep 3 forced; Early Bird's sleep 5 is 2; drawn, 2
  to 5; fainted, no status taken.
- **Given** Pikachu, Magnemite, Nidoran, Vulpix and Snorunt, **when**
  asked, **then**
  each type refuses its status; asleep, none can take another.

Tests: `tests/studio/pokemon_view_words_test.gd::test_a_status_taken_with_none_or_forced_alive_only_and_asked`,
`tests/studio/pokemon_view_words_test.gd::test_whether_a_status_could_be_taken_by_its_types`

### STU-315 Its effort and individual values by Studio's names

`ev_hp`, `ev_atk`, `ev_dfe`, `ev_spd`, `ev_ats`, `ev_dfs` and `iv_*` read
and set the engine's `evs` and `ivs` (hp, attack, defense, speed, special
attack, special defense); `total_ev` adds them up.

- **Given** a Pokémon, **when** each is set from 1 to 6 and 31 to 26,
  **then** the engine's in
  that order, `total_ev` 21; cleared, 0.

Tests: `tests/studio/pokemon_view_words_test.gd::test_its_effort_and_individual_values_by_studio_s_names`

### STU-330 The bag's other names: stored, dropped, empty, a pocket's order sorted, its shortcuts and last battle item

`bag.store_item` and `drop_item` are `add_item` and `remove_item`;
`empty()` holds for a bag with nothing, or locked. `get_order(socket)`
gives the items of Studio's pocket `socket` (its number, 8 or
`:favorites` the favourites), none for another; `reset_order` (`sort_ids`)
sorts it by the items' positions, `sort_alpha` by their names (`reverse`:
Z to A), and both give it.
`shortcuts()` (`get_shortcuts`) gives the items on the four keys, up,
left, down, right, `:__undef__` where none is;
`last_battle_item_db_symbol` reads and sets the last item used in a
battle, `last_battle_item()` reads it. Without a bag, the words answer
nothing.

- **Given** an empty bag, **when** 3 potions and Studio's item 9 are
  stored, then 2 and 1 dropped, **then** it was empty, then 1 potion is
  left; locked, it reads empty.
- **Given** Antidote, Potion and Zinc received in that order, positions
  9, 1 and 3, **when** pocket 6 is sorted, **then** Potion, Zinc, Antidote
  by position, Antidote, Potion, Zinc by name; pocket 99, none.
- **Given** Zinc on the left key and Potion a favourite, **when** asked,
  **then** the favourites are Zinc then Potion, the shortcuts
  `[:__undef__, :zinc, :__undef__, :__undef__]`; the last battle item set
  to Potion is the bag's.

Tests: `tests/studio/interpreter_words_test.gd::test_the_bag_s_other_names_and_whether_it_is_empty`,
`tests/studio/interpreter_words_test.gd::test_a_pocket_s_order_by_studio_s_number_sorted_by_position_or_name`,
`tests/studio/interpreter_words_test.gd::test_the_favourites_the_shortcuts_and_the_last_battle_item`,
`tests/studio/interpreter_words_test.gd::test_the_bag_s_words_answer_nothing_without_a_bag`

### STU-331 Pokémon withdrawn from the party by species or by place

`withdraw_pokemon(id, counter := 1)` (`retirer_pokemon`) takes the first
`counter` Pokémon of species `id` (a symbol or Studio's number) out of
the party, eggs included; `withdraw_pokemon_at(index)`
(`retirer_pokemon_index`) takes the one at `index` out, -1 the last, and
gives Studio's view of it, null if none.

- **Given** Pikachu, Eevee, Pikachu, Pikachu, Eevee, **when** Pikachu is
  withdrawn once, then 25 twice with another Pikachu added, five times,
  Eevee 0 times and Mew once,
  **then** Eevee, Pikachu, Pikachu, Eevee, then one Pikachu left, then
  Eevee, Eevee, unchanged.
- **Given** three Pokémon, **when** -1 then 1 are withdrawn, **then** the
  level 11 one then the level 9 one are given; 3 and -4 give null.

Tests: `tests/studio/interpreter_words_test.gd::test_the_first_pokemon_of_a_species_withdrawn_by_symbol_or_number`,
`tests/studio/interpreter_words_test.gd::test_a_pokemon_withdrawn_at_its_place_the_last_from_the_end`

### STU-332 The player's back a script gives comes first in the next battles

`set_player_back(picture_name)` keeps `graphics/battlers/<picture_name>.png`
in the story as the player's picture from behind, before actor 1's
battler and the appearance set (SSC-102's order); null or empty, the
others again.

- **Given** actor 1's battler `hero_01`, **when** a script gives `player`,
  **then** the battle shows `player`; emptied, `hero_01`.

Tests: `tests/studio/interpreter_words_test.gd::test_the_player_s_back_given_kept_in_the_story_emptied_by_nothing`,
`tests/studio/battle_player_test.gd::test_the_back_a_script_gave_comes_before_actor_1_s_battler_emptied_passed_over`

### STU-333 The shops' words by their French names and the game state's

`shop.ouvrir_magasin`, `ajouter_un_magasin_limite`,
`ajouter_objets_magasin`, `enlever_objets_magasin`,
`ouvrir_magasin_pokemon`, `ajouter_nouveau_magasin_pokemon`,
`ajouter_pokemon_au_magasin` and `enlever_pokemon_du_magasin` are the
interpreter's words by their French names; `create_new_limited_shop`,
`refill_limited_shop`, `remove_from_limited_shop` and
`remove_from_pokemon_shop`, the game state's shop's names.

- **Given** no shop, **when** each is made, stocked and taken from by
  those names, **then** they hold what the English names would; opened by
  the French names, the shop screens show their goods and the script
  waits.

Tests: `tests/studio/script_context_shops_test.gd::test_the_shops_words_by_their_french_names_and_the_game_state_s`

### STU-334 `$env` tells inside from outside and the ground under the player by Studio's system tags

`env.building()` holds with switch 20 (outside) off and no system tag
under the player; `grass()`, as the reference's, with it on and no tag.
`tall_grass()`, `very_tall_grass()`, `cave()`, `mount()`, `sand()` (wet
sand too), `pond()`, `sea()`, `under_water()`, `ice()` and `snow()` (ice
too) read Studio's system tag under the player (`studio_maps.gd`'s
names). `get_zone_type(ice_prio := false)` numbers the ground: 1 tall
grass to 10 ice, ice 9 unless `ice_prio`, wet sand 5, 0 for any other;
`convert_zone_type(tag)` numbers a tag, wet sand 0. `can_fish()` holds
facing a pond or the sea. Without the events, inside, no tag.

- **Given** switch 20 off and no tag, **when** asked, **then** a
  building; on, grass; on a tag, neither; off on a tag, not a building.
- **Given** each tag under the player, **when** every word is asked,
  **then** only its own holds (ice: ice and snow), its zone type the
  reference's, ice 10 with `ice_prio`.
- **Given** a pond, then the sea faced, **then** the player can fish;
  standing on the sea facing grass, not.

Tests: `tests/studio/env_words_test.gd::test_inside_or_outside_by_switch_20_with_no_tag_under_the_player`,
`tests/studio/env_words_test.gd::test_the_ground_under_the_player_by_its_system_tag_and_its_number`,
`tests/studio/env_words_test.gd::test_a_system_tag_as_its_zone_type_wet_sand_none`,
`tests/studio/env_words_test.gd::test_fishing_on_the_pond_or_the_sea_faced`,
`tests/studio/env_words_test.gd::test_the_words_answer_nothing_without_the_events`

### STU-335 `$env` tells the moment of the day by switches 11 to 14

`env.day()`, `night()`, `morning()` and `sunset()` hold while Studio's
switch of that moment is on (11, 12, 13, 14, the day and night's
`MOMENT_FLAGS`).

- **Given** each of switches 11 to 14 alone on, **when** the four are
  asked, **then** only that moment holds.

Tests: `tests/studio/env_words_test.gd::test_the_moment_of_the_day_by_switches_11_to_14`

### STU-336 `$env` tells the player's zone and the zones and world maps visited by Studio's numbers

`env.current_zone()` (`get_current_zone`) is Studio's number of the
current map's zone, -1 if none; `visited_zone(zone)` holds for a zone
(its number, or the zone) the player entered; `visited_worldmap(n)` for
a world map numbered `n` a zone of which the player entered.

- **Given** no zone, **when** asked, **then** -1, none visited; on the
  town (4) after visiting it and the isle (2), 4, town and isle visited,
  not the cave (9) nor an unknown number.

Tests: `tests/studio/env_words_test.gd::test_the_zone_and_the_world_maps_visited_by_studio_s_numbers`

### STU-337 A character's steps and turns are a move route's, forced at once

On a character (`gp`, `ge(n)`), `move_down`, `move_left`, `move_right`,
`move_up`, the four aslant, `move_random`, `move_away_from_player`,
`move_backward`, `jump(x_plus, y_plus)` and the turns `turn_down`…
`turn_away_from_player` are the move route's step of that name, forced
at once as a route of one step passed over when blocked; with
`turn_enabled` false, a step as it faces, without turning.
`turn_toward_character(character)` turns toward a character (Studio's
view or the engine's); none while its direction is fixed.

- **Given** an event facing down below the player, **when** each turn is
  called, **then** it faces as the move route's would; its direction
  fixed, it does not turn.
- **Given** an event at (2, 2), **when** each step is called, **then** it
  goes where the move route's would; `move_left(false)` steps left still
  facing up.
- **Given** an event below the player, **when** it steps away and jumps 2
  left, **then** it is at (5, 10), then (3, 10); a jump into a wall,
  none.

Tests: `tests/studio/character_moves_test.gd::test_each_turn_as_a_move_route_s_none_while_its_direction_is_fixed`,
`tests/studio/character_moves_test.gd::test_a_character_turned_toward_another_the_player_or_an_event`,
`tests/studio/character_moves_test.gd::test_each_step_as_a_move_route_s_or_as_it_faces_without_turning`,
`tests/studio/character_moves_test.gd::test_a_step_away_from_the_player_and_a_jump`

### STU-338 A character's `through` and an event's lock

`through` reads and sets whether it goes through walls and characters.
`lock()` has an event face the player and keep still while a list runs
(the engine's lock of an event), `unlock()` turns it back, `locked()`
(`lock?`) tells; the player is never locked.

- **Given** an event facing down below the player, **when** locked,
  **then** it faces up, locked; unlocked, down again.
- **Given** the player, **when** locked, **then** it is not.

Tests: `tests/studio/character_moves_test.gd::test_through_read_and_set`,
`tests/studio/character_moves_test.gd::test_an_event_locked_faces_the_player_then_turns_back_the_player_never`

### STU-339 The cell and the event a character faces; the player looks at the main list's event

`front_tile()` is the cell it faces, `[x, y]` from its map's origin;
`front_tile_event()` Studio's view of the event of its map there at its
level, `front_tile_event_id()` its number (null, 0 if none).
`look_this_event()` turns it toward the event the main list runs for, as
the reference's. Without the events, nothing.

- **Given** the player at (5, 6) facing up, **when** asked, **then**
  `[5, 5]`, no event; event 3 there, 3; on another level, none.
- **Given** the main list run for an event right of the player, **when**
  the player looks at it, **then** it faces right; no main event, it
  does not turn.

Tests: `tests/studio/character_moves_test.gd::test_the_cell_and_the_event_faced`,
`tests/studio/character_moves_test.gd::test_the_player_looks_at_the_event_the_main_list_runs_for`,
`tests/studio/character_moves_test.gd::test_the_words_do_nothing_without_the_events`

### STU-340 The player saves or uses a skill on its Pokémon centre sheet until it returns

`gp.enter_in_saving_state()` and `enter_in_using_skill_state()` hold the
player's look's `pokecenter` state: it faces up (saving) or right (a
skill), its drawings 0 to 3 a step each 12 ticks, the last kept.
`return_to_previous_state()` lets the pose go and faces it the way it faced
before the first pose (kept in the story's `studio_prelock_direction`,
removed then), as the reference's. It lets no other held state go; on
another character the words do nothing; a look without the sheet is told
("no pokecenter sheet"), nothing held.

- **Given** the player facing left, **when** it saves, **then** it faces
  up, drawings 0, 1, 2, 3, then 3 kept; returned, nothing held, facing
  left, no drawing kept, no value left.
- **Given** a skill then saving, **when** it returns, **then** it faces as
  before the skill.
- **Given** `fish` held, **when** it returns, **then** `fish` stays; an
  event's words: nothing.
- **Given** a look without `pokecenter`, **when** it uses a skill,
  **then** told once, nothing held, its direction kept.

Tests: `tests/studio/player_poses_test.gd::test_saving_it_faces_up_its_four_drawings_the_last_kept_until_it_returns`,
`tests/studio/player_poses_test.gd::test_a_skill_faces_right_and_a_second_pose_keeps_the_first_direction`,
`tests/studio/player_poses_test.gd::test_returning_lets_no_other_state_go_and_another_character_poses_not`,
`tests/studio/player_poses_test.gd::test_a_look_without_the_pokecenter_sheet_is_told_and_nothing_held`

### STU-341 The player waters berries on Studio's `_misc2` sheet

A look set from Studio's characters takes `<base>_<m|f>_misc2` as its
`watering` state (and the sheets a list's look needs count it).
`gp.enter_in_watering_berries_state()` holds it, the player's steps at
their own pace; `leave_watering_berries_state()` lets it go, no other held
state. On another character, nothing.

- **Given** `hero_m_walk` and `hero_m_misc2`, **when** the look is set,
  **then** its states are `walk` and `watering`.
- **Given** the player, **when** it waters, **then** `watering` held, its
  pace its own; an event leaving, held still; left, nothing held; `fish`
  held, leaving keeps it.

Tests: `tests/studio/player_poses_test.gd::test_the_look_takes_studio_s_misc2_sheet_as_watering`,
`tests/studio/player_poses_test.gd::test_watering_berries_holds_its_sheet_at_the_walk_s_pace_until_left`,
`tests/studio/events_test.gd::test_money_the_battles_music_and_the_player_s_graphic_are_the_engine_s`

### STU-342 `enter_in_running_state` changes nothing

The engine's player runs by its run action. The reference's word, called
while a list runs, walks again at its next frame (switch 52 on, then off).

- **Given** the player, **when** a script makes it run, **then** it does
  not run, nothing held, switch 52 off.

Tests: `tests/studio/player_poses_test.gd::test_running_changes_nothing_the_run_action_runs`

### STU-343 `find_path` flees a character or goes to its map's border

`type: :Character_Reject` flees character `to` until farther than `radius`
(a path `away`); `:Border` goes to its map's side `to` (`:north`, `:south`,
`:east`, `:west`), the line `radius` cells inside it (a path to an
`edge`); `:Coords` and `:Character`, or none, as before. A side, a target
or a type it cannot take is told ("find_path to …", "find_path of type
…"), nothing walked; a map of no size has no border.

- **Given** event 4 on the 12 × 12 map, **when** it goes to each border
  with radius 1, **then** up to y 1, down to y 10, right to x 10, left to
  x 1; the map moved, the line moves with it.
- **Given** `:Character_Reject` to the player, radius 4, **then** a path
  away from it, radius 4; `:Character` and `"Coords"` go to it.
- **Given** a cell to flee, the side `up`, the type `Spiral` or a map of
  no size, **then** each told once, nothing walked.

Tests: `tests/studio/path_and_particle_words_test.gd::test_a_path_to_each_border_of_the_map_within_its_radius`,
`tests/studio/path_and_particle_words_test.gd::test_a_path_fleeing_a_character`,
`tests/studio/path_and_particle_words_test.gd::test_what_a_path_cannot_go_to_is_told_and_nothing_walked`

### STU-344 `fast_travel` runs the player to a cell or a border

`fast_travel(x, y)` has the player find its way to cell (x, y) of its map,
`fast_travel(side)` to its map's border; running, where the reference
sets the player's speed (`ms`, 5) instead.

- **Given** the player, **when** `fast_travel(3, 4)`, **then** a path to
  (3, 4), running; `fast_travel(:west, nil, 4)`, a path to x 0, left.

Tests: `tests/studio/path_and_particle_words_test.gd::test_fast_travel_runs_the_player_to_a_cell_or_a_border`

### STU-345 A particle shown by a name shows once at a time

`particles.add_named_particle(name, character, id, params)` shows the
particle as `add_particle` does, unless the one last shown by `name` is
still on. `add_particle` takes `params` too; neither reads them.

- **Given** a particle on by name `seen`, **when** shown again by that
  name, **then** nothing more; by another name, shown; once ended, shown
  again by `seen`. On a number, not a character, nothing.

Tests: `tests/studio/path_and_particle_words_test.gd::test_a_named_particle_shows_once_at_a_time`

### STU-346 A local variable's true and false, as Ruby's

`get_local_variable`'s `&"toggle"`, `&"and"`, `&"or"` and `&"xor"` work
as Ruby's on the reference's variables: only false and nil are false, 0
(the unset variable's) is true; `and` gives the operand if the variable
is true, else the variable; `or` the variable if true, else the operand;
`xor` two numbers' bits, or true or false against the operand's truth.
Another `xor` is logged and changes nothing. True and false are kept by
the story as the texts `studio:true` and `studio:false`, read back as
true and false (a story value is a number or a text).

- **Given** an unset variable, **when** toggled twice, then and 0, and
  false, and true, or 7, xor true, xor nil, xor 0, or 4, **then** false,
  true, 0, false, false, 7, 7, 7, 7, 7.
- **Given** true set, **then** kept as `studio:true`, read as true; true
  xor 1, false; xor 0, true; 6 xor 3, 5; a text xor 1, logged, kept.

Tests: `tests/studio/event_words_test.gd::test_a_local_variable_s_true_and_false_as_ruby_s`

### STU-347 Studio's words by their French and short names

`demarrer_pc`, `set_ss`, `get_ss`, `attendre_event`,
`attendre_fin_deplacement_cet_event`, `emotion_on_multiple_pnj`,
`appel_menu_equipe`, `ajouter_pokemon`, `ajouter_stocker_pokemon`,
`stocker_pokemon`, `ajouter_pokemon_param`, `renommer_pokemon`,
`ajouter_renommer_pokemon`, `ajouter_oeuf` and `demarrer_combat` are the
words the reference names so (`start_pc`, `set_self_switch`…,
`add_pokemon` for both `ajouter_pokemon` and `ajouter_stocker_pokemon`).

- **Given** a script, **when** it calls each, **then** each does as the English
  word: the local switch set and read, the waits held, the emotions shown,
  the PC and the party screen opened until closed, the Pokémon added,
  stored, named, the egg given, the wild battle of two played.

Tests: `tests/studio/french_names_test.gd::test_local_switches_and_waits_by_their_short_and_french_names`,
`tests/studio/french_names_test.gd::test_emotions_over_several_characters_by_the_french_name`,
`tests/studio/french_names_test.gd::test_the_pc_and_the_party_menu_by_their_french_names`,
`tests/studio/pokemon_words_test.gd::test_the_french_names_add_store_and_name_pokemon_as_the_english_ones`,
`tests/studio/battle_words_test.gd::test_the_wild_battle_word_by_its_french_name`

### STU-348 A message the script waits for, its choices

`await message(text, cancel_type := 0, ...choices)` shows `text` (or the
line of Studio's file it names, `"19, 168"`) and waits until it is read;
the player turns to this event first, unless Studio's switch 28
(`MSG_Noturn`) is on. With choices, it asks them and returns the one
taken, from 0; `cancel_type`, from 1, the one cancelling takes, 0 none.
Without choices it returns 0; without a dialogue, -1 (logged).

- **Given** an event left of the player, **when** its script says a
  message, **then** the player faces it, the script holds until it is
  read, and gets 0; with switch 28 on, the player stays as it stood.
- **Given** three choices, **when** the third is taken, **then** 2;
  cancelled with `cancel_type` 2, 1; with 0, cancelling does nothing.
- **Given** no dialogue, **when** a message is said, **then** -1, logged
  once; a yes or no is false.

Tests: `tests/studio/message_words_test.gd::test_a_message_waits_until_read_the_player_turned_to_the_event`,
`tests/studio/message_words_test.gd::test_a_message_s_choices_return_the_one_taken_and_cancel_takes_cancel_type_s`,
`tests/studio/message_words_test.gd::test_without_a_dialogue_a_message_is_minus_one_and_a_yes_no_false`

### STU-349 A yes or a no

`await yes_no_choice(text, yes := null, no := null)` asks `text` with the
engine's yes and no (`wg.yes`, `wg.no`), or the words given; cancelling
takes the no. True if the yes is taken.

- **Given** the question, **when** the yes is taken, **then** true; the
  no or a cancel, false; with "Boy" and "Girl", those are the choices.

Tests: `tests/studio/message_words_test.gd::test_yes_no_choice_is_true_on_the_yes_its_cancel_the_no`

### STU-350 Studio's system messages by name

`await show_message(name, options := {})` says Studio's message `name`,
as `message()`: `received_pokemon`, `give_nickname_question`,
`is_nickname_correct_qesion`, `pokemon_stored_to_box` (its file 8999),
`bag_store_item_in_pocket` (its item file, line 9),
`pokemon_shop_unavailable` (file 9003). `options`, Ruby's keyword
arguments, give its values as the reference's: `pokemon` (`pokemon_1`…)
`[VAR PKNAME(000n)]` the species' name and `[VAR PKNICK(000n)]` its own,
`item` (`item_1`…) `[VAR ITEM2(000n)]` the item's name (its id or Studio's
number), `num1`, `num2`, `num3` (`num1_1`…) the number codes, `header` a
text before it, another key (`"[TEAM]"`) that token. Another name: logged,
nothing said.

- **Given** a nicknamed Pokémon, **when** `received_pokemon` is said with
  it and a header, **then** the header, the nickname and the species'
  name show, a second Pokémon's too; an item's message shows its name by
  Studio's number, its number and a token's value; a line not imported
  is Studio's own; an unknown name is logged once.

Tests: `tests/studio/message_words_test.gd::test_show_message_says_a_system_message_its_values_from_its_options`

### STU-351 The player's name asked

`await name_player(default_name, character_filename, max_char := 12,
options := {})` opens the naming screen, `default_name` to start with,
`max_char` letters at most, the sheet `characters/<character_filename>`
beside it; the name confirmed is the trainer's. `options`: `message`,
the question as `[file, line]` of Studio's text files (`[43, 0]`), or a
text; `set_appearance` (true) gives the player the look of
`character_filename` without its gender and state ending (`_m_walk`,
`_f_…`, `_nb…`), whose `m` or `f` sets the gender played. The gender is
set before the name: the engine's trainer keeps a name for each.

- **Given** `"Red"`, `"hero_f_walk"` and 5, **when** "dy" is typed,
  **then** the screen allowed 5 letters, a girl named "Reddy" is played,
  her look `hero`.
- **Given** `set_appearance = false` and a question, **when** confirmed,
  **then** "Ash", the look and gender kept, 12 letters allowed.

Tests: `tests/studio/message_words_test.gd::test_name_player_names_the_trainer_and_gives_its_look_and_gender`,
`tests/studio/message_words_test.gd::test_name_player_s_keywords_its_question_and_no_look`

### STU-352 The camera slides to an event or a cell

`await move_camera_to_event(event_id, duration, block_interpreter := true,
options := {})` slides the view over `duration` seconds until event
`event_id` (-1 the player) is at its centre, held within the map; it stays
so, the player walking, until moved again. `move_camera_to_tiles(x, y, …)`
slides it to cell (`x`, `y`) of the map shown, counted from its origin.
The script waits unless `block_interpreter` is false; Ruby's keyword
argument `distortion` (in `options`, or in place of `block_interpreter`)
is `UNICITY_DISTORTION` (steady, the default) or `SMOOTH_DISTORTION` (the
reference's `1 − cos(π/2 · t^1.5)^5`); another is logged and steady. A
move takes the last one's place, from where the view is. Event 0 or one
missing: nothing.

- **Given** an event 3 cells right of the player, **when** the camera
  moves to it, **then** the view is 3 cells right once the script goes on;
  to -1, back on the player; to 0, even from an event's script, or 9,
  unchanged.
- **Given** a move not blocking, **when** awaited, **then** the script goes
  on at once and the view arrives after; a move from 3 cells right starts
  there; a move after it stops it.
- **Given** a map placed 2 cells right and 1 down, **when** the camera
  moves to cell (5, 2), **then** that cell of the map, 4 cells above the
  player.

Tests: `tests/studio/camera_words_test.gd::test_the_view_slides_to_an_event_the_script_waiting`,
`tests/studio/camera_words_test.gd::test_the_view_slides_to_a_cell_the_script_going_on_if_not_blocking`,
`tests/studio/camera_words_test.gd::test_the_camera_s_distortions_steady_or_slow_at_both_ends`

### STU-353 The party's Pokémon given levels or experience

`await give_level(index, amount, options := {})` grows the party's
Pokémon `index` by `amount` levels as a Rare Candy does (PKM-057,
PKM-058): each level's sound, message and stats screen, its moves
taught, then whether it evolves. `await give_exp(index, amount, …)`
gives it `amount` experience, a level at a time, without the stats
screen (`give_experience`); `index` is held within the party, as the
reference's. `give_level_all` and `give_exp_all` do so for each.
`options`, Ruby's keyword `force_evolution`: the evolution may not be
cancelled (PTY-090). An egg, or one at the level limit, is left as it is;
`give_level` on an index with no Pokémon is logged.

- **Given** Pichu at 9 evolving at 11, **when** given 3 levels, **then**
  three stats screens, one evolution, a Pikachu at 12.
- **Given** a Pichu at 5, **when** given 10 experience at index 7, **then**
  10 more; given its next level's at -2, level 6, no stats screen.
- **Given** a Pichu, an egg and one at the limit, **when** all are given 2
  levels, **then** only the first grows; experience the same.

Tests: `tests/studio/grow_words_test.gd::test_give_level_grows_as_a_rare_candy_its_stats_shown_then_it_evolves`,
`tests/studio/grow_words_test.gd::test_an_evolution_cancelled_unless_forced`,
`tests/studio/grow_words_test.gd::test_give_exp_gains_experience_without_the_stats_its_index_held_in_the_party`,
`tests/studio/grow_words_test.gd::test_the_whole_party_an_egg_and_one_at_the_limit_left_as_they_are`

Why: the reference's `give_level` says each level without the stats
screen; the engine's one way of growing a level shows them.

### STU-354 Studio's switches 56 to 60 say the weather shown

The `weather` config's `weather_flags` turns story flags on while their
weather shows, those of the others cleared, as soon as it changes: a
zone's, a map's, an event's, Defog's `none`. A Studio project's, imported
or installed: 56 rain (an event's storm too), 57 sun, 58 sandstorm, 59
hail and snow, 60 fog.

- **Given** rain, snow then hail, **when** each shows, **then** only its
  flags are on; a flag two share stays on; cleared on the map, none.
- **Given** a Studio project, **when** the player enters a zone of rain,
  then one of snow, **then** switch 56 is on at once, then 59 alone.

Tests: `tests/weather/weather_test.gd::test_the_flags_of_the_weather_shown_are_on_the_others_cleared`,
`tests/studio/weather_switches_test.gd::test_a_zone_s_weather_turns_its_switch_on_at_once_the_last_one_s_off`,
`tests/studio/data_import_test.gd::test_the_weather_drawn_on_every_map_as_studio_s_unless_the_game_says_otherwise`

Why: the reference sets these switches only through `apply_weather`
(an event's weather, a zone's, a battle's), and lists 59 twice, so its
hail turns 59 off as soon as it is on and its snow has none; here they
follow the weather shown on the map, a battle's own weather left out.

### STU-355 `$env`'s weather by the reference's numbers and names

`env.apply_weather(id, duration)` puts the reference's weather on, by its
number (0 none, 1 rain, 2 sun, 3 sandstorm, 4 hail, 5 fog, 6 harsh sun,
7 heavy rain, 8 strong winds, 9 snow) or name, at the weather's power:
its hail as the engine's snow, its snow as the game's first weather of the
`snow` category (else as its hail), its harsh sun and heavy rain as
sun and rain, its strong winds and an unknown one as none.
`current_weather()`, `current_weather_db_symbol()` and the questions
(`rain()`, `global_rain()`, `hail()`, `global_snowing()`, `normal()`…)
read the weather shown back: one of the `snow` category as its snow, any
other `snow` as its hail, a storm as its rain, a
weather it has not as none.

- **Given** the rain at power 4, **when** a script calls
  `env.apply_weather(4)`, **then** snow shows at power 4, read as hail
  (4), `global_snowing()` too.
- **Given** a game's `flakes` of the `snow` category, **when** a script
  calls `env.apply_weather(9)`, **then** they show, read as snow (9),
  `snowing()` and `global_snowing()`.
- **Given** a game's own `hardrain`, **when** it shows, **then**
  `hardrain()` and `global_rain()`, number 7.

Tests: `tests/studio/env_words_test.gd::test_the_weather_put_on_and_read_by_the_reference_s_numbers_and_names`,
`tests/studio/env_words_test.gd::test_the_words_answer_nothing_without_the_events`

Why: the reference's `apply_weather` sets its environment's weather (the
one battles take) and its switches but draws nothing, the screen's
weather drawn apart; the engine has one weather, the one shown, so it is
put on there and shows. Its `duration` (a
battle's) and `weather_duration` are left out. Its zones' and events'
snow is its hail, so `snowing()` holds only for a weather the game gives
the `snow` category.

## Studio's PC

### STU-095 Studio's PC has 16 battle boxes of 6, the reference's keys and its sounds

The `boxes` config of a Studio project has the reference's 16 battle
boxes of 6 and the PC's keys: R2 the next view, L2 the next way of
choosing, X the marked Pokémon moved, L and R another battle box, Y the
details. Studio's keys get the reference's L, R, L2 and R2 (`button_l`,
`button_r`, `button_l2`, `button_r2`): F, G, R and T on the keyboard, the
shoulders and triggers on a pad, taken back on uninstall. The sound
design's `pcStart` and `pcShutdown` are the roles `pc_on` and `pc_off`.

- **Given** a Studio project, **when** the layer is installed, **then**
  the boxes have 16 battle boxes of 6 and those keys; F is `button_l`,
  the right trigger `button_r2`; uninstalled, `button_l` is gone.
- **Given** the sound design's `pcStart` and `pcShutdown`, **then** they
  are `pc_on` and `pc_off`.

Tests: `tests/studio/studio_pc_test.gd::test_studio_s_pc_has_16_battle_boxes_of_6_and_the_reference_s_keys`, `tests/studio/studio_pc_test.gd::test_studio_s_pc_sounds_are_the_engine_s_pc_on_and_pc_off`, `tests/studio/keys_test.gd::test_written_into_a_project_s_input_settings_its_dead_zones_kept_once`

### STU-096 The PC's words are Studio's lines, its names and counts the engine's placeholders

The box screen's words say Studio's lines (file 9007's, file 33's, file
43's 10th), as `texts.md` lists them; Studio's `%<name>s` is the
engine's `{pokemon}` there, its `%<count>d` and `%<box>s` the engine's
`{count}` and `{box}`, its `[VAR PKNICK(0000)]` `{pokemon}`. Remove box,
the keys and the views and ways of choosing stay the game's.

- **Given** file 9007's lines and file 33's, **when** the layer is
  installed, **then** "What to do with Pichu?", "What to do with 3
  Pokémon?", "ADD BOX", "Pichu was released."; in French, "Que faire
  avec Pichu ?".

Tests: `tests/studio/studio_pc_test.gd::test_the_pc_s_words_are_studio_s_lines_its_names_and_counts_the_engine_s`

### STU-097 `start_pc` opens the box screen, the script waiting until it closes

The box screen plays its own sounds (`pc_on`, `pc_off`): the reference's
`pcStart` and `pcShutdown`. Without screens, it is reported unsupported.

- **Given** a script `await start_pc()`, **when** it runs, **then** the
  box screen is open and the script waits; closed, the script ends.

Tests: `tests/studio/script_context_pc_test.gd::test_start_pc_opens_the_box_screen_and_the_list_waits_until_it_closes`

### STU-466 With items kept at the PC, `start_pc` asks; the storage system still opens the boxes alone

`demarrer_pc` too, both by `Wildgrass.pc.open()` (PCS-059).
`open_pokemon_storage_system` opens the box screen whatever the PC has.

- **Given** the storage on, **when** a script runs `await start_pc()`,
  **then** the PC asks, the script waiting until the player leaves it.

Tests: `tests/studio/script_context_pc_test.gd::test_the_items_kept_at_the_pc_start_pc_asks_and_the_storage_system_opens_the_boxes_alone`

### STU-103 `open_pokemon_storage_system` opens the box screen without its start sound, the script waiting until it closes

As the reference's storage screen alone (PCS-043).

- **Given** a script `await open_pokemon_storage_system()`, **when** it
  runs, **then** the box screen is open and the script waits; closed,
  the script ends.

Tests: `tests/studio/script_context_pc_test.gd::test_the_storage_system_opens_the_box_screen_without_its_start_sound`

### STU-467 `open_mystery_gift` and `mystery_gift` open the mystery gifts' menu, the script waiting until it closes

By `Wildgrass.mystery_gifts.open()` (GFT-033). Without screens, reported
unsupported.

- **Given** a script `await mystery_gift()`, **when** it runs, **then** the
  menu is open and the script waits; closed, the script ends.

Tests: `tests/studio/mystery_gift_words_test.gd::test_the_words_open_the_menu_and_the_list_waits_until_it_is_left`,
`tests/studio/mystery_gift_words_test.gd::test_without_screens_the_words_are_reported_and_the_list_goes_on`

### STU-468 The mystery gifts' screens speak the project's lines

Files 55, 9000, 9006 and 9010, as [Texts](texts.md) lists them; `[GIFT]` is
the gift's title, the spaces round a line left out.

- **Given** line 6 of file 9010 "Vous avez reçu [GIFT] !", **when** the gift
  Fleur is received, **then** "Vous avez reçu Fleur !".

Tests: `tests/studio/mystery_gift_words_test.gd::test_the_screens_speak_the_project_s_lines_and_the_title_takes_its_place`

### STU-469 The Poké Radar speaks the project's lines and plays its sounds

`poke_radar` is known by its id. Its charge is line 6 of file 100039,
nothing here line 7; `radar_grass` is the reference's `audio/se/se_step_grass`,
`radar_shiny` its `audio/se/se_shiny`.

- **Given** the project's two lines, **when** the Radar says its charge or
  that nothing is here, **then** it says them, the charge in its place.
- **Given** the project's files, **when** its sounds are read, **then** both
  roles are theirs; a file not found, the role is left out.

Tests: `tests/studio/wild_words_test.gd::test_the_poke_radar_s_words_are_studio_s_lines`,
`tests/studio/sounds_test.gd::test_the_poke_radar_s_sounds_are_the_reference_s_own_files`

### STU-104 `storage.any_pokemon_alive()` says whether the PC holds a Pokémon able to fight

Its boxes and its battle boxes: a Pokémon with HP, not an egg.

- **Given** an empty PC, a fainted Pikachu and an egg in its boxes,
  **when** a script asks, **then** false.
- **Given** an Eevee in a battle box, or the Pikachu with 1 HP, **when** a
  script asks, **then** true.

Tests: `tests/studio/script_context_party_test.gd::test_the_pc_holds_a_pokemon_able_to_fight_as_studio_s_scripts_ask_battle_boxes_too`

### STU-098 Studio's PC is drawn as the reference draws it

`WgStudioBoxesScreen` (`studio_boxes_screen.tscn`): the box's wallpaper
`pc/f_<n>` and name on `pc/t_<n>`, its places 32 apart from (8, 54) on
`pc/slots`, the arrows `pc/arrow_frame_l` and `_r` nudged 2 pixels out
and back as the box changes; the party's places at the reference's six
corners on `pc/party_pkmn` (`_items`, `_battle` by view), under "Party"
or, in the battle view, the battle box's name between L and R; the view's
band (`pc/win_modes`) and the view and way of choosing (`pc/modes`); the
frame `pc/frame` over all but the key bar. A picked Pokémon's icon rises
4 pixels over its shadow in `pc/select`; in the item view the icons fade
to half, grey without an item, their items' icons over them. Its pictures
are read as the game starts, the 16 wallpapers too; the import copies
every picture of `graphics/interface/pc`.

- **Given** a Pokémon in place 7, **then** it stands at (40, 86), 32
  wide; party place 1 at (272, 80); the band its first row.
- **Given** the cursor on the box's name, **when** right is pressed,
  **then** the next box shows and the right arrow goes to 136 and back.
- **Given** the item view, **then** Pichu holding a Potion shows its icon
  half faded, the Potion over it; Ralts holding nothing, grey.

Tests: `tests/studio/boxes_look_test.gd::test_the_box_and_the_party_stand_where_the_reference_draws_them`, `tests/studio/boxes_look_test.gd::test_the_box_s_arrows_are_nudged_as_the_box_changes`, `tests/studio/boxes_look_test.gd::test_the_item_view_fades_the_icons_greys_those_holding_nothing_and_shows_items`, `tests/studio/boxes_look_test.gd::test_a_picked_pokemon_s_icon_rises_over_its_shadow_in_its_frame`, `tests/studio/boxes_look_test.gd::test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing`, `tests/studio/boxes_look_test.gd::test_the_importer_copies_every_pc_picture`, `tests/studio/boxes_look_test.gd::test_a_second_opening_builds_nothing_again`

### STU-099 The hand bobs, glides and takes its view's colour; keys wait while things move

The cursor is the reference's hand: blue in the Pokémon view, yellow in
the item view, red in the battle view, green while grouping; over a place
it bobs 0 to 5 pixels up and down every 1.2 seconds, and glides to a new
place in 0.05 seconds; on the box's name it is hidden. While it glides,
an arrow is nudged or the details panel slides, keys are dropped,
quietly.

- **Given** the hand on the first place, **when** right is pressed,
  **then** it glides to (49, 42), a key pressed meanwhile dropped; half a
  second on, it stands 5 pixels up.

Tests: `tests/studio/boxes_look_test.gd::test_the_hand_glides_bobs_and_takes_its_view_s_colour`

Why: the reference takes no key until its composition is done.

### STU-100 The key bar says what the keys do there; a question asks by the bottom right, impossible choices left out

Select, Details, Quit; on the box's name Options, Previous, Next; in the
battle view (one at a time) Select, Previous, Next on L and R; quick with
a Pokémon lifted, Swap; grouped, Move on X; Clear on B while something is
lifted or marked. While choosing, Cancel alone. A question is asked on the
bottom line (none when lifting the quick way), its choices by the bottom
right; the impossible ones left out, as the bag's and the party's
(PCS-009). Yes or no is asked No first, cancel saying no.

- **Given** a party's Pokémon holding nothing, **when** confirm is
  pressed, **then** Move and Give alone are asked, the key bar says
  Cancel alone.
- **Given** an empty box, **when** Remove box is chosen, **then** "No",
  "Yes" are asked by the bottom right.

Tests: `tests/studio/boxes_look_test.gd::test_the_key_bar_says_what_the_keys_do_there`, `tests/studio/boxes_look_test.gd::test_impossible_choices_are_left_out_as_the_bag_s_and_the_party_s`, `tests/studio/boxes_look_test.gd::test_removing_a_box_asks_no_or_yes_by_the_bottom_right`

Why: the reference greys a choice that can't be taken (`disable_detect`)
and buzzes when it is confirmed, in its PC as in its bag and party; Studio's
PC leaves it out, as the engine's bag and party already do, so the three
menus agree. Chosen by Ludovic, 2026-12-19.

Why: the reference's key bar (file 9007's 14 to 23) says Clear on B in
the quick and grouped ways even with nothing selected, where its B does
nothing; the engine's B leaves there (feature 37's decisions), so the bar
says Quit.

### STU-203 Up or down held on a question's choices goes again every 0.15 s, a press while resting or waiting quiet

As the reference's choices, on the PC, the bag and the party alike (their
frame): held, the key moves at once, then each 0.15 s (SSC-029's rest
between two); a key taken while the choices wait or rest does nothing
and makes no sound.

- **Given** the PC asking what to do with a Pokémon, **when** down is
  pressed before the quarter second, **then** nothing moves, quietly;
  held after, **then** a move at once, one at 0.15 s, one at 0.3 s; up
  pressed at once after, quiet.

Tests: `tests/studio/boxes_look_test.gd::test_up_or_down_held_on_the_choices_goes_again_every_rest`

### STU-101 The details panel slides up and down and turns its last line every 2 seconds

`WgStudioBoxDetails` on `pc/resume`: the number, the species, the front
standing centred on (55, 142), the name, the gender, the level after
`pc/lv_` at (62, 161), the types, shiny and Pokérus; its last line the
nature, then the ability, then the item, each 2 seconds. An egg shows its
species, picture and name only. Hidden, it stands at (210, 200), its top
showing; shown, it slides to (210, 10) in 0.2 seconds, and back down as
the cursor leaves the box. Down and with nothing turning, it does nothing
each frame.

- **Given** Pichu holding a Potion, **when** details is pressed, **then**
  the panel is halfway in 0.1 seconds, up in 0.2; "172", "Pichu", "10";
  its last line "Hardy", 2 seconds on "Static", then "Potion".
- **Given** an egg, **then** no number, level, nature nor marks.

Tests: `tests/studio/boxes_look_test.gd::test_the_details_panel_slides_up_and_down_and_turns_its_last_line`, `tests/studio/boxes_look_test.gd::test_an_egg_s_details_show_its_species_picture_and_name_only`

Why: the reference draws its level under the panel's background, never
seen; feature 37's decisions show it where its designer placed it.

### STU-102 The PC's first opening holds a frame under 16 ms; the rest follows a frame each

The first opening draws the box, the party, the panel's background and the
hand; the frames after make the key bar, then the panel's texts with the
bottom line and the choices, then the places' item icons, each made at
once if needed sooner (a question, the details). An item's icon not read
yet is asked once, read in a thread (`Wildgrass.boxes.fetch`), shown on
every place waiting for it once read; one the thread cannot read is read
at once, reported if missing, never asked again.

- **Given** the PC opened the first time, **then** no key bar; a frame
  on, the key bar, no panel texts; a frame on, the texts and the choices;
  a frame on, every place's item icon, hidden.
- **Given** two Pokémon holding a Potion whose icon is not read, **when**
  the item view shows, **then** it is asked once, no icon shows; once
  read, both show it.
- **Given** a Potion's icon the threads cannot read, **when** they give
  nothing, **then** it is read at once, reported missing, asked no more.
- **Given** a Potion's icon read already and a Berry's the threads refuse,
  **when** the item view shows, **then** both show at once.
- **Given** the PC just opened, **when** the box's options are asked or a
  line said, **then** the key bar and the choices are made first.
- **Given** the game starting, **when** the look is prepared, **then** the
  PC's sounds are read (PCS-042).

Tests: `tests/studio/boxes_look_test.gd::test_the_first_opening_leaves_its_key_bar_texts_and_item_icons_to_the_frames_after`, `tests/studio/boxes_look_test.gd::test_an_item_icon_not_read_yet_is_asked_of_the_threads_once_and_shown_once_read`, `tests/studio/boxes_look_test.gd::test_an_item_icon_the_threads_cannot_read_is_read_at_once`, `tests/studio/boxes_look_test.gd::test_an_item_icon_read_already_or_the_threads_refuse_shows_at_once`, `tests/studio/boxes_look_test.gd::test_a_question_asked_before_the_look_is_finished_finishes_it`, `tests/studio/boxes_look_test.gd::test_a_line_said_before_the_look_is_finished_finishes_it`, `tests/studio/boxes_look_test.gd::test_its_look_reads_the_pc_s_sounds_as_the_game_starts`

Why: built at once, the first opening held the frame 17 to 19 ms on the
sample game (the key bar's words 3 to 5 ms, the panel's texts 6, the PC's
sound 2 to 3); spread, it holds it 11 to 12 ms, no frame after over
10 ms, and the item view's first showing 5 to 9 ms where its icons read at
once held it 19 to 65 ms.

### STU-208 The PC's arrows, marks and battle keys take the pointer, never while the hand glides

A click on a box's arrow shows the box before or after; on the view's or
the way's mark, the next; on a battle box's key, the battle box before or
after; on the name's frame, the box's choices. The places and the name's
frame take hover as the engine's. Nothing is read while the hand glides,
an arrow is nudged or the panel slides. The marks are as large as their
pictures.

- **Given** the hand gliding to the box's place 8, **when** the pointer
  moves onto place 9, **then** the cursor stays on 8.
- **Given** the battle view, **when** its right key is clicked, **then**
  the second battle box shows.

Tests: `tests/studio/boxes_look_test.gd::test_the_mouse_reaches_the_places_the_name_the_arrows_and_the_marks`

## Studio's world map

### STU-125 `world_map` opens the town map, the script waiting until it closes, then two frames

As the reference's `world_map` (`carte_du_monde`): the town map (MVE-113),
the list then waiting two frames. Without screens, it is reported
unsupported.

- **Given** a script `await world_map(&"view")`, **when** it runs,
  **then** the town map is open and the script waits; closed, the script
  ends and the list waits 2/60 s.

Tests: `tests/studio/world_map_words_test.gd::test_world_map_opens_the_town_map_the_list_waiting_until_it_closes_then_two_frames`

### STU-126 A world map is named by its number in Studio

`world_map`'s second argument and `$env`'s words name a world map by the
number Studio gives it, kept by the import (PKM-094). A number no world map
has is logged; `world_map` then shows the player's.

- **Given** world maps 0 the isle and 1 the far land, **when** a script
  runs `await carte_du_monde(&"view", 0)`, **then** the isle is shown;
  with 7, the far land, and "no world map numbered 7" logged.

Tests: `tests/studio/world_map_words_test.gd::test_a_world_map_s_number_opens_that_one_and_its_french_name_too`,
`tests/studio/data_import_test.gd::test_world_maps_become_the_game_s_their_names_keyed_their_pictures_copied`

### STU-127 Fly's mode opens the fly world map; the zone chosen is flown to by common event 15

`world_map(:fly)`, or a text of three letters as the reference reads it,
opens the world map in mode `fly` (MVE-134); a zone chosen, Fly goes there
(MAP-063): Studio's `map` config sets `fly_event` 15 and `fly_values`
variables 26 to 28, the map's number, x and y, as the reference. Any
other mode is the town map's. A Studio zone's fly point is its `warp`
(PKM-093).

- **Given** `world_map("fly")` and the port visited with its point (5, 7),
  **when** the port is chosen, **then** the script goes on, variables 27
  and 28 are 5 and 7 and common event 15 is wanted.

Tests: `tests/studio/world_map_words_test.gd::test_fly_s_mode_flies_to_the_zone_chosen_by_common_event_15`

### STU-128 `$env` puts the player elsewhere on the world map until reset

`env.set_worldmap_position(x, y, id)` puts the player's cell, and its
world map when `id` is given (MVE-104); `env.reset_worldmap_position()`
gives them back. Without zones, `env` is null.

- **Given** `env.set_worldmap_position(3, 1, 0)`, **when** the town map
  asks, **then** the player is on the isle at (3, 1); reset, back.

Tests: `tests/studio/world_map_words_test.gd::test_env_puts_the_player_elsewhere_on_the_world_map_until_reset`,
`tests/studio/world_map_words_test.gd::test_without_zones_env_is_null`

### STU-129 `$env` puts a script's markers on a world map and takes them off

`env.add_worldmap_custom_icon(name, id, x, y, ox, oy)`, centred by
default; `env.remove_worldmap_custom_icon(name, id, x, y)` takes every
marker of that name off the cell (MVE-105).

- **Given** two stars and a flag added, **when** a star is removed,
  **then** one star stays on the isle, the flag on the far land.

Tests: `tests/studio/world_map_words_test.gd::test_env_puts_a_script_s_markers_and_takes_them_off`


## Studio's quest book

### STU-170 `quest_book` opens the quest book, the script waiting until it closes, then two frames

As the reference's `quest_book` (`livre_quetes`, `quest_ui`): the quest
book (SCR-088), the list then waiting two frames. Without screens, it is
reported unsupported.

- **Given** a script `await quest_book()`, **when** it runs, **then** the
  book is open and the script waits; closed, the script ends and the list
  waits 2/60 s.

Tests: `tests/studio/quest_book_words_test.gd::test_quest_book_opens_the_book_the_list_waiting_until_it_closes_then_two_frames`

### STU-171 A Studio quest's goals name whom to speak to or beat, and its own goals say Studio's text

The import keeps the character's name written in a `speak_to` or
`beat_npc` goal as its `name`, and a `custom` goal's line as its `text`,
Studio's text of quests' goals (100070) at the number it gives.

- **Given** quest 0's goal to speak to Malo and quest 2's own goal 1,
  **when** the book says them, **then** "Speak to Malo" and Studio's line
  1, "Ring the bell".

Tests: `tests/studio/quests_test.gd::test_the_book_names_whom_to_speak_to_or_beat_and_says_a_quest_s_own_goal_its_text`


### STU-326 A quest started is new until the player has seen it

`quests.is_new(n)` (`new?`; `new` is every script's constructor) holds
for an active quest the player has not seen since it started;
`seen_by_player(n)` records it seen in the story and answers true if it
was new. Started again, a quest is new again.

- **Given** quest 2 not started, **when** asked, **then** not new, not
  seen; started, new; seen, true once, then not new.
- **Given** quest 2 failed, **when** started again, **then** it is new.

Tests: `tests/studio/script_context_quests_test.gd::test_a_quest_started_is_new_until_seen_by_the_player_new_again_once_restarted`

### STU-422 `quests.add_item(id, nb)` counts an item for the quests asking for it, the bag left as it is

By its symbol or its number, one if no count is given. The bag counts
what it receives by itself (`bag.add_item`).

- **Given** a quest for 9 potions, **when** `add_item` runs with the
  symbol, then with its number and 3, **then** 1, then 4; an item of no
  such number, nothing; the bag has none.

Tests: `tests/studio/script_context_quests_test.gd::test_an_item_told_by_its_symbol_or_number_counts_for_the_quests_not_in_the_bag`

### STU-423 `wait_for_player` waits for the player's route or path

`attendre_joueur` too: `wait_event(0)`.

- **Given** both, **when** a script runs them while the player walks a
  route, **then** the list is held twice until it ends.

Tests: `tests/studio/french_names_test.gd::test_local_switches_and_waits_by_their_short_and_french_names`

## Studio's mining game

### STU-172 `mining_game` without the Explorer Kit only says the wall's or the rock's words

As the reference: the rock's words for an event whose name holds
`miningrock`, the wall's otherwise, then two frames, and nothing more.

- **Given** no Explorer Kit and an event `§miningrock1`, **when** its
  script says `await mining_game()`, **then** "It seems the rock could be
  mined.", the list waiting 2/60 s, no game and the event kept.

Tests: `tests/studio/mining_words_test.gd::test_without_the_explorer_kit_the_wall_or_the_rock_is_only_said`

### STU-173 With the Explorer Kit, `mining_game` asks; yes plays a game, then the event is erased for good

The game is the mining game (MIN-012) of `wanted`: nothing, a number of
items, or their ids; to `music`, Studio's file, the `mining` sound's by
default. `{"delete_after": false}`, in `music`'s place or after it, keeps
the event.

- **Given** the kit, **when** `mining_game(3)` is answered no, **then**
  nothing is played; yes, a game of three items, then two frames, and the
  event erased for good.
- **Given** three items asked and `delete_after` false, **when** the game
  is over, **then** those three were buried, and the event is kept.

Tests: `tests/studio/mining_words_test.gd::test_with_the_kit_no_plays_nothing_yes_a_game_then_the_event_erased`,
`tests/studio/mining_words_test.gd::test_a_game_kept_on_asked_its_items_named`

### STU-174 `mining` reads and sets the mining game's record and modes by Studio's names

`mining` is the reference's `PFM.game_state.mining_game`: `first_time`,
`dynamite_unlocked`, `hard_mode`, `nb_game_launched`, `nb_game_success`,
`nb_game_failed`, `nb_items_dug`, `nb_pickaxe_hit`, `nb_mace_hit`,
`nb_dynamite_hit`.

- **Given** a record, **when** a script reads it and sets the modes,
  **then** it reads the engine's numbers, and the modes are set.

Tests: `tests/studio/mining_words_test.gd::test_mining_reads_and_sets_the_record_and_the_modes_by_studio_s_names`

### STU-175 The mining game's words are file 9005's lines, its text variables the engine's

`[NB_ITEM]` is the items' count, `[NAME_ITEM]` the item's name.

- **Given** file 9005, **when** the game says its ping and an item
  obtained, **then** Studio's lines, the count and the name in place, in
  English and in French.

Tests: `tests/studio/mining_texts_test.gd::test_the_mining_words_are_file_9005_s_lines_their_variables_the_engine_s`

### STU-176 The mining game's music and sounds are the reference's own files

`mining` is `audio/bgm/mining_game`; the effects are those of
`audio/se/mining_game/` (`mining_dug` its `fully_reveal`, `mining_fall`
its `collapse`), the tool taken `audio/se/choose`.

- **Given** an import, **when** the sounds are named, **then** `mining`
  is the music `audio/bgm/mining_game`, `mining_dug` the effect
  `audio/se/mining_game/fully_reveal`.

Tests: `tests/studio/sounds_test.gd::test_the_mining_game_s_music_and_sounds_are_the_reference_s_own_files`

## Studio's picture puzzle

### STU-191 `puzzle_alpha` opens the puzzle on `puzzle_ruines <id>`, its switch off, then on once won

As the reference's `puzzle_alpha(id = 1, switch = 97)`: the switch goes
off, the picture puzzle (GAM-001) opens on the look's interface picture
`puzzle_ruines <id>`, and once it closes the switch is on if it was won;
then two frames.

- **Given** switch 97 on, **when** a script says `await puzzle_alpha(2)`,
  **then** the switch is off while the puzzle `puzzle_ruines 2` is open;
  won, it is on once it closes, the list waiting 2/60 s.
- **Given** `puzzle_alpha(1, 12)`, **when** the puzzle is given up,
  **then** switch 12 stays off, switch 97 untouched.

Tests: `tests/studio/picture_puzzle_words_test.gd::test_the_puzzle_opens_on_its_picture_its_switch_off_then_on_once_won`,
`tests/studio/picture_puzzle_words_test.gd::test_the_puzzle_given_up_leaves_its_switch_off_its_first_picture_by_default`

### STU-192 The picture puzzle's sounds are the reference's own files, at its volumes

`puzzle_step` is `audio/se/psn` at 80, `puzzle_carry` `audio/se/hitlow` at
80, `puzzle_lay` `audio/se/hitlow`, the jingle `puzzle_won`
`audio/me/rosa_yourpokemonevolved`; a piece taken has none.

- **Given** an import, **when** the sounds are named, **then**
  `puzzle_step` is the effect `psn` at volume 80, `puzzle_won` the jingle.

Tests: `tests/studio/picture_puzzle_words_test.gd::test_the_puzzle_s_sounds_are_the_reference_s_files_at_its_volumes`

### STU-193 The look's import copies every picture puzzle's picture

Every `graphics/interface/puzzle_ruines *` picture of the project goes to
the look's interface folder, whatever its letters' case.

- **Given** `puzzle_ruines 1`, `Puzzle_Ruines fond2` and other pictures,
  **when** the look is imported, **then** only those two are copied.

Tests: `tests/studio/picture_puzzle_words_test.gd::test_the_look_s_import_copies_every_picture_puzzle_s_picture_only`

## Studio's casino

### STU-194 `casino(&"slotmachine")` opens the slot machine on the coin case

As the reference's `casino(kind = :voltorb_flip, speed = 2)`: nothing while
the coin case, variable 41, is empty; `slotmachine` opens the slot machine
(GAM-010) on it, its reels turning `speed` pixels a frame, and once it
closes, two frames.

- **Given** 30 coins in variable 41, **when** a script says
  `await casino(&"slotmachine", 3)`, **then** the slot machine pays its bets
  from variable 41, its reels turning 3 pixels a frame; closed, the list
  waits 2/60 s.
- **Given** no coin, **when** the casino is called, **then** nothing opens
  and nothing waits.

Tests: `tests/studio/casino_words_test.gd::test_the_slot_machine_opens_on_the_coin_case_at_its_speed_then_two_frames`,
`tests/studio/casino_words_test.gd::test_without_a_coin_nothing_opens_nor_waits`,
`tests/studio/casino_words_test.gd::test_the_slot_machine_s_speed_is_2_by_default`

### STU-195 `casino()` opens Voltorb Flip on the coin case; another kind does nothing

Voltorb Flip (GAM-018) is the casino's game by default; once it closes,
two frames. Another kind opens nothing and waits for nothing.

- **Given** 30 coins in variable 41, **when** a script says
  `await casino()`, **then** Voltorb Flip opens on variable 41; closed,
  the list waits 2/60 s.
- **Given** `casino(&"roulette")`, **when** it runs, **then** nothing
  opens nor waits.

Tests: `tests/studio/casino_words_test.gd::test_voltorb_flip_by_default_opens_on_the_coin_case_another_kind_does_nothing`

### STU-196 Voltorb Flip's lines take the number Studio writes with printf

Its lines are Studio's `9000` lines 123 to 145, Yes and No lines 95 and
96. In the lines asking to play, to quit, the coins pocketed or won, the
level changed and the level's label, every `%d` (or other printf number)
is the value: the level or the round's coins. Other lines keep theirs.

- **Given** "Play Voltorb Flip level %d ?", **when** it is said at level
  3, **then** "Play Voltorb Flip level 3 ?".

Tests: `tests/studio/voltorb_flip_words_test.gd::test_voltorb_flip_s_lines_take_the_number_studio_writes_with_printf`,
`tests/studio/voltorb_flip_words_test.gd::test_every_voltorb_flip_line_holding_a_number_takes_its_value`

### STU-197 Voltorb Flip's sounds are the reference's own files, at its volumes

`voltorb_points`, `voltorb_blast` and `voltorb_lost` are the effects
`audio/se/voltorbflip/volt_card_play`, `volt_boom` and `volt_fail` at 120;
`voltorb_suspense` and `voltorb_won` `volt_suspense` and `volt_extra_pay`.

- **Given** an import, **when** the sounds are named, **then**
  `voltorb_blast` is the effect `volt_boom` at volume 120.

Tests: `tests/studio/voltorb_flip_words_test.gd::test_voltorb_flip_s_sounds_are_the_reference_s_files_at_its_volumes`

## Studio's credits

### STU-161 Studio's `credits_config` becomes the engine's `credits` config

Its splash, an image of the titles' folder; its music, the project's file;
its line height, scroll speed, leaders' spacing, chief's title and name,
leaders (a title and a name each; anything else left out) and text. With
no file, the config stays empty.

- **Given** Studio's credits with a splash `team` and three leaders, one
  not a leader, **when** the project is installed, **then** the config's
  splash is `graphics/titles/team.png` and it has two leaders.

Tests: `tests/studio/credits_test.gd::test_studio_s_credits_config_becomes_the_engine_s`,
`tests/studio/credits_test.gd::test_no_credits_config_leaves_the_engine_s_empty`

### STU-162 `credits` rolls the credits, then the game goes back to its title once the script has ended

As the reference's `$scene.call_scene(<module>::CreditScene)`, whose scene
ends on the title: the `credits` screen (MNU-086), the script waiting
until it closes; once the script has ended, its list ends and the game
goes back to its title (the maps dropped, every part reset). A
`force_save` after it writes the game first; written on a thread, the
title waits until the file is in place. With nothing to show, the credits
end at once. Without the title, it is reported and the script goes on.

- **Given** a switch on, a script `await credits()`, `force_save()`, then
  a second switch set, **when** the credits end, **then** the game in slot
  1 has the first switch and not the second, the list ended and the title
  is open.

Tests: `tests/studio/credits_test.gd::test_the_credits_then_force_save_write_the_game_as_they_end_then_the_title_follows`,
`tests/studio/credits_test.gd::test_without_a_title_the_credits_end_the_script_goes_on_reported`,
`tests/studio/credits_test.gd::test_with_threads_the_title_waits_for_the_game_written`,
`tests/studio/credits_test.gd::test_a_script_s_credits_with_nothing_to_show_end_at_once`

### STU-163 `force_save` writes the game at once, with no sound, even with saving off

As the reference's `force_save` (`forcer_sauvegarde`): quietly, in the slot
played, else the first empty one; not while a battle is open.

- **Given** saving turned off, **when** `forcer_sauvegarde()` runs,
  **then** slot 1 holds the game and no `written` was said; with slot 2
  played, `force_save()` writes slot 2.

Tests: `tests/studio/credits_test.gd::test_force_save_writes_with_no_sound_even_with_saving_off_its_french_name_too`

### STU-204 Secret Power's map use of Rock Climb's common event is read as none

- **Given** Secret Power, Rock Climb and Dig of map use 30, **when** they
  are read, **then** Secret Power's is 0, the others 30.

Tests: `tests/studio/moves_abilities_natures_test.gd::test_secret_power_s_map_use_of_rock_climb_s_event_is_read_as_none`

Why: Studio's data gives Secret Power common event 30, "Rock climb
(check)", which the reference runs from the party screen; the reference
has no secret bases.

## Studio's overlays

### STU-360 `start_overlay` starts a preset, `stop_overlay` takes it off

`start_overlay` gives the preset started, `current_overlay_preset` and
`map_overlay` the one shown, null when none. An unknown preset starts
nothing, is said in the log, and the script goes on.

- **Given** a script, **when** `start_overlay(:fog)` runs, **then** fog
  shows; after `stop_overlay`, none.

Tests: `tests/studio/script_context_overlays_test.gd::test_start_overlay_starts_a_preset_and_stop_overlay_takes_it_off`,
`tests/studio/script_context_overlays_test.gd::test_an_unknown_preset_starts_nothing_and_the_script_goes_on`

### STU-361 A preset's settings go by the reference's names

`opacity`, `blend_mode`, `sample_color`, `distance_factor`,
`extra_texture_name` and `noise_texture_name` (a picture of
`graphics/fogs`), `color_gradient_texture_name`, `direction1` (a share of
the screen a clock unit, the picture's point moving, so the picture
drifts the other way), `map_affix`, `zoom` and `paused`. A blend mode
that is none is said and left as it was.

- **Given** `start_overlay(:scroll)`, **when** `direction1` is
  (0.2, -0.1), **then** the picture drifts 32 pixels a second left and
  12 down on a screen 320 wide and 240 high.

Tests: `tests/studio/script_context_overlays_test.gd::test_the_presets_settings_go_by_the_references_names`,
`tests/studio/script_context_overlays_test.gd::test_a_blend_mode_that_is_none_is_said_and_left`

### STU-362 `update_overlay_position` sets the ripple's point, a cell or the player

`[x, y]` is a cell of the map, `:game_player` the player as it walks;
anything else is said and left. With no overlay it does nothing.

- **Given** the ripple, **when** `update_overlay_position([3, 4])` runs,
  **then** it spreads from (3, 4).

Tests: `tests/studio/script_context_overlays_test.gd::test_update_overlay_position_moves_the_ripple_to_a_cell_or_the_player`,
`tests/studio/script_context_overlays_test.gd::test_update_overlay_position_without_an_overlay_does_nothing`

### STU-363 `save_this_fog` puts the map's fog aside, `clear_saved_fog` forgets it

- **Given** a map with a fog, **when** `save_this_fog` runs, **then** the
  fog is put aside (MAP-085); `clear_saved_fog` forgets it.

Tests: `tests/studio/script_context_overlays_test.gd::test_save_this_fog_puts_the_maps_fog_aside_and_clear_saved_fog_forgets_it`

### STU-364 A map's tileset's fog is copied as it is and shown over the map

As its panorama (SMP-050): the fog of the map's tileset, its picture
copied into `fogs/` beside the tiles, once; the map's `fog` (MAP-084) at
the tileset's opacity (of 255), blend (normal, add, subtract), zoom (a
percent), drifting by its `sx` and `sy` (an eighth of half a pixel a
frame each, 60 frames a second), following the map at half its scroll,
as the reference draws it. Its hue is ignored.

- **Given** map 1 on a tileset with the fog `forest_mist`, opacity 51,
  add, zoom 200, `sx` 4 and `sy` -2, **when** it is imported, **then** its
  fog shows the picture at 0.2, added, twice as large, drifting 15 and
  -7.5 pixels a second, at half the map's scroll.
- **Given** a tileset with no fog, **then** the map has none; a fog with
  no picture is told and the map has none.

Tests: `tests/studio/map_fog_test.gd::test_a_map_s_tileset_s_fog_is_copied_and_shown_as_the_reference_draws_it`,
`tests/studio/map_fog_test.gd::test_a_tileset_with_no_fog_gives_the_map_none_a_missing_picture_is_reported`

### STU-365 RPG Maker's fog numbers are brought within its own; a command's duration counts two frames each

An opacity within 0 and 255, a blend unknown is normal, a zoom of at
least 1 percent; a duration of n is 2n frames of 60 a second, none below
0.

- **Given** opacity 300, blend 5 and zoom 0, **when** the fog is made,
  **then** it is opaque, normal, at a hundredth.
- **Given** a duration of 15, **when** it is counted, **then** it is half
  a second.

Tests: `tests/studio/map_fog_test.gd::test_odd_numbers_are_brought_within_rpg_maker_s`,
`tests/studio/map_fog_test.gd::test_a_fog_command_s_duration_counts_two_frames_each`

### STU-366 Change Map Settings' panorama and fog are the engine's, their pictures beside the tilesets'

Its panorama (204 kind 0) is a `WgEventPanorama`, its fog (kind 1) a
`WgEventMapFog` in the engine's units (STU-365), its hue ignored; no
name, none. Their pictures are copied with the events' others, beside
the tilesets' (STU-364): `panoramas/` and `fogs/` by the maps, named in
lower case.

- **Given** Change Map Settings 0, `Night_Sky`, **when** it is imported,
  **then** a panorama of the game's `maps/panoramas/night_sky.png`; an
  empty name, none; a name the game lacks, none and a problem.
- **Given** Change Map Settings 1, `Mist`, opacity 51, blend 2, zoom
  200, drift 4 and -2, **then** a fog of `maps/fogs/mist.png` at 0.2,
  subtracted, twice as large, drifting 15 and -7.5 pixels a second; an
  empty name or a picture the game lacks, none (the latter a problem);
  its numbers missing, a raw command.
- **Given** an event showing the panorama `sky` and the fog `Mist`,
  **when** the maps' pictures are copied, **then** `panoramas/sky.png`
  and `fogs/mist.png` beside the maps, once; a fog Studio lacks, a
  problem.

Tests: `tests/studio/map_overlay_commands_test.gd::test_change_map_settings_panorama_is_the_engine_s_none_for_no_name`,
`tests/studio/map_overlay_commands_test.gd::test_change_map_settings_fog_is_the_engine_s_in_rpg_maker_s_units`,
`tests/studio/map_overlay_commands_test.gd::test_the_panoramas_fogs_and_animations_events_show_are_listed_once`,
`tests/studio/map_overlay_commands_test.gd::test_an_event_s_panorama_and_fog_are_copied_beside_the_tilesets`

### STU-367 Change Fog Color Tone and Change Fog Opacity go over RPG Maker's duration

- **Given** Change Fog Color Tone (205) to (-68, 34, 255, 17) over 15,
  **when** it is imported, **then** a `WgEventFogTone` to that tone over
  half a second (two frames each, STU-365).
- **Given** Change Fog Opacity (206) to 51 over 30, **then** a
  `WgEventFogOpacity` to 0.2 over a second; 300, 1; -5, 0.

Tests: `tests/studio/map_overlay_commands_test.gd::test_the_fog_s_tone_and_opacity_go_over_rpg_maker_s_duration`

### STU-368 Show Animation plays the animation of its number, written as the moves' once

Show Animation (207) is a `WgEventCharacterAnimation` on its character
(EVT-184). Its animation is RPG Maker's of that number, played on its
target, written as the moves' (STU-209:
`graphics/animations/<number>_<name>.tres`), its sheet and sounds copied
with the events' pictures and sounds. The maps' import writes it once,
as it meets it; the report's reader writes none.

- **Given** Show Animation on the player, animation 2 `R/Flame`, **when**
  the maps' media are copied, **then** its sheet and sound are; **when**
  the event is imported, **then** its command plays
  `002_flame.tres`, written then, with its frames and sheet.
- **Given** animation 0, **then** nothing played, nothing reported; an
  animation Studio lacks, nothing played and a problem.
- **Given** the written animation removed, **when** the reader meets it
  again, **then** it is not written again.

Tests: `tests/studio/map_overlay_commands_test.gd::test_show_animation_plays_the_animation_of_its_number_on_its_character`,
`tests/studio/map_overlay_commands_test.gd::test_the_animations_events_show_are_copied_written_once_and_found`

## Studio's protagonists

### STU-380 `switch_player` switches the parts its options leave on

The reference's keyword arguments are a dictionary last, each part on
unless given false; every one off, nothing happens.

- **Given** a potion and 500 money, **when** `switch_player("brendan",
  "may")` runs, then `switch_player("may", "brendan")`, **then** both are
  gone, then back.
- **Given** a potion and money, **when** it runs with `{"switch_bag":
  false, "switch_pokedex": false}`, **then** the potion stays, the money
  goes.

Tests: `tests/studio/player_words_test.gd::test_switch_player_sets_every_part_aside_and_takes_the_other_s_back`,
`tests/studio/player_words_test.gd::test_switch_player_s_flags_keep_their_parts_with_the_one_playing`,
`tests/studio/player_words_test.gd::test_switch_player_with_every_flag_off_does_nothing`

### STU-381 `switch_player_safe` switches from variable 51, at first 1

- **Given** variable 51 unset, **when** `switch_player_safe("may")` runs,
  **then** the parts are set aside under "1" and variable 51 is "may";
  `switch_player_safe(1)` switches back, variable 51 the number 1; again,
  nothing.

Tests: `tests/studio/player_words_test.gd::test_switch_player_safe_reads_and_writes_variable_51_as_one_at_first`

Why: the reference counts variable 51 from 1 (its actors' first).

### STU-382 Pokémon stolen and each part alone, by the reference's words

- **Given** two Pokémon, **when** `steal_pokemon([1], "thief")` runs,
  **then** the second leaves;
  `retreive_stolen_pokemon("thief")` gives it back; with `no_save` none
  is kept.
- **Given** a bag, **when** `empty_and_save_bag()` runs, **then** the
  items go, the money stays;
  each `empty_and_save_<part>("x")` and `retrieve_saved_<part>("x")` sets
  aside and takes back that part alone; the names 2 and 2.0 are one.

Tests: `tests/studio/player_words_test.gd::test_pokemon_stolen_are_given_back_and_an_unsaved_theft_keeps_none`,
`tests/studio/player_words_test.gd::test_each_part_is_set_aside_and_taken_back_alone`

Why: the reference's `combine_with_saved_bag`, `..._pokedex` and
`..._money` are not handled: no Studio project uses them, and a script
writes them with the bag's, the Pokédex's and the money's own words.

### STU-383 Variables 1 to 3 follow a change of protagonist

- **Given** Studio's bindings and a species caught, **when**
  `switch_player_safe("may")` runs, **then** variable 1 is the new
  trainer's id, variables 2 and 3 are 0; released, the bindings give the
  protagonists' `current_value` back.

Tests: `tests/studio/player_words_test.gd::test_studio_s_variables_1_to_3_follow_a_switch`


## Studio's videos

### STU-424 Studio's switches bound to the engine keep no service alive

The story keeps what reads and writes each switch. A service held there is
never freed, and Godot crashes as the game quits.

- **Given** the services with Studio's bindings, **when** let go, **then**
  none of them is left in memory.

Tests: `tests/studio/bindings_freed_test.gd::test_the_services_bound_are_all_freed_as_the_game_quits`

### STU-390 `play_movie` plays a file of the Studio project's folder and waits for it

- **Given** a video at `Movies/intro.tres` in the Studio project's
  folder, **when** a script runs
  `await play_movie("Movies/intro.tres", true, 0.05)`, **then** the
  `video` screen plays it pixelated, skipped after 0.05 seconds, and the
  script goes on once confirm closes it.
- **Given** `play_movie("Movies/intro.tres")`, **then** it is never
  skipped nor pixelated.
- **Given** a movie missing, **then** it is logged with its path in the
  project's folder and the script goes on.

Tests: `tests/studio/movie_words_test.gd::test_play_movie_plays_a_file_of_the_studio_folder_and_waits_for_it`,
`tests/studio/movie_words_test.gd::test_by_default_play_movie_is_never_skipped_nor_pixelated`,
`tests/studio/movie_words_test.gd::test_a_movie_missing_is_logged_and_the_script_goes_on`

Why: the reference plays WebM through the library it carries; Godot plays
Ogg Theora alone, so a Studio project's videos are converted to `.ogv`
or read by an addon of the game.


### STU-435 A Studio project's Bait and Mud are its `ball_s1` and `ball_s2`

The `safari` config's `bait_picture` and `mud_picture` (BTL-329) are the
project's `graphics/ball/ball_s1.png` and `ball_s2.png`; the data import
copies them into the game and names them in `safari.json`, a field the game
set kept.

- **Given** a project with both, **when** imported, **then** both copied and
  named; without them, nothing written.

Tests: `tests/studio/safari_look_test.gd::test_a_studio_project_s_pictures_and_battle_mode_are_the_config_s`,
`tests/studio/data_import_test.gd::test_the_safari_s_bait_and_mud_copied_into_the_game_named_in_its_safari_config`

### STU-436 The Safari's words are Studio's lines, a wild Pokémon's

- **Given** the line of the balls left, **when** imported, **then** its
  number is `{count}`.

Tests: `tests/studio/safari_look_test.gd::test_the_balls_left_line_takes_the_count`

### STU-437 Studio's Safari is variable 50 at 5

The `safari` config's `mode_variable` and `mode_number` (BTL-338), with the
Studio layer or written into the game's `safari.json` by the maps' import,
its other fields kept. No trainer's sight spots the player there (SCR-046).

- **Given** a game's `safari.json` giving 20 balls, **when** the maps are
  imported, **then** `variable_50` and 5 added, the 20 balls kept.

Tests: `tests/studio/maps_configs_test.gd::test_the_safari_s_variable_goes_into_its_config_its_other_fields_kept`,
`tests/studio/safari_look_test.gd::test_a_studio_project_s_pictures_and_battle_mode_are_the_config_s`,
`tests/studio/layer_test.gd::test_the_battles_sounds_switches_and_variables_are_the_reference_s`

Why: The reference's battle mode, set by each game's events, with no steps
counted and no exit.

## Words of the reference's scripts left out

Said here so that nobody looks for them; a script using one is reported
as any unknown word:

- `mirror_picture`: the reference turns the picture back on its next
  update, so nothing ever shows of it.
- `add_parallax`, `add_building`: pictures laid in the map by a script,
  their files named nowhere the importer reads. A map's own scene holds
  such pictures.
- `launch_scene_skip_event_with_save`: it keeps an event from being
  played again once loaded a save made in the screen it opens; a game
  file of the engine keeps no running list (SAV-065).
