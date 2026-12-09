# Menus

This page states what the engine does for the pause menu, the options, the
title screen, the introduction and the screens they open today, and why
where it differs from the reference. How to use them: the wiki's
[Add a menu entry](../wiki/Add-a-menu-entry.md),
[Add an option](../wiki/Add-an-option.md),
[Set up the title screen](../wiki/Set-up-the-title-screen.md),
[Set up the introduction](../wiki/Set-up-the-introduction.md),
[Replace a screen](../wiki/Replace-a-screen.md) and
[Change the controls](../wiki/Change-the-controls.md). How they are built:
[the pause menu and options](../design/10-menu.md),
[the title screen](../design/11-title.md) and
[the introduction](../design/24-introduction.md).

## The pause menu

### MNU-001 The `menu` key opens the pause menu on the map, with the entries whose condition holds

`ui_cancel` by default, the `movement` config's `menu`. Opening it plays
the `menu` sound.

- **Given** the flag `save_disabled`, **when** the player presses
  `ui_cancel` on the map, **then** the menu opens with Bag, Options and
  Exit.
- **Given** no screen open, **when** the menu opens, **then** the `menu`
  sound plays.

Tests: `tests/menu/menu_test.gd::test_the_menu_key_opens_it_with_the_entries_whose_condition_holds`,
`tests/audio/roles_test.gd::test_a_screen_s_keys_and_the_menu_opening_sound`

### MNU-002 The menu does not open while it is shut, nor over itself

- **Given** `Wildgrass.menu.enabled` false, **when** the menu is opened,
  **then** nothing opens.
- **Given** the menu open, **when** it is opened again, **then** nothing
  more opens.

Tests: `tests/menu/menu_test.gd::test_it_stays_shut_while_disabled`,
`tests/menu/menu_test.gd::test_the_menu_key_opens_it_with_the_entries_whose_condition_holds`

### MNU-003 The engine's entries: Pokédex, Pokémon, Bag, Options, Save, Exit

Pokémon shows while the party has a Pokémon, the Bag unless the flag
`bag_locked`, Save unless the flag `save_disabled`. In a Studio project,
its scripts' `bag.locked` sets `bag_locked`.

- **Given** an empty party, **when** the menu's entries are shown,
  **then** no Pokémon; a Pokémon added, it shows, after the Pokédex and
  before the Bag.
- **Given** the flag `bag_locked`, **when** the menu opens, **then**
  Options, Save, Exit.

Tests: `tests/menu/menu_test.gd::test_entries_go_before_exit_or_another_and_an_id_taken_again_stays_in_place`,
`tests/menu/menu_test.gd::test_the_pokemon_entry_follows_the_pokedex_shows_with_a_party_map_move_runs_common_event`,
`tests/menu/menu_test.gd::test_a_locked_bag_hides_the_bag_entry`,
`tests/menu/menu_test.gd::test_the_engine_s_bag_entry_hides_while_the_bag_is_locked`,
`tests/studio/script_context_party_test.gd::test_a_bag_locked_by_studio_s_scripts_hides_the_menu_s_bag_until_unlocked`

### MNU-004 A game's entry goes before Exit, or before the entry it names; an id added again stays in its place

Before an entry that is not there: at the end. `remove_entry()` takes one
away.

- **Given** the engine's entries, **when** Dex is added before the Bag,
  Card with no place, Last before an entry not there, then Dex again,
  **then** Dex, Bag, Options, Save, Card, Exit, Last, Dex showing its new
  text.

Tests: `tests/menu/menu_test.gd::test_entries_go_before_exit_or_another_and_an_id_taken_again_stays_in_place`

### MNU-005 Up and down go round the entries; the cursor stays on its entry from one opening to the next

Its entry gone, the cursor is on the first. With the `menu` config's
`keep_cursor` off (on by default), it is on the first at each opening,
and still kept through an entry's screen. Cancel closes the menu.

- **Given** the menu open on the Bag, **when** the player presses up,
  **then** Exit is chosen.
- **Given** the menu closed on Save, **when** it opens again, **then**
  Save is chosen; with `save_disabled`, the Bag.

Tests: `tests/menu/menu_test.gd::test_the_cursor_moves_round_and_is_kept_then_falls_back_when_its_entry_is_gone`,
`tests/menu/menu_test.gd::test_a_cursor_not_kept_starts_on_the_first_entry_at_each_opening_but_stays_through_an_entry`,
`tests/menu/menu_test.gd::test_the_menu_config_keeps_the_cursor_by_default`

### MNU-006 An entry is awaited, keys waiting; true closes the menu, false comes back to it, the entries checked again

Keys pressed while it runs are taken without a sound.

- **Given** an entry that waits, then hides Save, **when** it is chosen
  and cancel is pressed meanwhile, **then** the menu stays; once the entry
  returns false, it shows Wait, Leave, Bag, Options, Exit.

Tests: `tests/menu/menu_test.gd::test_an_entry_is_awaited_keys_waiting_then_it_closes_the_menu_or_stays`,
`tests/menu/menu_test.gd::test_keys_taken_while_an_entry_runs_make_no_sound`

### MNU-007 An entry's screen opens over the menu, hidden, which shows again once that screen has gone

Exit closes the menu.

- **Given** the menu, **when** the Bag is chosen, **then** the bag is on
  top and the menu hidden; cancel, and the menu shows again.
- **Given** a bag of 4 ticks' crossfade over a menu taking 2 ticks back,
  **when** the bag closes, **then** the menu shows only once the bag is
  gone, 2 ticks on.

Tests: `tests/menu/menu_test.gd::test_bag_opens_above_and_comes_back_to_the_menu_and_exit_closes`,
`tests/menu/menu_test.gd::test_a_screen_crossfading_back_to_the_menu_keeps_it_hidden_until_it_has_gone`,
`tests/options/options_screen_test.gd::test_the_menu_opens_it_and_comes_back`

### MNU-008 Save closes the menu once a game is saved, the Pokémon entry once a move is used on the map

The move's common event runs.

- **Given** Save chosen, **when** the player cancels, then saves from it
  again, **then** the menu shows again, then closes once saved.
- **Given** a Pokémon knowing a move of map use 7, **when** it is used
  from the Pokémon entry, **then** the entry closes the menu and common
  event 7 is asked.

Tests: `tests/menu/menu_test.gd::test_save_closes_the_menu_once_saved_only`,
`tests/menu/menu_test.gd::test_the_pokemon_entry_follows_the_pokedex_shows_with_a_party_map_move_runs_common_event`

### MNU-009 The menu's words follow the language; in a Studio project, they are Studio's

- **Given** the menu open in English, **when** the language turns French,
  **then** the Bag reads "Sac".
- **Given** Studio's line for the Bag, **when** it is read in French,
  **then** "Sac"; in a language whose column a project maps, that column's.

Tests: `tests/menu/menu_test.gd::test_its_labels_are_translated_and_follow_the_language`,
`tests/studio/layer_test.gd::test_the_engine_s_labels_say_studio_s_words_until_uninstalled`

### MNU-010 The pointer over an entry chooses it, a click runs it, each with its sound

Over the entry already chosen, nothing; a key taken in the same frame,
the pointer waits.

- **Given** the menu, **when** the pointer goes over Exit, **then** Exit
  is chosen with the `cursor` sound; a click on it plays `confirm` and
  closes the menu.

Tests: `tests/menu/menu_test.gd::test_the_pointer_over_an_entry_chooses_it_and_a_click_runs_it_each_with_its_sound`

### MNU-011 An entry's own key opens it from the map, the menu not shown

The `menu` config's `keys`, none by default. Not while the menu is shut
or a screen is open, nor for an entry not shown now. A key held opens it
once; an action Godot lacks is logged once.

- **Given** the action `open_dex` given to the Dex entry, **when** it is
  pressed on the map, **then** the entry runs and no screen opens.
- **Given** Save hidden by `save_disabled`, **when** its key is pressed,
  **then** nothing opens.

Tests: `tests/menu/menu_test.gd::test_an_entry_s_key_opens_it_from_the_map_the_menu_not_shown`,
`tests/menu/menu_test.gd::test_the_entries_keys_come_from_the_menu_config_none_by_default`

Why: the reference has no key for an entry; a game names its own.

### MNU-012 In a Studio project, V opens the pause menu

Studio's `menu` action is the `movement` config's `menu`; it goes with the
Studio layer.

- **Given** a Studio project, **when** V is pressed, **then** it is the
  `menu` action.

Tests: `tests/studio/layer_test.gd::test_studio_s_keys_and_its_map_s_menu_and_run_then_taken_back`

### MNU-013 In a Studio project, the menu slides in and out, keys waiting

Studio's buttons down the right edge, an icon and a word each (a girl's
bag, the trainer card with the player's name). Opening, they slide in with
the blur, from the first frame that shows them; keys are taken without a
sound and the pointer waits until the slide is over. Cancel slides them
out, quietly, then closes.

- **Given** Studio's menu, **when** it opens, **then** no entry is chosen
  and a key is taken quietly; the slide over, the Bag is chosen.

Tests: `tests/studio/menu_look_test.gd::test_opening_slides_the_buttons_in_on_whole_pixels_with_the_blur_then_marks_the_chosen`,
`tests/studio/menu_look_test.gd::test_a_slide_starts_on_the_first_frame_that_shows_it_the_opening_s_time_not_counted`,
`tests/studio/menu_look_test.gd::test_cancel_slides_out_with_the_blur_without_a_sound_then_closes`,
`tests/studio/menu_look_test.gd::test_a_button_per_entry_down_the_right_edge_its_icon_s_row_and_its_text`,
`tests/studio/menu_look_test.gd::test_a_girl_s_bag_the_trainer_card_s_name_and_an_entry_without_an_icon`,
`tests/studio/menu_look_test.gd::test_the_pointer_chooses_and_a_click_runs_once_the_slide_is_over_and_no_key_was_taken`

### MNU-014 In a Studio project, an entry's screen opens once the menu has left, and the menu slides back after it

An entry that ends the menu closes it at once; Exit slides out first. An
entry opening two screens in a row: the second opens at once.

- **Given** Studio's menu, **when** the Bag is chosen, **then** the menu
  slides out, then the bag opens; closed, the menu slides back in, its
  Bag still chosen.

Tests: `tests/studio/menu_look_test.gd::test_an_entry_s_screen_opens_once_the_menu_has_left_and_the_menu_slides_back_after_it`,
`tests/studio/menu_look_test.gd::test_an_entry_that_ends_the_menu_closes_it_at_once_exit_leaves_first`,
`tests/studio/menu_look_test.gd::test_an_entry_opening_two_screens_leaves_once_the_second_opening_at_once`

### MNU-015 In a Studio project, the chosen entry's icon swings with a period of one second

From 15° to −15° and back; moving starts the next one's swing anew, the
one left grey and upright.

- **Given** the chosen icon, **when** 0, 0.5, then 1 second has gone,
  **then** 15°, −15°, then 15° again.

Tests: `tests/studio/menu_look_test.gd::test_the_chosen_icon_swings_from_15_degrees_to_minus_15_and_back_each_second`,
`tests/studio/menu_look_test.gd::test_moving_marks_the_next_its_icon_in_colour_swinging_anew_the_left_one_grey_and_upright`

Why: the reference starts each swing again late by what its last frame
overran, so its swing drifts; the engine reckons it from the time gone.

## The options

### MNU-016 The options are kept in a file on the player's machine, each change at once, and come back on the next launch

A value set with `keep` false is applied, and written by the next
`write()`.

- **Given** `auto_run` set on, **when** the game is launched again,
  **then** it is on, applied as it is added.

Tests: `tests/options/options_test.gd::test_each_change_applies_and_is_kept_then_comes_back_on_the_next_launch`,
`tests/options/options_test.gd::test_a_change_not_kept_applies_and_waits_for_a_write`

### MNU-017 A wrong option or value is refused, logged; a kept value no longer allowed takes the default

An option with no values, or whose default is not among them, is not
added. The values kept for options not added are written back as they
were; a broken file is logged and the defaults used.

- **Given** `auto_run` kept as `maybe`, **when** the option is added,
  **then** it is off, logged; the file keeps `pokedex_sort` it did not
  know.

Tests: `tests/options/options_test.gd::test_wrong_options_and_values_are_refused_and_logged`,
`tests/options/options_test.gd::test_a_kept_value_no_longer_allowed_takes_the_default_and_unknown_ones_are_kept`

### MNU-018 The screen shows the options of the config's order, but those with fewer than two values

The order by default: message speed, message frame, battle style, the
music's, the effects' and the cries' volumes, language. An id no option
has is skipped; `volume` and `auto_run` show only when the order names
them.

- **Given** an order naming `battle_style` (no such option), the message
  frame (no frames listed) and the language (one language), **when** the
  options shown are asked, **then** none of them.
- **Given** two languages, **when** the options shown are asked, **then**
  the language is among them.

Tests: `tests/options/options_test.gd::test_the_config_orders_the_options_shown_skipping_unknown_ids_and_lone_values`,
`tests/options/options_test.gd::test_the_engine_s_options_apply_to_the_dialogue_the_sound_and_the_language`,
`tests/audio/audio_test.gd::test_three_volumes_each_their_bus_s_and_the_default_order`

Why: the reference shows the Language row as soon as its order names it,
with one language. Chosen by Ludovic, 2026-12-07.

### MNU-019 The message speeds come from the config

Each times the `dialogue` config's letters a second, the slowest first
(0.5, 1, 2 by default); three are Slow, Normal, Fast, others their
number. A player starts on the config's `message_speed` (2). Wrong speeds
are said and the engine's used; a first speed past them is said and
brought back.

- **Given** the speeds 1, 2, 3, 4, the fourth first, and 60 letters a
  second, **when** the options are added, **then** 240 letters a second,
  shown "4".
- **Given** 40 letters a second and the engine's speeds, **when** the
  first then the third is set, **then** 20, then 80.

Tests: `tests/options/options_test.gd::test_the_message_speeds_and_the_first_one_come_from_the_config`,
`tests/options/options_test.gd::test_three_speeds_keep_their_words_whatever_their_numbers`,
`tests/options/options_test.gd::test_wrong_message_speeds_are_said_and_the_engine_s_used`,
`tests/options/options_test.gd::test_a_first_speed_past_the_speeds_is_said_and_brought_back_to_them`,
`tests/options/options_test.gd::test_the_engine_s_options_apply_to_the_dialogue_the_sound_and_the_language`

### MNU-020 The message frame is one of the `dialogue` config's frames, the first at first

A frame given without a `style` field is left out, logged.

- **Given** the frames Plain and Gold, **when** Gold is set, **then** the
  message box's style is `gold`, its value shown "Gold".

Tests: `tests/options/options_test.gd::test_the_engine_s_options_apply_to_the_dialogue_the_sound_and_the_language`,
`tests/options/options_test.gd::test_a_frame_list_with_no_plain_frame_has_its_first_frame_by_default`

### MNU-021 Each volume sets its audio bus's, muted at 0

`volume`, 0 to 100 by one, the `Master` bus; `music_volume`,
`effects_volume`, `cries_volume` the `Music`, `Effects` and `Cries`
buses.

- **Given** the music's volume set to 50 and the cries' to 0, **when** the
  buses are read, **then** the music at half, the cries muted, the
  effects whole.

Tests: `tests/audio/audio_test.gd::test_three_volumes_each_their_bus_s_and_the_default_order`,
`tests/options/options_test.gd::test_the_engine_s_options_apply_to_the_dialogue_the_sound_and_the_language`,
`tests/options/options_screen_test.gd::test_the_volume_goes_by_one`

### MNU-022 The language option sets the game's language, its values shown by their names

- **Given** English and Français, **when** `fr` is set, **then** the game
  is in French, the value shown "Français".

Tests: `tests/options/options_test.gd::test_the_engine_s_options_apply_to_the_dialogue_the_sound_and_the_language`

### MNU-023 Auto Run, off at first, makes the player run without the key

Shown only when the order names it. In a Studio project, its words are
Studio's.

- **Given** the engine's options, **when** Auto Run is set on, **then** the
  player runs without the run key, shown "ON".

Tests: `tests/options/options_test.gd::test_running_without_the_key_is_an_option_on_first_off_at_first_and_not_shown_by_default`,
`tests/studio/layer_test.gd::test_running_without_the_key_says_studio_s_words`

### MNU-024 The battle style is Switch or Set, Switch at first, shown after the message frame

Switch asks the player to switch when a trainer's Pokémon is knocked out
(see [the trainers](trainers.md)).

- **Given** the engine's options, **when** Set is chosen, **then** no
  switch is offered; Switch, it is again.

Tests: `tests/options/options_test.gd::test_the_battle_style_switch_first_and_at_first_asks_to_switch_set_does_not`

### MNU-025 A value shows its text, else its format, else itself

- **Given** the volume at 35 with the format `"%d%%"`, **when** its text is
  asked, **then** "35%"; an option with neither, its value.

Tests: `tests/options/options_test.gd::test_a_value_shows_its_text_else_its_format_else_itself`

### MNU-026 In a Studio project, the options follow Studio's order, three volumes for its one, the language last, and its three speeds

Its screen scale is not shown; a language its order names stays where it
is named. Its speeds are 1, 2, 3 at 60 letters a second, the third at
first. The map importer writes them into the
`options` and `dialogue` configs, their other fields kept.

- **Given** Studio's order message speed, volume, battle style, screen
  scale, **when** the project is read, **then** message speed, the three
  volumes, battle style, language; the speeds 1, 2, 3, the third first; 60
  letters a second.

Tests: `tests/studio/layer_test.gd::test_studio_s_configs_become_the_engine_s`,
`tests/studio/layer_test.gd::test_studio_s_order_keeps_a_language_it_names_once_and_none_given_leaves_the_engine_s`,
`tests/studio/maps_data_test.gd::test_studio_s_options_and_message_speeds_go_into_the_options_and_dialogue_configs`

Why: the reference has one volume and a screen scale row; the engine keeps
the three volumes apart, and its window is resized by hand. Chosen by
Ludovic, 2026-12-07.

## The options screen

### MNU-027 A row per option, its name and value, and the description of the one under the cursor

Up and down stop at the ends. Its background is opaque. A language
changed, the rows are written again in it.

- **Given** the options screen, **when** the cursor goes down to the
  language, **then** "Choose the language of the game." shows below.

Tests: `tests/options/options_screen_test.gd::test_each_option_shows_its_name_and_value_and_the_description_follows_the_cursor`,
`tests/options/options_screen_test.gd::test_a_language_changed_writes_the_rows_again_in_it`

### MNU-028 Left and right change the value, round; a slider stops at its ends

Each change applies at once, its row's value alone written again; the
options are written once, as the screen closes.

- **Given** the text speed Normal, **when** right is pressed twice,
  **then** Slow; left, Fast.
- **Given** the volume at 100, **when** right is pressed, **then** it
  stays 100; left, 99, and nothing written until the screen closes.

Tests: `tests/options/options_screen_test.gd::test_left_and_right_change_a_value_round_and_a_slider_stops_at_its_ends`

### MNU-029 A key that changes nothing makes no sound; a slider at its end buzzes

The cursor at an end, confirm on another option than the frame: no sound.

- **Given** the volume at 100, **when** right is pressed, **then** the
  `buzzer` plays.

Tests: `tests/options/options_screen_test.gd::test_a_key_that_changes_nothing_makes_no_sound_and_a_value_at_its_end_buzzes`

### MNU-030 Confirm on the message frame says a sample message in it; with no sample text, the frame's name

- **Given** Gold chosen, **when** confirm is pressed on the frame,
  **then** "This is how messages look." in the gold frame.

Tests: `tests/options/options_screen_test.gd::test_confirm_on_the_frame_shows_a_message_in_it_and_cancel_closes`,
`tests/options/options_screen_test.gd::test_with_no_sample_text_confirm_on_the_frame_says_the_frame_s_name`

### MNU-031 In a Studio project, the options screen is Studio's, its list scrolling past four options

Each button its option's name and value, the description its name and
words broken as Studio's; a value or language changed writes the buttons
again; cancel closes quietly; confirm on the frame says its name. Four
options or fewer never scroll.

- **Given** six options, **when** the cursor goes down, **then** the list
  scrolls once the cursor is past the second row, a row at a time, the
  last four rows stopping it.

Tests: `tests/studio/options_look_test.gd::test_past_four_options_the_list_scrolls_with_the_cursor_as_the_reference`,
`tests/studio/options_look_test.gd::test_four_options_or_fewer_never_scroll`,
`tests/studio/options_look_test.gd::test_a_button_shows_its_option_s_name_and_its_value_centred_by_its_ink`,
`tests/studio/options_look_test.gd::test_the_description_shows_the_option_s_name_and_its_words_broken_as_the_reference`,
`tests/studio/options_look_test.gd::test_a_value_changed_writes_its_button_again_and_keeps_every_node`,
`tests/studio/options_look_test.gd::test_a_language_changed_writes_the_buttons_again_in_it`,
`tests/studio/options_look_test.gd::test_cancel_closes_without_a_sound_and_confirm_on_the_frame_says_its_name`

### MNU-032 In a Studio project, the options arrow steps right and back every half second, in time

- **Given** the arrow before the chosen button, **when** half a second
  goes, **then** it steps a pixel right; another half second, back.

Tests: `tests/studio/options_look_test.gd::test_the_arrow_stands_before_the_chosen_button_and_steps_right_every_other_half_second`

Why: the reference counts frames, so its arrow slows with the game; the
engine counts time.

## Splashes and the language

### MNU-033 The engine shows the title once ready only when the config says so

The `title` config's `show_at_start`, false by default: else the game
calls `Wildgrass.title.start()`.

- **Given** `show_at_start` true, **when** the engine is ready, **then**
  the title screen is open; by default, no screen.

Tests: `tests/core/wildgrass_test.gd::test_the_title_shows_once_ready_only_when_the_config_says_so`,
`tests/title/title_test.gd::test_the_config_has_its_defaults_and_refuses_negative_times`

### MNU-034 Each splash shows in turn before the title; a missing one is reported once and skipped

A splash fades in over 0.4 s, stays 1 s, fades out over 0.4 s; confirm
skips it, and it takes every other key. A second `start()` while it runs
does nothing.

- **Given** three splashes, the second missing, **when** the title
  starts, **then** the first, the third, then the title, and the missing
  one reported once.

Tests: `tests/title/title_test.gd::test_start_shows_each_splash_then_the_title_and_skips_a_missing_one_reported_once`,
`tests/title/splash_and_language_test.gd::test_a_splash_fades_in_stays_fades_out_then_closes`,
`tests/title/splash_and_language_test.gd::test_confirm_skips_a_splash_and_it_takes_every_other_key`

### MNU-035 The language is asked at first launch only, and kept as the option

When the config's `choose_language`, two languages or more to choose, none
ever kept, and no game saved. The languages show by their names, from
the current one, going round; confirm picks one, cancel does nothing.

- **Given** English and French to choose, **when** the title starts for
  the first time, **then** the languages are asked; French picked, the
  game is in French, `language` kept, and the title shows.
- **Given** a game saved, **when** the title asks whether the language
  must be chosen, **then** no.

Tests: `tests/title/title_test.gd::test_the_language_is_asked_at_first_launch_and_kept_as_the_option`,
`tests/title/title_test.gd::test_the_language_is_not_asked_unless_wanted_once_kept_with_a_game_saved_or_with_one_language`,
`tests/title/splash_and_language_test.gd::test_the_languages_show_by_their_names_from_the_current_one_and_go_round`,
`tests/title/splash_and_language_test.gd::test_a_language_is_picked_with_confirm_and_cancel_does_nothing`

## The title screen

### MNU-036 Black lifts, the arrival plays, then the prompt; a key cuts the arrival short, opening nothing

Black lifts over 0.5 s, the arrival plays over 0.6 s. The prompt says the
confirm key and blinks, 0.7 s shown, 0.4 s hidden.

- **Given** the title opened, **when** 0.5 then 0.6 seconds go, **then**
  the black is gone, then the name has come in and the prompt shows.
- **Given** the arrival under way, **when** confirm is pressed, **then**
  the prompt shows, and no choice.

Tests: `tests/title/title_screen_test.gd::test_black_lifts_then_the_arrival_plays_then_the_prompt`,
`tests/title/title_screen_test.gd::test_a_key_cuts_the_arrival_short_opening_nothing`,
`tests/title/title_screen_test.gd::test_the_prompt_blinks_and_says_the_key`

### MNU-037 The engine's title shows the config's background and logo, else the game's name

The name is the project's unless the config gives one. The pictures are
read once and kept: the title shown again reads them no more.

- **Given** no logo, **when** the title opens, **then** the game's name
  shows; with a logo, the logo and no name.

Tests: `tests/title/title_screen_test.gd::test_the_engine_s_scene_shows_the_config_s_pictures_else_the_name`,
`tests/title/title_test.gd::test_the_config_has_its_defaults_and_refuses_negative_times`

### MNU-038 The title plays its music, crossfaded into the first map's

- **Given** the title's music `title`, **when** the first map loads,
  **then** its music plays as `title` leaves.

Tests: `tests/audio/places_test.gd::test_the_title_plays_its_music_crossfaded_into_the_first_map_s`

### MNU-039 Past the prompt come the choices Play, Options and Quit; cancel goes back to the prompt

Up and down go round. They take keys only after `controls_delay`, the
first time they show. Their words follow the language.

- **Given** the prompt, **when** confirm is pressed, **then** Play,
  Options, Quit, Play chosen; up, Quit.
- **Given** a `controls_delay` of 0.5 s, **when** a key is pressed at
  once, **then** nothing; the choice run and back, keys are taken at once.

Tests: `tests/title/title_screen_test.gd::test_a_key_opens_the_choices_cancel_comes_back_to_the_prompt`,
`tests/title/title_screen_test.gd::test_the_choices_take_keys_after_the_controls_delay_once`,
`tests/title/title_screen_test.gd::test_the_choices_follow_the_language`

### MNU-040 Without a prompt the choices follow the arrival; without choices the key plays

With neither, the title waits for a key, then plays. With no prompt,
cancel at the choices does nothing.

- **Given** `show_choices` false, **when** the player presses confirm
  past the prompt, **then** Play runs.

Tests: `tests/title/title_screen_test.gd::test_without_a_prompt_the_choices_come_after_the_arrival_and_cancel_stays`,
`tests/title/title_screen_test.gd::test_without_choices_the_key_goes_straight_to_play`,
`tests/title/title_screen_test.gd::test_with_neither_prompt_nor_choices_the_title_waits_for_a_key_then_plays`

### MNU-041 A game's choice goes before Quit, or before the one it names; an id added again stays in its place

A choice shows while its condition holds; `remove_choice()` takes one
away.

- **Given** Credits added, Mystery before Play on `met_ghost`, Credits
  again, **when** the choices are listed, **then** Mystery, Play, Options,
  Credits, Quit; Mystery shown once `met_ghost` is set.

Tests: `tests/title/title_test.gd::test_the_engine_choices_and_a_game_s_go_before_quit_or_another`

### MNU-042 While a choice runs, the title hides its logo, name and prompt, then shows those that showed; true closes the title

- **Given** a logo and a choice that waits, **when** it runs, **then** the
  logo hides; it returns false, the logo shows again, the name hidden
  before stays hidden.
- **Given** a choice returning true, **when** it ends, **then** the title
  closes.

Tests: `tests/title/title_screen_test.gd::test_a_choice_hides_the_logo_and_the_prompt_while_it_runs_then_shows_them_again`,
`tests/title/title_screen_test.gd::test_a_node_already_hidden_stays_hidden_and_a_choice_returning_true_closes_the_title`

### MNU-043 Options opens its screen over the title, then back; Quit quits

`quit_game` may be replaced to say goodbye first.

- **Given** the title, **when** Options is chosen and its screen closed,
  **then** the title is back, still open.

Tests: `tests/title/title_test.gd::test_options_opens_its_screen_over_the_title_and_quit_quits`

### MNU-044 In a Studio project, the title is set from Studio's title config, the project's own winning field by field

Its splashes from `graphics/titles/`, its language choice, its controls'
delay, its game's name, no prompt, its title picture as the logo.

- **Given** Studio's splashes `workshop` and `studio` and a project's
  `controls_delay` of 1, **when** the project is read, **then** those two
  splashes, a delay of 1, and no prompt.

Tests: `tests/studio/layer_test.gd::test_studio_s_title_becomes_the_engine_s_the_project_s_own_winning`

### MNU-045 In a Studio project, the title's and the choice of a game's words are Studio's

- **Given** Studio's lines, **when** they are read in French, **then**
  "JOUER", "APPUYEZ SUR START", "Quitter", "Nouvelle partie", "Continuer",
  "Effacer".

Tests: `tests/studio/layer_test.gd::test_the_title_s_words_are_studio_s`

## A new game, a game continued

### MNU-046 Play with no game saved starts a new game in slot 1, behind a fade to black

Over `fade_seconds` (0.6): the title hides under the black, the map loads,
the black lifts, the title closes. Every part of the game is reset, the
`new_game` hook runs, play time starts at 0, then `game_started(1, true)`.
It waits for the game's data to be read.

- **Given** a flag set and 30 seconds played, **when** Play is chosen,
  **then** the player is on the start map, the flag cleared, the time 0,
  and no screen left.

Tests: `tests/title/title_test.gd::test_play_with_no_game_starts_one_in_slot_1_on_the_start_map_behind_the_fade`,
`tests/title/title_test.gd::test_a_game_starts_once_the_data_is_read`

### MNU-047 A new game starts on the start point, else on the start cell facing its way

- **Given** no start point and the cell 2, 3 facing up, **when** a new game
  starts, **then** the player is there, facing up; a point given, on the
  point.

Tests: `tests/title/title_test.gd::test_with_no_point_a_new_game_starts_on_the_start_cell_facing_its_way`,
`tests/title/title_test.gd::test_play_with_no_game_starts_one_in_slot_1_on_the_start_map_behind_the_fade`

### MNU-048 A new game that cannot start leaves the title

No start map or no traveller: refused, logged, nothing reset. A start map
that cannot be reached: logged, the black lifts over the title again.

- **Given** no start map, **when** a new game starts, **then** "no start
  map '' for a new game" is logged and the title stays, the story kept.

Tests: `tests/title/title_test.gd::test_a_new_game_with_no_start_map_or_no_traveller_is_logged_and_the_title_stays`,
`tests/title/title_test.gd::test_a_start_map_that_cannot_be_reached_lifts_the_black_over_the_title_again`

### MNU-049 Play with a game saved opens the choice of a game; a game continued leaves the title the same way

Loaded behind the fade, the title hidden, then `game_started(1, false)`;
the choice of a game says what was chosen before it closes. A free slot
chosen starts a new game in it. One that cannot be loaded says so, and
the choice stays. Cancel goes back to the prompt.

- **Given** a game saved in slot 1, **when** Play then slot 1 then
  Continue are chosen, **then** the player is where it was saved, its
  flag back, and no screen left.

Tests: `tests/title/title_test.gd::test_play_with_a_game_opens_the_choice_of_a_game_and_continuing_leaves_the_title`,
`tests/title/title_test.gd::test_with_a_real_fade_the_choice_of_a_game_announces_it_before_closing`,
`tests/title/title_test.gd::test_a_free_slot_chosen_starts_a_new_game_in_it`,
`tests/title/title_test.gd::test_a_game_that_cannot_be_loaded_says_so_and_the_choice_stays`,
`tests/title/title_screen_test.gd::test_from_the_choice_of_a_game_cancel_comes_back_to_the_prompt`

### MNU-050 Back to the title drops the maps, closes every screen, resets the game, and shows the title without the splashes

A message or a walk under way ends, and the next game is free. Refused
while a map changes.

- **Given** a game with a message open, **when** `back()` is called,
  **then** no map, no message, slot 0, the story reset, the title alone.

Tests: `tests/title/title_test.gd::test_back_to_the_title_closes_everything_drops_the_maps_and_resets_the_game`,
`tests/title/title_test.gd::test_back_in_the_middle_of_a_message_or_a_walk_leaves_the_next_game_free`,
`tests/title/title_test.gd::test_back_is_refused_while_the_map_changes`

## The introduction

### MNU-051 In a Studio project, a new game starts where Studio's does

The map importer writes Studio's start map and cell into the `title`
config, the player facing down, its other fields kept and a start point
dropped. A start map that is none of its maps is said, not written.

- **Given** Studio's start on map 2 at 16, 17, **when** the start is
  written, **then** `map002`, the cell 16, 17, facing down, the config's
  name kept.

Tests: `tests/studio/maps_data_test.gd::test_a_new_game_starts_where_studio_s_does_the_title_config_s_other_fields_kept`

### MNU-052 The player shows its look's sheet for its state and its gender

Walking or running, a boy or a girl. A look with no running sheet runs
on its walk's; with no look, the player's own sheet. Running on, the run's
sheet from its first frame, never standing between two steps.

- **Given** a girl's look, **when** the player runs a step, then stops,
  **then** the girl's run sheet, then her walk sheet, standing.

Tests: `tests/events/introduction_test.gd::test_the_look_shows_the_sheet_of_the_player_s_state_and_gender`,
`tests/events/introduction_test.gd::test_running_on_shows_the_run_frame_by_frame_and_stops_standing_as_it_walks`

Why: the reference leaves a player that stopped running in its running
stance; it stands as it walks.

### MNU-053 A sheet an event gives the player shows until a look is set or its state changes

The look is saved with the game; a new game shows the player's own sheet.

- **Given** an event giving the player the sheet `hero`, **when** a look
  is then set, **then** the look's sheet shows.
- **Given** a look and a sheet saved, **when** a new game starts, **then**
  the player's own sheet; the save read back, `hero` again.

Tests: `tests/events/introduction_test.gd::test_a_graphic_set_shows_until_the_look_is_set_or_its_state_changes`,
`tests/events/introduction_test.gd::test_the_look_is_saved_and_a_new_game_shows_the_player_s_own_sheet`

### MNU-054 An event gives or takes money, by a number or a variable, never below nothing

- **Given** an empty bag, **when** 10 is taken, 3000 given, 500 taken,
  then a variable's 250 given, **then** 2750.

Tests: `tests/events/introduction_test.gd::test_money_given_taken_and_by_a_variable`

### MNU-055 The battles' music an event sets is kept, and saved

- **Given** an event setting `Wild Battle` at 90% volume, **when** the
  game is saved and read back, **then** the same music, volume and pitch.

Tests: `tests/events/introduction_test.gd::test_the_battles_music_is_kept_and_saved`

### MNU-056 In a Studio project, its introduction's commands and scripts are the engine's

Studio's commands 125 (money), 132 (the battles' music), 322 and 303 on
the first actor (its sheet, its name); on another actor, left raw. The
sheets they show are copied with the maps'. Its scripts set the player's
gender, name and look.

- **Given** Studio's command 322 on the first actor with `hero`, **when**
  it is read, **then** the player is given the sheet `hero`; on the
  second actor, the command is left raw.

Tests: `tests/studio/events_test.gd::test_money_the_battles_music_and_the_player_s_graphic_are_the_engine_s`,
`tests/studio/script_context_characters_test.gd::test_the_trainer_and_the_player_s_look_as_studio_s_scripts_set_them`

## The naming screen

### MNU-057 The naming screen starts with the name given, its phrase, a hint and the character's first cell

A slot for each letter it may have; the next one blinks every half
second, shown again on a letter typed.

- **Given** Ethan, at most 7 letters, **when** the screen opens, **then**
  "Ethan__", "How would you name Ethan?" and the hint.

Tests: `tests/naming/naming_screen_test.gd::test_it_starts_with_the_name_given_its_phrase_hint_and_character`,
`tests/naming/naming_screen_test.gd::test_the_next_slot_blinks_every_half_second_and_shows_again_on_a_letter`

### MNU-058 Letters typed add themselves up to its most; Backspace erases; Enter confirms

A paste adds its letters and confirms nothing. Nothing typed, Enter
confirms the name it started with; a name longer than its most starts
cut.

- **Given** Ethan, at most 7, **when** "Max" is typed, **then** "EthanMa".
- **Given** Lyra all erased, **when** Enter is pressed, **then** Lyra.

Tests: `tests/naming/naming_screen_test.gd::test_letters_are_added_up_to_its_most_erased_then_confirmed`,
`tests/naming/naming_screen_test.gd::test_a_paste_adds_its_letters_and_confirms_nothing`,
`tests/naming/naming_screen_test.gd::test_nothing_typed_keeps_the_name_it_started_with`

### MNU-059 A Pokémon named shows its icon, moving as on the party screen

Still while asleep; an icon given alone stays still.

- **Given** Pichu at full HP, **when** 0.18 seconds go, **then** its
  icon's second drawing shows.

Tests: `tests/naming/naming_screen_test.gd::test_a_pokemon_s_icon_its_first_drawing_in_the_character_s_place`,
`tests/naming/naming_screen_test.gd::test_a_pokemon_s_icon_moves_as_on_the_party_screen_still_asleep`

### MNU-060 An event's name input asks the player's name, and waits

The player's sheet, "What is your name?"; the name confirmed is the
player's.

- **Given** an event asking a name of at most 5 letters, **when** the
  player confirms "Ethay", **then** it is the trainer's name, and the
  event goes on.

Tests: `tests/naming/naming_screen_test.gd::test_a_list_names_the_player_and_waits`

### MNU-061 In a Studio project, the naming screen's words are Studio's

- **Given** Studio's lines, **when** the screen asks to rename Max in
  French, **then** "Comment renommer Max ?".

Tests: `tests/studio/layer_test.gd::test_the_naming_screen_s_words_are_studio_s_its_name_in_the_engine_s_way`

## Screens

### MNU-062 A screen opens the scene set during play, else the project setting's, else the engine's

- **Given** the bag's own scene, a `wildgrass/screens/bag` setting and a
  scene set with `set_scene()`, **when** the bag's scene is asked,
  **then** the one set during play; set back to `""`, the setting's.

Tests: `tests/core/screens_test.gd::test_the_scene_set_during_play_wins_then_the_setting_then_the_default`

### MNU-063 A screen opens on top with the arguments given; one that cannot open answers null, logged

An unknown id, a missing scene, a root that is no `WgScreen`. A screen
opened is announced (`screen_opened`).

- **Given** a bag opened with a pocket, **when** it opens, **then** it is
  given the pocket and announced.
- **Given** a screen whose scene is missing, **when** it is opened,
  **then** null, an error logged, nothing added.

Tests: `tests/core/screens_test.gd::test_open_passes_its_arguments_and_announces_the_screen`,
`tests/core/screens_test.gd::test_open_returns_null_when_the_screen_cannot_be_opened`

### MNU-064 Screens stack: only the top one takes the keys, the mouse and the focus

A key it lets through reaches the one below. Closing the top gives them
back to the one below; closing one below keeps the top.

- **Given** two screens open, **when** a key is pressed, **then** the top
  one takes it, the one below gets nothing.

Tests: `tests/core/screens_test.gd::test_only_the_top_screen_gets_input`,
`tests/core/screens_test.gd::test_a_key_the_top_screen_lets_through_goes_to_the_one_below`,
`tests/core/screens_test.gd::test_closing_the_top_screen_gives_input_back_to_the_one_below`,
`tests/core/screens_test.gd::test_closing_a_screen_below_keeps_the_top_one_active`

### MNU-065 A screen closes once, announced, even freed without being closed

One that closes itself as it opens comes back closed, unannounced.

- **Given** a bag open, **when** it is closed twice, **then** `closed` is
  emitted once and `screen_closed` says `bag` once.

Tests: `tests/core/screens_test.gd::test_close_runs_once_and_announces_it`,
`tests/core/screens_test.gd::test_a_screen_freed_without_close_still_closes`,
`tests/core/screens_test.gd::test_a_screen_closing_itself_on_open_comes_back_closed_and_unannounced`

### MNU-066 Every screen's scene is read as the game starts, and kept

Each screen's `_prepare(services)` is called once. Opened and closed, a
scene is not read again; a screen opened before its scene is read waits
for it.

- **Given** the engine starting, **when** it is ready, **then** the
  bag's, the menu's, the message box's and the title's scenes are read and
  kept.

Tests: `tests/core/wildgrass_test.gd::test_the_engine_reads_every_screen_as_it_starts_and_ends_leaving_none_in_godot_s_threads`,
`tests/core/screens_test.gd::test_every_screen_known_is_read_at_start_once_a_scene_and_kept_after_it_closes`,
`tests/core/screens_test.gd::test_each_screen_read_is_prepared_once_with_the_services_one_a_frame`,
`tests/core/screens_test.gd::test_a_screen_opened_before_its_scene_is_read_waits_for_it_once`

### MNU-067 A screen kept on close hides, and opens again on top

`keep_on_close`, then `reopen()`; it has the engine's services again.

- **Given** a bag kept on close, **when** it is closed, then reopened
  over the party, **then** the same bag shows on top with its new
  arguments, and takes the keys.

Tests: `tests/core/screens_test.gd::test_a_screen_kept_on_close_hides_and_stops_then_opens_again_on_top`,
`tests/core/screens_test.gd::test_a_screen_has_the_registry_s_services_as_it_enters_the_tree_and_when_opened_again`

## Fades between screens

### MNU-068 A screen with a crossfade shows over a still of the picture before it, a tick at a time

Its `crossfade`, in whole ticks of 1/60 s, even with no picture to read.
Started once its frame has moved, its first step comes at once, as the
reference's first frame after its freeze. Studio's screens' own lengths:
`studio-screens.md`.

- **Given** a bag of 4 ticks, **when** it opens, **then** it is announced
  at once, and the picture before it fades 0.75, 0.5, 0.25, 0 over the
  next four ticks.

Tests: `tests/core/screen_crossfades_test.gd::test_a_screen_shows_over_the_picture_before_it_a_tick_at_a_time`,
`tests/core/screen_crossfades_test.gd::test_a_crossfade_lasts_its_whole_ticks_a_frame_a_hair_short_still_one`,
`tests/core/screen_crossfades_test.gd::test_a_crossfade_started_once_its_frame_has_moved_takes_its_first_step_at_once`,
`tests/core/screen_crossfades_test.gd::test_with_no_picture_to_read_a_crossfade_still_takes_its_time`

### MNU-069 Nothing reaches the screens while a crossfade runs

Every key is taken by none, without a sound; no mouse, no focus.

- **Given** a bag fading in, **when** a key is pressed, **then** it is
  taken, the bag gets nothing; the fade over, the next reaches it.

Tests: `tests/core/screen_crossfades_test.gd::test_nothing_reaches_the_screens_while_a_crossfade_runs`

### MNU-070 A screen closing goes through its crossfade, still on top, then closes

The screen beneath says how long one takes back to it
(`crossfade_back`; below 0, the closing screen's own). Freed meanwhile,
the crossfade ends.

- **Given** a bag of 4 ticks shown, **when** it is closed, **then** it
  hides behind its picture, still on top and open, and is closed 4 ticks
  on.
- **Given** a menu taking 2 ticks back, **when** a bag of 4 over it
  closes, **then** it is closed 2 ticks on.

Tests: `tests/core/screen_crossfades_test.gd::test_a_screen_closing_goes_through_its_crossfade_then_closes`,
`tests/core/screen_crossfades_test.gd::test_the_screen_beneath_says_how_long_one_takes_back_to_it`,
`tests/core/screen_crossfades_test.gd::test_a_screen_freed_while_it_goes_ends_the_crossfade`

### MNU-071 No crossfade over a screen hidden for it, nor for a screen without one

A screen closing hidden, under another, or as it opens closes at once.

- **Given** a menu hidden, **when** a bag of 4 ticks opens over it,
  **then** no crossfade; over the menu shown, one.

Tests: `tests/core/screen_crossfades_test.gd::test_a_screen_over_one_hidden_for_it_shows_at_once`,
`tests/core/screen_crossfades_test.gd::test_without_a_crossfade_a_screen_opens_and_closes_at_once`,
`tests/core/screen_crossfades_test.gd::test_a_screen_closing_on_open_hidden_or_under_another_closes_at_once`

### MNU-072 One crossfade at a time: a new one ends the one under way

Over a screen still fading in, the new one starts from the whole picture.
A screen opened while one goes shows at once beneath its picture; one
closing while another goes ends that one first. A screen opened during a
crossfade stays beneath the picture.

- **Given** a bag closing over 4 ticks, **when** the party opens one tick
  on, **then** the party shows beneath the picture, which goes on from
  0.75; three ticks on, the bag is closed and the party on top.

Tests: `tests/core/screen_crossfades_test.gd::test_a_crossfade_starting_ends_the_one_under_way`,
`tests/core/screen_crossfades_test.gd::test_a_screen_opened_while_one_goes_shows_at_once_beneath_its_picture`,
`tests/core/screen_crossfades_test.gd::test_a_screen_closing_while_one_goes_ends_that_one_first`,
`tests/core/screen_crossfades_test.gd::test_a_screen_opened_during_a_crossfade_stays_beneath_the_picture`
