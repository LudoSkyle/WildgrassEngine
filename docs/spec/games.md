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

### GAM-032 The pointer puts the cursor on a cell the arrows reach, a click there is confirm

Over a cell the cursor may go to (none of the bottom row's middle), the
cursor goes there at once, with the step's sound (the carry's with a
piece held), its blinking started over. A click there puts the cursor
there, then takes or lays a piece as confirm does (GAM-005). While a step
or a hand is under way, or once won, the pointer is not read. The right
button is cancel; the wheel does nothing.

- **Given** the cursor on (2, 2), **when** the pointer moves over (4, 1),
  **then** the cursor is there, the step's sound played; over the bottom
  row's (1, 5), or off the frame, it stays.
- **Given** a piece on (0, 3), **when** it is clicked, **then** the cursor
  goes there and the piece is taken 6 frames later; the pointer moved
  meanwhile changes nothing.

Tests: `tests/games/picture_puzzle_screen_test.gd::test_the_pointer_puts_the_cursor_on_a_cell_the_arrows_reach_with_a_step_s_sound`,
`tests/games/picture_puzzle_screen_test.gd::test_a_click_takes_or_lays_on_its_cell_as_confirm_the_pointer_unread_while_busy`

### GAM-033 A puzzle won and waiting for a key closes on a click anywhere

- **Given** the last piece laid, **when** the screen is clicked before
  the two seconds, **then** nothing; after them, a click off the frame
  closes it.

Tests: `tests/games/picture_puzzle_screen_test.gd::test_won_a_click_anywhere_closes_once_it_waits_for_a_key_the_pointer_unread`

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

### GAM-030 The pointer's right button leaves the machine while betting; the wheel is no key

- **Given** the machine betting, **when** the wheel turns, **then** the
  bet stays; spinning, no reel stops; **when** the right button is
  pressed while the reels turn, **then** nothing; betting, `cancel` plays
  and it closes.

Tests: `tests/games/slot_machine_screen_test.gd::test_the_right_button_leaves_while_betting_only_the_wheel_is_no_key`

## Voltorb Flip

### GAM-018 A board is drawn at its level: its Voltorbs first, four a line at most, then 24 points

As the reference: the places shuffled; each takes a Voltorb, up to
`5 + 2 × level`, while its column and its row hold fewer than 4, else is
worth 1; then the points left to 24 go one at a time to the first card of
the order still under 3, a card worth 2 taking one only by the level's
chance (0, 50, 60, 60, 70, 70 percent). Where no card takes a point the
reference fails; the order is gone through again.
Why: Better than the reference: a board is always drawn.

- **Given** a level, **when** a board is drawn, **then** it holds
  `5 + 2 × level` Voltorbs at most, never 5 in a line, its points summing
  24; one seed draws one board.
- **Given** no chance of a 3, **when** the points are spread, **then** no
  card is worth 3; at 100, the first cards are.

Tests: `tests/games/voltorb_flip_board_test.gd::test_a_board_holds_its_level_s_voltorbs_and_24_points_four_voltorbs_a_line_at_most`,
`tests/games/voltorb_flip_board_test.gd::test_one_seed_draws_one_board`,
`tests/games/voltorb_flip_board_test.gd::test_the_places_are_shuffled_any_order_drawn_one_keeping_its_place_too`,
`tests/games/voltorb_flip_board_test.gd::test_a_card_worth_2_takes_a_third_point_by_its_level_s_chance`,
`tests/games/voltorb_flip_board_test.gd::test_no_card_taking_a_point_the_order_is_gone_through_again`

### GAM-019 Each column and row tells its points and its Voltorbs

A card's place is its column times 5 plus its row. The product of the
cards shown is 0 with none worth points shown; the round is won once it
equals the whole board's.

- **Given** a board, **when** its lines are read, **then** each column and
  row sums its points and counts its Voltorbs.

Tests: `tests/games/voltorb_flip_board_test.gd::test_lines_tell_their_points_and_voltorbs_a_card_s_place_is_its_column_then_row`,
`tests/games/voltorb_flip_board_test.gd::test_the_product_of_the_points_shown_is_0_without_one_1_for_cards_worth_1`

### GAM-020 Opened, the game welcomes, then asks to play at its level, from 1: play, info or leave

The level is 1 each time the game opens, the board veiled while asked.
Play turns the cards face down, then deals the level's board and unveils
it, a frame each; info asks for the rules, the clues or the memo, said
until back; leave or cancel closes. The coins are the story value given
(`coins` unless given).

- **Given** the game opened, **when** the welcome is read, **then** "Play
  Voltorb Flip at level 1?", with Play, Info and Leave.
- **Given** a round ended, **when** Play is chosen, **then** the cards turn
  down in 16 frames, then the new board is dealt.

Tests: `tests/games/voltorb_flip_screen_test.gd::test_it_opens_veiled_welcomes_then_asks_to_play_at_level_1`,
`tests/games/voltorb_flip_screen_test.gd::test_info_says_the_rules_clues_and_memo_then_back_asks_to_play`,
`tests/games/voltorb_flip_screen_test.gd::test_play_deals_a_board_of_its_level_unveiled_two_frames_later`,
`tests/games/voltorb_flip_screen_test.gd::test_a_new_round_turns_the_cards_down_then_deals_at_the_level`,
`tests/games/voltorb_flip_screen_test.gd::test_the_coins_are_the_story_value_given`

### GAM-021 The cursor moves a cell every 10 frames while a direction is held, right first

A step takes 9 frames, no key read meanwhile; right comes before left,
down and up. Column 5 is the memo, row 5 the quit button: left or right
from it go to the board's corner or the memo's last row. No sound plays;
every key is taken quietly, none going again.

- **Given** right held, **when** 10 frames pass, **then** the cursor is
  one cell on; right and down held, it goes right.

Tests: `tests/games/voltorb_flip_screen_test.gd::test_the_cursor_moves_a_cell_a_step_in_9_frames_held_every_10_silently`,
`tests/games/voltorb_flip_screen_test.gd::test_the_cursor_reaches_the_memo_and_the_quit_button_and_stops_at_the_edges`,
`tests/games/voltorb_flip_screen_test.gd::test_keys_are_taken_quietly_none_going_again`

### GAM-022 Confirm turns a card up in 16 frames; its points play, then multiply the round's coins in 20

The face changes at the 9th frame. Once turned, its points play for 25
frames, `voltorb_points` first; the round's coins, 1 from the first card,
roll to the product in 20 frames, landing on it.
Why: Better than the reference: its steps added up went past the value
(0 to 24 gave 25).
A card face up does nothing.

- **Given** a card worth 3 turned first, **when** its turn and effect end,
  **then** the round's coins roll from 1 to 3.

Tests: `tests/games/voltorb_flip_screen_test.gd::test_a_card_turns_up_in_16_frames_its_face_at_the_9th`,
`tests/games/voltorb_flip_screen_test.gd::test_a_card_s_points_play_for_25_frames_then_multiply_the_round_s_coins_in_20`,
`tests/games/voltorb_flip_screen_test.gd::test_a_card_worth_1_leaves_the_coins_at_1_the_round_s_first`,
`tests/games/voltorb_flip_screen_test.gd::test_confirm_on_a_card_face_up_does_nothing`

### GAM-023 A Voltorb loses the round: the blast, 40 frames, its sound, every card up, 120 frames

The blast lasts 43 frames, the music remembered and fading in 0.5 s at
its 2nd, `voltorb_blast` at its 13th. Then `voltorb_lost`, the round's
coins rolling to 0, every card turned up without effect, the lost line,
the level down, the music back. The level goes down to the cards worth
points turned, if fewer, never under 1, said only when it drops.
Why: Better than the reference: it counted the Voltorb turned too.

- **Given** level 4 and two cards worth points turned, **when** a Voltorb
  is turned, **then** the level goes to 2, said.
- **Given** a Voltorb turned first at level 1, **when** the round is lost,
  **then** the level stays 1, unsaid.

Tests: `tests/games/voltorb_flip_screen_test.gd::test_a_voltorb_blasts_then_the_round_is_lost_the_level_down_to_the_cards_turned`,
`tests/games/voltorb_flip_screen_test.gd::test_a_voltorb_first_leaves_the_level_at_1_said_only_when_it_drops`

### GAM-024 A card whose column and row hide 5 Voltorbs comes after the suspense

The music remembered and fading in 0.5 s, 20 frames, `voltorb_suspense`,
200 frames; then the card turns, the music back.

- **Given** a card whose lines hide 6 Voltorbs, **when** it is confirmed,
  **then** it turns once the suspense ends; a Voltorb loses, points play
  on.

Tests: `tests/games/voltorb_flip_screen_test.gd::test_a_card_whose_lines_hide_5_voltorbs_comes_after_the_suspense`,
`tests/games/voltorb_flip_screen_test.gd::test_a_card_worth_points_after_the_suspense_plays_on`

### GAM-025 Every card worth 2 or 3 turned wins: the coins paid, every card up, the level up to 5

`voltorb_won` plays with the won lines; the coins roll up by the round's
in 20 frames, the round's to 0 in 20, every card turns up, and the level
goes up, said, never over 5.

- **Given** 100 coins and a round of 6, **when** its last card worth 2 or 3
  is turned, **then** 106 coins, level 2.

Tests: `tests/games/voltorb_flip_screen_test.gd::test_every_card_worth_2_or_3_turned_the_round_is_won_paid_and_the_level_up`,
`tests/games/voltorb_flip_screen_test.gd::test_the_level_goes_up_to_5_at_most`

### GAM-026 Cancel or the quit button asks to quit: yes pockets the round's coins, the level down as when lost

No plays on. Yes says the coins pocketed, rolls them up, turns every card
up, and sets the level as a Voltorb does (GAM-023).
Why: Better than the reference: it put the level back to 1.

- **Given** level 3 and one card worth 3 turned, **when** the player
  quits, **then** 3 coins pocketed, level 1, said.
- **Given** level 2 and two cards turned, **when** the player quits,
  **then** level 2, unsaid.

Tests: `tests/games/voltorb_flip_screen_test.gd::test_cancel_asks_to_quit_yes_pockets_the_round_s_coins_the_level_down_to_the_cards_turned`,
`tests/games/voltorb_flip_screen_test.gd::test_quitting_keeps_the_level_when_as_many_cards_were_turned`,
`tests/games/voltorb_flip_screen_test.gd::test_no_to_quitting_plays_on`

### GAM-027 The memo marks the cards face down with its four marks; its last row puts it away

Confirm on one of the memo's first four rows chooses its mark; on a card
face down, it then sets the mark or takes it off, the card left down. A
card turned up loses its marks; one face up takes none.

- **Given** the third mark chosen, **when** a card face down is confirmed
  twice, **then** its mark is set, then off.

Tests: `tests/games/voltorb_flip_screen_test.gd::test_the_memo_marks_cards_face_down_its_last_row_puts_it_away`,
`tests/games/voltorb_flip_screen_test.gd::test_the_memo_marks_no_card_face_up_and_cancel_asks_to_quit_while_marking`

### GAM-028 The screen shows as it stands before each question, the veil over the board as it asks to play

- **Given** a round ended, **when** the game asks to play again, **then**
  the veil is shown while the question is.

Tests: `tests/studio/voltorb_flip_look_test.gd::test_the_board_lies_under_it_all_the_veil_over_it_all_while_asking_to_play`

### GAM-029 Once a message ends, the directions are held as they stand

As the reference reads them each frame: one pressed during the message
and still held moves the cursor; one let go is no longer held.

- **Given** right pressed while the game asks to quit, **when** No is
  chosen, **then** the cursor moves right that frame.

Tests: `tests/games/voltorb_flip_screen_test.gd::test_a_direction_held_when_a_message_ends_moves_the_cursor_as_the_reference_reads_it`,
`tests/games/voltorb_flip_screen_test.gd::test_a_direction_let_go_during_a_message_is_no_longer_held`

### GAM-031 The pointer puts the cursor on a card, a memo row or quit; a click does confirm there, read with the keys

While a round is played (feature 44): the cursor goes there at once, no
glide, so a click just after is not lost. A click is read as the keys
are, as the reference's: lost while the board holds the frame. The
right button is cancel; the wheel is no key.

- **Given** a round at play, **when** the pointer moves onto a card, a
  memo row and quit, **then** the cursor is on each at once; gliding at
  a key, it lands under the pointer.
- **Given** the game asking to quit, **when** the pointer moves or
  clicks, **then** nothing, even once No plays on.
- **Given** a round at play, **when** a card is clicked, **then** it
  turns up; one clicked while it turns, not; a memo row clicked chooses
  its mark, a card then marked, the fifth row puts it away; quit clicked
  asks to quit.
- **Given** a round at play, **when** the wheel turns, **then** the
  cursor stays; **when** the right button is pressed, **then** the game
  asks to quit.

Tests: `tests/games/voltorb_flip_screen_test.gd::test_the_pointer_moves_the_cursor_at_once_onto_a_card_a_memo_row_or_quit`,
`tests/games/voltorb_flip_screen_test.gd::test_a_click_does_what_confirm_does_there_lost_while_the_board_holds`,
`tests/games/voltorb_flip_screen_test.gd::test_the_right_button_asks_to_quit_the_wheel_is_no_key`
