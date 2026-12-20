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

### CTL-010 A key another row has is found; a needed action never loses its last input

- **Given** X on Back, **then** Back has it, for any other row; **when**
  it is taken from Back, which keeps B, **then** Back's cells are B
  alone; B is then its last, and Back is needed; a row not needed may
  lose its last.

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
