# Pokédex

This page states what the engine does for the Pokédex today, and why where
it differs from the reference. How to use it: the wiki's
[Set up the Pokédex](../wiki/Set-up-the-Pokedex.md).

## Seen and caught

### DEX-001 Each form of a species is seen and caught on its own; a form caught is seen

- **Given** nothing recorded, **when** Rattata's form 1 is seen and its
  form 0 caught, **then** forms 0 and 1 are seen, form 0 alone is caught,
  and Rattata counts as seen and caught.

Tests: `tests/pokedex/pokedex_test.gd::test_seeing_and_catching_keep_each_form_and_tell_the_first_time`

### DEX-002 Seeing and catching tell whether it is the first time

`see()` and `catch()` answer true the first time only; the signals `seen`
and `caught` say it each time, `first` true once. A catch is a sighting
too.

- **Given** Rattata never caught, **when** it is caught twice, **then**
  the first answers true, the second false, each told as seen then caught.

Tests: `tests/pokedex/pokedex_test.gd::test_seeing_and_catching_keep_each_form_and_tell_the_first_time`

### DEX-003 A species the game does not have is refused

- **Given** no species `missingno`, **when** it is seen and caught,
  **then** both answer false, nothing is recorded nor told, and it is
  logged.

Tests: `tests/pokedex/pokedex_test.gd::test_an_unknown_species_is_refused`

### DEX-004 A species forgotten is as never seen

- **Given** Rattata seen and caught, **when** it is forgotten, **then** it
  is neither seen nor caught.

Tests: `tests/pokedex/pokedex_test.gd::test_seeing_and_catching_keep_each_form_and_tell_the_first_time`

### DEX-050 A form unseen is neither seen nor caught, a form uncaught still seen; a species with no form left is not seen

`unsee(id, form)` and `uncatch(id, form)` take a form back (-1: every
form): unseen, it is not caught either.

- **Given** Rattata's forms 0 and 1 caught, **when** form 1 is uncaught,
  **then** both seen, 0 caught; 0 unseen, 1 seen and none caught; 1
  unseen too, Rattata is not seen.
- **Given** Pikachu's forms 0 and 2 caught, **when** form 5 is unseen,
  **then** 0 and 2 seen; uncaught whole, seen, not caught; unseen whole,
  not seen; Mew never seen, unseen, nothing.

Tests: `tests/pokedex/pokedex_test.gd::test_a_form_unseen_or_uncaught_a_species_with_none_left_not_seen`

### DEX-051 How many of a species were defeated is set, 0 at least, an unknown species not

- **Given** Rattata defeated once, **when** set to 7, **then** 7; an
  unknown species, 0; set to -1, 0.

Tests: `tests/pokedex/pokedex_test.gd::test_each_species_defeated_is_set_at_0_at_least_an_unknown_one_not`

### DEX-005 The debug tools fill the Pokédex shown and empty it

See DBG-021.

## What marks seen and caught

### DEX-006 A wild Pokémon is seen as it comes out

- **Given** a step in grass bringing out a Rattata, **when** it comes out,
  **then** Rattata is seen.

Tests: `tests/wild/step_test.gd::test_a_step_in_grass_brings_one_out_says_so_and_holds_the_player`,
`tests/wild/step_test.gd::test_a_double_comes_out_whole_its_second_unseen_until_a_battle_shows_it`

### DEX-041 A foe is seen as it comes on the battle field, its form with it

A trainer's Pokémon each as it is sent out, a wild double's two as they
appear; the player's own are not the battle's to see.

- **Given** a trainer with Flamon then an Aquamon of form 1, **when** the
  battle starts, **then** Flamon is seen and Aquamon is not; **when**
  Flamon faints and Aquamon comes, **then** Aquamon's form 1 is seen.
- **Given** a wild double of Flamon and Aquamon, **when** it starts,
  **then** both are seen.

Tests: `tests/battle/trainer_battle_test.gd::test_each_of_its_pokemon_is_seen_in_the_pokedex_as_it_comes_out_its_form_with_it`,
`tests/battle/double_battle_test.gd::test_both_foes_are_seen_in_the_pokedex_as_they_come`

Why: the reference marks them seen at the battle's end, every Pokémon sent
out; here as each appears, so the Pokédex is right during the battle and
whatever ends it.

### DEX-007 A Pokémon received is caught, its form with it; an egg is not even seen

In the party or, the party full, in a box.

- **Given** an Eevee of form 1, **when** it is added to the party, **then**
  form 1 is seen and caught.
- **Given** a Ralts egg, **when** it is added, **then** Ralts is not seen.

Tests: `tests/party/party_test.gd::test_added_bound_and_recorded_by_the_pokedex_an_egg_not`,
`tests/party/boxes_test.gd::test_the_party_receives_while_it_has_room_then_the_boxes_the_flag_says_where`

### DEX-008 A party restored from a save tells the Pokédex nothing

- **Given** a saved party with a Pichu and a Pokédex emptied, **when** the
  party is restored, **then** Pichu is not seen.

Tests: `tests/party/party_test.gd::test_kept_by_the_save_through_json_and_not_told_to_the_pokedex_again`

### DEX-009 A Pokémon evolved is caught under its new species

The Shedinja an evolution leaves behind too.

- **Given** a Nincada in the party, **when** it evolves into Ninjask,
  **then** Ninjask is caught.

Tests: `tests/party/evolution_test.gd::test_evolving_changes_its_species_and_ability_by_index_keeps_the_hp_lost_and_teaches`,
`tests/party/evolution_test.gd::test_ninjask_leaves_a_shedinja_behind_with_a_place_and_a_poke_ball`

### DEX-010 A wild Pokémon caught in battle is caught; a new species shows its entry while the player has the Pokédex

The new species: "Flamon's data was added to the Pokédex.", then its
entry. A species caught before, or the `pokedex` config's `condition` not
holding: no line, no entry, but caught all the same.

- **Given** Flamon never caught, **when** a ball catches one, **then**
  "Flamon's data was added to the Pokédex." is said and its entry opens.
- **Given** the Pokédex's condition not holding, **when** a Flamon is
  caught, **then** no entry opens and Flamon is caught.

Tests: `tests/battle/battle_screen_test.gd::test_a_ball_from_the_bag_catches_the_pokemon_its_entry_its_nickname_then_the_party`,
`tests/battle/battle_screen_test.gd::test_a_full_party_boxes_the_caught_one_no_nickname_no_entry_with_the_pokedex_closed`,
`tests/battle/battle_screen_test.gd::test_a_species_already_caught_no_entry_its_name_kept_no_nickname`

### DEX-045 Each Pokémon taken in or evolved counts its species caught; an egg does not

Received in the party or a box, caught in battle once, or evolved into:
one more of its species. A script may read and set it; an unknown species
counts none.

- **Given** nothing caught, **when** two Eevee and a Ralts egg are taken
  in, **then** 2 Eevee are caught, no Ralts.
- **Given** Nincada in the party, **when** it evolves into Ninjask,
  **then** one Ninjask is caught.

Tests: `tests/party/party_test.gd::test_each_pokemon_taken_in_counts_its_species_caught_an_egg_not`,
`tests/party/boxes_test.gd::test_the_party_receives_while_it_has_room_then_the_boxes_the_flag_says_where`,
`tests/party/evolution_test.gd::test_evolving_changes_its_species_and_ability_by_index_keeps_the_hp_lost_and_teaches`,
`tests/pokedex/pokedex_test.gd::test_each_species_caught_is_counted_set_at_0_at_least_an_unknown_one_not`

Why: Better than the reference: counted whether the player has the
Pokédex or not, as what is seen and caught; the reference counts none
before its Pokédex is given.

### DEX-011 Each foe knocked out counts as defeated; one caught does not

- **Given** a wild Flamon, **when** the player's Pokémon knocks it out,
  **then** one Flamon is defeated; caught instead, none is.

Tests: `tests/battle/battle_start_end_test.gd::test_a_foe_knocked_out_counts_as_seen_defeated_and_beaten`,
`tests/battle/battle_screen_test.gd::test_a_ball_from_the_bag_catches_the_pokemon_its_entry_its_nickname_then_the_party`

## Pokédexes

### DEX-012 A Pokédex numbers its species from its start, skipping those the game lacks

- **Given** a Pokédex starting at 10 listing Pikachu, an unknown `glitch`
  and Rattata's form 1, **when** its entries are read, **then** Pikachu is
  10 and Rattata 12, `glitch` left out and logged once.

Tests: `tests/pokedex/pokedex_test.gd::test_a_pokedex_numbers_its_species_from_its_start_and_skips_unknown_ones`

### DEX-013 A Pokédex is the game's registered one, else its folder's, else a source's

Of the same id, the game's wins over a source's.

- **Given** `johto` in the `dex` folder and `hoenn` given by a source,
  **when** each and `sinnoh` are asked for, **then** both are found and
  `sinnoh` is null, logged.
- **Given** a source that also gives `johto` and a registered `kanto`,
  **when** they are asked for, **then** the folder's `johto` and the
  registered `kanto`.

Tests: `tests/pokedex/pokedex_test.gd::test_registered_then_the_folder_s_then_a_source_s_the_game_s_win_an_unknown_one_logged`

### DEX-014 The national Pokédex is every species by national number, unless the game has its own

- **Given** five species, **when** the national Pokédex is read, **then**
  they come by national number, each numbered so; a game's `national`
  replaces it.

Tests: `tests/pokedex/pokedex_test.gd::test_the_national_one_is_every_species_by_national_number_unless_the_game_has_its_own`

### DEX-015 A species' number is its place in the Pokédex shown; 0 if not listed

A Pokédex numbered from 0 still lists its first species.

- **Given** a Pokédex from 4 listing Ivysaur and Pikachu, **when** their
  numbers are asked, **then** Pikachu is 5 there and 25 in the national
  one, Mew 0 there.

Tests: `tests/pokedex/pokedex_test.gd::test_a_species_number_is_the_pokedex_s_the_national_one_by_national_number`,
`tests/pokedex/pokedex_test.gd::test_a_pokedex_lists_its_species_numbered_from_0_too`

### DEX-016 Seen and caught are counted among a Pokédex's species only

Everything is recorded, whichever Pokédex the player has: a species out
of a Pokédex counts nowhere in it.

- **Given** Kanto listing three species and Mew caught, **when** Kanto's
  counts are read, **then** Mew is not among them; the national one counts
  it.

Tests: `tests/pokedex/pokedex_test.gd::test_counts_are_among_a_pokedex_s_species`

### DEX-017 The national Pokédex is counted and ordered without reading a species

With the species folder's index, its order too.

- **Given** species a source gives, read only when asked for, **when** the
  national Pokédex is counted and, with an index, ordered, **then** no
  species is read.

Tests: `tests/pokedex/pokedex_test.gd::test_the_national_count_reads_no_species_even_without_an_index`,
`tests/pokedex/pokedex_test.gd::test_counting_and_ordering_read_no_species_with_the_folder_s_index`

### DEX-018 The player's Pokédexes start from the config and grow one by one

`add_dex` gives one more, last, once; one shown at a time, the first
unless another of the player's is chosen.

- **Given** the config's `dexes` `["kanto"]`, **when** `national` is given
  twice and `sinnoh` once, **then** the player has Kanto and the national
  one; choosing one the player lacks shows Kanto.

Tests: `tests/pokedex/pokedex_test.gd::test_the_player_s_pokedexes_start_from_the_config_and_grow`

### DEX-042 A Pokédex taken from the player leaves at least one

`remove_dex` takes one of the player's; their last one, or one they lack,
stays as it is. The one shown, taken, is the first left.

- **Given** Kanto and the national one, Kanto shown, **when** Kanto is
  taken, **then** the national one alone, shown; taking it too does
  nothing, and the save keeps it so.

Tests: `tests/pokedex/pokedex_test.gd::test_a_pokedex_taken_from_the_player_leaves_the_last_one`

### DEX-019 A config with no Pokédex gives the national one

- **Given** `dexes` `[]`, **when** the game starts, **then** the player has
  the national Pokédex, and it is logged.

Tests: `tests/pokedex/pokedex_test.gd::test_an_empty_list_of_pokedexes_is_corrected`

### DEX-020 The screens' keys come from the config, its defaults kept unless given

An unknown key is dropped, logged; an empty one does nothing; an input
action Godot does not have is logged once.

- **Given** `actions` setting `forms` and an unknown `zoom`, **when** the
  config is read, **then** `cry` keeps its default and `zoom` is logged.

Tests: `tests/pokedex/pokedex_test.gd::test_the_screens_keys_keep_the_defaults_unless_given_and_drop_unknown_ones`,
`tests/pokedex/pokedex_test.gd::test_a_screen_key_needs_its_input_action_the_missing_one_logged_once`

## Saved

### DEX-021 The save keeps what was seen, caught and defeated, how many caught, and the player's Pokédexes

A new game has nothing seen and the config's Pokédexes; a save from before
battles counts none defeated, one from before the count none caught.

- **Given** Rattata's two forms seen, form 0 caught once, two defeated, Kanto
  given and shown, **when** the game is saved, a new one started and the
  save loaded, **then** all of it is back.

Tests: `tests/pokedex/pokedex_test.gd::test_saved_and_restored_whole_a_new_game_seeing_nothing`

### DEX-022 A save's card counts the species seen in the Pokédex shown

- **Given** Kanto shown, Rattata seen and Mew seen out of it, **when** the
  game is saved, **then** its card says 1.

Tests: `tests/pokedex/pokedex_test.gd::test_saved_and_restored_whole_a_new_game_seeing_nothing`

## The list

### DEX-023 The pause menu opens the Pokédex, its entry before the party's

The entry shows only while the `pokedex` config's `condition` holds.

- **Given** the engine, **when** the pause menu's entries are read,
  **then** `pokedex` comes first, then `pokemon`, and opens the list.
- **Given** a `condition` of `dex_given`, **when** the flag is set,
  **then** the entry shows, not before.

Tests: `tests/pokedex/pokedex_screen_test.gd::test_opened_by_the_pause_menu_from_the_engine`,
`tests/menu/menu_test.gd::test_the_pokemon_entry_follows_the_pokedex_shows_with_a_party_map_move_runs_common_event`,
`tests/core/wildgrass_test.gd::test_the_pokedex_entry_shows_while_the_pokedex_config_s_condition_holds`

### DEX-024 The list stops at the last species seen; one never seen is a row of dashes

Seen marked ○, caught ●; nothing seen, every row in dashes. A header
names the Pokédex and its counts; beside the list, the species under the
cursor, its picture once seen.

- **Given** Bulbasaur caught and Venusaur seen, **when** the list opens,
  **then** "● 001  Bulbasaur", "002  -----", "○ 003  Venusaur", and
  "Seen 2   Caught 1".

Tests: `tests/pokedex/pokedex_screen_test.gd::test_the_list_stops_at_the_last_species_seen_dashes_for_the_others`,
`tests/pokedex/pokedex_screen_test.gd::test_nothing_seen_shows_every_row_in_dashes`

### DEX-025 Up and down go round; left and right go ten, stopping at the ends

Cancel closes.

- **Given** fifteen rows on the first, **when** up, **then** the last;
  right from the eleventh, **then** the last.

Tests: `tests/pokedex/pokedex_screen_test.gd::test_up_and_down_go_round_left_and_right_go_ten`

### DEX-026 Only the rows in view are drawn, the view moving as little as it can

Six cards made once, filled again as the view moves, a scroll bar where
the list is longer; a short list hides the cards past its end and the
bar. The cards fit the list.

- **Given** fifteen rows, **when** the cursor goes down seven rows,
  **then** the same six cards show rows 3 to 8, the bar at 2.

Tests: `tests/pokedex/pokedex_screen_test.gd::test_a_long_list_makes_its_cards_once_and_fills_those_in_view_as_the_cursor_moves`,
`tests/pokedex/pokedex_screen_test.gd::test_a_short_list_hides_the_cards_past_its_end_and_the_bar`,
`tests/pokedex/pokedex_screen_test.gd::test_the_cards_in_view_fit_the_list`

Why: the reference reuses six buttons as the list scrolls; one card for
each row was slow on a national Pokédex of 807 species.

### DEX-027 A game's scene may place the view its own way

- **Given** a scene keeping the cursor on the third card, **when** the list
  opens, **then** the first card is empty, and the cards are filled again
  only when the view moves.

Tests: `tests/pokedex/pokedex_screen_test.gd::test_a_game_may_place_the_view_its_own_way_the_first_cards_empty`

### DEX-028 Confirm opens the entry of a species seen; on another, or no species, the buzzer

- **Given** the cursor on a species never seen, **when** confirm is
  pressed, **then** the `buzzer` sound plays and the list stays.

Tests: `tests/pokedex/pokedex_screen_test.gd::test_confirm_on_a_species_not_seen_or_on_no_species_buzzes`,
`tests/pokedex/pokedex_screen_test.gd::test_the_entry_of_a_species_seen_shows_what_is_known_once_caught`

### DEX-029 With `seen_only`, the list shows the species seen, and its key every species

The key turns back and forth, the cursor kept on the same species, else
the nearest row; each opening starts on the species seen. The key with no
action does nothing.

- **Given** `seen_only` and Venusaur under the cursor, **when** the `list`
  key is pressed, **then** every species shows, Venusaur still chosen.

Tests: `tests/pokedex/pokedex_screen_test.gd::test_the_seen_only_list_its_key_turning_to_every_species_on_the_same_one`,
`tests/pokedex/pokedex_screen_test.gd::test_the_list_key_does_nothing_without_an_action`

### DEX-030 `quiet_moves` takes the moves without the cursor sound

On the list and on the entry.

- **Given** `quiet_moves`, **when** the cursor moves, **then** no `cursor`
  sound plays.

Tests: `tests/pokedex/pokedex_screen_test.gd::test_quiet_moves_take_the_keys_without_the_cursor_sound`

### DEX-031 The `switch` action shows the player's next Pokédex

With a single one, nothing changes.

- **Given** Kanto then the national one and a `switch` action, **when** it
  is pressed, **then** the national Pokédex shows, on the same cards.

Tests: `tests/pokedex/pokedex_screen_test.gd::test_the_switch_action_shows_the_next_pokedex`

### DEX-032 The list says its words in the language shown

- **Given** French, **when** the list opens, **then** "Pokédex national
  Vus 0 Pris 0".

Tests: `tests/pokedex/pokedex_screen_test.gd::test_the_rows_say_their_words_in_the_language`

### DEX-048 The pointer over a row puts the cursor on it, a click opens it as confirm; the wheel and right button are keys

The engine's look and Studio's alike. Nothing while the entry is open.
The right button is cancel, the wheel up and down, one row a notch; in
the entry, the right button closes it and the wheel goes to the species
seen before or after.

- **Given** Ivysaur and Beedrill seen, **when** the pointer moves over the
  third card, **then** the cursor on the third row with the `cursor`
  sound; a click on a species not seen buzzes; a click on Ivysaur opens
  its entry, where the wheel goes to Beedrill and back, and the right
  button closes it.

Tests: `tests/pokedex/pokedex_screen_test.gd::test_the_pointer_moves_the_cursor_a_click_opens_the_right_button_and_wheel_are_keys`

## The entry

### DEX-033 A species seen shows its picture, number, name and genus; once caught, the rest

The types, weight, height and description, else question marks.

- **Given** Bulbasaur seen and Venusaur caught, **when** their entries
  show, **then** Bulbasaur's genus and "?????", Venusaur's types, weight,
  height and description.

Tests: `tests/pokedex/pokedex_screen_test.gd::test_the_entry_of_a_species_seen_shows_what_is_known_once_caught`

Why: the genus no longer waits for the catch: a species seen gives its
number, name and genus. Chosen by Ludovic, 2026-12-07.

### DEX-034 Up and down go to the species seen before or after, stopping at the ends

`wraps` goes round; a lone species stays. Cancel goes back to the list, on
that species.

- **Given** the entry of Venusaur, the last seen, **when** down is
  pressed, **then** Venusaur stays; with `wraps`, the first seen comes.

Tests: `tests/pokedex/pokedex_screen_test.gd::test_the_entry_of_a_species_seen_shows_what_is_known_once_caught`,
`tests/pokedex/pokedex_screen_test.gd::test_up_and_down_may_go_round_the_species_seen`,
`tests/pokedex/pokedex_screen_test.gd::test_a_lone_species_seen_stays_when_going_round`

Why: the reference goes round; `wraps` gives its way.

### DEX-035 The entry cries as it shows, and at the `cry` key the form shown

`cry_on_open` off: only at the key.

- **Given** Bulbasaur's two forms seen, the second shown, **when** the
  `cry` key is pressed, **then** the second form's cry plays.

Tests: `tests/pokedex/pokedex_screen_test.gd::test_the_entry_cries_as_it_shows`,
`tests/pokedex/pokedex_screen_test.gd::test_the_cry_key_cries_the_form_shown_and_the_entry_may_not_cry_as_it_shows`

### DEX-046 The entry's `habitat` key opens the world map where the species lives

The form and gender shown go with it (`form`, `female`), for its icon. With no world map, the `buzzer` sound. A look whose world map is not drawn
yet turns it off (`shows_habitat`): the key does nothing.

- **Given** Rattata's entry, **when** the `habitat` key is pressed,
  **then** the world map opens in `habitat` on Rattata; cancel comes back.
- **Given** its form 1 female shown, **when** the key is pressed,
  **then** the world map has form 1, female.

Tests: `tests/maps/world_map_screen_test.gd::test_the_entry_s_habitat_key_opens_the_world_map_on_its_species`,
`tests/maps/world_map_screen_test.gd::test_the_entry_s_habitat_key_does_nothing_when_its_look_shows_no_habitat`,
`tests/pokedex/pokedex_screen_test.gd::test_the_entry_s_habitat_key_buzzes_with_no_world_map`

### DEX-047 A species shown alone is one page, its form and gender as given

Opened with `species` (and `form`, `female`) instead of the list's rows,
as a script opens it: the Pokédex says whether it was seen and caught;
cancel closes, the `cry` key cries a species seen, the `forms` and
`habitat` keys buzz, up and down are not taken. A species not seen cries
never; an unknown one opens nothing.

- **Given** Bulbasaur caught, its form 1 seen, **when** it is shown alone,
  form 0, female, **then** one row, number 1, seen and caught, only that
  form, its female picture; shown with form 1 (and a list's
  index, not read), form 1's name.
- **Given** Ivysaur not seen, **when** it is shown alone, **then** its
  number and name, its details unknown; no cry as it opens nor at the
  key.
- **Given** the page alone, **when** down, the `forms` key, then the
  `habitat` key are pressed, **then** down is not taken, the same
  species, two buzzers; cancel closes it.

Tests: `tests/pokedex/pokedex_screen_test.gd::test_a_species_shown_alone_is_one_page_its_form_and_gender_as_given`,
`tests/pokedex/pokedex_screen_test.gd::test_a_species_not_seen_shows_alone_as_not_caught_and_an_unknown_one_opens_nothing`,
`tests/pokedex/pokedex_screen_test.gd::test_alone_cancel_closes_cry_cries_a_species_seen_forms_and_habitat_buzz`

Why: the reference's page opened by an event is a page of its own, with
no list to go round, its cry key silent for a species not seen.

### DEX-036 The `forms` key goes through the forms seen, and the female picture

Up to `max_form` (29); a female picture where the species is not all one
gender; the form's own name, picture, types, weight and height. A single
one to show: the buzzer.

Why: the forms seen are one record, whatever the Pokédex; every form seen
shows, and counts as seen, in a regional Pokédex too. The reference keeps
a regional Pokédex to its region's forms: a difference, chosen.

- **Given** Bulbasaur caught, its forms 1 and 30 seen, half female with a
  female picture, **when** the key is pressed, **then** form 0, its female
  picture, form 1, then form 0 again; form 30 never.
- **Given** an all-female species, **when** the key is pressed, **then**
  the buzzer.

Tests: `tests/pokedex/pokedex_screen_test.gd::test_the_forms_key_goes_through_the_forms_seen_and_a_female_picture`,
`tests/pokedex/pokedex_screen_test.gd::test_the_forms_key_buzzes_with_a_single_form_and_a_one_gender_species`

### DEX-037 The entry opens on the form listed, else on the first seen

- **Given** only Bulbasaur's form 1 seen, **when** its entry opens,
  **then** form 1 shows.

Tests: `tests/pokedex/pokedex_screen_test.gd::test_the_entry_starts_on_the_form_seen_when_the_listed_one_was_not`,
`tests/pokedex/pokedex_screen_test.gd::test_the_entry_opened_on_a_form_starts_on_it`

### DEX-038 Weight and height take the language's decimal point

- **Given** French, **when** a caught entry shows, **then** "Poids : 6,9
  kg" and "Taille : 0,7 m".

Tests: `tests/pokedex/pokedex_screen_test.gd::test_the_weight_and_the_height_take_the_language_s_decimal_point`

Why: the reference writes "310.00 kg" in French.

### DEX-044 A language may write the weight in pounds and the height in feet and inches

The language's line chooses: `{weight}` in kilograms or `{pounds}`, rounded
up to the hundredth then written with the screen's figures; `{height}` in
metres or `{feet}` and `{inches}`, the inches cut down and written in two
figures. A kilogram is 2.20462 pounds, a metre 39.3701 inches, as the
reference counts them.

- **Given** "Weight: {pounds} lbs." and `Height: {feet}'{inches}"`, **when**
  Bulbasaur's entry shows (6.9 kg, 0.7 m), **then** "Weight: 15.2 lbs."
  and `Height: 2'03"`; with two figures, 15.22; 10 kg is 22.05, 100 kg
  220.47, 500 kg 1102.31; 2 m is 6'06", 0.3 m 0'11", 2.54 m 8'04".

Tests: `tests/pokedex/pokedex_screen_test.gd::test_a_language_may_write_the_weight_in_pounds_and_the_height_in_feet_and_inches`

## A Studio project

### DEX-039 Studio's Pokédexes are the engine's; the regional one is the player's

A broken file is logged; a game's own Pokédexes stay.

- **Given** Studio's `regional.json` from 0, **when** the project is read,
  **then** a Pokédex `regional` starting at 0, Studio's name, the player's
  only one.

Tests: `tests/studio/species_test.gd::test_studio_s_pokedexes_become_the_engine_s_the_regional_one_shown_first`

### DEX-043 In a Studio project, a script's `$pokedex` marks a species seen and switches the Pokédex shown

See STU-107.

### DEX-040 Without a regional one, the national; the list of the species seen; the menu's entry by switch 100

- **Given** a Studio project with no Pokédex, **when** it is read,
  **then** the player has the national one, `seen_only`, and the menu's
  Pokédex shows while switch 100 is on.
- **Given** a game's `pokedex.json`, **when** the maps are imported,
  **then** `seen_only` and `condition` `switch_100` are written into it,
  its own fields kept.

Tests: `tests/studio/species_test.gd::test_without_a_regional_pokedex_the_national_one_is_shown_the_species_seen_only`,
`tests/studio/maps_configs_test.gd::test_the_pokedex_s_list_and_menu_switch_go_into_its_config_its_other_fields_kept`

Why: the reference's menu shows the Pokédex while its switch 100 is on;
kept as it is, though the Pokédex then leaves the menu until a project's
story turns it on. Chosen by Ludovic, 2026-12-07.
