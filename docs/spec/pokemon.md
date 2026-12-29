# Pokémon

This page states what the engine does for Pokémon today: their species and
types, natures, a Pokémon and the party, growing (levels, moves, TMs,
evolution), the zones, the eggs and the day care; and why where it differs
from the reference. How to use them: the wiki's
[Add a Pokémon](../wiki/Add-a-Pokemon.md),
[Give the player a Pokémon](../wiki/Give-the-player-a-Pokemon.md),
[Make Pokémon grow](../wiki/Make-Pokemon-grow.md),
[Run a day care](../wiki/Run-a-day-care.md).

## Species and types

### PKM-001 A species is the game's own first, then its folder's, then a source's

Each is read once, the first time it is asked for.

- **Given** Pikachu registered by the game, Bulbasaur in `pokemon/` and Mew
  from a source, **when** each is asked for twice, **then** each is found,
  and the source is asked for Mew once.
- **Given** a Squirtle of the game's and one from a source, **when** it is
  asked for, **then** the game's.

Tests: `tests/pokemon/species_test.gd::test_registered_then_the_folder_s_then_a_source_s_each_read_once`,
`tests/pokemon/species_test.gd::test_a_game_s_species_wins_over_a_source_s_and_the_id_is_filled`,
`tests/studio/species_test.gd::test_every_species_is_listed_unread_and_a_game_s_wins`

### PKM-002 An unknown species is none, logged once

- **Given** no `missingno`, **when** it is asked for twice, or made,
  **then** none, and one line in the log.

Tests: `tests/pokemon/species_test.gd::test_an_unknown_species_or_a_resource_of_another_class_is_logged_once`,
`tests/party/pokemon_test.gd::test_an_unknown_species_is_logged_and_makes_none`

### PKM-003 A form the species does not have is its form 0

- **Given** Rattata with forms 0 and 1, **when** form 5 is asked for, or a
  Rattata of form 5 is made, **then** form 0, and a warning once.

Tests: `tests/pokemon/species_test.gd::test_a_form_it_does_not_have_is_its_form_0_logged_once`,
`tests/party/pokemon_test.gd::test_a_form_the_species_has_not_is_form_0`

### PKM-004 Every species is listed by national number, then by id

- **Given** Ivysaur (2), Nidoran and Alpha (29), Mew (151), **when** every
  species is asked for, **then** Ivysaur, Alpha, Nidoran… Mew; listing
  their ids reads none.

Tests: `tests/pokemon/species_test.gd::test_ids_read_nothing_and_all_reads_every_species_by_national_number`

### PKM-005 A picture falls back from female, then from shiny, to the plain one

- **Given** a form with a front, a shiny front and a female front, **when**
  the shiny female front is asked for, **then** the shiny front; with no
  shiny front, the female one.

Tests: `tests/pokemon/species_test.gd::test_a_picture_falls_back_from_female_then_from_shiny_and_loads_once`,
`tests/pokemon/species_test.gd::test_a_missing_picture_or_cry_is_reported_once_and_the_next_variant_shows`

### PKM-006 A missing picture or cry is reported once and not tried again

- **Given** Eevee's shiny front and cry naming files that are not there,
  **when** each is asked for twice, **then** the plain front shows, no cry
  plays, and each file is reported once.

Tests: `tests/pokemon/species_test.gd::test_a_missing_picture_or_cry_is_reported_once_and_the_next_variant_shows`,
`tests/pokemon/species_test.gd::test_a_missing_file_is_tried_once`,
`tests/pokemon/species_test.gd::test_a_species_read_by_all_reports_its_missing_pictures_too`

### PKM-007 Types are the game's own first, then its folder's, then a source's

- **Given** Fire registered, Water in `types/`, Ice from a source, **when**
  each is asked for, **then** each is found; `shadow` is not.

Tests: `tests/pokemon/types_test.gd::test_registered_then_the_folder_s_then_a_source_s`

### PKM-008 A move's factor against two types is both factors multiplied

A type it does not name counts 1; an unknown type counts 1, logged once.

- **Given** Fire ×2 against Grass and ×0.5 against Water and Rock, **when**
  it hits Grass/Poison, then Water/Rock, **then** ×2, then ×0.25.

Tests: `tests/pokemon/types_test.gd::test_factors_multiply_and_a_type_not_named_counts_1`,
`tests/pokemon/types_test.gd::test_an_unknown_type_is_logged_once_and_counts_1`

### PKM-009 In a Studio project, Studio's species and types are the game's, in Studio's words

Every field, each form's own texts, types and pictures; the generation
from the national number; a species or type of the game's own wins.

- **Given** Studio's Rattata, **when** it is shown in French, **then** its
  genus is "Pokémon Souris"; its generation is 1.

Tests: `tests/studio/species_test.gd::test_studio_s_species_become_the_engine_s`,
`tests/studio/species_test.gd::test_another_form_has_its_own_texts_types_and_pictures`,
`tests/studio/species_test.gd::test_the_names_say_studio_s_words_in_the_language`,
`tests/studio/species_test.gd::test_the_generation_follows_the_national_number`,
`tests/studio/species_test.gd::test_studio_s_types_become_the_engine_s`

### PKM-010 Imported, a Studio project's species and types become the game's own files

Their texts become keys with their words in each language; their pictures
and cries are copied, a file already there the same not copied again;
imported twice, the files are the same.

- **Given** Studio's Pichu, **when** it is imported, **then**
  `pokemon/pichu.tres`, its name `species.pichu.name`, its front, shiny
  front and cry copied into the game.

Tests: `tests/studio/data_import_test.gd::test_species_become_the_game_s_their_pictures_and_cry_copied`,
`tests/studio/data_import_test.gd::test_species_imported_twice_are_the_same_files_their_forms_named_by_place`,
`tests/studio/data_import_test.gd::test_a_file_copied_already_the_same_is_not_copied_again`,
`tests/studio/data_import_test.gd::test_types_and_their_names`

## Natures and levels

### PKM-011 A nature is found by its number among those the game has

A number no nature has gives none, logged.

- **Given** Hardy (0), Lonely (1) and Brave (2) from a source, **when**
  number 2 is asked for, **then** Brave; the natures count 3.

Tests: `tests/pokemon/moves_abilities_natures_test.gd::test_natures_are_counted_and_found_by_number`,
`tests/pokemon/moves_abilities_natures_test.gd::test_a_nature_registered_later_is_counted`,
`tests/pokemon/moves_abilities_natures_test.gd::test_a_number_no_nature_has_is_logged`

### PKM-012 A nature raises a stat and lowers another; the others it leaves

- **Given** Adamant (attack 110, special attack 90), **when** its factors
  are read, **then** 110, 90, and 100 for speed.

Tests: `tests/pokemon/moves_abilities_natures_test.gd::test_a_nature_s_factor_and_a_stat_it_does_not_name`,
`tests/party/pokemon_test.gd::test_the_stats_follow_the_reference_s_formulas`

### PKM-013 Experience follows the six curves of the reference

An unknown curve counts as normal.

- **Given** each curve, **when** the experience of level 100 is read,
  **then** 800 000, 1 000 000, 1 250 000, 1 059 860, 600 000 and 1 640 000.

Tests: `tests/pokemon/experience_test.gd::test_each_curve_at_level_100`,
`tests/pokemon/experience_test.gd::test_the_parabolic_curve_starts_at_1_then_follows_its_formula`,
`tests/pokemon/experience_test.gd::test_the_erratic_curve_changes_formula_at_50_68_98_and_100`,
`tests/pokemon/experience_test.gd::test_the_fluctuating_curve_changes_formula_at_15_and_35`,
`tests/pokemon/experience_test.gd::test_divisions_round_down_at_each_step`,
`tests/pokemon/experience_test.gd::test_an_unknown_curve_counts_as_normal`

### PKM-014 One level limit: the `pokemon` config's `max_level`

100 by default; below 1 it is 100, logged. A game may change it during
play; the save keeps it. A Studio project's import writes Studio's highest
level, unless the game has its own config.

- **Given** a `max_level` of 70, **when** the limit is raised to 80 and the
  game saved and loaded, **then** 80.

Tests: `tests/pokemon/moves_abilities_natures_test.gd::test_the_pokemon_config_s_max_level`,
`tests/party/pokemon_test.gd::test_the_level_limit_is_the_config_s_and_kept_by_the_save`,
`tests/studio/data_import_test.gd::test_the_highest_level_unless_the_game_has_its_own`

Why: the reference has three level bounds, read differently by levels and
by items; the engine has one.

## The player

### PKM-015 A new player is a boy, with an id drawn below 2^30

The girl has her own name and an id made from the boy's.

- **Given** a new game, **when** the player is read, **then** a boy named
  by the engine's word, an id below `0x3FFFFFFF`; as a girl, her own name
  and the boy's id `xor 0x28F4AB4C`.

Tests: `tests/party/trainer_test.gd::test_a_new_trainer_is_a_boy_with_the_default_names_and_an_id_drawn`,
`tests/party/trainer_test.gd::test_the_girl_has_her_own_name_and_id`

### PKM-016 The id shown is the last five digits

- **Given** an id of 123456789, **when** it is shown, **then** 56789.

Tests: `tests/party/trainer_test.gd::test_the_id_shown_keeps_five_digits`

### PKM-017 The save keeps the player; `{player}` says its name

- **Given** Remi, as a girl, **when** the game is saved and loaded,
  **then** the same id, names and gender; "Hello {player}!" says the name
  played.

Tests: `tests/party/trainer_test.gd::test_kept_by_the_save_through_json`,
`tests/party/trainer_test.gd::test_player_in_a_text_says_the_name`

### PKM-086 The player wins the badges the `trainer` config lists, each once

`badge_1` to `badge_8` by default, in a trainer card's order. A badge
given again counts once; `badges_changed` is told of each change; a new
game has none.

- **Given** the default list, **when** `badge_3` is given twice and
  `badge_8` once, **then** 2 badges; `badge_3` taken back, 1.

Tests: `tests/party/trainer_test.gd::test_badges_are_given_taken_and_counted_once_each`,
`tests/party/trainer_test.gd::test_the_config_lists_eight_badges_and_drops_empty_and_repeated_ids`

Why: the reference numbers its badges, 8 for each of 6 regions, and a
wrong number is only logged as an event runs; a game names its own here.
Chosen by Ludovic, 10/12/2026.

### PKM-087 A badge the config does not list is refused, logged once

- **Given** the badges `boulder` and `cascade`, **when** `badge_1` is
  given twice, **then** refused, one warning.

Tests: `tests/party/trainer_test.gd::test_a_badge_the_config_does_not_list_is_refused_and_logged_once`

### PKM-088 The save keeps the badges won; an older save has none

A badge the config no longer lists is left out.

- **Given** `badge_5` and `badge_2` won, **when** the game is saved and
  loaded, **then** both, saved in the config's order.

Tests: `tests/party/trainer_test.gd::test_badges_are_saved_in_the_config_s_order_and_an_old_save_has_none`

### PKM-089 `badge:<id>` holds once that badge is won, `badges:<n>` from `n` badges

A story value named `badges` stays the game's own.

- **Given** 2 badges, **when** `badges:2` and `badges:3` are checked,
  **then** the first holds, not the second; `badges >= 1` reads the story
  value, unset: it does not hold.

Tests: `tests/party/trainer_test.gd::test_conditions_read_a_badge_won_and_at_least_a_count`

Why: one count of badges, the trainer's: the battles' money lost and the
save cards read it too. Chosen by Ludovic, 10/12/2026.

### PKM-090 In a Studio project, the badges are 6 regions of 8, as its scripts number them

`$trainer.set_badge(n, region = 1, value = true)`, `has_badge?`,
`badge_obtained?`, `badge_counter`: region `r`'s badge `n` is
`badge_<(r − 1) × 8 + n>`. Out of range, logged and nothing changes.

- **Given** a Studio project, **when** a script sets badge 1 and badge 2
  of region 2, **then** `badge_1` and `badge_10`; `set_badge(9)` and
  `set_badge(8, 7)` are logged and change nothing.

Tests: `tests/studio/script_context_test.gd::test_studio_s_badges_are_six_regions_of_eight_given_taken_and_counted`

Why: the reference takes a region below 1 as an index from the end of
its list; here it is logged, as a region past 6.

### PKM-091 A new game keeps the day it started; an older save has none

The computer's time when the game is made, kept by the save; the card
shows its day in the computer's time zone.

- **Given** a game made on 15 March 2026 at noon UTC, **when** it is
  saved and loaded, **then** the same time.
- **Given** a game made at half past midnight UTC on 15 March 2026,
  **when** its day is read at UTC+1, **then** 15/3/2026; at UTC−1,
  14/3/2026.
- **Given** a save made before the date was kept, **when** it is loaded,
  **then** no date.

Tests: `tests/party/trainer_test.gd::test_a_new_trainer_is_started_now_and_the_save_keeps_it`,
`tests/party/trainer_test.gd::test_the_start_date_is_the_day_in_the_computer_s_time_zone`,
`tests/party/trainer_test.gd::test_a_game_saved_before_the_start_was_kept_has_no_start_date`

Why: the reference writes the day its game started on the card; its old
saves had it from the start, an engine's older ones cannot. Chosen by
Ludovic, 10/12/2026.

## Making a Pokémon

### PKM-018 A Pokémon is made in the reference's order, each draw from one generator

Its code, its gender, its six IVs, its held item, its ability; seeded the
same, the same Pokémon. Its EVs 0, its friendship the species' base, its
HP full.

- **Given** the engine's generator seeded with 3, **when** Pichu is made
  twice, **then** the same code, IVs and gender.

Tests: `tests/party/pokemon_test.gd::test_made_in_the_reference_s_order`,
`tests/party/pokemon_test.gd::test_the_engine_s_maker_draws_by_its_generator`,
`tests/party/pokemon_test.gd::test_codes_are_drawn_on_32_bits_below_0xffffffff`

### PKM-019 Anything given is kept and not drawn

- **Given** a gender, IVs, a held item and an ability, **when** Pichu is
  made, **then** only its code is drawn; an IV past 31 is 31.

Tests: `tests/party/pokemon_test.gd::test_options_given_are_not_drawn`

### PKM-020 Caught by the player, now, at its level, in the current zone, in a Poké Ball

Given another trainer's name, it is not the player's.

- **Given** the player on a map of the zone `pallet`, **when** Pichu is
  made at level 10, **then** a Poké Ball, the time now, level 10,
  `pallet`, the player's name and id.

Tests: `tests/party/pokemon_test.gd::test_made_in_the_reference_s_order`,
`tests/party/pokemon_test.gd::test_the_zone_it_is_caught_in_is_the_current_one`,
`tests/party/pokemon_test.gd::test_options_given_are_not_drawn`

### PKM-021 Its level is at least 1, and not bound by the level limit

- **Given** a level of 0, then of 120, **when** Pichu is made, **then**
  level 1, then 120.

Tests: `tests/party/pokemon_test.gd::test_the_level_is_at_least_1_and_not_bounded_by_the_limit`

### PKM-022 Shiny when the low 16 bits of its code are below 16

One chance in 4096.

- **Given** a code ending in `000F`, then `0010`, **when** Pichu is made,
  **then** shiny, then not.

Tests: `tests/party/pokemon_test.gd::test_a_code_whose_low_16_bits_are_below_16_is_shiny`

### PKM-023 The Shiny Charm gives two more tries, at any rate

- **Given** the Shiny Charm in the bag, **when** Pichu is made and its
  first two codes are not shiny, **then** a third is drawn; a shiny one
  stops the draws.

Tests: `tests/party/pokemon_test.gd::test_the_shiny_charm_gives_two_more_tries`,
`tests/party/pokemon_test.gd::test_the_shiny_charm_gives_its_tries_at_any_rate`

### PKM-164 With no rate said, a Pokémon is shiny once in the `rules` config's `shiny_rate`

4096, or 8192 up to the fifth generation (FND-060). A wild one's is the
`encounters` config's.

- **Given** generation 5, **when** a code ending in `0008` is drawn,
  **then** not shiny; in `0007`, shiny.

Tests: `tests/party/pokemon_test.gd::test_the_shiny_rate_unsaid_is_the_generation_s`

### PKM-024 A shiny rate is drawn once, by the code

One chance in `n`; -1 never. The code is rewritten only when it says
otherwise than the rate.

- **Given** a rate of 2, **when** a code ending in `7FFF` is drawn,
  **then** shiny, its low bits made 0; ending in `8000`, not, the code
  kept.
- **Given** a Studio script's `add_pokemon(&"eevee", 5, 3)`, **when** its
  code is drawn, **then** that one draw decides, one chance in three.

Tests: `tests/party/pokemon_test.gd::test_a_shiny_rate_decides_from_the_code_rewritten_only_when_it_disagrees`,
`tests/studio/script_context_party_test.gd::test_add_pokemon_s_shiny_chances_drawn_once_by_the_maker`

Why: the chance was drawn twice, by the wild encounter or Studio's
`add_pokemon`, then by the maker, and the Shiny Charm never counted there;
one draw, in the maker alone, makes it count everywhere. Changed
2026-12-08, one tool for one subject.

### PKM-141 A shiny chance is one more draw after the code's; more tries add to the Shiny Charm's

`shiny_chance` (0 to 1) draws once, after the code, and makes the
Pokémon shiny below it, as a Studio group's rate; `shiny: false` still
wins. Not given, nothing more is drawn. `shiny_tries` adds tries at the
code to the Shiny Charm's (a fishing chain's, ENC-067). Each Pokémon made
is told (`pokemon_made`).

- **Given** a chance of 0.25 and codes never shiny, **when** 2000 are
  made, **then** about 500 are shiny; with `shiny: false`, none.
- **Given** 2 more tries, **when** the first two codes are not shiny,
  **then** a third is drawn.

Tests: `tests/party/shiny_chance_test.gd::test_a_shiny_chance_is_one_more_draw_after_the_code_s`,
`tests/party/shiny_chance_test.gd::test_more_tries_add_to_the_shiny_charm_s`

### PKM-025 Shininess may be forced either way

- **Given** `shiny: false`, **when** a shiny code is drawn, **then** the
  Pokémon is not shiny.

Tests: `tests/party/pokemon_test.gd::test_shiny_forced_either_way`

### PKM-026 Its gender follows the species' rate; genderless, all male or all female win over a gender given

- **Given** Azurill, 75 % female, **when** the draw is 74, then 75,
  **then** female, then male.
- **Given** Magnemite (-1), **when** it is made female, **then** it has no
  gender.

Tests: `tests/party/pokemon_test.gd::test_female_below_the_rate_male_from_it`,
`tests/party/pokemon_test.gd::test_the_rate_wins_over_a_gender_given_at_minus_1_0_and_100`

### PKM-027 Its nature comes from its code, else the one given

The code's high 16 bits modulo the natures' count; a nature given by its
id or its number.

- **Given** three natures and a code of `0x00070000`, **when** Pichu is
  made, **then** nature 1; given Brave, Brave.

Tests: `tests/party/pokemon_test.gd::test_the_nature_from_the_code_s_high_bits_modulo_the_count`

### PKM-028 Unown's form follows its code, Meowstic's its gender

- **Given** a code of 30, **when** Unown is made, **then** form 2; a
  female Meowstic is form 1.

Tests: `tests/party/pokemon_test.gd::test_unown_s_form_follows_its_code_meowstic_s_its_gender`

### PKM-138 Burmy made with no form given wears the cloak of where the player stands

As the reference's: Plant in grass, Trash on bare ground inside, Sandy
anywhere else (a cave, sand, water, bare ground outside), and Sandy with
no player or no map. The place is the battle place of the player's cell
and the map's `outside` (`player_place()` of `WgEncountersService`, the
maker's `where`). A form given is kept; a wild group's -1 is left to the
rule. This is not the cloak a battle gives as it ends (BTL-181), which
puts Plant on bare ground outside.

- **Given** the player in grass inside, **when** Burmy is made, **then**
  Plant; on bare ground inside, Trash; outside on bare ground or on water,
  Sandy.
- **Given** form 1 given, **then** form 1.

Tests: `tests/party/made_forms_test.gd::test_burmy_s_cloak_is_trash_on_bare_ground_inside_plant_in_grass_sandy_else`,
`tests/party/made_forms_test.gd::test_a_burmy_made_takes_the_cloak_of_where_the_player_stands`

### PKM-139 Deerling and Sawsbuck made with no form given take the season of the date

As the reference's: Spring (0) from March 21, Summer (1) from June 21,
Autumn (2) from September 21, Winter (3) from December 21; a 13th month,
Spring. The date is the maker's `date`: the player's calendar, or in a
Studio project or a game made of one the game's calendar (variables
15 and 16), the player's with switch 7; the player's again once Studio's
bindings are released, unless the game gave its own since. A form given is kept.

- **Given** July 2, **when** Deerling is made, **then** Summer; October 2,
  Sawsbuck Autumn.
- **Given** a Studio project, month 7 of the game's calendar, **then**
  Summer; month 13, Spring; with switch 7, the player's calendar.
- **Given** a Deerling of the party, a Sawsbuck roaming and one in a box,
  all in Summer, **when** a game is loaded on October 2, **then** all are
  in Autumn; a Burmy keeps its cloak.

Tests: `tests/party/made_forms_test.gd::test_deerling_s_season_turns_on_the_21st_of_march_june_september_and_december`,
`tests/party/made_forms_test.gd::test_deerling_and_sawsbuck_made_take_the_season_of_the_date`,
`tests/party/made_forms_test.gd::test_a_game_loaded_gives_deerling_and_sawsbuck_today_s_season`,
`tests/party/made_forms_test.gd::test_in_a_studio_project_the_season_is_the_game_s_calendar_s_or_the_player_s_clock_s`,
`tests/studio/bindings_test.gd::test_the_clock_the_dive_and_the_paths_costs_are_bound`,
`tests/studio/bindings_test.gd::test_released_everything_is_given_back`,
`tests/studio/bindings_test.gd::test_released_a_date_the_game_gave_since_is_kept`

### PKM-029 It knows the last four moves it learnt by level, in level order

A move the game does not have is left out, logged.

- **Given** Pichu learning two moves at 1, one at 5, one at 8, one at 10
  and one at 13, **when** it is made at level 10, **then** the last four
  by level, the oldest first, each with full PP.

Tests: `tests/party/pokemon_test.gd::test_the_moves_learnt_by_level_the_last_four_in_level_order`,
`tests/party/pokemon_test.gd::test_a_move_the_game_has_not_is_left_out`

### PKM-030 A move given takes its place, an empty one takes it away; one it knows already moves there

The move there takes the old place; past its last move it stays where it
is; given twice, it ends at its last place. It never knows a move twice.

- **Given** Pichu knowing Thunder Shock, Tail Whip, Sweet Kiss, Charm,
  **when** it is made with Charm first, **then** Charm, Tail Whip, Sweet
  Kiss, Thunder Shock.
- **Given** the same Pichu, **when** it is made with an empty move first
  and Nasty Plot third, **then** Tail Whip, Nasty Plot, Charm: the empty
  one takes its place away, those after it move up, as the reference's
  `__remove__`.

Tests: `tests/party/pokemon_test.gd::test_moves_given_replace_from_the_first`,
`tests/party/pokemon_test.gd::test_a_move_given_already_known_moves_there_and_the_one_there_takes_its_place`,
`tests/party/pokemon_test.gd::test_a_move_given_already_known_past_the_last_stays_where_it_is`,
`tests/party/pokemon_test.gd::test_a_move_given_twice_is_known_once_at_its_last_place`,
`tests/party/pokemon_test.gd::test_a_move_given_empty_takes_its_place_away_those_after_moving_up`

Why: the reference replaces by place alone, and the Pokémon may know a
move twice.

### PKM-031 Its held item and its ability are drawn by the species' chances

The ability: 49 in 100 the first, 49 the second, 2 the hidden one.

- **Given** Pichu holding an Oran Berry 50 % and a Sitrus Berry 5 %,
  **when** the draw is 49, 50, 55, **then** an Oran Berry, a Sitrus Berry,
  nothing.

Tests: `tests/party/pokemon_test.gd::test_the_held_item_walks_down_the_chances`,
`tests/party/pokemon_test.gd::test_the_ability_49_49_2`

### PKM-032 Its stats are the reference's; Shedinja has 1 HP

- **Given** a lonely Pichu at 50 with 252 HP EVs, **when** its stats are
  read, **then** 127 HP and 66 attack; a Shedinja has 1 HP.

Tests: `tests/party/pokemon_test.gd::test_the_stats_follow_the_reference_s_formulas`,
`tests/party/pokemon_test.gd::test_shedinja_has_1_hp`

## A Pokémon

### PKM-033 Its friendship stays within 0 and 255, whoever sets it

A save that says otherwise included.

- **Given** a friendship of 253, **when** 10 are added, **then** 255; a
  save saying 999 gives 255; a Studio script's `loyalty = 300` gives 255.

Tests: `tests/party/pokemon_test.gd::test_a_pokemon_keeps_its_friendship_within_its_bounds_whoever_sets_it`,
`tests/party/pokemon_test.gd::test_options_given_are_not_drawn`,
`tests/studio/script_context_party_test.gd::test_actors_as_studio_s_scripts_see_the_party`

Why: the bound was written six times (items, battles, the catch, the
maker, Studio's words); the Pokémon now keeps it itself. Changed
2026-12-09, one tool for one subject.

### PKM-034 At 0 HP its status ends; healed, its HP, status and PP are full

An egg is never alive.

- **Given** a burnt Pichu, **when** its HP are set to 0, **then** it has
  fainted and is not burnt; healed, its HP, PP and status are back.

Tests: `tests/party/pokemon_test.gd::test_hp_at_0_ends_the_status_and_heal_restores_all`

### PKM-035 Learning a fifth move forgets the oldest; a move it knows is not learnt again

- **Given** Pichu with four moves, **when** it learns Thunderbolt,
  **then** its first move is forgotten; learning Charm, which it knows,
  does nothing.

Tests: `tests/party/pokemon_test.gd::test_learn_as_when_growing_the_oldest_forgotten`

### PKM-036 Its level set stays within 1 and the level limit, its experience that level's

- **Given** a limit of 30, **when** Pichu's level is set to 50, **then**
  level 30, its experience 27 000; set to -3, level 1.

Tests: `tests/party/pokemon_test.gd::test_set_level_within_the_limit_its_experience_that_level_s`

### PKM-037 Its form changes only to one its species has, its ability following by its place

An ability given stays.

- **Given** Rotom with its second ability, **when** its form is set to 2,
  **then** form 2's second ability; form 7, refused.

Tests: `tests/party/pokemon_test.gd::test_set_form_to_one_its_species_has_its_ability_following`

### PKM-095 Keldeo's form follows Secret Sword, learnt, forgotten or replaced, its ability following

As the reference works it out again: form 1 while it knows Secret Sword,
form 0 otherwise. A move put in place of another takes its full PP and is
among the moves it has known.

- **Given** Keldeo, **when** it learns Secret Sword, **then** form 1 and
  form 1's ability; forgotten, form 0; put in place of its second move,
  form 1 again.

Tests: `tests/party/pokemon_test.gd::test_keldeo_s_form_follows_secret_sword_learnt_forgotten_or_replaced`

### PKM-096 Made or set, Keldeo takes the form its moves give; one its species has not is form 0

The reference works the form out as the Pokémon learns its moves and
whenever its form is set, so a form given gives way to the moves.

- **Given** no Secret Sword, **when** Keldeo is made with form 1,
  **then** form 0; made knowing it, form 1; its form set to 1 without it,
  form 0.

Tests: `tests/party/pokemon_test.gd::test_keldeo_made_or_set_takes_the_form_its_moves_give_form_0_if_its_species_has_not_it`

### PKM-038 A Pokémon written by hand works once the engine binds it

- **Given** a Pichu written in the inspector, **when** the party takes it,
  **then** its stats and name are its species'.

Tests: `tests/party/pokemon_test.gd::test_a_pokemon_written_by_hand_works_once_bound`,
`tests/party/party_test.gd::test_added_bound_and_recorded_by_the_pokedex_an_egg_not`

### PKM-039 An egg shows its form's egg, else the game's, else none: never its species

An egg has one picture, shiny or not. Hatched, it shows its own pictures,
shiny if it is.

- **Given** a shiny Pichu egg, **when** its icon is shown, **then** its
  form's egg icon, not a shiny egg icon; none there, the `pokemon` config's `egg_pictures`; none
  at all, no picture.

Tests: `tests/party/pokemon_test.gd::test_an_egg_shows_its_form_s_egg_else_the_game_s_never_its_species`,
`tests/studio/species_test.gd::test_an_egg_s_pictures_as_its_species_names_them_else_as_the_reference_finds_them`

### PKM-040 A ribbon is worn once; taken off, its title goes with it

- **Given** Pichu wearing the Champion ribbon as its title, **when** it is
  taken off, **then** Pichu has no ribbon and no title.

Tests: `tests/party/pokemon_test.gd::test_a_ribbon_is_worn_once_and_taken_off_with_its_title`

### PKM-041 Ribbons are the game's own first, then its folder's, then a source's

One with a title gives it; its picture is read when it shows.

- **Given** Effort registered and Champion in `ribbons/`, **when** each is
  asked for, **then** found; `careless` is not, logged once.

Tests: `tests/pokemon/moves_abilities_natures_test.gd::test_ribbons_registered_then_the_folder_s_then_a_source_s`,
`tests/pokemon/moves_abilities_natures_test.gd::test_a_ribbon_s_picture_is_read_when_shown_and_its_file_s_name_saved`

## The party

### PKM-042 The party carries up to six, the `party` config's size

Full, the next one is refused, logged.

- **Given** a size of 2 and two Pokémon, **when** Ralts is added, **then**
  it is refused and not seen in the Pokédex.

Tests: `tests/party/party_test.gd::test_full_at_the_config_s_size_the_next_refused_and_logged`

### PKM-043 Added, a Pokémon is seen and caught in the Pokédex, in its form; an egg is not

The same Pokémon twice is refused.

- **Given** an Eevee of form 1, **when** it is added, **then** Eevee form
  1 is caught; a Ralts egg added is not seen.

Tests: `tests/party/party_test.gd::test_added_bound_and_recorded_by_the_pokedex_an_egg_not`

### PKM-044 The party is read in order, and tells each change

- **Given** Pichu, Eevee, Ralts, **when** the first and third are swapped
  and the second removed, **then** Ralts, Pichu, and five changes told.

Tests: `tests/party/party_test.gd::test_removed_swapped_and_read_in_order_each_change_told`

### PKM-045 Those alive are counted among the first ones, as the reference counts

An egg is not alive; the party heals all.

- **Given** a fainted Pichu, an egg, Ralts and Eevee, **when** those alive
  among the first three are counted, **then** 1; the first alive is Ralts.

Tests: `tests/party/party_test.gd::test_found_by_species_alive_counted_among_the_first_healed`

### PKM-046 The save keeps the party, every field, without telling the Pokédex again

A Pokémon of a species the game no longer has is kept, logged.

- **Given** a nicknamed, burnt Pichu with a ribbon, **when** the game is
  saved and loaded, **then** the same Pokémon, and the Pokédex not told.

Tests: `tests/party/party_test.gd::test_kept_by_the_save_through_json_and_not_told_to_the_pokedex_again`,
`tests/party/party_test.gd::test_a_saved_pokemon_of_a_species_gone_is_kept_and_logged`

### PKM-165 A Pokémon keeps the game's own values, saved with it

`extra`, a Dictionary: each value comes back in its type; an object is not
kept. Empty, the save holds nothing of it.

- **Given** a Pokémon with a StringName, a whole number and a cell in
  `extra`, **when** the game is saved and loaded, **then** the same values,
  in the same types.
- **Given** a save from before it, **when** loaded, **then** `extra` is
  empty.
- **Given** a copy of a Pokémon, **when** its values change, **then** the
  first one's do not.

Tests: `tests/party/pokemon_test.gd::test_a_game_s_own_values_come_back_from_the_save_in_their_types`,
`tests/party/pokemon_test.gd::test_a_pokemon_with_none_of_the_game_s_values_saves_none_an_older_or_wrong_save_reads_none`,
`tests/party/pokemon_test.gd::test_a_copy_of_a_pokemon_has_its_own_game_s_values`

Why: a game had nowhere to keep a value on a Pokémon: what it wrote in the
resource's metadata was lost by the save. Chosen 2026-12-29.

### PKM-047 `{party:N}` says the Nth Pokémon's name, empty without one

- **Given** Zap and an Eevee, **when** "{party:1}, {party:2}; [{party:3}]"
  is said, **then** "Zap, Eevee; []".

Tests: `tests/party/party_test.gd::test_a_text_s_party_placeholder_is_a_pokemon_s_name_empty_without_one`

## Studio's words for the party

### PKM-048 `actors` is the party as Studio's scripts see it

- **Given** Sparky the Pikachu and an Eevee egg, **when** a script reads
  `actors`, **then** two, the first's name "Pikachu", given name
  "Sparky", number 25; `actors.at(-1).egg()`.
- **Given** Sparky's first move at 1 PP, **when** a script sets each of
  its `skills_set` to its `ppmax` + 5, **then** it has its most PP.
- **Given** the Pokémon chosen knowing Growl, **when** a teacher asks
  whether one of its `skills_set` has the `db_symbol` Growl, or Surf,
  **then** yes, no.

Tests: `tests/studio/script_context_party_test.gd::test_actors_as_studio_s_scripts_see_the_party`,
`tests/studio/move_lesson_words_test.gd::test_the_teacher_s_check_of_a_move_known_reads_each_skill_s_db_symbol`

### PKM-049 `pokemon_party` counts, heals and looks for a species by name or number

Its level, form and shininess only if given.

- **Given** an Eevee egg of form 1, **when** a script asks
  `has_pokemon(133)`, **then** yes; `has_pokemon(&"eevee", null, 0)`, no.

Tests: `tests/studio/script_context_party_test.gd::test_the_party_s_words_as_studio_calls_them`,
`tests/studio/script_context_party_test.gd::test_has_pokemon_looks_for_a_species_by_name_or_number_its_level_form_and_shininess`

### PKM-050 A Pokémon is made from Studio's hash

Each key Studio has; one not handled yet logged once.

- **Given** a hash with a level, a nature, IVs, EVs and moves, **when**
  the Pokémon is made, **then** it has them all.
- **Given** moves `__remove__`, `__undef__`, Thunderbolt, **when** the
  Pokémon is made, **then** its first move is taken away, its second kept,
  Thunderbolt in the third's place, the rest moving up (PKM-030).

Tests: `tests/studio/script_context_party_test.gd::test_a_pokemon_from_studio_s_hash`,
`tests/studio/script_context_party_test.gd::test_a_hash_s_move_removed_takes_its_place_away`

### PKM-051 `add_pokemon` makes one and adds it; full, it goes to a box

A level out of bounds is logged and nothing added; added, the "stored"
switch is off; sent to a box, it is on.

- **Given** a full party, **when** a script adds an Eevee, **then** it is
  in the first box and the stored switch is on.

Tests: `tests/studio/script_context_party_test.gd::test_add_pokemon_as_studio_adds_one`

### PKM-052 `add_rename_pokemon` asks its nickname on the naming screen

- **Given** a script adding a Pikachu to rename, six letters at most,
  **when** "Volt" is written, **then** the party's Pikachu is Volt.

Tests: `tests/studio/script_context_party_test.gd::test_add_rename_pokemon_asks_its_nickname_on_the_naming_screen`

## Growing a level

### PKM-053 A level more: the stats before and after, the HP lost still lost

None past the level limit; a fainted one stays fainted.

- **Given** Pichu at 10 missing 5 HP, **when** it gains a level, **then**
  level 11, its experience that level's, still missing 5 HP.

Tests: `tests/party/grow_test.gd::test_a_level_up_gives_its_stats_before_and_after_the_hp_lost_kept`,
`tests/party/grow_test.gd::test_a_fainted_one_grows_still_fainted_and_none_past_the_limit`

### PKM-054 Experience gained grows it level after level, up to the limit

- **Given** Pichu at 10 with 1 000 experience, **when** it gains 800,
  **then** level 12, each level's stats and HP given, the 5 HP it had
  lost still lost.
- **Given** a limit of 30, **when** a level 28 gains a million, **then**
  level 30, its experience that level's, and no more.

Tests: `tests/party/pokemon_test.gd::test_experience_gained_grows_level_after_level_the_hp_lost_kept`,
`tests/party/pokemon_test.gd::test_experience_stops_at_the_level_limit_s`

### PKM-055 Growing says it, then shows the stats until confirmed, a level at a time

"{pokemon} grew to Lv. {level}!", then each stat "new (+gain)"; cancel
does not close the window.

- **Given** Pichu at 10, **when** it grows two levels, **then** "Pichu
  grew to Lv. 11!", its stats until confirmed, then the same for 12.

Tests: `tests/party/grow_test.gd::test_growing_says_it_shows_the_stats_until_confirmed_a_level_at_a_time`,
`tests/party/grow_test.gd::test_the_screen_shows_each_stat_s_words_and_new_value_with_its_gain`

Why: the main games show the gains, then the totals; the engine shows both
in one window, as the reference. Chosen by Ludovic, 2026-12-03.

### PKM-132 A click anywhere closes the stats as confirm does; the right button does not

The window waits for confirm only (PKM-055): a left click anywhere is that
key, with its sound; the right button and the wheel are nothing.

- **Given** the stats shown, **when** the right button and the wheel are
  pressed, **then** it stays; clicked, it closes on confirm.

Tests: `tests/party/grow_test.gd::test_a_click_anywhere_closes_the_screen_as_confirm_the_right_button_does_not`

### PKM-056 The level-up jingle plays, and the message waits for it

- **Given** Pichu growing, **when** its message is written, **then**
  confirm does nothing until the jingle ends.

Tests: `tests/party/grow_test.gd::test_the_level_up_sound_plays_and_the_message_waits_for_it`

### PKM-057 At the level limit nothing is said, and it may still evolve

Growing stops at the limit; an evolution cancelled there is not asked
again.

- **Given** Pichu at the limit, evolving at that level, **when** it is
  grown three levels, **then** no level, and it evolves.
- **Given** the same, **when** its evolution is cancelled, **then** it is
  not asked again.

Tests: `tests/party/grow_test.gd::test_growing_stops_at_the_limit_and_says_nothing_there`,
`tests/party/grow_test.gd::test_at_the_limit_it_gains_nothing_but_may_still_evolve`,
`tests/party/grow_test.gd::test_at_the_limit_an_evolution_cancelled_is_not_asked_again`

Why: the reference asks again for each Rare Candy left.

### PKM-058 It evolves on the way, and grows on as its evolution

- **Given** Pichu evolving at 11, **when** it grows from 10 to 12, **then**
  a Pikachu at 12.

Tests: `tests/party/grow_test.gd::test_it_evolves_on_the_way_and_grows_on_as_its_evolution`

## Learning a move

### PKM-059 Growing a level teaches that level's moves

- **Given** Pichu learning Zap at 11, **when** it grows to 11, **then**
  "Pichu learned Zap!".
- **Given** Pichu's form, **when** asked whether it learns a move in the
  ways given, **then** Surf from a TM, not Zap; with none given, in any
  way but from an egg: Glow by evolving, not Kiss.

Tests: `tests/party/teach_test.gd::test_growing_a_level_teaches_that_level_s_moves`,
`tests/party/teach_test.gd::test_a_form_s_moves_at_a_level_by_evolution_and_in_some_ways`

### PKM-060 With fewer than four moves, it learns at once and says so

The new move with full PP.

- **Given** Pichu knowing Tackle, **when** it is taught Cut, **then**
  "Pichu learned Cut!".

Tests: `tests/party/teach_test.gd::test_with_a_place_left_it_learns_at_once_and_says_so`

### PKM-061 A move it knows already is not taught, nothing said

- **Given** Pichu knowing Tackle, **when** it is taught Tackle, **then**
  nothing is said and nothing learnt.

Tests: `tests/party/teach_test.gd::test_a_move_it_knows_or_unknown_is_not_taught_nothing_said`

Why: the reference says such a move is learnt, and uses up the item.

### PKM-062 With four moves, the player is asked which to forget, or gives up

No, then giving up: "Pichu did not learn Surf.".

- **Given** Pichu with four moves, **when** it is taught Surf and the
  player answers no, then yes to giving up, **then** its moves are
  unchanged.

Tests: `tests/party/teach_test.gd::test_four_moves_not_replaced_then_given_up_it_does_not_learn`

### PKM-063 A move chosen and confirmed is forgotten, the new one in its place

- **Given** Pichu with Spark fourth, **when** Spark is chosen and
  confirmed, **then** "1, 2, and... ... ... Ta-da! Pichu forgot how to use
  Spark. And... Pichu learned Surf!", Surf fourth with full PP.

Tests: `tests/party/teach_test.gd::test_a_move_chosen_and_forgotten_the_new_one_takes_its_place`

### PKM-064 Not confirmed, the player chooses again; cancel or the new move asks to give up

- **Given** a move chosen, **when** the player answers no, **then** back
  to choosing; cancel asks "Give up on learning the move Surf?", and no
  goes back to choosing.

Tests: `tests/party/teach_test.gd::test_not_forgotten_back_to_choosing_cancel_asks_to_give_up_no_chooses_again`

### PKM-065 A move the `party` config keeps cannot be forgotten

None by default. Chosen, it is refused with the buzzer alone, and the
player chooses again.

- **Given** `kept_moves` naming Cut, **when** Cut is chosen, **then**
  the buzzer alone, nothing is asked and the player chooses again.
- **Given** the default `party` config, **when** Cut is chosen and
  confirmed, **then** it is forgotten.

Tests: `tests/party/teach_test.gd::test_a_move_kept_by_the_config_is_refused_with_the_buzzer_alone`,
`tests/party/teach_test.gd::test_by_default_no_move_is_kept_cut_is_forgotten_as_any`

Why: the reference lets any move be forgotten, HMs too; a game that wants
to keep some lists them. Chosen by Ludovic, 2026-12-03.

### PKM-066 The move teaching screen shows the moves, the one under the cursor, and moves as the reference's

Up from the top row goes to the new move, down from it to the first;
left and right within a row; keys do nothing until it waits for a choice.

- **Given** Pichu with three moves, **when** the cursor goes right twice
  from the first, **then** it stops on the second: rows are not round.

Tests: `tests/party/teach_test.gd::test_the_screen_shows_the_moves_the_one_under_the_cursor_and_moves_as_the_reference`

### PKM-127 While it waits, the pointer moves the teaching's cursor, a click chooses the move

The pointer moving over a known move or the new one puts the cursor
there, with the `cursor` sound; a left click puts the cursor there and
chooses it, as confirm, with the `confirm` sound. A place without a move
takes nothing, nor does any before `choose()` waits. The wheel moves the
cursor and the right button cancels, as their keys (feature 45).

- **Given** it waits, **when** the third move is clicked, **then** it
  answers 2.
- **Given** it waits, **when** the new move is clicked, **then** it
  answers -1.

Tests: `tests/party/teach_test.gd::test_the_pointer_moves_the_cursor_on_a_move_a_click_chooses_it`

## The move reminder

### PKM-099 A form's moves learnt in some ways are listed once, in its order, those by level up to a level

`WgSpeciesForm.learnable(hows, up_to_level)`; with no ways given, any but
from an egg, as `learns()` reads them.

- **Given** Pichu's form, **when** its moves by level up to 2, at any
  level, up to 0 are asked, **then** Tackle, Growl, Cut; those and Spark,
  Zap once; none.
- **Given** no ways and level 1, **then** Tackle, Growl, Surf, Glow; from
  an egg or by evolving, Glow, Kiss.

Tests: `tests/party/move_reminder_test.gd::test_a_form_s_moves_learnt_in_some_ways_up_to_a_level_once_in_order`

### PKM-100 A Pokémon is reminded of its moves by level up to its own, then those it learnt, then from an egg or by evolving

`WgPokemon.remindable_moves(mode)`, as the reference's: mode 0, by level
at its level or below, then `learnt_moves`; mode 1, then from an egg or by
evolving; mode 2, the same at every level. Each once; not those it knows.

- **Given** Pichu at 10 knowing Tackle, having learnt Surf, Tackle and
  Cut, **when** each mode is asked, **then** Growl, Cut, Spark, Surf; then
  Glow and Kiss; with Zap among those by level. At 11, Zap too.
- **Given** a Pokémon of no form that learnt Surf, **then** Surf.

Tests: `tests/party/move_reminder_test.gd::test_the_moves_reminded_by_level_then_learnt_then_from_an_egg_or_evolving`

### PKM-101 The move reminder shows the Pokémon and its moves five at a time, the one under the cursor told

`WgPartyService.remind(pokemon, mode)` opens the `move_reminder` screen.
Up and down go round from the last to the first; past five, the list
keeps the cursor in its middle, but at its ends, as the reference's.

- **Given** Pichu reminded of three moves, **when** it opens, **then**
  "Pichu", "Lv. 10", Growl, Cut, Spark, Growl's power and words; up goes
  to Spark, down back to Growl.
- **Given** seven moves, **when** down is pressed seven times, **then**
  the list starts at 0, 0, 0, 1, 2, 2, 2, and back to the first; up from
  it, the last, the list at Spark.
- **Given** four moves, **when** up is pressed, **then** Surf, the list
  showing all four from Growl.

Tests: `tests/party/move_reminder_test.gd::test_the_screen_shows_the_pokemon_and_the_moves_the_first_s_details`,
`tests/party/move_reminder_test.gd::test_five_shown_at_a_time_the_cursor_in_their_middle_but_at_the_ends`,
`tests/party/move_reminder_test.gd::test_four_moves_all_shown_the_keys_waiting_while_one_is_taught`

### PKM-102 A move chosen is taught; learnt, the reminder closes, true; cancel closes it, false

Taught by `teach()` (PKM-060 to PKM-065); meanwhile the reminder's keys
wait. Given up, the reminder stays open as it was.

- **Given** Cut chosen, **when** "Pichu learned Cut!" is read, **then**
  the reminder closed, true, Cut known.
- **Given** four moves and Surf chosen, **when** it is given up, **then**
  the reminder open, its cursor where it was; cancel then answers false.
- **Given** Surf chosen, **when** down is pressed while "Pichu learned
  Surf!" shows, **then** the cursor stays; read, true.

Tests: `tests/party/move_reminder_test.gd::test_a_move_chosen_and_learnt_closes_it_true`,
`tests/party/move_reminder_test.gd::test_a_move_given_up_leaves_it_open_its_keys_back_after`,
`tests/party/move_reminder_test.gd::test_four_moves_all_shown_the_keys_waiting_while_one_is_taught`,
`tests/party/move_reminder_test.gd::test_the_screen_shows_the_pokemon_and_the_moves_the_first_s_details`

### PKM-103 With no move to be reminded of, confirm only buzzes

- **Given** a Pokémon with none, **when** confirm and down are pressed,
  **then** nothing taught, the reminder open, the rows empty.

Tests: `tests/party/move_reminder_test.gd::test_with_no_move_to_remind_confirm_only_buzzes`

Why: Better than the reference: confirm with no move does nothing; the
reference's raises.

### PKM-104 Left alone three seconds, the reminder asks which move to learn, until a key

`wg.reminder.which`: "Which move should {pokemon} learn?". The time
waits while a move is taught.

- **Given** the reminder open, **when** 2.99 seconds pass, **then**
  nothing asked; past 3, "Which move should Pichu learn?", its name
  given as the text is filled (no placeholder left without a value told);
  a key hides it and counts again.

Tests: `tests/party/move_reminder_test.gd::test_left_alone_three_seconds_it_asks_which_move_until_a_key`

Why: Better than the reference: the question is a key, so it can be
translated; the reference's is in English only.

### PKM-105 With no move reminder to open, or no Pokémon, it is logged and false

- **Given** no `move_reminder` screen, **when** Pichu or none is
  reminded, **then** false, logged each time.

Tests: `tests/party/move_reminder_test.gd::test_with_no_reminder_to_open_it_is_logged_and_false`

### PKM-126 The pointer moves the reminder's cursor on a row, a click teaches the move

The pointer moving over a row shown puts the cursor on its move, with the
`cursor` sound, only where the list stays: resting at its top or bottom
edge steps it, as the keys (CTL-035). A left click puts
the cursor there and teaches the move, with the `confirm` sound. A row
past the moves, or while a move is taught, takes nothing. The wheel moves
the cursor and the right button closes, as their keys (feature 45).

- **Given** seven moves, **when** the pointer moves onto the fourth row,
  **then** nothing; onto the second and third, the cursor there; resting
  at the bottom edge, three steps, the sixth move, the list two down.
- **Given** the list one down, **when** the first row is clicked,
  **then** its move is taught.

Tests: `tests/party/move_reminder_test.gd::test_the_pointer_moves_the_cursor_on_a_row_a_click_teaches_it`,
`tests/party/move_reminder_test.gd::test_past_the_moves_the_pointer_does_nothing_the_right_button_closes`

## Evolution

### PKM-067 It evolves into the first evolution whose conditions all hold

- **Given** an evolution at level 30 listed before one at 5, **when** it
  is level 25, **then** the one at 5; at 30, the one at 30.

Tests: `tests/party/evolution_test.gd::test_all_its_conditions_hold_and_the_first_that_does_wins`

### PKM-068 Each condition holds only as it says

Level, friendship, held item, a move known, gender, nature, weather, the
moment of the day, a story flag, the map.

- **Given** an evolution in the rain, **when** it rains, **then** it
  evolves; when it does not, it does not.

Tests: `tests/party/evolution_test.gd::test_each_condition_holds_only_as_it_says`

### PKM-069 An evolution by stone or by trade is for that reason only

- **Given** an evolution by Fire Stone, **when** it grows, or is given a
  Water Stone, **then** it does not evolve; given a Fire Stone, it does.

Tests: `tests/party/evolution_test.gd::test_a_stone_or_a_trade_evolves_only_for_its_reason`

### PKM-070 Holding an Everstone, it never evolves, by stone neither; an egg never evolves

- **Given** a Pokémon holding an Everstone, **when** it is given its
  stone, **then** it does not evolve.

Tests: `tests/party/evolution_test.gd::test_an_everstone_stops_every_evolution_and_an_egg_none`,
`tests/party/item_use_test.gd::test_a_stone_works_on_one_it_makes_evolve_never_an_egg_nor_one_holding_an_everstone`

Why: in the main games an Everstone lets a stone through; the engine stops
it, as the reference and Studio. Chosen by Ludovic, 2026-12-03.

### PKM-071 A form with no evolutions of its own follows form 0's, as the `party` config says

- **Given** a form 1 with no evolutions, **when** it is checked, **then**
  form 0's; with its own, its own, unless the config says form 0's always.

Tests: `tests/party/evolution_test.gd::test_a_form_without_evolutions_follows_form_zero_s_as_the_config_says`

### PKM-072 A condition the engine does not know asks the game, else is false

The `party` config's checks script, then the `evolution_check` hook;
unanswered, false, logged once. A Mega Evolution never happens outside a
battle.

- **Given** a condition `swims`, **when** nobody answers it, **then** no
  evolution, logged once.

Tests: `tests/party/evolution_test.gd::test_a_check_asks_the_config_s_script_then_the_hook_and_an_unknown_condition_is_false`

### PKM-073 Evolved, it keeps its ability's place, the HP it lost, and learns its new moves

Its species and form (form 0 if the new species has not its form); seen
and caught in the Pokédex, never counted as a catch for the quests; its
level's moves and its evolution moves taught.

- **Given** Nincada at 20 with its second ability, missing 5 HP, **when**
  it evolves into Ninjask, **then** Ninjask's second ability, still
  missing 5 HP, "Ninjask learned Screech!", "Ninjask learned Fury
  Cutter!".

Tests: `tests/party/evolution_test.gd::test_evolving_changes_its_species_and_ability_by_index_keeps_the_hp_lost_and_teaches`,
`tests/party/evolution_test.gd::test_ninjask_leaves_a_shedinja_behind_with_a_place_and_a_poke_ball`

### PKM-074 Only the held item that made it evolve is given up

- **Given** a Pokémon holding a Metal Coat, evolving by level, **when** it
  evolves, **then** it keeps the Metal Coat; one evolving by trade with
  it gives it up.

Tests: `tests/party/evolution_test.gd::test_only_the_held_item_that_made_it_evolve_is_given_up`

Why: the reference gives the item up if any evolution of the species needs
it.

### PKM-075 Ninjask leaves a Shedinja behind, with a place and a Poké Ball

A copy, but its name, held item, ribbons and status, healed, in a Poké
Ball used up from the bag. A Pokémon obtained, the quests count it seen
and caught, as the reference's.

- **Given** Buzz the Nincada, burnt, and two Poké Balls, **when** it
  becomes Ninjask, **then** a Shedinja with no nickname and no status
  joins the party, seen and caught for the quests, and one Poké Ball is
  left; with no ball or no place, none.

Tests: `tests/party/evolution_test.gd::test_ninjask_leaves_a_shedinja_behind_with_a_place_and_a_poke_ball`

### PKM-076 The evolution screen evolves it once its animation ends

"What? Nincada is evolving!", its music and cry, then "Congratulations!
Your Nincada evolved into Ninjask!"; the moves are taught over the screen;
the music before comes back.

- **Given** Nincada evolving, **when** the animation is halfway, **then**
  it is still a Nincada; once said, a Ninjask.

Tests: `tests/party/evolution_screen_test.gd::test_it_says_plays_and_evolves_once_the_animation_ends_the_moves_taught_over_it`,
`tests/party/evolution_screen_test.gd::test_the_animation_whitens_alternates_and_shows_the_new_one`

Why: the reference evolves it as the screen opens; cancelled, its effects
stay.

### PKM-125 Without a background, the engine's evolution screen is black, hiding what is under it

The battle's screen after a battle (BTL-075), as the reference never
shows it behind; a background given shows instead.

- **Given** the engine's evolution screen, **when** it opens without a
  background, **then** a black rect over the whole screen, under the
  pictures; with one, that background and no black.

Tests: `tests/party/evolution_screen_test.gd::test_without_a_background_it_is_black_hiding_what_is_under_it`

### PKM-077 Cancel stops it before the white goes, unless forced

- **Given** Nincada evolving, **when** the player cancels at 1.5 s,
  **then** "Huh? Nincada stopped evolving!" and it stays a Nincada; at
  3.6 s, or forced, it evolves.

Tests: `tests/party/evolution_screen_test.gd::test_cancel_stops_it_before_the_white_goes_unless_forced`

### PKM-133 The pointer's right button cancels it as the key does

Through "is evolving!" held over the screen, the right button is cancel
(PKM-077).

- **Given** Nincada evolving, its message held, **when** the right button
  is pressed at 1.5 s, **then** "Huh? Nincada stopped evolving!".

Tests: `tests/party/evolution_screen_test.gd::test_the_right_button_cancels_it_through_its_message_held_over_it`

### PKM-097 A trade puts the Pokémon received in the place of the one given

`WgPartyService.trade(index, received)`, as the reference's trade with
someone: `received` takes the place of the party's Pokémon at `index`,
which is given back; the Pokédex counts it seen and caught, no catch
counted; `traded_text` (`wg.party.traded`: `{given}`, `{received}`) is
said. None at `index`, or `received` in the party already: null, nothing
changed.

- **Given** Porygon and Rocky the Boldore, **when** Rocky is traded for
  Amogus the Shelmet, **then** Rocky is given back, the party is Porygon
  and Amogus, "Rocky is being traded with Amogus!" is said, Shelmet seen
  and caught, no Shelmet counted caught.
- **Given** a party of one, **when** index -1 or 1 is traded, or a
  Pokémon of the party received, **then** null, nothing changed, nothing
  said, Porygon not seen.

Tests: `tests/party/trade_test.gd::test_the_received_takes_the_given_s_place_seen_and_caught_no_catch_counted`,
`tests/party/trade_test.gd::test_with_no_pokemon_at_the_index_or_the_received_in_the_party_nothing_changes`

### PKM-098 The Pokémon received evolves by the trade, the evolution not to be cancelled

As the reference: its evolution by `trade`, else by `trade_with` the
species given, forced (PKM-077), on the evolution screen. The evolution
counts the new species caught, as an evolution does; the trade, none.

- **Given** a Porygon holding an Upgrade (it evolves by trade holding
  one), **when** it is received, the player cancelling on the evolution
  screen, **then** it evolves into Porygon2, its Upgrade given up; one
  Porygon2 counted caught, no Porygon.
- **Given** a Shelmet (it evolves traded with a Karrablast), **when** it
  is received for a Boldore, **then** it stays; for a Karrablast, it
  evolves into Accelgor.

Tests: `tests/party/trade_test.gd::test_the_received_evolves_by_the_trade_on_the_evolution_screen_not_cancelled`,
`tests/party/trade_test.gd::test_the_received_evolves_traded_with_the_species_its_evolution_names`

### PKM-078 In a Studio project, Studio's conditions are the engine's, its "day" the morning and the day

Its `env` (a system tag's number) is the tile data `system_tag` the
player stands on, by the tag's name (PKM-137).

- **Given** Studio's `dayNight` 3, **when** it is read, **then** the
  moments dawn and day; at 7:00, it evolves.
- **Given** Studio's `env` 389, **when** it is read, **then** the tile
  data `system_tag` `grass`.

Tests: `tests/studio/evolution_test.gd::test_studio_s_conditions_are_named_as_the_engine_s`,
`tests/party/evolution_test.gd::test_each_condition_holds_only_as_it_says`

Why: Studio's "day" leaves the morning out: Espeon or Lucario could not
evolve in the morning. As the main games.

### PKM-079 Studio's own checks are the reference's, but an egg is no Dark Pokémon

Tyrogue by attack and defense, Wurmple by its code, Mantyke by a
Remoraid, Pancham by a Dark Pokémon, Inkay by down held, Eevee by a Fairy
move, Toxtricity by its nature.

- **Given** a Dark egg in the party, **when** Pancham is checked,
  **then** it does not evolve.

Tests: `tests/studio/evolution_test.gd::test_studio_s_checks_as_the_reference_s`

Why: the reference counts a Dark egg for Pancham.

### PKM-128 An evolution that counts in battle holds once its count reached its number

Its battles count for it (critical hits, a move's blows, foes knocked
out, HP lost to recoil: [battles](battles.md#btl-182-a-pokémon-whose-evolution-counts-critical-hits-counts-them-all-in-one-battle)),
one count a Pokémon, kept in the save.

- **Given** an evolution by 3 critical hits, **when** it counted 2,
  **then** it does not evolve; at 3, it does.

Tests: `tests/battle/battle_growth_test.gd::test_a_counting_condition_holds_once_its_count_reached_the_number`,
`tests/battle/battle_growth_test.gd::test_a_form_without_evolutions_of_its_own_counts_as_form_0_s`

Why: what counts is read from its form's evolutions, else form 0's, the
`party` config's `evolutions_of` aside: the battle knows no party config.
With `own` or `zero`, a form may count for an evolution it never takes;
it never evolves wrongly by it.

### PKM-129 In a Studio project, Studio's checks the engine's conditions state are read as them, with the reference's numbers

Farfetch'd by 3 critical hits in one battle, Primeape by 20 blows of Rage
Fist, Bisharp by 3 Bisharp holding a Leader's Crest knocked out, Basculin
by 294 HP lost to recoil; Pawmo, Bramblin and Rellor by 1000 steps
(PKM-134); Gimmighoul by 999 Gimmighoul Coins in the bag (PKM-136);
Ursaring at night under a full moon (PKM-135), by `elv_ursaring` or
`elv_ursaluna`. The other checks stay Studio's own (PKM-079).

- **Given** Studio's `elv_kingambit`, **when** it is read, **then** it is
  3 Bisharp holding a Leader's Crest knocked out.
- **Given** Studio's `elv_1000steps`, **when** it is read, **then** it is
  1000 steps.
- **Given** a species whose evolution needs level 20 and
  `elv_ursaring`, **when** it is imported, **then** it needs level 20,
  the night and a full moon.

Tests: `tests/studio/evolution_test.gd::test_studio_s_checks_the_engine_s_conditions_state_are_read_as_them`,
`tests/studio/species_test.gd::test_studio_s_species_become_the_engine_s`

Why: the reference names the check `elv_ursaring`; Studio's own data
packs give Ursaring `elv_ursaluna`, which the reference has not: read as
either, Ursaring evolves.

### PKM-134 An evolution by steps counts each step of the player for the party's Pokémon following

Each step of the player that ends, its own or a script's, a slide too
(not a jump), adds one to the count (PKM-128's, kept in the save) of each
of the party's Pokémon following whose evolution counts steps: while
following is on (`enabled`) and the party follows, the first
`pokemon_count` alive and not eggs, or the chosen one alone. Its
evolutions read as the `party` config's `evolutions_of` says. It evolves
at its next level gained once the count reached the number.

- **Given** two Vulpix evolving by 1000 steps, one following, **when** the
  player takes 3 steps, **then** the first counted 3, the second 0; two
  following, a step more: 4 and 1; following off, a step: 4 and 1.
- **Given** the first fainted, two to follow, **when** the player takes a
  step, **then** only the second counts it.
- **Given** the second chosen alone, **when** the player takes 2 steps,
  **then** it counted 2, the first 0; its form with no evolutions of its
  own, `evolutions_of` `own`, a step: no count; back to `own_or_zero`,
  Vulpix evolving by level instead, a step: no count.
- **Given** a Vulpix evolving by 3 steps, **when** it counted 2, **then**
  it does not evolve; at 3, it does.

Tests: `tests/walking/followers_pokemon_test.gd::test_the_party_s_followers_whose_evolution_counts_steps_count_each_step`,
`tests/walking/followers_pokemon_test.gd::test_only_the_chosen_one_counts_and_only_if_its_evolution_counts_steps`,
`tests/walking/followers_pokemon_test.gd::test_an_evolution_by_steps_holds_once_its_count_reached_the_number`

Why: as the reference, which counts the steps a script makes too, unlike
the eggs' and the day care's. It counts the first places of the party,
fainted ones too; here those following count, as the line shows them
(a fainted Pokémon does not follow).

### PKM-135 An evolution by the moon holds under its phase

Its `moon`, a phase or a list of them, holds when the moon shows one of
them (TIM-065).

- **Given** an evolution under a full moon and one under a full or a new
  moon, **when** the moon's day is 14, **then** both evolve; on day 12,
  neither; on day 29, only the second.

Tests: `tests/party/evolution_test.gd::test_the_moon_s_phase_holds_by_the_day_of_its_cycle`

### PKM-136 An evolution by the bag's items holds from their number, which it uses up

Its `items`: the party's bag holds that many of its `item`. Once it
evolved, as many are taken out of the bag; an evolution that fails takes
none.

- **Given** an evolution by 999 Gimmighoul Coins, **when** the bag holds
  998, **then** it does not evolve; at 1000, it does.
- **Given** 1000 coins, **when** it evolves into an unknown species,
  **then** 1000 are left; when it evolves, 1.

Tests: `tests/party/evolution_test.gd::test_the_bag_s_items_hold_from_their_number_and_are_used_up_as_it_evolves`

### PKM-137 An evolution by a tile holds while the player stands on it

Its `tile`, with `data`: the cell the player stands on has that tile data
of that value.

- **Given** an evolution on a tile whose `system_tag` is `headbutt`,
  **when** no one travels, **then** it does not evolve; the player on such
  a cell, it does; one step aside, it does not.
- **Given** an evolution by `tile` with no `data`, **when** the player
  stands on that tile, **then** it does not evolve.

Tests: `tests/party/evolution_test.gd::test_the_tile_the_player_stands_on_holds_by_its_data`

### PKM-140 Evolved, it takes the form its held item or its moves give

As the reference works the form out again after an evolution
(`follow_item()` and `follow_moves()` of `WgPokemon`), before its HP is
set: Type: Null holding a memory evolves into that memory's Silvally; a
form given by the evolution that its item does not give is form 0.

- **Given** Type: Null holding Fire Memory, **when** it evolves into
  Silvally, **then** form 10; holding none, given form 1, form 0.
- **Given** a Pokémon knowing Secret Sword, **when** it evolves into
  Keldeo, **then** form 1.

Tests: `tests/party/item_form_test.gd::test_evolved_it_takes_the_form_its_item_and_its_moves_give`

## The Pokérus

### PKM-130 A strain lasts its number modulo 4 plus 1 days; infected or cured, a Pokémon is not infected again

Its strain, 1 to 15, in the high 4 bits of its `pokerus`, the days left in
the low 4: infected while days are left, cured once none are, its EVs
doubled either way.

- **Given** a Pokémon infected by strain 7, **when** it is looked at,
  **then** it has 4 days left; infected or cured, another strain does
  not take.

Tests: `tests/party/pokerus_test.gd::test_a_strain_lasts_its_number_modulo_4_plus_1_days_never_twice`

### PKM-131 Each day gone by takes a day off the party's infected, 4 at most at once, none while time stands still

The game's own clock's midnights, or the player's calendar's: a game
loaded days later takes 4 days at most, as the reference's. The boxes'
Pokémon keep theirs. While the game's time stands still, the days go by
uncounted; the hour's source changed (the game's own, the player's
clock), the next day is only noted. The last day counted is kept in the
save.

- **Given** an infected Pokémon with 4 days left, **when** a day goes
  by, **then** it has 3; ten days later, it is cured.
- **Given** the game's time standing still, **when** a day goes by,
  **then** its days stay.

Tests: `tests/party/pokerus_test.gd::test_each_day_gone_by_takes_a_day_off_the_party_s_infected_4_at_most`,
`tests/party/pokerus_test.gd::test_no_day_goes_by_while_the_game_s_time_stands_still`,
`tests/party/pokerus_test.gd::test_the_last_day_counted_is_kept_in_the_save`,
`tests/party/pokerus_test.gd::test_another_source_of_the_hour_counts_its_days_afresh`

Why: the reference counts its game clock's midnights one at a time, and
catches up only on a game loaded in real time; the engine catches up
whichever the clock, 4 days at most.

## Forms worn for a while

### PKM-142 A Sky Shaymin of the party is Land again out of dawn and day, while the day and night are on

Each minute of the clock (`WgTemporaryForms.tell_minute()`), as the
reference's each hour: out of the Gracidea's moments (dusk and night), its
first form back, its share of HP kept, nothing said. The day and night off
or not followed, it stays Sky. The boxes' are Land already (PKM-149).

- **Given** a Sky Shaymin of the party at half HP, **when** the clock is
  at noon or at dawn, **then** it stays Sky; at dusk, Land, at half its
  HP; at night, Land.
- **Given** the day and night off, **when** it is night, **then** it
  stays Sky.

Tests: `tests/party/temporary_forms_test.gd::test_a_sky_shaymin_of_the_party_is_land_again_out_of_dawn_and_day_its_hp_share_kept`,
`tests/party/temporary_forms_test.gd::test_with_the_day_and_night_off_a_sky_shaymin_stays_so_by_night`

Why: the main games bring it back at night; the reference, out of morning
and day, dusk too, the moments the Gracidea is refused in. Chosen by
Ludovic, 2026-12-22.

### PKM-143 Frozen or fainted, a Sky Shaymin of the party is Land again at any hour

At the next minute of the clock, the day and night on or not; knocked
out by poison on the map, at once. In a battle, HLD-113 and HLD-114.

- **Given** a frozen Sky Shaymin, a fainted one and a burnt one, the day
  and night off, **when** a minute goes by, **then** the first two are
  Land, the fainted one at 0 HP; the burnt one stays Sky.
- **Given** a poisoned Sky Shaymin at 1 HP under the faint flag, **when**
  poison knocks it out, **then** it is Land.

Tests: `tests/party/temporary_forms_test.gd::test_frozen_or_fainted_a_sky_shaymin_of_the_party_is_land_again_at_any_hour`,
`tests/party/temporary_forms_test.gd::test_knocked_out_by_poison_a_sky_shaymin_is_land_again_at_once`

Why: the reference and the main games bring it back frozen; neither
fainted. Chosen by Ludovic, 2026-12-22.

### PKM-144 Hoopa Unbound is Confined again once its days are gone, a day off each midnight

Its `form_days` (3 from the Prison Bottle, BAG-075) lose a day at each
midnight of the game's day (`Wildgrass.daytime.days()`), as the Pokérus's
(PKM-131): the game's own clock's or the player's calendar's, never the
hours gone by. None left, it is Confined, its share of HP kept. Another
species keeps its form, days or none.

- **Given** a Hoopa Unbound of the party with 3 days left, **when** a
  midnight goes by, **then** 2 are left; two more, Confined, none left.

Tests: `tests/party/temporary_forms_test.gd::test_hoopa_unbound_is_confined_again_once_its_days_are_gone`

Why: as the reference's, its days counted by midnights, not in real
hours. Chosen by Ludovic, 2026-12-22.

### PKM-145 Hoopa's days go 4 at most at once, none while time stands still

A game loaded days later takes 4 at most, as the reference's; while the
game's time stands still the days go by uncounted; the hour's source
changed, the next day is only noted.

- **Given** a Hoopa Unbound with 9 days left, **when** ten midnights go by
  at once, **then** 5 are left; the time standing still, two more leave
  them.
- **Given** the hour's source changed, **then** no day is taken.

Tests: `tests/party/temporary_forms_test.gd::test_4_days_at_most_go_at_once_none_while_time_stands_still`,
`tests/party/temporary_forms_test.gd::test_another_source_of_the_hour_counts_its_days_afresh`

Why: the reference catches up only on a game loaded in real time; the
engine whichever the clock, as the Pokérus's.

### PKM-146 A Hoopa Unbound with no day left is Confined at the next midnight

Made Unbound by hand, or read from an older save without days: as the
reference's, its count goes below none at the next midnight.

- **Given** a Hoopa Unbound of the party with no day left, **when** the
  first minute is told, **then** it stays Unbound; at the next midnight,
  Confined.

Tests: `tests/party/temporary_forms_test.gd::test_an_unbound_hoopa_with_no_day_left_is_confined_at_the_next_day`

### PKM-147 Hoopa's days left and the last day counted are kept in the save

`form_days` with the Pokémon (none in an older save); the last day
counted and its source in the save's `temporary_forms` part.

- **Given** a Hoopa Unbound with 2 days left, **when** it is written and
  read, **then** 2 days left; written without them, none.

Tests: `tests/party/temporary_forms_test.gd::test_the_days_left_and_the_last_day_counted_are_kept_in_the_save`

### PKM-148 Left in the day care, Hoopa Unbound is Confined again; Shaymin stays Sky

Its first form back as it is left, its days gone.

- **Given** a Hoopa Unbound and a Sky Shaymin, **when** both are left in
  the day care, **then** Hoopa is Confined, Shaymin Sky.

Tests: `tests/party/temporary_forms_test.gd::test_left_in_the_day_care_hoopa_is_confined_again_shaymin_stays_sky`

Why: the reference brings back neither there. Two wikis of three bring
Hoopa back at the day care (Bulbapedia, Poképédia; the fandom wiki says
nothing of it); only Bulbapedia brings Shaymin back there. Chosen by
Ludovic, 2026-12-22.

### PKM-149 Laid in a box, Shaymin and Hoopa take their first form back

Laid by the PC, stored with the party full or put in a battle box
(`_keep()` of `WgBoxesService`): Land, Confined, no day left. Another
species keeps its form.

- **Given** a Sky Shaymin, two Hoopa Unbound and a Tornadus in form 1,
  **when** they are put in a box, stored and put in a battle box, **then**
  Shaymin and Hoopa are in form 0; Tornadus stays in form 1.

Tests: `tests/party/temporary_forms_test.gd::test_laid_in_a_box_shaymin_and_hoopa_take_their_first_form_back`

Why: as the reference's, as they are laid in a box. The three wikis
(Bulbapedia, Poképédia, the fandom wiki) say so for both before the
seventh generation; from it, as they are taken out. Chosen by Ludovic,
2026-12-22.

## TMs, stones and Rare Candies

### PKM-080 A TM teaches its move to one that learns it by TM, never to an egg

One knowing the move already is neither able nor unable: "learned".

- **Given** a TM of Work Up, **when** it is used on Pichu, which learns
  it by TM, **then** "Pichu learned Work Up!"; Eevee, which does not, is
  unable.

Tests: `tests/party/item_use_test.gd::test_a_tm_teaches_its_move_to_one_that_learns_it_by_tm_never_an_egg`

Why: the reference lets a TM teach any move the species learns but by
breeding; the engine takes its list of TMs. Chosen by Ludovic,
2026-12-03.

### PKM-081 A stone works on one it makes evolve, and is used up once it evolved

- **Given** a Thunder Stone, **when** it is used on Pichu, **then** it
  evolves and one stone is used; on one it does not make evolve, none.

Tests: `tests/party/item_use_test.gd::test_a_stone_works_on_one_it_makes_evolve_never_an_egg_nor_one_holding_an_everstone`

### PKM-082 A stone's evolution cannot be cancelled

- **Given** a Thunder Stone used on Pichu, **when** the player cancels the
  evolution, **then** it evolves.

Tests: `tests/party/item_use_test.gd::test_a_stone_s_evolution_may_not_be_cancelled`

### PKM-083 A Rare Candy works below the level limit, or on one that would evolve

At the limit, one candy: no level, the evolution.

- **Given** Eevee at the limit, evolving at that level, **when** a Rare
  Candy is used, **then** it evolves, one candy used.

Tests: `tests/party/item_use_test.gd::test_a_rare_candy_works_below_the_limit_or_on_one_that_would_evolve`

### PKM-084 Rare Candies ask how many, from 1, and grow as many levels

No more than those held and those the levels left take (one: not asked);
cancel uses none; each gives 5 friendship.

- **Given** three Rare Candies, **when** the player takes two, **then**
  "Pichu grew to Lv. 11!", "Pichu grew to Lv. 12!", two used.

Tests: `tests/party/item_use_test.gd::test_rare_candies_ask_how_many_and_grow_as_many_levels`

Why: the reference starts at 0 (one used, given back), and cancelling
does not cancel.

### PKM-092 Exp. Candies ask how many, from 1, and give their experience a level at a time, no stats shown

On a Pokémon not an egg, below the level limit. No more than those held
and those the experience left to the limit takes (one: not asked); cancel
uses none; what goes past the limit is lost. Each level gained: the
`level_up` sound, "{pokemon} grew to Lv. {level}!"
(`wg.party.grew_by_experience`, Studio's `100018:62`), that level's moves,
then its evolution by level, which the player may cancel; evolved, it goes
on growing. No friendship given.

- **Given** three Exp. Candies of 400 on Pichu level 10, **when** the
  player takes two, **then** "Pichu grew to Lv. 11!", "Pichu grew to Lv.
  12!", 800 experience, no stats window.
- **Given** Eevee evolving at level 11, **when** two such candies are
  used, **then** "Eevee grew to Lv. 11!", it evolves, "Pichu grew to Lv.
  12!".

Tests: `tests/party/item_use_test.gd::test_exp_candies_ask_how_many_and_give_it_a_level_at_a_time_no_stats_shown`,
`tests/party/item_use_test.gd::test_an_exp_candy_evolves_it_on_the_way_and_it_goes_on_growing`,
`tests/party/item_use_test.gd::test_an_exp_candy_works_below_the_limit_what_goes_past_it_lost`

Why: Better than the reference: it asks from 0 (one used, given back) and
cancelling does not cancel; here as the Rare Candy. Its words and no stats
window are the reference's. Chosen by Ludovic, 2026-12-15.

## Zones

### PKM-085 A Studio zone is named by Studio's line, its panel its banner; panel 0 shows none

Its name kept for the summary's memo. Imported, it is the game's own zone,
its name a key.

- **Given** Studio's zone 0 with panel 0, **when** it is read, **then** it
  shows no banner and keeps its name.
- **Given** Studio's zones 2 and 0, **when** imported, **then** each keeps
  Studio's number (STU-155).

Tests: `tests/studio/zones_test.gd::test_a_studio_zone_is_named_by_its_line_with_its_panel_as_banner`,
`tests/studio/zones_test.gd::test_a_broken_zone_file_is_logged_once`,
`tests/studio/data_import_test.gd::test_zones_become_the_game_s_their_names_keyed`

### PKM-093 A Studio zone's maps, world maps, cell, fly point and wild groups are the engine's, by their ids

A number Studio has no map or world map for is left out; no position, no
cell. Its `warp`, where Fly lands, is its fly point on its first map
(MVE-134); half a cell, or no map, none.

- **Given** Studio's zone on maps 20 and 99, world maps 1, 0 and 5,
  **when** it is read, **then** its maps `map020`, its world maps
  `worldmap_1` and `worldmap_0`; its warp (7, 9) its fly point on
  `map020`.

Tests: `tests/studio/zones_test.gd::test_a_studio_zone_s_maps_world_maps_cell_and_groups_by_their_ids`

### PKM-094 A Studio world map: the later file of its id wins, its cells the zones' ids

Its files are read in order, as the reference: `worldmap_0.json` wins over
`0.json`. A cell's number no zone has is no zone; its name is the region's
text; imported, its picture is copied, its name keyed and its number in
Studio kept, for Studio's scripts (STU-126).

- **Given** `0.json` and `worldmap_0.json` both `worldmap_0`, **when** it
  is read, **then** it is the second's.

Tests: `tests/studio/zones_test.gd::test_a_studio_world_map_the_later_file_of_its_id_winning_its_cells_zones`,
`tests/studio/data_import_test.gd::test_world_maps_become_the_game_s_their_names_keyed_their_pictures_copied`

## The day care

How to use it: the wiki's [Run a day care](../wiki/Run-a-day-care.md).
These choices were decided for the game.

### PKM-106 A day care holds two Pokémon; one never used is empty, with no chance of an egg

Day cares go by number; a third Pokémon, or none, is refused.

- **Given** day care 5 never used, **when** it is asked about, **then** it
  is empty and not full, its chance 0, no egg, nothing to take back.
- **Given** a mother then a father left in it, **when** a third is left,
  **then** it is refused; the second is at index 1, none at 2 or -1.

Why: Better than the reference: a day care never used is empty, its
chance 0; the reference failed there.

Tests: `tests/party/daycare_test.gd::test_a_day_care_takes_two_then_is_full_one_never_used_is_empty_with_no_chance`

### PKM-107 Taking one back costs 100 by level gained plus one, the other moving up

Its chance of an egg goes with it; an egg already laid stays, as it was
made, to be taken.

- **Given** a mother left at level 30 now 33 and a father at 30, **when**
  each is priced, **then** 400 and 100; the mother taken back, the father
  is at index 0, the chance 0.
- **Given** an egg laid, **when** its father, who passed it Quick Attack
  and has since forgotten it, is taken back, **then** the egg is still
  there, Quick Attack known.

Why: Better than the reference: the egg is made as it is laid, so it can
still be taken; taking the egg after a parent left crashed there.

Tests: `tests/party/daycare_test.gd::test_taking_one_back_costs_100_by_level_gained_plus_one_the_other_moving_up`,
`tests/party/daycare_test.gd::test_the_egg_is_made_as_it_is_laid_and_waits_once_a_parent_left`

### PKM-108 The chance of an egg goes by species, original trainer and the Oval Charm

In 100: one species, 70 of two trainers, 50 of one; two species, 50 and 20.
With the Oval Charm in the bag, 88, 80, 80 and 40. Ditto is another
species.

- **Given** a mother and a father of another species of another trainer,
  **when** they are left, **then** 50; with the charm, 80.

Why: Better than the reference: the main games go by the species, not by a
shared egg group (Bulbapedia's and Poképédia's breeding pages, fandom's);
the reference gave two species of one group the chance of one species.

Tests: `tests/party/daycare_test.gd::test_the_chance_of_an_egg_goes_by_species_trainer_and_the_oval_charm`

### PKM-109 No egg from one gender, one of none without Ditto, two Dittos, or no shared group

Nor from the egg group that never breeds, nor from Manaphy or Phione but
with Ditto; with Ditto, any other group.

- **Given** two females, two males, two of no gender, a male with one of
  no gender, two Dittos, **when** each pair is left, **then** 0.
- **Given** a male of a group of its own with Ditto, **when** they are
  left, **then** 20.

Why: Better than the reference: a Pokémon breeds with one of the other
gender, or Ditto (Bulbapedia's, Poképédia's and fandom's breeding pages);
the reference let two of no gender, or a male and one of no gender, breed.

Tests: `tests/party/daycare_test.gd::test_no_egg_from_one_gender_one_of_none_without_ditto_two_dittos_or_no_shared_group`

### PKM-110 Each step gives them one experience point, a level teaching its moves without a word

Over four moves, the first is forgotten; none past the level limit.

- **Given** one 2 points from level 20, where it learns Slash, **when** the
  player takes two steps, **then** it is level 20, its first move gone for
  Slash, no screen open; one at the level limit gains nothing.

Tests: `tests/party/daycare_test.gd::test_each_step_raises_them_one_point_a_level_teaching_its_moves_unsaid`

### PKM-111 A step walked counts; on each 256th, each move tries to lay

Only the player's step walked counts: not a slide, nor one while a script
runs or a screen is open; but each of the player's steps and slides
raises the Pokémon, and while the count stays on a 256th each tries to
lay. A jump ends no step, as the reference's: it does nothing. A lone
Pokémon, or a chance of 0, never lays.

- **Given** 255 steps counted, **when** a jump, then a step, **then** 256
  and an egg.
- **Given** the menu open, **when** the player moves, **then** the count
  stays, the Pokémon gain their point.
- **Given** a Pokémon left, **when** the player jumps, **then** it gains
  nothing; when the player slides, it gains its point.

Tests: `tests/party/daycare_test.gd::test_a_counted_step_adds_up_and_each_move_on_a_256th_tries_to_lay`,
`tests/party/daycare_test.gd::test_no_egg_in_a_thousand_tries_at_a_chance_of_0`,
`tests/party/daycare_test.gd::test_the_player_s_walk_counts_not_a_jump_a_slide_a_script_nor_an_open_screen`

### PKM-112 The egg is the mother's baby at level 1, holding nothing, hatching in its steps

Ditto's partner, of either gender, is the mother. Manaphy with Ditto lays
Phione; Nidoran♀ and Nidoran♂, Volbeat and Illumise, one of the two drawn;
a mother whose baby needs an incense lays it if a parent holds it, else
her own species.

- **Given** Ditto and a male Pikachu, **when** they lay, **then** Pichu.
- **Given** Tauros and Miltank, **when** they lay, **then** Miltank only.

Why: Better than the reference: only Nidoran and Volbeat with Illumise
are drawn (Bulbapedia's gender counterparts, Poképédia's breeding page);
the reference drew Tauros and Miltank too.

Tests: `tests/party/daycare_test.gd::test_the_egg_is_the_mother_s_baby_at_level_1_holding_nothing_hatching_in_its_steps`,
`tests/party/daycare_test.gd::test_phione_with_ditto_nidoran_and_volbeat_drawn_not_miltank_an_incense_s_baby`

### PKM-113 The egg comes in the mother's ball; of one species, either parent's

With Ditto, the other's; a Master Ball, a Cherish Ball or a Strange Ball
is never passed, a Poké Ball instead.

- **Given** a mother in an Ultra Ball and a father of her species in a
  Great Ball, **when** they lay 30 times, **then** both balls.

Why: Better than the reference: of one species, the father's ball may be
passed too, and the Strange Ball is not (Bulbapedia's and Poképédia's
breeding pages); the reference always took the mother's.

Tests: `tests/party/daycare_test.gd::test_the_egg_comes_in_the_mother_s_ball_of_one_species_either_s_not_a_master_ball`

### PKM-114 An Everstone passes its holder's nature; the mother's ability slot passes 8 in 10, her hidden one 6

Both holding one, either nature is drawn. A slot not passed is drawn as a
new Pokémon's.

- **Given** the father holding an Everstone, **when** they lay, **then**
  his nature.

Tests: `tests/party/daycare_test.gd::test_an_everstone_passes_its_holder_s_nature_one_of_two_drawn`,
`tests/party/daycare_test.gd::test_the_mother_s_ability_slot_passes_8_in_10_its_hidden_one_6`

### PKM-115 The egg knows the level moves both parents know, the egg moves either knows, Volt Tackle

Volt Tackle when the baby is Pichu and a parent holds a Light Ball.

- **Given** a mother knowing Tackle and Slash, a father Slash and Quick
  Attack, an egg move, **when** they lay, **then** Tackle, Slash, Quick
  Attack.

Tests: `tests/party/daycare_test.gd::test_the_egg_knows_level_moves_both_parents_know_egg_moves_either_volt_tackle`

### PKM-116 Three values are passed, five with a Destiny Knot; a power item passes its stat

Each of the three is drawn as the reference: HP only first, Defense never
last; each from a parent drawn. Both holding a power item, one of them is
drawn.

- **Given** a father holding a Power Weight, **when** they lay, **then**
  the egg has his HP value.

Why: Better than the reference: with a power item on each parent, one of
them passes its stat (Bulbapedia's and Poképédia's breeding pages); the
reference passed both.

Tests: `tests/party/daycare_test.gd::test_three_values_pass_hp_only_first_defense_not_last_five_with_a_destiny_knot`,
`tests/party/daycare_test.gd::test_a_power_item_passes_its_stat_one_of_two_when_both_hold_one`

### PKM-163 An egg follows the generation: its ball, its nature, its hidden ability, its values

The `rules` config (FND-060). Up to the fifth, a Poké Ball; in the sixth, a
mother's only, a male with Ditto giving a Poké Ball. In the fourth, an
Everstone passes one time in two. In the fifth, a hidden ability is not passed
with Ditto. Before the sixth, a Destiny Knot changes nothing.

- **Given** generation 6, a male in a Great Ball and Ditto, **when** they
  lay, **then** a Poké Ball; in the seventh, a Great Ball.
- **Given** generation 5 and a parent holding a Destiny Knot, **when** they
  lay, **then** three values pass, as without it.

Tests: `tests/party/daycare_test.gd::test_the_ball_passed_by_generation`,
`tests/party/daycare_test.gd::test_an_everstone_passes_one_time_in_two_in_the_fourth_generation`,
`tests/party/daycare_test.gd::test_a_hidden_ability_is_not_passed_with_ditto_in_the_fifth_generation`,
`tests/party/daycare_test.gd::test_a_destiny_knot_does_nothing_before_the_sixth_generation`

### PKM-117 The save keeps each day care, its egg and the steps

A day care in a save that is not one, or a Pokémon that is not, is left
out.

- **Given** day care 3 with an egg, 256 steps, **when** the game is saved
  and loaded, **then** the same, its prices and chance too.

Tests: `tests/party/daycare_test.gd::test_the_save_keeps_each_day_care_its_egg_and_the_steps`

### PKM-118 `daycare` is the day care as Studio's scripts call it

`store`, `retrieve_pokemon` (`retreive_pokemon`, `withdraw_pokemon`),
`price`, `get_pokemon`, `full`, `empty`, `has_egg` (`layed_egg`),
`retrieve_egg`, `retrieve_egg_rate`; the day care gone, nothing.

- **Given** Ma the Mama in the party, **when** a script leaves it in day
  care 0, **then** its price 100, its name "Mama", given name "Ma".
- **Given** an egg laid, **when** a script takes it, **then** an egg, none
  left.

Tests: `tests/studio/daycare_words_test.gd::test_a_pokemon_of_the_party_is_left_named_priced_then_taken_out`,
`tests/studio/daycare_words_test.gd::test_an_egg_laid_is_told_its_chance_too_then_taken`,
`tests/studio/daycare_words_test.gd::test_a_day_care_the_game_no_longer_has_holds_nothing_and_takes_nothing`

### PKM-119 `pokemon_party.add_pokemon` takes one in, a full party sending it to a box; `remove_pokemon` takes one out

True in the party, the box's number in a box, false if none.

- **Given** a full party, **when** a script adds the Pokémon taken back,
  **then** box 0.

Tests: `tests/studio/daycare_words_test.gd::test_two_left_fill_it_each_word_takes_one_back_to_the_party`,
`tests/studio/daycare_words_test.gd::test_a_full_party_sends_it_to_a_box_its_number_given`

## Eggs hatching

How to use it: the wiki's [Run a day care](../wiki/Run-a-day-care.md#eggs-hatching).
These choices were decided for the game.

### PKM-120 Each step counted brings each egg of the party a step closer, two behind a lead with a hatching ability

The steps counted as PKM-111 counts them: not a slide, a jump, one while a
script runs or a screen is open. The lead's ability among the party
config's `faster_hatching` (Magma Armor, Flame Body, Steam Engine) takes a
second step, never below none; only the first of the party counts, as the
reference's.

- **Given** eggs 3 and 5 steps away, **when** a step is counted, **then**
  2 and 4, the other Pokémon untouched; a step not counted, nothing.
- **Given** a Flame Body lead, **when** a step is counted, **then** an egg
  4 steps away is 2 away, one 1 step away hatches; Flame Body second, one
  step.

Tests: `tests/party/hatching_test.gd::test_a_counted_step_brings_each_egg_closer_not_the_others_nor_an_uncounted_one`,
`tests/party/hatching_test.gd::test_a_lead_with_a_hatching_ability_counts_two_never_below_none`

### PKM-121 An egg with no step left hatches the player's, counted by the Pokédex and the quests

As the reference's: caught here and now by the player, in the zone the
player is in, its ball and name kept; seen and caught in the Pokédex,
defeated and caught once more; its friendship the party config's
`hatched_friendship`, 120; the quests told `hatch_egg`. It is done on the
step, so that a save after it keeps it; its screen waits.

- **Given** an egg 1 step away, another trainer's, **when** a step is
  counted, **then** it is no egg, the player's, friendship 120, Togepi
  seen and caught, defeated 1, caught 1, `hatch_egg` told.

Tests: `tests/party/hatching_test.gd::test_at_none_left_it_hatches_the_player_s_counted_and_waits_for_its_screen`

### PKM-122 The hatching plays at the step's end: the Repel's words first, then each egg in turn, then a wild battle

As the reference's; what poison did plays between the Repel's words and
the hatching (PKM-157). A jump ends no step: nothing hatches. The
`hatching` screen unknown, nothing shows.

- **Given** a Repel wearing off and an egg hatching on a step where a wild
  Pokémon comes out, **when** the step ends, **then** the Repel's words,
  the hatching, the battle.
- **Given** two eggs hatched on one step, **when** the step ends, **then**
  one hatching, then the other.

Tests: `tests/party/hatching_test.gd::test_after_a_step_the_repel_s_words_then_the_hatching_then_the_battle`,
`tests/party/hatching_test.gd::test_two_hatched_play_in_turn_no_nickname_on_no_nor_left_as_it_was`

### PKM-123 The hatching screen says "Oh?", rocks, glows and shows the Pokémon, then asks for a nickname

The `evolve` music plays, then `evolved` as it shows; the music before
comes back as it closes. The `egg_move` sound at each of three swings. Its
egg is its form's egg picture, else the game's. Keys do nothing while it
plays. Yes opens the `naming` screen, 12 letters; a name left as it was
names nothing.

- **Given** Togepi hatched, **when** its screen plays and the player says
  Yes and names it Spiky, **then** "Oh?", "Togepi hatched from the Egg!",
  the question, then Spiky.

Tests: `tests/party/hatching_test.gd::test_its_screen_says_plays_and_asks_a_nickname_given_on_yes`,
`tests/party/hatching_test.gd::test_two_hatched_play_in_turn_no_nickname_on_no_nor_left_as_it_was`,
`tests/party/hatching_test.gd::test_the_game_s_egg_picture_when_its_form_has_none`

### PKM-124 The hatching screen draws as the reference's frames

The egg rocks on its base 3 seconds, 10° each way; glows orange from
frame 181 to 361 as the screen warms from 211 to 331; at 362 a white
flash a third of a second and the Pokémon, white, its white going from
392 to 432. With no Pokémon, it closes.

- **Given** the screen, **when** drawn at 0.5 s, **then** the egg leans
  10°; at 6.1 s, the Pokémon, the flash at 0.8.

Tests: `tests/party/hatching_test.gd::test_its_animation_rocks_glows_warms_flashes_and_shows_it_whitened`

### PKM-160 An egg is made hatching after its form's steps, holding nothing, got received or found here and now

`make_egg(pokemon, how)` of the Pokémon maker, for the day care's eggs,
the quests' and Studio's `add_egg`: its steps its form's (1 at least), no
item, `egg_how` (`received` by default, `found`), `egg_in` the zone the
player is in, `egg_at` now. An `egg_in` or `egg_at` it has is kept, and
all three stay once it hatched, for its memo.

- **Given** the player in Dark Cave at 1234, **when** a Togepi holding an
  Oran Berry is made an egg found, **then** 2560 steps, no item, found,
  Dark Cave, 1234; one with a place and day given keeps them, received.
- **Given** that egg hatched, **then** it keeps found, Dark Cave, 1234.
- **Given** a day care's or a quest's egg, **then** received.

Tests: `tests/party/hatching_test.gd::test_an_egg_made_hatches_in_its_form_s_steps_got_here_and_now_its_own_place_kept`,
`tests/party/daycare_test.gd::test_the_egg_is_the_mother_s_baby_at_level_1_holding_nothing_hatching_in_its_steps`,
`tests/story/quest_pokemon_test.gd::test_a_pokemon_and_an_egg_are_given_as_earnings`

Why: the reference's `egg_init`, but a script's `egg_in` is kept, where
the reference takes the player's zone over it.

### PKM-161 A Pokémon's own catch rate wins over its form's; at 0 a ball is blocked

`own_catch_rate`, 0 to 255 (Studio's `rareness`), -1 for its form's:
`catch_rate()` is what a ball's rate starts from, and 0 blocks the ball.

- **Given** a wild foe of catch rate 45 at full HP with its own at 90,
  **when** a Poké Ball's rate is counted, **then** 30; its own at 0, the
  ball blocked; its form's at 0 and its own at 45, not blocked.

Tests: `tests/battle/catch_test.gd::test_a_pokemon_s_own_catch_rate_wins_over_its_form_s_0_blocking_the_ball`

## Walking on the map

How to use it: the wiki's [Make Pokémon grow](../wiki/Make-Pokemon-grow.md#walking-on-the-map).
The steps counted are PKM-111's: not a slide, a jump, one while a script
runs or a screen is open (`Wildgrass.field_steps`).

### PKM-155 Every fourth step counted, each poisoned Pokémon loses 1 HP, 2 badly poisoned; not with Immunity

By the `party` config: `poison_steps`, `poison_damage`, `poison_spared`.
An egg, a Pokémon knocked out or of another status is not hurt; each hurt
tells the party changed once.

Why: the main games hurt every 4 steps up to the fourth generation
(Bulbapedia and Poképédia), the reference every 8; from the fifth, poison
does nothing on the map: `poison_steps` 0. The 2 HP of a badly poisoned
Pokémon and Immunity sparing it are the reference's: the wikis do not
settle them.

- **Given** a poisoned, a badly poisoned, a poisoned with Immunity, a
  burnt and an egg, all at 20 HP, **when** 3 steps are counted, **then**
  nothing; at the fourth, 19 and 18, the others 20; steps not counted,
  nothing.
- **Given** `poison_steps` 0, **when** 8 steps, **then** nothing.

Tests: `tests/party/field_steps_test.gd::test_every_fourth_counted_step_hurts_the_poisoned_by_status_not_immunity_nor_an_egg`

### PKM-156 Brought down to 1 HP, it is cured there; under the faint flag, knocked out at 0, the Nuzlocke burying it

While the story flag `poison_faint_flag` holds, it is knocked out at 0
HP (its status gone with its HP); else, at 1 HP or below, it keeps 1 HP
and is cured. The Nuzlocke mode on buries the knocked out at once
(`bury()`), their held item back in the bag.

Why: cured at 1 HP is the fourth generation's (Bulbapedia, Poképédia) and
the reference's with its switch 77 off; knocked out, the first three
generations' and the reference's with it on. A whole party knocked out
blacks out: PKM-162.

- **Given** poisoned at 2 HP, badly poisoned at 3, poisoned at 1, **when**
  the fourth step, **then** each at 1 HP, cured; poisoned at 3, 2 HP,
  still poisoned.
- **Given** the flag, poisoned at 1 and 2 HP, **when** the fourth step,
  **then** 0 and 1, the first knocked out, still in the party; the
  Nuzlocke mode on, both buried in order, the healthy one left.

Tests: `tests/party/field_steps_test.gd::test_brought_down_to_1_hp_it_is_cured_there_then_said_after_the_sound_and_flash`,
`tests/party/field_steps_test.gd::test_under_its_flag_it_is_knocked_out_at_0_said_and_buried_by_the_nuzlocke`

### PKM-157 Poison plays at the step's end, after the Repel's words, before the eggs hatched and a battle

Once: the `poison` sound, the map flashing the `party` config's
`poison_flash` (the reference's purple) over a third of a second and
shaking a little; then, in turn, "{pokemon} was cured of poisoning."
(`wg.poison.cured`) or "{pokemon} fainted!" (`wg.poison.fainted`) for
each, in the party's order. Played, nothing more plays.

- **Given** three cured, **when** played, **then** the sound and the flash,
  then three messages in order.
- **Given** a poisoned Pokémon and an egg hatching on a step where the
  Repel wears off and a wild Pokémon comes out, **when** the step ends,
  **then** the Repel's words, the poison's sound with the egg still
  waiting, the battle after the hatching.
- **Given** a poisoned Pokémon hurt on a step where nothing else
  happens, **when** the step ends, **then** the poison's sound still plays.

Tests: `tests/party/field_steps_test.gd::test_brought_down_to_1_hp_it_is_cured_there_then_said_after_the_sound_and_flash`,
`tests/party/field_steps_test.gd::test_poison_plays_at_the_step_s_end_after_the_repel_before_the_hatching_and_battle`,
`tests/party/field_steps_test.gd::test_poison_alone_at_the_step_s_end_plays_too`

### PKM-162 Poison knocking the last Pokémon able out, the player blacks out as from a wild battle lost

Its fainting said, poison plays a wild battle's defeat (BTL-106's path):
"{player} has no more Pokémon that can fight!", "{player} panicked and
dropped ${money}...", "{player} blacked out!" (the `lost_texts`, as the
battle screen's), the money lost as a battle's (`lose_money()`); the
`blacked_out` hook runs on the map, given null (no battle); then the
player goes to the `battle` config's return point, facing up, through a
fade (the map config's `fade_seconds`), the `defeat_common_event`
started; no return point, the party is healed where it stands. Nothing
else plays on that step: a wild Pokémon met on it starts no battle. An
egg left is not able. A save restored forgets a black out not played.

Why: the first three generations black the player out when poison knocks
the last Pokémon out on the map, as a battle lost: money lost, sent back
to the last Pokémon Center (Bulbapedia, Poképédia). The reference has no
such black out: its party stays knocked out where it stands.

- **Given** the faint flag, a poisoned Pokémon at 1 HP and an egg, a
  return point in town, $500, **when** the fourth step plays, **then**
  its fainting, the three defeat lines with $240 dropped, $260 left, the
  hook given null on the field, the player in town at (5, 6) facing up
  through the fade, the common event wanted, the party left to it.
- **Given** one knocked out and one standing, **when** played, **then**
  no black out; the last one down with no return point, both healed
  where they stand.
- **Given** a black out not played, **when** a save is restored and
  poison hurts again, **then** no black out.
- **Given** a wild Pokémon met on the step that blacks out, **when** the
  step ends, **then** the Repel's words, no battle.

Tests: `tests/party/field_steps_test.gd::test_the_last_able_knocked_out_by_poison_blacks_out_as_a_wild_battle_lost`,
`tests/party/field_steps_test.gd::test_a_survivor_keeps_the_player_standing_no_return_point_heals_where_it_stands`,
`tests/party/field_steps_test.gd::test_blacked_out_by_poison_on_a_step_no_battle_starts`

### PKM-158 Every 128th step counted, one time in two, each but an egg gains 2, 2 or 1 friendship, its item multiplying, its ball adding

By the `party` config: `friendship_steps`, `walking_friendship` (under 100,
under 200, from 200; not three values: the default, said). As a level's
in battle (BTL-071): times the held item's factor (the `battle` config's
`friendship_items`: Soothe Bell 1.5), rounded down, then, if any is
gained, plus the ball's bonus (`friendship_balls`: Luxury Ball 1).

Why: 128 steps, one time in two, 2 under 200 and 1 above, are the sixth
and seventh generations' (Bulbapedia, Poképédia) and the reference's. The
Luxury Ball's +1 is the wikis'; one rule for every friendship gained, the
battle's.

- **Given** gains 3, 2, 0 and friendships 50, 100, 220, 50 in a Luxury
  Ball, 50 with a Soothe Bell, 50 with both, 220 in a Luxury Ball and an
  egg, **when** 128 steps, six times, **then** each time the draw wins,
  +3, +2, 0, +4, +4, +5, 0 and the egg unchanged; 127, none.
- **Given** `friendship_steps` 0, **when** 256 steps, **then** none.

Tests: `tests/party/field_steps_test.gd::test_every_128th_counted_step_one_time_in_two_each_but_an_egg_gains_friendship`,
`tests/party/field_steps_test.gd::test_a_walking_friendship_not_of_three_values_is_the_default_said`

### PKM-159 The save keeps the steps counted; an older save, none

The `field_steps` part; a restored game has nothing left to play.

- **Given** 3 steps, **when** saved, **then** 3; restored from 9, 9 and
  nothing to play; from none or below none, 0.

Tests: `tests/party/field_steps_test.gd::test_the_save_keeps_the_steps_counted_an_older_one_none`
