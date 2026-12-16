# Games

This page states what the engine does for its small games today (the
picture puzzle, the slot machine), and why where it differs from the reference. How to use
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

## The slot machine

### GAM-010 Each reel is the seven symbols shuffled once as it opens; the bet starts at 1

As the reference: three reels, each the seven symbols in an order drawn
as the machine opens; each still on its first three symbols; the bet 1;
the coins shown as the story value holding them (`coins` unless given).

- **Given** a machine opened twice with one seed, **when** its reels are
  read, **then** each holds the seven symbols, in the same order both
  times; the bet is 1.
- **Given** the coins held in `variable_41`, **when** a bet is paid,
  **then** that value pays it, `coins` untouched.

Tests: `tests/games/slot_machine_screen_test.gd::test_each_reel_is_its_seven_symbols_shuffled_all_still_the_bet_1_the_coins_shown`,
`tests/games/slot_machine_screen_test.gd::test_the_coins_are_the_story_value_given`,
`tests/games/slot_machine_screen_test.gd::test_a_reel_may_keep_a_symbol_in_its_place_as_any_order_is_drawn`

### GAM-011 Up and down set the bet from 1 to 3, round, held or not

The bet's number shows at once; each change plays `cursor`. Only up and
down go again while held, and only while betting. Every key is taken
quietly: the engine's key sound plays for none.

- **Given** the bet 1, **when** up is pressed three times, **then** 2, 3,
  then 1; down, 3.

Tests: `tests/games/slot_machine_screen_test.gd::test_the_bet_goes_up_and_down_from_1_to_3_round_its_number_shown_at_once`,
`tests/games/slot_machine_screen_test.gd::test_every_key_is_taken_quietly`

### GAM-012 Confirm pays the bet and spins the reels; a bet the coins cannot pay sounds the buzzer

Paid, `confirm` plays and the coins shown roll down to the coins left.

- **Given** 100 coins and a bet of 3, **when** confirm is pressed, **then**
  97 coins, the reels turning.
- **Given** 2 coins and a bet of 3, **when** confirm is pressed, **then**
  `buzzer`, nothing paid.

Tests: `tests/games/slot_machine_screen_test.gd::test_confirm_pays_the_bet_and_spins_the_reels_the_coins_rolling_down`,
`tests/games/slot_machine_screen_test.gd::test_a_bet_the_coins_cannot_pay_sounds_the_buzzer_only`

### GAM-013 The reels turn `speed` pixels a frame; left, up and right stop the first, second and third

A reel stopped goes on down to its next symbol, `speed` pixels a frame at
most. Each stop plays `cursor`; a reel already stopped, cancel and
confirm do nothing while the reels turn.

- **Given** reels turning 3 pixels a frame, **when** left is pressed after
  4 frames, **then** the first reel stops 22 pixels after its start, 4
  frames later; the others turn on.

Tests: `tests/games/slot_machine_screen_test.gd::test_the_reels_turn_at_their_speed_and_stop_on_the_next_symbol_down`,
`tests/games/slot_machine_screen_test.gd::test_left_up_and_right_stop_the_first_second_and_third_reel_each_once`

### GAM-014 A bet of 1 plays the middle row, 2 the three rows, 3 the diagonals too

- **Given** a full row of the fifth symbol at the top, **when** 1 then 2
  coins are bet, **then** 0, then 6; a full diagonal pays at 3 only.

Tests: `tests/games/slot_machine_screen_test.gd::test_a_bet_of_2_plays_the_three_rows_of_3_the_diagonals_too`

### GAM-015 The rows played pay their best: a full row its symbol's, else one cherry 2, two 4, mixed sevens 90

As the reference's: a full row of the second symbol pays 3, the third
300, the fourth 12, the fifth 6, the seventh 300; of the first, the reels
spin again for free unless another full row pays; of the sixth, the cherry,
nothing. Without a full row, a row of one cherry pays 2, of two 4, of two
of one seven and one of the other 90.

- **Given** a full row of cherries, **when** it is paid, **then** 0.
- **Given** a full row of the first symbol and one of the fourth, **when**
  2 coins are bet, **then** 12; alone, a free spin.
- **Given** a machine whose pays are changed, **when** its rows are paid,
  **then** its own pays count: a full row without a pay pays nothing, and
  each row's best is kept.

Tests: `tests/games/slot_machine_screen_test.gd::test_a_full_row_pays_its_symbol_s_a_full_row_of_cherries_nothing`,
`tests/games/slot_machine_screen_test.gd::test_without_a_full_row_one_cherry_pays_2_two_4_mixed_sevens_90`,
`tests/games/slot_machine_screen_test.gd::test_a_full_row_of_the_first_symbol_spins_again_unless_another_full_row_pays`,
`tests/games/slot_machine_screen_test.gd::test_a_free_spin_sets_the_reels_turning_again_no_coin_paid`,
`tests/games/slot_machine_screen_test.gd::test_a_row_pays_its_best_by_the_machine_s_own_pays`

### GAM-016 The last reel stopped pays at once: the win shown, rolling back to the bet, the coins rolling up

The numbers roll 3 a frame; the bet may be paid again once every reel is
still and both numbers are.

- **Given** 300 won on a bet of 2, **when** the third reel stops, **then**
  300 shown, rolling to 2 in 100 frames, the coins to theirs; the next
  frame, a bet may be paid. Nothing won shows 0.

Tests: `tests/games/slot_machine_screen_test.gd::test_the_last_reel_stopped_pays_the_win_shown_then_rolling_back_to_the_bet`,
`tests/games/slot_machine_screen_test.gd::test_nothing_won_shows_0_rolling_back_to_the_bet`,
`tests/games/slot_machine_screen_test.gd::test_a_bet_waits_for_both_numbers_still`,
`tests/games/slot_machine_screen_test.gd::test_a_bet_waits_for_every_reel_still`

### GAM-017 No coin left, the machine closes; cancel or the quit button leaves while betting

- **Given** the last coin lost, **when** the numbers are still, **then** the
  machine closes the next frame; opened without a coin, at once.
- **Given** the reels turning, **when** the quit button is clicked,
  **then** nothing; betting, `cancel` plays and it closes; cancel too.

Tests: `tests/games/slot_machine_screen_test.gd::test_the_last_coin_lost_the_machine_closes_once_the_numbers_are_still`,
`tests/games/slot_machine_screen_test.gd::test_opened_without_coins_it_closes_at_once`,
`tests/games/slot_machine_screen_test.gd::test_cancel_or_the_quit_button_leaves_while_betting_only`
