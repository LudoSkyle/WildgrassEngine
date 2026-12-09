# Events

This page states what the engine does for events today, and why where it
differs from the reference: an event's pages and what starts them, the
lists of commands and their scripts, the moves, transfers and conditions
they use, the screen and sound around them, quests, and what a Studio
project's events become. How to use them: the wiki's
[Add an event](../wiki/Add-an-event.md),
[Event commands](../wiki/Event-commands.md),
[Write an event script](../wiki/Write-an-event-script.md),
[Add a common event](../wiki/Add-a-common-event.md),
[Make an NPC move](../wiki/Make-an-NPC-move.md),
[Control the screen](../wiki/Control-the-screen.md),
[Show a picture](../wiki/Show-a-picture.md),
[Show an emotion](../wiki/Show-an-emotion.md),
[Set up a quest](../wiki/Set-up-a-quest.md) and
[Write Studio's scripts by hand](../wiki/Studio-Write-scripts-by-hand.md).
How they are built: the designs [21, events](../design/21-events.md),
[22, event scripts](../design/22-event-scripts.md),
[22b, scripts written by hand](../design/22b-scripts-by-hand.md),
[32, items that start a common event](../design/32-event-items.md) and,
for quests, [7, the story](../design/07-story.md#quests). A trainer's sight
and its battle are on the [trainers](trainers.md) page; the day's tones
and the weather themselves on the time and weather page
(`time-and-weather.md`).

## An event and its pages

### EVT-001 An event shows the last of its pages whose condition holds, chosen again as the story changes

The page is chosen again at the next frame, not at once; the same page
chosen again changes nothing.

- **Given** three pages, the second on `switch_2`, the third on
  `switch_3`, **when** `switch_3` is set, **then** the first still shows
  until the next frame, then the third; setting `switch_2` keeps the
  third.

Tests: `tests/events/events_test.gd::test_an_event_shows_its_last_page_whose_condition_holds_chosen_again_as_the_story_changes`

### EVT-002 With no page, an event is not there, but stays in the tree

- **Given** an event whose only page's condition fails, **when** the
  player faces it and presses the action key, **then** nothing shows,
  nothing blocks, nothing starts, and the node is still there.

Tests: `tests/events/events_test.gd::test_no_page_hides_it_it_neither_blocks_nor_starts_but_stays`

### EVT-003 An event blocks its cell when it shows something and is not through

`invisible_blocker` blocks with nothing shown.

- **Given** three events, one showing, one `through`, one showing
  nothing, **when** the cells are asked, **then** only the first blocks.

Tests: `tests/events/events_test.gd::test_it_blocks_when_it_shows_and_is_not_through`

## Starting

### EVT-004 The action key starts the event faced, which faces the player while its list runs, then turns back

The player is held until the list ends.

- **Given** an event facing left, **when** the player talks to it and its
  list waits half a second, **then** it faces the player and the player
  is held; at the end it faces left again and the player is free.

Tests: `tests/events/events_test.gd::test_the_action_key_starts_the_event_faced_which_turns_to_the_player_then_back`,
`tests/events/events_test.gd::test_while_a_list_runs_the_event_faces_the_player_and_the_player_is_held`

### EVT-005 A touch event starts when the player steps onto it, or bumps into it

- **Given** a `TOUCH` event that can be stepped on, **when** the
  player's step ends on it, **then** it starts.
- **Given** a `TOUCH` event that blocks, **when** the player walks into
  it, **then** the step fails and it starts.

Tests: `tests/events/events_test.gd::test_a_touch_event_starts_stepped_on_or_bumped_into`

### EVT-006 The action key starts a touch event faced that blocks, as bumping into it would

Not one that can be stepped on, nor one under the player, nor a
parallel one.

- **Given** a `TOUCH` or `EVENT_TOUCH` event that blocks, **when** the
  player faces it and presses the action key, **then** it starts.
- **Given** a `TOUCH` event that is `through`, **when** the player faces
  it and presses the action key, **then** nothing starts.

Tests: `tests/events/events_test.gd::test_the_action_key_starts_a_touch_event_faced_that_blocks_as_bumping_into_it`,
`tests/events/events_test.gd::test_the_action_key_starts_an_event_touch_event_faced_that_blocks`,
`tests/events/events_test.gd::test_the_action_key_never_starts_a_touch_event_faced_that_is_stepped_on`,
`tests/events/events_test.gd::test_the_action_key_never_starts_a_touch_event_under_the_player`,
`tests/events/events_test.gd::test_the_action_key_never_starts_a_parallel_event_faced`

### EVT-007 The action key starts an action event under the player

- **Given** an `ACTION` event the player stands on, facing nothing,
  **when** the action key is pressed, **then** it starts.

Tests: `tests/events/events_test.gd::test_an_action_event_under_the_player_starts_only_from_its_cell`

### EVT-008 The action key reaches across a counter, unless an event stands on it

- **Given** a counter between the player and an event, **when** the
  action key is pressed, **then** the event behind it starts; with an
  event on the counter, that one starts instead.

Tests: `tests/events/events_test.gd::test_the_action_key_reaches_an_event_past_a_counter_unless_one_is_on_it`

### EVT-009 Only an event on the player's level starts

- **Given** events on level 1 faced, under, bumped into and stepped on
  by a player on level 0, **when** each is tried, **then** none starts;
  back on level 0, the one faced starts.

Tests: `tests/events/events_test.gd::test_an_event_on_another_level_starts_neither_by_the_action_key_nor_by_touch`

Why: the reference also starts an event of a close height; the engine
starts only one of the player's level, where it blocks.

### EVT-010 A moving event is on the cell its step goes to, from the step's first frame

One walking away from the cell faced is not talked to; one walking into
it is; one walking into the cell the player bumps into is touched.

- **Given** an event stepping away from the cell the player faces,
  **when** the action key is pressed mid-step, **then** nothing starts.
- **Given** a `TOUCH` event stepping into the cell the player walks
  toward, **when** the player's step fails against it, **then** it
  starts.

Tests: `tests/events/events_test.gd::test_the_action_key_never_starts_an_event_stepping_away_from_the_cell_faced`,
`tests/events/events_test.gd::test_the_action_key_never_starts_an_event_under_the_player_stepping_away`,
`tests/events/events_test.gd::test_the_action_key_starts_an_event_stepping_into_the_cell_faced_facing_the_player_once_in`,
`tests/events/events_test.gd::test_a_touch_event_stepping_into_the_cell_the_player_bumps_into_starts`

### EVT-011 An event in the air is on no cell until it lands

- **Given** an event jumping into the cell the player faces, **when** the
  action key is pressed mid-jump, **then** nothing starts; once it has
  landed, it starts.

Tests: `tests/events/events_test.gd::test_an_event_jumping_into_the_cell_faced_is_talked_to_only_once_landed`,
`tests/events/events_test.gd::test_a_touch_event_jumping_into_the_cell_bumped_into_starts_only_once_landed`

### EVT-012 An event started mid-step ends its step, then faces the player

If its list is over by then, it does not turn.

- **Given** an event stepping into the cell faced, **when** the player
  talks to it, **then** it keeps its way until its step ends, then faces
  the player.

Tests: `tests/events/events_test.gd::test_the_action_key_starts_an_event_stepping_into_the_cell_faced_facing_the_player_once_in`,
`tests/events/events_test.gd::test_an_event_started_mid_step_and_done_before_it_ends_does_not_turn_to_the_player`

Why: the reference turns it at once, so that it slides sideways into its
cell.

### EVT-013 An autorun holds the player until its page changes

- **Given** an `AUTORUN` page whose list sets its local switch, **when**
  it runs, **then** the player is held, then the next page shows and the
  player is free.

Tests: `tests/events/events_test.gd::test_an_autorun_runs_again_until_its_page_changes_holding_the_player`

### EVT-014 A parallel list runs beside the player, again and again, until its page changes

A new parallel page drops the list of the page before.

- **Given** a `PARALLEL` page adding 1 to a variable, **when** a third of
  a second passes, **then** the variable grew several times and the player
  was never held; once its page changes, it stops.

Tests: `tests/events/events_test.gd::test_a_parallel_list_runs_beside_and_again_and_stops_with_its_page`,
`tests/events/events_test.gd::test_a_new_parallel_page_drops_the_list_of_the_page_before`

### EVT-015 A list holding the player goes on to its end whatever its event becomes

Its page changing, or its map freed by a warp.

- **Given** a list that changes its own event's page, then waits,
  **when** it runs, **then** its last command still runs.
- **Given** a list waiting, **when** a warp frees its map, **then** it
  ends and the player is free.

Tests: `tests/events/events_test.gd::test_a_list_goes_on_after_its_event_changes_page`,
`tests/events/events_test.gd::test_a_list_goes_on_after_a_warp_frees_its_map`

### EVT-016 An event freed by another list before its turn runs nothing

- **Given** two parallel events, the first freeing the second, **when** a
  frame runs, **then** the second's list does not run.

Tests: `tests/events/scripts_test.gd::test_an_event_freed_by_a_list_before_its_turn_runs_nothing`

### EVT-017 A game started or loaded keeps no list nor route imposed of the one before

The events' own ways of moving go on.

- **Given** a list looping and a route imposed, **when** every list is
  stopped (a new game, a game loaded), **then** no list runs, no route is
  imposed, the player is free.
- **Given** an event wandering by itself, **when** every list is stopped,
  **then** it still wanders.

Tests: `tests/events/events_test.gd::test_a_game_started_or_loaded_keeps_no_list_nor_route_of_the_one_before`,
`tests/events/events_test.gd::test_a_game_loaded_ends_every_route_though_a_walker_with_one_was_freed`,
`tests/events/events_test.gd::test_an_event_moving_by_itself_goes_on_after_a_game_is_loaded`

## The lists' flow

### EVT-018 A branch runs its block or its else

A switch on or off, a variable against a number or another variable.

- **Given** switch 7 off and two variables at 5, **when** a list branches
  on them, **then** the else of "switch 7 on", the block of "switch 7
  off" and the block of "variable 1 at least variable 2" run.

Tests: `tests/events/events_test.gd::test_conditions_branch_and_else`

### EVT-019 A loop repeats until a break, which leaves only the loop it is in

A jump goes to its label.

- **Given** a loop adding 1 until 3 then breaking, then a jump over a
  command to a label, **when** it runs, **then** the variable is 3 and
  the command jumped over never ran.
- **Given** a loop inside a loop, **when** the inner one breaks, **then**
  the outer one goes on.

Tests: `tests/events/events_test.gd::test_a_loop_repeats_until_a_break_and_a_jump_goes_to_its_label`,
`tests/events/events_test.gd::test_a_break_leaves_only_the_loop_it_is_in`,
`tests/events/events_test.gd::test_a_break_skips_a_loop_that_follows_it_in_the_same_body`

### EVT-020 A loop that never waits gives the frame back

- **Given** a loop with no wait, **when** a frame runs, **then** it runs
  a bounded number of commands and the game goes on.

Tests: `tests/events/events_test.gd::test_a_loop_that_never_waits_gives_the_frame_back`

### EVT-021 Variables are floored and kept within ±99 999 999; a division by zero changes nothing

- **Given** -7, **when** it is divided by 2, **then** it is -4; -7 modulo
  3 is 2; 99 999 998 + 5 is 99 999 999; 4 divided by 0 stays 4.

Tests: `tests/events/events_test.gd::test_variables_take_each_operation_floored_and_kept_within_bounds`

### EVT-022 A local switch belongs to its event; erasing an event hides it

The list that erases it goes on to its end.

- **Given** a list that sets local switch A, erases its event, then sets a
  switch, **when** it runs, **then** A is set for that event, the event
  shows no page, and the switch is set.

Tests: `tests/events/events_test.gd::test_a_local_switch_belongs_to_its_event_and_erasing_hides_it`

### EVT-023 A command the engine has no class for is told once and the list goes on

One that says what it is (a script to write) is told by that, not by
its code.

- **Given** a list with command 999 twice, then a raw script, **when** it
  runs, **then** "command 999" is logged once, the script's file to write
  once, and the list ends.

Tests: `tests/events/events_test.gd::test_a_command_with_no_class_yet_is_told_once_and_the_list_goes_on`

## Common events

### EVT-024 A common event is called by number, and runs by itself while its switch is on

A common event that does not exist is logged once, and the list goes on.

- **Given** common event 4 and an autorun common event 9 on `switch_8`,
  **when** a list calls 4 then 77, **then** 4's commands run, "common
  event 77" is logged once and the list ends; setting `switch_8` runs 9.

Tests: `tests/events/events_test.gd::test_a_common_event_is_called_and_runs_by_itself_while_its_switch_is_on`

### EVT-025 A common event wanted waits while a screen is open, and goes first

- **Given** a common event wanted while the bag is open, and an autorun
  common event ready, **when** frames pass, **then** neither runs; once
  the bag closes, the wanted one runs first.

Tests: `tests/bag/event_items_test.gd::test_a_common_event_wanted_waits_while_a_screen_is_open_and_goes_first`

## Items that start a common event

### EVT-026 An event item used says so, closes the bag and the menu, then its common event runs on the map

- **Given** the Old Rod (kind `event`) used from the bag of the menu,
  its condition holding, **when** "Ash used the Old Rod." is read,
  **then** the bag and the menu are closed, and its common event runs.

Tests: `tests/bag/event_items_test.gd::test_used_from_the_bag_of_the_menu_it_says_so_then_closes_both_and_its_event_runs_on_the_map`,
`tests/bag/event_items_test.gd::test_from_the_bag_opened_by_its_key_the_bag_closes`,
`tests/bag/event_items_test.gd::test_from_the_shortcuts_the_screen_closes_and_the_event_runs_refused_it_stays`

### EVT-027 An event item whose condition fails says "not now", and nothing is used or closed

- **Given** the Old Rod's condition false, **when** it is used, **then**
  "Ash! This isn't the time for that!" is said, the bag stays open and no
  common event runs.

Tests: `tests/bag/event_items_test.gd::test_its_condition_failing_it_says_not_now_and_nothing_is_used_or_closed`,
`tests/bag/event_items_test.gd::test_from_the_shortcuts_the_screen_closes_and_the_event_runs_refused_it_stays`

Why: the reference ties the condition to the common event's number, in
code; the engine puts it on the item (`data.condition`), where a game
sees and changes it.

### EVT-028 An event item used up leaves the bag before its common event runs

- **Given** an Escape Rope, consumed, **when** it is used, **then** it is
  out of the bag before its common event runs.

Tests: `tests/bag/event_items_test.gd::test_one_used_up_leaves_the_bag_before_its_event_one_kept_stays`

### EVT-029 An event item naming no common event is logged, and nothing is used, said or closed

- **Given** an item naming common event 77, which does not exist, **when**
  it is used, **then** "no common event 77 to start" is logged, it stays
  in the bag, nothing is said, the bag stays open.

Tests: `tests/bag/event_items_test.gd::test_a_common_event_that_does_not_exist_is_logged_and_nothing_is_used_said_or_closed`

Why: the reference takes the item, then stops the game with an error.

### EVT-030 In a Studio project, an event item gets its common event and the reference's condition

- **Given** Studio's Old Rod, bike and Escape Rope, **when** they are
  read, **then** they start common events 22, 11 and 13, on facing water,
  on `switch_23|switch_20|switch_21`, and on `switch_21`.

Tests: `tests/studio/items_test.gd::test_studio_s_event_items_start_their_common_event_on_the_reference_s_condition`

## Messages

### EVT-031 A message holds its list until it is read

- **Given** a list saying "Hello." then setting a switch, **when** it
  runs, **then** the switch waits until the message is read.

Tests: `tests/events/messages_test.gd::test_a_message_holds_the_list_until_it_is_read`

### EVT-032 A choice runs the block of the answer taken; cancel answers as RPG Maker says

A choice follows its message as its question, or asks alone. Cancel 0
does nothing; `n` takes the answer `n - 1`, or the cancel's own block.

- **Given** "Pick?" then a choice, **when** the second answer is taken,
  **then** only its block runs.
- **Given** cancel set to the second answer, **when** the player
  cancels, **then** the second answer's block runs.

Tests: `tests/events/messages_test.gd::test_a_message_then_a_choice_asks_and_its_when_runs`,
`tests/events/messages_test.gd::test_cancel_answers_as_rpg_maker_says`,
`tests/events/messages_test.gd::test_a_choice_alone_asks_with_no_message`

### EVT-033 A number asked goes into its variable; cancel does nothing

- **Given** a number of two digits into variable 4, **when** the player
  cancels, then raises it to 3 and confirms, **then** variable 4 is 3.

Tests: `tests/events/messages_test.gd::test_a_number_goes_into_its_variable_and_cancel_does_nothing`

### EVT-034 One message at a time: another list's waits its turn, and is dropped with its list

- **Given** a parallel list and the player's list each saying a message,
  **when** both run, **then** one is said, then the other once it is
  read.
- **Given** a parallel list waiting its turn, **when** its page goes
  before its turn, **then** its message is never said.

Tests: `tests/events/messages_test.gd::test_one_message_at_a_time_another_list_waits_its_turn`,
`tests/events/messages_test.gd::test_a_message_waiting_its_turn_is_not_kept_when_its_list_is_dropped`,
`tests/events/messages_test.gd::test_a_list_set_up_again_drops_what_the_one_before_waited_for`

### EVT-035 Text options move the next messages; `[look_to=n]` turns the player toward event n

- **Given** text options at the top and "[look_to=2]Look.", **when** it
  is said, **then** it shows at the top and the player faces event 2.

Tests: `tests/events/messages_test.gd::test_text_options_move_the_messages_and_look_to_turns_the_player`

### EVT-036 A message style dresses every next message until emptied, the player's back then

A message without its frame stays bare.

- **Given** style `m_22`, two messages, one without its frame, then the
  style emptied, **when** they are said, **then** `m_22`, `m_22`, bare,
  then the player's frame.

Tests: `tests/events/messages_test.gd::test_a_message_style_dresses_every_next_message_until_emptied`

### EVT-037 A message window dresses the next message alone, and may go on once written

It waits while another message is under way.

- **Given** a window `m_18`, speaker `m_2`, `skip`, **when** two messages
  follow, **then** the first has them and goes on once written, the
  second has none.

Tests: `tests/events/messages_test.gd::test_a_message_window_dresses_the_next_message_alone_none_without_its_frame`,
`tests/events/messages_test.gd::test_a_message_window_waits_while_another_message_is_under_way`

## Moving

### EVT-038 A route imposed moves its character, then lets go

A list can wait for the routes it imposed; one that only changes looks
ends at once.

- **Given** a route of two steps right and a turn up imposed on an event,
  **when** it ends, **then** the event is two cells right facing up and
  moves by its page again.
- **Given** a list imposing three steps then waiting for moves, **when**
  it runs, **then** what follows waits until the third step.

Tests: `tests/events/moves_test.gd::test_a_route_imposed_moves_its_character_then_lets_go`,
`tests/events/moves_test.gd::test_a_list_waits_for_the_routes_it_imposed`,
`tests/events/moves_test.gd::test_an_imposed_route_s_first_commands_run_at_once_one_that_only_changes_looks_ends_there`,
`tests/events/moves_test.gd::test_a_parallel_list_imposing_looks_every_frame_does_not_hold_a_wait_for_moves`

### EVT-039 Waiting for one character's moves lets another's go on

- **Given** a slow route and a quick one, **when** a list waits for the
  quick one's character, **then** it goes on while the slow one still
  moves.

Tests: `tests/events/led_and_animated_test.gd::test_waiting_for_one_character_s_moves_lets_another_s_go_on`

### EVT-040 A blocked step is tried again, unless the route is skippable

- **Given** two routes blocked on their first step, one skippable,
  **when** they run, **then** the first stands there, the second takes
  its next step.

Tests: `tests/events/moves_test.gd::test_a_blocked_step_is_tried_again_unless_the_route_is_skippable`

### EVT-041 Moves keep RPG Maker's 60 ticks a second, whatever the frame rate

A jump of `d` cells lasts `(10 + d − speed) × 2` ticks.

- **Given** a wait of 15 ticks then a step, **when** it runs at 60 or 120
  frames a second, **then** the step starts after a quarter of a second.
- **Given** a jump of two cells at speed 3, **when** it runs, **then** it
  is in the air 18 ticks.

Tests: `tests/events/moves_test.gd::test_a_route_keeps_rpg_maker_s_time_at_any_frame_rate`,
`tests/events/moves_test.gd::test_a_route_jump_takes_rpg_maker_s_ticks`

### EVT-042 A route changes the pace, a switch, through, the facing, the depth, the opacity and the look

- **Given** a route setting speed 4, switch 7, through, a step, fixed
  direction, on top, opacity 51 and no graphic, **when** it runs,
  **then** each holds after it.

Tests: `tests/events/moves_test.gd::test_a_route_changes_pace_look_through_and_more`

### EVT-043 A page's route repeats, or runs once

- **Given** a page's route right then left repeated, and another of one
  step down, **when** time passes, **then** the first paces between two
  cells, the second took its step once.

Tests: `tests/events/moves_test.gd::test_a_page_route_repeats_or_runs_once`

### EVT-044 An event moving by itself stands its frequency between moves, and never while its list runs

A route that only turns stands it between turns too.

- **Given** frequency 3, **when** a page route only turns, **then** it
  turns twice in 3.5 seconds (102 ticks between).
- **Given** an event wandering, **when** its list starts, **then** it
  stands still until the list ends.

Tests: `tests/events/moves_test.gd::test_moving_by_itself_waits_its_frequency_and_stops_while_its_list_runs`,
`tests/events/moves_test.gd::test_a_page_route_that_only_turns_stands_its_frequency_between_turns`,
`tests/events/moves_test.gd::test_an_event_of_a_map_just_built_moves_by_itself`

### EVT-045 A route imposed on the player moves it while a list holds it

- **Given** a list imposing two steps up on the player, then waiting,
  **when** it runs, **then** the player is held and walks two cells up.

Tests: `tests/events/moves_test.gd::test_a_route_imposed_on_the_player_moves_it_while_a_list_holds_it`

### EVT-046 A new page ends the route imposed on its event

- **Given** a route imposed on an event, **when** a new page shows,
  **then** the route ends before its step.

Tests: `tests/events/moves_test.gd::test_a_new_page_ends_the_route_imposed_on_its_event`

### EVT-047 An event-touch event walking into the player starts

- **Given** an `EVENT_TOUCH` event coming toward the player, **when** its
  step into the player fails, **then** it starts.

Tests: `tests/events/moves_test.gd::test_an_event_touch_event_walking_into_the_player_starts`

### EVT-048 A step at random within a zone never leaves it; outside it, the walker steps toward its centre

The zone is counted from the map's origin; a way out of the zone, or
blocked inside it, is no step and no turn; it stands its frequency
between steps.

- **Given** a zone of 3 × 2 cells, **when** an event wanders in it ten
  seconds, **then** every cell it stood on is in the zone.
- **Given** an event outside its zone, **when** it wanders, **then** each
  step brings it nearer the centre, then it stays in.

Tests: `tests/events/zoned_moves_test.gd::test_a_step_at_random_within_a_zone_never_leaves_it_counted_from_the_map_s_origin`,
`tests/events/zoned_moves_test.gd::test_outside_its_zone_it_steps_toward_its_centre_then_stays_in`,
`tests/events/zoned_moves_test.gd::test_a_way_out_of_its_zone_is_no_step_and_no_turn`,
`tests/events/zoned_moves_test.gd::test_a_blocked_way_inside_its_zone_is_no_step_and_no_turn`,
`tests/events/zoned_moves_test.gd::test_it_stands_its_frequency_between_steps_within_its_zone`,
`tests/events/zoned_moves_test.gd::test_the_routes_service_steps_a_walker_that_moves_by_no_route`

### EVT-049 A step at random onto a kind of tile stays on it; off such a tile, no step

- **Given** a patch of grass, **when** an event wanders on grass ten
  seconds, **then** it never leaves the patch.
- **Given** an event off the grass, **when** it wanders, **then** it does
  not move.

Tests: `tests/events/zoned_moves_test.gd::test_a_step_at_random_onto_a_kind_of_tile_stays_on_it`,
`tests/events/zoned_moves_test.gd::test_off_such_a_tile_it_does_not_move`

## Transfers and places

### EVT-050 A transfer on the map shown moves the player and keeps the map's events

- **Given** a transfer to a cell of the map shown, **when** it runs,
  **then** the player is there facing its direction, the map is not
  built again, and the list goes on.

Tests: `tests/events/transfers_test.gd::test_a_transfer_on_the_map_shown_moves_the_player_and_keeps_its_events`

### EVT-051 After a transfer to another map, the list goes on there, its event forgotten

A local switch it names by number is still one of the map it started on.

- **Given** a list that transfers to `town`, then sets its own local
  switch A and event 1's B, **when** it runs, **then** the player is in
  `town`, no A is set, and B is `field/event_1:B`.

Tests: `tests/events/transfers_test.gd::test_a_transfer_to_another_map_goes_on_there_its_event_forgotten`

### EVT-052 A transfer by variables reads the map from its number

A number no map has is logged once and the list goes on.

- **Given** variable 1 at 9 (no map), then at 7 (`town`), **when** the
  transfer runs each time, **then** the first is logged and the second
  takes the player to `town` at the variables' cell.

Tests: `tests/events/transfers_test.gd::test_a_transfer_by_variables_reads_the_map_from_its_number`

### EVT-053 A transfer to no map is logged, and the list goes on

- **Given** a transfer to `nowhere`, **when** it runs, **then** the
  player stays, the map is logged, the next command runs.

Tests: `tests/events/transfers_test.gd::test_a_transfer_to_no_map_is_logged_and_the_list_goes_on`

### EVT-054 A transfer waits for a warp under way

- **Given** a warp under way, **when** a transfer is asked, **then** it
  waits for the warp's end, then moves the player.

Tests: `tests/events/transfers_test.gd::test_a_transfer_waits_for_a_warp_under_way`

### EVT-055 A transfer's dissolve lasts RPG Maker's 20 ticks

With no renderer, it keeps no picture and never waits for one.

- **Given** a transfer with `dissolve`, **when** it runs, **then** the
  screen is covered over 20 ticks, then uncovered.

Tests: `tests/events/transfers_test.gd::test_a_transfer_dissolves_in_rpg_maker_s_twenty_ticks`,
`tests/events/transfers_test.gd::test_the_dissolve_keeps_no_picture_without_a_renderer_and_never_waits_for_one`

### EVT-056 Arriving starts no touch event, but an event-touch one

- **Given** a `TOUCH` and an `EVENT_TOUCH` event on the cell arrived at,
  **when** the transfer ends, **then** only the `EVENT_TOUCH` one starts.

Tests: `tests/events/transfers_test.gd::test_arriving_starts_no_touch_event_but_an_event_touch_one`

### EVT-057 The maps a map's events transfer to are read ahead once it shows, not those by variables

- **Given** a map whose events transfer to `house`, and to `cave` by
  variables, **when** it shows, **then** `house` is read ahead, `cave`
  is not.

Tests: `tests/events/transfers_test.gd::test_the_maps_events_transfer_to_are_read_ahead`

### EVT-058 An event is placed on a cell, the cell of two variables, or swapped with another

- **Given** three commands, **when** they run, **then** event 2 is on its
  cell facing right, event 3 on the variables' cell, and the player and
  event 2 swapped.

Tests: `tests/events/transfers_test.gd::test_set_event_location_places_by_cell_and_variables_swaps_and_turns`

### EVT-059 A local switch of another event, or of another map, shows its page there

- **Given** a list setting event 2's B and `town`'s event 3's A, **when**
  it runs, **then** event 2 shows its page at once, and event 3 its page
  once the player arrives in `town`.

Tests: `tests/events/transfers_test.gd::test_a_local_switch_of_another_event_or_map_shows_its_page`

## Conditions

### EVT-060 A watcher sees the player ahead within its reach, with nothing between them

Not beyond, not aside, not past someone or a wall; a watcher `through`
sees as any other; a reach may differ by facing.

- **Given** a watcher of reach 4 facing down, **when** the player stands
  3 cells below it, then 5, then aside, then behind someone, **then** it
  sees the player only the first time.

Tests: `tests/events/conditions_test.gd::test_a_watcher_sees_the_player_ahead_within_its_reach_nothing_between`,
`tests/events/conditions_test.gd::test_a_watcher_through_sees_as_any_other_walls_stopping_it`,
`tests/events/conditions_test.gd::test_a_watcher_s_reach_follows_its_facing`

### EVT-061 A band sees the player aside, the way across clear, and may start a common event

Never further aside than its reach.

- **Given** a band 1 cell wide on each side and `then_common` 7, **when**
  the player stands one cell aside within the reach, **then** it is seen
  and common event 7 is wanted.

Tests: `tests/events/conditions_test.gd::test_a_band_sees_on_the_player_s_line_the_way_across_clear`,
`tests/events/conditions_test.gd::test_a_band_sees_the_player_aside_and_starts_its_common_event`

### EVT-062 The action key, pressed facing the watcher, is seen from any side

On the watcher's level only.

- **Given** the player behind a watcher, facing it, **when** the action
  key is held, **then** the player is seen.

Tests: `tests/events/conditions_test.gd::test_the_action_key_facing_the_watcher_is_seen_from_any_side`

### EVT-063 A line, a rectangle and a circle see the player whatever stands between

- **Given** the player 4 cells below, **when** asked, **then** a line of 4
  down sees it, of 3 not; a circle of 16 sees it, of 15 not.

Tests: `tests/events/conditions_test.gd::test_the_player_in_a_line_a_rectangle_or_a_circle_whatever_stands_between`

### EVT-064 Conditions hold together, one of them, or turned over; a part not read makes the whole false

`ALL` stops at its first false term: what follows is not read.

- **Given** an unreadable part, **when** it is in `ANY` with a true term,
  or in a turned-over `ALL`, **then** the whole is false and the part is
  logged once.

Tests: `tests/events/conditions_test.gd::test_conditions_held_together_turned_over_and_a_part_not_read_making_all_false`,
`tests/events/conditions_test.gd::test_all_stops_at_its_first_false_term`

### EVT-065 A condition reads a character's cell, or another event's local switch

- **Given** the player on row 6, **when** a cell condition asks row 6,
  **then** it holds; `town`'s event 4's B holds, `field`'s does not.

Tests: `tests/events/conditions_test.gd::test_a_cell_and_another_event_s_local_switch`

## Scripts

### EVT-066 A script runs its lines with the engine's words, and its list waits for it

Its list's scripts share one memory.

- **Given** a script setting a flag, a value and its own local switch B,
  **when** its list runs, **then** each is set.
- **Given** a script that waits 0.3 s then sets a flag, followed by one
  reading the first's memory, **when** they run, **then** the second
  runs after the wait and reads it.

Tests: `tests/events/scripts_test.gd::test_a_script_runs_its_lines_with_the_engine_s_words`,
`tests/events/scripts_test.gd::test_the_list_waits_for_its_script_and_its_scripts_share_their_memory`

### EVT-067 A script condition answers with the engine's words; an answer neither true nor false is false

- **Given** `42` as a condition, **when** it is asked, **then** it is
  false and "not true or false" is logged.

Tests: `tests/events/scripts_test.gd::test_a_script_condition_answers_with_the_engine_s_words`

### EVT-068 A script that does not compile is logged once with its place, and skipped

A condition that does not compile is false.

- **Given** a list whose first script does not compile, **when** it runs,
  **then** "Event1 page 1, command 1: its script does not compile" is
  logged once and the next command runs.

Tests: `tests/events/scripts_test.gd::test_a_script_that_does_not_compile_is_logged_once_with_its_place_and_skipped`

### EVT-069 A message asked for in a script is said once it ends, the list waiting until it is read

- **Given** `say_after("Hi, {who}!", …)` then a flag, **when** the script
  runs, **then** the flag is set at once, then "Hi, Ann!" is said and the
  list waits for it.

Tests: `tests/events/scripts_test.gd::test_a_message_asked_for_after_a_script_is_said_once_it_ends_the_list_waiting`

### EVT-070 A script prepares the choices the next message asks

- **Given** `next_message_asks(["A", "B", "C"], …)` then "Which?",
  **when** the second is taken, **then** its index is given; with a
  cancel answer, cancel takes it; the message after asks nothing.

Tests: `tests/events/messages_test.gd::test_a_script_prepares_choices_the_next_message_asks`

### EVT-071 A project names its script context; a wrong one is logged

- **Given** the setting naming a context with `greet()`, **when** a
  script calls it, **then** it runs; a script not extending
  `WgScriptContext` is logged and the engine's words are used.

Tests: `tests/events/scripts_test.gd::test_the_project_s_context_gives_its_own_words_a_wrong_one_is_logged`

### EVT-072 A route's step runs its script, its event as `this`; one not written says its Ruby

- **Given** a page route whose step sets a value to `this.event_id`, and
  a step kept as Ruby, **when** it runs, **then** the value is the
  event's number and "a route's script to write: …" is logged once.

Tests: `tests/events/scripts_test.gd::test_a_route_step_runs_its_script_one_not_written_says_its_ruby`

### EVT-073 A script gives a Pokémon, into the party or a box once the party is full

- **Given** a script giving Pichu level 7 nicknamed Zap, and Mew unknown,
  **when** it runs, **then** Pichu is in the party, caught in the
  Pokédex, and Mew is refused.
- **Given** a full party, **when** a Pokémon is given, **then** it goes
  to a box.

Tests: `tests/events/scripts_test.gd::test_the_party_s_words_give_a_pokemon_and_name_the_trainer`,
`tests/events/scripts_test.gd::test_a_pokemon_given_to_a_full_party_goes_to_a_box`

### EVT-074 A script gives an item as any gift, through the bag's one way in

- **Given** a Bell, not consumed, given twice by a script, **when** it
  runs, **then** the first is received with its jingle, the second does
  not fit and is not announced.

Tests: `tests/events/scripts_test.gd::test_the_bag_s_words_give_an_item_as_any_gift_its_jingle_with_it`

Why: one way to put an item in the bag (`bag.receive`); a script's
`give_item` is no second one.

### EVT-075 A map's scripts are compiled together, the frame after it is built

A script met twice is compiled once; one compiled before is not compiled
again; one holding a string over several lines is compiled alone.

- **Given** a map with three scripts, one met twice, **when** the frame
  after its build runs, **then** one class holds the three, and they run.

Tests: `tests/events/scripts_test.gd::test_a_map_s_scripts_are_compiled_together_on_the_frame_after_its_build`,
`tests/events/scripts_test.gd::test_a_script_compiled_before_its_map_is_not_compiled_again`,
`tests/events/scripts_test.gd::test_a_script_with_a_string_over_several_lines_is_compiled_alone`

Why: compiled one at a time at their first run, a scene's scripts held a
frame the player sees (a third of a second at a welcome).

### EVT-076 While a map changes, its scripts wait for the screen covered

- **Given** a map built during a warp, **when** the fade going out plays,
  **then** nothing is compiled; once the screen is covered, its scripts
  are.

Tests: `tests/events/scripts_test.gd::test_while_a_map_changes_its_scripts_wait_for_the_screen_covered`

### EVT-077 One script that does not compile leaves the others compiled, by halves

It is told with its place when it runs, once.

- **Given** a map with a good script, a broken one and a route step,
  **when** they are compiled, **then** the good ones are compiled over a
  few frames and the broken one is logged once when its list runs.

Tests: `tests/events/scripts_test.gd::test_a_script_that_does_not_compile_leaves_the_others_compiled_by_halves`

## The screen and the sound

### EVT-078 Tone, flash and shake start, and the list goes on

A tone goes a share of the way left each tick; ticks are counted from
the time that passes.

- **Given** a tone over 10 ticks, a flash over 4, a shake over 2, **when**
  the list runs one tick, **then** each has started and the list is over.

Tests: `tests/events/screen_commands_test.gd::test_tone_flash_and_shake_start_and_the_list_goes_on`,
`tests/screen/screen_test.gd::test_a_tone_goes_a_share_of_the_way_left_each_tick_the_day_s_tint_giving_way`,
`tests/screen/screen_test.gd::test_ticks_are_counted_from_the_time_that_passes`,
`tests/screen/screen_test.gd::test_a_flash_fades_and_a_shake_swings_back_to_rest`

### EVT-079 An event's tone takes the day's tint's place as it comes, and gives it back as it fades out

- **Given** a tone set over 4 ticks, **when** one tick passes, **then**
  the day's tint shows at three quarters; at a neutral tone again, whole.

Tests: `tests/screen/screen_test.gd::test_a_tone_goes_a_share_of_the_way_left_each_tick_the_day_s_tint_giving_way`,
`tests/daytime/outside_test.gd::test_a_screen_tone_takes_the_tint_s_place_by_its_share`

Why: in the reference, the day's clock writes the same tone, and an
event's tone outside is lost at its next change.

### EVT-080 In a Studio project, a map is outside when its zone lets the player fly and does not forbid warping out

A map in no zone is inside.

- **Given** a route's zone allowing flying, and a snowfield's allowing it
  but forbidding warps, **when** their maps are imported, **then** the
  route is outside, the snowfield is not.

Tests: `tests/studio/maps_test.gd::test_a_map_is_outside_as_its_zone_lets_the_player_fly_and_warp_out`

### EVT-081 A scroll slides at RPG Maker's speed within the map, and a scroll waits for the one under way

- **Given** a scroll down then a scroll back up, **when** the list runs,
  **then** the second starts once the first has slid its cell.

Tests: `tests/events/screen_commands_test.gd::test_a_scroll_waits_for_the_one_under_way`,
`tests/screen/screen_test.gd::test_a_scroll_slides_at_rpg_maker_s_speed_within_what_the_view_allows`

### EVT-082 Pictures are shown, moved, turned, toned and erased

Placed by a cell or by two variables.

- **Given** picture 7 shown at variables 3 and 4, moved, turned, toned,
  **when** the list runs, **then** it holds each, and once erased it is
  gone.

Tests: `tests/events/screen_commands_test.gd::test_pictures_shown_from_variables_moved_turned_toned_and_erased`,
`tests/screen/screen_test.gd::test_pictures_show_move_turn_tone_and_go`

### EVT-083 A freeze waits for any message under way; the transition holds the list until it ends

A screen frozen too long comes back by itself; a transition lasts 20
ticks, or 60 through a picture; with nothing frozen it goes on.

- **Given** a message, a freeze and a transition of 5 ticks, **when**
  the list runs, **then** the screen freezes once the message is read,
  and the list waits for the transition's end.

Tests: `tests/events/screen_commands_test.gd::test_a_freeze_waits_for_the_message_and_the_transition_holds_the_list_until_it_ends`,
`tests/events/screen_commands_test.gd::test_a_freeze_waits_for_another_list_s_message`,
`tests/events/screen_commands_test.gd::test_a_transition_with_nothing_frozen_goes_on`,
`tests/screen/screen_test.gd::test_a_frozen_screen_comes_back_in_20_ticks_or_60_through_a_picture`

### EVT-084 The weather is set by a command

- **Given** rain of power 7, **when** the command runs, **then** the
  weather is rain at 7.

Tests: `tests/events/screen_commands_test.gd::test_the_weather_is_set`

### EVT-085 Sounds play, fade, stop, are memorized and come back

A fade fades its own kind only; a jingle does not hold the list.

- **Given** music and ambience playing, memorized, then the ambience
  faded and the music silenced, **when** they are restored, **then** both
  play again with their volume and pitch.

Tests: `tests/events/screen_commands_test.gd::test_a_fade_fades_its_own_sound_only`,
`tests/events/screen_commands_test.gd::test_sounds_play_fade_stop_and_come_back`

### EVT-086 The screen is kept by the save

Its tone, the day's share, the scroll, the pictures under way.

- **Given** a tone under way, a scroll and a picture moving, **when** it
  is saved through JSON and read back, **then** each goes on from where
  it was.

Tests: `tests/screen/screen_test.gd::test_kept_by_the_save_through_json`

## Animated pictures

### EVT-087 A picture may be an animation, which plays by the reference's clock

Frame by frame, tick by tick, its delay in thousandths; it loops.

- **Given** an animated picture shown by a command, **when** the list
  runs, **then** the picture holds the animation.
- **Given** a picture's frames and delays, **when** it plays, **then**
  each frame shows the ticks the reference shows it.

Tests: `tests/events/screen_commands_test.gd::test_a_picture_shown_can_be_an_animation_that_plays`,
`tests/screen/animated_picture_test.gd::test_frames_follow_the_reference_s_clock_tick_by_tick`,
`tests/screen/animated_picture_test.gd::test_a_frame_s_time_is_counted_in_thousandths_as_the_reference`

### EVT-088 An animation shown again starts from its first frame

- **Given** an animation played 10 ticks, **when** it is shown again,
  **then** it plays from its first frame.

Tests: `tests/screen/animated_picture_test.gd::test_shown_again_it_starts_from_its_first_frame`

Why: the reference, shown the same name with no frame between, goes on
where it was.

### EVT-089 A picture is done on its animation's last frame, and at once for a still one or none

- **Given** an animation of several frames, **when** it is shown, **then**
  it is not done until its last frame; a still picture is done at once.

Tests: `tests/screen/animated_picture_test.gd::test_done_on_the_last_frame_and_for_a_still_picture_or_none`

Why: the reference is done before its sprite has read a new picture, so
a loop waiting for it ends at once.

### EVT-090 A loop held stays on the last frame, kept for its number until let go

- **Given** picture 2's loop held, **when** an animation plays, **then**
  it stops on its last frame; erased and shown again, it is still held.

Tests: `tests/screen/animated_picture_test.gd::test_a_loop_held_stays_on_the_last_frame_for_its_number_until_let_go`,
`tests/screen/animated_picture_test.gd::test_a_step_moves_the_clock_one_tick_at_once`

### EVT-091 An animation is kept by the save with its frame, its time and the loops held

- **Given** an animation at its third tick and picture 5's loop held,
  **when** it is saved and read back, **then** it goes on from that tick
  and 5 is still held.

Tests: `tests/screen/animated_picture_test.gd::test_kept_by_the_save_with_its_frame_its_time_and_the_loops_held`,
`tests/screen/animated_picture_test.gd::test_a_picture_saved_before_or_beyond_its_frames_starts_from_the_first`

Why: the reference keeps only the picture's name, and its loop flag is
lost when the map's view is made again.

### EVT-092 A GIF is imported as an animated picture

A frame cleared with no clear colour shows the background colour; a
frame put back leaves the picture as it was before it.

- **Given** a GIF file, **when** it is imported, **then** it is an
  animated picture of its size and frames.
- **Given** a frame put back, **when** the next frame shows, **then** the
  picture is as before that frame.

Tests: `tests/screen/gif_reader_test.gd::test_imported_a_gif_is_an_animated_picture`,
`tests/screen/gif_reader_test.gd::test_a_frame_cleared_gives_its_part_back_clear_or_in_the_background_colour`,
`tests/screen/gif_reader_test.gd::test_a_frame_put_back_leaves_the_picture_as_it_was_before_it`

Why: the reference's reader fills a cleared part with a wrong colour, and
puts back over the current frame.

## Emotions, sheets, leaders and paths

### EVT-093 A particle enters, stays while its character stays, and leaves once it moves

On the cell its character stands or steps into; none on a character
showing nothing, nor for a particle missing.

- **Given** an emotion shown on an event, **when** the event steps away,
  **then** the particle plays its leave where it was, then ends.

Tests: `tests/events/emotions_test.gd::test_a_particle_enters_tick_by_tick_stays_then_ends`,
`tests/events/emotions_test.gd::test_a_particle_stays_while_its_character_stays_and_leaves_once_it_moves`,
`tests/events/emotions_test.gd::test_a_particle_shown_during_a_step_is_on_the_cell_it_goes_to`,
`tests/events/emotions_test.gd::test_nothing_shows_on_a_character_showing_nothing_or_for_a_particle_missing`

### EVT-094 A particle may follow its character, and play a sound for the player only

- **Given** a particle placed on its character with a player's sound,
  **when** it is shown on an event and on the player, **then** only the
  player's plays the sound, and the event's follows it.

Tests: `tests/events/emotions_test.gd::test_on_its_character_it_follows_it_and_a_sound_plays_for_the_player_only`,
`tests/events/emotions_test.gd::test_a_particle_s_wait_holds_its_ticks`

### EVT-095 A list shows a particle and waits after its script

A route's step can make its character wait.

- **Given** a script showing a particle on the player then waiting 10
  ticks, **when** it runs, **then** the next command runs after the 10
  ticks.

Tests: `tests/events/emotions_test.gd::test_a_list_shows_a_particle_and_waits_after_its_script`,
`tests/events/emotions_test.gd::test_a_route_s_step_making_its_character_wait_takes_its_tick`

### EVT-096 A character's sheet is animated cell by cell, then rests on its last

Counted, it may hold its last cell once more and go back to the first;
for ever, it runs until stopped and nothing waits for it.

- **Given** four cells of 3 ticks, **when** they play, **then** each
  shows its ticks and the last stays as its column at rest.

Tests: `tests/events/led_and_animated_test.gd::test_a_sheet_animation_shows_each_cell_its_ticks_then_rests_on_the_last`,
`tests/events/led_and_animated_test.gd::test_a_counted_animation_holds_its_last_cell_and_goes_back_to_the_first`,
`tests/events/led_and_animated_test.gd::test_without_last_frame_delay_a_count_ends_on_its_last_cell`,
`tests/events/led_and_animated_test.gd::test_an_animation_for_ever_runs_until_stopped_and_nothing_waits_for_it`

### EVT-097 A route or a list waits for a sheet animation, unless it repeats for ever

- **Given** a list animating character 2 and waiting for it, **when** it
  runs, **then** it goes on once the animation ends; one for ever does
  not hold it.

Tests: `tests/events/led_and_animated_test.gd::test_a_route_waiting_for_its_sheet_steps_once_the_animation_ends`,
`tests/events/led_and_animated_test.gd::test_a_list_waits_for_a_character_s_sheet_unless_it_repeats_for_ever`

### EVT-098 A walker led steps into the cell its leader left, at its pace, until let go

The other axis first; late once its own step ends; never into its
leader's cell; put with its leader when it is placed.

- **Given** the player led by an event walking up, up, right, **when**
  the route ends, **then** the player is on the cell the event left,
  facing up.

Tests: `tests/events/led_and_animated_test.gd::test_a_led_walker_steps_into_the_cell_its_leader_left`,
`tests/events/led_and_animated_test.gd::test_a_walker_led_steps_late_once_its_own_step_ends`,
`tests/events/led_and_animated_test.gd::test_a_walker_led_goes_along_the_other_axis_first`,
`tests/events/led_and_animated_test.gd::test_a_walker_on_its_leader_s_cell_waits_for_a_cell_between_them`,
`tests/events/led_and_animated_test.gd::test_a_walker_led_is_put_with_its_leader_until_let_go`

### EVT-099 A path goes round what blocks it, the way the reference's search finds, and a list can wait for it

It jumps a ledge open on its near side, goes round one with nowhere to
land, and starts where a step under way ends.

- **Given** a wall between an event and its target, **when** it walks a
  path, **then** it goes round in 12 steps, and a list waiting for it
  goes on once there.

Tests: `tests/events/led_and_animated_test.gd::test_a_path_goes_round_a_wall_and_a_list_waits_for_it`,
`tests/events/led_and_animated_test.gd::test_the_way_is_the_one_the_reference_s_search_finds`,
`tests/events/led_and_animated_test.gd::test_a_path_jumps_a_ledge_open_on_its_near_side`,
`tests/events/led_and_animated_test.gd::test_a_path_goes_round_a_ledge_with_nowhere_to_land`,
`tests/events/led_and_animated_test.gd::test_a_path_asked_during_a_step_starts_where_the_step_ends`

### EVT-100 A path searches a few cells a tick, never holding the frame

- **Given** a target no way reaches, **when** the search runs, **then**
  it looks at 150 cells a tick, and one cell a tick once its time is
  spent.

Tests: `tests/events/led_and_animated_test.gd::test_a_search_looks_at_150_cells_a_tick_and_stops_once_its_time_is_spent`

### EVT-101 A path stops within its radius, follows a walker, and is searched again when blocked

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

### EVT-102 A path may run, and a game steers it by the `path_cost` hook

The player runs; an event walks at speed 4, its own pace back after.

- **Given** a hook making some cells costly, **when** a path is searched,
  **then** it goes round them.

Tests: `tests/events/led_and_animated_test.gd::test_the_player_runs_a_path_and_an_event_goes_at_speed_four`,
`tests/events/led_and_animated_test.gd::test_the_path_cost_hook_steers_the_way`

## Quests

### EVT-103 A quest finishes the moment its last objective is done

An objective is done by hand, or recorded by what happens (an item
obtained…), counted toward every active quest.

- **Given** the quest `bell`, **when** its last objective is done,
  **then** it is finished at once, each step told in order.

Tests: `tests/story/quests_test.gd::test_a_quest_finishes_the_moment_its_last_objective_is_done`

Why: the reference finishes a quest only when a script asks it to check
(`check_up_signal`).

### EVT-104 What happens before a quest starts, or while its objective is hidden, counts for nothing

- **Given** three potions obtained before `bell` starts, **when** it
  starts, **then** its potion objective is at 0; a hidden objective
  completed is refused and logged.

Tests: `tests/story/quests_test.gd::test_what_happens_before_start_or_while_hidden_counts_for_nothing`

### EVT-105 A quest unknown, active or finished does not start; a failed one starts again

- **Given** `bell` failed, **when** it is started, **then** it starts
  anew, its objectives undone; `nope` is refused and logged.

Tests: `tests/story/quests_test.gd::test_start_refuses_unknown_active_or_finished_quests_and_restarts_a_failed_one`

### EVT-106 A quest's earnings are given once; a kind nobody gives is logged

Pokémon and eggs are given into the party; nothing while the party and
the boxes are full.

- **Given** `bell` finished, **when** its earnings are claimed twice,
  **then** they are given once.

Tests: `tests/story/quests_test.gd::test_earnings_are_given_once_and_a_kind_nobody_gives_is_logged`,
`tests/story/quest_pokemon_test.gd::test_a_pokemon_and_an_egg_are_given_as_earnings`,
`tests/story/quest_pokemon_test.gd::test_nothing_is_given_while_the_party_and_the_boxes_are_full`

### EVT-107 A Pokémon to catch is matched by its species and its conditions, both level bounds counted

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

### EVT-108 An egg taken in counts, in the party or a box; a hatched Pokémon does not

- **Given** an objective of eggs, **when** an egg joins the party and
  another goes to a box, **then** both count, and a Pokémon does not.

Tests: `tests/story/quest_pokemon_test.gd::test_an_egg_taken_in_counts_in_the_party_or_a_box_a_hatched_pokemon_not`

### EVT-109 Story conditions read quests; a forgotten quest is as never started

- **Given** `bell` started then failed, **when** conditions are asked,
  **then** `quest_active:bell` then `quest_failed:bell` hold.
- **Given** `bell` forgotten, **when** it is asked, **then** it is not
  active and starts anew.

Tests: `tests/story/quests_test.gd::test_conditions_read_quests`,
`tests/story/quests_test.gd::test_a_forgotten_quest_is_as_never_started_and_says_so`

### EVT-110 Quests are registered, else read from the quests folder, else given by a source

The progress goes through the save and back.

- **Given** `bell` in the folder and `race` from a source, **when** they
  are asked, **then** both are found, and every quest known is listed.

Tests: `tests/story/quests_test.gd::test_quests_are_registered_else_resources_of_the_quests_folder_else_a_source_s`,
`tests/story/quests_test.gd::test_every_quest_known_is_listed`,
`tests/story/quests_test.gd::test_progress_goes_through_json_and_back`,
`tests/story/quests_test.gd::test_wrong_calls_are_logged`

### EVT-111 A banner tells over the map each quest started, finished or failed

It fades in, slides until its name is centred, stays, fades out; a line
shown meanwhile stands below and they go together; the sound plays for
the first of a burst.

- **Given** `bell` started on the map, **when** 180 ticks pass, **then**
  "started" and its name came, stayed and went, with one sound.

Tests: `tests/story/quest_banner_test.gd::test_a_line_fades_in_slides_until_the_name_is_centred_stays_then_fades_out`,
`tests/story/quest_banner_test.gd::test_a_line_shown_while_another_shows_stands_below_and_they_go_together`

### EVT-112 The banner waits for the map, shows under a message, and is forgotten back at the title

- **Given** a quest started during a warp, or under a screen, **when** the
  map shows again, **then** its banner shows; a message does not make it
  wait; back at the title, what waited is forgotten.

Tests: `tests/story/quest_banner_test.gd::test_nothing_shows_but_over_the_map_and_what_waited_shows_once_it_does`,
`tests/story/quest_banner_test.gd::test_what_waited_shows_as_the_map_shows`,
`tests/story/quest_banner_test.gd::test_what_waits_shows_when_asked_once_the_map_shows`,
`tests/story/quest_banner_test.gd::test_a_message_does_not_make_it_wait`,
`tests/story/quest_banner_test.gd::test_back_to_the_title_what_waited_is_forgotten`,
`tests/story/quest_banner_test.gd::test_a_scene_that_is_no_banner_is_logged_and_nothing_waits`

### EVT-113 In a Studio project, its quests are read as they are, and play like any other

Their names follow the language; a quest the game registers wins; a
broken file is logged.

- **Given** Studio's quest 0, **when** it is started, done and claimed,
  **then** its money and its ten Poké Balls are given.

Tests: `tests/studio/quests_test.gd::test_studio_quests_are_read_as_they_are`,
`tests/studio/quests_test.gd::test_a_studio_quest_name_follows_the_language`,
`tests/studio/quests_test.gd::test_a_studio_quest_plays_like_any_other`,
`tests/studio/quests_test.gd::test_a_quest_the_game_registers_wins_and_bad_files_are_logged`,
`tests/studio/quests_test.gd::test_a_pokemon_to_catch_is_asked_as_the_reference_reads_it`

### EVT-114 In a Studio project, scripts call quests by Studio's numbers

An objective of another quest, or of a quest not active, is refused; a
number no quest has is logged.

- **Given** `quests.start(2)` then its objectives by number, **when**
  `get_earnings(2)` is asked twice, **then** the money is given once.

Tests: `tests/studio/script_context_quests_test.gd::test_a_quest_is_started_its_objectives_done_by_number_then_its_earnings_got`,
`tests/studio/script_context_quests_test.gd::test_a_quest_fails_and_an_objective_of_another_quest_or_none_is_refused`,
`tests/studio/script_context_quests_test.gd::test_a_number_no_quest_has_is_logged`

## Studio's events

### EVT-115 In a Studio project, each event is written with every page, its condition, look and trigger

A `$` in its name shows the first page's sheet on every page.

- **Given** an event whose second page needs switches 3 and 5, variable 7
  at 2 and local B, **when** it is imported, **then** its condition is
  `switch_3, switch_5, variable_7 >= 2, local:B`.

Tests: `tests/studio/events_test.gd::test_an_event_is_written_with_every_page_its_condition_look_and_trigger`,
`tests/studio/events_test.gd::test_a_dollar_in_its_name_shows_the_first_page_s_sheet_on_every_page`

### EVT-116 In a Studio project, commands, moves and routes are the engine's, one to one

A transfer goes to the map of Studio's number; a route imposed drops its
editor lines.

- **Given** Studio's branch, variable, transfer, event location, screen
  and sound commands, **when** they are imported, **then** each is the
  engine's command with its indent.

Tests: `tests/studio/events_test.gd::test_commands_are_the_engine_s_one_to_one_with_their_indent`,
`tests/studio/events_test.gd::test_variables_take_their_operand_as_rpg_maker_says`,
`tests/studio/events_test.gd::test_a_transfer_goes_to_the_map_of_studio_s_number_or_by_variables`,
`tests/studio/events_test.gd::test_an_event_location_is_set_by_cell_by_variables_or_by_swapping`,
`tests/studio/events_test.gd::test_the_screen_and_sound_commands_are_written_as_the_engine_s`,
`tests/studio/events_test.gd::test_a_page_s_way_of_moving_and_its_route_are_the_engine_s`,
`tests/studio/events_test.gd::test_a_route_imposed_drops_its_editor_lines_and_a_wait_for_moves_follows`

### EVT-117 In a Studio project, a command with no class is kept raw and counted; a script kept raw holds all its lines

- **Given** a script of two lines (355 then 655), **when** it is
  imported, **then** it is one raw command holding both lines, counted by
  the method it calls.

Tests: `tests/studio/events_test.gd::test_a_command_with_no_class_is_kept_raw_and_counted_by_what_it_is`

### EVT-118 In a Studio project, no Ruby is translated: a script runs only from the file a developer wrote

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

### EVT-119 In a Studio project, the pictures and sounds events use are copied once, a GIF found first

- **Given** `Spin.GIF` and `spin.png`, **when** an event shows `spin`,
  **then** `spin.gif` is copied; a picture missing is a problem.

Tests: `tests/studio/maps_data_test.gd::test_the_pictures_and_sounds_events_use_are_copied_once`,
`tests/studio/events_test.gd::test_the_sheets_and_sounds_routes_name_are_listed_to_be_copied`

### EVT-120 In a Studio project, its particles are written with their pictures and sounds

What the engine does not take is reported.

- **Given** Studio's particles, **when** they are imported, **then** each
  named one is the engine's, with its picture and sound.

Tests: `tests/studio/particles_test.gd::test_the_particles_named_are_written_with_their_pictures_and_sounds`,
`tests/studio/particles_test.gd::test_what_the_engine_does_not_take_is_reported`,
`tests/studio/particles_test.gd::test_a_sound_named_in_another_case_is_found_and_copied_under_its_file_name`

## Studio's script words

### EVT-121 In a Studio project, the script context is Studio's, unless the game names one

- **Given** no context named, **when** the Studio layer is installed,
  **then** it names Studio's; a game's own stays.

Tests: `tests/studio/script_context_test.gd::test_the_studio_layer_names_its_context_unless_the_game_names_one`

### EVT-122 Studio's words read and set variables and switches by number, or by Studio's names

- **Given** `set_gv(Var.TMP5, 4)` and `set_gs(Sw.Gender, true)`, **when**
  they run, **then** variable 30 is 4 and switch 1 is on.

Tests: `tests/studio/script_context_test.gd::test_variables_and_switches_by_number`,
`tests/studio/script_context_test.gd::test_studio_s_names_of_variables_and_switches_give_their_numbers`

### EVT-123 Studio's words set local switches of this event, another, or a map by its number

- **Given** `set_self_switch(true, "C", 1, 19)`, **when** it runs,
  **then** event 1's C of map 19 is set; a map number unknown is logged.

Tests: `tests/studio/script_context_test.gd::test_local_switches_of_this_event_another_one_and_a_map_by_its_number`

### EVT-124 In a Studio project, an event deleted forever stays deleted when its map is built again

- **Given** `delete_this_event_forever()`, **when** its map is built
  again, **then** the event is still erased.

Tests: `tests/studio/script_context_test.gd::test_an_event_deleted_forever_stays_deleted_when_its_map_is_built_again`

### EVT-125 Studio's words see characters as Studio does, from their map's origin

- **Given** the map placed away from the world's origin, **when**
  `gp.moveto(1, 1)` runs, **then** the player stands on the map's cell
  (1, 1).

Tests: `tests/studio/script_context_characters_test.gd::test_characters_as_studio_sees_them_from_their_map_s_origin`,
`tests/studio/script_context_characters_test.gd::test_characters_are_counted_from_their_map_s_origin_not_the_world_s`

### EVT-126 Studio's words see the player as the engine's conditions do

- **Given** a watcher, **when** `player_spotted`, `detect_player`,
  `detect_player_rect` and `detect_player_circle` are asked, **then**
  they answer as the engine's sight, line, rectangle and circle.

Tests: `tests/studio/script_context_characters_test.gd::test_seeing_the_player_as_studio_s_words_say`

### EVT-127 Studio's words lift a character, its shadow, set its depth and nudge the view, in Studio's units

- **Given** `gp.offset_screen_y -= 16`, **when** it runs, **then** the
  player is drawn 8 game pixels higher.
- **Given** `gm.scroll_up(16)`, **when** it runs, **then** the view moves
  by Studio's map units.

Tests: `tests/studio/script_context_characters_test.gd::test_a_character_lifted_and_its_shadow_in_studio_s_screen_units`,
`tests/studio/script_context_characters_test.gd::test_a_character_s_z_under_1_draws_it_below_from_1_up_puts_it_on_a_level`,
`tests/studio/script_context_characters_test.gd::test_gm_nudges_the_view_in_studio_s_map_units`

### EVT-128 Studio's words turn the followers' line off and back as it was

- **Given** the line on, **when** `follow_me.smart_disable()` then
  `smart_enable()` run, **then** it is on again.

Tests: `tests/studio/script_context_characters_test.gd::test_follow_me_turns_the_line_off_and_back_as_it_was`,
`tests/studio/script_context_characters_test.gd::test_reset_follower_puts_the_player_s_line_back`

### EVT-129 Studio's words wait for a GIF, hold its loop and move it on

- **Given** an animation shown on picture 2, **when**
  `sprite_picture(2).gif_done()` is asked, **then** it is false until its
  last frame.

Tests: `tests/studio/script_context_characters_test.gd::test_a_picture_s_sprite_waits_for_its_gif_holds_its_loop_and_moves_it_on`

### EVT-130 Studio's words animate sheets, lead characters, find paths and wait for them

- **Given** `animate_from_charset([0, 1], 20, {reverse = true})`,
  **when** it runs, **then** eight cells play backwards, 3 ticks each.
- **Given** `find_path({to = [7, 3]})`, **when** it runs, **then** the
  target is the map's cell (7, 3).

Tests: `tests/studio/script_context_characters_test.gd::test_a_sheet_animated_as_studio_shares_its_duration_out`,
`tests/studio/script_context_characters_test.gd::test_waiting_for_a_character_by_studio_s_numbers`,
`tests/studio/script_context_characters_test.gd::test_paths_as_studio_asks_for_them`,
`tests/studio/script_context_characters_test.gd::test_a_character_set_to_follow_and_the_line_let_go`,
`tests/studio/script_context_characters_test.gd::test_a_route_s_step_animates_and_waits_for_the_character_moving`

### EVT-131 Studio's emotions show over a character and wait Studio's ticks

On a character, its route waits instead.

- **Given** `emotion(&"joy", -1, 20)`, **when** it runs, **then** the
  particle shows on the player and the list waits 20 ticks; with no wait
  given, 34.

Tests: `tests/studio/script_context_characters_test.gd::test_emotions_as_studio_shows_them_and_waits`

### EVT-132 Studio's words wander within a zone or on a system tag, standing the page's frequency

A zone's ends are taken either way round, as the reference's.

- **Given** `move_random_within_zone(6, 4, 2, 2)` on an event below the
  zone, **when** it runs, **then** it steps up toward the zone.

Tests: `tests/studio/script_context_characters_test.gd::test_a_route_s_step_wanders_and_is_put_as_studio_s_words_say`,
`tests/studio/script_context_characters_test.gd::test_a_route_s_step_wanders_on_its_system_tag_as_studio_s_words_say`,
`tests/studio/script_context_characters_test.gd::test_a_page_route_s_step_wandering_stands_its_frequency_between_steps`

### EVT-133 Studio's `pick_item` puts the item in the bag, deletes its event for good, then says so

The message comes once the script ends, the item's name in Studio's
color, with no speaker; read, the list waits 2 ticks.

- **Given** `pick_item(&"stardust")`, **when** it runs, **then** the
  stardust is in the bag, the event is gone, and "Lyra found 1 Stardust!"
  is said.

Tests: `tests/studio/script_context_party_test.gd::test_an_item_picked_up_is_in_the_bag_its_event_gone_for_good_as_studio_s_words_show`

### EVT-134 Studio's `give_item` keeps its event, with a key item's and a TM's own words

- **Given** two Intriguing Stones and HM03 given, **when** they run,
  **then** each is said with its words, and the event stays.

Tests: `tests/studio/script_context_party_test.gd::test_items_given_stay_their_event_a_key_item_and_a_tm_with_their_own_words`

### EVT-135 With no room in the bag, Studio's words say so and give nothing, the ball staying

- **Given** a bag full of stardust, **when** `pick_item(90)` runs,
  **then** "Too bad, Lyra! There is no more room…" is said, the count and
  the event stay.

Tests: `tests/studio/script_context_party_test.gd::test_no_room_says_so_and_gives_nothing_the_ball_staying`

## Studio's `$user_data`

### EVT-136 In a Studio project, `$user_data` keeps flags, numbers and texts in the story

One kind at a time under a key; nothing kept erases every kind.

- **Given** `user_data.set_value("battle_arena_win.3", true)`, **when** it
  runs, **then** the story flag `user_data.battle_arena_win.3` is set;
  set to false, it is cleared.

Tests: `tests/studio/script_context_user_data_test.gd::test_a_script_keeps_a_flag_and_reads_it_back`,
`tests/studio/script_context_user_data_test.gd::test_numbers_and_texts_are_the_story_s_values_one_kind_at_a_time`,
`tests/studio/script_context_user_data_test.gd::test_nothing_kept_erases_every_kind`

Why: the game's state has one tool, the story; `$user_data` is no new
part of the save. Chosen by Ludovic, 2026-12-08.

### EVT-137 In a Studio project, `$user_data` keeps a Pokémon, through the save

One out of the party is kept as its data, a change kept only when set
again; one of the party reads as the party's, as it is now.

- **Given** a Rotom kept, **when** the story is saved and read back,
  **then** it reads at its level with its code.

Tests: `tests/studio/script_context_user_data_test.gd::test_a_pokemon_out_of_the_party_is_kept_as_its_data_a_change_kept_again`,
`tests/studio/script_context_user_data_test.gd::test_a_pokemon_of_the_party_reads_as_the_party_s_one_as_it_is_now`,
`tests/studio/script_context_user_data_test.gd::test_a_pokemon_survives_the_save`,
`tests/studio/script_context_user_data_test.gd::test_without_a_party_nor_a_maker_a_pokemon_reads_as_its_copy`,
`tests/studio/script_context_user_data_test.gd::test_a_kept_text_not_a_pokemon_s_data_reads_nothing`

### EVT-138 In a Studio project, what `$user_data` cannot keep is refused with its key and type

The value before stays.

- **Given** `player_team` true, **when** a list, a dictionary and a node
  are set, **then** each is refused and logged with `player_team` and its
  type, and it is still true.

Tests: `tests/studio/script_context_user_data_test.gd::test_what_cannot_be_kept_is_refused_with_its_key_and_type_the_old_one_kept`

Why: a value the save cannot hold is refused with a clear error, rather
than a new part of the save made for it. Chosen by the coordinator,
2026-12-08.
