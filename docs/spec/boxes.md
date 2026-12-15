# Boxes

This page states what the engine does for the PC's boxes today, and why
where it differs from the reference. How to use them: the wiki's
[Store Pokémon in boxes](../wiki/Store-Pokemon-in-boxes.md). The party is
on [Pokémon](pokemon.md); a Pokémon caught with a full party, on
[Catching](catching.md).

## Storing

### BOX-023 Fifteen boxes of thirty by default, each taking one of sixteen wallpapers

As the reference's; the `boxes` config gives others.

- **Given** the `boxes` config untouched, **when** it is read, **then** 15
  boxes, 30 Pokémon to a box, 16 wallpapers.

Tests: `tests/party/boxes_test.gd::test_fifteen_boxes_of_thirty_and_sixteen_wallpapers_by_default`

### BOX-001 A Pokémon is stored in the current box, else the first with room, else a new box

The box it goes to becomes the current one.

- **Given** two boxes of two, **when** five Pokémon are stored, **then**
  boxes 1, 1, 2, 2, then a third box; the third is current.
- **Given** a place freed in the first box, **when** one more is stored,
  **then** it goes to the current box while it has room.

Tests: `tests/party/boxes_test.gd::test_stored_in_the_current_box_then_the_next_with_room_then_a_new_one`

### BOX-002 Boxes that do not grow refuse a Pokémon once all are full

- **Given** the `boxes` config's `grows` false and every box full,
  **when** a Pokémon is stored, **then** it is refused.

Tests: `tests/party/boxes_test.gd::test_none_stored_once_full_if_the_boxes_do_not_grow`

Why: the reference always adds a box; the main games refuse. A game
chooses.

### BOX-003 A stored Pokémon is fully healed, unless the config says not

- **Given** a burnt Pokémon at 1 HP, **when** it is stored, **then** its HP
  are full and it is not burnt; with `heal_stored` false, it keeps its HP.

Tests: `tests/party/boxes_test.gd::test_a_stored_pokemon_is_healed_unless_the_config_says_not`

### BOX-004 The current box is written to the story value the config names

- **Given** `current_value` naming `box`, **when** three Pokémon fill the
  first box of two and go on to the second, **then** `box` holds 1.

Tests: `tests/party/boxes_test.gd::test_the_current_box_written_to_its_story_value`

## Receiving

### BOX-005 A Pokémon received goes to the party while it has room, then to a box

The `party` config's stored flag says it went to a box; it is caught in
the Pokédex either way; with the party and the boxes full, it is not
received.

- **Given** a full party, **when** a Pokémon is received, **then** it is
  in box 1 and the stored flag is on.

Tests: `tests/party/boxes_test.gd::test_the_party_receives_while_it_has_room_then_the_boxes_the_flag_says_where`

### BOX-024 A Pokémon stored goes to a box, the party having room or not

The stored flag set, caught in the Pokédex unless an egg; -1 with the
boxes full, the flag untouched.

- **Given** an empty party, **when** a Pokémon is stored, **then** it is
  in box 1 and the stored flag is on.

Tests: `tests/party/boxes_test.gd::test_the_party_stores_in_a_box_while_it_has_room_the_flag_set_the_pokedex_told`

### BOX-006 An event's `give_pokemon` to a full party sends it to a box

- **Given** a full party, **when** a script gives a level 7 Pichu,
  **then** it answers true and box 1 holds the Pichu.

Tests: `tests/events/scripts_test.gd::test_a_pokemon_given_to_a_full_party_goes_to_a_box`

### BOX-007 A quest gives no Pokémon while the party and the boxes are full

The quest stays unclaimed.

- **Given** the party and the boxes full, **when** a quest giving a
  Pokémon is claimed, **then** it is refused.

Tests: `tests/story/quest_pokemon_test.gd::test_nothing_is_given_while_the_party_and_the_boxes_are_full`

## Names

### BOX-008 A box is named by the config, else "Box" and its number

- **Given** names "Fire" and "", **when** boxes 1, 2 and 5 are named,
  **then** "Fire", "Box 2", "Box 5".

Tests: `tests/party/boxes_test.gd::test_names_the_config_s_then_box_and_its_number`

### BOX-009 In a Studio project, the boxes are named by Studio's lines, a box past them as Studio's second line

The second line's last digit, plain or fullwidth, becomes the number.

- **Given** Studio's "ボックス２" in Japanese, **when** box 16 is named,
  **then** "ボックス16"; box 2 keeps "ボックス２".

Tests: `tests/studio/layer_test.gd::test_the_bag_s_and_the_catch_s_words_are_studio_s_lines`

Why: past its names the reference writes the second line with its "2"
replaced by the number, which misses a fullwidth digit: "ボックス２" again.

### BOX-010 Imported, Studio's box names become keys, the current box its variable 4

- **Given** Studio's fifteen box names, **when** the project is imported,
  **then** `config/boxes.json` names `box.1.name` to `box.15.name` and
  `current_value` `variable_4`; a game with its own is not written again.

Tests: `tests/studio/data_import_test.gd::test_the_boxes_names_keyed_with_their_words_and_the_current_box_s_variable`

## The PC's moves

### BOX-012 A Pokémon is put in an empty place only, healed unless the config says not

- **Given** a Pokémon at 1 HP, **when** it is put in box 2's second place,
  **then** it is there, its HP full; another put there, or past the box's
  size, or in no box, is refused.

Tests: `tests/party/boxes_test.gd::test_put_fills_an_empty_place_healed_and_refuses_a_taken_one_or_none`

Why: the reference heals a Pokémon the game stores, but not one the PC's
screen moves into a box. One rule: whatever goes into a box is healed,
as the main games. Chosen by Ludovic, 10/12/2026.

### BOX-013 Two places swap what they hold, empty ones too

- **Given** a Pokémon in box 1 and one in box 2, **when** their places
  swap, **then** each is in the other's; swapped with an empty place, it
  moves there. A place past the box or in no box is refused.

Tests: `tests/party/boxes_test.gd::test_swap_exchanges_two_places_empty_ones_too_and_refuses_none`

## Boxes

### BOX-014 A box renamed shows its name; renamed empty, the config's again

- **Given** box 1 renamed "Team", **when** it is named, **then** "Team";
  renamed "", its name from the config.

Tests: `tests/party/boxes_test.gd::test_a_box_renamed_shows_its_name_and_empty_gives_back_the_config_s`

### BOX-015 A new game's box starts on its number's wallpaper, wrapping; a box added or grown on the first

A wallpaper is 1 to the config's `wallpapers`; another is refused.

- **Given** three boxes and two wallpapers, **when** a new game starts,
  **then** the boxes are on 1, 2, 1; a box added is on 1.

Tests: `tests/party/boxes_test.gd::test_a_new_game_s_box_starts_on_its_number_s_wallpaper_wrapping_an_added_one_on_the_first`

Why: past its sixteen wallpapers the reference draws one at random; a
game with more boxes than wallpapers gets them in turn.

### BOX-016 A box added comes last, named as given

- **Given** two boxes, **when** "Extra" is added, **then** it is box 3;
  one added with no name is "Box 4".

Tests: `tests/party/boxes_test.gd::test_a_box_added_comes_last_named_as_given_and_one_grown_on_the_first_wallpaper`

### BOX-017 Only an empty box is removed, never the last one left; the current box stays the one it was

- **Given** four boxes, the fourth current, **when** the third is removed,
  **then** three are left and the current one, now third, is the same
  box; a box holding a Pokémon, or the last box left, is not removed.

Tests: `tests/party/boxes_test.gd::test_only_an_empty_box_is_removed_never_the_last_the_current_one_kept`,
`tests/party/boxes_test.gd::test_a_box_removed_before_the_current_one_or_never_used_keeps_the_others`

Why: the reference removes the last box left and keeps a current box past
the end, which stops the game.

### BOX-018 A box sorted is packed from its first place by the Pokédex, then species, then form

A species the Pokédex shown does not list comes last. Sorting every box
packs them all from the first box; with none stored, nothing changes.

- **Given** a box holding, in its last places, a species not in the
  Pokédex, the second and the first, **when** it is sorted, **then** it
  holds the first, the second, then the other.

Tests: `tests/party/boxes_test.gd::test_sorted_by_the_pokedex_then_species_then_form_packed_from_the_first_place`,
`tests/party/boxes_test.gd::test_sorting_every_box_packs_them_all_from_the_first_and_none_is_nothing`

Why: the reference stops the game sorting every box with none stored.

## Battle boxes

### BOX-020 The battle boxes hold a few Pokémon each, apart from the boxes, named by their number

The `boxes` config's `battle_boxes` of `battle_size` each (none by
default; the reference's 16 of 6), a third view of the PC (feature 37).
A Pokémon is moved into one, as the reference's, healed as a box's.

- **Given** no battle box, **when** one is put in, **then** it is refused.
- **Given** two battle boxes of four, **when** a hurt Pokémon is put in
  the second's last place, **then** it is there, healed, and named "#2";
  a taken place, one that is none or no Pokémon is refused; the boxes
  hold nothing.
- **Given** it there, **when** it is swapped with the first's first place,
  **then** they exchange; a place that is none is refused; taken out, the
  place is empty.

Tests: `tests/party/boxes_test.gd::test_the_battle_boxes_hold_pokemon_apart_named_by_their_number`

### BOX-021 The battle boxes cannot be negative nor empty

- **Given** `battle_boxes` -1 and `battle_size` 0, **when** the config is
  read, **then** two problems, and none of 6.

Tests: `tests/party/boxes_test.gd::test_battle_boxes_cannot_be_negative_nor_empty`

## Saved

### BOX-011 The save keeps the boxes; a stored Pokémon is made when it is first asked for

- **Given** Bubbles and two others stored, **when** the game is saved and
  loaded, **then** the current box is the same, and Bubbles is made, with
  its nickname, the first time it is asked for.

Tests: `tests/party/boxes_test.gd::test_saved_and_restored_each_pokemon_made_when_asked_for`

### BOX-019 The save keeps the boxes' names, wallpapers and count; an older save reads as before

- **Given** box 2 renamed and on wallpaper 5, two boxes added then one
  removed, **when** the game is saved and loaded, **then** three boxes,
  box 2's name and wallpaper kept; a save from before reads its boxes on
  their first wallpapers.

Tests: `tests/party/boxes_test.gd::test_names_wallpapers_and_the_count_are_saved_an_older_save_reads_as_before`

### BOX-022 The save keeps the battle boxes and the one shown; an older save has them empty

- **Given** Bubbles in the second battle box, shown, **when** the game is
  saved and loaded, **then** it is there and the second is shown; a save
  from before has them empty, the first shown; one shown past them is the
  last.

Tests: `tests/party/boxes_test.gd::test_the_battle_boxes_are_saved_an_older_save_has_them_empty`
