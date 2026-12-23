# Event scripts

This page states what the engine does for event scripts today, and why
where it differs from the reference: a script and its words, how a map's
scripts are compiled, the characters' emotions, sheets, leaders and paths a
script reaches, quests, and what a Studio project's events and scripts
become, its words and its `$user_data` among them. How to use them: the
wiki's [Write an event script](../wiki/Write-an-event-script.md),
[Show an emotion](../wiki/Show-an-emotion.md),
[Set up a quest](../wiki/Set-up-a-quest.md) and
[Write Studio's scripts by hand](../wiki/Studio-Write-scripts-by-hand.md).
An event, its list and its commands are on [Events](events.md).

## Scripts

### SCR-001 A script runs its lines with the engine's words, and its list waits for it

Its list's scripts share one memory.

- **Given** a script setting a flag, a value and its own local switch B,
  **when** its list runs, **then** each is set.
- **Given** a script that waits 0.3 s then sets a flag, followed by one
  reading the first's memory, **when** they run, **then** the second
  runs after the wait and reads it.

Tests: `tests/events/scripts_test.gd::test_a_script_runs_its_lines_with_the_engine_s_words`,
`tests/events/scripts_test.gd::test_the_list_waits_for_its_script_and_its_scripts_share_their_memory`

### SCR-002 A script condition answers with the engine's words; an answer neither true nor false is false

- **Given** `42` as a condition, **when** it is asked, **then** it is
  false and "not true or false" is logged.

Tests: `tests/events/scripts_test.gd::test_a_script_condition_answers_with_the_engine_s_words`

### SCR-003 A script that does not compile is logged once with its place, and skipped

A condition that does not compile is false.

- **Given** a list whose first script does not compile, **when** it runs,
  **then** "Event1 page 1, command 1: its script does not compile" is
  logged once and the next command runs.

Tests: `tests/events/scripts_test.gd::test_a_script_that_does_not_compile_is_logged_once_with_its_place_and_skipped`

### SCR-004 A message asked for in a script is said once it ends, the list waiting until it is read

- **Given** `say_after("Hi, {who}!", …)` then a flag, **when** the script
  runs, **then** the flag is set at once, then "Hi, Ann!" is said and the
  list waits for it.

Tests: `tests/events/scripts_test.gd::test_a_message_asked_for_after_a_script_is_said_once_it_ends_the_list_waiting`

### SCR-060 What a script asks to do after it is done once it ends, in turn, the list waiting

A word prepares a battle the list plays once the script ends, after its
messages, as the reference's interpreter gives the hand back before the
battle starts: what the script sets after the word still applies to it.

- **Given** `do_after(wait.bind(0.3))`, `do_after(set_flag.bind(…5))`,
  then switch 3 set, then a command setting switch 4, **when** the script
  runs, **then** switch 3 is set at once, switch 5 only after the wait,
  and the list goes on to switch 4 only after both.
- **Given** a first action ending the list (a battle lost that sent the
  player back), then one setting switch 5, **then** switch 5 stays off.

Tests: `tests/events/scripts_test.gd::test_what_a_script_asks_to_do_after_it_is_done_once_it_ends_in_turn_the_list_waiting`,
`tests/events/scripts_test.gd::test_once_its_list_ended_what_a_script_asked_to_do_after_is_not_done`

### SCR-005 A script prepares the choices the next message asks

- **Given** `next_message_asks(["A", "B", "C"], …)` then "Which?",
  **when** the second is taken, **then** its index is given; with a
  cancel answer, cancel takes it; the message after asks nothing.

Tests: `tests/events/messages_test.gd::test_a_script_prepares_choices_the_next_message_asks`

### SCR-006 A project names its script context; a wrong one is logged

- **Given** the setting naming a context with `greet()`, **when** a
  script calls it, **then** it runs; a script not extending
  `WgScriptContext` is logged and the engine's words are used.

Tests: `tests/events/scripts_test.gd::test_the_project_s_context_gives_its_own_words_a_wrong_one_is_logged`

### SCR-007 A route's step runs its script, its event as `this`; one not written says its Ruby

- **Given** a page route whose step sets a value to `this.event_id`, and
  a step kept as Ruby, **when** it runs, **then** the value is the
  event's number and "a route's script to write: …" is logged once.

Tests: `tests/events/scripts_test.gd::test_a_route_step_runs_its_script_one_not_written_says_its_ruby`

### SCR-008 A script gives a Pokémon, into the party or a box once the party is full

- **Given** a script giving Pichu level 7 nicknamed Zap, and Mew unknown,
  **when** it runs, **then** Pichu is in the party, caught in the
  Pokédex, and Mew is refused.
- **Given** a full party, **when** a Pokémon is given, **then** it goes
  to a box.

Tests: `tests/events/scripts_test.gd::test_the_party_s_words_give_a_pokemon_and_name_the_trainer`,
`tests/events/scripts_test.gd::test_a_pokemon_given_to_a_full_party_goes_to_a_box`

### SCR-009 A script gives an item as any gift, through the bag's one way in

See BAG-010.

### SCR-010 A map's scripts are compiled together, the frame after it is built

A script met twice is compiled once; one compiled before is not compiled
again; one holding a string over several lines is compiled alone.

- **Given** a map with three scripts, one met twice, **when** the frame
  after its build runs, **then** one class holds the three, and they run.

Tests: `tests/events/scripts_test.gd::test_a_map_s_scripts_are_compiled_together_on_the_frame_after_its_build`,
`tests/events/scripts_test.gd::test_a_script_compiled_before_its_map_is_not_compiled_again`,
`tests/events/scripts_test.gd::test_a_script_with_a_string_over_several_lines_is_compiled_alone`

Why: compiled one at a time at their first run, a scene's scripts held a
frame the player sees (a third of a second at a welcome).

### SCR-011 While a map changes, its scripts wait for the screen covered

- **Given** a map built during a warp, **when** the fade going out plays,
  **then** nothing is compiled; once the screen is covered, its scripts
  are.

Tests: `tests/events/scripts_test.gd::test_while_a_map_changes_its_scripts_wait_for_the_screen_covered`

### SCR-012 One script that does not compile leaves the others compiled, by halves

It is told with its place when it runs, once.

- **Given** a map with a good script, a broken one and a route step,
  **when** they are compiled, **then** the good ones are compiled over a
  few frames and the broken one is logged once when its list runs.

Tests: `tests/events/scripts_test.gd::test_a_script_that_does_not_compile_leaves_the_others_compiled_by_halves`

### SCR-076 A script finds an event by its title, a Studio event's name

`event_titled(title)` is the first event, by number, of the script's
event's map (the map shown for a common event) whose `title` is `title`,
erased or not; null if none. A Studio event's title is its name, kept as
it is imported: the reference's scripts find an event so
(`$game_map.events.values.find { |e| e.event.name == "§ Computer" }`).

- **Given** events 4 and 3 titled `§ Computer`, 3 erased, and 2 titled
  `Other`, **when** a script asks for `§ Computer`, then `Nobody`,
  **then** it gets 3, then null; a script with no event of its own,
  asking for `Other`, gets 2 on the map shown; outside the game, null.
- **Given** a Studio event named `invisible_box`, **when** imported,
  **then** its title is `invisible_box`.

Tests: `tests/events/scripts_test.gd::test_a_script_finds_an_event_by_its_title_the_first_by_number_erased_or_not`,
`tests/studio/events_test.gd::test_an_event_is_written_with_every_page_its_condition_look_and_trigger`

## Emotions, sheets, leaders and paths

### SCR-013 A particle enters, stays while its character stays, and leaves once it moves

On the cell its character stands or steps into; none on a character
showing nothing, nor for a particle missing.

- **Given** an emotion shown on an event, **when** the event steps away,
  **then** the particle plays its leave where it was, then ends.

Tests: `tests/events/emotions_test.gd::test_a_particle_enters_tick_by_tick_stays_then_ends`,
`tests/events/emotions_test.gd::test_a_particle_stays_while_its_character_stays_and_leaves_once_it_moves`,
`tests/events/emotions_test.gd::test_a_particle_shown_during_a_step_is_on_the_cell_it_goes_to`,
`tests/events/emotions_test.gd::test_nothing_shows_on_a_character_showing_nothing_or_for_a_particle_missing`

### SCR-014 A particle may follow its character, and play a sound for the player only

- **Given** a particle placed on its character with a player's sound,
  **when** it is shown on an event and on the player, **then** only the
  player's plays the sound, and the event's follows it.
- **Given** a particle whose action sets its `z_index`, **when** that
  tick plays, **then** it is drawn at that depth, not its character's.
- **Given** two particles mid-`enter`, one on its character's cell, one
  following it, **when** their characters are freed, **then** the first
  leaves at once where it was, the second ends.

Tests: `tests/events/emotions_test.gd::test_on_its_character_it_follows_it_and_a_sound_plays_for_the_player_only`,
`tests/events/emotions_test.gd::test_a_particle_s_wait_holds_its_ticks`,
`tests/events/emotions_test.gd::test_a_particle_s_z_index_replaces_its_character_s_depth`,
`tests/events/emotions_test.gd::test_a_particle_whose_character_is_gone_leaves_unless_it_followed_it`

### SCR-015 A list shows a particle and waits after its script

A route's step can make its character wait.

- **Given** a script showing a particle on the player then waiting 10
  ticks, **when** it runs, **then** the next command runs after the 10
  ticks.

Tests: `tests/events/emotions_test.gd::test_a_list_shows_a_particle_and_waits_after_its_script`,
`tests/events/emotions_test.gd::test_a_route_s_step_making_its_character_wait_takes_its_tick`

### SCR-078 A walker coming onto a ground shows the particle its tile names

A tile's `step_particle` names one particle, four by the way the walker
faces (down, left, right, up), or eight, two a way, by the walker's
leading foot, changing at each. It shows at once as a step or a jump starts,
on the cell it goes to, followers too; a ground naming none shows none.

- **Given** a puddle naming `puddle`, **when** the player steps onto it,
  **then** `puddle` enters there at once.
- **Given** snow naming four prints, **when** the player steps left onto
  it, **then** the left one shows.
- **Given** sand naming eight, **when** the player steps down three times,
  **then** the first down, the second, then the first again show.

Tests: `tests/particles/ground_particles_test.gd::test_a_step_onto_a_puddle_shows_its_particle_at_once_on_the_cell_it_goes_to`,
`tests/particles/ground_particles_test.gd::test_a_ground_naming_none_shows_none`,
`tests/particles/ground_particles_test.gd::test_of_four_names_the_one_of_the_way_the_walker_faces_shows`,
`tests/particles/ground_particles_test.gd::test_of_eight_names_the_walker_s_leading_foot_changes_at_each`,
`tests/particles/ground_particles_test.gd::test_a_follower_stepping_onto_a_puddle_shows_it_on_its_cell`

Why: the reference ties each particle to a system tag in its code; the
engine reads it from the tile, so a game names its own. Chosen 15/12/2026.

### SCR-079 A print needs a walker leaving prints, water a swimmer, sand a walker off a bike; a walker hidden or with its ground particles off shows none

- **Given** snow whose particle is a print (`step_print`), **when** a walker
  whose `prints` is off steps onto it, **then** none shows; a puddle still
  splashes.
- **Given** water naming a ripple, **when** a walker that does not swim is
  put on it, **then** none shows; a swimmer stepping onto it shows it.
- **Given** sand whose particles are for no bike (`no_bike_particle`),
  **when** a walker whose `cycles` is on steps onto it, **then** none
  shows; on snow, its print still does.
- **Given** a walker whose `ground_particles` is off, or a follower waiting
  hidden, **then** none shows.

Tests: `tests/particles/ground_particles_test.gd::test_a_print_is_left_only_by_a_walker_whose_prints_are_on`,
`tests/particles/ground_particles_test.gd::test_on_water_only_a_swimmer_shows_them`,
`tests/particles/ground_particles_test.gd::test_a_walker_whose_ground_particles_are_off_shows_none`,
`tests/particles/ground_particles_test.gd::test_a_ground_for_no_bike_shows_none_to_a_walker_on_one_snow_still_does`,
`tests/particles/ground_particles_test.gd::test_a_follower_stepping_onto_a_puddle_shows_it_on_its_cell`

Why: the reference's pond splashes only under a surfer, its sand keeps no
print of a bike; on water the engine asks a swimmer of any walker, and
sand marks its particles as none for a walker on a bike.

### SCR-080 A walker put on a cell shows its particle already there, silent

Put there at once (`place_at()`, the traveller arriving), or standing on
a map shown: the particle starts at its `stay`, with no sound; put there
again, it keeps the one it shows.

- **Given** a puddle, **when** the player is put on it twice, **then** one
  `puddle` shows, from its `stay`, and no sound plays.
- **Given** a map shown with two walkers on puddles, **then** each shows
  its puddle already there.

Tests: `tests/particles/ground_particles_test.gd::test_a_walker_put_on_a_cell_shows_its_particle_already_there_silent`,
`tests/particles/ground_particles_test.gd::test_the_traveller_arriving_shows_the_particle_of_its_cell_already_there`,
`tests/particles/ground_particles_test.gd::test_a_map_shown_shows_the_particles_of_its_walkers_cells_already_there`

Why: the reference starts its particles at their `stay` while it warps
the player; the engine does so for any walker put somewhere and for those
of a map shown, so a character standing in a puddle is in it. Chosen
15/12/2026.

### SCR-081 A jump's landing shows the movement config's dust, or its cell's own

- **Given** the movement config's `landing_particle` `dust`, **when** the
  player jumps a ledge onto a puddle, **then** the puddle shows as the jump
  starts, and `dust` as it lands.
- **Given** water whose `landing_particle` is `water_dust` and no dust in
  the config, **when** a swimmer jumps onto it, then off it, **then**
  `water_dust` shows once.

Tests: `tests/particles/ground_particles_test.gd::test_a_jump_shows_the_particle_of_its_landing_cell_then_the_landing_dust`,
`tests/particles/ground_particles_test.gd::test_a_landing_shows_its_cells_own_particle_and_none_with_no_dust`

### SCR-082 A ground's own particles are found before the plain ones

A tile's `particles` names a set: there, a particle is looked for in
`res://particles/<set>/` first, then in the default set, then as itself.
The default set is the `particles` config's: the number its story value
`set_value` holds, above 0, put into `set_format`. Particles live with
their map, so a battle, over the map, leaves them as they were.

- **Given** a marsh's puddle naming the set `mud`, **when** the player
  steps onto it, **then** `mud/puddle` shows, not `puddle`.
- **Given** `set_value` `variable_9`, `set_format` `terrain_%d` and the
  variable at 2, **when** the player is put on a puddle naming no set,
  **then** `terrain_2/puddle` shows; at 3, with no such set, `puddle`;
  at 0, no default set.

Tests: `tests/particles/ground_particles_test.gd::test_a_ground_s_own_set_wins_then_the_default_set_then_the_plain_one`

### SCR-016 A character's sheet is animated cell by cell, then rests on its last

Counted, it may hold its last cell once more and go back to the first;
for ever, it runs until stopped and nothing waits for it.

- **Given** four cells of 3 ticks, **when** they play, **then** each
  shows its ticks and the last stays as its column at rest.

Tests: `tests/events/led_and_animated_test.gd::test_a_sheet_animation_shows_each_cell_its_ticks_then_rests_on_the_last`,
`tests/events/led_and_animated_test.gd::test_a_counted_animation_holds_its_last_cell_and_goes_back_to_the_first`,
`tests/events/led_and_animated_test.gd::test_without_last_frame_delay_a_count_ends_on_its_last_cell`,
`tests/events/led_and_animated_test.gd::test_an_animation_for_ever_runs_until_stopped_and_nothing_waits_for_it`

### SCR-017 A route or a list waits for a sheet animation, unless it repeats for ever

- **Given** a list animating character 2 and waiting for it, **when** it
  runs, **then** it goes on once the animation ends; one for ever does
  not hold it.

Tests: `tests/events/led_and_animated_test.gd::test_a_route_waiting_for_its_sheet_steps_once_the_animation_ends`,
`tests/events/led_and_animated_test.gd::test_a_list_waits_for_a_character_s_sheet_unless_it_repeats_for_ever`

### SCR-018 A walker led steps into the cell its leader left, at its pace, until let go

The other axis first; never into its leader's cell; put with its leader when it is placed. Its pace is its
leader's step's, stairs not slowing it again (MVE-133): it keeps in step,
as the reference's follower, whose cell changes as soon as its leader
moves, never falls behind. One slower (in a swamp) is still on its way as
its leader steps again: it goes on from the cell it was going to at once,
drawn catching up from where it is at the same pace. Jumping, or with
something in its way, it ends its step first.

- **Given** the player led by an event walking up, up, right, **when**
  the route ends, **then** the player is on the cell the event left,
  facing up.
- **Given** the player led, a tenth of the way to its cell, **when** its
  leader steps on, **then** the player's cell is the one it was going to,
  it is drawn where it was, and covers the 1.9 cells left at its leader's
  pace.

Tests: `tests/events/led_and_animated_test.gd::test_a_led_walker_steps_into_the_cell_its_leader_left`,
`tests/events/led_and_animated_test.gd::test_a_walker_led_steps_late_once_its_own_step_ends`,
`tests/events/led_and_animated_test.gd::test_a_slower_walker_led_goes_on_at_once_and_is_drawn_catching_up`,
`tests/events/led_and_animated_test.gd::test_a_walker_led_jumping_or_blocked_ends_its_step_first`,
`tests/events/led_and_animated_test.gd::test_a_walker_led_goes_along_the_other_axis_first`,
`tests/events/led_and_animated_test.gd::test_a_walker_on_its_leader_s_cell_waits_for_a_cell_between_them`,
`tests/events/led_and_animated_test.gd::test_a_walker_led_is_put_with_its_leader_until_let_go`

### SCR-019 A path goes round what blocks it, the way the reference's search finds, and a list can wait for it

It jumps a ledge open on its near side, goes round one with nowhere to
land, and starts where a step under way ends.

- **Given** a wall between an event and its target, **when** it walks a
  path, **then** it goes round in 12 steps, and a list waiting for it
  goes on once there.
- **Given** a list waiting for a path, then turning its walker, **when** the
  path's last step ends, **then** the walker stands on its cell and turns.
- **Given** a path to a walker coming closer, **when** a step brings it
  within its radius, **then** it takes no other, even if that walker leaves.

Why: Better than the reference, whose path ends as its last step starts: a
turn asked right after the wait would be refused, the walker still moving.

Tests: `tests/events/led_and_animated_test.gd::test_a_path_goes_round_a_wall_and_a_list_waits_for_it`,
`tests/events/led_and_animated_test.gd::test_a_path_ends_once_its_last_step_does`,
`tests/events/led_and_animated_test.gd::test_a_path_that_arrived_takes_no_other_step`,
`tests/events/led_and_animated_test.gd::test_the_way_is_the_one_the_reference_s_search_finds`,
`tests/events/led_and_animated_test.gd::test_a_path_jumps_a_ledge_open_on_its_near_side`,
`tests/events/led_and_animated_test.gd::test_a_path_goes_round_a_ledge_with_nowhere_to_land`,
`tests/events/led_and_animated_test.gd::test_a_path_asked_during_a_step_starts_where_the_step_ends`

### SCR-020 A path searches a few cells a tick, never holding the frame

- **Given** a target no way reaches, **when** the search runs, **then**
  it looks at 150 cells a tick, and one cell a tick once its time is
  spent.

Tests: `tests/events/led_and_animated_test.gd::test_a_search_looks_at_150_cells_a_tick_and_stops_once_its_time_is_spent`

### SCR-021 A path stops within its radius, follows a walker, and is searched again when blocked

No way: searched again a second later while its tries last, then given
up; `infinity` searches until stopped.

- **Given** a path of radius 2, **when** it is walked, **then** it ends 2
  cells from its target.
- **Given** a walker stepping into the way, **when** the path meets it,
  **then** the way is searched again round it.

Tests: `tests/events/led_and_animated_test.gd::test_a_path_stops_within_its_radius`,
`tests/events/led_and_animated_test.gd::test_a_path_to_a_walker_follows_it_where_it_goes`,
`tests/events/led_and_animated_test.gd::test_a_way_blocked_is_searched_again_round_what_blocks_it`,
`tests/events/led_and_animated_test.gd::test_no_way_is_searched_again_after_a_second_then_given_up`

### SCR-022 A path may run, and a game steers it by the `path_cost` hook

The player runs; an event walks at speed 4, its own pace back after.

- **Given** a hook making some cells costly, **when** a path is searched,
  **then** it goes round them.

Tests: `tests/events/led_and_animated_test.gd::test_the_player_runs_a_path_and_an_event_goes_at_speed_four`,
`tests/events/led_and_animated_test.gd::test_the_path_cost_hook_steers_the_way`

### SCR-100 A path may flee its target, or go to a line

Option `away`: it ends once farther than `radius` cells from its target, as
the reference's path fleeing a character. Option `edge`, a way: it ends on
or past its target cell's line that way, wherever along it, as the
reference's path to a map's border. An `edge` that is no way is left out.

- **Given** an event next to the player, **when** it flees it with radius
  3, **then** it ends 4 cells away in 3 steps; already 6 away with radius
  2, it takes no step.
- **Given** an event at (8, 5), **when** it walks to the line y 1 upward,
  **then** it ends at (8, 1) in 4 steps; to x 3 leftward, round the wall,
  at x 3; down to y 10, right to x 12, likewise.
- **Given** `edge` "up", **when** walked, **then** it goes to the cell.

Tests: `tests/events/path_away_and_edge_test.gd::test_a_path_away_ends_once_farther_than_its_radius`,
`tests/events/path_away_and_edge_test.gd::test_a_path_away_already_far_enough_takes_no_step`,
`tests/events/path_away_and_edge_test.gd::test_a_path_to_an_edge_ends_on_its_line_wherever_along_it`,
`tests/events/path_away_and_edge_test.gd::test_an_edge_that_is_no_way_goes_to_the_cell`

## Quests

### SCR-023 A quest finishes the moment its last objective is done

An objective is done by hand, or recorded by what happens (an item
obtained…), counted toward every active quest.

- **Given** the quest `bell`, **when** its last objective is done,
  **then** it is finished at once, each step told in order.

Tests: `tests/story/quests_test.gd::test_a_quest_finishes_the_moment_its_last_objective_is_done`

Why: the reference finishes a quest only when a script asks it to check
(`check_up_signal`).

### SCR-024 What happens before a quest starts, or while its objective is hidden, counts for nothing

- **Given** three potions obtained before `bell` starts, **when** it
  starts, **then** its potion objective is at 0; a hidden objective
  completed is refused and logged.

Tests: `tests/story/quests_test.gd::test_what_happens_before_start_or_while_hidden_counts_for_nothing`

### SCR-025 A quest unknown, active or finished does not start; a failed one starts again

- **Given** `bell` failed, **when** it is started, **then** it starts
  anew, its objectives undone; `nope` is refused and logged.

Tests: `tests/story/quests_test.gd::test_start_refuses_unknown_active_or_finished_quests_and_restarts_a_failed_one`

### SCR-026 A quest's earnings are given once; a kind nobody gives is logged

Pokémon and eggs are given into the party; nothing while the party and
the boxes are full.

- **Given** `bell` finished, **when** its earnings are claimed twice,
  **then** they are given once.

Tests: `tests/story/quests_test.gd::test_earnings_are_given_once_and_a_kind_nobody_gives_is_logged`,
`tests/story/quest_pokemon_test.gd::test_a_pokemon_and_an_egg_are_given_as_earnings`,
`tests/story/quest_pokemon_test.gd::test_nothing_is_given_while_the_party_and_the_boxes_are_full`

### SCR-027 A Pokémon to catch is matched by its species and its conditions, both level bounds counted

Number, types, nature, level; the `quest_match` hook sees it after them.

- **Given** an objective of levels 10 to 20, **when** levels 9, 10 and 20
  are caught, **then** the last two count.

Tests: `tests/story/quest_pokemon_test.gd::test_the_levels_asked_count_their_bounds`,
`tests/story/quest_pokemon_test.gd::test_a_level_asked_is_that_level_only`,
`tests/story/quest_pokemon_test.gd::test_a_nature_types_and_a_number_asked_are_asked_of_the_pokemon`,
`tests/story/quest_pokemon_test.gd::test_the_filter_sees_the_pokemon_after_its_conditions`,
`tests/story/quests_test.gd::test_a_target_more_than_a_name_is_matched_by_the_hook_and_an_empty_one_takes_anything`

Why: the reference leaves both bounds out, though the objective's words
say "minimum".

### SCR-028 An egg taken in counts, in the party or a box; a hatched Pokémon does not

- **Given** an objective of eggs, **when** an egg joins the party and
  another goes to a box, **then** both count, and a Pokémon does not.

Tests: `tests/story/quest_pokemon_test.gd::test_an_egg_taken_in_counts_in_the_party_or_a_box_a_hatched_pokemon_not`

### SCR-029 Story conditions read quests; a forgotten quest is as never started

- **Given** `bell` started then failed, **when** conditions are asked,
  **then** `quest_active:bell` then `quest_failed:bell` hold.
- **Given** `bell` forgotten, **when** it is asked, **then** it is not
  active and starts anew.

Tests: `tests/story/quests_test.gd::test_conditions_read_quests`,
`tests/story/quests_test.gd::test_a_forgotten_quest_is_as_never_started_and_says_so`

### SCR-030 Quests are registered, else read from the quests folder, else given by a source

The progress goes through the save and back.

- **Given** `bell` in the folder and `race` from a source, **when** they
  are asked, **then** both are found, and every quest known is listed.
- **Given** a save loaded with `cave` active, its quests not yet read,
  **when** a Zubat defeated is recorded at once, **then** `cave` counts it
  and finishes, and is claimed; a quest the game no longer knows counts
  nothing, and claiming it gives nothing, logged.

Tests: `tests/story/quests_test.gd::test_quests_are_registered_else_resources_of_the_quests_folder_else_a_source_s`,
`tests/story/quests_test.gd::test_every_quest_known_is_listed`,
`tests/story/quests_test.gd::test_progress_goes_through_json_and_back`,
`tests/story/quests_test.gd::test_a_save_loaded_records_and_claims_at_once_one_no_longer_known_nothing`,
`tests/story/quests_test.gd::test_wrong_calls_are_logged`

### SCR-031 A banner tells over the map each quest started, finished or failed

It fades in, slides until its name is centred, stays, fades out; a line
shown meanwhile stands below and they go together; the sound plays for
the first of a burst.

- **Given** `bell` started on the map, **when** 180 ticks pass, **then**
  "started" and its name came, stayed and went, with one sound.

Tests: `tests/story/quest_banner_test.gd::test_a_line_fades_in_slides_until_the_name_is_centred_stays_then_fades_out`,
`tests/story/quest_banner_test.gd::test_a_line_shown_while_another_shows_stands_below_and_they_go_together`

### SCR-032 The banner waits for the map, shows under a message, and is forgotten back at the title

- **Given** a quest started during a warp, or under a screen, **when** the
  map shows again, **then** its banner shows; a message does not make it
  wait; back at the title, what waited is forgotten.

Tests: `tests/story/quest_banner_test.gd::test_nothing_shows_but_over_the_map_and_what_waited_shows_once_it_does`,
`tests/story/quest_banner_test.gd::test_what_waited_shows_as_the_map_shows`,
`tests/story/quest_banner_test.gd::test_what_waits_shows_when_asked_once_the_map_shows`,
`tests/story/quest_banner_test.gd::test_a_message_does_not_make_it_wait`,
`tests/story/quest_banner_test.gd::test_back_to_the_title_what_waited_is_forgotten`,
`tests/story/quest_banner_test.gd::test_a_scene_that_is_no_banner_is_logged_and_nothing_waits`

### SCR-097 In the window style, a window per quest slides down at the top, stays and slides up, one after another, below the place's banner

The `quest_banner` config's `style`: `lines` (the default, SCR-031) or
`window`; another is logged and is `lines`. In the window style each quest
shows in a window of its own, centred across the top: its words
(`wg.quests.window_started`, `_finished`, `_failed`) on the first row, the
quest's name on the second, each centred, 16 pixels a row inside margins
of 16 across and 4 down, 160 pixels wide at least. It slides down from
above the screen in 30 ticks to 4 pixels from the top, or 2 below the
place's banner while that shows (`WgLocationBanner.rest_bottom()`, its
panel's bottom once down), stays 120 ticks and slides back up in 30. A
quest told meanwhile waits for it to go; the sound plays for each window.
The engine's window is a panel of Godot's theme; a game's draws its own
(`_make_window()`).

- **Given** the window style, **when** `bell` is started, **then** a
  window of "New quest" and "The bell" is centred across, its rows
  centred; above the screen, it is halfway after 15 ticks, 4 pixels from
  the top after 30, there still after 120 more, gone 30 later, with one
  sound.
- **Given** `bell` and `race` started together, **then** one window shows,
  and `race`'s comes once `bell`'s has gone, each with its sound.
- **Given** the place's banner showing, **when** a quest starts, **then**
  its window stops 2 pixels below that banner's bottom; once it has gone,
  the next stops 4 pixels from the top.
- **Given** a style `scroll`, **then** the banner shows lines, logged.

Tests: `tests/story/quest_banner_test.gd::test_a_window_slides_down_at_the_top_stays_then_slides_up`,
`tests/story/quest_banner_test.gd::test_windows_come_one_after_another_each_with_its_sound`,
`tests/story/quest_banner_test.gd::test_a_window_stops_below_the_place_s_banner_while_it_shows`,
`tests/story/quest_banner_test.gd::test_a_style_it_does_not_know_is_lines`,
`tests/studio/banner_look_test.gd::test_its_bottom_once_down_for_what_stands_below_it`

### SCR-033 In a Studio project, its quests are read as they are, and play like any other

Their names follow the language; a quest the game registers wins; a
broken file is logged.

- **Given** Studio's quest 0, **when** it is started, done and claimed,
  **then** its money and its ten Poké Balls are given.

Tests: `tests/studio/quests_test.gd::test_studio_quests_are_read_as_they_are`,
`tests/studio/quests_test.gd::test_a_studio_quest_name_follows_the_language`,
`tests/studio/quests_test.gd::test_a_studio_quest_plays_like_any_other`,
`tests/studio/quests_test.gd::test_a_quest_the_game_registers_wins_and_bad_files_are_logged`,
`tests/studio/quests_test.gd::test_a_pokemon_to_catch_is_asked_as_the_reference_reads_it`

### SCR-034 In a Studio project, scripts call quests by Studio's numbers

An objective of another quest, or of a quest not active, is refused; a
number no quest has is logged.

- **Given** `quests.start(2)` then its objectives by number, **when**
  `get_earnings(2)` is asked twice, **then** the money is given once.

Tests: `tests/studio/script_context_quests_test.gd::test_a_quest_is_started_its_objectives_done_by_number_then_its_earnings_got`,
`tests/studio/script_context_quests_test.gd::test_a_quest_fails_and_an_objective_of_another_quest_or_none_is_refused`,
`tests/studio/script_context_quests_test.gd::test_a_number_no_quest_has_is_logged`

## The quest book

The screen `quests`, opened by Studio's `quest_book` (STU-170). The
engine's look is in Godot's theme.

### SCR-087 Each state lists its quests in the order they came to it

Active quests in the order started, a failed one started again last;
finished and failed ones in the order they ended. The order is saved. A
save made before it was kept lists its quests as saved, in the order
started; a quest the game no longer knows is not listed.

- **Given** `cave`, `bell`, `lake`, `ruins` started, then `lake` finished,
  `bell` failed, `cave` finished, `ruins` failed, **when** they are listed,
  **then** finished: `lake`, `cave`; failed: `bell`, `ruins`; started
  again, `ruins` then `bell` are active.

Tests: `tests/story/quests_test.gd::test_each_state_lists_its_quests_in_the_order_they_came_to_it`,
`tests/story/quests_test.gd::test_an_older_save_lists_its_quests_as_saved_and_one_no_longer_known_not_at_all`

### SCR-088 The book shows four categories, main, side, finished, failed, never round

Left and right go from one to the next, quietly; past the first or the
last, nothing. The main and side quests are the active ones, as each
quest says.

- **Given** a main and a side quest, **when** right is pressed four
  times, **then** the book shows "Side Quests", "Completed", "Failed
  Quests", and stays there.

Tests: `tests/story/quest_book_screen_test.gd::test_the_quests_are_listed_by_category_in_the_order_they_came_to_it`,
`tests/story/quest_book_screen_test.gd::test_left_and_right_go_through_the_categories_never_round_quietly`

### SCR-089 The quest chosen is always first, the list running under it

Up and down move the list a quest, quietly, stopping at its ends; held,
they go again. Each category keeps its place. The bar shows with more
than one quest. A category without quests shows none, and confirm does
nothing there.

- **Given** nine quests, **when** down is pressed, **then** the second is
  first and chosen, the list showing seven from it.

Tests: `tests/story/quest_book_screen_test.gd::test_up_and_down_move_the_list_under_the_quest_chosen_stopping_at_its_ends`,
`tests/story/quest_book_screen_test.gd::test_a_category_without_quests_shows_none_and_unfolds_nothing`,
`tests/story/quest_book_screen_test.gd::test_up_and_down_go_again_while_held_only_folded`

### SCR-090 Confirm unfolds the quest chosen; the view key turns its parts; cancel folds, then closes

The parts are its description, its earnings and its goals, in that
order, round; the view key names the next. The part shown stays for the
next unfolding. Cancel folds the quest quietly; folded, it closes the book
with the `cancel` sound, the only key that sounds, as the reference. While
a look animates, keys are taken and do nothing.

- **Given** a quest unfolded on its description, **when** the view key is
  pressed, **then** its earnings show, the key named "Goals".

Tests: `tests/story/quest_book_screen_test.gd::test_confirm_unfolds_the_view_key_turns_its_parts_cancel_folds_then_closes`,
`tests/story/quest_book_screen_test.gd::test_while_a_look_animates_keys_are_taken_and_do_nothing`

### SCR-091 The goals shown leave the hidden ones out; the next one to do shows under every part

The engine's look marks each goal done (`done_mark`); a look may mark
none, as the reference's.

- **Given** a goal done, one hidden and one to do, **when** the quest
  unfolds, **then** two goals show, the first marked, and the one to do
  under each part.

Tests: `tests/story/quest_book_screen_test.gd::test_the_goals_shown_leave_the_hidden_out_each_done_marked_the_next_under_each_part`

### SCR-092 Each kind of goal says its line, counted at most to its amount

`wg.quests.goal.<kind>`, `_many` for more than one fight, egg found or
hatched, with `{name}`, `{amount}` and `{found}`; a Pokémon to catch
says its species (or `wg.quests.any_pokemon`) then each of its
conditions. A goal's own `text` wins; a character's `name` is said
instead of its target.

- **Given** five Poké Balls of two found, **when** the goal is said,
  **then** "Find 2 Poké Ball (2)".

Tests: `tests/story/quest_book_screen_test.gd::test_each_kind_of_goal_says_its_line`

Why: Better than the reference: it writes "Creature" in English for every
language; the engine's is a key.

### SCR-093 Unfolded, up and down move the goals' lines until the last shows, each arrow while they can go its way

Four lines show at once; unfolded again, from the first.

- **Given** five goals, **when** down is pressed twice, **then** the
  second to the fifth show, the up arrow only.

Tests: `tests/story/quest_book_screen_test.gd::test_the_goals_lines_move_until_the_last_shows_each_arrow_while_they_can_go_its_way`

Why: Better than the reference: its arrows show from eight goals on,
though its lines move from five.

### SCR-094 The earnings show their name, icon and count, four a page, turned round past four

Money (`wg.quests.money`, the look's icon), an item, a Pokémon, an egg;
a kind of the game's shows its name.

- **Given** six earnings, **when** right is pressed on them, **then** the
  last two show; again, the first four.

Tests: `tests/story/quest_book_screen_test.gd::test_the_earnings_show_their_name_icon_and_count_four_a_page`,
`tests/story/quest_book_screen_test.gd::test_earnings_filling_their_pages_get_no_empty_page_and_four_do_not_turn`

Why: Better than the reference: it counts one page more than the earnings
fill when they fill their pages (8, 12…), an empty one; and it writes
"Money" in English for every language.

### SCR-098 The pointer resting at the list's edge steps it, a click unfolds the quest under it

The quest chosen heads the list: the pointer moving over another chooses
nothing, the list would slide under it. Folded, resting at the list's top
or bottom edge steps it quietly, as the keys (CTL-035); a left click on a
quest chooses it and unfolds
it, as confirm. A click on a category's arrow shows that category. The
wheel and the right button are keys: up, down and cancel (feature 45).
Unfolded, closed or while a look plays, the pointer chooses nothing.

- **Given** nine quests, **when** the pointer moves over the third card,
  **then** the first stays chosen; resting at the bottom edge, the
  second.
- **Given** an unfolded quest, **when** the pointer moves over another
  card, **then** the quest chosen stays.
- **Given** the book, **when** the right arrow is clicked, **then** the
  side quests show.

Tests: `tests/story/quest_book_screen_test.gd::test_the_pointer_moves_the_list_to_a_quest_a_click_unfolds_it`

Why: The reference clicks none of its quests, only the bottom bar's
buttons; a click choosing what the cursor would is the rule of 19/12.

## Studio's events

### SCR-035 In a Studio project, each event is written with every page, its condition, look and trigger

A `$` in its name shows the first page's sheet on every page.
`[offset_x=N]` and `[offset_y=N]` in its name move its sprite from its
cell, in Studio's screen units (32 a cell), as the reference draws it; its
cell, where it blocks and is talked to, stays.

- **Given** an event whose second page needs switches 3 and 5, variable 7
  at 2 and local B, **when** it is imported, **then** its condition is
  `switch_3, switch_5, variable_7 >= 2, local:B`.
- **Given** `§[offset_y=32]Cut Tree` on cell (2, 3) and 16-pixel cells,
  **when** it is imported, **then** it stands on (2, 3), its sprite 16
  pixels lower.

Tests: `tests/studio/events_test.gd::test_an_event_is_written_with_every_page_its_condition_look_and_trigger`,
`tests/studio/events_test.gd::test_a_dollar_in_its_name_shows_the_first_page_s_sheet_on_every_page`,
`tests/studio/event_name_tags_test.gd::test_an_offset_in_its_name_moves_its_sprite_not_its_cell`

### SCR-036 In a Studio project, commands, moves and routes are the engine's, one to one

A transfer goes to the map of Studio's number; a route imposed drops its
editor lines.

- **Given** Studio's branch, variable, transfer, event location, screen
  and sound commands, **when** they are imported, **then** each is the
  engine's command with its indent.
- **Given** Studio's weather command of snow at power 5 over 40, **when**
  it is imported, **then** the snow comes over 40/60 of a second, where a
  tint, a flash or a shake of 40 takes 40/30.

Tests: `tests/studio/events_test.gd::test_commands_are_the_engine_s_one_to_one_with_their_indent`,
`tests/studio/events_test.gd::test_variables_take_their_operand_as_rpg_maker_says`,
`tests/studio/events_test.gd::test_a_transfer_goes_to_the_map_of_studio_s_number_or_by_variables`,
`tests/studio/events_test.gd::test_an_event_location_is_set_by_cell_by_variables_or_by_swapping`,
`tests/studio/events_test.gd::test_the_screen_and_sound_commands_are_written_as_the_engine_s`,
`tests/studio/events_test.gd::test_a_page_s_way_of_moving_and_its_route_are_the_engine_s`,
`tests/studio/events_test.gd::test_a_route_imposed_drops_its_editor_lines_and_a_wait_for_moves_follows`

Why: the reference counts a weather's change in frames as the command gives
them, where it doubles a tint's, a flash's and a shake's; read as the
others, a weather came twice as slowly as in Studio.

### SCR-037 In a Studio project, a command with no class is kept raw and counted; a script kept raw holds all its lines

- **Given** a script of two lines (355 then 655), **when** it is
  imported, **then** it is one raw command holding both lines, counted by
  the method it calls.

Tests: `tests/studio/events_test.gd::test_a_command_with_no_class_is_kept_raw_and_counted_by_what_it_is`

### SCR-038 In a Studio project, no Ruby is translated: a script runs only from the file a developer wrote

The project's file (`studio/scripts/<hash>.gd`) wins; a script without
one stays raw and gets a file to write, its Ruby quoted, the modules'
names hidden; a file to write nobody started is written again, one
started is never touched, those no longer waiting are removed.

- **Given** a script with no file, **when** it is imported, **then** it
  stays raw, and `to_translate/<hash>.gd` is written with its Ruby and
  `pass`.
- **Given** the project's file for a script, **when** it is imported,
  **then** the script's body is that file's `run()`.

Tests: `tests/studio/events_test.gd::test_no_ruby_is_translated_a_script_without_its_file_stays_raw`,
`tests/studio/events_test.gd::test_the_project_s_file_wins_and_a_script_without_one_gets_its_file_to_write`,
`tests/studio/events_test.gd::test_a_project_s_file_not_taken_is_a_problem_and_no_file_to_write_is_made`,
`tests/studio/events_test.gd::test_files_to_write_no_longer_waiting_and_untouched_are_removed`

Why: a Studio project brings its data, not its code; the developer
writes each script in GDScript. Chosen by Ludovic, 2026-12-05.

### SCR-039 In a Studio project, the pictures and sounds events use are copied once, a GIF found first

- **Given** `Spin.GIF` and `spin.png`, **when** an event shows `spin`,
  **then** `spin.gif` is copied; a picture missing is a problem.

Tests: `tests/studio/maps_data_test.gd::test_the_pictures_and_sounds_events_use_are_copied_once`,
`tests/studio/events_test.gd::test_the_sheets_and_sounds_routes_name_are_listed_to_be_copied`

### SCR-040 In a Studio project, its particles are written with their pictures and sounds

Those of terrain N go in the set `terrain_N`. What the engine does not
take is reported.

- **Given** Studio's particles, **when** they are imported, **then** each
  named one is the engine's, with its picture and sound.

Tests: `tests/studio/particles_test.gd::test_the_particles_named_are_written_with_their_pictures_and_sounds`,
`tests/studio/particles_test.gd::test_what_the_engine_does_not_take_is_reported`,
`tests/studio/particles_test.gd::test_a_sound_named_in_another_case_is_found_and_copied_under_its_file_name`,
`tests/studio/particles_test.gd::test_a_terrain_s_particles_are_written_in_its_set`

### SCR-083 In a Studio project, its ground tags show the reference's particles, and `[particle=off]` none; its reflections are the reference's

Grass, tall grass, sand (by way, a print, none on a bike), snow (by way,
a print, shown on a bike too), wet sand, a puddle, the pond,
a waterfall, a whirlpool (by way) name their particle, Studio's numbered
grass particles 1 and 2 written as `grass` and `tall_grass`; a jump lands in `water_dust` on the pond, the sea and the
rapids, else in `dust`; a terrain tag names its set, `terrain_N`. An event
named with `[particle=off]` or `[sprite=off]` shows none. Variable 9
names the default set, `terrain_N`.

- **Given** Studio's tags, **when** imported, **then** the puddle's tile
  names `puddle`, the sand's names `sand_d` to `sand_u` as a print for no
bike, the snow's a print too, the
  sea's lands in `water_dust`, and a cell of terrain tag 3 names the set
  `terrain_3`; every tag but none decides its ground's particles, so a
  bridge over the pond shows none.
- **Given** Studio's particle 1, **when** imported, **then** it is
  `grass.tres`; a numbered one it does not name is reported.
- **Given** a particle's `set_z` -1, **when** imported, **then** its
  `z_index` is -2: under Studio's ground tiles, at -1, as the reference's
  under its own.
- **Given** an event `[particle=off] Froslass`, **when** imported,
  **then** its `ground_particles` is off.
- **Given** an event `[reflection=on] Lapras` and one `Chansey`, **when**
  imported, **then** only the first reflects, as in the reference.
- **Given** the Studio layer installed, **then** the `reflections` config
  draws under the tiles and switch 51 turns them off.
- **Given** variable 9 at 1, **when** the Studio layer is installed,
  **then** the default set is `terrain_1`.
- **Given** a game's `particles.json` and `reflections.json` with fields of
  their own, **when** its maps are imported, **then** each keeps them and
  gets the layer's: variable 9 names the set, the reflections draw under
  the tiles, off by switch 51; an imported game runs without the layer.

Tests: `tests/studio/maps_test.gd::test_the_ground_tags_name_their_particles_and_a_terrain_tag_its_set`,
`tests/studio/maps_test.gd::test_a_tile_set_from_an_older_import_gets_the_new_data_layers_and_tags`,
`tests/studio/maps_configs_test.gd::test_studio_s_paces_and_cadence_go_into_the_movement_config_its_other_fields_kept`,
`tests/studio/event_name_tags_test.gd::test_particle_off_or_sprite_off_in_its_name_shows_no_particle_of_the_ground`,
`tests/studio/event_name_tags_test.gd::test_only_an_event_named_with_reflection_on_shows_its_reflection`,
`tests/studio/surfing_test.gd::test_studio_s_reflections_are_under_the_tiles_off_by_switch_51`,
`tests/studio/maps_configs_test.gd::test_the_particles_set_and_the_reflections_go_into_their_configs_other_fields_kept`,
`tests/studio/particles_test.gd::test_the_grass_s_numbered_particles_are_written_by_its_tags_names`,
`tests/studio/particles_test.gd::test_the_particles_named_are_written_with_their_pictures_and_sounds`,
`tests/studio/surfing_test.gd::test_variable_9_names_the_terrain_of_the_particles_read_where_the_ground_names_none`

### SCR-095 A Studio event named with `surf_` swims, one with `[noslide=on]` never slides

As the reference reads them in an event's name: `surf_` anywhere puts it
in the surfing state (`swims`: on water only, never into a waterfall or a
whirlpool, no shadow), `[noslide=on]` keeps it off ice, rapids and slopes
(`slides` off).

- **Given** events named `§surf_Swimmer`, `$surf_swimmer`, `[noslide=on]
  Skater` and `Chansey`, **when** imported, **then** the first two swim,
  the third never slides, the last does neither.

Tests: `tests/studio/event_name_tags_test.gd::test_an_event_named_with_surf_swims_and_one_with_noslide_on_never_slides`

## Studio's script words

### SCR-041 In a Studio project, the script context is Studio's, unless the game names one

- **Given** no context named, **when** the Studio layer is installed,
  **then** it names Studio's; a game's own stays.

Tests: `tests/studio/script_context_test.gd::test_the_studio_layer_names_its_context_unless_the_game_names_one`

### SCR-042 Studio's words read and set variables and switches by number, or by Studio's names

- **Given** `set_gv(Var.TMP5, 4)` and `set_gs(Sw.Gender, true)`, **when**
  they run, **then** variable 30 is 4 and switch 1 is on.

Tests: `tests/studio/script_context_test.gd::test_variables_and_switches_by_number`,
`tests/studio/script_context_test.gd::test_studio_s_names_of_variables_and_switches_give_their_numbers`

### SCR-043 Studio's words set local switches of this event, another, or a map by its number

- **Given** `set_self_switch(true, "C", 1, 19)`, **when** it runs,
  **then** event 1's C of map 19 is set; a map number unknown is logged.

Tests: `tests/studio/script_context_test.gd::test_local_switches_of_this_event_another_one_and_a_map_by_its_number`

### SCR-044 In a Studio project, an event deleted forever stays deleted when its map is built again

- **Given** `delete_this_event_forever()`, **when** its map is built
  again, **then** the event is still erased.

Tests: `tests/studio/script_context_test.gd::test_an_event_deleted_forever_stays_deleted_when_its_map_is_built_again`

### SCR-045 Studio's words see characters as Studio does, from their map's origin

- **Given** the map placed away from the world's origin, **when**
  `gp.moveto(1, 1)` runs, **then** the player stands on the map's cell
  (1, 1).

Tests: `tests/studio/script_context_characters_test.gd::test_characters_as_studio_sees_them_from_their_map_s_origin`,
`tests/studio/script_context_characters_test.gd::test_characters_are_counted_from_their_map_s_origin_not_the_world_s`

### SCR-046 Studio's words see the player as the engine's conditions do

- **Given** a watcher, **when** `player_spotted`, `detect_player`,
  `detect_player_rect` and `detect_player_circle` are asked, **then**
  they answer as the engine's sight, line, rectangle and circle.
- **Given** switch 75 on (`Env_Detection`), **when** any of them, or
  the `_rect` and `_directional` ones, is asked, **then** none sees the
  player and no appearance common event is wanted; off, they see again.

- **Given** variable 50 at 5 (the Safari), **when** `player_spotted`,
  `trainer_spotted`, their `_rect` and `_directional` ones are asked,
  **then** none spots the player and no appearance common event is
  wanted; `detect_player` still sees it. Out of the Safari, each that
  spots the player turns switch 52 (running) off; one that does not
  leaves it on.

Tests: `tests/studio/script_context_characters_test.gd::test_seeing_the_player_as_studio_s_words_say`,
`tests/studio/script_context_characters_test.gd::test_no_one_sees_the_player_while_switch_75_is_on`,
`tests/studio/script_context_characters_test.gd::test_in_the_safari_no_sight_spots_the_player_and_a_player_spotted_stops_running`

### SCR-047 Studio's words lift a character, its shadow, set its depth and nudge the view, in Studio's units

- **Given** `gp.offset_screen_y -= 16`, **when** it runs, **then** the
  player is drawn 8 game pixels higher.
- **Given** `ge(7).z = -1` and `gp.z = 5`, **when** they run, **then**
  event 7 is drawn `below` and its `z` is 0, the player is raised to 5
  (MVE-140) on its level; `gp.z = 1` puts it back on the ground.
- **Given** `gm.scroll_up(16)`, **when** it runs, **then** the view moves
  by Studio's map units.

Tests: `tests/studio/script_context_characters_test.gd::test_a_character_lifted_and_its_shadow_in_studio_s_screen_units`,
`tests/studio/script_context_characters_test.gd::test_a_character_s_z_under_1_draws_it_below_from_2_up_raises_it_1_puts_it_down`,
`tests/studio/script_context_characters_test.gd::test_gm_nudges_the_view_in_studio_s_map_units`

### SCR-048 Studio's words turn the followers' line off and back as it was

- **Given** the line on, **when** `follow_me.smart_disable()` then
  `smart_enable()` run, **then** it is on again.

Tests: `tests/studio/script_context_characters_test.gd::test_follow_me_turns_the_line_off_and_back_as_it_was`,
`tests/studio/script_context_characters_test.gd::test_reset_follower_puts_the_player_s_line_back`

### SCR-085 Studio's words read who follows, as Studio's Pokémon

`follow_me.player_pokemon_entities()`, `player_pokemon_lets_go_entity()`,
`follower_entities()` (the people, the party's, the other party's, in
line), `in_lets_go_mode()`; `storage.lets_go_follower` reads and sets the
one chosen (a view, a Pokémon or null).

- **Given** two following, **when** the words are read, **then** the first
  entity is the line's first; in Let's Go mode the one chosen alone.

Tests: `tests/studio/follow_me_words_test.gd::test_the_follow_me_words_read_who_follows_as_studio_s_pokemon`

### SCR-086 `gp.follower` is who the player leads, else the line's first

`move_toward_player()` steps a character closer; `return_to_previous_state()`
changes nothing, the player's look already following its ride.

- **Given** an event the player leads, **when** `gp.follower` is read,
  **then** it is that event, and the line follows it.

Tests: `tests/studio/follow_me_words_test.gd::test_gp_follower_is_who_the_player_leads_else_the_line_s_first`,
`tests/studio/follow_me_words_test.gd::test_move_toward_player_takes_a_step_closer_along_the_longer_way`

### SCR-049 Studio's words wait for a GIF, hold its loop and move it on

- **Given** an animation shown on picture 2, **when**
  `sprite_picture(2).gif_done()` is asked, **then** it is false until its
  last frame.

Tests: `tests/studio/script_context_characters_test.gd::test_a_picture_s_sprite_waits_for_its_gif_holds_its_loop_and_moves_it_on`

### SCR-050 Studio's words animate sheets, lead characters, find paths and wait for them

- **Given** `animate_from_charset([0, 1], 20, {reverse = true})`,
  **when** it runs, **then** eight cells play backwards, 3 ticks each.
- **Given** `find_path({to = [7, 3]})`, **when** it runs, **then** the
  target is the map's cell (7, 3).

Tests: `tests/studio/script_context_characters_test.gd::test_a_sheet_animated_as_studio_shares_its_duration_out`,
`tests/studio/script_context_characters_test.gd::test_waiting_for_a_character_by_studio_s_numbers`,
`tests/studio/script_context_characters_test.gd::test_paths_as_studio_asks_for_them`,
`tests/studio/script_context_characters_test.gd::test_a_character_set_to_follow_and_the_line_let_go`,
`tests/studio/script_context_characters_test.gd::test_a_route_s_step_animates_and_waits_for_the_character_moving`

### SCR-051 Studio's emotions show over a character and wait Studio's ticks

On a character, its route waits instead.

- **Given** `emotion(&"joy", -1, 20)`, **when** it runs, **then** the
  particle shows on the player and the list waits 20 ticks; with no wait
  given, 34.

Tests: `tests/studio/script_context_characters_test.gd::test_emotions_as_studio_shows_them_and_waits`

### SCR-052 Studio's words wander within a zone or on a system tag, standing the page's frequency

A zone's ends are taken either way round, as the reference's.

- **Given** `move_random_within_zone(6, 4, 2, 2)` on an event below the
  zone, **when** it runs, **then** it steps up toward the zone.

Tests: `tests/studio/script_context_characters_test.gd::test_a_route_s_step_wanders_and_is_put_as_studio_s_words_say`,
`tests/studio/script_context_characters_test.gd::test_a_route_s_step_wanders_on_its_system_tag_as_studio_s_words_say`,
`tests/studio/script_context_characters_test.gd::test_a_page_route_s_step_wandering_stands_its_frequency_between_steps`

### SCR-053 Studio's `pick_item` puts the item in the bag, deletes its event for good, then says so

The message comes once the script ends, the item's name in Studio's
color, with no speaker; read, the list waits 2 ticks.

- **Given** `pick_item(&"stardust")`, **when** it runs, **then** the
  stardust is in the bag, the event is gone, and "Lyra found 1 Stardust!"
  is said.

Tests: `tests/studio/script_context_party_test.gd::test_an_item_picked_up_is_in_the_bag_its_event_gone_for_good_as_studio_s_words_show`

### SCR-054 Studio's `give_item` keeps its event, with a key item's and a TM's own words

A TM's name ends with its move ("HM03 Surf", as the bag shows it); its
message says the name without the move, then the move: "Lyra obtained HM03
Surf!", as the reference's, and `item_name` gives "HM03".

- **Given** two Intriguing Stones and HM03 given, **when** they run,
  **then** each is said with its words, the move once, and the event stays.

Tests: `tests/studio/script_context_party_test.gd::test_items_given_stay_their_event_a_key_item_and_a_tm_with_their_own_words`

### SCR-096 A key item given or picked up by Studio's words shows while its message is written

An item of a pocket that reveals (BAG-015: the key items) shows on the
`item_reveal` screen with its own message, as a gift's in a message does;
the message then stays `reveal_seconds` once written. An item of another
pocket shows nothing.

- **Given** Stardust then an Intriguing Stone given, **when** their
  messages are said, **then** none shows with the first and the Intriguing
  Stone shows with the second.

Tests: `tests/studio/script_context_party_test.gd::test_a_key_item_given_shows_while_its_message_is_written`

Why: a key item given in a message shows (BAG-015); Studio's words say
theirs in a message of their own, which showed nothing.

### SCR-055 With no room in the bag, Studio's words say so and give nothing, the ball staying

- **Given** a bag full of stardust, **when** `pick_item(90)` runs,
  **then** "Too bad, Lyra! There is no more room…" is said, the count and
  the event stay.

Tests: `tests/studio/script_context_party_test.gd::test_no_room_says_so_and_gives_nothing_the_ball_staying`

## Studio's `$user_data`

### SCR-056 In a Studio project, `$user_data` keeps flags, numbers and texts in the story

One kind at a time under a key; nothing kept erases every kind.

- **Given** `user_data.set_value("battle_arena_win.3", true)`, **when** it
  runs, **then** the story flag `user_data.battle_arena_win.3` is set;
  set to false, it is cleared.

Tests: `tests/studio/script_context_user_data_test.gd::test_a_script_keeps_a_flag_and_reads_it_back`,
`tests/studio/script_context_user_data_test.gd::test_numbers_and_texts_are_the_story_s_values_one_kind_at_a_time`,
`tests/studio/script_context_user_data_test.gd::test_nothing_kept_erases_every_kind`

Why: the game's state has one tool, the story; `$user_data` is no new
part of the save. Chosen by Ludovic, 2026-12-08.

### SCR-057 In a Studio project, `$user_data` keeps a Pokémon, through the save

One out of the party is kept as its data, a change kept only when set
again; one of the party reads as the party's, as it is now.

- **Given** a Rotom kept, **when** the story is saved and read back,
  **then** it reads at its level with its code.

Tests: `tests/studio/script_context_user_data_test.gd::test_a_pokemon_out_of_the_party_is_kept_as_its_data_a_change_kept_again`,
`tests/studio/script_context_user_data_test.gd::test_a_pokemon_of_the_party_reads_as_the_party_s_one_as_it_is_now`,
`tests/studio/script_context_user_data_test.gd::test_a_pokemon_survives_the_save`,
`tests/studio/script_context_user_data_test.gd::test_without_a_party_nor_a_maker_a_pokemon_reads_as_its_copy`,
`tests/studio/script_context_user_data_test.gd::test_a_kept_text_not_a_pokemon_s_data_reads_nothing`

### SCR-058 In a Studio project, what `$user_data` cannot keep is refused with its key and type

The value before stays.

- **Given** `player_team` true, **when** a list, a dictionary and a node
  are set, **then** each is refused and logged with `player_team` and its
  type, and it is still true.

Tests: `tests/studio/script_context_user_data_test.gd::test_what_cannot_be_kept_is_refused_with_its_key_and_type_the_old_one_kept`

Why: a value the save cannot hold is refused with a clear error, rather
than a new part of the save made for it. Chosen
2026-12-08.

### SCR-059 In a Studio project, Change Map Settings' battle background is the engine's, its picture copied

Its panorama and its fog are the engine's too (STU-366). The picture
goes to `graphics/battlebacks/`, copied with the maps' pictures.

- **Given** Change Map Settings 2, `back_forest`, **when** it is
  imported, **then** a `WgEventBattleBackground` showing the game's
  `back_forest`; an empty name, none; a name the game lacks, none and a
  problem.
- **Given** an event choosing `back_forest`, **when** the maps' pictures
  are copied, **then** `battlebacks/back_forest.png` once.

Tests: `tests/studio/events_test.gd::test_a_battle_background_is_the_engine_s_its_picture_copied`,
`tests/studio/maps_data_test.gd::test_the_pictures_and_sounds_events_use_are_copied_once`

### SCR-061 In a Studio project, a trainer battle word is played once the script ends

`start_trainer_battle(13)` turns its event's local switch `A` off at
once, puts 13 in variable 8 and `game_temp.battle_can_lose` false, and
prepares the battle (SCR-060) against `trainer_13`, read from the
variables as it starts (TRN-074). Once it ended, variables 8 and 35 to
38 are 0, `B` is on if it was won, then `game_temp.battle_proc` is called
with the reference's number of how it ended (0 won, 1 fled or blown away,
2 lost, -1 caught, 3 a wild foe that ran away, BTL-125) and forgotten.
`bgm` is its music, else the trainer's; `disable` and `enable` name other
switches; `troop_id` changes nothing. `game_temp` is one for the game, its
scripts share it.

- **Given** `A` on and `battle_can_lose` true,
  `start_trainer_battle(13, bgm: "battle_13")`, then the script reads `A`
  and variable 8 and sets a `battle_proc`, **when** the battle is won,
  **then** `A` was already off and 8 was 13; the battle could not be
  lost and `battle_13` played; after it, 8 is 0, `A` off, `B` on, and
  the proc got 0.
- **Given** `game_temp.battle_can_lose = true` after the word, **when**
  the battle is lost, **then** it could be lost: the player is not sent
  back, the list goes on, `B` stays off and the proc got 2.
- **Given** `start_trainer_battle(13, troop_id: 4)`, then
  `troop_id: 1`, **when** played, **then** both are the battle against
  `trainer_13`.

Tests: `tests/studio/battle_words_test.gd::test_a_trainer_battle_word_is_played_once_the_script_ends_its_switches_and_variables`,
`tests/studio/battle_words_test.gd::test_set_after_the_word_a_battle_may_be_lost_and_the_list_goes_on`,
`tests/studio/battle_words_test.gd::test_a_gym_leader_s_or_a_wild_troop_changes_nothing_in_a_trainer_battle_word`

Why: the reference's word only prepares the battle, which starts as its
interpreter gives the hand back: its scripts set `battle_can_lose` after
the word. Its variables are reset after a battle played; the engine
resets them after a battle not played too (an unknown trainer), so a
later trainer battle command does not read them.

Why: the reference reads its `troop_id` only to tell a wild battle
(troops 1 and 30) from a trainer's: 4, 5 and 6 (a gym leader's, the
Elite Four's, the champion's) play as 3.

Why: Better than the reference: troop 1 or 30 does not turn the word
into a wild encounter drawn where the player stands, or into no battle at
all where none is drawn.

### SCR-062 In a Studio project, two trainers fight side by side, a friend beside the player

- **Given** `start_double_trainer_battle(3, 4)`, **when** played,
  **then** `trainer_3` and `trainer_4` fight together.
- **Given** `start_double_trainer_battle_with_friend(6, 0, 5)`, **when**
  played, **then** `trainer_6` alone, `trainer_5` beside the player, two
  at a time; variables 35 and 36 are 0 after.

Tests: `tests/studio/battle_words_test.gd::test_two_trainers_fight_side_by_side`,
`tests/studio/battle_words_test.gd::test_a_trainer_and_a_friend_fight_together_a_second_trainer_0_none`

### SCR-077 In a Studio project, three trainers fight together, three at a time

`start_triple_trainer_battle(3, 4, 7)` puts the third trainer in
variable 37, as the reference's, the friend's variable 36 left as it is.

- **Given** `start_triple_trainer_battle(3, 4, 7)`, then the script
  reads variables 37 and 36, **when** played, **then**
  `trainer_3`, `trainer_4` and `trainer_7` fight together, a triple; 37
  was 7 and 36 was 0; variables 8 and 35 to 38 are 0 after.

Tests: `tests/studio/battle_words_test.gd::test_three_trainers_fight_together_three_at_a_time_their_variables_0_after`

### SCR-084 In a Studio project, three trainers fight beside two friends

`start_triple_trainer_battle_with_friend(3, 4, 7, 5, 6)` puts the third
trainer in variable 37, the friend in 36 and the second friend in 38, as
the reference's; the battle reads them (TRN-074) and the two friends
fight beside the player (TRN-085).

- **Given** `start_triple_trainer_battle_with_friend(3, 4, 7, 5, 6)`, then
  the script reads variable 38, **when** played, **then** `trainer_3`,
  `trainer_4` and `trainer_7` fight `trainer_5` and `trainer_6` beside the
  player, a triple; 38 was 6; variables 8 and 35 to 38 are 0 after.

Tests: `tests/studio/battle_words_test.gd::test_three_trainers_and_two_friends_fight_three_at_a_time_their_variables_0_after`

### SCR-063 In a Studio project, a wild battle word fights a species, two together, or a Pokémon made

`call_battle_wild` is played once the script ends, `battle_can_lose`
false at once; a Pokémon made or kept by the script is fought itself and
keeps what the battle did to it (BTL-109). Then two ticks' wait.

- **Given** `battle_can_lose` true, `call_battle_wild(:flamon, 3)` and a
  `battle_proc` adding to a variable, then another script's
  `call_battle_wild(:flamon, 4, :plainmon, 6)` and `battle_can_lose` true
  after it, **when** both are won, **then** a Flamon level 3 alone, which
  could not be lost, then both together, which could; the proc was
  called once, with 0.
- **Given** a Flamon made by `pokemon_from_hash` and
  `call_battle_wild(it, nil)`, **when** won, **then** that Flamon was
  fought and the proc reads its 0 HP.

Tests: `tests/studio/battle_words_test.gd::test_a_wild_battle_word_of_a_species_or_two_together`,
`tests/studio/battle_words_test.gd::test_a_wild_battle_word_against_a_pokemon_made_it_keeps_what_the_battle_did`

### SCR-064 In a Studio project, a trainer walks up to the player, its eye music a file or a trainer's

`trainer_eye_sequence(phrase, eye_bgm: …, exclamation_se: …)` is the
trainer's sight (`WgEventTrainerSight`), the list's next command waiting
for it: a music the game has, or Studio's trainer whose encounter music
plays (a number); none, the `audio` config's `trainer_eye`. Its
exclamation, an effect; none, the `exclamation` sound. Either may be an
array with its volume and pitch in hundredths. Its phrase may name a
line of Studio's files.

- **Given** event 1 three cells above the player, **when**
  `trainer_eye_sequence("Hey, you!", eye_bgm: "spotted - lass.ogg")` runs,
  **then** it walks up next to the player, both face each other, that
  music plays over the map's and "Hey, you!" is said.
- **Given** `eye_bgm: 13`, **then** `trainer_13`'s eye music plays.
- **Given** `eye_bgm: ["spotted.ogg", 80, 110]` and `exclamation_se:
  ["surprised", 50, 150]`, **then** `surprised` plays at 0.5 and 1.5 as
  it spots the player, `spotted.ogg` at 0.8 and 1.1 (TRN-114);
  `exclamation_se: "pop"`, `pop` as it is.

Tests: `tests/studio/battle_words_test.gd::test_a_trainer_walks_up_its_eye_music_a_file_or_a_trainer_s_then_speaks`,
`tests/studio/battle_words_test.gd::test_a_trainer_walks_up_with_its_sounds_volume_and_pitch_in_hundredths`

### SCR-065 In a Studio project, a battle a script describes is played with its team and its music

`battle_info_of(1)` describes a battle against `trainer_1`, the player's
party in `parties[0][0]`; `setup_start_battle(info)` plays it once the
script ends, as the script left `game_temp`. Its fourth number, as the
reference's, is a third trainer: `battle_info_of(1, 2, 0, 3)`, a triple;
its third and fifth, two friends: `battle_info_of(1, 0, 4, 0, 5)`.

- **Given** the party screen's team the second of two Pokémon, the
  description's party that team, its music `xy_trainer_battle` and
  `battle_can_lose` true, **when** played, **then** only that Pokémon
  fights for the player, the music plays and the battle may be lost.
- **Given** `setup_start_battle(battle_info_of(1, 2, 0, 3))`, **when**
  played, **then** `trainer_1`, `trainer_2` and `trainer_3` fight
  together, a triple.
- **Given** `setup_start_battle(battle_info_of(1, 0, 4, 0, 5))`, **when**
  played, **then** `trainer_4` and `trainer_5` fight beside the player, a
  triple.

Tests: `tests/studio/battle_words_test.gd::test_a_battle_described_is_played_its_team_its_music_as_the_script_left_it`,
`tests/studio/battle_words_test.gd::test_a_battle_described_with_a_third_trainer_is_a_triple`,
`tests/studio/battle_words_test.gd::test_a_battle_described_with_two_friends_puts_both_beside_the_player`

Why: the reference's arena gives a battle the team the player chose
(TRN-076).

### SCR-069 In a Studio project, a script describes its foe by hand and caps the battle's levels

`info.add_party(1, party, name, klass, battler, bag, base_money, ai_level,
victory_text, defeat_text)` describes a trainer (TRN-077):
- `party`: Pokémon made by `pokemon_from_hash`;
- `battler`: the picture in `graphics/battlers/`, by its name in any case;
- `bag`: the items it may use, `{id: count}`;
- `base_money`: its money per level;
- `victory_text`: what it says once it won;
- `defeat_text`: what it says once it lost.

Either text may name a line of Studio's files (`"17, 225 …"`).
`info.max_level` caps the levels (TRN-078). Trainers described one after
another fight in Studio's places: the first, the second, then the third,
the friends' places skipped.

- **Given** a description of Marie, her Scizor holding its Mega stone,
  Mega Glasses in her bag, AI 4, money 255, and a cap of 32, **when** it is
  played, **then** her name, class and picture are shown. Her Scizor
  fights at 32 and Mega Evolves. Once the battle is won, her defeat text is
  said and the party is as before.
- **Given** three trainers described, Ann, Bob and Cid, **when** played,
  **then** the three fight together, a triple.

Tests: `tests/studio/battle_words_test.gd::test_a_foe_described_by_hand_is_fought_capped_its_words_hers`,
`tests/studio/battle_words_test.gd::test_three_foes_described_by_hand_fight_together_three_at_a_time`

Why: the arena's Marie is described in her script, not in Studio's
trainers.

### SCR-070 In a Studio project, a battle's `battle_id` plays the game's battle script, written with Studio's words

`info.battle_id = 3` gives the battle the game's battle script 3
(`studio/battle_scripts/00003.gd`, the `wildgrass/studio/battle_scripts`
setting's folder), a new one each battle; none there, the battle plays
without, logged once. A battle script extends `studio_battle_script.gd`, a
`WgBattleScript` with Studio's words: `show_message(battle, texts…)` (lines
waiting for Confirm), `show_event_message(battle, texts…)` (its trainer
coming in to say them), `bgs_play(battle, name, volume, pitch)` and
`bgs_fade(battle, milliseconds)` (the ambience, Studio's name in any case),
`bgm_pitch(battle, pitch)` (the music, from where it is, Studio's 100 its
own); each text a line of Studio's files (`"17, 206 …"`) or words.

- **Given** a script setting `battle_id` 3 and the game's battle script 3
  speaking as the battle begins, **when** the battle is played, **then**
  its trainer comes in and says its line, held.
- **Given** `battle_id` 4 and no such script, **then** the battle is
  played without, a problem logged.

Tests: `tests/studio/battle_scripts_test.gd::test_a_battle_id_plays_the_game_s_battle_script`,
`tests/studio/battle_scripts_test.gd::test_a_battle_id_with_no_script_plays_without_logged`,
`tests/studio/battle_scripts_test.gd::test_studio_s_words_are_the_engine_s_events`

Why: better than the reference: a battle script's turn end is called.
The reference's sample script says its last words and quickens its music
at a moment its battles never reach.

### SCR-071 In a Studio project, `add_trainer` describes Studio's trainer, its party a list the script edits

`add_trainer(info, 1, 9)` (the reference's `BattleInfo.add_trainer`) adds
Studio's trainer 9 to the foe's side: its Pokémon made, a list the script
may change (`info.parties[1][0]`), the rest its own (name, class,
pictures, bag, AI, money, words). The friend's side (0) is not read.

- **Given** Studio's trainer 9 with five Pokémon, **when** a script adds
  it, takes its fourth out and plays the battle, **then** the trainer
  fought is trainer 9's name and pictures, with the four Pokémon left.

Tests: `tests/studio/battle_scripts_test.gd::test_add_trainer_describes_studio_s_trainer_its_party_a_list_to_edit`

### SCR-072 In a Studio project, a list's scripts share the reference's `@name`s

`ivars` holds what the reference's scripts keep in `@name`: shared by
the scripts of one list as it runs, from one script to the next.

- **Given** a list whose first script sets `ivars.reward` and whose second
  reads it, **when** it runs, **then** the second reads the first's.
- **Given** another list, **then** it does not see it.

Tests: `tests/studio/battle_scripts_test.gd::test_a_list_s_scripts_share_their_ivars`

### SCR-073 In a Studio project, `receive_pokemon_sequence` gives a Pokémon, says so and asks its nickname

As `add_pokemon` (PKM-051), then Studio's `received_creature` jingle,
"{player} received {pokemon}!" (8999:15); "Would you like to give your
Pokémon a nickname?" (8999:16): yes, the naming screen, then "So, you've
decided its nickname will be {nickname}?" (8999:17) unless unchanged, no
taking the name back and asking again; sent to a box, "{nickname} was
sent to {box}." (8999:18). A Pokémon of a party described by hand is
given as the list holds it, untouched by the battle it fought in.

- **Given** a trainer's Pokémon kept aside (`ivars`), the battle fought,
  its move used, and the party full, **when** it is received and named
  "Lati", **then** a box holds Lati, its PP full, after the jingle and the
  four lines.

Tests: `tests/studio/battle_scripts_test.gd::test_receive_pokemon_sequence_gives_names_and_its_pp_are_full`

Why: better than the reference: the arena's reward has its PP full. The
reference's copy shares its moves with the battle's, which spent them.

### SCR-074 In a Studio project, `game_trainer.playing_girl` says whether a girl is played

- **Given** the player defined a girl, **when** a script reads
  `game_trainer.playing_girl`, **then** it is true; a boy, false.

Tests: `tests/studio/battle_scripts_test.gd::test_playing_girl_is_the_player_s_gender`

### SCR-075 In a Studio project, each of Studio's battle scripts gets a file to write; a written one's lines are kept

Each `Data/Events/Battle/<number> <name>.rb` without the game's
`studio/battle_scripts/<number>.gd` gets
`studio/battle_scripts/to_translate/<number>.gd`: its Ruby quoted, the
modules' names hidden, Studio's comments left out. A written one's lines
of Studio's files (`"17, 206 …"`) are imported as the messages' words,
and the text variables its Ruby sets (`[PLAYER]`). A script written that
calls `receive_pokemon_sequence` has Studio's lines 8999:15 to 18
imported.

- **Given** battle scripts 2 and 3, 3 written, **when** the maps are
  imported, **then** 2 has its file to write, and 3's lines are in the
  messages' words.
- **Given** an event's script written calling `receive_pokemon_sequence`,
  **when** it is taken, **then** lines 8999:15 to 18 are in the messages'
  words.

Tests: `tests/studio/battle_scripts_test.gd::test_each_battle_script_gets_a_file_to_write_a_written_one_s_lines_kept`

### SCR-066 In a Studio project, the battles' background a script names is the engine's

`game_temp.battleback_name = 'back_ice'` is Change Map Settings'
background (SCR-059): the game's `graphics/battlebacks/back_ice.png`
until the next warp; an empty name, the map's.

- **Given** `back_ice` in the game, **when** a script names it, **then**
  the battles show it; **when** a script names "", **then** none.

Tests: `tests/studio/battle_words_test.gd::test_the_battles_background_a_script_names_until_the_next_warp`

### SCR-067 In a Studio project, a character's opacity is set as Studio's scripts set it, until its page is set again

- **Given** event 4, **when** a script sets `get_character(4).opacity = 0`,
  **then** it shows not at all and reads 0, the player 255; **when** its
  page is set again, **then** it shows whole.

Tests: `tests/studio/script_context_characters_test.gd::test_a_character_s_opacity_as_studio_s_scripts_set_it_its_page_set_again_gives_it_back`

Why: the reference's scripts hide a Pokémon's event once it is caught or
beaten; its page's opacity comes back when the event is refreshed.

### SCR-068 In a Studio project, a character looks to an event by its number, or to a character

`look_to(target)` turns it along the longer gap to event `target` of the
map shown, or to a character; up or down when the gaps are equal. An
event it does not find, nothing.

- **Given** the player at (5, 6), event 5 at (9, 5), event 6 at (1, 7)
  and event 4 at (2, 3), **when** `gp.look_to(5)`, **then** it faces
  right; **when** `gp.look_to(6)`, **then** left; **when**
  `gp.look_to(get_character(4))`, **then** up; **when** `gp.look_to(9)`
  or `gp.look_to(nil)`, **then** still up.

Tests: `tests/studio/script_context_characters_test.gd::test_a_character_looks_to_an_event_by_its_number_or_itself_along_the_longer_gap`

Why: Better than the reference: it looks only for an event's number, so
a script giving it an event, as the sample's common event 3 does, turns
nobody; the engine turns toward that event.
