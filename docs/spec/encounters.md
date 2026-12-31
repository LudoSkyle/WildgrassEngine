# Wild encounters

This page states what the engine does for wild encounters today, and why
where it differs from the reference. How to use them: the wiki's
[Add wild Pokémon](../wiki/Add-wild-Pokemon.md). The battle that follows is
on [Battles](battles.md).

## Where and how often

### ENC-001 Wild Pokémon live on the tiles that name their terrain, in their area

A tile's `encounter` names its terrain, its `encounter_area` (0 by
default) tells apart two parts of a map of the same terrain.

- **Given** a table of area 1 on the north grass, **when** the player steps
  into the grass of area 0, **then** nothing of it comes out; into the
  north grass, its Pokémon does.

Tests: `tests/wild/step_test.gd::test_the_area_of_the_tile_chooses_its_tables`,
`tests/wild/tables_test.gd::test_only_the_tables_that_fit_the_terrain_area_tool_and_condition`

### ENC-002 A tile naming no terrain, or no tile, is regular ground

Only a `regular_ground` table is drawn there, by a step or by a tool.

- **Given** a `regular_ground` table, **when** the player steps into the
  grass, **then** none comes out; on a tile naming none, or where no tile
  is, one does.

Tests: `tests/wild/step_test.gd::test_a_regular_ground_table_brings_one_out_where_no_tile_names_a_terrain`,
`tests/wild/tools_test.gd::test_a_tile_naming_no_terrain_is_regular_ground_for_rock_smash`

### ENC-003 Each terrain has one countdown, drawn around its steps on average

From 1 to twice the average less one, most often near the average.

- **Given** a map of 30 steps on average, **when** its countdown is drawn
  400 times, **then** each is from 1 to 59, most from 20 to 40.

Tests: `tests/wild/step_test.gd::test_the_countdown_is_drawn_as_the_reference_s_and_counts_every_step_down`

Why: the reference has a countdown for each group: two groups of one
terrain bring Pokémon twice as often. Agreed by Ludovic,
2026-12-03.

### ENC-004 Every step counts every countdown down; one at zero off its terrain is lost

On the step a countdown reaches zero, a Pokémon comes out if the player
stands on its terrain; otherwise that chance is lost and the countdown
drawn again.

- **Given** a grass countdown at 1, **when** the player steps off the
  grass, **then** none comes out and the countdown is drawn again; on the
  grass, one comes out.

Tests: `tests/wild/step_test.gd::test_the_countdown_is_drawn_as_the_reference_s_and_counts_every_step_down`,
`tests/wild/step_test.gd::test_its_chance_lost_off_the_grass_and_drawn_again`,
`tests/wild/step_test.gd::test_a_countdown_reaching_zero_elsewhere_brings_no_one_here_and_each_is_drawn_again_after_one`

### ENC-005 Every countdown is drawn again on a new map and after an encounter

- **Given** a Pokémon out of the north grass, **when** it is met, **then**
  the other grass's countdown is drawn again too.

Tests: `tests/wild/step_test.gd::test_its_chance_lost_off_the_grass_and_drawn_again`,
`tests/wild/step_test.gd::test_a_countdown_reaching_zero_elsewhere_brings_no_one_here_and_each_is_drawn_again_after_one`

### ENC-065 Two of the party swapped draw every countdown again, the new lead's ability counting at once

As the reference's party screen. Another change of the party (one added
or taken away, one hurt) draws none.

- **Given** a lead with no ability on steps and a second with Stench,
  **when** a Pokémon joins the party, **then** the countdown stays;
  **when** the two are swapped, **then** it is drawn again, twice as long.

Tests: `tests/wild/step_test.gd::test_two_of_the_party_swapped_draw_the_countdowns_again_the_new_lead_counting`

### ENC-006 A terrain's tables share the first one's steps, else the map's; none brings no one

- **Given** a map of 0 steps whose first grass table has none and its
  second 1, **when** the player steps into the grass, **then** none comes
  out; once the first has 1, one comes out of either.

Tests: `tests/wild/step_test.gd::test_tables_of_one_terrain_share_the_first_s_steps_else_the_map_s`

### ENC-007 Only the player's own step brings one out

Not turning on the spot, not another walker's step, not a step an event
or a script makes the player take, not a jump nor a slide, which count no
step.

- **Given** a grass map, **when** the player turns in the grass, or another
  walker steps into it, **then** none comes out.
- **Given** a ledge, **when** the player jumps it, **then** the countdown
  stays as it was.
- **Given** a script that walks the player into the grass, **when** the
  step ends, **then** none comes out and the countdown stays; the
  player's own next step brings one.
- **Given** ice, **when** the player slides over it, **then** the
  countdown stays as it was.

Tests: `tests/wild/step_test.gd::test_off_the_grass_turning_or_another_walker_bring_no_one`,
`tests/wild/step_test.gd::test_forced_always_or_never_and_a_jump_counts_no_step`,
`tests/wild/step_test.gd::test_a_step_a_script_makes_the_player_take_counts_nothing_and_brings_no_one`,
`tests/wild/step_test.gd::test_a_slide_on_ice_counts_no_step`

Why: the reference counts every step the player ends, a forced one too,
and only waits with the battle while an event runs. The engine counts
only the player's own steps, so a scene that walks the player never
spends its countdown.

### ENC-008 A trigger or an open screen comes first; none comes out while the map changes

- **Given** a trigger on the grass cell, **when** the player steps on it,
  **then** the trigger runs and no Pokémon comes out.
- **Given** the map changing, **when** the player's step ends in the
  grass, **then** none comes out and the countdown stays.

Tests: `tests/wild/step_test.gd::test_a_trigger_or_a_screen_comes_first`,
`tests/wild/step_test.gd::test_none_comes_out_while_the_map_changes`

### ENC-009 `forced` brings one out at every step that can, or never

- **Given** a map of 0 steps, **when** `forced` is 1, **then** a step in
  the grass brings one out; at 0, none ever.

Tests: `tests/wild/step_test.gd::test_forced_always_or_never_and_a_jump_counts_no_step`

### ENC-075 Forbidden, none comes out, the Repel counting on; allowed again, the countdowns are drawn again

`disabled`, set by RPG Maker's Change Encounter (EVT-156), wins over
`forced`. The countdowns stand still while forbidden and are drawn again
once allowed, not taken back where they stood.

- **Given** forbidden encounters, `forced` 1 and a Repel of 5, **when**
  two steps are taken in the grass, **then** none comes out and the Repel
  has 3 left; with `forced` -1 and a map of 1 step, none either.
- **Given** them allowed again, **then** the countdown is drawn anew and
  the next step counts it down by 1.

Tests: `tests/wild/step_test.gd::test_forbidden_none_comes_out_the_countdowns_still_the_repel_counting_drawn_again_once_allowed`

### ENC-076 The save keeps encounters forbidden; a new game allows them

Part of the `encounters` state, as the reference's game system keeps its
flag.

- **Given** forbidden encounters, **when** saved through JSON, a new game
  started, then restored, **then** allowed after the new game, forbidden
  again once restored.

Tests: `tests/wild/step_test.gd::test_forbidden_encounters_are_saved_and_a_new_game_allows_them`

### ENC-010 None comes out while the party has no Pokémon able to fight

- **Given** a party whose only Pokémon fainted, **when** the player steps
  into the grass, **then** none comes out and none is counted; with 1 HP,
  one does.

Tests: `tests/wild/step_test.gd::test_none_comes_out_while_the_party_has_none_able_to_fight`

## Who comes out

### ENC-011 Every table that fits the cell is drawn from, each Pokémon by its weight

Its level is drawn between its lowest and highest.

- **Given** Rattata levels 2 to 4 of weight 3 and Pidgey level 5 of weight
  1, **when** 4000 are drawn, **then** about three in four are Rattata,
  levels 2 to 5.
- **Given** a map's own table, a registered one and a saved one, **when**
  Pokémon are drawn, **then** each table's come.

Tests: `tests/wild/tables_test.gd::test_a_draw_picks_by_weight_and_a_level_between_the_two`,
`tests/wild/tables_test.gd::test_every_table_that_fits_is_drawn_from_and_tables_are_found_by_id`

Why: the reference draws only from the first group of a terrain: the
others are never seen. Chosen by Ludovic, 2026-12-03.

### ENC-012 A table comes only while its condition holds, read at each step

- **Given** a table on the condition `night`, **when** the flag is set,
  **then** the next draw brings its Pokémon.

Tests: `tests/wild/tables_test.gd::test_only_the_tables_that_fit_the_terrain_area_tool_and_condition`,
`tests/studio/encounters_test.gd::test_a_map_joined_by_or_is_read_at_each_step_on_the_map_s_id`

Why: the reference reads the conditions on arriving on a map and as the
hour turns, drawing every countdown again then.

### ENC-013 A tool's table is never drawn by a step

It has no countdown; only its tool draws it.

- **Given** an Old Rod table on the grass, **when** a step draws, **then**
  none of it; the Old Rod draws it.

Tests: `tests/wild/tables_test.gd::test_only_the_tables_that_fit_the_terrain_area_tool_and_condition`,
`tests/wild/step_test.gd::test_a_countdown_reaching_zero_elsewhere_brings_no_one_here_and_each_is_drawn_again_after_one`

### ENC-014 A table is the map's own, or found by id; an unknown one is logged

By id: registered, else saved in the encounters folder, else from a
source (a Studio project).

- **Given** a map naming `shared`, `saved` and `gone`, **when** it is
  read, **then** the first two are found and "unknown encounter table
  'gone'" is logged.

Tests: `tests/wild/tables_test.gd::test_every_table_that_fits_is_drawn_from_and_tables_are_found_by_id`,
`tests/studio/encounters_test.gd::test_studio_s_groups_become_tables_found_by_id`

### ENC-015 A wrong entry is logged once and left out; the table keeps the others

An unknown species, levels the wrong way round or of 0, no weight.

- **Given** a table with four wrong entries and Zubat, **when** it is
  drawn, **then** always Zubat, and each wrong one logged once.

Tests: `tests/wild/tables_test.gd::test_a_wrong_entry_is_left_out_logged_once`

### ENC-016 A wild Pokémon's shiny rate is its entry's, else the config's

-1: never. A config's rate of 0 is corrected to 4096.

- **Given** an entry of shiny rate 0 and a config of 2, **when** it is
  drawn, **then** its rate is 2.

Tests: `tests/wild/tables_test.gd::test_the_shiny_rate_made_with_is_its_entry_s_else_the_config_s`,
`tests/wild/tables_test.gd::test_a_bad_shiny_rate_is_corrected`

### ENC-017 The same seed draws the same Pokémon

- **Given** a seed, **when** twenty Pokémon are drawn twice from it,
  **then** they are the same.

Tests: `tests/wild/tables_test.gd::test_the_seed_makes_it_repeatable`

### ENC-018 A map without encounters draws no one

- **Given** a map with no `WgEncounters`, **when** a draw is asked,
  **then** it is empty.

Tests: `tests/wild/tables_test.gd::test_a_map_without_encounters_draws_no_one`

## Several at once

### ENC-019 A table of a count above 1 brings that many, none drawn twice

The first is drawn, then the others from its table that many times over,
the first's copy taken out; each has its own level. The first's table
gives the count.

- **Given** a double of Rattata (weight 3) and Pidgey (1), **when** 4000
  are drawn, **then** Rattata and Rattata about 45 %, Pidgey and Pidgey
  about 3.6 %.
- **Given** a horde of five, **when** it is drawn, **then** five, each its
  own level.

Tests: `tests/wild/tables_test.gd::test_a_double_or_a_horde_brings_its_table_s_count_each_drawn_on_its_own`

Why: the reference starts a horde of five as a triple, and an ally turns
any group into a double or a triple; the table's count alone decides here.

### ENC-020 Only the first is seen in the Pokédex until a battle shows the others

- **Given** a double of Rattata and Pidgey, **when** it comes out,
  **then** Rattata is seen, Pidgey is not; **when** its battle starts,
  **then** Pidgey is seen too (DEX-041).

Tests: `tests/wild/step_test.gd::test_a_double_comes_out_whole_its_second_unseen_until_a_battle_shows_it`,
`tests/battle/double_screen_test.gd::test_a_wild_double_from_an_encounter_with_others_its_first_two_both_seen`

## Meeting one

### ENC-021 A wild Pokémon met is counted, kept as the last, and seen in the Pokédex

- **Given** a step in the grass, **when** a Rattata comes out, **then**
  the count is 1, `last` is it, and Rattata is seen.

Tests: `tests/wild/step_test.gd::test_a_step_in_grass_brings_one_out_says_so_and_holds_the_player`

### ENC-022 The `wild_encounter` hook may change it or cancel it

A cancelled one is not counted.

- **Given** a hook returning `{}`, **when** a Pokémon comes out, **then**
  nothing follows and the count stays.

Tests: `tests/wild/step_test.gd::test_the_hook_may_change_or_cancel_and_start_may_be_replaced`

### ENC-077 A wild battle takes a script of its own

`start_wild()`'s `battle_script`, as `start_trainer()`'s (BTL-119). The
`wild_encounter` hook may add it to the Pokémon found.

- **Given** a wild Pokémon found with a `battle_script`, **when** its battle
  is played, **then** the script's moments are called; with none, nothing
  is.

Tests: `tests/battle/battle_script_screen_test.gd::test_start_wild_gives_the_battle_its_script`

Why: a rule for some wild battles alone made a game write `start_wild()`
again. Chosen 2026-12-29.

### ENC-023 A wild Pokémon met starts its wild battle; a game may replace what follows

- **Given** the engine's services, **when** a wild Pokémon is met,
  **then** `start` is the battles' `start_wild`.
- **Given** a game's own `start`, **when** one comes out, **then** the
  game's is awaited.

Tests: `tests/core/services_test.gd::test_a_wild_encounter_starts_a_battle`,
`tests/wild/step_test.gd::test_the_hook_may_change_or_cancel_and_start_may_be_replaced`

### ENC-024 Without a battle, the engine says "A wild {name} appeared!" and holds the player

Its `announce`, until the box closes.

- **Given** `start` set to `announce`, **when** Rattata comes out, **then**
  "A wild Rattata appeared!", and the player cannot walk until it closes.

Tests: `tests/wild/step_test.gd::test_a_step_in_grass_brings_one_out_says_so_and_holds_the_player`

## The lead

### ENC-025 The lead is the party's first Pokémon not fainted and not an egg

None: no lead.

- **Given** an egg first and a fainted Pokémon second, **when** the lead
  is asked, **then** none; with a Rattata after, the Rattata.

Tests: `tests/wild/lead_test.gd::test_the_lead_is_the_first_not_fainted_nor_an_egg`

Why: the reference's lead is the party's first, even fainted or an egg.

### ENC-026 Its ability and held item make Pokémon come more or less often; the ability wins when they pull apart

Snow Cloak and Sand Veil only in their weather.

- **Given** a lead with Stench and a Cleanse Tag, **when** the countdown
  is drawn, **then** it is three times longer; with No Guard and a Cleanse
  Tag, half.

Tests: `tests/wild/lead_test.gd::test_its_ability_and_item_change_the_steps_the_ability_winning_when_opposite`

### ENC-027 Its ability favours a type's Pokémon, or the other gender's

A `favour` of 0 in the config keeps them away.

- **Given** a lead with Magnet Pull, **when** Rattata and Magnemite are
  drawn, **then** Magnemite comes 3 times in 5, not 1 in 2.

Tests: `tests/wild/lead_test.gd::test_its_ability_favours_a_type_or_the_other_gender`,
`tests/wild/lead_test.gd::test_a_favour_of_zero_keeps_the_favoured_away`

### ENC-028 Hustle and its kind bring the highest level half the time; Synchronize its nature

- **Given** a lead with Hustle, **when** 1000 are drawn, **then** about
  half are at their highest level.

Tests: `tests/wild/lead_test.gd::test_hustle_its_highest_level_synchronize_its_nature_keen_eye_scares_the_weak`

### ENC-029 Keen Eye and Intimidate scare off half of those 5 levels or more below the lead

One weak among several scares them all off.

- **Given** a level 20 lead with Keen Eye, **when** levels 10 to 20 are
  drawn, **then** half of those of 15 and less are scared off; a level 10
  lead scares none.

Tests: `tests/wild/lead_test.gd::test_hustle_its_highest_level_synchronize_its_nature_keen_eye_scares_the_weak`,
`tests/wild/lead_test.gd::test_a_double_s_second_has_the_lead_s_effects_each_drawn_on_its_own`

Why: the reference halves their weight, then cancels half of them, with
two thresholds a level apart; the engine keeps the main games' one rule.
Agreed by Ludovic, 2026-12-03.

### ENC-030 Each of several gets the lead's effects on its own

- **Given** a double and a lead with Synchronize, **when** 1000 are
  drawn, **then** each of the two has the lead's nature half the time.

Tests: `tests/wild/lead_test.gd::test_a_double_s_second_has_the_lead_s_effects_each_drawn_on_its_own`

### ENC-031 Compound Eyes and Super Luck raise a wild Pokémon's held items' chances, in one draw

Four times up to 10 %, × 1.2 above.

- **Given** a lead with Compound Eyes, **when** a Rattata whose items are
  10 % and 11 % is drawn, **then** it holds the first 40 % of the time.
- **Given** two items of 50 %, **when** Magnemite is drawn, **then** the
  first 60 %, the second 40 %.

Tests: `tests/wild/lead_test.gd::test_compound_eyes_and_super_luck_raise_the_held_items_chances_in_one_draw`

Why: the reference draws twice, the usual chances then the raised ones (a
5 % item comes 24 % of the time, not 20 %), and reads every item of its
second draw against one number: of two 50 % items, the second never comes.

### ENC-032 What the draw gave reaches the wild battle's Pokémon

Its held item (none if the lead's draw gave none), its nature, its shiny
rate.

- **Given** a Magnemite drawn holding nothing under Compound Eyes, **when**
  its battle starts, **then** it holds nothing, though it always does
  otherwise.

Tests: `tests/wild/lead_test.gd::test_what_was_drawn_reaches_the_wild_battle_s_pokemon`

## The Repel

### ENC-066 An entry's `setup` is the Pokémon's, the lead's effects still winning

Its maker's options (`MAKER_OPTIONS`: nickname, ball, gender, nature,
held item, ability, friendship, moves, original trainer, IVs, EVs) go
to the Pokémon its battle makes, over what was drawn; the lead's
Synchronize and Compound Eyes still change its nature and item after, as
the reference alters a wild one made.

- **Given** an entry whose setup gives a female Rattata named "Rat",
  bold, holding a Berry, of friendship 70, **when** it is drawn and its
  battle starts, **then** the Pokémon is all of that.
- **Given** the same under a lead with Synchronize, **when** it is drawn
  many times, **then** about half take the lead's nature.

Tests: `tests/wild/lead_test.gd::test_an_entry_s_setup_reaches_the_wild_battle_s_pokemon`,
`tests/wild/lead_test.gd::test_the_lead_s_effects_win_over_an_entry_s_setup`

### ENC-033 A Repel used from the bag sets its steps and says so; one still on refuses another

Used: "{player} used the {item}." (`wg.bag.used`). Still on: "Since a
repellent's effects still linger, you can't use this now.", nothing used.

- **Given** two Repels, **when** one is used, **then** 3 steps, "Red used
  the Repel." and one left; used again, the words, and still one.

Tests: `tests/wild/repel_test.gd::test_used_from_the_bag_said_and_not_again_while_it_lasts`

### ENC-034 While it lasts, no Pokémon below the lead's level comes out by a step

None left: no one. A tool still brings them.

- **Given** a level 10 lead and Rattata of levels 5 and 15, **when** the
  player walks under a Repel, **then** only level 15; an Old Rod still
  brings a level 2.

Tests: `tests/wild/repel_test.gd::test_while_it_lasts_none_below_the_lead_comes_out`

Why: the reference first tests a group by its highest level, then draws:
a common event may start and no battle come.

Why: a tool brings them all, the Repel acting on steps only. The
reference turns them away at Rock Smash and Headbutt too; Bulbapedia lets
Headbutt's come. Chosen by Ludovic, 2026-12-21.

### ENC-035 Under a Repel, a double with too few able to come brings no one

- **Given** a double under a Repel with one Pokémon strong enough, **when**
  it is drawn, **then** no one.

Tests: `tests/wild/repel_test.gd::test_a_double_under_it_brings_two_or_no_one_when_too_few_can`

Why: the reference's draw may never end then.

### ENC-036 It wears off said; with another in the bag, Yes uses it, No ends it

- **Given** a Repel's last step and another in the bag, **when** the
  player walks, **then** "The repellent's effect wore off! Use another?";
  No: none used.
- **Given** No, **when** the step drew a Pokémon, **then** it comes out
  after the words; the next step's too, and a fish.

Tests: `tests/wild/repel_test.gd::test_it_wears_off_said_and_another_used_on_yes`,
`tests/wild/repel_test.gd::test_no_to_another_loses_no_encounter_after_even_fishing`

Why: the reference's No loses the next encounter, a fish too, as if to
spare the player one. The engine's No only ends the Repel: the player
said no to a Repel, not to the encounter.

### ENC-037 Its steps left are kept by the save

- **Given** 42 steps left, **when** the game is saved and loaded, **then**
  42.

Tests: `tests/wild/repel_test.gd::test_kept_by_the_save`

## Tools

### ENC-038 A tool draws from the cell the player faces, kept for the wild battle

A rod, Rock Smash, Headbutt; a cell no table of that tool fits draws no
one.

- **Given** the player facing a pond with an Old Rod table, **when** it
  draws, **then** a Magikarp, kept pending; facing land, nothing.

Tests: `tests/wild/tools_test.gd::test_a_tool_draws_from_the_cell_faced_kept_for_the_wild_battle`,
`tests/wild/tools_test.gd::test_a_tile_naming_no_terrain_is_regular_ground_for_rock_smash`

### ENC-039 An event's Wild Battle fights the one kept, with its rules, and nothing when none waits

- **Given** a Magikarp kept, **when** an event runs two Wild Battles,
  **then** one battle, with the event's `can_flee` and `can_lose`.

Tests: `tests/wild/tools_test.gd::test_an_event_s_wild_battle_meets_the_one_kept_and_nothing_else`

### ENC-040 A fish bites by the rod, the lead, and the cells around that are not water

Always with three or more of them.

- **Given** an Old Rod with one cell around not water, **when** it is cast
  2000 times, **then** about a third bite; with Sticky Hold, about a half.

Tests: `tests/wild/tools_test.gd::test_a_bite_by_the_rod_the_lead_and_the_cells_around`

## Roaming Pokémon

### ENC-067 Each Pokémon met with a rod gives those met after it two more tries at a shiny code

The reference's fishing chain (`fishing_chain`): met with an Old, Good or
Super Rod, each Pokémon of a horde counting, the next ones are made with
two more tries at a shiny code for each before them (`shiny_tries`), 20
at most, on top of the Shiny Charm's.

- **Given** three Magikarp met in a row with a rod, **when** each is
  made, **then** with 0, 2 and 4 more tries; after a horde of three, 2
  each, and the chain counts four.
- **Given** a chain of 25, **when** one more is met, **then** 40 more
  tries.

Tests: `tests/wild/fishing_chain_test.gd::test_each_one_met_with_a_rod_gives_those_after_it_two_more_tries`,
`tests/wild/fishing_chain_test.gd::test_a_horde_counts_each_one_and_each_is_made_with_the_tries`,
`tests/wild/fishing_chain_test.gd::test_the_chain_gives_twenty_at_most`,
`tests/wild/fishing_chain_test.gd::test_the_battle_makes_each_with_the_chain_s_tries`

### ENC-068 A shiny one met, a bite missed, one met otherwise and another map end the chain

It is not saved, as the reference's. One met otherwise is any not met
with a rod: on a step, by another tool, by a script's own battle.

- **Given** a chain, **when** a shiny one is made for its battle, a rod
  misses, a Pokémon comes out of the grass, or the map changes, **then**
  the chain is 0.

Tests: `tests/wild/fishing_chain_test.gd::test_a_shiny_one_met_a_bite_missed_one_met_otherwise_and_a_new_map_end_it`

### ENC-052 A roaming Pokémon is placed at once on one of its maps, the map on screen as any other

- **Given** a Pokémon made to roam over routes 5 and 20, the player on
  route 5, **when** it is added, **then** it is on route 5 or route 20,
  not spotted.

Tests: `tests/wild/roaming_test.gd::test_it_is_placed_at_once_on_one_of_its_maps_the_one_on_screen_as_any`

### ENC-053 On its map, terrain and area, it comes out first on a step that brings one out, itself, running away

On the step a countdown brings a wild Pokémon out, a roaming Pokémon
alive on that map, terrain and area comes out instead, one chance in its
`chance`; the battle is against the Pokémon itself, which runs away as
soon as it may. A Repel does not keep it away. Elsewhere, or fainted, the
tables' Pokémon come out.

- **Given** Latias roaming route 5's grass, **when** the player steps into
  it there, **then** Latias comes out, seen in the Pokédex, `foe_flees`.
- **Given** a Repel on and Latias below the lead's level, **when** the
  step brings one out, **then** Latias.
- **Given** a chance of 4, **when** 400 steps bring one out, **then** about
  100 times Latias.

Tests: `tests/wild/roaming_test.gd::test_it_comes_out_instead_of_a_wild_one_itself_running_away`,
`tests/wild/roaming_test.gd::test_a_repel_does_not_keep_it_away`,
`tests/wild/roaming_test.gd::test_not_on_another_map_terrain_or_area_nor_fainted`,
`tests/wild/roaming_test.gd::test_its_area_counts_where_it_comes_out`,
`tests/wild/roaming_test.gd::test_its_terrain_and_area_are_the_ones_given`,
`tests/wild/roaming_test.gd::test_one_chance_in_its_chance`

Why: as the reference's, whose roaming Pokémon is looked for before the
Repel and the lead's abilities.

### ENC-054 It keeps what its battles did to it

- **Given** Latias that ran away at 12 HP, **when** it is met again,
  **then** it has 12 HP.

Tests: `tests/wild/roaming_test.gd::test_after_a_battle_it_keeps_what_was_done_to_it_and_goes_elsewhere`,
`tests/battle/roaming_battle_test.gd::test_it_runs_away_keeping_the_hp_the_battle_left_it`

### ENC-055 Arriving on its map once spotted sends it to another of its maps

A battle against it spots it (so does `spot()`, a world map seen, and
`spot(roamer)` for one); each
arrival on a map, and each battle against a roaming Pokémon, sends a
spotted one on the player's map to another of its maps, drawn, unspotted.
A roaming Pokémon not spotted, or on another map, stays. The hook
`roamer_move` replaces that rule.

- **Given** Latias spotted on route 20, **when** the player arrives on
  route 7, **then** it stays; on route 20, it goes to route 5 or 7.
- **Given** Latias that ran away on route 5, **when** the battle is over,
  **then** it is on route 20.

Tests: `tests/wild/roaming_test.gd::test_arriving_on_its_map_once_spotted_sends_it_to_another`,
`tests/wild/roaming_test.gd::test_spot_marks_every_roamer`,
`tests/wild/roaming_test.gd::test_spot_given_a_roamer_marks_only_it`,
`tests/wild/roaming_test.gd::test_after_a_battle_it_keeps_what_was_done_to_it_and_goes_elsewhere`,
`tests/wild/roaming_test.gd::test_a_battle_cancelled_by_the_hook_changes_nothing`,
`tests/wild/roaming_test.gd::test_the_hook_roamer_move_chooses_where_it_goes`

### ENC-056 One roaming a single map stays on it

- **Given** Latias roaming route 5 alone, spotted, **when** the player
  arrives on route 5, **then** it stays there.

Tests: `tests/wild/roaming_test.gd::test_a_roamer_of_a_single_map_stays_on_it`

Why: Better than the reference: its roaming Pokémon of a single map goes
to "another" of none, lost on no map, never met again.

### ENC-057 Caught or fainted, it roams no more

- **Given** Latias roaming, **when** it is caught, or fainted, **then** it
  is no longer roaming.

Tests: `tests/wild/roaming_test.gd::test_caught_or_fainted_it_roams_no_more`,
`tests/battle/roaming_battle_test.gd::test_fainted_it_roams_no_more`

### ENC-058 A Pokémon made to roam again roams once

- **Given** Latias roaming, **when** a copy of it (the same code) is made
  to roam, **then** only the copy roams.

Tests: `tests/wild/roaming_test.gd::test_a_pokemon_added_again_roams_once`,
`tests/wild/roaming_test.gd::test_no_map_or_no_pokemon_roams_not`

Why: Better than the reference: it adds the same Pokémon a second time,
which then roams twice, on two maps at once.

### ENC-059 The save keeps the roaming Pokémon; a loaded game's map moves none

- **Given** Latias spotted on route 5 at 20 HP, **when** the game is saved
  and loaded on route 5, **then** it is there at 20 HP; the next arrival
  there sends it to route 20. A fainted one is gone once loaded.

Tests: `tests/wild/roaming_test.gd::test_saved_and_loaded_the_first_arrival_moving_none`,
`tests/wild/roaming_test.gd::test_a_saved_roamer_without_its_pokemon_is_left_out`

Why: as the reference's, whose loaded game does not warp.

## The Poké Radar

### ENC-078 Used in the grass, the Poké Radar makes a patch rustle in each ring around the player

`Wildgrass.encounters.radar.use()`: in each square ring one to four cells
from the player, one cell is drawn, each as likely; it rustles if it is fit,
else its ring has no patch. The answer is `used`.

- **Given** a wide meadow, **when** the Radar is used, **then** one patch
  rustles in each of the four rings.
- **Given** many uses, **when** the cells are gathered, **then** every cell of
  the four rings rustled, the player's own never.

Tests: `tests/wild/poke_radar_test.gd::test_used_in_the_grass_one_patch_rustles_in_each_ring_and_the_battery_empties`,
`tests/wild/poke_radar_test.gd::test_every_cell_of_the_four_rings_may_rustle_the_player_s_never`,
`tests/wild/poke_radar_test.gd::test_a_ring_whose_cell_is_not_fit_has_no_patch`

### ENC-079 Only grass where wild Pokémon live rustles, free, on the player's level, in the current map

A cell is fit if its terrain is one of the config's `radar_terrains`
(`grass` and `tall_grass`), a table of steps or of the Radar lives there,
and it holds nothing solid, no one, no event, no door and no trigger.

- **Given** a wall, someone, a door and a trigger in the grass, **when** the
  Radar is used many times, **then** none of their cells rustles.
- **Given** the player beside a neighbouring map's grass, **when** the Radar
  is used, **then** nothing rustles there.
- **Given** a patch rustling, **when** someone comes onto its cell, **then** it
  goes on rustling; the player cannot walk in until they are gone.

Tests: `tests/wild/poke_radar_test.gd::test_nothing_solid_no_one_no_door_and_no_trigger_where_it_rustles`,
`tests/wild/poke_radar_test.gd::test_only_the_terrains_of_the_config_rustle`,
`tests/wild/poke_radar_test.gd::test_past_the_map_s_side_nothing_rustles_on_a_neighbour`,
`tests/wild/poke_radar_chain_test.gd::test_someone_come_onto_a_patch_since_leaves_it_rustling`

### ENC-080 It answers why nothing rustles, and says the same without being used

`check()` gives the answer of `use()` and changes nothing, but for whether
a fit cell is drawn. `not_now`: walked by a script, on a bike, surfing, the
map changing. `charging`: the battery is not full. `nothing`: the player is
not in grass where wild Pokémon live, or they are forbidden (`disabled`,
`forced` 0), or no cell drawn is fit.

- **Given** the player off the grass, or in it with no table, or wild Pokémon
  forbidden, **when** the Radar is used, **then** it answers `nothing`, the
  battery still full.
- **Given** a chain and no fit cell around, **when** it is used in the grass,
  **then** it answers `nothing`, the battery still full, the chain ended.
- **Given** patches rustling and the battery not full, **when** it is used,
  **then** it answers `charging` and the patches stay.

Tests: `tests/wild/poke_radar_test.gd::test_off_the_grass_with_no_table_or_forbidden_nothing_rustles_the_battery_kept`,
`tests/wild/poke_radar_test.gd::test_in_the_grass_with_no_patch_the_battery_is_kept_and_the_chain_ends`,
`tests/wild/poke_radar_test.gd::test_on_a_bike_walked_by_a_script_or_the_map_changing_is_not_the_moment`,
`tests/wild/poke_radar_test.gd::test_the_battery_not_full_it_says_so_and_the_patches_stay`

### ENC-081 Its battery takes 50 of the player's steps to fill

The config's `radar_steps`; at 0 it is always full. A slide or a jump
charges nothing. Patches that rustle again after a battle take nothing.

- **Given** the Radar just used, **when** the player walks 50 steps, slides
  aside, **then** it may be used again, not before.

Tests: `tests/wild/poke_radar_test.gd::test_fifty_steps_of_the_player_fill_the_battery_a_slide_none`

### ENC-082 The Pokémon of a patch is drawn as the patch rustles, from the grass's tables and the Radar's own

The map's tables of steps and those of the tool `poke_radar` for the cell's
terrain and area, each entry by its weight, all as one: the entries of a
`poke_radar` table are never met by a step. One Pokémon a patch, whatever
the table's `count`; more with trainers beside the player.

- **Given** a grass table and a `poke_radar` one, **when** patches rustle,
  **then** both tables' Pokémon are in them, each at its weight.
- **Given** a table of a count above 1, **when** a patch is walked into,
  **then** one comes out; with a trainer beside the player, two.

Tests: `tests/wild/poke_radar_test.gd::test_the_radar_s_own_tables_join_the_grass_s_each_entry_at_its_weight`,
`tests/wild/poke_radar_test.gd::test_who_is_in_a_patch_is_drawn_as_it_rustles`,
`tests/wild/poke_radar_test.gd::test_one_comes_out_of_a_horde_s_table_two_with_a_trainer_beside`

### ENC-083 A Repel and a lead that scares keep none out of a patch; the lead's other effects hold

- **Given** a Repel and a lead of level 100 with Keen Eye, **when** the Radar
  is used, **then** every patch still holds its Pokémon.
- **Given** a lead with Synchronize, **when** patches rustle, **then** its
  nature is given as in the grass.

Tests: `tests/wild/poke_radar_test.gd::test_a_repel_keeps_none_away_and_keen_eye_scares_none_off`,
`tests/wild/poke_radar_test.gd::test_the_lead_s_synchronize_works_on_a_patch`

### ENC-084 Walked into, a patch brings its Pokémon out, before a roaming one and the countdowns; the others go still

The patch is first: no countdown is counted down on that step, and a
roaming Pokémon of the map waits for another. The Repel's step is counted.
Wild Pokémon forbidden, or a step not counted (a slide), leave the patch
as it is.

- **Given** four patches, **when** the player steps into one, **then** its
  Pokémon is fought, with the `tool` `poke_radar`, and no patch is left.
- **Given** a roaming Pokémon here and a countdown at 1, **when** the player
  steps into a patch, **then** the patch's Pokémon comes out, the countdown
  still at 1 until the encounter draws it again.

Tests: `tests/wild/poke_radar_chain_test.gd::test_a_patch_walked_into_brings_its_pokemon_out_and_the_others_go_still`,
`tests/wild/poke_radar_chain_test.gd::test_a_patch_comes_before_a_roaming_pokemon_and_the_countdowns`,
`tests/wild/poke_radar_chain_test.gd::test_a_step_forbidden_or_not_counted_leaves_the_patch`

### ENC-085 Won or caught, a patch's battle makes the chain grow, and the grass rustles again around the player

`chain` counts them, `species` and `form` say who. The battery is left as it
was. Another form of the species goes on with the chain, which is then of
that form. A shiny one does not end it.

- **Given** a chain, **when** one more of its species is beaten or caught,
  **then** the chain is one longer, new patches rustle and the battery is
  as it was.
- **Given** a chain, **when** a shiny one is beaten or caught, **then** the
  chain goes on.

Tests: `tests/wild/poke_radar_chain_test.gd::test_won_or_caught_the_chain_grows_and_the_grass_rustles_again_the_battery_as_it_was`,
`tests/wild/poke_radar_chain_test.gd::test_a_shiny_one_beaten_or_caught_keeps_the_chain`,
`tests/wild/poke_radar_chain_test.gd::test_another_species_ends_it_another_form_does_not`

Why: after a shiny one, sources differ on Platinum: the chain is kept, the
player's gain.

### ENC-086 Anything else ends the chain

Any other result of the battle (fled, lost, the Pokémon gone…), another
species in a patch, a wild battle out of the patches, even the same species
(a step in still grass, a rod, a script), no patch rustling after a battle or
a use, a bike, surfing, another map, the title. A trainer's battle, an
evolution or an egg hatching does not. The patches go with the chain.

- **Given** a chain, **when** the battle ends otherwise than won or caught,
  or another species is met in a patch, **then** the chain is 0 and nothing
  rustles.
- **Given** a chain, **when** the chained species comes out of still grass,
  **then** the chain is 0.
- **Given** a chain, **when** the player gets on a bike, surfs, changes map or
  goes back to the title, during the battle too, **then** the chain is 0
  and nothing rustles.

Tests: `tests/wild/poke_radar_chain_test.gd::test_any_other_result_ends_it`,
`tests/wild/poke_radar_chain_test.gd::test_another_species_ends_it_another_form_does_not`,
`tests/wild/poke_radar_chain_test.gd::test_won_with_no_patch_to_rustle_after_it_the_chain_ends`,
`tests/wild/poke_radar_chain_test.gd::test_a_battle_out_of_the_patches_ends_it_the_same_species_too`,
`tests/wild/poke_radar_chain_test.gd::test_a_bike_surfing_a_map_change_and_the_title_end_it`,
`tests/wild/poke_radar_chain_test.gd::test_a_map_changed_during_the_battle_leaves_no_patch_after_it`

### ENC-087 Every patch more than 10 columns or 7 rows away, the patches go still and the chain ends

The config's `radar_reach`. Read as the player comes to a cell, walking or
put there: a teleport within the map counts at once. One patch within reach
keeps them all.

- **Given** patches rustling, **when** the player is put or walks out of reach
  of every one, **then** none rustles and the chain is 0.
- **Given** one patch still within reach, or another walker far away, **when**
  they move, **then** every patch rustles on.

Tests: `tests/wild/poke_radar_chain_test.gd::test_every_patch_left_out_of_reach_ends_it_put_there_or_walking`,
`tests/wild/poke_radar_chain_test.gd::test_one_patch_in_reach_keeps_them_all_another_walker_far_away_too`

### ENC-088 In a chain, a patch keeps it by how far it is: 28, 48, 68 and 88 in 100

The config's `radar_rates`, from the nearest ring; `radar_catch_bonus`, 10,
is added for the patches that rustle after a catch, until the Radar is used
again. A patch that keeps the chain holds the species and form chained: among
their entries of the tables or, none left there, at the last one's level. Any
other patch holds whoever lives there, the species chained too.

- **Given** a chain, **when** patches rustle thousands of times, **then** each
  ring keeps it at its rate; after a catch, 10 in 100 more.
- **Given** the chained species gone from the tables, **when** a patch keeps
  the chain, **then** it holds that species, at its last level.

Tests: `tests/wild/poke_radar_chain_test.gd::test_a_patch_farther_away_keeps_the_chain_more_often_ten_in_a_hundred_more_after_a_catch`,
`tests/wild/poke_radar_chain_test.gd::test_a_catch_helps_the_patches_after_it_until_the_radar_is_used_again`,
`tests/wild/poke_radar_chain_test.gd::test_the_chain_goes_on_with_its_species_gone_from_the_tables`

### ENC-089 A patch that keeps a chain may shine, once in 200 at a chain of 40

The chance is `ceil(65535 / (8200 − 200 × chain)) / 65536`, the chain
counted up to 40 (`radar_shiny_from`, `radar_shiny_step`,
`radar_chain_max`); the lead, the Shiny Charm and `shiny_rate` change
nothing to it. With no chain, or for a patch that does not keep it, none
shines. An entry never shiny never shines.

- **Given** chains of 1, 20, 40 and 41, **when** their chance is asked,
  **then** it grows to the fortieth and is the same after.
- **Given** no chain, **when** patches rustle, **then** none is kept nor
  shines.

Tests: `tests/wild/poke_radar_chain_test.gd::test_the_chance_to_shine_grows_to_a_chain_of_forty`,
`tests/wild/poke_radar_chain_test.gd::test_only_a_patch_that_keeps_the_chain_shines_at_its_chance`,
`tests/wild/poke_radar_chain_test.gd::test_without_a_chain_no_patch_is_kept_nor_shines`,
`tests/wild/poke_radar_chain_test.gd::test_an_entry_never_shiny_does_not_shine_one_given_shiny_does`

Why: the sum of 65536ths is the main games' own.

### ENC-090 The Pokémon of a shining patch is shiny, whatever its other draws

A patch not shining may still hold a shiny one, by the usual chance, found
out in the battle.

- **Given** a patch shining, **when** it is walked into, **then** its Pokémon
  is shiny, its nature, gender and others drawn as usual.

Tests: `tests/wild/poke_radar_chain_test.gd::test_a_shining_patch_s_pokemon_is_shiny_its_other_draws_unchanged`

### ENC-091 The `wild_encounter` hook sees a patch's Pokémon; a shining one stays shiny unless the hook says

The species the hook gives decides the chain. A key `shiny` it sets, true or
false, wins; a Pokémon it makes anew, without the key, out of a patch that
shone, is shiny. Cancelled, the chain is kept and the patches are gone.

- **Given** a shining patch, **when** a hook changes its species, **then** the
  one met is shiny, and the chain goes on only if it is of its species.
- **Given** a hook that sets `shiny` to false, **when** the patch is walked
  into, **then** the one met is not.
- **Given** a hook that cancels it, **when** a patch is walked into, **then**
  no battle is fought, the chain is as it was and nothing rustles.

Tests: `tests/wild/poke_radar_chain_test.gd::test_a_hook_that_changes_the_species_decides_the_chain_the_patch_still_shiny`,
`tests/wild/poke_radar_chain_test.gd::test_a_hook_may_say_a_shining_one_is_not_shiny`,
`tests/wild/poke_radar_chain_test.gd::test_a_hook_that_cancels_it_leaves_the_chain_and_no_patch`

### ENC-092 A generation gives its chances to the Radar

The fourth and fifth: the numbers above. The sixth and seventh: 23, 43, 63
and 83 in 100, a patch shining once in 100 at a chain of 40. From the eighth:
53, 63, 73 and 83, shining as the sixth's.

- **Given** each generation, **when** the config is read, **then** the rates
  and the chance at a chain of 40 are its own.

Tests: `tests/wild/poke_radar_chain_test.gd::test_the_generations_give_their_chances`,
`tests/core/generations_test.gd::test_each_generation_gives_its_values`

Why: the eighth's chance to shine is only known at a chain of 40, 1 in
100 (1 in 99 as some count it); before, its real curve is not published and
the sixth's stands for it, an approximation. What else the sixth and the
eighth added to the Radar is not done.

### ENC-093 Wrong numbers in the config are told and put back

- **Given** `radar_steps` below 0, or numbers that make no chance at the
  longest chain, **when** the config is read, **then** it is logged and the
  defaults are used.

Tests: `tests/wild/poke_radar_chain_test.gd::test_numbers_that_make_no_chance_are_told_and_put_back`

### ENC-094 A game that never uses the Radar draws as before

Its draws come from a chance of its own.

- **Given** the same seed, **when** the Radar is used or not, **then** the
  steps bring the same Pokémon.

Tests: `tests/wild/poke_radar_test.gd::test_a_game_without_it_draws_as_before`

### ENC-095 The Poké Radar used from the bag shuts it and the grass rustles, or says why not

An item of kind `poke_radar`, or of that id. Its battery not full, it says
its charge (`wg.radar.charging`); off the grass, or no patch able to rustle,
that nothing is here (`wg.field_moves.nothing_here`); on a bike, surfing or walked by a
script, that it is not the time (`wg.bag.not_now`).

- **Given** the player in the grass, **when** the item is used, **then** the
  bag and the menu shut, then patches rustle, seen and heard from then on.
- **Given** the player in the grass and no cell drawn fit, **when** it is
  used, **then** it says nothing is here and the bag stays open.
- **Given** 12 steps walked since the last use, **when** it is used, **then**
  the message says 12 and the bag stays open.

Tests: `tests/wild/poke_radar_view_test.gd::test_the_item_shuts_the_bag_then_the_grass_rustles`,
`tests/wild/poke_radar_view_test.gd::test_the_item_says_its_charge_while_the_battery_fills`,
`tests/wild/poke_radar_view_test.gd::test_the_item_says_nothing_is_here_off_the_grass`,
`tests/wild/poke_radar_view_test.gd::test_the_bag_stays_open_if_no_patch_can_rustle`,
`tests/wild/poke_radar_view_test.gd::test_the_item_refused_the_grass_moving_later_does_not_wait`,
`tests/wild/poke_radar_view_test.gd::test_patches_gone_before_the_bag_shuts_hold_back_none_after`,
`tests/wild/poke_radar_view_test.gd::test_the_item_is_refused_on_a_bike`

### ENC-096 A patch moves by jolts until it calms, its own tile and blades of grass, just above its layer

The tile is the map's, whatever the tileset: the layer that names the terrain
or, that one hidden, the highest one seen under the player. Drawn there, a
patch never passes over a character nor under one it was not under.

- **Given** patches rustling, **when** time goes by, **then** each jolts from
  side to side, rests, and jolts again, right above its tile's layer.
- **Given** the terrain named by a hidden layer, **when** patches rustle,
  **then** the tile seen moves, not the hidden one nor one over the player.
- **Given** patches rustling, **when** they calm or the map is left, **then**
  nothing of them is left on the map, and nothing is counted each frame.

Tests: `tests/wild/poke_radar_view_test.gd::test_each_patch_jolts_with_the_grass_s_own_tile_on_its_own_layer`,
`tests/wild/poke_radar_view_test.gd::test_a_hidden_layer_naming_the_grass_lends_its_place_to_the_tile_seen`,
`tests/wild/poke_radar_view_test.gd::test_the_patches_calm_nothing_is_left_on_the_map_nor_counted`,
`tests/wild/poke_radar_view_test.gd::test_a_map_left_takes_its_patches_away`

Why: in the main games a patch moves once and its place is to be
remembered; moving on, it can be read.

### ENC-097 A patch that shines sparkles over its grass

- **Given** a patch shining, **when** it rustles, **then** sparkles show over
  its blades, on it alone.

Tests: `tests/wild/poke_radar_view_test.gd::test_a_patch_that_shines_sparkles_over_its_grass`

### ENC-098 The grass sounds once as it starts to move, and once more if a patch shines

The `audio` config's `radar_grass` and `radar_shiny`; not at each jolt.

- **Given** patches rustling for seconds, **when** the sounds are listened to,
  **then** `radar_grass` played once; with a patch shining, `radar_shiny`
  too; none as they calm.

Tests: `tests/wild/poke_radar_view_test.gd::test_the_sounds_play_once_as_the_grass_starts_to_move`

Why: the main games also play a music of the Radar's own: not done.

### ENC-099 A game's own particles take the place of the engine's

`radar_grass` and `radar_shiny`, in `res://particles/`.

- **Given** a game's `radar_grass`, **when** patches rustle, **then** it alone
  shows on each, stays until the patch calms, then leaves its own way.

Tests: `tests/wild/poke_radar_view_test.gd::test_a_game_s_own_particles_take_the_engine_s_place`

### ENC-101 A particle may stand on a cell of the map, no character's

`Wildgrass.particles.show_at(cell, …)`: it enters, then stays until
`let_go()`, or its map leaves; it leaves by its `leave`, ended at once with
none. `has_own(id, cell)` says whether the game has one, reporting nothing.

- **Given** a particle shown on a cell, **when** 200 ticks go by, **then** it
  is still there; let go, it plays its `leave` of 5 ticks, then ends.

Tests: `tests/wild/poke_radar_view_test.gd::test_a_game_s_own_particles_take_the_engine_s_place`,
`tests/wild/poke_radar_view_test.gd::test_the_patches_calm_nothing_is_left_on_the_map_nor_counted`

### ENC-100 The chain shows on the map only for a game that turns it on

The `encounters` config's `show_radar_chain`, off; the screen `radar_counter`.

- **Given** the config left as it is, **when** the chain grows, **then**
  nothing shows; turned on, its count shows at the top left, under every
  screen, and goes with the chain.
- **Given** a scene that is no `WgRadarCounter`, **when** the chain grows,
  **then** it is logged and nothing shows.

Tests: `tests/wild/poke_radar_view_test.gd::test_the_counter_shows_the_chain_only_for_a_game_that_wants_it`,
`tests/wild/poke_radar_view_test.gd::test_a_scene_that_is_no_counter_is_said_and_none_shows`

## A Studio project

### ENC-041 Studio's groups become tables found by id, every field read

Their terrain, area, tool, steps, count by battle kind, conditions, and
each Pokémon's levels, chance and shininess; the import writes them.

- **Given** a double group of tall grass, terrain tag 1, 20 steps,
  **when** it is read, **then** a table `tall_grass`, area 1, 20 steps,
  count 2.

Tests: `tests/studio/encounters_test.gd::test_studio_s_groups_become_tables_found_by_id`,
`tests/studio/data_import_test.gd::test_wild_groups_become_the_game_s_encounter_tables`

### ENC-042 A Studio Pokémon never shiny stays never shiny

- **Given** a group's Ditto of shiny rate 0, **when** it is drawn with a
  config of 1, **then** its rate is -1.

Tests: `tests/studio/encounters_test.gd::test_a_map_names_a_studio_group_and_never_shiny_holds`

### ENC-069 A Studio group's extra settings are its Pokémon's

Its `expandPokemonSetup`, read as a trainer's Pokémon's (TRN-071), is the
entry's `setup`: nickname, ball, gender, nature, held item, ability,
friendship, moves, original trainer, IVs, EVs. Contest conditions and
rareness are left out.

- **Given** a group's Carnivine named "Carny", friendship 70, its first
  move Bite and the others unset, **when** the group is read, **then**
  its entry's setup gives those.

Tests: `tests/studio/encounters_test.gd::test_studio_s_groups_become_tables_found_by_id`,
`tests/studio/encounters_test.gd::test_a_group_s_extra_settings_reach_the_pokemon_met`

### ENC-070 A Studio group's shiny rate is one more draw after the code's

A rate above 0 is its `shiny_chance`: the code drawn as any Pokémon's
(the Shiny Charm's tries, the fishing chain's), then one draw at the
rate. A rate of 0 stays never (ENC-042).

- **Given** a Pokémon of rate 0.01 and the Shiny Charm, **when** it is
  made 5000 times, **then** about 1.07 % are shiny, not 3 %.

Tests: `tests/studio/encounters_test.gd::test_studio_s_groups_become_tables_found_by_id`,
`tests/party/shiny_chance_test.gd::test_a_shiny_chance_is_one_more_draw_after_the_code_s`

Why: the rate was the code's, drawn with the Shiny Charm's three tries
(about 3 % for 0.01), where the reference draws the code, then the rate
once. Changed 2026-12-21.

### ENC-043 A group's system tag is its terrain; Headbutt is a terrain and its tool

- **Given** a `HeadButt` group and a `Cave` group of Rock Smash, **when**
  they are read, **then** `headbutt` with the tool `headbutt`, and `cave`
  with `rock_smash`.

Tests: `tests/studio/encounters_test.gd::test_a_group_s_system_tag_is_its_terrain_as_the_reference_names_it`

### ENC-044 A group's conditions are read left to right, the first whatever its relation

AND and OR without precedence, as the reference reads them.

- **Given** switches 1 AND 2 OR 3 AND 4, **when** each of the sixteen ways
  is set, **then** the table holds as the reference's.
- **Given** a group whose only condition is OR switch 5, **when** switch 5
  is off, **then** it does not hold.

Tests: `tests/studio/encounters_test.gd::test_conditions_joined_by_or_hold_as_the_reference_reads_them_left_to_right`

Why: the reference never reads a first condition marked OR: such a group
always holds.

### ENC-045 A map joined by OR is read at each step

- **Given** "map 1 OR switch 7", **when** the player is on map 2 with
  switch 7 off, **then** nothing; switch 7 on, or on map 1, its Pokémon.

Tests: `tests/studio/encounters_test.gd::test_a_map_joined_by_or_is_read_at_each_step_on_the_map_s_id`

### ENC-046 An unknown kind of condition is logged once and ignored; a broken group too

- **Given** a group with a `dayTime` condition, **when** it is read,
  **then** it is logged once and the table has no condition.

Tests: `tests/studio/encounters_test.gd::test_an_unknown_condition_is_logged_once_and_ignored_and_a_broken_file_too`

### ENC-047 A map's tables are its zone's groups, but those that can never hold there

Its steps are the map's average; a map in no zone has none.

- **Given** a zone of maps 1 and 2 and a group of map 2 only, **when** map
  1 is imported, **then** its tables leave that group out; map 7, in no
  zone, gets none.

Tests: `tests/studio/maps_data_test.gd::test_a_map_s_wild_groups_are_its_zone_s_but_those_of_another_map`

Why: on a map in no zone, the reference keeps the zone before's groups.

### ENC-048 A cell's topmost system tag names its terrain; its terrain tag is its area

Tags no group names (a bridge, a jump, the empty tag) are regular
ground.

- **Given** a bridge, a jump and the empty tag, **when** the map is
  imported, **then** each cell is `regular_ground`; ice is `ice`, and a
  terrain tag of 3 an area of 3.

Tests: `tests/studio/maps_test.gd::test_every_system_tag_names_the_terrain_the_reference_s_groups_read`,
`tests/studio/maps_test.gd::test_system_tags_are_data_a_bridge_s_over_the_ground_s_and_terrain_tags_too`

### ENC-049 Studio's Repel is a Repel of its count's steps

- **Given** Studio's `RepelItem` of count 100, **when** it is read,
  **then** an item of kind `repel`, 100 steps.

Tests: `tests/studio/items_test.gd::test_a_studio_item_is_read_as_it_is_the_first_time_it_is_asked_for`

### ENC-050 Studio's scripts fish and smash as the reference's; a rod only in the water faced

The faced cell's system tag reads as the reference's number.

- **Given** the player facing land with a `regular_ground` Old Rod table,
  **when** a script asks `any_fish?`, **then** no; facing the pond, yes.

Tests: `tests/studio/wild_battle_test.gd::test_the_reference_s_script_words_fish_and_smash`,
`tests/studio/wild_battle_test.gd::test_rock_smash_on_regular_ground_and_rods_only_in_water_faced`,
`tests/studio/wild_battle_test.gd::test_the_system_tag_faced_by_the_reference_s_number`

### ENC-071 Studio's other `$wild_battle` words are the reference's

`start_battle(id, level = 70, *others)` plays a wild battle once the
script ends, never lost (as `call_battle_wild`); `init_battle` keeps the
same Pokémon for the next event's wild battle; `available?` is true when
the party has one able to fight, and a tool brought one out or the
player's cell has a step table where a roaming Pokémon is, or whose
Pokémon a Repel does not all keep away; `is_roaming?` is `roaming?`; `encounter_amount(group)` its count,
raised by the trainers beside the player; `compute_fishing_chain` the
chain, 20 at most; `reset_encounters_history` ends it; `load_groups`
draws the countdowns again.

- **Given** a script's `init_battle(:magikarp, 12)`, **when** the event's
  wild battle runs, **then** a Magikarp of level 12.
- **Given** the player on grass under a Repel, all the grass's Pokémon
  below the lead's level, **when** a script asks `available?`, **then**
  no; with no Repel, yes.

Tests: `tests/studio/wild_battle_test.gd::test_start_battle_and_init_battle_as_the_reference_s`,
`tests/studio/wild_battle_test.gd::test_available_the_amount_and_the_fishing_chain_as_the_reference_s`

### ENC-051 Studio's wild and Repel words are the project's lines

"A wild {name} appeared!" is its line 1 of file 100018; the Repel's
"still lingers" its line 47 of 100022; "wore off" and "Use another?"
lines 0 and 1 of 100039.

- **Given** a Studio project's dialog files, **when** the words are
  read, **then** each is the project's line, the name filled in.

Tests: `tests/studio/wild_words_test.gd::test_the_wild_one_s_and_the_repel_s_words_are_studio_s_lines`

### ENC-060 Studio's scripts make a Pokémon roam by the reference's routes

`$wild_battle.add_roaming_pokemon(chance, proc_id, pokemon)` takes a
Pokémon or Studio's hash; its route, by `proc_id`, is one of the
reference's two (0: map 1, zone type 1, terrain tag 1; 1: maps 5 and 20,
zone type 1, terrain tag 0), its map numbers the map config's, its zone
type a terrain (1 grass, 2 tall grass, 3 cave…), its terrain tag the area.
A map unnumbered is logged and left out; an unknown route adds none,
logged. `remove_roaming_pokemon`, `roaming?`, `roaming_pokemons`,
`each_roaming_pokemon` and `on_map_viewed` do as the reference's.

- **Given** route 1 and only map 20 numbered (`harbour`), **when** a
  script makes Latias roam, **then** it roams `harbour`'s grass, area 0,
  and map 5 is logged.

Tests: `tests/studio/roaming_words_test.gd::test_the_reference_s_routes_by_proc_id_its_map_numbers_and_zone_types`,
`tests/studio/roaming_words_test.gd::test_a_route_s_map_unnumbered_is_logged_an_unknown_route_adds_none`,
`tests/studio/roaming_words_test.gd::test_removed_listed_each_and_spotted_by_the_world_map`

Why: Better than the reference: its unknown route keeps the Pokémon on no
map, listed but never met.

### ENC-061 Studio's `$user_data` reads a roaming Pokémon as it is, and fainted after its last battle

A Pokémon kept that roams reads as the roaming one; after each battle
against a roaming Pokémon, every Pokémon kept of its code is kept as the
battle left it, so one fainted, roaming no more, reads fainted. This
holds wherever Studio's scripts run: the game's script context is Studio's
or made from it, a Studio project or not.

- **Given** Latias kept and roaming, **when** a battle leaves it at 7 HP,
  **then** it reads 7 HP; fainted, it reads fainted; healed and made to
  roam again, it reads healed.

Tests: `tests/studio/roaming_words_test.gd::test_user_data_reads_the_roaming_pokemon_itself_and_after_its_battle_the_fainted_one`,
`tests/studio/roaming_words_test.gd::test_a_kept_pokemon_of_another_code_or_outside_user_data_is_left_as_it_was`,
`tests/studio/module_test.gd::test_where_studio_s_scripts_run_user_data_keeps_each_battle_against_a_roamer`,
`tests/studio/module_test.gd::test_elsewhere_nothing_listens_to_the_roamers`

Why: the reference's `$user_data` holds the roaming Pokémon itself; the
engine keeps a Pokémon as its data in the story, so it reads the roaming
one, and the battle's end writes it.

## The honey trees

### ENC-062 A tree slathered draws its Pokémon, there to fight from 6 hours to 24 hours after

Feature 42, as the reference's: `Wildgrass.honey_trees.slather(id)` draws
tree `id`'s column, the Pokémon's index and its shakes, the time of the
player's clock kept. `has_pokemon()` holds while the column is not 0 and
fewer than `honey_tree_leave` seconds have passed (86,340); `can_battle()`
once more than `honey_tree_wait` have too (21,540). The trees are
`honey_tree_count` (21), numbered from 0; another number is logged and
kept all the same.

- **Given** tree 4 slathered at 1000 with a Pokémon drawn, **when** the
  clock runs, **then** it is
  there; at 1000 + 21,540 it cannot be fought, a second later it can; at
  1000 + 86,339 it is still there, at 1000 + 86,340 gone.
- **Given** tree 21, **when** it is read, **then** "no honey tree 21 (trees 0 to 20)" is
  logged.

Tests: `tests/wild/honey_trees_test.gd::test_a_pokemon_slathered_for_waits_six_hours_to_fight_and_leaves_at_twenty_four`,
`tests/wild/honey_trees_test.gd::test_the_save_keeps_the_trees_and_the_last_one_a_tree_not_of_numbers_left`

Why: the reference's clock is the player's (`Graphics.current_time`), as
Platinum's: the owner chose the real clock for the Sample.

### ENC-063 The draws are the reference's: the column, the index, the shakes, the last tree, the Munchlax trees

The column: 0 (none), 1 or 2 in 10, 70 and 20 out of 100; on a Munchlax
tree 0 to 3 in 9, 20, 70 and 1. The Pokémon's index in its column: 40,
20, 20, 10, 5 and 5. The shakes, by column: 20, 59, 20, 1 (column 1); 1,
20, 75, 4; 1, 1, 5, 93. The last tree (`last_tree`) draws the last index
(`last_mon_index`) again 90 times in 100; the engine sets neither. A byte
of the player's id divisible by the trees' count makes every tree a
Munchlax tree. The Pokémon is the `encounters` config's
`honey_tree_pokemon[column][index]` (Platinum's), its level in
`honey_tree_levels` (5 to 15); `take()` gives it and empties the tree.

- **Given** a plain id, **when** a tree is slathered 20,000 times, **then** the columns, the indexes and column
  1's shakes come out in those hundredths; with a Munchlax id, the
  Munchlax columns.
- **Given** ids each with one byte divisible by 21, **when** a tree is
  asked, **then** it is a Munchlax tree; with none, none is.
- **Given** tree 4 the last, index 5 the last, **when** it is slathered,
  **then** index 5 comes out
  about 90.5 times in 100 there, 5 elsewhere.
- **Given** tree 3 at column 2, index 5, **when** its Pokémon is asked,
  **then** Heracross, levels 5 to
  15 all drawn; tree 6 at column 3 gives Munchlax and is empty after.

Tests: `tests/wild/honey_trees_test.gd::test_the_column_the_index_and_the_shakes_are_drawn_with_the_reference_s_chances`,
`tests/wild/honey_trees_test.gd::test_a_byte_of_the_player_s_id_divisible_by_the_trees_count_makes_every_tree_munchlax`,
`tests/wild/honey_trees_test.gd::test_the_last_tree_draws_the_last_pokemon_s_index_again_nine_times_in_ten`,
`tests/wild/honey_trees_test.gd::test_the_pokemon_is_its_column_s_at_its_index_and_leaves_the_tree_empty_once_taken`

Why: the reference's Munchlax test reads the player's id, not the tree,
so every tree or none is one; Platinum picks four trees from the id. One
wiki read says so, short of the two the engine departs on: kept as the
reference's.

### ENC-064 The trees are saved

The `honey_trees` part keeps each tree slathered, the last tree and the
last index. A tree whose number or fields are not numbers is left.

- **Given** tree 2 slathered, the last tree 2 and index 3, **when** the
  part goes through JSON and back, a tree "x" and a tree "7" not of
  numbers added, **then** tree 2 is as it was, the last ones too, and no
  other tree is kept.

Tests: `tests/wild/honey_trees_test.gd::test_the_save_keeps_the_trees_and_the_last_one_a_tree_not_of_numbers_left`

