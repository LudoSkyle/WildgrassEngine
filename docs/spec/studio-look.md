# Studio look

This page states what Studio's look does today: its fonts and windowskins,
how it measures and spaces a text, the message box drawn as Studio's, and
the place banner; and why where it differs from the reference. How to use
it: the wiki's
[Studio: draw screens as Studio](../wiki/Studio-Draw-screens-as-Studio.md).
What the box does for every game is on the messages' page; Studio's screens
are on the Studio screens' page; the codes Studio's messages write and the
script words that dress the box are on the Studio layer's.

## Fonts and windowskins

### SLK-001 Studio's configs give the fonts, the box's lines, the builders and the frames in their order

- **Given** `texts_config.json` and `window.json`, **when** read, **then**
  font 0 is PokemonDS at 13, lines of 16, font 20 PowerGreenSmall at 11, the
  box 3 lines with a border of 4, the generic builder, and the frames
  `message` "X/Y" then `m_1` "Gold", which are the dialogue's frames.

Tests: `tests/studio/look_test.gd::test_studio_s_configs_give_the_fonts_the_box_s_lines_the_builders_and_the_frames_in_order`

### SLK-002 The import copies the fonts, skins and interface pictures used, and writes the look and the dialogue's frames

Only the pictures the screens use are copied; battle backgrounds go beside
the interface. The dialogue config keeps its colours and scrolls at 60
pixels a second.

- **Given** a Studio project, **when** the look is written, **then**
  `config/look.json` names the frames and the interface folder, PokemonDS
  and `m_1` are copied, an unused picture is not, and `dialogue.json` has
  the frames, `scroll` and 60.

Tests: `tests/studio/look_test.gd::test_the_importer_copies_the_fonts_and_skins_and_writes_the_look_and_the_dialogue_s_frames`

### SLK-003 A skin named `m_` is cut by the message box's builder, any other by the generic one

A builder given six numbers takes its left and top again for its right
and bottom.

- **Given** `m_12` and `M_3`, **when** their builder is asked, **then** the
  message box's; given `message`, the generic one, right and bottom 16 and
  8.

Tests: `tests/studio/look_test.gd::test_a_skin_named_m_is_cut_by_the_message_box_builder_any_other_by_the_generic_one`

### SLK-004 A skin keeps its corners, tiles its edges and holds its text in its builder's margins

- **Given** a 44 by 22 skin and the message box's builder, **when** cut,
  **then** margins 14, 7, 22 and 7, its text 16 and 8 inside, both axes
  tiled.

Tests: `tests/studio/look_test.gd::test_a_skin_keeps_its_corners_tiles_its_edges_and_holds_its_text_in_its_margins`

### SLK-005 The theme has a frame and a choices' window for each frame, and the name's window

An `m_` skin's choices and speaker's window are 10 pixels wider, its thick
right edge clear of the text. The text is `#101821` at 13, its shadow
`#D0D0C8`.

- **Given** the frames `message` and `m_1`, **when** the theme is built,
  **then** each has its frame and choices, `m_1`'s choices and speaker's
  window 26 in on the right, `message`'s choices 16, and `StudioName` exists.

Tests: `tests/studio/look_test.gd::test_the_theme_has_a_frame_and_a_choices_window_for_each_frame_and_the_name_s_window`

### SLK-006 The look reads its fonts and skins once and builds its themes once for the game

A field of the look changed builds the box's theme again; the box and the
menu build it as the game starts.

- **Given** a font, a skin and the themes asked twice, **then** the same
  objects; given the frames changed, a new box theme.
- **Given** the box and the menu prepared, **when** their pictures and
  themes are asked, **then** nothing new is read.

Tests: `tests/studio/look_test.gd::test_a_look_reads_its_fonts_and_skins_once_and_builds_its_themes_once_for_the_game`,
`tests/studio/look_test.gd::test_the_box_and_the_menu_build_studio_s_look_as_the_game_starts`

Why: before, each opening read the fonts and the 19 windowskins of the
sample again, 14 ms and up to 127 ms on a busy machine.

### SLK-007 Each font is a text variation: its file at font 0's size, its lines as font 0's

The line separation makes up for the font's own height, so the lines stay
16 apart; a font with no file is no variation.

- **Given** font 7 at 26, **when** its variation is built, **then** its file
  at 13 in every style, its separation 1 where font 0's is 6.
- **Given** a screen's long text in a font ten high, **when** it is made,
  **then** its line spacing is 6, the lines 16 apart.

Tests: `tests/studio/message_font_look_test.gd::test_each_font_is_a_text_variation_its_file_at_font_0_s_size_its_lines_as_font_0_s`,
`tests/studio/message_font_look_test.gd::test_a_screen_s_long_text_is_a_line_height_a_line_whatever_its_font_s_height`

Why: the reference writes each line a line height below the last,
whatever the font; Godot's lines were 13 apart with PokemonDS, the second
line 3 pixels too high on Studio's own picture.

## Shadows

### SLK-008 A text's shadow is drawn right and down by two copies behind it, never grown

- **Given** "Bag", **when** shadowed, **then** two copies behind it at (1,
  0) and (0, 1) in the shadow's colour, the label's own shadow not grown;
  resized or written again, they follow.
- **Given** Studio's text theme, **then** the diagonal (1, 1) is Godot's
  own shadow, for labels and rich texts, in the shadow's colour.

Tests: `tests/studio/text_shadow_look_test.gd::test_a_text_s_shadow_is_drawn_right_down_and_both_as_studio_s_never_grown`

### SLK-009 A rich text's shadow follows its words, its letters shown and its scroll, with no fade of its own

- **Given** a half-faded text, **when** its shadow is added, **then** the
  copies are not faded themselves; given five letters shown and a scroll of
  16, the copy shows as much.

Tests: `tests/studio/text_shadow_look_test.gd::test_a_rich_text_s_shadow_follows_its_words_its_letters_shown_and_its_scroll`

## Measuring a text

### SLK-010 A text's width runs from its first letter's ink to its last's, its spaces their advance

A letter the font lacks keeps Godot's width; with no font, a text is no
wide.

- **Given** the bitmap font, **when** measured, **then** "a" 5, "ab" 11, "1"
  3, "11" 9, "a " 9, " a" 8.

Tests: `tests/studio/text_width_test.gd::test_a_width_runs_from_the_first_letter_s_ink_to_the_last_s`,
`tests/studio/text_width_test.gd::test_a_letter_the_font_lacks_keeps_godot_s_width`,
`tests/studio/text_width_test.gd::test_without_its_font_a_text_is_no_wide`

### SLK-011 A centred text leaves half the room left, rounded down, and a centred label stands by its ink again at each word

- **Given** 35 or 36 pixels of text in 96 from 14, **then** it starts at 44.
- **Given** a centred label 24 wide, **when** "1", "11", "a", "ab" are
  written, **then** it stands at 20, 17, 19, 16.

Tests: `tests/studio/text_width_test.gd::test_a_centred_text_leaves_half_the_room_rounded_down`,
`tests/studio/text_width_test.gd::test_a_centred_label_stands_by_its_ink_again_at_each_new_word`

### SLK-012 A long text breaks where its next word would pass the width, each space a pixel wider

With no font it stays whole.

- **Given** "aa aa aa", **when** wrapped at 46, **then** whole; at 45, after
  the second word.

Tests: `tests/studio/text_width_test.gd::test_a_long_text_breaks_where_its_next_word_would_pass_the_width_each_space_a_pixel_wider`,
`tests/studio/text_width_test.gd::test_without_its_font_a_long_text_stays_whole`

### SLK-013 A message's text ends a whole text width before its next text, as the reference's

Each text between two markers moves on by its whole width: past its last
space and a pixel for its shadow, or back where its last letter's ink ends
short; big text at its size, its spacing above and below written again.

- **Given** "ab " then red "cd", **when** spaced, **then** a pixel wider;
  "a1" then red "cd", a pixel narrower; "ab" then red "cd", as wide.
- **Given** Unown and "a [pause=0.5]b", **then** the space a pixel wider.

Tests: `tests/studio/text_width_test.gd::test_a_message_s_text_ends_a_whole_text_width_before_its_next_text`,
`tests/studio/text_width_test.gd::test_a_break_an_image_and_big_text_as_the_reference_measures_them`,
`tests/studio/message_font_look_test.gd::test_a_message_s_texts_are_spaced_as_the_reference_s_in_the_message_s_font`

Why: Godot runs on letter by letter; the next text after a colour was a
pixel left of Studio's picture at each such change.

## The message box

### SLK-014 The box, the name, the arrow and the choices stand where Studio puts them

- **Given** the Studio box, **when** Malo says "Hello there.", **then** the
  frame 48 high, 2 from the screen's left, right and bottom; the name's
  window 2 above it; the arrow at 13 and 16 from the frame's bottom right.
- **Given** two choices in `m_1`, **then** their window against the frame's
  right, 2 above it, 16 a choice and 16 more; the cursor 12 in.

Tests: `tests/studio/look_test.gd::test_the_box_the_name_the_arrow_and_the_choices_stand_where_studio_puts_them`

### SLK-034 A choice's price is written at its right end, in the text's own colour

A choice ending in a space then a price (`1000$` or `$500`) is written as
the reference's window of choices writes it: its words at the left, the
price at the right end in the text's colour (the choice's colour is not
the price's), the choice as wide as both and two lines' height between.

- **Given** "50 Coins: 1000$", red "Big $500" and "Exit 5", **when**
  asked, **then** "50 Coins:" and "1000$" at the right, the width their
  sum plus two lines; "Big" red and "$500" not; "Exit 5" whole; the
  words' shadow "50 Coins:" alone, the button drawing neither its own
  text nor its shadow, so no price shows twice.

Tests: `tests/studio/look_choices_test.gd::test_a_choice_s_price_is_written_at_its_right_end_in_the_text_s_own_colour`

### SLK-015 A message's lines stand where the reference writes them, every line a line height below the last

Big or not, in any font.

- **Given** font 0, **when** a message shows, **then** the text two pixels
  lower than Godot's line.
- **Given** "Hey", a big "AAAAH" and "OH", **then** lines at 0, 16 and 32.

Tests: `tests/studio/look_test.gd::test_the_message_s_lines_stand_where_the_reference_writes_them`,
`tests/studio/message_font_look_test.gd::test_every_line_of_a_message_is_a_line_height_below_the_last_big_or_not`

### SLK-016 The arrow shows its four drawings, 16 frames each, and the cursor pulses every 128 frames

- **Given** the arrow, **when** frames pass, **then** drawing 1 after 16
  frames, 3 after 48, back to 0 after 64; the cursor opaque, half at 64
  frames, opaque again at 128.

Tests: `tests/studio/look_test.gd::test_the_arrow_shows_its_four_drawings_each_16_frames_and_the_cursor_pulses`

### SLK-017 The box's choices rest 0.15 s after each move, confirm and cancel taken meanwhile

No first wait.

- **Given** three choices, **when** down is pressed twice and up at 0.14 s,
  **then** one move; at 0.16 s, another; accept while resting answers.

Tests: `tests/studio/look_test.gd::test_the_box_s_choices_rest_after_each_move_and_take_confirm_meanwhile`

### SLK-032 Up or down held on the box's choices goes again every 0.15 s, a press while resting quiet

As the reference's window of choices (no first delay, SLK-017's rest
between two): held, the key moves at once, then each 0.15 s. A key
pressed again while resting moves nothing and makes no sound.

- **Given** four choices, **when** down is pressed twice at once,
  **then** one move, the second key quiet; held, **then** a move at
  0.15 s, and another at 0.3 s.

Tests: `tests/studio/choices_look_test.gd::test_up_or_down_held_on_the_box_s_choices_goes_again_every_rest`

### SLK-031 The box's choices are written in the colour their words give, a disabled one grey

Each choice's `Label` (drawn over its button for Studio's shadow) takes
the colour of its words (MSG-083); a disabled choice stays in Studio's
colour 7.

- **Given** "[color=#3050c8]Fantastic![/color]", "Nametag [lb]fly]" and a
  disabled blue "No", **when** they show, **then** "Fantastic!" in blue,
  "Nametag [fly]" in the text's colour, "No" grey; the buttons' own words
  transparent.

Tests: `tests/studio/choices_look_test.gd::test_the_box_s_choices_are_written_in_the_colour_their_words_give`

### SLK-033 The pointer reaches the box's choices through their words

The `Label` written over each choice lets the pointer through to its
button (MSG-086).

- **Given** three choices, **when** the pointer moves onto the third's
  words, **then** it is selected; a click there answers 2.

Tests: `tests/studio/choices_look_test.gd::test_the_mouse_reaches_studio_s_choices_through_their_words`

### SLK-018 The box fades in at 255/1440 s and out at 255/2880 s, as the reference's

- **Given** the Studio box, **when** it is made, **then** its fades are
  255/1440 and 255/2880 of a second.

Tests: `tests/studio/look_test.gd::test_the_box_fades_as_the_reference_s`

### SLK-019 The speaker's window takes a frame's skin for one message, then the player's, Studio's name window with none picked

- **Given** a message with the speaker in `m_1`, **when** it shows, **then**
  its window is `m_1`'s; the next, `StudioName`.
- **Given** the player's frame `m_1`, **then** it is `m_1`'s (MSG-091): the
  reference keeps `message` for every speaker.
- **Given** a project whose messages have a `nameWindowSkin`, **when**
  imported, **then** the `dialogue` config's `speaker_style` is it; none,
  the config's is left as it is.

Tests: `tests/studio/look_test.gd::test_the_speaker_s_window_takes_a_frame_s_skin_for_one_message_then_studio_s_name`,
`tests/studio/speaker_skin_import_test.gd::test_the_project_s_skin_for_its_speakers_is_read`

### SLK-020 A skin no frame names dresses the box's windows for its message

Made once for the look; the next message takes the theme's again.

- **Given** `m_21`, **when** a question is asked in it, **then** the frame,
  the name and the choices are cut in it, the last two 10 wider; the next
  plain message is in `message`.

Tests: `tests/studio/look_test.gd::test_a_skin_no_frame_names_dresses_the_box_s_windows_for_its_message`

### SLK-021 An inset stands at the frame's corner as a city's picture, the text beside it

- **Given** a 60 by 32 picture, **when** a message shows it at the bottom or
  the top, **then** it stands 16 and 8 inside the frame and the text and
  both its shadow copies start 62 in; the next message hides it and gives
  them their margin back.

Tests: `tests/studio/look_test.gd::test_an_inset_stands_at_the_frame_s_corner_as_a_city_s_picture`

### SLK-022 A portrait given an x stands on the screen's bottom, behind the box

Centred on its x; a negative x counts from the right. Every portrait is
drawn behind the frame and the speaker's window.

- **Given** a face 169 wide at 160, **when** it shows, **then** its left at
  76, its bottom the screen's; given 30 wide at −50, its centre 50 from the
  right; both before the frame and the speaker's window, on their layer.
- **Given** no x, **then** it stands on the frame.

Tests: `tests/studio/look_test.gd::test_a_portrait_given_an_x_stands_on_the_screen_s_bottom_behind_the_box`

### SLK-023 The money window stands at the top right, its two lines as the reference's

The amount is right-aligned by its last letter's ink.

- **Given** 300 money, **when** "Here.[money]" shows, **then** a window in
  `StudioName` 2 from the top and right, "Money" at the top, "$300" 16 below
  ending at 44.

Tests: `tests/studio/look_test.gd::test_the_money_window_stands_at_the_top_right_its_two_lines_as_the_reference_s`

Why: Godot's own right alignment put "8000 ₽" a pixel left of Studio's
picture.

### SLK-024 The number asked is Studio's `numin_bg`, a place a digit, against the screen's edge

Its left end, a place per figure with a separator between two, its right
end: 97 wide for two places, 127 for three. A figure is centred by its
ink, the chosen place in colour 1.

- **Given** a number up to 15, **when** it is asked at the bottom, **then**
  its window ends at the box's right, 2 above the frame; left then up gives
  "1" chosen and "0".
- **Given** a box at the top, **then** it stands 2 below; asked again up to
  100, its parts are made again, 127 wide.

Tests: `tests/studio/look_test.gd::test_the_number_is_studio_s_numin_bg_a_place_a_digit_against_the_screen_s_edge`,
`tests/studio/look_test.gd::test_the_number_stands_below_a_box_at_the_top_its_parts_made_again_for_another`

### SLK-030 A number's cost is `numin_bg`'s money part after its right end, its amount 2 pixels in

Its part (94, 0, 68, 44), the money's words of the number × the cost
written in it in colour 0, on the places' line; the whole number against
the screen's edge. A number without a cost has no such part.

- **Given** a number up to 15 costing 300, **when** it is asked, **then**
  the part stands at 97 and "$0" at 99; left, up and up give "$3,300";
  the number is 165 wide against the edge. Asked again without a cost, it
  has seven parts, 97 wide.

Tests: `tests/studio/look_test.gd::test_a_number_s_cost_is_numin_bg_s_money_part_its_amount_2_pixels_in`

## Fonts in a message

### SLK-025 A message in another font stands for its ascent, its shadow written in it

- **Given** Unown, **when** a centred message shows in it, **then** its line
  is raised for Unown's ascent and its shadow is in Unown, centred; the next
  message is back in font 0.

Tests: `tests/studio/message_font_look_test.gd::test_a_message_in_another_font_stands_for_its_ascent_its_shadow_written_in_it`

### SLK-026 Big text is drawn where the reference draws it, its line the text's height

The box marks it `[studio_big]` and draws its letters 11 pixels lower;
without Studio's font 1, no text is big.

- **Given** "AAAAH!!!" at 26, **when** it shows, **then** it is written in a
  font taking 10 off its top and drawn 11 lower; in Unown, 12 off its top.

Tests: `tests/studio/message_font_look_test.gd::test_big_text_is_drawn_where_the_reference_draws_it_a_tag_after_it_in_place`,
`tests/studio/message_font_look_test.gd::test_without_studio_s_font_1_no_text_is_big`

## The place banner

### SLK-027 The place banner is the reference's panel, its name in colour 10, moving down a pixel at a time

- **Given** "Seaside Route" on `pannel_4`, **when** the banner shows,
  **then** a 160 by 28 panel comes down from −30 to 2, stays, and goes back
  up; its name in colour 10.

Tests: `tests/studio/banner_look_test.gd::test_its_background_and_name_in_colour_10_moving_down_a_pixel_at_a_time`

### SLK-028 A banner takes `panel_` before `pannel_`, and a colour code in the name

- **Given** a cave's `panel_7` and both pictures, **when** its banner shows,
  **then** `panel_7`; given "\c[3]Rocky Cavern", the name in colour 3; given
  `panel_9`, none.

Tests: `tests/studio/banner_look_test.gd::test_panel_first_then_pannel_and_a_colour_code_in_the_name`

### SLK-029 The banners' backgrounds are read as the game starts

- **Given** the banner, **when** it is prepared, **then** its two
  backgrounds are read and the palette is not.

Tests: `tests/studio/banner_look_test.gd::test_its_backgrounds_are_read_as_the_game_starts`

### SLK-035 The timer is drawn in Studio's font, colour 9, at the top right

Its minutes and seconds in font 0 with their shadow, centred in the last
48 pixels of the screen, their line 32 high from its top.

- **Given** the timer at 95 seconds on a screen 320 wide, **when** it
  shows, **then** "01:35" in colour 9, its middle at x 296; its shadow
  follows each second.

Tests: `tests/studio/timer_look_test.gd::test_its_time_in_colour_9_centred_in_the_48_pixels_at_the_top_right`

## Message kits

A frame of the message box may come with a kit: a picture and settings of
its own for the box, the name plate, the choices, the selector, the arrow
and the item window. The look's `message_kits` maps a frame's skin to it;
its pictures stand beside the skin (`<skin>_name`, `_button`, `_item`,
`_selector`, `_arrow`). A frame without a kit is drawn as Studio's.

### SLK-036 In a kit's frame, the box, the name plate and the arrow stand where the kit says

The box keeps the kit's gaps from the screen's sides and bottom; it is as
high as its lines and its builder's margins, its text starting at the
builder's top. The name is centred on the kit's plate, at least
`name_width` wide, the kit's gap away; it too starts at its builder's top.
The arrow is the kit's sheet, from the frame's bottom right.

- **Given** sides 3, bottom 5, gap 7, a plate 89 wide, margins 11 and 8
  and the arrow at (21, 16), **when** Malo speaks, **then** the box stands
  so, 51 high; the plate 7 above it, 89 wide; the arrow 21 and 16 from the
  corner. A longer name widens its plate.
- **Given** a box at the top, **then** the plate and the choices stand 7
  below it.
- **Given** the name's own frame (MSG-091: the message's or the config's
  `speaker_style`, else the player's), **when** it has a kit, **then** the
  name is on its plate, even above a box in another frame; without one, in
  Studio's window, even above a kit's box.
- **Given** no frame picked and the look's first with a kit, **then** the
  box and the name are the kit's.

Tests: `tests/studio/message_kit_look_test.gd::test_the_box_the_name_s_plate_and_the_arrow_stand_where_the_kit_says`,
`tests/studio/message_kit_look_test.gd::test_a_name_longer_than_the_plate_widens_it`,
`tests/studio/message_kit_look_test.gd::test_a_kit_s_text_starts_at_its_builder_s_top`,
`tests/studio/message_kit_look_test.gd::test_below_a_box_at_the_top_its_plate_and_choices_stand_the_same_gap`,
`tests/studio/message_kit_look_test.gd::test_the_name_s_plate_is_its_own_frame_s_whatever_the_message_s`,
`tests/studio/message_kit_look_test.gd::test_while_no_frame_is_picked_the_box_and_the_name_are_in_the_first_one_s_kit`

### SLK-037 In a kit's frame, few choices stand side by side as buttons, the selector around the chosen one

Up to `button_row` choices, as wide as the widest, stand in a row at the
frame's right; more, or ones too wide to fit beside the name plate, make a
column. In a row left and right move as up and down do, going round, with
the same rest between two moves. The kit's selector stands `selector_reach`
out of the chosen button and follows it; Studio's cursor is hidden. With a
price among them, every choice's words are at the left. A disabled choice
is written fainter.

- **Given** "Yes" and "A longer no", **when** asked, **then** two buttons
  alike, 6 apart, 2 from the frame's right, 7 above it, the selector 5
  around the first, still around it once the button is laid out again.
- **Given** three choices, **when** left is pressed twice then right twice,
  **then** 3, 2, 3, 1; a press during the rest moves nothing.
- **Given** four choices, or two that do not fit beside the name, **then**
  a column, where right moves nothing.
- **Given** "50 Coins: 1000$" and a disabled "Leave", **then** both at the
  left, the price at the right margin, "Leave" at 0.45 of its colour.

Tests: `tests/studio/message_kit_look_test.gd::test_a_few_choices_stand_side_by_side_the_selector_around_the_chosen_one`,
`tests/studio/message_kit_look_test.gd::test_left_and_right_go_round_a_row_as_up_and_down_do`,
`tests/studio/message_kit_look_test.gd::test_too_many_choices_or_too_wide_ones_make_a_column`,
`tests/studio/message_kit_look_test.gd::test_with_a_price_every_choice_s_words_go_left_a_disabled_one_faint`

Why: a question of two or three answers reads at a glance beside the box;
the row stays off when it would cover the name. Chosen by Ludovic,
2026-12-22.

### SLK-038 In a kit's frame, the words take the kit's colours, and a colour a message names the one that reads there

`colors` replaces the colours of a message's words, `plate_colors` (else
`colors`) those of a name and of the choices. The words have the kit's own
shade, one pixel right and down, instead of Studio's shadow.

- **Given** blue, red and green words in a kit replacing blue and red,
  **when** they show, **then** those two are the kit's, the green as given;
  a red name takes the plate's red. In another frame, all as given.
- **Given** a kit without `plate_colors`, **then** its names and choices
  take `colors`.

Tests: `tests/studio/message_kit_look_test.gd::test_the_words_take_the_kit_s_colours_and_its_own_shade`,
`tests/studio/message_kit_look_test.gd::test_a_colour_a_message_names_is_written_as_the_kit_s`,
`tests/studio/message_kit_look_test.gd::test_the_kits_are_read_as_the_game_starts_and_freed_with_the_look`

Why: Studio's message colours are made for a white box; on a dark or a
wooden one some cannot be read. Chosen 2026-12-22.

### SLK-039 A frame without a kit is drawn as before, after one with

- **Given** a question in `message` and one in a kit's frame, **when** the
  first is asked again, **then** it is drawn as it was: places, windows,
  colours, shadows, arrow, cursor and buttons.

Tests: `tests/studio/message_kit_look_test.gd::test_a_frame_without_a_kit_is_drawn_as_before_after_one_with`

### SLK-040 A key item received shows in the kit's item window, at its height

The window is as large as the kit's `_item` picture, the icon in its
middle, its top at `item_top`, or higher so as to stay the kit's gap above
the box; below a box in the screen's top half.

- **Given** a 56 by 56 picture and `item_top` 40, **when** the Bell is
  received, **then** its window is 56 by 56 at 40, centred; with a box in
  its way, 7 above it; with a box at the top, 7 below.

Tests: `tests/studio/message_kit_look_test.gd::test_a_rare_item_shows_in_the_kit_s_window_at_its_height`

### SLK-041 The other windows of the player's frame take the skin the kit names

The column menu, the debug tools and the quests' banner are drawn in the
kit's `windows` skin (`message` without it), cut as any skin.

- **Given** a kit whose `windows` is `m_1`, **when** its frame is the
  player's, or the look's first while none is picked, **then** the menu and
  the debug tools are in `m_1`; the banner in the skin its kit names.

Tests: `tests/studio/message_kit_look_test.gd::test_the_other_windows_of_the_player_s_frame_take_the_skin_the_kit_names`,
`tests/studio/quest_banner_look_test.gd::test_in_a_frame_with_a_message_kit_its_window_takes_the_skin_the_kit_names`

Why: a kit's picture is drawn for a box two lines high; a tall window cut
in it would not look right. Chosen 2026-12-22.

### SLK-042 The kits are read once, as the game starts; what one lacks is done without

- **Given** the look's kits, **when** the box is prepared, **then** each
  kit and its pictures are read and nothing more is read on opening; the
  kits are freed with the look.
- **Given** a kit that is no object, **then** it is noted and left out.
- **Given** a kit without its pictures, its fields missing or of the wrong
  shape, **when** a question is asked in it, **then** it shows with the
  defaults.

Tests: `tests/studio/message_kit_look_test.gd::test_the_kits_are_read_as_the_game_starts_and_freed_with_the_look`,
`tests/studio/message_kit_look_test.gd::test_the_box_prepared_has_read_its_kits`,
`tests/studio/message_kit_look_test.gd::test_a_kit_that_is_no_object_is_left_out_a_missing_picture_or_field_does_without`

### SLK-043 A pocket of the game's shows the cell the look names, in the bar and as the bag's drawing

`pocket_icons` gives a pocket's cell, from 0, in the pockets' two sheets and
the bags' two. A pocket not named shows Studio's own cell; one of the
game's, or one whose cell a sheet has not, the items'. Studio's sheets hold
eight cells; a game adds its own after them, of the same size (20 wide in
the pockets', 58 high in the bags'), and a sheet left as Studio's shows the
items' cell.

- **Given** `crafts` 3 and `items` 1, **when** the bag opens on `crafts`,
  **then** the cells at 60 and 20, the bag's fourth drawing.
- **Given** `crafts` 8, **then** the items' in Studio's sheets; the ninth in
  sheets 200 wide and 522 high, the others where they were.

Tests: `tests/studio/bag_look_test.gd::test_a_pocket_of_the_game_s_shows_the_cell_the_look_names`,
`tests/studio/bag_look_test.gd::test_a_pocket_of_the_game_s_with_no_cell_or_a_wrong_one_shows_the_items`,
`tests/studio/bag_look_test.gd::test_the_sheets_hold_the_game_s_cells_after_studio_s`,
`tests/studio/bag_look_test.gd::test_sheets_of_another_size_keep_eight_cells_while_none_is_named_after_them`

### SLK-044 The bag drawn as Studio's names the PC's modes on its keys, and counts what the PC holds

`: store`, `: take out`, `: toss` on the first key; no sort key on what the
PC holds.

- **Given** 1 Potion in the bag and 7 stored, **when** each mode opens,
  **then** 1 to store, 7 to take out or toss.

Tests: `tests/studio/bag_look_test.gd::test_with_the_pc_its_keys_say_what_confirm_does_and_the_counts_are_the_pc_s`

### SLK-045 The mystery gifts' menu draws `mystery_gift/win_main`, its cursor round the line

The lines at (43, 77), 31 apart; the cursor's two drawings half a second
each, 4 pixels up and left of the line; the title is the picture
`overlay_<language>`; the background drifts.

- **Given** no address, **when** the menu opens, **then** two lines, at 77 and
  108; with one, a third at 139.

Tests: `tests/studio/mystery_gift_look_test.gd::test_the_menu_draws_its_lines_at_the_reference_s_first_places`,
`tests/studio/mystery_gift_look_test.gd::test_the_cursor_shows_its_second_drawing_first`,
`tests/studio/mystery_gift_look_test.gd::test_the_title_s_picture_is_the_language_s`

### SLK-046 The code looked for shows in `mystery_gift/win_code`, in place of the lines

- **Given** `spring` typed, **when** it is looked for, **then** SPRING in the
  window at (43, 108), the lines hidden; the gift opened, they are back.

Tests: `tests/studio/mystery_gift_look_test.gd::test_a_code_looked_for_shows_in_its_window_then_its_gift_opens`

### SLK-047 The list of gifts draws six lines, the arrow swinging at the one chosen

In `win_result` at (21, 50), the lines 19 apart; the arrow goes 2 pixels
aside and back in half a second; the bar's thumb goes down 96 pixels.

- **Given** 8 gifts, **when** the last is chosen, **then** the arrow is at
  the sixth line and the thumb at its lowest.

Tests: `tests/studio/mystery_gift_look_test.gd::test_the_list_draws_its_lines_its_arrow_and_its_bar`

### SLK-048 The gifts received slide a line in a quarter of a second, keys waiting

Faster while the key is held. The bar shows with two gifts or more. Without
any, the message is in a line's window, no arrow.

- **Given** two gifts, **when** down is pressed, **then** the second goes from
  69 to 41 in 0.25 s, up doing nothing meanwhile.

Tests: `tests/studio/mystery_gift_look_test.gd::test_the_gifts_received_slide_a_line_no_key_taken_meanwhile`,
`tests/studio/mystery_gift_look_test.gd::test_no_gift_received_says_so_in_a_line_s_window`

### SLK-049 A gift received unfolds in half a second, the others pushed down

Its window goes from 20 to 107 high; what it held shows in four places
`win_gift`; cancel folds it back. The page's number, not the reference's, is
under them on the right (GFT-044).

- **Given** two gifts, **when** the first is opened, **then** its window is 64
  high at 0.25 s, 107 at 0.5 s, the other at 156.

Tests: `tests/studio/mystery_gift_look_test.gd::test_a_gift_unfolds_in_half_a_second_and_pushes_the_others_down`

### SLK-050 A gift opens through `anim_gift`'s five drawings on `anim_ground`

Then its window with the title and what it held, the quit key shown.

- **Given** a gift, **when** it opens, **then** the first drawing until 3 s,
  the last at 3.39 s.

Tests: `tests/studio/mystery_gift_look_test.gd::test_a_gift_opens_through_its_five_drawings_then_shows_what_it_held`

### SLK-051 The import copies the mystery gifts' pictures; the screens open without them

`graphics/interface/mystery_gift/`, every PNG.

- **Given** a project without that folder, **when** the screens open, **then**
  they work, their pictures left out.

Tests: `tests/studio/mystery_gift_look_test.gd::test_the_importer_copies_the_pictures`,
`tests/studio/mystery_gift_look_test.gd::test_the_screens_open_without_a_picture_of_studio_s`

### SLK-052 The code's naming screen shows the project's character `gift_char`

Its sheet, copied by the import if the project has it.

- **Given** `characters/gift_char.png`, **when** the code is asked for,
  **then** its first cell stands on the naming screen; without it, no
  character and nothing logged.

Tests: `tests/studio/mystery_gift_look_test.gd::test_the_code_s_naming_screen_shows_gift_char_if_the_project_has_it`,
`tests/studio/maps_data_test.gd::test_the_mystery_gifts_character_is_copied_if_the_project_has_it`
