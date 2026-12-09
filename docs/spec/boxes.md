# Boxes

This page states what the engine does for the PC's boxes today, and why
where it differs from the reference. How to use them: the wiki's
[Store Pokémon in boxes](../wiki/Store-Pokemon-in-boxes.md). How they are
built: [the design, step 4](../design/33-battles.md#step-4--the-bag-in-battle-and-catching).
The party is on the Pokémon page; a Pokémon caught with a full party, on
the battles' page.

## Storing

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

## Saved

### BOX-011 The save keeps the boxes; a stored Pokémon is made when it is first asked for

- **Given** Bubbles and two others stored, **when** the game is saved and
  loaded, **then** the current box is the same, and Bubbles is made, with
  its nickname, the first time it is asked for.

Tests: `tests/party/boxes_test.gd::test_saved_and_restored_each_pokemon_made_when_asked_for`
