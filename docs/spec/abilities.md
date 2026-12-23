# Abilities

This page states what the engine's abilities do in battle today, and why
where they differ from the reference: how an ability acts, what acts as its
Pokémon comes in, leaves or ends a turn, and what changes a move's power, a
stat, the order, the accuracy, a move's type or a form. The abilities that
keep something off or answer a blow or a contact have their own page. How
to use them: the wiki's [Add an ability](../wiki/Add-an-ability.md) and
[Write an ability or item effect](../wiki/Write-an-ability-or-item-effect.md).

## How an ability acts

### ABL-001 An ability is an effect of its battler, made once, made again when it changes

- **Given** a battler with Intimidate, **when** its effects are asked
  twice, **then** the same Intimidate both times; given Pressure instead,
  a new one.

Tests: `tests/battle/abilities_items_test.gd::test_an_ability_and_an_item_are_their_battler_s_effects_after_the_field_s`,
`tests/battle/abilities_items_test.gd::test_one_made_once_then_again_when_its_symbol_changes`

### ABL-002 An ability the engine has no effect for does nothing, silently

- **Given** a battler with Illuminate, **when** its effects are asked,
  **then** there are none, and nothing is said.

Tests: `tests/battle/abilities_items_test.gd::test_one_the_engine_has_no_effect_for_does_nothing`,
`tests/battle/abilities_traced_test.gd::test_change_ability_to_one_without_an_effect_only_sets_it`

### ABL-003 A game's own effect for an ability wins over the engine's

- **Given** a game registering its own effect under an engine's symbol,
  **when** a battler's effect is made, **then** it is the game's; a kind
  the battle doesn't know is ignored.

Tests: `tests/battle/abilities_items_test.gd::test_a_game_s_effect_wins_over_the_engine_s_an_unknown_kind_ignored`

### ABL-004 The effects are asked in order: each battler's own, the weather, the field's, the abilities, the items

Its allies' abilities that reach allies come after the abilities
(ABL-081).

The battlers by their raw Speed, its stages left out, the fastest first;
a tie drawn, and only a tie.

- **Given** a battler with Intimidate and Leftovers in the rain, **when**
  its effects are asked, **then** the rain, Intimidate, Leftovers.
- **Given** two battlers of the same Speed, **when** they are ordered
  twenty times, **then** either comes first.

Tests: `tests/battle/abilities_items_test.gd::test_an_ability_and_an_item_are_their_battler_s_effects_after_the_field_s`,
`tests/battle/abilities_items_test.gd::test_the_effects_go_by_raw_speed_the_fastest_first_a_tie_drawn`,
`tests/battle/abilities_items_test.gd::test_the_field_s_effects_come_after_the_weather_before_the_abilities`

Why: the reference leaves a tie to its sort, in no set order; the engine
draws it, as for the actions.

### ABL-005 At the battle's start, each Pokémon's ability acts fastest first, by its Speed in battle

A tie is drawn; a paralysed Pokémon is slower.

- **Given** two Pokémon with Intimidate, the foe faster, **when** the
  battle starts, **then** the foe's Intimidate first.

Tests: `tests/battle/abilities_items_test.gd::test_at_the_start_each_enters_fastest_first_by_its_speed_in_battle`,
`tests/battle/abilities_items_test.gd::test_at_the_start_the_faster_intimidates_first_a_tie_drawn`

Why: the reference's sort sets no order on a tie.

### ABL-006 A Pokémon coming in has its ability asked after its send-out words, the one leaving too

By a switch, a fainted one replaced on either side, or dragged in by
Roar. A fainted Pokémon coming in has none asked.

- **Given** the player switching to a Pokémon with Intimidate, **when**
  the turn is played, **then** "Go! …", then its banner and the foe's
  Attack fell.

Tests: `tests/battle/abilities_items_test.gd::test_intimidate_after_the_words_sending_it_out`,
`tests/battle/abilities_items_test.gd::test_intimidate_on_a_switch_the_one_leaving_asked_too`,
`tests/battle/abilities_items_test.gd::test_intimidate_on_a_foe_replacing_a_fainted_one`,
`tests/battle/abilities_items_test.gd::test_intimidate_on_the_player_s_pokemon_replacing_a_fainted_one`,
`tests/battle/abilities_items_test.gd::test_intimidate_on_one_dragged_in_by_roar`,
`tests/battle/abilities_items_test.gd::test_a_fainted_one_entering_has_no_ability_nor_item_asked`

### ABL-007 An ability's banner slides in by its Pokémon's place with the `ability` sound, and the battle goes on

Its Pokémon's name and the ability's, on its place's banner (a
`WgBattleBanner`), the side's first if it stands on none; a held item's
on its place's item banner, the same way. Both may be up at once, each
its own time, the one shown last over the other; from the edge
of the screen nearer to it (in the engine's look, the player's from the
right, the foe's from the left; in a double, the player's from the
left); 0.1 s in, 1.2 s shown, 0.1 s out; shown again while up, it stays
its full time again. In a double, each place shows its own, at once. An
ability the game doesn't name shows its symbol; a place without its
banner only sounds.

- **Given** the player's Plainmon with Intimidate, **when** the banner
  shows, **then** "Plainmon" and "Intimidate" and the `ability` sound; in a
  battle played, the foe's Attack falls after it and the battle goes on.
- **Given** a double, **when** the player's second Pokémon's ability and
  the first foe's item show, **then** each on its place's banner, the
  player's from the left, the foe's from the right, both seen at once;
  the others hidden. Without the second place's banner, only the sound.
- **Given** the player's ability shown, **when** its item shows 1 s
  later, **then** both are seen, the item's over the ability's; the
  ability's goes 1.4 s after it came, the item's 1.4 s after its own;
  the ability shown again while the item's is up comes over it.
- **Given** a banner whose middle is right of the screen's, its left edge
  left of it, **then** it comes from the right edge, smoothly in the
  engine's look.
- **Given** a wild Flamon whose species' name is the key
  `species.flamon.name`, "Flamèche" in French, against the player's
  Flamon called "Flamon", **when** each bar and each banner shows in
  French, **then** the foe's say "Flamèche", the player's "Flamon", as
  typed.

Tests: `tests/battle/battle_banner_test.gd::test_hidden_until_shown`,
`tests/battle/battle_banner_test.gd::test_in_a_double_each_place_shows_its_own_the_player_s_from_the_left`,
`tests/battle/battle_banner_test.gd::test_a_place_without_its_banner_only_sounds`,
`tests/battle/battle_banner_test.gd::test_it_comes_from_the_edge_nearer_its_middle_the_engine_s_smoothly`,
`tests/battle/battle_banner_test.gd::test_an_ability_slides_in_stays_and_slides_out_with_its_sound`,
`tests/battle/battle_banner_test.gd::test_a_foe_s_slides_in_from_the_left`,
`tests/battle/battle_banner_test.gd::test_an_item_s_names_the_item_an_unknown_ability_its_symbol`,
`tests/battle/battle_banner_test.gd::test_shown_again_while_up_it_stays_its_full_time_again`,
`tests/battle/battle_banner_test.gd::test_an_item_s_banner_over_the_ability_s_each_its_own_time`,
`tests/battle/battle_banner_test.gd::test_intimidate_in_a_battle_played_shows_its_banner_and_the_battle_goes_on`,
`tests/battle/battle_banner_test.gd::test_the_bars_and_banners_name_a_species_in_the_language_read_a_nickname_as_typed`

### ABL-008 An ability is named in the words by the game's name, else by its id

- **Given** a game naming Intimidate but not Run Away, **when** each is
  named, **then** "Intimidate" and `run_away`.

Tests: `tests/battle/abilities_traced_test.gd::test_an_ability_is_named_by_the_game_s_name_else_its_id`

### ABL-009 An ability changed in battle comes in as on entering; its Pokémon keeps its own

Changed to the one it has, nothing happens.

- **Given** a battler given Intimidate, **when** it changes, **then** the
  foe's Attack falls, and the Pokémon's own ability is unchanged.

Tests: `tests/battle/abilities_traced_test.gd::test_change_ability_makes_a_new_one_come_in_as_on_entering`,
`tests/battle/abilities_traced_test.gd::test_change_ability_to_the_one_it_has_does_nothing`,
`tests/battle/abilities_traced_test.gd::test_change_ability_to_one_without_an_effect_only_sets_it`

### ABL-081 A battler's effects take its allies' abilities that reach allies, after the abilities

An ally on the field whose ability reaches allies (an aura, Victory
Star, Sweet Veil, Aroma Veil) has it asked with the battler's effects,
once, unless that ally is asked itself; an ability that does not reach
allies, or one on the bench, is not.

- **Given** a double with Victory Star beside the Pokémon and Dark Aura
  beside the foe, **when** both's effects are asked, **then** both
  abilities once; the bench's Fairy Aura not; an ally's Intimidate not;
  a benched battler asked, none of its side's.
- **Given** a triple with Victory Star in the middle, **when** the two
  ends' effects are asked, **then** Victory Star once.

Tests: `tests/battle/auras_test.gd::test_a_battler_s_effects_take_its_allies_abilities_that_reach_allies_once`,
`tests/battle/auras_test.gd::test_in_a_triple_an_ally_of_two_asked_is_asked_once`,
`tests/battle/auras_test.gd::test_an_ally_s_ability_that_does_not_reach_allies_is_not_asked`

## Mold Breaker

### ABL-010 Mold Breaker, Teravolt and Turboblaze say so as their Pokémon comes in

Each its own words, as the reference: "… breaks the mold!" (19:442),
Teravolt's "… is radiating a bursting aura!" (19:502), Turboblaze's "… is
radiating a blazing aura!" (19:505).

- **Given** a wild foe with Teravolt, **when** the battle starts, **then**
  its banner and "The wild … is radiating a bursting aura!".

Tests: `tests/battle/abilities_first_test.gd::test_mold_breaker_and_its_kind_break_the_mold_on_entering`,
`tests/battle/move_mechanics_test.gd::test_teravolt_and_turboblaze_say_their_own_aura_as_they_come_in`

### ABL-011 A mold breaker's own moves pass the abilities that can be broken, its banner once a move

Shown the first time an ability asks in a move, again in its next move;
another's move changes nothing. With no launcher, no mold is broken.

- **Given** a mold breaker's Ember on a Thick Fat foe, **when** two turns
  are played, **then** the mold breaker's banner once each turn.

Tests: `tests/battle/abilities_first_test.gd::test_mold_breaker_s_banner_shows_once_a_move_when_an_ability_asks`,
`tests/battle/abilities_first_test.gd::test_a_move_of_one_breaking_the_mold_shows_its_banner_once`

## Intimidate

### ABL-012 Intimidate lowers each foe's Attack by one as its Pokémon comes in

Said as any drop; another's coming in asks nothing of it.

- **Given** the player's Pokémon with Intimidate, **when** the battle
  starts, **then** its banner and "The wild …'s Attack fell!".

Tests: `tests/battle/abilities_items_test.gd::test_intimidate_after_the_words_sending_it_out`,
`tests/battle/abilities_items_test.gd::test_intimidate_of_another_entering_says_nothing`

### ABL-013 A foe with Own Tempo, Oblivious, Inner Focus or Scrappy shows its banner and keeps its Attack

- **Given** a foe with Scrappy, **when** Intimidate acts, **then** both
  banners and no other words, the Attack kept.

Tests: `tests/battle/abilities_items_test.gd::test_intimidate_against_an_immune_foe_shows_its_banner_and_keeps_its_attack`

### ABL-014 Intimidate lowers nothing under the foe's Mist, at −6, or with no foe on the field

- **Given** the foe's side under Mist, **when** Intimidate acts, **then**
  "The wild … is protected by the mist!".
- **Given** a foe at −6, **when** it acts, **then** "…'s Attack won't go
  any lower!".

Tests: `tests/battle/abilities_items_test.gd::test_intimidate_under_the_foe_s_mist_lowers_nothing`,
`tests/battle/abilities_items_test.gd::test_intimidate_at_the_lowest_says_so`,
`tests/battle/abilities_items_test.gd::test_intimidate_with_no_foe_on_the_field_does_nothing`

## Coming in and leaving

### ABL-015 Anticipation shudders at a foe's super effective or one-hit KO move, as its Pokémon comes in

Once; a move the battle doesn't know is passed over.

- **Given** a Fire Pokémon with Anticipation and a foe knowing Water Gun,
  **when** it comes in, **then** its banner and "… shuddered!"; against
  Tackle or Ember, nothing.

Tests: `tests/battle/abilities_first_test.gd::test_anticipation_shudders_at_a_super_effective_or_one_hit_ko_move`

### ABL-016 Frisk finds the first foe's held item as its Pokémon comes in

- **Given** a wild foe with Frisk and the player's Pokémon holding
  Leftovers, **when** the battle starts, **then** "The wild … frisked …
  and found its Leftovers!"; no item held, nothing.

Tests: `tests/battle/abilities_first_test.gd::test_frisk_finds_the_first_foe_s_held_item`

### ABL-017 Trace copies a foe's ability as its Pokémon comes in, and the copy comes in too

Trace's banner, the copy's banner, "It traced …'s …!", then the copy acts
as on entering.

- **Given** Trace against an Intimidate foe, **when** the battle starts,
  **then** the holder has Intimidate and the foe's Attack falls; its
  Pokémon keeps Trace.

Tests: `tests/battle/abilities_traced_test.gd::test_trace_copies_the_foe_s_ability_its_banners_then_its_words_then_its_entry`

### ABL-018 Trace's words name the foe and the ability by the foe's side

- **Given** a trainer's Pokémon tracing the player's Intimidate, **when**
  it comes in, **then** "It traced …'s Intimidate!" naming the player's
  Pokémon; the player's tracing a trainer's, the `foe` line.

Tests: `tests/battle/abilities_traced_test.gd::test_trace_names_the_foe_and_the_ability_by_the_foe_s_side`

### ABL-019 Trace copies nothing from a foe with no ability, Trace, Battle Bond or Wonder Guard, and never tries again

Only as its own Pokémon comes in.

- **Given** Trace against a foe with no ability, **when** the foe later
  has Intimidate, **then** Trace stays.

Tests: `tests/battle/abilities_traced_test.gd::test_trace_copies_nothing_from_a_foe_without_an_ability_or_with_one_it_can_t`,
`tests/battle/abilities_traced_test.gd::test_trace_with_nothing_to_copy_does_not_try_again`,
`tests/battle/abilities_traced_test.gd::test_trace_acts_only_as_its_holder_comes_in`

### ABL-020 Trace draws one foe among several on the field; with one, it draws nothing

- **Given** two foes on the field, with Intimidate and Run Away, **when**
  Trace acts twenty times, **then** each is copied some time.

Tests: `tests/battle/abilities_traced_test.gd::test_trace_draws_one_foe_among_several_and_none_with_one`

### ABL-021 A traced ability goes back to Trace as its Pokémon leaves, and never reaches the Pokémon

A traced Regenerator heals it as it leaves.

- **Given** Trace holding a copied Run Away, **when** the player switches
  it out, **then** Trace again, and its Pokémon written back with Trace.

Tests: `tests/battle/abilities_traced_test.gd::test_a_traced_ability_is_given_back_as_it_leaves_and_never_reaches_its_pokemon`,
`tests/battle/abilities_traced_test.gd::test_a_traced_regenerator_heals_as_it_leaves`

### ABL-022 Regenerator gives back a third of the max HP as its Pokémon leaves standing, unsaid

Up to its max HP; nothing fainted.

- **Given** a Regenerator at 10 HP, **when** it is switched out, **then**
  10 plus a third of its max HP, and no banner.

Tests: `tests/battle/abilities_first_test.gd::test_regenerator_gives_a_third_back_on_leaving_not_fainted`

## At the end of the turn

### ABL-023 Shed Skin cures its Pokémon's status on a draw of 0.66 or more, drawn only with a status

Its banner and the cure's words.

- **Given** a burnt Shed Skin, **when** the turn ends on a draw of 0.66,
  **then** its banner and "…'s burn was healed."; with no status, nothing
  drawn.

Tests: `tests/battle/abilities_first_test.gd::test_shed_skin_cures_when_the_draw_is_0_66_or_more_drawing_only_with_a_status`

### ABL-024 Hydration cures its Pokémon's status in the rain, unless Cloud Nine or Air Lock is out

- **Given** a paralysed Hydration in the rain, **when** the turn ends,
  **then** its banner and the cure; in the sun, nothing.

Tests: `tests/battle/abilities_first_test.gd::test_hydration_cures_in_the_rain_felt`

### ABL-025 Rain Dish in the rain, Ice Body in hail, give back a sixteenth of the max HP, not at full HP

Snow counts as hail (WTR-046).

- **Given** Rain Dish at 10 HP in the rain, **when** the turn ends,
  **then** its banner, "…'s HP was restored.", and a sixteenth more.

Tests: `tests/battle/abilities_first_test.gd::test_rain_dish_gives_a_16th_back_in_the_rain_felt_not_at_full_hp`,
`tests/battle/abilities_power_test.gd::test_ice_body_heals_in_hail`

### ABL-026 Speed Boost raises Speed by one each end of turn, but not on the turn its Pokémon came out

Nothing at +6. Any coming out within the turn counts: a switch chosen,
U-turn, a foe's Roar. A Pokémon sent out after a faint, once the turn is
over, is boosted at the next.

- **Given** a Speed Boost switched in, **when** that turn ends, **then**
  Speed 0; at the next, +1.
- **Given** a Speed Boost sent out by U-turn or dragged out by Roar,
  **when** that turn ends, **then** Speed 0; sent out after a faint,
  **then** +1 at the next turn's end.

Tests: `tests/battle/abilities_first_test.gd::test_speed_boost_raises_speed_at_each_end_of_turn_but_its_coming_out_s`,
`tests/battle/abilities_first_test.gd::test_speed_boost_spares_u_turn_and_roar_s_coming_out_not_a_faint_s_replacement`

Why: the reference spares only a switch the player chose; a Pokémon
brought in by U-turn or Roar is boosted at once, before it could act.

### ABL-027 Solar Power raises Special Attack by half in the sun, and costs an eighth of the max HP each end of turn there

Its banner only; at least 1.

- **Given** Solar Power in the sun, **when** the turn ends, **then** its
  banner and an eighth of its max HP lost; in the rain, nothing.

Tests: `tests/battle/abilities_first_test.gd::test_solar_power_strengthens_special_attack_and_costs_an_8th_in_the_sun`

### ABL-028 Moody raises one stat by two and lowers another by one, each drawn, at each end of turn

Among the stats that can still move, accuracy and evasion too; one
change only where the other can't.

- **Given** Moody with every stage at 0, **when** the turn ends, **then**
  one stage at +2, another at −1.

Tests: `tests/battle/abilities_power_test.gd::test_moody_raises_one_stat_by_two_and_lowers_another`

## A move's power

### ABL-029 Blaze, Overgrow, Torrent and Swarm strengthen their type's moves by half at a third of the max HP or less

- **Given** Blaze at 50 of 150 HP, **when** it uses Ember, **then** ×1.5;
  at 51, ×1.

Tests: `tests/battle/abilities_first_test.gd::test_blaze_and_its_kind_strengthen_their_type_at_a_third_of_hp_or_less`

Why: the reference compares the HP's share with 0.333, so 50 of 150 is
not low enough.

### ABL-030 Steelworker strengthens Steel moves by half; Iron Fist, punches by a fifth

- **Given** Iron Fist, **when** it uses Mega Punch, **then** ×1.2; Tackle,
  ×1.

Tests: `tests/battle/abilities_first_test.gd::test_steelworker_strengthens_steel_always`,
`tests/battle/abilities_first_test.gd::test_iron_fist_strengthens_punches`

### ABL-031 Sand Force strengthens Steel, Rock and Ground moves by 30 % in a sandstorm, unless Air Lock is out

- **Given** Sand Force in a sandstorm, **when** it uses Rock Throw,
  **then** ×1.3; in hail, ×1.

Tests: `tests/battle/abilities_first_test.gd::test_sand_force_strengthens_steel_rock_ground_in_a_sandstorm_felt`

### ABL-032 Tough Claws strengthens its contact moves by 30 %

- **Given** Tough Claws, **when** it uses Scratch, **then** ×1.3, and more
  damage.

Tests: `tests/battle/abilities_power_test.gd::test_tough_claws_strengthens_its_contact_moves`

### ABL-033 Stakeout doubles its moves on a target that came out this turn

- **Given** a foe that came out this turn, **when** Stakeout's Tackle
  hits it, **then** ×2; a turn later, ×1.

Tests: `tests/battle/abilities_power_test.gd::test_stakeout_doubles_on_one_that_came_out_this_turn`

Why: the reference doubles only on a target switched in by choice.

### ABL-034 Technician strengthens by half its moves of 60 power or less, by their own power on that target

Before another effect changes the power.

- **Given** Technician's Low Kick of power 60 on that target, **when** it
  hits, **then** strengthened; of 80, not.

Tests: `tests/battle/abilities_damage_test.gd::test_technician_strengthens_its_moves_of_60_power_or_less`

Why: the reference reads the data's power: 0 for Low Kick, so always
strengthened.

### ABL-035 Strong Jaw strengthens biting moves by half, Tinted Lens doubles what is not very effective, both last

After the types' factors, each rounded down.

- **Given** Tinted Lens's Ember on a Water type, **when** it hits,
  **then** twice the damage it does without it.

Tests: `tests/battle/abilities_damage_test.gd::test_strong_jaw_strengthens_its_biting_moves_last`,
`tests/battle/abilities_damage_test.gd::test_tinted_lens_doubles_what_is_not_very_effective`

### ABL-036 Adaptability makes its own type's moves twice as strong, instead of half again

- **Given** a Normal type with Adaptability, **when** it uses Tackle,
  **then** the damage ×2 ÷ 1.5 of what it does without it.

Tests: `tests/battle/abilities_power_test.gd::test_adaptability_doubles_its_own_type`

### ABL-037 Sheer Force strengthens by 30 % its moves with an added effect, which then gives none

A status, a flinch, confusion, a stage lowered on the target or raised
on the user. Its damage is still dealt; a move with none (Close Combat)
keeps its effect; another's moves on the holder keep theirs.

- **Given** Sheer Force, **when** it uses Mud Slap, **then** more damage
  and no accuracy lowered.

Tests: `tests/battle/abilities_damage_test.gd::test_a_move_has_an_added_effect_sheer_force_takes_off`,
`tests/battle/abilities_damage_test.gd::test_sheer_force_strengthens_its_moves_and_takes_their_effect_off`

Why: the reference also strengthens the moves aimed at the holder, and
once one move is strengthened it keeps every added effect off for the
rest of the battle.

### ABL-038 Water Bubble doubles the attack of its Water moves, halves the Fire moves on it and keeps burns off

Not against a mold breaker; burnt all the same, it is cured after the
action.

- **Given** Water Bubble, **when** a foe's Ember hits it, **then** less
  damage; Will-O-Wisp, its banner and "… cannot be burned!".

Tests: `tests/battle/abilities_damage_test.gd::test_water_bubble_doubles_its_water_and_halves_fire_on_it`,
`tests/battle/abilities_damage_test.gd::test_water_bubble_keeps_burns_off`

Why: the reference halves the holder's defense against Fire, which
doubles the damage instead.

## Stats

### ABL-039 Huge Power doubles the Attack; Toxic Boost raises it by half while poisoned; Guts, with a status

- **Given** Toxic Boost badly poisoned, **when** its Attack is read,
  **then** ×1.5; burnt, ×1.

Tests: `tests/battle/abilities_power_test.gd::test_huge_power_and_toxic_boost_raise_the_attack`,
`tests/battle/abilities_first_test.gd::test_guts_strengthens_attack_with_a_status`

### ABL-040 Hustle raises the Attack by half, and its physical moves miss one time in five more

- **Given** Hustle, **when** it uses Tackle, **then** a chance of 80 % and
  more damage; Water Gun, 100 %.

Tests: `tests/battle/abilities_hooks_test.gd::test_hustle_strengthens_attack_and_its_physical_moves_miss_more`

### ABL-041 Sniper's critical hits hit half as hard again

- **Given** Sniper landing a critical hit, **when** the damage is
  counted, **then** the critical damage ×1.5.

Tests: `tests/battle/abilities_hooks_test.gd::test_sniper_s_critical_hits_hit_harder_once_more`

### ABL-042 Thick Fat halves the Fire and Ice moves on it, unless a mold breaker's

- **Given** Thick Fat, **when** Ember is aimed at it, **then** ×0.5; by a
  mold breaker, ×1 and the mold breaker's banner.

Tests: `tests/battle/abilities_first_test.gd::test_thick_fat_halves_fire_and_ice_unless_the_mold_is_broken`

### ABL-043 Marvel Scale raises the Defense by half with a status, unless the attacker breaks the mold

Psyshock, which hits the Defense, meets it.

- **Given** a poisoned Marvel Scale, **when** Tackle hits it, **then**
  less damage; Water Gun, the same.

Tests: `tests/battle/abilities_first_test.gd::test_marvel_scale_strengthens_defense_with_a_status_unless_the_mold_is_broken`

### ABL-044 Heatproof halves the Fire moves on it, and its burn costs a sixteenth

Not against a mold breaker; at least 1.

- **Given** a burnt Heatproof, **when** the turn ends, **then** a
  sixteenth of its max HP lost.

Tests: `tests/battle/abilities_power_test.gd::test_heatproof_halves_fire_and_its_burn`

### ABL-045 Multiscale halves a move on it at full HP, unless a mold breaker's

- **Given** Multiscale at full HP, **when** Tackle is aimed at it,
  **then** ×0.5; 1 HP below, ×1.

Tests: `tests/battle/abilities_power_test.gd::test_multiscale_halves_a_move_at_full_hp`

### ABL-046 Grass Pelt raises the Defense by half on Grassy Terrain, even off the ground, unless a mold breaker's

- **Given** a Flying Grass Pelt on Grassy Terrain, **when** Tackle hits
  it, **then** less damage; on Misty Terrain, the same.

Tests: `tests/battle/abilities_power_test.gd::test_grass_pelt_hardens_its_defense_on_grassy_terrain`

### ABL-047 Heavy Metal doubles its weight, but not for a mold breaker's Low Kick or Heavy Slam

Its own Heavy Slam counts it.

- **Given** a 30 kg foe with Heavy Metal, **when** Low Kick is aimed at
  it, **then** power 80; a mold breaker's, 60.

Tests: `tests/battle/abilities_power_test.gd::test_heavy_metal_doubles_its_weight_but_for_a_mold_breaker`

### ABL-067 Plus and Minus raise the Sp. Atk by half while the ally on the field has Plus or Minus

A foe's raises nothing.

- **Given** Plus beside Minus, **when** its Sp. Atk is read, **then**
  ×1.5; beside no Plus nor Minus, ×1.

Tests: `tests/battle/double_pledges_test.gd::test_plus_and_minus_raise_each_other_s_special_attack`

## The order and the accuracy

### ABL-048 Swift Swim in the rain, Chlorophyll in the sun and Sand Rush in a sandstorm double the Speed

The turn's order reads it; not under Air Lock.

- **Given** a slower Swift Swim in the rain, **when** the turn is played,
  **then** it acts first.

Tests: `tests/battle/abilities_first_test.gd::test_swift_swim_and_chlorophyll_double_speed_in_their_weather_felt`,
`tests/battle/abilities_power_test.gd::test_sand_rush_doubles_its_speed_in_a_sandstorm`

### ABL-049 Gale Wings gives its Flying moves priority +1 at full HP

The turn's order, Quick Guard and Psychic Terrain read it: a grounded
target on Psychic Terrain is kept from it.

- **Given** a slower Gale Wings at full HP, **when** it uses Wing Attack,
  **then** it acts first; 1 HP below, in its turn.

Tests: `tests/battle/abilities_hooks_test.gd::test_gale_wings_gives_flying_moves_priority_at_full_hp`,
`tests/battle/abilities_hooks_test.gd::test_a_gale_wings_move_first_in_the_turn_and_stopped_by_quick_guard`,
`tests/battle/abilities_hooks_test.gd::test_psychic_terrain_keeps_a_gale_wings_move_off_the_grounded`

### ABL-050 Prankster gives its status moves priority +1, and they don't affect a Dark foe

Not its damaging moves; a Dark Pokémon on its own side is affected.

- **Given** Prankster's Growl on a Dark foe, **when** it is used,
  **then** "It doesn't affect the wild …".

Tests: `tests/battle/abilities_guards_test.gd::test_prankster_hastens_status_moves_that_don_t_affect_a_dark_foe`

### ABL-051 Compound Eyes raises its moves' chance to hit by 30 %; Sand Veil and Snow Cloak lower the chance on them by a fifth in their weather

Sand Veil not against a mold breaker. A move that can't miss stays sure.

Snow counts as hail (WTR-046).

- **Given** Compound Eyes's Thunder, **when** its chance is counted,
  **then** 91 %; on Snow Cloak in hail, 56 %.

Tests: `tests/battle/abilities_power_test.gd::test_compound_eyes_and_snow_cloak_change_the_chance_to_hit`,
`tests/battle/abilities_hooks_test.gd::test_sand_veil_makes_moves_miss_it_more_in_a_sandstorm`,
`tests/battle/abilities_hooks_test.gd::test_a_move_that_can_t_miss_isn_t_made_to_miss`

### ABL-052 Keen Eye's moves leave the target's evasion out, raised or lowered

- **Given** a target at evasion +6, **when** Keen Eye's Tackle is aimed,
  **then** 100 %.

Tests: `tests/battle/abilities_hooks_test.gd::test_keen_eye_keeps_its_accuracy_and_ignores_the_target_s_evasion`

## A move's type

### ABL-053 A move is played as a copy whose type its user's and targets' effects may change

The game's move and the one the user's history keeps stay as they were.
Weather Ball takes the weather's type the same way; no effect changes
Hidden Power's (MOV-083). A move that finds no target is not played.

- **Given** an effect turning Tackle to Fire, **when** it is used on a
  Ghost, **then** it hits, and Tackle is still Normal.

Tests: `tests/battle/abilities_traced_test.gd::test_the_effects_of_the_user_and_its_target_change_the_type_of_a_copy`,
`tests/battle/abilities_traced_test.gd::test_weather_ball_is_played_with_the_weather_s_type_and_the_move_left_alone`,
`tests/battle/abilities_traced_test.gd::test_a_move_that_finds_no_target_is_not_played`

### ABL-054 Liquid Voice makes its Pokémon's sound moves Water

Its other moves keep their type; the foe's sound moves too.

- **Given** two Ghosts using Hyper Voice, one with Liquid Voice, **when**
  the turn is played, **then** its foe is hit, and it is not.

Tests: `tests/battle/abilities_traced_test.gd::test_liquid_voice_makes_its_holder_s_sound_moves_water`,
`tests/battle/abilities_traced_test.gd::test_liquid_voice_leaves_other_moves_alone`

### ABL-055 Protean gives its Pokémon the type of the move it uses, alone, before the move's accuracy

Its banner, then "… transformed into the Water type!"; nothing when it
already has that type alone.

- **Given** a Grass and Water Pokémon with Protean, **when** it uses Water
  Gun, **then** Water alone, said once; the next time, nothing.

Tests: `tests/battle/abilities_traced_test.gd::test_protean_takes_the_move_s_type_alone_its_banner_then_its_words`,
`tests/battle/abilities_traced_test.gd::test_protean_takes_the_move_s_type_alone_from_two_the_first_of_them`

### ABL-056 Protean takes the type as played, drops a type added, and follows the move Mirror Move calls

- **Given** Protean's Weather Ball in the rain, its Pokémon given the
  Ghost type, **when** it is used, **then** Water alone.
- **Given** Protean's Mirror Move copying Lick, **when** it is used,
  **then** Ghost, said once.

Tests: `tests/battle/abilities_traced_test.gd::test_protean_takes_the_type_played_and_drops_a_type_added`,
`tests/battle/abilities_traced_test.gd::test_protean_takes_the_called_move_s_type_not_mirror_move_s`

### ABL-057 Protean leaves Struggle alone, and its Pokémon has its form's types back once it leaves

- **Given** Protean with no PP left, **when** it struggles, **then** its
  type unchanged.

Tests: `tests/battle/abilities_traced_test.gd::test_protean_leaves_a_typeless_move_and_others_moves`,
`tests/battle/abilities_traced_test.gd::test_protean_s_type_is_its_form_s_again_once_it_left`


### ABL-173 Protean acts once the move is found usable

As the reference: a move its user cannot use ("But it failed!": Last
Resort too soon, Belch before a Berry) changes no type. Asking whether it
is usable draws nothing (Protect's odds are drawn once).

- **Given** Protean and Last Resort before its other move was used,
  **when** it is chosen, **then** "But it failed!", its type unchanged;
  with Tackle, Normal.

Tests: `tests/battle/move_mechanics_test.gd::test_protean_changes_nothing_for_a_move_its_user_cannot_use`,
`tests/battle/move_mechanics_test.gd::test_whether_the_move_is_usable_is_asked_with_nothing_said_or_drawn`

### ABL-124 Harvest grows a berry used up back at the end of a turn, one time in two or in the sun

Its holder standing and holding nothing, its last item used up a berry: a
draw of one in two (drawn first, sun or not), or the sun; its banner, the
berry held again and kept after the battle, "… harvested one …!", then the
berry's own check (`harvested()` of `WgItemEffect`: a healing berry eaten
if its holder is low enough).

- **Given** Harvest, an Oran Berry used up, in the sun, **when** the turn
  ends, **then** its banner, its words, the berry held and kept.
- **Given** no sun, **when** twenty battles' turns end, **then** some grow
  it, some don't.
- **Given** an item held, or Leftovers used up, **then** nothing.
- **Given** a Sitrus Berry used up, its holder at a quarter of its HP,
  **when** it grows back, **then** it is eaten at once.
- **Given** its holder fainted, **then** nothing.

Tests: `tests/battle/item_abilities_test.gd::test_harvest_grows_a_berry_used_up_back_in_the_sun`,
`tests/battle/item_abilities_test.gd::test_harvest_draws_one_in_two_without_sun`,
`tests/battle/item_abilities_test.gd::test_harvest_grows_only_a_berry_on_an_empty_hand`,
`tests/battle/item_abilities_test.gd::test_a_harvested_healing_berry_is_eaten_at_once_if_low`,
`tests/battle/item_abilities_test.gd::test_a_fainted_harvest_grows_nothing`

### ABL-127 A harvested berry is eaten only when its own trigger is met

Grown back, a berry is held, then eaten only as it would be held: a
healing berry if its holder is low enough, Persim Berry if its holder is
confused (or has a status it cures), Leppa Berry if a move is at 0 PP.

- **Given** its holder not confused, **when** a Persim Berry grows back,
  **then** held; confused, **then** eaten, the confusion cured.
- **Given** its holder burned, **when** a berry curing a burn grows back,
  **then** eaten.
- **Given** every move with PP, **when** a Leppa Berry grows back,
  **then** held; a move at 0 PP, **then** eaten, its PP back.

Tests: `tests/battle/item_abilities_test.gd::test_a_harvested_persim_berry_waits_for_confusion`,
`tests/battle/item_abilities_test.gd::test_a_harvested_cure_berry_cures_a_status_held`,
`tests/battle/item_abilities_test.gd::test_a_harvested_leppa_berry_waits_for_a_move_out_of_pp`

Why: Better than the reference: its Harvest eats a Persim or Leppa Berry
at once, whatever it would do, a slip; each waits for what it is for.

### ABL-125 Symbiosis gives its item to an ally left with none

It reaches its holder's allies. An ally left holding nothing: its banner,
"… shared its … with …!", then the item changes hands, each keeping after
the battle what it then holds. Not after Knock Off, Thief or Incinerate,
nor to an ally about to switch out, nor an item its holder can't lose.
Flung, thrown by Natural Gift, or while its holder holds a gem, it is
given once the move's blow landed.

- **Given** a double, Symbiosis holding Leftovers, **when** its ally's
  item is used up, **then** its banner and words, the ally holding
  Leftovers, kept after the battle.
- **Given** a foe losing its item, or an ally given one, **then** nothing.
- **Given** Knock Off, Thief or Incinerate, an ally switching out, or an
  item held for good, **then** nothing.
- **Given** Fling, or a gem held, **when** the ally's item goes, **then**
  nothing till the blow lands, then the gift.

Tests: `tests/battle/item_abilities_test.gd::test_symbiosis_gives_its_item_to_an_ally_left_with_none`,
`tests/battle/item_abilities_test.gd::test_symbiosis_gives_nothing_to_a_foe_nor_to_an_ally_still_holding`,
`tests/battle/item_abilities_test.gd::test_symbiosis_gives_nothing_after_knock_off_thief_or_incinerate`,
`tests/battle/item_abilities_test.gd::test_symbiosis_keeps_an_item_it_can_t_lose`,
`tests/battle/item_abilities_test.gd::test_symbiosis_gives_nothing_to_an_ally_about_to_leave`,
`tests/battle/item_abilities_test.gd::test_symbiosis_waits_for_the_blow_after_fling_or_holding_a_gem`

Why: as the reference's, the holder's own gem makes it wait; the main
games wait for the ally's gem, with no two wikis to settle it.

### ABL-126 Pickup finds an item as a battle is won, one time in ten

Each of the player's Pokémon whose own ability is Pickup, holding nothing
after the battle, draws: below 10 in 100, it keeps an item of its place's
table (`pickup_items.gd`, or the `battle` config's `pickup_items`): the
row of its level (a tenth of the highest level each, rounded), the column
drawn (30 % the first, 10 % each of the next five, then 8, 6, 5 and 1 %).
Grass reads the grass table; a cave, the cave's; water and shallow water,
the water's; any other place, the common one. An egg draws but finds none.

- **Given** a table of eleven rows, **when** Pickup finds at levels 1 to
  100, **then** its level's row and the column drawn, each limit met.
- **Given** each place, **then** its table; the config's table, if given.
- **Given** 300 draws, **then** a find below 10 in 100, none for a Pokémon
  holding an item or without Pickup.
- **Given** a battle lost, fled or caught, **then** nothing; won, a find.

Tests: `tests/battle/pickup_test.gd::test_pickup_reads_its_level_s_row_and_a_column_drawn`,
`tests/battle/pickup_test.gd::test_pickup_s_column_limits`,
`tests/battle/pickup_test.gd::test_pickup_reads_its_place_s_table`,
`tests/battle/pickup_test.gd::test_pickup_finds_one_in_ten_on_an_empty_hand`,
`tests/battle/pickup_test.gd::test_pickup_comes_with_a_battle_won_only`

Why: as the reference's tables; its "grass" also counts plain ground
outdoors (where a Pokémon can fly), which the engine's places don't say,
so plain ground reads the common table.
### ABL-121 Disguise keeps a move's blow off its holder in form 0, and is busted

Its banner, an eighth of its HP lost (with no move), "Its disguise served
it as a decoy!", then form 1 and "…'s disguise was busted!"; no critical
hit's nor effectiveness' words, and nothing more of the move on it (its
added effect, a recoil). Its species needs a form 1; a mold breaker's
move goes through.

- **Given** a foe of Disguise in form 0, **when** Thunder Shock hits it,
  **then** its banner, its words, form 1 and the busted words; an eighth
  of its HP lost; no "super effective"; its types form 1's.
- **Given** a busted Disguise, **when** hit again, **then** the blow
  lands.
- **Given** Growl, **when** used on it, **then** its Attack lowered.
- **Given** Ember of a sure burn, then Double-Edge, **when** each hits a
  Disguise in form 0, **then** no burn and no recoil.
- **Given** a Mold Breaker, or a holder of one form, **when** it hits,
  **then** the blow lands.

Tests: `tests/battle/form_abilities_test.gd::test_disguise_keeps_a_blow_off_and_is_busted`,
`tests/battle/form_abilities_test.gd::test_a_busted_disguise_takes_the_next_blow`,
`tests/battle/form_abilities_test.gd::test_disguise_lets_a_status_move_through`,
`tests/battle/form_abilities_test.gd::test_nothing_comes_after_a_blow_kept_off`,
`tests/battle/form_abilities_test.gd::test_disguise_does_not_hold_against_a_mold_breaker`,
`tests/battle/form_abilities_test.gd::test_disguise_needs_its_species_second_form`

### ABL-122 A busted Disguise is back in form 0 as it faints

- **Given** a busted Disguise at 1 HP, **when** it faints, **then** form 0.

Tests: `tests/battle/form_abilities_test.gd::test_a_busted_disguise_is_back_in_form_0_as_it_faints`

### ABL-123 Stance Change takes Blade for a move of some power, Shield for King's Shield

As its holder tries a move of its own choosing: a move of some power (as
played on its first target) turns it to form 0 (Blade), King's Shield to
form 1 (Shield); its banner, the new form, then "Changed to Blade Forme!"
or "Changed to Shield Forme!", before "used". Nothing in the form it
already has, nor for a move of no power.

- **Given** Stance Change in form 1, **when** it uses Tackle, **then** its
  banner, form 0 and the Blade words, before "used"; a foe's, the same.
- **Given** Stance Change in form 0, **when** it uses King's Shield,
  **then** form 1 and the Shield words.
- **Given** form 0 and Tackle, or form 1 and Splash, **then** nothing.

Tests: `tests/battle/form_abilities_test.gd::test_stance_change_takes_blade_for_a_damaging_move`,
`tests/battle/form_abilities_test.gd::test_stance_change_takes_shield_for_king_s_shield`,
`tests/battle/form_abilities_test.gd::test_stance_change_stays_as_it_is_otherwise`,
`tests/battle/form_abilities_test.gd::test_a_foe_s_stance_change_says_the_same`

Why: as the reference's, a Pokémon enters in its own form, and Studio's
form 0 is Blade, so an Aegislash never set enters as Blade; the main
games always enter in Shield, with no two wikis to settle it.
### ABL-118 Pressure says so as its holder comes in, and each move of a foe costs 1 PP more

Its banner, then "… is exerting its pressure!"; while a foe standing on
the field has Pressure, any move of its Pokémon costs 2 PP, down to 0.

- **Given** a foe of Pressure, **when** it comes in, **then** its banner
  and its words; **when** its holder leaves, **then** nothing.
- **Given** a foe of Pressure, **when** Tackle is used against it,
  **then** 2 PP spent; its own Tackle, 1.
- **Given** the Pressure holder fainted, **when** a move is used, **then**
  1 PP; with 1 PP left, **then** 0.

Tests: `tests/battle/presence_abilities_test.gd::test_pressure_shows_its_banner_and_words_as_its_holder_comes_in`,
`tests/battle/presence_abilities_test.gd::test_pressure_says_nothing_as_its_holder_leaves`,
`tests/battle/presence_abilities_test.gd::test_pressure_makes_a_foe_s_move_cost_2_pp`,
`tests/battle/presence_abilities_test.gd::test_pressure_counts_only_a_foe_standing_on_the_field`,
`tests/battle/presence_abilities_test.gd::test_a_last_pp_spent_under_pressure_leaves_none`

Why: as the reference's, any move of a foe costs the PP more; the main
games count it only on a move aimed at the holder, with no two wikis to
settle it.

### ABL-119 Download raises Attack or Special Attack as its holder comes in, by a foe's defenses

A foe standing is drawn; its banner, then Attack +1 if that foe's Defense
is lower than its Special Defense, else Special Attack +1.

- **Given** a foe of lowered Defense, **when** Download comes in, **then**
  its banner and Attack +1.
- **Given** a foe of equal or higher Defense, **when** Download comes in,
  **then** Special Attack +1.

Tests: `tests/battle/presence_abilities_test.gd::test_download_raises_attack_against_the_lower_defense`,
`tests/battle/presence_abilities_test.gd::test_download_raises_special_attack_otherwise`

Why: as the reference's, one foe drawn; the main games add up every
foe's defenses, with no two wikis to settle it.

### ABL-120 Forewarn names a foe's strongest move as its holder comes in

Each foe's strongest move by its power, the strongest of them, a tie
drawn: its banner, then "It was alerted to …'s …!"; nothing when that
power is 0.

- **Given** a foe of Tackle, Double-Edge and Water Gun, **when** Forewarn
  comes in, **then** its banner, then Double-Edge named with its foe.
- **Given** a foe of Splash and Thunder Wave, **when** Forewarn comes in,
  **then** nothing.
- **Given** a foe of Forewarn, **when** it comes in, **then** the
  player's move named.
- **Given** two foes, one of Tackle, one of Double-Edge, **when** Forewarn
  comes in, whatever the draw, **then** Double-Edge and its foe named.

Tests: `tests/battle/presence_abilities_test.gd::test_forewarn_names_the_foe_s_strongest_move`,
`tests/battle/presence_abilities_test.gd::test_forewarn_says_nothing_against_moves_of_no_power`,
`tests/battle/presence_abilities_test.gd::test_a_foe_s_forewarn_names_the_player_s_move`,
`tests/battle/presence_abilities_test.gd::test_forewarn_names_the_strongest_move_whatever_the_draw`,
`tests/battle/presence_abilities_test.gd::test_forewarn_names_the_foe_of_the_strongest_move_in_a_double`

Why: as the reference's, by the move's power alone; the main games
weigh a one-hit KO move at 150 and a counter at 120, with no two wikis
to settle it.
## Silent factors

### ABL-113 Defeatist halves its holder's moves below half its max HP

As the reference, no banner.

- **Given** a Defeatist holder at half its max HP, **when** its move's
  power is counted, **then** × 1; a HP lower, × 0.5; the foe's, × 1.

Tests: `tests/battle/silent_factors_test.gd::test_defeatist_halves_its_moves_below_half_its_max_hp`,
`tests/battle/silent_factors_test.gd::test_each_row_is_its_own_ability_s_alone`

### ABL-114 Rivalry strengthens its holder's moves on its gender by a quarter and weakens them on the other

- **Given** a Rivalry holder, **when** its move's power is counted on a
  target of its gender, **then** × 1.25; of the other, × 0.75; either
  genderless, × 1; the foe's move, × 1.

Tests: `tests/battle/silent_factors_test.gd::test_rivalry_strengthens_on_its_gender_and_weakens_on_the_other`

### ABL-115 Slow Start halves its holder's Attack and Speed for its first 4 turns on the field

As the reference: the turns are counted from the one it comes in on
(none for that turn), again each time it comes back; nothing said.

- **Given** a Slow Start holder from the battle's start, **when** its
  Attack and Speed are read before the first turn and on turns 1 to 4,
  **then** × 0.5; turn 5 on, × 1; its Defense, × 1.
- **Given** it switched out and back, **then** × 0.5 again.
- **Given** a Slow Start holder, **when** its Slash hits, **then** about
  half the damage.

Tests: `tests/battle/silent_factors_test.gd::test_slow_start_halves_attack_and_speed_for_its_first_4_turns`,
`tests/battle/silent_factors_test.gd::test_slow_start_starts_again_as_its_holder_comes_back`,
`tests/battle/silent_factors_test.gd::test_a_slow_start_holder_hits_softer`

### ABL-116 Wonder Skin halves a status move's chance of reaching its holder

As the reference, unless the move's user breaks the mold; a move that
cannot miss is not asked.

- **Given** a foe of Wonder Skin, **when** Thunder Wave's chance is
  counted, **then** 45; its own Thunder Wave, 90; Slash, its accuracy;
  from a Mold Breaker, 90.

Tests: `tests/battle/silent_factors_test.gd::test_wonder_skin_halves_a_status_move_s_chance_on_its_holder`

Why: as the reference's, half the chance; the main games set it to 50,
with no two wikis to settle it.

### ABL-117 Merciless always lands a critical hit on a poisoned target

- **Given** a Merciless holder, **when** its Tackle hits a poisoned or
  badly poisoned foe, **then** a critical hit; burned or healthy, none;
  the foe's Tackle on it poisoned, none.

Tests: `tests/battle/silent_factors_test.gd::test_merciless_always_lands_a_critical_hit_on_a_poisoned_target`,
`tests/battle/silent_factors_test.gd::test_each_row_is_its_own_ability_s_alone`

## Forms

### ABL-058 A battler can change form in battle; its Pokémon keeps its own

The form's types, stats but HP, and weight; a level's refresh keeps
them. A Pokémon already in another form comes in with it.

- **Given** a wild Schoolmon turned to form 1, **when** the battle's party
  is written back, **then** its Pokémon is still in form 0.

Tests: `tests/battle/schooling_test.gd::test_a_battler_changes_form_its_pokemon_keeping_its_own`

### ABL-059 Schooling forms a school as its Pokémon comes in, from level 20

Its banner, the new form, "… formed a school!"; below level 20, nothing.

- **Given** a wild level-20 Schoolmon, **when** the battle starts,
  **then** "The wild Schoolmon formed a school!".

Tests: `tests/battle/schooling_test.gd::test_schooling_forms_a_school_on_entering_from_level_20`

Why: the reference asks for two lines that Studio's texts don't have;
the engine says Studio's own schooling lines.

### ABL-060 Schooling stops below a quarter of the max HP at the end of the turn, and forms again above

"… stopped schooling!"; a quarter exactly keeps the school.

- **Given** a school at 24 of 100 HP, **when** the turn ends, **then** form
  0 and "stopped schooling!".

Tests: `tests/battle/schooling_test.gd::test_schooling_stops_under_a_quarter_of_its_hp_at_the_end_of_turn`

### ABL-061 A school ends silently as its Pokémon leaves, and forms again as it comes back

- **Given** a school switched out, **when** the turn is played, **then**
  form 0 with no words; switched back in, formed again.

Tests: `tests/battle/schooling_test.gd::test_schooling_ends_silently_leaving_the_field`,
`tests/battle/schooling_test.gd::test_a_switch_in_battle_ends_the_school_and_brings_it_back`

### ABL-062 Battle Bond takes form 1 once its Pokémon's move knocks a foe out and the battle goes on

Its banner and the form, no words; nothing when its species has no form
1, on the blow that ends the battle, or in form 1 already.

- **Given** a trainer's two Pokémon, **when** Battle Bond's Tackle knocks
  the first out, **then** after the faint, its banner and form 1.

Tests: `tests/battle/abilities_traced_test.gd::test_battle_bond_takes_form_1_once_its_move_knocked_a_foe_out`,
`tests/battle/abilities_traced_test.gd::test_battle_bond_needs_its_species_to_have_a_form_1`,
`tests/battle/abilities_traced_test.gd::test_battle_bond_does_nothing_on_the_blow_that_ends_the_battle`,
`tests/battle/abilities_traced_test.gd::test_battle_bond_in_form_1_shows_nothing_on_another_knock_out`

### ABL-063 Battle Bond does nothing when its Pokémon falls by its own blow, or for another's knock-out

- **Given** a blow knocking out both Battle Bond's Pokémon and the foe,
  **when** it lands, **then** form 0.

Tests: `tests/battle/abilities_traced_test.gd::test_battle_bond_does_nothing_knocked_out_itself_by_its_blow`,
`tests/battle/abilities_traced_test.gd::test_battle_bond_does_nothing_for_another_s_knock_out`

### ABL-064 Battle Bond's form stays as its Pokémon leaves standing; knocked out, form 0 for the rest of the battle

Knocked out by a blow, at once; otherwise once it is replaced.

- **Given** Battle Bond in form 1, **when** it is switched out, **then**
  form 1 kept; knocked out, form 0, and no form 1 again.

Tests: `tests/battle/abilities_traced_test.gd::test_battle_bond_keeps_its_form_as_it_leaves_standing`,
`tests/battle/abilities_traced_test.gd::test_battle_bond_knocked_out_in_form_1_is_back_in_form_0_for_good`,
`tests/battle/abilities_traced_test.gd::test_battle_bond_knocked_out_otherwise_is_back_in_form_0_once_replaced`

## Primal weathers

### ABL-078 Desolate Land, Primordial Sea and Delta Stream bring their weather for good as their Pokémon comes in

Extremely harsh sunlight, heavy rain, strong winds
([Weather and terrain](weather-and-terrain.md)), with the ability's
banner and the weather's words.

- **Given** a Pokémon with Desolate Land, **when** the battle starts,
  **then** its banner, "The sunlight turned extremely harsh!", and the
  weather still on after eight turns.
- **Given** its weather on already, **when** another Pokémon takes the
  ability, **then** nothing is shown or said.

Tests: `tests/battle/primal_weather_test.gd::test_each_brings_its_weather_for_good_with_its_banner_and_words`,
`tests/battle/primal_weather_test.gd::test_its_weather_on_already_it_says_nothing`

### ABL-079 Its weather ends as its Pokémon leaves, faints or loses the ability

With the weather's words ("The harsh sunlight faded."); a faint, by a
blow or not, says them after its fainting words, as the reference's.

- **Given** a Pokémon with Desolate Land, **when** it is switched out,
  **then** the harsh sunlight fades.
- **Given** a foe with Primordial Sea, **when** it faints, **then** "The
  heavy rain has lifted!" after its fainting words.

Tests: `tests/battle/primal_weather_test.gd::test_its_weather_ends_as_its_holder_leaves`,
`tests/battle/primal_weather_test.gd::test_its_weather_ends_after_its_holder_s_fainting_words_whatever_felled_it`,
`tests/battle/primal_weather_test.gd::test_its_weather_ends_as_its_holder_loses_the_ability`

### ABL-080 Another Pokémon with the same ability keeps the weather; else the fastest with another primal ability brings its own

The speed in battle, stages and abilities included; a tie goes to the
first on the field.

- **Given** two Pokémon with Desolate Land, **when** one faints, **then**
  the sunlight stays, unsaid.
- **Given** heavy rain, Desolate Land and a faster Delta Stream on the
  field, **when** the Primordial Sea Pokémon faints, **then** Delta
  Stream's banner and the strong winds, not the rain's end.

Tests: `tests/battle/primal_weather_test.gd::test_another_holder_of_the_same_ability_keeps_it_silently`,
`tests/battle/primal_weather_test.gd::test_the_fastest_holder_of_another_primal_ability_brings_its_own`

## Honey Gather

### ABL-065 After a battle won, a Pokémon with Honey Gather holding nothing may find Honey: half its level in a hundred

Not after a battle lost.

- **Given** a level-50 Pokémon with Honey Gather, **when** the battle is
  won, **then** Honey on a draw under 25 of 100.

Tests: `tests/battle/honey_gather_test.gd::test_honey_gather_keeps_honey_below_half_its_level_in_a_hundred`,
`tests/battle/honey_gather_test.gd::test_honey_comes_with_a_won_battle_not_a_lost_one`

### ABL-066 Honey Gather reads the Pokémon's own ability; holding an item, nothing is drawn; an egg draws and finds none

- **Given** a battler whose ability became Honey Gather in battle, **when**
  the Honey is drawn, **then** none for it.

Tests: `tests/battle/honey_gather_test.gd::test_honey_gather_draws_nothing_holding_an_item_or_without_the_ability`,
`tests/battle/honey_gather_test.gd::test_honey_gather_reads_the_pokemon_s_own_ability`,
`tests/battle/honey_gather_test.gd::test_an_egg_draws_but_finds_no_honey`

## Auras and Victory Star

### ABL-082 Dark Aura, Fairy Aura and Aura Break show their banner and words as their Pokémon comes in

- **Given** a Pokémon with Fairy Aura, **when** the battle starts,
  **then** its banner, then "{pokemon} is radiating a fairy aura!"; a wild
  one, the wild line.
- **Given** Dark Aura beside the Pokémon in a double, **when** another
  Pokémon is switched in beside it, **then** no banner nor words.

Why: the reference says Fairy Aura's wild line (19:1205) of any holder;
its line is 19:1204, as Dark Aura's is 19:1201.

Tests: `tests/battle/auras_test.gd::test_each_aura_shows_its_banner_and_words_as_its_holder_comes_in`,
`tests/battle/auras_test.gd::test_an_aura_says_nothing_as_its_partner_comes_in`

### ABL-083 Each aura asked strengthens a Dark move's power by 1.33 while Dark Aura is in the battle, a Fairy move's while Fairy Aura is

An aura is asked about a move of its holder, on its holder, or of or on
their allies on the field (ABL-081). Each one asked multiplies, an aura
of the other kind too: two holders asked, × 1.33 twice.

- **Given** Dark Aura, **when** its Pokémon's Dark move, or the foe's on
  it, is weighed, **then** its power × 1.33; Tackle, × 1.
- **Given** Dark Aura beside the Pokémon, **when** its Dark move is
  weighed, **then** × 1.33; two holders, × 1.33².

Why: as the reference's. The main games are believed to strengthen once
whatever the holders; Poképédia does not say, and Bulbapedia and the
fandom are unreachable.

Tests: `tests/battle/auras_test.gd::test_an_aura_strengthens_its_type_by_a_third_whoever_holds_it_on_the_field`,
`tests/battle/auras_test.gd::test_an_ally_s_aura_strengthens_its_partner_s_move`,
`tests/battle/auras_test.gd::test_two_holders_on_the_field_strengthen_twice_as_the_reference`

### ABL-084 Aura Break anywhere in the battle turns an aura's strength to 0.75

Any Pokémon of either side, on the field or on the bench, with Aura
Break; an aura on the bench counts as in the battle, but strengthens
only through a holder asked. Aura Break alone does nothing.

- **Given** Fairy Aura and a foe's Aura Break, **when** a Fairy move is
  weighed, **then** × 0.75; a Dark move, × 1.
- **Given** Dark Aura on the bench only, **when** a Dark move is weighed,
  **then** × 1; with Aura Break on the field, × 0.75.

Why: as the reference's, which reads every Pokémon of the battle; the
main games are believed to read the field only. No two wikis settle it.

Tests: `tests/battle/auras_test.gd::test_aura_break_anywhere_weakens_an_aura_s_type_and_alone_does_nothing`,
`tests/battle/auras_test.gd::test_an_aura_on_the_bench_counts_only_through_a_holder_on_the_field`

### ABL-085 Victory Star makes the moves of its Pokémon and its allies 1.1 times as accurate

- **Given** Victory Star beside the Pokémon, **when** it or its partner
  aims at a foe, **then** the chance × 1.1; the foe's, × 1.

Tests: `tests/battle/auras_test.gd::test_victory_star_raises_its_side_s_accuracy_by_a_tenth`

## Allies' guards: Battery, Friend Guard, Flower Veil, Queenly Majesty

### ABL-128 Battery strengthens its allies' special moves, 1.3 times the Special Attack

It reaches allies; its holder's own moves and a foe's, on the holder or
its ally, are left alone, and so are physical moves.

- **Given** Battery and its ally in a double, **when** the ally's Water
  Gun is reckoned, **then** its Special Attack ×1.3; its Tackle, ×1.
- **Given** the same, **when** the holder's Water Gun, or a foe's Water
  Gun on the holder or its ally, is reckoned, **then** ×1.

Tests: `tests/battle/ally_abilities_test.gd::test_battery_strengthens_an_ally_s_special_move`,
`tests/battle/ally_abilities_test.gd::test_battery_leaves_its_holder_s_and_a_foe_s_moves_alone`

Why: Better than the reference: its test to leave the holder out never
holds (a holder is always on its own side), so it strengthens every
special move it is asked about, its holder's and a foe's aimed at its
side too; a slip, Battery being meant for its allies' moves.

### ABL-129 Friend Guard weakens the moves on its side to ×0.75 power, its holder too

It reaches allies; a mold breaker's move goes through.

- **Given** Friend Guard and its ally in a double, **when** a foe's move
  on the ally or on the holder is reckoned, **then** ×0.75 power; the
  ally's on a foe, ×1.
- **Given** a foe with Mold Breaker, **when** its move on the ally is
  reckoned, **then** ×1.

Tests: `tests/battle/ally_abilities_test.gd::test_friend_guard_weakens_the_moves_on_its_side_its_holder_too`,
`tests/battle/ally_abilities_test.gd::test_friend_guard_does_not_hold_against_a_mold_breaker`

Why: as the reference's, it guards its holder too; the main games guard
only its allies, with no two wikis to settle it.

### ABL-130 Flower Veil keeps another's stat drops and statuses off its side's Grass Pokémon

It reaches allies. A stat lowered: its banner, then "{pokemon}'s stats
were not lowered!", its own move's drop too (Close Combat). A status
(confusion and flinching too) given by another: its banner, then
"{pokemon} surrounded itself with a veil of petals!". Both name the
holder, as the reference's. Nothing with no launcher (Sticky Web), nor
against a mold breaker; a status it gives itself (Rest) goes through.

- **Given** a Grass ally of Flower Veil, **when** a foe lowers its
  Attack, or its own Close Combat its Defense, **then** kept, with the
  banner and words naming the holder.
- **Given** the holder, not Grass, a Grass foe, or no launcher, **when**
  a stat is lowered, **then** lowered.
- **Given** a Grass ally, **when** a foe paralyzes or confuses it,
  **then** kept, with the banner and the veil words; the holder, not
  Grass, is paralyzed.
- **Given** a Grass ally, **when** it puts itself to sleep, or a status
  comes with no launcher, **then** given.
- **Given** a foe with Mold Breaker, **when** it lowers a stat or gives a
  status, **then** done.

Tests: `tests/battle/ally_abilities_test.gd::test_flower_veil_keeps_a_grass_pokemon_s_stats_from_being_lowered`,
`tests/battle/ally_abilities_test.gd::test_flower_veil_lets_a_stat_be_lowered_otherwise`,
`tests/battle/ally_abilities_test.gd::test_flower_veil_keeps_a_status_off_a_grass_pokemon`,
`tests/battle/ally_abilities_test.gd::test_flower_veil_lets_a_pokemon_give_itself_a_status_or_none_given`,
`tests/battle/ally_abilities_test.gd::test_flower_veil_does_not_hold_against_a_mold_breaker`

Why: Better than the reference: its banner is its holder's, as every
ability's in the engine; the reference shows the guarded Pokémon's own
ability instead, a slip.

### ABL-131 Queenly Majesty and Dazzling keep a move of priority 1 or more off their holder

A move Protect would stop, of priority 1 or more as its user's effects
make it (Prankster), aimed at the holder: its banner, then "{pokemon}
cannot use {move}!" naming the user, and the move fails on it. It does
not reach allies; the holder's own such move on an ally is kept off too,
as the reference's. A mold breaker's move goes through.

- **Given** Queenly Majesty, **when** a foe uses Aqua Jet on it, **then**
  its HP whole, its banner, then the words.
- **Given** Dazzling, **when** a foe's Tackle, Quick Attack (not one
  Protect stops) or a Tackle Protect stops is aimed at it, or its own Aqua
  Jet at a foe, **then** it goes on.
- **Given** a Prankster foe's Growl that Protect stops, **when** aimed at
  Queenly Majesty, **then** kept off; the holder's own, not.
- **Given** Queenly Majesty's ally, **when** a foe's Aqua Jet is aimed at
  it, **then** it goes on; the holder's own Aqua Jet on it is kept off; a
  Mold Breaker's on the holder goes on.

Tests: `tests/battle/ally_abilities_test.gd::test_queenly_majesty_keeps_a_foe_s_priority_move_off_its_holder`,
`tests/battle/ally_abilities_test.gd::test_queenly_majesty_lets_other_moves_through`,
`tests/battle/ally_abilities_test.gd::test_queenly_majesty_reads_the_priority_its_user_s_effects_give`,
`tests/battle/ally_abilities_test.gd::test_queenly_majesty_does_not_reach_allies_nor_hold_against_a_mold_breaker`

Why: as the reference's, it guards only its holder; the main games guard
its allies too, with no two wikis to settle it.

## Shadow Tag

### ABL-132 Shadow Tag keeps a foe from switching out or running away while its holder stands on the field

Switching: its banner, then "{pokemon}'s {ability} prevents switching!"
naming the holder; running: its banner, then "{pokemon} can't escape!",
Arena Trap's words. The player chooses again. A Ghost, or a foe holding
Shadow Tag too, gets away; an ally is not held.

- **Given** a wild foe with Shadow Tag, **when** the player switches,
  **then** its banner and the words naming the foe and Shadow Tag, and
  nothing chosen.
- **Given** the same, **when** the player chooses Run, **then** its
  banner and "… can't escape!", and the battle goes on.
- **Given** a Ghost, or a Pokémon with Shadow Tag, **when** it runs from
  a Shadow Tag foe, **then** it gets away.
- **Given** Shadow Tag's holder fainted or off the field, or its ally,
  **then** nothing held.

Tests: `tests/battle/shadow_tag_test.gd::test_shadow_tag_keeps_a_foe_from_switching_out_its_holder_named`,
`tests/battle/shadow_tag_test.gd::test_shadow_tag_keeps_a_foe_from_running_away_as_arena_trap`,
`tests/battle/shadow_tag_test.gd::test_shadow_tag_lets_a_ghost_or_another_holder_go`,
`tests/battle/shadow_tag_test.gd::test_shadow_tag_holds_only_a_foe_while_on_the_field_and_standing`

Why: Better than the reference: it keeps a foe from running away too, as
the engine's Arena Trap does (RCT-035); the reference only keeps it from
switching out, so a wild Shadow Tag Pokémon could be fled.

## Illusion

### ABL-133 Illusion shows its holder as the last of its trainer's party standing as it comes out

Its name, gender, picture, cry and ball are that Pokémon's; its types,
stats and moves stay its own. The look is shown before the words sending
it out, which name the illusion; the bar shows its name and gender as
each look was made. Only its own trainer's party counts.

- **Given** an Illusion holder first in a party of three, **when** it is
  sent out, **then** it shows the third: its name, gender and ball, its
  look before it is sent out, "Go!" naming it; its types its own.
- **Given** the same, **when** its trainer's words and its bar are read,
  **then** the illusion's species, name and gender, still so from the
  look kept once it wore off.
- **Given** the last one another trainer's, **then** no illusion.

Tests: `tests/battle/illusion_test.gd::test_illusion_shows_the_last_of_its_party_as_it_comes_out`,
`tests/battle/illusion_test.gd::test_a_trainer_s_words_and_its_bar_show_the_illusion`,
`tests/battle/illusion_test.gd::test_illusion_reads_its_own_trainer_s_party_only`

### ABL-134 Illusion takes none when its holder is the last standing or the last is on the field

An egg is passed over. As a battle starts, the Pokémon sent together are
placed before any is sent, so each sees the others out.

- **Given** an Illusion holder alone, or with its last fainted, or a
  Pokémon without Illusion, **when** sent out, **then** no illusion.
- **Given** a double, the holder and the last sent together, **then** no
  illusion.
- **Given** an egg last, **then** the one before it.

Tests: `tests/battle/illusion_test.gd::test_illusion_takes_none_when_its_holder_is_the_last_standing`,
`tests/battle/illusion_test.gd::test_illusion_takes_none_with_its_last_out_beside_it`,
`tests/battle/illusion_test.gd::test_illusion_passes_over_an_egg`

Why: Better than the reference: the reference gives every Illusion holder
its illusion as the battle starts and, coming out later with none to
take, keeps that first one, even a Pokémon fainted since; here it is
taken afresh each time it comes out.

### ABL-135 Illusion wears off as a move of another hurts its holder, as it leaves, and as its ability changes

Hurt by another's move and standing: its banner, its own look, then
"{pokemon}'s illusion wore off!" naming it. Leaving the field or fainting:
its own look, unsaid. Its ability changed: the new ability's banner, its
own look, then the words, as the reference's. Its own move, or damage
with no move, leaves it.

- **Given** an Illusion holder, **when** a foe's Tackle hits it, **then**
  the banner, its own look and the words naming it.
- **Given** its own move, or no move, **then** the illusion stays.
- **Given** it is switched out, **then** its own look, no words; sent back,
  the illusion again.
- **Given** its ability changed to Simple, **then** Simple's banner, its
  own look and the words; with no illusion, no words.
- **Given** an ability given by a move (Entrainment) or swapped (Skill
  Swap), **then** the words come after the move's.

Tests: `tests/battle/illusion_test.gd::test_a_foe_s_move_breaks_the_illusion`,
`tests/battle/illusion_test.gd::test_the_illusion_holds_against_its_own_move_or_no_move`,
`tests/battle/illusion_test.gd::test_leaving_the_field_drops_it_unsaid_and_coming_back_takes_it_again`,
`tests/battle/illusion_test.gd::test_an_ability_change_breaks_the_illusion`,
`tests/battle/illusion_test.gd::test_an_ability_given_or_swapped_by_a_move_breaks_the_illusion`

### ABL-136 Transform on a disguised Pokémon copies the illusion's look and the holder's types and stats

The copy shows the illusion's species, form and gender; its types, stats
and moves are the holder's, as the reference's.

- **Given** a foe disguised by Illusion, **when** Transform copies it,
  **then** the copy shows the illusion, female as it is, with the holder's
  Normal type and its own name.

Tests: `tests/battle/illusion_test.gd::test_transform_copies_a_disguised_target_s_look_and_its_holder_s_types`

Why: as the reference's; with Poképédia the only readable wiki, no two
wikis to say a copy takes the holder's own look.

## The turn's abilities: Stall, Analytic, Triage, Truant, Skill Link

### ABL-137 A Stall holder's move goes after the others in its priority

A move's priority and Quick Claw still come first; two holders go by
speed, as the reference's.

- **Given** a faster Stall holder and a slower foe using Tackle, **when**
  the turn plays, **then** the foe moves first.
- **Given** a slower Stall holder using Quick Attack against a faster
  foe's Tackle, **then** the holder moves first; **given** two holders,
  **then** the faster first.
- **Given** a Stall holder's move that Quick Claw lets go first, **then**
  it goes before the others in its priority; its running is not a move.

Tests: `tests/battle/turn_abilities_test.gd::test_a_faster_stall_holder_moves_after_a_slower_foe`,
`tests/battle/turn_abilities_test.gd::test_stall_keeps_the_priority_and_two_holders_go_by_speed`,
`tests/battle/turn_abilities_test.gd::test_a_stall_holder_let_go_first_by_quick_claw_goes_first`

### ABL-138 Analytic gives ×1.3 power to its holder's move when it moves last

Last of the Pokémon standing this turn by their order (`attack_order`),
as the reference's; a Pokémon that has not moved this turn has none.

- **Given** an Analytic holder moving after its foe, **when** it hits,
  **then** its power is ×1.3; moving before a standing one, or with no
  place in the order, ×1; a fainted one after it does not count.
- **Given** the same holder against a faster or a slower foe, **then** it
  deals more damage to the faster.

Tests: `tests/battle/turn_abilities_test.gd::test_analytic_strengthens_its_holder_s_move_when_it_moves_last`,
`tests/battle/turn_abilities_test.gd::test_analytic_s_holder_hits_harder_moving_after_its_foe`

### ABL-139 Triage gives its holder's healing moves +3 priority

A move flagged `heal` (Recover, Giga Drain), as the reference's.

- **Given** a Triage holder, **when** the priority of its Recover or Giga
  Drain is asked, **then** +3; its Tackle's, 0; another's Recover, its
  own.

Tests: `tests/battle/turn_abilities_test.gd::test_triage_gives_its_holder_s_healing_moves_three_more_priority`

### ABL-140 A Truant holder loafs around every other move it tries

"{pokemon} is loafing around!" (19:445), its move lost; the count kept
from one attempt to the next and started afresh as it switches out, as
the reference's.

- **Given** a Truant holder, **when** three turns play, **then** it moves
  in the first and third and loafs in the second, its name said.
- **Given** a Truant holder that tried a move, **when** it switches out,
  **then** its next move goes; another Pokémon's move is never stopped.

Tests: `tests/battle/turn_abilities_test.gd::test_truant_loafs_every_other_move`,
`tests/battle/turn_abilities_test.gd::test_truant_starts_afresh_on_a_switch_and_minds_only_its_holder`

Why: as the reference's, counted on attempts; the main games count the
turns, but with Poképédia the only readable wiki, no two wikis to say so.

### ABL-141 Skill Link gives a multi-hit move its most blows

The most of the battle config's `multi_hit_counts` (5 in the main games'),
as the reference's; a two-blow move keeps its two (Double Kick).

- **Given** a Skill Link holder using Double Slap, **when** it hits,
  **then** it hits the most times of the config's counts.
- **Given** it uses Double Kick, **then** twice.

Tests: `tests/battle/turn_abilities_test.gd::test_skill_link_gives_a_multi_hit_move_its_most_blows`,
`tests/battle/turn_abilities_test.gd::test_skill_link_leaves_a_two_blow_move_at_two`

## Magic Bounce and Dancer

### ABL-142 Magic Bounce sends a status move back as Magic Coat, its banner shown

A `reflectable` status move reaching its holder, once its accuracy, its
immunity and Protect are tested, is played by its holder on its user,
once; a Mold Breaker user goes past it; hazards land on their user's
side, as the reference's.

- **Given** a Magic Bounce holder, **when** a foe uses Leer on it,
  **then** its banner shows after the foe's words and the foe's Defense
  falls, not its own.
- **Given** the user breaks the mold, **then** nothing is sent back.
- **Given** Spikes thrown at it, **then** they land on the thrower's side;
  **given** both hold it, **then** the move is sent back once.

Tests: `tests/battle/magic_bounce_test.gd::test_magic_bounce_sends_a_status_move_back_its_banner_shown`,
`tests/battle/magic_bounce_test.gd::test_a_mold_breaker_goes_past_magic_bounce`,
`tests/battle/magic_bounce_test.gd::test_magic_bounce_sends_back_only_a_move_reaching_its_holder`,
`tests/battle/magic_bounce_test.gd::test_spikes_bounced_land_on_their_user_s_side`,
`tests/battle/magic_bounce_test.gd::test_a_move_bounced_is_not_bounced_again`

### ABL-143 A Dancer holder dances a dance another Pokémon used

After an action's move flagged `dance`, each other holder on the field,
slowest first, its banner shown, plays it as its own move: no PP spent,
nothing kept in its history. One out of reach (Fly) or flinching does
not; none after a move stolen (Snatch). A dance aimed by an ally goes at
its target, by a foe at that foe; a dance on its user, on the holder. In
an Assault Vest, it dances a status dance; Petal Dance danced does not
rampage. As the reference's.

- **Given** a Dancer holder, **when** a foe uses Quiver Dance, **then**
  the holder's banner shows and its Special Attack rises too, its history
  only its own move.
- **Given** a foe's Feather Dance at it, **then** it dances it back at the
  foe.
- **Given** two holders, **when** an ally uses Feather Dance at a foe,
  **then** the slower dances first: the ally holder at that foe, the foe
  holder at the ally; an ally's Quiver Dance is danced on the holder.
- **Given** the holder out of reach or flinching, fainted by an earlier
  holder's dance, the dance its own, a move not flagged `dance`, or a move
  stolen, **then** it does not dance.
- **Given** the holder in an Assault Vest, **then** it dances Quiver Dance;
  choosing it, still refused.
- **Given** a foe's Fiery Dance in a turn, **then** the holder dances it
  back, after the battle script's `after_attack`, the acting one while it
  does (its blows kept, its foe's friendship lost as by its blow).
- **Given** a foe asleep choosing Quiver Dance, **then** the holder still
  dances it.
- **Given** a foe's Petal Dance, **then** the holder dances it without
  rampaging, and a stopped dance leaves its own rampage; its own Petal
  Dance rampages.

Tests: `tests/battle/dancer_test.gd::test_a_dancer_dances_a_foe_s_dance_on_itself_its_history_kept`,
`tests/battle/dancer_test.gd::test_a_dance_aimed_at_the_dancer_by_a_foe_is_danced_back_at_it`,
`tests/battle/dancer_test.gd::test_an_ally_s_dance_is_danced_at_its_target_slowest_dancer_first`,
`tests/battle/dancer_test.gd::test_an_ally_s_dance_on_itself_is_danced_on_the_dancer`,
`tests/battle/dancer_test.gd::test_a_dancer_does_not_dance_its_own_dance`,
`tests/battle/dancer_test.gd::test_a_dancer_fainted_by_an_earlier_dancer_does_not_dance`,
`tests/battle/dancer_test.gd::test_a_dancer_out_of_reach_or_flinching_does_not_dance`,
`tests/battle/dancer_test.gd::test_no_dance_after_a_move_not_flagged_so_or_stolen`,
`tests/battle/dancer_test.gd::test_a_dancer_in_an_assault_vest_dances_a_status_dance`,
`tests/battle/dancer_test.gd::test_a_damaging_dance_is_danced_back_in_a_turn_by_the_acting_dancer`,
`tests/battle/dancer_test.gd::test_the_dancer_acts_and_holds_the_blows_while_it_dances`,
`tests/battle/dancer_test.gd::test_a_dance_is_danced_even_when_its_user_could_not_move`,
`tests/battle/dancer_test.gd::test_petal_dance_danced_does_not_rampage`,
`tests/battle/dancer_test.gd::test_the_dance_comes_after_the_battle_script_s_after_attack`,
`tests/battle/dancer_test.gd::test_a_dancer_s_own_petal_dance_still_rampages`

Why: as the reference's, a dance is danced even when its user could not
move or its dance failed; with Poképédia the only readable wiki, silent
on it, no two wikis to say otherwise.

## Klutz

### ABL-068 A Pokémon with Klutz holds its item but its effect does not work; suppressed, it works again

As the reference: every effect of its held item and every direct read of
it go without it (`active_item()` of `battler.gd`), until its ability is
suppressed.

- **Given** the player with Klutz holding Leftovers, **when** a turn
  ends, **then** no HP back; once its ability is suppressed, its
  Leftovers heal it; once the suppression is gone, no more.
- **Given** the player with Klutz holding Air Balloon, **when** its
  grounding is read, **then** grounded; once its ability is suppressed,
  lifted.
- **Given** a Flying type with Klutz holding Iron Ball, **when** its
  grounding is read, **then** not grounded; once its ability is
  suppressed, grounded.

Tests: `tests/battle/klutz_test.gd::test_its_item_s_effect_works_not_but_once_klutz_is_suppressed`,
`tests/battle/klutz_test.gd::test_a_direct_read_goes_without_it_too`

### ABL-069 A Klutz Pokémon's item can still be taken

As the reference: Thief takes it, as any held item.

- **Given** a foe with Klutz holding an item, **when** the player's
  Thief hits, **then** the item is stolen, its words said.

Tests: `tests/battle/klutz_test.gd::test_it_still_holds_it_thief_takes_it`

## One hook each

### ABL-102 Tangled Feet halves the chance of a move reaching its confused holder

As the reference, unless the move's user breaks the mold.

- **Given** a confused foe of Tangled Feet, **when** Thunder Wave's chance
  is counted, **then** half; not confused, the holder's own move, or from
  a Mold Breaker, as before.

Tests: `tests/battle/hook_abilities_test.gd::test_tangled_feet_halves_a_move_s_chance_on_its_confused_holder`

### ABL-103 No Guard, its user's or its target's, makes a move unable to miss

As the reference: the accuracy only; a target out of reach (Dig, Fly)
is still out of reach.

- **Given** No Guard on either side, **when** Thunder Wave's chance is
  counted, even at +6 evasion, **then** it cannot miss; with none, 90.

Tests: `tests/battle/hook_abilities_test.gd::test_no_guard_its_user_s_or_its_target_s_a_move_cannot_miss`

Why: as the reference's; the main games let No Guard reach a Pokémon out
of reach, with no two wikis to settle it.

### ABL-104 Unaware leaves the other's accuracy and evasion stages out

Its own stages still count; a mold breaker's count.

- **Given** an Unaware Pokémon, **when** its move is aimed at a foe at +2
  evasion, **then** 90; the foe's at +2 accuracy aimed at it, 90; its own
  +1 accuracy, 120; its own +1 evasion, 67.5; the foe of Mold Breaker's
  +2 accuracy, 150.

Tests: `tests/battle/hook_abilities_test.gd::test_unaware_leaves_the_other_s_accuracy_and_evasion_stages_out`

### ABL-105 Unaware leaves the other's attacking or defending stat's stages out, but on a critical hit

As the reference: its holder hit, the attacking stat's stages do not
count (Foul Play's too); its holder hitting, the defending stat's. On a
critical hit the reference's own rule stands: the attacker's raised stat
counts.

- **Given** a foe of Unaware, **when** a Slash at +2 or -2 Attack hits,
  **then** the damage at 0; from a Mold Breaker, more.
- **Given** an Unaware Pokémon, **when** its Slash hits a foe at +2 or -2
  Defense, **then** the damage at 0.
- **Given** a foe of Unaware, **when** a Slash at +2 Attack is a critical
  hit, **then** more than at 0.

Tests: `tests/battle/hook_abilities_test.gd::test_unaware_hit_the_attacker_s_attack_stages_do_not_count`,
`tests/battle/hook_abilities_test.gd::test_unaware_hitting_the_target_s_defense_stages_do_not_count`,
`tests/battle/hook_abilities_test.gd::test_unaware_on_a_critical_hit_the_raised_attack_counts`

Why: as the reference's; the main games leave the raised Attack out on a
critical hit too, with no two wikis to settle it.

### ABL-106 Serene Grace doubles the chance of its holder's moves' added effects

- **Given** a Serene Grace holder, **when** its move's added effect's
  chance is counted, **then** × 2; another ability, × 1.

Tests: `tests/battle/hook_abilities_test.gd::test_serene_grace_doubles_its_moves_added_effects_chance`

### ABL-107 Super Luck raises its holder's moves' critical stage by one

- **Given** a Super Luck holder, **when** its Tackle's critical stage is
  counted, **then** + 1; the foe's, or another ability's, + 0.

Tests: `tests/battle/hook_abilities_test.gd::test_super_luck_raises_its_moves_critical_stage_by_one`,
`tests/battle/hook_abilities_test.gd::test_serene_grace_doubles_its_moves_added_effects_chance`

### ABL-108 Simple doubles every change of its holder's stages, its banner shown

As the reference: its own moves', and one from no one; unless the
launcher breaks the mold.

- **Given** a Simple Pokémon, **when** a foe lowers its Attack by 1,
  **then** its banner, and -2; its own +2 Speed, +4 (to the bound); +1
  Defense from no one, +2; a Mold Breaker's -1, -1. Another's stages,
  unchanged.

Tests: `tests/battle/hook_abilities_test.gd::test_simple_doubles_every_change_of_its_stages_with_its_banner`

### ABL-109 Rock Head takes no recoil, Struggle's apart

- **Given** a Rock Head user, **when** Double-Edge hits, **then** no
  recoil and no words; without it, recoil.

Tests: `tests/battle/hook_abilities_test.gd::test_rock_head_takes_no_recoil`

### ABL-110 Light Metal halves its holder's weight, but for a mold breaker

- **Given** a Light Metal holder of 50 kg, **when** its weight is read,
  **then** 25 kg; for a mold breaker's move, 50 kg.

Tests: `tests/battle/hook_abilities_test.gd::test_light_metal_halves_its_weight_but_for_a_mold_breaker`

### ABL-111 Scrappy's Normal and Fighting moves hit a Ghost type as a neutral one

- **Given** a Scrappy user, **when** Normal or Fighting hits a Ghost and
  Rock type, **then** its Ghost type × 1, its other type as the types
  say; another user, × 0; a Ghost move, as the types say.
- **Given** a Scrappy user, **when** Tackle hits a Ghost type, **then**
  damage; without Scrappy, none.

Tests: `tests/battle/hook_abilities_test.gd::test_scrappy_s_normal_and_fighting_moves_hit_a_ghost`,
`tests/battle/hook_abilities_test.gd::test_a_scrappy_holder_s_damage_counts_a_ghost_as_neutral`,
`tests/battle/hook_abilities_test.gd::test_a_scrappy_tackle_hurts_a_ghost`

### ABL-112 Wonder Guard keeps off a damaging move that is not super effective, its banner shown

As the reference: status moves and Struggle go through, and a mold
breaker's move.

- **Given** a Grass foe of Wonder Guard, **when** Tackle is aimed at it,
  **then** its banner and no damage; Water Gun kept off; Flame Wheel,
  Thunder Wave, Struggle or a Mold Breaker's Tackle go through.
- **Given** a Grass foe of Wonder Guard, **when** Flame Wheel hits,
  **then** no banner and damage.

Tests: `tests/battle/hook_abilities_test.gd::test_wonder_guard_keeps_off_a_damaging_move_not_super_effective`,
`tests/battle/hook_abilities_test.gd::test_a_super_effective_move_goes_past_wonder_guard`

## Infiltrator

### ABL-070 Infiltrator goes past a doll with any of its holder's moves

The doll's test (BTL-136) does not meet a move of a Pokémon with
Infiltrator: its blow hurts the Pokémon behind the doll, and its status,
confusion, stat changes, Yawn, Leech Seed and Heal Block reach it, an added
effect too, with no doll's words.

- **Given** the player's Pokémon behind a doll, **when** a foe with
  Infiltrator uses Thunder Wave, **then** it is paralyzed.
- **Given** the same, **when** the foe uses Growl, **then** its Attack
  goes down one stage.
- **Given** the same, **when** the foe's Ember hits with its burn drawn,
  **then** it loses HP, the doll none, and is burned.

Tests: `tests/battle/infiltrator_test.gd::test_the_doll_s_test_meets_no_move_of_an_infiltrator`,
`tests/battle/infiltrator_test.gd::test_an_infiltrator_s_status_move_reaches_one_behind_a_doll_as_the_main_games`,
`tests/battle/infiltrator_test.gd::test_an_infiltrator_s_confusion_reaches_one_behind_a_doll`,
`tests/battle/infiltrator_test.gd::test_an_infiltrator_s_stat_move_lowers_one_behind_a_doll`,
`tests/battle/infiltrator_test.gd::test_an_infiltrator_s_blow_past_the_doll_carries_its_added_effect`,
`tests/battle/infiltrator_test.gd::test_an_infiltrator_s_yawn_makes_one_behind_a_doll_drowsy`

Why: Better than the reference: its Infiltrator goes past the doll with a
blow's damage only, the doll still keeping off the move's status and stat
changes. Poképédia and the Pokémon fandom wiki both say Infiltrator's
moves reach a Pokémon behind a doll, from generation 6.

### ABL-071 Infiltrator lowers stats past Mist

Mist on a side keeps off no stat drop of a foe with Infiltrator, its
words unsaid; another foe's still meets it.

- **Given** Mist on the player's side, **when** a foe with Infiltrator
  uses Growl, **then** the Attack goes down, no Mist's words; without
  Infiltrator, "… is protected by the mist!" and nothing.

Tests: `tests/battle/infiltrator_test.gd::test_an_infiltrator_lowers_stats_past_mist_as_the_main_games`

Why: Better than the reference: its Mist keeps off an Infiltrator's stat
drops. Poképédia and the Pokémon fandom wiki both list Mist among what
Infiltrator ignores.

## Factor rows

### ABL-093 Reckless strengthens its holder's recoil moves by a fifth, Struggle too

As the reference: × 1.2 on the power of its moves whose procedure is
`recoil` or `struggle`; no banner.

- **Given** a Reckless holder, **when** Double-Edge or Struggle's power
  is counted, **then** × 1.2; Tackle, or the foe's Double-Edge, × 1.
- **Given** a Reckless holder, **when** its Double-Edge hits, **then**
  about 1.2 times the damage.

Tests: `tests/battle/factor_abilities_test.gd::test_reckless_strengthens_its_recoil_moves_and_struggle_by_a_fifth`,
`tests/battle/factor_abilities_test.gd::test_a_reckless_double_edge_hits_harder`

Why: as the reference's, which strengthens Struggle; Poképédia does not
say, and the other wikis are unreachable.

### ABL-094 Shadow Shield halves a move on its holder at full HP, as Multiscale

As the reference, a mold breaker goes past it.

- **Given** a foe of Shadow Shield at full HP, **when** Tackle's power is
  counted, **then** × 0.5; a HP down, or from a Mold Breaker, × 1.

Tests: `tests/battle/factor_abilities_test.gd::test_shadow_shield_halves_a_move_at_full_hp_as_multiscale`

Why: as the reference's; a mold breaker does not go past it in the main
games, with no two wikis to settle it.

### ABL-095 Fluffy halves a contact move on its holder and doubles a Fire move

As the reference: a contact move × 0.5, a Fire contact move too; from a
mold breaker, the contact is not halved, so its Fire contact move is
× 2.

- **Given** a foe of Fluffy, **when** a contact move's power is counted,
  **then** × 0.5; Flame Wheel × 2; a Fire contact move × 0.5; a move
  with neither, or the holder's own, × 1.
- **Given** a Mold Breaker user, **then** its contact move × 1, its Fire
  contact move × 2.

Tests: `tests/battle/factor_abilities_test.gd::test_fluffy_halves_contact_and_doubles_fire_on_its_holder`

Why: as the reference's; the main games give a Fire contact move × 1,
with no two wikis to settle it.

### ABL-096 Pure Power doubles its holder's Attack, as Huge Power

- **Given** a Pure Power holder, **when** its Attack is read, **then**
  × 2; its Special Attack × 1.

Tests: `tests/battle/factor_abilities_test.gd::test_pure_power_doubles_the_attack`

### ABL-097 Fur Coat doubles the Defense a move hits on its holder, but from a mold breaker

- **Given** a foe of Fur Coat, **when** the Defense a move hits is
  counted, **then** × 2; its Special Defense × 1; from a Mold Breaker,
  × 1.
- **Given** a foe of Fur Coat, **when** Slash hits, **then** about half
  the damage.

Tests: `tests/battle/factor_abilities_test.gd::test_fur_coat_doubles_the_defense_a_move_hits_but_from_a_mold_breaker`,
`tests/battle/factor_abilities_test.gd::test_a_fur_coat_halves_a_physical_blow`

### ABL-098 Flare Boost raises its holder's special moves' Special Attack by half while burned

- **Given** a burned Flare Boost holder, **when** its special move's
  Special Attack is counted, **then** × 1.5; a physical move, the foe's
  move, unburned or poisoned, × 1.

Tests: `tests/battle/factor_abilities_test.gd::test_flare_boost_raises_its_special_moves_attack_by_half_while_burned`

### ABL-099 Mega Launcher strengthens its holder's pulse moves by half, as the damage's last modifier

- **Given** a Mega Launcher holder, **when** its pulse move's damage is
  counted, **then** its last modifier × 1.5; another move, or the foe's
  pulse move, × 1.

Tests: `tests/battle/factor_abilities_test.gd::test_mega_launcher_strengthens_its_pulse_moves_by_half`

Why: as the reference's, on the damage's last modifier; the main games
strengthen the move's power.

### ABL-100 Neuroforce strengthens its holder's super effective moves by a quarter

- **Given** a Neuroforce holder, **when** its super effective move's
  damage is counted, **then** its last modifier × 1.25; a neutral one, or
  the foe's, × 1.

Tests: `tests/battle/factor_abilities_test.gd::test_neuroforce_strengthens_its_super_effective_moves_by_a_quarter`

### ABL-101 Filter, Solid Rock and Prism Armor soften a super effective blow on their holder by a quarter

As the reference, a mold breaker goes past all three.

- **Given** a foe of each, **when** a super effective move's damage is
  counted, **then** its last modifier × 0.75; a neutral one, the holder's
  own, or from a Mold Breaker, × 1.
- **Given** a Solid Rock Grass type, **when** Flame Wheel hits, **then**
  about three quarters of the damage.

Tests: `tests/battle/factor_abilities_test.gd::test_filter_solid_rock_and_prism_armor_soften_a_super_effective_blow`,
`tests/battle/factor_abilities_test.gd::test_a_solid_rock_softens_a_super_effective_blow_by_a_quarter`

Why: as the reference's; a mold breaker does not go past Prism Armor in
the main games, with no two wikis to settle it.

## Unnerve and As One

### ABL-072 Unnerve says the other team is too nervous to eat Berries as its holder comes in

As the reference's: its banner, then "The opposing team is too nervous to
eat Berries!" (a foe's: "Your team is too nervous to eat Berries!"); not
as its holder leaves. What it keeps uneaten is the healing berries'
(HLD-059).

- **Given** the player's Pokémon with Unnerve, **when** the battle
  starts, **then** its banner and "The opposing team is too nervous to
  eat Berries!", once.
- **Given** a foe with Unnerve, **when** the battle starts, **then** its
  banner and "Your team is too nervous to eat Berries!".
- **Given** the holder switched out, **when** the other comes in,
  **then** nothing of it.

Tests: `tests/battle/unnerve_test.gd::test_unnerve_says_the_other_team_is_too_nervous_as_its_holder_comes_in`,
`tests/battle/unnerve_test.gd::test_leaving_says_nothing`

### ABL-073 As One says it has two Abilities as its holder comes in, and raises its form's stat making a foe faint

As the reference's: its banner, then "{pokemon} has two Abilities!", not
Unnerve's words. Making a foe faint while the battle goes on, as Moxie:
Attack for its form 1 (Ice Rider), Special Attack for its form 2 (Shadow
Rider), nothing for another. Its foes' healing berries stay uneaten
(HLD-061).

- **Given** a wild foe with As One, **when** the battle starts, **then**
  its banner and "The wild {pokemon} has two Abilities!" once, no
  Unnerve words.
- **Given** the player's As One of form 1, 2 or 0, **when** Tackle makes
  a trainer's first Pokémon faint, **then** Attack +1, Special Attack +1,
  or nothing and no banner.

Tests: `tests/battle/unnerve_test.gd::test_as_one_says_it_has_two_abilities_not_unnerve_s_words`,
`tests/battle/unnerve_test.gd::test_as_one_raises_its_form_s_stat_making_a_foe_faint`,
`tests/battle/unnerve_test.gd::test_leaving_says_nothing`


## Type-changing abilities

### ABL-090 Aerilate, Galvanize, Pixilate and Refrigerate turn their holder's Normal moves into their type

As the reference: Flying, Electric, Fairy and Ice, on the type the move
is played with (`on_move_type_change`); its other moves, and the foe's,
are left alone. Weather Ball is not turned (Normal under no weather,
the weather's type else), nor a move whose procedure keeps its type
(Hidden Power).

- **Given** a holder of each, **when** it uses Tackle or Quick Attack,
  **then** they are played with its type; Water Gun stays Water.
- **Given** a Galvanize holder, **when** its Tackle is aimed at a Ground
  type, **then** no damage.
- **Given** Aerilate, **when** Weather Ball is used, **then** Normal; in
  the rain with Refrigerate, Water. Hidden Power keeps its type.

Tests: `tests/battle/type_changing_test.gd::test_each_turns_its_holder_s_normal_moves_into_its_type`,
`tests/battle/type_changing_test.gd::test_a_galvanized_tackle_hits_as_electric`,
`tests/battle/type_changing_test.gd::test_neither_turns_weather_ball`,
`tests/battle/type_changing_test.gd::test_a_type_kept_by_its_procedure_is_not_turned`,
`tests/battle/type_changing_test.gd::test_the_foe_s_moves_are_left_alone`

### ABL-091 Aerilate, Galvanize, Pixilate and Refrigerate strengthen a move Normal by its data at × 1.3

As the reference: the move's type by its data, so Weather Ball and Hidden
Power are strengthened too, whatever type they are played with; the
foe's moves are not.

- **Given** a Galvanize holder, **when** its Tackle hits, **then** 1.3
  times the damage of a like Electric move.
- **Given** a Pixilate holder, **when** the power of Tackle, Weather Ball,
  Hidden Power or a Tackle played as Fairy is counted, **then** × 1.3;
  Water Gun, or the foe's Tackle, × 1.

Tests: `tests/battle/type_changing_test.gd::test_a_galvanized_tackle_hits_harder_by_3_tenths_than_a_like_electric_move`,
`tests/battle/type_changing_test.gd::test_the_boost_reads_the_move_s_data_type_and_its_holder_only`

Why: the reference's factor, × 1.3; Poképédia says it is lower from the
seventh generation, with the other wikis unreachable to confirm a
departure.

### ABL-092 Normalize turns all its holder's moves Normal, with no boost

As the reference: every move but Weather Ball and a type kept by its
procedure is played Normal, its power left alone. A Normalized Thunder
Wave paralyses a Ground type.

- **Given** a Normalize holder, **when** it uses Water Gun or Thunder
  Shock, **then** they are played Normal; aimed at a Ghost type, no
  damage.
- **Given** a Normalize holder, **when** its Thunder Wave is aimed at a
  Ground type, **then** it is paralysed; without Normalize, not.
- **Given** a Normalize holder, **when** a move's power is counted,
  **then** × 1.

Why: as the reference's, no boost; Poképédia gives × 1.2 from the
seventh generation, with the other wikis unreachable to confirm a
departure.

Tests: `tests/battle/type_changing_test.gd::test_normalize_turns_every_move_of_its_holder_normal`,
`tests/battle/type_changing_test.gd::test_a_normalized_move_cannot_touch_a_ghost`,
`tests/battle/type_changing_test.gd::test_a_normalized_thunder_wave_paralyses_a_ground_type`,
`tests/battle/type_changing_test.gd::test_normalize_gives_no_boost`

## Imposter

### ABL-074 Imposter makes its holder a copy of the foe opposite as it comes in

As the reference's: as its holder comes onto the field, not transformed
already, the foe in its place opposite alive, its banner, then the copy
as Transform's (MOV-197), "{pokemon} transformed into {target}!", even
of a foe behind a doll. No foe opposite: nothing, and no new try.

- **Given** the player's lead with Imposter, **when** the battle starts,
  **then** both sent out, then its banner, its picture changed, "…
  transformed into the wild …!".
- **Given** the player's Pokémon with Imposter, **when** it switches in
  against a wild foe behind a doll, **then** its banner, then "…
  transformed into the wild …!", the foe's ability taken.
- **Given** it transformed already, **when** it is asked again, **then**
  nothing; switched out, it is its own self, not copied again.
- **Given** the foe opposite fainted, **then** nothing.
- **Given** a double, Imposter's holder in the second place, one foe
  only, **when** the battle starts, **then** nothing.

Tests: `tests/battle/transform_test.gd::test_imposter_copies_the_foe_opposite_as_it_comes_in_at_the_start`,
`tests/battle/transform_test.gd::test_imposter_copies_the_foe_opposite_as_it_comes_even_behind_a_doll`,
`tests/battle/transform_test.gd::test_imposter_with_no_foe_opposite_does_nothing`

### ABL-075 Multitype and RKS System give the form of the held plate or memory as the battle starts

Its holder takes its species' first form whose first type is the plate's
(Multitype) or memory's (RKS System), else form 0, silently before it is
seen; its Pokémon keeps its own form.

- **Given** a holder of Multitype and the Flame Plate, **when** the battle
  starts, **then** its Fire form.
- **Given** a holder of Multitype with no plate, its Pokémon in a Water
  form, **when** the battle starts, **then** form 0, Normal.

Tests: `tests/battle/type_by_item_test.gd::test_multitype_and_rks_system_take_the_form_of_their_item_s_type_as_the_battle_starts`,
`tests/battle/type_by_item_test.gd::test_multitype_takes_back_form_0_with_no_plate`

Why: Better than the reference: it gives Arceus and Silvally the form of
their item only as the game loads or a battle ends, so a plate given
since shows the old form; the engine takes it as the battle starts, from
the ability, as the main games (design 41).

### ABL-076 A holder of Multitype or RKS System keeps its types

As the reference: Trick-or-Treat and Forest's Curse don't affect it.

- **Given** a foe of Multitype, **when** Trick-or-Treat is used on it,
  **then** "It doesn't affect…" and its types stay.

Tests: `tests/battle/type_by_item_test.gd::test_a_holder_of_multitype_or_rks_system_keeps_its_types`,
`tests/battle/type_by_item_test.gd::test_silvally_keeps_its_electric_memory`

### ABL-077 Comatose acts asleep and keeps every major status off

As the reference: its holder acts asleep for every reader (Snore, Dream
Eater, Wake-Up Slap; `acts_asleep()` of `WgBattle`), never asleep.
A major status given it (Rest, Yawn too), "But it failed!", no banner,
even from a mold breaker. Nothing is said as it comes in.

- **Given** a foe of Comatose, **when** a burn, a poison, a paralysis, a
  freeze or a sleep is given it, even by Mold Breaker, **then** "But it
  failed!" and no status.

Tests: `tests/battle/gated_moves_test.gd::test_comatose_keeps_every_major_status_off_even_from_a_mold_breaker`,
`tests/battle/gated_moves_test.gd::test_comatose_acts_asleep_for_dream_eater_and_wake_up_slap`,
`tests/battle/rest_test.gd::test_insomnia_vital_spirit_or_sweet_veil_its_banner_then_it_stays_awake`,
`tests/battle/yawn_test.gd::test_insomnia_vital_spirit_or_leaf_guard_in_the_sun_it_fails_to_affect`

## Surges and Speed

### ABL-086 A surge starts its terrain as its holder comes in, in place of the one on

Electric Surge, Grassy Surge, Misty Surge and Psychic Surge, as the
reference: as the holder comes in, its banner, then its terrain for the
`battle` config's `terrain_turns` (5; `terrain_extender_turns`, 8, with a
Terrain Extender held). A terrain on ends first with its words. Its own
terrain on already: nothing, no banner. A terrain move starts its terrain
the same way (`effects/terrain.gd`'s `start()`).

- **Given** a holder of each surge, **when** it comes in, **then** its
  banner, its terrain's words, and the terrain on for 5 turns.
- **Given** a Terrain Extender held, **then** 8 turns.
- **Given** Grassy Terrain on, **when** an Electric Surge holder comes in,
  **then** its banner, "The grass disappeared…", then the electric
  current's words; Misty Terrain on and a Misty Surge holder, nothing said
  and its turns unchanged.
- **Given** a surge's terrain whose turns run out, **then** it ends, not
  brought back.
- **Given** no terrain, **when** a surge holder leaves, **then** nothing
  said, no terrain.

Tests: `tests/battle/terrain_surges_test.gd::test_each_surge_brings_its_terrain_for_5_turns_with_its_banner_and_words`,
`tests/battle/terrain_surges_test.gd::test_a_terrain_extender_makes_a_surge_s_terrain_last_8_turns`,
`tests/battle/terrain_surges_test.gd::test_a_surge_replaces_the_terrain_on_its_words_ending_first`,
`tests/battle/terrain_surges_test.gd::test_its_terrain_on_already_a_surge_says_nothing`,
`tests/battle/terrain_surges_test.gd::test_a_surge_says_nothing_as_its_holder_leaves`,
`tests/battle/terrain_surges_test.gd::test_a_surge_s_terrain_ends_as_its_turns_run_out_not_brought_back`

### ABL-087 Slush Rush doubles its holder's Speed in hail felt

As the reference: ×2 in hail, unless an Air Lock or a Cloud Nine is on
the field. Hail still hurts its holder (it is not among those hail
spares).

Snow counts as hail (WTR-046).

- **Given** a Slush Rush holder, **when** its Speed is read in hail,
  **then** twice its Speed; in the rain, or in hail beside Cloud Nine,
  its Speed.
- **Given** hail, **when** the turn ends, **then** it hurts the holder.

Tests: `tests/battle/terrain_surges_test.gd::test_slush_rush_doubles_its_speed_in_hail_felt`,
`tests/battle/terrain_surges_test.gd::test_slush_rush_does_not_spare_its_holder_from_hail`

### ABL-088 Surge Surfer doubles its holder's Speed on Electric Terrain, grounded or not

- **Given** a Surge Surfer holder, **when** its Speed is read on
  Electric Terrain, **then** twice its Speed, a Flying type too; on
  another terrain or none, its Speed; its Attack unchanged.

Tests: `tests/battle/terrain_surges_test.gd::test_surge_surfer_doubles_its_speed_on_electric_terrain_even_flying`

### ABL-089 Quick Feet raises its holder's Speed by half with a major status

As the reference: ×1.5 with any major status; paralysis then slows it no
more (BTL-017).

- **Given** a Quick Feet holder, **when** its Speed is read with a burn,
  a poison, a bad poison, a sleep, a freeze or a paralysis, **then** its
  Speed ×1.5, its Defense unchanged; without one, or another ability
  burned, its Speed.

Tests: `tests/battle/terrain_surges_test.gd::test_quick_feet_raises_its_speed_by_half_with_any_major_status`,
`tests/battle/turn_test.gd::test_paralysis_slows_down_but_with_quick_feet`

## Rows on built effects: White Smoke, Full Metal Body, Big Pecks, Competitive, Tangling Hair, Cute Charm, Magnet Pull, Motor Drive, Lightning Rod

### ABL-144 White Smoke keeps its stats from being lowered by another, as Clear Body

Clear Body's row (RCT-023): its banner and "… stats were not lowered!";
not its own drops, nor a mold breaker's, as the reference's.

- **Given** White Smoke, **when** a foe lowers its Attack, **then** its
  banner and "The wild …'s stats were not lowered!", its Attack kept.
- **Given** a mold breaker foe, **then** its Attack falls.

Tests: `tests/battle/row_abilities_test.gd::test_white_smoke_keeps_its_stats_from_another_as_clear_body`

### ABL-145 Full Metal Body keeps its stats from being lowered by another, a mold breaker too

Clear Body's row, but a mold breaker doesn't go past it, as the
reference's; not its own drops.

- **Given** Full Metal Body, **when** a Mold Breaker foe lowers its
  Defense, **then** its banner and "The wild …'s stats were not lowered!",
  its Defense kept.

Tests: `tests/battle/row_abilities_test.gd::test_full_metal_body_keeps_its_stats_from_a_mold_breaker_too`

### ABL-146 Big Pecks keeps its Defense from another's drops

Keen Eye's row (RCT-024), on the Defense: its banner and "…'s Defense was
not lowered!" (19:204); not with no launcher, its own, nor a mold
breaker's.

- **Given** Big Pecks, **when** a foe lowers its Defense, **then** its
  banner and "The wild …'s Defense was not lowered!", its Defense kept;
  its Attack still falls.

Tests: `tests/battle/row_abilities_test.gd::test_big_pecks_keeps_its_defense_from_another_s_drops`

Why: Better than the reference: it says Hyper Cutter's 19:201, "…'s
Attack was not lowered!", a slip; Defense's line is 19:204.

### ABL-147 Competitive raises the Special Attack by two each time a foe lowers a stage

Defiant's row (RCT-027), on the Special Attack; not its own drop.

- **Given** Competitive, **when** a foe lowers its Defense, **then** the
  fall, its banner and "The wild …'s Sp. Atk rose sharply!".

Tests: `tests/battle/row_abilities_test.gd::test_competitive_raises_the_special_attack_by_two_when_a_foe_lowers_a_stage`

### ABL-148 Tangling Hair slows a contact move's user, as Gooey

Gooey's row (RCT-047): a contact move's user, standing, −1 Speed. Neither
says a word when that Speed couldn't fall (`stage_changes()`: at −6, its
Clear Body, Mist), as the reference's.

- **Given** Tangling Hair, **when** Scratch hits it, **then** its banner
  and "…'s Speed fell!"; Tackle, nothing.
- **Given** Gooey or Tangling Hair, **when** Scratch of a Clear Body
  holder hits it, **then** nothing is said.

Tests: `tests/battle/row_abilities_test.gd::test_tangling_hair_slows_a_contact_move_s_user_as_gooey`,
`tests/battle/row_abilities_test.gd::test_gooey_says_nothing_when_its_user_s_speed_can_t_fall`

### ABL-149 Cute Charm makes a contact move's user fall in love three times in ten

Poison Point's row (RCT-043), as the reference's: drawn once the user
stands, then, of the other gender and not in love, it falls in love with
the holder, past Oblivious and Aroma Veil: its banner, then "… fell in
love!". A user holding a Destiny Knot makes the holder fall in love with
it too, the item's banner then the same words, unless it is in love
already.

- **Given** a female Cute Charm holder, **when** a male Oblivious
  Pokémon's Scratch hits it and the draw is 29 in 100, **then** its banner
  and "… fell in love!"; at 30, nothing.
- **Given** two of the same gender, **then** the draw is made, nothing
  said; a move without contact, nothing drawn.
- **Given** a user holding a Destiny Knot, **then** the holder falls in
  love with it too.

Tests: `tests/battle/row_abilities_test.gd::test_cute_charm_makes_a_contact_move_s_user_fall_in_love_three_times_in_ten`,
`tests/battle/row_abilities_test.gd::test_cute_charm_draws_before_it_tests_the_genders`,
`tests/battle/row_abilities_test.gd::test_cute_charm_s_love_goes_back_through_a_destiny_knot`,
`tests/battle/row_abilities_test.gd::test_a_destiny_knot_sends_nothing_back_to_a_holder_in_love_already`

### ABL-150 Magnet Pull keeps a Steel foe from switching out or running away

Shadow Tag's row (ABL-132), running too: a Steel foe, a Magnet
Pull holder too, but a Ghost, as the reference's. Its banner, then
"{pokemon}'s Magnet Pull prevents switching!" naming the holder, or
"… can't escape!".

- **Given** a wild foe with Magnet Pull, **when** the player's Steel
  Pokémon switches out, **then** its banner and "The wild …'s Magnet Pull
  prevents switching!"; running, "… can't escape!".
- **Given** a Normal Pokémon, **then** it runs away.

Tests: `tests/battle/row_abilities_test.gd::test_magnet_pull_keeps_a_steel_foe_from_switching_out_or_running_away`,
`tests/battle/row_abilities_test.gd::test_magnet_pull_holds_a_steel_holder_too_but_lets_another_go`

### ABL-151 Motor Drive takes Electric moves, Thunder Wave too, for a stage of Speed

Sap Sipper's row (RCT-005): an Electric move from another doesn't reach
its holder, its banner then "…'s Speed rose!"; not a mold breaker's. It
draws nothing aimed at another.

- **Given** Motor Drive, **when** Thunder Wave then Thunder Shock are
  aimed at it, **then** no paralysis, no damage, and Speed +2.

Tests: `tests/battle/row_abilities_test.gd::test_motor_drive_takes_electric_moves_thunder_wave_too_for_speed`,
`tests/battle/row_abilities_test.gd::test_sap_sipper_and_motor_drive_draw_nothing_aimed_at_another`

Why: Better than the reference: it keeps off only damaging moves, while
its Volt Absorb takes status ones; Poképédia has Motor Drive take
damage and effects alike.

### ABL-152 Lightning Rod takes Electric moves for a stage of Sp. Atk, and draws those aimed at one Pokémon

Sap Sipper's row, reaching allies as the reference's (Storm Drain with
Water moves): asked on the user's side and the target's, it takes an
Electric move aimed at its holder, status ones too, or one aimed at one
Pokémon (`adjacent_pokemon`, `adjacent_foe`, `random_foe`,
`any_other_pokemon`) at another, its ally's move at a foe too; its banner
then "…'s Sp. Atk rose!". Not a mold breaker's, not its own, nor while
one on the field draws moves to itself (Follow Me).

- **Given** Lightning Rod, **when** Thunder Wave is aimed at it, **then**
  no paralysis and Sp. Atk +1.
- **Given** a double, **when** a foe's Thunder Shock is aimed at the
  holder's ally, **then** neither is hurt and the holder's Sp. Atk +1;
  **when** its own ally's Thunder Shock is aimed at a foe, **then** the
  foe isn't hurt.
- **Given** a spread Electric move, **then** it takes its own share only;
  **given** Follow Me on the field, **then** nothing.

Tests: `tests/battle/row_abilities_test.gd::test_lightning_rod_takes_electric_moves_aimed_at_it_thunder_wave_too`,
`tests/battle/row_abilities_test.gd::test_lightning_rod_draws_a_single_target_move_aimed_at_its_ally`,
`tests/battle/row_abilities_test.gd::test_lightning_rod_takes_its_own_ally_s_move_aimed_at_a_foe`,
`tests/battle/row_abilities_test.gd::test_lightning_rod_draws_no_spread_move_nor_any_under_follow_me`

Why: Better than the reference: it keeps off only damaging moves, so
Thunder Wave paralyses its holder, while its Sap Sipper takes status
moves; Poképédia has it take Thunder Wave.
## Statuses and faints: Limber, Magma Armor, Poison Heal, Natural Cure, Healer, Bad Dreams, Aftermath, Innards Out, Beast Boost, Soul-Heart

### ABL-153 Limber keeps paralysis off, Magma Armor freezing, as Immunity

Immunity's rows: its banner and "… cannot be paralyzed!" (19:285) or
"… cannot be frozen solid!" (19:300); one it has anyway is cured after
each action and on entering, its banner then the cure's words.

- **Given** Limber, **when** a foe paralyses it, **then** its banner and
  "The wild … cannot be paralyzed!"; **given** a paralysis, **when** an
  action ends, **then** its banner and the cure's words.

Tests: `tests/battle/status_faint_abilities_test.gd::test_limber_and_magma_armor_keep_their_status_off_and_cure_it`

### ABL-154 Poison Heal gives back an eighth of its HP instead of the poison's damage

Poisoned, badly too, at the end of a turn: its banner and "…'s HP was
restored.", an eighth of its max HP (the config's `poison_fraction`);
nothing, unsaid, at full HP or under Heal Block. Magic Guard comes first;
a bad poison's count still grows.

- **Given** a poisoned Poison Heal holder below its max HP, **when** the
  turn ends, **then** its banner and an eighth of its HP back.
- **Given** it at full HP, or under Heal Block, **then** nothing.

Tests: `tests/battle/status_faint_abilities_test.gd::test_poison_heal_gives_back_an_eighth_instead_of_the_poison_s_damage`,
`tests/battle/status_faint_abilities_test.gd::test_poison_heal_gives_back_an_eighth_badly_poisoned_its_count_growing`

### ABL-155 Natural Cure cures its holder leaving the field

Its status is cured as it leaves the field for another, unsaid.

- **Given** a poisoned Natural Cure holder, **when** it switches out,
  **then** it is cured, nothing said.

Tests: `tests/battle/status_faint_abilities_test.gd::test_natural_cure_cures_its_holder_leaving_the_field_unsaid`,
`tests/battle/status_faint_abilities_test.gd::test_natural_cure_cures_on_a_switch_out`

### ABL-190 Natural Cure cures the player's own as a battle ends but in a defeat

As the reference: won, fled, caught or the foe gone, each of the player's
own Pokémon whose own ability is Natural Cure is cured, on the field or
on the bench, unsaid and unseen. The ally's and the foe's keep theirs.

- **Given** a holder on the field and one on the bench, poisoned, **when**
  the battle ends but lost, **then** both are cured; lost, both stay
  poisoned; a Pokémon without it stays poisoned.
- **Given** a burnt holder, **when** the battle is won, **then** cured,
  nothing said, no status shown.
- **Given** the ally's and the foe's holders, poisoned, **then** they stay
  poisoned.

Tests: `tests/battle/battle_end_test.gd::test_natural_cure_cures_the_player_s_own_as_a_battle_ends_but_in_a_defeat`,
`tests/battle/battle_end_test.gd::test_natural_cure_at_the_end_is_unsaid_and_unseen`,
`tests/battle/battle_end_test.gd::test_natural_cure_at_the_end_leaves_the_ally_s_and_the_foe_s`

### ABL-156 Healer cures an ally next to it three times in ten at the end of a turn

Its holder standing, each ally next to it with a status: drawn (only
then), 3 times in 10 its banner then the cure's words.

- **Given** a double with a Healer holder and a burned ally, **when** the
  turn ends and the draw is 0.70 or more, **then** its banner and "…'s
  burn was healed."; under 0.70, nothing.

Tests: `tests/battle/status_faint_abilities_test.gd::test_healer_cures_an_ally_s_status_three_times_in_ten`

### ABL-157 Bad Dreams hurts each sleeping foe an eighth of its HP at the end of a turn

Its holder standing: each foe asleep or with Comatose loses an eighth of
its max HP (at least 1), unsaid, after its banner shown once. A foe with
Magic Guard is left out; none left, no banner.

Why: Better than the reference: it doesn't test Magic Guard, whose
description has its holder hurt only by attacks; Poképédia has it immune
to all damage not dealt by a damaging move, Innards Out named.

- **Given** a double with a sleeping foe and a Comatose one, **when** the
  turn ends, **then** one banner and each loses an eighth; its sleeping
  ally, nothing.
- **Given** the sleeping foe with Magic Guard, **then** it loses nothing;
  the Comatose one with it too, no banner.

Tests: `tests/battle/status_faint_abilities_test.gd::test_bad_dreams_hurts_each_sleeping_foe_an_eighth_its_banner_once`

### ABL-158 Aftermath hurts a contact move's user a quarter of its HP as its holder faints

The user standing loses a quarter of its max HP (at least 1), unsaid,
after the holder's banner; not while one on the field has Damp, nor on
a user with Magic Guard.

Why: Better than the reference: it doesn't test Magic Guard, whose
description has its holder hurt only by attacks; Poképédia has it immune
to all damage not dealt by a damaging move, Innards Out named.

- **Given** Aftermath, **when** Scratch faints it, **then** its banner and
  the user loses a quarter of its HP; Tackle, or a user with Magic Guard,
  nothing.

Tests: `tests/battle/status_faint_abilities_test.gd::test_aftermath_hurts_a_contact_move_s_user_a_quarter_as_its_holder_faints`

### ABL-159 Innards Out hurts the user by the HP its holder had before the blow that fainted it

The HP it had after the last move's blow it stood, else as it first came
in, as the reference's; unsaid, after the holder's banner. Nothing on a
user with Magic Guard.

Why: Better than the reference: it doesn't test Magic Guard, whose
description has its holder hurt only by attacks; Poképédia has it immune
to all damage not dealt by a damaging move, Innards Out named.

- **Given** Innards Out at 30 HP after a blow, **when** a blow faints it,
  **then** its banner and the user loses 30 HP; a user with Magic Guard,
  nothing.

Tests: `tests/battle/status_faint_abilities_test.gd::test_innards_out_hurts_the_user_by_the_hp_its_holder_had_after_its_last_blow`,
`tests/battle/status_faint_abilities_test.gd::test_innards_out_keeps_the_hp_its_holder_came_in_with_before_any_blow`,
`tests/battle/status_faint_abilities_test.gd::test_innards_out_leaves_a_user_with_magic_guard_unhurt`

### ABL-160 Beast Boost raises its highest stat as its move faints another

Its holder standing and the battle going on: its highest stat without
stages (Attack, Defense, Sp. Atk, Sp. Def, Speed first on a tie) rises by
one, its banner first; nothing, unsaid, when it couldn't rise.

- **Given** Beast Boost with Sp. Def and Speed highest, **when** its
  Tackle faints a foe with another left, **then** its banner and "…'s Sp.
  Def rose!".
- **Given** the last foe fainted, **then** nothing.

Tests: `tests/battle/status_faint_abilities_test.gd::test_beast_boost_raises_its_highest_stat_as_its_move_faints_another`,
`tests/battle/status_faint_abilities_test.gd::test_beast_boost_takes_the_attack_on_a_tie_and_nothing_once_the_battle_is_won`

### ABL-161 Soul-Heart raises its Sp. Atk as any other Pokémon faints

Another Pokémon fainting, of either side and for any reason (a blow,
poison, recoil), the battle going on: its banner and "…'s Sp. Atk rose!";
nothing, unsaid, when it couldn't rise or its holder is fainted.

Why: Better than the reference: it counts only its own side's faints by
a blow, while the description says each time a Pokémon faints; Poképédia
has another Pokémon fainting for any reason, an ally in a double too.

- **Given** a double with a Soul-Heart holder, **when** its ally faints,
  then a foe, **then** each time its banner and "…'s Sp. Atk rose!".
- **Given** its Tackle faints a wild foe with another to come, **then**
  its Sp. Atk +1; the last foe fainting, nothing.

Tests: `tests/battle/status_faint_abilities_test.gd::test_soul_heart_raises_its_sp_atk_as_any_other_pokemon_faints`,
`tests/battle/status_faint_abilities_test.gd::test_soul_heart_answers_a_foe_fainting_in_battle`

## Answers to a blow: Berserk, Justified, Color Change, Stench, Mummy

### ABL-162 Berserk raises its Sp. Atk as a move brings it to half its HP

Another's move hitting its holder, still standing, at the move's last
blow: when its HP is now half its max or less and was above half before
the move's first blow on it, its banner then its Sp. Atk +1; nothing,
unsaid, when it couldn't rise. Not when the user's Sheer Force took the
move's added effects off.

Why: Better than the reference: it adds to the holder's HP the damage the
move dealt to all its targets, so a spread move hitting an ally too makes
a holder already at half rise, while its Emergency Exit reads its own
holder's; Poképédia has it brought below half by the move.

- **Given** a Berserk holder at half its HP and one, **when** a move
  brings it to half or less, **then** its banner and Sp. Atk +1; one
  banner for a two-hit move.
- **Given** it already at half, or the user's Sheer Force on a move with
  an added effect, or its Sp. Atk at +6, **then** nothing.

Tests: `tests/battle/blow_abilities_test.gd::test_berserk_raises_sp_atk_when_a_move_brings_it_to_half`,
`tests/battle/blow_abilities_test.gd::test_berserk_stays_unsaid_already_at_half_or_under_sheer_force`,
`tests/battle/blow_abilities_test.gd::test_berserk_reads_the_hp_before_a_multi_hit_move_at_its_last_blow`,
`tests/battle/blow_abilities_test.gd::test_berserk_stays_unsaid_when_its_sp_atk_cannot_rise`,
`tests/battle/blow_abilities_test.gd::test_berserk_answers_a_last_blow_only`

### ABL-163 Justified raises its Attack as a Dark move hits it

Another's Dark move hitting its holder, still standing: its banner then
its Attack +1; nothing, unsaid, when it couldn't rise.

- **Given** a Justified holder, **when** Crunch hits it, **then** its
  banner and Attack +1; a Normal move, or its Attack at +6, nothing.

Tests: `tests/battle/blow_abilities_test.gd::test_justified_raises_attack_when_a_dark_move_hits_it`,
`tests/battle/blow_abilities_test.gd::test_justified_answers_another_s_move_on_it_only`

### ABL-164 Color Change takes the type of a move hitting it

Another's damaging move hitting its holder, still standing, at its last
blow, of a type the holder doesn't have: its banner, then that type its
only one, "{pokemon} transformed into the {type} type!" (19:899). Not a
status move nor a typeless one, nor when the user's Sheer Force took the
move's added effects off.

- **Given** a Normal Color Change holder, **when** Water Gun hits it,
  **then** its banner, the words and the Water type; Water Gun again,
  nothing.
- **Given** a status move, or the user's Sheer Force on Bite, **then**
  nothing.

Tests: `tests/battle/blow_abilities_test.gd::test_color_change_takes_the_type_of_a_move_hitting_it`,
`tests/battle/blow_abilities_test.gd::test_color_change_stays_unsaid_for_a_status_move_or_under_sheer_force`,
`tests/battle/blow_abilities_test.gd::test_color_change_answers_another_s_last_blow_only`

### ABL-165 Stench makes the target of its holder's move flinch one time in ten

Its holder's move hitting another, the holder standing and holding
neither King's Rock nor Razor Fang: drawn (only then), 1 time in 10 its
banner then the target flinches (only before it acts).

- **Given** a Stench holder, **when** its move hits a foe yet to act and
  the draw is under 0.1, **then** its banner and the foe flinches; 0.1 or
  more, nothing.
- **Given** it holding King's Rock or Razor Fang, or fainted, **then**
  nothing.

Tests: `tests/battle/blow_abilities_test.gd::test_stench_makes_the_target_flinch_one_time_in_ten`,
`tests/battle/blow_abilities_test.gd::test_stench_stays_unsaid_with_king_s_rock_razor_fang_or_fainted`

### ABL-166 Mummy gives Mummy to a contact move's user

Another's contact move hitting its holder, fainted by it or not: the
user, standing, its ability changeable and not Mummy already, the battle
going on, takes Mummy: the holder's banner, the user's old banner and
new one, then "{pokemon}'s Ability became Mummy!" (19:463).

- **Given** a Mummy holder, **when** Scratch hits it, **then** the
  banners, the words, and the user has Mummy; Tackle (no contact),
  nothing; Scratch again, nothing more.
- **Given** the blow faints the holder with another Pokémon to come,
  **then** the user takes Mummy; its last Pokémon, or the user with
  Comatose, nothing.

Tests: `tests/battle/blow_abilities_test.gd::test_mummy_gives_mummy_to_a_contact_move_s_user`,
`tests/battle/blow_abilities_test.gd::test_mummy_spreads_from_a_fainted_holder_while_the_battle_goes_on`,
`tests/battle/blow_abilities_test.gd::test_mummy_stays_unsaid_when_the_battle_ends_or_the_ability_cannot_change`,
`tests/battle/blow_abilities_test.gd::test_mummy_answers_another_s_standing_user_only`

## Forms by HP and by the weather: Zen Mode, Shields Down, Power Construct, Forecast, Flower Gift

### ABL-167 Zen Mode takes its Zen form at half its HP or less, and back above

Schooling's rule (`schooling.gd`, the forms by HP): coming onto the field
and at each end of turn, its holder standing, at half its HP or less its
odd form, else its even one: its banner, the form, then "Zen Mode
triggered!" (18:191) or "Zen Mode ended!" (18:192), naming no Pokémon.
Leaving the field, its even form, silently. A species without the form,
nothing.

- **Given** a wild Zenmon at half its HP, **when** the turn ends, **then**
  its banner, form 1 and "Zen Mode triggered!"; above half again, form 0
  and "Zen Mode ended!".
- **Given** it in form 1, **when** it switches out, **then** form 0,
  unsaid; a Zenmon of form 2, form 3 at half its HP and form 2 leaving.

Tests: `tests/battle/hp_weather_forms_test.gd::test_zen_mode_takes_its_zen_form_at_half_its_hp_and_back`,
`tests/battle/hp_weather_forms_test.gd::test_zen_mode_on_entering_and_its_resting_form_on_leaving`,
`tests/battle/hp_weather_forms_test.gd::test_zen_mode_keeps_its_pokemon_s_pair_of_forms`,
`tests/battle/hp_weather_forms_test.gd::test_zen_mode_does_nothing_on_a_species_without_its_form`

### ABL-168 Shields Down takes its Core form at half its HP or less, its Meteor form keeping statuses off

Schooling's rule: at half its HP or less its odd form (Core), else form 0
(Meteor), its banner then the form, unsaid; leaving, form 0. In form 0, a
status given by another (a move, an ability) is kept off, its banner
shown, unless that one breaks the mold; one given by none (Toxic Spikes)
is not, as the reference's.

Why: the reference asks for two lines that Studio's texts don't have
(18:290, 18:291); the engine says nothing, its banner and form shown.

- **Given** a Meteormon in form 0, **when** a foe poisons it, **then** its
  banner and no poison; a mold breaker, or no one, poisons it.
- **Given** it at half its HP, **when** the turn ends, **then** its
  banner and form 1; then the poison is given.

Tests: `tests/battle/hp_weather_forms_test.gd::test_shields_down_keeps_statuses_off_in_its_meteor_form`,
`tests/battle/hp_weather_forms_test.gd::test_shields_down_takes_its_core_form_at_half_its_hp_unsaid`

### ABL-169 Power Construct takes its Complete form below half its HP at the end of a turn

Its holder standing below half its HP, not in its Complete form (3) and
its species having it: its banner, the form, "{pokemon} transformed into
its Complete Forme!" (59:1922), and the max HP gained added to its HP. It
stays Complete leaving the field; its own faint gives it the form it had
back, silently.

Why: Better than the reference: it says "You sense the presence of
many!" (60:362), a slip, where Studio has the Complete Forme's line; and
it gives the form back on any faint its holder takes part in, so its own
blow fainting a foe ends the Complete form, while Poképédia has it
Complete till the battle ends.

- **Given** a Zygmon below half its HP, **when** the turn ends, **then**
  its banner, form 3, "The wild Zygmon transformed into its Complete
  Forme!" and its HP up by the max HP gained; at half, nothing.
- **Given** it Complete, **when** a foe faints, **then** it stays so;
  **when** it faints, **then** its form back.

Tests: `tests/battle/hp_weather_forms_test.gd::test_power_construct_takes_its_complete_form_below_half_its_hp`,
`tests/battle/hp_weather_forms_test.gd::test_power_construct_does_nothing_fainted_or_on_another_species`,
`tests/battle/hp_weather_forms_test.gd::test_power_construct_gives_nothing_back_never_having_taken_its_form`

### ABL-170 Forecast takes the weather's form

As it comes onto the field and as the weather felt changes (Air Lock
too): the sun, form 2; rain, form 3; hail or snow, form 6; else form 0:
its banner then the form, unsaid. About to lose its ability, form 0,
without its banner.

- **Given** a Castmon, **when** the sun, rain, hail then a sandstorm
  start, **then** its banner and forms 2, 3, 6, 0.
- **Given** it in rain, **when** its ability changes, **then** form 0, no
  banner.

Tests: `tests/battle/hp_weather_forms_test.gd::test_forecast_takes_the_weather_s_form`,
`tests/battle/hp_weather_forms_test.gd::test_forecast_on_entering_and_back_to_form_0_losing_its_ability`,
`tests/battle/hp_weather_forms_test.gd::test_forecast_takes_its_form_switched_in_and_nothing_on_another_species`

### ABL-171 Flower Gift takes its Sunshine form, raising its side's Attack and Sp. Def in the sun

Forecast's rule with the sun's form 1. In the sun, its holder's and its
allies' Attack and Sp. Def ×1.5; the Sp. Def not while a mold breaker
acts.

- **Given** a double with a Cherrymon, **when** the sun starts, **then**
  its banner, form 1, and its ally's Attack and its Sp. Def ×1.5; a foe's,
  as they are.

Tests: `tests/battle/hp_weather_forms_test.gd::test_flower_gift_takes_its_sunshine_form_raising_its_side_s_attack_and_sp_def`

## The second blow: Parental Bond

### ABL-172 Parental Bond strikes twice, the second blow a quarter as hard

Its holder's damaging move on one target (a spread move with one target
standing too) strikes twice: the first blow, then its banner and the
second, then "Hit 2 times!" (18:33). The second blow's damage is a
quarter (its last modifier); a fixed damage (Sonic Boom, Seismic Toss,
Counter) strikes in full both times, as the reference's.

Not doubled: a status move, a move on two targets or more, a multi-hit
move (Double Kick, Triple Kick), and the moves charged, used up or
counting their own turns: Solar Beam and the two-turn moves, Sky Drop,
Future Sight, Endeavor, the one-hit KOs, Fling, Explosion, Final Gambit,
Uproar, Rollout, Ice Ball, Relic Song.

The second blow is struck only while its target and its user stand and
its user still has Parental Bond; else "Hit 1 time!" and no banner. These
moves do their own effect at the second blow only: Secret Power, U-turn,
Thief, Pluck, Smelling Salt, Wake-Up Slap, Knock Off (its power still
raised then), Scald, Smack Down, Burn Up, the binding moves, Fury Cutter,
Split Up, the recharging moves, the rampages, Present and the Pledges.
A recoil move's user loses its recoil once, after the second blow, for
both; with no second blow, at once. Natural Gift uses its berry up at
the first blow, the second as strong; a berry Symbiosis gives meanwhile
is kept. Echoed Voice grows once a turn, for both blows. Beat Up, not a
multi-hit move, strikes again whole at the second blow, each of its
side a quarter as hard, as the reference's.

Unverified: Beat Up under Parental Bond, Bulbapedia being unreachable; to
look at again.

- **Given** a Parental Bond holder using Tackle, **when** it hits,
  **then** two blows, the second a quarter of the first, one banner, then
  "Hit 2 times!"; Sonic Boom takes 20 twice.
- **Given** Growl, Double Kick, Relic Song or Explosion, **then** one
  blow, no banner.
- **Given** Sky Drop, **then** its target carried up, and one blow the
  next turn; Future Sight, foreseen once, not failing.
- **Given** a spread move on one foe, **then** two blows; on two, one.
- **Given** the first blow faints its target or its user, or takes its
  ability away, **then** no second blow, "Hit 1 time!".
- **Given** U-turn or Fury Cutter, **then** its effect once, at the
  second blow; Knock Off knocks the item off once, its second blow still
  raised.
- **Given** a recoil move, **then** one recoil after both blows, from
  their damage; the first blow fainting the target, the recoil at once,
  none left for the next move.
- **Given** Natural Gift, **then** the berry used up once, both blows
  of its type and power.
- **Given** Beat Up with two of its side, **then** four blows, the last
  two a quarter as hard, one banner.

Tests: `tests/battle/parental_bond_test.gd::test_a_damaging_move_strikes_twice_the_second_a_quarter_as_hard`,
`tests/battle/parental_bond_test.gd::test_a_fixed_damage_strikes_twice_in_full_another_formula_a_quarter`,
`tests/battle/parental_bond_test.gd::test_a_status_move_a_multi_hit_or_one_striking_once_strike_alone`,
`tests/battle/parental_bond_test.gd::test_sky_drop_and_future_sight_strike_once`,
`tests/battle/parental_bond_test.gd::test_echoed_voice_grows_once_a_turn_for_both_blows`,
`tests/battle/parental_bond_test.gd::test_a_spread_move_strikes_twice_only_one_target_standing`,
`tests/battle/parental_bond_test.gd::test_its_target_fainting_at_the_first_blow_hit_once_said_no_banner`,
`tests/battle/parental_bond_test.gd::test_its_user_fainting_at_the_first_blow_strikes_no_second`,
`tests/battle/parental_bond_test.gd::test_its_ability_lost_at_the_first_blow_strikes_no_second`,
`tests/battle/parental_bond_test.gd::test_a_second_only_effect_comes_once_at_the_second_blow`,
`tests/battle/parental_bond_test.gd::test_knock_off_s_second_blow_still_strong_its_item_knocked_off_once`,
`tests/battle/parental_bond_test.gd::test_its_recoil_comes_once_after_the_second_blow_for_both`,
`tests/battle/parental_bond_test.gd::test_its_recoil_with_no_second_blow_comes_at_once_not_at_the_next_move`,
`tests/battle/parental_bond_test.gd::test_natural_gift_s_berry_goes_at_the_first_blow_the_second_as_strong`,
`tests/battle/parental_bond_test.gd::test_natural_gift_s_berry_given_by_symbiosis_at_the_second_blow_is_kept`,
`tests/battle/parental_bond_test.gd::test_beat_up_strikes_again_whole_at_the_second_blow`,
`tests/battle/parental_bond_test.gd::test_triple_kick_strikes_its_own_blows_alone`

Why: Better than the reference: the second blow hits a quarter as hard,
the main games' since Gen 7 (Poképédia, Pokémon Wiki); the reference's
hits half as hard.

Why: Better than the reference: a recoil waiting for the second blow
comes at once when there is none; the reference's stays stored and comes
with its next recoil move's first blow, a slip.

Why: Better than the reference: Relic Song strikes once, under its own
name; the reference's list names it otherwise and so doubles it, a slip.

Why: Better than the reference: the second blow waits for its user
standing and still holding Parental Bond; the reference's checks its
targets only, striking from a fainted user, or with an ability gone.

Why: Better than the reference: Sky Drop and Future Sight strike once,
carried up or foreseen as without the ability; the reference's skips Sky
Drop's lift, striking twice at once, and foresees Future Sight twice,
the second failing, slips.

Why: Better than the reference: Echoed Voice grows once a turn under
Parental Bond as without it; the reference's no longer grows, a slip.

## Later games: the power of moves and the moves taken

### ABL-191 Dragon's Maw, Rocky Payload and Transistor strengthen their type's moves at any HP

Steelworker's row: Dragon and Rock moves of the holder ×1.5, Electric ones
×1.3. No banner.

Why: Better than the reference: Transistor is ×1.3, the main games' since
Generation IX (Bulbapedia, Poképédia, Pokémon Wiki); the reference's ×1.5.

- **Given** a Transistor holder, **when** it uses an Electric move,
  **then** its power ×1.3; a foe's, or another type's, as it is.

Tests: `tests/battle/later_power_abilities_test.gd::test_an_ability_strengthens_its_type_at_any_hp`

### ABL-192 Sharpness strengthens its holder's slicing moves by half

The moves flagged `slicing`. No banner.

- **Given** a Sharpness holder, **when** it uses a slicing move, **then**
  its power ×1.5.

Tests: `tests/battle/later_power_abilities_test.gd::test_sharpness_strengthens_its_slicing_moves`

### ABL-193 Punk Rock strengthens its holder's sounds and halves those on it

Sound moves of the holder ×1.3; on the holder ×0.5, unless their user
breaks the mold.

- **Given** a Punk Rock holder, **when** a foe's sound move hits it,
  **then** its power ×0.5; a mold breaker's, as it is.

Tests: `tests/battle/later_power_abilities_test.gd::test_punk_rock_strengthens_its_sounds_and_softens_those_on_it`

### ABL-194 Ice Scales halves special moves on its holder

By the move's category, so Psyshock too, unless its user breaks the mold.

- **Given** an Ice Scales holder, **when** a special move hits it, **then**
  its power ×0.5; a physical one's, as it is.

Tests: `tests/battle/later_power_abilities_test.gd::test_ice_scales_softens_special_moves_whatever_defense_they_hit`

### ABL-195 Power Spot strengthens its allies' moves, not its holder's

It reaches allies: their moves ×1.3, any type and category.

Why: Better than the reference: ×1.3 for the allies alone, the main games'
(Bulbapedia, Poképédia); the reference's is ×1.2, its holder's moves too.

- **Given** a double with a Power Spot holder, **when** its ally uses a
  move, **then** its power ×1.3; the holder's own and a foe's, as they are.

Tests: `tests/battle/later_power_abilities_test.gd::test_power_spot_strengthens_its_allies_moves_not_its_holder_s`

### ABL-196 Steely Spirit strengthens its side's Steel moves, several adding up

Its holder's and its allies' ×1.5, once for each holder on the side.

- **Given** a double with two Steely Spirit holders, **when** one uses a
  Steel move, **then** its power ×2.25; with one holder, ×1.5.

Tests: `tests/battle/later_power_abilities_test.gd::test_steely_spirit_strengthens_its_side_s_steel_moves_and_adds_up`

### ABL-197 Earth Eater takes Ground moves and heals a quarter

Water Absorb's row for Ground moves.

- **Given** an Earth Eater holder hurt, **when** a Ground move is used on
  it, **then** its banner, no damage and 1/4 of its max HP back.

Tests: `tests/battle/later_power_abilities_test.gd::test_earth_eater_heals_by_a_ground_move`

### ABL-198 Well-Baked Body takes Fire moves for two stages of Defense

Sap Sipper's row for Fire moves, status moves too, unless their user breaks
the mold.

Why: Better than the reference: Will-O-Wisp is taken too, as every Fire
move in the main games; the reference's takes the damaging ones only.

- **Given** a Well-Baked Body holder, **when** a Fire move is used on it,
  **then** its banner, no damage, "…'s Defense rose sharply!".
- **Given** the same from a mold breaker, **then** its damage, no stage.

Tests: `tests/battle/later_power_abilities_test.gd::test_well_baked_body_takes_fire_moves_for_two_stages_of_defense`,
`tests/battle/later_power_abilities_test.gd::test_well_baked_body_takes_a_fire_status_move_too`

## Later games: rows near a built ability

### ABL-199 Libero is Protean under another name

Its banner is its own; the words and the rule are Protean's, before each
move.

- **Given** a Libero holder, **when** it uses Water Gun, **then** its banner,
  "… transformed into the Water type!" and Water its only type.

Tests: `tests/battle/later_row_abilities_test.gd::test_libero_takes_the_type_of_its_move_as_protean`

### ABL-200 Mind's Eye is Keen Eye whose Normal and Fighting moves hit Ghosts

Its accuracy lowered by no other, unless that one breaks the mold; the
target's evasion not counted; a Ghost type hit as by Scrappy. Intimidate
still scares it.

- **Given** a Mind's Eye holder and a Ghost of evasion +6, **when** it uses
  a Normal move of accuracy 100, **then** it hits, neutral.
- **Given** a foe lowering its accuracy, **then** its banner and "…'s
  accuracy was not lowered!"; lowered by itself or a mold breaker.

Tests: `tests/battle/later_row_abilities_test.gd::test_mind_s_eye_hits_ghosts_past_the_evasion`,
`tests/battle/later_row_abilities_test.gd::test_mind_s_eye_keeps_its_accuracy_but_from_itself_or_a_mold_breaker`

### ABL-201 Lingering Aroma spreads as Mummy, with its own words

"A lingering aroma clings to {pokemon}!" (66:1610) in place of Mummy's.
Neither replaces the other.

- **Given** a Lingering Aroma holder, **when** a contact move hits it,
  **then** its user has Lingering Aroma, with these words.
- **Given** a Mummy holder touching it, **then** it keeps Mummy.

Tests: `tests/battle/later_row_abilities_test.gd::test_lingering_aroma_spreads_to_who_touches_it_with_its_own_words`,
`tests/battle/later_row_abilities_test.gd::test_mummy_and_lingering_aroma_leave_each_other`

### ABL-202 Gorilla Tactics raises the Attack by half and holds its holder to one move

The Attack ×1.5, a Choice Band's on top. Once it used a move since it came
onto the field, any other but Struggle is refused, as a Choice item: chosen,
its banner and "… cannot use …!"; used anyway, "But it failed!".

- **Given** a holder with a Choice Band, **then** its Attack ×2.25.
- **Given** a holder that used Splash, **when** Tackle is chosen, **then**
  its banner and "… cannot use Tackle!"; the menu leaves it out.

Tests: `tests/battle/later_row_abilities_test.gd::test_gorilla_tactics_raises_its_attack_even_with_a_choice_band`,
`tests/battle/later_row_abilities_test.gd::test_gorilla_tactics_holds_it_to_its_first_move`,
`tests/battle/later_row_abilities_test.gd::test_gorilla_tactics_come_since_the_choice_makes_the_move_fail`

### ABL-203 Armor Tail stops a foe's move going first at its side

A foe's move of priority 1 or more, as its user's abilities make it, aimed
at the holder or its ally, does nothing at all: its banner, then "… cannot
use …!", unless its user breaks the mold. A move Protect would not stop
goes on, but Perish Song.

- **Given** an Armor Tail holder, **when** a foe uses a move of priority 1
  on it or its ally, **then** its banner and "… cannot use …!".
- **Given** a move of priority 0, one aimed at the foe's own side, or one
  Protect would not stop, **then** it goes on; Perish Song, no.

Tests: `tests/battle/later_row_abilities_test.gd::test_armor_tail_stops_a_foe_s_move_going_first`,
`tests/battle/later_row_abilities_test.gd::test_armor_tail_guards_its_allies_but_not_from_what_aims_elsewhere`

## Later games: as the holder comes in

### ABL-204 Tablets, Sword, Vessel and Beads of Ruin weaken every other's stat by a quarter

As its holder comes in: its banner and "{pokemon}'s Tablets of Ruin weakened
the Attack of all surrounding Pokémon!" (66:1650 to 1662). While it stands on
the field, the Attack (Tablets), Defense (Sword), Sp. Atk (Vessel) or Sp. Def
(Beads) of every other Pokémon there, ally or foe, is ×0.75 in a move's
damage, but of those with the same ability. Several do not add up. Strength
Sap's heal and a confusion's damage are as without it.

Why: Better than the reference: a Pokémon coming in after the holder is
weakened too, as in the main games; the reference weakens those there as the
holder comes in.

- **Given** a double, **when** a Sword of Ruin holder comes in, **then** its ally's and its
  foes' Defense ×0.75, its own as it is; with a second holder, still ×0.75.
- **Given** its holder gone, **then** the stats as they were.

Tests: `tests/battle/later_ruin_abilities_test.gd::test_ruin_says_its_words_as_it_comes_in`,
`tests/battle/later_ruin_abilities_test.gd::test_ruin_weakens_every_other_s_stat_by_a_quarter_not_twice`,
`tests/battle/later_ruin_abilities_test.gd::test_ruin_ends_as_its_holder_leaves`,
`tests/battle/later_ruin_abilities_test.gd::test_ruin_counts_in_a_blow_s_damage`

### ABL-205 Intrepid Sword and Dauntless Shield give a stage once a battle

As its holder comes in, its banner, then its Attack or its Defense +1.

Why: Better than the reference: once a battle, the main games' since
Generation IX (Bulbapedia, Poképédia); the reference's, each time it comes in.

- **Given** an Intrepid Sword holder, **when** it comes in, **then** "…'s
  Attack rose!"; coming in again, nothing.

Tests: `tests/battle/later_entry_abilities_test.gd::test_a_stage_gained_once_a_battle_as_it_comes_in`

### ABL-206 Supersweet Syrup lowers the evasion of the foes next to it, once a battle

Its banner, "A supersweet aroma is wafting from the syrup covering
{pokemon}!" (66:1750), then the evasion of each foe next to it −1, unless
something keeps it.

Why: Better than the reference: it says its line and reaches the foes next to
it alone, the main games'; the reference's is silent and reaches a triple's
far foe.

- **Given** a double, **when** its holder comes in, **then** both foes'
  evasion −1, but of one with Clear Body; coming in again, nothing.

Tests: `tests/battle/later_entry_abilities_test.gd::test_supersweet_syrup_lowers_the_near_foes_evasion_once`

### ABL-207 Hospitality heals an ally by a quarter as its holder comes in

An ally on the field that can be healed, drawn: its banner, then 1/4 of that
one's max HP back. None: nothing, unsaid.

- **Given** a double with an ally hurt, **when** its holder comes in, **then**
  its banner and the ally's HP up by a quarter; the ally at full HP, nothing.

Tests: `tests/battle/later_entry_abilities_test.gd::test_hospitality_heals_an_ally_hurt_by_a_quarter`,
`tests/battle/later_entry_abilities_test.gd::test_hospitality_does_nothing_with_no_ally_to_heal`

### ABL-208 Curious Medicine ends its allies' stages as its holder comes in

Its banner, then each ally next to it with a stage changed loses them all,
"{pokemon}'s stat changes were removed!". None: nothing, unsaid.

- **Given** an ally of Attack +2 and a foe of Attack +2, **when** its holder
  comes in, **then** the ally's 0, the foe's +2.

Tests: `tests/battle/later_entry_abilities_test.gd::test_curious_medicine_ends_its_allies_stages_alone`

### ABL-209 Costar copies an ally's stages and Focus Energy as its holder comes in

An ally with a stage changed or a Focus Energy, drawn: its banner, "{pokemon}
copied {target}'s stat changes!", its stages and a Focus Energy of its own.

Why: Better than the reference: the critical stage is copied too, as in the
main games.

- **Given** an ally of Attack +2, evasion −1 with a Focus Energy, **when** its
  holder comes in, **then** it has the same; the ally as it was, nothing.

Tests: `tests/battle/later_entry_abilities_test.gd::test_costar_copies_an_ally_s_stages_and_focus_energy`

### ABL-210 Screen Cleaner ends the walls of both sides as its holder comes in

Its banner once, then Reflect, Light Screen and Aurora Veil end on the foes'
side, then on its own, with their words. None: nothing, unsaid.

- **Given** three walls on each side, **when** its holder comes in, **then**
  none is left, one banner; coming in again, no banner.

Tests: `tests/battle/later_entry_abilities_test.gd::test_screen_cleaner_ends_the_walls_of_both_sides`

### ABL-211 Supreme Overlord's moves gain a tenth for each fainted Pokémon of its party

Counted as its holder comes in, five at most: its banner, "{pokemon} gained
strength from the fallen!" (66:1666), its moves ×1.1 to ×1.5. None: nothing.

Why: Better than the reference: the Pokémon down are counted, as in the main
games; the reference adds up every time each one fainted, brought back or not.

- **Given** two fainted in its party, **when** its holder comes in, **then**
  its moves ×1.2; a third fainting later, still ×1.2.

Tests: `tests/battle/later_entry_abilities_test.gd::test_supreme_overlord_gains_a_tenth_for_each_fallen_up_to_five`

### ABL-212 Pastel Veil keeps poison off its side and cures its allies as it comes in

Immunity's row reaching allies: no poison given to its holder nor its allies,
"… cannot be poisoned!" naming the one aimed at, unless the launcher breaks
the mold. As its holder comes in, each poisoned ally is cured, its banner
then the cure's words.

Why: Better than the reference: both lines name the Pokémon aimed at or
cured; the reference names the holder.

- **Given** a badly poisoned ally, **when** its holder comes in, **then** its
  banner and "… was cured of its poisoning."; burned, nothing.
- **Given** a foe poisoning the ally, **then** its banner and "… cannot be
  poisoned!"; a mold breaker poisons it.

Tests: `tests/battle/later_entry_abilities_test.gd::test_pastel_veil_cures_its_allies_as_it_comes_in`,
`tests/battle/later_entry_abilities_test.gd::test_pastel_veil_keeps_poison_off_its_side_but_from_a_mold_breaker`

### ABL-213 Orichalcum Pulse brings the sun and strikes a third harder in it

Its banner, then the sun for 5 turns (8 with a Heat Rock), "{pokemon} turned
the sunlight harsh, sending its ancient pulse into a frenzy!" (66:1686) said
in place of the sun's line; in the sun already, primal too, "{pokemon} basked
in the sunlight…" (66:1690); a primal weather refusing it, nothing. In the sun felt, its moves hit with
5461/4096 of its Attack.

Why: Better than the reference, and as the main games: it says the sun's usual
line, and nothing when the sun is on already.

- **Given** no weather, **when** its holder comes in, **then** the sun, its
  own line, and its Attack ×1.333; in rain, its Attack as it is.

Tests: `tests/battle/later_ruin_abilities_test.gd::test_orichalcum_pulse_brings_the_sun_and_strikes_harder_in_it`,
`tests/battle/later_ruin_abilities_test.gd::test_orichalcum_pulse_basks_in_a_sun_on_already_and_is_silent_in_a_primal_rain`

### ABL-214 Hadron Engine brings Electric Terrain and strikes a third harder on it

Orichalcum Pulse's rule with Electric Terrain (8 turns with a Terrain
Extender), its Sp. Atk and its own lines (66:1694, 1698), grounded or not.

Why: Better than the reference, and as the main games: it says nothing when
the terrain is on already.

- **Given** no terrain, **when** its holder comes in, **then** Electric
  Terrain and its Sp. Atk ×1.333; on Misty Terrain, as it is.

Tests: `tests/battle/later_ruin_abilities_test.gd::test_hadron_engine_brings_electric_terrain_and_strikes_harder_on_it`

### ABL-215 Anger Shell trades its defenses for its offense once half its HP is gone

Berserk's rule (another's move bringing it from above half its HP to half or
less, at the last blow): its banner, then Attack, Sp. Atk and Speed +1,
Defense and Sp. Def -1, but those that can't change.

- **Given** its holder above half its HP, **when** a move brings it to half,
  **then** the five stages, once.

Tests: `tests/battle/later_blow_abilities_test.gd::test_anger_shell_trades_its_defenses_once_half_its_hp_is_gone`

### ABL-216 Cotton Down lowers the Speed of every other Pokémon on the field at each blow

Its banner, then Speed -1 for each other Pokémon, ally or foe, whose Speed
can fall.

- **Given** a double with a Clear Body foe, **when** Cotton Down is hit,
  **then** its ally and the other foe slower; all at -6, nothing.

Tests: `tests/battle/later_blow_abilities_test.gd::test_cotton_down_slows_every_other_that_can_be`

### ABL-217 Electromorphosis charges its holder when hit, till it uses an Electric move

Its banner, then "Being hit by {move} charged {pokemon} with power!"
(66:1614), as it faints too; its next Electric move has twice its power. It
does not add up.

Why: Better than the reference, and as the main games: the reference ends it
after a turn or two.

- **Given** Electromorphosis hit, **when** it uses other moves for three
  turns, **then** still charged; once it used an Electric move, no longer.
- **Given** a Charge already on it, **when** hit, **then** its line again and
  the lasting charge in its place.

Tests: `tests/battle/later_blow_abilities_test.gd::test_electromorphosis_charges_till_an_electric_move_is_used`,
`tests/battle/later_blow_abilities_test.gd::test_electromorphosis_replaces_a_charge_and_does_not_stack`,
`tests/battle/later_blow_abilities_test.gd::test_electromorphosis_says_its_line_as_it_faints`,
`tests/battle/later_blow_abilities_test.gd::test_electromorphosis_leaves_a_tailwind_alone`

### ABL-218 Wind Power does the same for wind moves, and as a Tailwind rises on its side

Moves with the `wind` flag alone; a Tailwind used by itself or an ally
charges it once, its line naming that move. Coming in on one already there
does not.

- **Given** Wind Power, **when** a Tailwind rises on its side, **then** its
  banner that turn, not the next; on the other side, nothing.
- **Given** a Tailwind on its side, **when** it comes in, **then** nothing.

Tests: `tests/battle/later_blow_abilities_test.gd::test_wind_power_answers_the_wind_alone`,
`tests/battle/later_blow_abilities_test.gd::test_wind_power_answers_a_tailwind_rising_on_its_side_once`,
`tests/battle/later_blow_abilities_test.gd::test_wind_power_is_not_charged_as_it_comes_in_on_a_tailwind`,
`tests/battle/later_blow_abilities_test.gd::test_wind_power_got_back_leaves_a_tailwind_risen_before`

### ABL-219 Wind Rider takes wind moves for a stage of Attack

A damaging `wind` move, or a status one that can be sent back (Whirlwind; not
a Sandstorm), does not reach it: its banner, Attack +1; a mold breaker's
does. So too as a Tailwind rises on its side, or as it comes in with one on.

- **Given** Wind Rider, **when** hit by a wind move, **then** no HP lost and
  Attack +1; by a mold breaker's, hurt.
- **Given** a Tailwind on its side, **when** it comes in, **then** Attack +1,
  once.

Tests: `tests/battle/later_answer_abilities_test.gd::test_wind_rider_takes_the_wind_for_a_stage_of_attack`,
`tests/battle/later_answer_abilities_test.gd::test_wind_rider_takes_whirlwind_but_not_a_sandstorm`,
`tests/battle/later_answer_abilities_test.gd::test_wind_rider_rises_with_a_tailwind_of_its_side_once`,
`tests/battle/later_answer_abilities_test.gd::test_wind_rider_rises_as_it_comes_in_on_a_tailwind_once`

### ABL-220 Steam Engine gains six stages of Speed from a Fire or Water move

Its banner, then Speed +6; nothing at +6 already.

Why: Better than the reference, and as the main games: the reference gives three.

- **Given** Steam Engine, **when** hit by a Fire or a Water move, **then**
  Speed +6; by a Normal one, nothing.

Tests: `tests/battle/later_blow_abilities_test.gd::test_steam_engine_gains_six_stages_of_speed_from_fire_and_water`

### ABL-221 Seed Sower and Sand Spit change the field when hit

Its banner, then Grassy Terrain (8 turns with a Terrain Extender, else 5) or
a sandstorm (8 with a Smooth Rock), unless on already or refused by a primal
weather.

- **Given** Seed Sower, **when** hit twice, **then** Grassy Terrain at the
  first blow, nothing at the second; Sand Spit the same with a sandstorm.

Tests: `tests/battle/later_blow_abilities_test.gd::test_seed_sower_and_sand_spit_change_the_field_as_they_are_hit`,
`tests/battle/later_blow_abilities_test.gd::test_sand_spit_does_nothing_in_a_primal_weather`

### ABL-222 Thermal Exchange gains a stage of Attack from a Fire move and never burns

It takes the damage all the same. A burn is kept off ("{pokemon} cannot be
burned!") as by Water Veil, or cured if a mold breaker gave it.

- **Given** Thermal Exchange, **when** hit by a Fire move, **then** its
  banner and Attack +1; at +6, nothing.

Tests: `tests/battle/later_blow_abilities_test.gd::test_thermal_exchange_gains_attack_from_fire_and_never_burns`

### ABL-223 Toxic Chain badly poisons who its holder's damaging moves hit, 3 times in 10

Drawn at each blow, contact or not; its banner, then the status's words
alone. Shield Dust and Covert Cloak stop it, as a move's added effect.

- **Given** Toxic Chain, **when** its moves hit, **then** badly poisoned 3
  times in 10; Shield Dust, never.

Tests: `tests/battle/later_blow_abilities_test.gd::test_toxic_chain_badly_poisons_three_times_in_ten`,
`tests/battle/later_blow_abilities_test.gd::test_toxic_chain_is_stopped_by_shield_dust`

### ABL-224 Toxic Debris lays Toxic Spikes when hit by a physical move

A layer at each blow on the side opposing its holder, whoever hit it: its
banner, then the move's words; nothing with two.

- **Given** Toxic Debris, **when** hit by physical blows, **then** a layer
  each, two at most; by a special one, nothing.

Tests: `tests/battle/later_blow_abilities_test.gd::test_toxic_debris_lays_two_layers_on_the_opposing_side_at_most`

### ABL-225 Wandering Spirit swaps abilities with who touches it

Skill Swap's banners and words, its holder fainted or not (a fainted one's
new ability does not act); not with an ability that can't be changed or
taken, nor its own, nor once the battle is decided.

- **Given** Guts touching Wandering Spirit, **when** its blow lands, **then**
  each has the other's.

Tests: `tests/battle/later_answer_abilities_test.gd::test_wandering_spirit_swaps_with_who_touches_it`,
`tests/battle/later_answer_abilities_test.gd::test_wandering_spirit_leaves_what_cannot_change`,
`tests/battle/later_answer_abilities_test.gd::test_wandering_spirit_swaps_as_it_faints_its_new_ability_silent`

### ABL-226 Perish Body counts down its holder and who touches it

Its banner, "All Pokémon that hear the song will faint in three turns!",
then Perish Song's count on both; nothing if one of them has it already.

- **Given** Perish Body, **when** touched, **then** both counted down.

Tests: `tests/battle/later_answer_abilities_test.gd::test_perish_body_counts_both_down`,
`tests/battle/later_answer_abilities_test.gd::test_perish_body_does_nothing_with_one_counted_down_already`

### ABL-227 Mirror Armor sends a drop of its stats back to who caused it

A move's or an ability's: its banner, then the launcher's stat falls
(`on_stat_reflection()`), not sent back a second time; its own drops and a
mold breaker's go through. Asking whether a stage would change
(`stage_changes()`) answers for the launcher, changing nothing.

- **Given** Mirror Armor, **when** a foe uses Growl, **then** that foe's
  Attack -1, its own unchanged.

Tests: `tests/battle/later_answer_abilities_test.gd::test_mirror_armor_sends_a_drop_back`,
`tests/battle/later_answer_abilities_test.gd::test_mirror_armor_keeps_rises_its_own_drops_and_a_mold_breaker_s`,
`tests/battle/later_answer_abilities_test.gd::test_mirror_armor_s_drop_is_not_sent_again_and_a_question_changes_nothing`

### ABL-228 Mirror Armor sends Sticky Web's drop to who laid it

If still on the field; else no one's Speed falls.

- **Given** a foe's Sticky Web, **when** Mirror Armor comes in, **then** that
  foe's Speed -1; once that foe left, no one's.

Tests: `tests/battle/later_answer_abilities_test.gd::test_mirror_armor_sends_sticky_web_s_drop_to_who_laid_it`,
`tests/battle/later_answer_abilities_test.gd::test_sticky_web_the_move_knows_who_laid_it`

### ABL-229 Poison Puppeteer confuses who its holder's moves poison

Badly or not: its banner, then confusion's words; not one confused already,
nor when no move gave the poison. The main games keep it to Pecharunt; the
reference asks no species, nor do we: a game gives it to whom it wants.

- **Given** Poison Puppeteer, **when** its move poisons a foe, **then** that
  foe confused; burned, not.

Tests: `tests/battle/later_answer_abilities_test.gd::test_poison_puppeteer_confuses_who_its_moves_poison`,
`tests/battle/later_answer_abilities_test.gd::test_poison_puppeteer_does_nothing_without_a_move_or_to_one_confused`

### ABL-230 Ball Fetch takes back the first ball lost

At the end of a turn, the player's holder standing and holding nothing: its
banner, that ball held, kept after the battle; once a battle. A ball blocked,
or never used up, is not one lost.

- **Given** a Poké Ball then a Great Ball thrown for nothing, **when** the
  turn ends, **then** the holder holds the Poké Ball.

Tests: `tests/battle/later_guard_abilities_test.gd::test_ball_fetch_takes_back_the_first_ball_lost_once`,
`tests/battle/later_guard_abilities_test.gd::test_ball_fetch_does_nothing_with_no_ball_lost_nor_to_a_foe`

Why: The reference gives back the last ball thrown; the main games, the first.

### ABL-231 Cud Chew eats the last berry again a turn later

At the end of the turn after it was eaten (its own, Pluck's, one flung): its
banner, then the berry's effect; not a third time, nor once it left the
field.

- **Given** a Sitrus Berry eaten on a turn, **when** the next one ends,
  **then** a quarter of its HP back once more.

Tests: `tests/battle/later_guard_abilities_test.gd::test_cud_chew_eats_its_berry_again_at_the_end_of_the_next_turn_once`,
`tests/battle/later_guard_abilities_test.gd::test_cud_chew_waits_for_the_next_turn_after_a_berry_eaten_in_this_one`,
`tests/battle/later_guard_abilities_test.gd::test_cud_chew_forgets_its_berry_as_it_leaves`

### ABL-232 Good as Gold keeps another's status moves off

Its banner, then "It doesn't affect {pokemon}…"; the user then pays nothing
(Memento). Not a blow, its own moves, a move on every Pokémon (Haze), one
laid on a side (Spikes), nor a mold breaker's.

- **Given** Good as Gold, **when** a foe uses Growl, **then** its Attack
  unchanged.

Tests: `tests/battle/later_guard_abilities_test.gd::test_good_as_gold_keeps_a_status_move_off`,
`tests/battle/later_guard_abilities_test.gd::test_good_as_gold_lets_a_blow_and_its_own_move_through`,
`tests/battle/later_guard_abilities_test.gd::test_good_as_gold_lets_a_move_on_all_and_a_mold_breaker_s_through`,
`tests/battle/later_guard_abilities_test.gd::test_good_as_gold_keeps_memento_s_user_standing`

Why: The reference lets a move on several foes through and keeps a mold
breaker's off; the main games do neither.

### ABL-233 Purifying Salt keeps every major status off

Its banner, then the status' words; not a mold breaker's, and one it has is
not cured. Its Rest fails.

- **Given** Purifying Salt, **when** given a burn, **then** none.

Tests: `tests/battle/later_guard_abilities_test.gd::test_purifying_salt_keeps_every_major_status_off`,
`tests/battle/later_guard_abilities_test.gd::test_purifying_salt_does_not_keep_a_mold_breaker_s_off_nor_cure_it`,
`tests/battle/later_guard_abilities_test.gd::test_purifying_salt_makes_rest_fail`

### ABL-234 Purifying Salt halves the attack of a Ghost blow

- **Given** Purifying Salt, **when** hit by a Ghost move, **then** half its
  damage, but from a mold breaker.

Tests: `tests/battle/later_guard_abilities_test.gd::test_purifying_salt_halves_a_ghost_blow_s_attack`

### ABL-235 Mimicry takes the terrain's type

Alone, but for a type added: as it comes in, rotates in, or as the terrain
changes; its own types back without one. Its banner and words each time; none
when it has that type already.

- **Given** Mimicry, **when** Electric Terrain starts, **then** Electric; once
  it ends, its own types.

Tests: `tests/battle/later_form_abilities_test.gd::test_mimicry_takes_the_terrain_s_type_and_gives_it_back`,
`tests/battle/later_form_abilities_test.gd::test_mimicry_as_it_comes_in_and_nothing_without_a_terrain`,
`tests/battle/later_form_abilities_test.gd::test_mimicry_follows_the_terrain_as_it_rotates_in`,
`tests/battle/later_form_abilities_test.gd::test_mimicry_keeps_a_type_added_but_the_terrain_s_own`,
`tests/battle/later_form_abilities_test.gd::test_mimicry_says_nothing_when_it_has_that_type_already`

### ABL-236 Guard Dog gains Attack from Intimidate and is not made to leave

Its banner, then a stage of Attack. Roar, Dragon Tail and Red Card leave it on
the field, but from a mold breaker's move.

- **Given** Guard Dog, **when** a foe with Intimidate comes in, **then**
  Attack +1.

Tests: `tests/battle/later_guard_abilities_test.gd::test_guard_dog_gains_attack_from_intimidate`,
`tests/battle/later_guard_abilities_test.gd::test_guard_dog_is_not_made_to_leave`

### ABL-237 Hunger Switch changes form at each end of turn

Form 0 to 1 and back, unsaid; not one transformed. Leaving, it is in form 0
again.

- **Given** Hunger Switch in form 0, **when** two turns end, **then** form 1,
  then 0.

Tests: `tests/battle/later_form_abilities_test.gd::test_hunger_switch_changes_form_each_turn_and_leaves_as_it_came`,
`tests/battle/later_form_abilities_test.gd::test_hunger_switch_does_nothing_to_one_transformed_or_of_one_form`

### ABL-238 Ice Face keeps a physical blow off once

In form 0: its banner, no HP lost, form 1. Not a special blow, nor a mold
breaker's.

- **Given** Ice Face in form 0, **when** hit by Tackle twice, **then** hurt by
  the second alone.

Tests: `tests/battle/later_form_abilities_test.gd::test_ice_face_keeps_a_physical_blow_off_once`,
`tests/battle/later_form_abilities_test.gd::test_ice_face_lets_a_special_or_a_mold_breaker_s_blow_through`

### ABL-239 Ice Face is whole again with hail or snow

As it starts, or as the holder comes in in it: its banner, then form 0. Broken
in it, it stays so, out of the field too; whole once fainted.

- **Given** Ice Face in form 1, **when** snow starts, **then** form 0.

Tests: `tests/battle/later_form_abilities_test.gd::test_ice_face_comes_back_with_hail_or_snow`,
`tests/battle/later_form_abilities_test.gd::test_ice_face_stays_broken_out_of_the_field_till_it_comes_in_the_snow`,
`tests/battle/later_form_abilities_test.gd::test_ice_face_is_whole_again_once_fainted`

### ABL-240 Gulp Missile catches a prey with Surf or Dive

Their blow dealt, in form 0: form 1 above half its HP, else 2, unsaid. Lost as
it leaves the field.

- **Given** Gulp Missile at full HP, **when** its Surf hits, **then** form 1.

Tests: `tests/battle/later_form_abilities_test.gd::test_gulp_missile_catches_a_prey_by_its_hp_with_surf_or_dive_alone`,
`tests/battle/later_form_abilities_test.gd::test_gulp_missile_catches_nothing_transformed_or_fainted`,
`tests/battle/later_form_abilities_test.gd::test_gulp_missile_loses_its_prey_as_it_leaves`

### ABL-241 Gulp Missile spits its prey at who hits it

Its banner, a quarter of the attacker's max HP lost (not with Magic Guard),
its Defense -1 (form 1) or paralyzed (form 2), then form 0; even knocked out.

- **Given** Gulp Missile in form 2, **when** hit, **then** the attacker
  paralyzed, a quarter of its HP lost.

Tests: `tests/battle/later_form_abilities_test.gd::test_gulp_missile_spits_its_prey_at_who_hits_it`,
`tests/battle/later_form_abilities_test.gd::test_gulp_missile_spits_even_knocked_out_and_magic_guard_loses_no_hp`

### ABL-242 Zero to Hero takes its form 1 as it leaves

Standing; it keeps it till the battle ends. Coming in again: its banner, then
"{pokemon} underwent a heroic transformation!", once.

- **Given** Zero to Hero, **when** switched out and in, **then** form 1, said
  once.

Tests: `tests/battle/later_form_abilities_test.gd::test_zero_to_hero_changes_as_it_leaves_and_says_so_once_back`,
`tests/battle/later_form_abilities_test.gd::test_zero_to_hero_does_nothing_to_one_fainted_or_of_one_form`

### ABL-243 Neutralizing Gas suppresses the other abilities on the field

As its holder comes in, before anything else: its banner, "Neutralizing gas
filled the area!", then every other battler there has no ability (Intimidate
scares no one, a primal weather ends, an illusion wears off), and those who
come after too, unsaid. One leaving stays so till it is out (Regenerator
heals nothing).

- **Given** Intimidate facing Neutralizing Gas, **when** the battle starts,
  **then** the gas's words alone, no stat lowered.

Tests: `tests/battle/neutralizing_gas_test.gd::test_the_gas_comes_before_any_entry_and_silences_the_others`,
`tests/battle/neutralizing_gas_test.gd::test_who_comes_in_the_gas_has_no_ability_and_nothing_is_said_again`,
`tests/battle/neutralizing_gas_test.gd::test_the_weather_is_felt_again_as_the_gas_silences_air_lock`,
`tests/battle/neutralizing_gas_test.gd::test_a_primal_weather_ends_as_the_gas_comes`,
`tests/battle/neutralizing_gas_test.gd::test_an_illusion_wears_off_in_the_gas`,
`tests/battle/neutralizing_gas_test.gd::test_an_ability_acting_as_one_leaves_does_nothing_in_the_gas`

### ABL-244 Some abilities are kept from the gas

Those of `NEVER_NEUTRALIZED` (`battle_gas.gd`: Disguise, Ice Face,
Multitype…) and the one an Ability Shield keeps, as it keeps Good as Gold,
Mirror Armor, Wind Rider, Purifying Salt and Ice Face from a mold breaker.

- **Given** Intimidate with an Ability Shield, **when** it faces Neutralizing
  Gas, **then** it scares.

Tests: `tests/battle/neutralizing_gas_test.gd::test_some_abilities_are_never_neutralized`,
`tests/battle/neutralizing_gas_test.gd::test_an_ability_shield_keeps_its_holder_s`,
`tests/battle/later_form_abilities_test.gd::test_an_ability_shield_keeps_the_later_abilities_from_a_mold_breaker`

Why: Better than the reference, which keeps every ability no move changes
(Hunger Switch, Protosynthesis, Commander); the main games suppress those
(Bulbapedia and Poképédia).

### ABL-245 The abilities come back as the gas goes

Its last holder fainted, its ability changed or suppressed, or about to leave
the field: "The effects of the neutralizing gas wore off!", then each ability
comes in as on entering, the fastest first, but Unnerve and Imposter, silent.
Nothing said once the battle is over. One off the field has its own.

- **Given** Neutralizing Gas facing Intimidate, **when** it is switched out,
  **then** the words, then Intimidate on it, not on who replaces it.

Tests: `tests/battle/neutralizing_gas_test.gd::test_the_abilities_come_back_as_on_entering_before_the_holder_leaves`,
`tests/battle/neutralizing_gas_test.gd::test_the_gas_ends_as_its_holder_faints`,
`tests/battle/neutralizing_gas_test.gd::test_the_gas_ends_as_its_holder_faints_out_of_an_action`,
`tests/battle/neutralizing_gas_test.gd::test_one_rotated_out_has_its_ability_back_unsaid`,
`tests/battle/neutralizing_gas_test.gd::test_the_gas_ends_as_its_holder_s_ability_is_suppressed_or_changed`,
`tests/battle/neutralizing_gas_test.gd::test_the_gas_stays_while_another_holder_does`,
`tests/battle/neutralizing_gas_test.gd::test_nothing_is_said_when_the_battle_ends_with_the_gas`,
`tests/battle/neutralizing_gas_test.gd::test_unnerve_and_imposter_come_back_unsaid`,
`tests/battle/neutralizing_gas_test.gd::test_the_gas_ends_for_the_fastest_first`,
`tests/battle/neutralizing_gas_test.gd::test_a_neutralized_one_has_its_ability_back_off_the_field`

Why: Better than the reference, which gives them back once the holder left;
the main games', before (Bulbapedia and Poképédia).

### ABL-246 Protosynthesis raises its holder's highest stat in the sun

Its banner, "The harsh sunlight activated {pokemon}'s Protosynthesis!",
"{pokemon}'s Attack was heightened!": × 1.3, Speed × 1.5. Its stages count;
of a tie, Attack, Defense, Sp. Atk, Sp. Def, then Speed. The stat stays the
same till the sun ends, said; even under a Utility Umbrella; not one
transformed.

- **Given** a holder of even stats, **when** the sun comes, **then** Attack
  × 1.3 till it ends.

Tests: `tests/battle/paradox_abilities_test.gd::test_each_stat_may_be_the_one_raised`,
`tests/battle/paradox_abilities_test.gd::test_a_blow_dealt_and_taken_feels_the_raise`,
`tests/battle/paradox_abilities_test.gd::test_the_sun_of_desolate_land_too`,
`tests/battle/paradox_abilities_test.gd::test_a_tie_goes_to_the_first_and_the_stages_count`,
`tests/battle/paradox_abilities_test.gd::test_the_raise_keeps_its_stat_then_ends_with_the_sun`,
`tests/battle/paradox_abilities_test.gd::test_another_item_or_ability_raises_nothing`,
`tests/battle/paradox_abilities_test.gd::test_a_transformed_one_raises_nothing`

Why: Better than the reference, which draws the stat anew at each change of
weather and says nothing as the raise ends.

### ABL-247 Quark Drive does the same on Electric Terrain

With its own words; grounded or not.

- **Given** Quark Drive, **when** Electric Terrain starts then ends, **then**
  its highest stat raised, then no more.

Tests: `tests/battle/paradox_abilities_test.gd::test_quark_drive_on_electric_terrain_alone`

### ABL-248 A Booster Energy does it without the sun nor the terrain

As its holder comes in, or once the sun or the terrain ended: the item's
banner, "{pokemon} used its Booster Energy to activate Protosynthesis!", the
item used up. The raise lasts till the holder leaves the field, whatever the
weather.

- **Given** Protosynthesis with a Booster Energy in the sun, **when** the sun
  ends, **then** its end said, then the item used.

Tests: `tests/battle/paradox_abilities_test.gd::test_the_booster_is_used_up_as_the_holder_comes_in_and_lasts`,
`tests/battle/paradox_abilities_test.gd::test_the_booster_waits_for_the_sun_to_end`,
`tests/battle/paradox_abilities_test.gd::test_the_raise_is_gone_as_it_leaves_then_begins_anew`

### ABL-249 Commander puts Tatsugiri in Dondozo's mouth

On the field together, either coming last: its banner, "{pokemon} was
swallowed by {target} and became {target}'s commander!", the ally's five
stats +2. One ally has one commander, once.

- **Given** a double, Tatsugiri with Commander, **when** Dondozo comes in,
  **then** its five stats +2.

Tests: `tests/battle/commander_test.gd::test_it_commands_as_it_comes_in_with_its_ally_raised`,
`tests/battle/commander_test.gd::test_it_commands_its_ally_coming_later_too`,
`tests/battle/commander_test.gd::test_no_command_without_the_two_species`,
`tests/battle/commander_test.gd::test_a_second_commander_finds_no_room`,
`tests/battle/commander_test.gd::test_a_commander_takes_one_ally_alone`,
`tests/battle/commander_test.gd::test_one_leaving_or_fainted_commands_no_one_coming`,
`tests/battle/commander_test.gd::test_one_leaving_beside_a_dondozo_commands_no_one`

### ABL-250 The commander is out of reach and does nothing

No choice is asked, a move already chosen or charging is dropped, and no move
reaches it; a sandstorm or poison still hurts it. It is back once its ally
faints.

- **Given** a commander, **when** a foe aims Tackle at it, **then** it
  avoids it.

Tests: `tests/battle/commander_test.gd::test_the_commander_does_nothing_and_is_not_asked`,
`tests/battle/commander_test.gd::test_no_move_reaches_the_commander`,
`tests/battle/commander_test.gd::test_the_commander_s_own_charge_is_over`,
`tests/battle/commander_test.gd::test_a_move_locked_in_is_over_at_once`,
`tests/battle/commander_test.gd::test_a_sandstorm_still_hurts_the_commander`,
`tests/battle/commander_test.gd::test_the_commander_comes_back_as_its_ally_faints`

### ABL-251 Neither the commander nor its ally leaves the field

A switch is refused, "{pokemon} can't escape!", or not made if chosen before;
Whirlwind fails; U-turn only hits. The ally stays held once its commander
fainted.

- **Given** a commanded Dondozo, **when** it uses U-turn, **then** its blow is
  dealt and it stays.

Tests: `tests/battle/commander_test.gd::test_neither_leaves_the_field`,
`tests/battle/commander_test.gd::test_another_s_switch_is_not_refused`,
`tests/battle/commander_test.gd::test_a_switch_chosen_before_the_command_is_not_made`,
`tests/battle/commander_test.gd::test_u_turn_deals_its_blow_and_its_user_stays`,
`tests/battle/commander_test.gd::test_its_ally_stays_held_once_the_commander_faints`

### ABL-252 Opportunist takes the rises of a foe's stats

Once the action is over, those of one stat added up; at once outside one: its
banner, then each rise. Not an ally's, nor one taken by copying (another
Opportunist, a Mirror Herb).

- **Given** Opportunist, **when** a foe raises its Attack by 1 and its Speed by
  2 in a move, **then** its own too, one banner, after the move.

Tests: `tests/battle/opportunist_test.gd::test_each_rise_is_taken_once_the_move_is_over`,
`tests/battle/opportunist_test.gd::test_the_rises_of_one_stat_add_up`,
`tests/battle/opportunist_test.gd::test_outside_an_action_at_once_and_not_a_fall`,
`tests/battle/opportunist_test.gd::test_two_opportunists_do_not_copy_each_other`,
`tests/battle/opportunist_test.gd::test_an_ally_s_rise_is_not_taken`,
`tests/battle/opportunist_test.gd::test_one_fainted_takes_nothing`

Why: Better than the reference, which copies each rise as it happens, in the
move; the main games add them up after it (Bulbapedia).

### ABL-253 Opportunist takes a foe's Focus Energy or Dragon Cheer

Its banner, "{pokemon} is getting pumped!", with the critical stages its own
type gets; not one focused already.

- **Given** Opportunist, **when** a foe uses Focus Energy, **then** its
  critical stage +2 too.

Tests: `tests/battle/opportunist_test.gd::test_focus_energy_is_taken_unless_focused_already`,
`tests/battle/opportunist_test.gd::test_a_focus_taken_by_copying_is_not_taken`,
`tests/battle/opportunist_test.gd::test_dragon_cheer_is_taken_by_the_holder_s_own_type`
