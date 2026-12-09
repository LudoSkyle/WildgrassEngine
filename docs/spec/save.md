# Save

This page states what the engine does for saved games today, and why where
it differs from the reference. How to use them: the wiki's
[Save the game](../wiki/Save-the-game.md). How they are built:
[the design](../design/09-save.md).

## Slots and files

### SAV-001 With no maximum, the slots go one past the last used

The `save` config's `slots` 0, its default.

- **Given** games written in slots 1 and 3, **when** the slots are asked
  for, **then** 1, 2, 3 and 4, and the first empty one is 2.

Tests: `tests/save/save_test.gd::test_with_no_maximum_slots_go_on_after_the_last_used`

### SAV-002 A maximum bounds the slots; writing past it is refused

With `slots` 1, a single game, its file has no number: `saves/game.json`.

- **Given** `slots` 2 and both full, **when** slot 3 is written, **then**
  it is refused, logged, and no slot 3 exists.

Tests: `tests/save/save_test.gd::test_a_maximum_bounds_the_slots_and_a_single_game_has_one_file`

### SAV-003 Writing goes to the game's slot, else to the first empty one

A new game takes the slot asked for, else the first empty one, and writes
nothing there until saved.

- **Given** slot 1 written, **when** a new game starts with no slot and is
  saved, **then** it is in slot 2, which held nothing before the save.

Tests: `tests/save/save_test.gd::test_writing_takes_the_game_s_slot_else_the_first_empty_one`

### SAV-004 Erasing a slot empties it; the game played keeps its slot

- **Given** a game written in slot 1, **when** slot 1 is erased, **then**
  it holds no game, erasing it again answers false, and the game played
  is still slot 1.

Tests: `tests/save/save_test.gd::test_erasing_empties_a_slot_and_the_game_played_keeps_its_own`

### SAV-005 A game launched for testing writes its saves apart

- **Given** a game launched for testing, **when** slot 2's file is
  asked for, **then** it lies in `test_saves/`, not in the player's
  `saves/`.

Tests: `tests/save/save_test.gd::test_a_game_launched_for_testing_writes_apart_from_the_player_s`

### SAV-006 A wrong save config is logged and corrected

- **Given** `slots` -1 and a `file` with no name, **when** the config is
  read, **then** 0 and `saves/game`, each logged.

Tests: `tests/save/save_test.gd::test_a_bad_config_is_logged_and_corrected`

## Writing, loading, a new game

### SAV-007 A game written comes back whole

The file holds the engine's `format`, a summary and one entry per part.

- **Given** a flag, a value, potions, money and two minutes played,
  **when** the game is saved, a new one started, then the first loaded,
  **then** all come back and the game played is slot 1 again.

Tests: `tests/save/save_test.gd::test_a_game_written_comes_back_whole`

### SAV-008 A new game resets every part, then tells the game

- **Given** a game played, **when** a new game starts in slot 3, **then**
  every part is empty and the `new_game` hook hears 3.

Tests: `tests/save/save_test.gd::test_a_new_game_resets_every_part_then_tells_the_game`

### SAV-009 A reset empties every part and forgets the game played

- **Given** a game loaded, **when** the save is reset, **then** every part
  is empty, the slot is 0, and no signal is sent.

Tests: `tests/save/save_test.gd::test_reset_empties_every_part_and_forgets_the_game_telling_no_one`

### SAV-010 A part no one added is kept as read; one a file lacks is reset

A plugin removed then put back loses nothing; a new game or a reset drops
what no one added.

- **Given** a file with a `medals` part no one added, **when** it is
  loaded and saved again, **then** `medals` is written back as it was;
  saved after a new game, it is gone.
- **Given** the same file without a `bag` part, **when** it is loaded,
  **then** the bag is empty.

Tests: `tests/save/save_test.gd::test_a_part_no_one_added_is_kept_and_one_the_file_lacks_is_reset`,
`tests/save/save_test.gd::test_reset_empties_every_part_and_forgets_the_game_telling_no_one`

### SAV-011 A part's restore is awaited before the game is told it is loaded

The engine's parts, in the order added: `story`, `quests`, `bag`, `berries`,
`trainer`, `pokemon`, `party`, `boxes`, `clock`, `daytime`, `pokedex`,
`encounters`, `followers`, `map`, `screen`, `look`, `audio`, `lists`,
`messages`. A name added twice is refused, logged.

- **Given** a game's part whose restore waits on a signal, **when** the
  game is loaded, **then** the load and the `game_loaded` hook wait for
  it.

Tests: `tests/save/save_test.gd::test_parts_are_restored_in_order_a_coroutine_awaited_before_the_game_is_told`

### SAV-012 A part's check may refuse a load before anything is restored

- **Given** a part whose check refuses the file, **when** the game is
  loaded, **then** the load answers false and the game played is as it
  was.

Tests: `tests/save/save_test.gd::test_a_check_may_refuse_a_load_before_anything_is_restored`

### SAV-013 A game of an older version is upgraded by the game before it is restored

- **Given** a `save_upgrade` hook renaming a flag of version 0.9, **when**
  a game of 0.9 is loaded, **then** the renamed flag is set.

Tests: `tests/save/save_test.gd::test_an_older_game_is_upgraded_and_a_newer_or_broken_one_refused`

### SAV-014 A newer, broken or missing file is refused, logged, restoring nothing

A broken file's summary says it is damaged.

- **Given** a file of a newer `format`, one that is no JSON, and an empty
  slot, **when** each is loaded, **then** each answers false, each is
  logged, and the game played stays.

Tests: `tests/save/save_test.gd::test_an_older_game_is_upgraded_and_a_newer_or_broken_one_refused`

### SAV-015 What JSON cannot hold refuses the write, logged where it stands

Numbers, texts, booleans, arrays and dictionaries with text keys; in a
part or in the summary.

- **Given** a part holding a `Vector2i` deep in a list, **when** the game
  is saved, **then** it answers false, "part 'bad' cannot be written:
  .cells[0].x is a Vector2i" is logged, and the old file is unchanged.

Tests: `tests/save/save_test.gd::test_what_json_cannot_hold_refuses_the_write_and_leaves_the_old_file`

### SAV-016 A file that cannot be replaced answers false, logged

- **Given** the slot's file blocked by a folder, **when** the game is
  saved, **then** it answers false, leaves no `.tmp` behind, and no slot
  is taken.

Tests: `tests/save/save_test.gd::test_a_file_that_cannot_be_replaced_stays_as_it_was`

Why: the reference counts a failed write as saved; a script asking whether
the game was saved is told yes.

### SAV-017 A game written plays the save sound

- **Given** the `save` sound, **when** a game is written, **then** it
  plays.

Tests: `tests/audio/roles_test.gd::test_a_door_and_a_save_sound`

## The summary

### SAV-018 A slot's summary is what its card shows, with what the game adds

The play time, the map and its zone, the Pokémon seen, the player's name
and whether the girl is played, the party, the walking sheet and the
badges; the `save_summary` hook adds the game's own. A free slot's is
empty.

- **Given** a game adding its player's name, **when** a minute played is
  saved, **then** the summary holds 60 seconds and that name.

Tests: `tests/save/save_test.gd::test_a_summary_shows_the_play_time_and_what_the_game_adds`

### SAV-019 The summary names the player, the zone, the badges and the sheet shown

The badges are the `battle` config's `badges_variable`, never below 0;
the sheet is the one the player shows, a graphic set by a list included.

- **Given** Lyra played, 3 badges, in the harbour zone, **when** the
  summary is made, **then** "Lyra", the girl, 3 and the zone's name's
  label.

Tests: `tests/save/save_test.gd::test_a_summary_names_the_player_the_zone_the_badges_and_the_sheet_shown`

### SAV-020 The summary draws each Pokémon of the party

Its species, form, shiny, female, egg, status and the share of its HP.

- **Given** a burnt shiny Pichu at half its HP, an egg and a fainted
  Eevee, **when** the summary is made, **then** each is there as it is.

Tests: `tests/party/party_test.gd::test_a_game_s_card_shows_each_pokemon_s_icon_from_the_summary`

### SAV-021 A summary is given as a copy, read again once its file is written or erased

- **Given** slot 1's summary read, **when** it is changed, then the game
  is saved again in the same second, **then** the kept summary was not
  changed, and the new one shows.

Tests: `tests/save/save_test.gd::test_a_summary_is_read_once_until_its_file_is_written_or_erased`

## What each part keeps

### SAV-022 The story keeps its flags and values; a flag held by a service is not saved

- **Given** a flag, a number and a text set, **when** the story goes
  through JSON and back, **then** all three are back.
- **Given** the player's gender held as a flag, **when** the story is
  saved, **then** that flag is not in it, nor restored from it.

Tests: `tests/story/story_test.gd::test_the_state_goes_through_json_and_back`,
`tests/story/story_test.gd::test_a_held_flag_is_neither_saved_nor_restored_and_is_released_off`

### SAV-023 The quests keep their progress

- **Given** a quest started, an objective half done and one revealed,
  **when** they go through JSON and back, **then** all are back and the
  objective completes as before.

Tests: `tests/story/quests_test.gd::test_progress_goes_through_json_and_back`

### SAV-024 The bag keeps its items, money, the places left in it and how it shows an item

A game saved before the places were kept loads with none.

- **Given** potions, a key item, 1200 and the bag left on the balls,
  **when** it goes through JSON and back, **then** all are back.

Tests: `tests/bag/bag_test.gd::test_the_bag_goes_through_json_and_back`,
`tests/bag/bag_test.gd::test_the_places_left_go_through_json_each_mode_its_own`,
`tests/bag/bag_test.gd::test_a_game_saved_before_places_were_kept_loads_with_none`,
`tests/bag/bag_test.gd::test_how_the_screen_shows_an_item_is_kept_and_saved_the_config_s_until_turned`

### SAV-025 Every berry tree is kept; a new game has none

- **Given** a tree planted and watered, **when** the berries go through
  JSON and back, **then** it is at its stage, watered.

Tests: `tests/berries/berries_test.gd::test_every_tree_is_saved_restored_and_a_new_game_has_none`

### SAV-026 The trainer keeps its gender, id and name

- **Given** the girl played and an id, **when** the trainer goes through
  JSON and back, **then** both are back.

Tests: `tests/party/trainer_test.gd::test_kept_by_the_save_through_json`

### SAV-027 The party and the boxes keep each Pokémon whole

A boxed Pokémon is made only once asked for; one of a species the game no
longer has is kept, logged.

- **Given** a burnt Pichu with a nickname, an item, IVs, EVs, a move's PP
  and a ribbon, **when** the party goes through JSON and back, **then** it
  is the same, and the Pokédex is not told of it again.

Tests: `tests/party/party_test.gd::test_kept_by_the_save_through_json_and_not_told_to_the_pokedex_again`,
`tests/party/party_test.gd::test_a_saved_pokemon_of_a_species_gone_is_kept_and_logged`,
`tests/party/boxes_test.gd::test_saved_and_restored_each_pokemon_made_when_asked_for`

### SAV-028 The level limit and the repel's steps are kept

- **Given** the level limit raised to 80, **when** it goes through JSON
  and back, **then** 80.
- **Given** a Repel with 42 steps left, **when** it is saved and restored,
  **then** 42 steps of Repel.

Tests: `tests/party/pokemon_test.gd::test_the_level_limit_is_the_config_s_and_kept_by_the_save`,
`tests/wild/repel_test.gd::test_kept_by_the_save`

### SAV-029 The play time, the game's own hour and its set of tones are kept

The play time is never below 0; a new game starts at the `daytime`
config's start hour and set.

- **Given** a game's own hour at 10:00, **when** it is saved, a new game
  started, then loaded, **then** 8:00 in the new game, 10:00 once loaded.

Tests: `tests/core/clock_test.gd::test_play_time_is_kept_with_a_game_never_below_zero`,
`tests/daytime/daytime_test.gd::test_the_game_s_own_hour_is_saved_and_a_new_game_starts_at_the_start_hour`,
`tests/daytime/tone_sets_test.gd::test_the_set_is_chosen_saved_and_a_new_game_takes_the_config_s`

### SAV-030 The Pokédex keeps what was seen, caught, defeated, and its dexes

- **Given** Rattata seen in two forms, caught, defeated twice, **when**
  the game is saved, a new one started, then loaded, **then** the new one
  sees nothing, and the loaded one all of it.

Tests: `tests/pokedex/pokedex_test.gd::test_saved_and_restored_whole_a_new_game_seeing_nothing`

### SAV-031 The followers' line is kept, put back hidden on the player's cell

A follower made in code is not saved, logged; a new game empties the line
and turns following on.

- **Given** a follower of a scene and a Vulpix following, **when** the
  line is saved and restored, **then** both follow again, hidden on the
  player's cell.

Tests: `tests/walking/followers_pokemon_test.gd::test_the_part_saves_the_line_and_puts_it_back_hidden`,
`tests/walking/followers_pokemon_test.gd::test_a_new_game_empties_the_line_and_turns_following_on`,
`tests/walking/followers_pokemon_test.gd::test_following_the_party_s_first_alive_off_by_default_and_saved`

### SAV-032 The map part puts the player and the map's walkers back where they stood

By cell, level and facing, cells of the map's own; a map reached by its
scene path comes back by it; the player's looks (offset, shadow) too. A
walker no longer on the map is skipped.

- **Given** the player at (3, 4) facing left and a guard moved, **when**
  the game is saved, the player goes elsewhere, and it is loaded, **then**
  both are back on their cells facing their way.

Tests: `tests/save/map_part_test.gd::test_the_player_and_the_walkers_of_the_map_come_back_where_they_stood`,
`tests/save/map_part_test.gd::test_cells_are_the_map_s_own_and_a_walker_gone_from_it_is_skipped`,
`tests/save/map_part_test.gd::test_a_map_reached_by_its_scene_path_is_saved_and_loaded_by_it`,
`tests/save/map_part_test.gd::test_the_player_s_looks_are_kept_and_a_new_game_shows_it_as_it_stands`,
`tests/save/map_part_test.gd::test_a_traveller_that_is_no_walker_lands_on_its_cell_facing_its_way`

### SAV-033 A saved map that no longer exists refuses the load, unless the game names another

There the player starts at its first spawn point. A game saved with no
map restores none.

- **Given** the saved map removed, **when** the game is loaded, **then**
  it is refused, logged, and nothing is restored.
- **Given** a `save_lost_map` hook naming the cave, **when** it is
  loaded, **then** the player is at the cave's entrance.

Tests: `tests/save/map_part_test.gd::test_a_lost_map_refuses_the_load_unless_the_game_names_another`,
`tests/save/map_part_test.gd::test_a_game_saved_with_no_map_restores_none`

### SAV-034 The screen keeps its tone, scroll and pictures, each where it was going

A picture playing keeps its frame and time.

- **Given** a tone halfway through and a picture moving, **when** the
  screen goes through JSON and back, **then** both go on from where they
  were.

Tests: `tests/screen/screen_test.gd::test_kept_by_the_save_through_json`,
`tests/screen/animated_picture_test.gd::test_kept_by_the_save_with_its_frame_its_time_and_the_loops_held`

### SAV-035 The player's look and the battles' music chosen by an event are kept

- **Given** a graphic shown for the player, **when** the look is saved,
  reset and restored, **then** that graphic shows again.
- **Given** an event choosing the wild battle music, **when** it goes
  through JSON and back, **then** the same music.

Tests: `tests/events/introduction_test.gd::test_the_look_is_saved_and_a_new_game_shows_the_player_s_own_sheet`,
`tests/events/introduction_test.gd::test_the_battles_music_is_kept_and_saved`

### SAV-036 The messages keep where and how they show, not their font

A new game or a reset puts them back at the bottom with the player's
frame.

- **Given** messages at the top, with no frame, a style and a font,
  **when** the game is saved and loaded, **then** at the top, no frame,
  that style, and no font.

Tests: `tests/save/saved_messages_test.gd::test_a_game_loaded_shows_its_messages_where_and_as_saved_but_not_its_font`,
`tests/save/saved_messages_test.gd::test_a_save_without_them_or_with_a_place_not_known_gives_the_bottom`,
`tests/save/saved_messages_test.gd::test_a_new_game_or_a_reset_puts_them_back_at_the_bottom_with_the_player_s_frame`

### SAV-037 What the debug tools force is never saved

- **Given** an hour, a weather, a speed and walls forced, **when** the
  debug tools save where saving is off, **then** the game is written and
  none of them is in it.

Tests: `tests/debug/engine_tools_test.gd::test_save_here_writes_even_where_saving_is_off_and_nothing_forced_is_saved`

## The save screen

### SAV-038 The save screen shows the game's place and play time

The zone's name in the language shown, else the zone, else the map; the
time as `h:mm`.

- **Given** a game in the harbour, 1 h 2 min played, **when** the screen
  opens, **then** "harbour" and "1:02".

Tests: `tests/save/save_screen_test.gd::test_yes_saves_and_the_saved_text_stays_its_time_then_the_screen_closes`,
`tests/save/save_screen_test.gd::test_a_game_is_shown_by_its_zone_s_name_else_its_zone_else_its_map`

### SAV-039 Yes saves, says so for a second, then the screen closes

- **Given** the screen open, **when** the player answers Yes to "Would you
  like to save the game?", **then** the game is written, "The game was
  saved." stays one second, and the screen closes, saved.

Tests: `tests/save/save_screen_test.gd::test_yes_saves_and_the_saved_text_stays_its_time_then_the_screen_closes`

Why: the reference writes at once and goes back to the map without a
word; the engine's own screen asks and says it.

### SAV-040 A game already in the file is overwritten only on Yes

- **Given** slot 1 holding a game, **when** the player says No to "There
  is already a saved file. Is it OK to overwrite it?", **then** the file
  is unchanged and the screen closes.

Tests: `tests/save/save_screen_test.gd::test_a_game_already_in_the_file_is_overwritten_only_on_yes`

### SAV-041 Cancel writes nothing

- **Given** the screen open, **when** the player cancels, **then** it
  closes, nothing written, not saved.

Tests: `tests/save/save_screen_test.gd::test_no_or_cancel_writes_nothing`

### SAV-042 A game that cannot be written says so, and the screen closes not saved

- **Given** a part that cannot be written, **when** the player says Yes,
  **then** "The game could not be saved.", and the next key closes it, not
  saved.

Tests: `tests/save/save_screen_test.gd::test_a_game_that_cannot_be_written_says_so_and_the_key_closes_it`

Why: the reference counts a failed write as saved.

### SAV-043 When any file may be written, the player picks one, the game's selected

The `save` config's `save_anywhere`.

- **Given** slot 1 holding a game and 2 slots, **when** the screen opens,
  **then** "Save in which file?" with "File 1: harbour, 0:00", "File 2:
  new" and "Cancel"; File 2 picked, the game is slot 2's.

Tests: `tests/save/save_screen_test.gd::test_when_any_file_may_be_written_the_player_picks_one`

### SAV-044 A game's screen may save with no question nor saved text; a failure is still said

- **Given** `ask_to_save`, `ask_to_overwrite` and `say_saved` off, **when**
  the screen opens, **then** the game is written and the screen closes;
  a write that fails says "The game could not be saved.".

Tests: `tests/save/save_screen_test.gd::test_a_game_s_screen_may_save_with_no_question_nor_saved_text`

### SAV-045 The pause menu's Save is hidden where saving is off, and closes the menu once saved

The story flag `save_disabled`. Cancelled, the menu comes back.

- **Given** `save_disabled` set, **when** the menu opens, **then** no
  Save.
- **Given** the save screen opened from the menu, **when** the game is
  saved, **then** the menu is closed too.

Tests: `tests/menu/menu_test.gd::test_the_menu_key_opens_it_with_the_entries_whose_condition_holds`,
`tests/menu/menu_test.gd::test_save_closes_the_menu_once_saved_only`

## The choice of a game

### SAV-046 Each slot shows a card from its summary, the game played's selected

A game's card is a template of its summary's fields; a free slot says
"New game", a damaged file "This file is damaged.". Up and down stop at
the ends.

- **Given** a free slot 1, a game in 2 and a broken file in 3, **when**
  the choice opens, **then** `File 1\nNew game`,
  `File 2\nHarbour Town   1:02`, `File 3\nThis file is damaged.`, slot 2
  selected.

Tests: `tests/save/save_slots_screen_test.gd::test_each_slot_shows_a_card_from_its_summary_the_game_s_selected`

### SAV-047 The choice's cards may stand in a row, go round, and one New game card stand for the free slots

`horizontal`, `wrap`; `new_game_card` `first_free` puts it after the
games, the next slot with no maximum.

- **Given** `horizontal` and `wrap`, **when** right is pressed on the last
  card, **then** the first.
- **Given** a game in slot 3 of 3, **when** the choice shows one New game
  card, **then** slot 3's card, then slot 1's New game.

Tests: `tests/save/save_slots_screen_test.gd::test_a_row_moves_left_and_right_and_may_go_round`,
`tests/save/save_slots_screen_test.gd::test_one_new_game_card_for_the_first_free_slot_after_the_games`,
`tests/save/save_slots_screen_test.gd::test_with_no_maximum_the_new_game_card_is_the_next_slot`

### SAV-048 Continue plays the game and closes

Keys wait while it loads.

- **Given** slot 1 holding a game, **when** the player picks it and
  Continue, **then** the choice closes and the game is back.

Tests: `tests/save/save_slots_screen_test.gd::test_continue_plays_the_game_and_closes`,
`tests/save/save_slots_screen_test.gd::test_keys_wait_while_a_game_loads`

### SAV-049 A free slot starts a new game there

- **Given** slot 2 free, **when** the player picks it and New game,
  **then** the game played is slot 2's, every part reset.

Tests: `tests/save/save_slots_screen_test.gd::test_a_free_slot_starts_a_new_game`

### SAV-050 Erasing asks with No first, then empties the card

- **Given** slot 1 holding a game, **when** the player picks Erase,
  **then** "Erase file 1?" with No selected; Yes leaves "File 1\nNew game"
  and the choice open.

Tests: `tests/save/save_slots_screen_test.gd::test_erasing_asks_no_first_then_empties_the_card`

### SAV-051 A damaged file may only be erased; a game that cannot be loaded says so

- **Given** a damaged file, **when** it is picked, **then** Erase and
  Cancel alone.
- **Given** a game whose load is refused, **when** Continue is picked,
  **then** "This file could not be loaded." and the choice stays.

Tests: `tests/save/save_slots_screen_test.gd::test_a_damaged_file_may_only_be_erased_and_a_failed_load_says_so`

Why: the reference starts a new game on a damaged file without a word.

### SAV-052 The map of the game selected is read ahead

- **Given** two games on two maps, **when** the cursor moves to one,
  **then** its map is read before it is chosen.

Tests: `tests/save/save_slots_screen_test.gd::test_the_map_of_the_game_selected_is_read_ahead`

### SAV-053 An Options card may come last, the cards written again once back

- **Given** the choice opened with an `open_options` and its card, **when**
  the language is changed there, **then** the cards say it in the new
  language and the choice stays.

Tests: `tests/save/save_slots_screen_test.gd::test_an_options_card_comes_last_and_writes_the_cards_again_once_back`

### SAV-054 A game's scene makes its own cards and asks its own questions

- **Given** a game's choice whose own questions answer Erase, **when** a
  game is picked, **then** it is erased; on the free card, a new game.

Tests: `tests/save/save_slots_screen_test.gd::test_a_game_s_scene_makes_its_cards_and_asks_its_own_questions`

### SAV-055 Both screens open by name alone, on the engine's services

- **Given** nothing given, **when** `save` or `save_slots` is opened,
  **then** it uses the engine's save, dialogue and texts.

Tests: `tests/save/save_screen_test.gd::test_opened_by_name_alone_it_uses_the_engine_s_services`,
`tests/save/save_slots_screen_test.gd::test_opened_by_name_alone_it_uses_the_engine_s_services`

## In a Studio project

### SAV-056 In a Studio project, the save config is Studio's, the project's own winning

Studio's `maximumSave`, `baseFilename` and `isCanSaveOnAnySave`, field by
field; a `saveKey` is logged: games are JSON, not encrypted.

- **Given** Studio's 3 saves, **when** the project also says `slots` 1,
  **then** 1 slot, Studio's file name.

Tests: `tests/studio/layer_test.gd::test_studio_s_configs_become_the_engine_s`,
`tests/studio/layer_test.gd::test_the_project_s_own_config_wins_field_by_field`,
`tests/studio/layer_test.gd::test_a_save_key_is_logged_and_a_broken_config_too`

### SAV-057 In a Studio project, a card draws the game as Studio's

The player's name, the zone's name, badges, Pokédex, time, the walking
sheet and the party's icons; an icon moves as its HP says, a fainted one
stays still. An old summary or a lost species draws what it
can.

- **Given** Ethan, 13 minutes, a Pichu at half its HP, **when** the load
  screen opens, **then** "Save 1", "Ethan", "Harbour", "0", "1", "00:13",
  and the Pichu's icon.

Tests: `tests/studio/save_look_test.gd::test_a_game_s_card_stands_in_the_middle_as_the_reference_draws_it`,
`tests/studio/save_look_test.gd::test_the_cursor_blinks_and_the_icon_moves_as_its_hp_says`,
`tests/studio/save_look_test.gd::test_a_card_s_colors_its_party_s_icons_and_hours_played`,
`tests/studio/save_look_test.gd::test_a_card_draws_from_an_old_summary_a_lost_species_and_a_lost_sheet`

### SAV-058 In a Studio project, left and right slide the cards round, keys waiting meanwhile

- **Given** two games, **when** right is pressed twice at once, **then**
  the cards slide one card along; from the New game card, right goes to
  the first.

Tests: `tests/studio/save_look_test.gd::test_left_and_right_slide_the_cards_round_keys_waiting_meanwhile`

### SAV-059 In a Studio project, the cards go up to the last game, then one free slot

A slot with no file between two games is free.

- **Given** games in slots 1 and 3, **when** the cards are made, **then**
  1, 2 (free), 3 and 4.

Tests: `tests/studio/save_look_test.gd::test_cards_show_each_game_up_to_the_last_then_a_free_one_within_the_maximum`,
`tests/studio/save_look_test.gd::test_a_lone_card_stays_and_the_load_screen_shows_no_slot_past_a_free_one`

Why: the reference shows a missing file between two games as a damaged
one.

### SAV-060 In a Studio project, confirm plays a game at once, and a free or damaged card starts a new one

As the reference: nothing asked.

- **Given** a damaged file in slot 2, **when** its card is confirmed,
  **then** a new game in slot 2.

Tests: `tests/studio/save_look_test.gd::test_confirm_plays_a_game_at_once_and_starts_one_on_a_free_or_damaged_card`

### SAV-061 In a Studio project, saving writes the game's file at once; cancel writes none

The card shows the file as written, not the game now. With any file
allowed, left and right move along the files, starting on the game's.

- **Given** slot 1's game, **when** the save screen is confirmed, **then**
  slot 1 is written, nothing asked; cancelled, it is not.

Tests: `tests/studio/save_look_test.gd::test_save_writes_the_middle_file_asking_nothing_cancel_writes_none`,
`tests/studio/save_look_test.gd::test_save_moves_along_the_files_when_any_may_be_written`,
`tests/studio/save_look_test.gd::test_save_starts_on_the_game_s_file_keys_waiting_while_the_cards_slide`
