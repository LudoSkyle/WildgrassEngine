# Mining

This page states what the engine does for the mining game today (the wall,
its earth, items and irons, the tools, a game played and its record), and
why where it differs from the reference. How to use it: the wiki's
[Set up the mining game](../wiki/Set-up-the-mining-game.md). Studio's words for it are on
[Studio layer](studio.md).

## The wall

### MIN-001 The wall's earth is laid in patches of 6, 4 and 2 layers, or 4, 3 and 6 in the hard mode

The wall is `width` × `height` cells (16 × 13), each holding 0 to 6 layers
of earth. Patches are laid from a cell still bare, in the order `layers`
(6, 4, 2, 6, 4, 2…; `hard_layers` 4, 3, 6… in the hard mode), until no cell
is bare.

- **Given** a wall built, **when** its cells are read, **then** each holds
  6, 4 or 2 layers; in the hard mode, 4, 3 or 6.

Tests: `tests/mining/mining_grid_test.gd::test_the_earth_is_laid_in_patches_of_6_4_2_and_4_3_6_in_the_hard_mode`

### MIN-002 A patch spreads from its cell, ring after ring, less often each ring

As the reference: a cell of a patch's first ring is taken when a draw
from 0 to 100 is under 100, each next ring's under 33 less, never under 5;
a cell already laid is not taken again.

- **Given** a wall of one row of 40, **when** its earth is laid, **then**
  the first patch of 6 covers more than its cell, and no cell is left
  bare.

Tests: `tests/mining/mining_grid_test.gd::test_a_patch_spreads_from_its_cell_its_neighbours_taken_less_often_ring_after_ring`

### MIN-003 Items are drawn by their chance, none twice but one that repeats

The engine's items are the reference's 52, each with its chance, shape and
turns (`WgMiningConfig.items`); the Heart Scale alone may be drawn twice.

- **Given** two items of equal chance, **when** two are drawn, **then**
  both are, never one twice.
- **Given** one item that repeats, **when** three are drawn, **then**
  three are buried.

Tests: `tests/mining/mining_grid_test.gd::test_items_are_drawn_by_chance_none_twice_but_one_that_repeats`

### MIN-004 A wall holds two to five items, the ones asked first, the unknown left out

A number asked is held between `least_items` and `most_items` (2 and 5);
none asked, it is drawn between them. Items asked by name are buried, the
first five; a name no item has is left out; a number asked with fewer
names is filled by draws.

- **Given** 1 or 9 asked, **when** the wall is made, **then** it holds 2
  or 5 items.
- **Given** a Potion, a Fire Stone and a Zap Plate asked, **when** the wall
  is made, **then** it holds the Fire Stone and the Zap Plate.
- **Given** six names asked, **then** the first five are buried.

Tests: `tests/mining/mining_grid_test.gd::test_a_number_of_items_is_held_between_two_and_five_none_given_drawn_so`,
`tests/mining/mining_grid_test.gd::test_wanted_items_are_buried_the_unknown_left_out_none_left_drawn`,
`tests/mining/mining_service_test.gd::test_a_wall_is_made_as_asked_a_number_its_items_or_drawn`

### MIN-005 Items, then four to seven irons, lie in the wall, largest first, turned at random

As the reference: the items are laid largest first, then the irons (4 to
7, the 7 shapes at equal chance), each turned at random within its turns,
tried 25 times at random, 25 times in a quarter of the wall, then on a
free place found among all.

- **Given** a wall of five items, **when** it is built, **then** every
  piece lies in the wall, the items largest first, no two in each other's
  way.

Tests: `tests/mining/mining_grid_test.gd::test_pieces_lie_in_the_wall_largest_first_a_cell_clear_after_one_laid`

Why: the reference builds the wall in a thread while the screen opens;
the engine builds it at once, in less than a frame. Chosen by Ludovic,
2026-12-15.

### MIN-006 A piece with no place is left out, the next one still laid

- **Given** a wall one row of six, a piece of four, one of three and one of
  one, **when** it is built, **then** the piece of three is left out and
  the one of one is laid.

Tests: `tests/mining/mining_grid_test.gd::test_a_piece_with_no_place_is_left_out_and_the_next_one_still_laid`

Why: Better than the reference: the reference takes the piece out of the
list it walks through, so it skips the next one, left at (0, 0) with no
place, over another piece maybe; the engine lays the next one as any
other. Chosen by Ludovic, 2026-12-15.

### MIN-007 A piece turns clockwise, within its turns

- **Given** a T of 3 turns, **when** it is turned once, **then** it points
  left; twice, down.
- **Given** a piece of no turns, **when** it is turned, **then** it stays.

Tests: `tests/mining/mining_grid_test.gd::test_a_piece_turns_clockwise_within_its_turns`

### MIN-008 A piece laid after another keeps a cell clear on its right and below

As the reference, two pieces are in each other's way by their boxes, not
their shapes, and the one laid after reaches a cell further right and
down.

- **Given** a 2 × 2 piece at (4, 4), **when** a cell is tried at (6, 4),
  **then** it fits; at (3, 4) or (4, 3), it does not; at (2, 4), it fits.

Tests: `tests/mining/mining_grid_test.gd::test_a_piece_laid_keeps_one_after_it_a_cell_away_on_its_right_and_below`

## The blows

### MIN-009 A tool takes its layers off the cell hit and its four neighbours

The pickaxe takes 2 layers off the cell and 1 off its neighbours, for 1
point; the mace 2 and 2, for 2; the dynamite 6 and 4, for 8.

- **Given** a wall of 6 layers, **when** each tool hits the middle,
  **then** the cell and its left, right, upper and lower neighbours lose
  that tool's layers, the corners none.

Tests: `tests/mining/mining_grid_test.gd::test_each_tool_takes_its_layers_off_the_cell_and_its_four_neighbours`

### MIN-010 A bare cell hit takes its points all the same, up to the wall's 61

- **Given** a bare wall, **when** the mace hits a cell twice, **then** the
  points are 4; seven dynamite blows more make 60, the wall standing; one
  more, 61, and it falls.

Tests: `tests/mining/mining_grid_test.gd::test_a_bare_cell_hit_takes_points_all_the_same_up_to_the_wall_s`

### MIN-011 An item is dug out once every one of its cells is bare

Only the items under the cell hit and its four neighbours are looked at.

- **Given** an item of two cells, **when** one is bared, **then** it is
  not dug out; both, it is, once, however often hit after.

Tests: `tests/mining/mining_grid_test.gd::test_an_item_whose_cells_are_all_bare_is_dug_out_once`

## A game

### MIN-012 A game fades the map's music, plays its own, and brings the map's back

`Wildgrass.mining.play(wanted, music)` remembers the music, fades it in
0.2 s, opens the `mining` screen, and once closed brings it back. The
screen plays `music` if given, else the `mining` sound's.

- **Given** a map's music, **when** a game is played and closed, **then**
  the music was remembered and faded, the screen opened, and the music
  restored after.

Tests: `tests/mining/mining_service_test.gd::test_a_game_played_fades_the_music_opens_the_screen_and_brings_it_back`

### MIN-013 The ping sounds as the game opens, the items counted a second later

- **Given** a wall of two items, **when** the game opens, **then** the
  `mining` music plays and the `mining_ping` sound; a second later,
  "Something pinged in the wall! 2 confirmed!"; the game counts one
  launched.
- **Given** a music asked, **when** the game opens, **then** that music
  plays.

Tests: `tests/mining/mining_screen_test.gd::test_a_game_opens_to_its_music_then_the_ping_after_a_second_counting_the_items`

### MIN-014 The first game explains the Explorer Kit, once

A second after the ping, the first game only says the kit's six messages,
the tools' one naming the dynamite once it is unlocked.

- **Given** a first game, **when** the ping is read, **then** the six
  messages follow a second later; the next game, none.

Tests: `tests/mining/mining_screen_test.gd::test_the_first_game_explains_the_kit_a_second_after_the_ping_once`

### MIN-015 The arrows move the cursor from the wall's middle, held at its edges

The cursor starts on (8, 6) and is shown from the start. A key held does
not repeat, as the reference. There is no cancel: a game is not left
before its end.

- **Given** a game, **when** left is pressed ten times and up eight,
  **then** the cursor is on (0, 0); right and down twenty times each,
  (15, 12).
- **Given** a game, **when** cancel is pressed, **then** it goes on.

Tests: `tests/mining/mining_screen_test.gd::test_the_arrows_move_the_cursor_from_the_wall_s_middle_held_at_its_edges`

The engine's look draws an 18 × 18 frame, white edged with black, a pixel
out of the cell all round, as the reference places its cursor.

Why: the reference starts with the mouse and shows its keys' cursor only
after a first key; the engine has no mouse on any screen, so the cursor
is there from the start. Chosen by Ludovic, 2026-12-15.

Why: Better than the reference: with no image the reference shows no
cursor, and with no mouse the grid could not be read; the engine draws
its frame. Chosen by Ludovic, 2026-12-15.

### MIN-016 The view key takes the next tool, round, the dynamite once unlocked

Left Ctrl, the reference's debug key saving the wall, is not kept.

- **Given** a game, **when** the view key is pressed, **then** the mace is
  held, the `mining_tool` sound played; again, the pickaxe.
- **Given** the dynamite unlocked, **then** the tools are the pickaxe, the
  mace and the dynamite.

Tests: `tests/mining/mining_screen_test.gd::test_the_view_key_takes_the_next_tool_round_the_dynamite_once_unlocked`

### MIN-017 A blow hits the cursor's cell, its sounds in time, the keys waiting for it

The tool's sound plays; 0.10 s later `mining_reveal` if an item lies bare
under the cell; 0.07 s after, `mining_dug` if one was dug out. Keys wait
for the blow to end.

- **Given** an item under the cursor, **when** confirm is pressed, **then**
  the tool's sound, the reveal and the dug sounds in time, a key pressed
  meanwhile ignored; the blow counted for its tool.

Tests: `tests/mining/mining_screen_test.gd::test_a_blow_hits_the_cursor_s_cell_its_sounds_in_time_the_keys_waiting_for_it`

### MIN-018 A bare iron hit sounds as iron, one under earth as the tool

- **Given** an iron under the cursor, **when** it is bare and hit, **then**
  `mining_iron` plays; under earth, the tool's sound.

Tests: `tests/mining/mining_screen_test.gd::test_a_bare_iron_hit_sounds_as_iron_one_under_earth_as_the_tool`

### MIN-019 Every item dug out wins, each said and given, then the screen closes

The end is looked at on the frame after a blow, before anything else.

- **Given** a last item bared, **when** the blow ends, **then**
  `mining_win`, "Everything has been dug up!", and for each item "You
  obtain the item …", the item received by the bag as any gift (its
  jingle, a TM's or a berry's own: SND-025); the screen closes, a
  game won counted.

Tests: `tests/mining/mining_screen_test.gd::test_every_item_dug_out_wins_each_said_and_given_then_the_screen_closes`

### MIN-020 The wall's give spent, it falls, the items dug out given all the same

- **Given** a wall at 59 points, one item dug out and one not, **when** a
  mace blow reaches 61, **then** `mining_fall`, half a second later "The
  wall has collapsed!", the item dug out given, the other not; a game lost
  counted.

Tests: `tests/mining/mining_screen_test.gd::test_the_wall_s_give_spent_it_falls_its_items_dug_out_given_all_the_same`

### MIN-021 The record and the modes are kept with the game

The `mining` part of the save keeps `first_time`, `dynamite_unlocked`,
`hard_mode`, the games launched, won and lost, the items dug out and the
blows of each tool. A new game has none.

- **Given** a record, **when** the game is saved and loaded, **then** it is
  back; reset, it is a new game's.

Tests: `tests/mining/mining_service_test.gd::test_the_record_and_the_modes_are_kept_with_the_game_a_new_game_none`

### MIN-022 The pointer moves the cursor over the wall; a click hits there, a click on a tool takes it

Between blows only (feature 44). The cursor stays drawn: hover moves it,
so it is never elsewhere. A click on a tool's button takes it, its sound
and flash even if held, as the reference's.

- **Given** a game at play, **when** the pointer moves onto a cell,
  **then** the cursor is there; dragged off the wall, it holds at its
  edge; before the ping's words are read or during a blow, it stays.
- **Given** a game at play, **when** a cell is clicked, **then** the
  cursor goes there and the pickaxe hits it; a click during the blow
  hits nothing.
- **Given** the pickaxe held, **when** the mace's button is clicked twice,
  then the pickaxe's, **then** the mace, then the pickaxe, each with
  `mining_tool`; hovering a button does nothing; during a blow, a click
  takes no tool.

Tests: `tests/mining/mining_screen_test.gd::test_the_pointer_moves_the_cursor_over_the_wall_between_blows_only`,
`tests/mining/mining_screen_test.gd::test_a_click_hits_the_cell_under_it_once_a_blow_at_a_time`,
`tests/mining/mining_screen_test.gd::test_a_click_on_a_tool_s_button_takes_it_its_sound_even_if_held`
