# Foundation

This page states what the engine's foundation does today, and why where it
chose: the autoload and its services, the configs, the data read at start,
the screens, the hooks, the paths, the log and the clock. How to use them:
the wiki's [Configure the engine](../wiki/Configure-the-engine.md),
[Replace a screen](../wiki/Replace-a-screen.md),
[Hook into the engine](../wiki/Hook-into-the-engine.md),
[Read the log](../wiki/Read-the-log.md) and
[Write an import module](../wiki/Write-an-import-module.md).

## The services

### FND-001 The autoload gives every service of the engine

- **Given** the engine started, **when** a game reads `Wildgrass.party`,
  `Wildgrass.bag`, `Wildgrass.maps` and each other service, **then** each
  is there, and the engine's configs (`display`, `log`, `save`…) are
  registered.

Tests: `tests/core/wildgrass_test.gd::test_the_autoload_provides_every_service`,
`tests/core/services_test.gd::test_the_builder_makes_every_service`

### FND-002 Every service is linked to the others it needs, the same instance each

One builder makes the services in order and links them, for the game and
for the tests alike.

- **Given** the services built, **when** the battles' party and the
  events' bag are read, **then** they are the very `party` and `bag` the
  holder gives, and no link to another service is left empty.

Tests: `tests/core/services_test.gd::test_no_service_keeps_a_link_to_another_one_empty`,
`tests/core/services_test.gd::test_a_link_holds_the_service_the_holder_holds`,
`tests/core/services_test.gd::test_a_wild_encounter_starts_a_battle`

Why: the links were set by hand twice, in the autoload and in the tests'
world, and drifted; one builder writes them once. Chosen by Ludovic,
2026-12-05.

### FND-003 Each service is a public class whose name ends in `Service`

A game types it, `var party: WgPartyService = Wildgrass.party`; the
engine's public classes are exactly the ones it declares, none a Godot
class.

- **Given** the engine's scripts, **when** its global classes are listed,
  **then** each service is there by its `…Service` name (`WgAudioService`,
  `WgBagService`…), and no name is one of Godot's.

Tests: `tests/core/class_names_test.gd::test_the_engine_declares_exactly_its_public_classes_none_of_them_godot_ones`

Why: the links between services had no type, so a method renamed was found
only by a test or in the game; a class name gives Godot's checks and the
editor's help to the engine and to a game. The `Service` suffix keeps them
apart from the resources and nodes of the same subject (`WgWeather`,
`WgScreen`). Chosen by Ludovic, 2026-12-05.

### FND-004 A project setting replaces a service with the game's subclass

`wildgrass/services/<name>` names a script; one that does not extend the
engine's service is refused and the engine's kept. Every other service
links to the replacement.

- **Given** `wildgrass/services/hooks` naming a subclass of the hooks
  service, **when** the engine is built, **then** `Wildgrass.hooks` is the
  game's, and the story's hooks are that same one.
- **Given** it naming a script that does not extend the service, **when**
  the engine is built, **then** the engine's own hooks service is used.

Tests: `tests/core/wildgrass_test.gd::test_a_project_setting_replaces_a_service`,
`tests/core/wildgrass_test.gd::test_a_replacement_that_does_not_extend_the_service_is_refused`,
`tests/core/services_test.gd::test_a_game_s_replacement_is_the_one_every_service_links_to`,
`tests/core/services_test.gd::test_a_service_given_before_the_build_is_kept`

### FND-064 A setting that replaces no service is warned of as the engine starts

A `wildgrass/services/<name>` whose name no service is made under: it is
misspelled, or that service cannot be replaced. One warning each on the
`engine` channel, once the import modules have started, for the services
they make; an empty setting says nothing.

- **Given** `honey_trees`, `pary` and `hooks` each naming a script, **when**
  the engine starts, **then** the first two are warned of, `hooks` is not.
- **Given** `studio` and `data`, made after the others, **then** nothing.

Tests: `tests/core/wildgrass_test.gd::test_a_service_setting_that_replaces_nothing_is_warned_of_once`,
`tests/core/wildgrass_test.gd::test_a_service_a_module_makes_is_replaceable_and_not_warned_of`

### FND-005 A service assigned once the engine is built is refused and said

- **Given** the engine built, **when** a game sets `Wildgrass.party = …`,
  **then** the party is unchanged and an error on the `engine` channel
  names the project setting to use instead; the same for every service.

Tests: `tests/core/wildgrass_test.gd::test_a_service_assigned_after_the_build_is_refused_and_said`

Why: a service set later would be linked to no other service; refusing it
loudly beats a game half on the old one.

### FND-006 `engine_ready` hooks run once the main scene is ready, then `ready_for_game`

They run once: the engine taken out of the tree and put back starts
nothing again.

- **Given** an `engine_ready` hook and a handler of `ready_for_game`,
  **when** the engine and the scene are ready, **then** the hook runs,
  then the signal is emitted, both after the scene's own `_ready`; the
  engine put back in the tree, neither comes again.

Tests: `tests/core/wildgrass_test.gd::test_engine_ready_hooks_run_once_after_the_scene_is_ready_then_the_signal`

## Configs

### FND-007 A config holds its defaults until a file or a source gives a value

A config is a `WgConfig` read from the `config` folder: `display.json`, or
`display.tres`, the resource winning field by field. A missing key keeps
its default.

- **Given** no `config/sample.json`, **when** the config is read, **then**
  it has its defaults and nothing is logged.
- **Given** a `sample.tres` giving `count` 3 and a `sample.json` giving 7,
  **when** the config is read, **then** `count` is 3.

Tests: `tests/core/config_registry_test.gd::test_without_a_file_the_config_has_its_defaults`,
`tests/core/config_test.gd::test_missing_keys_keep_their_defaults`,
`tests/core/config_registry_test.gd::test_a_resource_of_the_project_wins_over_its_json_field_by_field`

### FND-008 Sources come over the defaults, the project's own file over them, field by field

A source is what a module gives (an imported project's settings).

- **Given** a source giving `count` 5 and `title`, and a file giving
  `count` 9, **when** the config is read, **then** `count` is 9 and
  `title` the source's.

Tests: `tests/core/config_registry_test.gd::test_sources_come_over_the_defaults_and_the_project_s_file_over_them_field_by_field`

### FND-009 A config is read once, on first use

- **Given** a config read, **when** its file changes and it is asked
  again, **then** the same config comes back.

Tests: `tests/core/config_registry_test.gd::test_a_config_is_read_once`

### FND-010 A key is the field's own name, read by its type

Whole numbers only for an `int`; vectors as `{"x", "y"}`, colours as
`"#rrggbb"`; typed arrays and dictionaries; an enum by name; a sub-config
with its own fields.

- **Given** `{"count": 4.5}` for an `int`, **when** the config is read,
  **then** it is refused, "expected int, got 4.5"; `4.0` is taken as 4.
- **Given** `{"mode": "warp"}` for an enum of `slow` and `fast_forward`,
  **when** the config is read, **then** the problem lists both names and
  the mode stays `slow`.

Tests: `tests/core/config_test.gd::test_keys_are_the_fields_own_names`,
`tests/core/config_test.gd::test_an_int_accepts_a_whole_number_only`,
`tests/core/config_test.gd::test_vectors_and_colors_are_read_from_json`,
`tests/core/config_test.gd::test_typed_arrays_and_dictionaries_keep_their_element_types`,
`tests/core/config_test.gd::test_an_enum_is_read_by_name`,
`tests/core/config_test.gd::test_an_unknown_enum_name_lists_the_choices`,
`tests/core/config_test.gd::test_a_sub_config_is_read_and_reports_with_its_path`

### FND-011 A wrong value is reported and the value kept, the game goes on

An unknown key, a wrong type, an array with one wrong element, an
incomplete vector: each reported, the value left as it was; the config
read from its file, the problems are logged. A file that is no JSON
object: an error, the defaults used. An impossible value is reset by the
config, and reported.

- **Given** `{"count": 7, "cuont": 1}`, **when** the config is read,
  **then** `count` is 7 and "unknown key 'cuont'" is logged.
- **Given** a display of `window_scale` 0, **when** it is read, **then**
  `window_scale` is 1 and the problem is said.

Tests: `tests/core/config_registry_test.gd::test_the_file_is_read_from_the_config_folder_and_problems_are_logged`,
`tests/core/config_test.gd::test_an_unknown_key_is_reported_and_ignored`,
`tests/core/config_test.gd::test_a_wrong_type_is_reported_and_the_value_kept`,
`tests/core/config_test.gd::test_an_incomplete_vector_or_a_bad_color_is_rejected`,
`tests/core/config_test.gd::test_an_array_with_one_wrong_element_is_rejected_whole`,
`tests/core/config_registry_test.gd::test_a_file_that_is_not_a_json_object_falls_back_to_defaults`,
`tests/core/display_test.gd::test_display_config_resets_impossible_values`

### FND-012 An unknown config is `null`, and logged

- **Given** no config named `nope`, **when** it is asked for, **then**
  `null` comes back and "unknown config 'nope'" is logged.

Tests: `tests/core/config_registry_test.gd::test_an_unknown_config_is_null_and_logged`

### FND-013 A game extends an engine config by registering a subclass under its name

A script that does not extend `WgConfig`, or the config registered under
that name, is refused; a resource of another class is ignored, logged.

- **Given** the engine's `display` config, **when** a game registers its
  subclass under `display`, **then** the file's engine fields and the
  game's new ones are both read.

Tests: `tests/core/config_registry_test.gd::test_a_game_extends_an_engine_config_under_the_same_name`,
`tests/core/config_registry_test.gd::test_a_replacement_must_extend_the_registered_script`,
`tests/core/config_registry_test.gd::test_a_script_must_extend_wg_config`,
`tests/core/config_registry_test.gd::test_a_resource_of_another_class_is_ignored_and_logged`

### FND-060 One setting gives a generation's rules to every config

The `rules` config's `generation`, 4 to 9: the fields of the `battle`,
`party`, `encounters` and `rules` configs that changed between generations
take its last main games' values. At 0, the default, the engine's own rules;
another number is said, and read as 0.

- **Given** `{"generation": 5}` in `config/rules.json`, **when** the configs
  are read, **then** a critical hit doubles the damage, confusion hurts one
  time in two and a Pokémon is shiny once in 8192.
- **Given** no generation, **when** they are read, **then** each field has
  its default.
- **Given** a generation of 3, **when** the config is read, **then** 0, and
  the problem logged once.

Tests: `tests/core/generations_test.gd::test_each_generation_gives_its_values`,
`tests/core/generations_test.gd::test_each_generation_gives_its_lists`,
`tests/core/generations_test.gd::test_no_generation_changes_nothing`,
`tests/core/generations_test.gd::test_a_resource_names_the_generation_too`,
`tests/core/generations_test.gd::test_another_generation_is_told_once_and_taken_as_none`,
`tests/core/generations_test.gd::test_a_rule_out_of_its_bounds_is_told_and_put_back`

Why: the reference has one set of rules. A value on which fewer than two of
Bulbapedia, Poképédia and the Pokémon fandom wiki agree stays the engine's.
Chosen 2026-12-24.

### FND-061 A generation comes over the defaults, under the sources and the game's files; a field in `keep` stays the engine's

- **Given** generation 5, a source giving `burn_fraction` 5 and a
  `battle.json` giving 4, **when** the config is read, **then** 4; the
  fields neither gives are the generation's.
- **Given** `battle.critical_factor` in `keep`, **when** it is read,
  **then** 1.5; a name no generation changes is said.

Tests: `tests/core/generations_test.gd::test_a_source_wins_over_the_generation_the_game_s_file_over_both`,
`tests/core/generations_test.gd::test_a_field_kept_stays_the_engine_s_an_unknown_one_told`

Why: a `.tres` does not hold a field left at its default, so it can't say it
wants it; `keep` does.

## The display and the log at start

### FND-014 With no display config, the game is 320 × 240 in a window twice as large

- **Given** a project with no display config and no window of its own in
  Godot's settings, **when** the engine starts, **then** the display
  applied is 320 × 240, scale 2, windowed.

Tests: `tests/core/wildgrass_test.gd::test_without_display_config_the_engine_s_own_screen_is_applied`

### FND-015 A window chosen in Godot's own settings stands, unless a display config is given

- **Given** a project that set its viewport width or its stretch mode in
  Godot's settings and gives no display config, **when** the engine
  starts, **then** it applies no display of its own.
- **Given** the same project with `config/display.json`, **when** the
  engine starts, **then** that config is applied.

Tests: `tests/core/wildgrass_test.gd::test_a_window_chosen_in_godot_s_settings_stands_unless_a_display_config_is_given`,
`tests/core/wildgrass_test.gd::test_display_config_and_log_config_are_applied_at_start`

Why: a game made with Godot's own tools keeps the window it chose; the
engine's display is there for a game that asks for it.

### FND-016 The game is drawn at window size, its aspect kept, nearest filtered

The window is the resolution × the window scale, or fullscreen; the game
keeps its resolution in game pixels and is drawn at window size
(`canvas_items`).

- **Given** 320 × 240 at scale 4, **when** it is applied, **then** the
  window is 1280 × 960, the content 320 × 240, aspect kept, nearest
  filtering.
- **Given** `fullscreen`, **when** it is applied, **then** the window is
  fullscreen, the content still 320 × 240.

Tests: `tests/core/display_test.gd::test_windowed_the_game_is_drawn_at_window_size_keeping_its_aspect`,
`tests/core/display_test.gd::test_fullscreen_sets_the_mode_and_keeps_the_game_resolution`

### FND-017 On a screen of scale 2, the window is twice as many pixels

- **Given** scale 2 on a screen of scale 2 (Retina), **when** it is
  applied, **then** the window is 1280 × 960 pixels, the content 320 ×
  240.

Tests: `tests/core/display_test.gd::test_on_a_screen_of_scale_2_the_window_is_twice_as_many_pixels`

Why: Godot counts a window in pixels; asking twice as many makes the
window look the same size on every screen.

### FND-059 The display config's vsync off draws without waiting for the screen; on leaves Godot's

- **Given** the display config's `vsync` off, **when** it is applied,
  **then** the window's vsync is turned off; on, the default, **then** the
  window keeps the mode Godot's project settings give it.

Tests: `tests/core/display_pointer_test.gd::test_vsync_off_turns_the_window_s_off_and_on_leaves_godot_s`

Why: Studio's projects say whether to wait for the screen; the engine
turns it off when asked, and otherwise leaves a game's own choice in
Godot's settings alone.

### FND-018 The log drops what is below its level, globally and per channel

See DBG-037, DBG-038, DBG-039 and DBG-040.

## Data read at start

### FND-019 Every data file is read at start; one the game registers wins

- **Given** three item files and an item the game registers under one of
  their ids, before or while they are read, **when** the reading ends,
  **then** the files' items are in the catalog, the game's one in place
  of its file's, and `loaded` is emitted once.

Tests: `tests/core/data_loader_test.gd::test_every_file_is_read_in_threads_a_registered_one_winning`,
`tests/core/data_loader_test.gd::test_a_catalog_of_the_species_kind_is_read_too_and_nothing_to_read_is_done_at_once`

Why: the reference reads its data once as it starts; the engine does too,
so that no screen reads a list as it opens.

### FND-020 What a source gives is read after, a little each frame, one at least

- **Given** a source of three items and no time to spare, **when** the
  reading starts, **then** one is read at once and one each frame after;
  given time enough, all are read at once.

Tests: `tests/core/data_loader_test.gd::test_what_sources_give_is_read_after_one_at_least_a_frame`

### FND-021 A file that cannot be read is told, and the rest read

- **Given** a broken `items/broken.tres` beside `potion.tres`, **when**
  the data is read, **then** "broken.tres: cannot be read" is logged once
  and the potion is there.

Tests: `tests/core/data_loader_test.gd::test_a_file_that_cannot_be_read_is_told_and_the_rest_read`

### FND-022 A game that ends while its data is read ends cleanly

The file being read is waited for; no other is read, nor any source.

- **Given** forty item files being read, **when** the engine is freed at
  once, **then** no file is left to read and the thread has ended.

Tests: `tests/core/data_loader_test.gd::test_stopped_the_file_being_read_is_waited_for_and_nothing_more_read`,
`tests/core/data_loader_test.gd::test_a_reader_stopped_or_freed_waits_for_the_file_being_read_and_reads_no_other`,
`tests/core/wildgrass_test.gd::test_an_engine_ended_at_once_reads_no_file_more`

Why: Godot cannot end with a file being read: it reports broken files and
leaks, and may hang.

### FND-063 The data is read in a thread of the engine's own, never asked of Godot's threads

One thread reads the files with `load()`, one after the other; each frame
takes what it read for 4 ms, one at least. Without threads (some web
exports), the frame reads them itself, 4 ms, one at least.

- **Given** forty item files and one fetched, **when** they are read,
  **then** none is ever in Godot's thread queue.
- **Given** three files read and no time to spare, **when** frames come,
  **then** one is taken each frame.
- **Given** no threads, **when** the data is read, **then** it all is.
- **Given** files asked once the thread has ended, **when** they are read,
  **then** they are given in the order asked, null for a missing one.

Tests: `tests/core/data_loader_test.gd::test_no_file_is_asked_of_godot_s_threads`,
`tests/core/data_loader_test.gd::test_files_read_are_taken_for_a_frame_s_budget_one_at_least_each_its_own`,
`tests/core/data_loader_test.gd::test_without_threads_the_files_are_read_a_few_each_frame`,
`tests/core/data_loader_test.gd::test_files_asked_once_the_thread_ended_are_read_in_the_order_asked`

Why: taken as soon as Godot says it is read, a file can leave its load
record behind (a few times in a thousand), leaked as the game ends.
Without a window, textures made in several threads at once leak too. One
thread takes no longer than Godot's: 0.45 s against 0.60 s for the
2062 files of the sample game.

### FND-058 A file wanted soon is read in a thread, given once read, to nobody after the end

`Wildgrass.data.fetch(path, done)` reads a file in a thread, apart from
the catalogs, whose files it does not wait for: `done` gets it the frame it
is taken, null if it cannot be read.

- **Given** the data read, **when** a potion's file is fetched, **then**
  it is given once.
- **Given** a broken file fetched, then a potion's, **when** they are taken,
  **then** null is given for the first, the potion for the second.
- **Given** no file, or the loader stopped, **when** a file is fetched,
  **then** nothing is asked; a file fetched before the stop is
  given to nobody, even stopped by the one given before it.

Tests: `tests/core/data_loader_test.gd::test_a_file_fetched_is_given_once_read_after_the_catalogs`,
`tests/core/data_loader_test.gd::test_a_file_fetched_that_cannot_be_read_is_given_as_null_the_next_as_itself`,
`tests/core/data_loader_test.gd::test_no_file_or_a_stopped_loader_fetches_nothing_and_a_stop_gives_nobody_what_was`,
`tests/core/data_loader_test.gd::test_a_file_given_that_stops_the_loader_is_the_last_given`

## Screens

### FND-023 The scene of a screen: set during play, else the project setting, else the default

- **Given** the bag registered, set in `wildgrass/screens/bag`, then set
  during play, **when** its scene is asked each time, **then** it is the
  default, then the setting's, then the one set; the one set cleared,
  the setting's again.

Tests: `tests/core/screens_test.gd::test_the_scene_set_during_play_wins_then_the_setting_then_the_default`

### FND-024 `open()` gives the screen its arguments and announces it; it is `null` when it cannot open

An unknown name, a scene missing, or a root that is no `WgScreen`: `null`,
an error each, nothing shown.

- **Given** the bag registered, **when** it is opened with `{"pocket":
  &"items"}`, **then** the screen has those arguments and
  `screen_opened` is emitted.

Tests: `tests/core/screens_test.gd::test_open_passes_its_arguments_and_announces_the_screen`,
`tests/core/screens_test.gd::test_open_returns_null_when_the_screen_cannot_be_opened`

### FND-025 A screen has the engine's services, typed, as it enters the tree

A registry made alone (a test's) gives none, and keeps none alive.

- **Given** the registry's services, **when** a screen is opened, or
  opened again, **then** its `services` are those, already in its
  `_ready`.

Tests: `tests/core/screens_test.gd::test_a_screen_has_the_registry_s_services_as_it_enters_the_tree_and_when_opened_again`,
`tests/core/screens_test.gd::test_a_registry_made_alone_gives_no_services_and_keeps_none_alive`

Why: seventeen screens found their services by name, each its own way;
one typed field given by the registry replaces them. Chosen by Ludovic,
2026-12-05.

### FND-026 Every screen known is read as the engine starts, and kept

Registered, set during play, or in the settings: each scene is read once,
in a thread of the engine's own, and kept after the screen closes. A
screen opened before its scene is read waits for it then.

- **Given** the bag, a screen set during play and one in the settings,
  **when** the screens are prepared, **then** the three scenes are kept,
  and the bag opened and closed is never read again.
- **Given** a screen registered by an `engine_ready` hook, **when** the
  engine is ready, **then** its scene is read too: the screens are
  prepared after those hooks.

Tests: `tests/core/screens_test.gd::test_every_screen_known_is_read_at_start_once_a_scene_and_kept_after_it_closes`,
`tests/core/screens_test.gd::test_a_screen_opened_before_its_scene_is_read_waits_for_it_once`,
`tests/core/screens_test.gd::test_a_screen_known_as_the_engines_thread_ends_is_read_too`,
`tests/core/wildgrass_test.gd::test_the_engine_reads_every_screen_as_it_starts_and_ends_leaving_none_in_godot_s_threads`,
`tests/core/wildgrass_test.gd::test_a_screen_registered_by_an_engine_ready_hook_is_read_as_the_engine_starts`

Why: the engine is never slower than the reference, and faster where it
can be; nothing heavy is read again each time it is used (Ludovic,
2026-12-01). The reference reads its fonts as it starts and keeps its
pictures; the engine keeps the screens too.

### FND-027 Each screen read is prepared once, with the services, one a frame

A screen's static `_prepare(services)` builds what each opening would
(its fonts, frames, themes); the place's banner is prepared as one.

- **Given** three screens with `_prepare` and others without, **when** the
  screens are prepared, **then** each `_prepare` runs once with the
  services, never two in a frame, and the banner's once too.

Tests: `tests/core/screens_test.gd::test_each_screen_read_is_prepared_once_with_the_services_one_a_frame`,
`tests/core/screens_test.gd::test_a_screen_opened_before_the_engine_gives_its_scene_is_kept_and_prepared_once`

### FND-028 No screen's scene is asked of Godot's threads

- **Given** four screens, **when** they are prepared, **then** none is
  ever in Godot's thread queue, and all four are kept.

Tests: `tests/core/screens_test.gd::test_no_scene_is_asked_of_godots_threads`,
`tests/core/screens_test.gd::test_the_registry_never_asks_godots_threads_for_a_scene`

Why: compiling a scene's scripts there, Godot 4.7 can drop its last hold
on a load record without freeing it: one object leaked at exit each time.

### FND-029 The game ending stops the preparing at once

It waits for the scene being read, reads no other, prepares none left.

- **Given** forty screens to read, **when** the registry is stopped at
  once, **then** its thread is over, not every scene is read, and none is
  prepared.

Tests: `tests/core/screens_test.gd::test_stopping_waits_for_the_scene_being_read_reads_no_other_and_prepares_none`,
`tests/core/screens_test.gd::test_stopping_prepares_no_screen_left_to_prepare`

### FND-030 Screens stack: only the top one gets input; a key it lets through goes beneath

- **Given** two screens, **when** a key is pressed, **then** only the top
  one gets it; closed, the one beneath gets the next.
- **Given** a top screen that lets keys through, **when** it does not take
  a key, **then** the one beneath gets it.

Tests: `tests/core/screens_test.gd::test_only_the_top_screen_gets_input`,
`tests/core/screens_test.gd::test_a_key_the_top_screen_lets_through_goes_to_the_one_below`,
`tests/core/screens_test.gd::test_closing_the_top_screen_gives_input_back_to_the_one_below`,
`tests/core/screens_test.gd::test_closing_a_screen_below_keeps_the_top_one_active`,
`tests/core/screens_test.gd::test_without_screens_input_is_not_handled`

### FND-031 An input a screen took is marked for the frame, even once it closed

- **Given** a screen that closes on the key it takes, **when** the game
  asks `took_input()` in that frame, **then** it is true, so the game does
  not act on that press too.

Tests: `tests/core/screens_test.gd::test_input_a_screen_handled_is_marked_for_the_frame_even_once_it_closed`

### FND-032 A screen closes once; one freed or closing as it opens still closes

- **Given** a screen, **when** `close()` is called twice, **then**
  `closed` is emitted once and `screen_closed` announced once.
- **Given** a screen that closes in its `_on_open`, **when** it is opened,
  **then** it comes back closed and is not announced.

Tests: `tests/core/screens_test.gd::test_close_runs_once_and_announces_it`,
`tests/core/screens_test.gd::test_a_screen_freed_without_close_still_closes`,
`tests/core/screens_test.gd::test_a_screen_closing_itself_on_open_comes_back_closed_and_unannounced`

### FND-062 No screen opens as the game quits

`Wildgrass.screens.is_ending` is true from then on, until the engine is in
a tree again; `open()` gives null and logs nothing.

- **Given** a screen that opens another once it closes, **when** the
  game's tree goes with it, **then** null is given, nothing is open and
  nothing logged; the tree back, a screen opens again.

Tests: `tests/core/screens_test.gd::test_no_screen_opens_as_the_game_quits_and_one_does_once_the_tree_is_back`

### FND-033 A screen kept on close is hidden and stopped, and opens again on top

- **Given** the bag with `keep_on_close`, **when** it closes and is
  reopened over the party, **then** it was hidden and stopped, not freed,
  and comes back shown, on top, with its new arguments.

Tests: `tests/core/screens_test.gd::test_a_screen_kept_on_close_hides_and_stops_then_opens_again_on_top`

## Crossfades

### FND-034 A screen with a crossfade opens over the picture before it, faded away a tick at a time

See MNU-068 and MNU-071.

### FND-035 Its first frame is already a step on, as the reference's

See MNU-068.

### FND-036 Closing, a screen goes through its crossfade, then closes

See MNU-070.

### FND-037 Nothing reaches the screens while a crossfade runs

See MNU-069.

### FND-038 No crossfade over a screen hidden for it, nor for one closing hidden, under another or as it opens

See MNU-071.

### FND-039 A crossfade starting ends the one under way

See MNU-072 and MNU-070.

## Hooks

### FND-040 Hooks run by priority, then in the order they were added

- **Given** `b` and `c` of priority 0, `late` of 10 and `early` of −10,
  added in that order but `c` last, **when** the hook runs, **then**
  `early`, `b`, `c`, `late`.

Tests: `tests/core/hooks_test.gd::test_handlers_run_by_priority_then_in_insertion_order`,
`tests/core/hooks_test.gd::test_run_passes_its_arguments`,
`tests/core/hooks_test.gd::test_an_event_without_handlers_does_nothing`

### FND-041 A handler added under a name already there replaces it, in its place

Its priority may change; `remove` says whether it was there.

- **Given** `bag` added to `new_game`, **when** a game adds its own
  `bag`, **then** only the game's runs, where the engine's ran.

Tests: `tests/core/hooks_test.gd::test_adding_an_existing_name_replaces_the_handler_in_place`,
`tests/core/hooks_test.gd::test_a_replacement_can_change_the_priority`,
`tests/core/hooks_test.gd::test_remove_tells_whether_the_handler_existed`

### FND-042 A filter passes its value from handler to handler

- **Given** a filter giving the value × 2 + 1, then one taking 1 off,
  **when** 5 is filtered, **then** 10 comes back: the second got the
  first's 11.

Tests: `tests/core/hooks_test.gd::test_filter_passes_the_value_from_handler_to_handler`

### FND-043 Changes made while a hook runs count from its next run; a freed handler is dropped

- **Given** a handler that removes `b` and adds `c` while it runs,
  **when** the hook runs, **then** `b` still runs and `c` does not; the
  next run, `c` runs and `b` does not.

Tests: `tests/core/hooks_test.gd::test_changes_made_while_running_apply_from_the_next_run`,
`tests/core/hooks_test.gd::test_a_handler_added_or_removed_after_a_run_counts_from_the_next`,
`tests/core/hooks_test.gd::test_a_handler_whose_object_was_freed_is_dropped`

## Paths

### FND-044 Each kind of file has its folder, moved by `wildgrass/paths/<kind>`

A game can add kinds; an unknown kind resolves to nothing.

- **Given** no setting, **when** `graphics/a.png` is resolved, **then** it
  is `res://graphics/a.png`; with `wildgrass/paths/graphics` set to
  `res://art`, it is `res://art/a.png`.

Tests: `tests/core/paths_test.gd::test_resolve_uses_the_engine_s_folders_by_default`,
`tests/core/paths_test.gd::test_resolve_follows_the_project_setting_with_or_without_trailing_slash`,
`tests/core/paths_test.gd::test_a_game_can_add_a_kind_of_folder_in_the_settings`,
`tests/core/paths_test.gd::test_an_unknown_kind_resolves_to_empty`,
`tests/core/paths_test.gd::test_resolve_ignores_a_leading_slash`

### FND-054 A picture is read as an imported resource, else from its file

`Wildgrass.paths.texture(path)`: the texture of an imported resource,
else a picture file read as it is (a game's own folders, a Studio
project's); null for a file that is no picture, a missing one or none,
with no error for a missing one.

- **Given** a PNG file and a saved texture resource, **when** each is
  read, **then** their pictures; **given** a text file, a missing file
  or "", **then** null.

Tests: `tests/core/paths_test.gd::test_a_texture_is_an_imported_resource_else_read_from_its_file`

### FND-045 A missing asset is never an error: it is logged once per path

- **Given** `res://graphics/a.png` missing, **when** two screens ask for
  it, **then** one warning names it and its first requester.

Tests: `tests/core/paths_test.gd::test_a_missing_asset_is_reported_once_per_path`,
`tests/core/wildgrass_test.gd::test_a_missing_asset_is_logged_once`

### FND-046 In test mode, the player's files are apart

- **Given** the paths in test mode, **when** a save's file is named,
  **then** it is `user://test_save_1.json`, not `user://save_1.json`.

Tests: `tests/core/paths_test.gd::test_player_files_are_redirected_in_test_mode`

## Import modules

### FND-047 A module is found by its file, one folder deep, and nothing else registers it

A `wildgrass_module.gd` extending `WgImportModule`, in a folder of
`res://addons/wildgrass/` or `res://addons/`; another script there is left
out, said in an error. The game finds it by its id.

- **Given** modules in two roots and one two folders deep, **when** the
  engine looks, **then** it finds those one folder deep, root by root, in
  order, and `Wildgrass.module(&"maker")` gives the one of that id.

Tests: `tests/core/modules_test.gd::test_a_module_is_found_one_folder_deep_in_each_root_in_order`,
`tests/core/modules_test.gd::test_a_module_file_that_is_no_import_module_is_left_out`,
`tests/core/modules_test.gd::test_a_module_file_that_is_no_import_module_is_said_in_an_error`,
`tests/core/modules_test.gd::test_the_engine_finds_a_module_by_its_id`

Why: the Studio layer is a module the engine never names; any other
import tool plugs in the same way (Ludovic, 2026-12-08: Studio is a module
on top, never a dependency).

### FND-055 The engine names no module: removing a module's folder leaves an engine that builds

- **Given** each module found, **when** every script and scene of the
  engine outside its folder is read, **then** none names that folder nor
  a class declared in it.

Tests: `tests/core/modules_test.gd::test_no_file_of_the_engine_outside_a_module_names_it`

### FND-056 A module starts before the data is read, so what it adds is read at start too

- **Given** a Studio project with one item, **when** the engine has read
  its data, **then** the item is read, none left to its first use.

Tests: `tests/studio/module_test.gd::test_a_module_is_started_before_the_data_is_read_so_its_items_are_read_too`

### FND-048 A module adds its kinds of folder, which the settings move and which cannot take an engine's

- **Given** a module whose kind is `module_files`, **when** it is found,
  **then** `module_files` resolves to its default, moved by
  `wildgrass/paths/module_files`; a module's default for `graphics` is
  ignored.

Tests: `tests/core/modules_test.gd::test_a_module_s_kinds_of_folder_are_added_to_the_paths`,
`tests/core/paths_test.gd::test_a_module_adds_a_kind_of_folder_the_settings_move_and_cannot_take_an_engine_s`

### FND-049 An import module does nothing of itself

- **Given** a bare `WgImportModule`, **when** it is started and stopped,
  **then** it has no id, is not installed and adds no folder.

Tests: `tests/core/modules_test.gd::test_an_import_module_does_nothing_of_itself`

## No asset nor word in the engine

### FND-050 The engine shows no word of its own: each text is a key the game gives

See TXT-001, TXT-002 and TXT-003.

### FND-057 The engine holds no picture, sound or font: the game gives them

- **Given** the engine's folder, **when** its files are read, **then**
  each is a script, a scene, a shader or Godot's own, and no scene holds
  a picture, a sound or a font.

Tests: `tests/core/names_test.gd::test_the_engine_holds_no_picture_sound_or_font`

## The clock

### FND-051 Game time adds up the frames, and stops while the game is paused

- **Given** the engine running, **when** frames pass, **then**
  `clock.seconds` grows; while the tree is paused, it does not.

Tests: `tests/core/clock_test.gd::test_game_time_adds_up_frame_deltas_and_ignores_negative_ones`,
`tests/core/wildgrass_test.gd::test_game_time_advances_with_frames`,
`tests/core/wildgrass_test.gd::test_game_time_stops_while_the_tree_is_paused`

### FND-052 The clock's speed is the engine's time scale, never negative

- **Given** a speed of 4, **when** it is set, **then** `Engine.time_scale`
  is 4; set to −1, it is 0.

Tests: `tests/core/clock_test.gd::test_speed_is_the_engine_time_scale_and_never_negative`

### FND-053 The shader global `game_time` follows game time

- **Given** the clock updating the global, **when** time passes, **then**
  `game_time` is the clock's seconds.

Tests: `tests/core/clock_test.gd::test_the_shader_global_follows_game_time_once_enabled`

### FND-068 A shader of the engine keeps its picture's own colours

A shader starts from `COLOR`, the texture's colour already times the
node's: with nothing to change (no tone, no glow, no white, no fill, no
hue turned), the picture shows exactly as without the shader, its half
clear pixels included.

- **Given** the engine's shaders, **when** each one's fragment is read,
  **then** none reads both its texture at `UV` and `COLOR`; one reading
  it elsewhere, for a mosaic, may.

Tests: `tests/core/shaders_test.gd::test_no_shader_counts_its_texture_twice`,
`tests/core/shaders_test.gd::test_a_shader_that_counts_its_texture_twice_is_seen`

Why: reading both multiplied each colour by itself: pictures, an egg
hatching, a Pokémon evolving, greyed icons and hue-turned battle
animations showed too dark, and half clear pixels too clear.
