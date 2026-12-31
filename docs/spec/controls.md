# Controls

This page states what the engine does for the controls: the joypad every
game gets, the player's own keys, the controls screen and the mouse, and why where it
differs from the reference. How to change
them: the wiki's [Change the controls](../wiki/Change-the-controls.md).

## The joypad

### CTL-001 Every game gets Studio's joypad buttons on the actions the engine reads

As the engine starts, A is `ui_accept`, B `ui_cancel` and `run`, X
`ui_focus_next` and `menu`, Y `ui_focus_prev`, START `menu`; the shoulders
are `button_l` and `button_r`, the triggers `button_l2` and `button_r2`;
the pad's directions and the left stick move. Added before an import
module's keys.

- **Given** a game with Godot's own actions, **when** the engine has
  started, **then** the pad's A, B, X and Y press
  confirm, cancel, `ui_focus_next` and `ui_focus_prev`; X and START press
  `menu`, B `run`, the shoulders and the triggers the four L and R
  actions; up is the pad's up and the stick up, each once.

Tests: `tests/controls/pad_defaults_test.gd::test_every_game_gets_studio_s_joypad_buttons`

Why: Godot's `ui_accept` and `ui_cancel` have no pad button, so only a
game made from a Studio project could be played with a joypad. The
reference's START shares R2's button and never fires; the engine's is the
menu's.

### CTL-002 An action the game lacks is made, with the keys it had before

`menu` gets Escape, `run` Shift (`ui_cancel`'s key, and the wiki's for
running); the four L and R actions no key. Each is made with a dead zone
of 0.2.

- **Given** no `menu`, `run` or `button_l` action, **when** the buttons
  are added, **then** the three are made: `menu` with Escape, X and START,
  `run` with Shift, `button_l` with no key; taken back, they are gone.

Tests: `tests/controls/pad_defaults_test.gd::test_an_action_the_game_lacks_is_made_with_the_keys_of_before`

### CTL-003 A game's own buttons are kept, none added twice

An action gets only the engine's buttons it lacks: a button already
there, or a stick pushed the same way, is not added again.

- **Given** cancel with the pad's Y, **then** it keeps Y and gets B;
  **given** cancel with B, **then** it gets nothing more.
- **Given** the stick up at 0.8, **then** the stick up is there and the
  stick down is not; B is not A.
- **Given** the buttons added, **when** added again, **then** nothing is
  made or added.

Tests: `tests/controls/pad_defaults_test.gd::test_a_game_s_own_buttons_are_kept_and_none_added_twice`

### CTL-004 The `controls` config's `joypad` false adds no button

True by default.

- **Given** no `menu` action, **when** the engine installs its buttons
  with `joypad` false, **then** no action is made and nothing is added;
  with it true, `menu` is made.

Tests: `tests/controls/pad_defaults_test.gd::test_a_game_that_wants_no_joypad_gets_none`

Why: a game that sets its own Input Map, pad included, keeps it as it is.

### CTL-005 The map's menu has its own action, the PC's keys the shoulders and triggers

The `movement` config's `menu` is `menu`, not `ui_cancel`: B cancels and
runs, it does not open the menu. The `boxes` config's `switch_view`,
`switch_mode`, `previous_battle` and `next_battle` are R2, L2, L and R,
as Studio's.

- **Given** a game that sets no `movement` or `boxes` config, **when**
  they are read, **then** the map's menu is `menu`; the PC's next view is
  `button_r2`, its next way of choosing `button_l2`, its battle boxes
  `button_l` and `button_r`.

Tests: `tests/controls/pad_defaults_test.gd::test_the_map_s_menu_and_the_pc_s_keys_are_the_joypad_s`

Why: with B on `ui_cancel`, a pad would open the menu with the run
button. The keyboard keeps Escape, which `menu` has.

## The player's controls

### CTL-006 A row per action of the `controls` config, four key cells and a pad cell

A row whose action the input map lacks is not shown. The key cells are
the action's first keys pressed alone; the pad cell its first pad button,
or a trigger or right stick pushed one way. A key with a modifier held,
keys past the fourth and the left stick are never shown, and always kept.
The default rows: confirm, cancel, the four directions, run, menu, X, Y,
L, R, L2, R2; confirm, cancel and the directions are `needed`.

- **Given** an action with Enter, C, Ctrl+S, the stick up and the pad's A,
  **when** its row is read, **then** its cells are Enter, C, two empty and
  A; a row of a missing action is not shown; the left stick is no pad cell,
  a trigger is ("RT").

Tests: `tests/controls/controls_test.gd::test_a_row_shows_four_key_cells_and_a_pad_cell`

Why: the reference shows four keys and one pad button per row (the owner's
choice, 19/12, every action the game reads); the left stick moves as the
reference's whatever the pad cell holds.

### CTL-007 A cell changed changes the input map at once, the keys filling the cells from the first

The same key in another cell of the row leaves it. What no cell shows is
kept.

- **Given** Enter and C, **when** Space goes in the third cell and Y in the
  pad cell, **then** Space and Y press the action, A no longer does, Ctrl+S
  and the stick still do; **when** Enter goes in the fourth, **then** the
  cells are C, Space, Enter, empty.

Tests: `tests/controls/controls_test.gd::test_a_cell_changed_changes_the_input_map_at_once_what_no_cell_shows_kept`

Why: Godot's input map keeps no empty place between two keys.

### CTL-008 The same input is a key by its place, a pad button, an axis pushed the same way

A side counts for Shift, Ctrl and Alt only when both keys have one.

- **Given** left Shift, **when** compared, **then** it is Shift and not
  right Shift; C by its code is C by its place; a trigger at 0.7 is the
  trigger; the right stick left is not right.

Tests: `tests/controls/controls_test.gd::test_same_is_a_key_by_its_place_a_button_an_axis_pushed_the_same_way`

### CTL-009 A key cell takes a key pressed, the pad cell a button or an axis pushed past half

A key held (its echo), a key let go and a pad button are no key cell's;
a key is no pad cell's.

- **Given** a key cell waiting, **when** C is pressed, **then** it takes
  it; its echo, no; **given** the pad cell, **then** a button and a
  trigger at 0.6 are taken, at 0.3 not.

Tests: `tests/controls/controls_test.gd::test_a_cell_takes_a_key_pressed_or_a_button_or_an_axis_pushed_past_half`

Why: better than the reference, which takes some sixty keys and drops
the rest, keypad Enter and Menu among its own defaults.

### CTL-010 A key other rows have is found; a needed action never loses its last input

Every row that has it, in the rows' order: a key may be several actions'
(Studio's X key opens the map's menu too).

- **Given** X on Back, **then** Back has it, for any other row; X on Extra
  too, **then** Back and Extra; **when** it is taken from Back, which
  keeps B, **then** Back's cells are B alone; B is then its last, and Back
  is needed; a row not needed may lose its last.

Tests: `tests/controls/controls_test.gd::test_a_key_another_row_has_is_found_and_taken_unless_it_is_its_last`

Why: a player must never be left without confirm, cancel or a direction.

### CTL-011 The changes are kept with the options, read again at start; an unknown row is dropped

Under `controls` in `options.json`: only the actions changed, their
cells. Not in a save: one set for every save slot, as the reference's.
Read after the game's, the engine's and an import module's keys.

- **Given** right Shift and the left trigger on Back, **when** kept,
  **then** only Back is written; **when** read again after a reset,
  **then** Back is X, Shift, LT, and B no longer presses it; a kept row the
  game no longer has is dropped, logged.

Tests: `tests/controls/controls_test.gd::test_kept_with_the_options_and_read_again_unknown_rows_dropped`

### CTL-012 Reset puts back every default and forgets the kept changes

The defaults are the actions' events before the player's changes.

- **Given** Q on Go and X taken from Back, **when** reset, **then** both
  are as they were, Ctrl+S kept, nothing stored.

Tests: `tests/controls/controls_test.gd::test_reset_puts_back_every_default_and_forgets_the_kept_changes`

## The controls screen

### CTL-013 A row per action, its cells, then Reset; the cursor is on a cell

Up and down change row, round the rows and Reset, the cell kept; left and
right change cell and stop at the ends. The description is the row's.

- **Given** Go and Back, **when** the screen opens, **then** Go Enter … A,
  Back X Backspace, Reset; left stays on the first cell, right stops on the
  pad cell; up from Go is Reset.

Tests: `tests/controls/controls_screen_test.gd::test_a_row_per_action_its_cells_then_reset_the_cursor_on_a_cell`

Why: the reference enters a row, then its cells; one step is enough.

### CTL-014 Confirm on a cell waits for a key and puts it there; kept as the screen closes

"Press a key" shows meanwhile.

- **Given** Go's second cell, **when** confirm, then Space, **then** Space
  is there and presses Go; closed, the options file keeps Go.

Tests: `tests/controls/controls_screen_test.gd::test_confirm_waits_for_a_key_and_puts_it_in_the_cell_kept_as_it_closes`

### CTL-015 A key another row has asks; Yes moves it, No keeps both

- **Given** X on Back, **when** X is pressed for Go, **then** "This key is
  already assigned to 'Back'. Use it anyway?"; No keeps both; Yes puts X in
  Go's cell and takes it from Back.

Tests: `tests/controls/controls_screen_test.gd::test_a_key_another_row_has_asks_no_keeps_it_yes_moves_it`

Why: the owner's choice (19/12): the reference refuses; the player is asked
instead.

### CTL-020 A key two rows have asks once, naming both; Yes takes it from both

- **Given** X on Back and on More, **when** X is pressed for Go, **then**
  "This key is already assigned to 'Back, More'. Use it anyway?"; Yes puts
  X in Go's cell, and neither Back nor More keeps it.

Tests: `tests/controls/controls_screen_test.gd::test_a_key_two_rows_have_asks_once_naming_both_and_leaves_both`

Why: a key left on the other row would press both actions.

### CTL-016 A key a needed action would lose its last of is refused, said

- **Given** Go with Enter alone, **when** Enter is pressed for Back,
  **then** "Go needs at least one key." and nothing changes.

Tests: `tests/controls/controls_screen_test.gd::test_a_key_a_needed_action_would_lose_its_last_of_is_refused`

### CTL-017 Escape on a key cell asks whether to cancel or use it; on the pad cell it cancels

As the reference's: Escape is a key like any other.

- **Given** a key cell waiting, **when** Escape, **then** "Do you want to
  cancel or use this key?"; Cancel leaves the cell, Use key puts Escape
  there; **given** the pad cell waiting, **then** Escape stops waiting.

Tests: `tests/controls/controls_screen_test.gd::test_escape_on_a_key_cell_asks_and_cancels_the_pad_cell`

### CTL-018 The pad cell takes a pad button; with no joypad plugged in, it says so

- **Given** no joypad, **when** confirm on the pad cell, **then** "No
  joypad connected."; **given** one, **then** a key is not taken and Y is.

Tests: `tests/controls/controls_screen_test.gd::test_the_pad_cell_takes_a_button_and_says_so_with_no_joypad`

### CTL-019 Confirm on Reset asks, then puts back every default

- **Given** Q on Back, **when** confirm on Reset and Yes, **then** "Put
  back the default controls?", then Back is X, Backspace.

Tests: `tests/controls/controls_screen_test.gd::test_reset_asks_then_puts_back_every_default`

### CTL-031 The pointer puts the cursor on a cell, a click waits for a key there; the wheel goes through the rows

Every look the same (CTL-029, CTL-030); the engine's list is a `Tree`,
its cells read by the helper's `listen_cells()`. The pointer moving over
a cell puts the cursor there with its sound; over a row's name, the row,
its cell kept; over Reset, Reset, which has no cell. A click on a cell
acts as confirm, with its sound: it waits for a key there (the pad cell
as confirm does, CTL-018); a click on a name only points at the row,
but on Reset's it asks Reset. Nothing past the rows or the cells, while
a key is awaited, a question asked, nor once closed. The right button is
cancel: it closes the screen, and while a key is awaited it stops
waiting, on every cell. The wheel goes up and down the rows.

- **Given** the controls, **when** the pointer moves over Back's third
  key cell twice, **then** the cursor there, one cursor sound; over Go's
  name, Go, the third cell kept; a click on Back's name, Back, waiting
  for nothing.
- **Given** a click on Go's first cell, **then** "Press a key", the
  confirm sound; the pointer moves nothing; the right button stops
  waiting, Go's cells as they were; the wheel down, then up, Back, then
  Go.
- **Given** a click on Reset, **then** "Put back the default
  controls?"; the right button then closes the screen.

Tests: `tests/controls/controls_screen_test.gd::test_the_pointer_puts_the_cursor_on_a_cell_a_click_waits_for_a_key`,
`tests/controls/controls_screen_test.gd::test_a_click_on_reset_asks_it_meanwhile_the_pointer_moves_nothing`

Why: the right button cannot be a key here, as the keyboard's cancel
key can: a key cell takes any key, Escape asks first.

## Studio's look

`WgStudioControlsScreen` (`studio/look/studio_controls_screen.tscn`):
the engine's screen drawn as the reference draws it, on 320 × 240, every
number read from the reference's code.

### CTL-021 The frame, its columns and a row per action, as the reference draws them

The header `key_binding/overlay_<language>` at the top left, the frame
`key_binding/cadre` at (3, 48); in it the columns' words at x 12, 72 and
208 on its top line, colour 9; eight rows shown, from y 26, 16 apart: the
name at x 12, the description at x 72 cut where the keys start, four key
pictures from x 208 and the pad's at x 272, 16 apart. A key's picture is
its cell of `pokedex/key_short`, a pad's of `pokedex/key_short_xbox`; an
empty cell is the blank one. No Reset row.

- **Given** ten rows, Go with Enter and the pad's A, Back with X and F5,
  **when** the screen opens, **then** the header, the frame and its words
  stand there; Go shows Enter, three blank keys, A; Back X, F5 blank, the
  blank pad; ten lines.

Tests: `tests/studio/controls_look_test.gd::test_the_frame_its_columns_and_a_row_per_action_as_the_reference_draws_them`

### CTL-022 The selectors follow the cursor; the list scrolls; up and down go round without Reset

The blue selector on the row at (11, row's top + 1), the red one on the
cell at (209 + 16 × cell, the same); the list scrolled as the reference's
options scroll theirs, the cursor's row the fourth shown where it can be.

- **Given** ten rows, **when** right then down, **then** the selectors at
  (11, 17) and (225, 17); down to the fifth row, the list scrolled one
  row; up from the first, the last row, the list scrolled two; down from
  it, the first; with no row shown, confirm does nothing.

Tests: `tests/studio/controls_look_test.gd::test_the_selectors_follow_the_cursor_and_the_list_scrolls_round_without_reset`, `tests/studio/controls_look_test.gd::test_with_no_row_shown_confirm_does_nothing`

Why: the reference's frame holds eight rows; a Studio project has
fourteen actions (the owner's choice, 20/12: a list that scrolls).

### CTL-038 The selectors are drawn under the rows' names and keys

The blue selector is a filled picture: over the row, it would hide its name.

- **Given** the screen open, **then** both selectors come before the first
  row in the list; **when** the rows are made again, **then** they still do.

Tests: `tests/studio/controls_look_test.gd::test_the_selectors_are_under_every_row_s_words_and_keys`

### CTL-032 The mouse reaches a key's picture; a row scrolled away, none

The pointer moves the cursor only where the list stays; resting at its
edge steps it (CTL-035).

- **Given** ten rows, **when** the mouse moves onto Back's third key
  picture, **then** the cursor there, its red selector at (241, 17); onto
  the tenth row's, cut away below the eight shown, nothing; onto the
  sixth row's, which would scroll the list, nothing; resting at the
  list's bottom edge, the third row, same cell; pressed on
  Go's pad picture with no joypad, "No joypad connected."; on Go's first
  key, a key awaited.

Tests: `tests/studio/controls_look_test.gd::test_the_mouse_reaches_a_key_s_picture_a_row_scrolled_away_none`

### CTL-023 The key buttons show their actions' keys as bound now

Change key on confirm, Select key on right, Reset on Studio's Y, Quit on
cancel; each button's picture is its action's first key the sheet has,
as the reference finds it, the blank key without.

- **Given** the actions' keys, **when** the screen opens, **then**
  ": Chg. key", ": Sel. key", ": Reset", ": Quit", each with its action's
  key; **when** Back has F5 then X, **then** Back's key is X; an action
  with no key, the blank key.

Tests: `tests/studio/controls_look_test.gd::test_the_key_buttons_show_the_actions_keys_as_bound_now`

### CTL-024 A key awaited blinks its cell, says so on the bottom line, cancel alone shown

Half a second shown, half a second hidden, as the reference's.

- **Given** Go's first cell, **when** confirm, **then** "Press a key" on the
  bottom line, the first three buttons hidden, the last ": cancel"; the
  cell shown, hidden after half a second, shown again after another; P
  pressed, **then** P is drawn there, the line gone, ": Quit" back.

Tests: `tests/studio/controls_look_test.gd::test_a_key_awaited_blinks_its_cell_says_so_on_the_line_and_cancel_alone`

### CTL-025 An input no picture shows is refused, as the reference takes only those

"Invalid key", Studio's words; the cell keeps its input. A default no
picture shows (Menu, the keypad's Enter) stays, drawn blank.

- **Given** Go's first cell waiting, **when** F5, **then** "Invalid key",
  Enter kept; the pad cell waiting, the right stick pushed, **then**
  "Invalid key"; the right trigger, **then** RT is drawn there.

Tests: `tests/studio/controls_look_test.gd::test_an_input_no_picture_shows_is_refused_as_the_reference_takes_only_those`

Why: the owner's choice (20/12): as the reference.

### CTL-026 Studio's Y asks to reset, then puts back every default

Not while a key is awaited: Y is then that key.

- **Given** P on Go, **when** Y and Yes, **then** "Put back the default
  controls?", then Go shows Enter again; waiting, **then** Y asks nothing.

Tests: `tests/studio/controls_look_test.gd::test_studio_s_y_asks_to_reset_then_puts_back_every_default`

Why: the owner's choice (20/12): Reset is a key at the bottom, Studio's
words ": Reset" for it, the list keeping only actions.

### CTL-027 A key's picture is the letter the keyboard shows there, a pad's its button

A letter or a figure as the player's keyboard shows the key, else by its
place; the keypad's figures as the row's; Shift, Ctrl and Alt either
side; a pad's buttons by their place, the triggers pushed.

- **Given** A, Z, 0, 9, the keypad's 0 and 9, Space, Escape, right Shift,
  Ctrl, Down, **when** drawn, **then** cells 0, 25, 26, 35, 26, 35, 36, 42, 39, 40, 46; F5
  none; B, the cross's left, Start, R3, LT, **then** 1, 7, 9, 15, 12; LT
  pushed back, the right stick, Home, a key, none.

Tests: `tests/studio/controls_look_test.gd::test_a_key_s_picture_is_the_letter_the_keyboard_shows_a_pad_s_its_button`

### CTL-028 A Studio project shows its buttons first, in the reference's order

A, B, X, Y, up, down, right, left, then the engine's others: run, menu,
L, R, L2, R2. Studio's names and descriptions for its eight (its controls
screen's words), the engine's for the others.

- **Given** Studio's `controls` config, **when** read, **then** the rows
  in that order; installed, the config's.

Tests: `tests/studio/controls_look_test.gd::test_a_studio_project_shows_its_buttons_first_in_the_reference_s_order`

Why: the owner's choice (20/12).

## The mouse

### CTL-029 A control a screen wires points as the pointer moves over it, clicks at a left press

The way every screen takes the mouse (`core/screens/pointer.gd`). The
pointer standing still while a list scrolls under it points at nothing.

- **Given** a control wired, **when** the pointer moves over it, **then**
  it points; **when** a motion without movement comes, **then** nothing;
  **when** the left button is pressed on it, **then** it clicks and the
  press goes no further: a button clicked does not press too.

Tests: `tests/core/pointer_test.gd::test_a_control_wired_calls_on_a_move_over_it_and_on_a_left_click`,
`tests/core/pointer_test.gd::test_a_click_taken_is_not_the_button_s_own_press_too`

Why: the reference's hover chose what scrolled under a still pointer, and
turned hover off in its bag for it.

### CTL-030 The right button and the wheel are the top screen's cancel, up and down, before Godot's controls

Only for a screen that takes them; a button or list under the pointer
does not eat them first.

- **Given** two screens, the top one taking them, **when** the right
  button, the wheel up and down are pressed, **then** the top screen gets
  the `dialogue` config's cancel, up and down; the left button is not one;
  the one beneath gets nothing; a top screen that does not take them gets
  nothing.

Tests: `tests/core/pointer_test.gd::test_the_right_button_and_the_wheel_are_cancel_up_and_down`,
`tests/core/pointer_test.gd::test_the_top_screen_gets_them_as_its_keys_only_if_it_takes_them`,
`tests/core/pointer_test.gd::test_the_engine_reads_them_before_godot_s_controls`

### CTL-033 A control wired at its places gives the pointer's place; a screen may leave a pointer key alone

A grid drawn in one control (`listen_at()`) reads the cell under the
pointer from its place. A screen mapping a pointer key to none
(`_pointer_key()` giving "") does not take it: Godot's controls under
the pointer get it.

- **Given** a control wired at its places, **when** the pointer moves
  over it and is pressed at (12, 7), **then** it points and clicks at
  (12, 7).
- **Given** a screen leaving the wheel alone, **when** the wheel turns,
  **then** the screen gets nothing and the notch is not taken; the right
  button is.

Tests: `tests/core/pointer_test.gd::test_a_control_wired_at_its_places_gives_the_pointer_s_place`,
`tests/games/voltorb_flip_screen_test.gd::test_the_right_button_asks_to_quit_the_wheel_is_no_key`

### CTL-034 A screen read as a whole takes a left click anywhere as its confirm key

A part covering the screen, over all it shows (`cover()`,
`confirm_anywhere()`), gives a left press to the screens' registry as the
`dialogue` config's confirm key, marked as the pointer's (`press()`), its
sound as the key's; Godot's `ui_accept` without a `dialogue`. The right
button and the wheel stay the screen's pointer keys.

- **Given** a screen read as a whole, **when** the right button then the
  left one are pressed on it, **then** it gets one key, confirm, marked
  as the pointer's.

Tests: `tests/core/pointer_test.gd::test_a_screen_read_as_a_whole_takes_a_click_anywhere_as_its_confirm_key`

### CTL-035 A list that keeps its cursor in one place steps slowly while the pointer rests at its top or bottom edge

`pointer.gd` `scroll_at_edges()`, one place for every such list (the bag,
shop, options, controls and Pokédex in Studio's look, the move reminder,
the quest book). The edges are 8 % of the list's height
(`pointer_edges.gd` `EDGE_SHARE`); resting there presses the screen's up
or down key every 0.3 s (`STEP_SECONDS`), the first one 0.3 s after the
pointer came, never two at once after a long frame. Only a move into an
edge starts it; a move out, a key, the pointer leaving the window, the
list hidden or another screen on top stop it; a step past the list's
ends is not pressed. Over the rest of the list, the pointer moves the
cursor only where the list stays.

- **Given** a list 40 high, **when** the pointer rests 1 px under its
  top, **then** up after 0.3 s, then once more after a long frame; at its
  bottom, down.
- **Given** the pointer in the bottom edge, **when** a key is pressed,
  the pointer moves out, every row hides or the pointer leaves the
  window, **then** nothing more; one row hidden past an end, the list
  still steps.
- **Given** the list at its end, or another screen on top, **when** the
  pointer rests at the edge, **then** nothing is pressed.

Tests: `tests/core/pointer_edges_test.gd::test_the_pointer_resting_in_an_edge_steps_slowly_and_never_twice_at_once`,
`tests/core/pointer_edges_test.gd::test_the_edges_are_a_share_of_the_list_s_height_inside_it`,
`tests/core/pointer_edges_test.gd::test_a_key_leaving_the_edge_or_the_list_hidden_stop_it`,
`tests/core/pointer_edges_test.gd::test_no_step_past_the_list_s_end_nor_under_another_screen`

Why: a list that keeps its cursor's line in one place moved under a
pointer pointing at a line, bringing another under it: it ran away and
no line could be clicked (the owner, 21/12). The reference turns hover
off in its bag for it.

### CTL-036 The display config's pointer picture follows the pointer over everything, the system's hidden

`pointer`: a picture, imported or a plain file, drawn in game pixels, its
top left corner on the pointer's tip, on a layer over every screen
(128), from the pointer's first move and while it is over the window;
the system's pointer is hidden. Shown at start, whether the engine sets
the window or the project's own settings do. A picture that is not there
is said, and the system's pointer stays; none named: the system's.

- **Given** a 10 × 17 picture, **when** the pointer is shown, **then** the
  system's is hidden, and once the frame ends a layer 128 is the root's
  last child, its picture not centred, hidden until the pointer moves,
  then at the pointer's place; the pointer leaving the window hides it,
  coming back shows it.
- **Given** a project whose window is its own, **when** the engine
  starts, **then** the pointer is shown all the same.
- **Given** no picture named, **then** nothing is added and the system's
  pointer stays; a picture not there, **then** it is said and none kept.

Tests: `tests/core/display_pointer_test.gd::test_a_pointer_picture_follows_the_pointer_over_everything_the_system_s_hidden`,
`tests/core/wildgrass_test.gd::test_a_window_chosen_in_godot_s_settings_stands_unless_a_display_config_is_given`,
`tests/core/display_pointer_test.gd::test_with_no_pointer_nothing_is_added_and_the_system_s_stays`,
`tests/core/display_pointer_test.gd::test_a_pointer_picture_that_is_not_there_is_said_and_the_system_s_kept`

Why: a game drawn in big pixels shows a pointer of its own, at its scale,
as Studio's projects do (their `mouse` windowskin); the system's, drawn
in the screen's pixels, looks out of place.

### CTL-037 The mouse off reaches nothing on screen and shows no pointer

`pointer_off`: the system's pointer hidden, and every mouse event dropped
by the root's last child before any node or control reads it; the keys
go through.

- **Given** the mouse off, **when** the pointer moves and clicks over a
  button, **then** the button hears neither, and no pointer shows, even
  back over the window; that node gone, the button hears it again.

Tests: `tests/core/display_pointer_test.gd::test_the_mouse_off_reaches_nothing_on_screen_and_shows_no_pointer`

Why: Studio's projects may turn the mouse off; a game played with keys
alone then never has a screen move under a stray pointer.
