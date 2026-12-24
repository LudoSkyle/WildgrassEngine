# Studio screens

This page states how Studio's look draws the engine's screens today: the
pause menu, the bag, the party, the summary, the Pokédex, the options,
saving and loading, naming, the growing screens, the shop, the credits, the picture puzzle, the slot machine, the battle's
box, bars, buttons, moves and targets, the move reminder, and how long Studio's
screens take to come and go; and why where it differs from the reference.
How to use it: the wiki's
[Studio: draw screens as Studio](../wiki/Studio-Draw-screens-as-Studio.md).
What the screens do for every game is on their own pages: the party and
summary on [the party screens'](party-screens.md), the Pokédex on
[the Pokédex's](pokedex.md); how screens crossfade, on the menus' page. The
fonts, windowskins and the message box are on the Studio look's page.

## Crossfades

### SSC-001 Studio's screens crossfade in 16 ticks; its menu takes them back in 8

The bag, the move to forget, naming, the options, the party, the
Pokédex's list, saving, loading, the summary, the trainer card, the shop,
the shortcuts, the town map, the move reminder, the battle, the
evolution and the hatching: 16. Not the level-up window, the Pokédex's
entry from its list (SSC-184), nor the menu, which slides; nor the world
map from the Pokédex (SSC-133), nor the mining game, behind its own
curtain (SSC-140).

- **Given** each of Studio's screens, **then** its crossfade is 16 ticks, or
  none for those three and the mining game; the menu's way back is 8.
- **Given** the bag crossfading opened from the menu, **when** it is
  cancelled, **then** after 7 ticks it still shows, and on the 8th the menu
  shows, sliding in.

Tests: `tests/studio/menu_look_test.gd::test_studio_s_screens_crossfade_in_16_ticks_its_menu_takes_them_back_in_8`,
`tests/studio/menu_look_test.gd::test_an_entry_s_screen_crossfading_goes_back_in_8_ticks_then_the_menu_slides_in`

Why: the reference mixes a screen in over 16 ticks, its screens'
default; its menu slides instead and holds nothing, and an entry's screen
goes back to it in 8, measured on Studio's pictures.

### SSC-183 An entry that ends the menu takes its screen into the map in 8 ticks, the menu not sliding back

Saved, the language changed, a move used on the map: the entry's screen
crossfades away in the menu's 8 ticks, and the menu closes with it,
neither sliding in nor out.

- **Given** an entry whose bag, crossfading, ends the menu, **when** the
  bag is cancelled, **then** after 7 ticks the bag still shows and the
  menu is open; on the 8th both are gone, the menu never shown again.

Tests: `tests/studio/menu_look_test.gd::test_an_entry_ending_the_menu_takes_its_screen_into_the_map_in_8_ticks_no_slide`

Why: the reference stops its menu there and calls a bare transition,
whose length is its graphics module's default: 8 frames.

### SSC-184 A Pokédex page shown alone crossfades in 16 ticks, its keys the cry and quit

From the list, a page of it, the entry shows at once.

- **Given** a species shown alone, **when** it opens, **then** a 16-tick
  crossfade, its keys hidden but the cry and quit; from the list, none.

Tests: `tests/studio/pokedex_look_test.gd::test_an_entry_shown_alone_crossfades_in_16_ticks_its_keys_the_cry_and_quit`

Why: the reference opens it as a screen of its own, through its screens'
16-frame transition, its keys only the cry and quit.

### SSC-185 Evolutions one after another go from one to the next, then away with the battle

After a battle (BTL-075), each evolution opens as the one before closes,
under it fading away: 16 ticks from one to the next, the battle beneath
never shown; the last closes with the battle, 16 ticks to the map.

- **Given** a screen beneath and an evolution over it, **when** it closes
  and the next opens in that frame, **then** 16 ticks from one to the
  other, the next on top all along; **when** the last closes with the one
  beneath, **then** 16 ticks, then none left.

Tests: `tests/studio/growing_look_test.gd::test_evolutions_one_after_another_go_from_one_to_the_next_then_away_with_what_is_beneath`

Why: the reference keeps the battle from fading back between two
evolutions: battle, each evolution, then the map, 16 frames each.

## The pause menu

### SSC-002 A button per entry down the right edge, its icon's row and its text; the chosen one 6 pixels left

A girl's bag has its own icon; the trainer card's button says the
trainer's name, written again when it changes; an entry with no icon has
none.

- **Given** Bag, Options, Save and Exit, **when** the menu opens, **then**
  buttons at y 16, 40, 64 and 88, the first at x 186, the others at 192,
  their icons' rows 2, 4, 5, 6.
- **Given** a girl, **then** the bag's row is 7; a trainer card says "Lyra",
  then "Kris" on the same button.

Tests: `tests/studio/menu_look_test.gd::test_a_button_per_entry_down_the_right_edge_its_icon_s_row_and_its_text`,
`tests/studio/menu_look_test.gd::test_a_girl_s_bag_the_trainer_card_s_name_and_an_entry_without_an_icon`

### SSC-003 Opening slides the buttons in on whole pixels with the blur, then marks the chosen one

A slide starts on the first frame that shows it; a key meanwhile is
quiet.

- **Given** the menu, **when** it opens, **then** offset 150 and no blur;
  after 0.1 s, 90 and 0.4; after 0.3 s, 0 and the blur whole, the bag
  chosen.
- **Given** a third of the way from 150, **then** 100, truncated.

Tests: `tests/studio/menu_look_test.gd::test_opening_slides_the_buttons_in_on_whole_pixels_with_the_blur_then_marks_the_chosen`,
`tests/studio/menu_look_test.gd::test_a_slide_starts_on_the_first_frame_that_shows_it_the_opening_s_time_not_counted`,
`tests/studio/menu_look_test.gd::test_a_slide_truncates_to_whole_pixels_as_studio_does`

### SSC-004 The chosen icon swings from 15 degrees to −15 and back each second; moving marks the next

The one left goes grey and upright; the next swings anew, in colour.

- **Given** the chosen icon, **when** 0, 0.25, 0.5, 0.75 and 1 s pass,
  **then** 15, 0, −15, 0, 15 degrees.
- **Given** down, **then** the bag's icon is grey at 0 degrees and the
  options' in colour at 15.

Tests: `tests/studio/menu_look_test.gd::test_the_chosen_icon_swings_from_15_degrees_to_minus_15_and_back_each_second`,
`tests/studio/menu_look_test.gd::test_moving_marks_the_next_its_icon_in_colour_swinging_anew_the_left_one_grey_and_upright`

Why: the reference restarts each loop late by the last frame's overshoot,
so its swing drifts; this one keeps a 1-second period.

### SSC-005 Cancel slides the menu out with the blur, without a sound, then closes it

- **Given** the menu open, **when** cancel is pressed, **then** no sound;
  after 0.125 s, offset 75 and half the blur; after 0.25 s, closed.

Tests: `tests/studio/menu_look_test.gd::test_cancel_slides_out_with_the_blur_without_a_sound_then_closes`

### SSC-006 An entry's screen opens once the menu has left, and the menu slides back after it

An entry opening two screens leaves once, the second at once; an entry
that ends the menu closes it at once, Exit leaving first.

- **Given** the bag's entry, **when** it is chosen, **then** it opens after
  0.25 s; cancelled, the menu slides back in from 150 on the same buttons.

Tests: `tests/studio/menu_look_test.gd::test_an_entry_s_screen_opens_once_the_menu_has_left_and_the_menu_slides_back_after_it`,
`tests/studio/menu_look_test.gd::test_an_entry_opening_two_screens_leaves_once_the_second_opening_at_once`,
`tests/studio/menu_look_test.gd::test_an_entry_that_ends_the_menu_closes_it_at_once_exit_leaves_first`

### SSC-007 The pointer chooses, and a click runs once the slide is over; it reaches the buttons through their pictures

- **Given** the menu sliding in, **when** the pointer is on Options,
  **then** the bag stays chosen; after it, Options, with one cursor sound.
- **Given** the menu in, **when** the mouse moves onto the third button,
  **then** Save is chosen; pressed on the fourth, Exit runs.

Tests: `tests/studio/menu_look_test.gd::test_the_pointer_chooses_and_a_click_runs_once_the_slide_is_over`,
`tests/studio/menu_look_test.gd::test_the_mouse_reaches_the_buttons_through_their_pictures`

### SSC-008 The menu's blur covers the whole game and grows in whole steps of opacity

- **Given** a game of 256 by 192, **when** the menu has opened for 0.03 s,
  **then** the blur covers the 256 by 192 and its opacity is 30 of 255,
  30.6 rounded down.

Tests: `tests/studio/menu_look_test.gd::test_its_blur_covers_the_game_its_opacity_in_whole_steps`

### SSC-190 The column menu: the entries in a window of the player's frame in the top right corner, Studio's cursor, the first entry at each opening

Studio's `studio_column_menu_screen.tscn`, the pause menu as an older
game draws it: a window 96 wide in the skin of the message frame the
player picked (the look's first while none is), flush with the top right
corner, 8 pixels above and below a line of 16 pixels per entry shown, so
it fits them. The entries' names start at x 18, Studio's cursor at x 6,
its ink at 9, in the middle of the chosen line. Each opening starts on
the first entry; up and down go round, confirm runs the entry, cancel
closes, and the mouse chooses and runs, as the engine's menu.

- **Given** the menu opened, **then** its window is (width − 96, 0), 96
  by 16 + 16 a line, the lines 16 apart from (18, 8), each its entry's
  name.
- **Given** the frame `m_3` picked, **then** the window is drawn in
  `m_3`, the cursor in Studio's `cursor`.
- **Given** the menu, **when** down twice, **then** the third entry, the
  cursor at (6, 40); up three times, the last; cancel closes it, and
  opened again it is on the first.
- **Given** the menu, **when** the mouse moves onto the third line,
  **then** Save is chosen, the cursor at (6, 40); pressed on the fourth,
  Exit closes the menu.

Tests: `tests/studio/column_menu_look_test.gd::test_a_column_of_the_entries_in_a_window_fitting_them_in_the_top_right_corner`,
`tests/studio/column_menu_look_test.gd::test_its_window_is_the_player_s_message_frame_and_studio_s_cursor`,
`tests/studio/column_menu_look_test.gd::test_the_cursor_goes_round_and_each_opening_starts_on_the_first_entry`,
`tests/studio/column_menu_look_test.gd::test_the_mouse_reaches_the_lines_through_the_window`

Why: the reference has only its sliding buttons; the owner keeps the
older column, drawn with Studio's pictures, for players who pick it.

## The bag

### SSC-009 The bag's pictures stand where the reference draws them

- **Given** the bag on Medicine, **when** it opens, **then** the pocket at
  (15, 4), its name at (48, 4), the arrow at (166, 72), the scroll bar at
  (309, 36), the keys at (0, 214), each text at its place in its box; the
  shade drawn over the infos, the keys over it, the search bar over all.

Tests: `tests/studio/bag_look_test.gd::test_the_pictures_stand_where_the_reference_draws_them`,
`tests/studio/bag_look_test.gd::test_each_text_stands_in_its_box_as_the_reference_gives_it`

### SSC-010 The pockets' bar raises the one shown; the bag's drawing is its own, a girl's hers

- **Given** four pockets, **when** the second shows, **then** it is raised 6
  pixels; the bag centred at (71, 103); a girl's bag is 64 wide.

Tests: `tests/studio/bag_look_test.gd::test_the_pockets_bar_the_shown_one_raised_and_the_bag_s_drawing_its_own`,
`tests/studio/bag_look_test.gd::test_a_girl_has_her_bag`

### SSC-193 The mouse reaches the bag's buttons and pockets through their pictures

The buttons stand about the cursor's line, the third its own: the
pointer over another moves nothing, the list's edges step it (CTL-035); a
click on one takes its line.

- **Given** five Potions, **when** the mouse moves onto the fifth button,
  **then** Potion 0 still; resting at the list's bottom edge, Potion 1
  after 0.3 s; pressed on the first pocket, it shows; onto the second,
  Medicine again; pressed on the eighth button, the Cancel line, the bag
  closes.

Tests: `tests/studio/bag_look_test.gd::test_the_mouse_reaches_the_buttons_and_the_pockets_through_their_pictures`

### SSC-011 The list shows nine buttons about the cursor's line, the third

- **Given** five Potions, **when** the bag opens on them, **then** the first
  on the cursor's line at (183, 68), 8 left of the others, then each 25
  lower, then Cancel; up goes round to Cancel.

Tests: `tests/studio/bag_look_test.gd::test_the_list_s_nine_buttons_about_the_cursor_s_line_the_third`

### SSC-012 A line at a time slides in three frames; going round jumps

- **Given** the bag, **when** down is pressed, **then** the list is 25
  lower, 8.33 after two frames, in place after the third; going round, no
  slide.

Tests: `tests/studio/bag_look_test.gd::test_a_line_at_a_time_slides_in_three_frames_and_going_round_jumps`

Why: the reference slides 18 up and 16 down, then jumps, and moves the
chosen button one way only.

### SSC-013 Turning a pocket shakes the bag, and it rests where it was

The pocket's name and the bag's drawing change on the same frame.

- **Given** the bag, **when** right is pressed, **then** the bag's centre
  goes 71, 70, 69, 70, 70, 72, 73, 71 and rests at 71.

Tests: `tests/studio/bag_look_test.gd::test_turning_a_pocket_shakes_the_bag_and_it_rests_where_it_was`

Why: the reference's bag drifts to 72 after a shake.

### SSC-014 The background drifts right and down every half second; the arrow steps aside every other one

The background goes from (-16, -16) to (0, 0) over half a second, again
and again.

- **Given** the bag, **when** 0.25 s pass, **then** the background at
  (-8, -8) and the arrow at 166; at 0.75 s, (-8, -8) and 165.

Tests: `tests/studio/bag_look_test.gd::test_the_background_drifts_and_the_arrow_steps_aside_every_other_half_second`

### SSC-015 The compact info or the wide one, as the bag shows items

The Cancel line shows `icons/return` and nothing else, in the compact
info and the wide one; an item not consumed shows no count; a favourite
is marked.

- **Given** Potion 1, **when** it is on the cursor's line, **then** the
  compact info with its name and count; switched, the wide one with "Heals."
  and no bag drawn.
- **Given** the Bell, **then** no count.

Tests: `tests/studio/bag_look_test.gd::test_the_compact_info_or_the_wide_one_as_the_bag_shows_items`,
`tests/studio/bag_look_test.gd::test_the_cancel_line_shows_the_return_icon_and_nothing_else`,
`tests/studio/bag_look_test.gd::test_an_item_not_consumed_shows_no_count`

### SSC-016 The scroll bar's thumb follows the line

- **Given** five items, **when** the bag opens, **then** the thumb at y 36,
  at 100 after two downs, at 196 on Cancel.

Tests: `tests/studio/bag_look_test.gd::test_the_scroll_bar_s_thumb_follows_the_line`

### SSC-017 While asking, the screen is shaded as its info is; the search bar shows while searching

- **Given** an item, **when** it is accepted, **then** the compact info's
  shade; in the wide info, the wide's.
- **Given** a search, **then** the bar and "Searching..."; "b" finds the
  Bell.

Tests: `tests/studio/bag_look_test.gd::test_while_asking_the_screen_is_shaded_as_its_info_is`,
`tests/studio/bag_look_test.gd::test_the_search_bar_shows_while_searching`

### SSC-018 The key buttons say what each key does in the mode

- **Given** the bag, **when** it is opened plainly, **then** action, info,
  sort, quit; to hold, give, info, sort, cancel; to plant, plant; in a
  battle, use and cancel.

Tests: `tests/studio/bag_look_test.gd::test_the_key_buttons_say_what_each_key_does_in_the_mode`

Why: In a battle as the reference's (9000:159), which uses the item at
once.

### SSC-204 A key button clicked shows pressed; released on it, it presses its key on its screen

Every screen's bottom bar (feature 44, Q3): the key a button shows, A
confirm, B cancel, X and Y Studio's `ui_focus_next` and `ui_focus_prev`,
the arrows, L and R, as if pressed, its sound the key's. A greyed button
takes no click, nor the right button. Under another screen, a bar takes
none: the screens' registry takes the pointer from those beneath.

- **Given** the bag, **when** info's button is pressed, **then** it shows
  pressed, the info unchanged; let go off it, nothing, shown back; the
  right button, nothing; let go on it, the info turns.
- **Given** a screen over the bag, **when** quit's button is clicked,
  **then** neither screen gets a key, and the button does not show
  pressed; that screen gone, quit's button closes the bag.

Tests: `tests/studio/bag_look_test.gd::test_a_key_button_clicked_presses_its_key_released_on_it_shown_pressed_meanwhile`

Why: the reference's bars act at a release on the button pressed, and its
screens all take their bars' clicks.

### SSC-205 Each screen's bottom bar does its keys at a click

The party, the Pokédex, the summary, the PC, the quest book, loading, the
debug tools, the options and the controls; the trainer card, the
shortcuts, the slot machine and the move reminder keep their own clicks.
The controls' buttons press the actions they show.

- **Given** the party, the quest book, the debug tools or the options,
  **when** quit's or cancel's button is clicked, **then** it closes;
  loading, it is left.
- **Given** the Pokédex on a species not seen, **when** its greyed infos
  button is clicked, **then** nothing, still greyed; quit's closes it.
- **Given** the summary, **when** the right page's button is clicked,
  **then** that page; the left one's, back.
- **Given** the PC's box name, **when** previous's button is clicked,
  **then** the last box.
- **Given** the controls, **when** reset's button is clicked, **then** the
  question; a key awaited, cancel's button stops awaiting it, then closes
  the screen.

Tests: `tests/studio/party_look_test.gd::test_a_click_on_cancel_s_key_button_leaves_the_party`,
`tests/studio/pokedex_look_test.gd::test_a_click_on_a_key_button_presses_its_key_a_greyed_one_none`,
`tests/studio/summary_look_test.gd::test_a_click_on_a_page_s_key_button_turns_to_that_page`,
`tests/studio/boxes_look_test.gd::test_a_click_on_a_key_button_presses_its_key_the_arrows_on_the_box_s_name`,
`tests/studio/quest_book_look_test.gd::test_a_click_on_quit_s_key_button_closes_the_book`,
`tests/studio/save_look_test.gd::test_a_click_on_quit_s_key_button_leaves_the_load_screen`,
`tests/studio/debug_look_test.gd::test_a_click_on_back_s_key_button_closes_the_tools`,
`tests/studio/options_look_test.gd::test_a_click_on_quit_s_key_button_leaves_the_options`,
`tests/studio/controls_look_test.gd::test_a_click_on_a_key_button_presses_the_action_it_shows_cancel_while_awaiting`

### SSC-019 An item's choices are in button windows, its question on the bottom line

Cancel answers as the question says and the keys come back.

- **Given** an item named by the key `wg.bag.toss`, **when** it is accepted,
  **then** "Toss is selected." on the bottom line, Register, Toss and Cancel
  ending at x 306; up goes round.
- **Given** cancel on where to register, **then** nothing is registered and
  the four keys show.

Tests: `tests/studio/bag_look_test.gd::test_an_item_s_choices_in_button_windows_its_question_on_the_bottom_line`,
`tests/studio/bag_look_test.gd::test_cancel_answers_as_the_question_says_and_the_keys_come_back`

### SSC-020 The bag opened by name is the engine's bag; a game that never declared the look gets it declared

- **Given** the bag, **when** it is opened by name, **then** the engine's
  bag; given a game with no `look` config, it is declared, unreported.

Tests: `tests/studio/bag_look_test.gd::test_opened_by_name_alone_it_is_the_engine_s_bag_drawn_as_studio_s`,
`tests/studio/bag_look_test.gd::test_a_game_that_never_declared_the_look_gets_it_declared`

### SSC-115 The shortcuts: a row per key over the map blurred, up the highest, the quit key alone

Each row a `shop/button_list` centred, up at y 60, then 98, 136 and 174:
the item's icon at (3, 2), its name centred in (37, 8), 92 wide, in
colour 10, `ｘ` and the count held right in (130, 8), 38 wide, in colour 0,
for any item registered; the key's picture at (168, 9). A key with no
item says Studio's item 0, without icon or count. A click on a row uses
its item; on the quit key, closes.

- **Given** 3 Potions on left, **when** the shortcuts open, **then** the
  left row at (71, 98) shows the Potion's icon, "Potion" centred, "ｘ3";
  up, with none, says "None".
- **Given** the Bicycle on right, **when** its row is clicked, **then** it
  is used and the screen closes.

Tests: `tests/studio/shortcuts_look_test.gd::test_a_row_per_key_up_the_highest_centred_each_with_its_key_s_picture`,
`tests/studio/shortcuts_look_test.gd::test_a_key_s_item_its_icon_its_name_centred_in_colour_10_its_count_after_an_x`,
`tests/studio/shortcuts_look_test.gd::test_a_click_on_a_row_uses_its_item_and_on_the_quit_key_closes`

### SSC-186 An item revealed shows in a window of the player's message frame, above the message box, fading in and out

Studio's `item_reveal` screen (`studio_item_reveal.tscn`): a 48 by 48
window in the skin of the message frame the player picked (the look's
first while none is), the item's 32 by 32 icon in its middle at (8, 8).
It stands across the middle of the screen, 2 pixels above the message
box's frame, or 2 below it when the frame stands in the top half; in the
middle of the screen with no frame shown. It fades in over 0.2 s and, its
message gone, fades out over 0.2 s.

- **Given** the message box at the bottom, **when** a Bell is revealed,
  **then** its window is 48 by 48, centred across, its bottom 2 pixels
  above the frame, the Bell's icon at (8, 8).
- **Given** the frame in the top half, **then** the window is 2 pixels
  below it; with the frame hidden, in the middle of the screen.
- **Given** the frame `m_3` picked, **then** the window is drawn in
  `m_3`; with none picked, in the look's first frame.
- **Given** a reveal opening, **when** 0.1 s passes, **then** it shows
  half, and whole at 0.2 s; closed, it leaves the screens at once and goes
  0.2 s later.

Tests: `tests/studio/item_reveal_look_test.gd::test_its_window_stands_across_the_middle_just_above_the_message_box`,
`tests/studio/item_reveal_look_test.gd::test_below_a_box_in_the_top_half_in_the_middle_without_one`,
`tests/studio/item_reveal_look_test.gd::test_its_window_is_the_player_s_message_frame_else_the_look_s_first`,
`tests/studio/item_reveal_look_test.gd::test_it_fades_in_and_out_in_a_fifth_of_a_second_its_message_going_on`

Why: the reference shows no item received. This window is the one the
owner chose: the reveal of the game the look serves, drawn in the
player's own frame.

### SSC-188 The debug tools show as Studio's screens: a title band, the lines in the player's frame, ten at a time

Studio's `debug` screen (`studio_debug_screen.tscn`): the drifting
background; a 320 by 24 band across the top, the page's title at
(10, 4) in colour 9; the lines in a window from (40, 34) to (280, 210)
in the skin of the message frame the player picked (the look's first
while none is), 16 pixels a line, ten at a time, the window following the
cursor; Studio's cursor beside the chosen line; the keys at the bottom,
confirm and cancel.

- **Given** the tools opened, **then** the band holds the first page's
  title, the window is drawn in the player's frame, the cursor in
  Studio's `cursor` skin, the confirm and cancel keys shown.
- **Given** the frame `m_3` picked, **then** the window is drawn in `m_3`.
- **Given** a page of 13 tools and Back, **then** the first ten show, a
  line every 16 pixels, the cursor at (10, 8); **when** down is pressed
  eleven times, **then** Tool 2 to Tool 11 show, the cursor on the last
  row; **when** up goes round from the first, **then** the cursor is on
  Back, on the last row, the last ten shown; **when** up is pressed to
  Tool 5, or a tool staying is chosen, **then** the window stays.
- **Given** the cursor on a tool which takes five tools away and stays,
  **when** it is chosen, **then** the shorter page shows from its first
  line, the cursor on Back.

Tests: `tests/studio/debug_look_test.gd::test_a_band_with_the_title_the_lines_in_the_player_s_frame_the_keys_at_the_bottom`,
`tests/studio/debug_look_test.gd::test_ten_lines_at_a_time_the_window_following_the_cursor_round`,
`tests/studio/debug_look_test.gd::test_a_page_grown_shorter_shows_from_its_first_line`

Why: the reference's debug tools are no screen of its own. This one is
the one the owner chose from two mockups: Studio's screens around the
engine's pages.

### SSC-191 A quest told shows in a window of the player's message frame, its words in Studio's colours

Studio's `quest_banner` (`studio_quest_banner.tscn`), in the window style
(SCR-097): each window in the skin of the message frame the player
picked (the look's first while none is), its words in Studio's colour 13
for a quest started or finished, 12 for one failed, the quest's name in
colour 0, each centred by its ink in Studio's font. In the lines style,
the reference's banner (STU-065).

- **Given** `bell` started, **then** its window is drawn in the look's
  first frame, "New quest" in colour 13, "The bell" in colour 0 16 pixels
  below, both centred across its 160 pixels.
- **Given** the frame `m_3` picked, **when** `bell` is started then
  finished and `race` started then failed, **then** four windows in
  `m_3`, their words in colours 13, 13, 13 and 12.
- **Given** the lines style, **then** the reference's lines show.

Tests: `tests/studio/quest_banner_look_test.gd::test_a_window_of_the_player_s_frame_the_words_in_colour_13_the_name_in_0`,
`tests/studio/quest_banner_look_test.gd::test_finished_in_colour_13_failed_in_12_in_the_frame_picked`,
`tests/studio/quest_banner_look_test.gd::test_in_the_lines_style_the_reference_s_banner`

Why: the reference's banner is its lines, kept as a style. This window is
the one the owner chose, a quest finished in the same green as one
started.

## Built as the game starts

### SSC-021 Each screen's look is built as the game starts, its first opening reading nothing

- **Given** the bag, the party, the summary and the options prepared,
  **when** each is opened and used, **then** nothing new is read.

Tests: `tests/studio/bag_look_test.gd::test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing`,
`tests/studio/party_look_test.gd::test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing`,
`tests/studio/summary_look_test.gd::test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing`,
`tests/studio/options_look_test.gd::test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing`,
`tests/studio/trainer_card_look_test.gd::test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing`,
`tests/studio/shortcuts_look_test.gd::test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing`

Why: the reference reads its pictures at a screen's first opening; the
bag opened first in 19 to 25 ms, now 6 to 10 ms, as the next ones.

## The party

### SSC-022 Six places in two columns, the right one lower

- **Given** six Pokémon, **when** the party opens, **then** places at (15,
  7), (175, 31), (15, 71), (175, 95), (15, 135), (175, 159), each 131 by 52.

Tests: `tests/studio/party_look_test.gd::test_six_places_in_two_columns_the_right_one_lower`

### SSC-023 A place shows its Pokémon as the reference does; a fainted one and an egg have their own backgrounds

- **Given** Pichu, female, burnt, holding a Potion, at half HP, **when** the
  party opens, **then** its name, held mark, gender, level, status, and its
  HP bar cut to half in yellow.
- **Given** an egg, **then** its own background, no gender, level, status
  nor HP.

Tests: `tests/studio/party_look_test.gd::test_a_place_shows_its_pokemon_as_the_reference`,
`tests/studio/party_look_test.gd::test_a_fainted_one_and_an_egg_have_their_own_backgrounds`,
`tests/studio/party_look_test.gd::test_each_place_s_text_stands_in_its_box_and_pictures_are_found_once`

### SSC-024 The cursor marks the place, its two drawings a second each

- **Given** the party, **when** right is pressed, **then** the mark on the
  second place; after a second, its other drawing.

Tests: `tests/studio/party_look_test.gd::test_the_cursor_marks_the_place_its_two_drawings_a_second_each`

### SSC-194 The mouse reaches a place through its pictures and the cursor's mark

- **Given** three Pokémon, **when** the mouse moves onto the third place,
  **then** the mark on it; pressed there, under the mark, "Do what with
  Pichu?" on the bottom line.

Tests: `tests/studio/party_look_test.gd::test_the_mouse_reaches_a_place_through_its_pictures_and_its_mark_a_click_asks`

### SSC-025 Asking darkens all but the place, its choices by the place, kept on the screen

The right column's choices move left rather than past the screen's edge,
nor go above its top.

- **Given** Pichu, **when** its place is accepted, **then** "Do what with
  Pichu?", the rest darkened over 8 frames, the choices 53 right and 32 down
  of the place.
- **Given** the last place, **then** the choices end within 320 and above
  the key bar.

Tests: `tests/studio/party_look_test.gd::test_asking_darkens_all_but_the_place_its_choices_by_the_place`,
`tests/studio/party_look_test.gd::test_the_right_column_s_choices_stay_on_the_screen_and_above_the_bar`

Why: the reference lets a wide window go past the screen's right edge.

### SSC-026 A mode's question is on the bottom line, and the keys say their words

- **Given** the menu's party, **when** it opens, **then** no line and info,
  switch, item, cancel; choosing a team, "Choose a Pokémon." and confirm.

Tests: `tests/studio/party_look_test.gd::test_a_mode_s_question_on_the_bottom_line_and_the_key_words`

### SSC-027 Notes show in the item frame, each kind its colour

- **Given** "ABLE!", **when** it is noted, **then** the item frame with it,
  in colour 1, its ink and its shadow the palette's, the shadow's copies
  too; unable and banned 2, a rank 1, learned 3, an item's name 0.

Tests: `tests/studio/party_look_test.gd::test_notes_in_the_item_frame_in_their_colors`,
`tests/studio/party_look_test.gd::test_a_note_s_color_by_its_kind_and_the_item_s_after_it`

### SSC-028 Pictures are found as the reference finds them, in the game's language

- **Given** French and no French picture, **when** the party opens, **then**
  the English one; given a French one, it.

Tests: `tests/studio/party_look_test.gd::test_pictures_are_found_as_the_reference_finds_them_in_the_game_s_language`

### SSC-029 The party's choices wait a quarter second, then rest 0.15 s after each move

Confirm is taken while resting.

- **Given** choices just asked, **when** keys are pressed, **then** a key at
  0.24 s is ignored, at 0.26 s taken; after a move, one at 0.14 s ignored,
  at 0.16 s taken.

Tests: `tests/studio/party_look_test.gd::test_the_choices_wait_a_quarter_second_then_rest_after_each_move`

### SSC-030 Cancel answers the last choice; on the menu and in a battle there is no cancel choice

When the screen can't be left, cancel's key is hidden.

- **Given** a team being chosen, **when** cancel is pressed, **then** cancel
  answers the last choice and the question comes back.
- **Given** the menu or a battle, **then** no "Cancel" and cancel answers
  none; a Pokémon replaced in a battle shows no cancel key.

Tests: `tests/studio/party_look_test.gd::test_cancel_answers_the_last_choice_and_the_mode_s_question_comes_back`,
`tests/studio/party_look_test.gd::test_on_the_menu_and_in_a_battle_no_cancel_choice_the_key_answers_none`,
`tests/studio/party_look_test.gd::test_cancel_s_key_is_hidden_when_the_screen_can_t_be_left`

Why: the reference still shows `: cancel`, which does nothing.

### SSC-031 A text stands in its box as the reference writes it

- **Given** a box at 17, 16 high, a font 13 with ascent 10, **when** a text
  is placed, **then** the text's top at 19.

Tests: `tests/studio/party_look_test.gd::test_a_text_stands_in_its_box_as_the_reference_writes_it`

## The summary

### SSC-032 The page's picture lies over the background, under the top and the keys

- **Given** the summary, **when** it opens, **then** Memo alone shows;
  right, Stats.

Tests: `tests/studio/summary_look_test.gd::test_the_page_s_picture_lies_over_the_background_under_the_top_and_the_keys`

### SSC-033 The top shows the name, gender, ball, held item, front picture, and marks a shiny, Pokérus and a status

A species whose name says its gender shows no mark.

- **Given** Pichu, **when** its summary opens, **then** its name in colour
  9, its ball, its Potion and its picture; shiny, the star; Pokérus,
  affected or cured.
- **Given** Nidoran♂, **then** no gender mark.

Tests: `tests/studio/summary_look_test.gd::test_the_top_shows_its_name_gender_ball_held_item_and_front_picture_as_the_reference`,
`tests/studio/summary_look_test.gd::test_the_top_marks_a_shiny_pokerus_and_a_status`,
`tests/studio/summary_look_test.gd::test_a_species_whose_name_says_its_gender_shows_no_mark`

### SSC-034 An egg shows its name, ball and memo only, its picture lower

- **Given** an egg, **when** its summary opens, **then** no gender, item,
  status nor numbers, right stays on Memo, and the keys say quit alone.

Tests: `tests/studio/summary_look_test.gd::test_an_egg_shows_its_name_ball_and_memo_only_its_picture_lower`

### SSC-035 Memo writes its values on the reference's grid, a shiny's number in colour 2

- **Given** Pichu, **when** its memo shows, **then** its values end at 306,
  its number at 209, its trainer at 206; "34567", "Potion"; a shiny's number
  in colour 2.

Tests: `tests/studio/summary_look_test.gd::test_memo_writes_its_values_on_the_reference_s_grid`,
`tests/studio/summary_look_test.gd::test_a_shiny_s_dex_number_is_in_color_2`

### SSC-036 Each type is its row of the language's types sheet, a missing second one hidden

- **Given** electric and fairy, **when** the types show, **then** their
  rows; poison alone, no second; in French, `types_fr`, else the first
  sheet.

Tests: `tests/studio/summary_look_test.gd::test_each_type_is_its_row_of_the_types_sheet_a_missing_second_one_hidden`,
`tests/studio/summary_look_test.gd::test_the_types_sheet_is_the_language_s_first`

### SSC-037 The experience and HP bars are cut to what is left, a pixel at least

- **Given** one point into the level, **when** the bar shows, **then** a
  pixel of experience; at its start, none.
- **Given** 1 HP, **then** the bar's fill is 52 over the maximum, rounded
  up.

Tests: `tests/studio/summary_look_test.gd::test_the_experience_bar_is_cut_to_the_level_s_progress_a_pixel_at_least`,
`tests/studio/summary_look_test.gd::test_the_hp_bar_is_cut_to_the_hp_left_in_its_third_s_row`

### SSC-038 Stats colour the raised and lowered stats, arrows pointing at them a pixel off from 0.55 to 0.95 of each second

- **Given** a Lonely Pokémon, **when** its stats show, **then** attack in
  colour 3 with the up arrow, defense in 2 with the down; a Hardy one, none.
- **Given** 0.56 s, **then** the arrows a pixel off; at 0.96, back.

Tests: `tests/studio/summary_look_test.gd::test_stats_colour_the_raised_and_lowered_stats_and_point_arrows_at_them`,
`tests/studio/summary_look_test.gd::test_the_arrows_stand_a_pixel_off_from_0_55_to_0_95_of_each_second`

Why: the reference restarts its loop late by a frame's overshoot; these
keep a 1-second period.

### SSC-039 Stats write values, EVs, IVs and the ability as the reference

- **Given** Pichu, **when** its stats show, **then** its HP "hp / max", its
  values ending at 209, "EV: 12", "IV: 7", "Static" in colour 1 and its
  text.

Tests: `tests/studio/summary_look_test.gd::test_stats_write_values_evs_ivs_and_the_ability_as_the_reference`

### SSC-040 Moves stand at their corners, the cursor's selected, the held one green

- **Given** three moves, **when** the moves page shows, **then** at (28,
  138), (174, 138), (28, 170); a move held shows a green selector.
- **Given** Cut, **then** its type, "Cut", "PP" and "30 / 30" centred by
  their ink.

Tests: `tests/studio/summary_look_test.gd::test_moves_stand_at_their_corners_the_cursor_s_selected_the_held_one_green`,
`tests/studio/summary_look_test.gd::test_a_move_shows_its_type_name_and_pp_centred_by_its_ink`

### SSC-201 Picking, a move takes the pointer at its selector's place, on Moves and Contest

As the engine's (PTY-074); each move is as large as its selector's
picture, shown under the cursor only.

- **Given** moves picked, **when** the second move's place is clicked,
  **then** it is held.

Tests: `tests/studio/summary_look_test.gd::test_picking_a_move_takes_the_pointer_at_its_selector_s_place`,
`tests/studio/summary_contest_look_test.gd::test_picking_on_contest_a_move_takes_the_pointer`

### SSC-041 The move under the cursor shows its type, category, power, accuracy and text

- **Given** Cut, **when** it is under the cursor, **then** "50", "95",
  "Cuts."; Growl, "---" twice and the status category.

Tests: `tests/studio/summary_look_test.gd::test_the_move_under_the_cursor_shows_its_type_category_power_accuracy_and_text`

### SSC-042 Long texts break at their box's width

The memo at 320, the ability at 294, a move's or a contest's text at 195,
a ribbon's at 294.

- **Given** long texts, **when** they are written, **then** each breaks
  before passing its box.

Tests: `tests/studio/summary_look_test.gd::test_long_texts_break_at_their_box_s_width_memo_320_ability_294_move_195`,
`tests/studio/summary_contest_look_test.gd::test_long_texts_break_at_their_box_s_width_the_move_s_195_the_ribbon_s_294`

### SSC-043 The keys say what each does on each page and while picking

A lone Pokémon has no next key, one without moves no select key; a key
hidden stays hidden when the bottom line goes.

- **Given** Memo, **when** it shows, **then** next, moves, stats, quit;
  Moves, select, stats, memo, quit; picking, switch and cancel.
- **Given** a move to choose, **then** "Restore PP to which move?" on the
  bottom line over the keys, cancel alone.

Tests: `tests/studio/summary_look_test.gd::test_the_keys_say_what_each_does_on_each_page_and_while_picking`,
`tests/studio/summary_look_test.gd::test_a_lone_pokemon_has_no_next_key_and_one_without_moves_no_select_key`,
`tests/studio/summary_look_test.gd::test_a_hidden_key_stays_hidden_when_the_bottom_line_goes_and_keys_change_under_it`,
`tests/studio/summary_look_test.gd::test_choosing_a_move_asks_on_the_bottom_line_over_the_keys_cancel_alone`

Why: the reference shows `next` with a single Pokémon and the pages'
words on an egg, keys that do nothing.

### SSC-044 A page's nodes are made when it first shows, then only filled

- **Given** three Pokémon and an egg, **when** the summary is used over
  them, **then** the number of nodes stays the same once each page has
  shown.

Tests: `tests/studio/summary_look_test.gd::test_a_page_s_nodes_are_made_when_it_first_shows_then_only_filled`,
`tests/studio/summary_contest_look_test.gd::test_contest_and_ribbons_nodes_are_made_once_then_only_filled`

## The summary's contest and ribbons

### SSC-045 Contest shows the conditions, half their labels, and the sheen's stars

- **Given** a sheen of 17, **when** contest shows, **then** 2 of 16 stars;
  255, all; none, none.
- **Given** five conditions, **then** the shape reaches each as far as its
  value goes towards the config's most; its outline runs a pixel outside.

Tests: `tests/studio/summary_contest_look_test.gd::test_contest_shows_the_conditions_half_its_labels_and_the_sheen_s_stars`,
`tests/studio/summary_contest_look_test.gd::test_the_shape_reaches_each_condition_as_far_as_its_value_goes_to_the_config_s_most`,
`tests/studio/summary_contest_look_test.gd::test_the_shape_s_outline_runs_a_pixel_outside_its_edges`

### SSC-046 Contest lists the moves with their condition; picking shows a move's condition, hearts and text

The conditions' sheet is the language's.

- **Given** Cut, cute, appeal 4, jam 1, **when** it is picked on contest,
  **then** its condition, four appeal hearts, one jam heart, "Shows off.".

Tests: `tests/studio/summary_contest_look_test.gd::test_contest_lists_the_moves_with_their_condition_and_the_cursor_s_selector`,
`tests/studio/summary_contest_look_test.gd::test_picking_on_contest_shows_the_move_s_half_condition_hearts_and_text`,
`tests/studio/summary_contest_look_test.gd::test_the_conditions_sheet_is_the_language_s_first`

### SSC-047 No ribbon says so, centred, and names no select key

- **Given** no ribbon, **when** the ribbons show, **then** "No ribbons to
  display." centred and no select key.

Tests: `tests/studio/summary_contest_look_test.gd::test_no_ribbon_says_so_centred_and_names_no_select_key`

Why: the reference shows `select` with no ribbon, and buzzes.

### SSC-048 The ribbons stand four a row, the picked one and its title framed

A ribbon with no title shows "No associated title".

- **Given** 13 ribbons, **when** the ribbons show, **then** 12 shown four a
  row; picked and moved right, the Champion Ribbon's name, text and "Title:
  Pichu the Champion"; two downs scroll a row.

Tests: `tests/studio/summary_contest_look_test.gd::test_the_ribbons_stand_four_a_row_the_picked_one_and_the_title_s_framed`

## The Pokédex

### SSC-049 The list's parts lie in the reference's order; a short list starts on the second button, the others shaded

- **Given** four seen, **when** the list opens, **then** the first chosen at
  x 147, the others at 163 shaded, the arrow at (127, 73); a species seen
  only has no catch mark.

Tests: `tests/studio/pokedex_look_test.gd::test_the_parts_lie_in_the_reference_s_order`,
`tests/studio/pokedex_look_test.gd::test_a_short_list_starts_on_the_second_button_the_others_shaded`

### SSC-050 A long list, from five, keeps the cursor on the third button

- **Given** eight seen, **when** down three times, **then** 102 to 107 show,
  the cursor on the third; the scroll bar follows.

Tests: `tests/studio/pokedex_look_test.gd::test_a_long_list_keeps_the_cursor_on_the_third_button`,
`tests/studio/pokedex_look_test.gd::test_a_list_of_five_is_long_already`

### SSC-051 Every species shows the numbers of those not seen alone

- **Given** one seen, **when** every species is asked, **then** the others
  show their number only, shaded.

Tests: `tests/studio/pokedex_look_test.gd::test_every_species_shows_the_numbers_of_those_not_seen_alone`

### SSC-052 The counts follow their bold words; a bold word is drawn in eleven copies

- **Given** 4 seen and 3 caught, **when** the list opens, **then** "4" after
  "SEEN:", "3" after its word; the word drawn in eleven copies, centred by
  its ink: seven in the palette's shadow, then four in its ink.

Tests: `tests/studio/pokedex_look_test.gd::test_the_counts_follow_their_bold_words`,
`tests/studio/pokedex_look_test.gd::test_the_bold_text_is_four_inks_over_seven_shadows_centred_by_its_ink`

### SSC-053 The face shows the species under the cursor

- **Given** Mon 0 under the cursor, **when** the list shows, **then** its
  front and "MON 0"; none seen, nothing.

Tests: `tests/studio/pokedex_look_test.gd::test_the_face_shows_the_species_under_the_cursor`

### SSC-054 A key that does nothing is greyed or hidden

- **Given** a species not seen, **when** it is under the cursor, **then**
  "(: infos)" greyed; with no other list, no key for it.
- **Given** an entry, **then** the forms with one form greyed, the cry of
  a form without one greyed; the habitat as the others, its world map
  drawn as Studio's (SSC-126).

Tests: `tests/studio/pokedex_look_test.gd::test_the_keys_hide_what_does_nothing`,
`tests/studio/pokedex_look_test.gd::test_the_entry_of_a_species_caught_its_details_in_the_info_panel`,
`tests/studio/pokedex_look_test.gd::test_the_entry_goes_round_silent_cries_at_its_key_and_shows_the_forms_key`

Why: the reference shows them as the others and buzzes or does nothing.
Chosen by Ludovic, 2026-12-07.

### SSC-055 The list's arrow steps two pixels right and back each half second

- **Given** the list's arrow, **when** twelve sixteenths of a second pass,
  **then** 0, 0, 1, 1, 2, 1, 1, 0, 0, 0, 1, 1.

Tests: `tests/studio/pokedex_look_test.gd::test_the_arrow_steps_two_pixels_right_and_back_each_half_second`

### SSC-056 The entry of a species caught shows its details in the info panel

Its description breaks in 298; a female form shows; the entry goes round
and makes no cry as it opens; it drifts on from the list's background.

- **Given** Mon 0 caught, **when** its entry opens, **then** "No. 101", "MON
  0", "Genus 0", "Weight: 310.00 kg", "Height: 2.20 m" and its two types.

Tests: `tests/studio/pokedex_look_test.gd::test_the_entry_of_a_species_caught_its_details_in_the_info_panel`,
`tests/studio/pokedex_look_test.gd::test_the_entry_breaks_its_description_in_298_pixels`,
`tests/studio/pokedex_look_test.gd::test_the_entry_shows_a_female_form_on_both_panels`,
`tests/studio/pokedex_look_test.gd::test_the_entry_drifts_on_from_the_list_s_background`,
`tests/studio/pokedex_look_test.gd::test_the_entry_goes_round_silent_cries_at_its_key_and_shows_the_forms_key`

### SSC-057 The entry of a species seen only shows its number, name and genus

- **Given** Mon 5 seen only, **when** its entry opens, **then** "No. 106",
  "MON 5", "Genus 5", and no catch mark, weight, height, types nor
  description.

Tests: `tests/studio/pokedex_look_test.gd::test_the_entry_of_a_species_seen_only_shows_its_face`

Why: the reference's panel stays empty. Chosen by Ludovic, 2026-12-07.

### SSC-058 In French, the form's name in upper case and the decimal comma

- **Given** French, **when** Mon 0's entry opens, **then** "MON 0", the
  French types sheet and "Poids : 310,00 kg".

Tests: `tests/studio/pokedex_look_test.gd::test_the_entry_in_french_its_form_name_in_upper_case_its_decimal_comma`

Why: the reference writes "310.00 kg" in every language. It keeps a
form's letters as they are in French only; the upper case in every
language was chosen by Ludovic, 2026-12-07.

### SSC-189 The mouse reaches the list's buttons through what is drawn on them

A long list keeps its cursor on the third button: the pointer moves the
cursor only where the list stays; resting at its edge steps it (CTL-035).

- **Given** eight seen, **when** the pointer moves over the third button,
  **then** the cursor on the second row; over the fifth, nothing; resting
  at the bottom edge, the third row, the list one down; a click on the
  fourth opens the fourth row's entry.

Tests: `tests/studio/pokedex_look_test.gd::test_the_mouse_reaches_the_buttons_through_what_is_drawn_on_them`

## The options

### SSC-059 The options' pictures stand where the reference puts them, a button an option

- **Given** four options, **when** the options open, **then** the
  description at (0, 45), the buttons from (160, 45), each 135 by 38, 40
  apart; quit alone.
- **Given** Text speed, **then** its name in colour 10, "Normal" centred by
  its ink in colour 0; the description's title in 25, its words broken as
  the reference.

Tests: `tests/studio/options_look_test.gd::test_the_pictures_stand_where_the_reference_puts_them`,
`tests/studio/options_look_test.gd::test_a_button_shows_its_option_s_name_and_its_value_centred_by_its_ink`,
`tests/studio/options_look_test.gd::test_the_description_shows_the_option_s_name_and_its_words_broken_as_the_reference`

### SSC-060 The arrow stands before the chosen button and steps right every other half second

- **Given** the arrow, **when** 0.51 s pass, **then** a pixel right; at 1.01
  s, back.

Tests: `tests/studio/options_look_test.gd::test_the_arrow_stands_before_the_chosen_button_and_steps_right_every_other_half_second`

Why: the reference counts frames; this keeps a 1-second period.

### SSC-061 Past four options the list scrolls with the cursor; four or fewer never scroll

- **Given** six options, **when** down six times, **then** the list at 0, 0,
  −40, −80, −80, −80; given four, never.

Tests: `tests/studio/options_look_test.gd::test_past_four_options_the_list_scrolls_with_the_cursor_as_the_reference`,
`tests/studio/options_look_test.gd::test_four_options_or_fewer_never_scroll`

### SSC-062 A value or the language changed writes the buttons again, every node kept

- **Given** Text speed, **when** right is pressed, **then** "Fast"; given
  French, "Vitesse"; the same nodes.

Tests: `tests/studio/options_look_test.gd::test_a_value_changed_writes_its_button_again_and_keeps_every_node`,
`tests/studio/options_look_test.gd::test_a_language_changed_writes_the_buttons_again_in_it`

### SSC-063 Cancel closes without a sound; confirm on the frame says its name

- **Given** the frame set to Gold, **when** confirmed, **then** the box says
  "Gold"; cancel closes, quiet.

Tests: `tests/studio/options_look_test.gd::test_cancel_closes_without_a_sound_and_confirm_on_the_frame_says_its_name`

### SSC-198 The options' buttons take the pointer

As the engine's rows (MNU-097): a button under the pointer gets the
cursor, a click confirms there. Past four options, the pointer moves the
cursor only where the list stays; resting at its edge steps it (CTL-035).

- **Given** the options, **when** the frame's button is clicked, **then**
  the cursor is on it and its name is said.
- **Given** six options, **when** the pointer moves onto the third
  button, **then** nothing; onto the second, the cursor there; resting at
  the bottom edge, the third, the list 40 up, then one at a time to the
  sixth and no further.

Tests: `tests/studio/options_look_test.gd::test_the_mouse_moves_the_cursor_on_a_button_a_click_confirms_there`,
`tests/studio/options_look_test.gd::test_past_four_the_pointer_moves_where_the_list_stays_its_edge_steps_it`

## Saving and loading

### SSC-111 Cancel plays the decision sound on the save and load screens

As the reference; the engine's own screens play the cancel sound.

- **Given** the save screen, then the load screen, **when** cancel is
  pressed, **then** each closes with the confirm sound alone.

Tests: `tests/studio/save_look_test.gd::test_cancel_plays_the_decision_sound_on_the_save_and_load_screens`

### SSC-064 A game's card stands in the middle as the reference draws it

A free file is a "New game" card.

- **Given** Ethan's game, **when** the load screen opens, **then** "Save 1",
  "Ethan", "Harbour", badges, Pokédex and time ending at 216, the player's
  sheet and Pichu's icon; the next card "New game".

Tests: `tests/studio/save_look_test.gd::test_a_game_s_card_stands_in_the_middle_as_the_reference_draws_it`

Why: the reference writes "Save 1" and "Corrupted Save File" in English
in every language, and shows a free file between two games damaged.

### SSC-065 The cursor blinks, and an icon moves as its HP says

- **Given** a half-HP Pichu, **when** its card shows, **then** its icon
  changes between 0.66 and 0.7 s; the cursor blinks every half second.

Tests: `tests/studio/save_look_test.gd::test_the_cursor_blinks_and_the_icon_moves_as_its_hp_says`

### SSC-066 Left and right slide the cards round, keys waiting meanwhile

- **Given** the cards, **when** right is pressed, **then** the cards slide
  in 0.1 s, a second right ignored; right on the last goes to the first.

Tests: `tests/studio/save_look_test.gd::test_left_and_right_slide_the_cards_round_keys_waiting_meanwhile`

Why: with a maximum reached, the reference's left from the first card
lands on a hidden one.

### SSC-195 Over a card nothing; a click slides the row to it, on the middle one chooses it

On the load and save screens alike, one function of the cards
(`pointer_act()`) decides: over a card, nothing, the row sliding under a
still pointer would slide it again; a click on the middle card chooses
it, as confirm; on another, the row slides to it, with the cursor's
sound, clicks waiting while it slides. Only the slice of the cards beside
the middle one shows on the screen. On the save screen, a game written
only in its own file buzzes at a click on another, and the cards do
nothing while it asks. The wheel slides the row; the right button
cancels. The owner chose this (20/12) over hover sliding the row or a
click on a card beside choosing it.

- **Given** two games, **when** the pointer moves over the right card,
  **then** nothing; a click two along slides two cards; on the left
  card's slice, back one; the wheel up, the first; a click on the middle
  card plays slot 1, with the confirm sound.
- **Given** the save screen, its game's file only, **when** the right
  card is clicked, **then** the buzzer, no slide; the middle card, "Would
  you like to save the game?".
- **Given** saving anywhere, **when** the right card is clicked, then the
  middle one, **then** slot 2 is written.

Tests: `tests/studio/save_look_test.gd::test_over_a_card_nothing_a_click_slides_the_row_to_it_or_plays_the_middle_one`,
`tests/studio/save_look_test.gd::test_the_right_button_leaves_the_load_screen`,
`tests/studio/save_look_test.gd::test_save_s_cards_take_the_pointer_the_row_kept_to_the_game_s_file`,
`tests/studio/save_look_test.gd::test_save_anywhere_a_click_slides_to_a_file_and_writes_it`

### SSC-067 Confirm plays a game at once, and starts one on a free or damaged card

- **Given** game 1, **when** it is accepted, **then** it is played; on the
  damaged card, "Corrupted Save File" and a new game in slot 2; on the free
  card, slot 3.

Tests: `tests/studio/save_look_test.gd::test_confirm_plays_a_game_at_once_and_starts_one_on_a_free_or_damaged_card`

Why: as the reference, and Ludovic's to say otherwise: loading has no
erase and a damaged file starts a new game.

### SSC-068 Cards show each game up to the last, then a free one within the maximum

- **Given** games 1 to 3, **when** the cards show, **then** cards 1 to 4;
  with 3 slots, 1 to 3; a lone card stays; loading shows no slot past a free
  one.

Tests: `tests/studio/save_look_test.gd::test_cards_show_each_game_up_to_the_last_then_a_free_one_within_the_maximum`,
`tests/studio/save_look_test.gd::test_a_lone_card_stays_and_the_load_screen_shows_no_slot_past_a_free_one`

Why: the reference shows a missing file between two games as a damaged
one.

### SSC-069 A card draws from an old summary, a lost species and a lost sheet

- **Given** a summary with nothing known, **when** its card shows, **then**
  "Save 1", zeros and "00:00", no sheet nor icons.

Tests: `tests/studio/save_look_test.gd::test_a_card_draws_from_an_old_summary_a_lost_species_and_a_lost_sheet`

### SSC-070 Saving asks on the bottom line, Yes and No in button windows, then says the game saved

Confirm on a card asks "Would you like to save the game?"
(`wg.save.line_question`) on the frame's bottom line (`team/win_txt`),
over the keys, Yes and No in
`team/select_button` windows against x 318, their bottom at y 215, as
the bag and the party ask; then, for a file holding a game, "Write over
this save?" (`wg.save.line_overwrite`), short enough for the line in each
language, as the engine's question is not. No, or cancel, writes none and closes. Written, the bottom
line says "The game was saved." for 1 s and the screen closes; a game
that cannot be written says so until confirm or cancel. The engine's
switches choose each step (`ask_to_save`, `ask_to_overwrite`,
`say_saved`, SAV-039). When any file may be written, saving moves along
them; a free file is not asked about writing over.

- **Given** saving game 1, **when** the screen opens, **then** "SAVE", the
  time as written, right does not move; accept asks on the bottom line,
  the keys hidden, the answers' windows ending at (318, 215).
- **Given** the question, **when** Yes, **then** "Write over this save?";
  Yes again writes, "The game was saved." shows, and after 1 s the screen
  closes.
- **Given** either question, **when** No, **then** nothing is written and
  the screen closes; cancel on the cards writes none.
- **Given** a game that cannot be written, **then** the bottom line says
  so until a key.
- **Given** saving anywhere, **then** right shows "New game", accept and
  Yes write slot 2 with no second question.

Tests: `tests/studio/save_look_test.gd::test_save_asks_on_the_bottom_line_then_writes_the_middle_file_and_says_so`,
`tests/studio/save_look_test.gd::test_no_to_either_question_or_cancel_on_the_cards_writes_none`,
`tests/studio/save_look_test.gd::test_a_game_that_cannot_be_written_says_so_until_a_key`,
`tests/studio/save_look_test.gd::test_save_moves_along_the_files_when_any_may_be_written`,
`tests/studio/save_look_test.gd::test_save_starts_on_the_game_s_file_keys_waiting_while_the_cards_slide`

Why: the reference writes at once, asking nothing; the owner chose to
ask first, as the engine's own save screen does, in the frame's way of
asking.

### SSC-071 A card's colours, its party's icons and the hours played

- **Given** 62 minutes played, **when** the card shows, **then** "01:02";
  the name in colour 9, the words and time in 26; a fainted Pokémon's icon
  still.

Tests: `tests/studio/save_look_test.gd::test_a_card_s_colors_its_party_s_icons_and_hours_played`

## Naming

### SSC-072 Two windows in the message skin, the map blurred behind

- **Given** naming, **when** it opens, **then** a window at (2, 2) 316 by 64
  and the hint at (2, 190) 316 by 48, Studio's blur behind.

Tests: `tests/studio/naming_look_test.gd::test_two_windows_in_the_message_skin_the_map_blurred_behind`

### SSC-073 The sheet, the phrase and each letter stand where the reference writes them; the hint breaks in 284

- **Given** "Ed", **when** it is named, **then** the sheet at (24, 32), the
  phrase at (56, 18), a slot each 8 pixels; a long hint breaks before
  "ENTER".

Tests: `tests/studio/naming_look_test.gd::test_the_sheet_the_phrase_and_each_letter_where_the_reference_writes_them`,
`tests/studio/naming_look_test.gd::test_the_hint_breaks_in_284_as_studio_breaks_a_long_text`

## Growing

### SSC-074 The level-up window stands where the reference places it, its icon moving

- **Given** a level gained, **when** the window shows, **then** a 140 by 180
  panel at (178, 60), six stats, the icon's second drawing after 0.2 s.

Tests: `tests/studio/growing_look_test.gd::test_studio_s_window_where_the_reference_places_it_its_icon_moving`

### SSC-075 Choosing the move to forget places each part where the reference does, the marked one green

- **Given** a new move, **when** the screen opens, **then** "New Move!", its
  PP and power; the selector moves to the known moves; a marked move's
  selector is green.

Tests: `tests/studio/growing_look_test.gd::test_studio_s_screen_where_the_reference_places_each_part_the_marked_one_green`

### SSC-200 The teaching's moves take the pointer where their selector stands

As the engine's (PKM-127), at each selector's place, the selector shown
or not.

- **Given** it waits, **when** the third known move's place is clicked,
  **then** it answers 2.

Tests: `tests/studio/growing_look_test.gd::test_studio_s_moves_take_the_pointer_where_their_selector_stands`

### SSC-076 The evolution's background is chosen by the tag under the player, snow and ice each their own

- **Given** no tag outside, **when** the evolution's background is chosen,
  **then** `back_grass`; inside, `back_building`; the grass tag,
  `back_tall_grass`; tall grass, `back_taller_grass`; snow and ice, their
  own; a picture missing from the battle backgrounds, none.

Tests: `tests/studio/growing_look_test.gd::test_studio_s_background_by_the_tag_under_the_player_snow_and_ice_each_their_own`

### SSC-181 An egg hatching stands on the screen's centre, the egg rocking on its base

As the reference places them: each picture's bottom middle on (160, 120),
half its width rounded down to its left.

- **Given** an egg picture 33 by 48 and a front picture 40 by 30, **when**
  the hatching opens, **then** the egg at (144, 72), rocking about
  (16.5, 48), the Pokémon at (140, 90).

Tests: `tests/studio/hatching_look_test.gd::test_the_egg_and_the_pokemon_stand_on_the_centre_the_egg_rocking_on_its_base`

### SSC-182 An egg hatching is over the evolution's background, unless one is given

The reference's background out of battle, chosen as SSC-076 chooses the
evolution's.

- **Given** the player outside on no tag, **when** the hatching opens,
  **then** `back_grass`; inside, `back_building`; a background given, that
  one.

Tests: `tests/studio/hatching_look_test.gd::test_its_background_is_the_evolution_s_by_where_the_player_stands_unless_given`

## The move reminder

### SSC-150 The reminder lies over the drifting background, `summary/remind` at its corner, and comes in 16 ticks

- **Given** the reminder, **when** it opens, **then** the background, then
  `summary/remind` at (0, 0), the rows, the keys and the bottom line over
  them; it crossfades in 16 ticks.

Tests: `tests/studio/move_reminder_look_test.gd::test_the_picture_lies_over_the_background_under_the_top_and_the_keys`

### SSC-151 Its keys are select, next, previous and quit, on confirm, down, up and cancel

`wg.summary.button_select`, `wg.summary.button_next`,
`wg.reminder.button_previous` and `wg.summary.button_quit`, each beside
its key's cell of `pokedex/key_short`.

- **Given** the reminder, **when** it opens, **then** ": select", ": next",
  ": previous", ": quit"; the cells of confirm, down, up and cancel.

Tests: `tests/studio/move_reminder_look_test.gd::test_the_keys_are_select_next_previous_and_quit_on_confirm_down_up_cancel`

Why: Better than the reference: down says ": next", where the
reference's says the summary's ": moves"; up says a key, where the
reference's writes ": previous" in English in every language.

### SSC-152 The top shows the Pokémon's name, gender, level and icon where the reference does, its icon's drawings going round

The name at (11, 8) in colour 9, the gender's mark 13 + its width from
the left at y 10; the level's word at (11, 22) in colour 9, the level
3 past it in colour 11; the icon's middle at (94, 20), each drawing for
the party's time; asleep or fainted, still.

- **Given** a female Pichu at level 12, **when** its reminder opens,
  **then** its name, the sheet's third mark beside it, "12" past the
  level's word, the icon's first drawing; a sixth of a second later its
  second; asleep, the first still.

Tests: `tests/studio/move_reminder_look_test.gd::test_the_top_shows_its_name_gender_level_and_icon_as_the_reference`,
`tests/studio/move_reminder_look_test.gd::test_an_asleep_pokemon_s_icon_stands_still`

### SSC-153 The stats stand on the summary's grid, the nature's raised one in colour 22, its lowered one in 23

The nature's line, then HP, Attack and Defense down the first column,
Special Attack, Special Defense and Speed down the second; each value
right-aligned in colour 1, HP's "HP / max"; HP's word never coloured.

- **Given** a Lonely Pichu, **when** its reminder opens, **then** Attack's
  word in colour 22, Defense's in 23, HP's and Speed's in 0.

Tests: `tests/studio/move_reminder_look_test.gd::test_the_stats_on_the_reference_s_grid_the_nature_s_coloured_hp_never`

### SSC-154 Five rows of moves, 32 apart from (12, 42): the selector, type, name and PP

Each row: `summary/remind_selector` at (-2, 0) under the cursor; the
type's cell at (0, 17); the name at (2, 0); the PP word at (34, 16) and
the move's PP centred by its ink in 60 from 34, in colour 1.

- **Given** five moves to remind, **when** the reminder opens, **then** five
  rows, the first selected, Growl's PP "11".

Tests: `tests/studio/move_reminder_look_test.gd::test_five_rows_32_apart_from_12_42_each_its_selector_type_name_and_pp`

### SSC-155 The move under the cursor shows its details on the summary's grid, 71 lower

Its type and category at (175, 92) and (175, 108), its power and
accuracy right-aligned (the "none" word for 0), its description from
(114, 122); with no move, the words alone.

- **Given** Cut under the cursor, **then** "40", "90" and its words;
  **when** down is pressed, **then** Growl: "none" twice, a status move's
  category.
- **Given** no move to remind, **then** no row, no detail, the words.

Tests: `tests/studio/move_reminder_look_test.gd::test_the_move_under_the_cursor_shows_its_details_71_lower_than_the_summary_s`,
`tests/studio/move_reminder_look_test.gd::test_with_no_move_to_remind_nothing_shows_but_the_words`

### SSC-156 The list follows the cursor in its middle, but at its ends; with five moves or fewer it stands still

- **Given** six moves, **when** down is pressed three times, **then** the
  list one down, the cursor on its third row; twice more, its last row;
  once more, the first move on the first row; up, the last again.
- **Given** five moves, **when** down is pressed four times, **then** the
  list never moves.

Tests: `tests/studio/move_reminder_look_test.gd::test_six_moves_the_list_follows_the_cursor_in_its_middle_but_at_its_ends`,
`tests/studio/move_reminder_look_test.gd::test_five_moves_the_list_stands_still`

### SSC-157 Left alone, it asks on the bottom line, the three first keys hidden; a key or the mouse moving takes it away

- **Given** the reminder, **when** 3 seconds pass, **then** nothing; past
  them, "Which move should Pichu learn?" on `team/win_txt` at (0, 217),
  its name given as the text is filled (no placeholder told without a
  value), quit's key alone; **when** down is pressed, or the mouse moves, **then**
  it goes, the keys back.

Tests: `tests/studio/move_reminder_look_test.gd::test_left_alone_it_asks_on_the_bottom_line_the_three_first_keys_hidden`

### SSC-158 A key button clicked shows pressed; released on it, it does its key's action

- **Given** the reminder, **when** next is clicked, **then** it shows
  pressed, then the cursor on the second move; previous twice, round to
  the last, the list following; released off the key, nothing; quit
  closes; select teaches the move under the cursor, the keys doing
  nothing meanwhile.

Tests: `tests/studio/move_reminder_look_test.gd::test_a_key_clicked_shows_pressed_released_on_it_does_its_key_s_action`,
`tests/studio/move_reminder_look_test.gd::test_confirm_clicked_teaches_the_move_under_the_cursor`

### SSC-199 The reminder's rows take the pointer at their selector's place

As the engine's (PKM-126); a row is as large as its selector's picture,
shown under the cursor only.

- **Given** six moves, **when** the pointer moves onto the fourth row,
  **then** nothing (the list would move); onto the third, the cursor
  there; resting at the list's bottom edge, the fourth move, the list one
  down, its selector on the third row.

Tests: `tests/studio/move_reminder_look_test.gd::test_the_mouse_moves_the_cursor_where_the_list_stays_its_edges_step_it`

Why: Better than the reference: a click on next or previous moves the
cursor the key would; the reference's moves the list's alone, so a
later select teaches another move than the one shown.

## The field move bar

### SSC-106 The field move bar shows as the reference's: bands, the player, strobes, the picture crossing

Its pictures are the look's `transitions/hidden_move_*`, copied by the
import; the player's cell (3, 2) of its look's `pokecenter` sheet, none
without one.

- **Given** the bar, **when** it opens, **then** its five bands fade in one after the
  other, 0.01 s each after 0.01 s, then the player at (145, 102) in
  0.04 s; at 0.1 s the strobes show, scrolling from x -320 to 0 each
  half second.
- **Given** the bar, **when** the picture crosses, **then** its foot's middle goes from
  (416, 168) to (160, 168) in 1 s, eased as the reference's, stays
  0.51 s, then goes to (-96, 168) in 1 s; it is lifted by its front offset.
- **Given** the bar, **when** it ends, **then** the strobes fade out, then the player, then
  the bands from the last to the first, 0.04 s each; it closes at 2.84 s.

Tests: `tests/studio/field_move_look_test.gd::test_the_bands_fade_in_one_after_the_other_then_the_player_then_the_strobes`,
`tests/studio/field_move_look_test.gd::test_the_picture_s_foot_crosses_from_416_to_160_then_minus_96_at_168`,
`tests/studio/field_move_look_test.gd::test_it_fades_out_the_strobes_the_player_then_the_bands_last_to_first`,
`tests/studio/field_move_look_test.gd::test_the_player_hands_its_pokemon_over_from_its_look_s_pokecenter_sheet`,
`tests/studio/field_move_look_test.gd::test_the_pictures_are_the_look_s_read_as_the_game_starts_and_the_import_copies_them`

## The trainer card

### SSC-077 The card's texts stand where the reference writes them, in its colour 9

Each in a box 16 high: the start date at (4, 4) as `dd/mm/YYYY`, the
money right in (225, 4, 88) as `<money>$`, the name centred in
(217, 26, 96), the id at (217, 128) as `%05d`, the badges at (122, 156),
the play time at (122, 190) as `hh : mm`. Their words are Studio's
lines; an older save writes no date.

- **Given** Alex, id 123456789, 950 of money, 65 minutes played, **when**
  the card opens, **then** "950$" from x 290, "Alex" centred, "ID No.:
  56789", "Time: 01 : 05"; in French, "Temps de jeu : 01 : 05".
- **Given** 123456 of money, **then** "123456$", further left.

Tests: `tests/studio/trainer_card_look_test.gd::test_the_texts_stand_where_the_reference_writes_them_in_its_colour_9`,
`tests/studio/trainer_card_look_test.gd::test_in_french_the_card_says_studio_s_french_lines`,
`tests/studio/trainer_card_look_test.gd::test_a_short_id_keeps_five_digits_and_more_money_moves_left`,
`tests/studio/trainer_card_look_test.gd::test_a_game_saved_before_the_start_was_kept_writes_no_date`,
`tests/studio/held_item_words_test.gd::test_the_trainer_card_s_words_are_studio_s`

Why: `$` and the date's order are written in the reference's code; Studio's
look keeps them, the engine's card takes them from its keys.

### SSC-078 The panels over the drifting background, the quit key alone

The import copies every picture of Studio's `graphics/interface/tcard/`.

- **Given** the card, **when** it opens, **then** `tcard/background` at
  (0, 0), the background drifting, only the fourth key, ": quit".

Tests: `tests/studio/trainer_card_look_test.gd::test_the_pictures_stand_where_the_reference_puts_them_the_quit_key_alone`,
`tests/studio/trainer_card_look_test.gd::test_the_importer_copies_every_trainer_card_picture`

### SSC-079 Region 1's eight badges, each in its panel, shown once won

Badge `i` at (14 + 48 × (i mod 2), 30 + 49 × (i div 2)), its cell of
`tcard/badges` (2 × 4 cells of 32). The count is every region's.

- **Given** badges 2 and 7 of region 1 and badge 1 of region 2, **when**
  the card opens, **then** two badges shown, "Badges: 3".

Tests: `tests/studio/trainer_card_look_test.gd::test_each_of_region_1_s_badges_stands_in_its_panel_shown_once_won`

Why: the reference counts six regions and draws one; kept, its number
stays exact.

### SSC-080 The player's picture centred in its frame as the reference sets its origin

Its origin `(size − (80, 73)) / 2`, rounded down, at (222, 49); none
without a `card` picture. A Studio look's `card` picture is
`interface/tcard/<base>_m` or `_f`, else `<base>` for both, in the
`wildgrass/paths/graphics` folder, as `set_appearance_set` names it (the
import copies them there with the look's default `interface_folder`).

- **Given** an 80 × 80 picture, **when** the card opens, **then** at
  (222, 46); 96 × 96, at (214, 38).
- **Given** `set_appearance_set("player")`, **then** the boy's
  `player_m`, the girl's `player_f`; `"hero"`, `hero` for both.

Tests: `tests/studio/trainer_card_look_test.gd::test_the_player_s_picture_is_centred_in_its_frame_as_the_reference_sets_its_origin`,
`tests/studio/trainer_card_look_test.gd::test_without_a_card_picture_none_shows`,
`tests/studio/script_context_characters_test.gd::test_the_look_set_gives_the_trainer_card_s_picture_a_boy_s_a_girl_s_or_one_for_both`

### SSC-081 Cancel closes the card without a sound; a click released on quit closes it

- **Given** the card, **when** cancel is pressed, **then** it closes,
  quiet.
- **Given** the card, **when** a left click is released on the quit key,
  **then** it closes; pressed, right, or released outside, not.

Tests: `tests/studio/trainer_card_look_test.gd::test_cancel_closes_without_a_sound`,
`tests/studio/trainer_card_look_test.gd::test_a_click_released_on_the_quit_key_closes_the_card`

Why: as the reference. Chosen by Ludovic, 10/12/2026.

## The shop

### SSC-082 The shop's pictures stand where the reference draws them; the background unless a script hides it

The money window at (7, 4), the banner (`shop/banner_<language>`, else
`_en`) at (0, 0), the arrow at (105, 79) stepping a pixel left every other
half second, the item's window at (7, 144), the scroll bar at (310, 33);
the drifting background under them, gone with `{"show_background":
false}` (the map behind). The import copies the shop's pictures, both
banners too.

- **Given** a shop, **when** it opens, **then** each picture in its place,
  back to front: the background, the buttons, the money, the banner, the
  arrow, the window, the scroll bar; in French, `banner_fr`.
- **Given** no background asked, **then** none, the rest shown.

Tests: `tests/studio/shop_look_test.gd::test_the_pictures_stand_where_the_reference_draws_them`,
`tests/studio/shop_look_test.gd::test_in_french_the_banner_is_french_s`,
`tests/studio/shop_look_test.gd::test_with_no_background_asked_the_map_shows_behind`,
`tests/studio/shop_look_test.gd::test_the_arrow_steps_aside_every_other_half_second`,
`tests/studio/shop_look_test.gd::test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing`,
`tests/studio/shop_look_test.gd::test_the_importer_copies_the_shop_s_pictures_both_banners_too`

### SSC-083 Three buttons about the cursor's line, the chosen one the second, each its icon, name and price in figures

Button `i` at (128, 30 + 38 × i), the second 14 to the left; the line
before the cursor's in the first, none past either end. In each, the icon
at (3, 2), the name centred in (37, 8, 92) in colour 10, the price ending
at 170 in colour 0, unshadowed.

- **Given** a Poké Ball, a Potion, the Bell and TM06, **when** the shop
  opens, **then** no first button, "Poké Ball" "200" chosen, "Potion"
  "300"; on TM06, "Bell" "500", "TM06" "3000" chosen, no third.

Tests: `tests/studio/shop_look_test.gd::test_three_buttons_about_the_cursor_s_line_the_second_chosen_their_prices_bare`

Why: the reference writes a button's price as bare figures, in a box
37 wide; the money window says the money as the language writes it.

### SSC-084 A line on, the list slides as the reference's; going round jumps

Down the list, every button 13 up on each of the first two frames; up,
12 down, the chosen one 3 to the right; on the fourth frame, drawn about
the new line. The item's window shows the new line at once; no key is
taken until the list is drawn again.

- **Given** the first line, **when** down is pressed, **then** the buttons
  at 17, 55, 93, then 4, 42, 80 twice, then in their places about the
  Potion; a down meanwhile, nothing.
- **Given** the second line, **when** up, **then** the chosen one at
  (120, 92) after two frames; from the first, up goes to the last at once.

Tests: `tests/studio/shop_look_test.gd::test_a_line_down_slides_the_buttons_up_13_twice_holds_then_draws_them_again`,
`tests/studio/shop_look_test.gd::test_a_line_up_slides_them_down_12_twice_the_chosen_one_3_right_and_round_jumps`

### SSC-085 The item's window: its name, its description wrapped, the count held bare, what is left in a limited shop

The name at (22, 8), the description wrapped in (10, 22, 286), lines 16
apart, what is left at (23, 73) in colour 10 in a limited shop only, the
bag's picture at (256, 76) and the count held beside it at (276, 76) in
colour 10; none shadowed.

- **Given** 7 Poké Balls held, **when** the shop opens on it, **then**
  "Poké Ball", "A ball.", "7"; nothing left told.
- **Given** a limited shop of 2 Potions, **then** "Left: 2" (the
  `wg.shop.in_stock` key; Studio's "In stock : 2").

Tests: `tests/studio/shop_look_test.gd::test_the_item_s_details_its_count_held_bare_beside_the_bag_s_picture`,
`tests/studio/shop_look_test.gd::test_a_limited_shop_tells_what_is_left_in_colour_10`,
`tests/studio/shop_look_test.gd::test_the_reference_s_unshadowed_texts_have_no_shadow_its_names_theirs`

Why: the reference draws the count held beside its picture, no words;
the engine's scene says it with `wg.shop.held`.

### SSC-086 The money window: the money's title and the amount ending at 118, in white

"<title> :" at (5, 7), the amount (`wg.money.amount`) ending at 118,
both white, unshadowed; the amount follows the money.

- **Given** $1,000, **when** the shop opens, **then** "Money :" and
  "$1,000" from 83; $500 spent, "$500" from 95.

Tests: `tests/studio/shop_look_test.gd::test_the_money_window_its_title_and_the_amount_against_the_right_in_white`

### SSC-087 The scroll bar's thumb goes down 90 from the first line to the last, and stays at the cursor after a purchase

At y 36 + 90 × line / (lines − 1), rounded down; a Pokémon shop's 128.

- **Given** four lines, **when** down is pressed, **then** 66; on the
  last, 126.
- **Given** the Bell bought on the third line of four, **then** the list
  drawn again about TM06, the thumb at 126.

Tests: `tests/studio/shop_look_test.gd::test_the_scroll_bar_s_thumb_goes_down_90_from_the_first_line_to_the_last`,
`tests/studio/shop_look_test.gd::test_bought_the_list_is_drawn_again_and_the_thumb_stays_at_the_cursor`

Why: after each purchase, the reference puts the thumb back at the top
whatever the line chosen.

### SSC-196 The mouse reaches the buttons about the cursor's line; a line slides to the one under it

Button `slot` shows the line `slot - 1` from the cursor's. The pointer
onto a button beside moves nothing; resting at the list's edge slides it
a line, as the key (CTL-035); nothing is read while it slides. A click on
the chosen one buys it (SHP-038).

- **Given** four goods, **when** the pointer moves onto the third button,
  **then** the Poké Ball still; resting at its bottom edge, the Potion,
  the list sliding; a click meanwhile does nothing; slid, resting at the
  top edge, the Poké Ball; a click on the second, "How many Poké Balls?".

Tests: `tests/studio/shop_look_test.gd::test_the_mouse_reaches_the_buttons_a_line_slides_a_click_buys`

### SSC-088 A Pokémon shop: four buttons, its window below them

Four buttons, each the Pokémon's icon (its first drawing) at (2, 0); the
window at (7, 184): the name at (20, 9) in white, the level at (14, 26)
(`wg.party.level`), the genus at (58, 26), what is left at (205, 27) in
colour 10 in a limited shop; its own scroll bar, `shop/pkm_scroll`.

- **Given** Pikachu at 2500 level 50, Meowth at 500 and Eevee at 300,
  **when** the shop opens, **then** three buttons shown, "Pikachu",
  "Lv. 50", "Mouse Pokémon"; up, the thumb at 164.
- **Given** a farm of two Eevee, **then** "Left: 2" at (205, 27).

Tests: `tests/studio/shop_look_test.gd::test_a_pokemon_shop_four_buttons_its_window_below_them`,
`tests/studio/shop_look_test.gd::test_a_limited_pokemon_shop_tells_what_is_left_where_the_reference_writes_it`

### SSC-089 Selling, the bag shows the price ending at 140 of the compact info and its key says sell

In the `sell` mode, the selling price (`wg.money.amount`) ends at 140,
1 of the compact info, in colour 10; the first key ": sell"
(`wg.bag.key_sell`, 9000:155), the last ": cancel".

- **Given** a Potion priced 300, **when** the bag opens to sell, **then**
  "$150"; opened plainly, no price.

Tests: `tests/studio/bag_look_test.gd::test_selling_its_price_ends_at_140_of_the_compact_info_and_its_key_says_sell`

## The quest book

The engine's quest book (feature 7) as the reference draws it, on 320 ×
240: the background drifting, each category's list of seven buttons under
`quest/frame`, the category's window, the scroll bar, the arrow and the
key buttons; every number read from the reference's code. Its pictures are
the interface folder's `quest/*`, copied by the import.

### SSC-116 The quest book's parts stand where the reference puts them

The category's window at (28, 4), its name centred by its ink in 88 from
x 33, in colour 10, its line placed as the reference places a box 0 high
at y 17; its arrows at (18, 10) and (128, 10), the left one hidden on the
main quests, the right one on the failed ones. The buttons from (19, 41),
28 apart, each `quest/win_active` cut 20 high, its border 17 down, the
quest's name at (26, 5) in colour 10. The scroll bar at (310, 38), shown
from two quests, its button at y 42 + 153 × index / (count − 1); the arrow
at (3, 46), shown while the category has a quest. The keys "Select" and
"Quit".

- **Given** three main quests, **when** the book opens, **then** Q0 to Q2
  at y 41, 69, 97; the other four buttons hidden.
- **Given** eight, **then** seven show, the seventh's top at y 209, under
  the frame's bottom bar from 214, as the reference; given one, no scroll
  bar.

Tests: `tests/studio/quest_book_look_test.gd::test_the_parts_stand_where_the_reference_puts_them`,
`tests/studio/quest_book_look_test.gd::test_eight_quests_show_seven_the_seventh_s_top_under_the_frame`,
`tests/studio/quest_book_look_test.gd::test_one_quest_shows_no_scroll_bar`

### SSC-117 The quests finished on `quest/win_finished`, the failed ones on `quest/win_active`

As the reference; each list but the one shown waits see-through.

- **Given** a quest finished and one failed, **when** the book opens,
  **then** no main list, no arrow; the finished list's buttons on
  `quest/win_finished`, the failed one's on `quest/win_active`.

Tests: `tests/studio/quest_book_look_test.gd::test_the_finished_quests_on_their_window_the_failed_on_the_active_one`

### SSC-118 Up and down slide the list a button at a time

Down: each button rises 28, the first fading out then going last at y 209,
hidden; the last, given the quest coming in, fading in from see-through.
Up: the last, given the quest before, falls from y 13 to 41 fading in; the
one before it falls fading out. Each 0.25 s, eased as the reference's
smooth moves (`1 − cos(π/2 × t^1.5)^5`), positions rounded down; keys do
nothing meanwhile.

- **Given** nine quests, **when** down, **then** Q1 to Q6 on top, the old
  first last and hidden, the scroll bar's button 19 lower; down again, Q7
  comes in.
- **Given** the list moved down, **when** up, **then** Q0 back on top.

Tests: `tests/studio/quest_book_look_test.gd::test_down_slides_each_button_up_the_first_fading_out_to_the_last_place`,
`tests/studio/quest_book_look_test.gd::test_up_brings_the_quest_before_down_from_above_the_sixth_fading_out`

### SSC-119 Held, the list goes on as soon as it stands still, faster from the third and sixth steps

0.25 s a button, then 0.15 from the third step in a row, 0.05 from the
sixth; a frame with neither key held starts the count again.

- **Given** twelve quests, **when** down is held, **then** paces 0.25,
  0.25, 0.15, 0.15, 0.15, 0.05…; released and pressed again, 0.25.

Tests: `tests/studio/quest_book_look_test.gd::test_held_down_the_list_goes_on_faster_from_the_third_and_sixth_steps`

### SSC-120 Left and right slide the list out, wait, then slide the next one in

The category's name, its arrows, the scroll bar and the arrow change at
once. After 0.01 s, the list shown moves 320 out, fading, in 0.5 s; a 0.5
s wait; the new list moves in from 320 the other side, from see-through,
in 0.5 s. A category without quests skips its part, the wait kept after a
list going out.

- **Given** main and side quests, **when** right, **then** the main list at
  −320 by 0.51 s, the side list at 0, opaque, by 1.51 s; left, back.
- **Given** a side quest only, **when** right then right again, **then** the
  side list in by 0.51 s; out, busy until 1.01 s.

Tests: `tests/studio/quest_book_look_test.gd::test_left_and_right_slide_the_list_out_a_wait_then_the_next_in`,
`tests/studio/quest_book_look_test.gd::test_into_a_category_without_quests_the_list_goes_out_the_wait_kept`

### SSC-121 Confirm unfolds the first button, the others moving down

In 0.5 s: its picture's cut from 20 to 107 high, its border from 17 to
104, the buttons below 87 down; what shows under it uncovered from y 61
to 148: the description at (27, 62) broken in 272, the goal still to do at
(27, 129) in colour 10. After 0.12 s, the goals' window at (27, 62) opens
from 1 to 64 high in 0.28 s. The keys: the next part's name and "Back".

- **Given** eight quests, **when** confirmed, **then** the buttons at y 41,
  156, 184, 212, 240, 268, 296.

Tests: `tests/studio/quest_book_look_test.gd::test_confirm_unfolds_the_first_button_the_others_and_the_seventh_moving_down`

Why: Better than the reference: it moves the second to the sixth button
only; the seventh stays at y 209 (5 pixels over `quest/frame`'s bottom bar
from 214) over the fourth, moved to 212. Here the seventh moves too.

### SSC-122 The view key turns the description, the earnings and the goals; the earnings four a page

The earnings' window at (25, 63), its four cases at (28, 64), (162, 64),
(28, 99), (162, 99), each its window even empty: the icon at (1, 1), "x"
and the count at (35, 3) in colour 10, the name at (34, 17) in colour 24.
Money shows the icon of Studio's item 223.

- **Given** a quest of 500 money and four potions' earnings, **when** its
  earnings show, **then** "x500", "Money", the Amulet Coin's icon; right,
  "x4", "Potion", the other cases empty.

Tests: `tests/studio/quest_book_look_test.gd::test_the_view_key_turns_the_description_the_earnings_the_goals`,
`tests/studio/quest_book_look_test.gd::test_the_earnings_four_a_page_money_with_item_223_s_icon`

Why: Better than the reference: it counts `size / 4 + 1` pages, an empty
one last when the earnings fill their pages (8, 12…); here as many as they
fill, as the engine's look.

### SSC-123 The goals move a line at a time, each arrow shown while they can move its way

The goals in one text broken in 272, 16 a line, moved 16 a step; the
arrows `quest/arrow_choice` turned up about their top right corner at
(257, 3) and down about their bottom left one at (257, 59) in the goals'
window. No mark on a goal done, as the reference.

- **Given** six goals, **when** down, **then** the text 16 up, both arrows;
  down twice more, 32 up, the up arrow only.

Tests: `tests/studio/quest_book_look_test.gd::test_the_goals_lines_move_a_line_at_a_time_their_arrows_while_they_can`

Why: Better than the reference: its arrows show from 8 goals on, though
the lines move from 5.

### SSC-124 Cancel folds the quest back, the part shown kept, then closes with the cancel sound

Folding plays unfolding backwards, the goals' window shutting after 0.12 s
and hidden at 0.4 s.

- **Given** a quest unfolded on its earnings, **when** cancel, **then** by
  0.5 s all back, the earnings still the part; cancel again closes, the
  cancel sound played.

Tests: `tests/studio/quest_book_look_test.gd::test_cancel_folds_it_back_the_part_kept_then_closes_with_its_sound`

### SSC-125 The arrow steps two pixels left and back each half second

At the whole pixel it has reached, as the reference.

- **Given** the arrow, **when** eight sixteenths of a second pass, **then**
  x 3, 2, 2, 1, 1, 1, 2, 2.

Tests: `tests/studio/quest_book_look_test.gd::test_the_arrow_steps_two_pixels_left_and_back_each_half_second`

### SSC-197 The pointer reaches the list shown; a jump lays it at rest, a step slides

The buttons of the category shown take the pointer, not the other lists
standing see-through beneath them. As the engine's (SCR-098), the pointer
over a quest chooses nothing; resting at the list's edge steps it,
sliding, as the key. A click on the quest after or before the one chosen
slides the list one step; further, the list is laid at rest on its quest
at once, the slide taking one step only, then it unfolds. A click while
the list slides does nothing.

- **Given** nine quests, **when** the pointer moves over the fourth
  button, **then** the first stays chosen; resting at the bottom edge,
  the second, sliding; at rest, a click on the third button, the fourth
  quest, laid at once and unfolded, the last button shown again.
- **Given** the side quests shown, **when** the pointer moves over their
  third button, **then** the first side quest stays chosen.

Tests: `tests/studio/quest_book_look_test.gd::test_the_mouse_reaches_the_list_shown_a_jump_at_rest_a_step_slides`

## The world map

The engine's world map (feature 38) as the reference draws it, on 320 ×
240; every number read from the reference's code. Its pictures are the
interface folder's `worldmap/*` and the `pokedex/key_short` keys, copied
by the import with the three folders of markers.

### SSC-126 The world map's parts stand where the reference puts them

The background `worldmap/background_animated`, `worldmap/background_map`
over it; the area, 257 × 168 at (49, 37), clipping the map, the zones,
the markers and the cursor (`worldmap/cursor`'s first 8 × 8 drawing);
`worldmap/frame` over them, and the info box over all: the zone under the
cursor centred in 132 from (10, 18), "..." on none; the region upper-case,
bold, at the end of 150 from x 150; Studio's Y key (cell 1) at (40, 221)
and "Next map" at (60, 221), X (cell 21) at (190, 221) and "Zoom +/-" at
(210, 221), in colour 10. In `view`, the town map item's icon at
(13, 106).

- **Given** the player's world map, **when** the town map opens, **then**
  each part there, in that order.

Tests: `tests/studio/world_map_look_test.gd::test_the_parts_stand_where_the_reference_puts_them`

### SSC-127 Zoomed out, the area's contents shrink by half toward its middle

What is at `x` in the area shows at `⌊64.5 + x / 2⌋`, `y` at
`⌊42.5 + y / 2⌋`, half size: on the screen, `⌊113.5 + x / 2⌋` and
`79 + y / 2` for a map not scrolled, as measured on the
reference's town map. Back to 1, the same image as before.

- **Given** the cursor on (16, 10), **then** it at (177, 117) and the map
  at (49, 37); **when** zoomed out, **then** (177, 119) and (113, 79),
  half size; **when** back, **then** (177, 117) and (49, 37).

Not measured on the reference: a larger map scrolled and zoomed out, and
the half pixels of an odd place; the engine holds to the same rule.

Tests: `tests/studio/world_map_look_test.gd::test_zoomed_out_the_area_shrinks_toward_its_middle_as_measured`

### SSC-128 A smaller map is centred; on a larger one the cursor stays 120 right and 76 down

As the reference: a map narrower than 256 or lower than 168 moves in by
half the difference, rounded down; a larger one moves with the cursor,
within its edges, the cursor's corner 120 right and 76 down of the
area's. The cursor goes over the map's picture, eight pixels a cell.

- **Given** a map 121 × 80, **when** it opens, **then** it at (68, 44)
  in the area, 67.5 rounded down as the reference's; the cursor over 15
  cells across, the picture's.
- **Given** a map 512 × 336, **when** it opens on (40, 30), **then** the
  cursor at (120, 76), there still a cell right; on (63, 41), at
  (249, 160); on (2, 2), at (16, 16).

Tests: `tests/studio/world_map_look_test.gd::test_a_map_smaller_than_the_room_is_centred_in_it`,
`tests/studio/world_map_look_test.gd::test_on_a_larger_map_the_cursor_stays_120_right_and_76_down`

### SSC-129 The cursor crosses a cell in five frames, on the directions held, diagonals too

A direction pressed is read on the next frame, with those held, as the
reference's `dir8`: down before up; with one of them, left before right;
alone, right before left. The cursor moves 2 pixels a frame, the zone
named at once; no direction is taken until it stands.

- **Given** the cursor on (3, 2), **when** right is pressed, **then** it
  at x 24, 26, 28, 30, 32; a key pressed meanwhile not taken.
- **Given** the cursor, **when** right is held ten frames, **then** two
  cells; down and right, a cell down and right; up, down, left and right,
  down and left.

Tests: `tests/studio/world_map_look_test.gd::test_the_cursor_crosses_a_cell_in_five_frames_taking_no_key_meanwhile`,
`tests/studio/world_map_look_test.gd::test_held_the_directions_move_on_diagonals_too_down_and_left_first`

### SSC-206 The pointer puts the world map's cursor on the cell under it at once, the origin kept

The cell is read where the area shows it, its origin and offset, zoomed
out toward its middle at half size; only the cells of the map's picture.
The cursor is there at once, a move under way stopped; the origin does
not follow it. A click is confirm there; the right button cancel.

- **Given** Hoenn's origin at (200, 164), **when** the pointer moves to
  the area's (1, 1), **then** the cursor is on (25, 20), at (0, -4) in the
  area, the origin kept.
- **Given** the Isles centred at (68, 44), **when** the pointer is past
  their 15th cell, **then** the cursor stays.

Tests: `tests/studio/world_map_look_test.gd::test_the_pointer_puts_the_cursor_on_the_cell_under_it_at_once_the_map_still`,
`tests/studio/world_map_look_test.gd::test_on_a_small_map_the_pointer_reads_only_its_picture_s_cells`,
`tests/studio/world_map_look_test.gd::test_a_click_is_confirm_on_the_cell_the_right_button_cancel`

### SSC-130 The cursor blinks every half second; the background drifts half a pixel a frame

The cursor's second drawing from the 30th frame, its first again at the
60th; the background half a pixel right and down each frame, round every
16.

- **Given** the town map, **when** frames pass, **then** the second
  drawing on frame 30, the first on 60, the second again on 90; the
  background at -15.5 on frame 1, at 0 on 32.

Tests: `tests/studio/world_map_look_test.gd::test_the_cursor_blinks_every_half_second_the_background_drifts`

Why: Better than the reference: each opening starts as the town map's;
the reference's Pokédex keeps its map's blink and drift from one showing
to the next.

### SSC-131 The zones' cells, each its cut of `worldmap/zones`, pulse red

Each cell the cut its neighbours below, left, right and above ask, as the
reference's sixteen; red at `(300 + c) / 500`, `c` from 0 up to 100, down
to -1 and up again, 202 frames round. A roamer's icon
(`worldmap/pokemons_icons/<its sheet's name>`) centred on one of its
cells.

- **Given** the cells (0, 0), (0, 1), (1, 1), **when** the town map
  opens, **then** the cuts (0, 1),
  (1, 3), (2, 4); the red at 301, 400, 299, 300 / 500 on frames 1, 100,
  201, 202.

Tests: `tests/studio/world_map_look_test.gd::test_the_zones_each_their_cut_pulse_red`

### SSC-187 In Fly's mode, the zones one may fly to pulse purple

As the reference's: purple at `(300 + 2c) / 600`, `c` as SSC-131's.

- **Given** the route visited with a fly point, **when** the fly map
  opens, **then** its cells pulse purple, 302 / 600 on frame 1, 500 / 600
  on frame 100.

Tests: `tests/studio/world_map_look_test.gd::test_in_fly_the_zones_one_may_fly_to_pulse_purple`

### SSC-132 The player's marker is its look's; a script's stand by their origins

The player's `worldmap/player_icons/<appearance set>_<m or f>`, else
`default`, centred on its cell, on its own world map only; a script's
`worldmap/icons/<name>` centred, or its left, right, top or bottom on the
cell's.

- **Given** the appearance set `hero_01_red`, **when** the town map
  opens, **then** `hero_01_red_m`,
  16 × 18, at (20, 11) for the cell (3, 2).
- **Given** a 12 × 10 marker centred on (5, 5), right and down on (6, 6),
  left and up on (7, 7), **when** the town map opens, **then** at
  (38, 39), (44, 46), (56, 56).

Tests: `tests/studio/world_map_look_test.gd::test_the_player_s_marker_its_look_s_and_a_script_s_by_their_origins`

### SSC-133 A species' habitat shows at once, its icon in the box, "Unknown Zone" with no cell

From the Pokédex entry, no crossfade, as the reference's Pokédex shows its
map; the town map crossfades in 16 ticks. The species' icon, of the form
and gender shown (the female one if it has one), centred at
(28, 123), a drawing every 10 frames; "Unknown Zone" in a `message`
window 200 × 30 at (76, 77), its words centred in 170.

- **Given** Rattata's entry, **when** its habitat opens, **then** its icon
  at (12, 107), its second drawing after 10 frames; given Zubat's, no
  cell, "Unknown Zone".
- **Given** Studio's entry, **when** the habitat key is pressed, **then**
  its species' habitat at once; cancel comes back to the entry.
- **Given** Rattata's form 1, **when** its habitat opens, male then
  female, **then** that form's icon, then its female one.

Tests: `tests/studio/world_map_look_test.gd::test_a_species_habitat_shows_at_once_its_icon_unknown_without_a_zone`,
`tests/studio/world_map_look_test.gd::test_a_species_habitat_s_icon_is_its_form_and_gender_s`,
`tests/studio/world_map_look_test.gd::test_studio_s_entry_opens_its_species_habitat_at_once_cancel_comes_back`

## The mining game

The engine's mining game ([mining](mining.md)) as the reference draws it,
on 320 × 240; every number read from the reference's code. Its pictures
are the interface folder's `mining_game/*`, the items' in
`mining_game/items/`, the irons' in `mining_game/irons/`, all copied by
the import. No crossfade, as the reference: its own curtain opens it.

### SSC-134 The mining game's parts stand where the reference puts them, in its order

Bottom to top: the background (`background2` with the dynamite unlocked);
the tools' buttons, each half of its tool's sheet (`pickaxe`, `mace`,
`dynamite`, the second half lit for the tool in hand), at (273, 76) and
(273, 156) for two tools, (273, 52), (273, 116) and (273, 180) for three;
the flash; the items and irons; the 16 × 13 tiles, each 16 × 16 from
(0, 32); the cracks; the tool's spark, the iron's, the tool; the cursor;
the curtain over all.

- **Given** a game, **when** it opens, **then** each part there, in that
  order, the pickaxe lit, a cell of 2 layers the tiles' third cut; with
  the dynamite unlocked, the other background and three buttons.
- **Given** a wall of 6 layers, **when** the pickaxe hits (8, 6), **then**
  its tile shows the cut for 4, the cells beside it for 5, the others 6.
- **Given** the importer, **when** it writes the look, **then** the
  `mining_game` folder's every picture is copied, its items' and irons'
  folders too.

Tests: `tests/studio/mining_look_test.gd::test_the_parts_stand_where_the_reference_puts_them_in_its_order`,
`tests/studio/mining_look_test.gd::test_the_tiles_show_each_cell_s_layers_left_after_a_blow`,
`tests/studio/look_test.gd::test_the_importer_copies_the_fonts_and_skins_and_writes_the_look_and_the_dialogue_s_frames`

### SSC-135 The cracks count the wall's give spent, a row a point

The first, `crack_begin` (9 rows) at (206, 0), shows from the first point
spent, its last row at 9; the others, `cracks` (7 rows), at
(182 − 24 (k − 1), 2), crack k from point 10 + 6 (k − 1), a row a point,
its last row kept. At 61, the last stops at its fourth row.

- **Given** a game, **when** 0, 1, 9, 10, 16, 23 and 61 points are spent,
  **then** each crack hidden or on its row, as the reference's.

Tests: `tests/studio/mining_look_test.gd::test_the_cracks_count_the_give_spent_a_row_a_point`

### SSC-136 Items and irons lie under the tiles, turned as they lie

Each piece's picture, drawn unturned, turned its quarters clockwise, its
turned box's corner on its top left cell; a bare cell (the tiles' first
cut, empty) shows it. A piece dug out looks the same.

- **Given** an item of 2 × 3 cells turned 0 to 3 times, **when** the game
  opens, **then** each cell of its picture lands on one of its own.
- **Given** an iron at (12, 10), **then** its picture `irons/square` at
  (192, 192).

Tests: `tests/studio/mining_look_test.gd::test_items_and_irons_lie_under_the_tiles_turned_as_they_lie`

### SSC-137 A tool taken lights its button and flashes around it

The buttons change at once; `button_anim`'s row of the tool, at its
button's corner less (6, 8), shows its first column at 0.01 s, its second
at 0.05 s and again at 0.09 s, and goes at 0.13 s, as the reference's,
which meant its third column at 0.09 s. A tool taken during a flash starts
it again.

- **Given** a game, **when** the mace is taken, **then** its button lit,
  the flash at (267, 148) on those frames.
- **Given** a flash, **when** the next tool is taken two frames in,
  **then** the flash goes on for it, the first's end ignored.
- **Given** a game, **when** it opens, **then** no flash.
- **Given** time stepped by 2.5 ms, **when** each blow, spark and flash
  runs, **then** each step at its second, not at the frame after.

Tests: `tests/studio/mining_look_test.gd::test_a_tool_taken_lights_its_button_and_flashes_around_it`,
`tests/studio/mining_look_test.gd::test_each_step_comes_at_the_reference_s_second_not_at_the_frame`

### SSC-138 A blow swings the tool over the cell, or throws the dynamite

The tool's sheet (`<tool>_sprite`, two drawings) from the cell's corner
plus (14, −20), shown at once on the drawing it was left on. The pickaxe
and the mace: raised at 0.01 s, 8 left and down at 0.04 s, struck back at
0.17 s, 3 right at 0.24 s, back at 0.35 s, gone at 0.45 s. The dynamite:
at 0.01 s, 15 left and down thrown at 0.10 s, 3 further at 0.17 s, 6 back
at 0.28 s, 3 further at 0.39 s, gone at 0.49 s. The keys wait for it.

- **Given** the pickaxe on (8, 6), **when** it hits, **then** the tool at
  (142, 108) and on each frame as above; the next blow shows it struck
  until its first step.
- **Given** the dynamite, **when** it hits, **then** on each frame as
  above.

Tests: `tests/studio/mining_look_test.gd::test_a_pickaxe_swings_over_the_cell_its_spark_on_an_item`,
`tests/studio/mining_look_test.gd::test_the_dynamite_is_thrown_its_steps_its_time`,
`tests/studio/mining_look_test.gd::test_each_step_comes_at_the_reference_s_second_not_at_the_frame`

### SSC-139 A blow sparks on its cell: the item's, a blink on nothing, the iron's when bare

The spark from the cell's corner less (17, 17). On an item, the tool's
`<tool>_anim` cuts 1 to 4 at 0.01, 0.04, 0.10 and 0.12 s, gone at 0.16 s,
back at 0.19 s, gone at 0.22 s. On nothing, cut 0 at 0.01 s, gone at
0.04 s, back at 0.10 s, gone at 0.16 s, back at 0.19 s, gone at 0.22 s; on
a bare iron, `iron_hit` blinking so; on an iron under earth, the tool's
spark blinking so on the cut it was left on, as the reference's.

- **Given** a wall of 6 layers, **when** the pickaxe hits a cell over
  nothing, then an item, then an iron under earth, then the iron bare,
  **then** the spark's cuts on each frame as above, the iron's under earth
  its fourth.

Tests: `tests/studio/mining_look_test.gd::test_a_pickaxe_swings_over_the_cell_its_spark_on_an_item`,
`tests/studio/mining_look_test.gd::test_a_spark_blinks_on_nothing_an_iron_sparks_its_own_when_bare`,
`tests/studio/mining_look_test.gd::test_each_step_comes_at_the_reference_s_second_not_at_the_frame`

### SSC-140 A black curtain falls and rises as the game opens, and falls with the wall

`black_background` from 240 above slides down in half a second over what
was shown, the map standing still under it; the wall shows, and it slides
back up in half a second; the ping comes after. The wall's give spent, it
slides down in half a second and stays, its words over it.

- **Given** a game, **when** it opens, **then** the curtain at −240, −120
  after a quarter second, 0 after a half, the wall shown; −120, then gone,
  the ping a second later; one long wait, gone all the same.
- **Given** a game, **when** its give is spent, **then** the curtain at
  −240, −120, 0, "The wall has collapsed!" over it.

Tests: `tests/studio/mining_look_test.gd::test_a_curtain_falls_and_rises_as_the_game_opens`,
`tests/studio/mining_look_test.gd::test_the_curtain_falls_with_the_wall_in_half_a_second_and_stays`

### SSC-141 The cursor is the look's `keyboard_cursor`, else the engine's frame

A pixel up and left of the cell's corner, from the start (MIN-015). The
reference's pictures hold no `keyboard_cursor`: without it, the engine's
18 × 18 frame.

- **Given** no `keyboard_cursor`, **when** the cursor moves left and up,
  **then** the frame at (111, 111).
- **Given** a `keyboard_cursor`, **then** it at (127, 127).

Tests: `tests/studio/mining_look_test.gd::test_without_the_look_s_cursor_the_engine_s_frame_moves_with_the_arrows`,
`tests/studio/mining_look_test.gd::test_the_look_s_keyboard_cursor_stands_a_pixel_out_of_the_cell`

### SSC-202 The pointer finds each mining tool on its button's picture, the wall on its tiles

- **Given** the dynamite unlocked, **when** the game is at play, **then**
  the wall's pointer covers (0, 32) to (256, 240) and each tool's its
  button, 34 × 50 at (273, 52), (273, 116), (273, 180); a click on the
  third takes the dynamite, its button lit.

Tests: `tests/studio/mining_look_test.gd::test_the_pointer_finds_each_tool_s_button_on_its_picture_the_wall_on_the_tiles`

## The credits

### SSC-159 A line or a name is font 0 in colour 10 with its shadow; a title, font 20 outlined, in colour 11, 12 or 13

As the reference's credits: a title opened with `#` in colour 11, `##`
12, `###` 13, the chief's and the leaders' titles 11; outlined a pixel
in its colour's outline (row 0 of the windowskins' `_colors.png`, the
look's shadow colour past it), without shadow.

- **Given** the text "Ann" and "Bobby", **when** the credits open,
  **then** each in font 0, colour 10, with its shadow.
- **Given** `#`, `##` and `###` titles, **then** each in font 20, colour
  11, 12 and 13, outlined in row 0's, no shadow; a line under them not
  outlined.

Tests: `tests/studio/credits_look_test.gd::test_a_line_is_font_0_in_colour_10_shadowed_centred_by_its_ink_on_the_middle`,
`tests/studio/credits_look_test.gd::test_a_title_is_font_20_outlined_in_its_colour_unshadowed_11_12_13_by_its_hashes`

### SSC-160 A text is centred by its ink on the middle; a line's two columns end 10 left of it and start 10 right of it

The middle is 160; the first line's box stands at the screen's foot, each
next one a line below.

- **Given** "Ann" inked 17 wide, **when** the credits open, **then** it
  starts at 151; "Bobby", 29 wide, at 145, a line below.
- **Given** "Left || Right", **then** "Left" ends at 150 and "Right"
  starts at 170, on the same row.

Tests: `tests/studio/credits_look_test.gd::test_a_line_is_font_0_in_colour_10_shadowed_centred_by_its_ink_on_the_middle`,
`tests/studio/credits_look_test.gd::test_two_columns_end_10_left_of_the_middle_and_start_10_right_of_it`

### SSC-161 The chief's title a line above the middle and its name on it; the leaders' the spacing above and below

- **Given** the chief "Boss" and "Dee", two leaders and a spacing of 20,
  **when** the credits open, **then** "Boss" outlined in colour 11, its
  box at 104, "Dee" in colour 10 at 120; the first leader's at 84 and 100,
  the second's at 124 and 140, each centred.

Tests: `tests/studio/credits_look_test.gd::test_the_chief_s_and_leaders_titles_are_outlined_their_names_lines_about_the_middle`

### SSC-162 The splash turns about its middle rounded down, on the screen's middle

As the reference's picture, its origin half its size rounded down.

- **Given** a splash of 41 × 21, **when** it shows, **then** it turns
  about (20, 10), at (140, 110).

Tests: `tests/studio/credits_look_test.gd::test_the_splash_turns_about_its_middle_rounded_down_as_the_reference_s_origin`

### SSC-163 What the credits show and when stays the engine's

The splash, the names, the scroll and the keys as MNU-086 and the menus'
credits.

- **Given** the chief and two lines, **when** the text has scrolled half
  its time, **then** it stands as the engine's, above its start; the
  chief shows at the engine's time.

Tests: `tests/studio/credits_look_test.gd::test_the_text_scrolls_and_the_names_show_at_the_engine_s_times`

## The picture puzzle

### SSC-164 The background picture tiles the screen, the frame's picture stands at (112, 72) under the pieces

As the reference's ruins puzzle: `puzzle_ruines fond` repeated over the
320 × 240 screen, `puzzle_ruines fond2` at (112, 72), then the pieces,
then the cursor over all.

- **Given** the puzzle opened, **when** it is drawn, **then** the
  background tiles 320 × 240 from the corner, the frame's picture at
  (112, 72), the pieces over them, the cursor over the pieces.

Tests: `tests/studio/picture_puzzle_look_test.gd::test_the_background_tiles_the_screen_the_frame_s_picture_under_the_places`

### SSC-165 Each piece is its 24-pixel square of the picture, on its cell from (88, 48)

- **Given** the puzzle opened, **when** a piece is drawn, **then** it is
  its square of the picture, at (88 + 24 × column, 48 + 24 × row) of its
  cell.

Tests: `tests/studio/picture_puzzle_look_test.gd::test_each_piece_is_its_square_of_the_picture_on_its_cell`

### SSC-166 The cursor is `puzzle_ruines curseur` on its cell, see-through while it blinks off

- **Given** the cursor on the top left cell, **when** 20 frames pass,
  **then** it is see-through; 21 more, shown; a step moves it 24 pixels
  once its 7 frames are over.

Tests: `tests/studio/picture_puzzle_look_test.gd::test_the_cursor_shows_its_picture_on_its_cell_see_through_as_it_blinks_off`

### SSC-167 A piece held goes over the others with the cursor, the cursor `puzzle_ruines curseur_b`

- **Given** a piece taken, **when** the cursor steps down, **then** the
  piece is drawn over the others on the cursor's cell, the cursor
  `curseur_b`; laid, the cursor is `curseur` again.
- **Given** the game starting, **when** the screen is prepared, **then**
  its four pictures are read.

Tests: `tests/studio/picture_puzzle_look_test.gd::test_a_piece_held_goes_over_the_others_with_the_cursor_its_picture_the_holding_one`,
`tests/studio/picture_puzzle_look_test.gd::test_the_pictures_are_read_as_the_game_starts`

### SSC-207 The puzzle's pointer lies over its pictures

- **Given** Studio's puzzle, **when** the pointer moves over the cell
  (3, 2), **then** the cursor's picture is there.

Tests: `tests/studio/picture_puzzle_look_test.gd::test_the_pointer_over_the_pictures_puts_the_cursor_on_the_cell_under_it`

## The slot machine

### SSC-168 `casino/base` lies under the key buttons, the numbers and the reels; the quit button shows alone

As the reference's casino: `casino/base` at the top left, not drifting;
the key buttons' bar at the bottom, only its fourth button shown, the
quit word (`wg.slot_machine.quit`, Studio's 9000:115) beside the cancel
key's picture; the engine's own quit button not built.

- **Given** a slot machine open, **when** it is drawn, **then** the base,
  the keys, the coins, the bet and the reels stand in that order, the
  three first key buttons hidden.

Tests: `tests/studio/slot_machine_look_test.gd::test_the_base_lies_under_the_keys_the_numbers_and_the_reels`,
`tests/studio/slot_machine_look_test.gd::test_the_quit_button_shows_alone_with_its_word`

### SSC-169 The coins show on seven digits at (114, 188), the bet or the win on three at (174, 188)

Each digit is its picture `casino/n0` to `n9`, the units rightmost, each
as wide as `casino/n0`, zeros shown on the left; they follow the numbers
as they roll (GAM-016).

- **Given** 4250 coins, **when** the machine opens, **then** `0004250` and
  `001`; a bet of 2 paid, a frame later, `0004248` and `002`.

Tests: `tests/studio/slot_machine_look_test.gd::test_the_coins_show_on_seven_digits_the_bet_on_three`

### SSC-170 Each reel shows its three symbols from (104 + 40 × reel, 64), at 224 of 255

Each reel is its seven symbols, `casino/v1` to `v7`, 22 pixels apart,
then its first three again, seen through a 28 × 66 window that clips
them; the band moves up as the reel turns, so the reel goes round as the
reference's.

- **Given** a machine open, **when** its reels are drawn, **then** each
  reel's ten pictures follow its order, round; 3 frames after a bet, the
  first band stands 148 pixels up.

Tests: `tests/studio/slot_machine_look_test.gd::test_each_reel_shows_its_symbols_a_little_see_through_turning_round`

### SSC-171 The quit button clicked while a bet may be paid shows pressed, and released on it leaves

As the reference's: the click only counts while betting; pressed, the
button shows its sheet's pressed row; released on it, the machine is left
(GAM-017), elsewhere it only shows released.

- **Given** the reels turning, **when** the quit button is clicked,
  **then** nothing; betting, released off it, nothing; released on it,
  the machine closes.

Tests: `tests/studio/slot_machine_look_test.gd::test_the_quit_button_clicked_shows_pressed_released_on_it_leaves_while_betting`

### SSC-172 The look's import copies the casino's pictures

The import copies `graphics/interface/casino/base`, `n0` to `n9` and `v1`
to `v7` to the look's interface folder, under `casino/`.

- **Given** the machine's pictures, **when** the import's table is read,
  **then** each casino picture comes from its own file.

Tests: `tests/studio/slot_machine_look_test.gd::test_its_casino_pictures_are_imported_with_the_look`

## Voltorb Flip

### SSC-173 `voltorbflip/empty_board` lies under it all; `transparent_black` over it all while asking to play

As the reference's: the board's picture at the top left, everything else
over it; the black veil last, shown while the game asks to play, from the
moment it asks (GAM-028).

- **Given** a round quit, **when** the game asks to play again, **then**
  the veil shows as the question is written.

Tests: `tests/studio/voltorb_flip_look_test.gd::test_the_board_lies_under_it_all_the_veil_over_it_all_while_asking_to_play`

### SSC-174 The title, the coins, the round's coins and the level are written in bold, font 20 at 22

The title upper case, centred in (0, 0, 320, 35), Studio's color 10; the
coins on seven figures at the end of (227, 172, 81, 24), the round's on
five at the end of (248, 203, 60, 24), the level's label
(`wg.voltorb.level_label`) at the start of (203, 203, 24, 24), color 7;
each in font 20's file at size 22, made bold as the reference's.

- **Given** 100 coins at level 1, **when** a round is dealt, **then**
  `VOLTORB FLIP`, `0000100`, `00000` and `L1`.

Tests: `tests/studio/voltorb_flip_look_test.gd::test_the_title_coins_round_s_coins_and_level_are_written_in_bold_font_20_at_22`

### SSC-175 Each column and row shows its points and its Voltorbs in `voltorbflip/numbers`

Column `i`'s counter at (18 + 32 i, 204), row `i`'s at (178, 44 + 32 i): the
points' tens, their units 7 right, the Voltorbs 7 right and 13 below, each
a figure of the sheet's ten.

- **Given** a column worth 7 with one Voltorb, **when** it is drawn,
  **then** `0`, `7`, then `1` below.

Tests: `tests/studio/voltorb_flip_look_test.gd::test_each_line_shows_its_points_and_voltorbs_in_the_numbers`

### SSC-176 A card narrows its back in 8 frames, then widens its face in 8, turning about (14, 14)

Each card of `voltorbflip/tiles` (its back, a Voltorb, 1, 2, 3) at
(9 + 32 x, 45 + 32 y), as wide as its turn stands (GAM-022): narrowing
an eighth a frame, then its other side from nothing.

- **Given** a card confirmed, **when** 4 frames pass, **then** its back
  is half as wide; 9 frames in, its face shows, as wide as nothing; 16, whole.

Tests: `tests/studio/voltorb_flip_look_test.gd::test_a_card_narrows_its_back_in_8_frames_then_widens_its_face`

### SSC-177 The memo's marks show on the cards, its rows lit as chosen, the cursor in memo mode

Each card's four marks of `voltorbflip/markers` 3 pixels up and left of
it; the memo's rows (`voltorbflip/memo_tiles`) from (202, 46), 23 apart,
the one chosen lit; its last row (`voltorbflip/memo_button`) lit while no
mark is chosen; the cursor's second frame while one is.

- **Given** the third mark chosen, **when** a card is marked, **then** its
  third mark shows, the third row lit, the last one not.

Tests: `tests/studio/voltorb_flip_look_test.gd::test_the_memo_s_marks_show_on_the_cards_its_rows_and_the_cursor_as_chosen`

### SSC-178 The cursor glides to its cell in 8 frames, its first frame still

From (6 + 32 x, 42 + 32 y) on the board, (199, 44 + 23 y) on the memo,
(166, 202) on the quit button, an eighth of the way a frame, whole pixels.

- **Given** the cursor moved right, **when** 2 frames pass, **then** it
  stands 4 pixels on; 9, on its new cell.

Tests: `tests/studio/voltorb_flip_look_test.gd::test_the_cursor_glides_to_its_cell_in_8_frames_the_first_one_still`

### SSC-179 A card's points and a Voltorb's blast play over it, from the look's `voltorbflip_number` and `voltorbflip_explode`

The points' 4 frames, the blast's 8, each cut in whole pixels; drawn from
the card's corner, up and left by a quarter of a frame and (1, 2) for the
points, (4, 5) for the blast; under the veil only.

- **Given** a card worth 2 turned, **when** its points play, **then** the
  first 46 × 47 frame, then the second from its 7th frame.

Tests: `tests/studio/voltorb_flip_look_test.gd::test_a_card_s_points_and_a_voltorb_s_blast_play_over_it_frame_by_frame`,
`tests/studio/voltorb_flip_look_test.gd::test_it_draws_nothing_in_godot_s_theme`

### SSC-180 The look's import copies Voltorb Flip's pictures

`graphics/interface/voltorbflip/` (the board, tiles, markers, memo tiles
and button, numbers) and `transparent_black` under their names,
`graphics/animations/voltorbflip_number` and `voltorbflip_explode` beside
them.

- **Given** the game's pictures, **when** the import's table is read,
  **then** each comes from its own file.

Tests: `tests/studio/voltorb_flip_look_test.gd::test_its_pictures_are_imported_with_the_look`

### SSC-203 The pointer finds Voltorb Flip's cards, memo rows, off button and quit where the reference draws them

As the reference's click: each card's picture, each memo row's, the off
button's, and the quit button as big as the cursor at its place.

- **Given** a round at play, **when** the pointer's places are read,
  **then** card (0, 0) at (9, 45), 22 × 22; card (4, 3) at (137, 141);
  memo row 1 at (202, 69), 22 × 22; the off button at (201, 138),
  24 × 24; quit at (166, 202), 28 × 28; **when** the pointer moves onto
  memo row 1, **then** the cursor stands at (199, 67).

Tests: `tests/studio/voltorb_flip_look_test.gd::test_the_pointer_finds_the_cards_memo_rows_off_and_quit_where_the_reference_draws_them`

## The battle

### SSC-090 The battle's message box is Studio's window across the bottom, its text 16 in and 10 down, gone between messages

The `message_box` windowskin cut by the reference's builder for it
(`16, 10, 288, 30, 16, 10`), from (0, 188) to (320, 240), over the
player's bar; its text at (16, 198), 288 wide, two lines of 16, in
colour 10. The box shows only while a message is written: none as the
battle opens, none between two messages once it faded out (SSC-109),
none while the player chooses (the buttons alone); without the skin, the
text alone.

- **Given** a wild battle on Studio's screen, **when** "A wild Flamon
  appeared!" is written, **then** the window at (0, 188), 320 × 52,
  behind the text at x 16, in colour 10.
- **Given** the same battle, **when** it plays between its messages,
  **then** never a box, a bar seen.

Tests: `tests/studio/battle_look_test.gd::test_the_message_window_is_studio_s_across_the_bottom_its_text_16_in_10_down`,
`tests/studio/battle_look_test.gd::test_the_message_s_shadow_follows_its_letters`,
`tests/studio/battle_look_test.gd::test_nothing_is_said_while_the_player_chooses_the_box_gone_between_messages`,
`tests/studio/battle_look_test.gd::test_without_studio_s_message_box_skin_the_window_is_empty`

Why: the reference's battle window fades out after each message; its
player's bar lies under it, seen only between them.

### SSC-091 The battle's bars stand where the reference's do, in Studio's pictures

A single battle's: the player's at (2, 198), the foe's at (184, 9); a
double's side by side (BTL-091). Each its background
(`battle/battlebar_actor`, `_ally` for a partner's Pokémon, `_enemy` for
a foe's), "HP" (`battle/battlebar_<language>`) and its gauge at
(18, 12) and (33, 13) (a foe's at 8 and 23), the name in font 20 at
(8, -4), the gender's cell at (81, -3), the level in the font's figures
at (91, -6), the status's row at (8, 19); the player's its HP in figures
at (66, 17) and its experience gauge at (36, 30); a foe's the ball of a
species caught at (118, 10); a shiny one's star at (119, -4), the
player's at (6, 10).

- **Given** Plainmon level 30 against a wild Flamon, **when** the player
  chooses, **then** each bar in its place, "Plainmon", "30" and the HP in
  the font's figures; the foe's no HP nor experience.
- **Given** a double, **then** the bars at (2, 195), (48, 9), (138, 192)
  and (184, 12).
- **Given** Flamon caught before, **then** its ball; a partner's Pokémon,
  the ally's background; burnt, the burn's row; shiny, the star.
- **Given** species named by keys ("Simplemon" and "Flamèche" in French),
  **when** the player chooses in French, **then** the bars say
  "Simplemon" and "Flamèche"; the player's called "Plainmon", "Plainmon".

Tests: `tests/studio/battle_look_test.gd::test_the_bars_stand_where_the_reference_puts_them_in_studio_s_pictures`,
`tests/studio/battle_look_test.gd::test_the_bars_name_a_species_in_the_language_read_a_nickname_as_typed`,
`tests/studio/battle_look_test.gd::test_a_double_s_bars_stand_where_the_reference_puts_them_side_by_side`,
`tests/studio/battle_look_test.gd::test_a_partner_s_bar_is_the_ally_s_a_caught_foe_shows_its_ball_a_shiny_its_star`

### SSC-092 The HP gauge takes a row of `bars_hp` for each sixth of the HP; the experience gauge fills all its 88 pixels

The HP gauge, 92 wide, a row of 4 for each sixth of the HP left (the
full gauge in the last), cut to `ceil(92 × share)`, a pixel at least
while alive; the experience gauge, the second row of `battle/bars_exp`,
cut to `ceil(88 × share)` of the level. A gauge of no width draws
nothing, as the reference's.

- **Given** the player's bar, **when** it shows half the HP, **then**
  the fourth row, the HP in figures; none left (a Pokémon fainting),
  nothing drawn, not a full red gauge.
- **Given** half the level's experience, **when** shown, **then** 44
  pixels; none of the level yet, nothing drawn.

Tests: `tests/studio/battle_look_test.gd::test_the_hp_gauge_takes_a_row_a_sixth_and_the_experience_one_fills_its_88_pixels`

Why: Better than the reference: it fills the 58 pixels of a triple
battle's gauge in its 88, the experience gauge never full.

### SSC-093 The player chooses on Studio's four buttons, nothing said; the arrow goes to the chosen one and sways

FIGHT, BAG, POKÉMON and RUN, the cells of `battle/actions_<language>`, at
(172, 172), (246, 182), (162, 201) and (236, 211), all but the chosen
one at 179 of 255; they slide in from the right edge in 0.1 s, the arrow
with them, a whole pixel at a time (the pixel cut down). The arrow
(`battle/arrow`) 10 to the left of the chosen one and 6 down, going to a
new one in 0.1 s, then 5 pixels to the left in 0.5 s and back, again and
again; the chosen button is lit as the arrow arrives. "What will
{pokemon} do?" is not said.

- **Given** a wild battle, **when** the player chooses, **then** the
  buttons at x 320, 280 0.0123 s later, 160 at 0.05 s, then in place,
  the window gone; the arrow at (162, 178), at 159 0.3 s later; right,
  at (198, 183) 0.05 s later, then (236, 188), BAG lit.
- **Given** French, **when** the player chooses, **then** `actions_fr`.
- **Given** a Safari battle (BTL-327), **when** the player chooses,
  **then** the cells of `battle/actions_safari_<language>`, the X button
  saying the Safari Ball's name; the box goes between its messages once the
  wild Pokémon is there; the party's balls show, though it stays out.

Tests: `tests/studio/battle_look_test.gd::test_the_four_buttons_slide_in_the_arrow_goes_to_the_chosen_and_sways`,
`tests/studio/battle_look_test.gd::test_the_buttons_are_in_the_game_s_language`,
`tests/studio/battle_look_test.gd::test_nothing_is_said_while_the_player_chooses_the_box_gone_between_messages`,
`tests/studio/safari_look_test.gd::test_the_buttons_are_the_safari_s_in_the_game_s_language`,
`tests/studio/safari_look_test.gd::test_any_other_battle_keeps_its_own`,
`tests/studio/safari_look_test.gd::test_the_x_button_says_the_ball_s_name`,
`tests/studio/safari_look_test.gd::test_the_box_goes_between_its_messages_once_the_wild_pokemon_is_there`,
`tests/studio/safari_look_test.gd::test_the_party_s_balls_show_as_it_chooses_and_go_once_it_has`,
`tests/studio/safari_look_test.gd::test_the_bait_is_thrown_and_the_pokemon_answers`

### SSC-192 The mouse reaches the battle's buttons, moves and targets through their pictures

- **Given** a double, **when** the mouse moves onto RUN, **then** the
  cursor there; pressed on FIGHT, then on the first move, then onto the
  second target and pressed on the first, **then** the partner chooses.

Tests: `tests/studio/battle_look_test.gd::test_the_mouse_reaches_the_buttons_the_moves_and_the_targets_through_their_pictures`

### SSC-094 The battle's look is built as the game starts; the import copies its pictures

Its fonts, its pictures, the `message_box` skin and the colours' palette
are read as the game starts; the battle's first opening reads none. The
import copies the pictures under `interface/battle/` it draws.

- **Given** the look prepared, **when** a battle opens, **then** nothing
  more read.
- **Given** a Studio project, **when** the look is imported, **then** its
  battle pictures copied, a triple's `_3v3` ones too.

Tests: `tests/studio/battle_look_test.gd::test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing`,
`tests/studio/battle_look_import_test.gd::test_the_importer_copies_the_battle_screen_s_pictures`

### SSC-095 The moves stand on their types' rows from the bottom up, the chosen one 10 to the left with its PP

A button for each move, a row of `battle/types` (27 high, the type's
row), from (198, 211) up by 29, the last move lowest; its name at
(28, 6) in colour 10; the chosen one 10 to the left and lit, the others
at 204 of 255. The chosen move's PP in `battle/pp_box` at (122, 214), its
row by the PP left (none, half or less, more), "PP / max" centred on
x 146 in colour 10. The moves slide in from the right edge in 0.1 s, as
the buttons; the arrow 20 to the left of the chosen button's place and
6 down goes up and down in 0.1 s, round at either end, the button lit
as it arrives.

- **Given** Plainmon knowing Tackle, Ember and Water Gun, Ember without
  PP, **when** the player picks FIGHT, **then** the moves at x 320, 160
  0.05 s later, then in place: Tackle at (188, 153) on the Normal row,
  Ember and Water Gun at (198, 182) and (198, 211) at 204; the full PP's
  row; the arrow at (178, 159).
- **Given** the same, **when** down, **then** the empty row and
  "0 / 10" at once, the arrow at (178, 188) 0.1 s later, Ember lit; up
  twice: Water Gun, its half row.
- **Given** four moves, **then** the buttons at y 124, 153, 182, 211; a
  move the game does not know, the first row and its id.
- **Given** a single move, **when** up or down, **then** nothing moves.

Tests: `tests/studio/battle_look_test.gd::test_the_moves_slide_in_on_their_types_rows_from_the_bottom_the_chosen_lit_aside`,
`tests/studio/battle_look_test.gd::test_four_moves_fill_the_buttons_a_half_used_one_s_pp_on_the_middle_row`,
`tests/studio/battle_look_test.gd::test_a_single_move_stays_put_up_or_down`

### SSC-096 A double's targets are bars over the battle's background, each with its Pokémon and the move's efficiency

Over `battle/background`, the foes' bars at (29, 65) and (170, 65), the
player's side's at (19, 123) and (160, 123): `battle/target_bar_enemy`
for a foe, `_ally` for a partner trainer's Pokémon, `_player` for the
player's. In each, the icon at (1, 1), at 128 of 255 if the move cannot
reach it; the name at (41, 16) in colour 10, the gender's cell 5 after
it; for a Pokémon the move can reach, "Super effective" (twice or more),
"No effect", "Not very effective" (less than once) or "Effective",
centred at (18, 35) on 102. A fainted Pokémon's bar stands alone; an
empty place shows nothing. The arrow 10 to the left of the chosen bar
and 12 down goes to another in 0.2 s.

- **Given** Plainmon's Water Gun against Flamon and Mudmon beside
  Aquamon, **when** the player picks it, **then** "Super effective",
  "Effective" and, on Aquamon, "Not very effective"; Plainmon's icon
  dimmed, no line; the arrow at (19, 77), right: (160, 77) 0.2 s later.
- **Given** Thunder Shock, **then** "Effective", "No effect" and "Super
  effective".
- **Given** a fainted foe, **then** its bar alone; gone, nothing.

Tests: `tests/studio/battle_look_test.gd::test_the_targets_bars_over_the_background_each_saying_the_move_s_efficiency`,
`tests/studio/battle_look_test.gd::test_a_fainted_pokemon_s_bar_stands_alone_an_empty_place_shows_nothing`,
`tests/studio/battle_look_test.gd::test_a_partner_trainer_s_pokemon_has_the_ally_s_target_bar`

### SSC-097 The Y and X buttons say their keys; X's description lies over the bars as the reference writes it

On the menu, `battle/button_y` at (2, 188), "Information"; on the moves,
`battle/button_x` at (12, 214), "Description": each with its key's cell
of `pokedex/key_short` at (3, 3) (Y's, X's) and its word at (23, 4) in
colour 10, sliding in with its panel. The description (BTL-094) is drawn
over everything, the bars too: `battle/background`, then
`battle/description_box` at (0, 61); the move's name at (14, 74); "Power"
at (133, 74), its value ending at x 210; "Accuracy" at (229, 74), its
value ending at x 306; the description at (14, 95), wrapped on 284;
"Category" at (117, 149) and the category's row of `skill_categories` at
(175, 150). The words in colour 10, the rest in colour 0.

- **Given** the menu, **then** the Y button at (2, 188) with Y's key and
  "Information"; on the moves, the X button at (12, 214) with X's key and
  "Description".
- **Given** Ember, a special move, **when** X is pressed, **then** the
  panel over the player's bar, half seen 0.05 s later; its words where
  the reference writes them, its description on more than one line, the
  special row of `skill_categories`; X takes it away.
- **Given** a status move of no power nor accuracy, **then** "---" for
  each, the status row.
- **Given** a battle beginning, **then** the description unseen.

Tests: `tests/studio/battle_look_test.gd::test_the_y_button_on_the_menu_and_the_x_button_on_the_moves_say_their_keys`,
`tests/studio/battle_look_test.gd::test_the_description_over_the_bars_the_move_s_words_where_the_reference_writes_them`,
`tests/studio/battle_look_test.gd::test_a_move_of_no_power_nor_accuracy_shows_none_on_studio_s_description`,
`tests/studio/battle_look_test.gd::test_the_description_is_unseen_as_the_battle_begins`

### SSC-098 An ability's or an item's banner is the reference's: its background, the name alone, its Pokémon's icon

Each place's banners, the ability's and the item's (ABL-007), are the
reference's bar, 141 × 36: its background `battle/ability_bar_actor`
(`_ally` for a partner trainer's Pokémon, `_enemy` for a foe's), the
ability's or the item's name alone in colour 10 at (14, 10) (a foe's at
(41, 10)), and its Pokémon's icon, its first drawing, at (107, 1) (a
foe's at (2, 1)). In a single battle
the player's stands at (2, 59) and the foe's at (177, 145); in a double,
at the engine's places (BTL-091). It slides a whole pixel at a time, the
pixel cut down, as the reference's discreet move.

- **Given** the player's Plainmon with Intimidate, **when** its banner
  shows, **then** the actor's background at (2, 59) from x -141, at
  x -69 0.05 s later; "Intimidate" in colour 10; the icon's first
  drawing at (107, 1).
- **Given** the foe's Potion, **then** its item banner, the enemy's
  background from x
  320, at 248 0.05 s later, at (177, 145); its text at (41, 10), its icon
  at (2, 1).
- **Given** a double, a partner's Pokémon second on the player's side,
  **when** each place's banner shows, **then** each at its place, the
  partner's on the ally's background.

Tests: `tests/studio/battle_look_test.gd::test_an_ability_s_banner_is_the_reference_s_its_name_alone_by_its_pokemon_s_icon`,
`tests/studio/battle_look_test.gd::test_a_foe_s_banner_comes_from_the_right_its_icon_first`,
`tests/studio/battle_look_test.gd::test_in_a_double_each_place_s_banner_a_partner_s_the_ally_s`

### SSC-099 The party balls are the reference's: the player's with the battle's first words and at each choice, a trainer's with them

Each side's window, `battle/ball_win_actor` at (0, 173) and
`battle/ball_win_enemy` at (227, 48), carries six balls 14 apart from
(3, -3) (a foe's from (7, -3)): `battle/ball_normal`, `_sick` with a
status, `_dead` fainted, `_null` none (TRN-019's states). The player's
come in as the battle begins, in a wild battle too, and again as the
player chooses, their balls as they are then; they go once the player
has chosen. A trainer's come and go with them; a wild foe's are never
seen. Each slides in 0.2 s from its side's edge, a whole pixel at a
time.

- **Given** a wild battle, a fine Plainmon, a poisoned one and a fainted
  one, **when** it opens, **then** the player's window from x -93, at
  -46 0.1 s later, at (0, 173) 0.2 s later, under the box; its balls
  normal, sick, dead, then three null; the foe's unseen. Chosen, back to
  -93 in 0.2 s; choosing again, in again, a newly burned one's ball sick.
- **Given** a trainer's battle, **then** its window from x 320, at
  (227, 48) 0.2 s later; out with the player's.

Tests: `tests/studio/battle_balls_look_test.gd::test_the_player_s_come_with_the_first_words_in_a_wild_battle_too_and_go_once_chosen`,
`tests/studio/battle_balls_look_test.gd::test_a_trainer_s_come_from_the_right_with_the_player_s`

Why: As the reference's, where the team's info shows with the battle's
first words and at each choice, and goes with the moves.

### SSC-100 The ball is the reference's: its item's sheet, each step of a throw on its cells

The ball thrown (BTL-096) is a cell of its item's sheet,
`graphics/ball/<spriteFilename>` (one column of 32, 64 × 64 each),
copied into the game by the import (STU-068), read the first time it
shows: on its way, cells 0 to 3;
opening, 4 and 5; closing, 6 to 14, then 3, closed; each shake 17, 16,
15, 16, 17, 18, 19, 18, then 17; breaking, 20 to 26; caught, 27 to 31,
then 17. It neither rocks, sparkles nor dims. A Pokémon sent out
(BTL-098) comes out of its own ball's sheet: thrown on cells 0 to 3,
opening on 4 and 5. A ball without its sheet (a missing file is
reported) shows nothing.

- **Given** a Poké Ball (`ball_1`) that catches after three shakes,
  **when** thrown, **then** cell 0 at once, 1 at 0.1 s, 4 as it opens, 6 as it closes, 3
  closed, 17 as it shakes, 16 then 15, 17 after; 27 as it holds the
  Pokémon, 29 0.2 s later, 17 at the end, 8 above the foe's feet.
- **Given** a ball broken free, **then** 20 as it breaks to 26.
- **Given** a ball blocked, **then** 3, closed, on its way back.
- **Given** a Pokémon in a Great Ball sent out, **then** the Great
  Ball's sheet, cell 0 from the hand, 4 as it opens.
- **Given** a Studio ball, **then** its `ball_sheet` is its
  `spriteFilename` in `graphics/ball/`; none without one, nor for a
  missing file, reported.

Tests: `tests/studio/battle_ball_look_test.gd::test_the_ball_thrown_is_its_item_s_sheet_each_step_on_the_reference_s_cells`,
`tests/studio/battle_ball_look_test.gd::test_a_ball_broken_free_breaks_on_its_cells`,
`tests/studio/battle_ball_look_test.gd::test_a_ball_blocked_goes_back_closed`,
`tests/studio/battle_ball_look_test.gd::test_a_pokemon_comes_out_of_its_own_ball_thrown_then_opening`,
`tests/studio/battle_ball_look_test.gd::test_a_ball_without_its_sheet_shows_nothing`,
`tests/studio/items_test.gd::test_a_ball_names_its_sheet_in_battle_a_missing_one_reported`

Why: As the reference's sprite of a ball thrown, and of a Pokémon's
going out.

### SSC-101 The transition into a battle is the reference's, chosen by variable 31

Drawn over the map; its id is Studio's variable 31 (BTL-097), each kind
its own ids; an id it does not know plays its kind's default, as the
reference's. A wild battle's default, id 0, is the first games':
six flashes in 1.5 s, white then black, each at most 180 of 255; then
the picture sheet `transitions/rby_wild` (10 × 3 cells) the screen's
width, in its middle, its cells in reading order in 0.5 s, each the
nearest to the time passed (cell round(t × 29) t of the way); then black
0.25 s. Ids 1, 2, 5 and 6 are the same with their own sheet and time:
`gold_wild` 1 s, `crystal_wild` 0.5 s, `heartgold_soulsilver_wild` and
`heartgold_soulsilver_cave_wild` 1.5 s. Ids 3 and 4, the third and
fourth games', flash the same, then the map under it is cut in lines,
one by one for 3, in bands of six for 4, the even ones going left and
the odd ones right, the screen's width in 0.7 s, over
`transitions/black_screen` (none: plain black); then black 0.25 s. Ids
10 and 9, their caves', flash the same, then `transitions/ruby_saphir_wild`
or `diamant_perle_wild` the screen's width, in its middle, each of its
pixels going black once its red is under the time passed, 0 to 1 in
1 s, the fourth games' map zooming meanwhile from once to three times
about the screen's middle; then black 0.25 s. Ids 7, 12 and 11, the
sea's, flash the same, then for 1.5 s the map under it waves, its time 0
to 5: the fourth games' and Diamond's lines sway, the fifth
generation's ripple from the middle. Over the fourth games' (7),
`transitions/heartgold_soulsilver_sea_wild_01`, bubbles, rise from under
the screen to as far over it, swaying 10 aside, eased to the left in
0.3 s then a sine's turn 20 wide each 0.6 s; from 0.5 s, `_02`, a wave,
and `black_screen` under it rise as far in 1 s. Over Diamond's (12),
`transitions/diamant_perle_sea_wild` goes black as the caves' pictures,
its time 0 to 2 in 1 s from 0.5 s. Then black 0.25 s. Id 8, the fifth
generation's, flashes the same, then the map under it is pinched toward
the screen's middle in 0.6 s, its radius 0 to 0.5, its strength 1 to
0.5 and its fall 0.5 to 1, then zoomed from once to three times about
the middle in 0.4 s; then black 0.25 s. A trainer's default, id 2, is
the first games': each pixel of `transitions/rby_trainer` (40 × 30) a
cell, the picture the screen's width, in its middle; a cell goes black
once its red, plus its green a 256th as much, is under the time passed,
0 to 1 in 2.75 s; then black 0.25 s. Its id 0 is the sixth
generation's: in 1.2 s, the screen goes black in 10 × 8 tiles, a column
at a time from the right, each through `transitions/black_out05` to
`00`. Ids 5, 6 and 7, the third games' and the Battle Frontier's,
vertical and horizontal, flash as the wild ones, then
`transitions/ruby_saphir_trainer`, `battle_frontier_vertical` or
`battle_frontier_horizontal` goes black as the third games' cave's
picture, the map not zooming; then black 0.25 s. Ids 1 and 4, the
fourth games', flash twice in 0.7 s, white then black; then the first
cell of `transitions/diamant_perle_trainer_01` or
`heartgold_soulsilver_trainer_01` (3 × 4 cells), in the screen's middle,
grows from a fifth to the screen's width in 0.4 s, then turns from 90°
to −360° (counterclockwise) in 0.4 s; then its cells play in order in
0.2 s, each the nearest to the time passed, then those of `_02` as long;
then black 0.25 s. Id 8, Red's, flashes as the wild ones over
`transitions/pokeball_gold`, three quarters as big, in the screen's
middle, then over it Crystal's sheet plays as the wild ones' in 1 s;
then black 0.25 s. Id 9, the fifth generation's, does not flash: the
map under it zooms from once to 1.1 times about the middle in 0.1 s,
then is pinched as the fifth generation's wild one, its radius 0 to 0.5
in 1.4 s, its strength 1 and its fall 0.5; then black 0.25 s. Id 3,
Diamond's gym leaders', shows its first trainer's `vs_bar` at y 64,
sliding in from the right in 0.25 s, then running 256 left each 0.25 s;
from 0.75 s, `transitions/vs_white` about (64, 94), beating from twice
its size to once three times in 0.15 s each; then the trainer's
`mugshot` at y 64, darkened by 0.8, from x 320 to 200 in 0.4 s, back to
220 in 0.15 s; at 1.75 s, the map darkened by half, the mugshot lit, a
white flash gone in 20 frames, and the trainer's name in color 10, its
right edge from 0 to 200 in 0.35 s, in whole pixels; from 3.5 s the
screen goes white in 0.5 s; black at 4.25 s. A trainer without a
`vs_bar` or a `mugshot` shows neither, the rest plays. Id 10, the
fourth games' gym leaders', is the same, but its bar runs 256 left each
0.15 s, its VS is `transitions/vs_red_crossed` about (64, 99), beating
from once its size to half and staying half, then shaking down and
right from −1, a sine's turn 2 wide each 0.05 s, and the
name stands on line 105. Id 11, Team Rocket's, runs
`transitions/hgss_strobes`, the screen's width, from x 0 to −320 in
0.5 s as it flashes twice, white then black; then the map's halves open
up and down in 0.1 s on `transitions/hgss_bg_1`, the screen's width, in
its middle; from 1 s, `hgss_bg_2` comes over it in 0.15 s, and the first
trainer's `mugshot`, 1.4 times as big, at y 115, and its name in color
10 on line 198, its right edge 105 right of the mugshot's left, come from
the right to the middle in 0.15 s, the name in whole pixels; a white
flash gone in 20 frames as they stop; 1 s later both leave left as fast;
from 2.45 s the screen goes white in 0.25 s; black at 2.8 s. It stays
black; the
battle screen opens over it. Its pictures are
read as the game starts; the import copies them from `graphics/transitions/`.

- **Given** a wild battle, its id 0 to 12 or 99, **then** the
  first games' 2.25 s, the second games' 2.75 s, Crystal's 2.25 s, the
  third and fourth games' 2.45 s, the fourth games' and their cave's
  3.25 s, the fourth and third games' caves' 2.75 s, the
  sea's 3.25 s, the fifth generation's 2.75 s, the first games'; a trainer's,
  0, the sixth generation's 1.2 s; 1 and 4, the fourth games' 2.15 s;
  3 and 10, the gym leaders' 4.25 s; 8, Red's 2.75 s; 9, the fifth
  generation's 1.75 s; 11, Team Rocket's 3.05 s;
  2 or 99, the first games' 3 s; 5, 6
  and 7, the third games' and the Battle Frontier's 2.75 s.
- **Given** id 2, its picture of 4 × 2 cells, **then** cells 80 wide
  from y 40, none black; at 0.503 of 2.75 s, the cells of times 0,
  0.502 and 0.251 black, that of 0.506 not; black at 2.75 s.
- **Given** ids 3 and 4, **then** the map's 240 lines by one or by six
  over the black picture, under the veil, over the screen; unseen 1.4 s
  in; half way out 0.35 s after the flashes, gone and black 0.7 s after.
- **Given** a trainer's id 1, its cells 320 × 240, **then** its first
  cell at (0, 0), turning about its middle, under the veil; white 0.175 s
  in, black 0.525 s in, unseen; 0.2 s after the flashes, a 0.6th as big,
  unturned; 0.6 s after, its whole size, turned 135° clockwise; 0.85 s
  after, turned 360°, cell 3; 0.95 s after, cell 8; 1.15 s after, cell 8 of `_02`; 1.2 s
  after, cell 11 of `_02`, then black. **Given** id 4, its cells 160 × 120,
  **then** at (80, 60), twice as big 0.4 s after the flashes; its `_02`
  missing, its `_01`'s cells kept.
- **Given** a wild battle's id 0, **then** 0.01, 0.02, 0.5, 0.97 and
  0.99 of the way through its cells, cells 0, 1, 15, 28 and 29.
- **Given** a trainer's id 8, **then** the ball at (40, 0) 240 × 240
  under the sheet, seen while it flashes white 0.125 s in, the sheet not;
  0.5 s after the flashes cell 15 of Crystal's sheet, 1 s after its
  last, then black.
- **Given** Roark's id 3, his bar 576 × 64 and his mugshot, **then** under
  the veil the half black, his bar, the VS at (24, 64), his mugshot and
  name; 0.125 s in, the bar at x 160, the VS unseen, the mugshot at 320
  darkened, the name off the screen; 0.375 s in, the bar at −128; 0.825
  s in, the VS 1.5 times its size; 1.4 s in, once, the mugshot at 260;
  1.675 s in, at 210; 1.85 s in, the map darkened, the mugshot lit at
  220, the flash 0.7, the name's right edge at 57; 2.5 s in, at 200, no
  flash; 3.75 s in, half white; black 4.25 s in. **Given** a trainer
  without them, **then** no bar, no mugshot.
- **Given** Morty's id 10, **then** the red crossed VS at (24, 69), his
  name on line 105; 0.325 s in, the bar at −128; 0.825 s in, at −213.33,
  the VS 0.75 its size; 1.2125 s in, half, at (25, 70); 1.2375 s in, at
  (21, 66); black 4.25 s in.
- **Given** Proton's id 11, his mugshot 100 × 80, **then** under the
  veil the halves, the backgrounds behind them, the strobes, his
  mugshot 140 × 112 and his name; 0.125 s in, the strobes at x −80, the
  map whole, white flashing; 0.375 s in, black flashing; 0.55 s in, the
  halves 60 off, the first background in the 120 between them; 0.7 s
  in, wide open; 0.95 s in, the second background unseen, the mugshot
  and the name off the screen; 1.075 s in, the second half seen, the
  mugshot at 205, the name's right edge at 257; 1.25 s in, at 90 and
  195, the flash 0.7; 2 s in, still there, no flash; 2.225 s in, at −25
  and 27; 2.4 s in, gone; 2.575 s in, half white; white 2.7 and 2.75
  s in; black 2.8 s in.
- **Given** a trainer's id 9, **then** no flash: 0.05 s in the map 1.05
  times as big, unpinched; 0.8 s in, 1.1 times, its radius 0.25; 1.5 s
  in, its radius 0.5, then black.
- **Given** a trainer's ids 5, 6 and 7, **then** their pictures at
  (0, 0) 320 × 240, (0, −120) 320 × 480 and (0, 24) 320 × 192, under
  the veil, no map zooming; white flashing 0.125 s in, unseen; their
  picture's time 0.5 0.5 s after the flashes, 1 and black 1 s after.
- **Given** ids 10 and 9, **then** their pictures at (0, 0) 320 × 240
  and (0, −40) 320 × 320, under the veil, only 9's map zooming, under
  its picture; unseen 1.4 s in; half way and the map twice as big 0.5 s
  after the flashes, three times and black 1 s after.
- **Given** id 7, **then** the map swaying under the bubbles, the wave
  and black, under the veil; unseen 1.4 s in; 0.3 s after the flashes
  the bubbles at (−10, 144), 320 × 240, no wave, still at 240; 0.75 s after, the map's time 2.5,
  the bubbles at y 0, the wave at 120, black at 440; 1.5 s after, at
  −240, −240 and 80, then black. The bubbles at 0, −10, 10, −30, 10 and
  −30 0, 0.3, 0.45, 0.75, 1.05 and 1.35 s in.
- **Given** id 12, **then** the map swaying, the picture at (0, −40)
  320 × 320, its time 0 0.3 s and 0.5 s after the flashes, 1 1 s after, 2 at the
  end; **given** id 11, **then** the map rippling, nothing over it.
- **Given** id 8, **then** the map pinched, under the veil, over the
  screen; unseen 1.4 s in; 0.3 s after the flashes its radius 0.25, its
  strength 0.75, its fall 0.75, unzoomed; 0.8 s after, zoomed twice;
  1 s after, three times, then black.
- **Given** ids 1, 2, 5 and 6, **then** each its sheet, the screen's
  width, in its middle (a sheet of cells 20 × 20 from y −40); the fourth
  games' cell 15 of 30 0.75 s into its cells, black once they end.
- **Given** a wild battle, **when** its transition plays, **then** white
  0.125 s in, black 0.375 s in, none between; the sheet's cells in
  order, then black at 2 s, done at 2.25 s.
- **Given** a trainer's battle, **then** the right column's first tile
  after 1.2 s / 16, the left column's last at the end, then black, even
  a hair short of its end.
- **Given** its pictures missing, **then** it still ends black, the
  split over plain black.
- **Given** a Studio project, **when** the look is imported, **then**
  its thirty-five transition pictures copied (the VS's four with them), and the `battle` config's
  `transition_variable` is `variable_31`.

Tests: `tests/studio/battle_transition_look_test.gd::test_its_id_s_else_its_kind_s_default`,
`tests/studio/battle_transition_look_test.gd::test_its_second_and_fourth_games_wild_ones_play_their_own_sheet`,
`tests/studio/battle_transition_look_test.gd::test_the_first_games_wild_one_flashes_then_its_sheet_then_black`,
`tests/studio/battle_transition_look_test.gd::test_a_sheet_s_cell_is_the_nearest_to_the_time_passed`,
`tests/studio/battle_transition_trainers_look_test.gd::test_red_s_trainer_one_flashes_over_a_ball_then_crystal_s_sheet`,
`tests/studio/battle_transition_trainers_look_test.gd::test_the_fifth_generation_s_trainer_one_zooms_the_map_a_little_then_pinches_it`,
`tests/studio/battle_transition_trainers_look_test.gd::test_the_sixth_generation_s_trainer_one_goes_black_in_tiles_from_the_right`,
`tests/studio/battle_transition_trainers_look_test.gd::test_the_first_games_trainer_one_goes_black_a_cell_at_a_time`,
`tests/studio/battle_transition_look_test.gd::test_the_third_and_fourth_games_wild_ones_split_the_map_in_lines`,
`tests/studio/battle_transition_trainers_look_test.gd::test_the_fourth_games_trainer_ones_flash_twice_then_a_cell_grows_turns_and_plays`,
`tests/studio/battle_transition_trainers_look_test.gd::test_diamond_s_gym_leaders_one_shows_its_bar_the_vs_its_mugshot_and_name`,
`tests/studio/battle_transition_trainers_look_test.gd::test_the_fourth_games_gym_leaders_one_runs_its_bar_faster_its_vs_half_and_shaking`,
`tests/studio/battle_transition_trainers_look_test.gd::test_team_rocket_s_one_runs_strobes_opens_the_map_and_passes_its_mugshot_and_name`,
`tests/studio/battle_transition_trainers_look_test.gd::test_the_third_games_and_the_frontier_s_trainer_ones_flash_then_go_black_as_a_cave`,
`tests/studio/battle_transition_look_test.gd::test_the_third_and_fourth_games_cave_ones_go_black_as_their_picture_says`,
`tests/studio/battle_transition_look_test.gd::test_the_fourth_games_sea_one_bubbles_rise_then_a_wave_and_black`,
`tests/studio/battle_transition_look_test.gd::test_the_fourth_games_bubbles_sway_eased_then_a_sine_s_turn_twice`,
`tests/studio/battle_transition_look_test.gd::test_diamond_s_sea_one_sways_its_picture_going_black_and_the_fifth_s_ripples`,
`tests/studio/battle_transition_look_test.gd::test_the_fifth_generation_s_wild_one_pinches_the_map_then_zooms_it`,
`tests/studio/battle_transition_trainers_look_test.gd::test_it_is_black_at_its_end_its_time_drifted_or_not`,
`tests/studio/battle_transition_look_test.gd::test_without_its_pictures_it_still_goes_black`,
`tests/studio/battle_transition_trainers_look_test.gd::test_a_tile_s_steps_the_right_column_first`,
`tests/studio/battle_transition_look_test.gd::test_its_pictures_are_read_as_the_game_starts`,
`tests/studio/battle_transition_look_test.gd::test_the_importer_copies_the_transitions_pictures`,
`tests/studio/maps_configs_test.gd::test_the_battles_switches_and_return_point_go_into_the_battle_config_its_other_fields_kept`

Why: As the reference's. Its fourth games' wild one sends its bands
either way, as its third games' do their lines. Better than the
reference: its shader ignores the line offset it is given, so half the
bands go black at once. The screen's own opening is BTL-098's, a trainer's VS
BTL-100's and SSC-103's.

### SSC-102 The player's picture in battle is the reference's: actor 1's battler, else its appearance set

The Studio layer's `battle_player_picture` handler (BTL-099), read as
each battle plays: `graphics/battlers/<name>.png` for actor 1's
`battler_name` in `Data/Actors.rxdata`; else for the appearance set a
script last gave the player (`set_appearance_set`, kept in the story as
`studio_appearance_set`); else the `battle` config's; else
`dp_back_03`. A name without its picture is passed over.

- **Given** none, **when** a battle plays, **then** `dp_back_03`;
  **given** the config's, **then** it; **given** the appearance set `player`, **then** `player`; **given**
  actor 1's battler `hero_01`, **then** `hero_01`.
- **Given** names with no picture and actor 1 with no battler, **then**
  `dp_back_03`; without it, none; no actor 1, or one that is no actor,
  no battler; no appearance set given, none.
- **Given** `gp.set_appearance_set("player")`, **then** `player` kept;
  another event's, nothing.

Tests: `tests/studio/battle_player_test.gd::test_actor_1_s_battler_else_the_look_set_else_the_config_s_else_the_reference_s`,
`tests/studio/battle_player_test.gd::test_a_name_with_no_picture_is_passed_over`,
`tests/studio/battle_player_test.gd::test_actor_1_s_battler_and_the_look_set_none_if_unread`,
`tests/studio/script_context_characters_test.gd::test_the_trainer_and_the_player_s_look_as_studio_s_scripts_set_them`

Why: As the reference, which reads them as the battle starts; the
config's comes before its last, so a game can give its own.

### SSC-103 A trainer's VS is the reference's pictures

Studio's VS (BTL-100), `WgStudioBattleVs`, draws the interface folder's
`transitions/battle_bg` turned 3° round its middle in the screen's
middle, going along its own lines, up the left, back every 120 pixels
(the reference's way: 1,200 pixels for each 10 s loop, slowed at its
ends); over it `battle_deg`, the band grown from its row 90;
`battle_halo1` still; `battle_halo2` twice, going left its width each
0.5 s, one behind the other; under the trainers' artworks and the box.
Its pictures are read as the game starts; one missing draws nothing.

- **Given** a trainer's battle, **when** the screen opens, **then** the
  backdrop, the band, the halo and the two moving ones, of their
  pictures' sizes, under the small artwork; the backdrop at (160, 120)
  turned 3°; the band's row 90 at y 90.
- **Given** 0.2 s, **then** the band 0.3875 high, half seen; 0.125 s,
  the halos at −160 and 480; 1 s, the backdrop at (137.11, 118.8); 10
  s, back at its start.
- **Given** the look prepared, **then** its four pictures read; **given**
  none, **then** nothing drawn, the VS still there; drawn before its
  setup, it holds nothing.

Tests: `tests/studio/battle_vs_look_test.gd::test_its_pictures_under_the_artworks_the_box_over_it`,
`tests/studio/battle_vs_look_test.gd::test_its_backdrop_band_and_halos_move_at_the_screen_s_clock`,
`tests/studio/battle_vs_look_test.gd::test_its_pictures_are_read_as_the_game_starts`,
`tests/studio/battle_vs_look_test.gd::test_without_its_pictures_it_draws_nothing`,
`tests/studio/battle_vs_look_test.gd::test_drawn_before_its_setup_it_holds_nothing`,
`tests/studio/battle_transition_look_test.gd::test_the_importer_copies_the_transitions_pictures`

Why: As the reference's sixth generation trainer transition; its artworks
come with the trainers' import (step 10).

### SSC-104 Experience gained shows the reference's screen

Studio's battle screen (`WgStudioBattleScreen`) plays a run of
experience (the gains of the foes one action, or the end of a turn,
knocked out, with their levels and moves learnt, BTL-062) on the
reference's screen, over the battle blurred and under the box, in place
of each gain's line and the level's screen: "Your Pokémon gained Exp.
Points!" (`wg.battle.experience_screen`), then a `battle/expbar` panel
for each of the player's Pokémon in the battle's order (one sent out
takes the place of the one at its place): its icon's first drawing, its
name and gender's mark, its level, "+gain" (none if it gained none) and
its `battle/bars_exp_distrib` gauge. Every gauge fills at once to its
next level or its gain, each as long as the player's bar would take
(BTL-068), with the `experience_gain` sound, stopped after; then each
level in turn: the `level_up` sound, `battle/exp_level_up` blinking on
its panel, its new level, the stats' panel (`battle/exp_stats_bar`: each
stat, its value and "+gain") coming up in 0.1 s, its moves learnt, then
at Confirm going down as fast, the arrows gone. Once done, the player's
bars show the levels and experience reached.

- **Given** a party of two at level 5, **when** a foe knocked out gives
  142 and 71, **then** its line, the panels at (17, 10) and (162, 20),
  "Lv.5", "+142" and "+71"; at 1.2 s the gauges 63 and 62 wide; the
  first's level 6 with its arrow, its stats' panel at 192 after 0.05 s
  and 144 after 0.1, until Confirm; then its bar at level 6 and 267,
  at its HP at that level even if hit later in the turn.
- **Given** a Pokémon's gains up to a level and past it, **then** one
  step up to the level with its moves, one after; its level and
  experience as the run begins, those before it.
- **Given** one sent out at another's place, **then** they swap in the
  order, for the runs after it; a foe's, another event's or one past the
  order, nothing; an ally's Pokémon, not in it.
- **Given** the look's fonts, **when** the panels and the stats show,
  **then** each text at the reference's place, color and font, the gain
  right-aligned, the gender's mark 5 after the name; one that gained
  nothing, no "+".
- **Given** a level reached with the last point, **then** no arrow left.
- **Given** a gain alone, **then** the screen's line once, not the
  gain's.
- **Given** a battle won, **then** the screen's line, no gain's line, no
  level's screen, the move learnt.
- **Given** a trainer's first Pokémon knocked out, **then** after the
  screen his next one sent out with his words, the battle won.

Tests: `tests/studio/battle_experience_look_test.gd::test_its_numbers_as_the_reference_counts_them`,
`tests/studio/battle_experience_look_test.gd::test_a_run_s_steps_up_to_each_level_its_gains_summed`,
`tests/studio/battle_experience_look_test.gd::test_two_runs_of_one_pokemon_merge_up_to_a_level`,
`tests/studio/battle_experience_look_test.gd::test_the_battle_s_order_swaps_the_one_sent_out_with_the_one_at_its_place`,
`tests/studio/battle_experience_look_test.gd::test_its_line_then_every_gauge_at_once_then_the_level_s_stats_until_confirm`,
`tests/studio/battle_experience_look_test.gd::test_its_panels_and_stats_as_the_reference_lays_them_out`,
`tests/studio/battle_experience_look_test.gd::test_the_screen_s_order_its_own_pokemon_the_one_sent_out_at_its_place`,
`tests/studio/battle_experience_look_test.gd::test_a_gain_alone_is_said_once_on_its_screen`,
`tests/studio/battle_experience_look_test.gd::test_a_level_reached_last_leaves_no_arrow`,
`tests/studio/battle_experience_look_test.gd::test_a_battle_won_shows_its_screen_not_each_gain_s_line_nor_the_level_up_screen`,
`tests/studio/battle_experience_look_test.gd::test_a_trainer_s_next_pokemon_sent_out_after_its_screen`,
`tests/studio/battle_look_import_test.gd::test_the_importer_copies_the_battle_screen_s_pictures`

Why: As the reference's. The engine's look keeps each gain's line and
the level's screen: the battle screen hands Studio's a run through its
`_experiences` hook, the events and their order unchanged.

### SSC-105 The last item used is the reference's X button and panel

Studio's battle screen draws BTL-104 as the reference: on the menu,
`battle/button_x` at (12, 214), the X key's cell and the last item's
name at (23, 4) in colour 10 ("None" without one), read each time the
menu shows; its panel, under the description and over the bars, is
`battle/background` with `battle/last_item_box` at y 61, the item's
name at (14, 74), its icon at (240, 63), how many the bag holds at
(287, 74), its description at (14, 95) wrapped in 284 pixels, the X key
at (129, 149) and "Use" at (151, 149), all in colour 0.

- **Given** the menu, **then** the button at (12, 214), "None"; an X
  Attack used since, "X Attack" once the menu shows again.
- **Given** 3 X Attacks, **when** X is pressed, **then** the panel
  fades in over 0.1 s, its texts and pictures at the reference's places.
- **Given** 2 X Attacks, **when** X, then X again, **then** one used;
  Cancel during the fade does nothing, after it takes it away.
- **Given** none kept, none left, or the player's bars shown, **then**
  X shows nothing.

Tests: `tests/studio/battle_last_item_look_test.gd::test_the_x_button_on_the_menu_says_the_last_item_s_name_none_without`,
`tests/studio/battle_last_item_look_test.gd::test_x_shows_the_last_item_over_the_bars_where_the_reference_writes_it`,
`tests/studio/battle_last_item_look_test.gd::test_confirm_or_x_again_uses_it_cancel_takes_it_away`,
`tests/studio/battle_last_item_look_test.gd::test_none_kept_none_left_or_the_bars_up_the_x_key_does_nothing`,
`tests/studio/battle_look_import_test.gd::test_the_importer_copies_the_battle_screen_s_pictures`

Why: As the reference's.

### SSC-107 The buttons and the moves go out to the right edge before what the choice does

Once the player chose on Studio's buttons (FIGHT, BAG, POKÉMON, RUN or
the last item, SSC-105) or on the moves (a move or Cancel), the panel
goes out to the right edge in 0.1 s, a whole pixel at a time (the pixel
cut down), its arrow still; then it hides, and what the choice does
follows: the moves come in, the bag opens, the move plays. Cancel on the
buttons goes out only when it takes back the choice before; with none to
take back, the buttons stay. Shown again, a panel comes in as SSC-093
says.

- **Given** the menu, **when** FIGHT, **then** the buttons at x 0, 39
  0.0123 s later, 160 at 0.05 s, the arrow where it was; at 0.1 s
  hidden, the moves at x 320, in place 0.1 s later.
- **Given** the moves, **when** Cancel, **then** they go out in 0.1 s,
  then the buttons come in; **when** Tackle, **then** "Plainmon used
  Tackle!" once they are out.
- **Given** RUN, **then** nothing said until the buttons are out.
- **Given** a double's first Pokémon choosing, **when** Cancel, **then**
  the buttons stay; the second choosing, **when** Cancel, **then** the
  cancel sound, the buttons out, then the first chooses again.

Tests: `tests/studio/battle_motion_look_test.gd::test_fight_the_buttons_go_out_their_arrow_still_then_the_moves_come_in`,
`tests/studio/battle_motion_look_test.gd::test_the_moves_go_out_chosen_or_not_then_the_buttons_come_back_in`,
`tests/studio/battle_motion_look_test.gd::test_run_waits_for_the_buttons_to_go_out`,
`tests/studio/battle_motion_look_test.gd::test_cancel_goes_out_only_as_it_takes_back_the_one_before_s_choice`

Why: As the reference's. The battle screen waits for its look's
`_way_out` before acting on a choice; the engine's look returns at once,
its panels hidden as before.

### SSC-108 The bars slide in from their edge and back out in 0.2 s

Studio's bars (SSC-091) slide as the reference's: a foe's from the top
of the screen (its background's height above it), the player's side's
from the bottom (as far below it), in 0.2 s, a whole pixel at a time
(the pixel cut down); hidden, back out the same way, then hidden at
their place. A bar hidden at once as the battle begins stays in: its
first showing is at once. A bar hidden while unseen is out: shown, it
slides in. Shown or hidden again on its way, it turns back from where it
is. Shown again before it has moved (a move's animation shows the bars
back, then its HP again), it still slides to its own place. They slide whenever the battle shows or hides them (BTL-091): the
player's choosing, Y, the description, the last item, a move going
through, a Pokémon fainting, called back, sent out or caught.

- **Given** the menu, **when** Y, **then** the player's bar at the
  bottom edge, a quarter of its way 0.05 s later, half at 0.1; Y again,
  back down from there; out, hidden at (2, 198).
- **Given** the foe's bar hidden, **then** half its way up 0.1 s later,
  hidden at 0.2 s; shown again, from the top edge to (184, 9) in 0.2 s.
- **Given** a double's second bar in, **when** hidden at once then
  shown, **then** at its place at once; hidden on its way while unseen
  then shown, **then** at the bottom edge.
- **Given** the player's bar and the foe's out, **when** each is shown
  twice before the time moves, **then** 0.2 s later each at its place,
  (2, 198) and (184, 9); hidden then shown twice again, (2, 198) again.

Tests: `tests/studio/battle_motion_look_test.gd::test_y_the_player_s_bar_slides_up_from_the_bottom_and_back_from_where_it_is`,
`tests/studio/battle_motion_look_test.gd::test_a_bar_shown_twice_before_it_moves_still_slides_in_to_its_place`,
`tests/studio/battle_motion_look_test.gd::test_a_foe_s_bar_slides_up_out_of_the_top_then_back_down`,
`tests/studio/battle_motion_look_test.gd::test_a_bar_hidden_at_once_shows_at_once_one_hidden_unseen_slides_in`,
`tests/studio/battle_last_item_look_test.gd::test_confirm_or_x_again_uses_it_cancel_takes_it_away`

Why: As the reference's. The battle shows a bar through
`WgBattleBar.shown`, the engine's look at once (`visible`).

Better than the reference: turned back on its way, the reference's bar
starts again the move it was making and ends on the wrong side, hidden
when shown; Studio's turns back from where it is. Why: the reference
keeps its running move and restarts it, a slip its code means otherwise
(it measures what is left to turn back from).

### SSC-109 The message window's words fade in, the whole window fades out

As the reference's message window in battle: as it shows, its frame is
there at once and its words (their shadows with them) fade in in
255/1440 s; as it goes after a message, all of it fades out in 255/2880
s, then the box hides. Shown again as it goes, it is whole at once with
the new words. The buttons or the moves shown as it goes, it goes on
fading over them, then only it hides. The box hidden while no message
shows (Y, the description, the last item) goes at once. As the
reference's, the window stays between the opening's words, until the
player's first Pokémon are out, and between the words of a battle lost.

- **Given** the menu, **when** "Hello" is said, **then** its words at 0,
  the frame whole; half at 255/2880 s, whole at 255/1440; Confirm, then
  the window at half 255/5760 s later, the box hidden at 255/2880 s; said
  again, its words from 0.
- **Given** the window going, **when** "Again" is said, **then** whole.
- **Given** the window going, **when** the menu shows, **then** a quarter
  255/11520 s later, then the window hidden, the box shown.
- **Given** the menu, **when** Y, **then** the box hidden at once.
- **Given** a wild battle, **then** the box stays after "A wild Flamon
  appeared!" and goes after "Go! Plainmon!".
- **Given** a battle lost, **then** the box stays between its words.

Tests: `tests/studio/battle_motion_look_test.gd::test_the_window_s_frame_comes_at_once_its_words_fade_in_then_all_fades_out`,
`tests/studio/battle_motion_look_test.gd::test_the_window_stays_through_the_opening_then_goes_after_go`,
`tests/studio/battle_motion_look_test.gd::test_the_window_stays_through_the_words_of_a_battle_lost`,
`tests/studio/battle_motion_look_test.gd::test_shown_again_as_it_goes_it_is_whole_at_once`,
`tests/studio/battle_motion_look_test.gd::test_the_buttons_shown_as_it_goes_it_goes_on_fading_over_them`,
`tests/studio/battle_motion_look_test.gd::test_the_box_hidden_without_its_window_goes_at_once`,
`tests/studio/battle_look_test.gd::test_nothing_is_said_while_the_player_chooses_the_box_gone_between_messages`

Why: As the reference's.

### SSC-110 The battle background is the reference's: the event's, then the tag's, each in its moment's and its trainers' forms first, its GIF played

`studio_battle_background.gd` names the pictures of the `battlebacks`
folder beside the look's interface folder, in order: the background an
event chose (BTL-105, its file's name), then the system tag's under the
player (SSC-076's choice for the evolution: grass outside, a building
inside); each first in its moment's forms (`_morning` then `_day`,
`_day`, `_sunset` then `_night`, `_night`: switches 13, 11, 14 and 12,
with 10 on, outside), each of these and the name itself first in the
foe trainers' (`_<picture>`). The first the game has, as a picture or
a GIF, shows; its GIF if it has one, which plays (`Played`): each frame
its time on the screen's clock, one a tick at most, the time left kept,
round and round. With none, the background given stays, else the
engine's sky and ground. The look's import copies every battle
background of the project, its GIFs too; Studio's `battle` config keeps
the event's across a warp while switch 49 is on
(`background_kept_condition`). No terrain picture, no 3D camera.

- **Given** `back_forest` and `back_grass`, two trainers `youngster`
  and `lass`, the morning, **then** `back_forest_morning_youngster`,
  `…_lass`, `back_forest_day_youngster`, `…_lass`,
  `back_forest_morning`, `back_forest_day`, `back_forest_youngster`,
  `back_forest_lass`, `back_forest`, then the same for `back_grass`.
- **Given** switch 10 on, **then** the night's form with 12, the
  evening's and the night's with 14, the day's with 11, the morning's and
  the day's with 13; none inside or with 10 off.
- **Given** the player on a cave outside, **then** `back_cave`; on no
  tag outside, `back_grass`; inside, `back_building`.
- **Given** an event's `back_forest` the game has, **then** it; one it
  lacks, the tag's.
- **Given** switch 10 off and no `on_flag` in the `daytime` config,
  **then** outside, the hour's moment's forms: `dawn` the morning's and
  the day's, `day`, `dusk` the evening's and the night's, `night`.
- **Given** the evening outside and `back_grass_night`, **then** it;
  inside, `back_building`.
- **Given** a trainer `youngster` and `back_grass_youngster`, **then**
  it; at night with `back_grass_night_youngster`, that one.
- **Given** none of its names, **then** the background given, else none.
- **Given** `back_grass` as a picture and as a GIF of a red frame for
  0.1 s and a green one for 0.2 s, **when** 0.1 s a tick go by, **then**
  red, green, green, red, green; 1 s at once moves one frame, the time
  left the next at the tick after.
- **Given** an event's `back_forest` the game has only as a GIF, **then**
  it plays; the event's picture before the tag's GIF.
- **Given** a Studio project with `back_forest_night` and a GIF
  `back_cave`, **when** the look is imported, **then** both are copied.

Tests: `tests/studio/battle_background_look_test.gd::test_each_name_first_in_its_moment_s_forms_each_in_the_trainers_then_in_theirs`,
`tests/studio/battle_background_look_test.gd::test_the_moment_s_forms_by_the_reference_s_switches_outside_with_the_day_and_night_on`,
`tests/studio/battle_background_look_test.gd::test_with_no_flag_turning_the_day_and_night_on_the_hour_s_moment_gives_the_forms`,
`tests/studio/battle_background_look_test.gd::test_at_night_by_the_hour_the_night_s_background`,
`tests/studio/battle_background_look_test.gd::test_the_foe_trainers_forms_their_pictures_names_each_once`,
`tests/studio/battle_background_look_test.gd::test_the_tag_s_background_under_the_player_grass_outside_a_building_inside`,
`tests/studio/battle_background_look_test.gd::test_inside_with_no_tag_a_building`,
`tests/studio/battle_background_look_test.gd::test_the_event_s_background_first_then_the_tag_s`,
`tests/studio/battle_background_look_test.gd::test_an_event_s_background_the_game_does_not_have_the_tag_s`,
`tests/studio/battle_background_look_test.gd::test_the_moment_s_form_first_outside_the_name_itself_inside`,
`tests/studio/battle_background_look_test.gd::test_a_trainer_s_form_first_its_moment_s_before`,
`tests/studio/battle_background_look_test.gd::test_none_the_game_has_the_background_given_stays_none_the_engine_s`,
`tests/studio/battle_background_look_test.gd::test_a_gif_plays_in_the_picture_s_place_each_frame_its_time_round_and_round`,
`tests/studio/battle_background_look_test.gd::test_a_gif_alone_names_a_background_the_one_before_first`,
`tests/studio/battle_background_look_test.gd::test_the_look_s_import_copies_every_battle_background_its_forms_too`

Why: As the reference's, its snow and ice each their own as for the
evolution (SSC-076). Its GIF backgrounds, terrain pictures and 3D camera
wait for a game that needs them.

### SSC-208 With the look's `battle_platforms`, each side's Pokémon stand on a picture named after the background

Off by default: the reference draws none. `ground_<name>` is under the
foe's and `ground_<name>_back` under the player's, beside the background
`back_<name>` shown, each first in the same forms (SSC-110), else its
own; a side whose picture is missing has none, and none show with no
background. They are pictures of their own just over the background: the
Pokémon come and go over them. The foe's has its middle 7 pixels over
where the foe stands, the player's its top 28 over where theirs does,
however high it is; in a double or a triple, the middle of the side's
places. `foe_platform_shift` and `player_platform_shift` move each. They
slide in with the opening's pictures, and are in place under a trainer's
VS.

- **Given** `back_grass`, `ground_grass` (128 × 64) and
  `ground_grass_back` (256 × 32), **when** a battle opens, **then** they are at (178, 99) and
  (-50, 156); in a double, at (168, 99) and (-40, 156).
- **Given** the night and `ground_grass_night`, **then** it under the foe,
  `ground_grass_back` under the player's.
- **Given** an event's `back_forest` and only `ground_forest`, **then** it
  under the foe, none under the player's.

Tests: `tests/studio/battle_platforms_look_test.gd::test_each_side_has_the_picture_named_after_the_background_just_over_it`,
`tests/studio/battle_platforms_look_test.gd::test_none_unless_the_look_asks_nor_with_no_picture_nor_no_background`,
`tests/studio/battle_platforms_look_test.gd::test_with_no_background_the_engine_s_own_platforms_stay_alone`,
`tests/studio/battle_platforms_look_test.gd::test_its_moment_s_form_first_else_its_own`,
`tests/studio/battle_platforms_look_test.gd::test_they_stand_under_the_pokemon_moved_by_the_look_s_shifts`,
`tests/studio/battle_platforms_look_test.gd::test_a_double_s_stand_in_the_middle_of_its_two_places`,
`tests/studio/battle_platforms_look_test.gd::test_they_slide_in_with_the_opening_s_pictures_then_stay`,
`tests/studio/battle_platforms_look_test.gd::test_on_a_trainer_s_vs_they_are_in_place_from_the_start`

### SSC-112 The Mega button is the reference's, lit once asked

On the moves, `battle/button_mega` at (2, 183), `battle/button_mega_activated`
once asked; Y's key cell of `pokedex/key_short` at (3, 9), its word at
(23, 9) in colour 10. Hidden when the Pokémon may not Mega Evolve
(BTL-117).

- **Given** a Megamon that may, **when** its moves open, **then** the
  button at (2, 183), Y's key, "Mega Evolution"; Y lights it, Y again dims
  it.
- **Given** no Mega Bracelet, **when** the moves open, **then** no button.

Tests: `tests/studio/battle_mega_look_test.gd::test_the_mega_button_stands_where_the_reference_puts_it_lit_once_asked`,
`tests/studio/battle_mega_look_test.gd::test_without_the_bracelet_no_mega_button`

### SSC-113 A Mega Evolution plays the reference's animation over its Pokémon

From `animations/mega-evolution/` beside the interface's pictures, over
the Pokémon's place: the sound, then `mega-evolution`'s 64 cells (8 by 8,
twice as large, their origin at (64, 90)) in 0.8 s, `-1`'s first 56 in
0.7 s, `-2`'s first 48 in 0.6 s; the Pokémon's new picture; then `-3`'s
first 32 in 0.5 s with the stars (zoom 1 to 1.5, fading out in 0.25 s),
the ring (zoom 0.7 to 2.5 in 0.5 s, fading out in 0.25 s), both at
(95, 148), and `icon_mega` at (128, 140), fading out in 1.5 s; then its
cry. Without the sheet, the engine's (BTL-118). The importer copies the
pictures.

- **Given** a Mega Evolution, **when** it plays, **then** each sheet's
  cells in its time, the new picture before the last, the stars, ring and
  icon as the reference's, the cry at 3.6 s.
- **Given** no sheet, **then** the sound, the new picture, the cry.
- **Given** Studio's `graphics/animations/mega-evolution/`, **when** the
  look is imported, **then** its seven pictures are copied.

Tests: `tests/studio/battle_mega_look_test.gd::test_the_mega_evolution_plays_the_reference_s_animation_then_cries`,
`tests/studio/battle_mega_look_test.gd::test_without_its_pictures_the_engine_s_form_change`,
`tests/studio/battle_mega_look_test.gd::test_the_importer_copies_the_animation_s_pictures`


### SSC-114 A triple's bars, targets and X button are the reference's `_3v3` ones

In a triple (BTL-130), each bar is the reference's `_3v3`: its
background `battle/battlebar_<kind>_3v3`, "HP" `battle/battlebar_3v3_<language>`,
the HP gauge 63 wide from `battle/bars_hp_3v3`, the experience 58 wide
from `battle/bars_exp_3v3` in `battle/battlebar_exp_3v3`; the HP in
figures at (36, 17), a foe's ball caught at (89, 10), the gender at
(71, -3), the level at (80, -6), a foe's star at (90, 24). The targets:
`battle/target_bar_<kind>_3v3`, three a row from (3, 32), 105 apart
across and 104 down, the icon at (6, 0), the name at (8, 34), the
gender 4 lower, the efficiency centred in 102 from (1, 51); the arrow 2
right and 12 down of the chosen. The X button on the menu:
`battle/button_y`'s picture, X's key, "SHIFT" (`wg.battle.shift.button`);
hidden while the middle's Pokémon chooses.

- **Given** a wild triple, **when** the player chooses, **then** the six
  bars at their places on their `_3v3` pictures, each part where the
  reference puts it.
- **Given** half the HP and half the level's experience, **then** a gauge
  of `ceil(63 × share)` and one of 29.
- **Given** a move on one, **when** its targets show, **then** six bars at
  (3, 32) to (213, 136), the arrow by the first it reaches.
- **Given** the menu, **then** "SHIFT" on `battle/button_y` for the left
  one; the middle's, none.
- **Given** a held end, **when** X is pressed, **then** the menu stays
  as it is.

Tests: `tests/studio/battle_triple_look_test.gd::test_the_bars_are_the_reference_s_3v3_ones_where_it_puts_them`,
`tests/studio/battle_triple_look_test.gd::test_the_gauges_are_63_and_58_pixels_wide`,
`tests/studio/battle_triple_look_test.gd::test_the_targets_three_a_row_on_the_3v3_bars`,
`tests/studio/battle_triple_look_test.gd::test_the_x_button_says_shift_but_for_the_middle_s_pokemon`,
`tests/studio/battle_triple_look_test.gd::test_a_held_end_s_x_key_leaves_the_menu_as_it_is`

Why: the reference's triple: its `_3v3` bars and targets, its Shift on
the X button with the Y button's picture.
