# Games

This page states what the engine does for its small games today (the
picture puzzle), and why where it differs from the reference. How to use
them: the wiki's [Set up a picture puzzle](../wiki/Set-up-a-picture-puzzle.md).
Studio's words for them are on [Studio layer](studio.md).

## The picture puzzle

### GAM-001 The pieces are scattered on the frame's edge in turn, a side drawn then its cell

As the reference: the picture is cut into 4 × 4 pieces, laid on a 6 × 6
frame whose middle is their place. Each piece in turn goes on a free cell
of the left column, the right column or the top row between them, the
side drawn first, then the cell in it, again until the cell is free: the
16 pieces fill the edge but its bottom row, in an order drawn anew each
time.

- **Given** a puzzle opened, **when** its cells are read, **then** the 16
  pieces lie on the two side columns and the top row, each on its own
  cell; piece 0 on the cell of the first two draws.
- **Given** two puzzles opened without a random number generator, **when**
  their pieces are read, **then** they lie in different orders.

Tests: `tests/games/picture_puzzle_screen_test.gd::test_the_pieces_fill_the_frame_s_edge_but_its_bottom_row_each_on_its_own_cell`,
`tests/games/picture_puzzle_screen_test.gd::test_each_piece_in_turn_goes_on_the_side_drawn_then_its_cell_drawn`,
`tests/games/picture_puzzle_screen_test.gd::test_without_a_random_the_pieces_are_scattered_anew_each_time`

### GAM-002 A piece's place is its square of the picture, the puzzle solved with every piece on its own

Piece `i` is the picture's square of column `i / 4` and row `i % 4`;
its place is the frame's cell one right and one down of it.

- **Given** every piece on its place, **when** the puzzle is checked,
  **then** it is solved; with one piece missing, two swapped, or one on
  the edge, it is not.

Tests: `tests/games/picture_puzzle_screen_test.gd::test_a_piece_s_place_is_its_column_then_row_of_the_picture_inside_the_frame`,
`tests/games/picture_puzzle_screen_test.gd::test_the_puzzle_is_solved_with_every_piece_on_its_place_only`

### GAM-003 The cursor steps down to the bottom row from the side columns only, and never along it

As the reference: the cursor starts on the top left cell and stays on the
frame; down to the bottom row only from the left or right column; left or
right never from the bottom row. A key held does not repeat, and no key
plays the engine's key sound.

- **Given** the cursor on (2, 4), **when** down is pressed, **then** it
  stays, silent; from (0, 4), it goes down.
- **Given** the cursor on (0, 5), **when** right is pressed, **then** it
  stays.

Tests: `tests/games/picture_puzzle_screen_test.gd::test_the_cursor_steps_as_the_reference_s_down_to_the_bottom_row_from_the_sides_only`,
`tests/games/picture_puzzle_screen_test.gd::test_a_step_barred_does_nothing`,
`tests/games/picture_puzzle_screen_test.gd::test_no_key_repeats_held_none_sounds_the_engine_s_key_sound`

### GAM-004 A step sounds at once and moves the cursor 7 frames later, no key read meanwhile

The step's sound is `puzzle_step` without a piece, `puzzle_carry` with
one; the cursor, and the piece held, are on the new cell once the 7 frames
are over. Keys pressed during them are not read.

- **Given** the cursor on (2, 2), **when** right is pressed, then down and
  cancel within 6 frames, **then** `puzzle_step` plays once, the cursor
  is on (3, 2) after the 7th frame, and the puzzle is still open.

Tests: `tests/games/picture_puzzle_screen_test.gd::test_a_step_sounds_at_once_then_moves_the_cursor_after_7_frames_keys_unread_meanwhile`

### GAM-005 Confirm takes the piece under the cursor, silently, or lays the one held on an empty cell, each 6 frames later

A piece is taken with no sound, as the reference's; laid, `puzzle_lay`
plays. Confirm on an empty cell with no piece held, or on a full cell
with one, does nothing.

- **Given** a piece on the cursor's cell, **when** confirm is pressed,
  **then** after 6 frames it is held, its cell empty, no sound played.
- **Given** a piece held over an empty cell, **when** confirm is pressed,
  **then** after 6 frames it lies there and `puzzle_lay` plays; over a
  full cell, it stays held.

Tests: `tests/games/picture_puzzle_screen_test.gd::test_a_piece_is_taken_after_6_frames_silently_carried_then_laid_with_its_sound`,
`tests/games/picture_puzzle_screen_test.gd::test_confirm_takes_nothing_from_an_empty_cell_nor_lays_on_a_full_one`

### GAM-006 The cursor blinks while no piece is held: hidden from the 20th frame, shown again at the 41st

A step without a piece, or a piece taken, shows the cursor and starts the
blinking over; it stops while a piece is held, during a wait, and once the
puzzle is won.

- **Given** no piece held, **when** 20 frames pass, **then** the cursor is
  hidden; 21 more, shown.
- **Given** a piece held, **when** a second passes, **then** the cursor
  stays shown.

Tests: `tests/games/picture_puzzle_screen_test.gd::test_the_cursor_blinks_without_a_piece_hidden_at_the_20th_frame_shown_at_the_41st`,
`tests/games/picture_puzzle_screen_test.gd::test_a_step_shows_the_cursor_again_and_starts_its_blinking_over`,
`tests/games/picture_puzzle_screen_test.gd::test_a_piece_taken_shows_the_cursor_which_stops_blinking_until_it_is_laid`,
`tests/games/picture_puzzle_screen_test.gd::test_the_cursor_does_not_blink_while_waiting`

### GAM-007 The last piece laid on its place wins: the jingle, two seconds, then confirm or cancel closes

`puzzle_won` plays as the piece is laid; for 120 frames no key is read;
then confirm or cancel closes the puzzle, `won` on.

- **Given** every piece placed but the one held over its place, **when**
  it is laid, **then** `puzzle_lay` and `puzzle_won` play, and a key
  closes the puzzle only after 120 frames.
- **Given** that piece laid elsewhere, **when** it is laid, **then** the
  puzzle goes on.

Tests: `tests/games/picture_puzzle_screen_test.gd::test_the_last_piece_laid_wins_its_jingle_then_two_seconds_then_a_key_closes`,
`tests/games/picture_puzzle_screen_test.gd::test_a_piece_laid_off_its_place_does_not_win`

### GAM-008 Cancel gives the puzzle up at once

- **Given** a puzzle open, **when** cancel is pressed, **then** it closes,
  `won` off, no sound played.

Tests: `tests/games/picture_puzzle_screen_test.gd::test_cancel_gives_up_at_once`

### GAM-009 The picture is a texture, or a picture's file imported or not

- **Given** a picture's path, **when** the puzzle opens, **then** it reads
  the imported resource or the file itself; no picture, or a missing one,
  draws no pieces.

Tests: `tests/games/picture_puzzle_screen_test.gd::test_the_picture_is_a_texture_or_a_picture_s_file_none_without`
