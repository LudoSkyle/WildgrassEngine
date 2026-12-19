# Riding

This page states what the engine does for the player's ride today (on
foot, surfing, on a bike) and the water, and why where it differs from the
reference. How to use them: the wiki's
[Surf and ride a bike](../wiki/Surf-and-ride-a-bike.md). Walking itself is
on [Moving](moving.md); the tiles on [Maps](maps.md).

## The water

### RID-001 A walker never steps onto water, a swimmer never off it

Water is a cell whose tile data `water` is on. A walker that swims
(`swims`, the player while surfing) may step onto it.

- **Given** a walker on the shore, **when** it steps toward the water,
  **then** it is refused; along the shore it goes.
- **Given** a swimmer, **when** it steps along the water, **then** it goes;
  toward the shore, it is refused. A step asked with no walker is a
  walker's: refused onto water.

Tests: `tests/ride/ride_test.gd::test_a_walker_never_steps_onto_water_and_a_swimmer_never_off_it`

### RID-002 A swimmer jumps a ledge in the water, a walker never lands in it

- **Given** a swimmer above a ledge in the water, **when** it steps down,
  **then** it jumps the ledge into the water beyond.
- **Given** a walker above a ledge whose landing is water, **when** it
  steps down, **then** it is refused.
- **Given** a swimmer beside that ledge, **when** it steps onto it
  sideways, **then** it is refused: no jump that way.

Tests: `tests/ride/ride_test.gd::test_a_swimmer_jumps_a_ledge_in_the_water_and_a_walker_never_lands_in_it`

Why: the reference lets a surfer onto a ledge cell; a ledge is only ever
jumped here, so only the jump is let through.

### RID-003 The rule is the ground's: a walker on a deck crosses over the water

- **Given** a deck over the water, **when** a walker on it walks along
  it, **then** it goes.

Tests: `tests/ride/ride_test.gd::test_a_walker_on_a_deck_crosses_over_the_water_below`

## Starting to surf

### RID-004 The action key facing water runs the `surf_event`

Nothing else answering the action key (an event, a tile's message), the
player on the ground and not surfing, facing water it could step onto: the
`ride` config's `surf_event` runs.

- **Given** `surf_event` 9, **when** the player faces the water and
  presses the action key, **then** common event 9 runs; with no
  `surf_event`, nothing.
- **Given** the player facing land, on a deck, or surfing, **when** it
  presses the action key, **then** nothing runs.

Tests: `tests/ride/ride_test.gd::test_the_action_key_facing_water_runs_the_surf_event`,
`tests/ride/ride_test.gd::test_with_no_surf_event_the_action_key_facing_water_runs_nothing`,
`tests/ride/ride_test.gd::test_the_action_key_runs_nothing_facing_land_off_the_ground_or_surfing`

### RID-005 Walking into water runs the `surf_event` only while its condition holds

The moment takes the bump: no bump sound, no `bumped` signal.

- **Given** `surf_on_bump` empty, **when** the player walks into the
  water, **then** it bumps, nothing runs.
- **Given** `surf_on_bump` a condition, **when** the player walks into the
  water, **then** it bumps while the condition fails; once it holds, the
  `surf_event` runs, without a bump.

Tests: `tests/ride/ride_test.gd::test_walking_into_water_runs_the_surf_event_only_while_its_condition_holds`,
`tests/ride/ride_test.gd::test_with_no_condition_walking_into_water_is_a_wall`

Why: the reference starts the event before its bump sound comes; a
moment is no wall.

### RID-006 A player held or walked by a script starts no moment

- **Given** the player held by an event, or walked by a route, **when** it
  is refused a step into the water, **then** nothing runs; free again, the
  moment comes.

Tests: `tests/ride/ride_test.gd::test_a_player_held_or_walked_by_a_script_starts_no_moment`

### RID-007 Surfing steps onto the water, a bike kept for the way back

- **Given** the player on a bike facing the water, **when** it surfs,
  **then** the ride is `surf`, the player swims and steps onto the water;
  landing, it is back on its bike.
- **Given** the player standing on water, **when** it surfs, **then** it
  surfs where it stands.

Tests: `tests/ride/ride_test.gd::test_surfing_steps_onto_the_water_and_keeps_the_bike_for_the_way_back`,
`tests/ride/ride_test.gd::test_standing_on_water_already_the_player_just_surfs`

Why: as the reference, no jump: the player sits on its mount on the
bank, then steps.

### RID-008 Surfing is refused with no water ahead, surfing already, or its step refused

- **Given** the player facing land, **when** it surfs, **then** it is
  refused and logged; surfing already, the same.
- **Given** the player moving, **when** it surfs, **then** it is refused
  and nothing changed: on foot, not swimming.

Tests: `tests/ride/ride_test.gd::test_surfing_is_refused_with_no_water_ahead_or_surfing_already`,
`tests/ride/ride_test.gd::test_a_surf_whose_step_is_refused_changes_nothing`

## Landing

### RID-009 A surfer walking into land opens the way and lands

Land it may stand on: the way onto that cell opens for the player only,
until its next step ends. Then the `land_event` runs; with none, the engine
lands it at its first free frame. Once the step ends on land, the player is
back on foot (or its bike).

- **Given** `land_event` 10, **when** the surfing player walks into the
  shore, **then** event 10 runs, without a bump; its step onto the shore
  goes, still surfing, and ends on foot.
- **Given** no `land_event`, **when** the surfing player walks into the
  shore, **then** the next frame it steps onto it and is back on its Acro
  Bike.
- **Given** the way open, **when** another swimmer steps there, **then**
  it is refused; once the player's next step ends, the way is shut.
- **Given** a wall on the shore, **when** the surfing player walks into
  it, **then** it bumps, nothing runs.

Tests: `tests/ride/ride_test.gd::test_a_surfer_walking_into_land_opens_the_way_and_runs_the_land_event`,
`tests/ride/ride_test.gd::test_with_no_land_event_the_engine_lands_the_player_at_its_next_free_frame`,
`tests/ride/ride_test.gd::test_the_way_out_closes_once_a_step_ends_and_lets_no_other_walker_through`,
`tests/ride/ride_test.gd::test_a_surfer_walking_into_a_wall_bumps`

Why: the reference refuses the step, then lets its event's plain step
through. One way, opened for the player only, does it without a second
rule.

### RID-046 A surfer's step through walls onto land keeps it surfing

The reference ends surfing only in the check a step makes toward land,
which a walker going through walls skips. Studio's sample takes a surfer
over its water ramps that way: through walls onto the ramp, then a jump
back into the water. Such a step ends on land still surfing; the next
step ashore not through walls lands it (RID-009).

- **Given** the player surfing through walls, **when** it steps onto the
  shore, **then** it still surfs; **when** it jumps two cells back into the
  water, **then** it lands surfing, swimming.

Tests: `tests/ride/ride_test.gd::test_a_surfer_stepping_through_walls_onto_land_and_jumping_back_in_still_surfs`

### RID-010 A surfer walking into a `water_event` cell runs its event

- **Given** `water_events` `{"waterfall": 26}`, **when** the surfing player
  walks into a waterfall, **then** event 26 runs, without a bump; with no
  event for it, it bumps.

Tests: `tests/ride/ride_test.gd::test_a_surfer_walking_into_a_waterfall_runs_its_event_or_bumps`

### RID-011 Landing is refused facing water; on land it ends surfing at once

- **Given** the surfing player facing water, **when** it lands, **then**
  it is refused and logged, still surfing.
- **Given** the surfing player on land, **when** it lands, **then** it is
  on foot at once; on foot, landing does nothing and is no fault.

Tests: `tests/ride/ride_test.gd::test_landing_is_refused_facing_water_and_on_land_ends_surfing_at_once`

Why: Studio's event 10 steps first, then leaves surfing: the step has
ended it already.

## The bikes

### RID-012 A bike is refused while surfing, and held keeps the player on it

- **Given** the player surfing, **when** it gets on a bike or off, **then**
  it is refused, still surfing; a ride that is no bike is refused, logged.
- **Given** the player on a bike and `held`, **when** it gets off, **then**
  it is refused; it may change bikes. Not held, it gets off.

Tests: `tests/ride/ride_test.gd::test_a_bike_is_refused_while_surfing_and_held_keeps_the_player_on_it`

### RID-043 Above the ground, only the player on a bike steps onto a rail, along it; off it, only onto a rail or a ramp

A rail is the tile data `rail`, its axis: a deck above the ground, as the
reference's bike rails. On the ground, the rule is the ground's.

- **Given** the player on either bike on a ramp above the ground, **when**
  it steps along the rail ahead, **then** it may; across a rail, it may
  not; along a left-right rail met at the foot of an up-down one, it may.
- **Given** the player on a rail, **when** it steps onto a ramp, **then** it
  may; onto a deck, it may not.
- **Given** another walker, or the player on foot, **when** it steps onto a
  rail, **then** it may not.

Tests: `tests/ride/rails_test.gd::test_above_the_ground_only_the_player_on_a_bike_steps_onto_a_rail_along_it`

### RID-044 On a rail the player is held on its bike and faces along it

The hold comes from where the player stands, never saved; the `held_flag`
says it. Blacking out still gets the player off (RID-035).

- **Given** the player on a bike stepping onto a rail, **when** it gets
  off, **then** it is refused, the `held_flag` set; a script clearing the
  flag is refused. Off the rail onto a ramp, it is let go.
- **Given** the player on a rail, **when** it turns across it, **then** it
  keeps its facing, a step that way refused; along it, or toward a ramp, it
  turns. Tapped or held across through its input, it never turns.
- **Given** a game loaded with the player on a rail on a bike, **then** it
  is held; `held` is not.
- **Given** the player on a rail, **when** it blacks out, **then** it is off
  its bike.

Tests: `tests/ride/rails_test.gd::test_on_a_rail_the_player_is_held_on_its_bike_and_the_flag_says_so`,
`tests/ride/rails_test.gd::test_on_a_rail_the_player_faces_along_it_or_toward_a_ramp`,
`tests/ride/rails_test.gd::test_tapped_or_held_across_a_rail_the_player_s_input_never_turns_it`,
`tests/ride/rails_test.gd::test_saved_on_a_rail_the_hold_comes_back_from_where_the_player_stands`,
`tests/ride/rails_test.gd::test_blacking_out_on_a_rail_gets_the_player_off_its_bike`

### RID-045 Hopping, the Acro Bike hops onto a rail any way, facing along its own

- **Given** the player hopping on a rail, **when** a way across it is
  pressed toward another rail, **then** it hops onto it, still facing along
  its rail; along it, it hops on; toward a deck, it neither hops nor steps.

Tests: `tests/ride/rails_test.gd::test_hopping_the_acro_bike_hops_onto_a_rail_any_way_facing_along_its_own`

## The ride in the game

### RID-013 The ride is a story term

- **Given** the player on foot, **when** `ride:` is checked, **then** it
  holds; on a bike, `ride:bike` holds and `ride:` does not.

Tests: `tests/ride/ride_test.gd::test_the_ride_is_a_story_term`

### RID-014 The ride is saved, an unknown one is on foot

- **Given** a saved ride surfing, on a bike before, held, **when** it is
  restored, **then** it is the same and the player swims; a new game, on
  foot, not swimming.
- **Given** a saved ride that is unknown, **when** it is restored, **then**
  the player is on foot, logged.

Tests: `tests/ride/ride_test.gd::test_the_ride_is_saved_and_an_unknown_one_is_on_foot`

### RID-015 A warp onto land ends surfing

- **Given** the player surfing, **when** it arrives on water, **then** it
  still surfs; on land, it is on foot.

Tests: `tests/ride/ride_test.gd::test_a_warp_onto_land_ends_surfing_and_onto_water_keeps_it`

### RID-016 Surf from the party is usable only facing water it can reach

The party screen asks the `map_move_usable` filter hook; the ride answers
for the move whose map use is the `surf_event`.

- **Given** the player facing land, **when** Surf is chosen in the party,
  **then** "It won't have any effect.", the screen stays open; facing the
  water, it closes and the event runs.
- **Given** another move, **when** it is chosen, **then** the ride lets it.

Tests: `tests/ride/ride_test.gd::test_surf_from_the_party_is_usable_only_facing_water_it_can_reach`,
`tests/party/party_screen_test.gd::test_a_map_move_the_hook_refuses_has_no_effect_and_the_screen_stays`

### RID-017 The `ride` command changes the ride

- **Given** the command with `bike`, empty, `surf`, then `land`, **when**
  each runs, **then** the ride follows.

Tests: `tests/ride/ride_test.gd::test_the_ride_command_changes_the_ride`

### RID-018 The `bump` filter hook takes the traveller's bump only, once a push

- **Given** a `bump` handler taking every bump, **when** the traveller
  walks into a wall twice in a push, **then** it is asked once and no
  `bumped` is sent; another walker bumps as before.

Tests: `tests/walking/walker_test.gd::test_the_bump_hook_takes_the_traveller_s_bump_only_and_once_a_push`

## How the player rides

### RID-019 Riding, the player goes at its ride's pace and never runs

The `ride` config's `paces` answer the `step_pace` filter hook for the
player only; `can_run` says no while it rides. A ride the config leaves
out walks.

- **Given** the player surfing, **when** its pace is asked, running or
  not, **then** it is the surf's 7.5 cells a second; another walker keeps
  its own, and may run.
- **Given** the player on the bike, **then** 15; the bike left out of
  `paces`, the walk's.

Tests: `tests/ride/ride_look_test.gd::test_riding_the_player_goes_at_its_ride_s_pace_and_never_runs`

### RID-020 Riding, the player holds its ride's time before a step

The `hold_seconds` filter hook gives the player input's hold before a step
(a shorter tap only turns); the ride answers with its config's
`hold_seconds`.

- **Given** the player surfing, then on the bike, **when** the hold is
  asked, **then** 0.1, then 0.083; a ride left out keeps the movement's.
- **Given** the player on the bike holding a direction 0.09 s, **when** it
  advances, **then** it steps, never running, though the walk's hold is
  0.12.

Tests: `tests/ride/ride_look_test.gd::test_riding_the_player_holds_its_ride_s_time_before_a_step`,
`tests/ride/ride_look_test.gd::test_the_input_asks_the_hold_and_the_run_of_the_ride`

### RID-021 The surfing player bobs, but not stepping ashore

The surfing player's picture moves by `surf_bob`, one value every
`bob_seconds`, as the reference's mount rocks. Not while the way ashore is
open, nor on foot.

- **Given** the player on foot, **then** it does not move.
- **Given** it surfing, **when** time passes, **then** it is lifted by
  each value in turn.
- **Given** it stepping ashore, **then** it is still.

Tests: `tests/ride/ride_look_test.gd::test_the_surfing_player_bobs_but_not_stepping_ashore_and_on_foot_is_still`

### RID-022 No shadow shows under a swimmer

- **Given** a swimmer jumping in place, then a ledge in the water, **when**
  it is in the air, **then** its shadow stays hidden; on foot, a jump shows
  it.

Tests: `tests/ride/ride_look_test.gd::test_no_shadow_shows_under_a_swimmer_jumping_a_ledge`

### RID-023 The followers hide while riding

As the reference, nothing follows a player surfing or on a bike; on foot
again, they are back behind it.

- **Given** a follower beside the player, **when** the player gets on the
  bike, **then** the line is off the map; off the bike, back beside it.

Tests: `tests/ride/ride_look_test.gd::test_the_followers_hide_while_riding_and_show_again_on_foot`

### RID-024 The look shows the ride's sheet, a bike standing its stop one

The player's look state is the ride's while it surfs or moves on a bike,
`<ride>_stop` while a bike stands. A missing `_stop` sheet falls back to
the ride's, a missing ride's to the walk's. Surfing has one state, as
walking has: a sheet a list set stays while the player swims.

- **Given** a look with `surf`, `bike`, `acro_bike` and `acro_bike_stop`,
  **when** the player surfs, stands on the bike, stands on the Acro Bike,
  steps on it, then gets off, **then** the sheets shown are `surf`,
  `bike`, `acro_bike_stop`, `acro_bike`, `walk`.

- **Given** a sheet set while surfing, **when** the player swims a step,
  **then** it stays.

Tests: `tests/ride/ride_look_test.gd::test_the_look_shows_the_ride_s_sheet_a_bike_standing_its_stop_one`,
`tests/ride/ride_look_test.gd::test_a_sheet_set_while_surfing_stays_as_the_player_swims`

### RID-025 A ride's music plays instead of each map's until it ends

The audio's `map_role` is the ride: the config's `surf`, `bike` or
`acro_bike` sound plays instead of each map's music, on each arrival too
(the reference keeps it across warps). A role with no music the engine
can play changes nothing: the map's, or the music an event played, goes
on.

**Why** the map's music then, where the reference plays nothing: a game
with no ride music keeps its map's, as the owner chose.

- **Given** the surf role set on a map, **when** the player warps, **then**
  the surf music goes on; cleared, the map's plays.
- **Given** the bike role with a missing sound, **then** each map plays
  its own; set or cleared over the music an event played, it leaves it.
- **Given** the surf role, **when** the bike role with a missing sound
  replaces it, **then** the map's music plays, as cleared.
- **Given** the role cleared on a map that keeps the music playing,
  **then** the music under the role comes back: the last map's own.

- **Given** the player surfing, on foot, then on the bike, **then** the
  audio's `map_role` is `surf`, empty, then `bike`.

Tests: `tests/ride/ride_look_test.gd::test_the_ride_s_music_role_follows_the_ride`,
`tests/audio/places_test.gd::test_a_role_s_music_plays_instead_of_each_map_s_until_it_is_cleared`,
`tests/audio/places_test.gd::test_a_role_with_no_music_the_engine_plays_leaves_the_map_s`,
`tests/audio/places_test.gd::test_a_role_with_no_music_leaves_the_music_an_event_played`,
`tests/audio/places_test.gd::test_a_role_cleared_on_a_map_keeping_the_music_gives_back_the_one_under`

## The field move bar

### RID-026 The bar shows the Pokémon crossing a band with its cry, and closes

The screen `field_move` shows a party Pokémon using a move on the map, as
the reference's: a band fades in, the front picture slides in from the
right, eased, cries as it stops, waits, slides out to the left; the band
fades out and the screen closes by itself. Its steps are its exported
times; a step of no length is done at once. It takes every key.

- **Given** the bar open for a Pokémon, **when** time passes, **then** the
  band fades in, the picture crosses, one cry as it stops in the middle,
  the band fades out, and it closes.
- **Given** times of 0, **then** those steps are done at once.
- **Given** no Pokémon, **then** it closes at once.

Tests: `tests/party/field_move_screen_test.gd::test_the_pokemon_crosses_a_band_cries_as_it_stops_and_the_bar_closes_by_itself`,
`tests/party/field_move_screen_test.gd::test_its_steps_take_the_times_a_game_gives_none_done_at_once`,
`tests/party/field_move_screen_test.gd::test_with_no_pokemon_the_bar_closes_at_once`,
`tests/party/field_move_screen_test.gd::test_the_bar_takes_every_key_while_it_shows`

### RID-027 The `field_move` command shows the bar for a party Pokémon

The game's event chooses the Pokémon (Studio's script word picks the one
used from the party, else the first knowing the move); the command shows
the bar for the one at `index`, or at the index a story value holds.

- **Given** the value `party_chosen` at 1, **when** the command reads it,
  **then** the bar shows the second Pokémon and the list waits until it
  closes.
- **Given** no value named, **then** the one at `index`.
- **Given** no Pokémon at the index, **then** it is logged and the list
  goes on.

Tests: `tests/party/field_move_screen_test.gd::test_the_command_shows_the_bar_for_the_party_pokemon_chosen_and_the_list_waits`,
`tests/party/field_move_screen_test.gd::test_the_command_shows_the_bar_for_the_pokemon_at_its_index`,
`tests/party/field_move_screen_test.gd::test_with_no_pokemon_at_the_index_the_command_logs_and_the_list_goes_on`

## Rapids

### RID-028 A current pushes a walker its way, facing it, until it is off it

A cell's tile data `current` (a direction) pushes a walker that ends a step
on it, as ice slides it: the next step goes the current's way, facing it,
at the walker's pace; off every current and ice, it stops. A walker that
does not slide stays; one pushed into what stops it stays on the current.
A slide brings no wild Pokémon, as on ice; a wanderer never steps onto a
current.

- **Given** the player surfing above a current down then one left, **when**
  it steps down, **then** it slides down, then left off them, facing down,
  down, left: three steps.
- **Given** a current pushing into the shore, **then** the player stays on
  it, facing its way, and swims off as it likes.

Tests: `tests/ride/rapids_test.gd::test_a_current_pushes_its_way_facing_it_until_off_it`,
`tests/ride/rapids_test.gd::test_a_current_into_what_stops_a_walker_leaves_it_there`,
`tests/ride/rapids_test.gd::test_a_walker_that_does_not_slide_stays_on_a_current`,
`tests/walking/characters_test.gd::test_a_swimming_wanderer_never_steps_onto_a_current`

### RID-029 While `current_turns` holds, the player pushed turns a quarter left each cell

The `slide_facing` filter hook gives the facing of a walker pushed by a
current; the ride's turns the player a quarter left at each cell while the
config's `current_turns` condition holds (the reference's switch 54).

- **Given** `current_turns` `switch_54` on, **when** the player slides
  down then left, **then** it faces down, right, then up; another walker
  faces the way; the switch off, the player does too.

Tests: `tests/ride/rapids_test.gd::test_while_its_condition_holds_the_player_turns_a_quarter_left_each_cell`

## The bikes

### RID-030 No bike enters a `no_bike` cell; landing on one leaves the bike

The player on a bike never steps onto a cell whose tile data `no_bike` is
on (tall grass, swamps); on foot, it and every other walker do. Landing
from the water onto one, the bike kept across the water is left: the
player is on foot.

- **Given** mud ahead, **when** the player on the Acro Bike walks into it,
  **then** it is refused; another walker steps on it; off the bike, the
  player does too.
- **Given** the player surfing from its bike, **when** it lands on mud,
  **then** it is on foot.

Tests: `tests/ride/bikes_test.gd::test_a_bike_never_enters_mud_a_walker_does`,
`tests/ride/bikes_test.gd::test_landing_from_the_water_onto_mud_leaves_the_bike`

### RID-031 A warp where `bike_condition` fails gets the player off, unless held

`can_ride()` is true when not surfing and the config's `bike_condition`
holds (empty: anywhere). The player arriving by a warp where it fails gets
off its bike, unless `held`.

- **Given** `bike_condition` `outdoors`, **when** the player on the bike
  arrives with it on, or held, **then** it stays on; with it off and not
  held, **then** it is on foot.
- **Given** no condition, **then** a bike may be ridden; surfing, never.

Tests: `tests/ride/bikes_test.gd::test_a_warp_where_the_bike_condition_fails_gets_off_unless_held`

Why: Better than the reference: on such a warp it replays the bike item's
common event, a toggle that, held on the bike, says the item cannot be
used there. Here the player gets off without a word, or stays held; and
the condition is the place's alone (Studio's `switch_20|switch_21`, flying
or digging allowed), the item's own counting the bike ridden.

### RID-032 A slope pushes a walker down it, unless on the bike pressing up

A cell's tile data `slope` (the way down) pushes a walker that slides down
it, step by step until off it, facing down, at its pace: one ending a step
on it, or standing on it (that one facing as it did for the first step).
The `slope_holds` filter hook may hold a walker there: the ride holds the
player on the bike (not the Acro Bike) pressing the way up, decided at each
step and while it stands. A walker that does not slide stays; one pushed
into what stops it stays and walks away as it likes. Rapids' turning is no
slope's.

- **Given** a slope, **when** a walker steps up onto it, **then** it slides
  back down, facing up then down.
- **Given** the player on the bike pressing up, **then** it climbs the
  slope and stands on it; let go, it slides down.
- **Given** the Acro Bike, or another way pressed, **then** it slides down.
- **Given** a wall below a slope, **then** the player on it walks away.

Tests: `tests/ride/bikes_test.gd::test_a_walker_stepping_onto_a_slope_slides_down_it_facing_down`,
`tests/ride/bikes_test.gd::test_a_walker_that_does_not_slide_stands_on_a_slope`,
`tests/ride/bikes_test.gd::test_on_the_bike_pressing_the_way_up_the_player_climbs_and_stays`,
`tests/ride/bikes_test.gd::test_the_acro_bike_or_another_way_pressed_slides_down`,
`tests/ride/bikes_test.gd::test_a_walker_pushed_into_a_wall_below_a_slope_still_walks_away`

### RID-033 A cracked floor stepped on becomes a hole the slow player falls through

The player walking by its own input onto a cell whose tile data
`cracks_to` (an offset in its atlas) is set turns it into that tile at
once (`WgTilesService.turn_tile()`: every tile of the cell setting it,
its tag and its picture both). At the step's end it falls, running
the config's `hole_event`: into a hole (tile data `hole`) there already,
or one the floor became if its pace was under `hole_pace`. Standing on a
hole with no way pressed, it falls, once until it steps or arrives again.
Falling, it is held still that frame: no wild Pokémon comes out. A script
walking it cracks nothing; with no `hole_event`, none falls.

- **Given** a cracked floor, **when** the player walks onto it, **then** it
  is a hole at once and the hole event runs at the step's end, once.
- **Given** the bike, **then** it crosses the cracked floor, leaving
  holes; back onto one, it falls.
- **Given** the player stopped on a hole, no way pressed, **then** it
  falls once; arrived again, again.

Tests: `tests/ride/bikes_test.gd::test_walking_onto_a_cracked_floor_makes_a_hole_the_slow_player_falls_through`,
`tests/ride/bikes_test.gd::test_the_bike_crosses_a_cracked_floor_but_falls_into_a_hole_already_one`,
`tests/ride/bikes_test.gd::test_standing_on_a_hole_with_no_way_pressed_the_player_falls_once`,
`tests/ride/bikes_test.gd::test_a_player_held_cracks_nothing_and_no_event_no_fall`,
`tests/ride/bikes_test.gd::test_turn_tile_turns_the_top_tile_setting_the_data_only`,
`tests/ride/bikes_test.gd::test_turn_tile_turns_every_tile_of_the_cell_setting_the_data_tag_and_picture`

### RID-037 `hole_warp()` takes the player below a map's holes; `tread()` lets it fall where it lands

The `ride` config's `hole_warps` names, for a map (its id or its number in
the `map` config's `numbers`), the map below and an offset, as the
reference's falling holes. `hole_warp()`, which the hole event calls,
takes the player onto its cell there, counted from the map's origin and
moved by the offset, facing as it faces, with no transition; onto the
same map, the map is not built again, its holes kept. With no entry, or
no map below (logged), nothing moves. `tread()`, called where it lands,
treads the cell as a step of its own: a cracked floor turns; the player
falls into a hole already there, or into the one the floor became if its
pace at rest (its ride's, else its walking pace) is under `hole_pace`.
An entry that is not a map and two offsets is logged and left out.

- **Given** map 7's holes leading 5 cells down it, **when** the player
  falls, **then** it is there on the same map, a hole made before kept.
- **Given** the cave's holes leading to another map by id, **then** the
  player lands on its cell there moved by the offset.
- **Given** a slow player landing on a cracked floor, **when** it treads,
  **then** the floor is a hole and it falls, once; on the bike, the floor
  turns and it does not; on a hole, it falls whatever its pace.

Tests: `tests/ride/holes_test.gd::test_down_the_holes_of_a_map_by_its_number_onto_the_same_map_not_built_again`,
`tests/ride/holes_test.gd::test_down_the_holes_of_a_map_by_its_id_onto_another`,
`tests/ride/holes_test.gd::test_no_holes_named_or_no_map_below_nothing_done`,
`tests/ride/holes_test.gd::test_treading_a_cracked_floor_turns_it_the_slow_player_falling_once`,
`tests/ride/holes_test.gd::test_on_the_bike_treading_a_cracked_floor_turns_it_but_a_hole_already_one_lets_it_fall`,
`tests/ride/holes_test.gd::test_a_player_with_a_walking_pace_of_its_own_as_fast_as_the_bike_does_not_fall`,
`tests/ride/holes_test.gd::test_hole_warps_want_a_map_and_two_offsets`

### RID-034 The `bike_flags` say the bike ridden, the `held_flag` the hold; a script setting them rides

The ride keeps the `ride` config's flags as it changes: each bike's flag
on while the player rides it, the `held_flag` while `held`. A script
setting a bike's flag gets the player on it; clearing it, off it; setting
the held flag holds it. Refused (surfing, held), the flags say the ride
again. A flag of no bike, or empty, is logged and left out.

- **Given** the flags, **when** the player gets on the bike then the Acro
  Bike, **then** each flag in turn; the bike's cleared on the Acro Bike
  changes nothing; the Acro Bike's cleared gets it off; the bike's set
  gets it on.
- **Given** the player surfing, **when** a script sets a bike's flag,
  **then** it surfs on, the flag off.
- **Given** the held flag set, **then** the player is held and a bike's
  flag cleared is set again; released, the flag is off.

Tests: `tests/ride/bikes_test.gd::test_the_bike_flags_say_the_bike_ridden_and_a_script_setting_them_rides_it`,
`tests/ride/bikes_test.gd::test_the_held_flag_is_held_and_keeps_the_player_on_its_bike`,
`tests/ride/bikes_test.gd::test_bike_flags_name_bikes_and_flags`

### RID-035 Blacking out gets the player off its bike, held or not

On the `blacked_out` hook (BTL-106), the ride gets the player off the
bike or the Acro Bike, even held on it, its hold kept, as the
reference's. Surfing is left to the warp sending the player back.

- **Given** the player on the bike, then the Acro Bike, held, **when** it
  blacks out, **then** it is on foot, still held.
- **Given** the player surfing, **when** it blacks out, **then** it still
  surfs.

Tests: `tests/ride/bikes_test.gd::test_blacking_out_gets_the_player_off_its_bike_held_or_not_surfing_left_as_it_is`

### RID-036 On a bike the player leaves no prints in sand

As in the reference, the player on a bike or the Acro Bike leaves no
footprints in sand: on one, its `cycles` is on, and sand's particles are
for no bike (`no_bike_particle`). Its `prints` is left as it is: the snow
keeps its prints.

- **Given** the player, **when** it gets on the bike, then on the Acro
  Bike, **then** its `cycles` is on; off it, or surfing, off.
- **Given** a player whose `prints` is off, **when** it rides then gets
  off, **then** its `prints` stays off.

Tests: `tests/ride/bikes_test.gd::test_on_a_bike_the_player_cycles_its_prints_as_they_were`

## The Acro Bike

### RID-038 The run action held rears the player up on the Acro Bike, held still; released, it comes down

As the reference's B: on the Acro Bike, the player standing with the
movement's `run` action held rears up onto its back wheel (`wheelie`
`rising`, then `up`), held still `wheelie_seconds`; released, standing,
not hopping nor in the air, it comes down the same way (`lowering`, then
`""`). Riding, the `step_taken` hook (MVE-097) does the same at the next
cell: that step is taken, the player held still there. On the bike, the action does nothing. Off the Acro Bike (a
black-out), all ends and the player is let go.

- **Given** the Acro Bike, **when** run is held, **then** the player is
  held still 0.4 s, then up; released, held still 0.4 s, then down.
- **Given** the player held by a talk, or on the bike, **when** run is
  held, **then** no wheelie.
- **Given** the player rearing up, **when** it blacks out, **then** no
  wheelie and it is let go.
- **Given** the player riding right, **when** run is pressed, **then** it
  rears up at the next cell, held there, then rides on in a wheelie;
  released, it comes down at the next cell.

Tests: `tests/ride/acro_bike_test.gd::test_the_run_action_held_rears_the_player_up_held_still_released_it_comes_down`,
`tests/ride/acro_bike_test.gd::test_blacking_out_mid_wheelie_lets_the_player_go`,
`tests/ride/acro_bike_test.gd::test_riding_on_the_run_action_rears_up_at_the_next_cell_and_comes_down_at_another`,
`tests/ride/acro_bike_test.gd::test_at_a_cell_ridden_onto_the_run_action_released_brings_the_player_down`,
`tests/ride/acro_bike_test.gd::test_no_trick_while_a_screen_is_open_or_a_warp_runs`

### RID-039 Held still in a wheelie, the player hops in place, then each `hop_every`; hopping, a way pressed hops

Still and held `hop_wait` (the reference's 35 frames), the player hops in
place for `hop_seconds[0]`; then, the action held, again each `hop_every`
on the ground, but on ice, a current or a slope. Once it hops, the
`step_taken` hook (MVE-097) turns its steps into hops after `hop_every` on
the ground: a cell where a step could go, two over a ledge it may jump;
onto ice, a current or a slope, into a wall, or not hopping, it steps.
Standing with the action released, it hops no more. Nothing of this while
a screen is open, a warp runs, a script walks the player or something
holds it. A hop is no step: no wild Pokémon comes out; a hop in place
sets off nothing under the player (`WgWalker.jump_by`), a hop onto a cell
does; a hop onto a cracked floor turns it and the player falls (RID-033).
A hop onto a cell of another level (a ramp) is a step.

- **Given** a wheelie, **when** held 0.41 s, **then** no hop; at 0.51 s, a
  hop in place of 0.2 s; landed, the next after 0.1 s.
- **Given** ice, **when** a wheelie is held 1 s, **then** no hop in place.
- **Given** the player hopping, Right pressed, **then** it waits on the
  ground, then hops to the next cell; Down over a ledge, two cells; onto
  ice or into a wall, it steps; on the bike again, it steps at once.
- **Given** the player hopping, walled to the right, **when** Up is
  pressed too, **then** it hops up.
- **Given** a current, a slope, **then** no hop in place; a ramp ahead, a
  step.
- **Given** triggers under the player and on the next cell, **when** it
  hops in place, then onto the next cell, **then** only the next one
  reacts.
- **Given** a cracked floor ahead, **when** the player hops onto it,
  **then** it is a hole and `hole_event` runs.
- **Given** a screen open or a warp, **when** run is held, **then** no
  wheelie nor hop.

Tests: `tests/ride/acro_bike_test.gd::test_held_still_in_a_wheelie_it_hops_in_place_then_again_each_hop_every`,
`tests/ride/acro_bike_test.gd::test_no_hop_in_place_on_ice`,
`tests/ride/acro_bike_test.gd::test_hopping_a_way_pressed_hops_a_cell_once_it_waited_on_the_ground`,
`tests/ride/acro_bike_test.gd::test_hopping_it_goes_two_over_a_ledge_and_steps_onto_ice_or_into_a_wall`,
`tests/ride/acro_bike_test.gd::test_hopping_a_new_way_pressed_hops_though_the_way_faced_is_walled`,
`tests/ride/acro_bike_test.gd::test_no_hop_in_place_on_a_current_or_a_slope_and_a_ramp_ahead_is_stepped_onto`,
`tests/ride/acro_bike_test.gd::test_a_hop_in_place_sets_off_nothing_under_the_player_a_hop_onto_a_cell_does`,
`tests/ride/acro_bike_test.gd::test_a_hop_onto_a_cracked_floor_turns_it_the_player_falling_through`

### RID-040 A hop spot is hopped onto, hops the player by itself and holds it on the bike

A hop spot (tile data `hop`) is hopped onto on the ground, solid or not.
Standing on it on the Acro Bike, the player hops in place each
`hop_every`, the action held or not, and is held on the bike:
`holding()` is true and the `held_flag` on, a script clearing it refused,
`get_off()` refused. Hopped off it, it is let go. The hold is the spot's,
not `held`: it is not saved. On the bike, a spot does nothing.

- **Given** the player hopping beside a solid spot, **when** Right is
  pressed, **then** it lands on it, held, hopping by itself; hopped back
  off, let go, and it may get off.
- **Given** the bike on a spot, **then** no hold and no hop.

Tests: `tests/ride/acro_bike_test.gd::test_a_hop_spot_is_hopped_onto_holds_the_player_and_hops_it_by_itself`,
`tests/ride/acro_bike_test.gd::test_a_hop_spot_holds_no_one_on_the_bike_and_the_hold_is_not_saved`

### RID-041 The look shows the wheelie, its four drawings played rearing up and back down

The look's state is `wheelie_start` while the player rears up or comes
down, its four drawings played across `wheelie_seconds` on the row it
faces (backwards coming down), and `wheelie` once up. A look with no
`wheelie_start` sheet shows the `wheelie` one, no drawing played; with no
`wheelie` sheet, the `acro_bike` one.

- **Given** the sheets, **when** run is held, **then** `wheelie_start`
  shows drawings 0, 1, 2, 3, 0.1 s each, then `wheelie`; released,
  `wheelie_start` from drawing 3, then `acro_bike`; off the bike while
  rearing up, the drawings stop and it walks.

Tests: `tests/ride/ride_look_test.gd::test_the_look_shows_the_wheelie_its_drawings_played_rearing_up_and_back_down`,
`tests/ride/ride_look_test.gd::test_a_look_with_no_wheelie_sheets_shows_the_acro_bike_s`,
`tests/ride/ride_look_test.gd::test_with_no_rearing_sheet_of_its_own_no_drawings_play`

### RID-042 The Acro Bike's times cannot be negative; `hop_seconds` wants three

- **Given** `hop_wait` -1 and `hop_seconds` [0.2, 0.3], **when** the
  config is read, **then** two problems, `hop_wait` 0 and the reference's
  hops; `hop_seconds` [0.2, 0, 0.3], one, the reference's hops.

Tests: `tests/ride/acro_bike_test.gd::test_the_acro_bike_s_times_cannot_be_negative_and_hops_want_three`
