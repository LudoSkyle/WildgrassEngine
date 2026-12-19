# Controls

This page states what the engine does for the controls: the joypad every
game gets, and why where it differs from the reference. How to change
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
