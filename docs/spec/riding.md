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
