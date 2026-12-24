# Messages

This page states what the engine does for its messages today: the box, its
questions and numbers, talking to what the player faces, and the events'
messages; and why where it chose. How to use them: the wiki's
[Show a message](../wiki/Show-a-message.md) and
[Add a sign](../wiki/Add-a-sign.md). A character talked to, turning and
speaking (`WgTalk`), is on [Moving](moving.md).

## Saying a message

### MSG-001 A message is written letter by letter; the key shows it all, then ends it

- **Given** "Hello there" being written, **when** the key is pressed,
  **then** all of it shows; pressed again, `say()` returns.

Tests: `tests/dialogue/message_test.gd::test_text_is_written_letter_by_letter_then_the_key_shows_it_all_then_ends_it`

### MSG-081 `advanced` tells each key that takes the text on

From a `[wait]`, from a page written, from the end; never for a key that
only hurries the writing.

- **Given** "one[wait] two" then two more lines, **when** the key hurries
  it, then takes it on three times, **then** `advanced` is told 0, 1, 2,
  then 3 times as the message ends.

Tests: `tests/dialogue/message_test.gd::test_advanced_tells_each_key_that_takes_the_text_on_not_one_that_hurries_it`

### MSG-002 The box stays open between two messages and closes at the end of the frame after the last

`await say(a)` then `await say(b)` never makes it flicker: it opens once
and closes once.

- **Given** two messages said one after the other, **when** both are
  read, **then** the same box showed both, and it closes in the next
  frame.

Tests: `tests/dialogue/message_test.gd::test_the_box_stays_open_between_messages_and_closes_at_the_end_of_the_frame`

### MSG-003 A long message is read page by page, a page breaking where the text wraps

A page is as many lines as the box shows; the box is cleared for the next;
`[page]` starts one; the last page shows from its own first line. Never a
scrollbar.

- **Given** five lines in a box of two, **when** they are read, **then**
  three pages show, "one two", "three four", "five", the arrow waiting
  after each written page.
- **Given** a long sentence, **when** it is read, **then** its pages put
  together give it whole.

Tests: `tests/dialogue/message_test.gd::test_a_long_message_is_read_page_by_page_on_a_cleared_box`,
`tests/dialogue/message_test.gd::test_pages_break_where_the_text_wraps_and_hold_what_the_box_shows`,
`tests/dialogue/message_test.gd::test_a_page_tag_starts_a_new_page`

### MSG-004 In scroll mode, the lines slide up one by one

`[page]` still clears the box.

- **Given** the config's `advance` at `scroll`, **when** the key goes on
  after "one two", **then** the lines slide up at `scroll_speed` and
  "two three" shows.

Tests: `tests/dialogue/message_test.gd::test_in_scroll_mode_lines_slide_up_one_by_one`,
`tests/dialogue/message_test.gd::test_a_page_tag_clears_the_box_in_scroll_mode_too`

### MSG-005 A pace of 0 writes a page at once, up to its `[wait]`

- **Given** `letters_per_second` at 0, **when** "ab[pause=1]c[wait]d" is
  said, **then** "abc" shows at once, the pause skipped; the key shows "d".

Tests: `tests/dialogue/message_test.gd::test_a_pace_of_zero_writes_at_once_up_to_wait`

### MSG-006 A message is translated, then its placeholders filled, then the `message_text` hook runs

Its speaker and its choices are translated and filled too, as they show.
The hook may change the message's options; what it puts in, escaped, stays
text.

- **Given** a hook naming the speaker Bob and putting in an escaped
  "[page]Bob", **when** "Hello NAME" is said in French, **then** "Salut
  [page]Bob" shows on one page, by Bob.
- **Given** a rival named "[wait]Blue", **when** "Hi, {rival}!" is said,
  **then** "Hi, [wait]Blue!" shows, the tag not run.

Tests: `tests/dialogue/message_test.gd::test_a_message_goes_through_tr_then_the_hook_which_may_change_options`,
`tests/dialogue/message_test.gd::test_messages_speakers_and_choices_are_formatted_when_shown`

### MSG-007 A message's own values fill its placeholders before the texts' own

Each text is translated as a label and may hold placeholders, a name
key's gender beside it (TXT-021); a whole number or a truth stays one, so
`{money}` is grouped (TXT-019).

- **Given** `{"item": "{rival}'s Potion"}`, **when** "Found {item}!" is
  said, **then** "Found Gary's Potion!" shows.
- **Given** `{"item": "Bell"}` in French, **when** "{item}!" is said,
  **then** "Clochette!" shows; given `{"item": "item.bell.name"}`, the
  bell `f` in French, "{article:definite:item}{item}!" shows "la
  Clochette!".
- **Given** `{"money": 1500}`, **when** "${money}" is said, **then**
  "$1,500" shows.
- **Given** `{"held": false}`, **when** "{held?Kept|Gone}" is said,
  **then** "Gone" shows.

Tests: `tests/dialogue/message_extras_test.gd::test_a_message_s_own_values_fill_its_placeholders_and_may_hold_some`,
`tests/dialogue/message_extras_test.gd::test_a_message_s_values_are_translated_as_labels`

### MSG-008 Closing the box, freeing it or changing map ends the messages waiting; crossing a seam does not

- **Given** two messages waiting, **when** `close()` is called, **then**
  both return.
- **Given** a message shown, **when** the player warps, **then** it
  returns and the box is closed; **when** the player crosses into a linked
  map instead, **then** it stays.

Tests: `tests/dialogue/message_test.gd::test_close_freeing_the_box_or_a_map_change_end_pending_messages`,
`tests/dialogue/message_test.gd::test_crossing_a_seam_keeps_the_box`

### MSG-009 One box for the game, kept between conversations

Closed, it is hidden and stopped, still in the tree, with no node out of
it; the next conversation opens it again. A box scene set during play
replaces it.

- **Given** a conversation ended, **when** another starts, **then** the
  same box opens again, empty, once.
- **Given** another box scene set, **when** a message is said, **then** a
  new box shows and the old one is freed.

Tests: `tests/dialogue/message_test.gd::test_the_box_is_kept_between_conversations_and_opened_again`

Why: the reference keeps one message window for its scene. Opening a kept
box costs a fraction of making one.

### MSG-010 A click on the box does what the key does

- **Given** a message written, **when** the frame is clicked twice,
  **then** the message ends.

Tests: `tests/dialogue/message_test.gd::test_a_click_on_the_box_confirms`

### MSG-088 The pointer's keys never walk a message away nor end it; held, they go to the screen beneath if it takes them

The right button and the wheel come as keys (feature 45), marked as the
pointer's: a message left by walking away (`walk_away`) reads them as no
direction. A message held lets them through as it lets keys through,
only to a screen beneath that takes the pointer's keys.

- **Given** a sign said with `walk_away`, **when** the wheel turns and the
  right button is pressed, **then** the message stays.
- **Given** a message held over nothing, **when** the wheel turns, **then**
  no screen takes it; held over the pause menu, **then** the menu's
  cursor moves.

Tests: `tests/dialogue/message_pointer_test.gd::test_the_wheel_never_walks_away_from_a_message_nor_the_right_button_ends_it`,
`tests/dialogue/message_pointer_test.gd::test_held_the_pointer_s_keys_go_to_the_screen_beneath_if_it_takes_them`

Why: a wheel notch is up or down, a direction for walking away; the
reference reads no wheel on a message.

### MSG-011 A screen opened over the box between two messages: the next message comes on top

- **Given** a screen opened in the frame a message ended, **when** the
  next message is said, **then** the box is the top screen and is read.

Tests: `tests/dialogue/message_test.gd::test_a_screen_opened_over_the_box_between_two_messages_the_next_one_is_on_top`

### MSG-012 Wrong options and config are logged and replaced by their defaults

- **Given** an option `colour` and a place `left`, **when** the message
  is said, **then** both are logged and the box stands at the bottom.
- **Given** a negative pace, a scroll speed of 0, no choices, an unknown
  `advance` and an unknown action, **when** the config is read, **then**
  each is logged and its default used.
- **Given** a confirm action that does not exist, **when** the key is
  pressed twice, **then** it is logged once.

Tests: `tests/dialogue/message_test.gd::test_unknown_options_and_places_are_logged`,
`tests/dialogue/message_test.gd::test_config_errors_are_logged_and_reset`,
`tests/dialogue/message_test.gd::test_a_missing_confirm_action_is_logged_once`

### MSG-100 A warp or a reload closes the box once the screen is covered

What was being said returns; what is said from then on stays. Crossing a
seam closes nothing.

- **Given** a message under way, **when** a warp covers the screen,
  **then** it returns and the box closes; **given** another said while the
  screen is covered, **when** the map shows, **then** it is still open.

Tests: `tests/events/transfers_test.gd::test_a_warp_closes_what_was_said_once_covered_not_what_is_said_after`

## A message's options

### MSG-013 The speaker's name shows beside the box in its colour, and hides without one

- **Given** a message by Alix in red, then one by no one, **when** both
  are read, **then** "Alix" shows in red, then the speaker's window hides
  and its colour is dropped.

Tests: `tests/dialogue/message_test.gd::test_the_speaker_shows_with_its_colour_and_hides_without`

### MSG-014 A message sets its speaker, colour and alignment in its own words

`[speaker=…]`, `[speaker_color=…]`, `[align=…]` are taken out of the text;
the next message is aligned left again; a wrong alignment is logged.

- **Given** "[speaker=Alix][speaker_color=#ff0000][align=center]Hi.",
  **when** it is said, **then** "Hi." shows centred, by Alix in red.

Tests: `tests/dialogue/message_test.gd::test_a_message_sets_its_speaker_colour_and_alignment_in_its_own_words`

### MSG-015 A message's style is its frame's variation, else the dialogue's style

- **Given** `style` "sign", **when** it is said, **then** the frame is
  `MessageFrame_sign`; the next message without it takes
  `Wildgrass.dialogue.style`'s.

Tests: `tests/dialogue/message_test.gd::test_style_sets_the_frame_variation_and_defaults_to_the_dialogue_style`

### MSG-016 The box stands at the bottom, the top or the middle; the speaker on its outer side

- **Given** a message at the top with a speaker, **when** it shows,
  **then** the frame is 4 pixels from the top and the speaker below it.

Tests: `tests/dialogue/message_test.gd::test_place_moves_the_box_and_the_speaker_keeps_to_its_outer_side`

### MSG-017 `auto` goes on alone, its arrow hidden; `locked` lets only it go on

- **Given** `auto` at 1 second, **when** the message is written,
  **then** it ends a second later without the key.
- **Given** `locked` with `auto`, **when** the key is pressed once
  written, **then** nothing happens until the second is over.

Tests: `tests/dialogue/message_test.gd::test_auto_goes_on_without_the_key`,
`tests/dialogue/message_extras_test.gd::test_a_locked_message_once_written_goes_on_only_by_itself`

### MSG-018 `hold` returns once written and keeps the box until the next message

- **Given** "Saving..." held, **when** it is written, **then** `say()`
  returns and the box stays open; "Saved." shows in the same box.

Tests: `tests/dialogue/message_test.gd::test_hold_returns_once_written_and_keeps_the_box_until_the_next_message`

### MSG-019 `walk_away` ends the message when the player turns another way

- **Given** a player facing up, **when** up is pressed, **then** the
  message stays; **when** down is pressed, **then** it ends.

Tests: `tests/dialogue/message_test.gd::test_walk_away_ends_the_message_on_another_direction`

### MSG-089 The words may ask `[walk_away]` and `[style=name]` for their message

As the options of the same names, for that message; `[style=]` without a
name is warned and the dialogue's style kept.

- **Given** "A sign.[walk_away][style=sign]" and a player facing up,
  **when** shown, **then** "A sign." in the frame `MessageFrame_sign`; up
  keeps it, left ends it; **given** "Plain.[style=]", **then** the
  dialogue's style and "style has no name" warned.

Tests: `tests/dialogue/message_test.gd::test_the_words_may_let_the_player_walk_away_in_a_style_of_their_own`

### MSG-101 A narration is said in italics, with no speaker

The option `narration`, or `[narration]` in the message's own words: a
gesture or a thought told.

- **Given** "[narration]Dad looks at his hands.", its speaker "Dad",
  **when** said, **then** "Dad looks at his hands." in italics, no speaker shown.

Tests: `tests/dialogue/message_test.gd::test_a_narration_is_in_italics_with_no_speaker`

### MSG-102 Studio's look leans its fonts for italics

Its fonts have no italics: each row of a letter's pixels moves right as
it goes up, one for four, whole pixels, the letters as wide.

- **Given** a look with font 7, **when** its theme is made, **then** the
  italics of its messages are font 7's letters, leaning.

Tests: `tests/studio/message_font_look_test.gd::test_each_font_is_a_text_variation_its_file_at_font_0_s_size_its_lines_as_font_0_s`

### MSG-090 `{daycare:day care,index}` names a Pokémon of a day care by its species, gender and level

The day care is a number or the story value holding it; the words are
`wg.daycare.pokemon.male`, `.female` or `.none` by its gender, given
`{pokemon}`, its species' name (not its nickname, as the reference's), and
`{level}`. Nothing in that place, or an argument it cannot read, shows
nothing.

- **Given** a female Mama nicknamed Mom and a male Papa in day care 2,
  variable 46 at 2, **when** `{daycare:variable_46,0}` and
  `{daycare:variable_46, 1}` are shown, **then** "Mama♀ Lv. 30" and
  "Papa♂ Lv. 30"; a genderless Blob in day care 5, "Blob Lv. 30"; an
  empty place, an unset variable, no index, a wrong index, nothing.

Tests: `tests/party/daycare_test.gd::test_a_day_care_pokemon_named_by_a_text_its_species_gender_and_level`

### MSG-020 Another screen, or a game's own box, may show a message

- **Given** a screen `battle_message` extending the box, **when** a
  message asks it, **then** it shows there.
- **Given** a game's box naming its own nodes and keeping its layout,
  **when** a message is said, **then** it is written in the game's node,
  left where the scene put it.

Tests: `tests/dialogue/message_test.gd::test_another_screen_can_show_a_message`,
`tests/dialogue/message_test.gd::test_a_game_box_names_its_own_nodes_and_may_keep_its_layout`

### MSG-021 A message's font is its text's variation; the next message without it has the scene's back

- **Given** `font` "5", **when** it is said, **then** the text is
  `MessageText_5`; the next message's text has the box scene's own
  variation.

Tests: `tests/dialogue/message_test.gd::test_a_message_s_font_is_its_text_s_variation_the_next_without_it_the_scene_s`,
`tests/dialogue/message_test.gd::test_a_scene_s_own_text_variation_is_the_one_given_back`

### MSG-091 A speaker's window takes the frame the player picked, unless a message or the config gives it one

The player's (`Wildgrass.dialogue.style`), whatever frame the message
itself has (a sign's). First the message's `speaker_style`, then the
`dialogue` config's `speaker_style`, then `MessageSpeaker_<style>` of the
frame picked if the theme has it, else the box scene's own variation.

- **Given** the player's frame "gold" and a theme with
  `MessageSpeaker_gold`, **when** Alix speaks, **then** the speaker's
  window is that one, in a message of style "sign" too; with a
  `speaker_style` "plain", `MessageSpeaker_plain`, for that message alone.
- **Given** the player's frame "dark" the theme has no speaker's window
  for, or none picked, **then** the scene's own.
- **Given** the config's `speaker_style` "plain", **then**
  `MessageSpeaker_plain` whatever the player picked; a message's own wins.

Why: the reference keeps one skin for every speaker, so the name stays in
the first frame when the player picks another. Chosen 2026-12-22.

Tests: `tests/dialogue/speaker_frame_test.gd::test_the_speaker_s_window_follows_the_player_s_frame_a_message_s_own_wins`,
`tests/dialogue/speaker_frame_test.gd::test_a_frame_the_theme_has_no_speaker_s_window_for_leaves_the_scene_s`,
`tests/dialogue/speaker_frame_test.gd::test_the_config_s_frame_wins_over_the_player_s`

### MSG-022 A message holding a narrating tag shows no speaker

The next message shows its speaker again.

- **Given** Alix saying "You got a Potion![gift=potion]", `gift`
  narrating, **when** it shows, **then** no speaker shows; Alix's next
  line shows her name.

Tests: `tests/dialogue/message_extras_test.gd::test_a_message_holding_a_narrating_tag_shows_no_speaker`

### MSG-023 The next message's options add up, win over its own and go with it

A question takes them too. They are kept through a warp; a battle drops
them, its messages its own, as the reference's battle has its own message
window.

- **Given** `next_message({"style": "sign"})` then
  `next_message({"speaker_style": "gold"})`, **when** a message of style
  "own" is said, **then** it has the sign's frame and the gold speaker;
  the message after has the default ones.

- **Given** a sign's frame for the next message, **when** a warp comes
  first, **then** the message after it has the sign's frame; when a
  battle comes first, the default one.

Tests: `tests/dialogue/next_message_test.gd::test_the_next_message_s_options_add_up_win_over_its_own_and_go_with_it`,
`tests/dialogue/next_message_test.gd::test_a_question_takes_the_next_options_and_still_waits_for_its_answer`,
`tests/dialogue/next_message_test.gd::test_the_next_options_are_kept_through_a_warp_and_dropped_by_a_battle`

### MSG-024 A skipped message goes on once written, without the key or its arrow

A pause at its end is served first; its pages still wait for the key; a
hold asked on the way goes with it; a question still waits for its answer.

- **Given** "Got it![pause=0.5]" skipped, **when** it is written and the
  pause over, **then** it ends with no arrow shown; the next message
  waits for the key.

Tests: `tests/dialogue/next_message_test.gd::test_a_skipped_message_goes_on_once_written_without_the_key_or_its_arrow`,
`tests/dialogue/next_message_test.gd::test_a_skipped_message_goes_on_while_held_and_leaves_no_hold_behind`,
`tests/dialogue/next_message_test.gd::test_a_skipped_message_waits_for_the_key_between_its_pages`,
`tests/dialogue/next_message_test.gd::test_a_question_takes_the_next_options_and_still_waits_for_its_answer`

## Portraits, an inset, the money

### MSG-025 A portrait shows above the box, one picture or several

A texture or a file of the graphics folder; several side by side from the
frame's left, a copy of the portrait made once for each more.

- **Given** a list of three pictures, **when** the message shows,
  **then** three portraits stand side by side, 48 wide, `margin` apart.

Tests: `tests/dialogue/message_test.gd::test_a_portrait_shows_beside_the_box`,
`tests/dialogue/message_extras_test.gd::test_portraits_given_as_options_one_picture_or_a_list_of_several`

### MSG-026 Portraits named in the words add up, each at its x, opacity and mirror

`[portrait=name,x,opacity,mirror]`: its middle `x` from the left, or from
the right if negative; the next message shows its own only.

- **Given** "[portrait=ann,100,51,mirror][portrait=bob, -20]", **when**
  it shows, **then** Ann's middle is at 100, at opacity 51, turned; Bob's
  20 from the right.

Tests: `tests/dialogue/message_extras_test.gd::test_portraits_named_in_the_words_add_up_each_at_its_x_opacity_and_mirror`

### MSG-027 A portrait wrongly asked is logged, and what is right of it kept

- **Given** an opacity of 256, an x that is no number and no picture,
  **when** the message shows, **then** each is logged, its picture kept
  where it has one, a portrait without one left out.

Tests: `tests/dialogue/message_extras_test.gd::test_a_portrait_wrongly_asked_is_logged_and_left_out`

### MSG-028 An inset stands in the frame at the text's top left, the text beside it

The text's lines are counted at the width left; the next message without
it hides it and gives the text its own style back.

- **Given** a picture half the text's width, **when** a message shows
  it, **then** it stands at the text's corner and the text has more lines.

Tests: `tests/dialogue/message_extras_test.gd::test_an_inset_stands_in_the_frame_the_text_beside_it_then_goes`,
`tests/dialogue/message_extras_test.gd::test_an_inset_widens_the_text_s_own_style_its_scene_s_kept`

### MSG-029 An inset may be named in the words; one wrongly asked shows none

- **Given** "Library.[inset=city/library]", **when** it shows, **then**
  the library stands in the frame.
- **Given** an inset that is no picture, empty, or not found, **when**
  it is asked, **then** none shows.

Tests: `tests/dialogue/message_extras_test.gd::test_an_inset_named_in_the_words_and_one_wrongly_asked`

### MSG-030 A message asking the money shows it at the top right of the screen

Its words are written as the message opens; the next message without it
hides it.

- **Given** 1250 in the bag, **when** "Here.[money]" is said, **then** the
  money window shows "Money" and "$1,250" (TXT-019), `margin` from the top right.

Tests: `tests/dialogue/message_extras_test.gd::test_a_message_asking_the_money_shows_it_beside_the_box_written_as_it_opens`

## Fades

### MSG-031 As a conversation opens the box, the text and what is beside the frame fade in, the frame drawn at once

The speaker, the portraits (their opacity kept), the inset and the money
fade in; the choices, the number asked and the waiting arrow show at once;
the next messages of the conversation show at once.

- **Given** a fade-in of 0.2 seconds, **when** a message with a speaker
  opens the box, **then** after 0.05 the frame is drawn and the text and
  speaker are a quarter drawn.
- **Given** the same fade, **when** a question or a number opens the box,
  **then** after 0.05 the text is a quarter drawn, the choices, the arrow
  and the number whole.

Tests: `tests/dialogue/box_fades_test.gd::test_the_text_and_the_windows_beside_the_frame_appear_the_frame_at_once`,
`tests/dialogue/box_fades_test.gd::test_the_choices_the_number_and_the_arrow_show_at_once`,
`tests/dialogue/box_fades_test.gd::test_every_portrait_fades_in_its_opacity_kept`,
`tests/dialogue/message_extras_test.gd::test_the_money_fades_in_with_the_text`

### MSG-032 As a conversation ends, the box fades out while the player waits, `say()` already returned

A message said meanwhile brings it back at once; `close()` closes it at
once; a hold asked meanwhile holds nothing, as with a closed box.

- **Given** a fade-out of 0.1, **when** the last message is read,
  **then** `say()` returns, the box stays a screen until it is gone, then
  closes.

Tests: `tests/dialogue/box_fades_test.gd::test_the_box_goes_once_the_conversation_ends_the_player_waiting_meanwhile`,
`tests/dialogue/box_fades_test.gd::test_a_message_said_while_the_box_goes_brings_it_back_at_once`,
`tests/dialogue/box_fades_test.gd::test_a_box_closed_while_it_goes_closes_at_once`,
`tests/dialogue/box_fades_test.gd::test_a_hold_asked_while_the_box_goes_holds_nothing_as_a_closed_box`

### MSG-033 Without fades, the box shows and goes at once

- **Given** no fades, **when** a message opens and is read, **then**
  everything is drawn at once and the box is closed the next frame.

Tests: `tests/dialogue/box_fades_test.gd::test_without_fades_the_box_shows_and_goes_at_once`

## Tags

### MSG-034 `[pause]` stops writing for its seconds; `[wait]` until the key

- **Given** "ab[pause=0.5]cd" at 10 letters a second, **when** it is
  written, **then** "ab" stays half a second before "c".
- **Given** "ab[wait]cd", **when** it is written, **then** "ab" stays,
  its arrow shown, until the key.

Tests: `tests/dialogue/message_test.gd::test_pause_stops_writing_for_its_seconds`,
`tests/dialogue/message_test.gd::test_wait_stops_writing_until_the_key`

### MSG-035 `[speed=2]` multiplies the pace; `[speed]` alone brings it back

- **Given** "ab[speed=2]cdef[speed]gh" at 10 a second, **when** it is
  written, **then** "cdef" comes at 20 a second, "gh" at 10.

Tests: `tests/dialogue/message_test.gd::test_speed_changes_the_pace_and_alone_brings_it_back`

### MSG-036 `[speed=10/s]` writes at 10 letters a second whatever the player's pace

`[speed=0/s]` and `[speed]` give the player's pace back; the next message
starts at it.

- **Given** a player's pace of 40, then of 80, **when**
  "ab[speed=10/s]cdef" is written, **then** "cdef" comes at 10 a second
  both times.

Tests: `tests/dialogue/message_test.gd::test_speed_in_letters_a_second_holds_whatever_the_player_s_pace`,
`tests/dialogue/message_test.gd::test_a_speed_of_none_a_second_is_the_player_s_pace`,
`tests/dialogue/message_test.gd::test_the_next_message_starts_at_the_player_s_pace`

Why: Studio's projects slow a line on purpose (a tongue twister) at a
speed of their own, whatever the player chose; a factor of the player's
pace could not say it.

### MSG-037 Every tag runs once, in order, however the text is shown

The key while writing shows the text up to the next `[wait]`, running the
tags on the way and skipping the pauses.

- **Given** "a[gift=potion*3]b[pause=5]c[mark=x]d[wait]e[gift=ball]",
  **when** the key is pressed, **then** "abcd" shows, `gift` and `mark`
  run once each; `gift=ball` runs once "e" is written.

Tests: `tests/dialogue/message_test.gd::test_every_tag_runs_once_in_order_however_the_text_is_shown`

### MSG-038 A tag returning a signal holds writing until it comes; the key does nothing meanwhile

So does `hold_until()` asked while a message is under way.

- **Given** "a[fanfare]b", `fanfare` returning a signal, **when** the key
  is pressed, **then** "a" stays until the signal, then "b" is written.

Tests: `tests/dialogue/message_test.gd::test_a_tag_returning_a_signal_holds_writing_and_the_key_does_nothing`,
`tests/dialogue/box_fades_test.gd::test_a_hold_asked_while_a_message_is_under_way_still_holds_it`

### MSG-082 The arrow shows only once the key can take the message on; a key that does nothing makes no sound

A message held (`hold_until()`, an item's jingle), locked, going on by
itself (`auto`, `skip`) or whose writing waits for a tag shows no arrow, on
its last page, a page written or a `[wait]`; the arrow shows as the hold
ends. The key pressed meanwhile is taken quietly (`take_quietly()`), still
kept from the map; one that finishes the writing or takes the message on
keeps its sound. The box's `confirm()` says whether the key did something.

Why: an arrow over a message the key cannot pass, and a click sound for
nothing, tell the player to press when pressing does nothing.

- **Given** "Got it!" held by a jingle, **when** the key finishes writing
  it, then is pressed again, **then** no arrow shows, the first key has its
  sound, the second none; the jingle over, the arrow shows and the key
  ends the message with its sound.
- **Given** a held message with a page break and a `[wait]`, **when** each
  is reached, **then** no arrow until the hold ends.
- **Given** a message `auto`, **when** it is written, **then** no arrow,
  the key still ending it with its sound.
- **Given** a message locked, or writing waiting for a tag, **when** the
  key is pressed, **then** no arrow, no sound.

Tests: `tests/dialogue/held_message_test.gd::test_a_held_message_shows_its_marker_and_takes_the_key_once_the_hold_ends`,
`tests/dialogue/held_message_test.gd::test_a_held_message_s_page_and_wait_tag_show_no_marker_until_the_hold_ends`,
`tests/dialogue/held_message_test.gd::test_a_message_going_on_by_itself_shows_no_marker_yet_the_key_still_takes_it`,
`tests/dialogue/held_message_test.gd::test_a_locked_message_shows_no_marker_and_its_key_is_quiet`,
`tests/dialogue/held_message_test.gd::test_writing_waiting_for_a_tag_takes_the_key_quietly`,
`tests/dialogue/held_message_test.gd::test_a_held_box_closing_leaves_no_hold_behind`

### MSG-039 A game adds its own tags, never one of Godot's BBCode, the engine's, or one taken

- **Given** a game adding `color`, `pause`, `picture`, then `gift`
  twice, **when** each is added, **then** only the first `gift` is taken,
  the others logged.

Tests: `tests/dialogue/message_test.gd::test_a_game_cannot_take_a_bbcode_or_engine_tag_or_one_taken`,
`tests/dialogue/message_hung_pictures_test.gd::test_a_game_cannot_take_the_picture_tag`

### MSG-040 An unknown tag is shown and logged; Godot's BBCode works

- **Given** "a[nope]b [color=red]c[/color]", **when** it is written,
  **then** "a[nope]b c" shows and `[nope]` is logged.

Tests: `tests/dialogue/message_test.gd::test_an_unknown_tag_is_shown_and_logged_and_bbcode_works`

## Pictures in a line

### MSG-041 A picture in a line leaves the lines where the text puts them

`[picture=name,dx,dy]` is drawn whole from its line's top, moved `dx`,
`dy`, as wide as itself, over the lines below if taller.

- **Given** a 32-pixel icon before a line, **when** the message shows,
  **then** each line has the offset and height it has without the icon.

Tests: `tests/dialogue/message_hung_pictures_test.gd::test_a_tall_picture_in_a_line_keeps_the_line_s_height_one_character_more`,
`tests/dialogue/message_hung_pictures_test.gd::test_a_picture_is_as_wide_as_itself_one_pixel_tall_drawn_whole_from_its_place`,
`tests/dialogue/message_hung_pictures_test.gd::test_the_label_finds_each_picture_while_its_message_shows_then_lets_it_go`

Why: Godot's `[img]` makes its line as tall as the picture; Studio's
projects hang an icon over a line the text leaves room under, as the
reference draws it.

### MSG-042 Writing reaches a picture as one letter

- **Given** "AB[picture=keys]C[wait]D", **when** it is written, **then**
  the `[wait]` comes after four letters.

Tests: `tests/dialogue/message_hung_pictures_test.gd::test_writing_reaches_a_picture_as_one_character_the_tags_after_it_in_place`

### MSG-043 A picture not found is left out and reported once

- **Given** a picture named twice that is not there, **when** the message
  shows, **then** "ABC" shows and one missing asset is reported.

Tests: `tests/dialogue/message_hung_pictures_test.gd::test_a_picture_not_found_is_left_out_and_reported_once`

## Questions

### MSG-044 The choices appear once the question is written, the default selected

They are translated.

- **Given** "Apple", "Pear", "Plum", the default 1, in French, **when**
  the question is written, **then** "Pomme", "Pear", "Plum" show, "Pear"
  selected.

Tests: `tests/dialogue/question_test.gd::test_choices_appear_once_the_question_is_written_with_the_default_selected`

### MSG-045 Up and down move round the choices; confirm takes one

- **Given** three choices, **when** up, down, down, then confirm, **then**
  the selection went 2, 0, 1, and 1 is answered.

Tests: `tests/dialogue/question_test.gd::test_up_and_down_move_round_and_confirm_takes_the_choice`

### MSG-046 Cancel answers the last choice, unless told another, none, or an answer of its own

`cancel` -1: cancel does nothing; the number of choices: an answer one
past them.

- **Given** three choices, **when** cancel is pressed, **then** 2 is
  answered; with `cancel` 0, 0; with -1, nothing and the choices stay.
- **Given** two choices and `cancel` 2, **when** cancel is pressed,
  **then** 2 is answered.

Tests: `tests/dialogue/question_test.gd::test_cancel_answers_the_last_choice_unless_told_otherwise`,
`tests/dialogue/question_test.gd::test_cancel_may_be_an_answer_of_its_own_one_past_the_choices`

### MSG-047 `confirm()` asks Yes or No, cancel being No

- **Given** "Save?", **when** cancel is pressed, **then** it answers
  false; confirm on "Yes" answers true.

Tests: `tests/dialogue/question_test.gd::test_confirm_answers_true_for_yes_and_cancel_is_no`

### MSG-048 A disabled choice is shown, never taken

- **Given** "Ball" disabled, **when** it is confirmed, **then** nothing is
  answered and `choice_refused` says it.

Tests: `tests/dialogue/question_test.gd::test_a_disabled_choice_is_shown_but_never_taken`

### MSG-083 A choice's tags are read, not shown; the colour its first `[color]` gives is the whole choice's

A choice's words are BBCode, as a message's: `[lb]` writes a bracket, the
tags themselves are not shown. The first `[color]` colours the whole
choice, every state but the disabled one; a colour that is not one is
left out.

Why: a `Button` does not draw BBCode; the reference colours a choice as a
whole (its `\c[n]`), which the importer writes as `[color]`.

- **Given** "[color=#e00808]Red[/color] or not", "[lb]no_shadow]",
  "[b]Plain[/b]", **when** the choices show, **then** they read "Red or
  not" in red, "[no_shadow]" and "Plain" in the theme's colour.

Tests: `tests/dialogue/question_test.gd::test_a_choice_s_tags_are_read_its_colour_the_whole_choice_s`

### MSG-049 Only the config's actions move the selection; the mouse picks a choice

The choices take no keyboard focus.

- **Given** `down` set to `ui_page_down`, **when** `ui_down` is pressed,
  **then** nothing moves; `ui_page_down` moves.
- **Given** two choices, **when** the second is clicked, **then** 1 is
  answered.

Tests: `tests/dialogue/question_test.gd::test_only_the_actions_of_the_config_move_the_selection`,
`tests/dialogue/question_test.gd::test_the_mouse_takes_a_choice`

### MSG-086 Hover selects a choice; the wheel goes round them; the right button is the cancel answer

Only a move of the pointer selects, while choosing; the choice's click
stays its own (MSG-049), one answer. The wheel and the right button come
from anywhere, as the up, down and cancel keys.

- **Given** three choices, **when** the pointer moves onto the third,
  **then** it is selected, with the cursor sound; moved again on it,
  nothing more; a click on the second answers 1.
- **Given** three choices, cancel 2, **when** the wheel turns up, **then**
  the third is selected; down twice, the second; the right button answers
  2.
- **Given** no cancel answer, **when** the right button is pressed,
  **then** still choosing.
- **Given** the question still written, **when** the pointer moves onto a
  choice, **then** nothing is selected.

Tests: `tests/dialogue/message_pointer_test.gd::test_hover_selects_the_choice_under_it_a_click_answers_it_once`,
`tests/dialogue/message_pointer_test.gd::test_the_wheel_goes_round_the_choices_the_right_button_is_the_cancel_answer`,
`tests/dialogue/message_pointer_test.gd::test_with_no_cancel_answer_the_right_button_answers_nothing`,
`tests/dialogue/message_pointer_test.gd::test_hover_while_writing_selects_nothing`

Why: the reference's window of choices: hover and the wheel move its
cursor, a right click cancels a question that may be cancelled.

### MSG-050 A long list shows `max_choices` at most, scrolls with the selection, and never leaves the screen

- **Given** five choices and `max_choices` 3, **when** down is pressed
  three times, **then** "B C D" show.
- **Given** ten choices, **when** asked at the bottom or the top,
  **then** the list stays on the screen.

Tests: `tests/dialogue/question_test.gd::test_a_long_list_scrolls_keeping_the_selection_in_view`,
`tests/dialogue/question_test.gd::test_choices_never_leave_the_screen`

### MSG-051 The choices sit against the frame's right edge, on its outer side, `beside_gap` apart

- **Given** a question at the top, **when** its choices show, **then**
  they stand below the frame, right edges aligned.

Tests: `tests/dialogue/question_test.gd::test_choices_sit_against_the_frame_right_edge_on_its_outer_side`,
`tests/dialogue/question_test.gd::test_a_gap_set_on_the_box_parts_its_choices_from_the_frame`

### MSG-084 While `choices_on_top` holds, the choices stand at the screen's top left

The dialogue config's `choices_on_top`, a story condition, puts a
question's choices at the screen's top left corner, the box's `margin` in,
instead of beside the frame; empty, never. Studio's layer names its switch
26, as the reference.

- **Given** `choices_on_top` "up_there", **when** a question shows with
  the flag on, **then** its choices stand at (margin, margin); with it off,
  against the frame.
- **Given** Studio's layer installed, **then** `choices_on_top` is
  "switch_26".

Tests: `tests/dialogue/question_test.gd::test_while_choices_on_top_holds_the_choices_stand_at_the_top_left`,
`tests/studio/choices_look_test.gd::test_studio_s_choices_stand_on_top_while_switch_26_is_on`

### MSG-052 A question cut short, or whose box cannot open, answers its cancel

- **Given** a question waiting, **when** `close()` is called, **then** it
  answers its cancel (-1 if none).
- **Given** an unknown screen, **when** the question is asked, **then**
  it answers its cancel and the screen is logged.

Tests: `tests/dialogue/question_test.gd::test_a_question_cut_short_answers_its_cancel`,
`tests/dialogue/question_test.gd::test_a_question_whose_box_cannot_open_answers_its_cancel`

### MSG-053 A wrong question is logged: no choices answer -1, a wrong default or cancel is replaced

- **Given** `default` 5 and `cancel` 7 for two choices, **when** asked,
  **then** both are logged, the first choice selected, the last the cancel.

Tests: `tests/dialogue/question_test.gd::test_wrong_questions_are_logged`

### MSG-054 A game's box may frame its choices and point at the selected one

- **Given** a box with its choices in a frame and a cursor, **when** the
  selection moves, **then** the cursor stands at its left; both hide once
  answered.

Tests: `tests/dialogue/question_test.gd::test_a_game_s_box_frames_its_choices_and_points_at_the_selected_one`

## Numbers

### MSG-055 A number is asked once written: up and down by one, left and right by ten, round its range

- **Given** 1 to 12 from 3, **when** up, right, down, down, left, then
  confirm, **then** it goes 4, 2, 12, 2 and answers 2.

Tests: `tests/dialogue/message_extras_test.gd::test_a_number_is_asked_once_written_and_moves_round_its_range`

### MSG-056 A number cancelled or cut short gives null; one that cannot be cancelled waits for confirm

- **Given** `can_cancel` false, **when** cancel is pressed, **then**
  nothing is answered; confirm answers the number.

Tests: `tests/dialogue/message_extras_test.gd::test_a_number_cancelled_or_cut_short_gives_null`,
`tests/dialogue/message_extras_test.gd::test_a_number_that_cannot_be_cancelled_waits_for_confirm`

### MSG-057 The number sits against the frame; a range upside down is logged and becomes its lowest

- **Given** `min` 4 and `max` 2, **when** asked, **then** 4 shows above
  the frame's right edge and the range is logged.

Tests: `tests/dialogue/message_extras_test.gd::test_the_number_sits_against_the_frame_and_a_bad_range_is_logged`

### MSG-058 A number a digit at a time: its highest's places, the units first, held in its range

Left and right choose a place; up and down add or take one of it,
repeating while held; left and right do not repeat; the number never
wraps.

- **Given** up to 250 at 18, **when** the hundreds go up three times,
  **then** it shows 118, 218, then 250, not more.
- **Given** up to 1234, then up to 99, **when** each is asked, **then**
  four places, then two, the units chosen.

Tests: `tests/dialogue/message_extras_test.gd::test_a_number_by_digit_moves_its_chosen_place_and_holds_within_its_range`,
`tests/dialogue/message_extras_test.gd::test_a_number_by_digit_has_its_highest_s_places_its_cells_kept_in_the_box`,
`tests/dialogue/message_extras_test.gd::test_a_number_by_digit_repeats_up_and_down_held_not_left_and_right`

### MSG-059 A number a digit at a time that cannot be cancelled goes back to its default on cancel

One that can gives null.

- **Given** 14 entered from 4, `can_cancel` false, **when** cancel is
  pressed, **then** it shows 04 and still waits.

Tests: `tests/dialogue/message_extras_test.gd::test_a_number_by_digit_cancelled_gives_null_or_goes_back_to_its_default`

Why: the reference's number input puts its starting number back on
cancel; an event's number keeps that.

### MSG-087 The wheel changes a number; a click on the box or the number gives it; the right button cancels it

- **Given** a number from 1 to 9, **when** the wheel turns up twice and the
  frame is clicked, **then** 3 is given, with the confirm sound.
- **Given** a number asked, **when** the number is clicked, **then** 1 is
  given; asked again, the right button gives null.

Tests: `tests/dialogue/message_pointer_test.gd::test_the_wheel_changes_a_number_a_click_on_the_box_gives_it`,
`tests/dialogue/message_pointer_test.gd::test_a_click_on_the_number_gives_it_the_right_button_cancels_it`

Why: the reference confirms its number at a click inside the window; the
wheel and the right button are the owner's rule, the same everywhere.

### MSG-060 A range going below 0 is entered whole, not a digit at a time

- **Given** -5 to 5 a digit at a time, **when** asked, **then** "-5"
  shows whole and it is logged.

Tests: `tests/dialogue/message_extras_test.gd::test_a_number_by_digit_below_0_is_entered_whole_and_logged`

### MSG-080 A number's cost stands at its right, as money, written again as the number moves

`ask_number()`'s option `cost`: the box's `Cost` shows the number × the
cost in `money_amount_text`'s words, against the frame's right edge, the
number at its left. A number without a cost shows none.

- **Given** 1 to 20 with a cost of 200, **when** it is asked, **then**
  "$200" shows; four ups later, "$1,000".
- **Given** then a number without a cost, **then** no cost shows and the
  number is against the frame again.

Tests: `tests/dialogue/message_extras_test.gd::test_a_number_s_cost_stands_at_its_right_as_money_written_again_as_it_moves`

Why: a shop asks how many with what they cost, as the reference's.

## Held keys

### MSG-061 A held key goes again after `repeat_delay`, then every `repeat_interval`, on any screen

- **Given** down held in the menu, **when** 0.35 seconds pass, then 0.11,
  **then** the selection moves once more each time, and stops once
  released.

Tests: `tests/dialogue/held_keys_test.gd::test_a_held_key_goes_again_after_the_delay_then_at_its_pace_until_released`

### MSG-062 A key held before the screen opened, or while another is on top, does not go again

- **Given** down held as the menu opens, **when** a second passes,
  **then** the selection has not moved.

Tests: `tests/dialogue/held_keys_test.gd::test_a_key_held_before_the_screen_opened_or_on_another_screen_does_not_go_again`

### MSG-063 A screen may keep a key from repeating

- **Given** right held in the bag, **when** two seconds pass, **then**
  it turned one pocket only.

Tests: `tests/dialogue/held_keys_test.gd::test_a_screen_keeps_a_key_from_repeating_the_bag_its_pockets`

### MSG-085 A screen may pace a held key its own way

A screen's `_repeat_pace(key)` gives the seconds before the key goes
again and between two; zero leaves the config's.

- **Given** a screen pacing down at 0.2 then 0.05 s, **when** down is
  held, **then** it goes again at 0.2 s, then every 0.05 s; up, held
  there, at the config's 0.35 and 0.11.

Tests: `tests/dialogue/held_keys_test.gd::test_a_screen_may_pace_a_held_key_its_own_way_the_others_at_the_config_s`

### MSG-064 The config says which keys repeat, and the game's colours by number

An unknown key, a negative delay, an interval not positive, a colour that
is none: logged and replaced (a colour by white).

- **Given** `repeating` ["up", "jump"] and colours ["#ff0000", "red-ish"],
  **when** the config is read, **then** only up repeats and the colours
  are red and white.

Tests: `tests/dialogue/held_keys_test.gd::test_the_config_says_which_keys_repeat_and_refuses_what_it_cannot_use`

## Talking to what the player faces

### MSG-065 The action key reads the sign faced, in the sign's frame; the player waits

- **Given** a sign above the player, **when** the key is pressed,
  **then** its text shows in `MessageFrame_sign` and the player cannot
  walk.

Tests: `tests/dialogue/interaction_test.gd::test_interact_reads_the_sign_faced_and_the_player_waits`

### MSG-066 The key that ends a message never reads it again

- **Given** a sign's message, **when** the key closes it, **then** the
  box opened once.

Tests: `tests/dialogue/interaction_test.gd::test_the_key_that_ends_a_message_does_not_read_it_again`

### MSG-067 A sign ends when the player walks away, and the player walks on

- **Given** a sign read, **when** down is pressed, **then** the box closes
  and the player walks down.

Tests: `tests/dialogue/interaction_test.gd::test_a_sign_ends_when_the_player_walks_away`

### MSG-068 What is talked to is found on the player's level, within its sides and size

One inside a walker is that walker, on its level.

- **Given** a sign readable from below only, **when** the player faces it
  from another side, **then** nothing is read.
- **Given** a thing two cells wide on level 1, **when** the player on
  level 0 faces it, **then** nothing; on level 0, it is met.

Tests: `tests/dialogue/interaction_test.gd::test_sides_limit_where_it_is_read_from`,
`tests/dialogue/interaction_test.gd::test_an_interactable_covers_its_size_on_its_level`,
`tests/dialogue/interaction_test.gd::test_one_inside_a_walker_is_that_walker_on_its_level`

### MSG-069 A counter reaches the cell beyond it; something on the counter comes first

- **Given** a sign behind a counter, **when** the player faces the
  counter, **then** the sign is read; with a wall in place of the
  counter, nothing.

Tests: `tests/dialogue/interaction_test.gd::test_a_counter_reaches_the_cell_beyond_and_a_wall_does_not`,
`tests/dialogue/interaction_test.gd::test_the_cells_faced_are_the_one_in_front_and_past_a_counter_the_one_past`

### MSG-070 A tile's message is said, whatever the level

- **Given** a bookshelf tile saying "Full of books.", **when** the player
  faces it on level 0 or 1, **then** it is said.

Tests: `tests/dialogue/interaction_test.gd::test_a_tile_message_is_said_whatever_the_level`

### MSG-071 The `interact` hook runs last, told whether something answered

- **Given** a hook, **when** the player faces nothing, then a sign,
  **then** it is told false, then true.

Tests: `tests/dialogue/interaction_test.gd::test_the_interact_hook_runs_last_with_what_was_handled`

### MSG-072 The player waits until the interaction ends, its target goes or the map changes; a seam keeps it waiting

- **Given** an interaction that waits, **when** its target is freed, or
  the player warps, **then** the player is free; **when** the player
  crosses into a linked map, **then** it still waits.

Tests: `tests/dialogue/interaction_test.gd::test_the_player_waits_until_the_interaction_ends_its_target_goes_or_the_map_changes`,
`tests/dialogue/interaction_test.gd::test_a_hold_keeps_its_owner_weakly_and_ends_when_it_goes`,
`tests/dialogue/interaction_test.gd::test_crossing_a_seam_keeps_the_player_waiting`

## The events' messages

### MSG-073 The text options move the events' messages

See EVT-035.

### MSG-074 A message style dresses every next event's message until emptied

A message without its frame shows none; an empty style gives the player's
frame back.

- **Given** the player's frame `m_3`, **when** a list sets `m_22`, says
  two messages, hides the frame for one, then empties the style, **then**
  they show in `m_22`, `m_22`, none, `m_3`.

Tests: `tests/events/messages_test.gd::test_a_message_style_dresses_every_next_message_until_emptied`

### MSG-075 A message window dresses the next event's message alone

It waits while another message is under way.

- **Given** a window `m_18`, skipped, **when** two messages follow,
  **then** the first is in `m_18` and skipped, the second in the
  player's frame.

Tests: `tests/events/messages_test.gd::test_a_message_window_dresses_the_next_message_alone_none_without_its_frame`,
`tests/events/messages_test.gd::test_a_message_window_waits_while_another_message_is_under_way`

### MSG-076 A message font writes every next event's message until reset

The events' message options carry it to a question asked with them.
Stopping the events' lists drops it; a game loaded has none (MSG-077).

- **Given** font 5 set, **when** two messages then a reset then one more
  are said, **then** the first two are in font 5, the third in the
  text's own.

Tests: `tests/studio/script_context_message_font_test.gd::test_the_font_holds_for_the_next_messages_until_reset`,
`tests/studio/script_context_message_font_test.gd::test_a_question_in_between_is_written_in_the_font`,
`tests/studio/script_context_message_font_test.gd::test_a_new_game_or_a_game_loaded_drops_the_font`

### MSG-077 A saved game keeps where and how the events' messages show, not their font

Its `messages` part keeps the place, the frame shown or not, and the
style.

- **Given** messages at the top, no frame, style `m_22`, font 5, **when**
  the game is saved and loaded, **then** they are at the top, with no
  frame, in `m_22`, in the text's own font.

Tests: `tests/save/saved_messages_test.gd::test_a_game_loaded_shows_its_messages_where_and_as_saved_but_not_its_font`

Why: the reference keeps the text options and its frame until changed in
its saved system; it keeps a message font on its window, not in the save.

### MSG-078 A new game, a reset or a save without them give the bottom and the player's frame

A place not known gives the bottom.

- **Given** messages at the top in `m_22`, **when** a new game starts,
  **then** they are at the bottom, framed, in the player's frame.

Tests: `tests/save/saved_messages_test.gd::test_a_new_game_or_a_reset_puts_them_back_at_the_bottom_with_the_player_s_frame`,
`tests/save/saved_messages_test.gd::test_a_save_without_them_or_with_a_place_not_known_gives_the_bottom`

## Names in a message

### MSG-079 `{party:n}` is the name of the party's n-th Pokémon, nothing without one

Its nickname, else its species' name.

- **Given** Zap the Pichu and an Eevee, **when** "{party:1}, {party:2};
  [{party:3}]" is filled, **then** "Zap, Eevee; []".

Tests: `tests/party/party_test.gd::test_a_text_s_party_placeholder_is_a_pokemon_s_name_empty_without_one`

## Accents

### MSG-092 A capital's accent shows whole on every line, the first shown too

Many pixel fonts give a height their accented capitals rise above. The text
is cut a third of its size above its top, and stands where it did.

- **Given** a text of size 13, **when** its first line shows, **then** 5
  pixels above it are drawn too; the same once scrolled.
- **Given** lines that overlap, **when** scrolled, **then** nothing above the
  first line shown: the end of the line before it would show.

Tests: `tests/dialogue/message_accents_test.gd::test_the_first_line_shown_has_a_third_of_its_size_above_it_for_accents`,
`tests/dialogue/message_accents_test.gd::test_lines_that_overlap_have_no_room_above_once_scrolled`,
`tests/dialogue/message_accents_test.gd::test_the_box_makes_the_room_each_time_its_text_is_drawn_the_text_not_moved`
