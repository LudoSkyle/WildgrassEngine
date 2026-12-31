# Save

This page states what the engine does for saved games today, and why where
it differs from the reference. How to use them: the wiki's
[Save the game](../wiki/Save-the-game.md).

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

Parts are restored in the order added, each awaited. The engine's parts:
`story`, `quests`, `bag`, `berries`, `shops`, `trainer`, `pokemon`,
`party`, `boxes`, `daycare`, `safari`, `clock`, `daytime`, `weather`, `pokedex`,
`encounters`, `zones`, `nuzlocke`, `hall_of_fame`, `mining`, `followers`, `ride`,
`map`, `lights`, `screen`, `look`, `protagonists`, `audio`, `lists`, `timer`,
`messages`. A name added twice is refused, logged.

- **Given** a game's part whose restore waits on a signal, and one added
  after it, **when** the game is loaded, **then** the second, the load
  and the `game_loaded` hook wait for it.

Tests: `tests/save/save_test.gd::test_parts_are_restored_in_order_a_coroutine_awaited_before_the_game_is_told`

### SAV-012 A part's check may refuse a load before anything is restored

- **Given** a part whose check refuses the file, **when** the game is
  loaded, **then** the load answers false and the game played is as it
  was.

Tests: `tests/save/save_test.gd::test_a_check_may_refuse_a_load_before_anything_is_restored`

### SAV-013 A game of an older version is upgraded by the game before it is restored

The file keeps the game's version (`application/config/version`) as it is
written, given to the `save_upgrade` hook.

- **Given** the game at 1.2.3, **when** it is saved then loaded, **then**
  the file says 1.2.3 and the hook is given it.
- **Given** a `save_upgrade` hook renaming a flag of version 0.9, **when**
  a game of 0.9 is loaded, **then** the renamed flag is set.

Tests: `tests/save/save_test.gd::test_an_older_game_is_upgraded_and_a_newer_or_broken_one_refused`,
`tests/save/save_test.gd::test_the_file_keeps_the_game_s_version_given_to_the_upgrade`

### SAV-014 A newer, broken or missing file is refused, logged, restoring nothing

A broken file's summary says it is damaged; the file is left as it is.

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

### SAV-016 A file that cannot be replaced answers false, logged, the old game left as it was

- **Given** the slot's file blocked by a folder, **when** the game is
  saved, **then** it answers false, leaves no `.tmp` behind, and no slot
  is taken.
- **Given** a game in slot 1, **when** it cannot be written over, **then**
  its file is unchanged and loads as it was.

Tests: `tests/save/save_test.gd::test_a_file_that_cannot_be_replaced_stays_as_it_was`,
`tests/save/save_test.gd::test_a_file_that_cannot_be_replaced_leaves_the_old_game_as_it_was`

Why: the reference counts a failed write as saved; a script asking whether
the game was saved is told yes. Better than the reference: it moves the
old game aside before writing and, when writing fails, leaves it there,
lost to the load screen.

### SAV-017 A game written plays the save sound

A write that fails plays nothing.

- **Given** the `save` sound, **when** a game is written, **then** it
  plays; when the write fails, it does not.

Tests: `tests/audio/roles_test.gd::test_a_door_and_a_save_sound`,
`tests/audio/roles_test.gd::test_a_write_that_fails_plays_no_save_sound`

### SAV-062 The game is not written while a battle is open

A game's own code saving then (a hook, a script of its own) is answered
false, told.

- **Given** the battle screen open, **when** the game is saved, **then**
  it answers false, "the game is not written while a battle is open" is
  logged and no file is written; the battle over, it is written.

Tests: `tests/save/save_test.gd::test_the_game_is_not_written_while_a_battle_is_open`

Why: in the reference no map list runs during a battle, so none can save
one half fought. The engine's lists stand still too (EVT-139); this
guards a game's own code.

### SAV-075 The saves of the game played are counted: each file holds its own write

`writes`, RPG Maker's save count (EVT-161): a write, quiet or not, counts
once its file is in place, the file holding the count with itself; a
write refused counts none. A load reads the count back, a new game and the
title start at 0. A file without it, or with a count below 0 or not a
number, loads as 0.

- **Given** a new game, **when** written twice, then quietly, **then** 3,
  the file saying 3; refused, still 3; a new game, 0; the first game
  loaded, 3; back to the title, 0.
- **Given** a file without its count, **when** loaded, **then** 0; with
  -4 or `[5]`, 0.

Tests: `tests/events/party_values_test.gd::test_the_saves_are_counted_by_every_write_kept_in_the_file_back_with_a_load`,
`tests/events/party_values_test.gd::test_a_game_written_before_the_count_loads_with_none_counted`

## Autosave

The `save` config's `autosave`, off by default, and the player's option
`autosave` (MNU-080), off at first. Why: the reference has no autosave.
Better than the reference: a player who wants it loses nothing at a
crash; with the setting off, as by default and in a Studio project,
nothing changes.

### SAV-063 Each change of map writes the game's slot quietly

- **Given** the setting and the option on, the game saved once in slot 1,
  **when** the player warps or crosses a map's edge, **then** slot 1 holds
  the new map, `written_quietly` is emitted, not `written`: no `save`
  sound, no message.

Tests: `tests/save/autosave_test.gd::test_a_warp_writes_the_game_s_slot_quietly`,
`tests/save/autosave_test.gd::test_a_crossing_writes_it_too`

### SAV-064 A load, a new game's first map and a reload are no change

- **Given** the setting and the option on, **when** a game is loaded, a
  new game goes to its first map, or the same map is entered again,
  **then** nothing is written.

Tests: `tests/save/autosave_test.gd::test_a_reload_a_load_and_a_new_game_s_first_map_are_no_change`

### SAV-065 The save waits for the player to be free, then writes once

- **Given** a change of map while the main list runs or a screen is open,
  **when** both end, **then** the game is written once, even after several
  changes; saving off by then, nothing is.

Tests: `tests/save/autosave_test.gd::test_the_save_waits_for_the_player_to_be_free_and_writes_once`,
`tests/core/wildgrass_test.gd::test_a_game_that_autosaves_gets_the_option_and_its_waits_end_with_frames`

Why: a game file keeps no running list; saved at a door's warp, the
scene going on after it would be lost at the next load.

### SAV-066 Nothing is written in a battle, where saving is off, or before a first save

- **Given** a battle open, the story flag `save_disabled`, or a game not
  yet in its file (never saved, no slot, or a new game in a slot holding
  another game's file), **when** the map changes, **then** nothing is
  written and nothing logged: autosave starts only after the player's
  first save, or a load.

Tests: `tests/save/autosave_test.gd::test_nothing_is_written_where_saving_is_off_in_a_battle_or_before_a_first_save`,
`tests/save/autosave_test.gd::test_a_reload_a_load_and_a_new_game_s_first_map_are_no_change`

### SAV-067 Off by the player or by the game, nothing is written

- **Given** the option off, or the setting off, **when** the map changes,
  **then** nothing is written.

Tests: `tests/save/autosave_test.gd::test_off_by_the_player_or_by_the_game_nothing_is_written`

### SAV-068 The quiet write's file is made on a thread, from a copy

The autosave's write (`write_quietly`) reads every part's state at once,
then checks it, makes its text and writes its file on a thread; the frames
say it done (`written_quietly`).

- **Given** a quiet write started with one Pokémon in the party, **when**
  a second joins right after, **then** the file holds one.

Tests: `tests/save/autosave_test.gd::test_the_file_is_written_on_a_thread_from_a_copy_the_party_changed_meanwhile_not_in_it`,
`tests/core/wildgrass_test.gd::test_a_game_that_autosaves_gets_the_option_and_its_waits_end_with_frames`

Why: with full boxes (450 Pokémon) a write takes 60 ms or more, a frame
held at a map's edge; on the thread, about 24 ms are left, the boxes'
states read.

### SAV-069 One write at a time

- **Given** a quiet write under way, **when** the game is saved, written
  quietly again, loaded, started anew, left for the title or erased, or
  the engine ends, **then** the quiet write is finished and said first.

Tests: `tests/save/autosave_test.gd::test_one_write_at_a_time_a_save_a_load_or_a_new_game_waits_for_the_quiet_one`,
`tests/core/wildgrass_test.gd::test_an_engine_ended_finishes_the_quiet_write_under_way`

### SAV-070 A write cut short leaves the old file whole

The file is written beside the old one, then put in its place.

- **Given** half a file left beside a game by a crash, **when** the game
  is loaded, **then** the old one is; a file that cannot be made leaves the
  old one, the problem logged, nothing said written.

Tests: `tests/save/autosave_test.gd::test_a_write_cut_short_leaves_the_old_file_whole`

### SAV-071 Where threads cannot run, the quiet write is made at once

`threaded` false (no `threads` feature: a web export without them).

- **Given** threads off, **when** the autosave writes, **then** the file
  is in place and `written_quietly` said at once.

Tests: `tests/save/autosave_test.gd::test_where_threads_cannot_run_the_quiet_write_is_made_at_once`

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

The badges are the trainer's won (see PKM-086); the sheet is the one the player shows, a graphic set by a list included.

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

See STY-018 and STY-016.

### SAV-023 The quests keep their progress

See SCR-030.

### SAV-024 The bag keeps its items, money, the places left in it and how it shows an item

See BAG-009.

### SAV-025 Every berry tree is kept; a new game has none

See BAG-053.

### SAV-026 The trainer keeps its gender, id and name

See PKM-017.

### SAV-027 The party and the boxes keep each Pokémon whole

See PKM-046 and BOX-011.

### SAV-028 The level limit and the repel's steps are kept

See PKM-014 and ENC-037.

### SAV-029 The play time, the game's own hour and its set of tones are kept

The play time is never below 0, and a continued game's goes on from the
saved one; a new game starts at the `daytime` config's start hour and set.

- **Given** a game's own hour at 10:00, **when** it is saved, a new game
  started, then loaded, **then** 8:00 in the new game, 10:00 once loaded.

Tests: `tests/core/clock_test.gd::test_play_time_is_kept_with_a_game_never_below_zero`,
`tests/save/save_test.gd::test_a_game_written_comes_back_whole`,
`tests/daytime/daytime_test.gd::test_the_game_s_own_hour_is_saved_and_a_new_game_starts_at_the_start_hour`,
`tests/daytime/tone_sets_test.gd::test_the_set_is_chosen_saved_and_a_new_game_takes_the_config_s`

### SAV-030 The Pokédex keeps what was seen, caught, defeated, and its dexes

See DEX-021.

### SAV-031 The followers' line is kept, put back hidden on the player's cell

See MVE-075 and MVE-074.

### SAV-032 The map part puts the player and the map's walkers back where they stood

By cell, level and facing, cells of the map's own; a map reached by its
scene path comes back by it; the player's looks (offset, shadow) too. A
walker no longer on the map is skipped. The saved map and its neighbours
start again from their scenes, even the map shown, so nothing the session
changed and the save does not keep stays.

- **Given** the player at (3, 4) facing left and a guard moved, **when**
  the game is saved, the player goes elsewhere, and it is loaded, **then**
  both are back on their cells facing their way.
- **Given** the guard moved and the game saved, **when** the guard is
  freed and the game loaded on that same map, **then** the map is built
  again and the guard is back on its cell.

Tests: `tests/save/map_part_test.gd::test_the_player_and_the_walkers_of_the_map_come_back_where_they_stood`,
`tests/save/map_part_test.gd::test_loaded_on_the_map_shown_the_map_starts_again_from_its_scene`,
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

See EVT-074 and EVT-079.

### SAV-035 The player's look and the battles' music chosen by an event are kept

See MNU-053 and MNU-055.

### SAV-036 The messages keep where and how they show, not their font

See MSG-077 and MSG-078.

### SAV-037 What the debug tools force is never saved

See DBG-030.

### SAV-085 The overlay keeps its preset and what an event changed of it, not its clock

The `overlays` part keeps the preset's name and the settings that differ
from the preset as the config gives it; once loaded, the clock and the
drift start again from 0, as in the reference. A preset gone from the
config, a save with no part, or a setting of the wrong kind loads without
it, as a new game.

- **Given** the water preset at half opacity, **when** the game is saved
  and loaded, **then** water shows at half opacity, its clock at 0.
- **Given** a save whose preset the config no longer has, **when** it is
  loaded, **then** no overlay shows and the load goes on.

Tests: `tests/overlays/overlays_test.gd::test_the_save_keeps_the_overlay_and_its_changes_its_clock_from_0`,
`tests/overlays/overlays_test.gd::test_an_old_save_or_a_lost_preset_loads_without_an_overlay`,
`tests/overlays/overlays_test.gd::test_a_saved_setting_of_the_wrong_kind_is_left_out`,
`tests/overlays/overlays_test.gd::test_a_picture_changed_comes_back_named_and_saved_again_the_same`

### SAV-086 The map's fog is kept with its map, and the fog put aside always

A fog an event set comes back only on the map it was saved on; on any
other the map's own shows. The fog put aside by `save_this_fog` is kept.

- **Given** an event's fog on the meadow, **when** the game is saved and
  loaded on the meadow, **then** that fog shows; loaded elsewhere, the
  map's own.

Tests: `tests/overlays/overlays_test.gd::test_the_save_keeps_the_maps_fog_on_its_map_only`

Why: better than the reference, which keeps neither: its fog is the
tileset's, and the fog put aside lives only until the game closes. An event's fog lost at each
load, or a fog put aside on a cave's way out lost by a save, would show
the player another map than the one they saved on.

### SAV-087 The panorama an event showed is kept with its map

As the map's fog (SAV-086): it comes back only on the map it was saved
on, none if the event took it off.

- **Given** an event's panorama on the marsh, **when** the game is saved
  and loaded on the marsh, **then** it is drawn; loaded elsewhere, the
  map's own.

Tests: `tests/overlays/overlay_commands_test.gd::test_the_save_keeps_the_panorama_of_an_event_on_its_map_only`,
`tests/overlays/overlay_commands_test.gd::test_a_panorama_of_none_saved_comes_back_as_none`

Why: better than the reference, whose map starts again from its
tileset's at each load: an event that will not run again would leave the
map another than the one saved.

### SAV-090 What protagonists set aside is kept

- **Given** a switch to May, **when** the `protagonists` and `story`
  parts go through JSON and back, **then** switching back takes the first
  protagonist's parts back; what is set aside under a name and is not a
  dictionary is left out.

Tests: `tests/party/protagonists_test.gd::test_kept_by_the_save_through_json`

### SAV-091 The items stored at the PC are saved once there is one; a game without them loads an empty PC

A part whose state is null is not written: a game that stores nothing is
saved as before. Items stored stay, saved, with the storage turned off.

- **Given** nothing stored, **when** the game is written, **then** it has no
  `pc` part; loaded over a game with 3 Potions stored, the PC is empty.
- **Given** 4 of 5 Potions stored, **when** the game is written, loaded and
  the 4 taken out, **then** the bag holds 5.
- **Given** a part with an item twice, a count of 0 or a broken entry,
  **when** it is loaded, **then** each item once, at its first count, the
  others left out.

Tests: `tests/pc/pc_test.gd::test_an_empty_pc_writes_no_part_and_a_game_without_one_empties_it`,
`tests/pc/pc_test.gd::test_items_deposited_saved_and_loaded_come_out_with_the_storage_off_too`,
`tests/pc/pc_test.gd::test_the_items_stored_go_through_json_a_broken_entry_left_out`

### SAV-092 The mystery gifts received are saved once there is one

Each one's id, title and what it held, in the order received. A game that
received none is saved as before.

- **Given** no gift received, **when** the game is written, **then** it has no
  `mystery_gifts` part; loaded over a game with one, there is none.
- **Given** a gift received by its code, **when** the game is loaded, **then**
  its items and Pokémon are there, and the code is refused as used; a new
  game may use it.
- **Given** a part with a broken entry or an id twice, **when** it is loaded,
  **then** what can be read is kept, each id once.

Tests: `tests/mystery_gift/mystery_gifts_save_test.gd::test_a_game_that_received_nothing_has_no_part`,
`tests/mystery_gift/mystery_gifts_save_test.gd::test_a_code_s_gift_is_saved_and_the_game_loaded_refuses_it_again`,
`tests/mystery_gift/mystery_gifts_save_test.gd::test_a_broken_part_keeps_what_can_be_read`

### SAV-093 A mystery gift received saves the game at once; where it cannot, the gift is kept and said not saved

The gift and its id are in the same file: never one without the other. The
game is not written while `save_disabled` is set, in a battle, over another
game's file, or with no slot free: the player has the gift, the result says
it is not saved, and their next save keeps it. A gift refused writes nothing.
The write is without the `save` sound (`written_quietly`), its file and card
those of the player's own save; the slot is this game's from then on.

- **Given** `save_disabled`, a battle, every slot taken, a file that cannot be
  written, or a new game in a slot holding another's, **when** a gift is
  received, **then** it is given, said not saved, and no file changes.
- **Given** a new game its player saved over an older one, **when** a gift is
  received, **then** it is saved.
- **Given** a new game never saved, **when** two gifts are received, **then**
  both are saved, `written_quietly` said, not `written`, and the autosave may
  write.

Tests: `tests/mystery_gift/mystery_gifts_save_test.gd::test_a_gift_is_saved_without_the_save_s_sound`,
`tests/mystery_gift/mystery_gifts_save_test.gd::test_two_gifts_in_a_new_game_never_saved_are_both_saved`,
`tests/mystery_gift/mystery_gifts_save_test.gd::test_a_gift_writes_the_file_and_the_card_a_save_does`,
`tests/mystery_gift/mystery_gifts_save_test.gd::test_saving_forbidden_the_gift_is_given_and_said_not_saved`,
`tests/mystery_gift/mystery_gifts_save_test.gd::test_a_battle_open_the_gift_is_given_and_said_not_saved`,
`tests/mystery_gift/mystery_gifts_save_test.gd::test_another_game_s_file_is_never_written_over`,
`tests/mystery_gift/mystery_gifts_save_test.gd::test_every_slot_taken_the_gift_is_given_and_said_not_saved`,
`tests/mystery_gift/mystery_gifts_save_test.gd::test_a_file_that_cannot_be_written_the_gift_is_given_and_kept_by_the_next_save`,
`tests/mystery_gift/mystery_gifts_save_test.gd::test_a_refused_gift_writes_nothing`

Why: the reference saves whatever the game says and hides a failed write.
Chosen 2026-12-30.

### SAV-094 The Poké Radar's battery is saved while it is not full; a part it cannot read is a full one

The `radar` part, `steps_left`. A game whose battery is full is saved as
before. The chain and the patches are not saved.

- **Given** the battery full, **when** the game is written, **then** it has no
  `radar` part; used and one step walked, the part gives 1 step back.
- **Given** a part whose steps are no number, or below 0, **when** it is
  loaded, **then** the battery is full; above the config's, it is empty.

Tests: `tests/wild/poke_radar_test.gd::test_a_full_battery_writes_no_part_one_emptied_is_kept`,
`tests/wild/poke_radar_chain_test.gd::test_a_whole_outing_a_chain_broken_recharged_saved_and_loaded`

### SAV-095 A game loaded or begun has its own battery, no chain and no patch

- **Given** a chain and patches, **when** a game is loaded without quitting,
  **then** the battery is that game's, the chain 0 and nothing rustles; a new
  game has a full battery.

Tests: `tests/wild/poke_radar_test.gd::test_a_game_loaded_or_begun_has_its_own_battery_no_chain_and_no_patch`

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

See MNU-003 and MNU-008.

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

### SAV-072 The pointer chooses a card, a click asks its question; the wheel and right button are keys

Every look the same (CTL-029, CTL-030); a game's own cards
(`_make_card()`) are wired the same way. The pointer moving over a card
puts the cursor there with its sound; a click on one acts as confirm on
it, with the confirm sound. Nothing past the cards, while a question is
asked or a game loads, while the screen leaves, nor once closed. Cards
written again (a game erased) take the pointer too. The wheel goes
through the cards, left and right in a row (`horizontal`, a screen's
`_pointer_key()`); the right button goes back.

- **Given** three slots, a game in the second, **when** the pointer moves
  over the first card twice, **then** slot 1, one cursor sound; a click on
  the third asks "File 3\nNew game", its button still pressed; meanwhile
  the pointer moves nothing.
- **Given** slot 1 erased by a click and its questions, **when** the
  pointer moves over the second card, **then** slot 2.
- **Given** three slots, **when** the wheel down, then up, **then** slot 2,
  then 1; in a row, down twice goes right to slot 3; the right button
  goes back, slot 0.

Tests: `tests/save/save_slots_screen_test.gd::test_the_pointer_chooses_a_card_and_a_click_asks_its_question`,
`tests/save/save_slots_screen_test.gd::test_cards_written_again_after_an_erase_take_the_pointer`,
`tests/save/save_slots_screen_test.gd::test_the_wheel_goes_through_the_cards_a_row_s_sideways_the_right_button_goes_back`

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

See SSC-064, SSC-065, SSC-069 and SSC-071.

### SAV-058 In a Studio project, left and right slide the cards round, keys waiting meanwhile

See SSC-066.

### SAV-059 In a Studio project, the cards go up to the last game, then one free slot

See SSC-068.

### SAV-060 In a Studio project, confirm plays a game at once, and a free or damaged card starts a new one

See SSC-067.

### SAV-061 In a Studio project, saving asks first on the frame's bottom line; cancel writes none

See SSC-070.
