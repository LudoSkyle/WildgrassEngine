# The PC

This page states what the engine does for the PC's box screen and the
items kept at the PC today, and why where it differs from the reference.
How to use them: the wiki's [Use the PC](../wiki/Use-the-PC.md) and
[Store items at the PC](../wiki/Store-items-at-the-PC.md). The boxes themselves, their places,
names and wallpapers, are on the [Boxes](boxes.md) page.

## Opening it

### PCS-001 The `boxes` screen opens on the current box, the PC's sounds as it opens and closes

The cursor starts on the box's first place, choosing one Pokémon at a time
in the Pokémon view. The audio role `pc_on` plays as it opens, `pc_off` as
it closes; the cancel key that leaves plays nothing of its own.

- **Given** the current box 3, **when** the screen opens, **then** box 3
  shows, its name and wallpaper, the cursor on its first place, and
  `pc_on` plays.
- **Given** the screen open, **when** cancel is pressed, **then** it
  closes, `pc_off` the only sound.

Tests: `tests/party/boxes_screen_test.gd::test_the_box_shown_is_the_current_one_its_places_the_party_s_its_name_and_wallpaper`, `tests/party/boxes_screen_test.gd::test_it_opens_and_closes_with_the_pc_s_sounds_cancel_silent`

### PCS-002 An event's PC opens the box screen, the list waiting until it closes

- **Given** an event running `WgEventBoxes` then a switch, **when** it
  runs, **then** the box screen opens, and the switch is set only once it
  closes.

Tests: `tests/party/boxes_screen_test.gd::test_an_event_s_pc_opens_the_boxes_the_list_waiting_until_they_close`

### PCS-003 Without its services, the screen closes at once

- **Given** no boxes service, **when** the screen opens, **then** it is
  closed.

Tests: `tests/party/boxes_screen_test.gd::test_without_its_services_it_closes_at_once`

## The places

### PCS-004 The box's places and the party's are made once; a box shown fills them again

A box shows as many places as the `boxes` config's `size`, `columns` to a
row; the party as many as the `party` config's `size`, in two staggered
columns. A place shows its Pokémon's icon, and a mark when it holds an
item.

- **Given** the screen open, **when** another box is shown, **then** its
  Pokémon show in the same places.

Tests: `tests/party/boxes_screen_test.gd::test_its_places_are_made_once_a_box_shown_fills_them_again`, `tests/party/boxes_screen_test.gd::test_the_box_shown_is_the_current_one_its_places_the_party_s_its_name_and_wallpaper`

Why: the reference builds every sprite again at each opening and every
icon at each box change. Made as it opens, they fit in a frame: on a full
box and a full party, the screens prepared as the game starts, the screen
opens in 3 to 4 ms and changes box in 3 to 6 ms, the first time too, their
icons read ahead (PCS-033; measured headless, the Sample's 808 species,
without the drawing). A place marks a held item without text, which took
three times as long to enter the screen.

### PCS-005 A place's icon moves as on the party screen; an egg's and an empty place's do not

- **Given** a healthy Pokémon, an egg and an empty place, **when** shown,
  **then** only the Pokémon's icon moves, drawing after drawing.

Tests: `tests/party/boxes_screen_test.gd::test_a_box_place_s_icon_moves_unless_it_is_an_egg_or_empty`

Why: Better than the reference, whose icons never move (their update is
never called).

### PCS-033 The icons of the party and of the boxes about to show are read ahead, in a thread

The party's icons are asked for as a game is loaded and as a Pokémon joins
it; a Pokémon stored has its own asked for. The Pokémon of the current box
and of the boxes either side of it, wrapping, are made in the frames after
the box changes or the game is loaded, 2 ms a frame at most, and their
icons asked for; then those of the battle box shown last and of the
battle boxes either side of it, the same. Each form's icon is asked once,
the one the Pokémon shows: shiny, female, or an egg's.

- **Given** a game of four boxes saved on box 1, **when** it is loaded,
  **then** nothing is made at once; frame after frame, the Pokémon of box
  1, then box 2, then box 4 are made, box 3's never, each form's icon
  asked once.
- **Given** box 3 shown, **when** a frame comes, **then** the Pokémon of
  boxes 2, 3 and 4 are made, a place emptied meanwhile skipped.
- **Given** four battle boxes saved on the first, **when** the game is
  loaded, **then** after the box's, the Pokémon of battle boxes 1, 2 and
  4 are made; battle box 3 shown, those of 3, 4 and 2 are listed.
- **Given** a Pokémon stored, one added to the party, or a party loaded,
  **then** its icon is asked for.
- **Given** an icon being read in a thread, **when** it is read,
  **then** the Pokémon shows that one.

Tests: `tests/party/pictures_ahead_test.gd::test_the_current_box_and_those_beside_it_are_made_after_a_frame_s_budget_at_a_time`, `tests/party/pictures_ahead_test.gd::test_a_box_changed_lists_its_places_in_place_of_the_others_an_empty_one_skipped`, `tests/party/pictures_ahead_test.gd::test_one_box_or_two_are_listed_once_each`, `tests/party/pictures_ahead_test.gd::test_without_a_fetcher_nothing_is_made_ahead`, `tests/party/pictures_ahead_test.gd::test_a_pokemon_stored_added_to_the_party_or_restored_with_it_has_its_icon_asked_for`, `tests/party/pictures_ahead_test.gd::test_a_form_s_picture_is_asked_once_as_picture_would_show_it_and_kept_once_given`, `tests/party/pictures_ahead_test.gd::test_a_picture_the_fetcher_refuses_is_asked_again_next_time`, `tests/party/pictures_ahead_test.gd::test_an_egg_asks_for_its_form_s_egg_picture_only_one_unbound_for_none`, `tests/party/pictures_ahead_test.gd::test_an_icon_read_in_a_thread_is_the_one_shown_once_read`, `tests/party/pictures_ahead_test.gd::test_the_battle_box_shown_and_those_beside_it_are_made_after_the_boxes`, `tests/core/wildgrass_test.gd::test_the_party_and_the_boxes_ask_the_data_for_icons_and_the_boxes_prepare_each_frame`

Why: read as they showed, the icons of a box and a party never seen made
the first opening after a load take 76 to 100 ms, five frames or six lost. Making
thirty stored Pokémon from their saved data takes 2 to 10 ms, too much for
the frame a box changes, a catch, or a battle: it is spread over frames.

## Moving around

### PCS-006 In the box, left and right step, past an edge into the party's nearer column, and back to the row left

The party's row reached is the one before the box row's middle, as the
reference's.

- **Given** the cursor on a box row's last place, **when** right is
  pressed, **then** it goes to the party's left column; from the party's
  right column, right goes back to that row's first place.
- **Given** the cursor on a row's first place, **when** left is pressed,
  **then** it goes to the party's right column; from its left column, left
  goes back to that row's last place.

Tests: `tests/party/boxes_screen_test.gd::test_the_cursor_steps_through_the_box_into_the_party_s_nearer_column_and_back`

### PCS-007 Down wraps to the box's top row, up from it reaches the box's name; the party wraps; no key repeats

- **Given** the cursor on the box's last row, **when** down is pressed,
  **then** it goes to the top row's place in that column.
- **Given** the cursor on the top row, **when** up is pressed, **then** it
  goes to the box's name; up again, to the last row; down, back to the
  place it left.
- **Given** the cursor in the party, **when** up or down is pressed,
  **then** it goes a place of its column up or down, wrapping.

Tests: `tests/party/boxes_screen_test.gd::test_down_wraps_up_from_the_top_row_reaches_the_name_the_party_wraps`, `tests/party/boxes_screen_test.gd::test_a_box_of_another_size_steps_the_same_way`

### PCS-008 On the box's name, left and right change the box shown, which becomes the current box

- **Given** the cursor on the first box's name, **when** left is pressed,
  **then** the last box shows and is the current box, its index written to
  the story value the `boxes` config names.

Tests: `tests/party/boxes_screen_test.gd::test_on_the_name_left_and_right_change_the_current_box_wrapping`

Why: Better than the reference: its current box variable is not updated
by browsing; events reading it see the box shown here.

## A Pokémon's choices

### PCS-009 Confirm on a Pokémon asks what to do with it; on an empty place, the buzzer

Move, Summary (once a summary screen is there), Give, Take (with an item
held), Release (in a box, while the party has an able Pokémon). The cancel
key answers none.

- **Given** a box's Pokémon holding an item and an able party, **when**
  confirm is pressed, **then** "What to do with Ralts?" asks Move, Give,
  Take, Release.
- **Given** a party's Pokémon, **then** no Release; **given** no able
  Pokémon in the party, **then** no Release in a box either.
- **Given** an empty place, **when** confirm is pressed, **then** the
  buzzer plays and nothing is asked.

Tests: `tests/party/boxes_screen_test.gd::test_a_pokemon_s_choices_release_only_in_a_box_while_the_party_has_an_able_one`, `tests/party/boxes_screen_test.gd::test_confirm_on_an_empty_place_buzzes`

Why: the reference greys a choice that can't be taken; the engine leaves
it out, as on its party screen. A look may grey them instead (PCS-041).

### PCS-010 The summary browses the box's Pokémon, or the party

- **Given** a box holding two Pokémon, **when** the second's summary is
  chosen, **then** it shows, the two to browse.

Tests: `tests/party/boxes_screen_test.gd::test_the_summary_browses_the_box_s_pokemon_or_the_party`

### PCS-011 Give and Take work on a box's Pokémon as on the party screen; an egg holds nothing

- **Given** a box's Pokémon holding a Potion, **when** an Oran Berry is
  given from the bag's hold pockets, **then** the Potion goes back to the
  bag; Take puts the Berry back in the bag.
- **Given** an egg, **when** Give is chosen, **then** "An Egg cannot hold
  an item." and nothing is given.
- **Given** a Pokémon holding an Oran Berry, **when** the bag is left
  without an item, or the Oran Berry chosen again, or no bag screen opens,
  **then** nothing changes and nothing is said; **given** an item the bag
  cannot take, **when** Take is chosen, **then** the buzzer, the item kept.

Tests: `tests/party/boxes_screen_test.gd::test_give_and_take_work_on_a_box_s_pokemon_an_egg_holds_nothing`,
`tests/party/boxes_screen_test.gd::test_an_item_given_or_taken_that_cannot_be_changes_nothing`

### PCS-012 Release asks, then says goodbye; the Pokémon and its item are gone

- **Given** a box's Pokémon holding an item, **when** Release is chosen
  and the question answered no, **then** nothing changes; answered yes,
  **then** "Ralts was released.", the Pokémon gone, then "Bye-bye,
  Ralts!"; its item does not reach the bag.

Tests: `tests/party/boxes_screen_test.gd::test_release_asks_then_says_goodbye_the_pokemon_and_its_item_gone`

### PCS-044 A fused Kyurem is not released; that is said

As the reference's PC: Release on a fused Pokémon of the screen's
`unreleasable_fused` (Kyurem) says "You cannot release the fused Kyurem."
and asks nothing. A Pokémon of that species not fused, or fused of
another species, is asked as any. Released with others in a group, it
goes as they do, as the reference's.

- **Given** a fused Kyurem in a box, **when** Release is chosen, **then**
  "You cannot release the fused Kyurem." and it stays.

Tests: `tests/party/boxes_screen_test.gd::test_a_fused_pokemon_of_the_species_kept_is_not_released_and_that_is_said`,
`tests/studio/studio_pc_test.gd::test_the_pc_s_words_are_studio_s_lines_its_names_and_counts_the_engine_s`

## Moving a Pokémon

### PCS-013 Move lifts the Pokémon; the next confirm swaps it with the place under the cursor

In any box or the party; on its own place, it is put back. Cancel stops
the move, nothing changed.

- **Given** a Pokémon lifted in box 1, **when** the cursor goes to box 2
  by the name and confirm is pressed on a Pokémon there, **then** the two
  swap; "Choose where to move Ralts." shows meanwhile, and the lifted
  Pokémon is marked only on its own box.
- **Given** a Pokémon lifted, **when** cancel is pressed, **then** nothing
  has moved and the screen stays.

Tests: `tests/party/boxes_screen_test.gd::test_a_pokemon_moved_between_boxes_swaps_with_the_place_under_the_cursor`, `tests/party/boxes_screen_test.gd::test_a_move_laid_on_its_own_place_or_cancelled_changes_nothing`

### PCS-014 A party's Pokémon laid in a box leaves the party healed; a box's laid in the party comes last or swaps

A Pokémon laid on an empty party place joins after the last; two party
places swap.

- **Given** a hurt party Pokémon, **when** laid in an empty box place,
  **then** it is there, its HP full, and the party closes up.
- **Given** a box's Pokémon, **when** laid on an empty party place,
  **then** it comes after the last, as hurt as it was; laid on a party
  Pokémon, that one goes to the box, healed.

Tests: `tests/party/boxes_screen_test.gd::test_a_party_pokemon_laid_in_a_box_leaves_the_party_healed`, `tests/party/boxes_screen_test.gd::test_a_party_pokemon_swapped_with_a_box_s_takes_its_place_in_the_party`, `tests/party/boxes_screen_test.gd::test_a_box_pokemon_laid_in_the_party_comes_after_the_last_or_swaps_unhealed`, `tests/party/boxes_screen_test.gd::test_two_party_places_swap_one_laid_on_an_empty_place_goes_last`

Why: Better than the reference, which heals only the Pokémon the game
stores, not those put in a box on its screen; the main games heal both.

### PCS-015 A move that takes the party's last able Pokémon out, or empties it, is refused at once

"You need to keep a healthy Pokémon!", the move going on. A party with no
able Pokémon may take any.

- **Given** a party whose only able Pokémon is lifted, **when** it is laid
  on an empty box place or swapped with an egg, **then** it is refused;
  swapped with an able Pokémon, **then** it is done.
- **Given** a party of fainted Pokémon, **when** an egg is taken in,
  **then** it is done; **given** that egg alone left, **when** laid in a
  box, **then** it is refused.

Tests: `tests/party/boxes_screen_test.gd::test_a_move_that_takes_the_last_able_pokemon_out_of_the_party_is_refused`, `tests/party/boxes_screen_test.gd::test_a_party_with_none_able_may_take_any_but_is_never_emptied`

Why: Better than the reference, which lets the party be emptied, then
refuses leaving the screen while the boxes hold an able Pokémon, which
can trap the player.
The screen is always left here.

### PCS-016 A Pokémon put back in the party is not obtained again

`Wildgrass.party.put()`: in place of a Pokémon, or after the last while
there is room; bound to the game.

- **Given** a quest counting eggs obtained, **when** an egg comes back
  from a box, **then** it does not count, and the Pokédex is not told.

Tests: `tests/party/party_test.gd::test_put_back_from_a_box_in_place_of_one_or_after_the_last_not_obtained_again`

## The box's choices

### PCS-017 Confirm on the box's name asks what to do with the box; a Pokémon being moved is put back first

Name, Wallpaper, Add box, Sort this box, Sort all boxes, and Remove box
while the box is empty and not the last.

- **Given** box 1 holding a Pokémon, **when** confirm is pressed on its
  name, **then** "What to do with Box 1?" asks the five; on an empty box,
  Remove box too; on the last box left, never.
- **Given** a Pokémon lifted, **when** a box's choice is taken, **then** it
  is back on its place first.

Tests: `tests/party/boxes_screen_test.gd::test_the_box_s_choices_remove_only_an_empty_box_while_another_is_left`, `tests/party/boxes_screen_test.gd::test_the_box_s_choices_while_a_pokemon_is_moved_put_it_back_first`

Why: Better than the reference: there, confirm on the name while moving
drops the Pokémon into the party; its Remove entry says its line for
withdrawing, here a word of the game's.

### PCS-018 Name renames the box on the naming screen; left as shown, it keeps its name

12 letters, "What would you like to name this Box?". A name left as shown
stays the box's key, said in the language played.

- **Given** box 1, **when** Name is chosen and the name confirmed as
  shown, **then** the box keeps no name of its own; named "Mine", **then**
  it shows "Mine".

Tests: `tests/party/boxes_screen_test.gd::test_naming_a_box_renames_it_its_name_left_as_shown_stays_a_key`

Why: Better than the reference, which writes the name back each time,
freezing it in the language of that moment.

### PCS-019 Add box names a new box after the last, then shows it

- **Given** 15 boxes, **when** Add box is chosen, **then** the naming
  screen offers "Box 16"; confirmed, box 16 is added, current and shown,
  with no name of its own.

Tests: `tests/party/boxes_screen_test.gd::test_add_box_names_a_new_box_after_the_last_and_shows_it`

### PCS-020 Wallpaper shows each with left and right; confirm keeps one, cancel puts back the old

"Choose the theme for {box}.", wrapping through the `boxes` config's
`wallpapers`.

- **Given** three wallpapers and box 1 on the first, **when** right is
  pressed, **then** the second shows; past the third, the first; cancel
  puts the first back; confirm keeps the one shown.

Tests: `tests/party/boxes_screen_test.gd::test_wallpaper_shows_each_with_left_and_right_keeps_one_or_puts_back_the_old`

### PCS-021 Sort packs this box, or every box from the first

- **Given** Pokémon scattered in boxes 1 and 3, **when** Sort this box is
  chosen, **then** box 1 is packed from its first place; Sort all boxes,
  **then** all are in box 1.

Tests: `tests/party/boxes_screen_test.gd::test_sort_packs_this_box_or_all_boxes`

### PCS-022 Remove box asks, then removes the empty box shown; the current box shows

- **Given** box 2 empty and shown, **when** Remove box is chosen and
  answered yes, **then** it is gone, and the box after it shows, the
  current box.

Tests: `tests/party/boxes_screen_test.gd::test_remove_box_asks_then_removes_the_empty_box_shown`

## Ways of choosing and views

### PCS-023 The `boxes` config's keys go to the next view and the next way of choosing, their names shown

`switch_view`: the Pokémon, then their items. `switch_mode`: one at a
time, quick, grouped. R2 and L2 by default (`actions`: `button_r2`,
`button_l2`, CTL-005). Each opening starts
one at a time in the Pokémon view.

- **Given** the screen open, **when** `switch_mode` is pressed three
  times, **then** "Quick", "Grouped", "One at a time" show in turn;
  `switch_view`, **then** "Items", then "Pokémon" again.

Tests: `tests/party/boxes_screen_ways_test.gd::test_the_keys_go_to_the_next_view_and_way_of_choosing_their_names_shown`

### PCS-024 While something is moved, the view and the way of choosing stay; while Pokémon are marked, the view

The buzzer answers. Marks are kept from one way of choosing to the next.

- **Given** a Pokémon lifted, **when** `switch_view` or `switch_mode` is
  pressed, **then** the buzzer plays and both stay.
- **Given** Pokémon marked, **when** `switch_view` is pressed, **then** the
  view stays; `switch_mode`, **then** the way changes, the marks kept.

Tests: `tests/party/boxes_screen_ways_test.gd::test_while_moving_the_view_and_mode_keys_buzz_marks_keep_the_view`

Why: Better than the reference, which lets the view change while a
Pokémon is moved: the next confirm then moves items instead.

### PCS-025 Quick: confirm lifts a Pokémon, the next lays it down

No choices are asked. It is laid as a Pokémon moved (PCS-013 to PCS-015).

- **Given** the quick way, **when** confirm is pressed on an empty place,
  **then** the buzzer plays; on Ralts, **then** it is lifted, "Choose
  where to move Ralts." shown; on another Pokémon, **then** the two swap.

Tests: `tests/party/boxes_screen_ways_test.gd::test_quick_confirm_lifts_a_pokemon_the_next_lays_it_an_empty_place_buzzes`

### PCS-026 Grouped: confirm marks a Pokémon or unmarks it; `move_marked` lays the marked down from the cursor

Pokémon of any box and the party may be marked. `move_marked` buzzes one
at a time, with none marked, on the box's name, or while something is
moved. One Pokémon marked is
laid as a Pokémon moved; several, as PCS-027 says.

- **Given** the grouped way, **when** confirm is pressed on places 0, 1, 2
  and an empty place 5, then on 2 again, **then** 0 and 1 are marked, the
  buzzer for 5.
- **Given** 0 and 1 marked, **when** `move_marked` is pressed on place 10,
  **then** they are in 10 and 11.

Tests: `tests/party/boxes_screen_ways_test.gd::test_grouped_confirm_marks_or_unmarks_move_marked_lays_them_from_the_cursor`

### PCS-027 Several Pokémon are laid from the cursor into free places, or refused

They are lifted together, then laid in the order of their places (boxes
first, then the party). In a box: from the place under the cursor on,
wrapping past the last, into each place empty or left by one of them,
none swapped. In the party: after the last. Too few places, or more than
the party holds: the buzzer, nothing moved, the marks kept.

- **Given** A, B, C in places 0, 1, 2, A and B marked, **when** laid on
  place 1, **then** A is in 1, C stays in 2, B in 3.
- **Given** two marked and a box with one free place, **when** laid there,
  **then** the buzzer plays and nothing moves.
- **Given** a fainted party, a box's Pokémon and a party's marked, **when**
  laid in the party, **then** the box's come after the last, then the
  party's, unhealed.

Tests: `tests/party/boxes_screen_ways_test.gd::test_several_laid_on_their_own_places_go_to_those_freed_not_shuffled`, `tests/party/boxes_screen_ways_test.gd::test_several_with_too_few_free_places_buzz_nothing_moved_the_marks_kept`, `tests/party/boxes_screen_ways_test.gd::test_several_laid_in_the_party_come_after_the_last_box_s_first`

Why: Better than the reference, which swaps each with the place it
reaches in turn: places that overlap shuffle the Pokémon.

### PCS-028 Several Pokémon that take the party's last able Pokémon out are refused, judged on them all

"You need to keep a healthy Pokémon!", the marks kept (PCS-015).

- **Given** a party's only able Pokémon and a box's marked, **when** laid
  in a box, **then** it is refused.

Tests: `tests/party/boxes_screen_ways_test.gd::test_several_that_take_the_last_able_pokemon_out_of_the_party_are_refused`

### PCS-029 Cancel stops a move or clears the marks; with neither, it leaves, in every way of choosing

- **Given** Pokémon marked, **when** cancel is pressed, **then** the marks
  are cleared; again, **then** the screen closes.

Tests: `tests/party/boxes_screen_ways_test.gd::test_cancel_clears_the_marks_or_stops_a_move_then_leaves_in_every_way`

Why: Better than the reference, where cancel never leaves the quick and
grouped ways: the player must go back to one at a time first.

### PCS-030 One at a time with Pokémon marked, confirm asks what to do with them

"What to do with 2 Pokémon?": Move ("Choose where to move 2 Pokémon.",
the next confirm lays them down), Summary (the first marked, the marked to
browse), Release (all in boxes, while the party has an able Pokémon). The
cancel key answers none, the marks kept.

- **Given** two box Pokémon marked, **when** confirm is pressed, **then**
  Move and Release are asked; with a party's marked too, Move only.
- **Given** Release chosen, **when** "Do you want to release 2 Pokémon?"
  is answered yes, **then** both are gone, nothing more said.

Tests: `tests/party/boxes_screen_ways_test.gd::test_one_at_a_time_with_pokemon_marked_asks_what_to_do_with_them`, `tests/party/boxes_screen_ways_test.gd::test_the_marked_released_together_asked_first_their_summary_browses_them`

### PCS-031 The box's choices clear the marks

- **Given** Pokémon marked, **when** the box's choices are asked, **then**
  no Pokémon is marked any more.

Tests: `tests/party/boxes_screen_ways_test.gd::test_the_box_s_choices_clear_the_marks`

## The item view

### PCS-032 In the item view, confirm lifts the item of the Pokémon under the cursor; the next gives it to another

The icons dim. The item is given to the Pokémon under the cursor, swapped
with the one it holds; laid on its own place, put back. A Pokémon without
an item, an egg or an empty place buzzes, the move going on; cancel puts
it back.

- **Given** the item view, **when** confirm is pressed on Ralts holding a
  Potion, then on Eevee, **then** Eevee holds the Potion; on a Pokémon
  holding an Oran Berry, **then** the two swap.
- **Given** a Potion lifted, **when** confirm is pressed on an empty place
  or an egg, **then** the buzzer plays and the Potion stays lifted.

Tests: `tests/party/boxes_screen_ways_test.gd::test_the_item_view_dims_the_icons_confirm_lifts_an_item_the_next_gives_it`, `tests/party/boxes_screen_ways_test.gd::test_in_the_item_view_no_item_an_egg_or_an_empty_place_buzz_its_own_place_puts_back`

Why: Better than the reference, which looks for the Pokémon to give it to
among the box's first places: with the cursor on an empty place it can
loop forever, or give the item to another Pokémon.

## The battle view

### PCS-034 With battle boxes, a third view shows a battle box in place of the party

The view after the items' while the `boxes` config has battle boxes, else
the Pokémon's again. The right shows the battle box shown last, as many
places as a battle box holds, its name above them, and the keys for
another; the Pokémon view shows the party again.

- **Given** three battle boxes of four, Eevee in the first's second place,
  **when** the view key is pressed twice, **then** "Battle boxes" shows,
  four places on the right, Eevee in the second, "#1" above them, and
  "Confirm: select  Battle box: previous, next  Cancel: quit".
- **Given** no battle boxes, **when** the view key is pressed, **then**
  the views are the items', then the Pokémon's.

Tests: `tests/party/boxes_screen_battle_test.gd::test_the_battle_view_shows_a_battle_box_in_place_of_the_party_its_name_and_keys`, `tests/party/boxes_screen_battle_test.gd::test_without_battle_boxes_the_views_are_the_pokemon_and_the_items`

### PCS-035 `previous_battle` and `next_battle` show another battle box, kept as the one shown

They wrap, and the battle box shown is `Wildgrass.boxes.current_battle`:
the screen opens on it again. Outside the battle view, the buzzer.

- **Given** the battle view on battle box 1 of 3, **when** `next_battle`
  is pressed, **then** battle box 2 shows, "#2"; `previous_battle` twice,
  battle box 3.
- **Given** the Pokémon view, **when** `next_battle` is pressed, **then**
  the buzzer plays.

Tests: `tests/party/boxes_screen_battle_test.gd::test_previous_and_next_show_another_battle_box_wrapping_the_one_shown_kept`

### PCS-036 The cursor on the right moves among the battle box's places

As among the party's: two staggered columns, up and down wrapping. A
place with none beside it goes back to the box. The view changed, the
cursor on the right stays there, on the nearest place.

- **Given** the cursor on the party's sixth place and battle boxes of
  three, **when** the battle view shows, **then** the cursor is on the
  battle box's third place; right goes back to the box.

Tests: `tests/party/boxes_screen_battle_test.gd::test_the_cursor_on_the_right_goes_to_the_battle_box_and_its_places_only`

### PCS-037 Pokémon move between the boxes and the battle boxes, marked, released, browsed

A Pokémon moved into a battle box is healed, as into a box; one swaps
with the Pokémon there. Marks stay on each battle box as another shows;
several are laid down from the cursor into free places. A Pokémon of a
battle box can be released while the party has an able one, and its
summary browses its battle box.

- **Given** Ralts in box 1, **when** it is moved to battle box 1's second
  place, **then** it is there, healed; moved onto Eevee in battle box 2,
  they swap.
- **Given** Eevee marked in battle box 1 and Ralts in battle box 2,
  **when** `move_marked` is pressed on box 1's fifth place, **then** they
  are in its fifth and sixth.
- **Given** Ralts in battle box 1, **when** Release is chosen, **then** it
  is gone from the battle box, box 1 untouched.

Tests: `tests/party/boxes_screen_battle_test.gd::test_a_pokemon_moves_between_a_box_and_battle_boxes_healed_swapped_with_one_there`, `tests/party/boxes_screen_battle_test.gd::test_a_battle_box_s_pokemon_is_released_its_summary_browses_its_battle_box`, `tests/party/boxes_screen_battle_test.gd::test_marks_in_battle_boxes_stay_across_them_and_are_laid_or_released_together`

## The details panel

### PCS-038 `details` shows the Pokémon under the cursor in the box, all at once

The panel shows its front picture, number, species, name, gender, level,
types, marks (shiny, Pokérus or cured), nature, ability and item. An egg
shows its picture and its name only, never what hatches; a species whose
name says its gender (the `summary` config's `gender_in_name`) no sign. A
name the services lack is left out, a type's shown as its id.

- **Given** Pichu holding a Potion in box 1's first place, **when**
  `details` is pressed, **then** the panel shows "Dex No. 172", "Pichu",
  "♂", "Lv. 10", "Electric", "Hardy", "Static", "Potion" and its front;
  pressed again, it hides.
- **Given** a shiny egg holding a Potion, **when** the panel shows it,
  **then** "Egg" and the egg's front only.
- **Given** a shiny Pichu with Pokérus and an Eevee cured of it, **when**
  the panel shows each, **then** "★  PKRS", then "PKRS ✓".
- **Given** no types, abilities or items service, **when** the panel shows
  Pichu, **then** "electric", no ability, no item.

Tests: `tests/party/boxes_screen_details_test.gd::test_the_details_key_shows_the_pokemon_under_the_cursor_and_hides_it`, `tests/party/boxes_screen_details_test.gd::test_an_egg_shows_its_picture_and_name_only`, `tests/party/boxes_screen_details_test.gd::test_its_marks_say_shiny_pokerus_or_cured`, `tests/party/boxes_screen_details_test.gd::test_a_species_whose_name_says_its_gender_shows_no_sign`, `tests/party/boxes_screen_details_test.gd::test_names_missing_from_the_services_are_left_out_or_shown_as_ids`

### PCS-039 The panel follows the cursor in the box; leaving the box hides it

It shows the Pokémon under the cursor as it moves, nothing on an empty
place, and a change under it (a Pokémon moved, released, given an item).
The cursor leaving the box hides it, and coming back does not show it;
the screen opens with it hidden. Pressed on the box's name, the party or
a battle box, the buzzer; with no `details` key, nothing.

- **Given** the panel on Pichu, **when** right is pressed, **then** it
  shows Ralts, "Dex No. 028", "Psychic / Fairy"; right again, on an empty
  place, nothing.
- **Given** the panel shown, **when** the cursor goes up to the box's
  name and back, **then** it is hidden.
- **Given** the panel shown, **when** the screen is closed and opened
  again, **then** it is hidden.

Tests: `tests/party/boxes_screen_details_test.gd::test_the_panel_follows_the_cursor_an_empty_place_showing_nothing`, `tests/party/boxes_screen_details_test.gd::test_leaving_the_box_hides_the_panel_and_coming_back_does_not_show_it`, `tests/party/boxes_screen_details_test.gd::test_the_key_buzzes_outside_the_box`, `tests/party/boxes_screen_details_test.gd::test_the_screen_opens_with_the_panel_hidden_each_time`, `tests/party/boxes_screen_details_test.gd::test_the_panel_shows_a_change_under_the_cursor`, `tests/party/boxes_screen_details_test.gd::test_without_its_key_the_panel_stays_hidden`

### PCS-040 The panel's front picture is read in a thread, shown once read

**Why:** read at once, a front held the frame 3 to 19 ms on the sample
game; read in a thread (`Wildgrass.boxes.fetch`), a step of the
cursor costs under 2 ms and the front shows a frame or two later.

A front not read yet is asked once; the panel waits for it, then shows
it. One the thread could not read is read at once, reported and
forgotten, never asked again.

- **Given** Pichu's front not read, **when** the panel shows Pichu,
  **then** it is asked once, no picture shows, and once read it shows.
- **Given** an egg's own front that cannot be read, **when** the threads
  give nothing, **then** the panel stops waiting.
- **Given** a form's shiny icon asked, **when** the threads give nothing,
  **then** it is reported, forgotten, and the plain one asked next.

Tests: `tests/party/boxes_screen_details_test.gd::test_a_front_not_read_yet_is_asked_of_godot_s_threads_and_shown_once_read`, `tests/party/pictures_ahead_test.gd::test_a_picture_the_threads_could_not_read_is_reported_and_never_asked_again`

### PCS-041 With `grey_impossible`, the choices that can't be taken are shown greyed, never taken

Take without an item, Release where it is refused (a party's Pokémon, no
able one in the party, a mark in the party) and Remove box (the box not
empty, or the last) stay in the list, greyed: confirmed, nothing is taken
and the question stays. Summary without a summary screen is still left
out: the game has none. Off by default (PCS-009), in Studio's look too
(STU-100).

- **Given** `grey_impossible` and a party's Pokémon holding nothing,
  **when** confirm is pressed, **then** Move, Give, Take, Release are
  asked, Take and Release greyed; Take confirmed, still asking.
- **Given** a box with a Pokémon, **then** Remove box is greyed; a
  Pokémon marked while the party has no able one, Release.

Tests: `tests/party/boxes_screen_test.gd::test_with_grey_impossible_the_impossible_choices_are_shown_greyed`

Why: the reference greys them (`disable_detect`) and buzzes when one is
confirmed; the engine's message box shows a disabled choice and never
takes it (MSG-048).

### PCS-042 The PC's sounds are read as the game starts

Its opening, closing and buzzer sounds (`pc_on`, `pc_off`, `buzzer`) are
read by its screen's preparing (`_prepare()`): opening reads none.

- **Given** the game starting, **when** the PC's screen is prepared,
  **then** it asks its three sounds read; without audio, nothing.

Tests: `tests/party/boxes_screen_test.gd::test_its_sounds_are_read_as_the_game_starts`

Why: read as the PC opened, `pc_on` held its first opening 2 to 3 ms on
the sample game.

### PCS-043 Opened without its start sound, the PC plays only its closing one

`Wildgrass.screens.open(&"boxes", {"start_sound": false})`: no `pc_on`,
`pc_off` as it closes.

- **Given** the PC opened so, **when** it is closed, **then** only
  `pc_off` played.

Tests: `tests/party/boxes_screen_test.gd::test_opened_without_its_start_sound_it_plays_only_its_closing_one`

Why: the reference's PC plays its start sound in the word that opens it
from a map (`start_pc`); its storage screen alone plays only its closing
one.

## The pointer

### PCS-045 The pointer puts the cursor on a place or the name, a click confirms there, the wheel changes box

The pointer moving over a place, the box's or the party's (the battle
box's in the battle view), or over the box's name puts the cursor there,
with the `cursor` sound; the way back from the party and the column for
the name are kept as the keys keep them. A left click there does what
confirm does: its sound, or the buzzer alone for a choice refused. A
click on the view's or the way's label goes to the next, as their keys.
The wheel shows the box before or after, wrapping, the current box; while
a wallpaper is chosen, the wallpaper before or after, and a click on a
place or the name keeps it. The right button is cancel: it stops a move,
clears the marks or closes, and puts the old wallpaper back. Nothing is
read while a question is open or a Pokémon laid down (feature 45).

- **Given** the cursor on the box's place 9, **when** the pointer moves
  onto the party's place 1, then left is pressed twice, **then** the
  cursor is on the box's place 11.
- **Given** an empty place, **when** it is clicked, **then** the buzzer
  alone plays.
- **Given** the first box shown, **when** the wheel goes up, **then** the
  last box shows.
- **Given** a Pokémon lifted, **when** the right button is pressed,
  **then** it is put back and the screen stays open.

Tests: `tests/party/boxes_screen_pointer_test.gd::test_hover_puts_the_cursor_on_a_place_or_the_name_with_its_sound_once`, `tests/party/boxes_screen_pointer_test.gd::test_a_click_confirms_where_it_lands_the_buzzer_alone_on_an_empty_place`, `tests/party/boxes_screen_pointer_test.gd::test_the_wheel_changes_box_going_round_the_right_button_cancels`, `tests/party/boxes_screen_pointer_test.gd::test_a_click_on_the_view_or_the_way_goes_to_the_next_as_their_keys`, `tests/party/boxes_screen_pointer_test.gd::test_a_wallpaper_turns_with_the_wheel_a_click_keeps_it_the_right_button_puts_back`, `tests/party/boxes_screen_pointer_test.gd::test_nothing_is_read_while_the_screen_is_busy`

Why: the reference changes box with the wheel and moves the marked
Pokémon with the right button; the owner chose (20/12) its wheel and, for
the right button, cancel, as on every other screen.

## Items stored

### PCS-046 The PC keeps the player's items, off by default

`Wildgrass.pc` moves items between the bag and the PC. The `pc` config's
`item_storage` turns it on; off, a new game puts nothing there.

- **Given** no `pc` config, **when** it is read, **then** `item_storage` is
  off, any number of different items fit, 999 of each.
- **Given** the storage off and starting items, **when** a new game starts,
  **then** the PC is empty.

Tests: `tests/pc/pc_test.gd::test_the_pc_holds_999_of_an_item_and_any_number_of_items_by_default`,
`tests/pc/pc_test.gd::test_the_storage_off_a_new_game_s_pc_is_empty`

Why: the reference keeps no items at the PC; the main games'
first three generations do. Chosen by Ludovic, 2026-12-30.

### PCS-047 An item moves between the bag and the PC all or nothing, never lost nor doubled

A move of none, of more than is held, or of more than fits is refused,
nothing moved. Whoever hears of the move finds it done on both sides.

- **Given** 5 Potions in the bag, **when** 3 are stored, **then** the bag
  holds 2 and the PC 3; 3 more are refused.
- **Given** 120 Potions stored and 90 in a bag that takes 99, **when** 10
  are taken out, **then** nothing moves; 9 are taken.
- **Given** a game's bag that refuses, **when** a Potion is stored or taken
  out, **then** both sides keep their counts.

Tests: `tests/pc/pc_test.gd::test_a_deposit_moves_items_from_the_bag_all_or_nothing`,
`tests/pc/pc_test.gd::test_a_withdrawal_moves_items_to_the_bag_all_or_nothing`,
`tests/pc/pc_test.gd::test_whoever_hears_of_a_move_finds_each_item_in_one_place`,
`tests/pc/pc_test.gd::test_a_move_the_bag_refuses_loses_and_doubles_nothing`

### PCS-048 An item taken out of the PC is not received again

No jingle, no `given`, and no quest counts it: it was counted as it came.

- **Given** a quest asking 3 Potions and 2 received, **when** they are
  stored and taken out, **then** the quest goes on; one more received
  finishes it.

Tests: `tests/pc/pc_test.gd::test_items_withdrawn_are_neither_announced_nor_counted_for_quests`

### PCS-049 A key item is neither stored nor tossed; one stored before its pocket revealed comes out

A key item is one of a pocket that reveals (`reveal`, BAG-003). An item not
consumed is stored once unless it stacks, and never tossed, as in the bag.

- **Given** a Bell of Key Items, **when** it is stored, or one already
  stored is tossed, **then** it is refused; taken out, it is in the bag.
- **Given** a TM stored and another in the bag, **when** that one is stored,
  or the first taken out, **then** both stay.

Tests: `tests/pc/pc_test.gd::test_a_key_item_is_neither_stored_nor_tossed_but_one_stored_before_comes_out`,
`tests/pc/pc_test.gd::test_an_item_not_consumed_is_stored_once_and_never_tossed_unless_it_stacks`

Why: a key item stored could stop the story. Chosen by Ludovic, 2026-12-30.

### PCS-050 Items stored are tossed all or nothing

- **Given** 3 Potions stored, **when** 4 are tossed, **then** none is; 2
  tossed leave 1.

Tests: `tests/pc/pc_test.gd::test_items_stored_are_tossed_all_or_nothing`

### PCS-051 The config limits how many different items are stored, and how many of each

`max_items` (0: no limit) and `max_count` (0: no limit). A limit lowered
since cuts nothing already stored: it refuses more.

- **Given** `max_items` 2 and two items stored, **when** a third is stored,
  **then** it is refused; more of the two are taken.
- **Given** 50 Potions stored and `max_count` lowered to 10, **when** the
  game is loaded, **then** the 50 are there and no more fit.

Tests: `tests/pc/pc_test.gd::test_the_config_limits_the_different_items_and_each_one_s_count`,
`tests/pc/pc_test.gd::test_limits_lowered_since_cut_nothing_and_only_refuse_more`,
`tests/pc/pc_test.gd::test_a_negative_limit_is_logged_and_the_default_kept`

### PCS-052 A new game's PC holds the config's starting items; a game loaded gets none

`starting_items`, item id -> count. One unknown, of Key Items or past the
limits is logged and left out.

- **Given** the storage on and 2 Potions to start with, **when** a new game
  starts, **then** the PC holds 2 Potions; a game saved without any, loaded,
  holds none.
- **Given** an unknown item, a key item, 1,000 Antidotes and a Potion to
  start with, **when** a new game starts, **then** the Potion alone is
  stored and the others are logged.

Tests: `tests/pc/pc_test.gd::test_a_new_game_s_pc_holds_the_starting_items_a_loaded_one_none`,
`tests/pc/pc_test.gd::test_a_starting_item_that_cannot_be_stored_is_logged_and_left_out`

### PCS-053 The items stored are listed by pocket, in the order stored

- **Given** a Potion, a Poké Ball and an Antidote stored, **when** Medicine
  is listed, **then** Potion, Antidote.

Tests: `tests/pc/pc_test.gd::test_a_pocket_s_items_stored_are_listed_in_the_order_stored`

### PCS-054 An item stored that the game no longer has is kept, unseen, taking no place

- **Given** `max_items` 1 and an item stored that the data no longer has,
  **when** a Potion is stored, **then** it is; the lost item is not listed,
  not logged, and still in the saved game.

Tests: `tests/pc/pc_test.gd::test_an_item_the_game_no_longer_has_is_kept_unseen_taking_no_place`

### PCS-055 A locked bag neither stores nor takes out

- **Given** `bag_locked` (BAG-060), **when** a Potion is stored or taken
  out, **then** nothing moves; unlocked, the counts are as before.

Tests: `tests/pc/pc_test.gd::test_a_locked_bag_gives_and_takes_nothing`

### PCS-056 An item registered keeps its key while stored

- **Given** the last Potion registered on left, **when** it is stored then
  taken out, **then** it is still on left.

Tests: `tests/pc/pc_test.gd::test_an_item_registered_keeps_its_key_while_stored`

### PCS-057 Protagonists share the PC's items, unless a game parts them

As the boxes. `protagonists.add_part()` with `pc.state`, `pc.restore` and
`pc.reset` gives each their own.

- **Given** 3 Potions stored, **when** another protagonist is played,
  **then** they are there; the part added, each finds their own, or none.

Tests: `tests/pc/pc_test.gd::test_protagonists_share_the_pc_unless_a_game_parts_it`

### PCS-058 A condition reads the items stored: `stored:potion`, `stored:potion*3`

`has:` reads the bag alone.

- **Given** 2 Potions stored and none in the bag, **when** conditions are
  read, **then** `stored:potion*2` holds, `stored:potion*3` and
  `has:potion` do not.

Tests: `tests/pc/pc_test.gd::test_conditions_read_the_pc_and_has_the_bag_alone`

### PCS-059 The PC asks what to open, the boxes or the items; with the items off, it opens the boxes at once

`Wildgrass.pc.open()`, which `WgEventBoxes` and the scripts' words go
through. In the message box: Pokémon Boxes, Items, Log off; then Store,
Take out, Toss, Back. What is opened closed, it asks again, the cursor on
the line taken; cancel goes back a step. The PC on already, it does nothing.

- **Given** the storage off, **when** the PC is turned on, **then** the boxes
  open in the same frame, nothing asked, their sounds their own.
- **Given** the storage on, **when** cancel is pressed or Log off taken,
  **then** the player leaves the PC.

Tests: `tests/pc/pc_menu_test.gd::test_off_it_opens_the_boxes_at_once_with_their_own_sounds`,
`tests/pc/pc_menu_test.gd::test_on_it_asks_what_to_open_and_cancel_or_log_off_leaves`,
`tests/pc/pc_menu_test.gd::test_the_items_are_asked_what_to_do_with_cancel_going_back_a_step`,
`tests/pc/pc_menu_test.gd::test_each_choice_opens_the_bag_in_its_mode_then_asks_again`,
`tests/pc/pc_menu_test.gd::test_opened_again_meanwhile_it_does_nothing`

Why: the reference opens its boxes at once. Chosen by Ludovic, 2026-12-30.

### PCS-060 The PC's sounds play once, whatever is opened from it

`pc_on` as it asks first, `pc_off` as the player leaves it. The box screen
takes `{"end_sound": false}`, beside `start_sound` (PCS-043).

- **Given** the storage on, **when** the boxes are opened, left, then the PC
  logged off, **then** `pc_on` and `pc_off` played once each.

Tests: `tests/pc/pc_menu_test.gd::test_the_sounds_play_once_through_the_boxes_and_back`,
`tests/party/boxes_screen_test.gd::test_opened_without_its_end_sound_it_closes_silently_then_with_it_again`

### PCS-061 With nothing to store, take out or toss, it says so and asks again

- **Given** a key item alone in the bag and nothing stored, **when** each of
  the three is taken, **then** its own message, then the question again.

Tests: `tests/pc/pc_menu_test.gd::test_with_nothing_to_list_it_says_so_and_asks_again`

### PCS-062 A locked bag hides the PC's Items

- **Given** `bag_locked` set, **when** the PC is turned on, **then** it asks
  Pokémon Boxes or Log off.

Tests: `tests/pc/pc_menu_test.gd::test_a_locked_bag_hides_the_items`

### PCS-063 A game adds its lines to the PC, the items off too

`pc.add_choice(id, text, callable, condition, before)`, as the pause menu's
entries: shown while its story condition holds, before the line it names,
else after them, before Log off. Its callable is waited for, then the PC
asks again; one that returns true leaves the PC. An id taken again replaces
that line, the engine's `pokemon` and `items` too.

- **Given** the storage off and a line whose condition does not hold,
  **when** the PC is turned on, **then** the boxes open at once; once it
  holds, the PC asks.

Tests: `tests/pc/pc_menu_test.gd::test_a_game_s_line_shows_where_it_puts_it_even_with_the_storage_off`,
`tests/pc/pc_menu_test.gd::test_a_line_is_waited_for_and_leaves_the_pc_if_it_answers_true`,
`tests/pc/pc_menu_test.gd::test_a_line_of_the_engine_s_id_replaces_it`

### PCS-064 A map changing, the title or the message box closed under the PC ends it

Nothing more is asked, on the next map or the title, and the event that
turned it on goes on at once, whatever the PC was waiting for. A screen
opened from it stays until it closes. What an ended opening still waits for,
a game's line, changes nothing of the next.

- **Given** the PC asking, saying something, or with the bag or the boxes
  open, **when** the map changes, **then** it asks nothing more, `pc_off`
  played once.
- **Given** the bag or the boxes open from the PC, **when** every map is
  dropped for the title, **then** the PC is left, `pc_off` played once, and
  nothing is asked as the screen closes.
- **Given** a game's line waiting on a node of the map, **when** the map
  changes and frees it, **then** the PC is left, and turned on again it asks.
- **Given** an event's PC, **when** its message box is closed by the game,
  **then** the event's list goes on.

Tests: `tests/pc/pc_menu_test.gd::test_the_map_changing_ends_it_wherever_the_player_is`,
`tests/pc/pc_menu_test.gd::test_every_map_dropped_for_the_title_ends_it_wherever_the_player_is`,
`tests/pc/pc_menu_test.gd::test_a_line_whose_node_is_freed_as_it_waits_holds_the_pc_no_longer`,
`tests/pc/pc_menu_test.gd::test_a_line_of_an_ended_opening_changes_nothing_of_the_next`,
`tests/pc/pc_menu_test.gd::test_a_question_left_over_once_it_ended_opens_nothing`,
`tests/pc/pc_menu_test.gd::test_the_map_changing_with_no_pc_on_plays_nothing_of_it`,
`tests/pc/pc_menu_test.gd::test_the_box_closed_under_it_ends_it`,
`tests/pc/pc_menu_test.gd::test_back_to_the_title_from_it_leaves_nothing_of_it`,
`tests/pc/pc_menu_test.gd::test_an_event_s_list_goes_on_once_the_box_is_closed_under_the_pc`

### PCS-065 An event's list waits until the player leaves the PC

- **Given** `WgEventBoxes`, then a switch, the storage on, **when** the boxes
  are opened then left, **then** the switch is still off; the PC logged off,
  it is set.

Tests: `tests/pc/pc_menu_test.gd::test_an_event_s_list_waits_until_the_player_logs_off`
