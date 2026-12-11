# The PC

This page states what the engine does for the PC's box screen today, and
why where it differs from the reference. How to use it: the wiki's
[Use the PC](../wiki/Use-the-PC.md). The boxes themselves, their places,
names and wallpapers, are on the [Boxes](boxes.md) page.

## Opening it

### PCS-001 The `boxes` screen opens on the current box, the PC's sounds as it opens and closes

The cursor starts on the box's first place. The audio role `pc_on` plays as
it opens, `pc_off` as it closes; the cancel key that leaves plays nothing
of its own.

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
icon at each box change.

### PCS-005 A place's icon moves as on the party screen; an egg's and an empty place's do not

- **Given** a healthy Pokémon, an egg and an empty place, **when** shown,
  **then** only the Pokémon's icon moves, drawing after drawing.

Tests: `tests/party/boxes_screen_test.gd::test_a_box_place_s_icon_moves_unless_it_is_an_egg_or_empty`

Why: Better than the reference, whose icons never move (their update is
never called).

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

Why: the reference's current box variable is not updated by browsing;
events reading it see the box shown here.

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
it out, as on its party screen.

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

Tests: `tests/party/boxes_screen_test.gd::test_give_and_take_work_on_a_box_s_pokemon_an_egg_holds_nothing`

### PCS-012 Release asks, then says goodbye; the Pokémon and its item are gone

- **Given** a box's Pokémon holding an item, **when** Release is chosen
  and the question answered no, **then** nothing changes; answered yes,
  **then** "Ralts was released.", the Pokémon gone, then "Bye-bye,
  Ralts!"; its item does not reach the bag.

Tests: `tests/party/boxes_screen_test.gd::test_release_asks_then_says_goodbye_the_pokemon_and_its_item_gone`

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

Why: the reference lets the party be emptied, then refuses leaving the
screen while the boxes hold an able Pokémon, which can trap the player.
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

Why: in the reference, confirm on the name while moving drops the Pokémon
into the party; its Remove entry says its line for withdrawing, here a
word of the game's.

### PCS-018 Name renames the box on the naming screen; left as shown, it keeps its name

12 letters, "What would you like to name this Box?". A name left as shown
stays the box's key, said in the language played.

- **Given** box 1, **when** Name is chosen and the name confirmed as
  shown, **then** the box keeps no name of its own; named "Mine", **then**
  it shows "Mine".

Tests: `tests/party/boxes_screen_test.gd::test_naming_a_box_renames_it_its_name_left_as_shown_stays_a_key`

Why: the reference writes the name back each time, freezing it in the
language of that moment.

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
