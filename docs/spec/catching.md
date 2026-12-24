# Catching

This page states what the engine does today when the player opens the bag
in a battle and throws a ball, and why where it differs from the reference.
Where a Pokémon caught goes once the party is full is the boxes' business,
on [Boxes](boxes.md); the party itself is on [Pokémon](pokemon.md). How to
use it: the wiki's
[Make an item work in battle](../wiki/Make-an-item-work-in-battle.md),
[Start a wild battle](../wiki/Start-a-wild-battle.md) and
[Store Pokémon in boxes](../wiki/Store-Pokemon-in-boxes.md).

## The bag in battle

### CAT-001 The bag in battle shows the battle's pockets and only the items usable in a battle

The `bag` config's `battle_pockets`; an item not for battles is left out,
even when searched.

- **Given** a Potion not for battles and an Antidote for battles, **when**
  the bag opens in a battle, **then** only the Antidote is shown, and a
  search for "o" finds it alone.

Tests: `tests/bag/bag_screen_actions_test.gd::test_the_battle_mode_shows_its_pockets_the_items_for_battles_and_says_a_refusal`,
`tests/bag/bag_screen_actions_test.gd::test_the_battle_mode_leaves_out_the_items_not_for_battles_even_found`

### CAT-002 An item that cannot be used now is refused with its reason, and the bag stays open

An item not for battles, one not in the bag, or one with no battle
effect: "{player}! This isn't the time for that!". An item that would do
nothing to the Pokémon chosen: "It won't have any effect.". Nothing is
spent and the turn is not chosen.

- **Given** a Potion and a Pokémon at full HP, **when** the player uses it
  on that Pokémon, **then** "It won't have any effect.", the Potion kept,
  and the player still chooses.

Tests: `tests/battle/battle_items_test.gd::test_refused_an_item_not_for_battles_one_not_in_the_bag_one_without_effect`,
`tests/bag/bag_screen_actions_test.gd::test_the_battle_mode_shows_its_pockets_the_items_for_battles_and_says_a_refusal`

Why: the reference uses up an item with no battle effect for nothing.
Chosen by Ludovic, 2026-12-06.

### CAT-003 Each item goes to no one, to the Pokémon out, or to a Pokémon of the party

A ball and a Poké Doll ask for no one; an X item goes to the Pokémon out;
a medicine and an Ether to the Pokémon chosen in the party, an Ether
asking the move too.

- **Given** an Ether, **when** it is chosen, **then** the party opens,
  then the move to restore is asked.

Tests: `tests/battle/battle_items_test.gd::test_where_each_item_goes_none_the_active_battler_or_a_pokemon_of_the_party`

### CAT-004 The party in battle marks who can take the item, says a refusal, and asks the move on the summary

"Use on which Pokémon?"; each Pokémon noted "ABLE!" or "UNABLE!". For an
Ether, the summary shows the battle's moves, the cursor on the first one
it can help, and "Restore PP to which move?".

- **Given** a Potion and a Pokémon it cannot help, **when** the player
  picks it, **then** "It won't have any effect." and the party stays
  open.

Tests: `tests/party/party_screen_test.gd::test_the_battle_item_mode_notes_who_can_take_it_says_a_refusal_and_asks_the_move`

### CAT-005 Cancel on the party goes back to the bag, and on the bag to the battle's menu

- **Given** the party open for a Potion, **when** the player cancels twice,
  **then** the battle's menu, nothing used.

Tests: `tests/battle/battle_screen_test.gd::test_cancel_on_the_party_goes_back_to_the_bag_and_on_the_bag_to_the_menu`

### CAT-006 An item is used before the foe's moves, even a quicker one, and takes the turn

Its Pokémon itself changes at the end of the battle.

- **Given** a Potion on the player's Pokémon and a foe using Quick
  Attack, **when** the turn is played, **then** "Red used Potion.", the
  HP bar, "Plainmon's HP was restored.", then the foe's move.

Tests: `tests/battle/battle_items_test.gd::test_a_potion_heals_the_battler_before_the_foe_s_quicker_move_its_pokemon_at_the_end`,
`tests/battle/battle_screen_test.gd::test_a_potion_from_the_bag_on_the_pokemon_the_party_screen_gives_then_the_foe_s_turn`

### CAT-007 A battle and the bag out of battle follow one rule of healing

A Potion at full HP, an Antidote with no poison, a Revive on a Pokémon
standing, or one giving no HP: refused in both.

- **Given** the same Pokémon and the same item, **when** asked in a battle
  and on the map, **then** the same answer.

Tests: `tests/battle/battle_items_test.gd::test_the_bag_and_a_battle_read_one_rule_of_healing`

### CAT-008 A Revive works only on a fainted Pokémon, which stays on the bench

- **Given** a fainted Pokémon on the bench, **when** a Revive is used on
  it, **then** half its HP back, and it is not sent out.

Tests: `tests/battle/battle_items_test.gd::test_a_revive_only_on_a_fainted_one_back_on_the_bench`

### CAT-009 A Full Restore heals, cures with its words and ends confusion

It is refused when there is nothing it can do: full HP and a status it
does not cure, or a fainted Pokémon. Confusion alone is enough.

- **Given** a burnt, confused Pokémon, **when** a Full Restore is used,
  **then** the HP restored, "burn was healed", "snapped out of its
  confusion", in that order.

Tests: `tests/battle/battle_items_test.gd::test_a_full_restore_heals_cures_with_its_words_and_ends_confusion`

### CAT-010 An Ether restores the move chosen; on a move already full, it is kept

- **Given** an Ether on Growl at 2 PP, **when** it is used, **then** "PP was
  restored." and Growl full.
- **Given** an Ether on a full move, **when** it is used, **then** "But it
  had no effect!" and the Ether back in the bag.

Tests: `tests/battle/battle_items_test.gd::test_an_ether_gives_pp_to_the_move_chosen`,
`tests/battle/battle_items_test.gd::test_an_ether_on_a_full_move_has_no_effect_and_goes_back`

### CAT-011 An X item raises its stat by its count, never past +6, and adds friendship

Refused at +6, and for a Pokémon not out.

- **Given** an X Attack of 2, **when** it is used, **then** "rose
  sharply!", attack +2, friendship +1.

Tests: `tests/battle/battle_items_test.gd::test_an_x_attack_raises_its_stat_by_its_count_never_past_6`

### CAT-012 A Dire Hit raises the critical stage by 2, once

- **Given** a Dire Hit, **when** it is used, **then** "used the Dire Hit to
  get pumped!"; a second is refused.

Tests: `tests/battle/battle_items_test.gd::test_a_dire_hit_raises_the_critical_stage_by_2_once`

### CAT-013 A Guard Spec keeps the foe from lowering the side's stats for 5 turns

The side still lowers its own; a second is refused while it lasts.

- **Given** a Guard Spec, **when** the foe uses Growl, **then** "Your team
  became shrouded in mist!", "is protected by the mist!", no stage lost;
  after its turns, "no longer protected by mist!" and Growl works.

Tests: `tests/battle/battle_items_test.gd::test_a_guard_spec_keeps_the_foe_from_lowering_stats_for_5_turns`

### CAT-014 A Poké Doll runs away at once, never from a trainer nor a battle with no escape

- **Given** a wild battle, **when** a Poké Doll is used, **then** "You used
  Poké Doll.", "You got away safely!", the battle `fled`.

Tests: `tests/battle/battle_items_test.gd::test_a_poke_doll_runs_away_at_once_never_from_a_trainer`

### CAT-015 An item not used up stays in the bag

- **Given** a Blue Flute not consumed, **when** it wakes a Pokémon,
  **then** the Blue Flute is still there.

Tests: `tests/battle/battle_items_test.gd::test_an_item_not_used_up_stays_in_the_bag`

## Throwing a ball

### CAT-016 A ball's chance follows the HP left, the status and the ball's rate

Sleep and the freeze weigh more than a burn, poison or paralysis.

- **Given** a Poké Ball on a Pokémon of catch rate 45 at full HP, **when**
  its chance is counted, **then** 15; asleep or frozen, 37; burnt,
  poisoned, badly poisoned or paralysed, 22; a Great Ball of 1.5, 22.

Tests: `tests/battle/catch_test.gd::test_the_rate_by_hp_and_status_as_the_reference_s`

### CAT-017 Each ball's rule raises its chance in its own case

Quick, Fast, Net (against a Water type), Dive (surfing or fishing), Lure
(fishing), Dusk (night), Level (the player's Pokémon far above), Nest
(a low level), Repeat (a species caught), Dream (asleep), Timer (the
turns), Love (the same species, the other gender), Heavy (weight), Moon
(a form that evolves by a Moon Stone).

- **Given** a Dusk Ball, **when** thrown by day and at night, **then** the
  night's chance is higher.
- **Given** a Heavy Ball on a light Pokémon of a low catch rate, **when**
  its chance is counted, **then** it may fall to 0.
- **Given** a Quick Ball, **when** thrown at the first turn, **then**
  raised; later, 15. A Net Ball against a Bug type, raised; against a
  Fire type, 15. A Fast Ball against a species of base Speed 99, 15.

Tests: `tests/battle/catch_test.gd::test_each_ball_s_rule_alone`,
`tests/battle/catch_test.gd::test_the_level_ball_by_how_far_above_the_heavy_ball_added_and_bounded`,
`tests/battle/catch_test.gd::test_the_love_ball_against_the_same_species_of_the_other_gender`,
`tests/battle/catch_test.gd::test_the_moon_ball_against_a_pokemon_whose_form_evolves_by_a_moon_stone`

### CAT-018 The Moon Ball reads the Pokémon's own form

- **Given** a second form that evolves by a Moon Stone while the first
  does not, **when** the Moon Ball is thrown at the second, **then** its
  bonus counts; the other way round, it does not.

Tests: `tests/battle/catch_test.gd::test_the_moon_ball_reads_the_pokemon_s_own_form_not_the_first`

Why: the reference reads the species' first form.

### CAT-019 An Ultra Beast is caught at a tenth by any ball but the Beast Ball

The `battle` config's `ultra_beasts`.

- **Given** an Ultra Beast, **when** a Poké Ball is thrown, **then** a
  tenth of the chance; a Beast Ball, five times.

Tests: `tests/battle/catch_test.gd::test_the_ultra_beasts_at_a_tenth_by_any_ball_but_the_beast_ball`

Why: the reference's Beast Ball bonus never applies, so every ball gets
the tenth.

### CAT-020 A Master Ball always catches, even an Ultra Beast

- **Given** an Ultra Beast of catch rate 3, **when** a Master Ball is
  thrown, **then** three shakes and caught.

Tests: `tests/battle/catch_test.gd::test_a_master_ball_always_catches_even_an_ultra_beast`

Why: the reference puts the Master Ball through the formula, where it can
fail.

### CAT-021 A ball shakes up to three times, as drawn, and four tests catch

- **Given** any seed, **when** a Poké Ball is thrown, **then** the shakes
  and the catch drawn as the reference's tests.

Tests: `tests/battle/catch_test.gd::test_the_shakes_as_the_reference_draws_them`

### CAT-022 A critical capture comes from 31 species caught, and needs one shake test

- **Given** 30 species caught, **when** balls are thrown, **then** never a
  critical capture; from 31, some.
- **Given** a critical capture, **when** it is drawn, **then** one shake,
  caught or not.

Tests: `tests/battle/catch_test.gd::test_a_critical_capture_by_species_caught_one_shake_test`

Why: the reference's critical capture catches at once.

### CAT-023 A Pokémon broken free says how close it was, then the foe plays its turn

"Oh no! The Pokémon broke free!", "Aww! It appeared to be caught!",
"Aargh! Almost had it!", "Gah! It was so close, too!", by the shakes.

- **Given** a Poké Ball that draws no shake, **when** it is thrown,
  **then** no shake sound, the ball breaks, "Oh no! The Pokémon broke
  free!", then the wild Pokémon's move.

Tests: `tests/battle/catch_test.gd::test_broken_free_the_foe_s_turn_after`,
`tests/battle/battle_screen_test.gd::test_a_ball_broken_free_shakes_as_many_times_as_drawn_then_the_foe_s_turn`

### CAT-024 A ball at a trainer's Pokémon, one that can't be caught or one the game forbids is blocked and given back

"The Trainer blocked your Poké Ball! Don't be a thief!"; the turn is
spent. With the `battle` config's `blocked_ball_lost`, the ball is lost.
A ball of the `thief` flag (Studio's Rocket Ball) is not blocked by a
trainer and takes the Pokémon.

- **Given** a trainer battle, **when** a Poké Ball is thrown, **then** it
  is blocked and the bag still holds it; a thief's ball, **then** the
  Pokémon is caught.

Tests: `tests/battle/catch_test.gd::test_blocked_by_a_trainer_a_species_never_caught_or_the_flag_the_ball_back`

Why: the reference gives the ball back; the main games lose it. Kept,
with a setting. Chosen by Ludovic, 2026-12-06.

### CAT-025 A ball is refused when there is no room left anywhere, or at a Pokémon out of reach

With a full party and full boxes that do not grow: "There's no room left
for another Pokémon!".

- **Given** a full party and one full box that does not grow, **when** a
  ball is chosen, **then** it is refused.
- **Given** a wild Pokémon that used Fly, **when** the player chooses a
  ball, **then** "It's no good! It's impossible to aim at a Pokémon that's
  not in sight!"; after its blow, the ball can be thrown.

Tests: `tests/battle/catch_test.gd::test_a_ball_refused_with_no_room_anywhere`,
`tests/battle/catch_test.gd::test_a_ball_refused_at_a_pokemon_out_of_reach`

### CAT-032 In a double, a ball is refused while two foes stand, and after the other Pokémon chose

The ball is thrown at once, as in a single, so only by the first of the
player's Pokémon to choose: "It's no good! It's impossible to aim unless
there is only one Pokémon!", else "It's impossible to aim without being
focused!".

- **Given** a wild double, **when** the player chooses a ball, **then**
  it is refused; **when** one foe has fainted and the player's first
  Pokémon chose a move, **then** the second's ball is refused too, the
  ball kept.
- **Given** the foe left in the second place, **when** the first's ball
  catches it, **then** the ball falls where it stood.

Tests: `tests/battle/double_battle_test.gd::test_a_ball_is_refused_while_two_foes_stand_and_after_the_other_chose`,
`tests/battle/double_screen_test.gd::test_a_ball_at_the_foe_left_in_the_second_place_goes_there`

### CAT-033 In a Safari battle, each throw starts from the species' own catch rate at the catch stage

The rate times the stage (BTL-323), between 1 and 255, then the ball's own;
nothing kept from a throw to the next. A species of rate 0 stays never
caught.

- **Given** a rate of 45 at stage 2, **when** two balls are thrown, **then**
  90 each time; at stage −2, 22.5.

Tests: `tests/battle/safari_battle_test.gd::test_each_throw_starts_from_the_species_own_catch_rate`,
`tests/battle/safari_battle_test.gd::test_a_species_never_caught_stays_so_whatever_the_bait`

Why: The reference writes the changed rate over the Pokémon's own, so the
next throw multiplies it again. Chosen by Ludovic, 2026-12-24.

## Caught

### CAT-026 Caught: "Gotcha!", the experience, then the battle ends `caught`

The ball is spent; the player's Pokémon gain their experience as for a
win.

- **Given** a Master Ball, **when** it catches, **then** the throw,
  "Gotcha! Flamon was caught!", then the experience, and the result
  `caught`.

Tests: `tests/battle/catch_test.gd::test_caught_gotcha_the_experience_the_battle_over`

### CAT-027 After a catch: the Pokédex entry for a new species, the nickname question, then the party or a box

The entry only for a species never caught, and only with the Pokédex
open; the question only when the `battle` config's `nickname_question`
is on. A full party sends it to a box: "Flamon has been transferred to
Box 1!".

- **Given** a new species and room in the party, **when** it is caught,
  **then** "Gotcha!", "Flamon's data was added to the Pokédex.", its
  entry, "Give a nickname to the Flamon you caught?", then the party.
- **Given** a species already caught, **when** it is caught again,
  **then** no entry.

Tests: `tests/battle/battle_screen_test.gd::test_a_ball_from_the_bag_catches_the_pokemon_its_entry_its_nickname_then_the_party`,
`tests/battle/battle_screen_test.gd::test_a_full_party_boxes_the_caught_one_no_nickname_no_entry_with_the_pokedex_closed`,
`tests/battle/battle_screen_test.gd::test_a_species_already_caught_no_entry_its_name_kept_no_nickname`,
`tests/battle/battle_screen_test.gd::test_no_nickname_question_when_the_config_says_none`

Why: the reference gives the experience last, after the naming; the
engine takes the main games' order. Chosen by Ludovic, 2026-12-06.

### CAT-028 The Pokémon caught keeps its ball, its level, the time, and what its ball does

The battle's HP and status are written back on it first. A Friend Ball
sets its friendship, a Heal Ball heals it; a plain ball changes neither.

- **Given** a Friend Ball that heals, at level 7, **when** the Pokémon is
  caught, **then** its ball, friendship 200, full HP, no status, the time
  and level 7 kept.

Tests: `tests/battle/catch_test.gd::test_the_one_caught_kept_with_its_ball_its_level_what_its_ball_does_then_received`,
`tests/battle/catch_test.gd::test_a_ball_without_effects_keeps_its_hp_and_friendship`,
`tests/battle/catch_test.gd::test_nothing_kept_without_a_pokemon_caught`

### CAT-029 A catch marks the species caught, and counts for the quests, not as a Pokémon beaten

The quests record a catch, a Pokémon seen and one beaten; the Pokédex's
"beaten" count does not grow.

- **Given** a quest to catch, **when** a Flamon is caught, **then** the
  quests hear "catch", "see" and "beat", and the Pokédex has it caught.

Tests: `tests/battle/battle_screen_test.gd::test_a_ball_from_the_bag_catches_the_pokemon_its_entry_its_nickname_then_the_party`

### CAT-034 A generation gives seven balls their rate

The `rules` config's `net_ball_rate`, `repeat_ball_rate`, `dusk_ball_rate`,
`lure_ball_rate`, `quick_ball_rate`, `dream_ball_rate` and `timer_ball_step`,
given by its `generation` (FND-060):

- Net, Repeat: ×3 up to the sixth, ×3.5 from the seventh;
- Dusk: ×3.5 up to the sixth, ×3 from the seventh;
- Lure: ×5 in the seventh, ×3 in the others;
- Quick: ×4 in the fourth, ×5 from the fifth;
- Dream, asleep: ×1 from the fifth to the seventh, ×4 from the eighth;
- Timer: +0.1 a turn in the fourth, +0.3 from the fifth, up to ×4.

- **Given** generation 7, **when** a Net Ball is thrown at a Water type, **then**
  its rate ×3.5; at a Fire type, ×1.

Tests: `tests/battle/generation_balls_test.gd::test_each_ball_s_rate_by_generation`,
`tests/battle/generation_balls_test.gd::test_the_timer_ball_rises_slower_in_the_fourth`

Why: Lure Ball from the eighth: the sources disagree (×4, ×5), so the engine's.

### CAT-035 The Heavy Ball adds by other weights from the seventh generation

`heavy_ball_weights` and `heavy_ball_added`: −20 under 100 kg, then 0, +20, +30
from 100, 200 and 300 kg; up to the sixth, the engine's.

- **Given** generation 7, **when** it is thrown at a Pokémon of 300 kg, **then**
  its species' rate +30; without a generation, +20.
- **Given** a Safari battle's catch stage at 2, **when** it is thrown, **then**
  the species' rate is doubled first, then the ball adds.

Tests: `tests/battle/generation_balls_test.gd::test_the_heavy_ball_adds_by_other_weights_from_the_seventh`,
`tests/battle/generation_balls_test.gd::test_a_safari_stage_changes_the_rate_before_the_ball_s_rule`

### CAT-030 A throw plays the ball's sounds, then the catch's music

- **Given** a Master Ball, **when** it catches, **then** the ball sent,
  opened, three bounces, three shakes, the catch, then the catch's music
  and the wild victory's.

Tests: `tests/battle/battle_screen_test.gd::test_a_ball_from_the_bag_catches_the_pokemon_its_entry_its_nickname_then_the_party`

### CAT-031 In a Studio project, each ball gets its rule, its rate and what it does

See STU-059.
