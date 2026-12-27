# Moving

This page states what the engine does for whoever moves on the maps today:
the walkers, the player, the characters, the followers and the life under
their feet, the places they are in and the world maps, and why where it differs from the reference. How to use them:
the wiki's [Make the player walk](../wiki/Make-the-player-walk.md),
[Make an NPC move](../wiki/Make-an-NPC-move.md),
[Add a follower](../wiki/Add-a-follower.md) and
[Add life to a map](../wiki/Add-life-to-a-map.md). A trainer's sight is on
[Trainers](trainers.md).

## A walker

### MVE-001 A walker stands on the centre of its cell

Wherever it is put, it moves to its cell's centre and holds that cell.

- **Given** a walker put on cell (2, 3), **when** it enters the game,
  **then** it stands at that cell's centre and the walkers find it there.

Tests: `tests/walking/walker_test.gd::test_a_walker_settles_on_the_centre_of_its_cell_and_holds_it`

### MVE-002 A step always goes to its end; another is refused meanwhile

- **Given** a walker stepping right, **when** it is told to step down
  before the step ends, **then** that is refused and it reaches the next
  cell's centre at its pace.

Tests: `tests/walking/walker_test.gd::test_a_step_goes_at_its_pace_to_the_next_centre_and_cannot_be_doubled`

### MVE-003 A held direction never stops between cells

After any time, the walker has gone its pace × that time, however the
frames fall: a step ending inside a frame is followed in that frame.

- **Given** a walker asked to go right every step, **when** 1.263 s pass in
  frames of uneven length, **then** it has gone 4 × 1.263 cells.

Tests: `tests/walking/walker_test.gd::test_a_held_direction_covers_pace_times_time_however_the_frames_fall`

### MVE-004 The pace is chosen as each step starts: walking, running, then the `step_pace` hook

A walker's own `pace` changes its walking only; running stays the
config's.

- **Given** a walker of pace 2, **when** it walks then runs a step,
  **then** the first takes half a second and the second an eighth.
- **Given** a `step_pace` hook giving 16, **when** a step starts, **then**
  the hook is asked once and the step takes a sixteenth of a second.

Tests: `tests/walking/walker_test.gd::test_running_and_the_pace_hook_set_the_pace_of_each_step`,
`tests/walking/characters_test.gd::test_a_pace_sets_the_walking_pace_but_not_running`

### MVE-005 A step refused turns the walker toward the obstacle and bumps once a push

- **Given** a wall on the right, **when** the walker is pushed right three
  frames, then again, **then** it turns once, bumps once for each push and
  stays.

Tests: `tests/walking/walker_test.gd::test_a_refused_step_faces_the_obstacle_and_bumps_once_per_push`

### MVE-006 A walker may back away, keeping its facing

- **Given** a walker facing down, **when** it steps up without facing,
  **then** it moves and still faces down.

Tests: `tests/walking/walker_test.gd::test_backing_away_keeps_the_facing`,
`tests/walking/scripted_walk_test.gd::test_a_walk_may_back_away_or_run`

### MVE-007 Two walkers never head for the same cell

A step reserves the cell it goes to; a walker `through` reserves none; a
walker freed gives its cells back.

- **Given** two walkers two cells apart, **when** both step toward the cell
  between them, **then** the second is refused.
- **Given** a walker freed mid-step, **when** its cells are asked for,
  **then** nobody is on either.

Tests: `tests/walking/walker_test.gd::test_walkers_never_head_for_the_same_cell_unless_going_through`,
`tests/walking/walker_test.gd::test_a_freed_walker_gives_its_cells_back`

### MVE-008 A walker may step into a cell another is leaving

- **Given** a walker behind another, **when** the one ahead starts a step
  away, **then** the one behind may step into the cell it leaves.

Tests: `tests/walking/scripted_walk_test.gd::test_a_walker_may_step_into_a_cell_another_is_leaving`

### MVE-009 A diagonal goes if one way round its corner is free

It turns the walker only if it faced the side opposite one of its two
ways.

- **Given** a wall below the walker, **when** it steps down-right, **then**
  it goes round by the right; with both ways walled it is refused.
- **Given** a walker facing right, **when** it steps down-left, **then** it
  faces left; facing down, it keeps facing down.

Tests: `tests/walking/walker_test.gd::test_a_diagonal_step_goes_round_either_side_of_the_corner`,
`tests/walking/walker_test.gd::test_a_diagonal_step_faces_aside_only_from_the_other_side`

### MVE-131 A step sideways climbs side stairs, or comes down them, diagonally

Side stairs are cells whose tile data `stairs` is the way they go up, left
or right. A step that way onto them goes up a row too, a diagonal step
(MVE-009), refused with no bump when the cell it would reach is not stairs
going that way; a step the other way off them goes down a row. Steps up
and down, onto stairs from their upper side, and on stairs going up or
down (`stairs` up or down), are plain. Every walker, as the reference's.

- **Given** stairs going up left in column 4, rows 2 to 6, **when** a
  walker on (5, 4) steps left, **then** it reaches (4, 3) facing left; on
  (5, 2), it is refused, facing left, nothing bumped.
- **Given** a walker on (4, 3), **when** it steps right, **then** it
  reaches (5, 4); a wall and a walker in the way, it is refused.
- **Given** a walker on (3, 4), **when** it steps right, up, down and left,
  **then** each step goes its own way.

Tests: `tests/walking/stairs_test.gd::test_a_step_sideways_onto_stairs_going_up_that_way_climbs_them`,
`tests/walking/stairs_test.gd::test_stairs_going_on_nowhere_above_refuse_the_step_with_no_bump`,
`tests/walking/stairs_test.gd::test_a_step_off_stairs_the_other_way_goes_down_them`,
`tests/walking/stairs_test.gd::test_other_steps_on_and_off_stairs_go_their_own_way`,
`tests/walking/stairs_test.gd::test_a_step_up_or_down_stairs_going_up_is_plain`

### MVE-139 A step off a side slope's high end goes a row up; onto it from its top, a row down; what stands on it rises along it

Side slopes are cells whose tile data `side_slope` is the way they rise,
left or right, in bands along a row. A step sideways along a band, or onto
its low end, is plain; a step off its high end, that way, goes a row up,
a diagonal step (MVE-009) refused like one; from off a band, a step onto
a slope rising the other way goes a row down (the band's top cell is
tagged a row above it too). Steps up and down are plain. What a walker
shows rises along the band: on a cell of it, by its share of the band
counted from the cell before its low end, a whole cell on the high end;
during a step, from its cell's rise to its landing's, so it stays level
on the step a row up or down. Every walker, as the reference's.

- **Given** a band rising right on row 5, columns 3 to 5, **when** a
  walker on (2, 5) steps right five times, **then** it reaches (3, 5),
  (4, 5), (5, 5), (6, 4), (7, 4), facing right.
- **Given** the band's top cell (5, 4) tagged too, **when** a walker on
  (6, 4) steps left four times, **then** it reaches (5, 5), (4, 5),
  (3, 5), (2, 5).
- **Given** a band rising left, **when** a walker steps along it leftward
  then rightward, **then** it goes a row up off its high end, a row down
  onto it.
- **Given** a walker on the band, **when** it steps up then down, **then**
  each step is plain; off the high end with both ways round the corner
  taken, it is refused.
- **Given** a walker stepping onto the band of three, **then** what it
  shows rises by its share of a third of a cell, a third once there,
  two thirds on the next cell, a whole cell on the high end; on the step a row up, it is shown level,
  and on landing nothing is lifted.

Tests: `tests/walking/side_slopes_test.gd::test_up_a_slope_rising_right_the_step_off_its_high_end_goes_a_row_up`,
`tests/walking/side_slopes_test.gd::test_onto_a_slope_from_its_top_the_step_goes_a_row_down`,
`tests/walking/side_slopes_test.gd::test_a_slope_rising_left_goes_up_leftwards_and_down_rightwards`,
`tests/walking/side_slopes_test.gd::test_up_and_down_on_a_slope_and_a_blocked_high_end_are_plain`,
`tests/walking/side_slopes_test.gd::test_what_it_shows_rises_along_the_band_and_stays_level_on_the_step_up`

Why: the reference lifts the sprite along the band and moves the
character a row only at its ends; a diagonal step there keeps the
camera moving smoothly where the reference scrolls the map a row.

### MVE-133 A step on stairs goes at the movement config's share of its pace

The `movement` config's `stairs_factor` is the share of its pace a step
on stairs goes at; 1, the default, slows none. A pace at or under
`stairs_slowest` is not slowed, nor a step into a swamp, whose pace is
the swamp's. A step is on stairs, as the reference's, sideways (the left
or right part of its way): onto stairs going up that way, or beside
stairs going up the other way, climbing or coming down side stairs; up or
down: onto stairs going up or down. Its legs keep their pace.

- **Given** the default config, **when** a walker climbs side stairs,
  **then** it goes at the walk pace.
- **Given** `stairs_factor` 0.5 and `stairs_slowest` 1, **when** a walker
  comes down side stairs, then climbs them, **then** each step goes at
  half the walk pace; up them, and off them onto plain ground, at the
  walk pace.
- **Given** stairs going up, **when** a walker steps up or down onto
  them, **then** at half the pace, running too; sideways onto them, or off
  them, at its own; walking at pace 1, at 1.
- **Given** a swamp below side stairs, **when** a walker comes down into
  it, **then** at the swamp's pace.
- **Given** a walker leading another up stairs going up, **when** it
  steps, **then** both go at half the walk pace, the walker led slowed
  once; **when** it steps off their top, the walker led onto them, **then**
  both at the walk pace (SCR-018).

Tests: `tests/walking/stairs_test.gd::test_a_step_on_stairs_goes_at_its_share_of_the_pace_unless_slow_already`,
`tests/walking/stairs_test.gd::test_a_walker_led_keeps_to_its_leader_s_pace_on_stairs_or_not`

Why: the reference's walker goes a speed lower there, which the Studio
layer gives as half the pace from speed 2 up (SMP-041).

### MVE-010 A jump by any offset lands where the walker may stand, or does not start

It faces the way it goes furthest; an offset of nothing is a hop in place.

- **Given** a walker on (2, 2), **when** it jumps by (2, 1), **then** it
  faces right and lands on (4, 3); a jump onto a wall or a walker does not
  start.

Tests: `tests/walking/walker_test.gd::test_a_jump_lands_where_it_may_stand_faces_its_longer_way_or_does_not_jump`

### MVE-011 A walker passing walls goes through any tile of its map, never off it

- **Given** a walker that passes walls, **when** it steps into a wall, then
  off the map's edge, **then** the first goes and the second is refused.

Tests: `tests/walking/walker_test.gd::test_passing_walls_goes_through_any_tile_on_the_map_not_off_it`

### MVE-012 A ramp lifts a walker to a deck; walkers of two levels do not meet

The walker is drawn at twice its level.

- **Given** a ramp leading onto a deck, **when** a walker climbs it,
  **then** it is on level 1, drawn at 2, and a walker below steps under it.

Tests: `tests/walking/walker_test.gd::test_a_ramp_lifts_the_walker_and_its_z_index_and_levels_do_not_meet`

### MVE-013 A walker `below` is drawn under its level's walkers; `on_top` over everything

- **Given** a walker `below`, **when** it moves and changes level, **then**
  it stays under that level's walkers; `on_top` puts it over all, whatever
  `below` says.

Tests: `tests/walking/walker_test.gd::test_a_walker_below_is_drawn_under_its_level_s_walkers_on_any_level_on_top_winning`

### MVE-140 A raised walker meets only walkers within 1 of its height, and is drawn over its level's

A walker's `height`, from 2, raises it above its level (Studio's `[z=N]`);
0 leaves it at its level's. Two walkers on a cell meet, blocking each other
and starting one another (EVT-148), if neither is raised and they share a
level (MVE-012), or if their heights are at most 1 apart: a raised one's
own, else 1 on the ground, 0 under a deck, its level + 1 on one. A raised
walker meets those of its level and the raised ones of any level. It is
drawn one over its level's walkers.

- **Given** a walker raised to 5 and one to 2 on the ground, **when** a
  walker of the ground steps into the first, then the second, **then** it
  passes the first, the second stops it; the one at 2 is stopped by it.
- **Given** a deck reached by a ramp raising to 6 and a walker raised to 5
  on the deck, **when** a walker climbs to it and steps toward it, **then**
  it is stopped; a walker on the ground walks under it.
- **Given** a walker raised to 2, then 3, **when** a walker of the ground
  jumps onto its cell, **then** it is refused, then it goes.
- **Given** a deck reached by a plain ramp, **when** a walker climbs it,
  **then** one raised to 3 on the deck stops it; under the deck, one
  raised to 2 does not stop a walker of the ground, on open ground it does.

Tests: `tests/walking/walker_height_test.gd::test_a_raised_walker_meets_only_walkers_within_1_of_it`,
`tests/walking/walker_height_test.gd::test_on_a_deck_one_raised_by_its_ramp_is_stopped_by_one_raised_near_it_one_below_passes`,
`tests/walking/walker_height_test.gd::test_one_not_raised_stands_at_its_deck_s_level_plus_1_and_at_0_under_a_deck`,
`tests/walking/walker_height_test.gd::test_a_raised_walker_is_not_jumped_onto_by_one_it_meets`

Why: the reference counts one height, its `z`, for its characters'
contacts and order; the engine keeps its levels for the tiles and counts
heights only where one is raised, so a game without heights meets as
before. One raised to 2 on the ground never meets a deck's walker not
raised, though the reference's would at 2: it looks among its level's
walkers and the raised ones only. The reference
draws a unit of height a row lower in its order; Godot sorts a node by its
position alone, so the engine draws a raised walker one over its level.

### MVE-141 A tile's `height` raises the walker coming onto it; its followers and a saved game keep it

A tile whose data `height` is set gives a walker its height as its step
onto it starts, or as it is put there; 1 brings it back to its level's.
A follower put in line takes its leader's; a saved game keeps each
walker's, and one saved before leaves each its own.

- **Given** a ramp whose `height` is 6, **when** a walker steps onto it,
  **then** it is raised to 6 from the step's start, on level 1, drawn at 3;
  back onto a ground whose `height` is 1, it is at its level's, drawn at 0.
- **Given** a walker raised to 5, **when** it jumps onto a ground whose
  `height` is 1, then is put on the ramp, **then** it is at its level's
  from the jump's start, then raised to 6.
- **Given** a leader raised to 6, **when** a follower is put in line,
  **then** it is raised to 6.
- **Given** the player raised to 6 on level 1, **when** the game is saved
  and loaded, **then** it is raised to 6 again; a game saved without
  heights leaves the player's.

Tests: `tests/walking/walker_height_test.gd::test_a_height_tile_raises_the_walker_coming_onto_it_and_draws_it_over_its_level`,
`tests/walking/walker_height_test.gd::test_a_jump_or_a_place_onto_a_height_tile_sets_the_walker_s_height`,
`tests/walking/walker_height_test.gd::test_a_follower_put_in_line_takes_its_leader_s_height`,
`tests/save/map_part_test.gd::test_the_player_and_the_walkers_of_the_map_come_back_where_they_stood`,
`tests/save/map_part_test.gd::test_a_game_saved_before_heights_leaves_each_walker_its_own_the_scene_s_on_a_map_built_again`

Why: the reference sets its characters' `z` from the height tags at each
step, events too; an event's `[z=N]` holds until one walks onto such a tag.

### MVE-014 A walker's picture and shadow can be drawn away from its cell, its shadow hidden

- **Given** a walker drawn 40 px up, **when** it jumps a ledge, **then** its
  cell is unchanged and the arc rises from where it is drawn; its shadow
  hidden mid-jump, it hides at once.

Tests: `tests/walking/walker_test.gd::test_its_looks_and_shadow_move_apart_from_its_cell_and_its_shadow_may_hide`

### MVE-132 With a shadow in the movement config, every walker wears it, at rest and in the air

The `movement` config's `shadow` (its first cell of `shadow_grid`, its
bottom centre `shadow_drop` pixels under the walker's ground line) is put
under each walker as it enters the tree, and under the walkers kept from map to map
as each map is built, while `shadow_flag` is on then: the reference's
character shadows, read as its sprites are made. It shows while the
walker's sprite does (a walker with no sprite, none), unless the walker casts none (`casts_shadow`), a
script hides it (`shadow_shown`), it swims or sinks in a swamp; as faint as
its sprite; a quarter smaller each cell of a jump's height, none from four.
A walker wearing it shows no `Shadow` of its own. No `shadow`: none, as
before.

- **Given** no shadow in the config, **then** a walker wears none.
- **Given** a 2 × 2 sheet and a drop of 1, **when** a walker enters on
  cells of 16, **then** it wears the first cell, under its sprite, its
  bottom at 9 px; moved by its `shadow_offset`.
- **Given** its sprite hidden, swimming, sinking, hidden by a script or
  casting none, **then** none shows; at half its sprite's opacity, half
  too.
- **Given** a walker with no sprite (an event with no picture), **then**
  none shows.
- **Given** jumps 8, 40 and 70 px high, **then** at their top it is whole,
  half, and none.
- **Given** the flag `switch_2` off as a walker enters, **then** none; on
  and a map built, the walker kept wears it, one entering too; off and a
  map built, neither.
- **Given** the player back at the title, out of the tree, wearing none,
  **when** a game whose flag is on builds its map, then takes the player in,
  **then** the player wears it; taken in again with the flag off, none.
- **Given** a shadow that is no picture, **then** it is logged once and
  none is worn.
- **Given** a walker with a `Shadow` of its own, **when** it jumps, **then**
  that shows, unless it casts none or wears the config's.

Tests: `tests/walking/worn_shadow_test.gd::test_with_no_shadow_in_the_config_a_walker_wears_none`,
`tests/walking/worn_shadow_test.gd::test_each_walker_wears_the_shadow_under_its_sprite_its_bottom_under_its_feet`,
`tests/walking/worn_shadow_test.gd::test_the_shadow_worn_hides_with_its_sprite_swimming_sinking_or_hidden_and_is_as_faint`,
`tests/walking/worn_shadow_test.gd::test_in_the_air_it_is_a_quarter_smaller_each_cell_high_and_none_from_four`,
`tests/walking/worn_shadow_test.gd::test_its_flag_is_read_as_a_map_is_built_the_walkers_kept_dressed_again`,
`tests/walking/worn_shadow_test.gd::test_a_shadow_that_is_no_picture_is_logged_once_and_none_worn`,
`tests/walking/worn_shadow_test.gd::test_its_own_shadow_shows_in_the_air_unless_it_casts_none_or_wears_the_config_s`,
`tests/walking/worn_shadow_test.gd::test_a_walker_with_no_sprite_shows_none`,
`tests/walking/worn_shadow_test.gd::test_back_from_the_title_the_player_wears_the_shadow_of_the_game_loaded`

Why: it showed under a walker with no sprite, a shadow alone on the
ground; the reference shows none under an event with no picture.
Changed 2026-12-21. The player, one node from game to game, kept what the
game before had it wear: a game left before its flag was on, another
loaded, and the player alone had no shadow until the next map was built.
Changed 2026-12-22.

## Ledges and ice

### MVE-015 A ledge is jumped its way in one step of two cells

The picture rises in an arc and the shadow shows while the walker's node
stays on the ground; it cannot be climbed back.

- **Given** a ledge below a walker, **when** it steps down, **then** it
  jumps, lands two cells on, and stepping back up is refused.

Tests: `tests/walking/walker_test.gd::test_a_ledge_is_jumped_its_way_in_one_step_of_two_cells`

### MVE-100 The walkers service tells each step left as it starts, and its last cell entered halfway in

`walker_left(walker, cell, direction, running)` as a step starts, running
only for a one-cell run; `walker_entered(walker, cell)` once the walker is
halfway into its last cell: halfway for a step, three quarters of a jump.
The particles of the ground listen to them.

- **Given** a walker, **when** it runs a step right, **then** left at once
  with running true, and entered at 0.0625 s of its 0.125, not before.
- **Given** a ledge, **when** it is jumped asked running, **then** left
  with running false, and its landing cell entered at 0.3 s of its 0.4.

Tests: `tests/walking/walker_test.gd::test_the_service_tells_a_step_left_as_it_starts_and_its_last_cell_entered_halfway`

### MVE-016 No landing, an edge before it, or a walker that does not jump: a ledge is a bump

- **Given** a ledge with a wall beyond it, **when** a walker steps onto it,
  **then** it bumps and stays; so does a walker whose `jumps` is off, and a
  walker before a ledge behind an edge.

Tests: `tests/walking/walker_test.gd::test_a_ledge_with_nowhere_to_land_or_a_walker_that_does_not_jump_bumps`,
`tests/walking/walker_test.gd::test_a_ledge_behind_an_edge_is_not_jumped`

### MVE-017 An open ledge is jumped its way, walked onto from its sides

One with nowhere to land, off the map or onto someone is not walked onto;
a walker that does not jump, or one on a deck above it, walks over it.

- **Given** an open ledge, **when** a walker comes its way, **then** it
  jumps; from the side, it walks onto it and cannot go down from there.
- **Given** a deck over an open ledge, **when** a walker on the deck walks
  over it, **then** it does not jump and stays on level 1.

Tests: `tests/walking/walker_test.gd::test_a_ledge_open_on_its_near_side_is_jumped_its_way_and_walked_onto_from_the_sides`,
`tests/walking/walker_test.gd::test_an_open_ledge_with_nowhere_to_land_or_someone_on_it_is_not_walked_onto`,
`tests/walking/walker_test.gd::test_a_deck_over_an_open_ledge_is_walked_over`

### MVE-018 Ice slides the walker straight, legs still, until it is stopped or off the ice

Nothing is asked of its controller meanwhile; a walker whose `slides` is
off walks on ice as anywhere.

- **Given** three cells of ice before a wall, **when** a walker steps onto
  the first, **then** it slides to the last, its legs still, asked nothing.
- **Given** a single cell of ice, **when** a walker steps onto it, **then**
  it slides off onto the cell beyond.

Tests: `tests/walking/walker_test.gd::test_ice_slides_the_walker_straight_until_stopped_or_off_the_ice`,
`tests/walking/walker_test.gd::test_a_walker_that_does_not_slide_walks_on_ice`,
`tests/walking/walker_test.gd::test_feet_go_on_from_step_to_step_and_freeze_on_ice`

### MVE-137 An arrow slides the walker its way, on past it, until it is stopped or on a stop

A cell's tile data `arrow` (a direction) slides a walker that steps onto
it, as ice: its next steps go the arrow's way, facing it, asked nothing;
the way is kept off the arrows, as the reference's Rocket hideout, until a
step is refused or the walker ends a step on a cell whose `slide_stop` is
on. An arrow whose `arrow_turns` is on turns the walker a quarter left at
each cell (down, right, up, left) instead, and once more as a step is
refused, as the reference's. A current or a slope on the way
forgets the arrow. A walker whose `slides` is off walks over arrows.

- **Given** an arrow down and a wall four cells below it, **when** a
  walker steps onto the arrow, **then** it slides down to the cell above
  the wall, facing down, asked nothing; a step onto ice then slides the
  way it went.
- **Given** an arrow down and a stop two cells below, **then** the walker
  stops on the stop.
- **Given** a turning arrow right, **when** a walker facing right steps
  onto it, **then** it slides right facing up, then left, and ends
  facing down at the wall.
- **Given** a slope after an arrow right, **then** the walker slides down
  the slope and stops off it.
- **Given** a walker that does not slide, **then** it stays on the arrow.

Tests: `tests/walking/arrows_test.gd::test_an_arrow_slides_the_walker_its_way_on_past_it_until_stopped`,
`tests/walking/arrows_test.gd::test_a_stop_ends_an_arrow_s_slide_on_it`,
`tests/walking/arrows_test.gd::test_a_turning_arrow_turns_the_walker_a_quarter_left_at_each_cell`,
`tests/walking/arrows_test.gd::test_a_slope_on_the_way_forgets_the_arrow`,
`tests/walking/arrows_test.gd::test_a_walker_that_does_not_slide_walks_over_arrows`

## Animation

### MVE-019 Each state plays its animation facing its way, or falls back on the walk

`idle`, `walk`, `run`, `turn`, `jump`; a missing `idle` is the walk's first
drawing, paused; a missing `run` is the walk, sped up with the pace. The
`walker_animation` hook may name another state (a bike).

- **Given** a walker with only `walk` animations, **when** it stands, then
  runs, **then** it shows the walk's first drawing paused, then the walk at
  double speed.

Tests: `tests/walking/walker_test.gd::test_each_state_plays_its_animation_facing_the_right_way`,
`tests/walking/walker_test.gd::test_missing_animations_fall_back_on_the_walk`,
`tests/walking/walker_test.gd::test_the_animation_hook_names_another_state`

### MVE-020 The feet carry on from step to step

A turn or a run while stepping goes on with the same drawing.

- **Given** a walker walking on, **when** a step ends and the next starts,
  **then** its walk goes on with the drawing it showed.

Tests: `tests/walking/walker_test.gd::test_feet_go_on_from_step_to_step_and_freeze_on_ice`,
`tests/walking/walker_test.gd::test_a_turn_or_a_run_while_stepping_goes_on_with_the_same_foot`

### MVE-021 A walk started from rest starts on a foot, the other one each time

- **Given** a walker drawn from a character sheet, at rest, **when** it
  steps, stops, then steps again, **then** the first step shows its second
  drawing, the next its fourth.

Tests: `tests/walking/walker_test.gd::test_a_step_from_rest_starts_on_a_foot_the_other_one_each_time`

Why: the reference starts a walk on the standing drawing, so a character
stopping between steps seemed to slide, frozen, at each step's start.

### MVE-022 The `cadence` sets how fast the drawings go at each pace

- **Given** a cadence of 6 drawings a second at pace 4 and 12 at pace 8,
  **when** a walker runs at 8, **then** its sheet's 8 drawings a second
  play at 12.

Tests: `tests/walking/walker_test.gd::test_a_cadence_sets_how_fast_the_drawings_go_at_each_pace`

Why: drawings twice as fast at twice the pace made a runner's legs flail;
Studio's characters grow slower than their pace.

### MVE-023 A new sheet goes on with the drawing shown, playing or not

The player's look going from its walk's sheet to its run's keeps its
animation, drawing and progress.

- **Given** a sprite walking left on its fourth drawing, half through,
  **when** it is given another sheet, **then** it still walks left on that
  drawing, half through, playing.

Tests: `tests/walking/character_sprite_test.gd::test_a_new_sheet_goes_on_with_the_drawing_shown_playing_or_not`

### MVE-024 A walker `always_stepping` plays its walk standing too, at one cadence

Still while it slides; it keeps its jump.

- **Given** a walker always stepping, **when** it stands, runs, then
  slides, **then** its walk plays at one speed, then stops on the ice.

Tests: `tests/walking/walker_test.gd::test_a_walker_always_stepping_plays_its_walk_at_one_cadence_and_stills_it_on_ice`,
`tests/walking/walker_test.gd::test_a_walker_always_stepping_keeps_its_jump`

### MVE-025 A fixed direction keeps the facing; no walk animation glides

- **Given** a walker of fixed direction facing down, **when** it turns and
  steps left, **then** it still faces down.
- **Given** a walker whose `walk_animation` is off, **when** it steps,
  **then** it shows its standing drawing.

Tests: `tests/walking/walker_test.gd::test_a_fixed_direction_keeps_its_facing_and_no_walk_animation_glides`

### MVE-098 The `walker_facing` filter hook decides the way a walker turns to

Each time a walker turns, by a turn, a step or a jump, the `walker_facing`
filter hook (the way, the walker) may give another way (the ride keeps the
player on a rail facing along it, feature 36).

- **Given** a hook keeping a walker from facing left or right, **when** it
  turns or steps left, **then** it still faces down, with no turn drawn;
  **when** it turns up, **then** it faces up.

Tests: `tests/walking/walker_test.gd::test_the_walker_facing_hook_decides_the_way_a_walker_turns_to`

### MVE-026 A character sheet gives a standing and a walking animation for each direction

Four columns, rows down, left, right, up, at 8 drawings a second by
default; the layout can change. Its feet stay on the foot line at any
scale.

- **Given** a 4 × 4 sheet, **when** it is given to a character sprite,
  **then** it has `idle_<dir>` of one drawing and `walk_<dir>` of four, its
  feet at the bottom of the cell.
- **Given** a sprite with its sheet, **when** it is scaled 2, **then** its
  feet are still 8 px below its origin.

Tests: `tests/walking/character_sprite_test.gd::test_a_sheet_gives_idle_and_walk_for_each_row_feet_at_the_bottom_of_the_cell`,
`tests/walking/character_sprite_test.gd::test_the_layout_can_change`,
`tests/walking/character_sprite_test.gd::test_the_feet_stay_on_the_foot_line_at_any_scale`

## The player

### MVE-027 A tap turns the player; a hold walks

- **Given** the player at rest, **when** Left is tapped, **then** the
  player faces left without moving; **when** Down is held past
  `hold_seconds`, **then** the player walks.

Tests: `tests/walking/player_test.gd::test_a_tap_turns_and_a_hold_walks`

### MVE-028 The last direction pressed wins; released, the one still held takes over

- **Given** the player walking right, **when** Up is pressed too, **then**
  the next step goes up; Up released, the player walks right again.

Tests: `tests/walking/player_test.gd::test_held_directions_walk_on_and_the_last_pressed_wins_until_released`

### MVE-029 The player runs while the run action is held, or always with `auto_run`

Decided at each step.

- **Given** `auto_run` on, **when** the player walks with Right alone,
  **then** each step runs; off again, the next step walks.

Tests: `tests/walking/player_test.gd::test_the_run_action_runs`,
`tests/walking/player_test.gd::test_with_auto_run_walking_runs_the_run_action_not_held`

### MVE-136 The player runs only while the `movement` config's `run_condition` holds

A story condition, empty by default: always. Held or with `auto_run`, the
player walks while it does not hold, as the reference's player before its
running shoes (Studio's switch 53, given by a script).

- **Given** `run_condition` `shoes`, **when** the player walks with the
  run action held, or with `auto_run`, **then** it walks; `shoes` set,
  **then** the next step runs.

Tests: `tests/walking/player_test.gd::test_the_run_condition_lets_the_player_run_only_while_it_holds`

### MVE-030 Nothing is read while a screen is open or a warp runs

- **Given** a menu open, **when** Right is held, **then** the player neither
  turns nor moves; the menu closed and no warp running, it walks.

Tests: `tests/walking/player_test.gd::test_nothing_is_read_while_a_screen_is_open_or_a_warp_runs`

### MVE-097 The `step_taken` filter hook may take the player's step

When the player's input is about to step, the `step_taken` filter hook
(the step's walker and way) may take it: nothing is walked (the Acro Bike
hops instead, feature 36).

- **Given** a hook taking the first step asked, **when** Right is held,
  **then** the player does not move; asked again, refused, it walks.

Tests: `tests/walking/player_test.gd::test_a_step_the_step_taken_hook_takes_is_not_walked`

### MVE-031 The `movement` config resets impossible values; an action missing from the input map is logged once

- **Given** a walk pace of 0, **when** the config is read, **then** it is
  reported and the pace is 4.
- **Given** run bound to `dash`, an action Godot lacks, **when** the player
  walks, **then** one warning is logged and the player only walks.

Tests: `tests/walking/walker_test.gd::test_movement_config_resets_impossible_values_and_keeps_unset_actions`,
`tests/walking/player_test.gd::test_an_action_missing_from_the_input_map_is_logged_once`,
`tests/walking/scripted_walk_test.gd::test_wrong_options_and_config_are_logged`

## Doors, warps and seams

What a door, a warp or a seam does to the maps is on [Maps](maps.md);
here, what the player does as it goes through.

### MVE-032 A contact door takes the player through; a held key walks on into the new map

- **Given** the player walking up onto a house's door, **when** the step
  ends, **then** the player is on the house's mat, facing up, and still
  walking.

Tests: `tests/walking/player_test.gd::test_a_contact_door_warps_and_a_held_key_walks_on_into_the_new_map`

### MVE-033 After a door, the way back is ignored while its key stays held

- **Given** two stairs both taken by walking left, **when** the player
  arrives on the second with Left held, **then** it does not go back until
  Left is released and pressed again.

Tests: `tests/walking/player_test.gd::test_the_way_back_is_ignored_while_its_key_stays_held`

### MVE-034 An exit door is used by stepping off it its way, even toward a wall

- **Given** the player on a mat whose way out is down, into a wall,
  **when** it steps down, **then** it leaves for the town, facing down;
  other ways are plain steps.

Tests: `tests/walking/player_test.gd::test_an_exit_door_is_used_by_stepping_its_way_even_toward_a_wall`

### MVE-148 A door drawn opening opens before the player's step onto it, and shuts behind it before the warp

A contact door with a child `AnimatedSprite2D` named `Sprite` that has an
`open` animation (`WgDoor.opens()`), when the player's keys lead onto it;
the player, held, walks in and is hidden. Shutting is `open` backwards. A
step by a script or a slide opens nothing.

- **Given** the player below such a door, **when** it walks up, **then**
  the door opens, the player standing; then the player steps onto it;
  then it is hidden and the door shuts; then it is in the house, shown.
- **Given** a warp, or someone come onto the door's cell, while it opens,
  **then** the player does not step in and is free.
- **Given** a door leading to a missing map, **then** the player is shown
  again on the door, free.

Tests: `tests/walking/doorways_test.gd::test_the_door_opens_the_player_goes_in_it_shuts_then_warps`,
`tests/walking/doorways_test.gd::test_a_warp_meanwhile_ends_it_the_player_shown_and_free`,
`tests/walking/doorways_test.gd::test_someone_come_in_the_way_meanwhile_the_door_shuts_the_player_free`,
`tests/walking/doorways_test.gd::test_a_door_leading_nowhere_shows_the_player_again_free`

### MVE-149 Arriving at a door drawn opening, the player comes out of it once the map shows

- **Given** the player leaving the house by its mat, **when** the town
  shows, **then** the door opens, the player comes out of it, one cell
  along its `direction`, and is free as the door shuts.
- **Given** an autorun event in the town, or a list running, **then** the
  player arrives one cell out, the door shut (MAP-006).

Tests: `tests/walking/doorways_test.gd::test_arriving_at_it_the_player_comes_out_once_the_map_shows_and_it_shuts`,
`tests/walking/doorways_test.gd::test_a_scene_that_starts_on_arrival_finds_the_player_out_the_door_shut`

### MVE-035 A warp or a reload during a step ends it

A warp puts the walker on its new cell and gives the old one back; a
reload settles it on the cell it stands over.

- **Given** the player mid-step, **when** a warp takes it to the town,
  **then** it stands still on its arrival cell, the cell it went to free.

Tests: `tests/walking/player_test.gd::test_a_warp_during_a_step_drops_it_and_gives_its_cell_back`,
`tests/walking/player_test.gd::test_a_reload_during_a_step_settles_the_walker_where_it_was`

### MVE-036 Crossing a seam keeps the player's facing, cell and drawing

- **Given** the player walking down from a route into a linked island,
  **when** it crosses, **then** it is in the island's entities, on its cell
  there, facing down, on the same drawing.

Tests: `tests/walking/player_test.gd::test_crossing_a_seam_keeps_facing_cell_and_animation`

## The camera

### MVE-037 In a map outside without links the camera stays in the map, centring it where it is narrow

Its limits change on arrival, under the transition.

- **Given** a map outside, half as wide as the view, **when** the player arrives,
  **then** the camera stops at its top and bottom and centres it across.

Tests: `tests/walking/camera_test.gd::test_outside_the_camera_stays_in_the_map_and_centres_it_where_it_is_narrow`,
`tests/walking/camera_test.gd::test_the_limits_change_on_arrival_under_the_transition`

### MVE-150 A map whose `camera_held` is on holds the camera inside too

As outside: stopped at its edges, centred where it is narrower than the
view. It needs a size, and no links.

- **Given** a room with `camera_held`, wider than the view and less tall,
  **when** the player arrives, **then** the camera stops at its left and
  right edges and centres it down; one linked to another leaves the
  camera free.

Why: ours, off by default; the reference's camera follows the player.

Tests: `tests/walking/camera_test.gd::test_a_room_that_holds_the_camera_stops_it_at_its_edges_and_a_linked_one_does_not`

### MVE-038 Inside, on linked maps, or on a map without a size, the camera has no limits

- **Given** a map linked to another, **when** the player is on it, **then**
  the camera follows anywhere.
- **Given** a room (`WgMap.outside` and `camera_held` off) without links, smaller than the
  view, **when** the player is in it, **then** the camera follows anywhere,
  the clear colour around the room.

Why: the reference's camera follows the player on every map but one whose
links are off (MAP-067). Outside, a map without links ends as the view
reaches its edge.

Tests: `tests/walking/camera_test.gd::test_the_camera_is_free_on_linked_maps_and_maps_without_a_size`,
`tests/walking/camera_test.gd::test_inside_the_camera_always_follows_the_player`

## Characters moving by themselves

### MVE-039 A wanderer keeps to its area, its tiles or the cells a layer draws

Always within its own map, wherever that map is shown, never into a
neighbour.

- **Given** a wanderer keeping to grass, **when** it wanders a minute,
  **then** every cell it stood on is grass.
- **Given** a wanderer on a map shown beside a neighbour, **when** it
  wanders, **then** it never steps into the neighbour.

Tests: `tests/walking/characters_test.gd::test_a_wanderer_keeps_to_its_area`,
`tests/walking/characters_test.gd::test_a_wanderer_keeps_to_its_tiles`,
`tests/walking/characters_test.gd::test_a_wanderer_keeps_to_the_cells_a_layer_draws`,
`tests/walking/characters_test.gd::test_a_wanderer_keeps_to_its_map_and_area_wherever_the_map_is_shown`,
`tests/walking/characters_test.gd::test_a_wanderer_never_walks_into_a_neighbour_shown_beside_its_map`

### MVE-040 A wanderer never steps onto a ledge, ice or an arrow

It would leave its area with no way back.

- **Given** a wanderer boxed by a wall, a ledge, ice and an arrow, **when**
  it wanders, **then** it never leaves its cell.

Tests: `tests/walking/characters_test.gd::test_a_wanderer_never_steps_onto_a_ledge_ice_or_an_arrow`

### MVE-041 A wanderer waits its pause, and may only turn

Its gesture is a step `step_chance` of the time, 0.7 by default, else a
turn.

- **Given** a wanderer of pause 1 s that never steps, **when** 0.9 s pass,
  **then** it has not turned; later it turns and stays on its cell.

Tests: `tests/walking/characters_test.gd::test_a_wanderer_waits_its_pause_and_may_only_turn`

### MVE-042 A patrol walks its route in straight lines and loops

Its route is in cells of its own map; a point off the map is skipped and
logged once.

- **Given** a route (5, 5), (8, 5), (8, 7), **when** the patrol walks,
  **then** it goes right, down, back left along row 7, up to (5, 5), and
  again.

Tests: `tests/walking/characters_test.gd::test_a_patrol_walks_its_route_in_straight_lines_and_loops`,
`tests/walking/characters_test.gd::test_a_route_is_in_cells_of_the_map_wherever_it_is_shown`,
`tests/walking/characters_test.gd::test_a_route_point_off_the_map_is_skipped_and_logged_once`

### MVE-043 A patrol waits while someone is in its way, without bumping

- **Given** a walker on its route, **when** the patrol reaches it, **then**
  it waits facing it, never bumping, and goes on once the way is clear.

Tests: `tests/walking/characters_test.gd::test_a_patrol_waits_while_someone_is_in_the_way`

### MVE-044 Nobody moves by themselves while a screen is open, a warp runs or the player is held

The `movement` config's `still_during_dialogue` off lets them move, but
not under a battle; the traveller's controller is always asked.

- **Given** a wanderer, **when** a menu is open, a warp runs, or the player
  reads a sign, **then** it stays; the sign done, it wanders again.
- **Given** `still_during_dialogue` off, **when** a battle is played,
  **then** the wanderer stays while the traveller may act; the battle
  over, it wanders again.

Tests: `tests/walking/characters_test.gd::test_nobody_moves_by_themselves_during_a_screen_a_warp_or_an_interaction`,
`tests/walking/characters_test.gd::test_characters_may_move_during_dialogue_if_the_config_says_so`,
`tests/walking/characters_test.gd::test_the_traveller_is_always_asked_its_moves`

## Moving by script

### MVE-045 A scripted walk takes each step in turn and answers true once done

It may back away or run; the walker's controller waits meanwhile, and a
screen open does not stop it.

- **Given** a walk right, right, up, **when** it runs, **then** the walker
  ends on (7, 4) facing up, and the walk answers true.

Tests: `tests/walking/scripted_walk_test.gd::test_a_walk_takes_each_step_in_turn_and_returns_true`,
`tests/walking/scripted_walk_test.gd::test_a_walk_may_back_away_or_run`,
`tests/walking/scripted_walk_test.gd::test_the_controller_waits_during_a_walk_and_dialogue_does_not_stop_it`

### MVE-046 A taken cell is waited for, then given up after `patience`; `skip_blocked` skips it

No bump meanwhile.

- **Given** a walker in the way for good, **when** a walk heads there,
  **then** it waits 2 s and answers false.
- **Given** `skip_blocked`, **when** the first step is taken, **then** it
  is skipped and the walk goes on.

Tests: `tests/walking/scripted_walk_test.gd::test_a_taken_cell_is_waited_for_then_given_up`,
`tests/walking/scripted_walk_test.gd::test_skip_blocked_skips_a_taken_cell`

### MVE-047 A scripted walk is cut short by another walk, by freeing or by a warp

The caller always resumes, with false.

- **Given** a walk under way, **when** another walk is given to the same
  walker, **then** the first answers false.

Tests: `tests/walking/scripted_walk_test.gd::test_a_walk_is_cut_short_by_another_walk_by_freeing_or_by_a_warp`

### MVE-048 `walk_to` finds its way round walls and over ledges

Characters do not block the search; a ledge with nowhere to land is gone
round.

- **Given** a wall between a walker and its target, **when** it walks to
  the target, **then** it goes round and arrives.
- **Given** a ledge in a fence, **when** a walker walks to a cell below,
  **then** it jumps the ledge.

Tests: `tests/walking/scripted_walk_test.gd::test_walk_to_finds_its_way_around_walls_and_over_ledges`,
`tests/walking/scripted_walk_test.gd::test_walk_to_jumps_a_ledge_open_on_its_near_side`,
`tests/walking/scripted_walk_test.gd::test_walk_to_goes_round_a_ledge_with_nowhere_to_land`,
`tests/walking/scripted_walk_test.gd::test_characters_do_not_block_a_path_search`

### MVE-049 `walk_to` gives up without a path within `path_cells`

- **Given** a target walled in, or one beyond 30 cells searched, **when** a
  walker walks to it, **then** it answers false and has not moved.

Tests: `tests/walking/scripted_walk_test.gd::test_walk_to_gives_up_without_a_path_within_path_cells`

### MVE-050 `turn_toward` faces along the axis the other is furthest on

The vertical on a tie, as the reference; on the walker's own cell, it
stays as it is. A move route's turn toward the player, or away from it,
goes the same way (`direction_toward`).

- **Given** someone three cells right and one up, then four left on its
  row, **when** a walker turns toward them, **then** it faces right, then
  left.
- **Given** someone three cells left and three up, then three right and
  three down, **when** a walker turns toward them, **then** it faces up,
  then down; on its own cell, it stays facing down, nothing logged.

- **Given** events three left and three up of the player, and four left
  and one up, **when** a route turns them toward the player, then away,
  **then** they face down and right, then up and left; one on the
  player's cell stays as it was, nothing logged.

Tests: `tests/walking/scripted_walk_test.gd::test_turn_toward_faces_along_the_longer_axis`,
`tests/events/moves_test.gd::test_a_route_turns_toward_the_player_or_away_the_vertical_on_a_tie`

## Talking

### MVE-051 A character turns toward the player, speaks, then turns back

Its speaker's name and colour show beside the box; one whose `turns` is
off keeps its facing.

- **Given** Alix facing left, **when** the player talks to it, **then** it
  faces the player, says its text with its name, and faces left again once
  closed.

Tests: `tests/dialogue/talk_test.gd::test_a_character_turns_toward_the_player_speaks_then_turns_back`,
`tests/dialogue/talk_test.gd::test_a_character_that_does_not_turn_keeps_its_facing`

### MVE-052 A character walking is talked to on the cell it walks into, after its step

The cell it leaves does not talk.

- **Given** a character stepping in front of the player, **when** the
  player talks mid-step, **then** it ends its step, then turns and speaks.

Tests: `tests/dialogue/talk_test.gd::test_a_walking_character_is_talked_to_on_the_cell_it_walks_into_after_its_step`,
`tests/dialogue/talk_test.gd::test_the_cell_a_character_leaves_does_not_talk`

### MVE-053 A character talking does not move by itself, and does not turn back if a script turned it

- **Given** a character turned by a script while it speaks, **when** the
  box closes, **then** it keeps the script's facing.

Tests: `tests/dialogue/talk_test.gd::test_a_character_moved_or_turned_meanwhile_does_not_turn_back`,
`tests/dialogue/talk_test.gd::test_its_controller_waits_while_it_talks`

## Cells that react

### MVE-054 A trigger runs where a step of the traveller ends, and holds the player at once

A held key starts no other step until it returns.

- **Given** a trigger two cells ahead, **when** the player walks on with Up
  held, **then** it stops on the trigger, which runs once; once the trigger
  returns, the player walks on.

Tests: `tests/walking/trigger_test.gd::test_a_trigger_runs_where_a_step_ends_and_holds_the_player_at_once`

### MVE-055 A turn, a scripted walk, a trigger switched off, or a warp's arrival trigger nothing

- **Given** a trigger on the arrival point of a warp, **when** the player
  arrives, **then** it does not run and the player is free.

Tests: `tests/walking/trigger_test.gd::test_turning_a_scripted_walk_or_a_disabled_trigger_do_nothing`,
`tests/walking/trigger_test.gd::test_arriving_by_a_warp_does_nothing`

### MVE-056 A slide ends on a trigger; a jump triggers where it lands

- **Given** a trigger in the middle of an icy run, **when** the player
  slides onto it, **then** the slide ends there and it runs.

Tests: `tests/walking/trigger_test.gd::test_a_slide_ends_on_a_trigger`,
`tests/walking/trigger_test.gd::test_a_jump_triggers_where_it_lands`

### MVE-057 A guard steps in as the player backs away, speaks, then goes back to its post

Both move in the same frame; the way into the passage is ignored while
its key stays held.

- **Given** a guarded passage, **when** the player walks onto it, **then**
  the player backs off facing it, the guard steps in, says its text facing
  the player, then returns to its post facing as before.

Tests: `tests/walking/trigger_test.gd::test_a_guard_steps_in_as_the_player_backs_away_speaks_and_goes_back`

### MVE-058 The player always gets control back from a guarded passage

No room to back away: the guard speaks from its post. No guard, or one
freed on the way: the text is said all the same.

- **Given** a passage with no guard, **when** the player steps on it,
  **then** its text is said and the player is free once it closes.

Tests: `tests/walking/trigger_test.gd::test_a_player_that_cannot_back_away_hears_the_guard_from_its_post`,
`tests/walking/trigger_test.gd::test_without_a_guard_or_with_one_freed_the_text_is_said_and_the_player_freed`

## Followers

### MVE-059 A follower joins hidden on the traveller's cell and shows on the first step

It is `through`: it blocks no one.

- **Given** a follower added, **when** the player starts a step, **then**
  it shows, still on the player's old cell.

Tests: `tests/walking/followers_test.gd::test_it_waits_hidden_on_the_travellers_cell_and_shows_on_the_first_step`

### MVE-060 A follower replays its leader's last step, in the same frame and as long

The same kind of step: running, a change of level; at rest it faces its
leader.

- **Given** the player having stepped right, **when** it steps down,
  **then** the follower steps right into the cell the player left, at the
  same progress, and faces down once still.

Tests: `tests/walking/followers_test.gd::test_it_replays_the_leaders_last_step_in_the_same_frame_and_as_long`,
`tests/walking/followers_test.gd::test_processed_by_the_tree_it_keeps_to_its_leaders_step`,
`tests/walking/followers_test.gd::test_running_is_replayed_running`,
`tests/walking/followers_test.gd::test_a_change_of_level_is_replayed`

### MVE-061 Behind a ledge a follower waits, then jumps it in an arc in its leader's step time

- **Given** the player jumping a ledge, **when** it takes its next step,
  **then** the follower jumps the two cells in an arc, its shadow shown, as
  long as that step.

Tests: `tests/walking/followers_test.gd::test_a_ledge_is_waited_behind_then_jumped_in_an_arc_in_the_leaders_step_time`

### MVE-062 A slide is replayed with legs still, all down the line

- **Given** a line of two behind a player sliding on ice, **when** the
  second replays that step, **then** its walk is still.

Tests: `tests/walking/followers_test.gd::test_a_slide_is_replayed_legs_still`,
`tests/walking/followers_test.gd::test_a_slide_is_replayed_legs_still_all_down_the_line`

### MVE-063 Nothing stops a follower; its leader walks back through it

- **Given** tiles refusing followers and a character stepping into the
  follower's way, **when** the player walks on, **then** the follower still
  replays each step; the player turning back walks through it.

Tests: `tests/walking/followers_test.gd::test_nothing_stops_it_and_the_leader_walks_back_through_it`,
`tests/walking/followers_test.gd::test_a_character_in_the_way_does_not_stop_it`

### MVE-099 A follower sets off nothing it steps on

Only the traveller's steps run a trigger, a contact door or a wild
encounter; a follower's replayed step ends with none, as the reference's.

- **Given** a trigger the player has passed, **when** the follower steps
  onto it, **then** it does not go off.

Tests: `tests/walking/followers_test.gd::test_it_sets_off_no_trigger_it_steps_on`

### MVE-064 A turn, a bump or an exit door does not move a follower

- **Given** the player bumping a wall, **when** frames pass, **then** the
  follower stays where it is, facing as it was.

Tests: `tests/walking/followers_test.gd::test_a_turn_or_a_bump_does_not_move_it`,
`tests/walking/followers_test.gd::test_an_exit_door_does_not_move_it_and_a_map_leaving_does_not_take_it`

### MVE-065 A line unfolds one by one, each drawn over the next; people first, the Pokémon last

One joining waits hidden while the others walk on.

- **Given** a line of three, **when** the player takes four steps,
  **then** the first shows on the first step, the second on the next, and
  they end one cell apart.

Tests: `tests/walking/followers_test.gd::test_a_line_of_three_unfolds_step_by_step_the_first_drawn_over_the_next`,
`tests/walking/followers_test.gd::test_one_joining_leaves_the_others_walking`,
`tests/walking/followers_pokemon_test.gd::test_the_engines_pokemon_shows_its_sheet_stepping_at_the_end_of_the_line`

### MVE-066 Removed, a follower ends its step and leaves the line and the map, not freed; freed, the line closes up

- **Given** a line of two, **when** the first is freed, **then** the second
  follows the player and `line_changed` is emitted once.

Tests: `tests/walking/followers_test.gd::test_removed_it_leaves_the_line_and_the_map_unfreed`,
`tests/walking/followers_test.gd::test_removed_mid_step_it_ends_its_step_and_shows`,
`tests/walking/followers_test.gd::test_a_follower_freed_leaves_the_line_which_closes_up`,
`tests/walking/followers_test.gd::test_the_traveller_freed_first_as_the_game_quits_the_line_follows_no_one`

The traveller freed first, as the game quits, leaves the line following
no one, with no error.

### MVE-067 Out of place, a follower waits hidden on its leader's cell and level

Put elsewhere as its leader steps, it shows on the cell its leader
leaves; while a script walks it, it replays nothing, and is out of place
after.

- **Given** the player put elsewhere by a scene, **when** both stand still,
  **then** the follower is hidden on the player's cell, and shows on the
  next step.

Tests: `tests/walking/followers_test.gd::test_out_of_place_it_waits_on_its_leaders_cell`,
`tests/walking/followers_test.gd::test_waiting_on_its_leaders_cell_it_takes_its_level`,
`tests/walking/followers_test.gd::test_put_elsewhere_as_its_leader_steps_it_shows_on_the_cell_its_leader_leaves`,
`tests/walking/followers_test.gd::test_while_a_script_walks_it_it_replays_nothing_then_waits_on_its_leaders_cell`,
`tests/walking/followers_test.gd::test_a_script_taking_over_mid_replay_walks_it_at_its_own_pace`

### MVE-068 The line goes with the traveller, never with a map

A warp places it as MVE-138 says; a seam carries it on in step; a reload
keeps its places; back to the title, or a neighbour dropped, does not
take it.

- **Given** a follower one cell behind the player, **when** the map is
  loaded again, **then** the follower is on the same cell, shown, and
  steps on with the player.

Tests: `tests/walking/followers_test.gd::test_crossing_a_seam_carries_the_line_on_in_step`,
`tests/walking/followers_test.gd::test_the_line_survives_a_reload_keeping_its_places_and_the_title`,
`tests/walking/followers_test.gd::test_a_neighbour_dropped_on_a_crossing_does_not_take_the_line`,
`tests/walking/followers_test.gd::test_an_exit_door_does_not_move_it_and_a_map_leaving_does_not_take_it`

### MVE-138 After a warp the line stands behind the traveller, shown at once; between two maps outside it keeps its places

Placed as the traveller arrives, before the screen shows again, as the
reference's. By default the first follower stands one cell behind the
traveller (opposite the way it faces), facing that way, shown at once,
and steps onto the traveller's cell at its next step; the others wait
hidden under it, each showing as the one before it steps off. Where no
step leads from there to the traveller (a wall, the map's edge), the line
waits hidden on the traveller's cell, as when a follower joins. Between
two maps that are both `outside`, each follower keeps its place beside
the traveller. The filter hook
`followers_placed(how, map, why)`, `why` being `arrived`, may answer
`behind`, `kept` or `waiting`.

The line turned on again (`enabled`), as the reference makes its
followers anew: on a map `outside`, the first stands one cell behind the
traveller, shown, the others under it, where a step leads from there;
else the line waits hidden on the traveller's cell. The same hook, `why`
being `shown`, is asked `behind` outside, `waiting` inside.

- **Given** two followers, **when** the player goes through a house's
  door, **then** the first is shown one cell behind the player as it
  arrives, the second hidden under it; the next step, the first steps
  onto the player's cell and the second shows, then follows it.
- **Given** walls all around the mat, **then** the follower waits hidden
  on the player's cell.
- **Given** two followers above the player and above left, **when** the
  player goes from a map outside to another, arriving facing down,
  **then** they are above it and above left there, shown, and each steps
  on after the one it follows; from a map inside, **then** the follower
  stands above the player, facing down.
- **Given** the line hidden on the player's cell, **when** the player
  warps, **then** the first shows behind it.
- **Given** a hook answering `waiting`, **then** the follower waits
  hidden on the player's cell; the hook was asked `behind`.
- **Given** two followers and the line off, the player facing down, **when**
  the line is turned on on a map outside, **then** the first is shown
  above the player facing down, the second hidden under it; inside, or
  with a wall above the player, both wait hidden on the player's cell.
- **Given** a hook answering `behind`, **when** the line is turned on
  inside, **then** the first is shown above the player; the hook was
  asked `waiting`, with the map and `shown`.

Why: the reference repositions its followers at the end of every warp,
one cell behind the player, visible at once; the line hidden until the
first step showed the player alone at every door. Studio's doors turn
the line off for the warp and on after it, so where the reference makes
its followers anew is what shows them there.

Tests: `tests/walking/followers_test.gd::test_a_warp_shows_the_first_follower_at_once_a_cell_behind_the_traveller_the_next_under_it`,
`tests/walking/followers_test.gd::test_a_warp_with_no_way_behind_the_traveller_leaves_the_line_hidden_on_its_cell`,
`tests/walking/followers_test.gd::test_between_two_maps_outside_the_line_keeps_its_places`,
`tests/walking/followers_test.gd::test_from_a_map_inside_to_one_outside_the_line_goes_behind_the_traveller`,
`tests/walking/followers_test.gd::test_the_followers_placed_hook_may_keep_the_line_waiting_on_the_travellers_cell`,
`tests/walking/followers_shown_test.gd::test_turned_on_outside_the_first_shows_behind_the_traveller_the_next_under_it`,
`tests/walking/followers_shown_test.gd::test_turned_on_inside_the_line_waits_on_the_traveller_s_cell`,
`tests/walking/followers_shown_test.gd::test_turned_on_outside_with_no_way_behind_the_line_waits_on_the_traveller_s_cell`,
`tests/walking/followers_shown_test.gd::test_the_followers_placed_hook_says_where_the_line_turned_on_stands`

### MVE-069 `enabled` and the `followers_shown` hook keep the line off a map

- **Given** a hook saying no for the map, **when** a follower is added,
  **then** it is not on the map.

Tests: `tests/walking/followers_test.gd::test_the_hook_and_enabled_keep_the_line_off_the_map`

### MVE-070 A follower is talked to like any character

The engine's Pokémon has nothing to say; in a Studio project, see STU-094.

- **Given** a follower with a `WgTalk`, **when** the player faces it,
  **then** its talk is what is found there.

Tests: `tests/walking/followers_test.gd::test_it_is_talked_to_like_any_character`

### MVE-071 The line's Pokémon shows its form's walking picture, always stepping, leaving no prints

Form, shiny and female pick the picture; a form the species lacks is
form 0. A new Pokémon takes the place of the one following.

- **Given** Vulpix followed shiny and female, **when** it is made,
  **then** its sheet is the shiny female picture, at 6 drawings a second.

Tests: `tests/walking/followers_pokemon_test.gd::test_the_engines_pokemon_shows_its_sheet_stepping_at_the_end_of_the_line`,
`tests/walking/followers_pokemon_test.gd::test_the_form_shiny_and_female_pick_their_pictures`,
`tests/walking/followers_pokemon_test.gd::test_a_new_pokemon_takes_the_place_of_the_one_following_which_is_freed`

### MVE-072 An unknown species, or one with no walking picture, is logged and nobody follows

- **Given** a Pokémon following, **when** `missingno` is asked to follow,
  **then** an error is logged and the line is empty.

Tests: `tests/walking/followers_pokemon_test.gd::test_an_unknown_species_or_one_without_a_sheet_is_logged_and_nobody_follows`

### MVE-073 A game's scene makes the Pokémon; one whose root is no follower is logged

- **Given** a game's scene scaled 0.9, **when** a Pokémon follows, **then**
  it is that scene, dressed with the species' sheet.

Tests: `tests/walking/followers_pokemon_test.gd::test_a_games_scene_and_its_own_dressing`

### MVE-074 With `follow_party`, the party's first able to fight follows, as the party changes

Off by default; an egg or a fainted Pokémon is passed over; saved.
`pokemon_count` (1 by default) says how many follow
([MVE-119](#mve-119-the-party-s-first-pokemon_count-alive-follow-in-its-order)).

- **Given** `follow_party` on, **when** the first two fall out (an egg, a
  fainted one), **then** the third follows; all out, nobody follows.

Tests: `tests/walking/followers_pokemon_test.gd::test_following_the_party_s_first_alive_off_by_default_and_saved`

### MVE-075 The line is saved, and put back hidden on the player's cell

`enabled`, the Pokémon and the people's scenes, restored before the map;
where they stand is not saved. One made in code is not saved, and logged,
unless its `saved` is off (who made it makes it again).
A new game empties the line and turns following on.

- **Given** a friend's scene and a Pokémon following, **when** the game is
  saved and loaded, **then** both follow again, the Pokémon hidden on the
  player's cell.

Tests: `tests/walking/followers_pokemon_test.gd::test_the_part_saves_the_line_and_puts_it_back_hidden`,
`tests/walking/followers_pokemon_test.gd::test_a_new_game_empties_the_line_and_turns_following_on`,
`tests/walking/followers_pokemon_test.gd::test_the_line_is_put_back_on_the_player_s_cell_hidden`,
`tests/walking/followers_test.gd::test_followers_are_left_out_of_the_map_part`,
`tests/walking/followers_test.gd::test_a_follower_not_saved_is_left_out_with_no_word`,
`tests/save/save_test.gd::test_parts_are_restored_in_order_a_coroutine_awaited_before_the_game_is_told`

### MVE-145 Held, the line stays where it is as the player walks, until its next step once released

`followers.held`, for a script moving the followers: they replay nothing
and keep their looks (only those too many leave); a warp still places
them. Released, each stays until its leader's next step, then goes on
from the cell its leader leaves. Not saved.

- **Given** two followers held, **when** the player takes two steps,
  **then** both stay; released, they stay still, and the first is on the
  cell the player leaves at its next step.
- **Given** a line held then released with nobody having moved, **when**
  the player steps, **then** the follower steps after it.

Tests: `tests/walking/followers_test.gd::test_held_the_line_stays_as_the_traveller_walks_until_its_next_step_once_released`,
`tests/walking/followers_test.gd::test_released_with_its_leader_unmoved_it_replays_its_step`

### MVE-146 `guests`, someone else's Pokémon, follow after the party's

Those able to fight, in order; the party changing makes none of them
again. Not saved: who sets them sets them again.

- **Given** one of the party following and two guests, the first fainted,
  **when** the line is made, **then** the second guest follows after the
  party's; the game saved and loaded, the party's follows alone.

Tests: `tests/walking/followers_pokemon_test.gd::test_guests_follow_after_the_party_s_the_able_ones_and_are_not_saved`

### MVE-147 A follower told to stay on a cell stays there until its leader steps

`stay_at()`, shown, out of the line meanwhile.

- **Given** a follower behind the player, **when** it is told to stay on a
  cell apart, **then** it is there, shown, while the player stands; the
  player stepping, **then** it is on the cell the player leaves.

Tests: `tests/walking/followers_test.gd::test_told_to_stay_on_a_cell_it_stays_until_its_leader_steps`

### MVE-119 The party's first `pokemon_count` alive follow, in its order

Eggs and fainted ones passed over; 0: none. Those already following in
their place walk on; those joining wait on the player's cell. `at(index)`
is the line's follower at `index`, null past its end.

- **Given** a party of one alive, an egg, a fainted one and two alive,
  **when** `pokemon_count` is 3, **then** the three alive follow, in the
  party's order, the first still walking.
- **Given** the first fainted, **when** one follows, **then** the second
  alive does.

Tests: `tests/walking/followers_pokemon_test.gd::test_the_party_s_first_count_alive_follow_in_its_order`

Why: Better than the reference: the first alive follow; the reference
takes the first places and drops the fainted, so a fainted lead hides
the line.

### MVE-120 With `follow_chosen`, `chosen` alone follows, kept while it cannot

None follows while it is fainted, an egg or out of the party; it is kept,
and follows again once it can.

- **Given** `follow_chosen` on and a chosen Pokémon, **when** it faints,
  **then** nobody follows; healed, it follows again; out of the party and
  back, the same.

Tests: `tests/walking/followers_pokemon_test.gd::test_the_chosen_one_follows_alone_kept_while_fainted_or_away`

### MVE-121 The count, the mode and the chosen one are saved, the chosen one by its place

Restored after the party; a save made before them restores one following,
none chosen; a place past the party's end, none chosen.

- **Given** two following and the second chosen in that mode, **when** the
  game is saved and loaded, **then** the second follows alone again.

Tests: `tests/walking/followers_pokemon_test.gd::test_the_count_and_the_chosen_one_are_saved_by_its_place`

### MVE-122 Someone the traveller leads walks ahead of the line

The line follows the last of those the traveller leads, down the walkers
led one by another (`Wildgrass.walkers.lead()`), and the traveller again
once it leads no one.

- **Given** a line of two, **when** the player leads a guide, **then** the
  first follows the guide; let go, the player.

Tests: `tests/walking/followers_test.gd::test_a_walker_the_traveller_leads_walks_ahead_of_the_line`

### MVE-123 Moved by a script, its leader still, a follower stays where it was left

Its leader stepping, it goes on from the cell its leader leaves; its leader
stepping during the script, it waits on its leader's cell
([MVE-067](#mve-067-out-of-place-a-follower-waits-hidden-on-its-leader-s-cell-and-level)).

- **Given** a follower walked a cell away by a script, **when** the walk
  ends, **then** it stays there, shown; walked back, it replays its
  leader's next step.

Tests: `tests/walking/followers_test.gd::test_moved_by_a_script_its_leader_still_it_stays_where_the_script_left_it`

## The swamp

A cell's tile data `swamp` gives its depth: 1, a swamp's border; 2, the
deep swamp. As in the reference, a walker reads it from the cell it steps
or jumps into as the step starts, and keeps it until its next one. Placed
at once on a cell with no swamp (a warp, a scene), it is out of it; on a
swamp's cell, it keeps the depth it had.

### MVE-124 A swamp slows every walker, running or not, its legs at their own pace

The `movement` config's `swamp_paces` give the border's pace, then the
deep swamp's, through the same `step_pace` reckoning as running or a
bike. As in the reference, which slows a character to its speed 2 on the
border and 1 in the deep swamp (walking is 3) whatever its state, and
draws its legs by its own speed.

- **Given** a walker on the ground, **when** it walks, then runs, into
  the border, **then** both steps go at the border's pace, its legs at
  the walk's then the run's cadence; into the deep swamp, at the deep
  one's; out of the swamp, at its own again.

Tests: `tests/walking/swamp_test.gd::test_a_swamp_slows_every_walker_running_or_not_its_legs_keeping_their_pace`

### MVE-125 In a swamp, a walker's shadow does not show; its own choice is kept

As in the reference, which turns the shadow off in either swamp and back
on out of it, a shadow an event turned off itself staying off.

- **Given** a walker on the border, **when** it jumps in place, **then**
  its shadow does not show; on the ground, it does, its `shadow_shown`
  untouched.
- **Given** the player in a swamp, **when** it warps to dry ground, **then**
  its shadow shows at once.

Tests: `tests/walking/swamp_test.gd::test_in_a_swamp_its_shadow_does_not_show_and_its_own_choice_is_kept`,
`tests/walking/worn_shadow_test.gd::test_warped_out_of_a_swamp_the_player_s_shadow_shows_at_once`

Why: better than the reference, whose character warped out of a swamp has
no shadow and its slowness until its next step.

### MVE-126 The player shows `swamp` on the border, `swamp_run` running there, `sinking` in the deep swamp

The look's states, as the reference's `_swamp`, `_swamp_run` and
`_deep_swamp_sinking` sheets. The reference's `_swamp_deep` sheet is
shown by none of its states: the engine leaves it aside too. Into the deep
swamp, the sheet it came with shows until it arrives.

- **Given** a look with these sheets, **when** the player walks onto the
  border, **then** it shows `swamp`; running there, `swamp_run`; stopped,
  `swamp` again.

Tests: `tests/walking/swamp_test.gd::test_the_player_shows_its_swamp_sheets_walking_or_running`

### MVE-127 Into the deep swamp the player sinks, its drawings 3 to 0; out of it, the step waits while it rises, 0 to 3

As in the reference: arrived from elsewhere, its `sinking` sheet plays
its drawings 3, 2, 1 and 0, one each 6 ticks, and it takes no step for 24
ticks; deeper on, no new sinking. Stepping out of it, the step stays where
it starts while the sheet plays 0, 1, 2 and 3, one each 6 ticks, and goes
on the tick after. With no `sinking` sheet of its own, nothing plays.

- **Given** the player stepping from the border into the deep swamp,
  **then** under way it shows `swamp`; arrived, `sinking`, its drawings 3
  to 0 six ticks apart, waiting meanwhile, then still on 0.
- **Given** the player in the deep swamp, **when** it steps out, **then**
  for 24 ticks it shows `sinking`'s drawings 0 to 3 and stays where it
  was, then moves on.
- **Given** a look without `sinking`, **then** nothing sinks nor waits.

Tests: `tests/walking/swamp_test.gd::test_into_the_deep_swamp_it_sinks_once_arrived_its_drawings_3_to_0`,
`tests/walking/swamp_test.gd::test_out_of_the_deep_swamp_the_step_waits_while_it_rises_its_drawings_0_to_3`,
`tests/walking/swamp_test.gd::test_without_a_sinking_sheet_nothing_sinks_nor_waits`

### MVE-128 A step into the deep swamp may hold the player, for a few turns

At each step into the deep swamp, the walkers' chance (`random`, fixed by
`seed()`) holds the player with the `movement` config's
`swamp_stuck_chance`, for a number of turns picked within
`swamp_stuck_turns`: each direction pressed that it does not face only
turns it, and counts; once they are done, it walks. As in the reference,
which holds it half the time for 4 to 7 such turns.

- **Given** a chance of 1 and two turns, **when** the player steps into
  the deep swamp, **then** pressing the way it faces does nothing; up,
  then right, turn it; then it walks.
- **Given** a chance of 0, **then** it walks on at once; seeded alike,
  the walkers' chance draws alike.
- **Given** a negative pace, a chance above 1 or turns whose most is
  under their fewest, **then** each is said and set right.

Tests: `tests/walking/swamp_test.gd::test_stuck_in_the_deep_swamp_turns_it_does_not_face_free_it`,
`tests/walking/swamp_test.gd::test_the_walkers_chance_holds_the_player_as_the_config_says`,
`tests/walking/swamp_test.gd::test_the_swamp_s_config_is_checked`

## Tall grass

### MVE-076 Tall grass is drawn over the legs of whoever stands in it

A tuft names a particle of the ground, `tall_grass`, whose picture is the
tuft's bottom strip (action `tile`, from the strips' atlas source), drawn
over the walker standing in it, and a step after it has left. As in the
reference, the strip shows only with the particle: an empty tuft is drawn
whole. The engine has no tall grass of its own: a game writes its
particle.

- **Given** a particle whose picture is the tile one cell right, **when**
  shown on a tuft, **then** it shows the parting tuft, from the tufts'
  own source.
- **Given** a walker in a tuft, **when** its particle shows, **then** the
  strip of the tile the tuft shows is drawn on its cell, over the walker;
  it is still there 17 ticks after the walker left, gone at 18.

Tests: `tests/particles/tall_grass_test.gd::test_its_front_strip_is_the_tuft_s_own_over_the_walker_in_it`,
`tests/particles/tall_grass_test.gd::test_a_tile_picture_is_the_tile_its_offset_away_in_the_cell_s_own_source`,
`tests/particles/tall_grass_test.gd::test_the_front_strip_leaves_a_step_after_its_walker`

Why: the reference's tall grass is a particle of its tag; the engine's is
a particle a tile names, so a game draws its own grass. Its strip was
always shown before: it now follows the reference. Chosen 15/12/2026.

### MVE-077 A tuft rustles as a walker comes halfway into it, once at a time

Its particle waits 7 ticks, then turns the tuft through its rustle 4 ticks
a frame (action `ground_tile`) and back, as the reference's 4 ticks a
frame. Off the grass nothing rustles; a
walker whose `ground_particles` is off, or hidden, leaves it alone; a
rustle whose map is gone is dropped; one cut short puts the tuft back.

- **Given** a walker stepping into a tuft, **when** it is halfway, **then**
  the tuft goes through its rustle, its front strip too, and stands again.
- **Given** a tuft rustling, **when** a second walker steps into it,
  **then** the rustle goes on, unturned by the second.

Tests: `tests/particles/tall_grass_test.gd::test_a_walker_entering_makes_the_tuft_rustle_halfway_in_then_stand_again`,
`tests/particles/tall_grass_test.gd::test_a_tuft_rustles_once_at_a_time`,
`tests/particles/tall_grass_test.gd::test_a_cell_without_grass_never_rustles`,
`tests/particles/tall_grass_test.gd::test_a_walker_showing_no_ground_particles_or_hidden_leaves_the_tuft_alone`,
`tests/particles/tall_grass_test.gd::test_a_rustle_whose_map_is_gone_is_dropped`,
`tests/particles/tall_grass_test.gd::test_a_rustle_cut_short_puts_the_tuft_back`

Why: Better than the reference: the reference draws each rustle as a
picture over the tuft, two walkers two rustles; the engine turns the
tuft's own tile, so the strip over the walker follows the rustle, and a
second walker leaves the first's rustle whole instead of starting another
over it. Chosen 15/12/2026.

## Footprints

### MVE-078 Coming onto sand leaves a pair of prints, one foot each side, the leading foot changing each step

Sand names eight prints: one for each way and leading foot. As in the
reference, the print is the particle of the cell the walker comes onto,
chosen as its step starts, and seen as its step off that cell starts;
being put on sand, or landing a jump there, leaves one too. It lies just
above the ground layer that named it (place `ground`), black at 26 %
(action `color`); each walker has its own leading foot.

- **Given** a walker on sand, **when** it steps twice, **then** two pairs
  lie on the cells it came onto, zigzagging.

Tests: `tests/particles/prints_test.gd::test_leaving_sand_leaves_a_pair_each_side_of_the_way_above_the_ground`,
`tests/particles/prints_test.gd::test_the_leading_foot_changes_each_step_for_each_walker`

Why: the engine's own prints keep the look they had, a pair of feet
changing its leading foot; when they show now follows the reference, a
print seen as the step off its cell starts rather than halfway through
it. Chosen 15/12/2026.

### MVE-079 A print holds half a second once its walker has left, then fades, even once its walker is gone

As every particle, it fades tick by tick, in steps of 1/60 s, as the
reference's. A walker freed takes its particles to `leave`.

- **Given** a print, **when** its walker is freed, **then** it is whole at
  0.45 s, half as dark at 0.75 s, gone at 1.05 s.

Tests: `tests/particles/prints_test.gd::test_a_print_holds_for_half_its_life_then_fades_even_without_its_walker`,
`tests/particles/prints_test.gd::test_prints_gone_with_their_map_leave_at_the_next_advance`

Why: the reference never frees a character while its map stays; the
engine does (a follower put away), and a print left in sand fades as if
its walker had walked on.

### MVE-080 No prints off sand, under a jetty, or from a walker hidden, leaving none or on a bike

The tile drawn on top decides (`decides`). As in the reference, the player
on a bike leaves none in sand, and still does in snow.

- **Given** a jetty over sand, **when** a walker steps onto it, **then** no
  print is left.
- **Given** a walker whose `cycles` is on, **when** it steps onto sand,
  **then** no print is left.

Tests: `tests/particles/prints_test.gd::test_no_prints_off_sand_under_a_jetty_or_without_the_data`,
`tests/particles/prints_test.gd::test_no_prints_from_a_walker_that_leaves_none_is_hidden_or_cycles`

### MVE-081 The engine's own prints show when the game has none

The eight `footprint_<way>_<foot>` particles the game's folders lack are
the engine's own, drawn in code for the map's cells: a pair of dark ovals,
a second as the walker leaves.

- **Given** a game with its own `footprint_down_0` only, **when** the
  others are read, **then** they are the engine's, pictures twice the
  map's 16 px cells, lasting 60 ticks; the game's own stays.

Tests: `tests/particles/prints_test.gd::test_the_engine_s_own_prints_are_read_when_the_game_has_none`

### MVE-115 A tool moves a game from the former footprints and tall grass to particles of the ground

Run on a TileSet: sand (`footprints`) names the eight prints, a print, no
particle for a bike; a tuft (`front_source`, `rustle`) and the tiles it
rustles through name a tall grass particle the tool writes, one for each
strip and rustle; every tile decides its ground's particles; the former
data layers go. A `footprints` config of its own makes the game's prints
from its picture, life and darkness; none, the engine's own.

- **Given** a TileSet of sand, a tuft and a reed, **when** it is moved,
  **then** the sand names the eight prints, the tuft and its frames
  `tall_grass`, the reed `tall_grass_2`, and no print file is written.
- **Given** a config of a picture, life 2 s and darkness 0.5, **then** the
  game's prints take that picture's cells, 120 ticks, black at 50 %.

Tests: `tests/tools/migrate_ground_life_test.gd::test_sand_names_the_eight_prints_left_on_foot`,
`tests/tools/migrate_ground_life_test.gd::test_a_tuft_and_the_tiles_it_turns_through_name_its_grass_each_strip_its_own`,
`tests/tools/migrate_ground_life_test.gd::test_every_tile_decides_its_ground_and_the_former_data_go`,
`tests/tools/migrate_ground_life_test.gd::test_a_config_of_its_own_makes_the_game_s_prints_from_its_picture`

## Reflections

### MVE-082 Over water, a walker shows its picture flipped and tinted, above the water layer

It follows the drawing shown, a sprite's region too, and sways a pixel
four times a second.

- **Given** a walker standing above water, **when** frames pass, **then**
  its reflection is its current drawing upside down, pale blue, swaying.

Tests: `tests/life/reflections_test.gd::test_the_reflection_is_the_picture_flipped_and_tinted_above_the_water_layer`,
`tests/life/reflections_test.gd::test_it_sways_a_pixel_four_times_a_second`,
`tests/life/reflections_test.gd::test_a_sprite_with_a_region_and_a_walker_gone`

### MVE-083 A reflection shows only on water: cut at a bank, rising into view through a step

Only the columns over water show, the widest run winning; a column whose
water meets neither side's starts a run of its own.

- **Given** one cell of water below a walker, then a bank, **when** it is
  drawn, **then** the reflection is cut at the bank.

Tests: `tests/life/reflections_test.gd::test_a_bank_cuts_the_reflection_and_it_rises_into_view_through_a_step`,
`tests/life/reflections_test.gd::test_a_reflection_starting_in_the_water_shows_whole`,
`tests/life/reflections_test.gd::test_only_the_columns_over_water_show_and_a_flipped_picture_is_cut_its_way`,
`tests/life/reflections_test.gd::test_the_widest_run_of_columns_over_water_wins`

### MVE-084 No reflection under a jetty, off water, or for a walker hidden or that does not reflect

A walker on another map gets a new one there.

- **Given** a jetty over the water, **when** the walker stands above it,
  **then** it shows no reflection.

Tests: `tests/life/reflections_test.gd::test_no_reflection_under_a_jetty_off_water_or_for_a_walker_hidden_or_that_does_not_reflect`,
`tests/life/reflections_test.gd::test_a_walker_on_another_map_gets_a_new_reflection_there`

### MVE-117 Under the tiles, a reflection is the picture upside down about its bottom, a cell lower a level

The `reflections` config's `style` `under_tiles` draws as the reference
does: its picture turned 180° and mirrored, upside down about the bottom
of its picture, `(z-1)*32` lower at the reference's scale, one cell for
each level the walker stands on, under the lowest tile layer of its map
(the reference's z -1000), whole, untinted, still. Water need not be
marked: the tiles above hide it but through their clear pixels. Who
reflects, what turns it off and its life with its walker and map are the
`over_water` style's.

- **Given** a walker on the ground whose picture spans y 40 to 64, **when**
  it is drawn under the tiles, **then** its reflection spans 64 to 88,
  untinted, in the map's first child, one depth below its lowest layer;
  on level 1, 16 px lower.
- **Given** a walker hidden, or that does not reflect, **then** it shows
  none; back in `over_water`, it gets the over-water reflection.
- **Given** its sprite at rest 8 pixels lower (a Studio event's
  `[offset_y]`), **then** its reflection is turned about that picture's
  own bottom: 72 to 96.

Tests: `tests/life/reflections_test.gd::test_under_the_tiles_it_is_the_picture_upside_down_about_its_bottom_a_cell_lower_a_level`,
`tests/life/reflections_test.gd::test_under_the_tiles_a_picture_drawn_moved_is_turned_about_its_own_bottom`,
`tests/life/reflections_test.gd::test_under_the_tiles_a_walker_hidden_or_that_does_not_reflect_shows_none`

### MVE-118 A map entered while the `off_condition` holds shows no reflection

As the reference reads its switch 51 when a map's characters are drawn,
the condition is read as the player enters a map, for both styles: turned
on or off there, it changes nothing until the next map.

- **Given** `off_condition` `switch_51` on, **when** the switch turns off
  on that map, **then** still none; on the next map, reflections show,
  and the switch turned on there changes nothing.

Tests: `tests/life/reflections_test.gd::test_its_off_condition_is_read_as_a_map_is_entered`

### MVE-129 A walker's ground line is half the map's cell, unless the game sets it

Over water, the reflection is mirrored about it. `ground_offset` -1, its
default, follows the cell: 8 px below the walker's origin for cells of 16,
12 for 24, 16 for 32. A value the game sets, 0 included, stays as it is;
any other negative is refused, logged once, and follows the cell.

- **Given** cells of 32, **when** a walker's ground line is read, **then**
  it is 16; with `ground_offset` 5, it is 5; with -3, a problem is logged
  and it is 16.

Tests: `tests/life/cell_sizes_test.gd::test_for_cells_of_16_nothing_moves_by_a_pixel`,
`tests/life/cell_sizes_test.gd::test_for_cells_of_32_they_double`,
`tests/life/cell_sizes_test.gd::test_for_cells_of_24_they_round_to_whole_pixels`,
`tests/life/cell_sizes_test.gd::test_for_cells_of_20_the_halves_round_away`,
`tests/life/cell_sizes_test.gd::test_a_length_the_game_set_stays_0_included`,
`tests/life/cell_sizes_test.gd::test_another_negative_is_refused_logged_once_and_follows_the_cell`

## Pokémon flying

### MVE-085 A flying Pokémon beats its wings in the row of its way, above its shadow

- **Given** a flyer heading left, **when** time passes, **then** it shows
  the left row, its two wing drawings by turns, 14 px up for cells of 16,
  its shadow under it.

Tests: `tests/life/flyer_test.gd::test_its_picture_beats_its_wings_in_the_row_of_its_way_above_its_shadow`

### MVE-086 It flies straight legs within its zone, never turning back unless cornered, hovering between

A zone of one cell keeps it hovering.

- **Given** a zone of 5 × 5, **when** it flies a while, **then** each leg
  is one to three cells, straight, inside the zone, never back the way it
  came.

Tests: `tests/life/flyer_test.gd::test_it_flies_straight_legs_within_its_zone_never_turning_back_and_hovers_between`,
`tests/life/flyer_test.gd::test_cornered_in_a_corridor_it_turns_back_and_a_single_cell_keeps_it_hovering`

### MVE-087 Carried by the wind, it crosses its zone and comes back from the other side

Never stopping, its pace and its row waving; a flock of one seed keeps
its gap, each bobbing its own way.

- **Given** a flyer drifting east, **when** it passes a cell and a half
  beyond the zone, **then** it comes back a cell and a half before the
  west edge.

Tests: `tests/life/flyer_test.gd::test_carried_by_the_wind_it_crosses_its_zone_and_comes_back_from_the_other_side`,
`tests/life/flyer_test.gd::test_a_flock_of_one_seed_keeps_its_gap_each_bobbing_its_own_way`

### MVE-088 It cries near the player, never during a message, trying again soon after

- **Given** a message open as the flyer's cry comes, **when** it closes,
  **then** the cry plays a second after, at its volume.

Tests: `tests/life/flyer_test.gd::test_it_cries_over_the_player_never_during_a_message_and_tries_again_soon`

### MVE-089 Its shadow turns turquoise over water

Not over a jetty.

- **Given** a flyer over a water cell, **when** it is drawn, **then** its
  shadow is dark turquoise; over land or a jetty, translucent black.

Tests: `tests/life/flyer_test.gd::test_its_shadow_turns_turquoise_over_water`

### MVE-130 A flyer's height, shadow and bob follow the map's cell, unless the game sets them

Its picture is seven eighths of a cell above its origin and bobs an eighth
of a cell; its shadow lies three eighths of a cell below, seven eighths of
a cell wide, three eighths tall; each to whole pixels. For cells of 16:
14, 2, 6, 14 and 6 px, as ever. `lift` and `shadow_offset` -1, their
default, follow the cell; a value the game sets, 0 included, stays as it
is; any other negative is refused, logged once, and follows the cell. The
shadow takes the colour of the ground under it, where it lies.

- **Given** cells of 24, **when** a flyer is drawn, **then** its picture
  is 21 px up, bobbing 3 px, its shadow 9 px down and 22 px wide.

Tests: `tests/life/cell_sizes_test.gd::test_for_cells_of_16_nothing_moves_by_a_pixel`,
`tests/life/cell_sizes_test.gd::test_for_cells_of_32_they_double`,
`tests/life/cell_sizes_test.gd::test_for_cells_of_24_they_round_to_whole_pixels`,
`tests/life/cell_sizes_test.gd::test_for_cells_of_20_the_halves_round_away`,
`tests/life/cell_sizes_test.gd::test_a_length_the_game_set_stays_0_included`,
`tests/life/cell_sizes_test.gd::test_another_negative_is_refused_logged_once_and_follows_the_cell`,
`tests/life/cell_sizes_test.gd::test_its_shadow_s_colour_is_the_ground_s_under_the_shadow_itself`

### MVE-090 A twinkle swells and pales by turns around its scene's size and opacity

- **Given** a twinkle of size 2, **when** it beats a minute, **then** it
  goes from about 0.65 to about 1.35 of that size, and down to about 0.35
  of its opacity.

Tests: `tests/life/twinkle_test.gd::test_it_swells_and_pales_around_the_scenes_size_and_opacity`,
`tests/life/twinkle_test.gd::test_its_beat_follows_its_period`

## The place's banner

### MVE-091 A zone is found registered, else in its folder, else from a source

An unknown one is logged and null.

- **Given** Town registered, Lake in `zones/`, Sea from a source, **when**
  each is asked for, **then** each is found; `moon` is null and logged.

Tests: `tests/maps/zones_test.gd::test_zones_registered_then_the_folder_s_then_a_source_s`

### MVE-092 Arriving in a zone shows its name once the map is uncovered

The banner is off the screens' stack, under every screen, and takes no
mouse; under the title's fade, it waits for the fade to close.

- **Given** the title's fade still open, **when** the player arrives in
  Town, **then** nothing shows until the fade closes, then "Town".

Tests: `tests/maps/zones_test.gd::test_arriving_in_a_zone_shows_its_banner_once_the_map_is_uncovered`,
`tests/maps/zones_test.gd::test_under_the_titles_fade_it_waits_for_the_fade_to_close`

### MVE-093 The banner slides down, stays, then slides up

- **Given** a banner shown, **when** 0.3 s, then 2.2 s, then 0.3 s pass,
  **then** it is down, then starts up, then hidden.

Tests: `tests/maps/zones_test.gd::test_the_banner_slides_down_stays_and_slides_up`

### MVE-094 Only a new name shows; a zone without a name or data shows nothing

A new name while one shows slides it in again; a zone that shows no
banner is still the place's name.

- **Given** the player going from Town to its house, upstairs, a cave
  with no name, then back to Town, **when** each map is reached, **then**
  "Town" was shown once.

Tests: `tests/maps/zones_test.gd::test_only_a_new_name_shows_and_a_zone_without_one_shows_nothing`,
`tests/maps/zones_test.gd::test_a_zone_that_shows_no_banner_keeps_its_name_for_the_place`

Why: the reference shows the banner on each change of zone, again for
two zones of one name; the main games show it when the name changes.

### MVE-095 Crossing into a linked map of another zone shows it at once; back at the title, the next map shows it again

- **Given** Town linked to Wood, **when** the player crosses, **then**
  "Wood" shows at once.

Tests: `tests/maps/zones_test.gd::test_crossing_into_a_linked_map_of_another_zone_shows_it_at_once`,
`tests/maps/zones_test.gd::test_back_at_the_title_the_first_map_shows_it_again`

### MVE-096 A game's banner draws its own styles; a wrong scene is logged

- **Given** a game's banner, **when** the player arrives in Wood, **then**
  it is asked to draw the style `forest` with the name "Wood".

Tests: `tests/maps/zones_test.gd::test_a_games_banner_draws_its_styles_and_a_wrong_scene_is_logged`

## World maps

### MVE-101 A world map is found registered, else in its folder, else from a source; its ids in natural order

Its cells are its zones row by row; a cell outside it, or a short row's
end, is no zone. An unknown one is logged and null.

- **Given** North registered, `worldmap_10` in `world_maps/`, `worldmap_2`
  from a source, **when** the ids are asked for, **then** North, South,
  `worldmap_2`, `worldmap_10`; `moon` is null and logged once.

Tests: `tests/maps/world_maps_test.gd::test_world_maps_registered_then_the_folder_s_then_a_source_s_in_natural_order`,
`tests/maps/world_maps_test.gd::test_a_world_map_s_cells_row_by_row_none_outside`

### MVE-102 Entering a zone visits it and makes its first world map the player's

The player's world map is the one a script set, else the current zone's
first, else the first known. A map in no zone keeps the last zone; a zone
on no world map shows the first known.

- **Given** the route on North and South, **when** the player enters it,
  **then** it is visited, North is visited and the player's, South not
  visited.

Tests: `tests/maps/world_maps_test.gd::test_entering_a_zone_visits_it_and_makes_its_first_world_map_the_player_s`

### MVE-103 The player's cell is its zone's position, else the zone's first cell

The zone is the last entered that shows a banner, else the current one.
With no position, its first cell, row by row, on the world map of the last
zone entered that has one, as the reference; not found, (0, 0). On a world
map not the player's, there is no cell.

- **Given** the player in the hall (no banner) after the town, **when**
  its cell is asked for, **then** the town's first cell.
- **Given** the player in the lake (on no world map) after the cave,
  **when** its cell on North is asked for, **then** the lake's cell on
  South.

Tests: `tests/maps/world_maps_test.gd::test_the_player_s_cell_its_zone_s_position_else_its_first_cell`,
`tests/maps/world_maps_test.gd::test_the_first_cell_is_looked_for_on_the_last_world_map_entered_as_the_reference`

### MVE-104 A script's cell and world map hold until a warp

A crossing keeps them; the warp into a loaded game's map too.

- **Given** a script's cell (7, 3), **when** the player crosses into a
  linked map, **then** it holds; **when** the player warps, **then** the
  zone's cell is back.

Tests: `tests/maps/world_maps_test.gd::test_a_script_s_cell_and_world_map_hold_until_a_warp_not_a_crossing`,
`tests/maps/world_maps_test.gd::test_a_loaded_game_keeps_the_script_s_cell_through_the_warp_into_its_map`

### MVE-105 A script's markers stand by world map; taken off by picture and cell

- **Given** two stars and a flag on North, **when** the star at (1, 1) is
  taken off, **then** the other star and the flag stay.

Tests: `tests/maps/world_maps_test.gd::test_a_script_s_markers_by_world_map_taken_off_by_icon_and_cell`

### MVE-106 A species lives in the zones whose tables hold it, and where its roamer stands

Every table of the zone counts, whatever its conditions, as the reference.
The first roamer of the species found in a zone is marked spotted.

- **Given** Rattata in the route's and the cave's tables, **when** its
  cells on South are asked for, **then** the cave's two and the route's
  one, row by row.
- **Given** two Latias roaming in the cave, **when** Latias's cells are
  asked for, **then** the cave's, the first Latias spotted, the second
  not.

Tests: `tests/maps/world_maps_test.gd::test_where_a_species_lives_the_zones_whose_tables_hold_it`,
`tests/maps/world_maps_test.gd::test_a_roamer_s_zone_is_its_habitat_the_first_of_its_species_there_spotted`,
`tests/wild/roaming_test.gd::test_spot_given_a_roamer_marks_only_it`

### MVE-107 The world map that shows a species best is the one most of its zones are on

On a tie, the first seen, zones in natural order; with none, the player's.

- **Given** Rattata in the route (North, South) and the cave (South),
  **when** its best world map is asked for, **then** South.

Tests: `tests/maps/world_maps_test.gd::test_the_world_map_that_shows_a_species_best`

### MVE-108 The zones and world maps visited, the player's cell and the markers are saved

- **Given** the cave and the hall visited, a script's cell and a marker,
  **when** the game is saved and loaded, **then** all come back; a new
  game has none.

Tests: `tests/maps/world_maps_test.gd::test_saved_restored_and_reset`

### MVE-109 A species' habitat opens on the world map it lives on best, its cells shown

The cursor starts on the player's cell, on the player's world map; else
at (0, 0), no marker. With no cell on the world map shown, "Unknown Zone"
shows, even if the species lives on another.

- **Given** Rattata in the cave and the route, the player in the town on
  North, **when** its habitat opens, **then** South, its three cells, the
  cursor at (0, 0) on the cave, no marker.
- **Given** Magikarp only in the lake, on no world map, **when** its habitat
  opens, **then** North, no cell, "Unknown Zone".

Tests: `tests/maps/world_map_screen_test.gd::test_a_species_habitat_opens_on_the_world_map_it_lives_on_best`,
`tests/maps/world_map_screen_test.gd::test_a_species_living_on_no_cell_of_it_shows_unknown_zone`

### MVE-110 The next key goes to the next world map visited, round; none, it stays

The species' cells and "Unknown Zone" are shown again; the cursor goes to
the player's cell there.

- **Given** North and South visited, Zubat in the cave on South, **when**
  the key is pressed, **then** North, "Unknown Zone"; again, South.

Tests: `tests/maps/world_map_screen_test.gd::test_the_next_key_goes_to_the_next_world_map_visited_its_cells_shown_again`

### MVE-111 The cursor moves a cell within the map, naming the zone under it

A cell of no zone is "...". Moving, zooming and the next key make no
sound; the zoom halves the map, and back. An empty action does nothing.

- **Given** the cursor on the town's (1, 0), **when** right is pressed
  twice, **then** (3, 0), "Route"; right again, it stays.

Tests: `tests/maps/world_map_screen_test.gd::test_the_cursor_moves_a_cell_within_the_map_naming_its_zone_quietly`,
`tests/maps/world_map_screen_test.gd::test_the_zoom_key_halves_the_map_and_back_quietly`

### MVE-112 In a habitat, confirm and cancel sound; on the town map, they make none

Cancel closes, back to the entry; confirm does nothing.

- **Given** the town map, **when** confirm then cancel are pressed,
  **then** no sound, and it closes.

Tests: `tests/maps/world_map_screen_test.gd::test_in_habitat_cancel_and_confirm_sound_in_view_they_do_not`,
`tests/maps/world_map_screen_test.gd::test_the_entry_s_habitat_key_opens_the_world_map_on_its_species`

### MVE-135 The pointer puts the cursor on the cell under it, the map staying where it is

Over a cell of the map shown, the cursor goes there at once and the zone
under it is named, quietly; off the map, nothing. The map does not move
under the pointer, zoomed or not: only the keys move it. A click on a cell
puts the cursor there, then is the confirm key, with its sound or not as
the key's (MVE-112); in Fly's mode, on a zone one may fly to, it flies
there. The right button is cancel; the wheel does nothing.

- **Given** the town map of North centred in the area, **when** the
  pointer moves over its cell (3, 0), **then** the cursor is there,
  "Route"; off the map, it stays.
- **Given** a map larger than the area, **when** the pointer moves to its
  edge, **then** the cursor follows and the map stays; after a key moved
  it, the pointer reads the cell where the map went.
- **Given** Fly's mode, **when** the town's cell is clicked, **then** the
  screen closes, flown to the town; on the cave, no fly point, nothing.

Tests: `tests/maps/world_map_screen_test.gd::test_the_pointer_puts_the_cursor_on_the_cell_under_it_naming_its_zone`,
`tests/maps/world_map_screen_test.gd::test_on_a_map_larger_than_the_area_the_pointer_leaves_it_where_it_is`,
`tests/maps/world_map_screen_test.gd::test_a_click_on_a_cell_is_confirm_there_its_sound_as_the_key_s`,
`tests/maps/fly_test.gd::test_a_click_on_a_zone_with_a_fly_point_flies_there_elsewhere_nothing`

Why: the reference's world map takes no pointer; hover and click where
there is a cursor, as every screen of the engine. Chosen by the owner,
2026-12-20.

### MVE-113 The town map spots every roamer and shows its zone, its icon on one of its cells

The icon is centred on a cell of its zone drawn at each opening; a
Pokémon without an icon shows none. A script's markers show there, not on
a habitat; a marker without its picture is left out.

- **Given** Latias roaming the cave, **when** the town map opens, **then**
  Latias is spotted, the cave's cells shown, its icon on one of them.

Tests: `tests/maps/world_map_screen_test.gd::test_the_town_map_spots_every_roamer_and_shows_each_one_s_zone_and_icon`,
`tests/maps/world_map_screen_test.gd::test_the_town_map_shows_a_script_s_markers_the_species_habitat_does_not`

### MVE-116 The town map opens on the world map asked, else the player's

Argument `world_map`: a script's (STU-126); an id no world map has shows
the player's.

- **Given** the player in the cave, on the south, **when** the town map
  opens asked the north, **then** it shows the north; asked a world map
  that is not, the south.

Tests: `tests/maps/world_map_screen_test.gd::test_the_town_map_opens_on_the_world_map_asked_else_the_player_s`

### MVE-114 A wrong mode, or a habitat without a species, closes at once

- **Given** the mode `soar`, **when** the world map opens, **then** it
  closes.

Tests: `tests/maps/world_map_screen_test.gd::test_a_wrong_mode_or_a_habitat_without_species_closes_at_once`
### MVE-134 Fly's world map shows the zones visited with a fly point; confirm on one closes with it

Mode `fly`: the cells of each zone visited whose `fly_point` is set, in
`fly_color`; no roamer is spotted. Confirm on such a cell closes the
screen, its zone in `flown_to`; on another zone, or none, nothing.

- **Given** the town visited with a fly point, the cave visited without,
  the route not visited, **when** the fly map opens, **then** the town's
  cells only, purple; confirm on the cave and on no zone does nothing; on
  the town, it closes with the town.

Tests: `tests/maps/fly_test.gd::test_the_fly_mode_shows_the_zones_visited_with_a_fly_point_and_closes_on_one`

Why: the reference's (its town map in fly mode lists the zones visited
with a warp point).

