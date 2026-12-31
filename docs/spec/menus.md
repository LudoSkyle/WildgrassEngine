# Menus

This page states what the engine does for the pause menu, the options, the
title screen, the introduction and the screens they open today, and why
where it differs from the reference. How to use them: the wiki's
[Add a menu entry](../wiki/Add-a-menu-entry.md),
[Add an option](../wiki/Add-an-option.md),
[Set up the title screen](../wiki/Set-up-the-title-screen.md),
[Set up the introduction](../wiki/Set-up-the-introduction.md),
[Replace a screen](../wiki/Replace-a-screen.md) and
[Change the controls](../wiki/Change-the-controls.md).

## The pause menu

### MNU-001 The `menu` key opens the pause menu on the map, with the entries whose condition holds

`menu` by default (Escape, the pad's X and START: CTL-002), the
`movement` config's `menu`. Opening it plays the `menu` sound.

- **Given** the flag `save_disabled`, **when** the player presses
  `menu` on the map, **then** the menu opens with Bag, Options and
  Exit.
- **Given** no screen open, **when** the menu opens, **then** the `menu`
  sound plays.

Tests: `tests/menu/menu_test.gd::test_the_menu_key_opens_it_with_the_entries_whose_condition_holds`,
`tests/audio/roles_test.gd::test_a_screen_s_keys_and_the_menu_opening_sound`

### MNU-002 The menu does not open while it is shut, nor over itself, nor while the player is not free

The `menu` key opens it only with the player standing still, held by no
interaction or event list, and no warp running.

- **Given** `Wildgrass.menu.enabled` false, **when** the menu is opened,
  **then** nothing opens.
- **Given** the menu open, **when** it is opened again, **then** nothing
  more opens.
- **Given** the player mid-step, held by an interaction, or a warp
  running, **when** the `menu` key is pressed, **then** nothing opens;
  once free, it opens.

Tests: `tests/menu/menu_test.gd::test_it_stays_shut_while_disabled`,
`tests/menu/menu_test.gd::test_the_menu_key_opens_it_with_the_entries_whose_condition_holds`,
`tests/menu/menu_test.gd::test_the_menu_key_opens_it_only_standing_still_held_by_nothing_with_no_warp`

### MNU-096 A click on the player opens the menu, when the menu key would; elsewhere nothing

On the map (feature 44), a left press on the player's drawing, its
frame's whole cell (its offset and centring read), opens the menu as the
`menu` key does: only with the player standing still, held by nothing, no
warp running, no screen open, the menu not shut (MNU-002). The click is
taken: no other node reads it. A click elsewhere, another button, or a
button let go on the player does nothing, and never moves the player. No
drawing, a hidden one or a frame with no picture: nothing.

- **Given** the player standing still, **when** its drawing is clicked,
  at its middle or its corners, **then** the menu opens; 17 pixels past
  them or with the right button, nothing, the player where it was.
- **Given** the player mid-step, held, a warp running, the menu shut or a
  screen open, **when** clicked, **then** nothing; once free, it opens.

Tests: `tests/walking/player_pointer_test.gd::test_a_click_on_the_player_opens_the_menu_elsewhere_nothing`,
`tests/walking/player_pointer_test.gd::test_a_click_on_the_player_waits_as_the_menu_key_does`,
`tests/walking/player_pointer_test.gd::test_no_drawing_hidden_or_no_frame_no_click`

Why: the reference has code walking the player toward a click, switched
off; the owner chose (19/12) to keep a click elsewhere doing nothing.

### MNU-078 A new game, a game loaded or back to the title opens the menu again, unless the saved flag `menu_disabled` shuts it

`Wildgrass.menu.enabled` is not saved. The engine opens it before a
game's own `new_game` handlers, which may still shut it. The story flag
`menu_disabled` shuts the menu too (`is_shut()`), its entries' keys and
the shortcuts as well, and is saved with the game.

- **Given** the menu shut, **when** a new game starts, a game is loaded,
  or the game goes back to the title, **then** the menu is open again.
- **Given** a game's `new_game` handler that shuts the menu, **when** a
  new game starts, **then** the menu stays shut.
- **Given** the flag `menu_disabled`, **when** the menu, an entry's key or
  the shortcuts are opened, **then** nothing opens; saved, then a new
  game, the menu opens; the save loaded, it is shut again, `enabled`
  still true.

Why: the reference saves this lock with the game: the flag `menu_disabled`
is that lock, saved, as `save_disabled` and `bag_locked` are. `enabled`
is a scene's own, and must not stay set into another game.

Tests: `tests/menu/menu_test.gd::test_a_new_game_a_game_loaded_or_back_to_the_title_opens_it_again`,
`tests/menu/menu_test.gd::test_the_flag_menu_disabled_shuts_it_saved_with_the_game`

### MNU-003 The engine's entries: Pokédex, Pokémon, Bag, Trainer card, Options, Save, Exit

Pokémon shows while the party has a Pokémon, the Bag unless the flag
`bag_locked`, the trainer card while the `trainer` config's
`card_condition` holds (MNU-073), Save unless the flag `save_disabled`. In a Studio project,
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
`tests/studio/script_context_party_test.gd::test_a_bag_locked_by_studio_s_scripts_hides_the_menu_s_bag_until_unlocked`,
`tests/menu/menu_test.gd::test_the_menu_key_opens_it_with_the_entries_whose_condition_holds`,
`tests/core/wildgrass_test.gd::test_the_autoload_provides_every_service`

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
- **Given** the menu closed on Save, **when** an entry is added before
  the Bag and the menu opens again, **then** Save is still chosen.

Why: Better than the reference: it keeps the cursor's position, so an
entry appearing before it (Pokémon, once the party has one) moves the
cursor onto another entry. The player finds here the entry they left.

Tests: `tests/menu/menu_test.gd::test_the_cursor_moves_round_and_is_kept_then_falls_back_when_its_entry_is_gone`,
`tests/menu/menu_test.gd::test_the_cursor_stays_on_its_entry_when_one_is_added_before_it`,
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

### MNU-079 A game's menu scene moves through four awaited hooks, keys waiting quietly meanwhile

`_appear()` as it opens, `_leave()` on cancel and before Exit closes it,
`_hide_for_entry()` before an entry's screen opens, `_show_after_entry()`
once that screen has gone. An entry that closes the menu, other than
Exit, closes it at once.

- **Given** Studio's menu, whose hooks slide it, **when** it opens and
  down is pressed, **then** the key is taken without a sound and the
  cursor moves only once the slide is over.
- **Given** the menu open, **when** cancel is pressed, **then** it slides
  out, then closes.
- **Given** the Bag chosen, **when** the menu has slid out, **then** the
  bag opens; once it has gone, the menu slides back, keys waiting.
- **Given** an entry returning true, **when** it is chosen, **then** the
  menu closes at once; Exit chosen, it slides out first.

Tests: `tests/studio/menu_look_test.gd::test_opening_slides_the_buttons_in_on_whole_pixels_with_the_blur_then_marks_the_chosen`,
`tests/studio/menu_look_test.gd::test_cancel_slides_out_with_the_blur_without_a_sound_then_closes`,
`tests/studio/menu_look_test.gd::test_an_entry_s_screen_opens_once_the_menu_has_left_and_the_menu_slides_back_after_it`,
`tests/studio/menu_look_test.gd::test_an_entry_that_ends_the_menu_closes_it_at_once_exit_leaves_first`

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

### MNU-010 The pointer moving over an entry chooses it, a click runs it, each with its sound; the wheel and right button are keys

Over the entry already chosen, nothing; a still pointer, an entry brought
under it, nothing. Nothing while an entry runs or the menu is hidden for
an entry's screen. The right button is
cancel, closing the menu; the wheel moves round as up and down. Every look
the same (CTL-029, CTL-030).

- **Given** the menu, **when** the pointer moves over Exit, **then** Exit
  is chosen with the `cursor` sound; a click on it plays `confirm` and
  closes the menu.
- **Given** the menu on its first entry, **when** the wheel goes up,
  **then** the last; down twice, the second; the right button closes the
  menu.

Tests: `tests/menu/menu_test.gd::test_the_pointer_over_an_entry_chooses_it_and_a_click_runs_it_each_with_its_sound`,
`tests/menu/menu_test.gd::test_the_wheel_moves_round_and_the_right_button_closes_the_menu`,
`tests/menu/menu_test.gd::test_hidden_for_an_entry_s_screen_the_menu_takes_no_pointer`

Why: one way for every screen (design 44). Hover acts on a real move
only, so the menu no longer waits a frame after a key.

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

### MNU-012 In a Studio project, V and Escape open the pause menu

Studio's `menu` action is the `movement` config's `menu`; it goes with the
Studio layer. Its keys: see STU-013.

- **Given** a Studio project, **when** V is pressed, **then** it is the
  `menu` action.

Tests: `tests/studio/layer_test.gd::test_studio_s_keys_and_its_map_s_menu_and_run_then_taken_back`,
`tests/studio/keys_test.gd::test_added_to_godot_s_input_map_then_taken_back_as_it_was`

### MNU-013 In a Studio project, the menu slides in and out, keys waiting

See SSC-002, SSC-003, SSC-005 and SSC-007.

### MNU-014 In a Studio project, an entry's screen opens once the menu has left, and the menu slides back after it

See SSC-006.

### MNU-015 In a Studio project, the chosen entry's icon swings with a period of one second

See SSC-004.

## The options

### MNU-016 The options are kept in a file on the player's machine, each change at once, and come back on the next launch

A value set with `keep` false is applied, and written by the next
`write()`.

Not saved with a game: a game loaded keeps the options as they are.

- **Given** `auto_run` set on, **when** the game is launched again,
  **then** it is on, applied as it is added.

Tests: `tests/options/options_test.gd::test_each_change_applies_and_is_kept_then_comes_back_on_the_next_launch`,
`tests/options/options_test.gd::test_a_change_not_kept_applies_and_waits_for_a_write`,
`tests/save/save_test.gd::test_the_options_are_not_saved_with_a_game`

Why: Better than the reference: it saves the options with each game; here
they are the player's, one set for every game.

### MNU-151 An option added before the engine has started keeps the player's value

The file is read at the first need of it, not as the engine starts: an
autoload placed before `Wildgrass` may add its options.

- **Given** `mine` kept as 3, its default 1, **when** an autoload before
  `Wildgrass` adds it, **then** it is 3, applied once, and the next
  `write()` keeps 3 and every other value of the file.

Tests: `tests/options/options_test.gd::test_an_option_added_before_the_file_is_read_takes_its_kept_value_at_once`,
`tests/options/options_test.gd::test_each_first_need_of_the_kept_values_reads_them`,
`tests/options/options_test.gd::test_a_value_stored_or_taken_away_before_the_file_is_read_is_the_one_kept`,
`tests/core/wildgrass_test.gd::test_an_option_added_before_the_engine_is_ready_keeps_the_player_s_value`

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

Each 0 to 100 by one: `volume` the `Master` bus; `music_volume`,
`effects_volume`, `cries_volume` the `Music`, `Effects` and `Cries`
buses (SND-004).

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

### MNU-093 The menu style picks the pause menu among the config's, the first at first

The `options` config's `menu_styles` lists the menus a player picks from,
each `{"name", "scene"}`; with two or more, the option `menu_style` is
added, after the battle style in the default order, its values their
scenes, shown by their names. The menu picked is the one the screens open
as `menu` from then on (MNU-062). A style without a scene is skipped,
said; with fewer than two, no option, the menu the project's.

- **Given** a modern menu, a style without a scene and a classic one,
  **when** the option is added, **then** it holds the modern and the classic, the modern at first
  and opened as the menu; the style without a scene is said; Classic picked,
  the classic opens.
- **Given** one style or none, **when** the options are added, **then**
  there is no option and the menu
  is the engine's.

Tests: `tests/options/options_test.gd::test_the_menu_style_lists_the_config_s_menus_and_opens_the_one_picked`,
`tests/options/options_test.gd::test_one_menu_style_or_none_adds_no_option`

### MNU-080 Autosave, added when the game autosaves, off at first, listed last

- **Given** the `save` config's `autosave` on, **when** the engine starts,
  **then** the option `autosave` (On / Off) is there, off, last in the
  default order; the setting off, there is none. A game's `order` without
  it hides it, warned: "the game autosaves, but the options' order hides
  the option".

Tests: `tests/save/autosave_test.gd::test_the_option_is_added_only_when_the_game_autosaves_last_off_at_first`,
`tests/save/autosave_test.gd::test_an_order_that_hides_the_option_is_warned`,
`tests/core/wildgrass_test.gd::test_a_game_that_autosaves_gets_the_option_and_its_waits_end_with_frames`

See [Save](save.md#autosave).

### MNU-025 A value shows its text, else its format, else itself

- **Given** the volume at 35 with the format `"%d%%"`, **when** its text is
  asked, **then** "35%"; an option with neither, its value.

Tests: `tests/options/options_test.gd::test_a_value_shows_its_text_else_its_format_else_itself`

### MNU-026 In a Studio project, the options follow Studio's order, three volumes for its one, the menu's style, the language and the controls last, and its three speeds

Its screen scale is not shown; a language its order names stays where it
is named. Its speeds are 1, 2, 3 at 60 letters a second, the third at
first. The map importer writes them into the
`options` and `dialogue` configs, their other fields kept.

- **Given** Studio's order message speed, volume, battle style, screen
  scale, **when** the project is read, **then** message speed, the three
  volumes, battle style, menu style, language, controls; the speeds 1, 2,
  3, the third first; 60 letters a second.

Tests: `tests/studio/layer_test.gd::test_studio_s_configs_become_the_engine_s`,
`tests/studio/options_order_test.gd::test_studio_s_order_keeps_a_language_it_names_once_and_none_given_leaves_the_engine_s`,
`tests/studio/maps_configs_test.gd::test_studio_s_options_and_message_speeds_go_into_the_options_and_dialogue_configs`

Why: the reference has one volume and a screen scale row; the engine keeps
the three volumes apart, and its window is resized by hand. Chosen by
Ludovic, 2026-12-07.

### MNU-095 In a Studio project, the menu's style follows the message frame, else comes before the language

Studio's order has no menu style row; the import adds it unless the order
names it. It shows only when the game offers two styles (MNU-093).

- **Given** Studio's order message speed, message frame, battle style,
  **when** the project is read, **then** message speed, message frame,
  menu style, battle style, language, controls.
- **Given** Studio's order battle style alone, **when** it is read,
  **then** battle style, menu style, language, controls.
- **Given** Studio's order message frame, battle style, **when** it is
  read, **then** message frame, menu style, battle style, language,
  controls.
- **Given** an order already naming the menu style, **when** it is read,
  **then** it stays where it is named, once.

Tests: `tests/studio/options_order_test.gd::test_studio_s_order_gets_the_menu_style_after_the_message_frame_else_before_the_language`,
`tests/studio/maps_configs_test.gd::test_studio_s_options_and_message_speeds_go_into_the_options_and_dialogue_configs`

Why: the import rewrites the options' order from Studio's, which has no
such row; the option was lost at the first import though the game offers
both styles. Placed after the message frame, the other look of the
screens, as the game's own order placed it.

### MNU-092 An entry opens its screen: the controls, last of the default order

An option may open a screen in place of values (`opens`): it shows with
no value, left and right do nothing, confirm opens the screen over the
options. What the options file keeps beside the options (`stored()`,
`store()`) is written with them.

- **Given** the controls entry, **when** the options open, **then** its
  row is "Controls" with no value; right changes nothing, quietly; confirm
  opens the controls screen, and closed, the options are back on top.
- **Given** a value stored beside the options, **when** written and read
  again, **then** it is there; stored as nothing, it is gone.

Tests: `tests/options/options_screen_test.gd::test_an_entry_opens_its_screen_and_shows_no_value`,
`tests/options/options_screen_test.gd::test_what_is_stored_beside_the_options_is_written_and_read_again`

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

### MNU-097 The pointer moves the options' cursor, a click confirms there as the key

The pointer moving over a row puts the cursor there, its description
shown, with the `cursor` sound. A left click puts the cursor there, then
does what confirm does: the frame's sample or the screen an entry opens,
with the `confirm` sound; on any other option, nothing more, silently. The
wheel moves the cursor and the right button leaves, as their keys. A value
changes with left and right only (feature 45).

- **Given** the options, **when** the language's row is clicked, **then**
  the cursor is on it and nothing else happens.
- **Given** the options, **when** the frame's row is clicked, **then** its
  sample is said.

Tests: `tests/options/options_screen_test.gd::test_the_pointer_moves_the_cursor_a_click_confirms_as_the_key`

### MNU-031 In a Studio project, the options screen is Studio's, its list scrolling past four options

See SSC-059, SSC-061, SSC-062 and SSC-063.

### MNU-032 In a Studio project, the options arrow steps right and back every half second, in time

See SSC-060.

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

### MNU-104 The game quitting while the title starts ends that start, nothing opened after

- **Given** two splashes, **when** the game quits over the first, **then**
  neither the second nor the title opens; over the last splash or the
  language choice, no introduction map plays and no title shows; no node
  is left over.

Tests: `tests/title/title_test.gd::test_quitting_over_a_splash_opens_neither_the_next_one_nor_the_title`,
`tests/title/title_test.gd::test_quitting_over_the_last_splash_plays_no_introduction_and_shows_no_title`,
`tests/title/title_test.gd::test_quitting_as_the_language_is_asked_plays_no_introduction_and_shows_no_title`

Why: a screen leaving the tree closes (FND-032), so the start went on in a
tree torn down: errors in the log, and every service kept past the end.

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

### MNU-099 The pointer over a language puts the cursor on it, a click picks it

Moving onto another language puts the cursor there with the cursor's
sound; a click picks the language under it, as confirm. The wheel is up
and down; the right button is cancel, which does nothing.

- **Given** French under the cursor, **when** the pointer moves over
  Spanish, **then** the cursor is there; English clicked, English is
  picked and the screen closes.

Tests: `tests/title/splash_and_language_test.gd::test_the_pointer_puts_the_cursor_on_a_language_and_a_click_picks_it`

### MNU-100 The introduction map plays after the splashes and the language, until one of its events goes back to the title

The `title` config's `intro_map`, none by default. Black covers, every
part of the game is reset (no slot), the traveller arrives on its cell
(0, 0) facing down, and black lifts; the map's events play as in a game.
One of them going back to the title (`Wildgrass.title.back()`, an event's
"return to the title") ends it: the map is dropped, the game reset, and the
title shows. It plays at each `start()`, a restart's included. A map that
is not there, or no traveller, is logged and the title follows at once.

- **Given** a splash and an introduction map, **when** the title starts,
  **then** the splash, then the map behind the fade, the player on (0, 0),
  no slot, no screen open; **when** one of its events goes back to the
  title, **then** the map is gone and the title shows, once.
- **Given** an introduction map that is not there, cannot be reached, or
  no traveller, **when** the title starts, **then** each is logged and the
  title shows.

Why: a game made with Studio has its introduction as a map (Studio's
`introMovieMapId`): its pictures, sounds and moves are events' commands
the engine plays already, so the title needs only to play the map and to
know when it ends, as the reference does.

Tests: `tests/title/title_test.gd::test_the_intro_map_plays_after_the_splashes_until_one_of_its_events_goes_back_to_the_title`,
`tests/title/title_test.gd::test_an_intro_map_that_cannot_be_played_is_logged_and_the_title_follows`

### MNU-101 After `restart_seconds` above every other screen, the title starts over from its first splash

The `title` config's `restart_seconds`, 0 (never) by default: the time
counts while the title shows above every other screen and no choice runs,
so its music has played that long. Then the title closes, its music stops
and `start()` runs again: the splashes, the language, the introduction
map, the title. `Wildgrass.title.restart()` does the same at once; it does
nothing while the title starts.

- **Given** `restart_seconds` 2, **when** the title shows 1.5 s, 1 s under
  another screen, then 0.4 s, **then** it stays; **when** 0.2 s more go,
  **then** it closes, its music stops, and a new title opens with its
  music.
- **Given** no `restart_seconds`, **when** an hour goes, **then** the title
  stays.

Tests: `tests/title/title_screen_test.gd::test_once_its_music_has_played_restart_seconds_above_every_screen_the_title_starts_over`,
`tests/title/title_screen_test.gd::test_without_restart_seconds_the_title_stays`,
`tests/title/title_test.gd::test_restart_closes_the_title_stops_its_music_and_starts_again_from_the_splashes`,
`tests/title/title_test.gd::test_the_config_has_its_defaults_and_refuses_negative_times`

### MNU-102 A game begun while the title starts ends that start, the title never shown

A script may begin a game (`new_game()`, `continue_game()`) while
`start()` runs: the splash or the language choice open closes, no other
splash follows, the introduction map is left or never played, and the
title does not show. `back()` later shows it, once. A game asked for while
the data is still read counts from then: the start waits to know whether it
began.

- **Given** two splashes and an introduction map, **when** a new game
  begins over the first splash, **then** the game is on its start map, no
  screen is open, and the title was not shown.
- **Given** an introduction map playing, **when** a new game begins,
  **then** the game is on its start map and no title shows; **when** it
  goes back to the title, **then** the title shows once.
- **Given** the language asked, **when** a new game begins, **then** no
  introduction plays.
- **Given** the data still read, **when** a new game is asked for, **then**
  once all is read the game is on its start map, with neither introduction
  nor title; **when** that game could not begin, **then** the introduction
  plays, then the title shows.

Tests: `tests/title/title_test.gd::test_a_game_begun_while_the_title_starts_ends_that_start_the_title_never_shown`,
`tests/title/title_test.gd::test_a_game_begun_during_the_introduction_leaves_it_the_title_never_shown`,
`tests/title/title_test.gd::test_a_game_begun_while_the_language_is_asked_plays_no_introduction`,
`tests/title/title_test.gd::test_a_game_asked_for_while_the_data_is_read_plays_no_introduction`,
`tests/title/title_test.gd::test_a_game_asked_for_with_no_introduction_shows_no_title_over_it`,
`tests/title/title_test.gd::test_a_game_that_could_not_begin_while_the_data_is_read_leaves_the_introduction`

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

See SND-031.

### MNU-039 Past the prompt come the choices Play, Options, Credits if any, and Quit; cancel goes back to the prompt

Credits shows once the `credits` config has something to show (MNU-103).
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

### MNU-094 The pointer over a choice chooses it, a click runs it; the wheel and right button are keys

Not before the choices show and take keys, nor while one runs. The right
button is cancel, back to the prompt; the wheel moves up and down.

- **Given** the choices shown, **when** the pointer moves over Quit,
  **then** Quit is chosen with the `cursor` sound; a still pointer, Quit
  again or a place past the last chooses none; the wheel up
  chooses Options; a click on the first choice runs it; the right button
  goes back to the prompt.

Tests: `tests/title/title_screen_test.gd::test_the_pointer_chooses_a_choice_a_click_runs_it_the_right_button_comes_back`

### MNU-043 Options opens its screen over the title, then back; Quit quits

`quit_game` may be replaced to say goodbye first. On the web and on a
phone, where a game is not quit, there is no Quit.

- **Given** the title, **when** Options is chosen and its screen closed,
  **then** the title is back, still open.
- **Given** a game on the web, **when** the title's choices are made,
  **then** Play and Options only.

Tests: `tests/title/title_test.gd::test_options_opens_its_screen_over_the_title_and_quit_quits`,
`tests/title/title_test.gd::test_quit_is_not_a_choice_on_the_web_or_a_phone`

### MNU-044 In a Studio project, the title is set from Studio's title config, the project's own winning field by field

See STU-010.

### MNU-045 In a Studio project, the title's and the choice of a game's words are Studio's

See STU-019.

## The credits

### MNU-086 The credits show the config's splash, its chief, its leaders two by two, then its text; an empty part is left out

As the reference's credits scene, from the `credits` config: a quarter
second, then the splash zooms in from three times its size as it fades in
(0.25 s), stays 1.5 s and leaves the same way; the chief's title over its
name in the middle, then the leaders two by two (the first above the
middle, the second below it, `leader_spacing` away), each shown 2 s
between waits of 0.1 s and 0.15 s; with no leaders, a wait of 0.1 s; then
the text. Titles take the first title's look, names the text's. With no
splash, chief, leaders or text, that part is left out; with nothing to
show, the credits close at once, the music left as it is, so that a game
without credits never holds a script. A splash that cannot be read is
reported and left out.
Each text may be a key of the game's translations. A line height below 1
or a speed not above 0 is reported, 16 and 30 used.

- **Given** a splash of 40 × 20, **when** the credits open, **then** it is
  centred, hidden until 0.25 s, at zoom 2 and half shown at 0.375 s, whole
  from 0.5 s to 2.0 s, gone at 2.25 s.
- **Given** a chief and three leaders, **when** they show, **then** three
  groups in turn: the chief, the first two leaders, the third.

Tests: `tests/title/credits_screen_test.gd::test_the_splash_zooms_in_and_fades_in_stays_then_leaves_after_a_quarter_second`,
`tests/title/credits_screen_test.gd::test_the_chief_then_the_leaders_two_by_two_show_two_seconds_each_in_the_middle`,
`tests/title/credits_screen_test.gd::test_with_nothing_to_show_it_closes_at_once_the_music_left_as_it_is`,
`tests/title/credits_screen_test.gd::test_each_text_may_be_a_key_of_the_game_s_translations`,
`tests/title/credits_screen_test.gd::test_a_line_height_or_a_speed_not_above_zero_is_reported_and_the_default_used`

### MNU-087 A line's hashes make its title, two bars its two columns

A line opening with `#`, `##` or `###` (more count as three) and a space is
a title of that kind; a hash word with nothing after it ends a title, unless
it ends the text. A line with ` || ` shows its first part ending 10 pixels
left of the middle and its last starting 10 pixels right of it. An empty
line keeps its height; a last line break adds no line.

- **Given** `#a# b`, **when** read, **then** a second title `b`; `One ||
  Two || Three` gives `One` and `Three`.

Tests: `tests/title/credits_screen_test.gd::test_a_line_s_hashes_make_its_title_and_two_bars_its_two_columns`

### MNU-088 The text scrolls up in whole pixels until its last line has left the top, then the credits close

Each line is `line_height` pixels below the one before, the first just
below the screen; the text moves up `speed` pixels a second, by whole
pixels, over every line's height and the screen's.

- **Given** three lines of 10 pixels at 20 pixels a second, **when** 0.06 s
  of scrolling went by, **then** the text is a pixel up; once the last line
  has left, the credits close.

Tests: `tests/title/credits_screen_test.gd::test_the_text_scrolls_up_whole_pixels_until_its_last_line_has_left_then_it_closes`

### MNU-089 Confirm or a click closes the credits before the text scrolls, not after

As the reference's, whose keys are no longer read once the text scrolls.
Every key is taken meanwhile.

- **Given** the chief shown, **when** confirm is pressed, **then** the
  credits close; **given** the text scrolling, **when** confirm or a click
  comes, **then** nothing.

Tests: `tests/title/credits_screen_test.gd::test_confirm_or_a_click_closes_it_before_the_text_scrolls_not_after`

### MNU-103 The title's Credits rolls them, left at any time, then the title's music plays from its start

The choice shows only while the `credits` config has a text, a splash, a
chief or a leader. It opens the credits with `can_leave`: confirm, cancel
or a click closes them, the text scrolling too. Back at the title, its
music starts again, and the time before the title starts over with it.

- **Given** no credits, **then** no such choice; a text, a splash, a chief
  or a leader, **then** it shows, before Quit.
- **Given** the credits opened with `can_leave`, the text scrolling,
  **when** confirm, cancel or a click comes, **then** they close; without
  it, cancel does nothing.
- **Given** a title that starts over after 10 s, shown for 8 s, **when**
  the credits are rolled and left, **then** its music plays again and it
  starts over 10 s later.

Tests: `tests/title/title_test.gd::test_the_credits_are_a_choice_once_the_config_has_some`,
`tests/title/credits_screen_test.gd::test_opened_to_be_left_confirm_cancel_or_a_click_closes_it_at_any_time`,
`tests/title/title_screen_test.gd::test_the_credits_left_the_title_s_music_and_its_time_start_again`

Why: the reference's title has the choice, but its credits cannot be left
once the text scrolls; from the title, a player would wait minutes.

### MNU-090 A quarter second in, the music playing stops and the config's plays

- **Given** a town's music and the config's `credits_theme`, **when** 0.25 s
  went by, **then** `credits_theme` plays; with none, the music stops.

Tests: `tests/title/credits_screen_test.gd::test_the_music_stops_after_a_quarter_second_and_the_config_s_plays`

### MNU-091 In a Studio project, the credits are Studio's

See STU-161.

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

See SMP-020.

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

### MNU-081 A state a script holds shows over the walk's, the swamp's and the ride's until it lets it go

`Wildgrass.player_look.hold(state)` shows the look's sheet of `state`
until `release()`, as the reference's player states a script enters and
leaves (climbing a rocky wall). Holding it changes the state: a sheet an
event gave before goes; one given while it is held shows until the state
changes again. Let go, the walk's, the swamp's or the ride's again; with
nothing held, `release()` changes nothing.

- **Given** a look with `climb_up` and `bike`, **when** a script holds
  `climb_up`, then the player gets on the bike, **then** `climb_up` shows;
  let go, `bike`.
- **Given** a sheet an event gave, **when** a state is held, **then** the
  held state's sheet; a sheet given then shows until it is let go, then
  the walk's.
- **Given** a sheet an event gave and nothing held, **when** a script lets
  go, **then** the sheet stays.

Tests: `tests/walking/held_look_test.gd::test_a_held_state_shows_over_the_walk_and_the_ride_until_released`,
`tests/walking/held_look_test.gd::test_a_sheet_set_before_goes_one_set_while_held_shows_until_released`,
`tests/walking/held_look_test.gd::test_a_release_with_nothing_held_changes_nothing`

### MNU-082 Held with a pace, the player steps at it, over its ride's

`hold(state, pace)`: the player's steps go at `pace` cells a second (the
`step_pace` filter, after the ride's), another character's as they were;
let go, or held with no pace, at its own or its ride's.

- **Given** the player on the bike, **when** a state is held at 7,
  **then** its steps go at 7, another walker's at its own; let go, at the
  bike's.

Tests: `tests/walking/held_look_test.gd::test_held_with_a_pace_the_player_steps_at_it_over_its_ride_s`

### MNU-083 A held state is not saved; a new game or a load lets it go

The script that holds it lets it go as it runs, and cannot be saved
half-way.

- **Given** a state held at 15, **when** the look is saved and read back,
  or a new game starts, **then** nothing is held, at the player's own
  pace.

Tests: `tests/walking/held_look_test.gd::test_a_new_game_or_a_load_lets_the_held_state_go_never_saved`

### MNU-084 A held state's drawings play in turn, the last kept while the player stands

`play(columns, ticks, hold_last)` shows those drawings of the held state's
sheet on the row the player faces, `ticks` of 60 a second each, the first
at once; with `hold_last`, the last stays shown while the player stands,
until it moves or another animation starts or stops. Nothing held, or no
sheet of the look's own for it, nothing plays.

- **Given** `fish` held, **when** its drawings 0 to 3 play 6 ticks each,
  holding the last, **then** 0, 1, 2, 3 at ticks 0, 6, 12, 18, and 3
  still at 30; not held, the walk's first drawing once it ends.

Tests: `tests/walking/held_look_test.gd::test_played_its_drawings_show_in_turn_the_last_held_while_it_stands`,
`tests/walking/held_look_test.gd::test_played_without_a_sheet_of_its_own_nothing_plays`

### MNU-085 A release after the sheet waits for its drawings; a new hold calls it off

`release(true, then)` lets the held state go once the sheet animation
under way on the player ends, at once if none runs, then calls `then`. A
`hold()` while it waits, a new game or a load calls it off: `then` is
never called.

- **Given** `fish` held, its drawings 3 to 0 playing 6 ticks each and the
  last again, **when** it is released after the sheet, **then** still
  `fish` at tick 23, the walk and `then` called at tick 24.
- **Given** that release waiting, **when** `climb_up` is held at tick 6,
  **then** `climb_up` stays after the drawings end; `then` is never
  called.

Tests: `tests/walking/held_look_test.gd::test_a_release_after_the_sheet_waits_for_its_drawings_then_calls_back`,
`tests/walking/held_look_test.gd::test_a_release_after_the_sheet_with_none_running_lets_go_at_once`,
`tests/walking/held_look_test.gd::test_a_hold_while_a_release_waits_calls_it_off`,
`tests/walking/held_look_test.gd::test_a_new_game_or_a_load_calls_a_waiting_release_off`

### MNU-054 An event gives or takes money, by a number or a variable, never below nothing

- **Given** an empty bag, **when** 10 is taken, 3000 given, 500 taken,
  then a variable's 250 given, **then** 2750.

Tests: `tests/events/introduction_test.gd::test_money_given_taken_and_by_a_variable`

### MNU-055 The battles' music an event sets is kept, and saved

- **Given** an event setting `Wild Battle` at 90% volume, **when** the
  game is saved and read back, **then** the same music, volume and pitch.

- **Given** an event setting the music once won (`won`), **when** the game
  is saved and read back, **then** it is kept apart; with no music, the
  sounds' own again.
- **Given** it set, **when** a wild battle is won, **then** it plays, not
  `wild_victory`.

Tests: `tests/events/introduction_test.gd::test_the_battles_music_is_kept_and_saved`,
`tests/events/introduction_test.gd::test_the_won_battles_music_is_kept_and_saved_apart`,
`tests/battle/battle_start_end_test.gd::test_the_music_an_event_chose_once_won_plays_instead`

### MNU-056 In a Studio project, its introduction's commands and scripts are the engine's

Studio's commands 125 (money), 132 (the battles' music), 322 and 303 on
the first actor (its sheet, its name); on another actor, 322 gives its
sheet to the one in the followers' line (STU-410), 303 asks its name
(STU-419). The
sheets they show are copied with the maps'. Its scripts set the player's
gender, name and look.

- **Given** Studio's command 322 on the first actor with `hero`, **when**
  it is read, **then** the player is given the sheet `hero`; on the
  second actor, that actor is.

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

### MNU-150 An event names someone else, kept in a story value

`WgEventNameInput` with a `value`: the screen starts with that story
value, `first` while it is unset, `sheet` beside it, with the engine's own
phrase; the name confirmed is the value's, the player's unchanged.

- **Given** the value `rival` unset and `first` Blue, **when** the list
  runs and "s" is typed, **then** `rival` is Blues, the player still
  Ethan, the list gone on; asked again, it starts with Blues.

Tests: `tests/naming/naming_screen_test.gd::test_a_list_names_someone_else_in_a_story_value`

### MNU-058 Letters typed add themselves up to its most; Backspace erases; Enter confirms

A paste (Ctrl+V, or Cmd+V on a Mac) adds its letters and confirms
nothing. Nothing typed, Enter confirms the name it started with; a name
longer than its most starts cut. There is no cancel. A joypad button the
game gives its confirm action accepts the name shown; no other joypad
button does anything.

- **Given** Ethan, at most 7, **when** "Max" is typed, **then** "EthanMa".
- **Given** Lyra all erased, **when** Enter is pressed, **then** Lyra.
- **Given** a name typed, **when** Escape, the cancel action or a joypad
  button is pressed, **then** the screen stays, the name unchanged.
- **Given** the joypad's A given to `ui_accept`, **when** it is pressed,
  **then** the name shown is accepted.

Why: the reference reads the keyboard only. Chosen by Ludovic,
2026-12-11: a joypad player, who cannot type, must not be stuck on the
screen; a letter grid can come later. Cmd+V is better than the
reference, which pastes with Ctrl+V only, a Mac's habit lost.

Tests: `tests/naming/naming_screen_test.gd::test_letters_are_added_up_to_its_most_erased_then_confirmed`,
`tests/naming/naming_screen_test.gd::test_a_paste_adds_its_letters_and_confirms_nothing`,
`tests/naming/naming_screen_test.gd::test_nothing_typed_keeps_the_name_it_started_with`,
`tests/naming/naming_screen_test.gd::test_there_is_no_cancel_escape_and_the_cancel_action_change_nothing`,
`tests/naming/naming_screen_test.gd::test_a_joypad_s_confirm_accepts_the_name_shown`

### MNU-059 A Pokémon named shows its icon, moving as on the party screen

Still while asleep; an icon given alone stays still.

- **Given** Pichu at full HP, **when** 0.18 seconds go, **then** its
  icon's second drawing shows.

Tests: `tests/naming/naming_screen_test.gd::test_a_pokemon_s_icon_its_first_drawing_in_the_character_s_place`,
`tests/naming/naming_screen_test.gd::test_a_pokemon_s_icon_moves_as_on_the_party_screen_still_asleep`

### MNU-152 In the engine's look, no letter goes out of its slot

Slots 16 wide. More than 16 letters narrow them to fit the window, never
under 8, where wide letters may touch. A game's own scene keeps its
`slot_width`; Studio's look keeps the reference's 8, for its font.

- **Given** at most 15 letters, **when** M and W are typed in turn to the
  end, **then** each is in its slot, and the last one in the window.
- **Given** at most 24, **then** the 24 slots are in the window.

Tests: `tests/naming/naming_screen_test.gd::test_no_letter_goes_out_of_its_slot_fifteen_wide_ones_on_the_screen`,
`tests/naming/naming_screen_test.gd::test_a_name_of_many_letters_narrows_the_slots_to_fit`

### MNU-060 An event's name input asks the player's name, and waits

The player's sheet, "What is your name?"; the name confirmed is the
player's.

- **Given** an event asking a name of at most 5 letters, **when** the
  player confirms "Ethay", **then** it is the trainer's name, and the
  event goes on.

Tests: `tests/naming/naming_screen_test.gd::test_a_list_names_the_player_and_waits`

### MNU-061 In a Studio project, the naming screen's words are Studio's

See STU-019.

## The trainer card

### MNU-073 The trainer card's entry comes before the Options, while the `trainer` config's `card_condition` holds

Its text, `wg.menu.trainer_card`, is the trainer's name by default
(`{player}`). Empty, the condition always holds. Chosen, it opens the
screen `trainer_card`, then comes back to the menu.

- **Given** `card_condition` `card_given`, **when** the menu's entries
  are shown, **then** no card; the flag set, the card, after the Bag and
  before the Options.

Tests: `tests/core/wildgrass_test.gd::test_the_trainer_card_entry_shows_while_the_trainer_config_s_condition_holds`,
`tests/core/wildgrass_test.gd::test_the_autoload_provides_every_service`

### MNU-074 The card writes the trainer's name, id, money, badges, play time and start date as it opens

The id with its five digits, the play time the clock's (`h:mm`), the
start date in the computer's time zone (PKM-091); a game saved before the
date was kept writes none. `card()` gives what it shows, for a look of a
game's own.

- **Given** Remi, id 123456789, 950 of money, one badge, 3725 seconds
  played, **when** the card opens, **then** "Remi", "ID No. 56789",
  "Money: 950", "Badges: 1", "Time: 1:02" and "Started on" the day.
- **Given** an older save, **when** the card opens, **then** no date.

Tests: `tests/party/trainer_card_screen_test.gd::test_the_card_writes_the_name_the_id_the_money_the_badges_the_time_and_the_start`,
`tests/party/trainer_card_screen_test.gd::test_a_short_id_keeps_its_five_digits`,
`tests/party/trainer_card_screen_test.gd::test_card_gives_what_the_card_shows`,
`tests/party/trainer_card_screen_test.gd::test_a_game_saved_before_the_start_was_kept_writes_no_date`

### MNU-075 Each badge the config lists has a slot, a won one showing its picture

The pictures are the screen's `badge_pictures`, by id.

- **Given** the badges `boulder`, `cascade` and `thunder`, cascade and
  thunder won, only boulder's and cascade's pictures given, **when** the
  card opens, **then** three slots in that order, only cascade's picture
  shown.

Tests: `tests/party/trainer_card_screen_test.gd::test_each_badge_of_the_config_has_a_slot_a_won_one_showing_its_picture`

### MNU-076 The player's picture is the look's `card`, the boy's or the girl's; none without it

Not the walking sheet: a look without `card` shows no picture.

- **Given** a look with a boy's and a girl's `card`, **when** the card
  opens for each, **then** their own; the girl's taken away, none.

Tests: `tests/party/trainer_card_screen_test.gd::test_the_player_s_picture_is_the_look_s_card_a_boy_s_or_a_girl_s`

Why: one tool for how the player looks; the save card draws its `walk`
sheet, the trainer card its `card` picture. Chosen by Ludovic,
10/12/2026.

### MNU-077 Cancel closes the card

- **Given** the card open, **when** cancel is pressed, **then** it closes.

Tests: `tests/party/trainer_card_screen_test.gd::test_cancel_closes_it`

### MNU-098 The right button closes the card

As cancel (feature 45).

- **Given** the card open, **when** the right button is pressed, **then**
  it closes.

Tests: `tests/party/trainer_card_screen_test.gd::test_the_right_button_closes_the_card`

## Screens

### MNU-062 A screen opens the scene set during play, else the project setting's, else the engine's

See FND-023.

### MNU-063 A screen opens on top with the arguments given; one that cannot open answers null, logged

See FND-024.

### MNU-064 Screens stack: only the top one takes the keys, the mouse and the focus

See FND-030.

### MNU-065 A screen closes once, announced, even freed without being closed

See FND-032.

### MNU-066 Every screen's scene is read as the game starts, and kept

See FND-026 and FND-027.

### MNU-067 A screen kept on close hides, and opens again on top

See FND-033 and FND-025.

## Fades between screens

### MNU-068 A screen with a crossfade shows over a still of the picture before it, a tick at a time

Its `crossfade`, in whole ticks of 1/60 s, even with no picture to read.
Started once its frame has moved, its first step comes at once, as the
reference's first frame after its freeze. Studio's screens' own lengths:
[Studio screens](studio-screens.md).

- **Given** a bag of 4 ticks, **when** it opens, **then** it is announced
  at once, and the picture before it fades 0.75, 0.5, 0.25, 0 over the
  next four ticks.

Tests: `tests/core/screen_crossfades_test.gd::test_a_screen_shows_over_the_picture_before_it_a_tick_at_a_time`,
`tests/core/screen_crossfades_test.gd::test_a_crossfade_lasts_its_whole_ticks_a_frame_a_hair_short_still_one`,
`tests/core/screen_crossfades_test.gd::test_a_crossfade_started_once_its_frame_has_moved_takes_its_first_step_at_once`,
`tests/core/screen_crossfades_test.gd::test_with_no_picture_to_read_a_crossfade_still_takes_its_time`

Why: the reference freezes the screen and mixes it into the new one; the
engine does the same, rather than fading the screen's own opacity, which
would show its background through its texts.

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
