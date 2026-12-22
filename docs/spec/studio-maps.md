# Studio maps

This page states what the engine does with a Pokémon Studio project's maps
today: the Tiled maps made Godot scenes, what the import writes beside
them, the events' commands no other page states, and how Ruby's data is
read; and why where it chose. How to use it: the wiki's
[Studio: import a project](../wiki/Studio-Import-a-project.md). The layer
itself, Studio's messages and texts are on the Studio layer's page; a map's
sounds and wild groups, its outside and its system tags on the sound's, the
encounters', the time's and the maps' pages; the events' other commands on
the events' page.

## Studio's maps

### SMP-001 A Tiled layer's level is one less than its name's last digit from 1 to 6, else its group's

The special layers are read even when hidden; a hidden art layer is left
out.

- **Given** "Tree2", "Wall_6", "Fence_7" in a group of level 3, "Roof" in
  one of 2, **when** their level is asked, **then** 1, 5, 3 and 2.

Tests: `tests/studio/maps_test.gd::test_a_layer_s_level_is_its_last_digit_from_1_to_6_else_its_group_s`

### SMP-002 A tileset's texture is its picture halved, its key colour clear, a faint shadow kept

Written once; a second import writes nothing.

- **Given** a tileset of two 32-pixel tiles, **when** its texture is
  written, **then** it is 32 by 16, the key colour is clear and a pixel of
  alpha 15 keeps it; written again, nothing.

Tests: `tests/studio/maps_test.gd::test_a_texture_is_its_picture_halved_the_key_colour_clear_a_faint_shadow_kept`

### SMP-003 A map's scene puts the ground under the characters and the rest among them, the passages hidden

An empty cell is left out and a flipped tile kept flipped.

- **Given** a 4 by 4 map in the snowfield, **when** it is imported, **then**
  its ground is drawn under `Entities`, which sorts by y, the passages are
  hidden, the ground has its 15 cells and a flipped cell is flipped.

Tests: `tests/studio/maps_test.gd::test_the_scene_ground_under_the_entities_the_rest_among_them_the_special_layers_hidden`

### SMP-004 Each tile hides walkers by its priority, the cells Studio decides apart moved to their own layer

- **Given** a roof cell of level 2 under a tile of level 4 and a level-1
  cell on a bridge, **when** imported, **then** the roof keeps one cell, the
  other goes to "Roof p4", and the bridge's to "Bridge_2 p3".

Tests: `tests/studio/maps_test.gd::test_each_tile_hides_walkers_by_its_priority_cells_studio_decides_apart_moved`

### SMP-005 Passages block whole cells or sides both ways; a counter is data

A passage painted on a cell with no tile is dropped.

- **Given** a blocked cell and a cell blocked at its bottom, **when** a
  walker steps, **then** it cannot enter the first, nor cross the side
  either way; the counter cell says `counter`; the tileless cell is free.

Tests: `tests/studio/maps_test.gd::test_passages_block_whole_cells_or_sides_both_ways_and_a_counter_is_data`

### SMP-006 Maps share the tile set; what is missing is reported

- **Given** map001 imported, **when** map002 is, **then** it uses the same
  tile set and no source is added.
- **Given** a map with no record and one whose Tiled file is missing,
  **when** each is imported, **then** neither is, and the problems are
  "map404: no Studio map record" and "005 Nowhere.tmx: no such map".

Tests: `tests/studio/maps_test.gd::test_maps_share_the_tile_set_and_what_is_missing_is_told`

### SMP-007 An animated tileset's frames are a row each in a texture of their own

A frame outside the picture leaves its tile still, reported.

- **Given** a tile showing frames 0 to 3 and one showing 3 and 2, **when**
  written, **then** a strip with a row for each, in that order, and
  "water.tsx: tile 2's animation shows a tile outside the picture, left
  still".

Tests: `tests/studio/maps_test.gd::test_an_animated_tileset_s_frames_are_a_row_each_in_a_texture_of_their_own`

### SMP-008 An animated tile plays its frames in Studio's steps, flipped or not

A step is the display config's idle frames, 6 by default, a tenth of a
second: a frame lasts its whole steps, at least one.

- **Given** frames of 100, 300, 150 and 50 ms, **when** the tile plays,
  **then** 0.1, 0.3, 0.1 and 0.1 s; a flipped one plays flipped.
- **Given** 12 idle frames, **then** 450 ms lasts 0.4 s.

Tests: `tests/studio/maps_test.gd::test_an_animated_tile_plays_its_frames_for_studio_s_steps_flipped_or_not`,
`tests/studio/maps_test.gd::test_a_step_is_the_display_config_s_idle_frames`

### SMP-009 Maps share the animated source, and importing again adds none

- **Given** two maps with the same water, **when** both are imported, then
  imported again after the tile set is saved, **then** no source is added.

Tests: `tests/studio/maps_test.gd::test_maps_share_the_animated_source_and_importing_again_adds_none`

### SMP-010 A bridge's deck is a floor, its ends ramps up to it; walkers cross on it or go under

- **Given** a bridge over water, **when** read, **then** its deck is floor
  1, its ends ramps.
- **Given** a walker on the ground, **when** it climbs the ramp, **then** it
  is on floor 1, crosses the deck, cannot step off its side, and comes down
  at the far end on floor 0.
- **Given** a walker staying on the ground, **then** it goes under the deck
  where the ground lets it, and the water under it still blocks.

Tests: `tests/studio/maps_test.gd::test_a_bridge_s_deck_is_a_floor_its_ends_ramps_up_to_it`,
`tests/studio/maps_test.gd::test_a_walker_climbs_the_ramp_crosses_the_deck_over_the_water_and_comes_down`,
`tests/studio/maps_test.gd::test_on_the_ground_a_walker_goes_under_the_deck_where_the_ground_lets_it`

### SMP-011 A tile set from an older import gets the new data layers and tags

- **Given** a tile set saved with no `floor` and `ramp`, **when** read
  again, **then** it has `floor`, and the ramp's tag says `ramp`.
- **Given** one saved with no `water` and `water_event`, **then** the sea's
  tag says `water`, the waterfall's `water_event`.

Tests: `tests/studio/maps_test.gd::test_a_tile_set_from_an_older_import_gets_the_new_data_layers_and_tags`

### SMP-012 A map's links are the first Studio map link naming it, its neighbours side by side

- **Given** links 2 and 10 both for map 1, **when** imported, **then** link
  2's east and two west neighbours; imported again, still three.

Tests: `tests/studio/maps_test.gd::test_a_map_s_links_are_the_first_studio_map_link_naming_it_side_by_side`

### SMP-013 A link to no map, to the map itself or to a map linked already is reported and left out

- **Given** links north to maps 0 and 9, east to itself, south and west to
  map002, **when** imported, **then** only the south one is kept and the
  four others are reported.

Tests: `tests/studio/maps_test.gd::test_a_link_to_no_map_to_the_map_itself_or_to_a_map_linked_already_is_told_and_left_out`

### SMP-014 Linked maps are shown against the map and walked into across the seam

- **Given** map002 east of map001 and map003 south, **when** map001 is
  entered, **then** both show at their place, a walker crosses the seam
  where the other map lets it, not where there is no link, and crossing
  makes map002 the current map.

Tests: `tests/studio/maps_test.gd::test_linked_maps_are_shown_against_the_map_and_walked_into_across_the_seam`

## What the maps' import writes beside them

### SMP-015 The map numbers, paces and cadence go into the game's configs, their other fields kept

- **Given** the game's map config with a tile size, **when** written,
  **then** it keeps it and gets each Studio map's number.
- **Given** the game's movement config, **then** the walk pace is 3.75, the
  run pace 7.5, running only with switch 53 (the running shoes), its
  patience kept.

Tests: `tests/studio/maps_configs_test.gd::test_the_map_numbers_and_warps_out_go_into_the_game_s_map_config_its_other_fields_kept`,
`tests/studio/maps_configs_test.gd::test_studio_s_paces_and_cadence_go_into_the_movement_config_its_other_fields_kept`

### SMP-051 Studio's old map links setting (display config) makes linked maps share three cells

The map config's `link_overlap` is 3 where Studio's old map links setting
(display config) is on, 0 where it is off or missing (MAP-073). The
setting is read by the start of its name (`OLD_LINKS_KEY_PREFIX`): in the
display config's tilemap settings, else at its top, the first key starting
so whose value is true or false.

- **Given** tilemap settings with a key starting so whose value is a name,
  then one set to true, **when** the map config is written, **then** its
  `link_overlap` is 3; set to false or missing, 0; such a key at the
  display config's top is read too.

Tests: `tests/studio/maps_configs_test.gd::test_studio_s_old_map_links_setting_read_by_its_name_s_start_shares_three_cells`

### SMP-016 Studio's options and message speeds go into the options and dialogue configs

Studio's order, its one volume shown as three, the screen's scale not
shown, the language last; 60 letters a second, times 1 to 3, the third at
first. Without Studio's order the game's stays; a broken one is reported.

- **Given** Studio's six options, **when** written, **then** message speed,
  frame, the three volumes, battle animation, battle style and language; the
  speeds 1, 2 and 3, the third chosen; the dialogue at 60 letters a second,
  its other fields kept.
- **Given** an options config that is no JSON object, **then** the game's
  order stays, reported.

Tests: `tests/studio/maps_configs_test.gd::test_studio_s_options_and_message_speeds_go_into_the_options_and_dialogue_configs`,
`tests/studio/maps_configs_test.gd::test_without_studio_s_order_the_game_s_is_kept_and_a_broken_one_is_said`

### SMP-017 An event calling a berry tree's common event is solid

As an invisible blocker it blocks its cell and is faced, planted or not
(EVT-003).

- **Given** common events asking whether a berry is here or planting one,
  **when** read, **then** they are the berry trees' commons, and an event
  calling one is an invisible blocker; a healer is not.

Tests: `tests/studio/maps_data_test.gd::test_a_berry_tree_s_place_is_solid_and_faced_planted_or_not`

### SMP-018 Studio's berry trees' sheets are copied and named in the berries config

- **Given** no sheets, **when** written, **then** nothing; **given** `Z_BP`,
  two berries' sheets and others, **then** the three are copied and the
  config names the planted one and `z_b{number}.png`.

Tests: `tests/studio/maps_configs_test.gd::test_studio_s_berry_trees_sheets_are_copied_and_named_in_the_berries_config`

### SMP-019 Studio's text colours go into the dialogue config, its other fields kept

- **Given** a palette whose second colour is red, **when** written, **then**
  the dialogue config has white and red and keeps its letters a second; with
  no palette, nothing.

Tests: `tests/studio/maps_configs_test.gd::test_studio_s_text_colors_go_into_the_dialogue_config_its_other_fields_kept`

### SMP-020 A new game starts where Studio's does

The title config keeps its name and gets Studio's start map, cell and
direction; a start point it had is dropped. A start on no map is reported
and not written.

- **Given** Studio's start on map 2 at (16, 17), **when** written, **then**
  the title starts on map002 at that cell facing down.

Tests: `tests/studio/maps_configs_test.gd::test_a_new_game_starts_where_studio_s_does_the_title_config_s_other_fields_kept`

### SMP-021 A map's events are written in its scene, their sheets and common events too, with a report

- **Given** a talker, a door and a common event, **when** written, **then**
  the talker says "Hi\nthere" at its place, the door goes to map002, the
  common event runs in parallel on switch 9, the sheet is copied, and
  `maps/events.txt` counts 2 events, 6 commands and the one not run yet.
- **Given** a problem the events' reader meets, **then** it is the import's
  problem.

Tests: `tests/studio/maps_data_test.gd::test_a_map_s_events_are_written_in_its_scene_their_sheets_and_common_events_too`,
`tests/studio/maps_data_test.gd::test_what_the_events_reader_meets_is_the_importer_s_problem`

### SMP-052 Importing some maps keeps the other maps' words; the events report covers every map

Named on the command line, only some maps are imported: the translation
file `dialogs.csv` keeps the keys of the others with their words, the words
written now winning; all imported, it is written anew. The events report
(`maps/events.txt`) counts every map's events, whichever were imported.

- **Given** a translation file with a key of another map and a stale one
  of this map, **when** this map's words are written after some maps,
  **then** both keys are there, the other's words kept in every language,
  this map's new; written after all maps, only this map's key.

Tests: `tests/studio/messages_test.gd::test_some_maps_imported_keep_the_other_maps_words_all_imported_write_anew`,
`tests/studio/maps_data_test.gd::test_the_maps_words_written_after_some_maps_keep_the_others`

### SMP-022 A map and its common events imported twice are the same files

Their built-in resources are named by their place (the Studio layer's STU-072).

- **Given** map001 and common event 3, **when** imported twice, **then** the
  same text, each sub-resource `Resource_` and eight hex digits.

Tests: `tests/studio/maps_data_test.gd::test_a_map_and_its_common_events_imported_twice_are_the_same_files`

### SMP-023 The pictures messages show are copied once where the box finds them

A PNG is taken over a GIF; a missing one is reported.

- **Given** a portrait, a face in PNG and GIF and a lost picture, **when**
  written, **then** the two are copied, the PNG, and "no picture
  graphics/battlers/lost.png"; again, nothing.

Tests: `tests/studio/maps_data_test.gd::test_the_pictures_messages_show_are_copied_once_where_the_box_finds_them`

## Studio's events

### SMP-024 A wild troop's battle is a wild battle; another troop's, a trainer's by Studio's variables

Studio's "can escape" flag is left out. Another troop than 1 and 30 is a
trainer battle (`WgEventTrainerBattle`, TRN-074): its trainers read as it
starts from variables 8, 35, 37, 36 and 38 (the first, a second, a
third, a friend, a second friend), each `trainer_<number>`, its "can
lose" kept, no local switch of its event changed.

- **Given** battles with troops 1, 30, 5 and 2, **when** written, **then**
  two wild battles, the second one that can be lost, and two trainer
  battles by variables 8, 35, 37, 36 and 38, the first one that can be
  lost.

Tests: `tests/studio/events_test.gd::test_a_wild_troop_s_battle_is_a_wild_battle_another_a_trainer_s`

Why: the reference reads only whether the troop is a wild one.

### SMP-035 A battle's branches read how its battle ended

If Win, If Escape and If Lose are conditions on the list's last battle
(TRN-075): won; fled or roared away; lost.

- **Given** If Win, If Escape, If Lose and the branches' end, **when**
  written, **then** conditions on `won`, on `fled` and `blown_away`, on
  `lost`, and a block's end.

Tests: `tests/studio/events_test.gd::test_a_battle_s_branches_are_its_result_s`

Why: the reference gives the result to the list as the battle ends; a
catch, a foe that fled, take no branch, nor a battle not played.

### SMP-025 Money, the battles' music, the player's graphic and naming are the engine's commands

The player's sheets a script's appearance set names are listed to be
copied.

- **Given** money given and taken by a variable, the music "Wild Battle" at
  90 and 110, the hero's sheet and naming in 12 letters, **when** written,
  **then** the engine's commands; music with no file, another actor's
  graphic or name stay raw.

Tests: `tests/studio/events_test.gd::test_money_the_battles_music_and_the_player_s_graphic_are_the_engine_s`

### SMP-026 A script's method is named without its modules and receivers

- **Given** `Mod::Follow.smart_disable` and `$game_player.moveto(3, 4)`,
  **when** named, **then** `smart_disable` and `moveto`.

Tests: `tests/studio/events_test.gd::test_a_script_s_method_drops_its_modules_and_receivers`

### SMP-027 An event's sound in a codec Godot does not play is left raw, counted

- **Given** an IMA ADPCM sound played and in a route, **when** written,
  **then** the commands stay raw, the route's step plays none, and each is
  counted.

Tests: `tests/studio/sounds_test.gd::test_an_event_s_sound_in_a_codec_godot_does_not_play_is_left_raw`

## Ruby's data

### SMP-028 Ruby's Marshal data is read into plain values

Integers small, large and negative; UTF-8 text; symbols as names; `nil`
and booleans; an object as a dictionary of its class and fields; a hash
with its keys, a `nil` value read back as `null`; an object met twice as the same dictionary; an object that
dumps itself as its bytes.

- **Given** an event with its pages written as Marshal data, **when** read,
  **then** a dictionary of class "RPG::Event" with its id, name and pages; a
  move command shared by a route and a list is one dictionary.

Tests: `tests/studio/marshal_reader_test.gd::test_integers_small_large_and_negative_read_back`,
`tests/studio/marshal_reader_test.gd::test_text_is_utf8_symbols_are_names_and_nil_and_bools_stay`,
`tests/studio/marshal_reader_test.gd::test_an_object_is_a_dictionary_of_its_class_and_fields_a_hash_keeps_its_keys`,
`tests/studio/marshal_reader_test.gd::test_an_object_met_twice_is_the_same_dictionary`,
`tests/studio/marshal_reader_test.gd::test_an_object_that_dumps_itself_keeps_its_bytes`

### SMP-029 What is not Marshal data, or ends too soon, is an error and nothing

- **Given** three bytes, **when** read, **then** nothing and "not Marshal
  data 4.8"; data cut short, "data ends too soon"; an unknown kind and a
  missing file each their error.

Tests: `tests/studio/marshal_reader_test.gd::test_what_is_not_marshal_data_or_ends_too_soon_is_an_error_and_null`

### SMP-030 The water tags are water, a waterfall and a whirlpool their own event

The reference's swimmer stays on the pond, the sea, the rapids, under
water, a waterfall and a whirlpool (feature 36): each is `water`. A bridge
or a ledge over the water keeps the water of the layer under it, as the
engine reads a cell's data through its layers. The waterfall and the
whirlpool also name their `water_event`; the rapids their `current`, left,
down, up or right.

**Why** under water is water from the bank too, where the reference starts
surfing on the pond, the sea and the rapids only: the engine has one
water; a diving spot lies out at sea.

- **Given** the tags, **when** imported, **then** the pond, the sea, under
  water, the four rapids, the waterfall and the whirlpool are `water`;
  grass, a puddle and the deep swamp are not. The waterfall's
  `water_event` is `waterfall`, the whirlpool's `whirlpool`; the four
  rapids' `current` left, down, up and right.

Tests: `tests/studio/maps_test.gd::test_the_water_tags_are_water_a_waterfall_and_a_whirlpool_their_own_event`,
`tests/studio/maps_test.gd::test_a_tile_set_from_an_older_import_gets_the_new_data_layers_and_tags`

### SMP-031 Studio's surfing events are the ride config's

The reference's common events start and end surfing (9, 10), climb a
waterfall (26) and cross a whirlpool (28); walking into water starts it
while switch 4 is on; the rapids turn the player while switch 54 is; the
player falls through a hole with 8; a bike is ridden where switch 20 or
21 holds. The
Studio layer gives them as the `ride` config;
the import writes them into `ride.json`, its other fields kept. A ball
reading whether the player surfs reads the ride (`ride:surf`).

- **Given** the layer installed, **then** the `ride` config's events are
  9, 10, {waterfall: 26, whirlpool: 28}, `surf_on_bump` `switch_4`,
  `current_turns` `switch_54`, `hole_event` 8, `bike_condition`
  `switch_20|switch_21`; the
  battles' `surfing_condition` is `ride:surf`.
- **Given** a game's `ride.json` with its paces and event 3, **when**
  imported, **then** its paces stay and the events are Studio's.

Tests: `tests/studio/surfing_test.gd::test_studio_s_surfing_events_are_the_ride_config_s`,
`tests/studio/layer_test.gd::test_the_battles_sounds_switches_and_variables_are_the_reference_s`,
`tests/studio/maps_configs_test.gd::test_the_surfing_events_go_into_the_ride_config_its_other_fields_kept`

### SMP-032 The bike tags keep bikes off, slope, crack, open into holes, lay rails and hop spots

The reference refuses a bike on tall grass (390) and the swamps (421,
422), slides a walker down the Mach Bike's slope (413) unless it climbs
on the bike, and turns a cracked floor (409) into a hole (410) once the
player steps on it; the Acro Bike rides its rails up and down (411) and
left and right (412) above the ground, and hops on its hop spots (414).
The import gives these tags the engine's data: `no_bike`, `slope` down,
`cracks_to` the hole's offset in the system tags' atlas, `hole`; `rail`,
its axis, on a deck (`floor` 1); `hop`.

- **Given** the tags, **when** imported, **then** tall grass, the swamp
  border and the deep swamp are `no_bike`, grass is not; the Mach Bike
  tag's `slope` is down; the cracked floor's `cracks_to` leads to the
  hole tag's tile, which is a `hole`; the rails are decks with their
  axis, the hop spot a `hop`, a bridge no rail.
- **Given** a tile set from an older import, **when** imported again,
  **then** it gets the `no_bike` and `hole` layers and their tags.

Tests: `tests/studio/maps_test.gd::test_the_bike_tags_are_no_bike_a_slope_a_cracked_floor_its_hole_rails_and_hop_spots`,
`tests/studio/maps_test.gd::test_a_tile_set_from_an_older_import_gets_the_new_data_layers_and_tags`

### SMP-041 The stairs tags go their way and slow a step a speed

The reference's side stairs going up left (417) and up right (420) get
the engine's `stairs` data, `left` and `right` (MVE-131); its stairs
going down (418) and up (419), `down` and `up`. Studio's sample draws the
side stairs as single columns on the edge of higher ground: a step
sideways onto one climbs a row, off it comes down one, and the column's
lower end, which no step reaches in the reference, stays out of reach.

On stairs, the reference's walker goes a speed lower from speed 2 up
(MVE-133): the layer gives, and the import writes into `movement.json`,
`stairs_factor` 0.5 (a speed lower, half the cells a second) and
`stairs_slowest` 0.9375 (speed 1, not slowed).

- **Given** the tags, **when** imported, **then** 417's `stairs` is left,
  420's right, 418's down, 419's up, the swamp's none.
- **Given** the layer installed, **then** the `movement` config's
  `stairs_factor` is 0.5 and its `stairs_slowest` 0.9375; **when** the
  paces are imported into a `movement.json`, **then** they are written
  there too.

Tests: `tests/studio/maps_test.gd::test_the_stairs_tags_go_their_way`,
`tests/studio/surfing_test.gd::test_studio_s_stairs_slow_a_step_a_speed_from_speed_2`,
`tests/studio/maps_configs_test.gd::test_studio_s_paces_and_cadence_go_into_the_movement_config_its_other_fields_kept`

### SMP-042 The Rocket hideout's arrow tags slide the player their way; 401 stops them

The reference's arrows 432 to 435 (left, down, up, right) get the
engine's `arrow` data (MVE-137); its turning arrows 436 to 439, the same
ways, and `arrow_turns`; its stop (401), `slide_stop`. The Rocket
hideout's arrows slide the player as in the reference.

- **Given** the tags, **when** imported, **then** 432 to 439 send left,
  down, up, right, twice; only the last four turn; only 401 stops.

Tests: `tests/studio/slide_tags_test.gd::test_the_arrow_tags_send_their_way_the_last_four_turning_and_the_stop_stops`

### SMP-043 The side slope tags rise left (415) and right (423)

The reference's side slopes get the engine's `side_slope` data (MVE-139):
415 rises left, 423 right.

- **Given** the tags, **when** imported, **then** 415 rises left, 423
  right, the side stairs (417) and plain ground none.

Tests: `tests/studio/slide_tags_test.gd::test_the_side_slope_tags_rise_left_and_right`

### SMP-044 The height tags give a walker coming onto them their height; 0 and 1 its level's

The reference's height tags (424 to 430, heights 0 to 6) get the engine's
`height` data (MVE-141): their height, 1 for heights 0 and 1.

- **Given** the tags, **when** imported, **then** heights 0 and 1 give 1,
  2 gives 2, 6 gives 6, a bridge and plain ground nothing.

Tests: `tests/studio/slide_tags_test.gd::test_the_height_tags_give_a_walker_their_height_0_and_1_its_level_s`

### SMP-038 The swamp tags are depths; Studio's swamps slow, sink and hold the player as the reference's

The border (421) is `swamp` 1, the deep swamp (422) `swamp` 2. The
layer gives, and the import writes into `movement.json` (its other
fields kept, as an imported game runs without the layer), the reference's
speeds 2 and 1 as `swamp_paces` 1.875 and 0.9375, and its hold:
`swamp_stuck_chance` 0.5, `swamp_stuck_turns` 4 to 7. The player's look
takes Studio's `_swamp`, `_swamp_run` and `_deep_swamp_sinking` sheets as
`swamp`, `swamp_run` and `sinking`, copied with the maps' sheets; its
`_swamp_deep` sheet, shown by none of the reference's states, is left
aside.

- **Given** the tags, **when** imported, **then** the border's `swamp` is
  1, the deep swamp's 2, grass's 0.
- **Given** the layer installed, **then** the `movement` config's swamp
  paces are 1.875 and 0.9375, its chance 0.5 and its turns 4 to 7; **when**
  the paces are imported into a `movement.json`, **then** they are
  written there too.
- **Given** a look set from `hero`, **when** its sheets are read,
  **then** `hero_m_swamp`, `hero_m_swamp_run` and
  `hero_m_deep_swamp_sinking` are its `swamp`, `swamp_run` and
  `sinking`, and a list setting `player` copies them with the others.

Tests: `tests/studio/maps_test.gd::test_the_bike_tags_are_no_bike_a_slope_a_cracked_floor_its_hole_rails_and_hop_spots`,
`tests/studio/surfing_test.gd::test_studio_s_swamps_are_the_reference_s_speeds_and_holds`,
`tests/studio/maps_configs_test.gd::test_studio_s_paces_and_cadence_go_into_the_movement_config_its_other_fields_kept`,
`tests/studio/surfing_words_test.gd::test_the_look_takes_studio_s_swamp_sheets`,
`tests/studio/events_test.gd::test_money_the_battles_music_and_the_player_s_graphic_are_the_engine_s`

### SMP-033 A map no one warps out of is imported so

A Studio zone may forbid warping out of its maps (`isWarpDisallowed`):
no flying, digging or Escape Rope from them, and switches 20 and 21 off.
The import sets such a map's `warp_out` off (MAP-059).

- **Given** a zone the player may fly from but not warp out of, **when**
  its map is imported, **then** it is inside, `warp_out` off; a map of a
  zone with warps allowed, on.

Tests: `tests/studio/maps_test.gd::test_a_map_is_outside_as_its_zone_lets_the_player_fly_and_warp_out`

### SMP-034 A cracked floor's picture turns into its hole's, as the reference draws it

The reference turns a cracked floor's tile into the next of the map's
tiles, which Studio orders so that it is the hole's picture. The import
reads that order in the map's record (`tileMetadata`): each picture of a
tile tagged cracked gets `cracks_to` the next tile's picture, so that the
floor's tag and picture both turn (`turn_tile()`, RID-033). A next tile
that is no hole, or a picture of another tileset, is told and drawn whole.

- **Given** a map whose cracked tile is followed by a hole's, **when**
  imported, **then** the cracked picture's `cracks_to` leads to the hole's
  picture, and the floor shown turns into it.
- **Given** a cracked tile followed by no hole, or by a hole of another
  tileset, **then** it is told and its picture stays whole.

Tests: `tests/studio/maps_test.gd::test_a_cracked_floor_s_picture_turns_into_the_next_of_studio_s_tiles_its_hole_s`,
`tests/studio/maps_test.gd::test_a_cracked_floor_with_no_hole_next_or_one_of_another_tileset_stays_drawn_whole`

### SMP-039 Each map keeps Studio's tile ids, as the reference reads them, and what each draws

Feature 22. Studio compiles a Tiled map into its own tiles (the record's
`tileMetadata`): each, the Tiled tiles drawn together, its passage,
priority, system tag and terrain tag; each cell, up to three of them, its
z layers. The reference numbers them (from 384, the animated ones below)
in the map's file (`MapNNN.rxdata`). The import pairs that table with
Studio's cells and keeps, in the map's scene, each cell's id by z and what
each id draws: its values and its pictures as the engine's tiles, flips
kept (`gm.data`, STU-133). A map Studio gives no cells keeps none.

- **Given** map 2 with Studio's tiles and its file's table, **when**
  imported, **then** each cell's id reads back by z, 0 where Studio puts
  none, and an id's entry holds its passage, priority, tags and pictures,
  a flipped one with its alternative.
- **Given** a map with no `layerData`, **then** none is kept.

Tests: `tests/studio/map_tiles_test.gd::test_the_import_keeps_each_cell_s_id_and_what_each_id_draws`,
`tests/studio/map_tiles_test.gd::test_a_map_studio_gives_no_cells_keeps_none_and_reads_0`

### SMP-040 A map file that disagrees with Studio's tiles is told, and none is kept

A file missing or unread, a table of other sizes, an id on a cell Studio
gives no tile there, or one id for two of Studio's tiles: told, and the
map keeps no ids (`gm.data` reads 0).

- **Given** no map file, an id where Studio has no tile, one id for two
  tiles, or cells not the map's size, **when** imported, **then** each is
  told and none kept.

Tests: `tests/studio/map_tiles_test.gd::test_a_map_file_unread_or_disagreeing_with_studio_s_tiles_is_reported_keeping_none`,
`tests/studio/map_tiles_test.gd::test_studio_s_cells_not_the_map_s_size_are_reported`

### SMP-050 A map's tileset's panorama is copied as it is and drawn under the map

The reference draws, under a map's tiles, the panorama of its tileset
(`Tilesets.rxdata`, the tileset of the map file's `tileset_id`): Beach's and
Tundra's puddles and ice show it through. The import copies that picture,
found as Studio finds it (its name in any case), into `panoramas/` beside
the tiles, once, as it is: it is drawn at one pixel a game pixel, the
tiles' own scale. The map's `panorama` is it (MAP-066). Its hue is never
applied, as in the reference.

- **Given** map 1 on a tileset with the panorama `puddle_sky` and the
  picture `Puddle_Sky.png`, **when** its textures are written and it is
  imported, **then** the picture is copied whole, once, and is the map's
  panorama.
- **Given** a tileset with no panorama, or no `Tilesets.rxdata`, **then**
  the map has none and nothing is told.
- **Given** a panorama with no picture, or a `Tilesets.rxdata` that is not
  Marshal data, **then** it is told, once, and the map has none.

Tests: `tests/studio/map_panorama_test.gd::test_a_map_s_tileset_s_panorama_is_copied_as_it_is_and_drawn_under_its_tiles`,
`tests/studio/map_panorama_test.gd::test_a_tileset_with_no_panorama_or_none_read_gives_the_map_none`,
`tests/studio/map_panorama_test.gd::test_a_panorama_without_its_picture_or_tilesets_unread_is_reported`

### SMP-036 The musics and battle backgrounds scripts name are copied, a name cut over two lines whole

A battle word's `bgm:` or `eye_bgm:`, a battle's `battle_bgm = …` and
`battleback_name = …` name files copied with the events' sounds and
pictures (SCR-059), found as Studio finds them (its case aside).

- **Given** `eye_bgm: 'Spotted - Tough ` cut before `Guy.ogg'`,
  `battle_bgm = 'xy_trainer_battle'`, `eye_bgm: 13` and
  `battleback_name = 'back_ice'`, **when** the maps' media are copied,
  **then** `spotted - tough guy.ogg` and `xy_trainer_battle.ogg` as
  music, and `back_ice.png` as a battle background.

Tests: `tests/studio/maps_data_test.gd::test_the_musics_and_battle_backgrounds_scripts_name_are_copied_a_cut_name_whole`

Why: Better than the reference: Studio's editor cuts a long script line
and the reference joins the lines with a line break, so such a name finds
no file and its music does not play; the engine reads the name as its
author wrote it.

### SMP-037 Studio's Return to Title Screen is the engine's

Command 354 becomes `WgEventReturnToTitle` (EVT-085).

- **Given** command 354, **when** it is built, **then** a
  `WgEventReturnToTitle`.

Tests: `tests/studio/events_test.gd::test_back_to_the_title_is_the_engine_s_command`
