# Events

This page states what the engine does for events today, and why where it
differs from the reference: an event's pages and what starts them, the
lists of commands, common events and the items that start them, the
messages, moves, transfers and conditions a list uses, and the screen and
sound around it. How to use them: the wiki's
[Add an event](../wiki/Add-an-event.md),
[Event commands](../wiki/Event-commands.md),
[Add a common event](../wiki/Add-a-common-event.md),
[Make an NPC move](../wiki/Make-an-NPC-move.md),
[Control the screen](../wiki/Control-the-screen.md) and
[Show a picture](../wiki/Show-a-picture.md). A list's scripts, the
characters' emotions, sheets, leaders and paths, quests, and what a Studio
project's events and scripts become are on
[Event scripts](event-scripts.md). A trainer's sight and its battle are on
the [trainers](trainers.md) page; the day's tones and the weather
themselves on [Time and weather](time-and-weather.md).

## An event and its pages

### EVT-001 An event shows the last of its pages whose condition holds, chosen again as the story changes

The page is chosen again at the next frame, not at once; the same page
chosen again changes nothing.

- **Given** three pages, the second on `switch_2`, the third on
  `switch_3`, **when** `switch_3` is set, **then** the first still shows
  until the next frame, then the third; setting `switch_2` keeps the
  third.

Tests: `tests/events/events_test.gd::test_an_event_shows_its_last_page_whose_condition_holds_chosen_again_as_the_story_changes`

### EVT-081 A new page turns its event only when its direction differs from the page before's

A turn the event took (toward the player, by a route) stays while the
pages chosen face the same way.

- **Given** an event on a page facing left, turned right, **when** a
  page also facing left shows, **then** it still faces right; when a
  page facing up shows, it faces up.

Tests: `tests/events/events_test.gd::test_a_new_page_turns_its_event_only_when_its_direction_differs_from_the_one_before`

### EVT-002 With no page, an event is not there, but stays in the tree

- **Given** an event whose only page's condition fails, **when** the
  player faces it and presses the action key, **then** nothing shows,
  nothing blocks, nothing starts, and the node is still there.

Tests: `tests/events/events_test.gd::test_no_page_hides_it_it_neither_blocks_nor_starts_but_stays`

### EVT-003 An event blocks its cell when it shows something and is not through

`invisible_blocker` blocks with nothing shown, and is faced, not stepped
on.

- **Given** three events, one showing, one `through`, one showing
  nothing, **when** the cells are asked, **then** only the first blocks.
- **Given** an invisible blocker showing nothing, **then** it blocks its
  cell and is not stepped on, while the event showing nothing is.

Tests: `tests/events/events_test.gd::test_it_blocks_when_it_shows_and_is_not_through`

### EVT-146 A faced event showing nothing is walked over, and only the action key facing it starts it

`faced`: a hidden item. Showing a sheet, it blocks as any event.

- **Given** a faced action event showing nothing ahead, **when** the player
  steps, **then** the step ends on its cell and nothing starts; showing a
  sheet, the step fails.
- **Given** it ahead, **when** the player presses the action key, **then**
  it starts; under the player, it does not.
- **Given** a faced touch event, **when** the player steps onto it, **then**
  nothing starts; faced with the action key, it starts. A faced event touch
  event under the player never starts.

Tests: `tests/events/faced_events_test.gd::test_showing_nothing_it_blocks_nothing_and_the_player_walks_over_it`,
`tests/events/faced_events_test.gd::test_showing_a_sheet_it_blocks_as_any_event`,
`tests/events/faced_events_test.gd::test_the_action_key_starts_it_faced`,
`tests/events/faced_events_test.gd::test_the_action_key_never_starts_it_under_the_player`,
`tests/events/faced_events_test.gd::test_a_touch_one_never_starts_stepped_on_but_does_faced`,
`tests/events/faced_events_test.gd::test_an_event_touch_one_under_the_player_never_starts`

Why: the main games' hidden items are walked over and found by pressing A
facing them; the reference's player passes any event showing nothing, and
an invisible one starts only faced.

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

Why: the reference counts heights, not levels; the engine starts one of
the player's level, where it blocks, heights aside (EVT-148).

### EVT-148 An event raised starts only for a player within 1 of its height

The player starts an event, by the action key, bumping into it, stepping
on it or the event touching it, only if they meet (MVE-140).

- **Given** events raised to 5 faced, bumped into, stepped on and an
  event touch one under the player, **when** each is tried, **then** none
  starts; raised to 2, each starts.

Tests: `tests/events/event_heights_test.gd::test_an_event_raised_out_of_the_player_s_reach_starts_by_nothing_one_near_it_does`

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

Its list starts again as it ends, in the same frame, the pages chosen
again first: the player is never let go between two runs.

- **Given** an `AUTORUN` page whose list sets its local switch, **when**
  it runs, **then** the player is held, then the next page shows and the
  player is free.
- **Given** an `AUTORUN` page whose list adds 1 then waits 0.1 s,
  **when** 40 frames go by, **then** it has run at least three times
  and the player was held at every frame; once its page changes, it
  stops and the player is free.

Tests: `tests/events/events_test.gd::test_an_autorun_runs_again_until_its_page_changes_holding_the_player`,
`tests/events/events_test.gd::test_an_autorun_starts_again_each_time_its_list_ends_while_its_page_shows`

Why: the engine let the player go for one frame between two runs, long
enough to start a step; the reference starts the next list as one ends,
in the same update.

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

- **Given** a list looping and a route imposed, **when** a new game
  starts, or a game is loaded, **then** no list runs, no route is
  imposed, the player is free.
- **Given** an event wandering by itself, **when** every list is stopped,
  **then** it still wanders.

Tests: `tests/events/events_test.gd::test_a_game_started_or_loaded_keeps_no_list_nor_route_of_the_one_before`,
`tests/events/events_test.gd::test_a_game_loaded_ends_every_route_though_a_walker_with_one_was_freed`,
`tests/events/events_test.gd::test_an_event_moving_by_itself_goes_on_after_a_game_is_loaded`

### EVT-139 While a battle is played, the map stands still

From the battle's start to its end, its transition and the evolutions
after included, no list, route or event starting by itself moves on, nor
the screen's tone, flash, shake, scroll and pictures. They go on from
where they were once it is over.

- **Given** a parallel event, a parallel common event, an autorun event,
  a tone and a flash under way, **when** a battle is played, **then**
  none moves on; the battle over, each does.
- **Given** a battle won after which a Pokémon evolves, **when** it is
  played, **then** the map stands still from the battle screen to the
  evolution, and moves again after.

Tests: `tests/events/events_test.gd::test_while_a_battle_is_played_the_map_stands_still`,
`tests/battle/battle_start_end_test.gd::test_the_map_stands_still_from_a_battle_s_start_to_its_evolutions_after`

### EVT-140 Under a screen of its own, the map stands still; under the words, it goes on

A screen stills the map while it is open (its `stills_map`, true by
default), as a scene of the reference: the menu, the bag, the party, the
Pokédex, a save, a shop. The message box, with its choices and its
number, an item shown, a field move's bar and a map's transition leave
it going, as on the reference's map.

- **Given** a parallel event and a flash under way, **when** the bag is
  open, **then** neither moves on; closed, the list does.
- **Given** a message shown, **when** the frames pass, **then** the
  parallel list and the flash go on.

Tests: `tests/events/events_test.gd::test_under_a_screen_of_its_own_the_map_stands_still_not_under_the_words`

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

### EVT-082 An event erased for good stays erased in the game saved, not in a new one

`Wildgrass.events.erase_forever()` keeps it as the event's local flag
`deleted`, so with the story.

- **Given** an event erased for good, **when** the story is saved, a
  new game's map built, then the saved story restored and the map built
  again, **then** the event shows in the new game and is erased once
  restored.

Tests: `tests/events/events_test.gd::test_an_event_erased_for_good_stays_erased_in_the_game_saved_not_in_a_new_one`

### EVT-144 An event follows the event of its map it names, a step behind each of its steps

An event's `follows` names an event of its map by its number: as the map is
built, that event leads it (`walkers.lead`), as the reference links its
events as a map loads. A Studio event named with `[follow=ID]` (its first)
follows event ID; a runner's partner named so walks his round behind him.

- **Given** event 14 following 13, **when** the map is built and 13
  steps right, **then** 14 steps onto the cell 13 left.
- **Given** an event following itself, one following a number the map
  has not, one erased for good, or one following an event erased for
  good, **then** none is led.
- **Given** event 5 following 20 and 20 naming itself, **then** 20 still
  leads 5, as the reference skips an event following itself.
- **Given** Studio events named `[follow=13] Croagunk`, `Croagunk
  [follow=7][follow=2]` and `Runner`, **when** imported, **then** they
  follow 13, 7 and none.

Tests: `tests/events/event_followers_test.gd::test_an_event_follows_the_event_of_its_map_it_names_a_step_behind_it`,
`tests/events/event_followers_test.gd::test_an_event_erased_or_following_one_erased_follows_no_one`,
`tests/events/event_followers_test.gd::test_an_event_following_itself_keeps_the_one_that_follows_it`,
`tests/studio/event_name_tags_test.gd::test_an_event_named_with_follow_follows_that_event_of_its_map`

### EVT-023 A command the engine has no class for is told once and the list goes on

Unless the game does it (EVT-205). One that says what it is (a script to write) is told by that, not by
its code.

- **Given** a list with command 999 twice, then a raw script, **when** it
  runs, **then** "command 999" is logged once, the script's file to write
  once, and the list ends.

Tests: `tests/events/events_test.gd::test_a_command_with_no_class_yet_is_told_once_and_the_list_goes_on`

### EVT-205 The game does a command the engine has no class for, the list waiting until it ends

`Wildgrass.events.add_command(code, run)`: in every list, a common event's
too. `run` is given the list and a copy of the command's parameters; the
last given for a code is the one. A script to write is never one.

- **Given** command 999 with parameters, done by the game, **when** its
  list runs, **then** the game gets them, nothing is logged, and the next
  command runs; what the game changes in them leaves the command as it was.
- **Given** one that waits, in a common event called by another list,
  **then** both lists wait until it ends.
- **Given** a raw script to write, of the same code, **then** the game's
  is not called and its file is told.

Tests: `tests/events/raw_commands_test.gd::test_the_game_does_a_command_with_no_class_given_its_list_and_parameters`,
`tests/events/raw_commands_test.gd::test_what_the_game_does_never_changes_the_command`,
`tests/events/raw_commands_test.gd::test_the_list_waits_until_the_game_s_command_ends`,
`tests/events/raw_commands_test.gd::test_a_common_event_s_command_is_the_game_s_too_its_caller_waiting`,
`tests/events/raw_commands_test.gd::test_a_script_to_write_is_never_the_game_s_command`

Why: a Studio project's commands with no class were dropped at play, and
the only way to do them was to replace them map by map, common events left
out. Chosen 2026-12-29.

### EVT-206 A list stopped as the game's command waits never goes on; its object freed, the list goes on

- **Given** a list waiting for the game's command, **when** every list is
  stopped, or, for a parallel one, its map is left, and the command then
  ends, **then** what follows it never runs.
- **Given** the object doing it freed as the list waits, **then** the list
  goes on, and the next such command is told as one with no class.

Tests: `tests/events/raw_commands_test.gd::test_a_list_stopped_as_the_game_s_command_waits_never_goes_on`,
`tests/events/raw_commands_test.gd::test_a_parallel_list_whose_map_is_left_as_the_game_s_command_waits_never_goes_on`,
`tests/events/raw_commands_test.gd::test_a_game_s_object_freed_no_longer_holds_the_list_then_its_command_is_told`

### EVT-207 A script stores an item at the PC and counts those stored

`store_item(id, count)` leaves the bag as it is, false if the PC cannot take
them; `stored_count(id)`.

- **Given** a script storing 3 Potions, then an unknown item, **when** it
  runs, **then** true, then false, 3 Potions stored and none in the bag.

Tests: `tests/events/scripts_test.gd::test_the_pc_s_words_store_an_item_and_count_it_the_bag_left_as_it_is`

### EVT-208 A command opens the mystery gifts' menu, the list waiting until the player leaves it

`WgEventMysteryGift`. Without screens, it is reported unsupported and the
list goes on.

- **Given** the command then a switch, **when** the list runs, **then** the
  menu is open and the switch off; cancel, the switch is on.

Tests: `tests/events/mystery_gift_command_test.gd::test_the_list_waits_until_the_player_leaves_the_menu`,
`tests/events/mystery_gift_command_test.gd::test_without_screens_it_is_reported_and_the_list_goes_on`

### EVT-209 A game saved by a gift under an event loads without the menu, the event free to start again

A gift saves the game while the event's list runs; a game file keeps no
running list (SAV-065).

- **Given** an event that opens the menu then turns a switch on, a code
  typed, **when** the game is quit as the gift opens, started again and
  loaded, **then** no screen, the switch off, the gift there once; the event
  started again opens the menu, where the same code is refused as received
  already and gives nothing more.

Tests: `tests/events/mystery_gift_command_test.gd::test_a_game_saved_by_a_gift_under_an_event_loads_with_it_the_menu_closed_and_the_event_free`

## Common events

### EVT-024 A common event is called by number, and runs by itself while its switch is on

A common event that does not exist is logged once, and the list goes on.

- **Given** common event 4 and an autorun common event 9 on `switch_8`,
  **when** a list calls 4 then 77, **then** 4's commands run, "common
  event 77" is logged once and the list ends; setting `switch_8` runs 9.

Tests: `tests/events/events_test.gd::test_a_common_event_is_called_and_runs_by_itself_while_its_switch_is_on`

### EVT-083 Common event calls nest 100 deep; a deeper one is refused and logged, and the list goes on

- **Given** common event 1 adding 1 to variable 1 then calling itself,
  **when** a list calls it then sets a switch, **then** variable 1 is
  100, one error says the calls nested deeper than 100, and the switch is
  set.

Tests: `tests/events/events_test.gd::test_common_event_calls_nest_100_deep_a_deeper_one_refused_and_the_list_goes_on`

Why: the reference ends the game on the 101st call; the engine refuses
that call only.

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
  on `!ride:surf,switch_23|switch_20|switch_21`, and on `switch_21`.
- **Given** the bike outdoors, **when** the player surfs, **then** its
  condition fails: "This isn't the time for that!", as the reference's.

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

See MSG-074.

### EVT-037 A message window dresses the next message alone, and may go on once written

See MSG-075.

### EVT-202 A scene started under a transition places its characters, and speaks once the map shows

A list's message, choice or number, a script's `say()` and `ask()` and
Studio's `message` wait for the map to show; every other command runs under
the transition.

- **Given** an autorun event of the next map turning a switch on, then
  speaking, **when** the player arrives through a transition, **then** the
  switch is on while the screen is covered, no box open; **when** the map
  shows, **then** the box opens and stays.

Tests: `tests/events/transfers_test.gd::test_a_scene_started_under_the_transition_places_then_speaks_once_the_map_shows`,
`tests/studio/message_words_test.gd::test_a_message_waits_for_the_map_to_show`

## Moving

### EVT-141 A command's player is the one the `command_player` hook names

- **Given** a handler naming a follower, **when** a command names
  character -1, **then** it is the follower.

Tests: `tests/walking/followers_test.gd::test_a_command_names_the_player_unless_the_hook_names_another`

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

### EVT-204 A script waits in its middle for the moves imposed to end

`await moves_ended()`: every one's, or one character's, paths included. A
route's step does not wait: it would wait for its own route.

- **Given** two characters imposed one step and three, **when** a script
  waits for every move, **then** its next line sees both arrived, and its
  list goes on after it.
- **Given** the same routes, **when** it waits for the first character's,
  **then** its next line runs while the second still moves.
- **Given** no route under way, or a route's step asking, **then** the
  script goes on at once.

Tests: `tests/events/scripts_test.gd::test_a_script_waits_in_its_middle_for_every_move_imposed`,
`tests/events/scripts_test.gd::test_a_script_waits_in_its_middle_for_one_character_s_moves_the_others_going_on`,
`tests/events/scripts_test.gd::test_with_no_move_to_wait_for_a_script_goes_on_at_once`,
`tests/events/scripts_test.gd::test_a_route_s_step_never_waits_for_its_own_route`

Why: `wait_for_moves()` holds the list only once its script ends, as the
reference's interpreter; a scene written in one script had to be cut into
several commands. Chosen 2026-12-29.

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

### EVT-044 An event moving by itself stands its frequency between moves, and never while its list runs, a warp or a screen but a message

A route that only turns stands it between turns too.

- **Given** frequency 3, **when** a page route only turns, **then** it
  turns twice in 3.5 seconds (102 ticks between).
- **Given** an event wandering, **when** its list starts, **then** it
  stands still until the list ends.
- **Given** an event wandering, **when** a screen is open, then a warp
  is under way, **then** it stands still; under a message, it moves.

Tests: `tests/events/moves_test.gd::test_moving_by_itself_waits_its_frequency_and_stops_while_its_list_runs`,
`tests/events/moves_test.gd::test_an_event_moving_by_itself_stands_still_in_a_warp_or_under_a_screen_but_a_message`,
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

### EVT-194 An event keeps its page's column as it glides

With `walk_animation` off, a step shows the page's `pattern`, not the
sheet's first column.

- **Given** a page's column 2 and `walk_animation` off, **when** the event
  steps right, **then** column 2 of its right row shows all along; on,
  its legs move.

Tests: `tests/events/led_and_animated_test.gd::test_a_page_s_column_stays_shown_as_it_glides_and_its_cell_is_the_one_it_goes_to`

### EVT-195 A character's cell, for a command or a script, is the one its step goes to

From the step's start: a variable, a condition, a script's `x` and `y`. A
list that moved a boulder so sees at once it moved, and waits for it, the
player held.

- **Given** an event at (2, 2) stepping right, **when** a variable takes
  its x and y midway, **then** 3 and 2.

Tests: `tests/events/led_and_animated_test.gd::test_a_page_s_column_stays_shown_as_it_glides_and_its_cell_is_the_one_it_goes_to`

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

### EVT-201 Mid-step, the player and the watcher count on the cell they step to

For a watcher's sight, and for the player in a line, a rectangle or a
circle: seen as the step onto the watcher's line starts, the player ends it
there, held by the scene that follows.

- **Given** a watcher of reach 4 facing down, **when** the player starts a
  step onto its line, **then** it is seen, and in the line, before the step
  ends; **when** it starts one off the line, **then** no more.
- **Given** the player walking away on the line, **when** its step ends
  within the reach, **then** it is seen; beyond, not.
- **Given** a watcher stepping toward the player, **when** the cell it steps
  to is within its reach, **then** it sees the player.

Why: the reference's characters are on their next cell as a step starts;
seen from the cell being left, a running player had passed the line.

Tests: `tests/events/conditions_test.gd::test_a_player_is_seen_as_its_step_onto_the_line_starts_and_no_more_once_it_leaves`,
`tests/events/conditions_test.gd::test_a_watcher_mid_step_sees_from_the_cell_it_steps_to`

### EVT-061 A band sees the player aside, the way across clear, and may start a common event

Never further aside than its reach.

- **Given** a band 1 cell wide on each side and `then_common` 7, **when**
  the player stands one cell aside within the reach, **then** it is seen
  and common event 7 is wanted.

Tests: `tests/events/conditions_test.gd::test_a_band_sees_on_the_player_s_line_the_way_across_clear`,
`tests/events/conditions_test.gd::test_a_band_sees_the_player_aside_and_starts_its_common_event`

### EVT-147 A running player a watcher sees ends its step at its pace, then stops

- **Given** a watcher of reach 4 facing down, **when** the player runs
  down on its line within its reach, **then** it is seen, and its step
  goes on running, as fast.

Tests: `tests/events/conditions_test.gd::test_a_running_player_seen_ends_its_step_running`

Why: the reference walks the rest of the step; slowed in the middle of a
step, the player seems to stumble before it stops.

### EVT-203 An autorun page a parallel list shows starts in the same frame

- **Given** a trainer's page watching and its autorun page, **when** the
  player steps into its sight, **then** the autorun page runs in the frame
  it is seen, and the player is held from that frame.

Tests: `tests/battle/trainer_sight_test.gd::test_seen_the_player_is_held_from_that_frame`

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

### EVT-143 A branch's script condition may wait: its list holds until it answers, the condition run once

As the reference's interpreter, a branch's condition that opens a screen
or asks a question (Studio's `!move_reminder`) holds its list until it
answers; then the branch is taken, turned over if asked. It runs once. A
parallel list waiting so holds only itself: the other lists go on, the
player too. Its list ended or forgotten meanwhile (its event erased, its
map left, a game loaded), or set up again, nothing is branched. A condition
answering at once branches at once. Anywhere else (a term of `ALL` or
`ANY`, a condition asked outside a list) a condition that waits is false
and logged, as SCR-002.

- **Given** a branch on a condition that waits, **when** the list runs
  five frames, **then** nothing is branched and the list waits; **when**
  it answers true, **then** the branch is taken, the command after it
  runs, and the condition ran once.
- **Given** the same turned over, **when** it answers true, **then** the
  else is taken.
- **Given** a condition answering false at once, turned over, **when**
  the list runs one frame, **then** the branch is taken in it.
- **Given** a branch's condition that does not compile, turned over,
  **when** the list runs, **then** the branch is taken (SCR-003: false).
- **Given** a parallel event waiting on it beside another counting
  frames, **when** six frames run, **then** the other counted six, the
  first branched nothing; **when** it answers, **then** it branches.
- **Given** its event erased, its map left, or a game loaded while it
  waits, **when** it answers, **then** nothing is branched.
- **Given** its list set up again with two commands while it waits,
  **when** it answers, **then** both run, nothing is branched.
- **Given** a condition that waits asked outside a list, or as a term of
  `ALL`, **when** asked, **then** false, "not true or false at once"
  logged.

Tests: `tests/events/waiting_condition_test.gd::test_a_branch_waits_for_its_script_condition_asked_once_then_branches`,
`tests/events/waiting_condition_test.gd::test_turned_over_a_condition_that_waits_takes_the_other_way`,
`tests/events/waiting_condition_test.gd::test_a_condition_answering_at_once_branches_at_once`,
`tests/events/waiting_condition_test.gd::test_a_branch_s_condition_that_does_not_compile_is_false_turned_over_true`,
`tests/events/waiting_condition_test.gd::test_in_a_parallel_list_the_list_waits_the_others_go_on`,
`tests/events/waiting_condition_test.gd::test_its_event_erased_or_its_map_left_while_it_waits_nothing_branches`,
`tests/events/waiting_condition_test.gd::test_a_game_loaded_while_it_waits_nothing_branches`,
`tests/events/waiting_condition_test.gd::test_a_list_set_up_again_while_it_waits_runs_its_new_list_whole`,
`tests/events/waiting_condition_test.gd::test_a_condition_that_waits_anywhere_else_is_false_at_once_logged`

## The timer

### EVT-150 A command starts the timer on its seconds, and it counts down while the map plays

RPG Maker's Control Timer: one timer for the game, started on a number of
seconds (none below 0), read in whole seconds rounded down. It counts down
with the events, so not while a battle or a screen stills the map, as the
reference counts it on the map's scene only. Thirty frames of 1/30 s make
a whole second, though their sum falls short of 1 by a hair.

- **Given** a timer started on 62, **when** a quarter of a second passes,
  **then** it reads 61; after a whole second, 61 still; a quarter more,
  60.
- **Given** a timer on 2, **when** thirty frames of 1/30 s pass, **then**
  it reads 1.
- **Given** the map still, **when** two seconds pass, **then** it has not
  moved.
- **Given** a start on -4, **then** it reads 0.

Tests: `tests/events/timer_test.gd::test_a_started_timer_counts_down_on_the_map_whole_seconds_rounded_down`,
`tests/events/timer_test.gd::test_thirty_frames_of_a_thirtieth_make_a_whole_second`,
`tests/events/timer_test.gd::test_it_does_not_count_while_the_map_is_still`,
`tests/events/timer_test.gd::test_a_start_below_nothing_starts_at_nothing`

### EVT-151 At 0 the timer stays on; stopped, it keeps its seconds

Nothing happens at 0, as in the reference: a list checks it. A new start
sets it again.

- **Given** a timer on 1, **when** three seconds pass, **then** it is on at
  0, showing `00:00`.
- **Given** a timer on 30 stopped after 2 seconds, **when** 2 more pass,
  **then** it is off at 28, hidden; started on 5, it is on at 5.

Tests: `tests/events/timer_test.gd::test_at_zero_it_stays_on_and_shown`,
`tests/events/timer_test.gd::test_stopped_it_keeps_its_value_hidden_and_a_new_start_sets_it_again`

### EVT-152 A condition reads the timer while it is on; a variable reads its seconds, on or not

As the reference: the condition is false while the timer is off, and the
variables' `TIMER` reads the seconds kept.

- **Given** no timer, **when** "at most 0" is asked, **then** false;
  **given** a timer on 20, **then** at least 20 and at most 20 hold, at
  least 21 and at most 19 do not; stopped, none holds.
- **Given** no timer, **when** a variable reads it, **then** 0; **given** a
  timer on 45 stopped after 1.25 s, **then** 43, nothing logged.

Tests: `tests/events/timer_test.gd::test_the_condition_reads_it_while_on_and_never_once_stopped`,
`tests/events/timer_test.gd::test_a_variable_reads_its_seconds_even_stopped`

### EVT-153 The timer shows its minutes and seconds at the top right while it is on

The screen `timer` (`WgTimerDisplay`), made the first time the timer
starts, put under every screen and never on their stack, as the location
banner. Minutes past 99 show whole. A scene that is no `WgTimerDisplay`
is logged; the timer counts on.

- **Given** a timer on 62, **then** `01:02`; 6000 seconds show `100:00`.
- **Given** the screen `timer` pointing to no scene, **when** the timer
  starts, **then** no display, the error logged, the timer on 3.

Tests: `tests/events/timer_test.gd::test_a_started_timer_counts_down_on_the_map_whole_seconds_rounded_down`,
`tests/events/timer_test.gd::test_minutes_past_ninety_nine_are_shown_whole`,
`tests/events/timer_test.gd::test_no_display_where_the_screen_points_is_logged_the_timer_counting_still`

### EVT-154 The save keeps the timer, on or not, with its seconds; a new game has none

The part `timer`.

- **Given** a timer on 90 after half a second, **when** saved through
  JSON, a new game started, then restored, **then** none after the new
  game, then on at 89 (89.5 left), `01:29` shown, 88 a second later;
  stopped, saved and restored, it is off at 88, hidden.

Tests: `tests/events/timer_test.gd::test_the_save_keeps_it_through_json_and_a_new_game_has_none`

## Items, encounters, buttons and screens

### EVT-155 A command gives or takes an item, an amount or a variable's

RPG Maker's Change Items, on the bag (`WgEventChangeItems`). A value
below 0 goes the other way. Given, all or nothing through the bag, with
its jingle; taken, all held at most.

- **Given** no potion, **when** 3 are given, **then** 3 and the jingle;
  **when** 5 are taken, **then** none; **when** 1 more is taken, **then**
  still none.
- **Given** variable 4 at 6, **when** given by it, **then** 6; at -2, 4;
  taken by it, 6 again.
- **Given** 2 of a key item, held one at most, and an unknown item,
  **when** given, **then** nothing given, no jingle; 1 of the key item
  is.

Tests: `tests/events/game_commands_test.gd::test_items_are_given_with_their_jingle_or_taken_all_at_most`,
`tests/events/game_commands_test.gd::test_items_by_a_variable_a_value_below_nothing_going_the_other_way`,
`tests/events/game_commands_test.gd::test_items_the_bag_cannot_hold_are_given_none`

### EVT-156 A command forbids encounters or allows them again

RPG Maker's Change Encounter (`WgEventEncounters`), the encounters'
`disabled` (ENC-075).

- **Given** a forbidding command, **when** run, **then** encounters are
  forbidden; **when** an allowing one runs, **then** allowed.

Tests: `tests/events/game_commands_test.gd::test_encounters_are_forbidden_then_allowed_again`

### EVT-157 A command waits for a button and sets a variable to its number

RPG Maker's Button Input Processing (`WgEventButtonInput`). The list waits
until one of its actions is pressed, not counting the frame it started
in; the last of the table pressed at once wins. By default the arrows,
cancel and accept, numbered as RPG Maker's buttons (2, 4, 6, 8, 12, 13).
An action the project has not is logged, never pressed.

- **Given** accept held as the list starts, **then** the list waits, the
  variable 0; **when** up and cancel are pressed later, **then** the
  variable is 12 and the list goes on.
- **Given** a table of up and an unknown action, **when** accept is
  pressed, **then** it waits on; up, **then** 8, the unknown action
  logged once.

Tests: `tests/events/game_commands_test.gd::test_a_button_pressed_after_the_command_sets_its_number_the_list_waiting_until`,
`tests/events/game_commands_test.gd::test_a_button_input_listens_only_to_its_buttons_an_unknown_action_logged`

### EVT-158 A command makes the player transparent, and the save keeps it

RPG Maker's Change Transparent Flag (`WgEventPlayerTransparent`): the
player is not drawn, still there. Kept by the player's look, in the part
`look`.

- **Given** a player made transparent, **when** saved through JSON and
  reset, **then** drawn; restored, not drawn; made opaque, drawn.

Tests: `tests/events/game_commands_test.gd::test_the_player_made_transparent_is_not_drawn_and_the_save_keeps_it`

### EVT-159 A command opens the menu, shut or not, and the list waits for it

RPG Maker's Call Menu Screen (`WgEventOpenMenu`): `menu.open(true)`, as
the reference opens it whatever its flag. Over a screen already open it
does not open, and the list goes on.

- **Given** the menu shut, **when** called, **then** it opens and the
  list waits until it closes.
- **Given** a screen open, **when** called, **then** nothing more opens,
  the list goes on.

Tests: `tests/events/game_commands_test.gd::test_the_menu_called_opens_even_shut_and_the_list_waits_for_it`,
`tests/events/game_commands_test.gd::test_the_menu_called_over_an_open_screen_does_not_open_and_the_list_goes_on`

### EVT-160 A command opens the save screen, saving shut or not, and the list waits for it

RPG Maker's Call Save Screen (`WgEventOpenSave`): the screen `save`, as
the reference calls it whatever its flag.

- **Given** saving shut, **when** called, **then** the save screen opens
  and the list waits until it closes.

Tests: `tests/events/game_commands_test.gd::test_the_save_screen_called_opens_even_while_saving_is_shut_and_the_list_waits`

## The game's and the party's values

### EVT-161 A variable reads the party's size, the steps and the saves

The variables' `PARTY_SIZE` (eggs counted, as the reference's party),
`STEPS` (the steps the field steps count, saved), `SAVE_COUNT`
(SAV-075). Without the
party or the field steps, 0, nothing logged.

- **Given** no Pokémon, **when** read, **then** 0 and 0 steps; **given**
  two and 1234 steps, **then** 2 and 1234, nothing logged.
- **Given** the party and the field steps taken away, **then** 0 and 0.

Tests: `tests/events/party_values_test.gd::test_the_party_s_size_and_the_steps_are_read`,
`tests/events/party_values_test.gd::test_without_a_party_or_its_steps_they_read_0_nothing_logged`,
`tests/events/party_values_test.gd::test_the_saves_are_counted_by_every_write_kept_in_the_file_back_with_a_load`

### EVT-162 A variable reads a party Pokémon's level, experience, HP, stats or friendship

The operand `POKEMON`: the party's Pokémon at `value`, 0 the first, its
`pokemon_value`. None there (an index past the party or below 0), or no
party: 0, nothing logged.

- **Given** a second Pokémon of level 50, 2300 experience points, 17 HP
  and friendship 140, **when** each value of index 1 is read, **then**
  those, its max HP and its five stats, each its own; index 0 reads the
  first's level.
- **Given** one Pokémon, **when** index 1 or -1 is read, **then** 0;
  without the party, 0.

Tests: `tests/events/party_values_test.gd::test_a_party_pokemon_s_values_are_read_at_its_index`,
`tests/events/party_values_test.gd::test_no_pokemon_at_the_index_or_no_party_reads_0`

### EVT-163 A condition checks a party Pokémon: alive, named, knows, holds, its ability, its status

The kind `POKEMON`: the party's Pokémon at `number`, 0 the first, passes
`check` against `what`: `ALIVE` (HP left, no egg), `NAMED` (the name it
shows, translated), `KNOWS` (a move it knows, no egg), `HOLDS`, `ABILITY`, `STATUS`
(empty: none). None there, or no party: false.

- **Given** a second Pokémon "Sparky" holding a Potion, Static, poisoned,
  knowing Thunder Shock, **when** each is checked, **then** it holds; the
  first is named Pikachu, with no status.
- **Given** the same, **when** named Pikachu, knowing Tackle, the first
  holding the Potion or with Static, Sparky with no status, index 2 or -1
  alive, **then** none holds; at 0 HP, Sparky is not alive; an egg with
  HP is not alive and knows no move; without the party, nothing.

Tests: `tests/events/party_values_test.gd::test_a_condition_on_a_party_pokemon_checks_it_at_its_index`

## The screen and the sound

### EVT-066 Tone, flash and shake start, and the list goes on

A tone goes a share of the way left each tick; ticks are counted from
the time that passes.

- **Given** a tone over 10 ticks, a flash over 4, a shake over 2, **when**
  the list runs one tick, **then** each has started and the list is over.

Tests: `tests/events/screen_commands_test.gd::test_tone_flash_and_shake_start_and_the_list_goes_on`,
`tests/screen/screen_test.gd::test_a_tone_goes_a_share_of_the_way_left_each_tick_the_day_s_tint_giving_way`,
`tests/screen/screen_test.gd::test_ticks_are_counted_from_the_time_that_passes`,
`tests/screen/screen_test.gd::test_a_flash_fades_and_a_shake_swings_back_to_rest`

### EVT-067 An event's tone takes the day's tint's place as it comes, and gives it back as it fades out

See TIM-022.

### EVT-068 In a Studio project, a map is outside when its zone lets the player fly and does not forbid warping out

See TIM-027.

### EVT-069 A scroll slides at RPG Maker's speed within the map, and a scroll waits for the one under way

- **Given** a scroll down then a scroll back up, **when** the list runs,
  **then** the second starts once the first has slid its cell.

Tests: `tests/events/screen_commands_test.gd::test_a_scroll_waits_for_the_one_under_way`,
`tests/screen/screen_test.gd::test_a_scroll_slides_at_rpg_maker_s_speed_within_what_the_view_allows`

### EVT-070 Pictures are shown, moved, turned, toned and erased

Placed by a cell or by two variables.

- **Given** picture 7 shown at variables 3 and 4, moved, turned, toned,
  **when** the list runs, **then** it holds each, and once erased it is
  gone.

Tests: `tests/events/screen_commands_test.gd::test_pictures_shown_from_variables_moved_turned_toned_and_erased`,
`tests/screen/screen_test.gd::test_pictures_show_move_turn_tone_and_go`

### EVT-071 A freeze waits for any message under way; the transition holds the list until it ends

A screen frozen too long comes back by itself; a transition lasts 20
ticks, or 60 through a picture; with nothing frozen it goes on.

- **Given** a message, a freeze and a transition of 5 ticks, **when**
  the list runs, **then** the screen freezes once the message is read,
  and the list waits for the transition's end.

Tests: `tests/events/screen_commands_test.gd::test_a_freeze_waits_for_the_message_and_the_transition_holds_the_list_until_it_ends`,
`tests/events/screen_commands_test.gd::test_a_freeze_waits_for_another_list_s_message`,
`tests/events/screen_commands_test.gd::test_a_transition_with_nothing_frozen_goes_on`,
`tests/screen/screen_test.gd::test_a_frozen_screen_comes_back_in_20_ticks_or_60_through_a_picture`

### EVT-072 The weather is set by a command

See TIM-033.

### EVT-073 Sounds play, fade, stop, are memorized and come back

A fade fades its own kind only; a jingle does not hold the list.

- **Given** music and ambience playing, memorized, then the ambience
  faded and the music silenced, **when** they are restored, **then** both
  play again with their volume and pitch.

Tests: `tests/events/screen_commands_test.gd::test_a_fade_fades_its_own_sound_only`,
`tests/events/screen_commands_test.gd::test_sounds_play_fade_stop_and_come_back`

### EVT-074 The screen is kept by the save

Its tone, the day's share, the scroll, the pictures under way.

- **Given** a tone under way, a scroll and a picture moving, **when** it
  is saved through JSON and read back, **then** each goes on from where
  it was.

Tests: `tests/screen/screen_test.gd::test_kept_by_the_save_through_json`

### EVT-142 The picture of the map is drawn off screen, the screens over the map left out, in game pixels

`WgScreenService.picture_of_map(scale)`: a viewport of the window's world,
its size and its canvas transform draws the map once, off screen, with a
copy of each canvas layer of the group `wg_in_picture` the window draws:
the tone, the pictures and the flash, as the reference's viewports 1 to
3, and any layer a game or a later feature puts over the map and in the
group (a layer of another viewport, or not a layer, is not); it is read
once drawn, then `scale` times as large, each pixel a square
(below 1: 1). The screens (the message box, the menus) belong to the
window's viewport only: they are not in the picture, and the window shows
them on every frame. A frozen screen's still is not in it either: the
reference's freeze is no viewport. Null where nothing can be read: no
view, out of the tree, headless.

- **Given** a 4 × 2 picture, **when** taken at 3, 0 and -2, **then**
  12 × 6, its halves where they were; 4 × 2; 4 × 2.
- **Given** the window's view moved, **when** the picture is taken,
  **then** its viewport has the window's world, size, canvas transform
  and texture filter, draws once, holds the tone, the pictures and the
  flash in their order, and is gone after.
- **Given** a layer of the group in the window's tree, a layer out of the
  group, one of the group in another viewport, a node of the group not a
  layer, **when** the picture is taken, even while another is, **then**
  the tone, the pictures, the flash and the first layer, nothing else.
- **Given** a message box shown, **when** the picture takes three frames,
  **then** the box shows on each, and on the frames around them.
- **Given** no view, nothing read, out of the tree, or headless, **when**
  taken, **then** null.

Tests: `tests/screen/map_picture_test.gd::test_the_picture_is_as_many_times_as_large_each_pixel_a_square_below_one_once`,
`tests/screen/map_picture_test.gd::test_with_no_view_or_nothing_read_there_is_no_picture`,
`tests/screen/map_picture_test.gd::test_the_map_is_drawn_off_screen_by_a_viewport_of_the_window_s_world_and_view`,
`tests/screen/map_picture_test.gd::test_a_layer_of_the_group_drawn_by_the_window_is_in_the_picture_another_is_not`,
`tests/screen/map_picture_test.gd::test_the_screens_show_on_every_frame_while_the_picture_is_taken`,
`tests/screen/map_picture_test.gd::test_out_of_the_tree_or_headless_there_is_no_picture`

## Animated pictures

### EVT-075 A picture may be an animation, which plays by the reference's clock

Frame by frame, tick by tick, its delay in thousandths; it loops.

- **Given** an animated picture shown by a command, **when** the list
  runs, **then** the picture holds the animation.
- **Given** a picture's frames and delays, **when** it plays, **then**
  each frame shows the ticks the reference shows it.

Tests: `tests/events/screen_commands_test.gd::test_a_picture_shown_can_be_an_animation_that_plays`,
`tests/screen/animated_picture_test.gd::test_frames_follow_the_reference_s_clock_tick_by_tick`,
`tests/screen/animated_picture_test.gd::test_a_frame_s_time_is_counted_in_thousandths_as_the_reference`

### EVT-076 An animation shown again starts from its first frame

- **Given** an animation played 10 ticks, **when** it is shown again,
  **then** it plays from its first frame.

Tests: `tests/screen/animated_picture_test.gd::test_shown_again_it_starts_from_its_first_frame`

Why: the reference, shown the same name with no frame between, goes on
where it was.

### EVT-077 A picture is done on its animation's last frame, and at once for a still one or none

- **Given** an animation of several frames, **when** it is shown, **then**
  it is not done until its last frame; a still picture is done at once.

Tests: `tests/screen/animated_picture_test.gd::test_done_on_the_last_frame_and_for_a_still_picture_or_none`

Why: the reference is done before its sprite has read a new picture, so
a loop waiting for it ends at once.

### EVT-078 A loop held stays on the last frame, kept for its number until let go

- **Given** picture 2's loop held, **when** an animation plays, **then**
  it stops on its last frame; erased and shown again, it is still held.

Tests: `tests/screen/animated_picture_test.gd::test_a_loop_held_stays_on_the_last_frame_for_its_number_until_let_go`,
`tests/screen/animated_picture_test.gd::test_a_step_moves_the_clock_one_tick_at_once`

### EVT-079 An animation is kept by the save with its frame, its time and the loops held

- **Given** an animation at its third tick and picture 5's loop held,
  **when** it is saved and read back, **then** it goes on from that tick
  and 5 is still held.

Tests: `tests/screen/animated_picture_test.gd::test_kept_by_the_save_with_its_frame_its_time_and_the_loops_held`,
`tests/screen/animated_picture_test.gd::test_a_picture_saved_before_or_beyond_its_frames_starts_from_the_first`

Why: the reference keeps only the picture's name, and its loop flag is
lost when the map's view is made again.

### EVT-080 A GIF is imported as an animated picture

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

### EVT-084 A still picture shown on a number that played an animation replaces it

- **Given** picture 3 playing an animation, **when** a still picture is
  shown as 3, **then** 3 holds no animation and shows the still picture,
  tick after tick.

Tests: `tests/screen/animated_picture_test.gd::test_a_still_picture_shown_over_an_animation_replaces_it`

Why: the reference keeps the animation's player and goes on drawing its
frames over the still picture.

### EVT-085 A list going back to the title ends there, and the title shows

Return to Title Screen (`WgEventReturnToTitle`) ends its list, then the
game goes back to its title (MNU-050). Without a title, it is reported
unsupported and the list still ends.

- **Given** a game and a list going back to the title then turning
  switch 4 on, **when** it runs, **then** the list ended, switch 4 off,
  no map, the title alone.
- **Given** no title, **when** it runs, **then** the list ended, the map
  stays, reported once.

Tests: `tests/title/title_test.gd::test_a_list_going_back_to_the_title_ends_there_and_the_title_shows`,
`tests/title/title_test.gd::test_with_no_title_a_list_going_back_to_it_ends_and_says_so`

Why: the reference's command stops its interpreter, and the map's scene
then goes to the title.

### EVT-145 A call wanted runs as a common event once the screens are shut, holding the player until it ends

`commons.start_call()`: the work of a move used from the party screen.

- **Given** a call wanted that waits, **when** the events advance,
  **then** it starts and the main list runs; once it ends, the list ends.

Tests: `tests/party/field_moves_test.gd::test_a_use_on_the_map_runs_once_the_screens_are_shut_holding_the_player`

## The map's overlays, fog and panorama

### EVT-180 The overlay command starts a preset, none takes it off, and the list goes on

`WgEventOverlay`: its `preset` of the `overlays` config (MAP-080); an
empty one stops the overlay.

- **Given** a list starting water, **when** it runs, **then** water
  shows and the list is over; a list with no preset takes it off.

Tests: `tests/overlays/overlay_commands_test.gd::test_the_overlay_command_starts_a_preset_and_none_takes_it_off`

### EVT-181 RPG Maker's map fog of an event shows a copy until the next map

`WgEventMapFog` (204 kind 1): a copy of its `fog`, so the fog's changes
leave the command's as it was; none takes the fog off. The next map shows
its own (MAP-084).

- **Given** a fog at a quarter's opacity, **when** the command runs and
  the fog shown is changed, **then** the command's is still a quarter.
- **Given** an event's fog, **when** the player arrives on a map with
  none, **then** none shows.

Tests: `tests/overlays/overlay_commands_test.gd::test_the_map_fog_command_shows_a_copy_until_the_next_map`

### EVT-182 The fog's tone and opacity commands go in RPG Maker's steps, and the list goes on

`WgEventFogTone` (205) and `WgEventFogOpacity` (206), over their
`seconds` (MAP-086).

- **Given** a fog at half opacity, a tone and an opacity of 0.2 over 3
  ticks, **when** the list runs and a tick passes, **then** the tone is a
  third of the way and the opacity 0.4; after two more, 0.2.

Tests: `tests/overlays/overlay_commands_test.gd::test_the_fog_tones_and_fades_in_rpg_makers_steps_and_the_list_goes_on`

### EVT-183 RPG Maker's panorama of an event shows until the next map

`WgEventPanorama` (204 kind 0): its `picture` drawn as the map's
panorama in place of the map's own, the map's `panorama` unchanged; none
hides it. A map with no panorama gets one over its cells. Leaving the
map, its own comes back.

- **Given** a map with its panorama, **when** an event shows another,
  **then** it is drawn, `overlays.panorama` is it; with none, nothing is
  drawn.
- **Given** an event's panorama, **when** the player leaves, **then** the
  map left draws its own again, and the next map its own.

Tests: `tests/overlays/overlay_commands_test.gd::test_the_panorama_command_shows_a_picture_until_the_next_map`

### EVT-184 RPG Maker's Show Animation plays on a character, and the list goes on at once

`WgEventCharacterAnimation` (207): its `animation` (a
`WgBattleAnimation`) once on its `character` (-1 the player, 0 this
event, a number an event of its map), over the map (MAP-088). A character
missing, or no animation, plays nothing.

- **Given** a list showing an animation on the player then turning
  switch 9 on, **when** it runs, **then** the animation plays on the
  player and switch 9 is on at once.
- **Given** event 7 missing, **when** the command runs on it, **then**
  nothing plays and the list goes on.

Tests: `tests/overlays/character_animation_test.gd::test_the_command_plays_on_the_character_over_its_picture_and_the_list_goes_on`,
`tests/overlays/character_animation_test.gd::test_a_character_missing_or_no_animation_plays_nothing`

## Videos

How to use them: the wiki's [Play a video](../wiki/Play-a-video.md).

### EVT-190 A video plays to its end on its screen, its proportions kept, the map still

- **Given** a video of 0.2 seconds, **when** the `video` screen opens on
  it, **then** the map stands still, the screen is open a frame later and
  closes by itself at its end, nothing logged.
- **Given** a video 4 × 2, **then** its frame keeps the ratio 2; with
  `pixelated`, it is drawn without smoothing, else smoothed.

Tests: `tests/video/video_screen_test.gd::test_a_video_plays_to_its_end_the_music_paused_meanwhile_then_going_on`,
`tests/video/video_screen_test.gd::test_drawn_with_its_proportions_and_pixelated_when_asked`

Why: the reference stretches the video to the screen's width, which
crops one taller than the screen; the engine fits it whole.

### EVT-191 A key stops a video only after its delay, never by default

- **Given** a video skipped after 0.05 seconds, **when** confirm is
  pressed at once, **then** it plays on; once 0.05 seconds have played, a
  right click does nothing and confirm stops it.
- **Given** a video skipped after 0 seconds, **when** cancel or a left
  click comes, **then** it stops.
- **Given** a video with no delay given, **when** confirm and a left click
  come after five frames, **then** it plays on.

Tests: `tests/video/video_screen_test.gd::test_a_key_stops_it_only_after_its_delay`,
`tests/video/video_screen_test.gd::test_cancel_and_a_left_click_stop_it_too`,
`tests/video/video_screen_test.gd::test_by_default_no_key_stops_it`

### EVT-192 A video missing or that cannot play is logged and its screen closes

- **Given** the path `intro.ogv` with no such file, and a file that is
  not a video, **when** the screen opens on each, **then** each closes at
  once, logged `no video at '<the videos folder>intro.ogv'` and
  `'<path>' is not a video`, and the music is not left paused.
- **Given** a video that never starts, **then** the screen closes, logged
  `the video stopped before its end: it could not be played`.
- **Given** the path `Movies/intro.ogv` and the folder `graphics`,
  **then** it is looked for in the `graphics` folder.

Tests: `tests/video/video_screen_test.gd::test_a_video_missing_or_not_a_video_is_logged_and_closes_at_once`,
`tests/video/video_screen_test.gd::test_a_video_that_cannot_play_is_logged_and_closes`,
`tests/video/video_screen_test.gd::test_a_path_is_read_in_the_folder_asked`

Why: Godot plays Ogg Theora alone; a format an addon of the game does not
read must not hold the list forever.

### EVT-193 An event's video holds its list until its screen closes

- **Given** an event whose list is `WgEventVideo` (skipped after 0,
  pixelated) then switch 9 on, **when** it runs, **then** the `video`
  screen opens with those options and switch 9 stays off; confirm closes
  it, then switch 9 is on.

Tests: `tests/video/video_screen_test.gd::test_an_event_s_video_holds_its_list_until_the_screen_closes`

### EVT-200 A page's blend, and a route's, add the event's sheet to what is behind it or take it away

`WgEventPage.blend` (`NORMAL`, `ADD`, `SUBTRACT`), and a route's `BLENDING`
step (0, 1, 2; another the nearest) on any walker, until the event's next
page. The importer reads it from the page's graphic (`blend_type`).

- **Given** a page with `ADD`, **when** it shows, **then** its sheet is
  added; a route blending 2, 1, 0 then 9: subtracted, added, plain,
  subtracted.
- **Given** then a page without a blend, or no page, **then** plain.
- **Given** a sprite the game gave a material, **when** a page blends it,
  then another does not, **then** its material is back.
- **Given** a Studio page whose graphic's `blend_type` is 2, **when**
  imported, **then** `SUBTRACT`; one without, `NORMAL`.

Tests: `tests/events/moves_test.gd::test_a_page_and_a_route_blend_the_sheet_added_or_subtracted_until_another_page`,
`tests/studio/events_test.gd::test_an_event_is_written_with_every_page_its_condition_look_and_trigger`
