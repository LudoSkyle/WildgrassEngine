# Moves

This page states what the engine's common move procedures do today, and why
where they differ from the reference: damage of their own, moves over
several turns, hindrances, healing and the side, weather and terrain moves,
switches and items, the effects of a double battle. The plain blow, stat
and status moves are the battles page's. How to use them: the wiki's [Add a move](../wiki/Add-a-move.md),
[Write a move effect](../wiki/Write-a-move-effect.md) and
[Tune battles](../wiki/Tune-battles.md).

## Every procedure

### MOV-001 A target is checked for immunity, then for what keeps it off, then for accuracy

A move that reaches no target fails with its reason: `immunity`,
`blocked`, `accuracy` or `no_target`.

- **Given** Tackle on a Ghost, **when** it is used, **then** it fails for
  `immunity`; on a target behind a shield, for `blocked`; missed, for
  `accuracy`.
- **Given** an immune target whose evasion is +6, **when** a move of
  accuracy 1 is used on it, **then** "It doesn't affect…", never
  "avoided".

Tests: `tests/battle/procedure_damage_test.gd::test_a_failure_is_given_its_reason`

Why: the reference checks accuracy first, then immunity, then Protect: an
immune target or a Protect user is "missed". The engine takes the main
games' order.

### MOV-002 Each move used is remembered, with whether it reached its target

A move its user was kept from using (asleep, paralysed) is remembered as
a failure.

- **Given** Tackle that hit, then Guillotine that failed, **when** the
  user's history is read, **then** Guillotine last, a failure; its last
  success Tackle, a turn before.

Tests: `tests/battle/procedure_damage_test.gd::test_a_move_s_use_is_remembered_with_whether_it_reached_its_target`,
`tests/battle/procedure_damage_test.gd::test_a_jump_kick_kept_from_its_user_does_not_crash`

### MOV-003 A blow's words come before the faint

The critical hit, the effectiveness, the recoil, the crash: said after
the HP bar, before "fainted".

- **Given** a critical hit knocking its target out, **when** it lands,
  **then** "A critical hit!" before "The wild … fainted!".
- **Given** Struggle's user at 1 HP, **when** it is hurt by the recoil,
  **then** the recoil's line before its faint.

Tests: `tests/battle/procedure_hits_test.gd::test_a_critical_hit_is_said_before_the_target_faints`,
`tests/battle/procedure_hits_test.gd::test_struggle_s_recoil_is_said_before_its_user_faints`,
`tests/battle/procedure_hits_test.gd::test_a_recoil_is_at_least_1_and_said_before_its_user_faints`,
`tests/battle/procedure_damage_test.gd::test_a_jump_kick_that_misses_crashes_its_user_before_it_faints`

Why: the reference says a fainted target's words before its critical hit
and effectiveness.

### MOV-004 A move's added effect is drawn for each target, and stops on the targets it missed

Its chance, the status picked among several (Tri Attack), a fang's status
or flinch: each target its own draws; the rest of the move goes on with
the targets it worked on. An added effect on its user alone (its stages,
its status) is drawn once, however many targets.

- **Given** Ember on two foes, **when** it is used a thousand times,
  **then** one alone is burnt about one time in five.

Tests: `tests/battle/status_test.gd::test_an_added_effect_is_drawn_for_each_target`,
`tests/battle/status_test.gd::test_the_status_picked_is_drawn_for_each_target`,
`tests/battle/status_test.gd::test_a_fang_draws_for_each_target_apart_or_not`,
`tests/battle/procedure_damage_test.gd::test_the_chain_stops_at_a_false_link_its_added_effect_drawn_for_each_target`,
`tests/battle/double_effects_test.gd::test_an_added_effect_on_its_user_is_drawn_once_on_several_targets`

Why: the reference draws once for all its targets: both foes burnt, or
neither. The engine draws for each, as the main games.

### MOV-005 A wrong number in the `battle` config's moves is reported and replaced by its default

- **Given** a game's config with `recoil_factor` 0 and empty
  `multi_hit_counts`, **when** it is read, **then** each is reported and
  the defaults, 4 and the main games' counts, are used.

Tests: `tests/battle/procedure_damage_test.gd::test_wrong_move_numbers_are_reset`,
`tests/battle/procedure_turns_test.gd::test_wrong_turn_numbers_are_reset`,
`tests/battle/procedure_hindrances_test.gd::test_the_config_s_hindrance_numbers_are_checked`,
`tests/battle/procedure_sides_test.gd::test_the_config_s_side_numbers_are_checked`,
`tests/battle/procedure_weather_test.gd::test_the_config_s_weather_numbers_are_checked`

## Damage of their own

### MOV-006 A multi-hit move hits as many times as drawn, and says how many

Drawn among the `battle` config's `multi_hit_counts`: 2 or 3 blows 35 %
each, 4 or 5 15 %, as the main games; a two-hit move always twice. "Hit 1
time!", "Hit 4 times!".

- **Given** Double Slap drawn to 4, **when** it is used, **then** four
  blows and "Hit 4 times!".

Tests: `tests/battle/procedure_hits_test.gd::test_a_multi_hit_move_hits_as_many_times_as_drawn_and_says_how_many`,
`tests/battle/procedure_hits_test.gd::test_the_blows_are_drawn_from_the_config_s_counts`,
`tests/battle/procedure_hits_test.gd::test_a_two_hits_move_always_hits_twice`,
`tests/battle/damage_test.gd::test_the_config_s_defaults_are_the_main_games_where_the_wikis_agree`

Why: Better than the reference: it draws 2 and 3 three times in eight, 4
and 5 once, the main games' before Generation V. The counts are in the
`battle` config, so a game may take the reference's. The main games'
where at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki say so and none says otherwise: Ludovic, 2026-12-15.
Why: the reference reads the English plural from a value its battle's
start left; the engine reads it from the count.

### MOV-007 The blows stop once the target faints; the effectiveness is said once, at the last blow landed

- **Given** Bullet Seed drawn to 5 on a foe that faints at the first,
  **when** it is used, **then** one blow, "It's super effective", the
  faint, then "Hit 1 time!".

Tests: `tests/battle/procedure_hits_test.gd::test_the_blows_stop_once_the_target_faints_its_effectiveness_said_then`,
`tests/battle/procedure_hits_test.gd::test_the_effectiveness_is_said_once_at_the_last_blow`

Why: the reference says the effectiveness only at the planned last blow,
so a target fainted before it hears none.

### MOV-008 A recoil move costs its user the damage over its factor, at least 1

The `battle` config's `recoil_factors`, else a quarter.

- **Given** Double-Edge, **when** it hits, **then** its user loses a third
  of the damage dealt, and "is damaged by the recoil!".

Tests: `tests/battle/procedure_hits_test.gd::test_a_recoil_move_costs_its_user_the_damage_over_its_factor`,
`tests/battle/procedure_hits_test.gd::test_a_recoil_is_at_least_1_and_said_before_its_user_faints`

### MOV-009 The player's last Pokémon and the foe's falling in one action lose the battle

- **Given** both last Pokémon at 1 HP, **when** a recoil move knocks the
  foe out and its user faints by the recoil, **then** the battle is lost.

Tests: `tests/battle/procedure_hits_test.gd::test_a_recoil_is_at_least_1_and_said_before_its_user_faints`

### MOV-010 A draining move gives back half the damage, or its own share; nothing at full HP

- **Given** Giga Drain, **when** it hits, **then** its user gets back half
  the damage, and "The wild … had its energy drained!" about the target.
- **Given** its user at full HP, **when** it hits, **then** nothing is
  given or said.

Tests: `tests/battle/procedure_hits_test.gd::test_a_draining_move_gives_back_half_the_damage_and_says_so`,
`tests/battle/procedure_hits_test.gd::test_a_move_of_its_own_factor_drains_three_quarters`,
`tests/battle/procedure_hits_test.gd::test_nothing_drained_at_full_hp`,
`tests/battle/procedure_damage_test.gd::test_healing_a_full_battler_gives_nothing`

### MOV-200 Dream Eater drains only a target asleep; one awake is not affected

As the reference: a drain as Giga Drain's, but a target that does not
act asleep is not affected, said as a type's immunity ("It doesn't
affect…"), nothing drained. Its type's immunity still counts on a
target asleep. Heal Block refuses it, as any drain.

- **Given** a foe asleep, **when** Dream Eater hits, **then** its user
  gets back half the damage, "had its energy drained!".
- **Given** a foe awake, **when** Dream Eater is used, **then** "It
  doesn't affect…", no damage, nothing drained.
- **Given** a foe asleep whose type keeps the move off, **when** it is
  used, **then** "It doesn't affect…", no damage.
- **Given** its user under Heal Block, **when** the moves are offered,
  **then** Dream Eater is not one of them.

Tests: `tests/battle/dream_eater_test.gd::test_it_drains_half_the_damage_of_a_sleeping_target`,
`tests/battle/dream_eater_test.gd::test_it_doesn_t_affect_a_target_awake`,
`tests/battle/dream_eater_test.gd::test_a_sleeping_target_its_type_keeps_off_is_not_affected`,
`tests/battle/dream_eater_test.gd::test_heal_block_refuses_it`,
`tests/battle/dream_eater_test.gd::test_acts_asleep_is_true_of_a_sleeping_pokemon_only`

### MOV-201 Facade's power doubles from a user burnt, paralysed or poisoned; Brine's on a target at half its HP or less

As the reference: Facade 70 → 140 from a user burnt, paralysed, poisoned
or badly poisoned, not asleep nor frozen; its burn halves nothing
(BTL-028 already skips it). Brine 65 → 130 on a target whose
HP is at most half its max HP, the half rounded down.

- **Given** Facade from a user burnt, **when** it hits, **then** its
  power is twice its own; from a user asleep or frozen, its own.
- **Given** a target burnt, **when** Facade is used, **then** its own
  power: it reads its user.
- **Given** a target at half its max HP, **when** Brine is used,
  **then** twice its power; one HP more, its own.

Tests: `tests/battle/power_doubled_test.gd::test_facade_doubles_from_a_user_burnt_paralysed_or_poisoned`,
`tests/battle/power_doubled_test.gd::test_facade_reads_its_user_not_its_target`,
`tests/battle/power_doubled_test.gd::test_brine_doubles_on_a_target_at_half_its_hp_or_less`

### MOV-202 Smelling Salts and Wake-Up Slap double on a target paralysed or asleep, then cure it

As the reference: Smelling Salts 70 → 140 on a target paralysed, then
"… was cured of paralysis."; Wake-Up Slap 70 → 140 on a target that acts
asleep (`acts_asleep()` of `WgBattle`), then "… woke up!". The cure is
sure, whatever the move's added effect chance. A target whose doll took
the blow is doubled against but not cured; one knocked out is not cured
either. A target of Comatose (ABL-077), never asleep, is doubled against
and still said to wake up if it stands, as the reference's.

- **Given** a foe paralysed, **when** Smelling Salts hits, **then** twice
  its power, then "… was cured of paralysis." and no status.
- **Given** a foe burnt, **when** Smelling Salts hits, **then** its own
  power and the burn kept.
- **Given** a foe asleep, **when** Wake-Up Slap hits, **then** twice its
  power, then "… woke up!".
- **Given** a foe paralysed behind a doll, **when** Smelling Salts hits
  the doll, **then** no cure.

Tests: `tests/battle/power_doubled_test.gd::test_smelling_salts_doubles_on_a_paralysed_target_then_cures_it`,
`tests/battle/power_doubled_test.gd::test_smelling_salts_cures_nothing_else`,
`tests/battle/power_doubled_test.gd::test_wake_up_slap_doubles_on_a_target_asleep_then_wakes_it`,
`tests/battle/power_doubled_test.gd::test_the_cure_is_sure_whatever_the_move_s_chance`,
`tests/battle/power_doubled_test.gd::test_a_doll_s_blow_doubles_but_cures_nothing`,
`tests/battle/power_doubled_test.gd::test_a_target_knocked_out_is_not_cured`,
`tests/battle/gated_moves_test.gd::test_comatose_acts_asleep_for_dream_eater_and_wake_up_slap`,
`tests/battle/gated_moves_test.gd::test_wake_up_slap_says_nothing_of_a_target_of_comatose_it_knocked_out`,
`tests/battle/gated_moves_test.gd::test_wake_up_slap_tells_one_waking_and_none_of_a_target_awake`

### MOV-204 Return's power is its user's friendship over 2.5; Acrobatics doubles from a user holding nothing

As the reference: Return's power is the friendship / 2.5, rounded down,
at least 1 (102 at 255). Acrobatics 55 → 110 from a user holding no
item, or holding a gem this very move uses up (its effect working, of
the move's type): the gem's boost too. Another item held, or a gem kept
off by Klutz, leaves it at 55.

- **Given** a friendship of 255, **when** Return hits, **then** a blow of
  102 power; of 101, 40; of 0, 1.
- **Given** a user holding nothing, **when** Acrobatics is used, **then**
  110 power; holding Leftovers, 55.
- **Given** a user holding the gem of its type, **when** Acrobatics is
  used, **then** 110 power; a Klutz holding it, 55.

Tests: `tests/battle/power_from_test.gd::test_return_s_power_is_the_friendship_over_2_5_at_least_1`,
`tests/battle/power_from_test.gd::test_a_power_from_its_move_is_the_blow_s`,
`tests/battle/power_from_test.gd::test_acrobatics_doubles_from_a_user_holding_nothing`,
`tests/battle/power_from_test.gd::test_acrobatics_doubles_with_a_gem_it_uses_up`,
`tests/battle/power_from_test.gd::test_acrobatics_doesn_t_double_from_a_klutz_holding_an_item`

### MOV-208 Each battler keeps the HP it lost, by turn, from whom and by which move

As the reference's damage history, kept the whole battle: each loss of HP
(`hurt()` of `WgBattle`) is kept in the battler's `damage_taken` with its
turn, the HP lost, the user and the move that dealt it (none for a loss
by no move), and whether it fainted. A blow its doll took is not kept.

- **Given** a Tackle that hurts the foe, **when** the turn is played,
  **then** the foe keeps the turn, the HP, the player's Pokémon and
  Tackle.
- **Given** a loss by no move that faints it, **when** it is kept,
  **then** no user, no move, fainted.
- **Given** a Tackle its doll takes, **when** it is played, **then**
  nothing is kept.

Tests: `tests/battle/blows_taken_test.gd::test_a_blow_is_kept_with_its_turn_its_user_its_move_and_its_hp`,
`tests/battle/blows_taken_test.gd::test_hp_lost_to_no_move_is_kept_with_no_user`,
`tests/battle/blows_taken_test.gd::test_a_blow_its_doll_took_is_not_kept`

### MOV-209 Revenge and Avalanche double on a target that hurt their user this turn; Assurance on a target hurt this turn

As the reference: Revenge and Avalanche 60 → 120 when their target dealt
some of their user's HP loss this turn; Assurance 60 → 120 when its
target lost HP this turn, whatever hurt it. A blow a doll took counts
for none of them. The engine doubles Assurance's and Avalanche's power
before the effects' factors, Revenge's way; the reference doubles them
after, a point apart at most once rounded.

- **Given** a foe's Tackle on the player's Pokémon, **when** its Revenge
  follows in the turn, **then** a blow of 120 power.
- **Given** a blow from another Pokémon, or last turn's, **when** Revenge
  is used, **then** 60.
- **Given** a foe that lost HP to no move this turn, **when** Assurance is
  used, **then** 120; the next turn, 60.

Tests: `tests/battle/blows_taken_test.gd::test_revenge_doubles_on_a_target_that_hurt_its_user_this_turn`,
`tests/battle/blows_taken_test.gd::test_revenge_and_avalanche_don_t_double_on_another_s_blow_or_last_turn_s`,
`tests/battle/blows_taken_test.gd::test_assurance_doubles_on_a_target_that_lost_hp_this_turn_whatever_hurt_it`

### MOV-212 A move's procedure may fail it before it reaches anyone, the tests of every move kept

"But it failed!" when `usable()` of its procedure says so, as the
reference's `move_usable_by_user`: a move of its first turn out (MOV-112),
a move of one species (MOV-113) and a procedure's own test (Follow Me's,
Last Resort's) alike.

- **Given** Follow Me or Last Resort made a move of another species,
  **when** it is used, **then** "But it failed!".

Tests: `tests/battle/double_effects_test.gd::test_follow_me_keeps_the_base_tests_of_a_move`,
`tests/battle/history_reads_test.gd::test_last_resort_keeps_the_base_tests_of_a_move`

### MOV-213 Stomping Tantrum doubles after its user's last use failed

As the reference: 75 → 150 when none of its user's uses on the turn of
its last one succeeded, whichever turn that was: a turn it could not
move (asleep, flinching) counts, a move blocked by Protect too. Its uses
before it was switched out count.

- **Given** a user whose last use failed, **when** Stomping Tantrum is
  used, **then** 150; after a success, or with no use yet, 75.
- **Given** a turn with a success then a failure (a move calling another),
  **when** Stomping Tantrum is used next, **then** 75.
- **Given** a user that slept last turn, **when** Stomping Tantrum is
  used, **then** 150.

Tests: `tests/battle/history_reads_test.gd::test_stomping_tantrum_doubles_after_its_user_s_last_use_failed`,
`tests/battle/history_reads_test.gd::test_stomping_tantrum_reads_the_whole_turn_of_its_user_s_last_use`,
`tests/battle/history_reads_test.gd::test_stomping_tantrum_doubles_after_a_turn_its_user_slept`

### MOV-214 Last Resort fails till its user used each of its other moves this battle

As the reference: "But it failed!" unless its user knows it and another
move, and chose and used each of its other moves this battle, a use that
failed counting, one before a switch too. A move another called (Mirror
Move's copy, kept `called` in the history) doesn't count. A Last Resort
its user doesn't know (a move calling it) fails.

- **Given** a user that hasn't used all its other moves, **when** Last
  Resort is used, **then** "But it failed!", its target unhurt.
- **Given** each other move used once, one failed, **when** Last Resort
  is used, **then** it hits.
- **Given** Last Resort its user's only move, or one it doesn't know,
  **when** it is used, **then** "But it failed!".
- **Given** its other move only called by another, **when** Last Resort
  is used, **then** "But it failed!"; chosen once, it works.

Tests: `tests/battle/history_reads_test.gd::test_last_resort_fails_till_its_user_used_each_of_its_other_moves`,
`tests/battle/history_reads_test.gd::test_last_resort_fails_as_its_user_s_only_move_or_one_it_doesn_t_know`,
`tests/battle/history_reads_test.gd::test_last_resort_doesn_t_count_a_move_another_called`

### MOV-215 Fusion Flare and Fusion Bolt double right after the other this turn

As the reference: 100 → 200 when the Pokémon acting just before its user
this turn, on either side and fainted since or not, chose the other
Fusion move and its last success was that move. A Fusion move that
failed this turn still counts when its user's success before was the
same move.

- **Given** a foe's Fusion Bolt just before, **when** the player's Fusion
  Flare hits, **then** about twice the HP lost.
- **Given** another Pokémon acting between, the other acting after, or
  another move chosen, **when** Fusion Flare is used, **then** 100.
- **Given** Fusion Flare just before, **when** Fusion Bolt is used,
  **then** 200.

Tests: `tests/battle/history_reads_test.gd::test_fusion_flare_doubles_right_after_fusion_bolt_this_turn`,
`tests/battle/history_reads_test.gd::test_fusion_flare_reads_the_last_success_of_the_pokemon_before`,
`tests/battle/history_reads_test.gd::test_fusion_flare_reads_a_pokemon_of_this_turn_fainted_since`,
`tests/battle/history_reads_test.gd::test_fusion_bolt_doubles_right_after_fusion_flare`,
`tests/battle/history_reads_test.gd::test_fusion_flare_hits_twice_as_hard_after_the_foe_s_fusion_bolt`

### MOV-216 Fury Cutter doubles with each success in a row before it, up to 160

As the reference: 40, 80, 160 at most. The row holds while its user's
last success, on the turn before, was Fury Cutter or Mirror Move (which
doesn't add to it); a miss or another move breaks it. A broken row starts
again as its blow is dealt, a blow its doll took too, which adds nothing.
It ends when its user leaves.

- **Given** Fury Cutter used turn after turn, **when** it hits, **then**
  40, 80, 160, 160.
- **Given** a row of two, **when** Mirror Move comes between, **then** 160
  next; after a miss or another move, 40.
- **Given** a broken row, **when** Fury Cutter hits a doll, **then** the
  next one is 40.

Tests: `tests/battle/moves_in_a_row_test.gd::test_fury_cutter_doubles_with_each_success_in_a_row_up_to_160`,
`tests/battle/moves_in_a_row_test.gd::test_fury_cutter_s_row_holds_through_mirror_move_and_ends_on_a_miss_or_another`,
`tests/battle/moves_in_a_row_test.gd::test_fury_cutter_s_broken_row_starts_again_on_a_blow_its_doll_took`

### MOV-217 Echoed Voice grows 40 for each turn in a row it was used, up to 200

As the reference: 40, 80… 200, the turns counted on the field, whoever
used it. Each use counts as it starts: one its user was kept from
(asleep), with no target or missing too. Two in one turn give the same
power. A turn with none ends it.

- **Given** Echoed Voice used turn after turn, **when** it hits, **then**
  40, 80, 120, 160, 200, 200.
- **Given** a turn none uses it, **when** it is used next, **then** 40.
- **Given** a foe's Echoed Voice, or the player's slept through, **when**
  it is used next turn, **then** 80.

Tests: `tests/battle/moves_in_a_row_test.gd::test_echoed_voice_grows_40_each_turn_in_a_row_up_to_200`,
`tests/battle/moves_in_a_row_test.gd::test_echoed_voice_s_echo_ends_on_a_turn_none_uses_it`,
`tests/battle/moves_in_a_row_test.gd::test_echoed_voice_counts_a_foe_s_use_and_a_use_its_user_slept_through`

Why: Better than the reference: with no echo on the field it reads 40 +
40, which only a read before any use (the AI's) sees; its power is 40
then, as the main games (Poképédia and the Pokémon fandom wiki saying it
starts at 40 and grows with each turn, none saying otherwise).

### MOV-218 Rage raises its user's Attack on each blow it takes while its last success is Rage

As the reference: a successful Rage makes its user rage; each blow of a
move it then takes, standing, says "{pokemon}'s rage is building!" and
gives it a stage of Attack. A missed Rage keeps it raging; a blow after
another success ends it. It ends when its user leaves.

- **Given** the player's Rage before the foe's Tackle, **when** the turn
  ends, **then** "{pokemon}'s rage is building!" and +1 Attack; +2 after
  a second turn.
- **Given** a Rage that missed after one that hit, **when** a blow
  follows, **then** +1 Attack; after a Tackle that hit, nothing, and the
  rage ends.

Tests: `tests/battle/moves_in_a_row_test.gd::test_rage_raises_its_user_s_attack_on_each_blow_it_takes`,
`tests/battle/moves_in_a_row_test.gd::test_rage_holds_through_a_missed_rage_and_ends_after_another_success`

### MOV-219 Psywave deals its user's level times 51 to 150 %, drawn

As the reference: the level × (a draw of 1 to 100 + 50) / 100, rounded
down; no critical hit, no effectiveness, a type it does nothing to still
immune. At level 1 a low draw deals 0.

- **Given** a user of level 50, **when** the draw is 1 or 100, **then**
  25 or 75; of level 1 on 49 or 50, 0 or 1.

Tests: `tests/battle/drawn_damage_test.gd::test_psywave_deals_its_user_s_level_times_51_to_150_percent_rounded_down`,
`tests/battle/drawn_damage_test.gd::test_psywave_draws_its_damage_and_may_deal_0_at_level_1`

### MOV-220 Endeavor brings its target down to its user's HP

As the reference: each target with more HP than its user loses the
difference, a plain loss: it goes past a doll and Revenge does not count
it. "But it failed!" before any target is asked when none has more HP
(the same HP too); a Ghost type with more HP is immune.

- **Given** a user at 30 HP, **when** Endeavor hits, **then** the target
  is at 30.
- **Given** a target with as much HP or less, **when** Endeavor is used,
  **then** "But it failed!".
- **Given** a target behind a doll, **when** Endeavor hits, **then** the
  Pokémon loses the HP, the doll none.

Tests: `tests/battle/drawn_damage_test.gd::test_endeavor_brings_its_target_down_to_its_user_s_hp`,
`tests/battle/drawn_damage_test.gd::test_endeavor_fails_on_a_target_with_no_more_hp_than_its_user`,
`tests/battle/drawn_damage_test.gd::test_endeavor_fails_before_a_ghost_is_asked_but_a_ghost_with_more_hp_is_immune`,
`tests/battle/drawn_damage_test.gd::test_endeavor_goes_past_a_doll_and_leaves_no_dealer_for_revenge`,
`tests/battle/drawn_damage_test.gd::test_endeavor_on_several_leaves_one_with_no_more_hp_untouched`

### MOV-221 Final Gambit faints its user, then deals the HP it had

As the reference: its user faints first, then each target takes the HP
its user had as a blow (a doll takes it), no effectiveness said. Missing
or kept off, its user stays. Last against last, both faint and the
battle is lost.

- **Given** a user at 60 HP, **when** Final Gambit hits, **then** it
  faints, then the target loses 60.
- **Given** a Ghost type or a miss, **when** Final Gambit is used,
  **then** its user stays.

Tests: `tests/battle/drawn_damage_test.gd::test_final_gambit_faints_its_user_then_deals_its_hp_with_no_effectiveness_said`,
`tests/battle/drawn_damage_test.gd::test_final_gambit_missing_or_kept_off_spares_its_user`,
`tests/battle/drawn_damage_test.gd::test_final_gambit_s_blow_goes_to_a_doll`,
`tests/battle/drawn_damage_test.gd::test_final_gambit_last_against_last_faints_both_and_the_battle_is_lost`

### MOV-222 Trump Card's power grows as its PP run out, and it cannot miss

As the reference: the PP its slot has left once this use is paid: 200 at
0, 80 at 1, 60 at 2, 50 at 3, else 40; 40 with no slot (called by
another move). It cannot miss; a Pokémon out of reach stays out of reach.

- **Given** Trump Card at 1 PP, **when** it is used, **then** power 200.
- **Given** a target at +6 evasion, **when** Trump Card is used, **then**
  it hits.

Tests: `tests/battle/drawn_damage_test.gd::test_trump_card_s_power_follows_its_pp_left_and_is_40_with_no_slot`,
`tests/battle/drawn_damage_test.gd::test_trump_card_reads_its_pp_once_this_use_is_paid`,
`tests/battle/drawn_damage_test.gd::test_trump_card_cannot_miss_but_does_not_reach_out_of_reach`

### MOV-223 Magnitude draws its magnitude once a use and says it

As the reference: after "used", a draw of 0 to 99 gives 4 to 10 (10, 30,
50, 70, 90, 110, 150 power at 5, 10, 20, 30, 20, 10, 5 %), "Magnitude
{n}!" said; twice the damage on a Pokémon underground. The AI reads 70.
The magnitude drawn is the power on every target.

- **Given** a draw of 4, 5, 94 or 95, **when** Magnitude is used,
  **then** Magnitude 4, 5, 9 or 10.
- **Given** two foes, **when** Magnitude hits both, **then** both lose
  the same HP.

Tests: `tests/battle/drawn_damage_test.gd::test_magnitude_s_draw_gives_its_magnitude_and_power`,
`tests/battle/drawn_damage_test.gd::test_magnitude_draws_once_a_use_says_it_and_plays_a_copy_of_its_power`,
`tests/battle/drawn_damage_test.gd::test_magnitude_is_said_right_after_its_use`,
`tests/battle/drawn_damage_test.gd::test_magnitude_reads_70_to_the_ai`,
`tests/battle/drawn_damage_test.gd::test_magnitude_hits_each_target_with_the_one_magnitude_drawn`,
`tests/battle/drawn_damage_test.gd::test_magnitude_deals_twice_its_damage_underground`

Why: Better than the reference: it gives a second target of a spread
use 70, a power no magnitude said has; the magnitude said is the power
on each target.

### MOV-224 Triple Kick kicks three times, harder each, each after the first drawing its accuracy

As the reference: the move's power times the kick's number (10, 20, 30),
each its own critical hit. Before the second and third, the accuracy is
drawn again (not with Skill Link or the Loaded Dice): a miss ends the
kicks, "{pokemon} avoided the attack!". They end too once the target or
the user faints. The effectiveness is said at the third kick only, then
"Hit {count} time(s)!". Its added effect meets a doll, as the multi-hit
moves.

- **Given** Triple Kick that hits three times, **when** it is used,
  **then** three blows, 10, 20 then 30 power, the effectiveness said
  after the third.
- **Given** a miss on the second kick, **when** it is used, **then** one
  blow, "Hit 1 time!", no effectiveness said.

Tests: `tests/battle/drawn_damage_test.gd::test_triple_kick_kicks_three_times_harder_each_its_effectiveness_said_at_the_last`,
`tests/battle/drawn_damage_test.gd::test_triple_kick_draws_its_accuracy_again_and_a_miss_ends_its_kicks`,
`tests/battle/drawn_damage_test.gd::test_triple_kick_with_skill_link_or_the_loaded_dice_draws_its_accuracy_once`,
`tests/battle/drawn_damage_test.gd::test_triple_kick_stops_once_its_target_faints`,
`tests/battle/drawn_damage_test.gd::test_triple_kick_stops_once_its_user_faints_and_then_gives_no_added_effect`,
`tests/battle/drawn_damage_test.gd::test_triple_kick_s_added_effect_still_meets_the_doll_as_the_multi_hit_moves`

### MOV-225 Present hits with 40, 80 or 120 power, or heals a quarter

As the reference: a draw of 1 to 100 gives 40 (to 40), 80 (to 70), 120
(to 80), else a heal of a quarter of the target's max HP: "{pokemon}'s HP
is full!" at full HP, Heal Block's words under it. The AI reads a draw of
its own.

- **Given** a draw of 40, 41, 80 or 81, **when** Present is used,
  **then** 40, 80, 120 or a heal.
- **Given** a heal on a target under Heal Block, **when** Present hits,
  **then** "{pokemon} was prevented from healing due to Heal Block!".

Tests: `tests/battle/drawn_damage_test.gd::test_present_s_draw_gives_40_80_120_or_a_heal`,
`tests/battle/drawn_damage_test.gd::test_present_plays_a_copy_of_the_power_drawn_and_the_ai_reads_its_own_draw`,
`tests/battle/drawn_damage_test.gd::test_present_hurts_on_a_power_drawn_and_heals_none`,
`tests/battle/drawn_damage_test.gd::test_present_heals_a_quarter_on_0_or_says_its_target_is_full_or_blocked`

### MOV-226 Judgment takes its plate's type, Multi-Attack its memory's

As the reference: the item held gives the type (the `battle` config's
`plate_types`, `memory_types`); another item or none, Normal. The item
held is read, so Klutz, Embargo and Magic Room don't change it; no effect
changes that type (Liquid Voice). Multi-Attack keeps Studio's 90 power.

- **Given** Judgment from a holder of the Flame Plate, **when** it hits a
  Grass type, **then** "It's super effective!".
- **Given** Judgment from a holder of a memory, **when** it is used,
  **then** Normal.

Tests: `tests/battle/type_by_item_test.gd::test_judgment_takes_its_plate_s_type_and_multi_attack_its_memory_s`,
`tests/battle/type_by_item_test.gd::test_judgment_hits_as_its_plate_s_type`,
`tests/battle/type_by_item_test.gd::test_judgment_reads_the_plate_held_under_klutz_and_no_effect_changes_its_type`

### MOV-227 Revelation Dance takes its user's first type

As the reference: its user's first type; the move's own with no type
left. No effect changes that type.

- **Given** a Normal and Flying user, **when** it uses Revelation Dance,
  **then** Normal.

Tests: `tests/battle/type_by_item_test.gd::test_revelation_dance_takes_its_user_s_first_type_or_its_own_with_none`,
`tests/battle/type_by_item_test.gd::test_revelation_dance_s_type_no_effect_changes`

### MOV-228 Natural Gift takes its berry's type and power, then uses it up

As the reference: the berry held gives the type and power (Studio's
Natural Gift type and power); a berry with none, the move's own. Holding
no berry: "But it failed!". Its blow uses the berry up, for good; a miss
keeps it. The item held is read, so Klutz doesn't stop it; no effect
changes its type.

- **Given** a holder of a berry of Water and 80, **when** Natural Gift
  hits a Fire type, **then** power 80, "It's super effective!", the berry
  gone.
- **Given** no berry, **when** Natural Gift is used, **then** "But it
  failed!".

Tests: `tests/battle/type_by_item_test.gd::test_natural_gift_fails_holding_no_berry`,
`tests/battle/type_by_item_test.gd::test_natural_gift_hits_with_its_berry_s_type_and_power_then_uses_it_up`,
`tests/battle/type_by_item_test.gd::test_natural_gift_s_type_no_effect_changes_and_its_added_effect_follows`,
`tests/battle/type_by_item_test.gd::test_natural_gift_with_a_berry_of_no_gift_keeps_the_move_s_type_and_power`,
`tests/battle/type_by_item_test.gd::test_natural_gift_missing_keeps_its_berry_and_klutz_does_not_stop_it`

### MOV-229 Techno Blast is Genesect's alone, of its drive's type

As the reference: from another species, "But it failed!" (the `battle`
config's `one_species_moves`). A drive that works gives its type
(`drive_types`): under Klutz, Embargo or Magic Room, Normal.

- **Given** Genesect holding the Douse Drive, **when** Techno Blast hits a
  Fire type, **then** "It's super effective!".

Tests: `tests/battle/type_by_item_test.gd::test_techno_blast_fails_but_from_genesect`,
`tests/battle/type_by_item_test.gd::test_techno_blast_takes_its_drive_s_type_while_the_drive_works`

### MOV-230 Foul Play hits with the target's Attack and its stages

As the reference: the target's Attack and its stages, the user's own
effects still changing it. A critical hit leaves those stages out, raised
or lowered (the main games are believed to keep a raised Attack; no wiki
says so).

- **Given** a target of Attack 200 at +2, **when** Foul Play hits it,
  **then** the damage of a plain move from a user of Attack 200 at +2.

Tests: `tests/battle/stat_and_type_quirks_test.gd::test_foul_play_hits_with_the_target_s_attack_and_its_stages`,
`tests/battle/stat_and_type_quirks_test.gd::test_foul_play_s_critical_hit_leaves_the_target_s_stages_out_raised_or_lowered`

### MOV-231 Photon Geyser is physical when its user's Attack beats its Special Attack

As the reference: each stat with its stages alone; special on a tie. The
move played is physical (it hits the Defense), the move known stays
special. It goes past the target's abilities (Sturdy).

- **Given** a user at Attack +1, **when** it uses Photon Geyser, **then**
  a physical move on the Defense.

Tests: `tests/battle/stat_and_type_quirks_test.gd::test_photon_geyser_is_physical_when_its_user_s_attack_beats_its_special_attack`,
`tests/battle/stat_and_type_quirks_test.gd::test_photon_geyser_hits_on_the_defense_its_category_reads`,
`tests/battle/stat_and_type_quirks_test.gd::test_photon_geyser_goes_past_its_target_s_ability`

### MOV-232 Flying Press adds Flying's factor to its own

As the reference: Fighting's factors on the target's types, then
Flying's; both count for its immunity, damage and effectiveness. Against
a Minimized target, twice the power and it cannot miss, as Stomp.

- **Given** a Grass type Flying hits twice as hard, **when** Flying Press
  hits it, **then** "It's super effective!".

Tests: `tests/battle/stat_and_type_quirks_test.gd::test_flying_press_adds_flying_s_factor_to_its_own`,
`tests/battle/stat_and_type_quirks_test.gd::test_flying_press_cannot_touch_a_ghost`,
`tests/battle/stat_and_type_quirks_test.gd::test_flying_press_hits_a_minimized_target_twice_as_hard_and_surely`

Why: Better than the reference: its power doubles against a Minimized
target, as Poképédia and the Pokémon fandom wiki say (the reference
doubles its damage).

### MOV-233 Fell Stinger raises its user's Attack by 3 for each target its blow made faint

As the reference: then Moxie's stage, Chilling Neigh's or Grim Neigh's
(RCT-051), so a user at +3 reaches +6 and Moxie stays quiet. A target
left standing gives nothing (a move on several).

- **Given** Fell Stinger making a foe faint, **when** the blow is over,
  **then** Attack +3.

Tests: `tests/battle/stat_and_type_quirks_test.gd::test_fell_stinger_raises_attack_by_3_when_its_blow_makes_a_target_faint`,
`tests/battle/stat_and_type_quirks_test.gd::test_fell_stinger_counts_only_the_targets_that_fainted`,
`tests/battle/stat_and_type_quirks_test.gd::test_fell_stinger_raises_attack_before_moxie_does`

### MOV-234 Flame Burst hurts each ally next to its target by 1/16

As the reference: 1/16 of its max HP, at least 1, silently; not an ally
two places away (a triple), nor one with Magic Guard. A doll taking the
blow doesn't stop it.

- **Given** a triple, **when** Flame Burst hits the foe on the left,
  **then** the middle one loses 1/16 of its max HP, the right one nothing.

Tests: `tests/battle/stat_and_type_quirks_test.gd::test_flame_burst_hurts_each_ally_next_to_its_target_by_a_sixteenth`

### MOV-235 Relic Song turns Meloetta to Pirouette and back

After its blow, a Meloetta turns form, the screen told, then "{pokemon}
changed Forme!"; not under Sheer Force, which takes its sleep off. Another
species doesn't turn. Leaving the field, Meloetta takes its own form back,
as the reference's; another species keeps its form.

- **Given** Meloetta in Aria, **when** it uses Relic Song twice, **then**
  Pirouette, then Aria.

Tests: `tests/battle/stat_and_type_quirks_test.gd::test_relic_song_turns_meloetta_to_pirouette_and_back`,
`tests/battle/stat_and_type_quirks_test.gd::test_relic_song_turns_no_other_species_nor_under_sheer_force`,
`tests/battle/stat_and_type_quirks_test.gd::test_meloetta_takes_aria_back_as_it_leaves_the_field`,
`tests/battle/stat_and_type_quirks_test.gd::test_another_species_keeps_its_form_as_it_leaves_the_field`

Why: Better than the reference: Pirouette turns back to Aria, as
Poképédia and the Pokémon fandom wiki say (the reference, to Pirouette
only).

### MOV-236 Tri Attack burns, paralyzes or freezes, one drawn for each target

`basic` under its own name (`tri_attack`): its added effect gives one of
its statuses by their chances, drawn for each target (MOV-004, BTL-047).
Studio's data gives it no status; the main games' 20 % of a third each
comes from STU-190.

- **Given** Tri Attack's added effect on two foes, **when** it works,
  **then** each gets a burn, paralysis or a freeze of its own draw.

Tests: `tests/battle/status_test.gd::test_the_status_picked_is_drawn_for_each_target`,
`tests/battle/status_test.gd::test_one_status_among_several_picked_by_their_chances`,
`tests/battle/stat_and_type_quirks_test.gd::test_each_move_of_the_batch_has_its_procedure`

### MOV-237 Snore fails from a user not acting asleep

As the reference: "But it failed!" from a user awake; one asleep or of
Comatose (`acts_asleep()` of `WgBattle`) uses it.

- **Given** a user awake, **when** it uses Snore, **then** "But it
  failed!", no damage.
- **Given** a user of Comatose, never asleep, **when** it uses Snore,
  **then** it hits.

Tests: `tests/battle/gated_moves_test.gd::test_snore_fails_from_a_user_awake`,
`tests/battle/gated_moves_test.gd::test_snore_works_from_a_user_of_comatose_never_asleep`,
`tests/battle/status_test.gd::test_sleep_counts_down_at_each_try_and_snore_is_still_used`

### MOV-238 Sucker Punch fails when every target plans no damaging move

As the reference: "But it failed!" when each target is to use a status
move, or none, this turn; Me First counts as a blow. A target that has
already moved this turn lets it hit, whatever it used. Several targets:
one planning a blow is enough.

- **Given** a foe using Splash, **when** Sucker Punch is used, **then**
  "But it failed!".
- **Given** a foe using Tackle, **when** Sucker Punch is used, **then** it
  hits first.

Tests: `tests/battle/gated_moves_test.gd::test_sucker_punch_fails_on_a_target_planning_no_damaging_move`,
`tests/battle/gated_moves_test.gd::test_sucker_punch_reads_each_target_s_plan_and_order`,
`tests/battle/gated_moves_test.gd::test_sucker_punch_works_when_one_target_plans_a_blow`

### MOV-239 Synchronoise hits only the Pokémon sharing a type with its user

"But it failed!" when no target shares one of its user's types; else it
hits only those that do. A typeless user shares none.

- **Given** a Fire user and a Normal foe, **when** Synchronoise is used,
  **then** "But it failed!".
- **Given** a double with one foe of its user's type, **when** it is
  used, **then** only that foe is hit.

Tests: `tests/battle/gated_moves_test.gd::test_synchronoise_fails_on_a_target_of_none_of_its_user_s_types`,
`tests/battle/gated_moves_test.gd::test_synchronoise_hits_only_those_sharing_a_type_and_a_typeless_user_none`

Why: Better than the reference: it hits only a Pokémon of one of its
user's types, as Poképédia and the Pokémon fandom wiki say; the reference
lets a single-type user share with any single-type target.

### MOV-240 Fake Out works on its user's first turn out only, and flinches

`basic` under its own name, in `WgMoveProcedure.FIRST_TURN_ONLY` with
First Impression (MOV-112): after its user's first turn out, "But it
failed!". Its sure flinch is its data's. The AI weighs it high on that
first turn, low after.

- **Given** Fake Out, **when** its user uses it on its first turn out,
  **then** it hits and the foe flinches; on the next, "But it failed!".

Tests: `tests/battle/gated_moves_test.gd::test_fake_out_works_on_its_user_s_first_turn_out_only`,
`tests/battle/gated_moves_test.gd::test_the_ai_weighs_fake_out_high_on_its_first_turn_only`,
`tests/battle/gated_moves_test.gd::test_each_move_of_the_batch_has_its_procedure`

### MOV-241 Burn Up fails from a user not of its type, then burns that type out of it

As the reference: "But it failed!" from a user lacking the move's type,
read before Protean gives it; after its blow, "{pokemon} burned itself
out!" and the type gone till its user leaves the field (`set_types()` of
`WgBattler`). Its other types stay, and a type added (Trick-or-Treat)
too; a pure Fire user is left with no type.

- **Given** a Fire Pokémon, **when** it uses Burn Up, **then** it hits,
  "burned itself out!", no type; a second Burn Up fails; switched out and
  back, Fire again.
- **Given** a Normal Pokémon of Protean, **when** it uses Burn Up,
  **then** "But it failed!".

Tests: `tests/battle/gated_moves_test.gd::test_burn_up_fails_from_a_user_not_of_its_type_even_of_protean`,
`tests/battle/gated_moves_test.gd::test_burn_up_burns_its_type_out_of_its_user_till_it_leaves`,
`tests/battle/gated_moves_test.gd::test_burn_up_leaves_its_user_s_other_types_and_the_one_added`,
`tests/battle/sure_effect_moves_test.gd::test_the_ai_weighs_burn_up_as_a_blow_from_a_user_of_its_type_only`

The AI weighs it as a blow from a user of its type, low from another.

Why: Better than the reference: its AI weighs Burn Up the wrong way
round, low from a user of its type, the one it works from.

### MOV-242 A sure effect takes no draw

`sure_effect` of `basic`: its added effect works whatever its chance, no
draw taken, as the reference's sure-effect moves: Thief, Pay Day, Pluck,
Feint, Throat Chop, Core Enforcer, Knock Off…

- **Given** Knock Off of a 1 % chance, **when** its effect is asked,
  **then** it works each time.

Tests: `tests/battle/sure_effect_moves_test.gd::test_a_sure_effect_takes_no_draw_whatever_its_chance`,
`tests/battle/sure_effect_moves_test.gd::test_each_move_of_the_batch_has_its_procedure`

### MOV-243 Feint and Hyperspace Hole go past every protection and lift it

As the reference: no protection keeps them off (`goes_past_protection`),
Quick Guard and Wide Guard included; once they hit, the target loses its
protection for the rest of the turn, its Crafty Shield too (MOV-315),
"{pokemon} fell for the feint!". Feint's power is 50 on a target whose
last use that worked this turn was a move of `protect`'s or Crafty
Shield; Hyperspace Hole keeps its own.

- **Given** a foe using Protect, **when** Feint is used, **then** it hits
  at 50, "fell for the feint!", the protection gone.
- **Given** a foe using Quick Guard or Wide Guard, **when** Feint is
  used, **then** it hits and lifts it.
- **Given** a foe using Protect, **when** Hyperspace Hole is used,
  **then** it hits at 80 and lifts it.

Tests: `tests/battle/sure_effect_moves_test.gd::test_feint_hits_through_protect_and_lifts_it`,
`tests/battle/sure_effect_moves_test.gd::test_feint_s_power_is_its_own_on_a_target_that_did_not_protect_itself`,
`tests/battle/sure_effect_moves_test.gd::test_a_protection_counts_this_turn_only_and_once_it_worked`,
`tests/battle/sure_effect_moves_test.gd::test_feint_goes_past_quick_guard_and_wide_guard_and_lifts_them`,
`tests/battle/sure_effect_moves_test.gd::test_hyperspace_hole_lifts_a_protection_its_power_its_own`

### MOV-244 Throat Chop keeps its target's sound moves off for two turns

As the reference: a target not under it already can't use a sound move
till the end of the second turn after; chosen, "The effects of Throat
Chop prevent {pokemon} from using certain moves!"; chosen before, the same
words and nothing more. Used again while it holds, it isn't renewed.

- **Given** a foe hit by Throat Chop, **when** it would choose Hyper
  Voice, **then** it is refused; two turns after, it can.
- **Given** a foe that chose Hyper Voice, **when** a faster Throat Chop
  hits it, **then** its Hyper Voice is kept off.

Tests: `tests/battle/sure_effect_moves_test.gd::test_throat_chop_keeps_sound_moves_off_two_turns_after`,
`tests/battle/sure_effect_moves_test.gd::test_a_sound_move_chosen_before_throat_chop_is_kept_off`

### MOV-245 Core Enforcer suppresses the ability of a target that has played

As the reference: a target standing that has used a move this turn, or
had a bag item used in its place, before Core Enforcer hit it has its
ability suppressed as Gastro Acid's, "{pokemon}'s Ability was
suppressed!"; whatever the ability, Multitype too; not twice.

- **Given** a faster foe that used Splash, **when** Core Enforcer hits
  it, **then** its ability is suppressed.
- **Given** a slower foe, **when** Core Enforcer hits it, **then**
  nothing more.

Tests: `tests/battle/sure_effect_moves_test.gd::test_core_enforcer_suppresses_the_ability_of_a_target_that_moved`,
`tests/battle/sure_effect_moves_test.gd::test_core_enforcer_leaves_a_target_yet_to_move`,
`tests/battle/sure_effect_moves_test.gd::test_core_enforcer_counts_a_bag_item_used_this_turn_only`,
`tests/battle/sure_effect_moves_test.gd::test_core_enforcer_counts_an_item_used_and_suppresses_once_nor_a_fainted_one`

### MOV-246 Spectral Thief takes its target's raised stages before its blow

Each stage above 0 goes to its user, which takes it as its own whatever
it had, as the reference's; the target's goes back to 0, its lowered
stages kept: "{pokemon} stole the target's boosted stats!". Its blow then
counts them.

- **Given** a foe at Attack +2 and its user at +4, **when** Spectral
  Thief is used, **then** its user's Attack is +2, the foe's 0.

Tests: `tests/battle/sure_effect_moves_test.gd::test_spectral_thief_takes_the_raised_stages_before_its_blow`,
`tests/battle/sure_effect_moves_test.gd::test_spectral_thief_hits_with_the_stages_it_took`

Why: Better than the reference: it steals before its blow, as Poképédia
and the Pokémon fandom wiki say (the reference: after it).

### MOV-247 Knock Off hits harder on an item it can take, then knocks it off

As the reference: its power ×1.5, rounded down (97), on a target whose
item it can take (not through Sticky Hold nor a doll); then "{pokemon}
knocked off {target}'s {item}!", by the two Pokémon's sides, and the
item gone till the battle ends. A user knocked out by the target's Rocky
Helmet, Rough Skin or Iron Barbs knocks nothing off.

- **Given** a foe holding Leftovers, **when** Knock Off hits it, **then**
  97 power, "knocked off the wild …'s Leftovers!", no item.
- **Given** a foe of Sticky Hold or behind a doll, **when** Knock Off
  hits it, **then** 65 power, its item kept.

Tests: `tests/battle/sure_effect_moves_test.gd::test_knock_off_hits_harder_and_knocks_the_item_off`,
`tests/battle/sure_effect_moves_test.gd::test_knock_off_says_both_sides_when_a_wild_one_knocks_the_player_s_off`,
`tests/battle/sure_effect_moves_test.gd::test_knock_off_neither_hits_harder_nor_knocks_off_through_sticky_hold_or_a_doll`,
`tests/battle/sure_effect_moves_test.gd::test_a_user_knocked_out_by_rocky_helmet_or_rough_skin_knocks_nothing_off`

Why: Better than the reference: its words say each Pokémon's side; the
reference picks the line by its user's side alone, so a wild Pokémon
knocks off "the wild" player's item.

### MOV-248 Incinerate burns a berry or a gem up before its blow

As the reference: before the HP fall, a target whose item it can take
loses a gem silently, or a berry, "{pokemon}'s {item} was burned up!",
for good; a Sitrus Berry the blow would set off is gone first. Not behind
a doll; another item stays.

- **Given** a foe holding a Sitrus Berry, **when** Incinerate drops it
  below half its HP, **then** "was burned up!" and nothing eaten.

Tests: `tests/battle/sure_effect_moves_test.gd::test_incinerate_burns_a_berry_up_before_the_blow_could_set_it_off`,
`tests/battle/sure_effect_moves_test.gd::test_incinerate_burns_a_gem_silently_and_leaves_another_item`,
`tests/battle/sure_effect_moves_test.gd::test_incinerate_burns_nothing_behind_a_doll`

Why: Better than the reference: the berry is destroyed, as Poképédia and
the Pokémon fandom wiki say (the reference leaves it held but dead till
its holder leaves the field).

### MOV-249 Pollen Puff hurts a foe and heals an ally by half, with no blow

On an ally, no blow: half its max HP back, rounded down, "{pokemon}'s HP
was restored."; at full HP, "{pokemon}'s HP is full!". Under Heal Block,
its user's or the ally's, nothing, unsaid, as the reference's. Its effect
takes no draw.

- **Given** an ally at 10 HP, **when** Pollen Puff is aimed at it,
  **then** no blow, 10 + half its max HP.
- **Given** an ally at full HP, **when** Pollen Puff is aimed at it,
  **then** "HP is full!".
- **Given** Heal Block on the user or the ally, **when** Pollen Puff is
  aimed at it, **then** nothing.

Tests: `tests/battle/place_moves_test.gd::test_pollen_puff_hurts_a_foe`,
`tests/battle/place_moves_test.gd::test_pollen_puff_heals_an_ally_by_half_with_no_blow`,
`tests/battle/place_moves_test.gd::test_pollen_puff_on_an_ally_at_full_hp_says_so`,
`tests/battle/place_moves_test.gd::test_pollen_puff_does_nothing_to_an_ally_under_heal_block_its_or_its_user_s`,
`tests/battle/place_moves_test.gd::test_pollen_puff_on_a_foe_and_an_ally_hurts_the_one_heals_the_other`,
`tests/battle/place_moves_test.gd::test_their_effect_takes_no_draw_whatever_its_chance`

Why: Better than the reference: an ally is only healed, as Poképédia and
the Pokémon fandom wiki say (the reference still deals it a blow of no
damage).

### MOV-250 Sparkling Aria cures the burn of those it hits

As the reference: each target hit, foe or ally, burned, is cured,
"{pokemon}'s burn was healed."; another status stays. Shield Dust and
Sheer Force keep nothing off; one knocked out is not cured.

- **Given** a burned ally and a burned foe, **when** Sparkling Aria hits
  them, **then** both are cured.
- **Given** a burned foe of Shield Dust, **when** Sparkling Aria hits it,
  **then** it is cured.

Tests: `tests/battle/place_moves_test.gd::test_sparkling_aria_cures_the_burn_of_those_it_hits_foe_and_ally`,
`tests/battle/place_moves_test.gd::test_sparkling_aria_cures_through_shield_dust_and_not_one_knocked_out`

### MOV-251 Plasma Fists turns Normal moves Electric till the turn ends

As the reference: after its blow, Ion Deluge on the field, "A deluge of
ions showers the battlefield!": every Normal move turns Electric, unless
its procedure keeps its type (Hidden Power), till the end of the turn.
Ion Deluge already on, only the blow.

- **Given** Plasma Fists used, **when** Tackle is played this turn,
  **then** it is Electric; the next turn, Normal.

Tests: `tests/battle/place_moves_test.gd::test_plasma_fists_turns_normal_moves_electric_for_the_rest_of_the_turn`,
`tests/battle/place_moves_test.gd::test_plasma_fists_brings_no_second_ion_deluge`,
`tests/battle/place_moves_test.gd::test_plasma_fists_in_a_turn_played`

### MOV-252 Secret Power adds the battle's place's effect, 30 %

Drawn once for all its targets: the place's effect, the `battle` config's
`secret_power_effects` (the reference's table: paralysis on regular
ground, sleep in grass, a flinch in a cave, Attack −1 on water…; the
terrain's first). A place with no effect keeps every target off, unsaid.

- **Given** a battle in grass and a draw under 30, **when** Secret Power
  hits, **then** the foe falls asleep.
- **Given** Psychic Terrain on, **when** its effect is drawn, **then**
  Speed −1.
- **Given** a draw of 30 or more, **when** Secret Power hits, **then**
  nothing more.

Tests: `tests/battle/place_moves_test.gd::test_secret_power_s_effect_is_the_place_s`,
`tests/battle/place_moves_test.gd::test_secret_power_takes_the_terrain_first`,
`tests/battle/place_moves_test.gd::test_secret_power_s_effect_is_drawn_at_30_in_100`,
`tests/battle/place_moves_test.gd::test_secret_power_s_effect_is_drawn_once_for_all_its_targets`,
`tests/battle/place_moves_test.gd::test_secret_power_where_the_place_has_no_effect_keeps_off_unsaid`

Why: Better than the reference: 30 %, as Poképédia and the Pokémon fandom
wiki say (the reference draws 31 %).

### MOV-253 The item a battler lost last is its used-up item till it holds one again

As the reference's consumed item: an item lost, whatever took it (eaten,
thrown, given, knocked off, a gem used up), is its `used_up_item`, the
last one kept; holding an item again clears it. A berry eaten, its own,
another's by Pluck or one thrown at it, or one it threw, marks it as
having eaten one (`ate_berry`) for the battle.

- **Given** a battler losing its Leftovers, **when** it then holds an Iron
  Ball, **then** it has no used-up item.

Tests: `tests/battle/held_item_moves_test.gd::test_an_item_lost_is_the_last_used_up_till_one_is_held_again`,
`tests/battle/held_item_moves_test.gd::test_its_own_berry_eaten_counts_for_belch`,
`tests/battle/held_item_moves_test.gd::test_persim_and_leppa_berries_eaten_count_for_belch`

### MOV-254 Fling throws its user's item for its power, and the item acts on the target

Its power is the item's `fling_power`; "But it failed!" holding none of a
power. The item held is read, so Klutz, Embargo and Magic Room don't stop
it, as the reference's. A blow that lands throws the item away; it acts
on each target still standing: Flame Orb, Toxic Orb, Poison Barb and
Light Ball their status, King's Rock and Razor Fang a flinch (the
`battle` config's `fling_statuses`), with every rule of the statuses; a
berry is eaten by the target; White Herb and Mental Herb act on it. A
thrown berry counts as eaten by its user (Belch). Reaching no one, the
item stays.

- **Given** a user holding an Iron Ball, **when** Fling hits, **then** 130
  power and the ball is gone.
- **Given** Flame Orb thrown at a Fire type, **when** Fling hits, **then**
  no burn.
- **Given** a Sitrus Berry thrown at a hurt foe, **when** Fling hits,
  **then** the foe gets its HP back.

Tests: `tests/battle/held_item_moves_test.gd::test_fling_hits_with_its_item_s_power_and_throws_it_away`,
`tests/battle/held_item_moves_test.gd::test_fling_fails_holding_nothing_or_an_item_of_no_power`,
`tests/battle/held_item_moves_test.gd::test_fling_throws_through_klutz`,
`tests/battle/held_item_moves_test.gd::test_fling_keeps_its_item_when_it_reaches_no_one`,
`tests/battle/held_item_moves_test.gd::test_fling_s_statuses_by_the_item_thrown`,
`tests/battle/held_item_moves_test.gd::test_fling_s_status_keeps_the_rules_of_statuses`,
`tests/battle/held_item_moves_test.gd::test_fling_s_king_s_rock_flinches_a_target_yet_to_act`,
`tests/battle/held_item_moves_test.gd::test_fling_s_berry_is_eaten_by_its_target_and_counts_as_eaten_by_its_user`,
`tests/battle/held_item_moves_test.gd::test_fling_throws_nothing_at_no_one_standing_and_feeds_no_fainted_target`,
`tests/battle/held_item_moves_test.gd::test_fling_s_herbs_act_on_their_target`,
`tests/battle/held_item_moves_test.gd::test_fling_s_other_item_does_nothing_more`,
`tests/battle/held_item_moves_test.gd::test_their_effect_takes_no_draw_whatever_its_chance`

Why: Better than the reference: a thrown berry acts on the target, as
Poképédia and the Pokémon fandom wiki say (the reference's does nothing);
Flame Orb, Toxic Orb and Poison Barb follow the main games' rules of the
statuses, as Poképédia and the Pokémon fandom wiki give them (the
reference overwrites the target's status and ignores its immunities for
those three).

### MOV-255 Recycle brings back the item its user lost last

As the reference: its user holds its used-up item again, unsaid, and
keeps it after the battle; "But it failed!" with none.

- **Given** a user that threw its Leftovers, **when** Recycle is used,
  **then** it holds Leftovers again.
- **Given** a gem used up, **when** Recycle is used, **then** the gem is
  back.

Tests: `tests/battle/held_item_moves_test.gd::test_recycle_brings_back_the_item_lost_last_for_after_the_battle`,
`tests/battle/held_item_moves_test.gd::test_recycle_fails_with_nothing_lost`,
`tests/battle/held_item_moves_test.gd::test_recycle_brings_back_a_gem_used_up`

Why: Better than the reference: a gem comes back too, as Poképédia and
the Pokémon fandom wiki say of any single-use item used up (the
reference's Recycle works but brings nothing back).

### MOV-256 Bestow gives its user's item to the target

As the reference: "{pokemon} received {item} from {target}!" by both
Pokémon's sides; "But it failed!" when its user can't lose its item or
the target holds one. The item counts as its user's used-up item
(Recycle). After the battle each holds its own again, but a wild foe
keeps one the player's Pokémon gave it.

- **Given** a user holding Leftovers and a wild foe holding nothing,
  **when** Bestow is used, **then** "The wild … received Leftovers from
  …!" and the foe holds it for good.

Tests: `tests/battle/held_item_moves_test.gd::test_bestow_gives_the_user_s_item_to_the_target_said`,
`tests/battle/held_item_moves_test.gd::test_bestow_to_an_ally_or_of_an_item_not_its_own_keeps_its_own`,
`tests/battle/held_item_moves_test.gd::test_bestow_s_item_goes_back_after_a_trainer_s_battle`,
`tests/battle/held_item_moves_test.gd::test_bestow_fails_holding_nothing_on_a_target_holding_one_or_an_item_kept`

### MOV-257 Belch fails till its user ate a berry

"But it failed!" until its user has eaten a berry this battle, switched
out or not; a berry lost uneaten (knocked off, burned up, given) does not
count.

- **Given** a user that ate nothing, **when** Belch is used, **then** "But
  it failed!"; after a berry eaten, it hits.

Tests: `tests/battle/held_item_moves_test.gd::test_belch_fails_till_its_user_ate_a_berry`,
`tests/battle/held_item_moves_test.gd::test_a_berry_lost_uneaten_does_not_count_for_belch`

Why: Better than the reference: only a berry eaten counts, as Poképédia
and the Pokémon fandom wiki say (the reference counts any berry lost).

### MOV-258 Rollout and Ice Ball roll five turns, doubling at each blow

As the reference: used five turns in a row, chosen by no one and without
PP, each blow doubling the next (30, 60, 120, 240, 480), once more if its
user used Defense Curl with success this battle. A blow its target's doll
took counts. A use that fails (missed, kept from moving, blocked) ends the
roll; the next starts at 30. Starting, it ends another forced move.

- **Given** a user rolling, **when** five turns pass, **then** 30 to 480
  power, one PP spent, and the sixth starts at 30.
- **Given** a user that used Defense Curl, **when** it rolls, **then** 60
  power first.

Tests: `tests/battle/forced_row_moves_test.gd::test_rollout_doubles_five_turns_in_a_row_then_starts_again`,
`tests/battle/forced_row_moves_test.gd::test_ice_ball_rolls_as_rollout`,
`tests/battle/forced_row_moves_test.gd::test_defense_curl_used_with_success_doubles_rollout_once_more`,
`tests/battle/forced_row_moves_test.gd::test_a_rollout_that_misses_ends_the_roll`,
`tests/battle/forced_row_moves_test.gd::test_a_failure_before_any_roll_ends_nothing_else`,
`tests/battle/forced_row_moves_test.gd::test_a_roll_ends_another_forced_move_as_it_starts`,
`tests/battle/forced_row_moves_test.gd::test_a_blow_its_target_s_doll_took_keeps_the_roll`,
`tests/battle/forced_row_moves_test.gd::test_their_effect_takes_no_draw_whatever_its_chance`,
`tests/battle/forced_row_moves_test.gd::test_each_move_of_the_batch_has_its_procedure`

### MOV-259 Uproar is used three turns and keeps every Pokémon awake

As the reference: used three turns in a row, chosen by no one and without
PP, on a foe drawn. At its first, "{pokemon} caused an uproar!", each
Pokémon asleep wakes ("The uproar woke {pokemon}!"), and for three turns,
even if it stopped before, no Pokémon falls asleep while its user stands
("But the uproar kept {pokemon} awake!"); Rest fails with those words
while a Pokémon makes an uproar. Each end of turn, "{pokemon} is making an
uproar!", at its last "{pokemon} calmed down.". A use that fails ends it,
"{pokemon} calmed down.", its first too.

- **Given** a foe asleep, **when** Uproar is used, **then** it wakes, and
  three turns later the user calmed down.
- **Given** an uproar, **when** a Pokémon would fall asleep, **then** it
  stays awake.

Tests: `tests/battle/forced_row_moves_test.gd::test_uproar_wakes_and_keeps_everyone_awake_three_turns`,
`tests/battle/forced_row_moves_test.gd::test_no_pokemon_falls_asleep_during_an_uproar`,
`tests/battle/forced_row_moves_test.gd::test_a_second_uproar_turn_starts_nothing_again`,
`tests/battle/forced_row_moves_test.gd::test_the_hush_ends_as_its_maker_faints_and_after_three_turns`,
`tests/battle/forced_row_moves_test.gd::test_an_uproar_that_fails_calms_down_its_first_turn_too`,
`tests/battle/forced_row_moves_test.gd::test_an_uproar_that_fails_on_its_second_turn_ends`,
`tests/battle/forced_row_moves_test.gd::test_rest_fails_while_a_pokemon_makes_an_uproar`

### MOV-260 Bide stores two turns of blows and returns them doubled

As the reference: used three turns in a row, chosen by no one and without
PP. Its first turn says "{pokemon} used Bide!" then "{pokemon} is storing
energy!", its second the latter alone. Its third, "{pokemon} unleashed its
energy!", it deals twice the HP its user lost to moves since its first
turn, typeless, past Protect and accuracy, to the last Pokémon on the field
whose move hit its user this turn, else to a foe drawn; "But it failed!"
with none stored.

- **Given** a user hit for 20 HP during Bide, **when** it unleashes,
  **then** 40 damage to the last that hit it.
- **Given** a Ghost-type foe behind Protect, **when** Bide unleashes,
  **then** it is hit.

Tests: `tests/battle/forced_row_moves_test.gd::test_bide_stores_two_turns_then_hits_back_twice`,
`tests/battle/forced_row_moves_test.gd::test_bide_with_nothing_stored_fails`,
`tests/battle/forced_row_moves_test.gd::test_bide_hits_a_ghost_through_protect`,
`tests/battle/forced_row_moves_test.gd::test_bide_stores_only_blows_of_moves_since_its_first_turn`,
`tests/battle/forced_row_moves_test.gd::test_bide_hits_the_last_pokemon_that_hit_its_user_this_turn`,
`tests/battle/forced_row_moves_test.gd::test_bide_hits_a_foe_drawn_when_none_hit_it_this_turn`,
`tests/battle/forced_row_moves_test.gd::test_bide_leaves_out_an_attacker_no_longer_on_the_field`,
`tests/battle/forced_row_moves_test.gd::test_bide_with_no_foe_standing_reaches_none`

### MOV-261 Rollout's, Uproar's and Bide's turns wait while their user can't act

As the reference: their forced turns don't count down at an end of turn
where their user is asleep, frozen or flinched (Outrage's and the two-turn
moves' do).

- **Given** a user biding and asleep, **when** the turn ends, **then** its
  Bide keeps its turns left.

Tests: `tests/battle/forced_row_moves_test.gd::test_a_paused_forced_move_waits_while_its_holder_cannot_act`,
`tests/battle/forced_row_moves_test.gd::test_a_forced_move_without_pause_counts_down_its_holder_asleep`

### MOV-262 Pursuit hits first, doubled, a Pokémon about to switch out

As the reference: aimed at a Pokémon whose switch is chosen this turn, it
goes before every switch, item and Mega Evolution, at twice its power;
aimed at one staying, it keeps its place and its power. The turn's actions
left, which these moves change, stop once the battle is over.

- **Given** the player switching out, **when** the foe uses Pursuit,
  **then** the Pokémon leaving is hit first, then the switch comes.

Tests: `tests/battle/order_moves_test.gd::test_pursuit_hits_first_a_pokemon_switching_out`,
`tests/battle/order_moves_test.gd::test_pursuit_doubles_on_a_pokemon_yet_to_switch_out`,
`tests/battle/order_moves_test.gd::test_pursuit_on_a_pokemon_staying_keeps_its_place`,
`tests/battle/order_moves_test.gd::test_only_a_pursuit_aimed_at_one_switching_goes_first`,
`tests/battle/order_moves_test.gd::test_the_actions_left_are_found_moved_and_added`,
`tests/battle/order_moves_test.gd::test_no_action_is_played_once_the_battle_is_over`

### MOV-263 Round has its allies' Rounds follow it, doubled

As the reference: twice its power if an ally used Round this turn, a
failed one too. Once it hits, its allies' Rounds are played next, the
slowest first; a foe's Round and its allies' other moves keep their place.

- **Given** two allies using Round, the second slower than the foes,
  **when** the first sings, **then** the second follows at once, at 120
  power.

Tests: `tests/battle/order_moves_test.gd::test_round_has_its_allies_rounds_follow_doubled`,
`tests/battle/order_moves_test.gd::test_round_doubles_after_an_ally_s_this_turn_even_failed`,
`tests/battle/order_moves_test.gd::test_a_round_that_misses_leaves_its_allies_in_place`,
`tests/battle/order_moves_test.gd::test_round_s_allies_follow_the_slowest_first`,
`tests/battle/order_moves_test.gd::test_round_leaves_a_foe_s_round_and_its_allies_other_moves_in_place`,
`tests/battle/order_moves_test.gd::test_round_s_effect_takes_no_draw_whatever_its_chance`

### MOV-264 After You has its target move next, Quash last

As the reference: After You plays its target's move next, "{pokemon} took
the kind offer!"; Quash plays it last, "{pokemon}'s move was postponed!".
"But it failed!" if the target already moved this turn; a target not using
a move this turn (switching, an item) changes nothing, unsaid. In a single
battle they succeed alike.

- **Given** a slow ally, **when** After You is used on it, **then** it
  moves right after.

Tests: `tests/battle/order_moves_test.gd::test_after_you_has_its_target_move_next`,
`tests/battle/order_moves_test.gd::test_after_you_fails_on_a_target_that_already_moved`,
`tests/battle/order_moves_test.gd::test_after_you_on_a_target_not_moving_changes_nothing_unsaid`,
`tests/battle/order_moves_test.gd::test_quash_has_its_target_move_last`

### MOV-265 Instruct has its target use its last move again at once

As the reference: its target uses its last move again, played next, on the
place it aimed at, as a move chosen (its PP spent, anything able to stop
it); Fake Out and First Impression so used fail. "But it failed!" if the
target has used no move, has a move forced on it or is out of reach, or
its last move was charged or recharged, is one of the `battle` config's
`calling.instruct_excluded`, is no longer among its moves or has no PP.

- **Given** an ally that tackled a foe, **when** Instruct is used on it,
  **then** it tackles the same foe again at once, one more PP spent.

Tests: `tests/battle/order_moves_test.gd::test_instruct_has_its_target_use_its_last_move_again_at_once`,
`tests/battle/order_moves_test.gd::test_instruct_fails_on_a_target_yet_to_move`,
`tests/battle/order_moves_test.gd::test_instruct_refuses_a_move_it_may_not_have_used_again`,
`tests/battle/order_moves_test.gd::test_fake_out_instructed_fails_even_on_its_first_turn`,
`tests/battle/order_moves_test.gd::test_fake_out_instructed_in_battle_fails_on_its_first_turn`,
`tests/battle/order_moves_test.gd::test_a_move_s_aimed_place_is_kept_in_its_history`,
`tests/battle/order_moves_test.gd::test_each_move_of_the_batch_has_its_procedure`

### MOV-266 Counter, Mirror Coat and Metal Burst hit back the last foe that took HP from their user

They hit back the last foe whose move took HP from their user this turn, a
physical move for Counter, a special one for Mirror Coat, any for Metal
Burst, for twice (Metal Burst: 1.5 times) the HP the user lost to that
move, its hits added, its share of a spread move only. No critical hit,
no effectiveness. "But it failed!" with no such foe: a blow the user's
doll took or a status move took no HP. As the reference, they fail on a
Ghost type (Counter) or a Dark type (Mirror Coat).

- **Given** a foe that tackled the user, **when** it uses Counter,
  **then** the foe loses twice the HP the user lost.

Tests: `tests/battle/answer_moves_test.gd::test_counter_returns_a_physical_blow_doubled`,
`tests/battle/answer_moves_test.gd::test_mirror_coat_returns_a_special_blow_doubled_counter_does_not`,
`tests/battle/answer_moves_test.gd::test_metal_burst_returns_any_blow_by_one_and_a_half`,
`tests/battle/answer_moves_test.gd::test_metal_burst_fails_after_a_status_move`,
`tests/battle/answer_moves_test.gd::test_counter_fails_when_its_user_s_doll_took_the_blow`,
`tests/battle/answer_moves_test.gd::test_counter_fails_on_a_ghost_mirror_coat_on_a_dark_type`,
`tests/battle/answer_moves_test.gd::test_counter_takes_its_user_s_share_of_a_spread_move_only`,
`tests/battle/answer_moves_test.gd::test_counter_hits_the_last_foe_that_hit_its_user_physically`,
`tests/battle/answer_moves_test.gd::test_the_blow_answered_is_the_last_of_its_kind_its_hits_added`

Why: Better than the reference: it hits back the last foe whose move
aimed at its user, whatever the move, failing on the wrong category, for
all that move dealt to every target, at least 1 HP, so a blow on the doll
or a status move gave 1 HP. "The HP the user lost" is said by fandom and
Poképédia for Counter and Mirror Coat; for Metal Burst by Poképédia, and
the game's text quoted by fandom ("the target that last inflicted damage
on it") agrees. A blow on the doll took no HP, so it fails; Mirror Coat's
foe is Counter's rule for special moves (Poképédia, fandom silent).

### MOV-267 Destiny Bond knocks out the foe knocking its user out

"{pokemon} is hoping to take its attacker down with it!" (19:626); a
foe's move knocking its user out, "{pokemon} took its attacker down with
it!" (19:629) and that foe faints too, after the blow. An ally's move or
what is no move (poison) does not. Gone as its user tries a move; "But it
failed!" right after a Destiny Bond used with success the turn before,
its user out since. Both last Pokémon down, the player loses.

- **Given** Destiny Bond used at 1 HP, **when** the foe knocks its user
  out, **then** the foe faints too.

Tests: `tests/battle/answer_moves_test.gd::test_destiny_bond_takes_down_the_foe_knocking_its_user_out`,
`tests/battle/answer_moves_test.gd::test_both_last_pokemon_down_by_destiny_bond_lose`,
`tests/battle/answer_moves_test.gd::test_destiny_bond_ends_as_its_user_tries_a_move`,
`tests/battle/answer_moves_test.gd::test_destiny_bond_fails_right_after_one_used_with_success`,
`tests/battle/answer_moves_test.gd::test_destiny_bond_spares_an_ally_and_what_is_no_move`,
`tests/battle/answer_moves_test.gd::test_destiny_bond_waits_for_its_own_user_s_faint`,
`tests/battle/answer_moves_test.gd::test_the_mark_after_a_faint_acts_once_for_its_pokemon_then_goes`,
`tests/battle/answer_moves_test.gd::test_the_pokemon_knocking_another_out_is_found_for_a_move_s_blow_only`

### MOV-268 Focus Punch, Beak Blast and Shell Trap get ready at the start of the turn

At the start of the turn, before any action, each Pokémon using one of
them gets ready, in the turn's order, unless asleep or frozen: "{pokemon}
is tightening its focus!" (19:616), "started heating up its beak!"
(59:1880), "set a shell trap!" (59:1884). Not ready (called by another
move, asleep then), the move fails. Focus Punch fails once its user lost
HP this turn ("used", then "But it failed!", as the reference).

- **Given** a foe that tackles first, **when** Focus Punch comes,
  **then** it fails.

Tests: `tests/battle/answer_moves_test.gd::test_focus_punch_focuses_before_any_action_then_hits`,
`tests/battle/answer_moves_test.gd::test_focus_punch_fails_once_its_user_was_hit`,
`tests/battle/answer_moves_test.gd::test_nothing_is_made_ready_asleep_or_frozen`,
`tests/battle/answer_moves_test.gd::test_only_moves_are_made_ready`,
`tests/battle/answer_moves_test.gd::test_each_move_of_the_batch_has_its_procedure`

Why: the reference's order for its getting ready is undecided (its sort
contradicts itself); fandom and Poképédia say at the start of the turn.

### MOV-269 Beak Blast burns who touches its user; Shell Trap answers a physical blow

Till its user moves, Beak Blast burns the user of a contact move hitting
it, the holder standing or knocked out. A foe's physical move hitting
Shell Trap's user sets it off: it is played next. Not set off, "{pokemon}'s
shell trap didn't work!" (59:1888), with no "used"; an ally's move, a blow
on the doll or Sheer Force taking off the move's added effect does not set
it off.

- **Given** Shell Trap set, **when** a foe tackles its user, **then** its
  Shell Trap comes next.

Tests: `tests/battle/answer_moves_test.gd::test_beak_blast_burns_a_foe_touching_its_user_before_it_moves`,
`tests/battle/answer_moves_test.gd::test_beak_blast_leaves_a_move_without_contact_alone`,
`tests/battle/answer_moves_test.gd::test_beak_blast_burns_no_more_once_its_user_moved`,
`tests/battle/answer_moves_test.gd::test_beak_blast_burns_the_foe_knocking_its_user_out`,
`tests/battle/answer_moves_test.gd::test_shell_trap_set_off_by_a_foe_s_physical_move_goes_next`,
`tests/battle/answer_moves_test.gd::test_shell_trap_not_set_off_fails_unsaid_used`,
`tests/battle/answer_moves_test.gd::test_shell_trap_is_not_set_off_by_an_ally_or_sheer_force`

### MOV-270 Metronome calls a move drawn from every move of the data

Metronome calls a move drawn from every move of the data but those of the
`battle` config's `calling.metronome_excluded` (the reference's list, Destiny
Bond spelled right), unfinished ones included, as the reference. "Waggling a
finger let it use {move}!" comes in place of the move's "used". None left:
"But it failed!".

- **Given** Jab the only move left to draw, **when** a Pokémon uses
  Metronome, **then** it says it waggles a finger to use Jab, and Jab hits.

Tests: `tests/battle/calling_moves_test.gd::test_the_calling_procedures_are_given_to_the_service`,
`tests/battle/calling_moves_test.gd::test_metronome_uses_a_move_of_the_data_said_in_place_of_used`,
`tests/battle/calling_moves_test.gd::test_metronome_draws_among_the_moves_left_only`,
`tests/battle/calling_moves_test.gd::test_metronome_fails_with_every_move_left_out`,
`tests/battle/calling_moves_test.gd::test_metronome_s_move_of_two_turns_plays_its_second_without_pp`,
`tests/battle/calling_moves_test.gd::test_metronome_s_lists_spell_destiny_bond`,
`tests/battle/calling_moves_test.gd::test_metronome_is_usable_its_move_looked_for_as_it_plays`

### MOV-271 A move called spends no PP, is not stopped and aims at a foe drawn

A move another calls (Metronome, Assist, Sleep Talk, Nature Power, Me
First, Mirror Move, Copycat) spends no PP and nothing stops it again; it is
remembered, marked called, before its caller, and Copycat copies it rather
than its caller. It aims at one it may reach drawn at random, a foe if it
may, as the reference. Its own conditions still hold (`usable()` of its
procedure: Fling with no item fails), and so do the caller's (one of
`one_species_moves`), for every caller. A move of two turns plays its
second, still without PP.

- **Given** a double battle, **when** Metronome calls Jab, **then** Jab hits
  a foe drawn, never the ally.

Tests: `tests/battle/calling_moves_test.gd::test_a_move_called_aims_at_a_foe_drawn_never_the_ally`,
`tests/battle/calling_moves_test.gd::test_a_move_called_on_its_user_s_side_reaches_its_user`,
`tests/battle/calling_moves_test.gd::test_copycat_copies_the_move_metronome_called_not_metronome`,
`tests/battle/calling_moves_test.gd::test_mirror_move_after_a_call_still_copies_its_target_s_last_move`,
`tests/battle/calling_moves_test.gd::test_a_caller_keeps_the_tests_of_every_move`,
`tests/battle/calling_moves_test.gd::test_a_move_called_on_an_ally_alone_aims_at_a_foe_in_a_single_battle`,
`tests/battle/calling_moves_test.gd::test_a_move_called_on_its_user_or_an_ally_draws_either`,
`tests/battle/calling_moves_test.gd::test_a_move_called_with_one_target_draws_nothing`,
`tests/battle/calling_moves_test.gd::test_a_move_called_keeps_its_own_conditions`,
`tests/battle/calling_moves_test.gd::test_the_move_last_tried_is_the_one_called_that_turn_only`

Why: Better than the reference: the reference skips every test of the
move Assist, Sleep Talk or Nature Power calls, its own failures too (Fling
with no item, Last Resort); the engine's `usable()` of the move called
still runs, as the main games, while nothing stops it and it spends no PP,
as the reference.

### MOV-272 Assist calls a move of another of its party

Assist calls a move drawn from the moves of the others of its user's party
(its trainer's, fainted ones included), each counted once, but those of
`calling.assist_excluded`. None: "But it failed!".

- **Given** a party member knowing Jab, **when** its partner uses Assist,
  **then** Jab hits.

Tests: `tests/battle/calling_moves_test.gd::test_assist_uses_a_move_of_another_of_its_party`,
`tests/battle/calling_moves_test.gd::test_assist_draws_from_a_fainted_one_too`,
`tests/battle/calling_moves_test.gd::test_assist_fails_with_none_of_its_party_s_moves_to_call`,
`tests/battle/calling_moves_test.gd::test_assist_counts_a_move_known_twice_once`,
`tests/battle/calling_moves_test.gd::test_assist_without_the_moves_service_calls_nothing`

### MOV-273 Sleep Talk calls one of its user's moves while it sleeps

Sleep Talk works only while its user acts asleep (asleep, or of Comatose);
it calls a move drawn from its user's own but those of
`calling.sleep_talk_excluded`, its user still asleep. Awake, or with none to
call: "But it failed!".

- **Given** a sleeping Pokémon knowing Jab, **when** it uses Sleep Talk,
  **then** Jab hits and it sleeps on.

Tests: `tests/battle/calling_moves_test.gd::test_sleep_talk_uses_one_of_its_user_s_moves_while_asleep`,
`tests/battle/calling_moves_test.gd::test_sleep_talk_fails_from_a_user_awake_or_with_none_to_call`,
`tests/battle/calling_moves_test.gd::test_sleep_talk_works_from_a_user_of_comatose`

### MOV-274 Nature Power calls the move of the battle's place

Nature Power calls the move of the battle's place (`current_place()`: the
terrain first) in `calling.nature_power_moves`, the reference's table: Tri
Attack on plain ground, Energy Ball in grass, Thunderbolt on Electric
Terrain… "Nature Power turned into {move}!" comes in place of its "used". A
place not in the table: "But it failed!".

- **Given** a battle in grass, **when** a Pokémon uses Nature Power,
  **then** it turns into Energy Ball.

Tests: `tests/battle/calling_moves_test.gd::test_nature_power_turns_into_the_move_of_the_battle_s_place`,
`tests/battle/calling_moves_test.gd::test_nature_power_on_plain_ground_or_a_terrain`,
`tests/battle/calling_moves_test.gd::test_nature_power_fails_in_a_place_not_in_its_table`

### MOV-275 Me First uses its target's move first, harder and sure to hit

Me First uses the move its target chose this turn and has yet to use, with
1.5 times its damage and sure to hit, as the reference, a status move too.
"But it failed!" once its target moved, or on a move of
`calling.me_first_excluded`.

- **Given** a slower foe about to use Jab, **when** a Pokémon uses Me First,
  **then** its Jab deals 1.5 times the damage and the foe's Jab follows.

Tests: `tests/battle/calling_moves_test.gd::test_me_first_uses_its_target_s_move_first_one_and_a_half_times_as_hard`,
`tests/battle/calling_moves_test.gd::test_me_first_s_move_never_misses`,
`tests/battle/calling_moves_test.gd::test_me_first_fails_once_its_target_moved_or_on_a_move_left_out`,
`tests/battle/calling_moves_test.gd::test_me_first_copies_a_status_move_as_the_reference`,
`tests/battle/calling_moves_test.gd::test_me_first_without_a_target_copies_nothing`,
`tests/battle/calling_moves_test.gd::test_me_first_s_mark_multiplies_the_damage`

### MOV-276 Rest called while its user sleeps fails

Rest called by Sleep Talk, its user asleep, says "But it failed!": no
sleep anew, no HP back.

- **Given** a sleeping Pokémon at half HP knowing Rest, **when** Sleep
  Talk calls Rest, **then** "But it failed!" and its HP stay.

Tests: `tests/battle/calling_moves_test.gd::test_rest_called_by_sleep_talk_fails_its_user_asleep`

Why: Better than the reference: two wikis agree Rest called while asleep
heals nothing; it fails, as Poképédia says.

### MOV-277 Mimic takes its target's last move till it leaves the field

Mimic's slot becomes the move its target tried last, with 5 PP, as the
reference: "{pokemon} learned {move}!". Its user leaving the field has
Mimic back, its PP kept. "But it failed!" when its target tried no move
yet, or on a move of `calling.mimic_excluded` (the reference's list).
Called by another, it changes no slot.

- **Given** a foe that used Jab, **when** a Pokémon uses Mimic, **then**
  its Mimic slot is Jab with 5 PP, till it switches out.

Tests: `tests/battle/copied_moves_test.gd::test_the_batch_s_procedures_are_given_to_the_service`,
`tests/battle/copied_moves_test.gd::test_mimic_takes_the_target_s_last_move_with_five_pp`,
`tests/battle/copied_moves_test.gd::test_mimic_gives_its_slot_back_as_its_user_leaves_and_keeps_its_pp`,
`tests/battle/copied_moves_test.gd::test_mimic_fails_on_a_target_that_tried_nothing_or_a_move_left_out`,
`tests/battle/copied_moves_test.gd::test_mimic_called_by_another_changes_no_slot`,
`tests/battle/copied_moves_test.gd::test_unmimic_without_a_copy_changes_nothing`

### MOV-278 Sketch takes its target's last move for good

Sketch's slot becomes for good the move its target tried last, with all
its PP, in its Pokémon's moves too: "{pokemon} sketched {move}!". "But
it failed!" when its target tried no move yet, its user is transformed or
doesn't know Sketch, or on Chatter or Struggle (`calling.sketch_excluded`).

- **Given** a foe that used Jab, **when** a Pokémon uses Sketch, **then**
  Sketch is Jab with its full PP, after the battle too.
- **Given** a foe that used Chatter, **when** a Pokémon uses Sketch,
  **then** "But it failed!".

Tests: `tests/battle/copied_moves_test.gd::test_sketch_takes_the_target_s_last_move_for_good`,
`tests/battle/copied_moves_test.gd::test_sketch_writes_only_the_slot_it_took_the_place_of`,
`tests/battle/copied_moves_test.gd::test_sketch_fails_on_chatter_and_struggle_as_the_main_games`,
`tests/battle/copied_moves_test.gd::test_sketch_fails_on_a_target_that_tried_nothing`,
`tests/battle/copied_moves_test.gd::test_sketch_fails_from_a_user_transformed_or_not_knowing_it`

Why: Better than the reference: two wikis agree Sketch cannot copy Chatter
or Struggle; the reference has no list.

### MOV-279 Spite cuts 4 PP from its target's last move

Spite takes `spite_pp` PP (4) from the move its target tried last, at most
those left: "It reduced the PP of {pokemon}'s {move} by {count}!". A
move its target doesn't know (called by another) drains its first slot,
as the reference. "But it failed!" when its target tried no move yet or
has no PP left in that slot.

- **Given** a foe whose Jab has 9 PP after using it, **when** a Pokémon uses
  Spite, **then** Jab has 5 PP.

Tests: `tests/battle/copied_moves_test.gd::test_spite_cuts_four_pp_from_the_target_s_last_move`,
`tests/battle/copied_moves_test.gd::test_spite_cuts_at_most_the_pp_left_as_the_config_says`,
`tests/battle/copied_moves_test.gd::test_spite_fails_on_a_target_that_tried_nothing_or_without_pp_left`,
`tests/battle/copied_moves_test.gd::test_spite_on_a_move_not_known_drains_the_first_slot_as_the_reference`

### MOV-280 Grudge drains the move that knocks its user out

After Grudge, "{pokemon} wants its target to bear a grudge!", the move
knocking its user out loses all its PP after the blow: "{pokemon}'s
{move} lost all of its PP due to the grudge!", said too for a move
called by another, as the reference. It ends as its user tries a move.

- **Given** a Pokémon that used Grudge, **when** a foe's Jab knocks it out,
  **then** Jab has no PP left.

Tests: `tests/battle/copied_moves_test.gd::test_grudge_drains_the_move_that_knocks_its_user_out`,
`tests/battle/copied_moves_test.gd::test_grudge_ends_as_its_user_tries_a_move`,
`tests/battle/copied_moves_test.gd::test_grudge_s_holder_fainting_otherwise_drains_nothing`,
`tests/battle/copied_moves_test.gd::test_grudge_s_drain_says_it_and_drains_the_first_slot_of_its_move`

### MOV-281 Encore has its target use its last move again three turns

Encore has its target use only the move it used last for `encore_turns`
(3) turns, the turn it is used counted, as the reference: "{pokemon}
received an encore!". Its target's move left this turn becomes that move.
Another move is refused in the menu ("{pokemon} cannot use {move}!")
and fails if used anyway. Its turns wait while its target is asleep,
frozen or flinched, as the reference. It ends once the move has no PP
left: "{pokemon}'s encore ended!". "But it failed!" on a target that
tried no move, already made to use one (an Encore, a rampage, a Shell
Trap), on a move of `encore_excluded`, without PP or not its own.

- **Given** a foe that used Jab, **when** a Pokémon uses Encore, **then**
  the foe can choose only Jab for three turns.
- **Given** an Encore'd Pokémon whose move is disabled, **when** it acts,
  **then** it uses Struggle.

Tests: `tests/battle/refused_moves_test.gd::test_the_batch_s_procedures_are_given_to_the_service`,
`tests/battle/refused_moves_test.gd::test_encore_has_its_target_use_its_last_move_three_turns`,
`tests/battle/refused_moves_test.gd::test_encore_turns_its_target_s_move_left_this_turn_into_its_last`,
`tests/battle/refused_moves_test.gd::test_encore_s_holder_cannot_choose_another_move`,
`tests/battle/refused_moves_test.gd::test_encore_s_holder_using_another_move_fails_but_struggles`,
`tests/battle/refused_moves_test.gd::test_an_encored_move_disabled_leaves_struggle_as_the_main_games`,
`tests/battle/refused_moves_test.gd::test_encore_s_turns_wait_while_its_holder_is_held_up`,
`tests/battle/refused_moves_test.gd::test_encore_ends_once_its_move_has_no_pp_left`,
`tests/battle/refused_moves_test.gd::test_encore_fails_on_a_target_that_tried_nothing`,
`tests/battle/refused_moves_test.gd::test_encore_on_a_target_that_moved_this_turn_holds_it_next_turns`,
`tests/battle/refused_moves_test.gd::test_encore_is_kept_off_by_protect`,
`tests/battle/refused_moves_test.gd::test_encore_lasts_the_turns_the_config_says`,
`tests/battle/refused_moves_test.gd::test_encore_s_move_is_one_its_target_may_use_again`,
`tests/battle/refused_moves_test.gd::test_encore_s_default_list_is_the_reference_s`

Why: Better than the reference: two wikis agree an Encore'd Pokémon whose
move is disabled struggles; the reference has it try the move, stopped.

### MOV-282 Torment keeps its target from using a move twice in a row

Torment's target can't use the move it used last since it came out
(Struggle left aside) till it leaves, unless Instruct has it used:
"{pokemon} was subjected to torment!". Refused in the menu ("{pokemon}
can't use the same move twice in a row due to the torment!"); "But it
failed!" if used anyway. A target tormented already: "It doesn't
affect…", as the reference.

- **Given** a foe that used Jab under Torment, **when** it chooses again,
  **then** Jab is refused.

Tests: `tests/battle/refused_moves_test.gd::test_torment_keeps_its_target_from_its_last_move_twice_in_a_row`,
`tests/battle/refused_moves_test.gd::test_a_tormented_pokemon_s_last_move_chosen_is_refused`,
`tests/battle/refused_moves_test.gd::test_a_tormented_pokemon_using_its_last_move_again_fails`,
`tests/battle/refused_moves_test.gd::test_torment_refuses_only_the_last_move_since_it_came_out_struggle_aside`,
`tests/battle/refused_moves_test.gd::test_torment_doesn_t_affect_one_tormented_already`

### MOV-283 Imprison seals its user's moves from its foes

Imprison's user's foes on the field can't use a move it knows, Struggle
aside, till it leaves: "{pokemon} sealed any moves its target shares with
it!". Refused in the menu and stopped if used anyway: "{pokemon} can't use
its sealed {move}!". Its holder and its allies use them. "But it failed!"
from a user sealing already.

- **Given** a Pokémon knowing Jab that used Imprison, **when** a foe
  knowing Jab chooses, **then** Jab is refused.

Tests: `tests/battle/refused_moves_test.gd::test_imprison_seals_its_user_s_moves_from_its_foes`,
`tests/battle/refused_moves_test.gd::test_a_move_sealed_used_anyway_is_stopped`,
`tests/battle/refused_moves_test.gd::test_imprison_fails_on_a_user_sealing_already`,
`tests/battle/refused_moves_test.gd::test_imprison_spares_its_holder_its_allies_and_ends_as_it_leaves`

### MOV-284 Snatch steals the next move flagged so another uses

For the turn, Snatch's user waits: "{pokemon} waits for a target to make
a move!". The next `snatchable` move another Pokémon uses, a foe's or an
ally's, is played by the fastest of those waiting, on itself, as the
reference: "{pokemon} snatched {target}'s move!". The move's user spends
its PP and remembers the move; it is marked `snatched` for the turn.
"But it failed!" from a user waiting already.

- **Given** a Pokémon that used Snatch, **when** a foe uses Swords Dance,
  **then** the Snatch user's Attack rises, not the foe's.

Tests: `tests/battle/reflected_moves_test.gd::test_the_batch_s_procedures_are_given_to_the_service`,
`tests/battle/reflected_moves_test.gd::test_snatch_steals_a_foe_s_move_flagged_so`,
`tests/battle/reflected_moves_test.gd::test_snatch_waits_this_turn_only`,
`tests/battle/reflected_moves_test.gd::test_snatch_fails_from_a_user_waiting_already`,
`tests/battle/reflected_moves_test.gd::test_the_stolen_move_is_played_by_its_thief`,
`tests/battle/reflected_moves_test.gd::test_the_fastest_other_one_waiting_steals_an_ally_s_move_too`,
`tests/battle/reflected_moves_test.gd::test_the_thief_s_own_abilities_play_the_stolen_move`

### MOV-285 Magic Coat sends a status move back to its user

For the turn, Magic Coat's user sends back the `reflectable` status moves
reaching it: "{pokemon} shrouded itself with Magic Coat!". Once accuracy,
immunity and Protect are tested, the move is played by its holder on its
user, unsaid, as the reference; a move sent back is not sent again, and a
Mold Breaker user goes past it. Spikes, Toxic Spikes, Stealth Rock and
Sticky Web sent back land on their user's side, their layers counted
there. "But it failed!" when its
user acts last this turn.

- **Given** a Pokémon that used Magic Coat, **when** a foe uses Leer on
  it, **then** the foe's Defense falls.

Tests: `tests/battle/reflected_moves_test.gd::test_magic_coat_sends_a_status_move_back_unsaid`,
`tests/battle/reflected_moves_test.gd::test_magic_coat_fails_from_a_user_acting_last`,
`tests/battle/reflected_moves_test.gd::test_magic_coat_lasts_the_turn`,
`tests/battle/reflected_moves_test.gd::test_a_mold_breaker_goes_past_magic_coat_as_the_reference`,
`tests/battle/reflected_moves_test.gd::test_a_holder_immune_or_missed_sends_nothing_back`,
`tests/battle/reflected_moves_test.gd::test_spikes_sent_back_land_on_their_user_s_side`,
`tests/battle/reflected_moves_test.gd::test_every_hazard_sent_back_lands_on_its_user_s_side`,
`tests/battle/reflected_moves_test.gd::test_a_move_sent_back_is_not_sent_again`,
`tests/battle/reflected_moves_test.gd::test_only_a_status_move_flagged_so_is_sent_back`,
`tests/battle/reflected_moves_test.gd::test_a_move_sent_back_is_played_by_its_holder`,
`tests/battle/reflected_moves_test.gd::test_a_holder_sends_a_move_back_once_whatever_its_effects`,
`tests/battle/reflected_moves_test.gd::test_magic_coat_fails_as_any_move_its_user_may_not_use`

Why: Better than the reference: the holder plays the move it sends back,
its user the target, as the main games; the reference has the user play
it on itself.

### MOV-286 Camouflage gives its user the battle's place's type

Camouflage's user takes as its only type the one of the battle's place,
the terrain first (`camouflage_types`, the reference's table): "{pokemon}
transformed into the {type} type!". A type added after its own is gone.
A place with no type keeps it off, unsaid.

- **Given** a battle in a cave, **when** a Pokémon uses Camouflage,
  **then** it is Rock alone.

Tests: `tests/battle/typed_moves_test.gd::test_the_batch_s_procedures_are_given_to_the_service`,
`tests/battle/typed_moves_test.gd::test_retype_sets_one_type_its_added_one_gone_or_kept_saying_so`,
`tests/battle/typed_moves_test.gd::test_camouflage_takes_the_place_s_type`,
`tests/battle/typed_moves_test.gd::test_camouflage_reads_the_terrain_first_and_regular_ground_by_default`,
`tests/battle/typed_moves_test.gd::test_camouflage_on_a_place_with_no_type_changes_nothing_unsaid`,
`tests/battle/typed_moves_test.gd::test_camouflage_s_types_are_the_reference_s`

### MOV-287 Soak makes its target Water alone

Soak's target is Water alone till it leaves, a type added after its own
gone, marked so: "{pokemon} transformed into the Water type!". A target
marked already, Water alone, behind a doll or with Multitype or RKS System
is left out, as the reference; "But it failed!" when all are. Magic Powder
gives Psychic the same way.

- **Given** a Normal and Flying foe, **when** a Pokémon uses Soak on it,
  **then** the foe is Water alone.

Tests: `tests/battle/typed_moves_test.gd::test_soak_makes_its_target_water_alone_till_it_leaves`,
`tests/battle/typed_moves_test.gd::test_soak_gives_each_move_its_type`,
`tests/battle/typed_moves_test.gd::test_soak_fails_on_a_target_left_out`,
`tests/battle/typed_moves_test.gd::test_soak_on_a_water_type_with_another_works`,
`tests/battle/typed_moves_test.gd::test_soak_leaves_out_only_the_targets_left_out`

### MOV-288 Conversion gives its user its first move's type

Conversion's user takes the type of its first move as its own, a type
added after them kept, as the reference: "{pokemon} transformed into the
{type} type!". It works on a user of that type already.

- **Given** a Pokémon knowing Ember first, **when** it uses Conversion,
  **then** it is Fire.

Tests: `tests/battle/typed_moves_test.gd::test_conversion_takes_its_first_move_s_type_its_added_one_kept`,
`tests/battle/typed_moves_test.gd::test_conversion_with_a_typeless_first_move_leaves_its_user_typeless`

### MOV-289 Conversion 2 gives its user a type resisting its target's last move

Conversion 2's user takes a type drawn among those resisting the type of
the move its target used last, an immunity counting, its own types among
them, a type added after its own kept, as the reference. "But it failed!"
when its target used no move, or only Struggle, Revelation Dance or a
typeless one; of its targets, the one that moved last with a move it can
read gives the type.

- **Given** a foe that used Tackle, **when** a Pokémon uses Conversion 2,
  **then** it is Ghost or Rock.

Tests: `tests/battle/typed_moves_test.gd::test_conversion_2_takes_a_type_resisting_its_target_s_last_move`,
`tests/battle/typed_moves_test.gd::test_conversion_2_draws_among_every_resisting_type`,
`tests/battle/typed_moves_test.gd::test_conversion_2_reads_the_target_that_moved_last`,
`tests/battle/typed_moves_test.gd::test_conversion_2_fails_on_a_move_it_cannot_read`,
`tests/battle/typed_moves_test.gd::test_conversion_2_on_a_type_none_resists_changes_nothing`

Why: Better than the reference: of its targets, the one that moved last
with a move it can read, as its test before; the reference reads the one
that moved last, Struggle or not.

### MOV-290 Reflect Type gives its user its target's types

Reflect Type's user takes its target's types, the type added after them
too (its own typeless: Normal): "{pokemon}'s type became the same as
{target}'s type!". A typeless target, or Arceus or Silvally, changes
nothing, unsaid, as the reference.

- **Given** a Normal and Flying foe, **when** a Pokémon uses Reflect Type
  on it, **then** it is Normal and Flying.

Tests: `tests/battle/typed_moves_test.gd::test_reflect_type_copies_its_target_s_types_its_added_one_too`,
`tests/battle/typed_moves_test.gd::test_reflect_type_on_a_target_with_its_added_type_alone_gives_normal`,
`tests/battle/typed_moves_test.gd::test_reflect_type_changes_nothing_on_a_typeless_target_or_arceus`

### MOV-291 Entrainment, Simple Beam and Worry Seed give their target an ability

Entrainment gives its target its user's ability, Simple Beam Simple,
Worry Seed Insomnia, till it leaves, as the reference: the target's
banner, the new one's, "{pokemon} acquired {ability}!", then the new
ability comes in as on entering (an Intimidate scares, Insomnia wakes it),
unless it is the target's own. A target with that ability already, one
whose ability can't change (`UNCHANGEABLE`), or one the move can't
replace (Truant; Simple, Insomnia: `KEPT_FROM`) is left out; Entrainment
also needs an ability its user has and a target can take (none while
suppressed, none of `UNRECEIVABLE`). "But it failed!" when all are left
out. A suppressed target takes the ability, still suppressed; sent back
by Magic Coat, the move is tested again on its new target.

- **Given** a user of Intimidate, **when** it uses Entrainment on a foe,
  **then** the foe has Intimidate and scares the user.

Tests: `tests/battle/changed_abilities_test.gd::test_the_batch_s_procedures_are_given_to_the_service`,
`tests/battle/changed_abilities_test.gd::test_the_lists_are_the_reference_s`,
`tests/battle/changed_abilities_test.gd::test_can_change_tests_the_giver_the_receiver_and_the_move`,
`tests/battle/changed_abilities_test.gd::test_entrainment_gives_its_user_s_ability_which_comes_in`,
`tests/battle/changed_abilities_test.gd::test_entrainment_fails_on_a_target_left_out`,
`tests/battle/changed_abilities_test.gd::test_entrainment_from_a_suppressed_user_fails`,
`tests/battle/changed_abilities_test.gd::test_simple_beam_gives_simple_even_from_a_suppressed_user`,
`tests/battle/changed_abilities_test.gd::test_simple_beam_fails_on_simple_or_truant`,
`tests/battle/changed_abilities_test.gd::test_worry_seed_gives_insomnia_waking_its_target`,
`tests/battle/changed_abilities_test.gd::test_a_suppressed_target_takes_the_ability_underneath_still_suppressed`,
`tests/battle/changed_abilities_test.gd::test_a_move_sent_back_gives_the_ability_the_other_way`,
`tests/battle/changed_abilities_test.gd::test_a_move_sent_back_tests_its_new_target`,
`tests/battle/changed_abilities_test.gd::test_no_move_changes_its_user_s_own_ability`,
`tests/battle/changed_abilities_test.gd::test_an_ability_given_back_as_its_own_does_not_come_in_again`,
`tests/battle/changed_abilities_test.gd::test_a_weather_lock_given_or_taken_is_told`

### MOV-292 Role Play copies its target's ability

Role Play's user takes its target's ability till it leaves, as Entrainment
the other way: "{pokemon} acquired {ability}!", the user named. Left out
as Entrainment's target, the user and the target swapped.

- **Given** a foe of Intimidate, **when** a Pokémon uses Role Play on it,
  **then** the user has Intimidate and scares the foe.

Tests: `tests/battle/changed_abilities_test.gd::test_role_play_copies_its_target_s_ability`,
`tests/battle/changed_abilities_test.gd::test_role_play_fails_on_an_ability_left_out`

### MOV-293 Skill Swap swaps its user's and its target's abilities

Skill Swap swaps the user's ability and its target's, as the reference:
both banners, both new ones, "{pokemon} swapped Abilities with its
target!", then each comes in, the user first, unless it has its own back.
It fails if they have the same ability, or if either can't give or take
it.

- **Given** a user of Intimidate and a foe of Clear Body, **when** it uses
  Skill Swap, **then** the foe's Intimidate meets the user's Clear Body.

Tests: `tests/battle/changed_abilities_test.gd::test_skill_swap_swaps_then_each_comes_in_the_user_first`,
`tests/battle/changed_abilities_test.gd::test_skill_swap_fails_on_an_ability_left_out_on_either_side`,
`tests/battle/changed_abilities_test.gd::test_swapped_back_its_own_does_not_come_in_again`

### MOV-294 Power of Alchemy and Receiver take a fainted ally's ability

An ally of a holder of Power of Alchemy or Receiver fainting on the field
gives the holder its ability, as the reference: "{pokemon}'s {ability}
was taken over!", the holder named and the ally's ability said, before
the ally's words. Not an ability left out (`UNRECEIVABLE`), not a
suppressed one, not once the battle is decided.

- **Given** a holder of Receiver beside an ally of Intimidate, **when**
  the ally faints, **then** the holder has Intimidate.

Tests: `tests/battle/changed_abilities_test.gd::test_receiver_takes_a_fainted_ally_s_ability`,
`tests/battle/changed_abilities_test.gd::test_receiver_takes_no_ability_left_out_nor_a_suppressed_one`,
`tests/battle/changed_abilities_test.gd::test_receiver_takes_nothing_from_a_foe_itself_or_once_the_battle_is_won`

### MOV-295 Power Split and Guard Split average their user's and target's stats

Power Split averages its user's and its target's Attack, and their Sp.
Atk, Guard Split their Defense and Sp. Def, rounded down, till each
leaves the field, as the reference: "{pokemon} shared its power with the
target!", "{pokemon} shared its guard with the target!". A stat set so
(`set_basis()` of `WgBattler`) stays through a level gained, is copied by
Transform over the copier's own, and goes as its Pokémon leaves. "But it
failed!" when every target is out of reach (Fly), which is left out.

- **Given** a user of Attack 100 and a foe of Attack 51, **when** it uses
  Power Split, **then** both have Attack 75.

Tests: `tests/battle/stats_edited_test.gd::test_the_batch_s_procedures_are_given_to_the_service`,
`tests/battle/stats_edited_test.gd::test_a_stat_set_stays_through_a_level_gained_and_goes_as_it_leaves`,
`tests/battle/stats_edited_test.gd::test_transform_copies_the_stats_set_over_its_own`,
`tests/battle/stats_edited_test.gd::test_power_split_averages_attack_and_special_attack_rounded_down`,
`tests/battle/stats_edited_test.gd::test_guard_split_averages_defense_and_special_defense`,
`tests/battle/stats_edited_test.gd::test_a_target_out_of_reach_fails`,
`tests/battle/stats_edited_test.gd::test_a_target_out_of_reach_is_left_out`

### MOV-296 Speed Swap swaps its user's and target's Speeds

Speed Swap swaps its user's and its target's Speeds till each leaves,
saying nothing, as the reference.

- **Given** a user of Speed 500 and a foe of Speed 20, **when** it uses
  Speed Swap, **then** the user has Speed 20 and the foe 500.

Tests: `tests/battle/stats_edited_test.gd::test_speed_swap_swaps_the_speeds_saying_nothing`

### MOV-297 Power Trick swaps its user's Attack and Defense

Power Trick swaps its user's Attack and Defense till it leaves:
"{pokemon} switched its Attack and Defense!"; used again, they are swapped
back. Baton Pass passes it: the one coming in has its own swapped.

- **Given** a Pokémon of Attack 30 and Defense 90, **when** it uses Power
  Trick, **then** it has Attack 90 and Defense 30.

Tests: `tests/battle/stats_edited_test.gd::test_power_trick_swaps_its_attack_and_defense_then_back`,
`tests/battle/stats_edited_test.gd::test_power_trick_is_passed_by_baton_pass`

Why: Better than the reference: Baton Pass passes Power Trick, as the
main games and two wikis; the reference's swap, kept off its effects, is
lost.

### MOV-298 Power Swap, Guard Swap and Heart Swap swap stages

Power Swap swaps its user's and its target's Attack and Sp. Atk stages,
Guard Swap their Defense and Sp. Def ones, Heart Swap all, accuracy and
evasion too, as the reference: "{pokemon} switched all changes to its
Attack and Sp. Atk with its target!", "… Defense and Sp. Def …",
"{pokemon} switched stat changes with its target!". Each stage changed is
shown, nothing else told (Contrary, Defiant).

- **Given** a user at +2 Attack and a foe at -1, **when** it uses Power
  Swap, **then** the user is at -1 and the foe at +2.

Tests: `tests/battle/stats_edited_test.gd::test_power_swap_and_guard_swap_swap_their_stages`,
`tests/battle/stats_edited_test.gd::test_heart_swap_swaps_every_stage_with_its_events`

### MOV-299 Psych Up copies its target's stages and Focus Energy

Psych Up's user takes its target's stages, accuracy and evasion too, its
own all replaced: "{pokemon} copied {target}'s stat changes!". A target
with Focus Energy gives its user a Focus Energy of its own, the target
keeping its; a target without makes its user lose its own, as the
reference.

- **Given** a foe at +2 Attack with Focus Energy, **when** a Pokémon uses
  Psych Up on it, **then** it is at +2 Attack with Focus Energy.

Tests: `tests/battle/stats_edited_test.gd::test_psych_up_copies_its_target_s_stages_and_focus_energy`,
`tests/battle/stats_edited_test.gd::test_psych_up_keeps_its_focus_energy_or_loses_it_as_its_target_has_it`

Why: Better than the reference: its user takes a Focus Energy of its own;
the reference hands it its target's, which works for its target alone.

### MOV-300 Topsy-Turvy reverses its target's stages

Topsy-Turvy turns each stage of its target the other way, as the
reference: "{pokemon}'s stat changes were all reversed!"; "But it
failed!" when no target has any.

- **Given** a foe at +2 Attack and -3 Defense, **when** a Pokémon uses
  Topsy-Turvy on it, **then** it is at -2 Attack and +3 Defense.

Tests: `tests/battle/stats_edited_test.gd::test_topsy_turvy_reverses_its_target_s_stages`,
`tests/battle/stats_edited_test.gd::test_topsy_turvy_fails_on_a_target_without_stages`

### MOV-301 A stage set, or a stage change tested, unsaid

`set_stage()` of `battle_statuses.gd` sets a stage, bounded to ±6, with
a `stat` event if it changed, no effect told, nothing said, as the
reference's `set_stat_stage`. `stage_changes()` tells whether
`change_stage()` would change a stage: turned (Contrary), not prevented
(Clear Body, Mist, a doll), not at its bound; nothing said nor shown.

- **Given** a Pokémon of Contrary at +6 Attack, **when** an Attack rise
  is tested, **then** it would change, and nothing is said.

Tests: `tests/battle/stats_edited_test.gd::test_set_stage_is_bounded_and_shows_a_change_only`,
`tests/battle/stats_edited_test.gd::test_stage_changes_tells_unsaid_whether_a_stage_would_change`

### MOV-302 Charge, Focus Energy and Minimize mark their user

Each mark comes after the move's stages, as the reference: Charge's
(its Sp. Def +1) doubles its user's Electric moves till the end of the
next turn, the first not ending it, "{pokemon} began charging power!",
none and nothing said if it has one; Focus Energy's raises its critical
stage by 2 till it leaves, "{pokemon} is getting pumped!", "But it
failed!" if it has one; Minimize's (its evasion +2) makes Stomp and its
kind deal it twice their damage and never miss it, one mark only.

- **Given** a Pokémon, **when** it uses Charge, **then** its Electric move
  next turn deals twice its damage.

Tests: `tests/battle/user_boosts_test.gd::test_the_batch_s_procedures_are_given_to_the_service`,
`tests/battle/user_boosts_test.gd::test_charge_doubles_its_electric_moves_till_the_end_of_the_next_turn`,
`tests/battle/user_boosts_test.gd::test_charge_once_charged_says_nothing_and_adds_none`,
`tests/battle/user_boosts_test.gd::test_focus_energy_pumps_its_user_once`,
`tests/battle/user_boosts_test.gd::test_minimize_marks_its_user_once`

### MOV-303 Autotomize lightens its user by 100 kg

Autotomize raises its user's Speed by 2, then, if it rose, takes 100 kg
off its weight as felt (Heavy Metal's included), at least 0.1 kg, set
before its ability till it leaves (`set_weight()` of `WgBattler`), as
the reference: "{pokemon} became nimble!".

- **Given** a Pokémon of 250 kg, **when** it uses Autotomize, **then** it
  weighs 150 kg.

Tests: `tests/battle/user_boosts_test.gd::test_autotomize_lightens_its_user_by_100_kg_till_it_leaves`,
`tests/battle/user_boosts_test.gd::test_autotomize_leaves_at_least_0_1_kg`,
`tests/battle/user_boosts_test.gd::test_autotomize_lightens_nothing_once_its_speed_is_at_most`

### MOV-304 Acupressure raises a stage drawn among those that can rise

Acupressure raises by 2 a stage of its target, accuracy and evasion
too, drawn among those that would rise (`stage_changes()`), as the
reference; "But it failed!" when none would.

- **Given** a Pokémon with only its Defense below +6, **when** it uses
  Acupressure, **then** its Defense rises by 2.

Tests: `tests/battle/user_boosts_test.gd::test_acupressure_raises_by_2_a_stage_that_can_rise`,
`tests/battle/user_boosts_test.gd::test_acupressure_draws_among_the_stages_that_can_rise`

### MOV-305 Belly Drum maximizes its user's Attack for half its HP

Belly Drum raises its user's Attack by 6, then its user loses half its
HP, rounded down, "{pokemon} cut its own HP and maximized its Attack!",
and its Attack is raised by 12 again ("won't go any higher"), as the
reference. "But it failed!" at half its HP or less, or with an Attack
that can't rise but under Contrary.

- **Given** a Pokémon at full HP, **when** it uses Belly Drum, **then** it
  is at +6 Attack with half its HP.

Tests: `tests/battle/user_boosts_test.gd::test_belly_drum_raises_then_cuts_half_its_hp`,
`tests/battle/user_boosts_test.gd::test_belly_drum_fails_at_half_its_hp_or_at_its_most_attack`,
`tests/battle/user_boosts_test.gd::test_belly_drum_on_a_target_at_half_its_hp_does_nothing`

### MOV-306 Captivate lowers only a target of the other gender

Captivate lowers its target's Sp. Atk by 2; it doesn't affect a target
of its user's gender, a genderless one, nor one of Oblivious, as the
reference: a genderless user's works.

- **Given** a male user and a female foe, **when** it uses Captivate,
  **then** the foe's Sp. Atk falls by 2.

Tests: `tests/battle/user_boosts_test.gd::test_captivate_lowers_a_target_of_the_other_gender`,
`tests/battle/user_boosts_test.gd::test_captivate_does_not_affect_its_gender_a_genderless_target_or_oblivious`

### MOV-307 Toxic Thread fails only on a target it can neither slow nor poison

Toxic Thread lowers its target's Speed and poisons it; on a target whose
Speed it can't lower and that can't be poisoned (`status_works()` of
`battle_statuses.gd`, unsaid), "But it failed!", as the reference.

- **Given** a foe at -6 Speed, **when** a Pokémon uses Toxic Thread on it,
  **then** it is poisoned.

Tests: `tests/battle/user_boosts_test.gd::test_toxic_thread_fails_only_on_a_target_it_can_neither_slow_nor_poison`,
`tests/battle/user_boosts_test.gd::test_status_works_tells_unsaid_whether_a_status_would_be_given`

### MOV-308 Gravity holds every battler down for 5 turns

Gravity puts its effect on the field for 5 turns, counted at the end of
each, as the reference: "Gravity intensified!", then Magnet Rise and
Telekinesis end on the battlers on the field, and one gone up by a move
flagged `gravity` (Fly, Bounce) comes down, its turn to come lost:
"{pokemon} couldn't stay airborne because of gravity!". While it is on,
every battler is on the ground, a move but a one-hit KO hits 5/3 as
often, and the moves flagged `gravity` are refused, chosen or used:
"{pokemon} can't use {move} because of gravity!". As it ends, "Gravity
returned to normal!". Used while it is on, "But it failed!".

Why: Better than the reference: it brings a battler down with "{pokemon}
kept going and crashed!" (High Jump Kick's words), a slip for the words
the main games show.

- **Given** Gravity on, **when** a Pokémon picks High Jump Kick, **then**
  it is refused.

Tests: `tests/battle/field_rooms_test.gd::test_the_batch_s_procedures_are_given_to_the_service`,
`tests/battle/field_rooms_test.gd::test_gravity_grounds_and_ends_after_5_turns_with_its_words`,
`tests/battle/field_rooms_test.gd::test_gravity_used_while_on_fails`,
`tests/battle/field_rooms_test.gd::test_gravity_raises_accuracy_by_5_thirds`,
`tests/battle/field_rooms_test.gd::test_gravity_refuses_the_flagged_moves_chosen_or_used`,
`tests/battle/field_rooms_test.gd::test_gravity_ends_magnet_rise_and_brings_down_a_flying_battler`,
`tests/battle/field_rooms_test.gd::test_gravity_brings_down_only_one_out_of_reach_by_a_flagged_move`,
`tests/battle/field_rooms_test.gd::test_gravity_leaves_one_gone_by_an_unflagged_move`,
`tests/battle/field_rooms_test.gd::test_a_field_effect_ended_is_not_on_the_field`

### MOV-309 Trick Room lets the slower move first for 5 turns

Trick Room puts its effect on the field for 5 turns, "{pokemon} twisted
the dimensions!", as the reference: among moves of the same priority,
the slower goes first, a tie still drawn; switches, items and running
keep their order. As it ends, or once used again, "The twisted
dimensions returned to normal!", and nothing else said.

Why: Better than the reference: used again, it ends at once with its
words, as Magic Room; the reference ends it unsaid and says so at the
end of the turn.

- **Given** Trick Room on, **when** a fast and a slow Pokémon use a move,
  **then** the slow one moves first.

Tests: `tests/battle/field_rooms_test.gd::test_trick_room_lets_the_slower_move_first_for_5_turns`,
`tests/battle/field_rooms_test.gd::test_trick_room_used_again_ends_with_its_words_only`,
`tests/battle/field_rooms_test.gd::test_trick_room_keeps_the_speed_order_off_moves`

### MOV-310 Wonder Room swaps the Defense and Sp. Def of those on the field

Wonder Room puts its effect on the field for 5 turns, as the reference:
"It created a bizarre area in which Defense and Sp. Def stats are
swapped!", and the Defense and Sp. Def of its user and of its targets,
but one out of reach, swap (`set_basis()`); one coming in
later keeps its own. As it ends, or once used again, "Wonder Room wore
off, and Defense and Sp. Def stats returned to normal!", and those it
swapped swap back; one that left in between, its stats back as it left,
is left out (not one Mega Evolving).

Why: Better than the reference: used again, it ends at once with its
words, as Magic Room (the reference: unsaid, then said at the end of the
turn); and the reference swaps back whoever it swapped and is on the
field, so one that left and came back would be swapped anew.

- **Given** Wonder Room on, **when** a Pokémon is hit by a physical move,
  **then** its Sp. Def counts as its Defense.

Tests: `tests/battle/field_rooms_test.gd::test_wonder_room_swaps_the_defences_of_those_on_the_field`,
`tests/battle/field_rooms_test.gd::test_wonder_room_used_again_swaps_back_with_its_words_only`,
`tests/battle/field_rooms_test.gd::test_wonder_room_leaves_one_out_of_reach`,
`tests/battle/field_rooms_test.gd::test_wonder_room_swaps_no_newcomer_nor_one_back_again`,
`tests/battle/field_rooms_test.gd::test_wonder_room_keeps_one_mega_evolving`

### MOV-311 Ion Deluge turns Normal moves Electric for the turn

Ion Deluge puts Ion Deluge on the field for the rest of the turn, "A
deluge of ions showers the battlefield!", as Plasma Fists: a Normal move
turns Electric. Used while it is on, "But it failed!", as the reference.

- **Given** Ion Deluge used, **when** a Pokémon uses Tackle the same
  turn, **then** it is an Electric move.

Tests: `tests/battle/field_rooms_test.gd::test_ion_deluge_turns_normal_moves_electric_this_turn_and_fails_while_on`

### MOV-312 Tailwind doubles its side's Speed for 4 turns

Tailwind puts its effect on its user's side for 4 turns, the end of the
turn it came included, as the reference: the Speed of a Pokémon on it is
doubled. "The Tailwind blew from behind your team!" ("… the opposing
team!" for the foe's); as it ends, "Your team's Tailwind petered out!".
On already, "But it failed!".

- **Given** Tailwind on its side, **when** a Pokémon's Speed is read,
  **then** it is twice its own.

Tests: `tests/battle/side_guards_test.gd::test_the_batch_s_procedures_are_given_to_the_service`,
`tests/battle/side_guards_test.gd::test_tailwind_doubles_its_side_s_speed_for_4_turns`,
`tests/battle/side_guards_test.gd::test_tailwind_on_already_fails`,
`tests/battle/side_guards_test.gd::test_the_foe_s_guards_say_so_and_end_with_the_foe_s_words`,
`tests/battle/side_guards_test.gd::test_court_change_takes_tailwind_and_lucky_chant_across`

### MOV-313 Lucky Chant keeps critical hits off its side for 5 turns

Lucky Chant puts its effect on its user's side for 5 turns, as the
reference: no critical hit on a Pokémon on it. "Lucky Chant shielded
your team from critical hits!"; as it ends, "Your team's Lucky Chant
wore off!". On already, it fails saying nothing, as the reference.

- **Given** Lucky Chant on its side, **when** a foe hits a Pokémon on it,
  **then** it is no critical hit.

Tests: `tests/battle/side_guards_test.gd::test_lucky_chant_keeps_critical_hits_off_its_side_for_5_turns`,
`tests/battle/side_guards_test.gd::test_lucky_chant_on_already_fails_saying_nothing`

### MOV-314 Mist keeps its side's stats from falling

Mist puts Mist (`effects/mist.gd`, Guard Spec.'s) on its user's side for
5 turns, "Your team became shrouded in mist!", as the reference; on
already, "But it failed!".

- **Given** Mist on its side, **when** a foe uses Growl, **then** the
  Attack does not fall.

Tests: `tests/battle/side_guards_test.gd::test_mist_keeps_its_side_s_stats_from_falling`


### MOV-344 Mist keeps a drop with no launcher off: Sticky Web

As the reference: a drop on its side with no Pokémon lowering it (Sticky
Web, Gooey) is kept off, "… is protected by the mist!".

- **Given** Mist and Sticky Web on its side, **when** a Pokémon comes in,
  **then** "… was caught in a sticky web!", then "… is protected by the
  mist!", its Speed unchanged.

Tests: `tests/battle/move_mechanics_test.gd::test_mist_keeps_sticky_web_s_drop_off`

Why: The reference's kept: Bulbapedia's and Poképédia's Mist and Sticky
Web say nothing of it.

### MOV-315 Crafty Shield keeps status moves off its side for the turn

Crafty Shield guards its user and its allies till the end of the turn,
"Crafty Shield protected your team!": a status move of another, but
Curse, is kept off, "Crafty Shield protected {pokemon}!", as the
reference. Feint lifts it, its power raised as on Protect.

Why: Better than the reference: it lasts the turn, as Poképédia says;
the reference's lasts till its holder leaves, yet its own Feint lifts it
with Protect, as a guard for the turn, and its words are a turn guard's.

- **Given** Crafty Shield used, **when** a foe uses Growl that turn,
  **then** it is kept off; the next turn, it works.

Tests: `tests/battle/side_guards_test.gd::test_crafty_shield_keeps_off_a_foe_s_status_move_for_the_turn`,
`tests/battle/side_guards_test.gd::test_crafty_shield_lets_through_its_holder_s_own_moves_curse_and_blows`,
`tests/battle/side_guards_test.gd::test_feint_lifts_crafty_shield_its_power_raised`

### MOV-316 Wish heals its user's place at the end of the next turn

As the reference: at the end of the turn after Wish, whoever stands in its
user's place, alive, gets back half its user's max HP as it was then,
"{pokemon}'s wish came true!", its user named; at full HP, "{pokemon}'s
HP is full!", as Healing Wish, Lunar Dance and Purify's heals. Wish
fails, "But it failed!", while one waits in that place.

- **Given** Wish used at 1 HP, **when** the next turn ends, **then** its
  user has half its max HP back, "Plainmon's wish came true!".
- **Given** a wish waiting, **when** Wish is used again, **then** "But it
  failed!".
- **Given** its user switched out, **when** the wish comes true, **then**
  the one in its place is healed, the wisher named.

Tests: `tests/battle/later_heals_test.gd::test_wish_heals_its_place_at_the_end_of_the_next_turn_half_its_user_s_max_hp`,
`tests/battle/later_heals_test.gd::test_wish_fails_while_one_waits_there_and_says_the_hp_is_full_at_full_hp`,
`tests/battle/later_heals_test.gd::test_the_one_standing_in_the_place_gets_the_wish_its_wisher_named`,
`tests/battle/later_heals_test.gd::test_a_fallen_place_takes_no_wish_and_a_foe_s_wish_says_so`

### MOV-317 Healing Wish and Lunar Dance faint their user and heal the next one in its place

As the reference: their user faints; the next to come in its place,
whatever its HP, "The healing wish came true for {pokemon}!" or
"{pokemon} became cloaked in mystical moonlight!", gets back all its HP
and is cured of its status; from Lunar Dance, its moves' PP too. "But it
failed!" with no one to come.

Kept as the reference: the gift is spent on one at full HP; from
Generation VIII, the main games keep it for one hurt (Poképédia alone
says so).

- **Given** Healing Wish with a poisoned Leafmon at 1 HP behind, **when**
  used, **then** its user faints; sent in, Leafmon is healed and cured.
- **Given** Lunar Dance, **when** the next one comes, **then** its PP are
  back too.
- **Given** no one behind, **when** used, **then** "But it failed!", its
  user standing.
- **Given** a trainer's, **when** its next one comes, **then** it is
  healed.

Tests: `tests/battle/later_heals_test.gd::test_healing_wish_faints_its_user_and_heals_the_next_to_come`,
`tests/battle/later_heals_test.gd::test_lunar_dance_gives_its_pp_back_too_and_heals_a_full_one_all_the_same`,
`tests/battle/later_heals_test.gd::test_healing_wish_fails_with_no_one_to_come`,
`tests/battle/later_heals_test.gd::test_a_trainer_s_next_one_is_healed_as_it_comes`,
`tests/battle/later_heals_test.gd::test_the_gift_waits_for_one_coming_in_its_place_only`

### MOV-318 Roost heals half and takes its user's Flying type away for the turn

As the reference: Roost heals half its user's max HP; healed, its user
loses its Flying type till the end of the turn, a pure Flying type left
a Normal one, a type added after its own kept. At full HP it fails and
keeps its types.

Why: Better than the reference: only what Roost took comes back, and
not over a type change made since (Soak in that turn stays), as the main
games; the reference puts back its species' types, wiping any type
change of the battle (Soak, Burn Up, Protean), Flying or not.

- **Given** a Normal and Flying user at 1 HP, **when** Roost then a foe's
  Earthquake, **then** healed, it is hit; at the end of the turn, Normal
  and Flying again.
- **Given** a pure Flying type, **when** healed by Roost, **then** Normal.
- **Given** Soak after Roost, **when** the turn ends, **then** Water.

Tests: `tests/battle/later_heals_test.gd::test_roost_heals_half_and_takes_flying_away_till_the_end_of_the_turn`,
`tests/battle/later_heals_test.gd::test_a_pure_flying_type_is_left_normal_its_added_type_kept`,
`tests/battle/later_heals_test.gd::test_roost_at_full_hp_fails_and_keeps_flying`,
`tests/battle/later_heals_test.gd::test_a_type_change_since_roost_stays_and_one_not_flying_keeps_its_types`

### MOV-319 Shore Up heals two thirds in a sandstorm, Floral Healing on Grassy Terrain

As the reference: half the max HP otherwise. Shore Up is on its user
(STU-190).

- **Given** a sandstorm, **when** Shore Up is used, **then** two thirds;
  in the rain, half.
- **Given** Grassy Terrain, **when** Floral Healing is used on a foe,
  **then** two thirds; on Misty Terrain, half.

Tests: `tests/battle/later_heals_test.gd::test_shore_up_heals_two_thirds_in_a_sandstorm_half_otherwise`,
`tests/battle/later_heals_test.gd::test_floral_healing_heals_two_thirds_on_grassy_terrain_half_otherwise`

### MOV-320 Purify cures its target's status, then heals its user

As the reference: its target is cured, its words said, then its user gets
back half its max HP; "But it failed!" when its target has no status.

- **Given** a burned foe, **when** Purify is used, **then** it is cured,
  then its user healed.
- **Given** a foe with no status, **when** Purify is used, **then** "But
  it failed!".

Tests: `tests/battle/later_heals_test.gd::test_purify_cures_its_target_then_heals_its_user`,
`tests/battle/later_heals_test.gd::test_purify_at_full_hp_says_so`,
`tests/battle/later_heals_test.gd::test_purify_fails_on_one_with_no_status`

### MOV-321 Stockpile counts up to three, used up by Spit Up and Swallow

As the reference: Stockpile adds one to its user's count, "{pokemon}
stockpiled {count}!", then raises its Defense and Special Defense by a
stage; "But it failed!" at three. Spit Up hits with 100 power for each
one; Swallow gives back a quarter, a half or all of its user's max HP
(rounded) for one, two or three. Both fail with none, and then use them
up: the stages Stockpile gave taken back (none past the most), "{pokemon}'s
stockpiled effect wore off!". Swallow at full HP says "{pokemon}'s HP is
full!" and keeps them.

- **Given** three stockpiled, **when** Stockpile is used, **then** "But it
  failed!", the stages at +3.
- **Given** Defense at +5, **when** Stockpile twice then Spit Up, **then**
  Defense back at +5, Special Defense at 0.
- **Given** two stockpiled, **when** Spit Up hits, **then** 200 power,
  then its count gone.
- **Given** nothing stockpiled, **when** Spit Up or Swallow, **then** "But
  it failed!".
- **Given** one stockpiled at full HP, **when** Swallow, **then** the HP
  is full, the count kept.

Tests: `tests/battle/stockpile_and_marks_test.gd::test_stockpile_counts_to_three_raising_both_defenses_then_fails`,
`tests/battle/stockpile_and_marks_test.gd::test_spit_up_takes_back_only_the_stages_stockpile_gave`,
`tests/battle/stockpile_and_marks_test.gd::test_spit_up_hits_with_100_power_each_then_uses_them_up`,
`tests/battle/stockpile_and_marks_test.gd::test_spit_up_and_swallow_fail_with_nothing_stockpiled`,
`tests/battle/stockpile_and_marks_test.gd::test_spit_up_uses_them_up_with_no_draw_and_stockpile_keeps_the_move_s_own_tests`,
`tests/battle/stockpile_and_marks_test.gd::test_swallow_gives_back_a_quarter_a_half_or_all_rounded`,
`tests/battle/stockpile_and_marks_test.gd::test_swallow_at_full_hp_says_so_and_keeps_the_stockpile`,
`tests/battle/stockpile_and_marks_test.gd::test_spit_up_s_user_fainting_on_a_rocky_helmet_leaves_nothing_to_use`,
`tests/battle/stockpile_and_marks_test.gd::test_studio_s_stockpile_line_names_its_count`

### MOV-322 Ingrain roots its user: HP back each turn, no way out

As the reference: "{pokemon} planted its roots!"; at each end of turn its
user gets back 1/16 of its max HP (× 1.3 with a Big Root), "{pokemon}
absorbed nutrients with its roots!", nothing at full HP. It can neither
run away nor switch out, "{pokemon} anchored itself with its roots!",
unless a Ghost type; it is on the ground, its Magnet Rise ended. Passed by
Baton Pass. "But it failed!" when rooted already.

- **Given** Ingrain at 1 HP, **when** the turn ends, **then** 1/16 back.
- **Given** a Big Root, **when** the turn ends, **then** 30 % more.
- **Given** roots, **when** it tries to run, **then** it is held.
- **Given** Magnet Rise, **when** Ingrain, **then** the float ends.

Tests: `tests/battle/stockpile_and_marks_test.gd::test_ingrain_roots_its_user_then_gives_back_a_16th_each_end_of_turn`,
`tests/battle/stockpile_and_marks_test.gd::test_ingrain_with_a_big_root_gives_back_30_percent_more_nothing_at_full_hp`,
`tests/battle/stockpile_and_marks_test.gd::test_ingrain_holds_its_user_in_not_a_ghost_and_is_passed_by_baton_pass`,
`tests/battle/stockpile_and_marks_test.gd::test_ingrain_ends_its_user_s_magnet_rise`

### MOV-323 Nightmare hurts a sleeping target a quarter each turn

As the reference: on a target asleep (or Comatose), "{pokemon} began
having a nightmare!"; at each end of turn, "{pokemon} is locked in a
nightmare!", it loses a quarter of its max HP (at least 1). Awake, the
nightmare ends unsaid. Magic Guard spares its holder. "But it failed!" on
a target awake or having one already.

- **Given** a sleeping foe, **when** Nightmare, **then** it loses a
  quarter at the end of the turn.
- **Given** an awake foe, **when** Nightmare, **then** "But it failed!".
- **Given** the foe woken, **when** the turn ends, **then** nothing.

Tests: `tests/battle/stockpile_and_marks_test.gd::test_nightmare_hurts_a_sleeper_a_quarter_at_each_end_of_turn`,
`tests/battle/stockpile_and_marks_test.gd::test_nightmare_fails_on_one_awake_and_reaches_one_comatose`,
`tests/battle/stockpile_and_marks_test.gd::test_nightmare_ends_unsaid_once_awake_and_spares_magic_guard`,
`tests/battle/stockpile_and_marks_test.gd::test_nightmare_takes_at_least_1_hp`

### MOV-324 Telekinesis lifts its target for three turns

As the reference: "{pokemon} was hurled into the air!"; till the end of
the third turn, Ground moves (not a status one) don't affect it, and a
move but a one-hit KO can't miss it; "{pokemon} was freed from the
telekinesis!" as it ends. Gravity and Smack Down end it; Baton Pass
passes it; Mega Gengar loses it after the next action. "But it failed!"
under Gravity or on a target floating so, rooted or smacked down already.
Diglett, Dugtrio, Sandygast, Palossand and Mega Gengar are left out.
Sent back by Magic Coat on its user held down, it does nothing.

Kept as the reference: an Iron Ball doesn't make it fail (Poképédia alone
says so).

- **Given** Telekinesis, **when** three turns end, **then** it is freed.
- **Given** a lifted foe at +6 evasion, **when** a move is used, **then**
  it can't miss; a one-hit KO can.
- **Given** a lifted foe, **when** Smack Down hits, **then** it is freed,
  then falls.

Tests: `tests/battle/stockpile_and_marks_test.gd::test_telekinesis_lifts_its_target_till_the_end_of_the_third_turn`,
`tests/battle/stockpile_and_marks_test.gd::test_telekinesis_s_target_is_always_hit_but_by_a_one_hit_ko`,
`tests/battle/stockpile_and_marks_test.gd::test_telekinesis_fails_under_gravity_or_on_one_held_down`,
`tests/battle/stockpile_and_marks_test.gd::test_telekinesis_leaves_out_the_species_it_never_lifts_and_mega_gengar`,
`tests/battle/stockpile_and_marks_test.gd::test_telekinesis_ends_on_a_mega_gengar_after_an_action`,
`tests/battle/stockpile_and_marks_test.gd::test_smack_down_ends_telekinesis_and_baton_pass_passes_it`,
`tests/battle/stockpile_and_marks_test.gd::test_telekinesis_sent_back_on_a_user_held_down_does_nothing_gravity_ends_it`

### MOV-325 Miracle Eye lets Psychic moves hit a Dark type

As Foresight (the reference's Miracle Eye): "{pokemon} was identified!";
until it leaves, Psychic moves hit its Dark type, and its evasion raised
no longer counts. A Prankster's Miracle Eye reaches a Dark type, as the
reference's.

Why: Better than the reference: the evasion raised no longer counts, as
the main games (Poképédia and the fandom wiki); the reference's Miracle
Eye leaves it.

- **Given** a Dark foe at +3 evasion, **when** Miracle Eye, **then**
  Psychic moves hit it, at full accuracy.

Tests: `tests/battle/stockpile_and_marks_test.gd::test_miracle_eye_lets_psychic_moves_hit_a_dark_type_and_its_evasion_raised_out`,
`tests/battle/stockpile_and_marks_test.gd::test_a_prankster_s_miracle_eye_reaches_a_dark_type_not_its_foresight`

### MOV-326 Electrify turns its target's moves Electric this turn

As the reference: "{pokemon}'s moves have been electrified!"; till the end
of the turn, its target's moves are Electric. "It doesn't affect…" a
target electrified already.

Why: Better than the reference: "But it failed!" on a target that has
moved this turn, as the main games (Poképédia and the fandom wiki); the
reference electrifies it for nothing.

Why: Better than the reference: its mark has its own name; the
reference's shares Soak's, so a soaked target couldn't be electrified.

- **Given** a slower foe, **when** Electrify then its Tackle on a Ground
  type, **then** it doesn't affect it.
- **Given** a faster foe, **when** Electrify, **then** "But it failed!".

Tests: `tests/battle/stockpile_and_marks_test.gd::test_electrify_turns_its_target_s_moves_electric_this_turn`,
`tests/battle/stockpile_and_marks_test.gd::test_electrify_fails_on_a_target_that_has_moved_and_leaves_one_electrified`,
`tests/battle/stockpile_and_marks_test.gd::test_a_target_moved_is_one_whose_order_came_before`

### MOV-327 Powder makes its target's Fire move explode

As the reference: "{pokemon} is covered in powder!"; this turn, a Fire
move of its target doesn't go: its use said, "When the flame touched the
powder on the Pokémon, it exploded!", and it loses a quarter of its max
HP (at least 1). "But it failed!" on a target that has moved this turn or
is covered already; "It doesn't affect…" a Grass type.

Kept as the reference, the wikis silent: heavy rain and Magic Guard don't
spare the user.

- **Given** a slower foe, **when** Powder then its Ember, **then** it
  explodes, the foe losing a quarter.
- **Given** a covered foe, **when** its Tackle, **then** it goes.

Tests: `tests/battle/stockpile_and_marks_test.gd::test_powder_makes_its_target_s_fire_move_explode_a_quarter_of_its_hp`,
`tests/battle/stockpile_and_marks_test.gd::test_powder_leaves_other_moves_and_takes_at_least_1_hp`,
`tests/battle/stockpile_and_marks_test.gd::test_powder_fails_on_a_target_that_has_moved_or_is_covered`,
`tests/battle/stockpile_and_marks_test.gd::test_powder_doesn_t_affect_a_grass_type`

### MOV-328 Pain Split shares its user's and its target's HP

As the reference: "The battlers shared their pain!", then each has the
HP they share on average, rounded down: one above loses the rest,
unsaid; one below gets it back, "{pokemon}'s HP was restored." (Heal
Block's words under it). A target behind a doll counts its doll's HP,
and its doll is set to that (at most a quarter of its max HP).

Why: Better than the reference: its user's own doll is left out, as a
move never meets its user's doll; the reference counts it too.

- **Given** a user at 50 HP and a foe at 175, **when** Pain Split,
  **then** both at 112.
- **Given** a foe behind a doll of 43, **when** Pain Split from 10 HP,
  **then** the user and the doll at 26, the foe untouched.

Tests: `tests/battle/shared_and_staged_test.gd::test_pain_split_shares_the_hp_on_average_rounded_down`,
`tests/battle/shared_and_staged_test.gd::test_pain_split_counts_a_target_s_doll_and_sets_it_not_its_user_s`,
`tests/battle/shared_and_staged_test.gd::test_pain_split_under_heal_block_says_so`

### MOV-329 Psycho Shift moves its user's status to its target

As the reference: the target gets its user's status, its words said,
then its user is cured, said too. "But it failed!" when its user has no
status or each target is behind a doll; "It doesn't affect…" a target
that can't have it (one with a status already, of a type it never
reaches) or Comatose. Kept off (Safeguard), its user keeps its status.

- **Given** a burned user, **when** Psycho Shift, **then** the foe is
  burned, the user cured.
- **Given** a healthy user, **when** Psycho Shift, **then** "But it
  failed!".

Tests: `tests/battle/shared_and_staged_test.gd::test_psycho_shift_moves_its_user_s_status_to_its_target`,
`tests/battle/shared_and_staged_test.gd::test_psycho_shift_fails_with_no_status_or_on_a_doll`,
`tests/battle/shared_and_staged_test.gd::test_psycho_shift_doesn_t_affect_one_that_can_t_have_the_status`,
`tests/battle/shared_and_staged_test.gd::test_psycho_shift_kept_off_leaves_its_user_s_status`

### MOV-330 Memento lowers its target, then its user faints

As the reference: its stages (Attack and Special Attack down two), then
its user faints; missed or kept off, its user stays.

- **Given** Memento, **when** it reaches its foe, **then** the foe at -2
  and -2, the user fainted.

Tests: `tests/battle/shared_and_staged_test.gd::test_memento_lowers_its_target_then_its_user_faints`,
`tests/battle/shared_and_staged_test.gd::test_memento_out_of_reach_leaves_its_user_standing`

### MOV-331 Strength Sap lowers its target's Attack, then drains it

As the reference: its stage (Attack down one), then its user gets back
its target's Attack as it is then (× 1.3 with a Big Root),
"{pokemon}'s HP was restored."; at full HP, "{pokemon}'s HP is full!". A
target's Liquid Ooze hurts it instead. "But it failed!" when each
target's Attack can't fall: at -6, or at +6 with Contrary.

Kept as the reference: the Attack after the drop (Poképédia alone says
before).

Why: Better than the reference: a target's Contrary is its ability; the
reference looks for it among its effects, where it never is.

- **Given** a foe of 120 Attack, **when** Strength Sap at 1 HP, **then**
  its Attack at -1, 80 HP back.
- **Given** a foe at -6, **when** Strength Sap, **then** "But it
  failed!"; with Contrary, it works.

Tests: `tests/battle/shared_and_staged_test.gd::test_strength_sap_lowers_its_target_s_attack_then_drains_it_as_it_is`,
`tests/battle/shared_and_staged_test.gd::test_strength_sap_with_a_big_root_drains_30_percent_more`,
`tests/battle/shared_and_staged_test.gd::test_strength_sap_on_liquid_ooze_hurts_its_user`,
`tests/battle/shared_and_staged_test.gd::test_strength_sap_fails_on_an_attack_that_can_t_fall`

### MOV-332 Venom Drench lowers each poisoned target's three stats

As the reference: each poisoned target (or badly) has its Attack,
Special Attack and Speed lowered a stage; "But it failed!" when none is.

- **Given** a badly poisoned foe, **when** Venom Drench, **then** -1 on
  the three; a healthy one, "But it failed!".

Tests: `tests/battle/shared_and_staged_test.gd::test_venom_drench_lowers_a_poisoned_target_s_three_stats`

### MOV-333 Gear Up and Magnetic Flux raise those with Plus or Minus

As the reference: each of its user's side with Plus or Minus has its
Attack and Special Attack (Gear Up), or Defense and Special Defense
(Magnetic Flux), raised a stage; with none, nothing, unsaid (the wikis
silent).

- **Given** a user with Plus, **when** Gear Up, **then** +1 Attack and
  Special Attack; with no such ability, nothing.

Tests: `tests/battle/shared_and_staged_test.gd::test_gear_up_and_magnetic_flux_raise_those_with_plus_or_minus`

### MOV-334 Flower Shield and Rototiller raise the Grass types

As the reference: Flower Shield raises the Defense of each Grass type it
reaches, not out of reach, a stage. Rototiller gives its stages (Attack
and Special Attack, STU-190) to each Grass type on the ground, and fails,
"But it failed!", with no Grass type on the field.

Why: Better than the reference: Flower Shield fails, "But it failed!",
with no Grass type to reach, as Rototiller; the reference's test, under
a name never called, never fails it.

- **Given** a Grass user and a Normal foe, **when** Flower Shield,
  **then** the user at +1 Defense, the foe not.
- **Given** a Grass foe flying, **when** Rototiller, **then** it is not
  raised; with no Grass type, "But it failed!".

Tests: `tests/battle/shared_and_staged_test.gd::test_flower_shield_raises_the_defense_of_the_grass_types_it_reaches`,
`tests/battle/shared_and_staged_test.gd::test_flower_shield_fails_with_no_grass_type`,
`tests/battle/shared_and_staged_test.gd::test_rototiller_raises_the_grass_types_on_the_ground`

### MOV-335 Teleport flees a wild battle, switches its user in a trainer's

As the reference, at the priority Studio gives it (0): in a wild battle
its user flees, either side's, "{pokemon} fled from battle!", the battle
over (`fled`, `foe_fled`), whatever the number of wild Pokémon. In a
trainer's, its user leaves as U-turn's: the player chooses who comes, a
trainer's draws one; with no one to come, it stays. Nothing happens,
unsaid, when a wild battle can't be fled (`WgBattleSetup.can_flee`; a
trainer's, never fled, all the same) or its user is held (Wrap, Mean
Look; a Ghost never, a Shed Shell frees a switch: `held()`); its own
roots (Ingrain) don't hold it, and a Smoke Ball lets it go all the same.

Kept as the reference: priority 0 (the main games: -6 since Gen 8);
nothing said when it can't go.

- **Given** a wild battle, **when** Teleport, **then** "{pokemon} fled
  from battle!", the battle over; the wild one's, `foe_fled`.
- **Given** a user held by Mean Look, **then** nothing; with a Smoke Ball,
  as a Ghost or rooted, it flees.
- **Given** a trainer's battle, never fled, **when** Teleport, **then**
  the player chooses who comes; a trainer's draws; with no one to come or held, it
  stays; held with a Shed Shell, it leaves.

Tests: `tests/battle/leaving_and_beating_test.gd::test_the_batch_s_procedures_are_given_to_the_service`,
`tests/battle/leaving_and_beating_test.gd::test_teleport_flees_a_wild_battle_either_side_s`,
`tests/battle/leaving_and_beating_test.gd::test_teleport_held_or_the_battle_not_fled_does_nothing_unsaid`,
`tests/battle/leaving_and_beating_test.gd::test_teleport_leaves_held_with_a_smoke_ball_as_a_ghost_or_rooted`,
`tests/battle/leaving_and_beating_test.gd::test_teleport_in_a_trainer_s_battle_switches_its_user`,
`tests/battle/leaving_and_beating_test.gd::test_teleport_with_no_one_to_come_or_held_stays_a_shed_shell_frees_it`

### MOV-336 Beat Up strikes once for each standing one of its user's side

A blow from each Pokémon of its user's side standing, its status or not,
an egg never, in the side's order, on each target still standing; the
blows stop once none stands. Each blow's power is the striker's species'
base Attack in its form (Schooling's, not the one it transformed into)
/ 10 + 5; each draws its own critical hit and random factor, and goes on
past a doll. The effectiveness is said at the last blow, or the one that
knocks its target out; then "Hit {count} time(s)!". The AI weighs all
the blows together.

Kept as the reference: a Pokémon with a status strikes (the main games:
not); the whole side strikes, an ally trainer's Pokémon too.

Why: Better than the reference: each blow's power comes from its
striker's species' base Attack, as the main games (Poképédia, the fandom
wiki); the reference's uses the striker's Attack in battle.

Why: Better than the reference: the effectiveness is said once, at the
last blow, as the other multi-hit moves, and the AI weighs the blows of
those who strike; the reference's says it at each blow, and its AI
counts the fainted too.

- **Given** five of the player's, one fainted, one poisoned, one an egg,
  **when** Beat Up, **then** three blows, "Hit 3 times!".
- **Given** a striker of base Attack 100, another of 50, **then** blows of
  15 and 10, 40 for the AI with the user; Schooling's form, 25.
- **Given** a target at 1 HP, **then** one blow, "Hit 1 time!".

Tests: `tests/battle/leaving_and_beating_test.gd::test_beat_up_strikes_once_for_each_standing_one_of_its_side_status_or_not`,
`tests/battle/leaving_and_beating_test.gd::test_beat_up_s_blow_is_the_striker_s_base_attack_over_ten_plus_five`,
`tests/battle/leaving_and_beating_test.gd::test_beat_up_s_blows_hurt_by_each_striker_s_power`,
`tests/battle/leaving_and_beating_test.gd::test_beat_up_stops_once_its_target_faints_its_effectiveness_said`,
`tests/battle/leaving_and_beating_test.gd::test_beat_up_on_several_targets_strikes_those_standing_till_none_does`,
`tests/battle/leaving_and_beating_test.gd::test_beat_up_s_effectiveness_is_said_at_its_last_blow_only`,
`tests/battle/leaving_and_beating_test.gd::test_beat_up_goes_on_past_a_doll_that_fades`

### MOV-337 Parting Shot lowers, then its user leaves if a drop could land

As the reference: its stages (Attack and Special Attack down one), then
its user leaves as U-turn's (the player chooses who comes, a trainer's
draws one; with no one to come, it stays), but only if one of its drops
could land on a target as the stages came: one not at its bound (not at
its top with Contrary), not kept off (Clear Body, Mist, unless the mold
breaks). Held (Wrap, Mean Look; a Ghost never: `held()`), its user stays.
Sent back (Magic Bounce, Magic Coat), its drops fall on its user, who
still leaves on the same terms.

Kept as the reference: its user stays when held (the main games: as
U-turn); sent back, its user leaves (the wikis silent).

Unverified: who leaves when it is sent back, Bulbapedia being
unreachable; to look at again.

Why: Better than the reference: its user stays only when none of its
drops can land, whatever keeps them off (Clear Body, Mist, Flower Veil),
and leaves when the mold breaks through Clear Body; the reference's
names Clear Body and Mist alone, each tested across all its targets.

- **Given** a foe, **when** Parting Shot, **then** -1 Attack and Special
  Attack, the player chooses who comes; a trainer's draws.
- **Given** a foe at -6 on both, with Contrary at +6, with Clear Body or
  under Mist, **then** its user stays; at -6 on one only, or Contrary at
  -6, or the mold broken, it leaves.
- **Given** a user held by Mean Look, **then** it stays; a Ghost leaves.
- **Given** a foe with Magic Bounce, **then** the user at -1, and it
  leaves.

Tests: `tests/battle/leaving_and_beating_test.gd::test_parting_shot_lowers_then_its_user_leaves`,
`tests/battle/leaving_and_beating_test.gd::test_parting_shot_s_user_stays_when_no_drop_can_land`,
`tests/battle/leaving_and_beating_test.gd::test_parting_shot_reads_contrary_at_its_top_or_rising`,
`tests/battle/leaving_and_beating_test.gd::test_parting_shot_s_user_stays_when_clear_body_or_mist_keeps_its_drops_off`,
`tests/battle/leaving_and_beating_test.gd::test_parting_shot_s_user_held_stays_a_ghost_leaves`,
`tests/battle/leaving_and_beating_test.gd::test_parting_shot_sent_back_lowers_its_user_who_still_leaves`

### MOV-011 Explosion's user faints after its blow, and when it misses or cannot touch

Not when no target is left, nor when it was kept from moving.

- **Given** Explosion on a Ghost, **when** it is used, **then** its user
  faints.
- **Given** a fully paralysed user, **when** it would use Explosion,
  **then** it lives.

Tests: `tests/battle/procedure_damage_test.gd::test_explosion_faints_its_user_after_its_blow`,
`tests/battle/procedure_damage_test.gd::test_explosion_faints_its_user_even_when_it_misses_or_cannot_touch`,
`tests/battle/procedure_damage_test.gd::test_explosion_with_no_target_left_spares_its_user`,
`tests/battle/procedure_turns_test.gd::test_explosion_kept_from_its_user_spares_it`

Why: the reference's user survives a miss, and any failure but immunity.

### MOV-012 A Jump Kick that reaches nothing crashes its user for half its max HP

Missed, against an immune target or one kept off; not when its user was
kept from moving.

- **Given** Jump Kick on a Ghost, **when** it is used, **then** "It
  doesn't affect…", then "kept going and crashed!", and half the user's
  max HP lost.

Tests: `tests/battle/procedure_damage_test.gd::test_a_jump_kick_that_reaches_nothing_crashes_its_user`,
`tests/battle/procedure_damage_test.gd::test_a_jump_kick_that_misses_crashes_its_user_before_it_faints`,
`tests/battle/procedure_damage_test.gd::test_a_move_kept_off_its_target_does_nothing_and_a_jump_kick_crashes`,
`tests/battle/procedure_damage_test.gd::test_a_jump_kick_kept_from_its_user_does_not_crash`

### MOV-013 Stomp and Heavy Slam hit a minimized target twice as hard, and never miss it

- **Given** a target that used Minimize, **when** Stomp is used, **then**
  power 130, and it hits even at evasion +6.

Tests: `tests/battle/procedure_damage_test.gd::test_stomp_hits_a_minimized_target_twice_as_hard_and_surely`,
`tests/battle/procedure_damage_test.gd::test_heavy_slam_s_power_grows_as_its_target_is_lighter`

### MOV-014 A fang's burn and flinch are drawn apart, both may come; drawn once, never both

The `battle` config's `fang_apart`, on by default, draws each on its own
chance (the main games'); off, one draw, then even odds (the
reference's).

- **Given** Fire Fang drawn apart, **when** used, **then** a burn and a
  flinch may both come; drawn once, a burn or a flinch, never both.

Tests: `tests/battle/procedure_damage_test.gd::test_a_fang_burns_or_makes_flinch_never_both`,
`tests/battle/procedure_damage_test.gd::test_a_fang_drawn_apart_may_do_both`,
`tests/battle/procedure_damage_test.gd::test_a_fang_drawn_apart_draws_each_on_its_own_chance_only`

### MOV-015 A move that always lands a critical hit does

- **Given** a `full_crit` move, **when** it hits, **then** "A critical
  hit!".

Tests: `tests/battle/procedure_damage_test.gd::test_a_full_crit_move_always_lands_a_critical_hit`


### MOV-341 A critical hit on several names its target

As the reference: a critical hit of a move striking more than one target
it reached says "A critical hit on {pokemon}!" (19:384, on the wild:
385, on the opposing: 386) for each; striking one (one aimed, or the
others missed or immune), "A critical hit!" (18:84).

- **Given** Rock Slide on two foes, **when** both blows are critical,
  **then** "A critical hit on the wild …!" for each.
- **Given** Earthquake on two foes, one a Flying type, **when** its blow
  is critical, **then** "A critical hit!".

Tests: `tests/battle/move_mechanics_test.gd::test_a_critical_hit_on_several_names_each_target`,
`tests/battle/move_mechanics_test.gd::test_a_critical_hit_on_one_reached_says_it_alone`

### MOV-342 A move on every ally but its user reaches its partners only

The `all_ally_but_user` kind, as the reference's: each ally on the field,
never its user, none asked; alone, none (Coaching).

- **Given** a move raising the Attack of every ally but its user, in a
  double, **when** it is used, **then** its partner's Attack rises, its
  user's not.

Tests: `tests/battle/move_mechanics_test.gd::test_a_move_on_every_ally_but_its_user_reaches_its_partners_only`

### MOV-016 Sacred Sword leaves out the target's raised defense and evasion

Its user's accuracy still counts.

- **Given** a target at defense and evasion +6, **when** Sacred Sword
  hits, **then** the damage on a target with no stages.

Tests: `tests/battle/procedure_damage_test.gd::test_sacred_sword_ignores_the_target_s_defense_and_evasion_stages`,
`tests/battle/procedure_damage_test.gd::test_psyshock_and_sacred_sword_count_the_target_s_types_as_its_effects_say`

### MOV-017 Psyshock is a special move that hits the Defense

- **Given** a target at special defense +6, **when** Psyshock hits,
  **then** the same damage; its Defense raised, less.

Tests: `tests/battle/procedure_damage_test.gd::test_psyshock_hits_the_defense_with_the_special_attack`,
`tests/battle/procedure_damage_test.gd::test_psyshock_and_sacred_sword_count_the_target_s_types_as_its_effects_say`

Why: the reference makes Psyshock physical for the whole engine: a burn
halves it, Reflect reduces it.

### MOV-018 A fixed damage, a level's or half the HP: no critical hit, no effectiveness, and nothing where its type does nothing

Sonic Boom 20, Dragon Rage 40, a move not in the `battle` config's `fixed_damages` 1; Seismic Toss its user's level; Super Fang half the
target's HP, at least 1.

- **Given** Sonic Boom, **when** it hits, **then** 20, never critical;
  the config's defaults, Sonic Boom 20 and Dragon Rage 40.
- **Given** Sonic Boom on a Ghost, **when** it is used, **then** "It
  doesn't affect…".

Tests: `tests/battle/procedure_damage_test.gd::test_a_fixed_damage_is_its_own_with_no_critical_hit`,
`tests/battle/procedure_damage_test.gd::test_a_fixed_damage_does_nothing_where_its_type_does_nothing`,
`tests/battle/procedure_damage_test.gd::test_a_level_damage_is_its_user_s_level`,
`tests/battle/procedure_damage_test.gd::test_super_fang_takes_half_the_hp_at_least_1`

### MOV-019 A one-hit KO cannot touch a higher level, and its chance grows with the level gap

30 % at the same level, one more by level above (the `battle` config's
`ohko_chance`). Against a higher level: "But it failed to affect…", not
"avoided".

- **Given** Guillotine from level 60 on level 50, **when** its chance is
  counted, **then** 40 %.

Tests: `tests/battle/procedure_damage_test.gd::test_a_one_hit_ko_move_cannot_touch_a_higher_level`,
`tests/battle/procedure_damage_test.gd::test_a_one_hit_ko_move_s_chance_grows_with_the_level_gap`

### MOV-020 A one-hit KO takes all the HP and says so before the faint; Sheer Cold does nothing to an Ice type

- **Given** Guillotine landing, **when** it hits, **then** all the
  target's HP, "It's a one-hit KO!", then the faint.

Tests: `tests/battle/procedure_damage_test.gd::test_a_one_hit_ko_takes_all_the_hp_and_says_so_before_the_faint`,
`tests/battle/procedure_damage_test.gd::test_sheer_cold_does_nothing_to_an_ice_type_only`

Why: the reference says "It's a one-hit KO!" after the faint.

### MOV-021 False Swipe leaves its target 1 HP, even at 1

- **Given** a target at 2 HP, **when** False Swipe hits twice, **then** 1
  HP lost, then none.

Tests: `tests/battle/procedure_damage_test.gd::test_false_swipe_leaves_1_hp_even_at_1`

### MOV-022 Some moves' power follows the HP: Flail grows as its user's falls, Eruption and Wring Out follow theirs

At least 1. Flail and Reversal count their user's HP in 48ths of its max
HP, rounded down: 33 and more 20, 17 40, 10 80, 5 100, 2 150, else 200.

- **Given** Flail's user at 4 % of its HP, **when** its power is counted,
  **then** 200; at 69 %, 20; at 68 %, 40; Eruption at 1 HP, 1.

Tests: `tests/battle/procedure_damage_test.gd::test_flail_s_power_grows_as_its_user_s_hp_falls`,
`tests/battle/procedure_damage_test.gd::test_eruption_s_power_follows_its_user_s_hp_at_least_1`,
`tests/battle/procedure_damage_test.gd::test_wring_out_s_power_follows_its_target_s_hp_at_least_1`

Why: Better than the reference: its Flail and Reversal step at 70 %, 35 %,
20 %, 10 % and 4 %; the main games count 48ths (Bulbapedia and Poképédia
for Flail; for Reversal, which shares its formula, Bulbapedia, Poképédia
rounding it to whole percents).

### MOV-023 Low Kick's power grows with its target's weight; Heavy Slam's as its target is lighter than its user

- **Given** a target of 200 kg, **when** Low Kick is used, **then** power
  120; Heavy Slam on a target a fifth of its user's weight, 120.

Tests: `tests/battle/procedure_damage_test.gd::test_low_kick_s_power_grows_with_its_target_s_weight`,
`tests/battle/procedure_damage_test.gd::test_heavy_slam_s_power_grows_as_its_target_is_lighter`

### MOV-024 Stored Power counts its user's raised stages; Punishment its target's, up to 7

- **Given** a user at attack +2 and speed +1, **when** Stored Power is
  used, **then** power 80.

Tests: `tests/battle/procedure_damage_test.gd::test_stored_power_counts_its_user_s_raised_stages`,
`tests/battle/procedure_damage_test.gd::test_punishment_counts_its_target_s_raised_stages_up_to_7`

### MOV-082 Hidden Power takes the type its user's IVs make, its power its own

As the reference's: the lowest bit of each IV, HP, Attack, Defense, Speed,
Special Attack, Special Defense, makes a number from 0 to 63, which picks
one of 16 types from Fighting to Dark. The game's move stays as it is.

- **Given** IVs all even, **when** Hidden Power is played, **then**
  Fighting; Speed's alone odd, Flying; Special Attack's alone, Ground;
  all odd, Dark; power 60 each time.

Tests: `tests/battle/procedure_damage_test.gd::test_hidden_power_takes_the_type_its_user_s_ivs_make_its_power_its_own`

### MOV-083 No effect changes Hidden Power's type

The reference gives it the IVs' type alone, where its effects change
other moves' (ABL-053).

- **Given** a Fighting Hidden Power from a user whose effect turns its
  moves to Fire, **when** it is used on a Ghost, **then** nothing; a Dark
  one hits the Ghost.

Tests: `tests/battle/procedure_damage_test.gd::test_hidden_power_s_type_is_one_no_effect_changes`

### MOV-110 Freeze-Dry is super effective on Water whatever its own type

`WgMoveProcedure.SUPER_EFFECTIVE_ON` gives a move twice the damage on a
type, in place of its own type's factor on it: Freeze-Dry on Water.

- **Given** Freeze-Dry, **when** it hits a Water Pokémon, **then** twice
  the damage; a Water and Grass one, four times; a Normal one, once. Ice
  Beam on the same Pokémon keeps the type chart's.

Tests: `tests/battle/procedure_damage_test.gd::test_freeze_dry_is_super_effective_on_water_whatever_its_type`

Why: Better than the reference: it gives Freeze-Dry an Ice move's
factor on Water; the main games make it super effective (at least two of
Bulbapedia, Poképédia and the Pokémon fandom wiki saying so, none saying
otherwise).

## Over several turns

### MOV-025 A two-turn move charges with its words, then hits the next turn, chosen by no one

One PP for both turns; a wild Pokémon's too. Nothing is forced before
the battle starts.

- **Given** Fly, **when** it is used, **then** "flew up high!" and no
  damage; the next turn it hits with no choice asked.

Tests: `tests/battle/procedure_turns_test.gd::test_a_two_turn_move_charges_then_hits_chosen_by_no_one`,
`tests/battle/procedure_turns_test.gd::test_a_wild_pokemon_s_two_turn_move_is_forced_too`,
`tests/battle/procedure_turns_test.gd::test_nothing_is_forced_before_the_battle_starts`

### MOV-026 A Pokémon flying or underground is out of reach of most moves aimed at it

Earthquake reaches one underground; a weather move is never kept off.
Skull Bash charges in sight, its Defense raised.

- **Given** a Pokémon that used Fly, **when** Tackle is aimed at it,
  **then** it avoids it.
- **Given** one that used Dig, **when** Earthquake is used, **then** it is
  hit, twice as hard as in sight; so are one in the air by Gust or Twister,
  one underwater by Surf or Whirlpool (the `battle` config's
  `out_of_reach_doubled`).

Tests: `tests/battle/procedure_turns_test.gd::test_some_moves_deal_twice_their_damage_to_a_pokemon_out_of_reach`,
`tests/battle/procedure_turns_test.gd::test_a_two_turn_move_s_user_is_out_of_reach_of_most_moves`,
`tests/battle/procedure_turns_test.gd::test_some_moves_reach_a_pokemon_out_of_reach`,
`tests/battle/procedure_turns_test.gd::test_a_pokemon_out_of_reach_keeps_off_only_what_aims_at_it`,
`tests/battle/procedure_weather_test.gd::test_a_weather_move_is_not_kept_off_by_a_foe_out_of_reach`

Why: Better than the reference: it only lets these moves reach, with
their plain damage; the main games double it (at least two of Bulbapedia,
Poképédia and the Pokémon fandom wiki saying so, none saying otherwise).

### MOV-027 A ball cannot be thrown at a Pokémon out of reach

See CAT-025.

### MOV-028 A charge kept from its blow is lost

- **Given** Fly charged, **when** its user falls asleep before its blow,
  **then** no blow, and the next turn asks a choice again.

Tests: `tests/battle/procedure_turns_test.gd::test_a_charge_kept_from_its_blow_is_lost`

Why: the reference counts a charge, a recharge or a rampage on through
sleep and flinching, by a rule that does the opposite of its name: Hyper
Beam can recharge for several turns.

### MOV-029 A recharging move that hit costs the next turn; one that missed, none

- **Given** Hyper Beam that hit, **when** the next turn is played,
  **then** "must recharge!", no "used", no PP spent.

Tests: `tests/battle/procedure_turns_test.gd::test_a_recharging_move_costs_the_next_turn`,
`tests/battle/procedure_turns_test.gd::test_a_recharging_move_that_missed_needs_no_recharge`

### MOV-030 A rampage lasts 2 or 3 turns drawn, then confuses its user

Stopped before its last turn, no confusion; at its last, confused; one
already confused is left as it is. Thrash and Petal Dance are Outrage,
as the reference's: one procedure for the three.

- **Given** Outrage for three turns, **when** they are played, **then**
  three blows, one PP, then its user is confused.
- **Given** Thrash for two turns, **when** they are played, **then** two
  blows, one PP, then its user is confused.

Tests: `tests/battle/procedure_turns_test.gd::test_a_rampage_lasts_its_turns_then_confuses`,
`tests/battle/procedure_turns_test.gd::test_thrash_rampages_as_outrage`,
`tests/battle/procedure_turns_test.gd::test_a_rampage_drawn_short_confuses_at_once`,
`tests/battle/procedure_turns_test.gd::test_a_rampage_s_turns_are_drawn`,
`tests/battle/procedure_turns_test.gd::test_a_rampage_leaves_one_already_confused_as_it_is`,
`tests/battle/procedure_turns_test.gd::test_a_rampage_stopped_before_its_last_turn_does_not_confuse`,
`tests/battle/procedure_turns_test.gd::test_a_rampage_stopped_at_its_last_turn_confuses`

### MOV-031 A foreseen attack falls two turns later, its accuracy counted then

An effect of the target's place (BTL-123): whoever stands there when it
falls takes it. Used again on a position already foreseen, it fails.

- **Given** Future Sight, **when** it is used, **then** "foresaw an
  attack!" and no damage; two turns later, "took the Future Sight
  attack!" and the blow.

Tests: `tests/battle/procedure_turns_test.gd::test_a_foreseen_attack_falls_two_turns_later`,
`tests/battle/procedure_turns_test.gd::test_a_foreseen_attack_counts_its_accuracy_when_it_falls`

## Hindrances

### MOV-032 Protect keeps off a protectable move aimed at its user, and says so

A move not protectable goes through.

- **Given** Protect, **when** the foe's Jab follows, **then** "protected
  itself!" twice, and no damage.

Tests: `tests/battle/procedure_hindrances_test.gd::test_protect_keeps_off_a_protectable_move_and_says_so`,
`tests/battle/procedure_hindrances_test.gd::test_protect_lets_through_a_move_not_protectable`,
`tests/battle/procedure_hindrances_test.gd::test_a_protection_and_endure_care_for_their_holder_only`

### MOV-033 Protect fails when no one acts after its user

- **Given** the slower Pokémon using Protect, **when** the turn is played,
  **then** "But it failed!".

Tests: `tests/battle/procedure_hindrances_test.gd::test_protect_fails_when_no_one_acts_after_its_user`

### MOV-034 Protecting again in a row may fail, a third of the chance each time

Up to the `battle` config's most; Endure counts in the row, no other
move; only the row since its user came out. Quick Guard and Wide Guard
are never drawn.

- **Given** Protect twice in a row, **when** the second is drawn to fail,
  **then** "But it failed!", and the third works again.

Tests: `tests/battle/procedure_hindrances_test.gd::test_a_row_of_protects_is_drawn_against_a_failure_ending_the_row`,
`tests/battle/procedure_hindrances_test.gd::test_a_row_of_protects_drawn_counts_up_to_its_most`,
`tests/battle/procedure_hindrances_test.gd::test_a_row_of_protects_counts_endure_and_no_other_move`,
`tests/battle/procedure_hindrances_test.gd::test_a_row_of_protects_counts_only_since_its_user_came_out`,
`tests/battle/procedure_hindrances_test.gd::test_quick_guard_and_wide_guard_are_never_drawn`

### MOV-035 Mat Block works only on its user's first turn out; it and King's Shield let status moves through

- **Given** Mat Block on its user's second turn, **when** it is used,
  **then** "But it failed!".

Tests: `tests/battle/procedure_hindrances_test.gd::test_mat_block_works_on_its_user_s_first_turn_only_and_lets_status_moves_through`,
`tests/battle/procedure_hindrances_test.gd::test_king_s_shield_lowers_the_attack_of_a_user_with_contact_and_lets_status_through`

### MOV-036 A protection hits back a move with contact: King's Shield lowers the Attack, Spiky Shield costs an eighth of the max HP, Baneful Bunker poisons

- **Given** Spiky Shield, **when** the foe's Jab is kept off, **then** the
  foe loses an eighth of its max HP, at least 1.

Tests: `tests/battle/procedure_hindrances_test.gd::test_king_s_shield_lowers_the_attack_of_a_user_with_contact_and_lets_status_through`,
`tests/battle/procedure_hindrances_test.gd::test_spiky_shield_costs_a_user_with_contact_an_eighth_of_its_max_hp`,
`tests/battle/procedure_hindrances_test.gd::test_baneful_bunker_poisons_a_user_with_contact`

Why: the reference's Spiky Shield takes an eighth of the attacker's HP
left; the engine its max HP, as the main games.

### MOV-037 Quick Guard keeps off a move of raised priority; Wide Guard one aimed at more than one Pokémon

- **Given** Quick Guard, **when** a raised-priority move follows, **then**
  it is kept off; a plain Jab hits.

Tests: `tests/battle/procedure_hindrances_test.gd::test_quick_guard_keeps_off_a_raised_priority_only`,
`tests/battle/procedure_hindrances_test.gd::test_wide_guard_keeps_off_a_move_aimed_at_more_than_one_pokemon_only`

### MOV-038 Endure leaves 1 HP against a move, not against the end of the turn

Against a one-hit KO too, which then says nothing of it.

- **Given** Endure at 5 HP, **when** a strong Jab hits, **then** "braced
  itself!", "endured the hit!", 1 HP; poisoned, it faints at the end of
  the turn.

Tests: `tests/battle/procedure_hindrances_test.gd::test_endure_leaves_1_hp_against_a_move_but_not_the_end_of_turn`,
`tests/battle/procedure_hindrances_test.gd::test_endure_holds_against_a_one_hit_ko_which_then_says_nothing_of_it`,
`tests/battle/procedure_hindrances_test.gd::test_a_protection_and_endure_care_for_their_holder_only`

### MOV-039 Wrap binds for 4 or 5 turns: hurt an eighth each end of turn, then freed

Its binding words once; "is hurt by Wrap!" each turn; "was freed from
Wrap!" at the end; at least 1 HP. A Binding Band or a Grip Claw held by
its user changes both (MOV-134).

- **Given** Wrap for two turns, **when** they are played, **then** bound,
  hurt, hurt, then freed.

Tests: `tests/battle/procedure_hindrances_test.gd::test_wrap_binds_hurts_each_end_of_turn_then_frees`,
`tests/battle/procedure_hindrances_test.gd::test_a_binding_s_turns_are_drawn_and_its_damage_is_at_least_1`

Why: the reference says the binding words again each turn, and never its
"is hurt by" line.

### MOV-040 Wrap's words name the bound Pokémon's side and its binder's

The player's Pokémon bound by a trainer's has its own line.

- **Given** a trainer's Pokémon binding the player's, **when** it binds,
  **then** the `by_foe` line.

Tests: `tests/battle/procedure_hindrances_test.gd::test_wrap_s_words_name_the_bound_pokemon_s_side_and_its_binder_s`

### MOV-041 A Pokémon bound or held can neither run away nor switch out, and the player chooses again

One holding a Shed Shell may switch out (MOV-135).

- **Given** the player's Pokémon bound, **when** the player chooses Run or
  a switch, **then** "can't escape!" and nothing is played.

Tests: `tests/battle/procedure_hindrances_test.gd::test_a_pokemon_bound_can_neither_run_away_nor_switch_the_player_choosing_again`,
`tests/battle/procedure_hindrances_test.gd::test_a_held_pokemon_can_t_run_away`

Why: the reference loses the turn, with no word that it failed.

### MOV-042 A Ghost is never held

Mean Look does nothing to it.

- **Given** a Ghost held, **when** the player switches it, **then** the
  switch is chosen.

Tests: `tests/battle/procedure_hindrances_test.gd::test_a_ghost_is_never_held`,
`tests/battle/procedure_hindrances_test.gd::test_mean_look_does_nothing_to_a_ghost_but_anchor_shot_holds_a_foe`

Why: the reference lets a Ghost held by Mean Look run away, but not
switch out; the engine never holds one, as the main games.

### MOV-043 A hold lasts while its user stays out; a binding then ends silently

Mean Look again on a held target fails; Anchor Shot holds and hits.

- **Given** Mean Look on a foe, **when** its user leaves the field,
  **then** the foe is free.

Tests: `tests/battle/procedure_hindrances_test.gd::test_mean_look_holds_its_target_while_its_user_stays_out`,
`tests/battle/procedure_hindrances_test.gd::test_a_binding_ends_silently_once_its_user_leaves_the_field`,
`tests/battle/procedure_hindrances_test.gd::test_mean_look_does_nothing_to_a_ghost_but_anchor_shot_holds_a_foe`

### MOV-044 Smack Down grounds a Flying type for Ground moves, and brings a flying one down

Its charge lost; nothing said on a Pokémon on the ground. Grounded, it is
hit as WTR-035 says. Thousand Arrows hits a Flying type.

- **Given** a Flying foe hit by Smack Down, **when** Earthquake is used,
  **then** it is hit.

Tests: `tests/battle/procedure_hindrances_test.gd::test_smack_down_grounds_a_flying_type_for_ground_moves`,
`tests/battle/procedure_hindrances_test.gd::test_smack_down_says_nothing_on_a_pokemon_on_the_ground`,
`tests/battle/procedure_hindrances_test.gd::test_smack_down_brings_down_a_pokemon_flying_its_charge_lost`,
`tests/battle/procedure_hindrances_test.gd::test_thousand_arrows_hits_a_flying_type_not_grounded`

### MOV-045 Foresight lets Normal and Fighting moves hit a Ghost, and leaves its raised evasion out

Said again on a target already identified.

- **Given** a Ghost at evasion +3 identified, **when** Jab is aimed at it,
  **then** it hits, its chance 100 %.

Tests: `tests/battle/procedure_hindrances_test.gd::test_foresight_lets_normal_moves_hit_a_ghost_and_leaves_its_evasion_raised_out`,
`tests/battle/procedure_hindrances_test.gd::test_foresight_changes_only_normal_and_fighting_on_a_ghost_type`

Why: the reference keeps the target's raised evasion; the engine leaves
it out, as the main games.

### MOV-046 Follow Me fails in a single battle, when its user acts last, or when its ally did it this turn

- **Given** a single battle, **when** Follow Me is used, **then** "But it
  failed!".
- **Given** a double battle, its user acting last, **when** it uses
  Follow Me, **then** "But it failed!"; its ally the center of attention
  already, the same.

Tests: `tests/battle/procedure_hindrances_test.gd::test_follow_me_fails_in_a_single_battle`,
`tests/battle/double_effects_test.gd::test_follow_me_fails_when_its_user_acts_last_or_its_ally_did_it`

### MOV-047 Mirror Move uses its target's last move, this turn or the last, if mirrorable

No PP spent, nothing stops it again; the move comes first in its user's
history. Else: "But it failed!".

- **Given** a slower user of Mirror Move, **when** the foe used Jab,
  **then** "used" twice, and the foe is hit.

Tests: `tests/battle/procedure_hindrances_test.gd::test_mirror_move_uses_its_target_s_last_move_without_its_pp_nor_being_stopped`,
`tests/battle/procedure_hindrances_test.gd::test_mirror_move_fails_on_a_move_not_mirrorable_or_too_old`

### MOV-048 Copycat uses the last move tried in the battle, unless excluded

The `battle` config's `calling.copycat_excluded`. The last move tried by a
Pokémon on the field, its user's own included (MOV-132).

- **Given** the foe's Jab excluded, **when** Copycat follows it, **then**
  "But it failed!".

Tests: `tests/battle/procedure_hindrances_test.gd::test_copycat_uses_the_last_move_tried_unless_excluded`

### MOV-084 Disable refuses its target's last move tried for 4 turns

Its target's last move tried, worked or not, even before a switch:
"{pokemon}'s {move} was disabled!", then that move is refused as a
Cursed Body's disable (HLD-035 to HLD-037). It goes through a substitute.

- **Given** a foe that used Tackle, **when** Disable hits it, **then**
  "…'s Tackle was disabled!" and the foe can choose no Tackle.

Tests: `tests/battle/procedure_disable_test.gd::test_disable_refuses_its_target_s_last_move_tried_and_fails_if_none`,
`tests/battle/procedure_disable_test.gd::test_disable_reads_a_move_that_failed_and_fails_on_a_target_already_disabled`

### MOV-085 Disable fails on a target that tried no move, is already disabled, or doesn't know its last move

"But it failed!", after its accuracy. A last move the target doesn't
know is Struggle, or a move that is not in its moves.

Why: Better than the reference: it says "…'s Struggle was disabled!",
and nothing is ever refused.

- **Given** a foe whose last move was Struggle, **when** Disable hits it,
  **then** "But it failed!" and no disable.

Tests: `tests/battle/procedure_disable_test.gd::test_disable_refuses_its_target_s_last_move_tried_and_fails_if_none`,
`tests/battle/procedure_disable_test.gd::test_disable_reads_a_move_that_failed_and_fails_on_a_target_already_disabled`,
`tests/battle/procedure_disable_test.gd::test_disable_fails_on_a_last_move_its_target_does_not_know_struggle_among_them`

### MOV-086 Heal Block keeps each adjacent foe from healing for 5 turns, and refuses its heal moves

"{pokemon} was prevented from healing!" for each target. A target behind
a doll (Substitute, MOV-087) says "But it failed!" and is not blocked,
unless the user has Infiltrator. A second use renews the 5 turns and says
it again. The turns count at the end of each turn; the block
leaves with its holder, unsaid. Under it, the heals of a battle give
nothing (BTL-135), and its holder's moves flagged `heal` (Recover, the
drains…) are refused:
- chosen: "{pokemon} can't use {move} because of Heal Block!", and the
  player chooses again;
- used, chosen before the block came: the same words, nothing used, its
  PP kept.

As it ends, "{pokemon}'s Heal Block wore off!".

- **Given** Heal Block used on a foe, then again the next turn, **when**
  4 more turns end, **then** "The wild …'s Heal Block wore off!" once,
  at the last.
- **Given** the player's Pokémon under Heal Block, **when** Giga Drain is
  chosen, **then** "…can't use Giga Drain because of Heal Block!".
- **Given** a foe behind a doll, **when** Heal Block is used on it,
  **then** "But it failed!" and the foe still heals.

Tests: `tests/battle/heal_block_test.gd::test_heal_block_blocks_5_turns_a_second_renews_them_its_end_said_once`,
`tests/battle/heal_block_test.gd::test_heal_block_fails_on_a_foe_behind_a_doll_an_infiltrator_s_goes_through`,
`tests/battle/heal_block_test.gd::test_heal_block_leaves_with_its_holder_unsaid`,
`tests/battle/heal_block_test.gd::test_heal_block_refuses_heal_moves_chosen_with_their_name_or_used_their_pp_kept`

Why: Better than the reference: chosen, its words leave the move's name
blank ("…can't use  because of Heal Block!").

Why: Better than the reference: it never says the block ended, although
Studio has the line.

Why: Better than the reference: it blocks a foe behind a doll, which the
main games' Heal Block fails on.

### MOV-176 Psychic Noise's blow puts each target it hurt under Heal Block for 2 turns

As the reference: after its blow, each target it hurt, still able to
fight, is under Heal Block (MOV-086), "{pokemon} was prevented from
healing!": its heals give nothing (`can_heal()`, BTL-135) and its moves
flagged `heal` are refused. It lasts 2 turns counting the one it came, its
end said. A target under Heal Block already keeps the longer of the two,
the words said again.

- **Given** the player's Psychic Noise on a foe, **when** it hits,
  **then** the foe loses HP, "The wild … was prevented from healing!",
  and at the next turn's end "The wild …'s Heal Block wore off!".
- **Given** a foe under Heal Block for 4 more turns, **when** Psychic
  Noise hits it, **then** 4 turns still; for 1, 2.
- **Given** a foe knocked out by it, **then** nothing more.

Tests: `tests/battle/psychic_noise_test.gd::test_its_blow_then_heal_block_for_two_turns_with_its_words_as_the_main_games`,
`tests/battle/psychic_noise_test.gd::test_a_longer_heal_block_is_kept_a_shorter_lengthened_its_words_again`,
`tests/battle/psychic_noise_test.gd::test_a_target_knocked_out_by_it_gets_none`

Why: Better than the reference: its block lasts 3 turns, counted as Heal
Block's 5. Poképédia (Dissonance Psy, "pendant deux tours") and the
Pokémon fandom wiki ("For two turns") both say two.

### MOV-177 An Aroma Veil keeps Psychic Noise's Heal Block off, not its blow

As the reference: an Aroma Veil, the target's or an ally's, keeps the
block off, its banner then "{pokemon} is protected by Aroma Veil!"; the
blow still hurts. A user that breaks the mold (Mold Breaker) goes past it.

- **Given** two foes, one with Aroma Veil, **when** the player's two
  Psychic Noises hit each, **then** both lose HP, and for each the banner
  and "The wild … is protected by Aroma Veil!", no block.
- **Given** the player's Pokémon with Mold Breaker, **when** its Psychic
  Noise hits a foe with Aroma Veil, **then** the foe is blocked.

Tests: `tests/battle/psychic_noise_test.gd::test_an_aroma_veil_keeps_it_off_its_holder_and_allies_its_blow_still_hurts`,
`tests/battle/psychic_noise_test.gd::test_a_mold_breaker_goes_past_an_aroma_veil`

### MOV-087 Substitute trades a quarter of its user's max HP for a doll that takes the others' blows

Its PP spent and "{pokemon} used Substitute!" said, it fails:
- with a max HP below 4: "But it failed!";
- with a quarter of its max HP or less left: "But it does not have
  enough HP left to make a substitute!";
- with a doll already: "{pokemon} already has a substitute!".

Else its user loses a quarter of its max HP, rounded down, with nothing
after the loss; its doll gets as many HP and shows in its place (BTL-138);
Bind on it ends; "{pokemon} put in a substitute!". The doll takes the
others' blows (BTL-136) and keeps off what BTL-137 lists; it leaves with
its holder, unsaid.

- **Given** a Pokémon with 100 max HP and 26 HP, **when** it uses
  Substitute, **then** it has 1 HP and a doll of 25.
- **Given** the same with 25 HP, **when** it uses Substitute, **then**
  "But it does not have enough HP left to make a substitute!", nothing
  lost.

Tests: `tests/battle/procedure_substitute_test.gd::test_substitute_trades_a_quarter_of_its_max_hp_for_a_doll_shown_in_its_place`,
`tests/battle/procedure_substitute_test.gd::test_substitute_ends_bind_on_its_user`,
`tests/battle/procedure_substitute_test.gd::test_substitute_fails_at_a_quarter_of_max_hp_left_or_with_a_doll_already`,
`tests/battle/procedure_substitute_test.gd::test_substitute_fails_below_4_max_hp`,
`tests/battle/procedure_substitute_test.gd::test_the_holder_s_own_move_shows_it_then_the_doll_and_leaving_ends_the_doll`


### MOV-338 A blow on a doll is capped at the doll's HP, not its holder's

As the reference's damage: a move meeting a doll (the substitute's test)
deals at most the doll's HP; past it (Infiltrator, a sound move), at most
its holder's.

- **Given** a foe at 3 HP behind a doll of 25, **when** a strong Tackle
  hits it, **then** its damage is more than 3 and at most 25; from an
  Infiltrator, 3.

Tests: `tests/battle/move_mechanics_test.gd::test_a_blow_on_a_doll_is_capped_at_the_doll_s_hp_not_its_holder_s`

### MOV-088 Leech Seed seeds its target, but not a Grass type, one seeded already, or one behind a doll

"{pokemon} was seeded!". It doesn't affect a Grass type, a Pokémon
seeded already, or one behind a doll (Substitute, MOV-087) its move meets:
"It doesn't affect {pokemon}...". A user with Infiltrator seeds one
behind a doll. The seed leaves with its holder.

- **Given** a foe of the Grass type, **when** Leech Seed is used on it,
  **then** "It doesn't affect the wild …...", and no seed.
- **Given** a foe behind a doll, **when** a user with Infiltrator uses
  Leech Seed on it, **then** "The wild … was seeded!".

Tests: `tests/battle/leech_seed_test.gd::test_leech_seed_seeds_the_foe_then_drains_it_at_the_turn_s_end`,
`tests/battle/leech_seed_test.gd::test_leech_seed_doesn_t_affect_a_grass_type_one_seeded_or_one_behind_a_doll`,
`tests/battle/leech_seed_test.gd::test_an_infiltrator_s_leech_seed_seeds_one_behind_a_doll_as_the_main_games`,
`tests/battle/leech_seed_test.gd::test_the_seed_leaves_with_its_holder`

Why: Better than the reference: its Leech Seed never reaches a Pokémon
behind a doll, Infiltrator or not, where the main games' Infiltrator
goes through the doll.

### MOV-089 A seed drains 1/8 of its holder's max HP at each end of turn, for its seeder or the one on its place

At each end of turn, in its holder's own place among those on the field,
"{pokemon}'s health is sapped by Leech Seed!", then its holder loses 1/8
of its max HP, at least 1. Its seeder, still on the field, else the
Pokémon on the seeder's place, gets back as much, even past what the
holder had left; "{pokemon} had its energy drained!" only if it heals: a
full HP bar or Heal Block says nothing. Nothing happens, unsaid, with
Magic Guard or with no one alive on that place.

- **Given** a seeded foe and the player's Pokémon at 1 HP, **when** the
  turn ends, **then** "The wild …'s health is sapped by Leech Seed!", the
  foe loses 1/8 of its max HP, the player's Pokémon gets as much, "The
  wild … had its energy drained!".
- **Given** the seeder switched out, **when** the turn ends, **then** the
  Pokémon that came in gets the HP.

Tests: `tests/battle/leech_seed_test.gd::test_leech_seed_seeds_the_foe_then_drains_it_at_the_turn_s_end`,
`tests/battle/leech_seed_test.gd::test_a_full_or_heal_blocked_seeder_heals_nothing_unsaid_the_foe_still_drained`,
`tests/battle/leech_seed_test.gd::test_the_seeder_gets_the_whole_part_past_what_the_seeded_had_left`,
`tests/battle/leech_seed_test.gd::test_magic_guard_keeps_the_seeded_from_any_drain_unsaid`,
`tests/battle/leech_seed_test.gd::test_the_one_on_the_seeder_s_place_gets_the_hp_once_it_left`,
`tests/battle/leech_seed_test.gd::test_no_one_alive_on_the_seeder_s_place_drains_nothing`

### MOV-090 Pay Day of the player's Pokémon scatters its level × 5 in coins

Once its blow hurt a target whose doll did not take it, a Pokémon of the
player's party adds its level × 5 to the battle's coins and says "Coins
were scattered everywhere!", once a use. A foe's, or an ally trainer's,
scatters none and says nothing. The coins are paid as the battle ends
(TRN-012, TRN-086).

- **Given** the player's level 20 Pokémon, **when** it uses Pay Day twice
  on a foe, **then** "Coins were scattered everywhere!" each time and 200
  coins.
- **Given** a foe behind a doll, **when** the doll takes Pay Day's blow,
  **then** no coins, unsaid.

Tests: `tests/battle/pay_day_test.gd::test_each_use_scatters_its_user_s_level_times_five_and_says_so`,
`tests/battle/pay_day_test.gd::test_a_foe_s_or_an_ally_trainer_s_pay_day_scatters_none_and_says_nothing`,
`tests/battle/pay_day_test.gd::test_a_blow_a_doll_took_scatters_none`

### MOV-174 Happy Hour doubles the money won till the battle ends

As the reference: whoever uses it, the player's Pokémon or a foe, "Everyone
is caught up in the happy atmosphere!", and Happy Hour stays on the field
till the battle ends. A trainer's money won, with Pay Day's coins
(TRN-012), is then doubled, twice again with a prize item (TRN-013). The
coins picked up after a wild battle (TRN-086) are not, as the reference.

- **Given** the player's Pokémon using Happy Hour, **when** it beats a
  trainer of money 20 whose last Pokémon is level 7, **then** the player
  gets 280; 560 with an Amulet Coin.
- **Given** a foe's Happy Hour, **when** the player beats it, **then** the
  money is doubled too.
- **Given** 50 coins scattered and Happy Hour on, **when** the wild foe is
  knocked out, **then** "Red picked up $50!"; $100 with an Amulet Coin.
- **Given** Magic Room on the field and not Happy Hour, **when** a trainer
  is beaten, **then** the money is not doubled.

Tests: `tests/battle/happy_hour_test.gd::test_it_comes_on_the_field_with_its_words_till_the_battle_ends`,
`tests/battle/happy_hour_test.gd::test_a_trainer_s_money_is_doubled_and_doubled_again_by_an_amulet_coin`,
`tests/battle/happy_hour_test.gd::test_pay_day_s_coins_are_doubled_with_a_trainer_s_money`,
`tests/battle/happy_hour_test.gd::test_the_coins_picked_up_after_a_wild_battle_are_not_doubled_as_the_reference`,
`tests/battle/happy_hour_test.gd::test_the_foe_s_use_doubles_it_too`,
`tests/battle/happy_hour_test.gd::test_without_it_the_money_is_not_doubled`,
`tests/battle/happy_hour_test.gd::test_another_field_effect_neither_doubles_it_nor_holds_it_back`

### MOV-175 Happy Hour used while it is on does nothing more

As close to the reference as the engine goes: the reference says
nothing at all, the engine says its use before any move's procedure, so
"… used Happy Hour!" and then nothing; the move does not go through and
the money is doubled once.

- **Given** Happy Hour on, **when** it is used again, **then** "… used
  Happy Hour!" only.

Tests: `tests/battle/happy_hour_test.gd::test_used_again_it_does_nothing_more`

### MOV-091 Attract makes a target of the other gender fall in love with its user

"{pokemon} fell in love!". "It doesn't affect…" on a target of the same
gender, one genderless (or a genderless user), or one in love already,
before its ability is asked (Oblivious, RCT-019). It goes past a doll. A
target holding a Destiny Knot makes the user fall in love with it too:
the item's banner, then the same words; not if the user is in love
already.

- **Given** a male Pokémon's Attract, **when** it hits a female foe,
  **then** "The wild … fell in love!".
- **Given** the foe holding a Destiny Knot, **when** it falls in love,
  **then** its banner and "… fell in love!" for the user.

Tests: `tests/battle/attract_test.gd::test_attract_makes_a_foe_of_the_other_gender_fall_in_love_with_its_user`,
`tests/battle/attract_test.gd::test_the_same_gender_a_genderless_one_or_one_in_love_already_isn_t_affected`,
`tests/battle/attract_test.gd::test_attract_goes_past_a_doll`,
`tests/battle/attract_test.gd::test_a_destiny_knot_makes_its_user_fall_in_love_too_unless_it_is_already`

### MOV-092 In love, half the time a Pokémon can't use a move aimed at the one it loves

Trying a move aimed at the one it loves, "{pokemon} is in love with
{loved}!", then half the time "{pokemon} is immobilized by love!" and
the move is not used. A move aimed elsewhere draws nothing, as the
reference's. The love is over, unsaid, as the loved one leaves the field
or faints; taken by a cure, "{pokemon} got over its infatuation.".

- **Given** a foe in love, **when** it uses Tackle on the one it loves,
  **then** "The wild … is in love with …!", and on a draw under 50 "The
  wild … is immobilized by love!" and no Tackle.
- **Given** the loved one switched out, **then** the love is over,
  nothing said.

Tests: `tests/battle/attract_test.gd::test_in_love_half_the_time_it_can_t_use_a_move_aimed_at_the_one_it_loves`,
`tests/battle/attract_test.gd::test_a_move_not_aimed_at_the_loved_one_is_not_stopped_nor_drawn_as_the_reference`,
`tests/battle/attract_test.gd::test_in_love_its_turn_says_so_before_its_move`,
`tests/battle/attract_test.gd::test_the_love_ends_unsaid_as_the_loved_one_leaves_or_faints_as_the_main_games`,
`tests/battle/attract_test.gd::test_a_cure_taking_it_says_it_got_over_it`

Why: Better than the reference: the love ends as the loved one leaves or
faints, as the main games; the reference's stays, keeping another's
Attract off. Poképédia and the Pokémon fandom wiki say so.

### MOV-093 Taunt keeps its target from its status moves for three of its turns

"{pokemon} fell for the taunt!". It lasts 3 turns, counted at each end
of turn; 4 when its target had acted already in the turn Taunt came, so
it is held three of its own turns either way. As it ends, "{pokemon}'s
taunt wore off!"; gone, unsaid, when its holder leaves. "It doesn't
affect…" one taunted already, or one whose ability keeps it off
(Oblivious, RCT-019). It goes past a doll.

- **Given** a foe slower than Taunt's user, **when** Taunt hits it,
  **then** it can't use Splash; at the third turn's end, "The wild …'s
  taunt wore off!".
- **Given** a foe faster than Taunt's user, **then** the taunt wears off
  at the fourth turn's end.

Tests: `tests/battle/taunt_test.gd::test_taunt_keeps_its_target_from_its_status_moves_three_turns`,
`tests/battle/taunt_test.gd::test_on_one_that_acted_already_this_turn_it_lasts_a_turn_more_as_the_main_games`,
`tests/battle/taunt_test.gd::test_one_taunted_already_or_behind_a_doll`,
`tests/battle/taunt_test.gd::test_the_taunt_leaves_with_its_holder_unsaid`

Why: Better than the reference: on one that acted already this turn it
lasts a turn more, as the main games, so it keeps three of its own turns
too; the reference's lasts 3 turns from the one it came in. Bulbapedia
and the Pokémon fandom wiki say so; Poképédia says three turns, with no
word of that turn.

### MOV-094 A taunted Pokémon's status move is refused, or stopped if chosen before

Chosen, "{pokemon} can't use {move} after the taunt!" and the choice is
not taken; chosen before the taunt came, the same words and the move is
not used. With only status moves left, it uses Struggle.

- **Given** the player's Pokémon taunted, **when** Splash is chosen,
  **then** "… can't use Splash after the taunt!" and no choice.
- **Given** a foe that chose Splash, **when** Taunt hits it first,
  **then** its Splash is stopped with the same words.

Tests: `tests/battle/taunt_test.gd::test_a_status_move_chosen_is_refused_with_its_words`,
`tests/battle/taunt_test.gd::test_a_status_move_chosen_before_the_taunt_is_stopped_with_its_words`,
`tests/battle/taunt_test.gd::test_taunted_with_only_status_moves_it_struggles`,
`tests/battle/taunt_test.gd::test_a_taunted_pokemon_s_damaging_move_goes_on`

### MOV-138 Rest puts its user to sleep for two turns, its status before replaced, all its HP back

"{pokemon} fell asleep!", then its HP, then "{pokemon} slept and became
healthy!". Asleep two turns after Rest, it acts on the third.

- **Given** a poisoned Pokémon at 10 HP, **when** it uses Rest, **then**
  it is asleep, no longer poisoned, at full HP, its words said.
- **Given** it, **when** the next turns come, **then** fast asleep twice,
  then it wakes and acts.

Tests: `tests/battle/rest_test.gd::test_its_user_falls_asleep_its_status_replaced_then_all_its_hp_back`,
`tests/battle/rest_test.gd::test_asleep_two_turns_it_acts_on_the_third`

### MOV-139 Rest fails at full HP, with Insomnia, Vital Spirit, Sweet Veil or Comatose, or on Electric or Misty Terrain

"{pokemon} stays awake!", after the ability's banner for an ability; on
the terrain, its own words ("… surrounds itself with electrified
terrain!", "… is protected by the mist!"). Heal Block refuses it as a move
healing.

- **Given** a Pokémon at full HP, **when** it uses Rest, **then** "…
  stays awake!", no banner, still awake.
- **Given** Insomnia, **when** it uses Rest, **then** its banner and "…
  stays awake!", its HP unchanged.
- **Given** Psychic Terrain, **when** it uses Rest, **then** it sleeps.

Tests: `tests/battle/rest_test.gd::test_at_full_hp_it_stays_awake_no_banner`,
`tests/battle/rest_test.gd::test_insomnia_vital_spirit_or_sweet_veil_its_banner_then_it_stays_awake`,
`tests/battle/rest_test.gd::test_on_electric_or_misty_terrain_it_fails_with_the_terrain_s_words`,
`tests/battle/rest_test.gd::test_heal_block_refuses_it`

### MOV-140 Rest fails beside an ally's Sweet Veil, and with Leaf Guard in the sun

The Sweet Veil's or the Leaf Guard's banner, then "{pokemon} stays
awake!".

- **Given** an ally with Sweet Veil, **when** the Pokémon uses Rest,
  **then** the ally's banner and "… stays awake!".
- **Given** Leaf Guard, **when** it uses Rest in the sun, **then** it
  stays awake; out of the sun, it sleeps.

Tests: `tests/battle/rest_test.gd::test_an_ally_s_sweet_veil_keeps_it_awake_as_the_main_games`,
`tests/battle/rest_test.gd::test_leaf_guard_in_the_sun_keeps_it_awake_as_the_main_games`

Why: Better than the reference: its Rest looks at its user's own Sweet
Veil only, and not at Leaf Guard. Bulbapedia and Poképédia say an ally's
Sweet Veil keeps a Pokémon from falling asleep, Rest included; Bulbapedia
and the fandom wiki say Leaf Guard in the sun makes Rest fail.

### MOV-141 Early Bird keeps Rest's user asleep one turn

- **Given** Early Bird, **when** it uses Rest, **then** fast asleep once,
  then it wakes on the next turn.

Tests: `tests/battle/rest_test.gd::test_early_bird_keeps_it_asleep_one_turn_as_the_main_games`

Why: Better than the reference: its Early Bird halves Rest's count
down to waking at once. Bulbapedia, Poképédia and the fandom wiki say it
sleeps one turn fewer, one turn.

### MOV-142 Yawn makes its target drowsy; it falls asleep at the end of the next turn

"{pokemon} grew drowsy!"; at the end of the next turn, "{pokemon} fell
asleep!", Yawn's user giving it.

- **Given** a foe hit by Yawn, **when** that turn ends, **then** it is
  awake; **when** the next one ends, **then** "The wild … fell asleep!".

Tests: `tests/battle/yawn_test.gd::test_its_target_grows_drowsy_then_falls_asleep_at_the_end_of_the_next_turn`

### MOV-143 Yawn fails to affect a target with a status, drowsy, behind a doll, with Insomnia, Vital Spirit or Comatose, or Leaf Guard in the sun

"But it failed to affect {pokemon}!". A doll as the substitute's test
says.

- **Given** a paralysed foe, a drowsy one or one behind a doll, **when**
  Yawn is used on it, **then** "But it failed to affect the wild …!".
- **Given** Leaf Guard out of the sun, **when** Yawn is used on it,
  **then** it grows drowsy.

Tests: `tests/battle/yawn_test.gd::test_it_fails_to_affect_a_target_with_a_status_drowsy_or_behind_a_doll`,
`tests/battle/yawn_test.gd::test_insomnia_vital_spirit_or_leaf_guard_in_the_sun_it_fails_to_affect`,
`tests/battle/yawn_test.gd::test_leaf_guard_out_of_the_sun_grows_drowsy`


### MOV-340 Yawn fails to affect Minior in its Meteor form

As the reference: Minior in form 0, "But it failed to affect {pokemon}!"
(59:2048), at once; in a core form, it grows drowsy.

- **Given** a wild Minior in its Meteor form, **when** Yawn is used on
  it, **then** "But it failed to affect the wild …!", not drowsy.

Tests: `tests/battle/move_mechanics_test.gd::test_yawn_fails_to_affect_minior_in_its_meteor_form`

### MOV-144 Yawn fails on a target with Sweet Veil, its own or an ally's

The Sweet Veil's banner, then "But it failed!".

- **Given** a foe with Sweet Veil, or beside one, **when** Yawn is used
  on it, **then** the banner and "But it failed!", no drowsiness.

Tests: `tests/battle/yawn_test.gd::test_a_sweet_veil_its_own_or_an_ally_s_its_banner_then_it_fails`

Why: Better than the reference: it looks at the Sweet Veils of its
target's side, as the main games; the reference's looks at its user's
foes, so a Yawn on an ally looks at the wrong side. Bulbapedia and
Poképédia say Sweet Veil keeps sleep off its holder and its allies.

### MOV-145 A drowsy Pokémon with a status, or on Electric or Misty Terrain, by then stays awake

Its drowsiness ends unsaid. An Insomnia gained by then, or an ally's
Sweet Veil, keeps it awake with its banner and words.

- **Given** a drowsy foe paralysed, or on Electric Terrain, **when** the
  next turn ends, **then** no sleep, no words, no drowsiness left.

Tests: `tests/battle/yawn_test.gd::test_a_status_or_electric_terrain_by_then_ends_it_unsaid`,
`tests/battle/yawn_test.gd::test_insomnia_gained_by_then_keeps_it_awake_with_its_words`,
`tests/battle/yawn_test.gd::test_an_ally_s_sweet_veil_by_then_keeps_it_awake_with_its_words`

## Healing and the side

### MOV-049 Recover gives back half the max HP; at full HP it says so and fails

Heal Pulse heals its target: the foe, in a single battle; its ally or a
foe, in a double.

- **Given** Recover at full HP, **when** it is used, **then** "'s HP is
  full!", a failure in its user's history.

Tests: `tests/battle/procedure_sides_test.gd::test_recover_gives_back_half_the_max_hp`,
`tests/battle/procedure_sides_test.gd::test_recover_at_full_hp_says_so_and_fails_in_its_user_s_history`,
`tests/battle/procedure_sides_test.gd::test_heal_pulse_heals_its_target_the_foe_in_a_single_battle`,
`tests/battle/double_effects_test.gd::test_heal_pulse_heals_an_ally`

Why: the reference counts Recover at full HP a success.

### MOV-050 Heal Bell cures its user's whole party, on the field or not, each said

Not a fainted Pokémon; no one to cure: "But it had no effect!".

- **Given** the user burnt and a benched Pokémon asleep, **when** Heal
  Bell is used, **then** "cured of its burn", "woke up", both fine.

Tests: `tests/battle/procedure_sides_test.gd::test_heal_bell_cures_the_whole_party_on_the_field_or_not_each_said`,
`tests/battle/procedure_sides_test.gd::test_heal_bell_cures_the_foe_s_party_for_the_foe`


### MOV-343 Heal Bell leaves a Soundproof Pokémon on the field uncured, never its user

Heal Bell, a sound move, doesn't reach a partner of Soundproof: its
banner, "It doesn't affect {pokemon}...", and it keeps its status; the
bench and its user (Soundproof or not) are cured. Aromatherapy, not a
sound move, cures it.

- **Given** its user burnt, a Soundproof partner poisoned and a benched
  one asleep, **when** Heal Bell is used, **then** the banner, "It
  doesn't affect …", the burn cured and the benched one awake, the
  partner still poisoned.

Tests: `tests/battle/move_mechanics_test.gd::test_heal_bell_leaves_a_soundproof_partner_on_the_field_uncured`,
`tests/battle/move_mechanics_test.gd::test_heal_bell_cures_its_soundproof_user_and_aromatherapy_a_soundproof_partner`

Why: As the main games, not the reference: Bulbapedia's and Pokémon
Wiki's Heal Bell leave a Soundproof Pokémon on the field uncured (the
reference says so, then cures it all the same); its user always cured, as
Bulbapedia's (from Gen VIII) and Poképédia's; Soundproof keeps off sound
moves only, as both list them.

### MOV-051 Refresh cures its user's poison, burn or paralysis only

- **Given** its user asleep, **when** Refresh is used, **then** "But it
  had no effect!", still asleep.

Tests: `tests/battle/procedure_sides_test.gd::test_refresh_cures_its_user_s_poison_burn_or_paralysis_only`

Why: the reference cures any status, sleep and freeze too.

### MOV-052 Haze takes every stage away, its user's first, said for each that had any

Every Pokémon on the field's, its allies' too (MOV-127). None has any: "But it failed!".

- **Given** the foe alone with a stage, **when** Haze is used, **then**
  only the foe's "stat changes were removed!".

Tests: `tests/battle/procedure_sides_test.gd::test_haze_takes_every_stage_away_its_user_s_first`,
`tests/battle/procedure_sides_test.gd::test_haze_speaks_only_of_those_with_stages_and_fails_when_none_has_any`

### MOV-053 Clear Smog hits, then takes its target's stages, never failing

- **Given** a target at defense +2, **when** Clear Smog hits, **then** the
  damage, then its stages removed; its user's stay.

Tests: `tests/battle/procedure_sides_test.gd::test_clear_smog_hits_then_takes_its_target_s_stages_never_failing`

Why: the data gives Clear Smog Haze's procedure, which in the reference
deals no damage.

### MOV-054 Splash and Celebrate do nothing, and say so

Celebrate says its own words (MOV-137).

- **Given** Splash, **when** it is used, **then** "But nothing
  happened!", not a failure.

Tests: `tests/battle/procedure_sides_test.gd::test_splash_and_celebrate_do_nothing_and_say_so`

### MOV-055 Trick-or-Treat adds the Ghost type, Forest's Curse the Grass, one replacing the other

Nothing on a Pokémon of that type; the type goes as its Pokémon leaves
the field or faints.

- **Given** a Normal foe, **when** Trick-or-Treat is used, **then** "Ghost
  type was added", Normal moves no longer touch it.

Tests: `tests/battle/procedure_sides_test.gd::test_trick_or_treat_adds_the_ghost_type_forest_s_curse_replaces_it`,
`tests/battle/procedure_sides_test.gd::test_a_type_added_does_nothing_to_a_pokemon_of_that_type`,
`tests/battle/procedure_sides_test.gd::test_a_type_added_goes_as_its_pokemon_leaves_the_field`,
`tests/battle/procedure_sides_test.gd::test_a_type_added_goes_as_its_pokemon_faints`

### MOV-056 Reflect and Light Screen halve physical or special damage on their side for 5 turns, 8 with a Light Clay

A critical hit and an Infiltrator go through; raised already, it fails;
its words when raised and when it ends, by side. The factor is the
`battle` config's: a half, two thirds in a double battle, as the
reference's.

- **Given** Reflect on the player's side, **when** the foe's Tackle hits,
  **then** less damage; its Ember, the same; its fifth turn, it ends.

Tests: `tests/battle/procedure_sides_test.gd::test_reflect_weakens_physical_moves_on_its_side_only_for_5_turns`,
`tests/battle/procedure_sides_test.gd::test_light_screen_weakens_special_moves_8_turns_with_a_light_clay`,
`tests/battle/procedure_sides_test.gd::test_a_wall_s_damage_by_the_config_s_factor`,
`tests/battle/double_effects_test.gd::test_a_wall_s_damage_in_a_double_by_the_config_s_double_factor`,
`tests/battle/procedure_sides_test.gd::test_the_foe_s_wall_has_the_foe_s_words`

### MOV-057 Brick Break breaks the walls on its target's side before its blow, each end said once

Kept off (a Ghost), it breaks nothing.

- **Given** the foe's Reflect and Light Screen, **when** Brick Break is
  used, **then** each end said once, then the full damage.

Tests: `tests/battle/procedure_sides_test.gd::test_brick_break_breaks_the_walls_before_its_blow_each_end_said_once`,
`tests/battle/procedure_sides_test.gd::test_brick_break_kept_off_breaks_nothing`

Why: the reference breaks them after its blow, and says each end twice.

### MOV-058 Mud Sport and Water Sport weaken Electric or Fire moves for 5 turns, whoever uses them

Their power times 1/3 (the reference's: half). On the field already, it
fails. The turns and factor are the `battle` config's.

- **Given** Mud Sport, **when** either side uses Thunder Shock, **then**
  less damage; Ember, the same.

Tests: `tests/battle/procedure_sides_test.gd::test_mud_sport_weakens_every_electric_move_for_5_turns`,
`tests/battle/procedure_sides_test.gd::test_water_sport_weakens_fire_by_the_config_s_factor`,
`tests/battle/damage_test.gd::test_the_config_s_defaults_are_the_main_games_where_the_wikis_agree`

Why: Better than the reference: its sports halve the moves' power; the
main games, from Generation V on, leave a third (Bulbapedia and
Poképédia saying so, Water Sport's fandom page silent; Mud Sport's gives
the earlier half with no generation).

### MOV-059 At the end of the turn, the weather ends, then the terrain, the field's effects, the sides', the battlers'

- **Given** each of them at its last turn, **when** the turn ends,
  **then** their ends are said in that order.

Tests: `tests/battle/procedure_weather_test.gd::test_the_weather_ends_then_the_terrain_the_field_s_the_sides_the_battlers_as_the_reference`,
`tests/battle/procedure_sides_test.gd::test_the_field_s_effects_end_before_the_sides_as_the_reference_s`

### MOV-150 Spikes lay a layer of spikes on the foes' side, three at most

As the reference: "Spikes were scattered all around the opposing team's
feet!" (the player's: "your team's"); a fourth "But it failed!". It
reaches the side whatever its foes do: Protect, Dig, a doll.

- **Given** the player's Spikes, **when** used three times, **then** three
  layers on the foe's side, none on the player's; a fourth time, "But it
  failed!".
- **Given** a foe in Protect, in Dig or behind a doll, **when** Spikes is
  used, **then** the layer is laid.

Tests: `tests/battle/spikes_test.gd::test_spikes_lay_up_to_three_layers_on_the_foes_side`,
`tests/battle/spikes_test.gd::test_spikes_are_laid_whatever_the_foe_does`

### MOV-151 Spikes hurt a grounded Pokémon coming in on their side: 1/8, 1/6, 1/4

As the reference: of its max HP by one, two or three layers, at least 1;
"… is hurt by the spikes!" after its HP. Not one off the ground (a
Flying type, Levitate, an Air Balloon; an Iron Ball holds it down), nor
with Magic Guard or Heavy-Duty Boots. Before its ability: knocked out,
its Intimidate scares none.

- **Given** one, two, three layers on the player's side, **when** a
  Plainmon switches in, **then** it loses 1/8, 1/6, 1/4 of its HP; with 5
  max HP, 1.
- **Given** spikes on the foe's side, **when** the player's switches in,
  **then** nothing.
- **Given** a Flying type, Levitate, an Air Balloon, Magic Guard or
  Heavy-Duty Boots, **then** nothing; a Flying type with an Iron Ball,
  hurt.
- **Given** Intimidate, **when** it comes in, **then** the spikes first;
  knocked out by them, no Intimidate.
- **Given** a double, **when** both foes are replaced, **then** each is
  hurt.

Tests: `tests/battle/spikes_test.gd::test_one_coming_in_loses_an_eighth_a_sixth_a_quarter_at_least_one`,
`tests/battle/spikes_test.gd::test_only_one_coming_in_on_their_side_is_hurt`,
`tests/battle/spikes_test.gd::test_one_off_the_ground_magic_guard_or_heavy_duty_boots_is_not_hurt`,
`tests/battle/spikes_test.gd::test_spikes_hurt_before_intimidate_and_one_knocked_out_scares_none`,
`tests/battle/spikes_test.gd::test_each_coming_in_is_hurt_in_a_double`

### MOV-152 Toxic Spikes lay a layer of poison spikes on the foes' side, two at most

As the reference: "Poison spikes were scattered all around the opposing
team's feet!" (the player's: "your team's"); a third "But it failed!".
It reaches the side whatever its foes do: Protect, Dig, a doll.

- **Given** the player's Toxic Spikes, **when** used twice, **then** two
  layers on the foe's side, none on the player's; a third time, "But it
  failed!".
- **Given** a foe in Protect, in Dig or behind a doll, **when** Toxic
  Spikes is used, **then** the layer is laid.

Tests: `tests/battle/toxic_spikes_test.gd::test_toxic_spikes_lay_up_to_two_layers_on_the_foes_side`,
`tests/battle/toxic_spikes_test.gd::test_toxic_spikes_are_laid_whatever_the_foe_does`

### MOV-153 Toxic Spikes poison a grounded Pokémon coming in on their side; a grounded Poison type takes them away

As the reference: poisoned under one layer, badly poisoned under two, as
any status given: one with a status already, "… cannot be poisoned!";
Immunity's banner and words. Not one off the ground (a Flying type,
Levitate, an Air Balloon; an Iron Ball holds it down), nor a Steel type,
nor with Heavy-Duty Boots; Magic Guard keeps no status off. A grounded
Poison type coming in takes them away, its boots or not: "The poison
spikes disappeared from around your team's feet!" (the foe's: "the
opposing team's").

- **Given** one, two layers on the player's side, **when** a Plainmon
  switches in, **then** it is poisoned, badly poisoned; layers on the
  foe's side, **then** nothing.
- **Given** a Flying type, Levitate, an Air Balloon, a Steel type or
  Heavy-Duty Boots, **then** nothing, the spikes kept; a Flying type with
  an Iron Ball, or Magic Guard, poisoned.
- **Given** a Toximon, with Heavy-Duty Boots or not, **when** it switches
  in, **then** the spikes gone with their words, no status; with an Air
  Balloon, **then** the spikes kept; a trainer's coming in on its side,
  **then** "… the opposing team's feet!".
- **Given** a burnt Plainmon, **then** "… cannot be poisoned!", still
  burnt; Immunity, **then** its banner and those words.
- **Given** Emergency Exit poisoned as it comes in, **when** the poison
  brings it to half at the end of the turn, **then** its banner, the
  player asked who comes (RCT-080).

Tests: `tests/battle/toxic_spikes_test.gd::test_one_layer_poisons_one_coming_in_two_badly`,
`tests/battle/toxic_spikes_test.gd::test_off_the_ground_a_steel_type_or_heavy_duty_boots_keep_it_off`,
`tests/battle/toxic_spikes_test.gd::test_a_grounded_poison_type_coming_in_takes_them_away`,
`tests/battle/toxic_spikes_test.gd::test_one_with_a_status_or_immunity_is_not_poisoned_with_its_words`,
`tests/battle/toxic_spikes_test.gd::test_emergency_exit_poisoned_coming_in_leaves_once_the_poison_brings_it_to_half`

### MOV-154 Stealth Rock lays pointed stones on the foes' side, once

As the reference: "Pointed stones float in the air around the opposing
team!" (the player's: "your team!"); a second "But it failed!". It
reaches the side whatever its foes do: Protect, Dig, a doll.

- **Given** the player's Stealth Rock, **when** used, **then** the stones
  on the foe's side, none on the player's; a second time, "But it
  failed!".
- **Given** a foe in Protect, in Dig or behind a doll, **when** Stealth
  Rock is used, **then** the stones are laid.

Tests: `tests/battle/stealth_rock_test.gd::test_stealth_rock_is_laid_once_on_the_foes_side`,
`tests/battle/stealth_rock_test.gd::test_stealth_rock_is_laid_whatever_the_foe_does`

### MOV-155 Stealth Rock hurts a Pokémon coming in on its side by 1/8 times how hard Rock hits it

As the reference: 1/8 of its max HP times Rock's factor on its types,
1/32 to 1/2, at least 1; "Pointed stones dug into …!" after its HP. On
the ground or not; not with Magic Guard or Heavy-Duty Boots.

- **Given** the stones on the player's side, **when** a Normal, Steel,
  Steel and Ground, Fire, Fire and Flying type switches in, **then** it
  loses 1/8, 1/16, 1/32, 1/4, 1/2 of its HP; with 5 max HP, 1.
- **Given** a Flying type, **then** 1/4; Magic Guard or Heavy-Duty Boots,
  **then** nothing.
- **Given** the stones on the foe's side, **when** the player's switches
  in, **then** nothing; **when** a trainer's next comes in, **then** "…
  the opposing …!", its HP lost.
- **Given** Emergency Exit brought to half as it comes in, **then** its
  banner, the player asked who comes before the foe's move (RCT-081).

Tests: `tests/battle/stealth_rock_test.gd::test_one_coming_in_loses_an_eighth_times_how_hard_rock_hits_it`,
`tests/battle/stealth_rock_test.gd::test_off_the_ground_too_but_not_with_magic_guard_or_heavy_duty_boots`,
`tests/battle/stealth_rock_test.gd::test_only_one_coming_in_on_their_side_is_hurt_a_trainer_s_too`,
`tests/battle/stealth_rock_test.gd::test_emergency_exit_brought_to_half_as_it_comes_in_leaves_at_once`

### MOV-156 Sticky Web lays a sticky web on the foes' side, once

As the reference: "A sticky web has been laid out beneath the opposing
team's feet!" (the player's: "A sticky web spreads out beneath your
team's feet!"); a second "But it failed!". It reaches the side whatever
its foes do: Protect, Dig, a doll.

- **Given** the player's Sticky Web, **when** used, **then** the web on
  the foe's side, none on the player's; a second time, "But it failed!".
- **Given** a foe in Protect, in Dig or behind a doll, **when** Sticky Web
  is used, **then** the web is laid.

Tests: `tests/battle/sticky_web_test.gd::test_sticky_web_is_laid_once_on_the_foes_side`,
`tests/battle/sticky_web_test.gd::test_sticky_web_is_laid_whatever_the_foe_does`

### MOV-157 Sticky Web lowers the Speed of a grounded Pokémon coming in on its side

As the reference: "… was caught in a sticky web!", then its Speed -1,
lowered by no one: Clear Body keeps it off, Defiant answers it. Not one
off the ground (a Flying type, Levitate, an Air Balloon; an Iron Ball
holds it down), nor with Heavy-Duty Boots; Magic Guard keeps no stage.

- **Given** the web on the player's side, **when** a Plainmon switches
  in, **then** caught, then its Speed -1; the web on the foe's side,
  **then** nothing; a trainer's next coming in on its side, **then** "The
  opposing … was caught …!", its Speed -1.
- **Given** a Flying type, Levitate, an Air Balloon or Heavy-Duty Boots,
  **then** nothing; a Flying type with an Iron Ball, or Magic Guard, its
  Speed -1.
- **Given** Clear Body, **then** caught, then its banner, "… stats were
  not lowered!"; Defiant, **then** its Speed -1, its Attack +2.

Tests: `tests/battle/sticky_web_test.gd::test_one_coming_in_on_the_ground_is_caught_its_speed_lowered`,
`tests/battle/sticky_web_test.gd::test_off_the_ground_or_with_heavy_duty_boots_it_is_not_caught`,
`tests/battle/sticky_web_test.gd::test_clear_body_keeps_its_speed_and_defiant_answers_it`

### MOV-158 Rapid Spin takes the hazards off its user's side after its damage

As the reference: once its blow has landed, Spikes, Toxic Spikes, Stealth
Rock and Sticky Web on its user's side are gone, each with its words in
the order they were laid ("The spikes disappeared from around your
team's feet!"; the foe's: "the opposing team's"). Nothing else on the
side (Mist), nor the foes' hazards. Nothing when its blow lands on none
(a Ghost type, Protect) or on a doll.

- **Given** the four hazards and Mist on the player's side, the four on
  the foe's, **when** the player's Rapid Spin hits, **then** after its HP
  the four words in order, Mist kept, the foe's four kept; the foe's
  Rapid Spin, **then** "… the opposing team's …" each.
- **Given** each hazard laid by its move on the foe's side, **when** the
  foe's Rapid Spin hits, **then** its words for the foe's side.
- **Given** a Ghost type, Protect, a doll, **when** Rapid Spin is used,
  **then** the hazards kept, no words.

Tests: `tests/battle/rapid_spin_test.gd::test_it_takes_the_hazards_off_its_side_after_its_damage_each_with_its_words`,
`tests/battle/rapid_spin_test.gd::test_each_hazard_laid_by_its_move_is_taken_off_with_its_side_s_words`,
`tests/battle/rapid_spin_test.gd::test_nothing_taken_off_when_its_blow_lands_on_none_or_on_a_doll`

### MOV-159 Rapid Spin frees its user from a bind and from Leech Seed

As the reference: once its blow has landed, "… was freed from Wrap!" for
a bind; Leech Seed gone silently, nothing sapped at the end of the turn.

- **Given** the player wrapped by a faster foe, **when** its Rapid Spin
  hits, **then** "… was freed from Wrap!" after its move, no bind.
- **Given** the player seeded by a faster foe, **when** its Rapid Spin
  hits, **then** no seed, nothing sapped.

Tests: `tests/battle/rapid_spin_test.gd::test_it_frees_its_user_from_a_bind_and_leech_seed`

### MOV-160 Defog blows the hazards off each side and its target's walls away

As the reference: its stages first (its target's evasion down one), then
the hazards on each side, the player's first, each with its words in the
order they were laid, then on its targets' side Reflect, Light Screen,
Aurora Veil, Mist and Safeguard, each with its words as it ends. Its
user's side keeps its walls, Mist and Safeguard. A doll keeps its target's evasion ("But it
failed!") but not its side's walls and hazards; Mist keeps it, then is
blown away. Protect keeps it all.

- **Given** the four hazards, the three walls, Mist and Safeguard on
  each side, **when** the player's Defog is used, **then** the foe's Mist
  keeps its evasion, then the player's hazards' words, the foe's, then
  the foe's walls', Mist's and Safeguard's; the player's walls, Mist and
  Safeguard kept, the foe's side empty.
- **Given** them on the player's side, **when** the foe's Defog is used,
  **then** each one's words for the player's side, in order.
- **Given** a foe behind a doll with them on its side, **when** Defog is
  used, **then** "But it failed!", its evasion kept, its side empty.
- **Given** Protect, **when** Defog is used, **then** nothing gone.

Tests: `tests/battle/defog_test.gd::test_it_blows_the_hazards_off_each_side_and_the_walls_off_its_target_s`,
`tests/battle/defog_test.gd::test_the_foe_s_blows_the_player_s_walls_away_with_their_words`,
`tests/battle/defog_test.gd::test_a_doll_or_mist_keeps_the_evasion_but_not_the_walls`,
`tests/battle/defog_test.gd::test_nothing_blown_away_through_protect`

### MOV-161 Defog frees its user from a bind and from Leech Seed

As the reference, as Rapid Spin (MOV-159): "… was freed from Wrap!" for
a bind; Leech Seed gone silently. Its target's evasion down one.

- **Given** the player wrapped by a faster foe, **when** its Defog is
  used, **then** "… was freed from Wrap!", no bind, the foe's evasion -1.
- **Given** the player seeded by a faster foe, **when** its Defog is
  used, **then** no seed, nothing sapped.

Tests: `tests/battle/defog_test.gd::test_it_frees_its_user_from_a_bind_and_leech_seed`

### MOV-182 Defog lifts the fog first, "The fog lifted."

As the reference: after its stages, the fog (WTR-036) is gone, "The fog
lifted.", before the rest it blows away. Another weather stays.

- **Given** the fog and the hazards on the foe's side, **when** the
  player's Defog is used, **then** "The fog lifted." before the hazards'
  words, and no weather.
- **Given** rain, **when** Defog is used, **then** the rain stays, unsaid.

Tests: `tests/battle/defog_test.gd::test_it_lifts_the_fog_first_with_its_words`

Why: Better than the reference: only "The fog lifted." is said. The
reference then says its own line, Studio's 18:98, which is the
sandstorm's "The sandstorm is raging.", a wrong index.

### MOV-183 Aqua Ring wraps its user in a veil of water; used again, it fails

As the reference: "{pokemon} surrounded itself with a veil of water!";
used while its user has one, "But it failed!", the first kept. It passes
by Baton Pass (MOV-172) and is gone when its holder leaves. A trainer's
Pokémon weighs it low when it has one (TRN-034).

- **Given** the player's Pokémon, **when** it uses Aqua Ring, **then**
  "… surrounded itself with a veil of water!"; used again, "But it
  failed!".

Tests: `tests/battle/aqua_ring_test.gd::test_it_wraps_its_user_then_gives_back_a_16th_at_each_end_of_turn`,
`tests/battle/aqua_ring_test.gd::test_used_again_it_fails`

### MOV-184 Aqua Ring gives back 1/16 of its holder's max HP at each end of turn

As the reference: at least 1, × 1.3 (rounded down) with a Big Root it
can use, "Aqua Ring restored {pokemon}'s HP!". Nothing at full HP, even
under Heal Block, nor to a fainted holder; under Heal Block, "… was
prevented from healing due to Heal Block!", nothing given.

- **Given** the player's Pokémon at 1 HP, **when** it uses Aqua Ring,
  **then** at that turn's end it gets back 1/16 of its max HP, with the
  words, and again at the next.
- **Given** a Big Root, **then** 1/16 plus 30% of it.
- **Given** full HP under Heal Block, **then** nothing said; at 1 HP
  under it, its words, no HP.

Tests: `tests/battle/aqua_ring_test.gd::test_it_wraps_its_user_then_gives_back_a_16th_at_each_end_of_turn`,
`tests/battle/aqua_ring_test.gd::test_nothing_at_full_hp_heal_block_s_words_under_it`,
`tests/battle/aqua_ring_test.gd::test_a_big_root_gives_back_30_percent_more`,
`tests/battle/aqua_ring_test.gd::test_at_least_1_back`,
`tests/battle/aqua_ring_test.gd::test_a_fainted_holder_gets_nothing_back`

### MOV-185 Perish Song: every Pokémon that hears it faints at the fourth end of turn

As the reference: every Pokémon on the field, its user and its allies
too, gets a count of 4, "All Pokémon that hear the song will faint in
three turns!" once. At each end of turn, "{pokemon}'s perish count fell
to {count}!", 3, 2, 1, then 0, and it faints: nothing keeps it off
(Sturdy, a Focus Sash). A foe behind a doll hears it; one with Soundproof
not (its banner, "It doesn't affect…"), but a user with Soundproof does.
Gone when its holder leaves; passed by Baton Pass with its count left
(MOV-172), even to one with Soundproof.

- **Given** the player's Pokémon, faster, **when** it uses Perish Song,
  **then** its words once after "used", then both counts 3 at that turn's
  end, 2, 1, then 0, and both faint, each count before its HP.
- **Given** a double, **then** its user, its ally and both foes are
  counted.
- **Given** a foe with Soundproof, **then** its banner, "It doesn't
  affect…", no count for it; a user with Soundproof is counted.
- **Given** a foe behind a doll, **then** it is counted.
- **Given** a holder with Sturdy and a Focus Sash at full HP, **when** its
  count falls to 0, **then** it faints.
- **Given** the player's Pokémon counted, **when** it is switched out,
  **then** neither it nor the one coming has a count.
- **Given** both last Pokémon at 0, the player's faster, **then** the
  player's faints first and the battle is lost.

Tests: `tests/battle/perish_song_test.gd::test_every_pokemon_counts_3_2_1_0_then_faints`,
`tests/battle/perish_song_test.gd::test_in_a_double_its_user_its_ally_and_both_foes_hear_it`,
`tests/battle/perish_song_test.gd::test_a_soundproof_foe_is_spared_a_soundproof_user_not`,
`tests/battle/perish_song_test.gd::test_a_foe_behind_a_doll_hears_it`,
`tests/battle/perish_song_test.gd::test_nothing_keeps_the_faint_off`,
`tests/battle/perish_song_test.gd::test_a_switch_takes_it_away`,
`tests/battle/perish_song_test.gd::test_baton_pass_passes_its_count_even_to_a_soundproof_one`,
`tests/battle/perish_song_test.gd::test_last_against_last_the_player_s_faints_first_and_loses`

### MOV-186 Perish Song fails if one that would hear it has a count already

As the reference: its user or any Pokémon it would reach counted
already, "But it failed!", no new count, the old kept.

- **Given** the player's Pokémon counted by its own Perish Song, **when**
  it uses it again, **then** "But it failed!", its count the same.
- **Given** only the foe counted, **when** the player's Pokémon uses it,
  **then** "But it failed!", no count for the user.

Tests: `tests/battle/perish_song_test.gd::test_it_fails_if_its_user_or_another_has_a_count`

### MOV-187 Lock-On and Mind Reader: its user takes aim at its target

As the reference: "{pokemon} took aim at {target}!", its user then aiming
at that target till the end of the next turn (MOV-188). On a target its
user aims at already, "It doesn't affect…", the aim kept as it was; nor,
as any status move, a Dark type when its user has Prankster.
Gone when its user leaves; passed by Baton Pass to the one coming, at the
same target, a turn more than it had left, as the reference's (MOV-172).
Its words go by both Pokémon's sides: the player's Pokémon at its ally,
at a wild one or at a trainer's; a wild one or a trainer's at the
player's, or at its own ally.

- **Given** the player's Pokémon against a wild one, **when** it uses
  Lock-On, **then** "… took aim at the wild …!", the user aiming at it;
  Mind Reader the same.
- **Given** each pair of sides, **then** its own line of the seven.
- **Given** the user aiming at the foe already, **when** it uses Lock-On
  again, **then** "It doesn't affect…", the same aim kept.
- **Given** a user with Prankster and a Dark foe, **when** it uses
  Lock-On, **then** "It doesn't affect…", no aim.
- **Given** the user's last turn of aim, **when** it uses Baton Pass,
  **then** the one coming aims at the same foe through the next turn.

Tests: `tests/battle/lock_on_test.gd::test_it_takes_aim_then_its_moves_on_its_target_cannot_miss_the_next_turn`,
`tests/battle/lock_on_test.gd::test_mind_reader_takes_aim_too`,
`tests/battle/lock_on_test.gd::test_its_words_by_both_pokemon_s_sides`,
`tests/battle/lock_on_test.gd::test_on_a_target_it_aims_at_already_it_does_not_affect_it`,
`tests/battle/lock_on_test.gd::test_a_prankster_s_does_not_affect_a_dark_type`,
`tests/battle/lock_on_test.gd::test_baton_pass_passes_it_a_turn_more`,
`tests/battle/laser_focus_test.gd::test_baton_pass_passes_it_anew`

Why: Better than the reference: the reference picks its line by the
target's side and then the user's alone, landing on wrong lines (a
trainer's Pokémon aiming at the player's says Magnet Rise's "…levitated
with electromagnetism!"); Studio's seven lines are laid out by both
sides, as the reference reads two Pokémon's lines elsewhere. And a
Prankster's does not affect a Dark type, as any status move: the
reference's Lock-On replaces its whole immunity test, losing the
Prankster rule it keeps for every other status move; Poképédia (Farceur)
says a Dark type is immune to the status moves Prankster hastens.

### MOV-188 A move on the target its user aims at cannot miss

As the reference: till the end of the next turn, every move of the user
on that target reaches it whatever its accuracy, the evasion's or the
weather's (`chance_of_hit()` is -1). A one-hit KO move cannot miss
either, but still fails on a higher level.

- **Given** the user aiming at the foe, **when** it uses a move of 1 in
  100, **then** it hits; at that turn's end, the aim is gone.
- **Given** a double, the user aiming at one foe, **then** a move on the
  other may miss.
- **Given** the user aiming at the foe, **then** Guillotine cannot miss
  a foe of its level, and still fails on one a level higher.

Tests: `tests/battle/lock_on_test.gd::test_it_takes_aim_then_its_moves_on_its_target_cannot_miss_the_next_turn`,
`tests/battle/lock_on_test.gd::test_only_its_target_is_reached_for_sure`,
`tests/battle/lock_on_test.gd::test_a_one_hit_ko_move_cannot_miss_but_never_on_a_higher_level`

Why: Better than the reference: a one-hit KO move aimed fails on a
higher level, as the main games. Poképédia says such a move always fails
on a higher level, and fandom puts the level's condition apart from the
accuracy Lock-On gets around; the reference lets it hit.


### MOV-189 Laser Focus: its user's moves are critical hits till the end of the next turn

As the reference: "{pokemon} is getting pumped!", then every move of its
user is a critical hit, each blow of a multi-hit move too, till the end
of the next turn, unless one is kept off (Shell Armor). Used again, it
focuses anew. Only its holder's moves: a foe's on it are not. Gone when
its holder leaves; passed by Baton Pass, its two turns anew, as the
reference's (MOV-172).

- **Given** the player's Pokémon, **when** it uses Laser Focus, **then**
  its words after "used", and the next turn both blows of Double Kick are
  critical hits; the turn after, none.
- **Given** a wild foe, **when** it uses it, **then** its wild words; its
  Tackle then a critical hit, the player's focus not making the foe's.
- **Given** a foe with Shell Armor, **then** no critical hit.
- **Given** its last turn of focus, **when** its holder uses Baton Pass,
  **then** the one coming is focused through the next turn.

Tests: `tests/battle/laser_focus_test.gd::test_it_focuses_then_the_next_turn_s_moves_are_critical_hits`,
`tests/battle/laser_focus_test.gd::test_a_foe_s_words_and_its_holder_s_moves_only`,
`tests/battle/laser_focus_test.gd::test_shell_armor_keeps_it_off`,
`tests/battle/laser_focus_test.gd::test_baton_pass_passes_it_anew`

### MOV-190 Curse from a Ghost type: its user cuts half its HP, its target loses a quarter at each end of turn

As the reference, from a user of the Ghost type as it is then: it fails,
"But it failed!", its HP kept, when its targets are all cursed already.
Else its user loses half its max HP (one at least), fainting of it if it
has no more, and curses each target, "{pokemon} cut its own HP and put a
curse on {target}!", past a doll (Substitute); its words go by both
Pokémon's sides, as Lock-On's (MOV-187). As any status move, it doesn't
affect a Dark type when its user has Prankster. At each end of turn,
"{pokemon} is afflicted by the curse!" and the cursed one loses a quarter
of its max HP (one at least), unless it has Magic Guard. Gone when it
leaves; passed by Baton Pass to the one coming, as the reference's
(MOV-172).

- **Given** the player's Ghost type against a wild one, **when** it uses
  Curse, **then** it loses half its HP, then "… put a curse on the wild
  …!", and the foe loses a quarter at that turn's end, "The wild … is
  afflicted by the curse!", and again the next.
- **Given** a trainer's Ghost type, **when** it uses Curse on the
  player's, **then** "The opposing … put a curse on …!" and "… is
  afflicted by the curse!".
- **Given** the foe cursed already, **then** "But it failed!", the
  user's HP kept.
- **Given** a user of 1 max HP, **then** it faints of it, the foe cursed
  all the same.
- **Given** a cursed foe of 3 max HP, **then** it loses 1.
- **Given** a foe with Magic Guard, **then** cursed, but it loses nothing.
- **Given** a foe behind a doll, **then** cursed all the same.
- **Given** a user with Prankster and a Dark foe, **then** "It doesn't
  affect…", nothing lost.
- **Given** a cursed Pokémon, **when** it uses Baton Pass, **then** the
  one coming is cursed and loses a quarter at that turn's end.

Tests: `tests/battle/curse_test.gd::test_a_ghost_cuts_half_its_hp_and_curses_a_quarter_each_turn_end`,
`tests/battle/curse_test.gd::test_a_trainer_s_ghost_curses_the_player_s`,
`tests/battle/curse_test.gd::test_it_fails_on_a_cursed_target_its_user_keeping_its_hp`,
`tests/battle/curse_test.gd::test_its_user_fainting_of_it_curses_all_the_same_one_hp_at_least`,
`tests/battle/curse_test.gd::test_a_quarter_is_one_hp_at_least`,
`tests/battle/curse_test.gd::test_magic_guard_keeps_the_curse_s_hurt_off`,
`tests/battle/curse_test.gd::test_a_doll_does_not_keep_it_off`,
`tests/battle/curse_test.gd::test_a_prankster_ghost_s_does_not_affect_a_dark_type`,
`tests/battle/curse_test.gd::test_baton_pass_passes_it`

Why: Better than the reference: the reference picks its line by the
target's side alone, so a wild one's or a trainer's Curse on the
player's Pokémon says the player's line, "… cut its own HP…" without
"The wild" or "The opposing"; Studio's seven lines are laid out by both
sides, as Lock-On's.

### MOV-191 Curse from another type: its user's Speed falls, its Attack and Defense rise

As the reference, from a user not of the Ghost type: its Speed falls a
stage, then its Attack and its Defense rise one each, their words in
that order; whatever its target does, nothing keeps it off (a Prankster's
on a Dark type neither), nor is the target touched.

- **Given** the player's Normal type with Prankster against a Dark one,
  **when** it uses Curse, **then** Speed, Attack, Defense words in that
  order, its stages -1, +1, +1, its HP kept, the foe not cursed.

Tests: `tests/battle/curse_test.gd::test_another_type_s_speed_falls_then_its_attack_and_defense_rise_whatever_its_target`

### MOV-192 Magnet Rise: its user floats five turns, Ground moves not affecting it

As the reference: "{pokemon} levitated with electromagnetism!", then its
user floats till the end of the fifth turn, the one it came included: a
Ground move but a status one doesn't affect it, "It doesn't affect…",
nor do the hazards on the ground; Thousand Arrows reaches it. Held down
afterwards (an Iron Ball given), it is on the ground again. At its end,
"{pokemon}'s electromagnetism wore off!". It fails, "But it failed!",
under Gravity or on a user floating already, rooted (Ingrain), smacked
down, or holding an Iron Ball that works (not under Klutz). Gone when its
holder leaves; passed by Baton Pass, its five turns anew, as the
reference's (MOV-172).

- **Given** the player's Pokémon, **when** it uses Magnet Rise, **then**
  its words, and the foe's Earthquake doesn't affect it for five turns;
  at the fifth turn's end, its end words, and Earthquake hits.
- **Given** a wild one, **when** it uses it, **then** its wild words.
- **Given** a user floating, rooted, smacked down, holding an Iron Ball,
  or under Gravity, **then** "But it failed!".
- **Given** a user of Klutz holding an Iron Ball, **then** it floats.
- **Given** a floating one given an Iron Ball, **then** Earthquake hits.
- **Given** a floating one, **then** Sand Attack lowers its accuracy.
- **Given** its last turn of float, **when** its holder uses Baton Pass,
  **then** the one coming floats five turns anew.

Tests: `tests/battle/magnet_rise_test.gd::test_it_floats_five_turns_ground_moves_not_affecting_it`,
`tests/battle/magnet_rise_test.gd::test_a_wild_one_s_words`,
`tests/battle/magnet_rise_test.gd::test_it_fails_on_a_user_held_down_or_under_gravity`,
`tests/battle/magnet_rise_test.gd::test_an_iron_ball_that_works_not_lets_it_float`,
`tests/battle/magnet_rise_test.gd::test_held_down_after_it_floats_a_ground_move_hits`,
`tests/battle/magnet_rise_test.gd::test_a_ground_status_move_still_affects_it`,
`tests/battle/magnet_rise_test.gd::test_baton_pass_passes_it_anew`

### MOV-193 Smack Down and Thousand Arrows bring a floating one down

As the reference: a Pokémon floating of Magnet Rise hit by Smack Down or
Thousand Arrows falls: "{pokemon}'s electromagnetism wore off!", then
"{pokemon} fell straight down!", grounded from then on (MOV-044).

- **Given** a floating Pokémon, **when** Smack Down or Thousand Arrows
  hits it, **then** its end words, then "… fell straight down!", no
  float left, on the ground.

Tests: `tests/battle/magnet_rise_test.gd::test_smack_down_and_thousand_arrows_bring_it_down_its_float_ended_first`

### MOV-194 Sky Drop carries its target up on its first turn

As the reference: its first turn, with no accuracy nor protection read,
"{pokemon} took {target} into the sky!", its words by both Pokémon's
sides (Why below); its user and its target are then both out of reach,
the moves reaching a Pokémon flying (Gust, Thunder…) reaching them. The
target's moves fail, "But it failed!" after its "used", and it can
neither switch out nor run, "{pokemon} can't escape!". It fails, "But it
failed!", on a target of its user's side, out of reach, behind a doll
(Infiltrator or not) or of 200 kg or more. Smack Down brings neither of
the two down.

- **Given** the player's Pokémon against a wild one, **when** it uses
  Sky Drop, **then** "… took the wild … into the sky!", both out of
  reach, and the foe's Tackle fails after its "used".
- **Given** a trainer's Pokémon carrying the player's, **then** "The
  opposing … took … into the sky!", and the carried one can't escape.
- **Given** its own side, a target out of reach, of 200 kg, **then** it
  can't be carried; 199.9 kg can; behind a doll, "But it failed!".
- **Given** a Flying carrier and a Flying target, **when** Smack Down
  hits both, **then** neither is grounded.

Tests: `tests/battle/sky_drop_test.gd::test_it_carries_its_target_up_then_frees_and_hits_it_the_next_turn`,
`tests/battle/sky_drop_test.gd::test_a_trainer_s_carries_the_player_s_which_can_t_escape`,
`tests/battle/sky_drop_test.gd::test_it_fails_on_its_own_side_out_of_reach_a_doll_or_200_kg`,
`tests/battle/sky_drop_test.gd::test_smack_down_leaves_its_carrier_and_its_target_up`

Why: Better than the reference: the reference reads its words one line
before Studio's seven (on the last of Bestow's), so every pair of sides
says another's line; Studio's seven lines are laid out by both sides, as
Lock-On's and Curse's.

### MOV-195 Sky Drop's second turn frees and hits the one it carries

As the reference: the next turn, on the one it carries only, "{pokemon}
was freed from the Sky Drop!", then its blow; a Flying type or one with
Levitate is carried all the same but not affected, "It doesn't
affect…", then free. Its blow never sets Emergency Exit off.

- **Given** the carried foe, **when** the second turn comes, **then** its
  words, then its HP lost, neither out of reach any more.
- **Given** another in its target's place, **then** nothing hit.
- **Given** a Flying foe or one with Levitate, **then** "It doesn't
  affect…", no words of freeing, no HP lost, free.
- **Given** a foe with Emergency Exit brought to half, **then** it stays.

Tests: `tests/battle/sky_drop_test.gd::test_it_carries_its_target_up_then_frees_and_hits_it_the_next_turn`,
`tests/battle/sky_drop_test.gd::test_its_second_turn_hits_only_the_one_it_carries`,
`tests/battle/sky_drop_test.gd::test_a_flying_type_or_levitate_is_carried_but_not_affected`,
`tests/battle/sky_drop_test.gd::test_emergency_exit_is_not_set_off_by_it`

### MOV-196 Sky Drop dropped on the way

As the reference: its carrier asleep or frozen by the end of the first
turn, or one of the two fainting of what is not the carrier's blow
(`on_battler_fainted()`), drops it: "{pokemon} kept going and crashed!"
for each one still standing, said before "fainted", the charge over and
the target free. Stopped on its second turn (asleep, flinched…), the
target is free, unsaid.

- **Given** a wild foe carried, **when** the carrier faints, **then**
  "The wild … kept going and crashed!" before "fainted", the foe free.
- **Given** a wild foe carried, **when** it faints, **then** "… kept
  going and crashed!" for the carrier, its charge over.
- **Given** the carrier asleep, or frozen, **when** the turn ends,
  **then** both words, both free; awake, nothing.

Tests: `tests/battle/sky_drop_test.gd::test_its_carrier_fainting_drops_its_target`,
`tests/battle/sky_drop_test.gd::test_its_target_fainting_ends_its_charge`,
`tests/battle/sky_drop_test.gd::test_asleep_or_frozen_by_the_turn_s_end_its_carrier_drops_its_target`

### MOV-197 Transform makes its user a copy of its target

As the reference: its user's picture becomes its target's (its form,
shininess and weight with it), then "{pokemon} transformed into
{target}!", its words by both Pokémon's sides. It takes its target's
ability (one suppressed by Gastro Acid too), types (a typeless target's:
Normal; a type added after them stays its user's own), stats but HP,
their stages but accuracy's and evasion's, gender and moves, each with 5
PP at most 5. Its name, level, HP, status and held item stay its own; a
move only its target's species may use (Hyperspace Fury) works, an item
only its target's species keeps (Griseous Orb) can't be taken, and its
cry, once the screen shows the copy, is its target's. A form change of
the copy (a copied Schooling, Battle Bond) is the copy's, its own form
kept, and a copied ability reading its form (As One) reads the copy's.

- **Given** the player's level 50 Pokémon against a level 30 wild
  Grass type with Overgrow, Attack +2 and Accuracy +1, **when** it uses
  Transform, **then** "… transformed into the wild …!" after "used", a
  Grass type with Overgrow, the foe's stats and stages but Accuracy's,
  Water Gun and Growl at 5 of 5 PP, its own name, level and max HP.
- **Given** a trainer's Pokémon, **when** it copies the player's,
  **then** "The opposing … transformed into …!".
- **Given** a typeless target, its user's type added (Ghost), **then**
  Normal and Ghost; a target's added type is not taken.
- **Given** a target under Gastro Acid, **then** its ability is taken.
- **Given** Water Gun as the target's species' own move, **then** the
  copy's Water Gun works; an item its species keeps can't be taken; its
  cry is the target's.
- **Given** a male user and a female target, **then** the copy is female:
  the foe's Attract on it fails.
- **Given** a target in another form in the battle (Schooling), **then**
  that form's picture, its moves of that form only working, its cry.
- **Given** a copy schooled with Schooling, **when** its HP falls under
  a quarter, **then** the copy goes solo, its own form kept; Battle Bond
  and As One read the copy's form.
- **Given** the copy's picture event, **when** the screen shows it later,
  **then** the copy's picture as it was then, its doll's if it has one
  and its own move does not show it; a doll's own picture is the copy's.

Tests: `tests/battle/transform_test.gd::test_it_copies_its_target_but_its_name_level_and_hp`,
`tests/battle/transform_test.gd::test_its_words_go_by_both_sides`,
`tests/battle/transform_test.gd::test_a_typeless_target_gives_normal_and_an_added_type_stays_its_own`,
`tests/battle/transform_test.gd::test_it_copies_a_suppressed_ability_as_its_own`,
`tests/battle/transform_test.gd::test_it_takes_its_target_s_gender`,
`tests/battle/transform_test.gd::test_the_screen_reads_the_look_an_event_kept`,
`tests/battle/transform_test.gd::test_a_doll_s_own_picture_is_the_copy_s`,
`tests/battle/transform_test.gd::test_its_species_moves_items_and_cry_are_its_target_s`,
`tests/battle/transform_test.gd::test_it_copies_its_target_s_form_as_it_is_in_the_battle`,
`tests/battle/transform_test.gd::test_a_copy_s_picture_shows_its_doll_unless_its_own_move_shows_it`,
`tests/battle/transform_test.gd::test_a_copied_form_change_is_the_copy_s_its_own_form_kept`,
`tests/battle/transform_test.gd::test_copied_battle_bond_and_as_one_read_the_copy_s_form`

### MOV-198 Transform fails from a copy, and on a target behind a doll

As the reference: from a user transformed already, "But it failed!"
after its "used". A target behind a doll (Substitute) is left out,
Infiltrator or not, unsaid: nothing more after "used".

- **Given** a user that copied a Transform user, **when** it uses the
  copied Transform, **then** "But it failed!" after "used". The foe's own
  Transform on the copy copies the copy: its own looks.
- **Given** a foe behind a doll, **when** Transform is used on it, with
  Infiltrator or not, **then** nothing after "used", no copy.

Tests: `tests/battle/transform_test.gd::test_it_fails_from_a_user_transformed_already`,
`tests/battle/transform_test.gd::test_a_target_behind_a_doll_is_not_copied_infiltrator_or_not`

### MOV-199 A copy is its own self again leaving the field, fainting or after the battle

As the reference: switched out or fainted, its types, ability, stats and
moves are its own again, unsaid, and its own picture is kept for its
next time out. Its own moves' PP go back to its Pokémon after the
battle, not the copy's. A level gained while transformed keeps the
copied stats till then; a move learnt goes to its own moves.

- **Given** a copy with a type added (Ghost), **when** it switches out,
  **then** its own types without it, ability, stats and moves, its own
  picture after its recall.
- **Given** a copy with a type added, **when** it faints, **then** its
  own types without it, and its own ability again.
- **Given** one not transformed, **when** it switches out, **then** no
  picture change.
- **Given** a copy that used the copied Tackle, its own Tackle used
  once, **when** the battle writes back, **then** its own PP.
- **Given** a copy, **when** it gains a level or learns a move, **then**
  the copied stats and moves stay; its own self back has them.

Tests: `tests/battle/transform_test.gd::test_leaving_the_field_gives_its_own_self_back`,
`tests/battle/transform_test.gd::test_fainting_gives_its_own_self_back`,
`tests/battle/transform_test.gd::test_one_not_transformed_leaves_with_no_picture_change`,
`tests/battle/transform_test.gd::test_the_battle_writes_back_its_own_moves_pp`,
`tests/battle/transform_test.gd::test_a_level_or_a_move_learnt_while_transformed_keeps_the_copy`

### MOV-162 Court Change swaps the effects on the two sides, then its words

As the reference: the effects on the player's side go to the foe's and
the foe's to the player's, in their order, then "… swapped the battle
effects affecting each side of the field!", said even with none to swap.

- **Given** Spikes, Toxic Spikes and Reflect on the player's side,
  Stealth Rock, Sticky Web, Mist and a rainbow on the foe's, **when** the
  player's Court Change is used, **then** its words after "used", the
  foe's four on the player's side, the player's three on the foe's, in
  their order, each knowing its new side.
- **Given** nothing on either side, **when** the foe's Court Change is
  used, **then** "The opposing … swapped …".

Tests: `tests/battle/court_change_test.gd::test_it_swaps_the_effects_on_the_two_sides_each_taking_its_new_one`

### MOV-163 Each effect Court Change swaps guards and speaks for its new side

Each effect swapped takes its new side: whom it guards, its words.

- **Given** the foe's Mist swapped to the player's side, **when** the foe
  lowers the player's accuracy, **then** "… is protected by the mist!",
  no stage lost.
- **Given** the player's Reflect swapped to the foe's side, **then** it
  weakens the player's physical moves on the foe, not the foe's.
- **Given** the foe's Stealth Rock swapped to the player's side, **when**
  the player's Rapid Spin lands, **then** its words for the player's
  side.

Tests: `tests/battle/court_change_test.gd::test_each_effect_swapped_guards_and_speaks_for_its_new_side`

Why: Better than the reference: as the main games, where Court Change
swaps the effects on either side of the field; the reference's keeps each
one's old side, a Reflect taken across guarding no one and its words
naming the other team.

### MOV-164 Tidy Up frees each Pokémon on the field and takes the hazards off each side

As the reference: its stages first (its user's Attack and Speed up one),
then for each Pokémon on the field, the player's first, a bind ("… was
freed from Wrap!") and Leech Seed (silently) taken away, then the hazards
on its side, each with its words. Walls and Mist kept.

- **Given** the player wrapped by a faster foe, Spikes and Mist on the
  player's side, Stealth Rock and Reflect on the foe's, **when** the
  player's Tidy Up is used, **then** its Attack and Speed +1, "… was freed
  from Wrap!", the spikes' words, then the foe's side's stones'; Mist and
  Reflect kept.
- **Given** the foe wrapped and the player seeded, **when** the player's
  Tidy Up is used, **then** "The opposing … was freed …", no seed, nothing
  sapped.

Tests: `tests/battle/tidy_up_test.gd::test_its_stages_then_its_user_freed_its_side_then_the_foe_s`,
`tests/battle/tidy_up_test.gd::test_it_frees_the_foe_too_and_takes_its_user_s_seed`

### MOV-165 Tidy Up takes every doll away, silently

As the reference: each Pokémon on the field loses its doll, no words, its
own picture back.

- **Given** a doll on each side, **when** the player's Tidy Up is used,
  **then** none left, no "… substitute faded!", each one's last picture
  its own.

Tests: `tests/battle/tidy_up_test.gd::test_it_takes_every_doll_away_silently_each_picture_back`

### MOV-178 Safeguard guards its user's side for 5 turns, its words as it comes and ends

As the reference: "Your team cloaked itself in a mystical veil!" (the
foe's: "The opposing team…"), for 5 turns counting the one it came,
"Your team is no longer protected by Safeguard!" as it ends. Used again
while it is up: "But it failed!". Defog blows it away on its targets'
side (MOV-160); Court Change takes it across, guarding its new side
(MOV-162). A trainer's Pokémon weighs it low when its side has it
(TRN-034).

- **Given** the player's Safeguard, **when** the foe's Confuse Ray comes
  each turn, **then** "Your team cloaked itself in a mystical veil!",
  then each turn "… is protected by Safeguard!", and at the fifth turn's
  end "Your team is no longer protected by Safeguard!".
- **Given** the foe's Safeguard up, **when** it is used again, **then**
  "But it failed!", the first kept.
- **Given** the foe's Safeguard, **when** the player's Court Change is
  used, **then** it guards the player's side.

Tests: `tests/battle/safeguard_test.gd::test_it_guards_its_user_s_side_for_5_turns_then_ends_with_its_words`,
`tests/battle/safeguard_test.gd::test_a_foe_s_raised_with_its_words_and_again_while_up_it_fails`,
`tests/battle/safeguard_test.gd::test_court_change_takes_it_across_guarding_its_new_side`

### MOV-179 Safeguard keeps every status and confusion off its side, but one's own

As the reference: a status or confusion given to a Pokémon on its side
by a foe, an ally or no one (Toxic Spikes, Baton Pass's confusion, a
rampage stopped at its last turn) is kept off, "{pokemon} is protected by
Safeguard!" for a status move or none, unsaid for a damaging move's (as
the terrains', WTR-026). What a Pokémon gives itself goes through: Rest,
a rampage's confusion at its end. A flinch goes through.

- **Given** Safeguard on the player's side, **when** a burn is given to
  its Pokémon by a foe, an ally or no one, **then** "… is protected by
  Safeguard!", no burn; given by itself, confusion goes through.
- **Given** Safeguard on the player's side, **when** the foe's Fire Fang
  (its burn and its flinch sure) hits first, **then** no burn, nothing
  said of it, and the player's Pokémon flinches.
- **Given** Safeguard on the player's side, **when** its Rest is used,
  or its Outrage ends, **then** asleep, confused.

Tests: `tests/battle/safeguard_test.gd::test_a_foe_s_an_ally_s_or_no_one_s_status_is_kept_off_its_own_is_not`,
`tests/battle/safeguard_test.gd::test_a_damaging_move_s_status_is_kept_off_unsaid_a_flinch_goes_through`,
`tests/battle/safeguard_test.gd::test_rest_and_a_rampage_s_fatigue_go_through`

Why: Better than the reference: a flinch goes through, as the main
games. Poképédia's Safeguard (Rune Protect) keeps off the major
statuses, the Pokémon fandom wiki's the five status conditions (Status
condition), neither a flinch; the reference's keeps it off.

Kept as the reference, no wiki saying otherwise: Baton Pass's confusion
is kept off the one coming in (Poképédia's Baton Pass only says it
passes confusion); a rampage stopped at its last turn, its confusion
given by no one, is kept off, at its end, given by its user, goes
through (Poképédia's Outrage and the fandom wiki's say nothing of
Safeguard).

### MOV-180 Yawn fails on a side under Safeguard; a drowsiness from before still puts to sleep

As the reference: Yawn on a target whose side has Safeguard: "But it
failed!". A Pokémon drowsy before Safeguard came still falls asleep when
its drowsiness is due; any other sleep is kept off. An Infiltrator's Yawn
goes through. Poképédia's Safeguard (Rune Protect) says the same of a
Yawn used before it.

- **Given** Safeguard on the foe's side, **when** the player's Yawn is
  used, **then** "But it failed!", no drowsiness; with Infiltrator, the
  foe grows drowsy.
- **Given** the player's Yawn, then the foe's Safeguard, **when** the next
  turn ends, **then** the foe falls asleep.

Tests: `tests/battle/safeguard_test.gd::test_yawn_fails_on_its_target_s_side_but_an_infiltrator_s`,
`tests/battle/safeguard_test.gd::test_yawn_s_sleep_once_due_goes_through_other_sleep_does_not`,
`tests/battle/safeguard_test.gd::test_yawn_before_it_still_puts_its_target_to_sleep`

Why: Better than the reference: an Infiltrator's Yawn goes past
Safeguard, as Poképédia's (Infiltration) and the Pokémon fandom wiki's
(Infiltrator) Infiltrator ignores Safeguard; the reference's Yawn fails
there all the same.

### MOV-181 An Infiltrator goes past Safeguard, its banner shown

As the reference: a status given by a Pokémon with Infiltrator goes past
Safeguard, the Infiltrator's banner shown, nothing more said.

- **Given** Safeguard on the foe's side, **when** the player's Pokémon
  with Infiltrator burns the foe, **then** its banner, and the burn.

Tests: `tests/battle/safeguard_test.gd::test_an_infiltrator_goes_past_it_its_banner_shown`

### MOV-166 Gastro Acid suppresses its target's ability until it leaves the field

As the reference: each target takes the effect `ability_suppressed`,
"{pokemon}'s Ability was suppressed!"; while it holds, its ability reads
none (`ability` of `battler.gd`), so its ability's effect and every
direct read (Levitate's grounding, Magic Guard's) go without it; its
Pokémon's own stays. It leaves without its ability acting; once off the
field, its ability is back.

- **Given** a foe with Speed Boost, **when** the player's Gastro Acid
  hits, **then** "The opposing …'s Ability was suppressed!", its ability
  none, its own Speed Boost, its Speed no longer raised.
- **Given** the player with Levitate, then with Magic Guard, **when** a
  faster foe's Gastro Acid hits, **then** it is grounded, it has no
  ability effect, it is hurt indirectly.
- **Given** the player suppressed, **when** it leaves and comes back,
  **then** its Levitate back.
- **Given** the player with Regenerator, then with Natural Cure, hurt and
  paralysed, **when** it leaves suppressed, **then** neither healed nor
  cured; not suppressed, it is.
- **Given** the player suppressed, **when** it Mega Evolves, **then** its
  ability still none, its Mega one its own; once it left and came back,
  its Mega ability.

Tests: `tests/battle/gastro_acid_test.gd::test_its_target_s_ability_is_suppressed_with_its_words`,
`tests/battle/gastro_acid_test.gd::test_every_direct_read_goes_without_it`,
`tests/battle/gastro_acid_test.gd::test_its_ability_is_back_once_it_left_the_field`,
`tests/battle/gastro_acid_test.gd::test_suppressed_its_ability_does_not_act_as_it_leaves`,
`tests/battle/mega_test.gd::test_suppressed_it_mega_evolves_still_without_and_has_its_mega_ability_back_after`

### MOV-167 Gastro Acid does not affect one already suppressed nor an unchangeable ability

As the reference: "It doesn't affect {pokemon}…" on a target already
suppressed, or holding one of `UNCHANGEABLE` of `battle_abilities.gd`
(Schooling, Multitype, Stance Change…), or a Dark type for a Prankster's.

- **Given** the foe suppressed, **when** Gastro Acid hits it again,
  **then** it does not affect it, nothing said of its ability.
- **Given** a foe with Schooling, **when** Gastro Acid is used, **then**
  it does not affect it, its Schooling kept.
- **Given** a Prankster's Gastro Acid, **when** it is used on a Dark
  type, **then** it does not affect it.

Tests: `tests/battle/gastro_acid_test.gd::test_not_on_one_already_suppressed_nor_on_an_unchangeable_ability`

### MOV-168 Embargo stops its target's item working for 5 turns, its own words as it ends

As the reference: "{pokemon} can't use items anymore!"; while it holds,
its held item works not (`active_item()` of `battler.gd`), its effect nor
a direct read; it still holds it. On its fifth turn's end, "{pokemon} can
use items again!". Gone once it leaves the field. "But it failed!" on one
already under it, its count not started again.

- **Given** a foe holding Leftovers, **when** the player's Embargo hits,
  **then** "The opposing … can't use items anymore!", its Leftovers heal
  it not; at its fifth turn's end, "The opposing … can use items again!",
  and they heal it the next.
- **Given** the foe under Embargo, **when** Embargo is used on it again,
  **then** "But it failed!".
- **Given** the player's Pokémon under Embargo, **when** it is switched
  out and back, **then** its item works again.

Tests: `tests/battle/embargo_test.gd::test_its_target_s_item_works_not_for_5_turns_with_its_words`,
`tests/battle/embargo_test.gd::test_it_fails_on_one_already_under_it`,
`tests/battle/embargo_test.gd::test_it_is_gone_as_its_holder_leaves_the_field`

### MOV-169 No item of the bag is used on a Pokémon under Embargo, by the player nor the AI

As the reference, the player's: "{pokemon} can't use items anymore!",
the item kept in the bag; the party screen says it too.

Why: Better than the reference: its AI still uses a healing item on a
Pokémon under Embargo; the main games let no trainer use an item on it.

- **Given** the player's Pokémon under Embargo, **when** the player uses
  a Potion on it, **then** "… can't use items anymore!", the Potion still
  in the bag.
- **Given** a foe under Embargo whose trainer holds an X Attack and a
  Potion, **when** the AI chooses, **then** it uses neither.

Tests: `tests/battle/embargo_test.gd::test_no_item_of_the_bag_is_used_on_it`,
`tests/battle/battle_ai_test.gd::test_no_item_on_one_under_embargo`,
`tests/party/party_screen_test.gd::test_the_battle_item_mode_notes_who_can_take_it_says_a_refusal_and_asks_the_move`

### MOV-170 Magic Room stops every held item working for 5 turns, its words as it comes and ends

As the reference: once per use, whatever its targets (past Protect, one
room in a double), "It created a bizarre area in which Pokémon's held
items lose their effects!"; while it is on the field, every battler's
held item works not (`active_item()` of `battler.gd`), its effect nor a
direct read; each still holds its own, and the bag's items still work.
On its fifth turn's end, "Magic Room wore off, and held items' effects
returned to normal!".

- **Given** both sides holding Leftovers, **when** the player's Magic
  Room is used, **then** its words, neither heals; at its fifth turn's
  end its ending words once, and both heal the next.
- **Given** a Pokémon holding Air Balloon, **when** Magic Room is on,
  **then** it is grounded.
- **Given** the player's two Pokémon using Magic Room in a double against
  two Protects, **when** the turn is played, **then** the first makes the
  room and the second ends it.
- **Given** Magic Room on, **when** the player chooses a Potion, **then**
  it is not refused.

Tests: `tests/battle/magic_room_test.gd::test_every_item_works_not_for_5_turns_with_its_words`,
`tests/battle/magic_room_test.gd::test_a_direct_read_goes_without_it_and_one_ended_holds_back_no_more`,
`tests/battle/magic_room_test.gd::test_one_use_in_a_double_makes_one_room_past_a_protect`,
`tests/battle/magic_room_test.gd::test_the_bag_s_items_still_work_under_it`

### MOV-171 Magic Room used while it is on ends it

As the reference: "Magic Room wore off, and held items' effects returned
to normal!", and not its starting words; used again, it comes back.

- **Given** Magic Room on, **when** it is used again, **then** its ending
  words once, every item works again.

Tests: `tests/battle/magic_room_test.gd::test_used_again_it_ends_with_its_ending_words_only`

## Weather and terrain moves

### MOV-060 A weather move starts its weather for 5 turns, counting its own, and its end is said once

- **Given** Rain Dance, **when** it is used, **then** "It started to
  rain!"; four turns later, its end.

Tests: `tests/battle/procedure_weather_test.gd::test_rain_dance_starts_the_rain_for_5_turns_counting_its_own`

### MOV-061 A sandstorm or hail rages at each end of turn but its last; rain and sun never do

See WTR-006.

### MOV-062 The same weather again fails, its turns kept; another takes its place with its own words only

- **Given** rain, **when** Hail is used, **then** "It started to hail!",
  no end of the rain said.

Tests: `tests/battle/procedure_weather_test.gd::test_the_same_weather_again_fails_its_turns_kept`,
`tests/battle/procedure_weather_test.gd::test_another_weather_takes_its_place_with_its_own_words_only`

### MOV-063 A weather's rock makes it last 8 turns

Another weather's rock does nothing.

- **Given** a Damp Rock held, **when** Rain Dance is used, **then** 8
  turns; a Heat Rock, 5.

Tests: `tests/battle/procedure_weather_test.gd::test_its_rock_makes_a_weather_last_8_turns`

### MOV-064 A terrain lasts 5 turns, 8 with a Terrain Extender, each with its words

Another terrain ends the one before, said, then starts.

- **Given** Grassy Terrain, **when** Misty Terrain is used, **then** the
  grass's end, then the mist's start.

Tests: `tests/battle/procedure_weather_test.gd::test_electric_terrain_lasts_5_turns_even_on_a_foe_it_cannot_hurt`,
`tests/battle/procedure_weather_test.gd::test_each_terrain_has_its_words`,
`tests/battle/procedure_weather_test.gd::test_another_terrain_ends_the_one_before_then_starts`,
`tests/battle/procedure_weather_test.gd::test_a_terrain_extender_makes_a_terrain_last_8_turns`

### MOV-065 The same terrain again fails, said

- **Given** Psychic Terrain, **when** it is used again, **then** "But it
  failed!", its turns kept.

Tests: `tests/battle/procedure_weather_test.gd::test_the_same_terrain_again_fails_said`

Why: the reference says nothing and counts the move a success.

### MOV-066 Moonlight gives back by the weather: a half, two thirds in the sun, a quarter in another

At full HP it fails as Recover does. The shares are the `battle`
config's.

- **Given** harsh sunlight, **when** Moonlight is used, **then** two
  thirds of the max HP.

Tests: `tests/battle/procedure_weather_test.gd::test_moonlight_gives_back_by_the_weather`,
`tests/battle/procedure_weather_test.gd::test_moonlight_s_parts_from_the_config`,
`tests/battle/procedure_weather_test.gd::test_morning_sun_at_full_hp_fails_as_recover`

### MOV-067 A Pledge alone is a plain special move of 80

- **Given** Fire Pledge in a single battle, **when** it is used, **then**
  the damage of a plain move.

Tests: `tests/battle/procedure_weather_test.gd::test_a_pledge_alone_is_a_plain_special_move_of_80`

### MOV-470 Snowscape brings snow for 5 turns, 8 with an Icy Rock

As the other weather moves: on snow already, "But it failed!", its turns
kept.

- **Given** an Icy Rock held, **when** Snowscape is used, **then** "It
  started to snow!" and 7 turns left at the turn's end.

Tests: `tests/battle/snow_test.gd::test_snowscape_brings_5_turns_of_snow_8_with_an_icy_rock_and_fails_on_snow`

### MOV-471 Chilly Reception brings snow, then its user leaves

5 turns, 8 with an Icy Rock; its user then leaves as U-turn's (MOV-068),
even held. Snow on already keeps its turns and a primal weather says its
refusal: its user leaves all the same. With no one to come, it only
brings snow. The AI weighs it as a weather move, low only when it would
do nothing: snow that would not start and no one to come.

- **Given** snow of 3 turns and a foe with Shadow Tag, **when** Chilly
  Reception is used, **then** no words, 3 turns still, and the player
  chooses who comes.
- **Given** heavy rain, **when** it is used, **then** "There is no relief
  from this heavy rain!" and its user leaves.

Tests: `tests/battle/snow_test.gd::test_chilly_reception_brings_snow_then_its_user_leaves`,
`tests/battle/snow_test.gd::test_chilly_reception_on_snow_keeps_its_turns_and_still_leaves_even_held`,
`tests/battle/snow_test.gd::test_chilly_reception_alone_only_brings_snow`,
`tests/battle/snow_test.gd::test_chilly_reception_under_a_primal_weather_says_its_words_and_leaves`,
`tests/battle/snow_test.gd::test_the_ai_weighs_chilly_reception_low_only_when_it_would_do_nothing`

Why: Better than the reference: its move brings hail; the main games',
snow (Bulbapedia and Poképédia). The joke's words before the move, given
by Bulbapedia alone, are not said.

### MOV-472 Order Up raises the stat of its commander's form

Its blow dealt, with a commander in its user's mouth (ABL-249): Attack +1 in
form 0, Defense in form 1, Speed in form 2, even with Sheer Force. Without
one, it only hits.

- **Given** a commander in form 2, **when** its ally uses Order Up, **then**
  its Speed +1.

Tests: `tests/battle/commander_test.gd::test_order_up_raises_the_stat_of_the_commander_s_form`,
`tests/battle/commander_test.gd::test_order_up_without_a_commander_only_hits`,
`tests/battle/commander_test.gd::test_order_up_of_another_ally_raises_nothing`,
`tests/battle/commander_test.gd::test_order_up_raises_whatever_its_chance_even_with_sheer_force`

## Switches and items

### MOV-068 After U-turn, the player chooses who comes, then the turn goes on

The turn waits; the foe's move falls on the one that came; the end of
the turn comes once, after. A fainted Pokémon or an egg cannot come.

- **Given** U-turn hitting first, **when** the player sends the second
  Pokémon, **then** the first is called back, the foe's Growl hits the
  second.

Tests: `tests/battle/procedure_switches_test.gd::test_u_turn_first_the_player_chooses_who_comes_then_the_foe_acts`,
`tests/battle/procedure_switches_test.gd::test_u_turn_second_the_end_of_turn_comes_once_after_the_choice`,
`tests/battle/battle_screen_test.gd::test_u_turn_waits_for_the_party_screen_then_the_turn_goes_on`

### MOV-069 U-turn leaves even when held; not with no one to come, after the last foe, or kept off

- **Given** the user held by Mean Look, **when** U-turn hits, **then** it
  leaves.
- **Given** Volt Switch on a Ground type, **when** it is used, **then** it
  stays.

Tests: `tests/battle/procedure_switches_test.gd::test_u_turn_leaves_even_held_by_mean_look`,
`tests/battle/procedure_switches_test.gd::test_u_turn_with_no_one_to_come_stays`,
`tests/battle/procedure_switches_test.gd::test_u_turn_knocking_out_the_last_foe_switches_nothing`,
`tests/battle/procedure_switches_test.gd::test_volt_switch_kept_off_leaves_not`

### MOV-070 A trainer's U-turn brings the next at once

- **Given** a trainer's Pokémon using U-turn, **when** it hits, **then**
  another of its party comes, and the player's move falls on it.

Tests: `tests/battle/procedure_switches_test.gd::test_a_trainer_s_u_turn_draws_who_comes_at_once`

### MOV-146 U-turn into a Red Card: its user dragged out at random instead, the player not asked

Its target's Red Card (HLD-054) makes the user leave first: one of its
trainer's drawn comes, "{pokemon} was dragged out!", and U-turn's own
leaving is dropped; the player is not asked who comes. As the
reference, U-turn's user holding a Red Card itself stays.

- **Given** the player's U-turn hitting a wild Red Card holder, **when**
  it lands, **then** the banner, "was dragged out!", the wild one acts,
  no choice asked.
- **Given** U-turn on a foe with no card, **when** it lands, **then** the
  player chooses who comes (MOV-068).
- **Given** U-turn's user holding a Red Card, **when** it lands, **then**
  it stays, no choice asked.

Tests: `tests/battle/red_card_test.gd::test_u_turn_into_it_the_user_is_dragged_out_no_choice_asked`,
`tests/battle/red_card_test.gd::test_u_turn_s_user_holding_a_red_card_stays`

Why: Better than the reference: its U-turn does not look at its target's
Red Card; Poképédia (U-turn, Volt Switch) and pokemon.fandom.com (Volt
Switch) say the target's card wins, its user replaced at random.

### MOV-147 U-turn into an Eject Button: the target leaves by it, U-turn's user stays

A target leaving by its Eject Button (HLD-057) keeps U-turn's user in:
no choice asked. As the reference, a target still holding one (its
trainer's last, or knocked out by the blow) keeps the user in too.

- **Given** the player's U-turn on a trainer's holder, **when** it lands,
  **then** the banner, another of the trainer's comes, the user stays.
- **Given** U-turn on a trainer's last holding one, **when** it lands,
  **then** nothing, the user stays.

Tests: `tests/battle/eject_button_test.gd::test_u_turn_into_it_the_holder_leaves_and_the_user_stays`,
`tests/battle/eject_button_test.gd::test_u_turn_into_a_button_still_held_the_user_stays`

Why: Better than the reference: its U-turn looks for the button once it
is used up, so both leave; Poképédia (Eject Button, before Pokémon
Champions) and pokemon.fandom.com (Volt Switch) say the user stays.

### MOV-148 Dragon Tail on an Eject Button holder: it leaves by its button only

As the reference: a target already leaving (its Eject Button) is not
dragged out as well; its trainer's choice comes, no "was dragged out!".

- **Given** the player's Dragon Tail on a trainer's holder, **when** it
  lands, **then** the banner, one of the trainer's comes, nothing
  dragged out.

Tests: `tests/battle/eject_button_test.gd::test_dragon_tail_into_it_the_holder_leaves_by_its_button_only`

### MOV-149 U-turn into Emergency Exit or Wimp Out: the holder leaves, U-turn's user stays

A target brought to half by U-turn (RCT-076) leaves, or flees in a wild
battle; U-turn's user stays, no choice asked. Not brought there, or
knocked out, the user leaves as any.

- **Given** the player's U-turn bringing a trainer's holder to half,
  **when** it lands, **then** its banner, another of the trainer's comes,
  the user stays; Wimp Out the same.
- **Given** U-turn leaving it above half, or knocking it out, **then**
  the player is asked who comes.
- **Given** a wild holder, **then** it flees, the battle over.

Tests: `tests/battle/emergency_exit_test.gd::test_u_turn_into_it_the_holder_leaves_and_the_user_stays`,
`tests/battle/emergency_exit_test.gd::test_u_turn_knocking_it_out_leaves_as_any`

Why: Better than the reference: its user stays for an Emergency Exit
target above half before the blow, whether it falls to half or not, and
leaves for Wimp Out; Poképédia (U-turn, Emergency Exit) and
pokemon.fandom.com (Volt Switch) say the user stays when the target
leaves by either ability.

### MOV-172 Baton Pass: its user leaves, the one coming takes its stages, its confusion and the effects that pass

As the reference: its user leaves as after U-turn, even held (the player
chooses, a trainer's draws), and the one coming in takes, after its
"Go!": every stage; confusion again, its words said, a new count; then
each effect that passes (`on_baton_pass()`): Leech Seed (the same seeder,
the same place drained to), a new doll of a quarter of its own max HP,
Focus Energy, Gastro Acid's suppression, Embargo with its turns left,
Mean Look's hold, Aqua Ring, Perish Song's count left (MOV-185), Lock-On's
aim a turn more (MOV-187), Laser Focus anew (MOV-189), Curse anew
(MOV-190), Magnet Rise anew (MOV-192). Others (Heal Block, Taunt…) stay behind; one ended but not yet taken away passes not.
A switch of the player's own passes nothing.

- **Given** the player's Pokémon at +2 Attack, confused, **when** it uses
  Baton Pass and the second is chosen, **then** the second has +2 Attack
  and is confused, "… became confused!" after its "Go!".
- **Given** it seeded, under Embargo (3 turns), Focus Energy, held by Mean
  Look, with a doll, Heal Block and Aqua Ring, **when** it passes, **then** the one
  coming has all but Heal Block, Embargo with 2 turns once the turn ends,
  a doll of a quarter of its max HP, shown.
- **Given** its ability suppressed, **when** it passes, **then** the one
  coming has no ability, its own kept.
- **Given** a trainer's Pokémon at +3 Defense, **when** it uses Baton
  Pass, **then** the one drawn has +3 Defense.

Tests: `tests/battle/baton_pass_test.gd::test_the_one_coming_takes_its_stages_and_its_confusion`,
`tests/battle/baton_pass_test.gd::test_the_effects_that_pass_and_those_that_do_not`,
`tests/battle/baton_pass_test.gd::test_gastro_acid_s_suppression_passes_on`,
`tests/battle/baton_pass_test.gd::test_a_trainer_s_baton_pass_draws_who_comes_at_once`,
`tests/battle/baton_pass_test.gd::test_an_effect_ended_but_not_yet_taken_away_passes_not`,
`tests/battle/baton_pass_test.gd::test_a_switch_of_its_own_passes_nothing`,
`tests/battle/perish_song_test.gd::test_baton_pass_passes_its_count_even_to_a_soundproof_one`,
`tests/battle/lock_on_test.gd::test_baton_pass_passes_it_a_turn_more`

### MOV-173 Baton Pass fails with no one to come

As the reference: "But it failed!", its user stays; a wild Pokémon's
always.

- **Given** the player's last Pokémon, or a wild one, **when** it uses
  Baton Pass, **then** "But it failed!".

Tests: `tests/battle/baton_pass_test.gd::test_it_fails_with_no_one_to_come_a_wild_one_s_too`

### MOV-071 Roar blows a wild foe of a level not above its user's away, and ends the battle

A higher level: "But it failed!".

- **Given** a wild foe of the same level, **when** Roar is used, **then**
  the battle ends `blown_away`.

Tests: `tests/battle/procedure_switches_test.gd::test_roar_blows_a_wild_foe_of_a_level_not_above_away`,
`tests/battle/procedure_switches_test.gd::test_roar_fails_on_a_wild_foe_of_a_higher_level`

Why: the reference ends it as the player's fleeing; the engine gives it
its own result.

### MOV-072 Roar drags another of its target's party out, drawn, even when held

"… was dragged out!"; with no one to come, it fails. A wild foe's Roar,
one of several wild Pokémon, drags the player's out too (MOV-125).

- **Given** a trainer's Pokémon held by Mean Look, **when** Roar is used,
  **then** "The opposing … was dragged out!" and the other comes.

Tests: `tests/battle/procedure_switches_test.gd::test_roar_drags_a_trainer_s_pokemon_out_held_or_not`,
`tests/battle/procedure_switches_test.gd::test_a_wild_foe_s_roar_among_several_drags_one_of_the_player_s_out`,
`tests/battle/procedure_switches_test.gd::test_the_one_dragged_out_is_drawn_by_the_battle_s_seed`

Why: the reference's Roar fails silently on a held Pokémon, and never
says "dragged out".

### MOV-073 Dragon Tail hits, then blows away or drags out as Roar; against a higher level it only hits

Knocking its target out, it drags no one.

- **Given** a wild foe of a higher level, **when** Circle Throw is used,
  **then** it hits, and nothing more is said.

Tests: `tests/battle/procedure_switches_test.gd::test_dragon_tail_hits_then_blows_a_wild_foe_away`,
`tests/battle/procedure_switches_test.gd::test_dragon_tail_on_a_higher_level_only_hits_said_nothing_more`,
`tests/battle/procedure_switches_test.gd::test_dragon_tail_knocking_out_drags_no_one`

### MOV-125 Roar and Whirlwind end a battle against a lone wild Pokémon from either side, and the player's fail among several

A lone wild Pokémon's Roar or Whirlwind on the player's Pokémon ends the
battle `blown_away`, as the player's on it (MOV-071), and fails on one
of a higher level. Among several wild Pokémon, the player's side's Roar
and Whirlwind fail, and a wild one's drags one of the player's out
(MOV-072). Dragon Tail and Circle Throw are as they were (MOV-073).

- **Given** a lone wild foe using Roar or Whirlwind, **when** it is
  used on the player's Pokémon of its level, **then** the battle ends;
  of a higher level, "But it failed!". Its Dragon Tail drags the
  player's Pokémon out.
- **Given** two wild foes, **when** the player's Pokémon uses Roar or
  Whirlwind, **then** "But it failed!"; Dragon Tail still blows one
  away.

Tests: `tests/battle/procedure_switches_test.gd::test_a_lone_wild_foe_s_roar_or_whirlwind_ends_the_battle`,
`tests/battle/procedure_switches_test.gd::test_the_player_s_roar_or_whirlwind_fails_among_several_wild_foes`,
`tests/battle/procedure_switches_test.gd::test_a_wild_foe_s_roar_among_several_drags_one_of_the_player_s_out`

Why: Better than the reference: it has a wild Pokémon's Roar drag the
player's Pokémon out even alone, and the player's blow away one of
several; the main games end the battle, and fail among several (at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki saying
so, none saying otherwise).

### MOV-126 Suction Cups and Ingrain keep a Pokémon from being made to leave

Roar and Whirlwind fail on a Pokémon with Suction Cups (unless their
user breaks the mold) or rooted by Ingrain, a wild one included; Dragon
Tail and Circle Throw only hit it (`HELD_FAST_BY` of `roar.gd`). Red
Card: HLD-056.

- **Given** a trainer's Pokémon with Suction Cups, **when** Roar or
  Whirlwind is used on it, **then** "But it failed!" and it stays;
  Dragon Tail or Circle Throw hits it, and it stays.
- **Given** one rooted by Ingrain, **when** Roar is used, **then** it
  fails; **given** a Mold Breaker user, **then** one with Suction Cups is
  dragged out.

Tests: `tests/battle/procedure_switches_test.gd::test_suction_cups_or_ingrain_keep_a_pokemon_from_leaving`

Why: Better than the reference: it drags out a Pokémon with Suction Cups
or rooted by Ingrain; the main games keep it in (at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki saying
so, none saying otherwise).

### MOV-127 Haze takes the stages of every Pokémon on the field, its user's allies too

- **Given** a double, the user's ally at Attack +2 and a foe at evasion
  -1, **when** Haze is used, **then** every Pokémon on the field is back
  at 0. Clear Smog still takes its target's only.

Tests: `tests/battle/main_games_field_test.gd::test_haze_takes_the_stages_of_every_pokemon_away_its_allies_too`

Why: Better than the reference: it leaves its user's allies' stages; the
main games take them too (at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki saying
so, none saying otherwise).

### MOV-128 Ally Switch after a row of successes is drawn as Protect

A chance of 1 in 3 to the row's power (the `battle` config's
`protect_divisor`, `protect_row_most`), the row its own: Protect after
it is not drawn against.

- **Given** Ally Switch that worked, **when** it is used again the next
  turn with a divisor of a million, **then** "But it failed!"; **given**
  Ally Switch then Protect, **then** Protect works.

Tests: `tests/battle/main_games_field_test.gd::test_ally_switch_after_a_row_of_successes_is_drawn_as_protect`

Why: Better than the reference: it never fails in a row; the main games
divide its chance by 3 for each use in a row (at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki saying
so, none saying otherwise).

### MOV-129 Spotlight makes its target the center of attention

As Follow Me (MOV-078), but its target draws the moves, not its user
(`ON_TARGET` of `follow_me.gd`).

- **Given** Spotlight aimed at its user's ally, **when** both foes use
  Tackle, **then** "Leafmon became the center of attention!", the ally is
  hit and the user is not.

Tests: `tests/battle/main_games_field_test.gd::test_spotlight_makes_its_target_the_center_of_attention`

Why: Better than the reference: it makes its user the center; the main
games make its target (at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki saying
so, none saying otherwise).

### MOV-130 Aromatic Mist and Hold Hands fail with no ally next to their user

The `battle` config's `ally_only_moves`: "But it failed!", nothing done.
Another move on an ally still aims at the foe in a single battle.

- **Given** a single battle, **when** Aromatic Mist or Hold Hands is
  used, **then** "But it failed!" and the foe's stages are as they were;
  **given** an ally next to it, **then** Aromatic Mist raises the ally's
  Special Defense.

Tests: `tests/battle/main_games_field_test.gd::test_aromatic_mist_and_hold_hands_fail_with_no_ally_next_to_their_user`

Why: Better than the reference: in a single battle it aims them at the
foe; the main games make them fail (at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki saying
so, none saying otherwise).

### MOV-131 Psychic Terrain lets an ally's priority move through

It keeps off a foe's only.

- **Given** Psychic Terrain, **when** an ally's Aqua Jet is aimed at a
  Pokémon on the ground, **then** it is not kept off; a foe's is. Misty
  Terrain still keeps an ally's status move off.

Tests: `tests/battle/main_games_field_test.gd::test_psychic_terrain_lets_an_ally_s_priority_move_through`

Why: Better than the reference: it keeps off an ally's too; the main
games only the target's foes' (at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki saying
so, none saying otherwise).

### MOV-132 Copycat copies its user's own move when it is the last in the battle

The latest move remembered by a Pokémon on the field, its user included;
one that a Copycat called is the last, not the Copycat. Mirror Move still
takes its target's.

- **Given** the user's Jab after the foe's Growl, **when** Copycat is
  used first the next turn, **then** it uses Jab.

Tests: `tests/battle/main_games_field_test.gd::test_copycat_copies_its_user_s_own_move_when_the_last_in_the_battle`,
`tests/battle/procedure_hindrances_test.gd::test_copycat_uses_the_last_move_tried_unless_excluded`

Why: Better than the reference: it never copies its user's own; the main
games copy the last move used in the battle, the user's included (at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki saying
so, none saying otherwise).

### MOV-133 Fairy Lock keeps every Pokémon from running away or switching out during the next turn only

"No one will be able to run away during the next turn!"; then "… can't
escape!" for a run or a switch asked that turn; a Ghost may still. It
holds no one alone (`FIELD_LOCKS` of `cant_flee.gd`): Mean Look still does.

- **Given** Fairy Lock used, **when** the player asks a switch or to run
  the next turn, **then** "can't escape!"; the turn after, the switch is
  chosen.

Tests: `tests/battle/main_games_field_test.gd::test_fairy_lock_keeps_every_pokemon_in_during_the_next_turn_only`

Why: Better than the reference: it holds its targets while its user stays
out; the main games lock the field for the next turn only (at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki saying
so, none saying otherwise).

### MOV-134 A Binding Band makes a binding hurt a sixth, a Grip Claw makes it last 7 turns

Held by the binding's user (the `battle` config's `binding_band_part`,
`grip_claw_turns`).

- **Given** Wrap from a user holding a Binding Band, **when** the turn
  ends, **then** the target loses a sixth of its max HP; with a Grip
  Claw, an eighth, bound for 7 turns; with neither, an eighth, the turns
  drawn.

Tests: `tests/battle/main_games_field_test.gd::test_binding_band_and_grip_claw_make_a_binding_harder_and_longer`,
`tests/battle/main_games_field_test.gd::test_the_config_s_binding_items_numbers_are_checked`

Why: Better than the reference: neither item does anything; the main
games make the binding hurt a sixth, and last 7 turns (at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki saying
so, none saying otherwise).

### MOV-135 A Shed Shell lets its holder switch out though held, not run away

The `battle` config's `free_switch_items`; the AI's switches and a wild
foe's running read it too.

- **Given** the player's Pokémon held by Mean Look with a Shed Shell,
  **when** the player asks to run, **then** "can't escape!"; a switch is
  chosen. Without it, the switch is refused.

Tests: `tests/battle/main_games_field_test.gd::test_shed_shell_lets_its_holder_switch_out_held_not_run_away`

Why: Better than the reference: it does nothing; the main games let its
holder switch out whatever traps it (at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki saying
so, none saying otherwise).

### MOV-136 Phantom Force, Shadow Force and Hyperspace Fury lift their target's protection once they hit

The `battle` config's `protect_lifting`: a Pokémon they hit loses its
Protect (Detect, King's Shield…) for the rest of the turn; Quick Guard
and Wide Guard stay. Phantom Force charging lifts nothing.

- **Given** a foe protected, **when** Phantom Force (its second turn) or
  Hyperspace Fury hits it, **then** its protection is gone; Surf, a move
  not kept off either, leaves it.

Tests: `tests/battle/main_games_field_test.gd::test_phantom_force_and_hyperspace_fury_lift_their_target_s_protection`

Why: Better than the reference: they only go through; the main games
remove the target's protection for the rest of the turn (at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki saying
so, none saying otherwise).

### MOV-137 Celebrate congratulates the player

"Congratulations, {player}!" (`WORDS` of `splash.gd`); Splash still says
"But nothing happened!".

- **Given** Celebrate, **when** it is used, **then** "Congratulations,
  Ash!".

Tests: `tests/battle/main_games_field_test.gd::test_celebrate_congratulates_the_player_splash_says_nothing_happened`,
`tests/battle/procedure_sides_test.gd::test_splash_and_celebrate_do_nothing_and_say_so`

Why: Better than the reference: it says "But nothing happened!"; the
main games congratulate the player (at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki saying
so, none saying otherwise).

### MOV-074 Thief takes its target's item when its user holds none, said by both Pokémon's sides

Not from one knocked out, nor an item held for good (the `battle`
config's `held_for_good` and `held_by_species`); nothing for a user
knocked out by the blow's contact (a Rocky Helmet).

- **Given** a wild foe holding Leftovers, **when** Thief hits, **then**
  "… stole the wild …'s Leftovers!" and the user holds it.

Tests: `tests/battle/procedure_held_items_test.gd::test_thief_on_a_wild_pokemon_keeps_its_item_for_good`,
`tests/battle/procedure_held_items_test.gd::test_thief_takes_nothing_held_already_or_from_nothing`,
`tests/battle/procedure_held_items_test.gd::test_thief_takes_nothing_from_one_knocked_out`,
`tests/battle/procedure_held_items_test.gd::test_thief_takes_nothing_held_for_good`,
`tests/battle/procedure_held_items_test.gd::test_thief_s_user_knocked_out_by_a_rocky_helmet_takes_nothing`

- **Given** Thief's user at 1 HP against a foe holding a Rocky Helmet,
  **when** it hits, **then** the user faints and takes nothing, the foe
  keeps its helmet; at full HP, it takes the helmet.

Why: Better than the reference: the line is chosen by both Pokémon's
sides (the reference reads its user's alone); any user knocked out takes
nothing (Rough Skin and Iron Barbs too once they come), where the
reference's check (`dead and Rocky Helmet or Rough Skin or Iron Barbs`,
its precedence) also spares a Rough Skin or Iron Barbs target whose
Thief's user still stands.

### MOV-075 An item stolen goes back after the battle, but one taken from a wild Pokémon is the player's

The wild one, caught after, holds nothing.

- **Given** a trainer's item stolen, **when** the battle ends, **then** it
  goes back; a wild foe's Thief gives the player's back too.

Tests: `tests/battle/procedure_held_items_test.gd::test_thief_on_a_trainer_s_pokemon_gives_it_back_after`,
`tests/battle/procedure_held_items_test.gd::test_a_foe_s_thief_gives_the_player_s_item_back_after`,
`tests/battle/procedure_held_items_test.gd::test_thief_on_a_wild_pokemon_keeps_its_item_for_good`

### MOV-076 Trick swaps the two items, both back after the battle; it fails with none or one held for good

- **Given** an Oran Berry against Leftovers, **when** Trick is used,
  **then** "switched items with its target!", "obtained Leftovers.", and
  each its own after.

Tests: `tests/battle/procedure_held_items_test.gd::test_trick_swaps_the_items_both_back_after`,
`tests/battle/procedure_held_items_test.gd::test_trick_with_one_item_gives_or_takes_it`,
`tests/battle/procedure_held_items_test.gd::test_trick_fails_with_no_item_or_one_held_for_good`

Why: the reference swaps when only one side's item can change hands.

### MOV-077 Pluck eats its target's berry for good, its effect on its user

Not another item, nor one held for good. A healing berry acts by its
own rule on its eater (HLD-062); a berry asking for a move restores one
of its eater's moves (HLD-050). A user knocked out by the
blow (Rough Skin) eats nothing, as the reference's.

- **Given** an Oran Berry held by a trainer's Pokémon, **when** Pluck
  hits, **then** "stole and ate its target's Oran Berry!", its user healed,
  the berry gone after the battle.

Tests: `tests/battle/procedure_held_items_test.gd::test_pluck_eats_the_target_s_berry_for_good`,
`tests/battle/procedure_held_items_test.gd::test_a_foe_s_pluck_takes_the_player_s_berry_for_good`,
`tests/battle/procedure_held_items_test.gd::test_pluck_eats_no_other_item_nor_one_held_for_good`,
`tests/battle/procedure_held_items_test.gd::test_a_berry_asking_for_a_move_restores_the_plucker_s_move`,
`tests/battle/rough_skin_test.gd::test_pluck_s_user_knocked_out_by_it_eats_nothing`

## In a double battle

### MOV-078 Follow Me and Rage Powder draw to their user a foe's move aimed at one Pokémon of its side, until the end of the turn

Spotlight draws them to its target (MOV-129).

"{pokemon} became the center of attention!". Not a move on every foe, nor
one aimed at the foe's own side; never Snipe Shot, a move of two turns,
nor a Stalwart's or a Propeller Tail's. Rage Powder, a powder, draws no
Grass type's move, no Overcoat's, nor one holding Safety Goggles'.

- **Given** Follow Me used by the player's first, **when** both foes use
  Tackle, **then** both hit it, its ally none.
- **Given** Rage Powder, **when** a Grass type's Tackle is aimed at its
  ally, **then** it hits the ally.

Tests: `tests/battle/double_effects_test.gd::test_follow_me_draws_the_foes_moves_to_its_user`,
`tests/battle/double_effects_test.gd::test_the_center_of_attention_draws_a_move_on_one_foe_of_its_side_only`,
`tests/battle/double_effects_test.gd::test_snipe_shot_a_two_turn_move_and_a_stalwart_s_move_are_not_drawn`,
`tests/battle/double_effects_test.gd::test_rage_powder_draws_no_grass_type_overcoat_or_safety_goggles_move`,
`tests/battle/double_effects_test.gd::test_the_center_of_attention_lasts_until_the_end_of_the_turn`,
`tests/studio/double_words_test.gd::test_follow_me_and_helping_hand_say_studio_s_lines`

Why: better than the reference: it also drew moves aimed at the user's
own side.

### MOV-079 Helping Hand gives its ally's moves half again their power, until the end of the turn

"{pokemon} is ready to help {other}!". "But it failed!" in a single
battle, or when the ally used it itself this turn; an ally already helped
is not helped twice ("It doesn't affect…").

- **Given** Helping Hand used by the player's first, **when** its ally's
  Tackle hits, **then** it hits as a move of 60.
- **Given** both of the player's use it, **when** the turn is played,
  **then** the first helps, the second fails.

Tests: `tests/battle/double_effects_test.gd::test_helping_hand_gives_the_ally_s_move_half_again_its_power`,
`tests/battle/double_effects_test.gd::test_the_mark_raises_its_holder_s_moves_only`,
`tests/battle/double_effects_test.gd::test_helping_hand_fails_alone_or_when_the_ally_used_it_too`,
`tests/battle/double_effects_test.gd::test_an_ally_already_helped_is_not_helped_twice`,
`tests/studio/double_words_test.gd::test_follow_me_and_helping_hand_say_studio_s_lines`

### MOV-080 Two Pledges of different kinds used the same turn by a side's two join: the first waits, the second hits with a power of 150

The first says "{pokemon} is waiting for {other}'s move...", a success
in its history that did not go through (the bars stay); the second, "The two moves have become one! It's a combined move!", its
type kept. Two of a kind, a Pledge beside another move, or a single
battle: each a plain move.

- **Given** Fire Pledge and Water Pledge chosen by the player's two,
  **when** the turn is played, **then** the faster waits and the slower
  hits as a move of 150.
- **Given** two Fire Pledges, **when** the turn is played, **then** each
  hits on its own.

Tests: `tests/battle/double_pledges_test.gd::test_two_pledges_join_the_first_waits_the_second_hits_with_150`,
`tests/battle/double_pledges_test.gd::test_two_pledges_of_a_kind_another_move_or_a_single_battle_do_not_join`,
`tests/battle/double_pledges_test.gd::test_a_pledge_joins_no_ally_that_plans_none_or_came_out_since`,
`tests/studio/double_words_test.gd::test_the_pledges_and_telepathy_say_studio_s_lines`

Why: better than the reference: it also joined two identical Pledges,
and a trainer's Pokémon waiting said a wild one's line.

Why: Better than the reference: its joined Pledge hits with 160; the main
games, 150 (at least two of Bulbapedia, Poképédia and the Pokémon fandom
wiki saying so, none saying otherwise).

### MOV-081 Two Pledges joined leave a rainbow, a sea of fire or a swamp for 4 turns

Water and Fire: a rainbow on the user's side, its added effects twice as
likely, a flinch too. Fire and Grass: a sea of fire on the target's side,
each of its Pokémon but a Fire type losing 1/8 of its max HP at each end
of turn, not a Magic Guard. Grass and Water: a swamp on the target's
side, its Speed × 1/4. One already there is not laid again; each said as
it comes and as it ends, by side.

- **Given** Fire Pledge and Grass Pledge joined on two wild Pokémon, a
  Fire type beside a Normal one, **when** four ends of turn pass,
  **then** the Normal one loses 1/8 each, the Fire type nothing; the
  fourth, "The sea of fire around the opposing team disappeared!".

Tests: `tests/battle/double_pledges_test.gd::test_fire_and_grass_leave_a_sea_of_fire_on_the_target_s_side_for_4_turns`,
`tests/battle/double_pledges_test.gd::test_a_sea_of_fire_spares_a_magic_guard`,
`tests/battle/double_pledges_test.gd::test_grass_and_water_leave_a_swamp_its_side_s_speed_a_quarter`,
`tests/battle/double_pledges_test.gd::test_a_rainbow_makes_added_effects_twice_as_likely_a_flinch_too`,
`tests/battle/double_pledges_test.gd::test_a_field_already_there_is_not_laid_again`,
`tests/studio/double_words_test.gd::test_the_pledges_and_telepathy_say_studio_s_lines`

Why: better than the reference: its sea of fire hurt a Magic Guard too,
which every other harm not from a move spares.

Why: Better than the reference: its rainbow leaves a flinch's chance as
it is; the main games double it too (at least two of Bulbapedia,
Poképédia and the Pokémon fandom wiki saying so, none saying otherwise).

## As the main games

### MOV-203 Venoshock's and Hex's power doubles on their target's status

Venoshock 65 → 130 on a target poisoned or badly poisoned; Hex 65 → 130
on a target with any status. Hex's damage doubles again on a target of
Comatose, as the reference's.

- **Given** a foe poisoned, **when** Venoshock hits, **then** the blow is
  the formula's with 130 power.
- **Given** a foe burnt, **when** Venoshock is used, **then** its own
  power; Hex, twice its power.
- **Given** a foe of Comatose, **when** Hex hits, **then** twice the
  damage, its power its own.

Tests: `tests/battle/power_doubled_test.gd::test_venoshock_doubles_its_power_on_a_target_poisoned`,
`tests/battle/power_doubled_test.gd::test_hex_doubles_its_power_on_a_target_with_a_status`,
`tests/battle/power_doubled_test.gd::test_hex_doubles_its_damage_on_a_target_of_comatose`,
`tests/battle/power_doubled_test.gd::test_the_doubled_power_is_the_blow_s`

Why: Better than the reference: it doubles their damage once drawn; the
main games double their power, a point apart once rounded (Poképédia and
the Pokémon fandom wiki saying so, none saying otherwise).

### MOV-205 Electro Ball's power goes by how many times faster its user is, each bound in the higher band

The Speeds with their stages and effects: 4 times or more 150, 3 times or
more 120, 2 times or more 80, as fast or more 60, slower 40.

- **Given** a user exactly 4 times as fast, **when** Electro Ball is
  used, **then** 150; 3.99 times, 120; as fast, 60; a point slower, 40.
- **Given** two of the same Speed, the user at +6, **when** it is used,
  **then** 150.

Tests: `tests/battle/power_from_test.gd::test_electro_ball_s_power_goes_by_how_many_times_faster_its_user_is`,
`tests/battle/power_from_test.gd::test_electro_ball_reads_the_speed_with_its_stages`

Why: Better than the reference: its bounds are strict, so 4, 3, 2 times
or as fast fall a band lower; the main games put them in the higher band
(Poképédia and the Pokémon fandom wiki saying so, none saying otherwise).

### MOV-206 Gyro Ball's power is 25 times its target's Speed over its user's, from 1 to 150

The Speeds with their stages and effects, the ratio whole, the power
rounded down; a user of no Speed, 150.

- **Given** a target 1.9 times as fast, **when** Gyro Ball is used,
  **then** 47; 6 times or more, 150; a thousandth as fast, 1.
- **Given** two of the same Speed, the target at +2, **when** it is used,
  **then** 50.

Tests: `tests/battle/power_from_test.gd::test_gyro_ball_s_power_is_25_times_the_speeds_ratio_from_1_to_150`,
`tests/battle/power_from_test.gd::test_gyro_ball_from_a_user_of_no_speed_has_150`,
`tests/battle/power_from_test.gd::test_gyro_ball_reads_the_speed_with_its_stages`

Why: Better than the reference: it rounds the ratio down before the 25
and keeps no bounds, 0 against a slower target; the main games take the
ratio whole, from 1 to 150 (Poképédia and the Pokémon fandom wiki saying
so, none saying otherwise).

### MOV-207 Frustration's power is the friendship it lacks over 2.5, at least 1

(255 − friendship) / 2.5, rounded down, at least 1: 102 at 0, 1 at 255.

- **Given** a friendship of 0, **when** Frustration is used, **then**
  102; of 154, 40; of 255, 1.

Tests: `tests/battle/power_from_test.gd::test_frustration_s_power_is_the_friendship_missing_over_2_5_at_least_1`

Why: Better than the reference: it gives it 0 at full friendship; the
main games, 1 (Poképédia and the Pokémon fandom wiki saying so, none
saying otherwise).

### MOV-210 Payback doubles on a target that already acted this turn

50 → 100 when its target used its action before its user this turn,
damage or not; one sent out this turn has not.

- **Given** a slower user, the foe splashing first, **when** Payback
  hits, **then** a blow of 100 power.
- **Given** a target that has not acted, **when** Payback is used,
  **then** 50.
- **Given** a target that acted on an earlier turn, then left, **when** it
  is sent out again and Payback hits it that turn, **then** 50.

Tests: `tests/battle/blows_taken_test.gd::test_payback_doubles_on_a_target_that_acted_first`,
`tests/battle/blows_taken_test.gd::test_payback_after_a_target_that_moved_with_no_damage_doubles_in_the_turn`,
`tests/battle/blows_taken_test.gd::test_payback_does_not_double_on_a_target_sent_out_this_turn_having_acted_before`

Why: Better than the reference: it doubles when anyone hurt its user
this turn; the main games when its user moves after its target
(Poképédia and the Pokémon fandom wiki saying so, none saying otherwise).

### MOV-211 Retaliate doubles when one of its user's own team fainted last turn

70 → 140 when a Pokémon of its user's side and trainer fainted last turn
by losing its HP (MOV-208), as the reference's but for the team read.

- **Given** the player's Pokémon fainted last turn, **when** the player's
  Retaliate is used, **then** 140; the foe's, 70.
- **Given** one fainted this turn, or two turns ago, or only hurt, **when**
  Retaliate is used, **then** 70.
- **Given** a partner trainer's Pokémon fainted last turn, **when** the
  player's Retaliate is used, **then** 70.

Tests: `tests/battle/blows_taken_test.gd::test_retaliate_doubles_when_one_of_its_team_fainted_last_turn`,
`tests/battle/blows_taken_test.gd::test_retaliate_reads_its_own_team_not_the_player_s`,
`tests/battle/blows_taken_test.gd::test_retaliate_doesn_t_read_a_partner_trainer_s_pokemon`,
`tests/battle/blows_taken_test.gd::test_retaliate_needs_a_faint_not_a_blow`

Why: Better than the reference: it reads the player's team whoever uses
it; the main games read its user's own team (Poképédia and the Pokémon
fandom wiki saying so, none saying otherwise). The wikis differ on the
turn (Poképédia last turn, fandom the same): the reference's last turn
is kept.

Where the reference plays a move its own way and the main games another.

### MOV-111 Toxic from a Poison type cannot miss

`WgMoveProcedure.SURE_FROM_TYPE`: a move that can't miss from a user of a
type.

- **Given** Toxic, **when** a Poison type uses it, **then** it cannot
  miss; a Normal type, its 90 in 100; Will-O-Wisp from the Poison type,
  its own 85.

Tests: `tests/battle/main_games_moves_test.gd::test_toxic_from_a_poison_type_cannot_miss`

Why: Better than the reference: it draws Toxic's accuracy whoever uses it;
the main games make it sure from a Poison type (at least two of
Bulbapedia, Poképédia and the Pokémon fandom wiki saying so, none saying
otherwise).

### MOV-112 First Impression works on its user's first turn out only

`WgMoveProcedure.FIRST_TURN_ONLY`: after its user's first turn out, "But
it failed!".

- **Given** First Impression, **when** its user uses it on its first turn
  out, **then** it hits; on the next, "But it failed!", no damage; Tackle
  then hits.

Tests: `tests/battle/main_games_moves_test.gd::test_first_impression_works_on_its_user_s_first_turn_out_only`

Why: Better than the reference: it lets First Impression hit on any turn;
the main games, on its user's first turn out only (at least two of
Bulbapedia, Poképédia and the Pokémon fandom wiki saying so, none saying
otherwise).

### MOV-113 Dark Void and Hyperspace Fury fail but from their own species

The `battle` config's `one_species_moves`: a move's id, its species' id,
`/` and a form to ask for one (Dark Void, `darkrai`; Hyperspace Fury,
`hoopa/1`, Hoopa Unbound; Techno Blast, `genesect`; Aura Wheel,
`morpeko`). From another, "But it failed!".

- **Given** Dark Void Flamon's alone, **when** a Plainmon uses it,
  **then** "But it failed!", its target awake; Flamon's puts it to sleep;
  Hypnosis from either works.
- **Given** Hyperspace Fury a Schoolmon's of form 1, **when** one of form
  0 uses it, **then** "But it failed!"; of form 1, it hits.

Tests: `tests/battle/main_games_moves_test.gd::test_a_move_of_one_species_fails_from_another`

Why: Better than the reference: it lets any Pokémon use Dark Void and
Hyperspace Fury; the main games, Darkrai and Hoopa Unbound alone (at least
two of Bulbapedia, Poképédia and the Pokémon fandom wiki saying so, none
saying otherwise).

### MOV-114 Sheer Cold is 10 less likely from a user not of the Ice type

`LESS_LIKELY_BUT_FROM` of `ohko.gd`: the level's difference plus the
`battle` config's `ohko_chance`, less 10 from a user not of the type.

- **Given** two Pokémon of the same level, **when** an Ice type aims Sheer
  Cold, **then** 30 in 100; a Normal type, 20; Guillotine from the Normal
  type, 30.

Tests: `tests/battle/main_games_moves_test.gd::test_sheer_cold_is_10_less_likely_from_a_user_not_of_the_ice_type`

Why: Better than the reference: its Sheer Cold is as likely from any user;
the main games, 10 less from one not of the Ice type (at least two of
Bulbapedia, Poképédia and the Pokémon fandom wiki saying so, none saying
otherwise).

### MOV-115 Twineedle draws its added effect after each blow

`EFFECT_EACH_BLOW` of `multi_hit.gd`: its added effect drawn after each
blow on a target still standing, not once more after; Sheer Force takes it
off.

- **Given** Twineedle and Double Kick each lowering the Speed by 1,
  always, **when** each hits twice, **then** Twineedle's target's Speed is
  -2, Double Kick's -1.
- **Given** Twineedle sure to poison, **when** it hits, **then** the
  poisoning comes between the two blows.

Tests: `tests/battle/main_games_moves_test.gd::test_twineedle_draws_its_added_effect_after_each_blow`,
`tests/battle/main_games_moves_test.gd::test_twineedle_s_poison_can_come_after_its_first_blow`

Why: Better than the reference: it draws Twineedle's poisoning once after
both blows; the main games, after each (at least two of Bulbapedia,
Poképédia and the Pokémon fandom wiki saying so, none saying otherwise).

### MOV-116 Mind Blown costs its user half its max HP, hit or kept off; Damp stops it

`HALF_MAX_HP` of `recoil.gd`: its user loses half its max HP, rounded up,
with no words, once it hits, misses or is kept off (not with no target
left); not a Magic Guard. A Pokémon of Damp on the field: the first
one's banner (the player's side first, by place), then "But it failed!",
as the reference's. Double-Edge keeps its recoil, a third of its
damage.

- **Given** Mind Blown, **when** it hits, **then** its user loses half its
  max HP, rounded up, no recoil's words; kept off by Protect, the same.
- **Given** a foe of Damp, **when** Mind Blown is used, **then** its
  banner, "But it failed!", no HP lost; from a Magic Guard, none lost
  either; from a Mold Breaker, it goes off.

Tests: `tests/battle/main_games_moves_test.gd::test_mind_blown_costs_half_its_user_s_max_hp_hit_or_kept_off`,
`tests/battle/move_mechanics_test.gd::test_mind_blown_fails_on_damp_after_its_holder_s_banner`,
`tests/battle/main_games_moves_test.gd::test_a_recoil_move_but_mind_blown_still_costs_a_part_of_its_damage`

Why: Better than the reference: it costs Mind Blown's user a quarter of
the damage dealt, nothing when kept off, and Damp lets it through; the
main games, half its max HP whatever, and Damp stops it (at least two of
Bulbapedia, Poképédia and the Pokémon fandom wiki saying so, none saying
otherwise).

### MOV-117 Struggle costs a Magic Guard a quarter of its max HP too

Struggle's quarter is not a recoil a Magic Guard spares.

- **Given** a Magic Guard with no PP left, **when** it struggles, **then**
  it loses a quarter of its max HP; Double-Edge before cost it nothing.

Tests: `tests/battle/main_games_moves_test.gd::test_struggle_costs_a_magic_guard_a_quarter_too`

Why: Better than the reference: a Magic Guard struggles for free; the main
games cost it its quarter (at least two of Bulbapedia, Poképédia and the
Pokémon fandom wiki saying so, none saying otherwise).

### MOV-118 Heal Pulse from a Mega Launcher heals three quarters

`LAUNCHED` of `heal.gd`: three quarters of the target's max HP from a user
of Mega Launcher.

- **Given** a foe at 1 HP, **when** Heal Pulse from a Mega Launcher heals
  it, **then** it gets back three quarters of its max HP; without, half;
  Recover from a Mega Launcher, half.

Tests: `tests/battle/main_games_moves_test.gd::test_heal_pulse_from_a_mega_launcher_heals_three_quarters`

Why: Better than the reference: its Heal Pulse heals half whoever uses it;
the main games, three quarters from a Mega Launcher (at least two of
Bulbapedia, Poképédia and the Pokémon fandom wiki saying so, none saying
otherwise).

### MOV-119 Smack Down and Thousand Arrows ground a Pokémon of Levitate

A Pokémon of Levitate is grounded as a Flying type (MOV-044); Thousand
Arrows reaches it (`REACHING` of `levitate.gd`). Earthquake still does
not.

- **Given** a foe of Levitate, **when** Smack Down or Thousand Arrows hits
  it, **then** it is on the ground, and Earthquake hits it next.
- **Given** a foe of Levitate, **when** Earthquake is used, **then** "It
  doesn't affect…", the foe still off the ground.

Tests: `tests/battle/main_games_moves_test.gd::test_smack_down_and_thousand_arrows_ground_a_levitate`,
`tests/battle/main_games_moves_test.gd::test_earthquake_still_doesn_t_reach_a_levitate`

Why: Better than the reference: its Smack Down leaves a Pokémon of
Levitate off the ground, and Thousand Arrows doesn't reach it; the main
games ground it (at least two of Bulbapedia, Poképédia and the Pokémon
fandom wiki saying so, none saying otherwise).

### MOV-120 A powder move doesn't affect an Overcoat or a holder of Safety Goggles

Overcoat keeps off another's powder move, status moves too, its banner
then "It doesn't affect…" (`flag_guard.gd`), unless the user breaks the
mold. Safety Goggles do it with no banner (`items/safety_goggles.gd`).

- **Given** Sleep Powder or Cotton Spore, **when** it is aimed at an
  Overcoat or a holder of Safety Goggles, **then** "It doesn't affect…",
  nothing done; from a Mold Breaker, the Overcoat is touched, the Goggles
  not; Hypnosis touches both.

Tests: `tests/battle/main_games_moves_test.gd::test_a_powder_move_doesn_t_affect_an_overcoat_or_safety_goggles`

Why: Better than the reference: its Overcoat and Safety Goggles keep off a
weather's damage, Effect Spore and Rage Powder only; the main games, every powder move
(at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki saying
so, none saying otherwise).


### MOV-339 A powder move doesn't affect another Grass type at all

As the reference: the whole move, not only its status, "It doesn't affect
…" (19:210), on another of the Grass type (`is_immune()` of
`move_procedure.gd`): Cotton Spore lowers nothing.

- **Given** Cotton Spore on a Grass type, **when** it is used, **then**
  "It doesn't affect the wild …", its Speed unchanged; on a Water type,
  -2.

Tests: `tests/battle/move_mechanics_test.gd::test_a_powder_move_doesn_t_affect_a_grass_type_at_all`

### MOV-121 Howl raises its allies' Attack too, not a Soundproof's

`WITH_ALLIES` of `self_stat.gd`: its stages on its user, then on each ally
on the field; a sound move, it doesn't touch an ally of Soundproof.

- **Given** a double, **when** Howl is used, **then** its user's Attack
  and its ally's rise by 1; an ally of Soundproof, not; Power-Up Punch
  raises its user's alone.

Tests: `tests/battle/main_games_moves_test.gd::test_howl_raises_its_user_s_allies_attack_too_but_a_soundproof_s`

Why: Better than the reference: its Howl raises its user's Attack alone;
the main games, from Generation VIII on, its allies' too (Bulbapedia and
Poképédia saying so with the generation; the fandom wiki's page gives the
earlier user alone with no generation).


### MOV-122 Moongeist Beam and Sunsteel Strike ignore their target's ability

`BREAKING_MOVES` of `battle.gd`: while one is played, its user breaks the
mold (`battle_abilities.gd`'s `breaks_the_mold`) with no banner, as a
Mold Breaker; `mold_breaking_user` is null again once it is played.

- **Given** a full-HP Sturdy, **when** Sunsteel Strike would knock it out,
  **then** it faints; from Iron Head, it endures the hit at 1 HP.

Tests: `tests/battle/main_games_moves_test.gd::test_sunsteel_strike_ignores_its_target_s_ability`

Why: Better than the reference: its Moongeist Beam and Sunsteel Strike
are plain damaging moves; the main games, they ignore the target's ability
as Mold Breaker does (Bulbapedia, Poképédia and the Pokémon fandom wiki
saying so).


## The field, the team and the stats, Generations VII to IX

`field_and_team_procedures.gd` holds these moves' procedures; each keeps
its reference's name, its power, stages and statuses its own data.

### MOV-420 Glitzy Glow and Baddy Bad hit, then raise Light Screen or Reflect

`wall_blow.gd`, as the reference's: the wall on their user's side, with
its own words and turns (`raise()` of `reflect.gd`: the `battle` config's
`wall_turns`, `light_clay_turns` with a Light Clay).

- **Given** a side without the wall, **when** the move lands, **then** the
  wall is up, "Light Screen raised your team's Special Defense!"; up
  already, it only hits; a doll takes the blow, no wall.

Tests: `tests/battle/hit_then_field_test.gd::test_glitzy_glow_and_baddy_bad_hit_then_raise_their_wall`,
`tests/battle/hit_then_field_test.gd::test_their_wall_stands_5_turns_8_with_a_light_clay_as_reflect_s`,
`tests/battle/hit_then_field_test.gd::test_a_doll_taking_the_blow_keeps_all_that_follows_off`

### MOV-421 Stone Axe and Ceaseless Edge hit, then scatter Stealth Rock or Spikes

`hazard_blow.gd`, as the reference's: on their target's side, with the
words of the move itself (`scatter()` of `stealth_rock.gd` and
`spikes.gd`).

- **Given** a foe, **when** Stone Axe lands, **then** Stealth Rock is
  around its side; there already, it only hits; Ceaseless Edge adds a
  layer of Spikes, three at most, a fourth unsaid.

Tests: `tests/battle/hit_then_field_test.gd::test_stone_axe_hits_then_scatters_stealth_rock_on_its_target_s_side`,
`tests/battle/hit_then_field_test.gd::test_ceaseless_edge_adds_a_layer_of_spikes_three_at_most`,
`tests/battle/hit_then_field_test.gd::test_a_doll_taking_the_blow_keeps_all_that_follows_off`

### MOV-422 Freezy Frost hits, then resets every stage on the field

`freezy_frost.gd`, as the reference's: its user's, its allies' and its
foes' stages, each with Haze's words; one with none isn't told.

- **Given** a double, stages on three Pokémon, **when** it lands, **then**
  all are at 0, three told; none staged, it only hits.

Tests: `tests/battle/hit_then_field_test.gd::test_freezy_frost_hits_then_resets_every_stage_on_the_field`,
`tests/battle/hit_then_field_test.gd::test_freezy_frost_with_no_stage_only_hits`

### MOV-423 Sappy Seed hits, then seeds its target as Leech Seed

`sappy_seed.gd`, as the reference's (`plant()` of `leech_seed.gd`): not
one of the Grass type, seeded already, fainted, or behind a doll, unsaid, nor with a Covert Cloak.

- **Given** a foe, **when** it lands, **then** "… was seeded!", drained at
  the end of the turn; a second lands with no word; a Grass type is only
  hit.

Tests: `tests/battle/hit_then_field_test.gd::test_sappy_seed_hits_then_seeds_its_target_once`,
`tests/battle/hit_then_field_test.gd::test_sappy_seed_leaves_a_grass_type_and_one_knocked_out_unseeded`,
`tests/battle/later_items_test.gd::test_covert_cloak_keeps_sappy_seed_and_eerie_spell_from_acting`

### MOV-424 Sparkly Swirl hits, then cures its user's team

`sparkly_swirl.gd`: the status of each Pokémon of its user's trainer still
standing, on the field or not, and of its allies on the field, each said.

- **Given** its user burned, one benched poisoned, one fainted poisoned,
  **when** it lands, **then** the first two are cured; another trainer's
  ally is cured on the field, not that trainer's benched one.

Tests: `tests/battle/hit_then_field_test.gd::test_sparkly_swirl_hits_then_cures_its_user_s_party`,
`tests/battle/hit_then_field_test.gd::test_sparkly_swirl_cures_another_trainer_s_ally_on_the_field_only`

Why: Better than the reference: its ally is cured though no Pokémon of the
user's trainer has a status, when the reference does nothing; the main
games cure the user's allies with no such test (Bulbapedia and the Pokémon
fandom wiki saying so, none saying otherwise).

### MOV-425 Ice Spinner and Steel Roller hit, then end the terrain

`ice_spinner.gd`, as the reference's: the terrain ends with its words;
Steel Roller fails with none on, and the AI weighs it low then, from the
level that sees a move's kind (3).

- **Given** a terrain, **when** either lands, **then** it ends; without
  one, Ice Spinner only hits, Steel Roller: "But it failed!".

Tests: `tests/battle/hit_then_field_test.gd::test_ice_spinner_and_steel_roller_hit_then_end_the_terrain`,
`tests/battle/hit_then_field_test.gd::test_with_no_terrain_ice_spinner_only_hits_steel_roller_fails`,
`tests/battle/hit_then_field_test.gd::test_the_ai_weighs_steel_roller_low_with_no_terrain_from_level_3`

### MOV-426 Eerie Spell hits, then takes 3 PP from its target's last move

`eerie_spell.gd` (`CUT`), as the reference's: the move its target tried
last, at most the PP left, with Spite's words; a sound move, past a doll; not
from a Covert Cloak's holder.

- **Given** a foe that used Tackle, **when** it lands, **then** Tackle
  loses 3 PP, said; before its first move, it is only hit.

Tests: `tests/battle/hit_then_field_test.gd::test_eerie_spell_hits_then_takes_3_pp_from_its_target_s_last_move`,
`tests/battle/hit_then_field_test.gd::test_eerie_spell_goes_past_a_doll`,
`tests/battle/later_items_test.gd::test_covert_cloak_keeps_sappy_seed_and_eerie_spell_from_acting`

### MOV-427 Upper Hand hits and flinches a foe about to rush

`upper_hand.gd`: its target, yet to act, must plan a damaging move of
priority 1 to 3, its ability's priority counted (Gale Wings); else "But it
failed!". Its flinch (the move's `statuses`) is sure.

- **Given** a foe planning Quick Attack, **when** it is used first,
  **then** the foe is hit and flinches; planning Tackle, a status move or
  a move of priority 4, or having acted, it fails.

Tests: `tests/battle/hit_then_field_test.gd::test_upper_hand_hits_and_flinches_a_foe_rushing_with_a_blow`,
`tests/battle/hit_then_field_test.gd::test_upper_hand_fails_on_any_other_plan`,
`tests/battle/hit_then_field_test.gd::test_upper_hand_fails_on_a_foe_that_already_acted`,
`tests/battle/hit_then_field_test.gd::test_upper_hand_fails_on_a_move_of_priority_4_put_off`,
`tests/battle/hit_then_field_test.gd::test_upper_hand_counts_the_priority_an_ability_gives`

Why: Better than the reference: a move of a priority over 3 makes it fail;
the main games work on 1 to 3 (Bulbapedia and the Pokémon fandom wiki
saying so, none saying otherwise), the reference on any over 0.

### MOV-428 Clear Smog has its own name, played by Haze's procedure

- **Given** a move of effect `clear_smog`, **when** it lands, **then** its
  target alone loses its stages, as with `haze`.

Tests: `tests/battle/hit_then_field_test.gd::test_clear_smog_by_its_own_name_resets_its_target_alone`,
`tests/battle/hit_then_field_test.gd::test_the_service_has_each_procedure`

### MOV-429 A move that does nothing says nothing

`do_nothing.gd`, as the reference's; Celebrate, given this effect, still
congratulates the player.

- **Given** a move of effect `do_nothing`, **when** it is used, **then**
  only its use is said; Celebrate: "Congratulations, Ash!".

Tests: `tests/battle/hit_then_field_test.gd::test_do_nothing_says_nothing_but_celebrate_congratulates`

### MOV-430 Clangorous Soul and Fillet Away raise their stats for a part of their HP

`hp_for_stats.gd`: their stages (the move's `stat_changes`, else
Clangorous Soul's five by 1, Fillet Away's Attack, Special Attack and
Speed by 2), then a third or half their user's max HP lost, rounded down,
unsaid. The AI weighs each low when it would fail, from level 1.

- **Given** a user at full HP, **when** Clangorous Soul is used, **then**
  its five stats are at +1, a third of its HP gone; Fillet Away: three
  stats at +2, half its HP gone.
- **Given** a user with just the HP it costs, or none of whose stats can
  rise, **when** it is used, **then** "But it failed!"; with 1 HP more, or
  one stat that can rise, it works.

Tests: `tests/battle/team_and_stats_moves_test.gd::test_clangorous_soul_raises_five_stats_for_a_third_of_its_hp`,
`tests/battle/team_and_stats_moves_test.gd::test_fillet_away_raises_three_stats_once_by_two_for_half_its_hp`,
`tests/battle/team_and_stats_moves_test.gd::test_the_move_s_own_stages_win`,
`tests/battle/team_and_stats_moves_test.gd::test_they_fail_at_the_hp_they_cost_not_one_above`,
`tests/battle/team_and_stats_moves_test.gd::test_they_fail_when_none_of_their_stats_can_rise`,
`tests/battle/team_and_stats_moves_test.gd::test_the_ai_weighs_low_a_move_that_would_fail`

Why: Better than the reference: its Fillet Away raises its stages again
after the move's own; its Clangorous Soul reads a third as 0.33 and faints
a user at exactly a third. The main games raise by 2 once, and fail at a
third (Bulbapedia, and Poképédia or the Pokémon fandom wiki, saying so,
none saying otherwise).

### MOV-431 Take Heart raises its stats and cures its user

`take_heart.gd`, as the reference's: the move's own stages, then its
user's status, said.

- **Given** a burned user, **when** it is used, **then** its stats rise
  and its burn is cured.

Tests: `tests/battle/team_and_stats_moves_test.gd::test_take_heart_raises_its_stats_and_cures_its_user`

### MOV-432 Life Dew and Jungle Healing heal the team a quarter

`team_heal.gd`, as the reference's: `heal`, a quarter of the max HP of its
user and of each ally on the field, a doll or not; Jungle Healing then
cures the status of each. The AI weighs them by the HP they would give
back, twice, and 1 more for each status Jungle Healing cures.

- **Given** a double, both hurt, **when** Life Dew is used, **then** each
  gets back a quarter; Jungle Healing cures them too, at full HP or not;
  no foe is touched.

Tests: `tests/battle/team_and_stats_moves_test.gd::test_life_dew_heals_its_user_and_its_ally_a_quarter`,
`tests/battle/team_and_stats_moves_test.gd::test_jungle_healing_cures_them_too_at_full_hp_or_not`,
`tests/battle/team_and_stats_moves_test.gd::test_they_worked_if_they_healed_or_jungle_healing_cured`,
`tests/battle/team_and_stats_moves_test.gd::test_the_ai_weighs_the_team_s_heals_by_the_hp_they_give`

### MOV-433 Stuff Cheeks eats its berry, then raises Defense by 2

`eat_berries.gd`: the berry its user holds eaten whatever its HP and
whatever keeps it from eating (Unnerve, Magic Room), used up, then the
stage (the move's `stat_changes`, else +2). With no berry held it can't be
chosen, "You can't use this move!" (`refusal()` of `move_procedure.gd`,
asked by `move_refusal()` of `battle_field.gd`: the menu, the choice, the
AI; with no other move left, Struggle); its berry lost since, "But it
failed!".

- **Given** a user holding a Sitrus Berry, **when** it is used, **then**
  the berry's HP come back, its Defense is at +2, the berry is gone for
  good; its Cheek Pouch heals it once; what Symbiosis hands it stays.

Tests: `tests/battle/team_and_stats_moves_test.gd::test_stuff_cheeks_eats_its_berry_then_raises_defense_by_two`,
`tests/battle/team_and_stats_moves_test.gd::test_stuff_cheeks_wakes_cheek_pouch_once`,
`tests/battle/team_and_stats_moves_test.gd::test_a_berry_with_no_effect_of_its_own_is_eaten_and_used_up_too`,
`tests/battle/team_and_stats_moves_test.gd::test_what_symbiosis_gives_in_its_place_is_kept`,
`tests/battle/team_and_stats_moves_test.gd::test_stuff_cheeks_can_t_be_chosen_without_a_berry`,
`tests/battle/team_and_stats_moves_test.gd::test_the_ai_leaves_out_a_move_refused_and_struggle_comes_with_none_left`

Why: Better than the reference: Unnerve and Magic Room don't stop it, as
the main games (Bulbapedia and the Pokémon fandom wiki saying so, none
saying otherwise).

### MOV-434 Teatime has everyone on the field eat their berry

`eat_berries.gd`: "It's teatime! Everyone dug in to their Berries!", then
each Pokémon it reaches, its user included, behind a doll or not, eats the
berry it holds as Stuff Cheeks does; none holds one: "But nothing
happened!".

- **Given** two holding berries, one behind a doll, **when** it is used,
  **then** both berries are eaten and gone, other items kept.

Tests: `tests/battle/team_and_stats_moves_test.gd::test_teatime_has_everyone_eat_even_behind_a_doll`,
`tests/battle/team_and_stats_moves_test.gd::test_teatime_with_no_berry_does_nothing`

Why: Better than the reference: its berries are eaten but stay held, to be
eaten again; the main games use them up (Bulbapedia, Poképédia and the
Pokémon fandom wiki saying they are consumed).

### MOV-435 Corrosive Gas melts the items around its user

`corrosive_gas.gd`: each Pokémon next to its user loses its item, "…
corroded …'s …!" by both Pokémon's sides, back after the battle; not
through Sticky Hold, a doll, nor an item held for good (`can_lose()` of
`battle_items.gd`). With none to melt, "But it failed!".

- **Given** a double, **when** it is used, **then** its ally's and its
  foes' items are gone, its own kept; Recycle and Harvest bring none back.

Tests: `tests/battle/team_and_stats_moves_test.gd::test_corrosive_gas_melts_the_items_around_it_till_the_battle_s_end`,
`tests/battle/team_and_stats_moves_test.gd::test_corrosive_gas_leaves_a_sticky_hold_s_item`,
`tests/battle/team_and_stats_moves_test.gd::test_corrosive_gas_fails_with_no_item_to_melt`

Why: Better than the reference: Recycle gives the item back there; the
main games keep it melted till the battle's end (Bulbapedia and Poképédia
saying so, none saying otherwise).

### MOV-436 Doodle gives its target's ability to its user and its allies

`doodle.gd`, as the reference's: each of its user's side on the field, its
user first, "… acquired …!"; not one that has it already or whose ability
can't change; "But it failed!" when none can take it.

- **Given** a double and a foe of Levitate, **when** it is used, **then**
  its user and its ally have Levitate; again, it fails; an ally of
  Multitype keeps it.

Tests: `tests/battle/team_and_stats_moves_test.gd::test_doodle_gives_its_user_and_its_ally_the_target_s_ability`,
`tests/battle/team_and_stats_moves_test.gd::test_doodle_leaves_an_ability_that_can_t_change_and_fails_on_one_not_given`

### MOV-437 Dragon Cheer raises its allies' critical stage, twice for a Dragon

`dragon_cheer.gd` and `effects/dragon_cheer.gd`: "… is getting pumped!",
one critical stage, two for a Dragon type; a Focus Energy, so neither adds
to the other, Baton Pass passes it and Psych Up copies it, its stages
kept. "But it failed!" with no ally, or with one that has either. The AI
weighs it low then, from level 1.

- **Given** a double, **when** it is used, **then** its ally's critical
  stage is 1, a Dragon's 2, and stays so whatever its type becomes.

Tests: `tests/battle/team_and_stats_moves_test.gd::test_dragon_cheer_gives_its_ally_a_critical_stage_two_to_a_dragon`,
`tests/battle/team_and_stats_moves_test.gd::test_dragon_cheer_fails_with_no_ally_or_one_focused_already`,
`tests/battle/team_and_stats_moves_test.gd::test_dragon_cheer_is_passed_and_copied_with_its_own_stages`,
`tests/battle/team_and_stats_moves_test.gd::test_the_ai_weighs_dragon_cheer_by_its_allies`

Why: Better than the reference: it reads the ally's type at each blow; the
main games, as the move is used (Bulbapedia and the Pokémon fandom wiki
saying so, none saying otherwise).

### MOV-438 Jaw Lock hits, then neither its user nor its target can leave

`jaw_lock.gd`: Mean Look's effect on both, each held by the other, "… can
no longer escape!" for each; one of them held so already, neither is.

- **Given** a foe, **when** it lands, **then** both are held; one gone, the
  other is free; the foe knocked out, or its doll hit, no one is held.

Tests: `tests/battle/lasting_moves_test.gd::test_jaw_lock_holds_its_user_and_its_target`,
`tests/battle/lasting_moves_test.gd::test_jaw_lock_holds_neither_when_one_is_held_already`,
`tests/battle/lasting_moves_test.gd::test_jaw_lock_s_user_is_free_once_its_target_is_gone`,
`tests/battle/lasting_moves_test.gd::test_jaw_lock_holds_no_one_when_its_target_faints_or_has_a_doll`

Why: Better than the reference: its user is held by itself, so it stays
held once its target is gone; the main games free both (Bulbapedia and
Poképédia saying so, none saying otherwise).

### MOV-439 No Retreat raises every stat, once, for its user staying in

`no_retreat.gd` and `effects/no_retreat.gd`, as the reference's: its own
stages, then its user can neither run away nor switch out, unsaid; so held,
"But it failed!". A Ghost, or one held by another move, is not held by it
and uses it again. Not passed by Baton Pass.

- **Given** its user, **when** it uses it twice, **then** its stats rise
  once, then it fails; held by Mean Look, they rise twice.

Tests: `tests/battle/lasting_moves_test.gd::test_no_retreat_raises_its_user_holds_it_and_works_once`,
`tests/battle/lasting_moves_test.gd::test_no_retreat_again_and_again_for_a_ghost_or_one_held_already`,
`tests/battle/lasting_moves_test.gd::test_no_retreat_s_hold_is_not_passed_on`,
`tests/battle/lasting_moves_test.gd::test_the_ai_weighs_low_those_that_would_fail`

### MOV-440 Octolock holds its target and wears down its defenses

`octolock.gd` and `effects/octolock.gd`, as the reference's: one of Bind's
kind with no end, so it fails on a target bound already and Rapid Spin
frees from it; at each end of turn, its words, then Defense and Special
Defense by -1, no HP lost. Gone with its user.

- **Given** a target, **when** two turns end, **then** both stats are at
  -2 and it can't switch out; its user gone, it is free.

Tests: `tests/battle/lasting_moves_test.gd::test_octolock_holds_its_target_and_wears_it_down_each_turn`,
`tests/battle/lasting_moves_test.gd::test_octolock_ends_with_its_user_gone`,
`tests/battle/lasting_moves_test.gd::test_the_ai_weighs_low_those_that_would_fail`

### MOV-441 Salt Cure hits, then hurts its target each turn

`coating.gd` and `effects/salt_cure.gd`, as the reference's: "… is being
salt cured!", then 1/8 of its max HP at each end of turn, 1/4 of the Water
or Steel type, "… is hurt by Salt Cure!", until it leaves. Magic Guard
loses nothing; coated already, its doll hit or with a Covert Cloak, it is
only hit.

- **Given** a Normal, a Water and a Steel type, **when** a turn ends,
  **then** they lose 1/8, 1/4 and 1/4.

Tests: `tests/battle/lasting_moves_test.gd::test_salt_cure_hurts_each_turn_twice_as_much_water_and_steel`,
`tests/battle/lasting_moves_test.gd::test_salt_cure_leaves_magic_guard_and_a_doll_s_holder_alone`,
`tests/battle/lasting_moves_test.gd::test_a_covert_cloak_keeps_the_salt_off`

### MOV-442 Syrup Bomb hits, then lowers its target's Speed for 3 turns

`coating.gd` and `effects/syrup_bomb.gd` (`TURNS`), as the reference's: "…
got covered in sticky candy syrup!", then Speed by -1 at each end of turn,
the one it is hit in included; not put again while it lasts, nor kept off
by a Covert Cloak.

- **Given** a foe hit, **when** five turns end, **then** its Speed is at -3.

Tests: `tests/battle/lasting_moves_test.gd::test_syrup_bomb_lowers_speed_for_three_turns`,
`tests/battle/lasting_moves_test.gd::test_a_covert_cloak_does_not_stop_the_syrup`,
`tests/battle/lasting_moves_test.gd::test_salt_cure_leaves_magic_guard_and_a_doll_s_holder_alone`

### MOV-443 Tar Shot has the Fire type hit its target twice as hard

`tar_shot.gd` and `effects/tar_shot.gd`, as the reference's: its stages,
then the Fire type's factor on its target's first type doubled, once,
unsaid, until it leaves; one of no type stays neutral; "But it failed!" on
a doll.

- **Given** a target of two types, **when** it lands twice, **then** Speed
  is at -2 and Fire hits it ×2, not ×4, against before.

Tests: `tests/battle/lasting_moves_test.gd::test_tar_shot_doubles_the_fire_type_once`,
`tests/battle/lasting_moves_test.gd::test_tar_shot_leaves_fire_neutral_on_a_target_of_no_type`,
`tests/battle/lasting_moves_test.gd::test_tar_shot_does_nothing_to_a_doll_s_holder`

### MOV-444 Shed Tail leaves a doll to the one coming in

`shed_tail.gd` and `effects/shed_tail.gd`, as the reference's: Substitute
for half its user's max HP, which leaves as by U-turn, held or not. The one
coming has the doll, a quarter of its own max HP, and nothing else of its
user's; entry hazards hurt it all the same. "But it failed!" with no one to
come; Substitute's words with half its HP or less, or a doll already.

- **Given** its user, **when** it lands, **then** the player chooses who
  comes, whose doll takes the next blow.

Tests: `tests/battle/lasting_moves_test.gd::test_shed_tail_leaves_its_doll_to_the_one_the_player_sends`,
`tests/battle/lasting_moves_test.gd::test_shed_tail_s_doll_does_not_stop_the_hazards`,
`tests/battle/lasting_moves_test.gd::test_shed_tail_fails_with_no_one_to_come_too_little_hp_or_a_doll`,
`tests/battle/lasting_moves_test.gd::test_the_ai_weighs_low_those_that_would_fail`

### MOV-445 Revival Blessing brings a fainted Pokémon back with half its HP

`revival_blessing.gd` and `battle_revive.gd`, as the reference's: one of
its user's trainer, not an egg, "… was revived and is ready to fight
again!". The player chooses whom right after the move (BTL-310); another
trainer's is the first of the highest level. Its place still empty, it is
back on it, its action of the turn lost. "But it failed!" with none
fainted; the AI weighs it low then.

- **Given** a trainer's with three fainted, **when** it uses it, **then**
  the one of the highest level has half its max HP.
- **Given** the Nuzlocke mode, **when** the player's uses it, **then** it
  fails.

Tests: `tests/battle/lasting_moves_test.gd::test_revival_blessing_waits_for_the_player_to_choose_a_fainted_one`,
`tests/battle/lasting_moves_test.gd::test_revival_blessing_fails_with_no_one_fainted_or_a_nuzlocke_s`,
`tests/battle/lasting_moves_test.gd::test_a_trainer_s_revives_its_highest_level`,
`tests/battle/lasting_moves_test.gd::test_one_revived_on_its_empty_place_is_back_its_action_lost`,
`tests/battle/lasting_moves_test.gd::test_an_egg_is_not_fainted`,
`tests/battle/lasting_moves_test.gd::test_the_ai_weighs_low_those_that_would_fail`

Why: a game's own mode, the Nuzlocke one revives no one by an item either.

## Generations 8 and 9: power, damage and blows

The procedures of `newer_procedures.gd`, beside the others.

### MOV-370 A three-hits move strikes three times

`3hits` (Triple Dive, Surging Strikes): `multi_hit`, always three blows,
whatever `multi_hit_counts` says; Surging Strikes' critical hits are its
data's (`critical_rate`).

- **Given** Triple Dive on a Fire type, **when** it is used, **then**
  three blows, "It's super effective!" once, "Hit 3 times!".

Tests: `tests/battle/newer_blows_test.gd::test_a_three_hits_move_always_strikes_three_times_its_effectiveness_said_once`

### MOV-371 Population Bomb strikes up to ten times, each blow after the first drawing its accuracy

As the reference: `triple_kick`, ten blows of the same power. A miss ends
it; so does its target or its user fainting. With Skill Link, ten blows
and no more accuracy drawn; with the Loaded Dice, 4 to 10 drawn and no more
accuracy either; both, Skill Link's. The effectiveness is said at the tenth
blow, or at the one its target faints from.

- **Given** Population Bomb at 90 accuracy, **when** its fourth blow
  misses, **then** three blows, "{pokemon} avoided the attack!", "Hit 3
  times!".

Tests: `tests/battle/newer_blows_test.gd::test_population_bomb_strikes_ten_times_with_the_same_power`,
`tests/battle/newer_blows_test.gd::test_population_bomb_draws_its_accuracy_before_each_blow_and_a_miss_ends_it`,
`tests/battle/newer_blows_test.gd::test_population_bomb_with_skill_link_draws_its_accuracy_once`,
`tests/battle/newer_blows_test.gd::test_population_bomb_with_the_loaded_dice_strikes_4_to_10_times_with_no_more_accuracy`,
`tests/battle/newer_blows_test.gd::test_population_bomb_stops_once_its_target_faints_its_effectiveness_said`

### MOV-372 Scale Shot changes its user's stages once, after its blows

`scale_shot`: `multi_hit`, its `stat_changes` (Speed +1, Defense −1) on its
user, once.

- **Given** Scale Shot drawn to 4, **when** it is used, **then** four
  blows, then its user's Speed +1 and Defense −1, its target's unchanged.

Tests: `tests/battle/newer_blows_test.gd::test_scale_shot_changes_its_user_s_stages_once_after_its_blows`

### MOV-373 Double Iron Bash strikes twice, twice as hard and surely on a Minimized target

`double_iron_bash`: `2hits`, with Stomp's rule, as the reference's.

- **Given** a target that used Minimize, **when** Double Iron Bash is used,
  **then** 120 power for each blow, and it cannot miss.

Tests: `tests/battle/newer_blows_test.gd::test_double_iron_bash_strikes_twice_and_doubles_and_never_misses_a_minimized_target`

### MOV-374 Water Shuriken's power and blows follow its user's form

`water_shuriken`: `multi_hit`, but where the `battle` config's `form_moves`
names its user's species and form (`greninja/1`), or its species alone, it
has the `power` and `blows` given there: three blows of 20 from
Ash-Greninja. The species and form are those its user looks like: a Pokémon
transformed counts.

- **Given** a Greninja of form 1, **when** it uses Water Shuriken,
  **then** three blows of 20 power; of form 0, 2 to 5 of 15.
- **Given** a form given a power and no blows, **then** its power, and
  blows drawn as any multi-hit move's.

Tests: `tests/battle/newer_blows_test.gd::test_water_shuriken_strikes_as_a_multi_hit_move_but_from_its_form`,
`tests/battle/newer_blows_test.gd::test_the_config_gives_water_shuriken_its_form_s_blows`

### MOV-375 Triple Arrows draws its flinch and its stage apart

`triple_arrows`: 30 % for its status, 50 % for its stage, whatever the
`chance` its data gives; each drawn for each target, its user's effects
counting (Serene Grace: 60 % and always). Sheer Force takes both off.

- **Given** Triple Arrows, **when** it is used 400 times, **then** a flinch in about 30 %,
  Defense −1 in about 50 %, both in about 15 %.

Tests: `tests/battle/newer_blows_test.gd::test_triple_arrows_draws_its_flinch_and_its_stage_apart`,
`tests/battle/newer_blows_test.gd::test_triple_arrows_counts_serene_grace_on_both`,
`tests/battle/newer_blows_test.gd::test_triple_arrows_draws_for_each_target_apart`

Why: the reference draws each once for all its targets; the engine draws
every added effect for each target (MOV-004).

### MOV-376 Steel Beam costs its user half its max HP, hit or missed

`steel_beam`: Mind Blown's rule (`HALF_MAX_HP` of `recoil.gd`), rounded up,
none from a Magic Guard; but a Pokémon of Damp does not stop it
(`STOPPED_BY_DAMP`: Mind Blown alone).

- **Given** Steel Beam that misses, **when** it is used, **then** its user
  loses half its max HP.
- **Given** a Pokémon of Damp on the field, **when** Steel Beam is used,
  **then** it hits.

Tests: `tests/battle/newer_power_test.gd::test_steel_beam_costs_half_its_user_s_max_hp_hit_or_missed`,
`tests/battle/newer_power_test.gd::test_steel_beam_spares_a_magic_guard_and_no_damp_stops_it`

Why: Better than the reference: its Steel Beam fails with Damp on the field;
the main games' Damp stops Self-Destruct, Explosion, Mind Blown and Misty
Explosion only (Poképédia and the Pokémon fandom wiki listing those four).

### MOV-377 Hard Press, Grav Apple and Infernal Parade follow the target or the field

`hard_press`: Wring Out's power, 100 at most, 1 at least. `grav_apple`: 1.5
times its power under Gravity, rounded down. `infernal_parade`: twice its
power on a target with a status.

- **Given** a target at half its HP, **when** Hard Press is used, **then**
  50 power.
- **Given** Gravity, **when** Grav Apple (85) is used, **then** 127 power.
- **Given** a burnt target, **when** Infernal Parade (60) is used,
  **then** 120 power; its user burnt, 60.

Tests: `tests/battle/newer_power_test.gd::test_hard_press_has_100_power_at_full_hp_and_1_at_least`,
`tests/battle/newer_power_test.gd::test_grav_apple_has_half_more_power_under_gravity`,
`tests/battle/newer_power_test.gd::test_infernal_parade_doubles_on_a_status_and_bitter_malice_does_not`

### MOV-378 Bitter Malice only lowers its target's Attack

`bitter_malice` is `basic`: its power stays its own on a target with a
status.

- **Given** a burnt target, **when** Bitter Malice (75) is used, **then**
  75 power, and its Attack −1.

Tests: `tests/battle/newer_power_test.gd::test_infernal_parade_doubles_on_a_status_and_bitter_malice_does_not`

Why: Better than the reference: it doubles its power on a status, the rule
of Legends: Arceus; from Scarlet and Violet on it lowers the Attack instead
(Poképédia and the Pokémon fandom wiki saying so).

### MOV-379 Collision Course and Electro Drift hit a third harder when super effective

`super_duper_effective`: its damage × 5461 / 4096, rounded down, when the
target's types make it super effective.

- **Given** a target it is super effective on, **when** Collision Course is
  used, **then** 1.333 times the damage of a plain move of its power; on
  any other, the same.

Tests: `tests/battle/newer_power_test.gd::test_a_super_duper_effective_move_hits_a_third_harder_only_when_super_effective`

### MOV-380 The genies' storms never miss in rain

`genies_storm` (Bleakwind, Wildbolt and Sandsear Storm): sure in a rain that
is felt, its own accuracy in any other weather, harsh sunlight included.

- **Given** rain, **when** Bleakwind Storm (80) is used, **then** it cannot
  miss; under a Cloud Nine, or in the sun, 80.

Tests: `tests/battle/newer_power_test.gd::test_a_genie_s_storm_never_misses_in_rain_and_keeps_its_accuracy_in_the_sun`,
`tests/battle/newer_power_test.gd::test_a_genie_s_storm_may_miss_in_a_rain_no_one_feels`

### MOV-381 `custom_stats_based` is Psyshock's other name

The reference's name for the moves hitting with one stat against another
category's (Psyshock, Psystrike, Secret Sword): the engine's `psyshock`.

- **Given** a special move of `custom_stats_based`, **when** its target's
  Special Defense doubles, **then** the same damage; its Defense, less.

Tests: `tests/battle/newer_power_test.gd::test_custom_stats_based_is_psyshock_s_other_name`

### MOV-382 The AI weighs these moves for the blows they may land

From level 3, as the other multi-hit moves: 3 for `3hits`, 2 for Double
Iron Bash, 3.1 for Scale Shot and Water Shuriken (4.5 with the Loaded Dice,
5 with Skill Link; its form's blows where `form_moves` sets them), 6 for
Population Bomb (7 with the Loaded Dice, 10 with Skill Link).

- **Given** a trainer's AI of level 3, **when** it weighs Population Bomb,
  **then** as one blow of six times its power.

Tests: `tests/battle/newer_blows_test.gd::test_the_ai_weighs_the_blows_each_may_land`,
`tests/battle/newer_blows_test.gd::test_the_ai_weighs_water_shuriken_s_blows_from_its_form`

### MOV-383 Psyblade has half more power on an Electric Terrain

`terrain_boosting`: 1.5 times its power, rounded down, while the terrain its
move is given in `TERRAINS` is on, its user grounded or not, as the
reference's.

- **Given** an Electric Terrain, **when** Psyblade (80) is used, **then**
  120 power, from a Flying type too; on another terrain, 80.

Tests: `tests/battle/newer_terrain_test.gd::test_psyblade_has_half_more_power_on_an_electric_terrain_its_user_grounded_or_not`,
`tests/battle/newer_terrain_test.gd::test_another_terrain_boosting_move_keeps_its_power`

### MOV-384 Terrain Pulse takes the terrain's type, and doubles from a user it reaches

`terrain_pulse`: Electric, Grass, Fairy or Psychic by the terrain, its user
grounded or not, as the reference's; twice its power only when the terrain
reaches its user (`on_terrain()`: grounded, not out of reach). The move
played is a copy, so its immunities and its same type's bonus follow.

- **Given** a Grassy Terrain, **when** a grounded user uses Terrain Pulse
  (50), **then** a Grass move of 100; from a Flying type, a Grass move of
  50; with no terrain, a Normal move of 50.

Tests: `tests/battle/newer_terrain_test.gd::test_terrain_pulse_takes_the_terrain_s_type_and_doubles_from_a_grounded_user`

### MOV-385 Expanding Force strikes every foe next to its user on a Psychic Terrain

`expanding_force`: from a user a Psychic Terrain reaches, 1.5 times its
power, on every foe next to it, whomever it was aimed at. Each foe is
reached, protected and hit on its own; several, the spread's factor on each
(`spread_factor`), as any spread move.

- **Given** a double on a Psychic Terrain, **when** a grounded user uses
  Expanding Force on one foe, **then** both are hit at 120 power times the
  spread's factor; one of them protected, the other alone.
- **Given** a Flying user, or no Psychic Terrain, **when** it is used,
  **then** the foe aimed at alone, at 80.

Tests: `tests/battle/newer_terrain_test.gd::test_expanding_force_strikes_one_foe_with_its_power_off_a_psychic_terrain`,
`tests/battle/newer_terrain_test.gd::test_expanding_force_strikes_every_foe_half_harder_on_a_psychic_terrain`,
`tests/battle/newer_terrain_test.gd::test_expanding_force_spares_a_protected_foe_and_is_whole_on_the_one_left`

Why: Better than the reference: it hits the second foe past its accuracy
and its protections, and neither with the spread's factor.

### MOV-386 Rising Voltage doubles on a target an Electric Terrain reaches

`rising_voltage`: the target alone counts, its user grounded or not.

- **Given** an Electric Terrain, **when** Rising Voltage (70) is used on a
  grounded target, **then** 140 power; on a Flying type, 70.

Tests: `tests/battle/newer_terrain_test.gd::test_rising_voltage_doubles_on_a_target_an_electric_terrain_reaches`

### MOV-387 Misty Explosion is an Explosion with half more power on a Misty Terrain

`misty_explosion`: Explosion's rules (its user faints; Damp stops it;
Parental Bond strikes it once), 1.5 times its power on a Misty Terrain, its
user grounded or not, as the reference's.

- **Given** a Misty Terrain, **when** Misty Explosion (100) is used,
  **then** 150 power, and its user faints.
- **Given** a Pokémon of Damp on the field, **when** it is used, **then**
  "But it failed!", its user standing.

Tests: `tests/battle/newer_terrain_test.gd::test_misty_explosion_has_half_more_power_on_a_misty_terrain_and_faints_its_user`,
`tests/battle/newer_terrain_test.gd::test_damp_stops_misty_explosion_and_parental_bond_strikes_it_once`

### MOV-388 Grassy Glide goes first on a Grassy Terrain

`grassy_glide`: `basic`; the terrain gives it priority + 1
(`move_priority()` of `effects/terrain.gd`) from a user it reaches.

- **Given** a Grassy Terrain, **when** a slower grounded Pokémon uses Grassy
  Glide, **then** it strikes before a foe's move of priority 0; from a
  Flying type, or with no terrain, by its speed.

Tests: `tests/battle/newer_terrain_test.gd::test_grassy_glide_goes_first_on_a_grassy_terrain_from_a_grounded_user`,
`tests/battle/newer_terrain_test.gd::test_a_slower_grassy_glide_strikes_before_a_faster_foe`

### MOV-389 Last Respects adds its power for each time its party fainted

`last_respects`: its power × (1 + the faints of its user's trainer's
Pokémon in the battle, `ko` of their `damage_taken`), 101 times at most. One
revived and fainted again counts twice; another trainer's of the same side
does not count.

- **Given** two faints in its user's party, **when** Last Respects (50) is
  used, **then** 150 power.

Tests: `tests/battle/newer_turn_test.gd::test_last_respects_adds_its_power_for_each_time_its_party_fainted`,
`tests/battle/newer_turn_test.gd::test_last_respects_goes_up_to_101_times_its_power`

### MOV-390 Lash Out doubles when a stat of its user fell this turn

`lash_out` reads `lowered_on` of `WgBattler`: the last turn a stage of its
changed down (`change_stage()`), by its own move or another's. A stage kept
from falling, or at its bound, does not count; leaving the field forgets it.

- **Given** a user whose Speed fell, then its Attack rose, this turn,
  **when** it uses Lash Out (75), **then** 150 power; the turn after, 75.

Tests: `tests/battle/newer_turn_test.gd::test_lash_out_doubles_when_a_stat_of_its_user_fell_this_turn`,
`tests/battle/newer_turn_test.gd::test_a_stage_kept_from_changing_does_not_count`,
`tests/battle/newer_turn_test.gd::test_a_pokemon_leaving_the_field_forgets_its_stats_changed`

Why: Better than the reference: it reads the last change alone, so a rise
after the fall hides it; the main games count any fall of the turn.

### MOV-391 Burning Jealousy burns, Alluring Voice confuses, those a stat of which rose this turn

`burning_jealousy`, `alluring_voice`: `basic`, then a burn or a confusion,
no draw, for each target whose `raised_on` is this turn, whatever the
move's `statuses` say. Behind a doll, nothing.

- **Given** two foes, one with a stat risen this turn, **when** Burning
  Jealousy hits both, **then** that one alone is burnt, a stat of its fallen
  since or not.

Tests: `tests/battle/newer_turn_test.gd::test_burning_jealousy_and_alluring_voice_touch_only_those_risen_this_turn`,
`tests/battle/newer_turn_test.gd::test_a_rise_of_the_turn_before_does_not_count_nor_one_behind_a_doll`

Why: Better than the reference: it reads the last change alone, as for Lash
Out.

### MOV-392 Fishious Rend doubles on a target that has not acted

`fishious_rend` (Fishious Rend, Bolt Beak): twice its power on a target
that has not acted this turn, one sent out this turn included, even if it
acted on its last turn out: every Pokémon's `acted` is cleared as a turn
starts, on the field or not (Payback reads it too).

- **Given** a faster user, **when** it uses Fishious Rend, **then** twice
  its power; a slower one, its power.
- **Given** a foe switching, **when** Fishious Rend hits the one sent out,
  **then** twice its power.

Tests: `tests/battle/newer_turn_test.gd::test_fishious_rend_doubles_on_a_target_that_has_not_acted`,
`tests/battle/newer_turn_test.gd::test_fishious_rend_doubles_on_a_target_sent_out_this_turn_having_acted_before`

### MOV-393 Make It Rain scatters coins for each target it hurt

`make_it_rain`: `self_stat` (its user's Special Attack −1, once), then Pay
Day's rule: its user's level × 5 for each target, "Coins were scattered
everywhere!" once; the player's party alone.

- **Given** a double, **when** the player's Pokémon of level 50 hits both
  foes, **then** 500 coins, and its Special Attack −1.
- **Given** a foe's, or an ally trainer's, **when** it is used, **then**
  no coins and no words.

Tests: `tests/battle/newer_turn_test.gd::test_make_it_rain_scatters_coins_for_each_target_and_lowers_its_user_s_stat`,
`tests/battle/newer_turn_test.gd::test_make_it_rain_of_a_foe_or_an_ally_trainer_scatters_nothing`

### MOV-394 Body Press hits with its user's Defense

`body_press`: the damage reads its user's Defense and that stat's stages
(`attacking` of `damage()`); a critical hit leaves those stages out when
lowered, as any move's. What changes its user's Attack (Choice Band, Huge
Power, a burn) still does.

- **Given** a user of 100 Attack and 200 Defense, **when** it uses Body
  Press, **then** the damage of a plain move from 200 Attack; its Attack's
  stages change nothing, its Defense's do.
- **Given** its user's Defense raised by 2, **when** Body Press is a
  critical hit, **then** more damage than a critical hit with it unchanged;
  lowered by 2, as much.

Tests: `tests/battle/newer_forms_test.gd::test_body_press_hits_with_its_user_s_defense_and_its_stages`,
`tests/battle/newer_forms_test.gd::test_a_critical_body_press_leaves_its_user_s_lowered_defense_out_not_its_raised`,
`tests/battle/newer_forms_test.gd::test_a_choice_band_strengthens_body_press`

Why: Better than the reference: its critical hit leaves the raised stages
out too, and may hurt less than a plain one after Iron Defense; no wiki
says so of Body Press.

### MOV-395 Shell Side Arm strikes as the category that hits harder

`shell_side_arm`: physical, and making contact, when its user's Attack over
its target's Defense, each with its stages, is more than its Special Attack
over the Special Defense; special on a tie, making none. A copy of the move
is played with that category, so the walls, the abilities and the items read
it.

- **Given** a user whose Attack is the better, **when** it uses Shell Side
  Arm on a Rough Skin, **then** a physical blow, and it is hurt by the
  skin; its Special Attack the better, a special blow, unhurt.

Tests: `tests/battle/newer_forms_test.gd::test_shell_side_arm_strikes_as_the_harder_category_special_on_a_tie`,
`tests/battle/newer_forms_test.gd::test_shell_side_arm_struck_physically_meets_a_contact_ability`

Why: Better than the reference: it reckons both damages, each with its own
draws, so the weaker category may win by luck.

### MOV-396 Dragon Darts shares its two darts between two foes

`dragon_darts`: in a single battle, both darts on its target. Else one on
its target, one on an ally next to it (drawn if it has two), each reached,
protected and immune on its own; if one is not reached, both darts on the
other. Both on its target too when it is its user's ally, or draws the moves
to itself (Follow Me). Then "Hit {count} time(s)!". Parental Bond adds none.

- **Given** a double, **when** Dragon Darts is used, **then** one blow on
  each foe, "Hit 2 times!".
- **Given** one foe protected, or immune, or fainted, **when** it is used,
  **then** two blows on the other.

Tests: `tests/battle/newer_effects_test.gd::test_dragon_darts_strikes_a_lone_target_twice`,
`tests/battle/newer_effects_test.gd::test_dragon_darts_strikes_each_foe_of_a_pair_once`,
`tests/battle/newer_effects_test.gd::test_dragon_darts_strikes_twice_the_one_left_of_a_pair`,
`tests/battle/newer_effects_test.gd::test_dragon_darts_strikes_twice_its_ally_or_who_draws_the_moves`

Why: Better than the reference: its second dart, kept off the second foe,
is lost, and "Hit 1 time!" is not said.

### MOV-397 Fickle Beam goes all out three times in ten

`fickle_beam`: once it reached its target, 30 %: "{pokemon} is going all
out for this attack!" (100066:1758), then twice its power. Missed or kept
off, nothing is drawn nor said. The AI reads its power undoubled.

- **Given** Fickle Beam, **when** it is used 400 times, **then** about 120
  said so, those alone doubled.

Tests: `tests/battle/newer_effects_test.gd::test_fickle_beam_goes_all_out_30_times_in_100_said_and_twice_as_strong`,
`tests/battle/newer_effects_test.gd::test_a_fickle_beam_kept_off_draws_and_says_nothing`,
`tests/battle/newer_effects_test.gd::test_the_words_of_these_moves_are_studio_s`

Why: Better than the reference: it says Razor Wind's line.

### MOV-398 Poltergeist needs its target's item, and names it

`poltergeist`: "But it failed!" when its target holds no item that works
(`active_item()`: none under Klutz, Embargo or Magic Room); else "{pokemon}
is about to be attacked by its {item}!" (100066:1470) once it reached it,
before the blow.

- **Given** a target holding Leftovers, **when** Poltergeist hits it,
  **then** the words, then the blow; holding nothing, it fails.

Tests: `tests/battle/newer_effects_test.gd::test_poltergeist_names_its_target_s_item_before_its_blow`,
`tests/battle/newer_effects_test.gd::test_poltergeist_fails_on_a_target_with_no_item_that_works`,
`tests/battle/newer_effects_test.gd::test_the_words_of_these_moves_are_studio_s`

### MOV-399 Gigaton Hammer can't be chosen twice in a row

`gigaton_hammer` (Blood Moon too): used, hit or not, its user can't choose
the same move again right after: "{pokemon} cannot use {move}!"
(`effects/not_in_a_row.gd`). Another move used, or its user back from its
Ball, it can. Another move of the same procedure is not refused.

- **Given** a user of Gigaton Hammer last turn, **when** it chooses it
  again, **then** it is refused, its other moves are not; the turn after
  another move, it may.

Tests: `tests/battle/newer_effects_test.gd::test_gigaton_hammer_cannot_be_chosen_twice_in_a_row`,
`tests/battle/newer_effects_test.gd::test_gigaton_hammer_missed_is_refused_too_but_not_once_its_user_left`,
`tests/battle/newer_effects_test.gd::test_another_move_of_its_procedure_is_not_refused`

### MOV-400 Glaive Rush leaves its user open till its next move

`glaive_rush`, having hit: till its user tries its next move, or the next
turn ends, another's move cannot miss it (`chance_on()`, whatever the
move's procedure) and hurts it twice as much (`effects/glaive_rush.gd`). A
one-hit KO on a higher level still fails.

- **Given** a Pokémon that used Glaive Rush, **when** a foe strikes it
  before its next move, **then** surely, for twice the damage; after it,
  as ever.

Tests: `tests/battle/newer_effects_test.gd::test_glaive_rush_leaves_its_user_open_till_its_next_move`,
`tests/battle/newer_effects_test.gd::test_no_kick_of_a_triple_kick_misses_a_target_open_from_glaive_rush`,
`tests/battle/newer_effects_test.gd::test_glaive_rush_used_again_leaves_its_user_open_again`,
`tests/battle/newer_effects_test.gd::test_glaive_rush_that_hits_nothing_leaves_its_user_as_it_was`,
`tests/battle/newer_effects_test.gd::test_glaive_rush_s_opening_ends_with_the_next_turn_without_a_move`,
`tests/battle/newer_effects_test.gd::test_a_one_hit_ko_never_reaches_a_higher_level_even_open`

Why: Better than the reference: it doubles every blow but those on its
user, and lets them miss.

### MOV-401 Ivy Cudgel, Raging Bull and Aura Wheel take their user's type

`ivy_cudgel`: by the mask held (`mask_types`), else its own type.
`raging_bull`: Brick Break's rules, its type by its user's form
(`form_moves`: Fighting, Fire, Water for the Paldean Tauros 1, 2, 3).
`aura_wheel`: `self_stat`, Morpeko's alone (`one_species_moves`), Dark from
its hungry form. The move played is a copy; no effect changes that type.

- **Given** a holder of the Wellspring Mask, **when** it uses Ivy Cudgel,
  **then** a Water move; with no mask, a Grass one.
- **Given** a Tauros of form 3, **when** it uses Raging Bull on a side
  behind Reflect, **then** a Water move, the wall gone.
- **Given** another species, **when** it uses Aura Wheel, **then** "But it
  failed!".

Tests: `tests/battle/newer_forms_test.gd::test_ivy_cudgel_takes_its_mask_s_type_else_its_own`,
`tests/battle/newer_forms_test.gd::test_raging_bull_takes_its_user_s_form_s_type_and_breaks_the_walls`,
`tests/battle/newer_forms_test.gd::test_aura_wheel_is_one_species_and_takes_its_form_s_type_raising_its_speed`,
`tests/battle/newer_forms_test.gd::test_no_ability_changes_the_type_of_raging_bull_and_aura_wheel`,
`tests/battle/newer_forms_test.gd::test_no_ability_changes_the_type_of_ivy_cudgel`,
`tests/battle/newer_forms_test.gd::test_the_config_gives_the_forms_masks_and_species_of_these_moves`

### MOV-402 The AI weighs Body Press, Shell Side Arm, Dragon Darts and Poltergeist by their rule

From level 3: Body Press by its user's Defense, Shell Side Arm by the
category it would strike with, Dragon Darts for two blows. From level 2,
Poltergeist low (0.25 to 0.5) on a target with no item that works.

- **Given** a trainer's AI of level 3 with 400 Defense against 100,
  **when** it weighs Body Press, **then** its kind weighs 2.

Tests: `tests/battle/newer_forms_test.gd::test_the_ai_weighs_body_press_by_its_user_s_defense`,
`tests/battle/newer_forms_test.gd::test_the_ai_weighs_shell_side_arm_as_it_would_strike`,
`tests/battle/newer_effects_test.gd::test_the_ai_weighs_dragon_darts_for_two_blows`,
`tests/battle/newer_effects_test.gd::test_the_ai_weighs_poltergeist_low_on_a_target_with_no_item`

### MOV-403 The sun strengthens Hydro Steam

`OWN_FACTORS` of `effects/weather.gd`, by the move's id, whatever its type
and its effect: ×1.5 in harsh sunlight, not a Water move's ×0.5. In any
other weather, a Water move: extremely harsh sunlight evaporates it. Its
user holding a working Utility Umbrella (HLD-126), ×0.5; its target, no
factor, as any Water move. The AI reads no weather in a move's power, this
one's neither, as the reference's.

- **Given** the sun, **when** Hydro Steam is used, **then** 1.5 times its
  damage before its other factors; another Water move, half.
- **Given** the sun, **when** a holder of Utility Umbrella uses it, **then**
  half; on a holder, no factor.
- **Given** extremely harsh sunlight, **when** it is used, **then** "The
  Water-type attack evaporated in the harsh sunlight!", no HP lost.

Tests: `tests/battle/hydro_steam_test.gd::test_the_sun_strengthens_hydro_steam_where_it_weakens_any_water_move`,
`tests/battle/hydro_steam_test.gd::test_the_sun_strengthens_hydro_steam_of_another_type`,
`tests/battle/hydro_steam_test.gd::test_hydro_steam_in_the_rain_or_the_sand_is_a_water_move`,
`tests/battle/hydro_steam_test.gd::test_a_sheltered_user_s_hydro_steam_is_weakened_as_any_water_move`,
`tests/battle/hydro_steam_test.gd::test_on_a_sheltered_target_hydro_steam_has_no_factor`,
`tests/battle/hydro_steam_test.gd::test_hydro_steam_has_no_factor_when_the_sun_is_not_felt`,
`tests/battle/hydro_steam_test.gd::test_extremely_harsh_sunlight_evaporates_hydro_steam`

Why: the umbrella as the main games, the reference has it not: a holder's
Hydro Steam is not strengthened (Bulbapedia and Poképédia; the half,
Bulbapedia).
