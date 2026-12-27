# Maps

This page states what the engine does for maps, doors, linked maps and
tiles today, and why where it chose. How to use them: the wiki's
[Add a map](../wiki/Add-a-map.md),
[Connect maps with doors](../wiki/Connect-maps-with-doors.md),
[Link two maps](../wiki/Link-two-maps.md) and
[Set up tiles](../wiki/Set-up-tiles.md).

## The map

### MAP-001 A map is found by its id in the maps folder, or by its scene path

- **Given** `town.tscn` in the maps folder, **when** the player goes to
  `town`, **then** the town is the current map, `current_id` `town`.
- **Given** a map scene kept outside the maps folder, **when** it is asked
  for by its path, **then** it is found and shown; its file name alone
  finds nothing.

Tests: `tests/maps/maps_test.gd::test_go_to_shows_the_map_and_puts_the_traveller_at_the_spawn_point`,
`tests/maps/maps_test.gd::test_a_map_outside_the_maps_folder_is_reached_by_its_scene_path`

### MAP-002 Only doors and spawn points are arrival points, found by name

- **Given** a map with a spawn point, a door inside a house node and a
  plain node, **when** each is looked for by name, **then** the spawn
  point and the door are found, the plain node is not.

Tests: `tests/maps/map_test.gd::test_find_point_returns_doors_and_spawn_points_by_name_only`,
`tests/maps/map_test.gd::test_first_spawn_point_skips_doors`

### MAP-003 The traveller is put in the map's `Entities` node, else in the map itself

- **Given** a map with no `Entities` node, **when** its entities are
  asked for, **then** they are the map; once an `Entities` node is added,
  that node.

Tests: `tests/maps/map_test.gd::test_entities_falls_back_to_the_map_itself`,
`tests/maps/maps_test.gd::test_go_to_shows_the_map_and_puts_the_traveller_at_the_spawn_point`

### MAP-004 What a map carries beyond its zone is a node of its own, found by its type

- **Given** a timer nested anywhere in a map, **when** the map's part of
  that type is asked for, **then** it is found; a type the map lacks gives
  null.

Tests: `tests/maps/map_test.gd::test_find_part_finds_a_node_by_type_anywhere`

### MAP-066 A map's panorama repeats under all drawn, over its cells from its corner

A map's `panorama` is drawn by a sprite the maps service gives it as it
builds the map (its first child, `Panorama`): the picture repeated from the
map's top left corner over its `size` cells of the `map` config's
`tile_size`, at the lowest z of the canvas, so that the ground, the
reflections drawn under it and every other thing show over it. A map with no
panorama, or no size, draws none.

- **Given** a 3 by 2 map with a 4-pixel panorama, **when** the player goes
  to it, **then** its first child repeats the picture over 48 by 32 pixels
  from its corner, at the canvas's lowest z whatever its parents; with
  32-pixel tiles, over 96 by 64.
- **Given** a map with no panorama, or a panorama on a map with no width or
  no height, **then** nothing is drawn.

Why: a panorama is what the reference draws under every tile, seen through
their clear pixels; the reference draws one for the whole view, the current
map's. The engine gives each map its own, over its cells: a neighbour shows
its own panorama under its tiles, and beyond every map is the clear colour,
as on any map. It is fixed to its map's cells because the reference's moves
with the tiles of a project drawn with 16-pixel tiles, as Studio's sample:
the reference shifts the panorama by an eighth of the view's position, and
its 16-pixel tiles by a quarter drawn at half size, so by the same eighth.
A known gap, not a choice: a project drawn with 32-pixel tiles sees its
panorama shift at half the pace of its tiles, a parallax not drawn here.

Tests: `tests/maps/panorama_test.gd::test_a_map_s_panorama_repeats_over_its_cells_from_its_corner_under_all_drawn`,
`tests/maps/panorama_test.gd::test_the_panorama_covers_the_cells_of_the_map_config_s_tile_size`,
`tests/maps/panorama_test.gd::test_a_map_with_no_panorama_or_no_size_draws_none`

## Arriving

### MAP-005 At a spawn point, the traveller stands on it and faces its direction

- **Given** a spawn point at (32, 32) facing up, **when** the player goes
  to it, **then** the traveller stands at (32, 32), arrives facing up, the
  zone is announced, then the map change.

Tests: `tests/maps/maps_test.gd::test_go_to_shows_the_map_and_puts_the_traveller_at_the_spawn_point`

### MAP-006 At a contact door, the traveller arrives one tile away along its direction, facing it

The tile is the `map` config's `tile_size`.

- **Given** a house door facing down, **when** the player arrives at it,
  **then** the traveller stands one tile below it, facing down.
- **Given** a `tile_size` of 32, **when** the player arrives at that
  door, **then** the traveller stands 32 pixels below it.

Tests: `tests/maps/maps_test.gd::test_arriving_at_a_contact_door_puts_you_one_tile_away_facing_its_direction`,
`tests/maps/maps_test.gd::test_the_tile_size_comes_from_map_config`

### MAP-007 At an exit door, the traveller arrives on it, facing back the way it leads out

- **Given** a doormat that leads out downward, **when** the player
  arrives at it, **then** the traveller stands on it, facing up.

Tests: `tests/maps/maps_test.gd::test_arriving_at_an_exit_puts_you_on_it_facing_back`

### MAP-008 A contact door with no direction is logged and sends the traveller below it

Arriving on the door itself would send the traveller straight back.

- **Given** a contact door with no direction, **when** the player arrives
  at it, **then** the traveller stands one tile below it and a warning
  names the door.

Tests: `tests/maps/maps_test.gd::test_a_contact_door_without_direction_sends_you_down_and_is_logged`

### MAP-009 A warp's offset counts in tiles, and it may set the facing

- **Given** a spawn point at (32, 32), **when** the player warps to it
  with an offset (2, -1) and the facing left, **then** the traveller
  stands at (64, 16), facing left.

Tests: `tests/maps/maps_test.gd::test_warp_adds_its_offset_in_tiles_and_may_force_the_direction`

### MAP-091 The traveller stands on the `level` of the door or spawn point it arrives at

0, the ground, unless set: 1 is a bridge's deck. It is on it before
`traveller_arrived`. Where no deck of that level is, it stands on the
ground and a warning says it.

- **Given** a house on a deck, its door outside at level 1, **when** the
  player leaves the house, **then** it stands on the deck, at level 1,
  drawn over it; going back in, it stands on the house's ground.
- **Given** a spawn point at level 1 with no deck there, **when** the
  player goes to it, **then** it is on the ground and the log says so.
- **Given** the player on a deck, **when** a game starts on a cell of that
  map, **then** it stands on the ground.

Tests: `tests/walking/arrival_level_test.gd::test_a_house_on_a_deck_is_left_onto_the_deck_and_entered_onto_the_ground`,
`tests/walking/arrival_level_test.gd::test_a_spawn_point_and_an_exit_door_give_their_level_known_to_all_who_hear_of_the_arrival`,
`tests/walking/arrival_level_test.gd::test_a_level_with_no_deck_there_is_logged_and_the_ground_taken`,
`tests/walking/arrival_level_test.gd::test_a_game_started_on_a_cell_starts_on_the_ground`

### MAP-092 A transfer keeps the traveller's level where a deck of that level is, unless it gives one

- **Given** the player on a deck, **when** a transfer that gives no level
  takes it to another cell of the deck, **then** it stays on it; to a
  house with no deck, it stands on the ground.
- **Given** a transfer that gives a level, 0 or 1, **when** it takes the
  player to a cell of the deck, **then** it stands under it, or on it.

Why: the reference keeps the player's height through a transfer. Here a
walker on a level with no deck under it could not take a step.

Tests: `tests/walking/arrival_level_test.gd::test_a_transfer_keeps_the_level_on_a_deck_only_unless_it_gives_one`,
`tests/walking/arrival_level_test.gd::test_the_transfer_command_and_a_script_s_transfer_give_their_level`

### MAP-010 An unknown point is logged and the map's first spawn point is used, else its origin

An empty point is the first spawn point too, not logged.

- **Given** a town with a spawn point, **when** the player goes to its
  point `Nope`, **then** a warning names it and the traveller stands on
  the spawn point; on a map with no spawn point, at its origin.
- **Given** the same town, **when** the player goes to its point `""`,
  **then** the traveller stands on the spawn point and nothing is logged.

Tests: `tests/maps/maps_test.gd::test_an_unknown_point_falls_back_to_the_first_spawn_point_then_the_origin`,
`tests/maps/maps_test.gd::test_an_empty_point_is_the_first_spawn_point_not_logged`

## Warps

### MAP-011 A warp frees the old map, sets up the new one, places the traveller, then shows it

The order a game's code sees: `door_used` for a door, `map_built` on the
new map as it is made, before it enters the tree (`id_of()` gives its id
then), `map_leaving` on the old map, `map_loaded` on the new one, the
traveller's arrival, then `map_changed`.

- **Given** the player in the town, **when** they go to the house,
  **then** the house is built out of the tree, its id known, the town is
  left while in the tree, the house loaded in the tree, the traveller
  arrives, the map change is said, and the town is freed.
- **Given** the player in the town, **when** they take the house's door,
  **then** `door_used` is told once, the town still shown and no warp
  under way.

Tests: `tests/maps/maps_test.gd::test_hooks_and_signals_run_in_order_and_the_old_map_is_freed`,
`tests/maps/maps_test.gd::test_door_used_is_told_before_the_door_s_warp`

### MAP-012 A warp within the current map only moves the traveller

- **Given** a door to another point of the same map, **when** it is
  used, **then** the map stays the same instance, is not loaded again,
  and the traveller arrives at the point.

Tests: `tests/maps/maps_test.gd::test_a_warp_within_the_map_only_moves_the_traveller`

### MAP-013 A warp asked for while one runs is refused

- **Given** a warp to the town under way, **when** a warp to the house is
  asked, **then** it answers false and the town is shown.

Tests: `tests/maps/maps_test.gd::test_a_warp_during_a_warp_is_ignored`

### MAP-014 A warp to an unknown map, or to a scene that is no map, changes nothing

- **Given** the player in the town, **when** they go to `nowhere`, then
  to a plain scene, **then** both answer false, each is logged, and the
  town is still shown.

Tests: `tests/maps/maps_test.gd::test_an_unknown_map_or_a_scene_that_is_not_a_map_changes_nothing`

### MAP-015 The zone is announced only when it changes

- **Given** the town and the house of zone `town`, and a cave, **when**
  the player goes town, house, cave, **then** the zone is announced
  twice: into `town`, then from `town` to `cave`.

Tests: `tests/maps/maps_test.gd::test_the_zone_is_announced_only_when_it_changes`

### MAP-016 Maps load with no traveller

- **Given** no traveller, **when** a map is gone to, **then** it is shown
  and the arrival is still said.

Tests: `tests/maps/maps_test.gd::test_without_a_traveller_maps_still_load`

### MAP-017 A reload builds the current map again, the traveller kept where it stands

No arrival nor zone change is said; with no map shown, a reload is
refused.

- **Given** the traveller moved to (80, 80) in the town, **when** the map
  is reloaded, **then** the town is a new instance, loaded once, the
  traveller still at (80, 80) in it, and only the cover and the map change
  are said.
- **Given** the current map away from the origin, after a crossing,
  **when** it is reloaded, **then** it and its neighbours keep their
  places.

Tests: `tests/maps/maps_test.gd::test_reload_gives_a_fresh_map_and_keeps_the_traveller_in_place`,
`tests/maps/maps_test.gd::test_reload_without_a_map_is_refused`,
`tests/maps/linked_maps_test.gd::test_reload_away_from_the_origin_keeps_every_map_in_place`

### MAP-018 Clearing the maps frees them all and the next warp starts afresh

- **Given** a crossing with neighbours loading, **when** the maps are
  cleared, **then** each map is left then freed, the loading stops, the
  traveller is out of the tree; the next warp announces its zone again.

Tests: `tests/maps/linked_maps_test.gd::test_clear_drops_every_map_and_their_loading_and_the_next_warp_starts_afresh`

## Transitions

### MAP-019 A transition is a screen named `transition_<name>`, which a game adds or replaces

It covers for the `map` config's `fade_seconds`; the next map is built
before the cover is said, and shown only after.

- **Given** a game's `transition_test` and `fade_seconds` 0.5, **when** a
  warp uses `test`, **then** the next map is built, the transition covers
  for 0.5 s, the cover is said, then it uncovers and leaves no screen.

Tests: `tests/maps/maps_test.gd::test_the_named_transition_covers_then_uncovers_with_the_configured_length`

### MAP-020 An unknown transition is logged and the warp happens without one

- **Given** no `transition_spiral`, **when** a warp uses `spiral`,
  **then** an error names it and the player is in the new map.

Tests: `tests/maps/maps_test.gd::test_an_unknown_transition_is_logged_and_the_warp_still_happens`

### MAP-021 The fade goes to black over its length, at once with none, and takes every key meanwhile

- **Given** a fade of 0.1 s, **when** it covers, **then** it is partly
  black, then wholly; uncovering, back to clear.
- **Given** a fade of 0 s, **when** it covers, **then** it is black at
  once.

Tests: `tests/maps/fade_transition_test.gd::test_cover_and_uncover_fade_over_time`,
`tests/maps/fade_transition_test.gd::test_with_no_length_the_fade_is_instant`,
`tests/maps/fade_transition_test.gd::test_a_transition_swallows_input`

### MAP-022 The dissolve, with no picture to read, never waits for one

See EVT-055.

### MAP-068 A transfer goes through the transition the `map` config's `transition_value` numbers, then sets it back to 0

While story value `transition_value` is above 0, an event's transfer
(`transfer()`) goes through the transition its number names in the
config's `transitions`, whatever transition it asked for, and sets the
value back to 0. A number with no transition is logged, set back to 0, and
the transfer's own is used. A warp by a door or `warp()` is not one: it
keeps its own and leaves the value. The sweep is told the way the transfer
faces the player, or the way the player faces.

- **Given** `transitions` 1 the circle and 2 the sweep, the value 1,
  **when** an event transfers, **then** it goes through the circle and the
  value is 0; given 2 and the transfer facing left, the sweep facing
  left; given 0, the transfer's own.
- **Given** the value 3, **then** the transfer's own, the value 0 and a
  warning naming 3.
- **Given** the value 1, **when** the player warps by `warp()`, **then**
  its own transition and the value still 1.

Tests: `tests/maps/teleport_transitions_test.gd::test_a_transfer_goes_through_the_transition_the_value_numbers_then_sets_it_back`,
`tests/maps/teleport_transitions_test.gd::test_a_number_no_transition_has_is_logged_and_set_back`,
`tests/maps/teleport_transitions_test.gd::test_a_warp_by_a_door_keeps_its_own_and_the_value`

### MAP-069 Under the `zoom_flag`, a transfer with no transition onto a map not warped out of zooms

While story flag `zoom_flag` is on, an event's transfer asking for no
transition (`none`) onto a map whose `warp_out` is off goes through
`zoom`, before the number of MAP-068, which waits for the next transfer.
A transfer with a transition, or onto a map one warps out of, is as
asked. The flag stays on.

- **Given** the flag on and the value 1, **when** an event transfers with
  none onto a map not warped out of, **then** the zoom, the value still 1;
  with the dissolve, the dissolve; onto a map warped out of, none; again
  with none, the zoom; the flag off, none.

Tests: `tests/maps/teleport_transitions_test.gd::test_the_zoom_flag_zooms_a_transfer_with_none_onto_a_map_not_warped_out_of`

### MAP-070 The circle closes on the middle of the screen, its edge three rings a quarter lighter each, then opens

`transition_circle` closes a circle on the middle of the screen over its
`length` (1 s), black outside it; its edge is three rings, ten pixels
each, three quarters, half and a quarter dark. Closed, the screen stays
black for `held` (0.25 s); then the circle opens over `length`. Wide
open, its radius is the screen's height, or enough to clear the corners
of a wider screen. Its lengths are its own: the `map` config's
`fade_seconds` is not read.

- **Given** the circle on a 320 × 240 screen, **when** it covers, **then**
  its radius goes from 240 to 0, the middle black; uncovering, back to
  240.
- **Given** a radius of 100, **then** 100 pixels from the middle and
  beyond is black, 90 three quarters, 80 half, 70 a quarter, 65 clear.
- **Given** a 480 × 240 screen, **then** wide open, the radius is half
  its diagonal and three rings.

Tests: `tests/maps/teleport_transitions_test.gd::test_the_circle_closes_on_the_middle_then_opens`,
`tests/maps/teleport_transitions_test.gd::test_the_circle_s_edge_is_three_rings_a_quarter_lighter_each`,
`tests/maps/teleport_transitions_test.gd::test_the_circle_wide_open_clears_a_wide_screen_s_corners`

### MAP-071 The sweep brings the dark from the side the player faces, then takes it away the same way

`transition_sweep` covers by moving the dark across the screen against
the way the player faces (`facing`, given as it opens; down if none or
not one of the four ways): the dark starts a screen's width past the side
faced and travels twice the screen's width over `length` (1 s); black for
`held` (0.25 s); then the dark leaves from the side faced, travelling
twice the screen's width again, that side shown first. The edge is nine
steps of ten pixels on the clear side, nine tenths dark down to a tenth.

- **Given** the player facing down, **when** it covers, **then** the
  screen is clear at first, then wholly dark; uncovering, the dark leaves
  the bottom first, then the screen is clear.
- **Given** facing left and the edge at x 100, **then** left of it black,
  then 0.9, 0.9, 0.8 every five pixels, 0.1 by x 190, clear by 195;
  uncovering, the dark is right of it, the steps left.
- **Given** a facing of (2, 0), or none, **then** it faces down.

Tests: `tests/maps/teleport_transitions_test.gd::test_the_sweep_brings_the_dark_from_the_side_faced_then_takes_it_away`,
`tests/maps/teleport_transitions_test.gd::test_the_sweep_s_edge_is_nine_steps_a_tenth_lighter_each_on_the_clear_side`,
`tests/maps/teleport_transitions_test.gd::test_the_sweep_draws_each_step_as_a_band_across_the_screen`,
`tests/maps/teleport_transitions_test.gd::test_the_sweep_faces_down_unless_told_a_way`

### MAP-072 The zoom grows the old map's picture over the new one, then fades it out

`transition_zoom` keeps the picture shown as it covers; uncovering, over
the new map, the picture grows about the middle by half a hundredth each
sixtieth of a second for `length` (1 s), then by a hundredth while losing
9 of 255 of its opacity each sixtieth for `fading` (0.5 s). With no
picture (no renderer), the new map shows at once.

- **Given** the zoom, **then** its picture is zoomed 1 at first, 1.005⁶⁰
  after 1 s, 1.005⁶⁰ × 1.01³⁰ after 1.5 s and after; whole until 1 s,
  1 − 135/255 at 1.25 s, gone at 1.5 s.
- **Given** no picture, **when** it uncovers, **then** nothing shows.

Tests: `tests/maps/teleport_transitions_test.gd::test_the_zoom_grows_the_old_picture_slowly_then_faster_as_it_fades`,
`tests/maps/teleport_transitions_test.gd::test_the_zoom_with_no_picture_shows_the_new_map_at_once`

## Maps kept read

### MAP-023 The maps read last stay read: going back to one reads no file, the map built fresh

The `map` config's `kept_maps` says how many, 12 by default; 0 keeps
none.

- **Given** the town left for the house, **when** the player goes back,
  **then** neither file is read again and the town is a new instance.
- **Given** `kept_maps` 1, **when** the player goes town, house, town,
  **then** only the map read last stays read.

Tests: `tests/maps/maps_test.gd::test_a_map_left_stays_read_and_comes_back_fresh`,
`tests/maps/maps_test.gd::test_kept_maps_is_12_by_default`,
`tests/maps/maps_test.gd::test_kept_maps_says_how_many_maps_stay_read`,
`tests/maps/maps_test.gd::test_no_map_stays_read_with_kept_maps_0`

Why: the reference reads a map's file at each warp, reusing only the
maps its links already show. A map of Studio's sample costs 55 to 90 ms
to read against 10 to 20 to build: the engine keeps the scenes.

### MAP-024 A map can be read ahead in the background, then the maps it links to, not theirs

A warp to it reads no file; one that comes before the read is over
takes it. Nothing is read for an unknown map, nor with `kept_maps` 0.

- **Given** the player in the town, **when** the house is read ahead,
  **then** it is read without being shown or said; the warp to it then
  shows it.
- **Given** the house being read ahead, **when** the player goes to it at
  once, **then** the warp takes the read and nothing is logged.
- **Given** an island linked to a route and a beach, the route linked to
  a field, **when** the island is read ahead, **then** the island, the
  route and the beach are read, the field is not.

Tests: `tests/maps/maps_test.gd::test_prepare_reads_a_map_ahead_without_showing_it`,
`tests/maps/maps_test.gd::test_a_warp_takes_a_map_still_being_read_ahead`,
`tests/maps/linked_maps_test.gd::test_prepare_reads_the_maps_its_target_links_to_but_not_theirs`,
`tests/maps/maps_test.gd::test_prepare_does_nothing_for_an_unknown_map`,
`tests/maps/maps_test.gd::test_prepare_does_nothing_with_kept_maps_0`

### MAP-025 No map read is left in Godot's threads once the maps service goes

- **Given** a map being read ahead, or neighbours loading, **when** the
  maps service is let go, **then** no read is left under way.

Tests: `tests/maps/maps_test.gd::test_a_map_read_ahead_by_a_service_dropped_leaves_no_load_behind`,
`tests/maps/linked_maps_test.gd::test_maps_dropped_during_background_loading_leave_no_load_behind`

## The map config

### MAP-026 An impossible value of the `map` config is reported and reset

A tile size below 1, a negative length or `kept_maps`; layer lists of
different lengths, empty, or with a layer outside 1–32. By default, two
levels: the ground (layers 1 and 4) and a bridge's deck (2 and 5).

- **Given** a `tile_size` 0, a `fade_seconds` −1 and a `kept_maps` −2,
  **when** the config is read, **then** three problems are reported and
  the values are 16, 0 and 0.
- **Given** solid layers `[1, 2]` and edge layers `[4]`, **when** the
  config is read, **then** a problem is reported and both lists keep their
  defaults.

Tests: `tests/maps/map_test.gd::test_map_config_resets_impossible_values`,
`tests/maps/map_test.gd::test_map_config_needs_one_solid_and_one_edge_layer_from_1_to_32_per_level`

## Linked maps

### MAP-027 A map's neighbours are shown against its sides, shifted by their offsets

Only one ring: the neighbours of a neighbour are not shown.

- **Given** a 4×4 hub linked on each side to a map of another size, with
  offsets, **when** the player goes to the hub, **then** the hub is at the
  origin and each neighbour against its side, shifted by its offset.

Tests: `tests/maps/linked_maps_test.gd::test_neighbours_are_placed_against_each_side_with_their_offset`

### MAP-028 Neighbours are full maps: they run as the current map does

- **Given** the hub and its four neighbours, **when** they are shown,
  **then** each processes.

Tests: `tests/maps/linked_maps_test.gd::test_neighbours_run_like_the_current_map`

### MAP-029 The maps' host is y-sorted: between maps, the lower one draws on top

- **Given** the engine started, **when** its map host is looked at,
  **then** it is y-sorted.

Tests: `tests/core/wildgrass_test.gd::test_the_map_host_is_y_sorted_so_the_lower_map_draws_on_top`

### MAP-061 A game's own map host takes the day's tint and the weather with the maps

`maps.host` may be set at any time, inside a `SubViewport` too.

- **Given** the day's tint and the weather drawn, **when** the game sets
  its own host inside a `SubViewport` and the map changes, **then** the
  tint and the weather are under the new host.

Tests: `tests/maps/map_host_test.gd::test_a_host_given_later_takes_the_day_s_tint_and_the_weather_with_the_maps`

Why: the tint and the weather stayed in the first host they were made
in: a host given after the first frame showed the maps without them.

### MAP-030 A position is in the map shown there, edges included; a map with no size covers everything

- **Given** the hub, **when** the map at (63.9, 63.9), (64, 0) and
  (15.9, −0.1) is asked, **then** the hub, its east neighbour, and none.
- **Given** a room with no size, **when** the map at (−5000, 9000) is
  asked, **then** the room; with no map shown, none.

Tests: `tests/maps/linked_maps_test.gd::test_map_at_finds_the_map_under_a_position_edges_included`,
`tests/maps/linked_maps_test.gd::test_a_map_without_size_covers_everything_and_nothing_without_a_map`

### MAP-031 Walking across a seam makes the neighbour current, with no transition nor arrival

The traveller keeps its place on screen; no map moves.

- **Given** the player on a route linked south to an island, **when**
  they end a step inside the island, **then** the island is current, the
  traveller in its entities at the same place, the zone change and the
  map change are said, and nothing arrives.

Tests: `tests/maps/linked_maps_test.gd::test_crossing_makes_the_neighbour_current_with_no_warp`,
`tests/maps/linked_maps_test.gd::test_is_crossing_tells_a_crossing_from_a_warp`

### MAP-032 A camera on the traveller shows the right view right after a crossing

- **Given** a camera under the traveller, **when** it crosses into the
  island, **then** the camera is centred on it at once.

Tests: `tests/maps/linked_maps_test.gd::test_a_camera_on_the_traveller_shows_the_right_view_right_after_crossing`,
`tests/maps/linked_maps_test.gd::test_the_traveller_leaves_and_reenters_the_tree_when_crossing`

### MAP-033 After a crossing, the maps shown that stay neighbours are kept, the others freed, the missing ones loaded in the background

- **Given** the route with the island and a field as neighbours, **when**
  the player crosses into the island, **then** the route stays, the field
  is left and freed, and the beach loads in the background, then is shown
  against the island.
- **Given** a crossing done, **when** the player crosses back, **then**
  the route on screen is current again.

Tests: `tests/maps/linked_maps_test.gd::test_crossing_keeps_shared_neighbours_frees_the_others_and_loads_the_missing_in_the_background`,
`tests/maps/linked_maps_test.gd::test_crossing_back_and_forth_reuses_the_maps_on_screen`

### MAP-034 Nothing crosses inside the map, off every map, with no traveller, or during a warp

- **Given** the player on the route, **when** a crossing is asked inside
  the route, off every map, during a warp, and with no traveller,
  **then** none happens and the route stays current.

Tests: `tests/maps/linked_maps_test.gd::test_cross_does_nothing_inside_the_map_off_every_map_without_traveller_or_during_a_warp`

### MAP-035 A warp to a neighbour shows it fresh at the origin, with fresh neighbours

- **Given** the island shown as the route's neighbour, **when** the
  player warps to the island, **then** every map shown is left, the island
  is a new instance at the origin, and it, the route and the beach are
  loaded.

Tests: `tests/maps/linked_maps_test.gd::test_a_warp_shows_the_target_at_the_origin_with_fresh_neighbours_and_runs_their_hooks`

### MAP-036 A warp, or the maps' host gone, ends the neighbours' loading quietly

- **Given** neighbours loading after a crossing, **when** the player warps
  elsewhere, **then** the loading ends, unsaid, and the beach is never
  shown.
- **Given** neighbours loading, **when** the host is freed, or leaves the
  game before they are read, **then** the loading ends, unsaid, and no
  read is left under way.

Tests: `tests/maps/linked_maps_test.gd::test_a_warp_during_background_loading_drops_it`,
`tests/maps/linked_maps_test.gd::test_a_host_freed_once_its_neighbours_are_read_ends_the_loading_quietly`,
`tests/maps/linked_maps_test.gd::test_a_host_that_leaves_before_its_neighbours_are_read_ends_the_loading_at_once`

## Links in error

### MAP-037 A map with links but no size is shown alone

- **Given** a town linked north with no size, **when** it is shown,
  **then** it has no neighbour and an error says so.

Tests: `tests/maps/linked_maps_test.gd::test_links_without_a_size_show_the_map_alone`

### MAP-038 An empty link, a map linked to itself, or a map linked twice is logged; its first link is kept

- **Given** a town with an empty link, a link to itself and two links to
  `north`, **when** it is shown, **then** only the first `north` is, and
  each fault is logged.

Tests: `tests/maps/linked_maps_test.gd::test_empty_self_and_repeated_links_are_ignored`

### MAP-039 A neighbour unknown or with no size leaves its side closed

- **Given** a town linked to `nowhere` and to a map with no size,
  **when** it is shown, **then** neither is shown and both are logged.
- **Given** an unknown map met while loading after a crossing, **when**
  the loading runs, **then** it is logged and the loading still ends.

Tests: `tests/maps/linked_maps_test.gd::test_an_unknown_or_sizeless_neighbour_leaves_its_side_closed`,
`tests/maps/linked_maps_test.gd::test_an_unknown_map_found_while_crossing_is_logged_and_loading_still_ends`

### MAP-040 A link not given back, or with another offset, is shown with a warning

Each map declares its own links: the link back is never guessed.

- **Given** a town linked to a map that does not link back, and to one
  whose offset disagrees, **when** it is shown, **then** both are shown
  and each gets a warning.

Tests: `tests/maps/linked_maps_test.gd::test_a_link_that_does_not_come_back_or_disagrees_is_shown_with_a_warning`

### MAP-041 Overlapping neighbours are shown with a warning; the first one owns the overlap

- **Given** a wide neighbour north and a tall one east that overlap,
  **when** the town is shown, **then** a warning names them and a position
  in both is the wide one's.

Tests: `tests/maps/linked_maps_test.gd::test_overlapping_neighbours_are_shown_with_a_warning_and_the_first_wins`

### MAP-067 A map set up while the `links_off_flag` is on shows none of its links, the camera within it

The `map` config's `links_off_flag`, a story flag, read as the player
arrives on a map, crosses into one, or a game is loaded: on, the map shows
none of the maps it links to, none is walked into, and the camera stays
within the map as on a map outside without links. Turned on or off on a map, it
changes nothing until the next arrival or crossing; a warp within the map
is no arrival. Empty: links always shown.

- **Given** the flag on, **when** the player arrives on a map linked to
  another, **then** no neighbour shows, none answers for a cell past its
  side, and the camera stays within the map; off again, the next arrival
  on a linked map shows its neighbour, the camera free.
- **Given** a neighbour shown, **when** the flag is turned on, **then** it
  stays; **when** the player crosses into it, **then** the new map shows
  none, the camera within it.
- **Given** a game saved with the flag on, **when** it is loaded where the
  flag is off, **then** its map shows none; saved off and loaded while
  on, its map shows its neighbour.
- **Given** no flag named, **then** links always show.

Why: Studio's switch 6 turns the links off as a map is set up, for a
scene where the player must not see or reach the next map; the reference
then holds its camera within the map.

Tests: `tests/maps/links_off_test.gd::test_a_map_set_up_while_the_flag_is_on_shows_no_link_and_holds_the_camera`,
`tests/maps/links_off_test.gd::test_the_flag_turned_on_on_a_map_hides_its_links_from_the_next_crossing`,
`tests/maps/links_off_test.gd::test_a_game_loaded_shows_its_map_as_the_flag_it_was_saved_with_says`,
`tests/maps/links_off_test.gd::test_with_no_flag_named_the_links_always_show`

### MAP-073 Linked maps may share cells along their side; the traveller crosses two cells from a north or west edge, one from a south or east edge

The `map` config's `link_overlap` (0 by default) is how many cells two
linked maps share along their side, drawn by both: a neighbour stands that
many cells into the map it links to. With some shared, crossing goes by
the map's own cells, not by where the maps meet: the traveller stays on
the current map until it stands two cells from its north or west edge, or
one cell from its south or east edge, inside a neighbour; then that
neighbour is the current map. Arrived, it stands inside the cells it stays
on, so it does not cross back at once. A negative overlap is refused, 0
used.

- **Given** a 6 by 6 town with 6 by 6 maps north and east, sharing 3
  cells, **when** the town is shown, **then** the north one stands at
  (0, -48), the east one at (48, 0).
- **Given** the traveller on the town's row 2, **when** it lands there,
  **then** it stays; on row 1, it crosses north, standing on the north's row 4, where it stays; on
  that map's row 5, it crosses back.
- **Given** the traveller on the town's column 4, **when** it lands
  there, **then** it stays; on
  column 5, it crosses east, standing on its column 2, where it stays; on
  its column 1, it crosses back.
- **Given** no cells shared, **when** the town is shown, **then** maps
  stand side by side, crossed at their edge.
- **Given** an overlap of -1, **when** the config is read, **then** it is
  refused and 0 used.
- **Given** an event of the north starting on its row 3, shared with the
  town, and one on its row 2, **when** the town is shown, **then** the
  first has no page (not seen, not met), the second has; **when** the
  traveller crosses north, **then** both have, and the town's event
  starting on a shared row has none.
- **Given** the event of row 2, **when** it walks onto the shared rows,
  **then** it stays.

Why: as Studio's old map links setting (display config), where linked
maps repeat three cells of each other; the reference crosses there at
those distances.

Tests: `tests/maps/map_overlap_test.gd::test_maps_sharing_three_cells_stand_three_cells_into_each_other`,
`tests/maps/map_overlap_test.gd::test_with_shared_cells_one_crosses_two_cells_from_a_north_edge_one_from_a_south_edge`,
`tests/maps/map_overlap_test.gd::test_with_shared_cells_one_crosses_one_cell_from_an_east_edge_two_from_a_west_edge`,
`tests/maps/map_overlap_test.gd::test_with_no_shared_cells_maps_stand_side_by_side_crossed_at_their_edge`,
`tests/maps/map_overlap_test.gd::test_a_negative_overlap_is_refused_none_shared`,
`tests/events/shared_cells_test.gd::test_a_neighbour_s_events_starting_on_shared_cells_come_once_its_map_is_the_current_one`,
`tests/events/shared_cells_test.gd::test_a_neighbour_s_event_walking_onto_shared_cells_stays`,
`tests/events/shared_cells_test.gd::test_with_no_shared_cells_every_neighbour_s_event_is_there`

## Tiles: what blocks

### MAP-042 Cells are world cells of the configured tile size

Linked maps share them; each question goes to the map shown there.

- **Given** 16-pixel tiles, **when** the cells of (15.9, 16) and
  (−0.1, −16.1) are asked, **then** (0, 1) and (−1, −2).

Tests: `tests/tiles/tiles_test.gd::test_cells_are_world_cells_of_the_configured_size`

### MAP-043 A tile's collision polygon blocks its cell; outside every map is solid

- **Given** a wall at (1, 1) and ground at (2, 1), **when** they are
  asked, **then** the wall's cell is solid, the ground's is not, and a
  cell outside every map is.

Tests: `tests/tiles/tiles_test.gd::test_a_solid_polygon_blocks_its_cell_and_outside_every_map_is_solid`

### MAP-044 A tile blocks exactly where Godot's physics would, however big, flipped or turned

- **Given** a tree tile of several cells, **when** the cells around it
  are asked, **then** exactly those its polygon covers are solid.
- **Given** a half-blocking tile in every flip and turn, **when** each
  quarter of it is asked, **then** the answer is Godot's physics' answer.

Tests: `tests/tiles/tiles_test.gd::test_a_tile_of_several_cells_blocks_the_cells_its_polygon_covers`,
`tests/tiles/tiles_test.gd::test_flipped_and_turned_tiles_block_exactly_where_godot_physics_does`

Why: the engine reads the polygons from the TileSet, not the physics
server, so the answer is right as soon as a map is built, neighbours
loading in the background included.

### MAP-045 Every tile layer blocks, whatever its z-index, unless disabled or its collisions off

- **Given** walls on a layer at z-index 7, a disabled layer and one with
  collisions off, **when** their cells are asked, **then** only the first
  is solid.

Tests: `tests/tiles/tiles_test.gd::test_every_enabled_colliding_layer_blocks_whatever_its_z_index`

### MAP-046 An edge stands between two cells, seen from either side, and blocks neither cell

- **Given** a tile with an edge along its top, **when** it is asked,
  **then** there is an edge above it and below the cell above, none on its
  other sides, and the cell is not solid.

Tests: `tests/tiles/tiles_test.gd::test_an_edge_stands_between_two_cells_seen_from_either_side`

### MAP-047 A step needs a cell in a map, not solid, with no edge on the way

A cell is asked on the ground, level 0, unless a level is given; the
answers follow the maps shown, the current one and its neighbours.

- **Given** a wall and an edge, **when** steps are asked into the wall,
  across the edge, off the map, and onto free ground, **then** only the
  last is allowed.
- **Given** a cell solid off every map, **when** a map open there is
  shown, then a neighbour, **then** the cell and the neighbour's are
  free.
- **Given** a deck over water, **when** its cell is asked with no level,
  **then** the answer is the ground's, not the deck's.

Tests: `tests/tiles/tiles_test.gd::test_can_step_needs_a_map_no_solid_and_no_edge`,
`tests/tiles/tiles_test.gd::test_the_cells_answers_follow_the_maps_shown`,
`tests/tiles/tiles_test.gd::test_a_cell_is_asked_on_the_ground_unless_a_level_is_given`

### MAP-048 A game has the last word on each step

The hook `can_step` gets the answer, the cell, the direction, the level
and the walker.

- **Given** a game's hook that turns the answer around, **when** a step
  into water is asked, **then** it is allowed, and the hook was given the
  walker.

Tests: `tests/tiles/tiles_test.gd::test_the_can_step_hook_has_the_last_word`

### MAP-049 A direction other than up, down, left or right, or an unknown level, is logged and refused

- **Given** a diagonal direction, no direction, level 2 and level −1,
  **when** each is asked, **then** each is refused (solid, no step) and
  logged.

Tests: `tests/tiles/tiles_test.gd::test_bad_directions_and_unknown_levels_are_logged_and_refused`

### MAP-050 A neighbour answers for its own cells; a side with no map is a wall

- **Given** a map with a neighbour east, **when** cells across the seam
  and off every map are asked, **then** the neighbour's wall blocks, the
  seam is crossed, and no step leaves the maps.

Tests: `tests/tiles/tiles_test.gd::test_a_neighbour_answers_for_its_own_cells_and_a_missing_one_is_a_wall`

### MAP-051 A layer of bigger tiles is read in its own grid

- **Given** a layer of 32-pixel tiles over 16-pixel cells, **when** the
  cells under one of its walls are asked, **then** each is solid, and its
  data reaches each.

Tests: `tests/tiles/tiles_test.gd::test_a_layer_with_bigger_tiles_is_read_in_its_own_grid`

### MAP-052 A cell changed is seen at the next frame, or at once when the game says so

- **Given** a wall erased and another drawn, **when** the next frame
  comes, **then** the cells answer as drawn; a tile whose polygons are
  removed no longer blocks.
- **Given** a counter turned into a wall in code, **when** the game says
  the layers changed, **then** the wall is seen in the same frame.

Tests: `tests/tiles/tiles_test.gd::test_a_cell_changed_on_a_layer_is_seen_once_the_layer_says_so`,
`tests/dialogue/interaction_test.gd::test_a_counter_reaches_the_cell_beyond_and_a_wall_does_not`

## Tiles: levels and bridges

### MAP-053 A bridge is walked up its ramp, over its deck, and down again

- **Given** a deck with a ramp at each end, **when** the player walks
  over it either way, **then** they are on level 1 from the first ramp to
  the last, and back on the ground after.

Tests: `tests/tiles/tiles_test.gd::test_a_bridge_is_crossed_up_the_ramp_over_the_deck_and_down_again`

### MAP-054 On a deck, its railings block and there is no walking on air

- **Given** the player on the deck, **when** they step off its side, or
  anywhere a cell has no deck, **then** it is refused.

Tests: `tests/tiles/tiles_test.gd::test_on_the_deck_the_railings_block_and_there_is_no_walking_on_air`

### MAP-055 Under a bridge, only the ground counts

- **Given** water under the deck and a path crossing under it, **when**
  the player walks on the ground, **then** the water blocks and the path
  goes under the deck.

Tests: `tests/tiles/tiles_test.gd::test_under_the_bridge_only_the_ground_counts`

### MAP-056 A ramp is entered from any open side and left the same way

Its railings keep out who comes from a railed side.

- **Given** an open ramp, **when** the player steps on it from the side
  and back off, **then** they go up to level 1 and down to the ground.
- **Given** a railed ramp, **when** the player comes from its side,
  **then** it is refused; from its end, they go up.

Tests: `tests/tiles/tiles_test.gd::test_a_ramp_entered_from_the_side_can_be_left_the_same_way`,
`tests/tiles/tiles_test.gd::test_the_railings_of_a_ramp_keep_out_who_comes_from_its_side`

## Tiles: data

### MAP-057 A cell's tile data is the first tile's from the top that sets it

A value other than the layer's default sets it, an empty text included
as unset; so does a tile naming that data in its `decides`, even at the
default; a tile that `covers` hides the data below; with no TileSet
holding that data, it is null.

- **Given** a flower over sand, **when** the cell's `sand` is asked,
  **then** it is true.
- **Given** a jetty that covers, over water, **when** the cell's `water`
  is asked, **then** it is false.
- **Given** a tile leaving `particles` empty over a marsh's, **when** the
  cell's `particles` is asked, **then** it is the marsh's.
- **Given** planks deciding `step_particle` and `landing_particle` over
  waves, **when** asked, **then** both are empty, and `water` is the
  waves'.

Tests: `tests/tiles/tiles_test.gd::test_data_comes_from_the_first_tile_from_the_top_that_sets_it`,
`tests/tiles/tiles_test.gd::test_a_tile_above_leaving_a_text_unset_lets_the_one_below_answer`,
`tests/tiles/tiles_test.gd::test_a_tile_deciding_a_data_unset_hides_the_ones_below_for_it_only`

### MAP-058 The top is the highest effective z-index, then the last in the tree

- **Given** a jetty under a node of z-index 3 and sand on a layer of
  z-index 2, **when** the cell's `sand` is asked, **then** it is false:
  the jetty is on top.

Tests: `tests/tiles/tiles_test.gd::test_the_top_is_the_highest_effective_z_index_then_the_last_in_the_tree`

### MAP-062 A game sets a cell's tile on a layer, read again at once; a cell's layers are its map's

`set_tile()` puts a tile on a cell of a layer, its source, atlas coords
and alternative as `tile_of()` reads them, or empties the cell; what the
cell blocks and its data are read again at once. `turn_tile()` turns a
tile the same way. `layers_at()` gives the layers of the cell's map, top
first, as `data()` reads them; none off the maps. Not kept: the map shown
again has its tiles back (`keep_tile()` keeps one, MAP-064; the Set Tile
command, MAP-065).

- **Given** a cell of ground, **when** a wall is set on it, **then** it is
  solid at once; emptied, it is not, and its tile reads none.
- **Given** a flower over ground, **when** sand is set on the flower's
  layer, flipped, **then** that layer reads the flipped sand and the cell's
  `sand` is true; the ground below is left.
- **Given** a neighbour map, **when** a cell of it is asked, **then** its
  own layers; a cell off the maps, none.

Tests: `tests/tiles/tiles_test.gd::test_a_tile_set_on_a_cell_is_read_at_once_and_none_empties_it`,
`tests/tiles/tiles_test.gd::test_the_layers_at_a_cell_are_its_own_map_s_none_off_the_maps`

### MAP-064 A tile kept is shown each time its map is built again, and saved

`keep_tile()` sets a tile as `set_tile()` on the layer named so of the map
on the cell, and keeps it by map id, layer name and the layer's own cell:
each time that map is built (a warp, a neighbour, a load), its layer shows
it. The save keeps them, restored before the map. A change whose layer the
map no longer has is logged and dropped. Off the maps, or with no such
layer, nothing is kept.

- **Given** a wall kept on the town's `Ground` at (3, 2) and one only set
  at (4, 2), **when** the player goes to the field and back, **then**
  (3, 2) shows the wall, (4, 2) ground.
- **Given** a game saved with a wall kept, then a second wall kept,
  **when** it is loaded, even from another map, **then** the town shows
  the first wall only.
- **Given** the tiles' save part restored, **when** the town is built,
  **then** the wall shows; a change on a layer `Roof` the field has not is
  logged as the field is built and dropped.

Tests: `tests/tiles/kept_tiles_test.gd::test_a_tile_kept_shows_again_when_the_map_is_built_again`,
`tests/tiles/kept_tiles_test.gd::test_the_save_keeps_them_a_layer_gone_logged_and_dropped`,
`tests/tiles/kept_tiles_test.gd::test_a_game_saved_and_loaded_shows_the_tiles_kept_even_onto_the_map_shown`

Why: the main games keep some tile changes (a tree cut for good, a boulder
broken); the reference keeps none. A game chooses which: the Sample's ash
grass comes back, as the reference's and Emerald's (design 42).

### MAP-065 The Set Tile command puts a tile on a layer of the event's map, kept or not

`WgEventSetTile`: `cell` counted from the event's map's origin (the
player's map for a common event), `layer` the layer's node name, `tile`
its source, atlas coords and alternative (a source below 0 empties it);
`kept` (on) as `keep_tile()` (MAP-064), off as `set_tile()`. A layer the
map has not is logged.

- **Given** the command on (5, 5) of `Ground`, kept, **when** it runs,
  **then** the wall shows there and is kept; not kept on (6, 5), it shows
  and is not kept.
- **Given** a layer `Roof` the map has not, **then** "set tile: no layer
  Roof on the map" is logged, kept or not.

Tests: `tests/tiles/kept_tiles_test.gd::test_the_set_tile_command_counts_from_the_map_and_keeps_or_not`

### MAP-059 The `fly_flag` is on where one flies out of the map shown, the `dig_flag` where one digs out

Feature 36. As the player arrives on a map, by a warp or walking into a
linked one, the maps set the `map` config's `fly_flag` while it is outside
and lets one warp out (`WgMap.warp_out`), its `dig_flag` while it is
inside and lets one; both off where no one warps out. A script may set
them, until the next arrival. Set before `traveller_arrived`: the ride's
`bike_condition` reads them then. No name, no flag.

- **Given** the player outside, **then** the fly flag is on and the dig
  flag off; inside, the other way; on a map no one warps out of, both off;
  a script setting one is undone at the next arrival.
- **Given** the player walking into a linked map inside, **then** the dig
  flag is on.
- **Given** a `bike_condition` of both flags and the player on the bike,
  **when** it warps inside, **then** it stays on; onto a map no one warps
  out of, it gets off.
- **Given** no flag named, **then** the story is left alone.

Tests: `tests/maps/warp_out_test.gd::test_the_fly_flag_is_outside_the_dig_flag_inside_both_off_where_no_one_warps_out`,
`tests/maps/warp_out_test.gd::test_walking_into_a_linked_map_sets_them_too`,
`tests/maps/warp_out_test.gd::test_the_bike_is_ridden_where_one_flies_or_digs_out_and_left_elsewhere`,
`tests/maps/warp_out_test.gd::test_with_no_flags_or_values_named_the_story_is_left_alone`

### MAP-060 A warp from outside inside keeps the way back in the `way_back_values`

As the reference's, a warp from a map the fly flag holds on onto one the
dig flag holds on keeps, in the `map` config's three `way_back_values`,
the number of the map left (its `numbers`) and the player's cell on it,
counted from its origin: a transfer by those values, an Escape Rope's,
takes it back there. A warp from inside, or onto a map no one warps out
of, keeps them as they are. A map left with no number keeps none and
says so. Other than three values is logged and none kept.

- **Given** the player on cell (3, 3) of map 19, outside, shown off the
  origin, **when** it warps inside, **then** the values are 19, 3 and 3;
  further warps inside keep them; a transfer by them brings it back to
  that cell of map 19.
- **Given** a warp from inside to inside, from outside onto a map no one
  warps out of, or from a map inside onto one, **then** none is kept.
- **Given** an outside map with no number, **then** none is kept and
  "map 'field' has no number" is logged.
- **Given** two values, **then** "way_back_values needs three story
  values" and none.

Tests: `tests/maps/warp_out_test.gd::test_a_warp_from_outside_inside_keeps_the_way_back_a_transfer_takes`,
`tests/maps/warp_out_test.gd::test_no_way_back_from_inside_nor_onto_a_map_no_one_warps_out_of`,
`tests/maps/warp_out_test.gd::test_an_outside_map_with_no_number_leaves_no_way_back_and_says_so`,
`tests/maps/warp_out_test.gd::test_with_no_flags_or_values_named_the_story_is_left_alone`,
`tests/maps/warp_out_test.gd::test_way_back_values_need_three`
### MAP-063 Fly flies by the `fly_event` when one is set, its values the map's number and the cell

The `map` config's `fly_event` (0: none) is the common event that takes
the flight, as the reference's: its three `fly_values` hold the fly
point's map number (`numbers`; 0 if it has none), x and y, then it starts.
With none, the field move bar shows and the player is taken to the fly
point facing down (PTY-072).

- **Given** `fly_event` 15, values `fly_map`, `fly_x`, `fly_y`, the town
  numbered 4, **when** Fly goes to the town's point (2, 3), **then** the
  values are 4, 2, 3 and common event 15 is wanted.

Tests: `tests/maps/fly_test.gd::test_fly_cancelled_stays_and_a_fly_event_takes_the_flight_with_its_values`


## Overlays

### MAP-080 An overlay starts from a preset of the `overlays` config, one at a time, a fresh copy each start

`Wildgrass.overlays.start(preset)` shows a copy of the preset in place of
the overlay before and gives it; `stop()` takes it off. The config has the
reference's seven presets, `static_image`, `scroll`, `water`, `fog`,
`nausea`, `ripple` and `godrays`, with the reference's settings: its
pictures under `graphics/fogs/`, its clear middle 1.5, its colours, its
blends (`multiply` for the water, `screen` for the rays). Purely visual:
the weather keeps its own effects.

- **Given** the `fog` preset, **when** it starts, **then** it shows, its
  colour (204, 204, 204), its clear middle 1.5, its drift (16, 12), its
  noise read from `fogs/noise_texture.png`; the water starts with
  `MULTIPLY` and its gradient, the ripple at the player, the rays with
  `SCREEN`.
- **Given** an overlay changed, **when** the same preset starts again,
  **then** it is a new copy with the preset's settings.
- **Given** an overlay, **when** it stops, **then** none shows.

Tests: `tests/overlays/overlays_test.gd::test_a_preset_starts_as_the_config_gives_it`,
`tests/overlays/overlays_test.gd::test_each_start_is_a_fresh_copy_of_its_preset`,
`tests/overlays/overlays_test.gd::test_the_reference_has_seven_presets`,
`tests/overlays/overlays_test.gd::test_stop_takes_the_overlay_off`

### MAP-081 An unknown preset starts nothing and is said in the log

**Why:** the reference raises an error and stops the script; a game goes
on without its effect.

- **Given** an overlay showing, **when** a preset the config lacks starts,
  **then** it gives null, the overlay stays, and "no overlay preset" is
  logged.

Tests: `tests/overlays/overlays_test.gd::test_an_unknown_preset_starts_nothing_and_is_reported`

### MAP-082 The overlay's clock goes half a unit a second, from 0 to 100, and waits while the map stands still

As the reference's. A start sets it back to 0, with the drift. A paused
overlay holds its clock and its drift; the whole service holds while the
map stands still (a battle, a screen of its own).

- **Given** the fog, **when** 2 seconds pass, **then** the clock is 1 and
  the drift (32, 24); after 199 more, it is 0.5.
- **Given** the fog paused, or the map still, **when** time passes,
  **then** the clock and the drift stay.

Tests: `tests/overlays/overlays_test.gd::test_the_clock_goes_half_a_unit_a_second_and_wraps_at_100`,
`tests/overlays/overlays_test.gd::test_a_paused_overlay_and_a_still_map_hold_the_clock`,
`tests/overlays/overlays_test.gd::test_a_new_start_sets_the_clock_back_to_0`

### MAP-083 A game adds its own presets; a wrong one is left out and said

A preset gives its `shader` (an engine shader's name or a `res://`
path), then any of `WgOverlay`'s settings: pictures under the graphics
folder, `blend` by its name, `color` as 0 to 255 numbers, `drift`,
`point` and `tone` as lists. A preset without a shader is left out, an
unknown key or blend is said; a value of the wrong kind is said and left
as it was. A missing picture is reported once and draws nothing.

- **Given** a preset `haze` with its settings, **when** it starts,
  **then** each holds as given.
- **Given** a colour of two numbers, a drift of text, **then** both are
  said and keep their defaults.
- **Given** presets without a shader, with an unknown shader, with an
  unknown key and blend, **then** the first two are left out and four
  problems said.
- **Given** a preset whose picture is missing, **when** it starts twice,
  **then** its picture is null and the path is reported once.

Tests: `tests/overlays/overlays_test.gd::test_a_game_adds_a_preset_with_its_own_shader`,
`tests/overlays/overlays_test.gd::test_a_wrong_setting_of_a_preset_is_reported_and_left_as_it_was`,
`tests/overlays/overlays_test.gd::test_the_config_leaves_out_a_preset_without_a_shader_and_names_odd_keys`,
`tests/overlays/overlays_test.gd::test_a_missing_picture_is_reported_once_and_draws_nothing`

### MAP-084 The map's fog is each map's own as the player arrives; an event's lasts until the next map

As the reference's RPG Maker fog: a picture over the map, moving with it
(`WgMap.fog`). The service shows a copy of it as the player arrives on a
map (a warp, a reload, a crossing); `set_map_fog()` changes it for the
map shown.

- **Given** a map with a fog, **when** the player arrives, **then** a copy
  of it shows; changing it leaves the map's.
- **Given** a fog set by an event, **when** the player arrives on a map
  without one, **then** none shows.

Tests: `tests/overlays/overlays_test.gd::test_the_map_shows_its_own_fog_as_the_player_arrives`,
`tests/overlays/overlays_test.gd::test_a_fog_set_by_an_event_lasts_until_the_next_map`

### MAP-085 A fog put aside shows on a map outside that has none of its own

`keep_map_fog()` copies the fog showing (none: none); arriving on a map
outside with no fog, the player sees a copy of it, until
`forget_map_fog()`. A map inside, or with its own fog, shows its own.

- **Given** a fog put aside, then changed, **when** the player arrives
  inside, then outside, then on a map outside with its own fog, **then**
  none, the fog as it was put aside, the map's own; forgotten, none.

Tests: `tests/overlays/overlays_test.gd::test_a_fog_put_aside_shows_on_a_map_outside_without_its_own`,
`tests/overlays/overlays_test.gd::test_keeping_no_fog_puts_none_aside`

### MAP-086 The map's fog fades and tones in RPG Maker's steps, and drifts

`fade_map_fog(opacity, seconds)` and `tone_map_fog(tone, seconds)`: each
tick (60 a second) takes a share of the way left, as RPG Maker's; at once
for 0 seconds; waiting while the map stands still. The fog's picture
drifts by its own `drift`.

- **Given** a fog of opacity 0.5, **when** it fades to 1 and tones to
  (30, 0, -30, 60) over 3 ticks, **then** after one tick it is a third of
  the way, after three there.
- **Given** a still map, **then** a fade waits.

Tests: `tests/overlays/overlays_test.gd::test_the_fog_fades_and_tones_in_rpg_makers_steps`,
`tests/overlays/overlays_test.gd::test_a_fade_of_no_time_is_at_once_and_a_still_map_waits`,
`tests/overlays/overlays_test.gd::test_the_fog_drifts_by_its_own_drift`

### MAP-087 The fog, then the overlay, are drawn over the map, under the screen's tone, in the map's photo

Each a full-screen rectangle after a copy of the screen, its shader
reading the screen under it: the fog first, then the overlay over the map
and the fog, on canvas layer 5, under the tone (10); in `wg_in_picture`.
Nothing shows without a map. The view gives each shader the clock, the
drift brought within one repeat of the picture, and a ripple's point in
screen fractions.

- **Given** no map, **when** the view draws, **then** neither shows;
  **given** a fog and an overlay, **when** it draws, **then** both show in
  that order, each after a copy of the screen, the overlay's material
  with its shader and settings.
- **Given** a fog of an 8 × 4 picture at zoom 2 drifted (-6, 6), the
  overlay's clock at 1.5, **when** the view draws, **then** the fog's
  shader is given (10, 6), its picture repeating every 16 × 8, and a clock
  of 0; the overlay's, 1.5.
- **Given** a ripple on cell (1, 2), **when** the view draws, **then** its
  point is the middle of that cell; at the player, the player's.

Tests: `tests/overlays/overlays_test.gd::test_the_view_draws_the_fog_then_the_overlay_under_the_tone`,
`tests/overlays/overlays_test.gd::test_the_view_hands_the_clock_and_a_wrapped_drift`,
`tests/overlays/overlays_test.gd::test_a_ripple_starts_on_its_cell_or_the_player`

Why: the reference's order: the overlay is blended over the map, then
the colour and tone are laid on top.
### MAP-088 An animation on a character draws its cells over every character, on its picture or at the screen's point

`Wildgrass.overlays.animate(walker, animation)`: the cells of a
`WgBattleAnimation`, 16 at most, drawn as in battle (their region, zoom,
angle, mirror, opacity, blend, the sheet's hue) by the battle's own
drawing; on the middle of the character's picture, an eighth of its
height up or down by the animation's anchor, or, for the screen's cells,
at the screen's middle 104 pixels over its bottom, as the reference's.
A battle's Pokémon picture cell draws nothing on the map.

- **Given** an animation whose cell stands at (4, -2) from its target,
  **when** it plays on the player, **then** its cell is drawn 4 right and
  2 up of the middle of the player's picture, over every character.
- **Given** the top anchor and a picture 32 high, **when** a cell is
  placed, **then** it stands 4 over the picture's middle; with the
  bottom anchor, 4 under; a screen's cell at (162, 136) on a screen of
  320 × 240 for an offset of (2, 0).

Tests: `tests/overlays/character_animation_test.gd::test_the_command_plays_on_the_character_over_its_picture_and_the_list_goes_on`,
`tests/overlays/character_animation_test.gd::test_its_cells_stand_on_the_picture_by_its_anchor_or_at_the_screen_s_point`,
`tests/overlays/character_animation_test.gd::test_a_frame_with_fewer_cells_hides_the_others_a_battle_picture_cell_draws_none`

### MAP-089 An animation on a character plays once on the overlays' clock, a new one in its place; a load stops them

It waits while the map stands still, ends after its frames and is
freed; another on the same character replaces it; a load or a new game
stops every one (none is saved).

- **Given** an animation of 3 frames at 20 a second, **when** the map
  stands still, **then** it waits; then after 3 frames it ends.
- **Given** an animation playing, **when** another plays on the same
  character, **then** only the new one plays; after a load, none.

Tests: `tests/overlays/character_animation_test.gd::test_it_ends_after_its_frames_and_is_freed_a_still_map_holding_it`,
`tests/overlays/character_animation_test.gd::test_a_new_animation_replaces_the_one_playing_and_a_load_stops_them`

### MAP-090 An animation's timings sound, flash the screen, flash or hide the character

At its frame, a timing plays its sound, flashes the screen (the screen's
flash), flashes the character's picture in its colour fading over its
seconds, or hides the picture that long; the picture then comes back as
it was, its own material too.

- **Given** a sound at frame 0 and a red screen flash at frame 1,
  **when** the animation plays, **then** the sound is heard at once and
  the screen flashes red a frame later.
- **Given** a white flash of 0.4 seconds, **when** 0.1 has passed,
  **then** the picture's tint is at three quarters; after 0.4 its own
  material is back. A hiding hides the picture until it ends, or until a
  load.

Tests: `tests/overlays/character_animation_test.gd::test_its_timings_sound_and_flash_the_screen`,
`tests/overlays/character_animation_test.gd::test_the_character_flashes_or_hides_and_comes_back_as_it_was`

