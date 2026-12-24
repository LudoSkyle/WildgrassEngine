# Trainers

This page states what the engine does for trainers today, and why where it
differs from the reference. How to use them: the wiki's
[Add a trainer](../wiki/Add-a-trainer.md).

## The trainer

### TRN-001 A trainer is found by its id

- **Given** Joey registered by the game and Lucie given by a source,
  **when** the catalog is asked for each and for `nobody`, **then** Joey
  and Lucie are found and `nobody` is not.

Tests: `tests/battle/trainer_battle_test.gd::test_a_trainer_registered_or_from_a_source_is_found_an_unknown_one_is_null`

### TRN-002 Its party is made fresh for each battle

A level range is drawn again each time; a range upside down gives its
lowest level; a species the game lacks is left out.

- **Given** a trainer with a Pokémon of levels 1 to 100, **when** its party
  is made twenty times, **then** each time is a new Pokémon and the levels
  differ.

Tests: `tests/battle/trainer_battle_test.gd::test_its_party_is_made_fresh_each_battle_a_range_drawn_again_an_unknown_species_left_out`

### TRN-110 A Pokémon of form -1 in a trainer's party or a wild encounter is of a form drawn each time

As the reference's groups: drawn among its species' forms below 30 (a
mega's never), for each battle; the trainer's row keeps -1. A species
with a form rule (`form_rules`) keeps -1, which its rule decides; so does
one the game lacks.

- **Given** Joey's Vivillon of form -1, of forms 0, 1, 2 and 30, **when**
  his party is made forty times, **then** its forms are 0, 1 and 2, and
  his row still says -1.
- **Given** a wild Vivillon of form -1, of forms 1 and 2, **when** its
  battle is played, **then** it is of form 1 or 2.
- **Given** a species with a form rule, or an unknown one, **when** a
  form -1 is asked, **then** -1, nothing drawn.

Tests: `tests/battle/trainer_battle_test.gd::test_a_row_of_form_minus_1_draws_its_form_each_battle_the_row_kept`,
`tests/battle/battle_start_end_test.gd::test_a_wild_pokemon_of_form_minus_1_is_of_a_form_drawn_among_its_species`,
`tests/party/pokemon_test.gd::test_a_group_s_form_of_minus_1_is_drawn_among_its_species_forms_below_30`

Why: until now a form -1 gave form 0 to every species with no rule;
Studio's groups and trainers use -1 for "any form".

## Starting

### TRN-003 No battle starts against a trainer that cannot fight, or with a party that cannot

An unknown trainer, one with no Pokémon, or a player with no Pokémon able
to fight: `start_trainer` answers `&""`, nothing is shown or played.

- **Given** a player whose only Pokémon fainted, **when** Joey's battle is
  started, **then** it answers `&""` and no battle screen opens.

Tests: `tests/battle/trainer_screen_test.gd::test_no_battle_against_an_unknown_trainer_one_with_no_pokemon_nor_with_no_able_party`

### TRN-004 The player cannot run from a trainer

Neither by Run, Run Away, nor a Poké Doll.

- **Given** a trainer's battle, **when** the player chooses Run, **then**
  it is refused (`wg.battle.no_running`) and the turn is not played.

Tests: `tests/battle/flee_test.gd::test_no_running_from_a_trainer_nor_when_not_allowed`,
`tests/battle/abilities_hooks_test.gd::test_run_away_still_can_t_run_from_a_trainer`,
`tests/battle/battle_items_test.gd::test_a_poke_doll_runs_away_at_once_never_from_a_trainer`

### TRN-005 A ball thrown at a trainer's Pokémon is blocked and given back

- **Given** a trainer's battle, **when** the player throws a Poké Ball,
  **then** it is blocked and stays in the bag.

Tests: `tests/battle/catch_test.gd::test_blocked_by_a_trainer_a_species_never_caught_or_the_flag_the_ball_back`

### TRN-006 A trainer's Pokémon gives half more experience

- **Given** a trainer's Pokémon knocked out, **when** the experience is
  shared, **then** each share is × 1.5 a wild one's.

Tests: `tests/battle/experience_test.gd::test_a_trainer_s_foe_gives_half_more`

## Its words

### TRN-007 It challenges, then sends out its first Pokémon, then the player's comes

- **Given** Youngster Joey's battle, **when** it starts, **then** "You are
  challenged by Youngster Joey!", "Youngster Joey sent out Flamon!", then
  the player's "Go!".

Tests: `tests/battle/trainer_battle_test.gd::test_it_challenges_then_sends_out_its_first_pokemon_then_the_player_s_comes`,
`tests/battle/trainer_screen_test.gd::test_won_its_words_heard_and_its_money_in_the_bag`

### TRN-008 Its next Pokémon comes at the end of the turn, with the same line as the first

The line names its class and its name each time.

- **Given** its first Pokémon knocked out, **when** the turn ends, **then**
  its next comes with "Youngster Joey sent out Aquamon!".

Tests: `tests/battle/trainer_battle_test.gd::test_its_next_pokemon_comes_at_the_end_of_the_turn_sent_out_with_its_words`,
`tests/battle/trainer_screen_test.gd::test_its_first_pokemon_down_the_player_is_asked_to_switch_yes_then_the_party`,
`tests/studio/trainer_words_test.gd::test_a_trainer_s_words_name_its_class_and_name_said_for_one_in_french`

Why: the reference says the class at the start only, then the name alone;
the main games say both each time. Chosen by Ludovic, 2026-12-08.

### TRN-009 A trainer's battle with no trainer says a wild Pokémon's words

A battle set up by hand as a trainer's, with no trainer: the wild
Pokémon's appearance, its next foe appearing as a wild one (BTL-132), no
money.

- **Given** a setup of kind `trainer` with no trainer, **when** it starts,
  **then** a wild Pokémon's appearance is said, and nothing of a
  trainer at the end.

Tests: `tests/battle/trainer_battle_test.gd::test_a_trainer_s_battle_with_no_trainer_says_a_wild_one_s_words`,
`tests/battle/trainer_battle_test.gd::test_with_no_trainer_the_next_foe_appears_as_a_wild_one`

### TRN-010 In a Studio project, its words are Studio's lines

Each line names its class and its name; a French line written for
several trainers is said for one.

- **Given** Studio's lines, **when** Gamin Farouk sends out Rattata in
  French, **then** "Gamin Farouk envoie un Rattata !".

Tests: `tests/studio/trainer_words_test.gd::test_a_trainer_s_words_name_its_class_and_name_said_for_one_in_french`

Why: the reference has other lines for a trainer with no class, which
leave the Pokémon's name out; the engine has one line for each.

## The end

### TRN-011 Won, it is defeated, says its won text, then the money is given

- **Given** Joey beaten, **when** the battle ends, **then** "You defeated
  Youngster Joey!", its `won_text`, then "Red received $140 for winning!".

Tests: `tests/battle/trainer_battle_test.gd::test_won_it_is_defeated_says_its_words_and_gives_its_money_by_its_last_level`,
`tests/battle/trainer_screen_test.gd::test_won_its_words_heard_and_its_money_in_the_bag`

### TRN-012 The money won is its money × the level of its Pokémon last on the field

The coins Pay Day scattered (MOV-090) join it before a prize item doubles
it (TRN-013), and Happy Hour (MOV-174); a trainer of no money still gives
them.

- **Given** a trainer of money 20 whose last Pokémon is level 7, **when**
  it is beaten, **then** the player gets 140.
- **Given** the same trainer and 50 coins scattered, **when** it is
  beaten by a Pokémon holding an Amulet Coin, **then** the player gets
  (140 + 50) × 2 = 380.

Tests: `tests/battle/trainer_battle_test.gd::test_won_it_is_defeated_says_its_words_and_gives_its_money_by_its_last_level`,
`tests/battle/pay_day_test.gd::test_a_trainer_s_battle_adds_them_to_its_money_before_an_amulet_coin_doubles_it`,
`tests/battle/pay_day_test.gd::test_a_trainer_of_no_money_still_gives_the_coins`

### TRN-013 A prize item doubles the money when its holder met a foe

The `battle` config's `prize_items` (Amulet Coin, Luck Incense); one held
by a Pokémon that stayed on the bench counts for nothing.

- **Given** the player's first Pokémon holding an Amulet Coin, **when** a
  trainer of money 10 and level 5 is beaten, **then** the player gets 100.
- **Given** the Amulet Coin held by a Pokémon on the bench, **when** the
  same trainer is beaten, **then** the player gets 50.

Tests: `tests/battle/trainer_battle_test.gd::test_a_prize_item_held_by_one_that_met_a_foe_doubles_the_money_not_one_on_the_bench`

### TRN-086 A wild battle won, its foe fled or caught, the coins are picked up

After the experience, "{player} picked up ${money}!", the coins Pay Day
scattered (MOV-090) going to the bag as the money won. Twice as much if
a prize item counts (TRN-013); Happy Hour does not double them (MOV-174). Run from, lost, or roared away: none,
unsaid; no coins, nothing said.

- **Given** 100 coins scattered, **when** the wild foe is knocked out,
  runs away or is caught, **then** "Red picked up $100!" and 100 to the
  bag.
- **Given** 100 coins scattered, **when** the player runs, loses or is
  roared away, **then** nothing.
- **Given** the payer holding an Amulet Coin, **when** the wild foe is
  knocked out, **then** "Red picked up $200!".

Tests: `tests/battle/pay_day_test.gd::test_a_wild_battle_won_picks_them_up_after_the_experience`,
`tests/battle/pay_day_test.gd::test_a_wild_battle_pays_them_won_its_foe_fled_or_caught_not_run_from_lost_or_roared_away`,
`tests/battle/pay_day_test.gd::test_no_coins_nothing_picked_up_nor_said`,
`tests/battle/pay_day_test.gd::test_an_amulet_coin_doubles_the_coins_picked_up_as_the_main_games`

Why: Better than the reference: a prize item doubles the coins picked up
too, as the main games; the reference's doubles them only in a trainer's
battle. Bulbapedia and Poképédia both say Pay Day's money is doubled,
with no exception for a wild battle; the prize's own rule (TRN-013)
counts the holder.

### TRN-014 The money won stops at the bag's most

- **Given** a bag 20 below the `bag` config's `max_money`, **when** a
  trainer giving 50 is beaten, **then** the bag holds `max_money`.

Tests: `tests/battle/trainer_screen_test.gd::test_the_money_won_stops_at_the_bag_s_most`

Why: the reference adds the money with no limit; the main games have one.
Chosen by Ludovic, 2026-12-08.

### TRN-015 No money says no money line; an empty text says nothing

- **Given** a trainer of money 0 and no `won_text`, **when** it is beaten,
  **then** "You defeated Youngster Joey!" is the last line.

Tests: `tests/battle/trainer_battle_test.gd::test_no_money_no_words_of_it_nor_a_text_left_empty`,
`tests/battle/trainer_battle_test.gd::test_lost_it_says_its_text_and_gives_no_money`

### TRN-016 Lost, it says its lost text, then the player pays the winner and blacks out

- **Given** the player's last Pokémon knocked out by Joey, **when** the
  battle ends, **then** its `lost_text`, "Red has no more Pokémon that can
  fight!", "Red gave $40 to the winner...", "Red blacked out!".

Tests: `tests/battle/trainer_battle_test.gd::test_lost_it_says_its_text_and_gives_no_money`,
`tests/battle/trainer_screen_test.gd::test_lost_its_text_then_the_player_gives_money_to_the_winner_and_blacks_out`

### TRN-017 A battle that may be lost ends on its lost text alone

`can_lose`: no money taken, the party left as the battle left it.

- **Given** Joey's battle with `can_lose`, **when** the player loses,
  **then** its `lost_text` is the last line and the money is untouched.

Tests: `tests/battle/trainer_screen_test.gd::test_lost_when_it_may_be_its_text_alone_nothing_taken`

## The screen and its musics

### TRN-018 Its picture comes for the challenge, leaves for its Pokémon, and comes back at the end

As the sixth generation's VS (BTL-100): in the middle of the screen,
its artwork's foot at the screen's, its `picture` in its place standing
on the box. Back before its last words, won or lost. No picture,
nothing shows.

- **Given** Joey with a picture, **when** he is beaten, **then** the VS
  as the screen opens, his picture unseen; shown in the middle for the
  challenge; there as his first is sent out, gone while his Pokémon
  fights, and shown again for "You defeated Youngster Joey!".

Tests: `tests/battle/trainer_screen_test.gd::test_its_picture_comes_says_its_challenge_leaves_and_comes_back_once_beaten`,
`tests/battle/trainer_screen_test.gd::test_lost_its_picture_comes_back_before_its_text`,
`tests/battle/trainer_screen_test.gd::test_a_trainer_with_no_picture_shows_none`,
`tests/battle/trainer_battle_test.gd::test_its_picture_comes_back_before_its_last_words_won_or_lost_none_without_a_trainer`

### TRN-132 Before its picture comes back, its Pokémon still out go back to their balls, unsaid; the player's stay out

The trainer's side only, whatever the screen's look: every place of it
(a double's two, a triple's three), and in a rotation battle its front
then the two at its back. A fainted one does not. The player never calls
back their own at the end of a battle: its picture comes back beside
them.

- **Given** Joey's last Pokémon still out as the player's last faints,
  **when** the battle ends, **then** it goes back, then his picture
  comes; beaten, nothing goes back, the player's still out.
- **Given** Amy in rotation, her right one and her front still out, **when**
  the player's last faints, **then** the front goes back, then the right
  one, then her picture comes.

Tests: `tests/battle/trainer_battle_test.gd::test_its_pokemon_still_out_go_back_unsaid_before_its_picture_comes_back`,
`tests/battle/trainer_battle_test.gd::test_lost_in_a_double_both_of_its_pokemon_go_back_in_place_order`,
`tests/battle/rotation_battle_test.gd::test_at_the_end_its_trainer_calls_back_its_front_and_its_back_the_player_none`,
`tests/battle/rotation_screen_test.gd::test_lost_amy_s_three_go_back_at_the_end_the_player_s_staying`,
`tests/battle/rotation_screen_test.gd::test_won_none_goes_back_at_the_end_the_player_s_three_still_out`,
`tests/studio/rotation_look_test.gd::test_lost_amy_s_three_go_back_at_the_end_the_player_s_staying`,
`tests/studio/rotation_look_test.gd::test_won_none_goes_back_at_the_end_the_player_s_three_still_out`,
`tests/battle/trainer_screen_test.gd::test_lost_its_lost_music_plays_as_the_last_pokemon_faints_none_the_battle_s_goes_on`,
`tests/battle/trainer_screen_test.gd::test_its_battle_plays_the_trainer_battle_music_then_the_trainer_victory_one`

Why: the owner's choice. The trainer goes back to its own before
returning; the player, still facing it, keeps theirs out. The reference
calls them back only under its sixth generation's VS; under its other
looks, the picture slides in under the foe's Pokémon.

### TRN-019 The party balls show while the player chooses, in a trainer's battle only

Six a side: fine, a status, fainted, or none (an empty place, an egg).
They are the screen's `PartyBalls`, a `WgBattlePartyBalls` (the engine's
made if the scene has none), told as the battle begins and as the player
chooses and has chosen; a look may show them otherwise (Studio's:
SSC-099).

- **Given** a trainer's battle, **when** the player chooses an action,
  **then** the party balls show, and not otherwise nor in a wild battle;
  drawn again at each choice, as the Pokémon are then.

Tests: `tests/battle/trainer_screen_test.gd::test_the_party_balls_show_while_the_player_chooses_in_a_trainer_s_battle_only`,
`tests/battle/trainer_screen_test.gd::test_each_party_ball_shows_none_fainted_a_status_or_fine`,
`tests/battle/trainer_screen_test.gd::test_the_party_balls_are_drawn_again_at_each_choice`

### TRN-020 Its battle's music is the one asked, else the trainer's, else `trainer_battle`

- **Given** `start_trainer` asked for `duel`, **when** the battle plays,
  **then** `duel`; asked for none, the trainer's `music`; none, the
  `audio` config's `trainer_battle`.

Tests: `tests/battle/trainer_screen_test.gd::test_its_musics_the_battle_s_own_else_the_trainer_s`,
`tests/battle/trainer_screen_test.gd::test_its_battle_plays_the_trainer_battle_music_then_the_trainer_victory_one`,
`tests/battle/trainer_event_test.gd::test_its_music_plays_for_its_battle`

### TRN-021 Won, the trainer's victory music plays, else `trainer_victory`

- **Given** a trainer with no `won_music`, **when** it is beaten, **then**
  `trainer_victory` plays, not `wild_victory`.
- **Given** a music an event chose for battles won (MNU-055), **when** it
  is beaten, **then** that one plays, unless it has its `won_music`.

Tests: `tests/battle/trainer_screen_test.gd::test_its_battle_plays_the_trainer_battle_music_then_the_trainer_victory_one`,
`tests/battle/trainer_screen_test.gd::test_its_musics_the_battle_s_own_else_the_trainer_s`

Why: the reference plays the wild victory music there: its line for the
trainer's is never reached. Chosen by Ludovic, 2026-12-08.

### TRN-022 Lost, its lost music plays once as the player's last Pokémon faints

With none, the battle's music goes on.

- **Given** Joey with a `lost_music`, **when** the player's last Pokémon
  faints after his, **then** his lost music plays once, after both.

Tests: `tests/battle/trainer_screen_test.gd::test_lost_its_lost_music_plays_as_the_last_pokemon_faints_none_the_battle_s_goes_on`,
`tests/battle/trainer_screen_test.gd::test_its_lost_music_plays_once_as_the_player_s_last_pokemon_faints_after_the_foe_s`

### TRN-023 In a Studio project, the trainers' musics are Studio's sound design's

- **Given** Studio's `baseTrainerBattle` and `baseTrainerDefeatBattle`,
  **when** the project is read, **then** they are `trainer_battle` and
  `trainer_victory`.

Tests: `tests/studio/trainer_words_test.gd::test_a_trainer_s_battle_and_victory_musics_are_studio_s_sound_design_s`

## "Will you switch your Pokémon?"

### TRN-024 Its Pokémon knocked out, the player is asked to switch before its next comes

Yes opens the party; no, or the party closed, keeps the player's Pokémon.
The player's switch comes first, then the trainer's. No turn is played
meanwhile.

- **Given** Joey's first Pokémon knocked out at the end of a turn, **when**
  the player says yes and picks Aquamon, **then** Plainmon comes back,
  Aquamon comes out, then Joey's next Pokémon.

Tests: `tests/battle/trainer_battle_test.gd::test_its_pokemon_knocked_out_the_player_is_asked_to_switch_before_its_next_comes`,
`tests/battle/trainer_battle_test.gd::test_switching_the_player_s_pokemon_comes_first_then_the_trainer_s`,
`tests/battle/trainer_screen_test.gd::test_its_first_pokemon_down_the_player_is_asked_to_switch_yes_then_the_party`,
`tests/battle/trainer_screen_test.gd::test_no_or_the_party_cancelled_its_pokemon_comes_the_player_s_stays`

### TRN-025 A Pokémon that cannot come answers nothing, and the question stays

- **Given** the question asked, **when** the player picks an egg or a
  fainted Pokémon, **then** nothing happens and the question is still
  asked.

Tests: `tests/battle/trainer_battle_test.gd::test_a_pokemon_that_cannot_come_answers_nothing_the_question_still_asked`

### TRN-026 No question with the battle style Set, no trainer, no other able Pokémon, or the player's own down

- **Given** the `battle_style` option on Set, **when** the trainer's
  Pokémon is knocked out, **then** its next comes with no question.
- **Given** the player's Pokémon knocked out in the same turn, **when** the
  turn ends, **then** the trainer's comes, then the player is asked for
  its replacement.

Tests: `tests/battle/trainer_battle_test.gd::test_no_switch_asked_with_the_style_set_no_trainer_no_other_able_or_its_own_down`,
`tests/battle/trainer_screen_test.gd::test_the_battle_style_set_asks_nothing`

### TRN-027 In a Studio project, the battle style option's words are Studio's

- **Given** Studio's option lines, **when** the options are shown in
  French, **then** "Style de combat", "Choix", "Défini".

Tests: `tests/studio/trainer_words_test.gd::test_the_battle_style_option_s_words_are_studio_s`

## Its AI

### TRN-028 A trainer's AI level is its trainer's, from 0 to 7; a battle with no trainer is level 0

The `battle` config's `ai_levels` says what each level sees and may do; a
game may change it.

- **Given** a trainer of AI 12, **when** its level is read, **then** 7;
  with no trainer, 0.

Tests: `tests/battle/battle_ai_test.gd::test_its_level_is_its_trainer_s_from_0_to_7_and_0_without_one`

### TRN-029 Level 0, the wild Pokémon's, draws one usable move as before the AI

The same draw: a seeded battle plays as it did.

- **Given** a wild Pokémon with four moves, **when** it chooses forty
  times, **then** each move is the one a single draw over its usable moves
  gives.

Tests: `tests/battle/battle_ai_test.gd::test_the_wild_ai_draws_one_of_its_usable_moves_as_before_the_ai`

### TRN-030 A trainer never chooses a move whose procedure the engine lacks

None left: Struggle. A wild Pokémon keeps them.

- **Given** a trainer's Pokémon knowing Tackle and a move with no
  procedure, **when** it chooses, **then** always Tackle.

Tests: `tests/battle/battle_ai_test.gd::test_a_trainer_never_chooses_a_move_without_its_procedure_none_left_struggle`

Why: the reference never picks a move it cannot play; a wild Pokémon keeps
its draw among all its moves while procedures are missing.

### TRN-031 Each level weighs its moves as the reference's

Level 1 the power, 2 the effectiveness and the same type's bonus (a move
that cannot touch its target weighs nothing), 3 the kind of move (its
user's raw attack over the target's defense); the power curve is fitted
once on the game's own damaging moves.

- **Given** Tackle and Earthquake, **when** a level 0 trainer chooses,
  **then** either; at level 1, Earthquake.

Tests: `tests/battle/battle_ai_test.gd::test_level_1_weighs_the_power_level_0_does_not`,
`tests/battle/battle_ai_test.gd::test_level_2_weighs_the_effectiveness_and_same_type_bonus`,
`tests/battle/battle_ai_test.gd::test_a_move_that_cannot_touch_its_target_weighs_nothing_from_level_2`,
`tests/battle/battle_ai_test.gd::test_no_target_weighs_1_a_weighing_may_leave_the_effectiveness_out`,
`tests/battle/battle_ai_test.gd::test_level_3_weighs_the_kind_its_raw_attack_over_the_target_s_defense`,
`tests/battle/battle_ai_test.gd::test_the_power_curve_is_the_game_s_damaging_moves_median_and_spread`,
`tests/battle/battle_ai_test.gd::test_the_power_curve_leaves_the_max_and_z_moves_out_and_is_fitted_once`,
`tests/battle/battle_ai_test.gd::test_the_power_curve_s_spread_is_20_at_least`

### TRN-032 The heaviest move is chosen; moves weighing the same are drawn

One heaviest takes no draw.

- **Given** two moves of the same weight, **when** a trainer chooses forty
  times, **then** both come.

Tests: `tests/battle/battle_ai_test.gd::test_moves_weighing_the_same_are_drawn_one_heaviest_takes_no_draw`

### TRN-033 A status move whose status can no longer work weighs less, at every level

- **Given** a player's Pokémon already paralysed, **when** a wild Pokémon
  weighs Thunder Wave, **then** from 0.15 to 0.5, and Tackle is chosen.

Tests: `tests/battle/battle_ai_test.gd::test_a_status_move_whose_status_cannot_work_weighs_a_quarter_drawn`,
`tests/battle/battle_ai_test.gd::test_a_status_move_that_also_flinches_keeps_its_weight`

### TRN-034 The procedures the engine has weigh their moves as the reference's

Healing, Heal Bell, the walls, weather and terrain, multi-hit moves, Mean
Look, Foresight, Disable, Safeguard, Aqua Ring, Last Resort (low while
it would fail, from the level that sees a move's kind), Triple Kick (six
times its power) and Endeavor (by the HP between, from level 4).

- **Given** a trainer's Pokémon at a quarter of its HP, **when** it weighs
  Recover, **then** 1.5, and Recover is chosen.

Tests: `tests/battle/battle_ai_test.gd::test_a_healing_move_weighs_the_hp_its_user_lacks_twice`,
`tests/battle/battle_ai_test.gd::test_heal_bell_weighs_from_0_75_to_1_when_its_side_has_a_status`,
`tests/battle/battle_ai_test.gd::test_a_wall_weighs_nothing_up_more_when_a_foe_has_a_move_it_weakens`,
`tests/battle/battle_ai_test.gd::test_a_weather_or_terrain_move_weighs_0_8_low_when_on_more_with_its_item`,
`tests/battle/battle_ai_test.gd::test_a_multi_hit_move_weighs_its_blows_from_level_3`,
`tests/battle/battle_ai_test.gd::test_mean_look_foresight_and_disable_weigh_low_on_a_target_that_has_them`,
`tests/battle/battle_ai_test.gd::test_safeguard_weighs_low_when_its_side_has_it`,
`tests/battle/battle_ai_test.gd::test_aqua_ring_weighs_low_when_its_user_has_it`,
`tests/battle/battle_ai_test.gd::test_last_resort_weighs_low_while_it_would_fail_from_level_3`,
`tests/battle/drawn_damage_test.gd::test_the_ai_weighs_triple_kick_for_six_times_its_power`,
`tests/battle/drawn_damage_test.gd::test_the_ai_weighs_endeavor_by_the_hp_between_from_level_4`,
`tests/battle/drawn_damage_test.gd::test_the_ai_weighs_endeavor_nothing_on_a_ghost`

Why: the reference weighs Reflect and Light Screen the wrong way round:
low when every foe has a move they weaken. The engine weighs a wall low
when no foe has one.

### TRN-035 A game's weighing replaces the engine's from its level

- **Given** a weighing registered at level 2 and another at 5, **when** a
  level 4 trainer weighs the move, **then** the level 2 one counts.

Tests: `tests/battle/battle_ai_test.gd::test_a_game_s_weighing_replaces_the_engine_s_from_its_level`

### TRN-087 A move whose effect its target has already weighs low, from level 1

Encore, Taunt, Torment, Embargo, Yawn, Leech Seed, Miracle Eye on the foe,
Ingrain, Magnet Rise, Focus Energy on the user: drawn from 0.25 to 0.5
while the effect is on its target, as the reference's; else a status
move's weight. Below level 1, the default.

- **Given** a player's Pokémon already taunted, **when** a level 1 trainer
  weighs Taunt, **then** from 0.25 to 0.5.

Tests: `tests/battle/ai_weighings_test.gd::test_a_move_whose_effect_its_target_has_weighs_low_from_level_1`

### TRN-088 A move whose effect its target's side has already weighs low, Spikes at their most layers

Lucky Chant, Mist and Tailwind on the user's side, Stealth Rock and Sticky
Web on the foe's: low while the side has the effect, as the reference's.
Spikes low at three layers, Toxic Spikes at two; fewer still count.

- **Given** the player's side with Stealth Rock, **when** a level 1
  trainer weighs Stealth Rock, **then** from 0.25 to 0.5; with two layers
  of Spikes, Spikes keeps its weight.

Tests: `tests/battle/ai_weighings_test.gd::test_a_move_whose_effect_its_target_s_side_has_weighs_low`,
`tests/battle/ai_weighings_test.gd::test_spikes_weigh_low_only_at_their_most_layers`

### TRN-089 Transform and Belch weigh low while they would do nothing

Transform low when its user or its target is transformed already (from
level 1); Belch low until its user ate a berry, from the level that sees
a move's kind, as the reference's.

- **Given** a foe that has not eaten a berry, **when** a level 3 trainer
  weighs Belch, **then** from 0.25 to 0.5; once it ate one, its kind's
  weight.

Tests: `tests/battle/ai_weighings_test.gd::test_transform_weighs_low_when_its_user_or_its_target_is_transformed`,
`tests/battle/ai_weighings_test.gd::test_belch_weighs_low_until_its_user_ate_a_berry_from_level_3`

### TRN-090 Roost, Healing Wish, Lunar Dance and Rest weigh the HP their user lacks

From level 1, as the reference's: Roost as the other healing moves, twice
the HP share its user lacks. Healing Wish and Lunar Dance the same, but
nothing while their user could be replaced and no partner of its own
trainer on the field is at three quarters of its HP or less. Rest twice
the HP share lacking, plus 1 when its user has a status to cure.

- **Given** a foe at half its HP and poisoned, **when** a level 1 trainer
  weighs Rest, **then** 2.
- **Given** a foe with a Pokémon left to send and no hurt partner,
  **when** it weighs Healing Wish, **then** 0.

Tests: `tests/battle/ai_weighings_test.gd::test_roost_weighs_the_hp_its_user_lacks_twice`,
`tests/battle/ai_weighings_test.gd::test_healing_wish_weighs_nothing_with_a_bench_and_no_hurt_partner`,
`tests/battle/ai_weighings_test.gd::test_healing_wish_weighs_with_a_partner_at_three_quarters_of_its_hp`,
`tests/battle/ai_weighings_test.gd::test_rest_weighs_the_hp_its_user_lacks_twice_plus_1_with_a_status`

Why: the reference reads the partners on the field, not the Pokémon left
to send, so in a single battle its AI never uses Healing Wish while it
would work; kept as the reference's (an AI choice no wiki states).

### TRN-091 The moves that read sleep weigh by the turns slept

A sleeping Pokémon counts the turns it slept (one more at each turn it
sleeps through). As the reference's: Sleep Talk (from level 2) 1 from a
user asleep since fewer than three turns, 0.6 to 0.7 of Comatose, else
low; Snore (from the level that sees the kind) the square root of its
kind's weight from such a user, its kind's weight of Comatose, else low;
Dream Eater its kind's weight on such a target or one of Comatose, else
low; Nightmare (from level 3) on a sleeping target 1, an eighth less for
each turn it slept, on one of Comatose a status move's weight, else low.

- **Given** a player's Pokémon asleep for two turns, **when** a level 3
  trainer weighs Nightmare, **then** 0.75; awake, from 0.25 to 0.5.

Tests: `tests/battle/ai_weighings_test.gd::test_sleep_counts_the_turns_its_holder_slept`,
`tests/battle/ai_weighings_test.gd::test_sleep_talk_weighs_1_asleep_since_fewer_than_3_turns_from_level_2`,
`tests/battle/ai_weighings_test.gd::test_snore_weighs_the_root_of_its_kind_asleep_from_level_2`,
`tests/battle/ai_weighings_test.gd::test_dream_eater_weighs_low_on_a_target_awake_or_asleep_for_long`,
`tests/battle/ai_weighings_test.gd::test_nightmare_weighs_less_each_turn_its_target_slept_from_level_3`

### TRN-036 Below level 4, a trainer neither switches nor uses an item

Its bag stays full.

- **Given** a level 3 trainer with an X Attack, **when** it chooses,
  **then** a move.

Tests: `tests/battle/battle_ai_test.gd::test_its_level_is_its_trainer_s_from_0_to_7_and_0_without_one`,
`tests/battle/battle_ai_test.gd::test_from_level_4_a_foe_whose_moves_do_nothing_switches_to_its_best_blow`,
`tests/battle/battle_ai_test.gd::test_from_level_4_a_boost_from_its_trainer_s_bag_used_on_it_its_words_said`

Why: as the reference: most of a route's trainers are level 1, and their
bags stay full. Chosen by Ludovic, 2026-12-08.

### TRN-037 From level 4, a trainer switches when its best move weighs no more than the danger

The danger, at level 7: the best of the player's moves seen used on it.
Not just out: one in 10, 4, then 2 by turns out, then always.
Not when held, unless a Ghost. It withdraws its Pokémon with its class and
name, then sends the other out.

- **Given** a level 4 trainer whose moves do nothing to a Ghost, **when**
  it chooses, **then** "Youngster Joey withdrew Plainmon!", then its
  Pokémon with the best blow comes.

Tests: `tests/battle/battle_ai_test.gd::test_from_level_4_a_foe_whose_moves_do_nothing_switches_to_its_best_blow`,
`tests/battle/battle_ai_test.gd::test_a_foe_switches_only_when_its_best_move_weighs_no_more_than_the_danger`,
`tests/battle/battle_ai_test.gd::test_a_foe_just_out_switches_one_in_10_4_2_by_turns_out_then_always`,
`tests/battle/battle_ai_test.gd::test_a_held_foe_does_not_switch_a_ghost_does`

Why: the reference's withdrawal says the name alone; the class is said
each time (TRN-008).

### TRN-038 From level 4, a trainer uses a boost from a copy of its bag

Taken from the copy as it is chosen, so the trainer's bag is full again
next battle. Said with the trainer's name alone. One that does nothing is
lost, never given to the player's bag. The boost weighs less each turn
since its Pokémon came out.

- **Given** a level 4 trainer with one X Attack, **when** it uses it,
  **then** "Joey used X Attack.", and next battle it has one again.

Tests: `tests/battle/battle_ai_test.gd::test_from_level_4_a_boost_from_its_trainer_s_bag_used_on_it_its_words_said`,
`tests/battle/battle_ai_test.gd::test_a_boost_weighs_less_each_turn_since_it_came_out_an_hp_item_twice_its_share`,
`tests/battle/battle_ai_test.gd::test_an_item_its_trainer_lacks_or_that_would_do_nothing_is_not_used`,
`tests/battle/trainer_screen_test.gd::test_its_trainer_uses_an_item_of_a_copy_of_its_bag_each_battle`

Why: Studio's line with the class has no space between class and name in
English; the line with the name alone is right.

### TRN-039 From level 6, a trainer heals at a tenth of its HP, and cures its status

The `battle` config's `ai_heal_threshold`; an HP item weighs twice the
share it gives; a cure weighs by the status.

- **Given** a level 6 trainer's Pokémon at a tenth of its HP and a Hyper
  Potion, **when** it chooses, **then** the Hyper Potion; one HP more, a
  move.

Tests: `tests/battle/battle_ai_test.gd::test_from_level_6_an_hp_item_at_a_tenth_of_its_hp_twice_what_it_gives`,
`tests/battle/battle_ai_test.gd::test_from_level_6_a_cure_for_its_status_weighs_by_the_status`

### TRN-040 A fallen Pokémon is replaced by the one with the best blow

At every level; a wild Pokémon of a horde's with the wild's mind, as the
reference's: one with no damaging move never comes while another can.
The same after U-turn.

- **Given** a trainer's Normal and Water Pokémon on the bench against a
  Fire one, **when** its Pokémon faints, **then** the Water one comes.

Tests: `tests/battle/battle_ai_test.gd::test_a_fallen_pokemon_is_replaced_by_its_best_blow_a_wild_one_s_as_the_wild_weighs`,
`tests/battle/battle_ai_test.gd::test_a_trainer_s_pokemon_leaving_by_u_turn_is_replaced_by_its_best_blow`

## The event command

### TRN-041 `trainer_battle` turns its switch A off once a battle was played, and B on once won

The list waits for the battle, then goes on.

- **Given** an event's `trainer_battle`, A on, **when** the player wins,
  **then** A is off and B on before the next command.

Tests: `tests/battle/trainer_event_test.gd::test_won_its_switch_a_off_b_on_before_the_list_goes_on`

### TRN-042 Lost in a battle that may be lost, A is off, B stays off, and the list goes on

- **Given** `can_lose`, **when** the player loses, **then** A off, B off,
  the next command runs.

Tests: `tests/battle/trainer_event_test.gd::test_lost_when_it_may_be_a_off_b_still_off_the_list_goes_on`

### TRN-043 Lost and sent back, the list stops

- **Given** a defeat that sends the player to town, **when** the battle
  ends, **then** the list stops, A and B off, and nothing more runs.

Tests: `tests/battle/trainer_event_test.gd::test_lost_and_sent_back_the_list_stops_a_off_b_off_on_the_map_left`

Why: the reference's list goes on after the player is sent back, on the
map the player lands on.

### TRN-044 No battle played, no switch changes and no wild battle comes instead

A trainer that cannot fight, a party unable to fight, or no battles
service (reported in the log): the list goes on.

- **Given** a party with no Pokémon able to fight, A on, **when** the
  command runs, **then** no battle, A still on.

Tests: `tests/battle/trainer_event_test.gd::test_no_battle_played_no_switch_changes_and_no_wild_one_instead`,
`tests/battle/trainer_event_test.gd::test_with_no_battles_it_is_reported_and_the_list_goes_on`

Why: the reference turns A off before it knows a battle can start; with no
Pokémon able to fight, its trainer's watch comes back and spots the player
again and again.

### TRN-045 A switch left empty changes nothing

- **Given** `disable` empty, **when** the battle is won, **then** A stays
  on.

Tests: `tests/battle/trainer_event_test.gd::test_its_switches_left_empty_change_nothing`

### TRN-074 By variables, its trainers are the values its variables hold as the battle starts

`by_variables` reads `trainer_variable`, `with_variable`,
`third_variable`, `ally_variable` and `second_ally_variable` as the
command runs, each value `n` naming the trainer `id_format % n`: the
first always, a second one, a third, an ally or a second ally of 0,
none.

- **Given** variable 8 at 7 and `trainer_%d`, **when** the command runs,
  **then** the battle is against `trainer_7`; with variable 35 at 3, an
  unknown `trainer_3` beside it: no battle; the same with variable 37 or
  38 at 3 instead.

Tests: `tests/battle/trainer_event_test.gd::test_by_variables_its_trainers_are_the_values_named_as_the_battle_starts`

### TRN-075 A list's branches read how its own battle ended, none if it played none

A list keeps the result of the last battle it started (`battle_result`),
a trainer's or a wild one's, as the battle ends; a condition
`BATTLE_RESULT` holds for the results it names.

- **Given** a list that won its battle, then started one against an
  unknown trainer, **when** it checks after each, **then** won, then no
  result: neither branch.

Tests: `tests/battle/trainer_event_test.gd::test_its_branches_read_how_its_own_battle_ended_none_if_not_played`,
`tests/battle/trainer_event_test.gd::test_its_branches_read_its_own_wild_battle_s_result_too`

Why: the reference's battle gives its result to the list that started it
as the battle ends; no other event can change it before the list reads it,
and a battle not played gives none.

## Sight and walking up

### TRN-076 A trainer battle's team fights for the player, the rest of the party aside

`start_trainer`'s `team`: the Pokémon fighting for the player, as a team
the party screen chose (`chosen_team()`); the others stay aside.

- **Given** two Pokémon in the party and the second as the team, **when**
  the battle is won, **then** only the second used its move.

Tests: `tests/battle/trainer_event_test.gd::test_a_trainer_battle_s_team_fights_for_the_player_the_rest_of_the_party_aside`

Why: the reference's scripts give a battle the team the player chose for
an arena's battle.

### TRN-077 A trainer described by hand is fought as one of the game's, its ready Pokémon as copies

`start_trainer` takes a trainer (`WgTrainer`) instead of an id, as `with`
and `ally` do: one a script made, in no `trainers` folder. A row of its
party may hold a Pokémon ready (`pokemon`). The battle fights a copy of it,
so the next battle finds it as it was.

- **Given** a trainer made by hand, its party one Pokémon ready, **when**
  its battle is won, **then** the battle was a trainer's (its money given),
  and the Pokémon ready has its HP and PP as before.

Tests: `tests/battle/level_cap_test.gd::test_a_trainer_described_by_hand_is_fought_its_ready_pokemon_as_copies`

Why: the reference's scripts describe a battle by hand: a party of Pokémon
made there, a name, a class, a picture, a bag, money, an AI level and
words.

### TRN-078 A level-capped battle fights at the cap and writes nothing back

`start_trainer`'s `max_level` (0: none). Each Pokémon above it, on either
side, fights at that level. Its stats are recomputed, and its HP keeps its
share of the most, at least 1 if it is alive.

The player's Pokémon fight as copies. Once the battle ends, the party is as
it was: HP, status, PP, held item, friendship and form. No experience and
no EVs are gained, and none evolves after. What the bag spent stays spent,
and the money is won or lost as in any battle.

- **Given** a party's level-40 Pokémon and a cap of 32, **when** the battle
  starts, **then** it fights at 32 with its stats at 32.
- **Given** a capped battle where the Pokémon was hurt, spent PP and Mega
  Evolved, **when** it ends, **then** the party's Pokémon is the same as
  before it, field by field.

Tests: `tests/battle/level_cap_test.gd::test_a_capped_battle_fights_at_the_cap_its_hp_share_kept`,
`tests/battle/level_cap_test.gd::test_a_capped_battle_writes_nothing_back`,
`tests/battle/level_cap_test.gd::test_a_capped_mega_evolution_has_the_mega_form_s_stats_at_the_cap`

Why: the reference's arena caps a battle at 32 (Marie's). Its battle copies
the Pokémon at the cap and gives the party nothing back.

### TRN-046 A wall or a character in the way stops a trainer's sight, in a band as on a line

In a band, the way across to the player's line and then ahead on it must
be clear.

- **Given** a trainer looking over a band one cell wide on each side, a
  wall across the way to the player's line, **when** the player stands in
  the band, **then** the player is not seen.

Tests: `tests/events/conditions_test.gd::test_a_watcher_sees_the_player_ahead_within_its_reach_nothing_between`,
`tests/events/conditions_test.gd::test_a_band_sees_on_the_player_s_line_the_way_across_clear`

Why: the reference sees through walls in a band. Chosen by Ludovic,
2026-12-08.

### TRN-047 A trainer that goes through walls sees as any other

- **Given** a "through" trainer, a wall between it and the player, **when**
  it looks, on a line or in a band, **then** the player is not seen; with
  nothing between, the player is.

Tests: `tests/events/conditions_test.gd::test_a_watcher_through_sees_as_any_other_walls_stopping_it`

Why: the reference's "through" trainer never sees ahead on a line and
always sees in a band. Chosen by Ludovic, 2026-12-08.

### TRN-048 A trainer does not spot a player with no Pokémon able to fight

A trainer's sight is `PLAYER_SEEN` with `able_to_fight`, so its switch A
never turns on with no battle to fight, not even when the player speaks to
it; it sees the player once a Pokémon can fight. Studio's
`trainer_spotted` and `trainer_spotted_rect` pass it. The sight without it
(`PLAYER_SEEN`, Studio's `player_spotted`) sees any player.

- **Given** a player whose Pokémon all fainted, in a trainer's sight,
  **when** the trainer's event watches, **then** A stays off and nothing
  plays; once the player receives a Pokémon able to fight, it is seen.
- **Given** the same player, **when** an event checks `PLAYER_SEEN`
  without `able_to_fight`, **then** the player is seen.

Tests: `tests/battle/trainer_sight_test.gd::test_a_trainer_sees_a_player_only_once_it_has_a_pokemon_able_to_fight`,
`tests/events/conditions_test.gd::test_a_player_with_no_pokemon_able_to_fight_is_seen_but_not_by_a_trainer`,
`tests/studio/script_context_characters_test.gd::test_a_trainer_does_not_see_a_player_with_no_pokemon_able_to_fight`

Why: the reference's trainer sees such a player, turns A off as its
battle starts, starts none, and sees the player again and again. Its
sight alone sees one too, and so does the engine's without
`able_to_fight`: an event may stop a player with no Pokémon (a girl who
blocks the way until the player has one).

### TRN-049 Seeing the player, a trainer turns, shows its surprise and plays its eye music

Unless the player spoke to it (the action key): the `exclamation` sound
and emotion once the player's step has ended, 54 frames, next to the
player too. The eye music: the command's, else the trainer's `eye_music`,
else the `audio` config's `trainer_eye`, over the map's, which comes back
after the battle.

- **Given** Joey seeing the player from afar, **when** his sight runs,
  **then** "!" shows with its sound, his eye music plays, he walks up
  after 54 frames.
- **Given** the player stepping right before him, **when** he sees it,
  **then** "!" shows with its sound all the same.
- **Given** the player speaking to him next to him, **when** his sight
  runs, **then** he turns, with no surprise and no step; a page the action
  key starts neither.

Tests: `tests/battle/trainer_sight_test.gd::test_from_afar_it_is_surprised_plays_its_eye_music_walks_up_and_speaks`,
`tests/battle/trainer_sight_test.gd::test_seen_right_before_it_it_is_surprised_all_the_same`,
`tests/battle/trainer_sight_test.gd::test_spoken_to_next_to_it_it_turns_with_no_surprise_its_own_music`,
`tests/battle/trainer_sight_test.gd::test_a_page_the_action_key_starts_has_no_surprise`,
`tests/battle/trainer_sight_test.gd::test_an_unknown_trainer_s_eye_music_is_the_sound_s`,
`tests/audio/audio_test.gd::test_a_music_over_another_lets_it_come_back_after_until_another_is_asked`

### TRN-114 A trainer's sight may play its own sound, and its eye music at a volume and pitch

`WgEventTrainerSight`'s `sound` (none: the `exclamation` sound) at
`sound_volume` and `sound_pitch`; its `music` at `music_volume` and
`music_pitch`, 1 each by default.

- **Given** Joey's sight with `rival_eye` at 0.8 and 1.1 and `surprised`
  at 0.5 and 1.5, **when** it runs from afar, **then** `surprised` plays
  at 0.5 and 1.5, then `rival_eye` over the map's at 0.8 and 1.1.

Tests: `tests/battle/trainer_sight_test.gd::test_its_own_sound_and_music_at_their_volume_and_pitch`

### TRN-050 A trainer blocked as it walks up stops and speaks there

It walks a step at a time, the longer way first, the other when blocked;
next to the player, both face each other and its text is said.

- **Given** a trainer blocked both ways, **when** it walks up, **then** it
  stops where it is and its text is said.
- **Given** a wall on the longer way, **when** it walks up, **then** it
  goes round it the other way.

Tests: `tests/battle/trainer_sight_test.gd::test_blocked_both_ways_it_stops_where_it_is_and_speaks_there`,
`tests/battle/trainer_sight_test.gd::test_it_walks_the_longer_way_first_the_other_once_level`,
`tests/battle/trainer_sight_test.gd::test_it_walks_the_longer_way_first_round_a_wall_the_other_way`,
`tests/battle/trainer_sight_test.gd::test_next_to_a_player_it_could_walk_over_it_stays`,
`tests/battle/trainer_sight_test.gd::test_spoken_to_as_the_player_arrives_both_face_each_other_once_it_has`

Why: the reference's walk never ends when blocked, and the game freezes.
Chosen by Ludovic, 2026-12-08.

### TRN-051 In a Studio project, the eye music and the exclamation are Studio's sound design's

- **Given** Studio's `defaultEye` and `defaultExclamation`, **when** the
  project is read, **then** they are `trainer_eye` and `exclamation`.

Tests: `tests/studio/trainer_words_test.gd::test_a_trainer_s_eye_music_and_its_exclamation_are_studio_s_sound_design_s`

### TRN-052 A trainer's event sees the player, walks up, fights, and once beaten only talks

- **Given** a trainer's three pages (watch, sight and battle, talk),
  **when** the player walks into its sight and wins, **then** it walked
  up, said its line, fought, and shows its talking page.

Tests: `tests/battle/trainer_sight_test.gd::test_a_trainer_s_event_sees_walks_up_fights_and_once_beaten_only_talks`

### TRN-113 While the `no_ball_flag` is on, a trainer's first Pokémon glides in without a ball

The `battle` config's `no_ball_flag` (Studio's switch 45): as a
trainer's battle starts it is read and cleared; that trainer's first
Pokémon then comes from past the screen's right edge to its place in
0.1 s, with no ball, its cry and bar as any; the next come out of their
balls. A wild battle leaves the flag alone.

- **Given** the flag on, **when** a wild battle is played, **then** it is
  still on; **when** Joey's battle is played, **then** it is off and only
  the player's ball opens; in his next battle, both balls open.
- **Given** the screen sending Joey's Flamon with the flag's mark,
  **when** it plays, **then** it starts past x 320 and stands at its
  place after 0.1 s, no `ball_open`; the next one sent opens its ball.

Tests: `tests/battle/trainer_screen_test.gd::test_the_no_ball_flag_sends_its_first_pokemon_without_a_ball_once_and_is_cleared`,
`tests/battle/sent_screen_test.gd::test_a_trainer_s_first_without_a_ball_glides_in_from_the_right_once`

## Fighting double

A trainer whose `double` is on fights two at a time; `start_trainer`'s
`with` brings a second trainer beside the first (the event command's
`trainer_battle` passes it on), as the reference's double battles. The
two-against-two battle itself: [Battles](battles.md#doubles).

### TRN-053 Two trainers challenge together, then each sends its first to its own place

The first trainer's Pokémon stand on the left, the second's on the
right; each is said by its own trainer, one line each, the two lines in
one box, as the reference's.

- **Given** Amy (Flamon, Aquamon) with Lou (Icemon), **when** the battle
  starts, **then** "You are challenged by Twins Amy and Ace Lou!", then
  Flamon and Icemon come, each said by its trainer.

- **Given** Lou withdrawing Icemon, **when** it is said, **then** Lou
  says it.

Tests: `tests/battle/double_trainers_test.gd::test_two_challenge_together_then_each_sends_its_first_to_its_place`,
`tests/battle/double_trainers_test.gd::test_each_one_withdraws_its_own_by_its_name`

### TRN-054 Each trainer's next comes to its own place; with none left, its place stays empty

A Pokémon made to leave (Roar) is replaced by one of its trainer's, or
the move fails.

- **Given** Lou's only Pokémon fell, **when** the turn ends, **then**
  Amy's Aquamon does not take its place; once Amy's Flamon fell, Aquamon
  comes to Amy's place, said by Amy.
- **Given** Amy with no other and Lou with another, **when** Roar hits
  each one's, **then** it fails on Amy's and drags out Lou's next.

Tests: `tests/battle/double_trainers_test.gd::test_each_one_s_next_comes_to_its_place_none_left_its_place_stays_empty`,
`tests/battle/double_trainers_test.gd::test_roar_drags_out_one_of_its_trainer_s_only`

### TRN-055 Each trainer's Pokémon think at its trainer's AI level and use its bag

- **Given** Amy at level 0 and Lou at level 4 with an X Attack, **when**
  they choose, **then** Lou's uses it from Lou's bag, said with Lou's
  name; Amy's bag is not touched; the player's Pokémon have no trainer.

Tests: `tests/battle/double_trainers_test.gd::test_each_one_s_ai_has_its_level_and_its_bag`

### TRN-056 Beaten together, both are named, each says its text, and the money of both places is won

The money is, for each place of the foe's side, its trainer's `money`
times the level of the Pokémon last there; a lone trainer fighting double
gives its money for each of its two places, as the reference's.

- **Given** Amy (10) and Lou (30) whose last were levels 5 and 7, **when**
  both fall, **then** "You beat Twins Amy and Ace Lou!", Amy's text, Lou's
  text, and 260 is won.
- **Given** a lone trainer (10) fighting double with levels 5 and 7,
  **when** both fall, **then** "You defeated…" and 120 is won.
- **Given** Amy's last down and Lou's standing, **then** the battle goes
  on; once Lou's falls, it is won.

Tests: `tests/battle/double_trainers_test.gd::test_beaten_together_both_named_each_one_s_words_then_the_money_of_both_places`,
`tests/battle/double_trainers_test.gd::test_won_only_once_both_foes_are_down_whoever_s_falls_first`,
`tests/battle/double_trainers_test.gd::test_a_lone_trainer_s_double_wins_the_money_of_both_its_places`

### TRN-057 Lost against two, each says its lost text

- **Given** both trainers win, **when** the battle ends, **then** each
  one's lost text is said, nothing won.

Tests: `tests/battle/double_trainers_test.gd::test_lost_each_one_s_words`

### TRN-058 On the screen, two trainers stand at the screen's thirds

As the reference's VS (BTL-100). A lone trainer, even fighting double,
stands in the middle. A battle opening as the first games' places them
as the reference's (BTL-103).

- **Given** Amy with Lou, **when** they challenge, **then** both pictures
  stand at x 106 and 212, the words heard, their two sent-out lines in
  one box, the money in the bag.
- **Given** Amy fighting double alone, **when** she challenges, **then**
  one picture, in the middle; "Twins Amy sent out Flamon and Birdmon!".

Why: The reference places them by the battle's kind, so a lone trainer
fighting double would stand at a third with nobody at the other; the
engine places them by the trainers there.

Tests: `tests/battle/double_trainers_screen_test.gd::test_two_trainers_come_together_each_picture_at_a_third_of_the_screen`,
`tests/battle/double_trainers_screen_test.gd::test_a_lone_trainer_fighting_double_sends_its_first_two_together`

### TRN-059 No battle beside an unknown trainer, nor one with no Pokémon

The event command's `with_trainer` is `start_trainer`'s `with`, its
`ally_trainer` the `ally`.

- **Given** `with` naming nobody, or a trainer with no Pokémon, **when**
  the battle is asked, **then** none is played and `start_trainer`
  answers `&""`.
- **Given** an event's `trainer_battle` beside `nobody`, as a second
  trainer or an ally, A on, **when** it runs, **then** no battle, A still
  on; `start_trainer` with an unknown ally answers `&""`.

Tests: `tests/battle/double_trainers_screen_test.gd::test_no_battle_beside_an_unknown_trainer_nor_one_with_no_pokemon`,
`tests/battle/trainer_event_test.gd::test_beside_an_unknown_second_trainer_or_ally_no_battle_is_played`,
`tests/battle/double_trainers_screen_test.gd::test_beside_an_ally_the_player_chooses_for_their_own_and_wins_with_it`

### TRN-060 In a Studio project, two trainers' words are Studio's

- **Given** Studio's lines, **when** two trainers challenge and are
  beaten, or the player's first comes beside an ally, **then** the
  challenge, the defeat and the player's line are Studio's, in English
  and French.

Tests: `tests/studio/double_words_test.gd::test_a_double_s_words_are_studio_s_lines_a_trainer_said_for_one`

## Beside an ally

`start_trainer`'s `ally` (the command's `ally_trainer`) brings a trainer
beside the player, two at a time, as the reference's battles with a
friend: the player's first in the first place, the ally's first in the
second. The ally is a trainer like any other: its mind at its AI level,
its bag, its Pokémon replaced from its own. In the wild: BTL-126. A
second ally: TRN-085.

### TRN-061 Beside an ally, the player's first and the ally's come, each said by its own

- **Given** Red's Plainmon and Leafmon beside Lou's Aquamon, **when** the
  battle starts, **then** Plainmon and Aquamon come, "Red sent out
  Plainmon!", "Ace Lou sent out Aquamon!", one under the other in one
  box, as the reference's; Leafmon stays; Aquamon is seen in the Pokédex.

Tests: `tests/battle/double_ally_test.gd::test_the_player_s_first_and_the_ally_s_first_come_each_said_by_its_own`,
`tests/battle/double_trainers_screen_test.gd::test_beside_an_ally_the_player_chooses_for_their_own_and_wins_with_it`

### TRN-062 The player chooses for their own alone; the ally's mind chooses its own

- **Given** an ally, **when** the turn is chosen, **then** the player
  chooses once, the ally's Pokémon acts by its trainer's AI, and the
  player cannot switch in one of the ally's.
- **Given** an ally on the screen, **when** the player chose once, **then**
  the turn plays and the battle is won.

Tests: `tests/battle/double_ally_test.gd::test_the_player_chooses_for_their_own_alone_the_ally_s_mind_chooses_its_own`,
`tests/battle/double_trainers_screen_test.gd::test_beside_an_ally_the_player_chooses_for_their_own_and_wins_with_it`

### TRN-063 The ally's fallen is replaced by its own; the player's by the player, from their party

The ally's Pokémon fainting costs the player's Pokémon no friendship.

- **Given** the ally's Aquamon fallen, **when** the turn ends, **then**
  its Birdmon comes, said by Lou; the player's fallen asks for one of the
  player's party, the ally's refused.

Tests: `tests/battle/double_ally_test.gd::test_the_ally_s_fallen_is_replaced_by_its_own_the_player_s_by_the_player`

### TRN-064 The battle is lost once the player's own are down, whatever the ally has

Unless the ally may win alone (TRN-115).

- **Given** the ally's all down, **when** the battle checks, **then** it
  goes on; **given** the player's own all down, **then** it is lost.

Tests: `tests/battle/double_ally_test.gd::test_lost_once_the_player_s_own_are_down_whatever_the_ally_has`

### TRN-115 An ally that may win alone fights on once the player's own are down

`start_trainer`'s `ally_can_win` (`WgEventTrainerBattle`'s, the
reference's switch 48): the battle goes on while the ally has a Pokémon
able to fight; the player chooses nothing more, the ally fights alone; won
if it beats the foes, lost once its own are down too. Off, TRN-064.

- **Given** the player's Plainmon down beside Lou's strong Aquamon,
  **when** the battle checks, **then** it goes on, the turns play with
  nothing to choose, and Lou wins it.
- **Given** both the player's and Lou's down, **then** it is lost.
- **Given** the player's only Pokémon poisoned at 1 HP beside Lou, **when**
  the battle is played on the screen, **then** it faints at the first
  turn's end, the player is never asked again, and Amy is defeated.

Tests: `tests/battle/double_ally_test.gd::test_an_ally_that_may_win_alone_fights_on_once_the_player_s_own_are_down`,
`tests/battle/double_trainers_screen_test.gd::test_an_ally_that_may_win_alone_wins_once_the_player_s_last_is_down`

### TRN-116 In a Studio project, switch 48 lets the friend win alone, that battle only

As a trainer's battle a script starts begins, switch 48 (`BT_AI_CAN_WIN`)
on gives it `ally_can_win` (TRN-115); the switch is left as it is.

- **Given** switch 48 on, **when**
  `start_double_trainer_battle_with_friend(6, 0, 5)` is played, **then**
  its friend may win alone and the switch is still on; off, it may not.

Tests: `tests/studio/battle_words_test.gd::test_switch_48_on_the_friend_may_win_alone_in_that_battle_the_switch_left_on`,
`tests/studio/battle_words_test.gd::test_a_trainer_and_a_friend_fight_together_a_second_trainer_0_none`

Why: the reference reads its switch 48 in every battle while it is on,
and the example's gym never turns it off once its sixth battle did; read
as a battle starts, it stays that battle's.

### TRN-065 Only the player's own gain experience and find Honey

- **Given** both foes down beside an ally, **when** the battle ends,
  **then** only the player's gain; Honey Gather never gives the ally's
  any.

Tests: `tests/battle/double_ally_test.gd::test_only_the_player_s_own_gain_and_find_honey`

### TRN-066 The ally uses its own bag, by its name; the player's bag is not touched

- **Given** Lou with an X Attack, **when** its AI uses it, **then** "Lou
  used X Attack.", taken from Lou's bag; one with no effect goes back to
  no one's bag.

Tests: `tests/battle/double_ally_test.gd::test_the_ally_uses_its_own_bag_by_its_name_none_back_in_the_player_s`

### TRN-067 The party balls show the player's own

- **Given** one Pokémon of the player's beside an ally's two, **when** the
  balls are drawn, **then** one ball.

Tests: `tests/battle/double_ally_test.gd::test_the_party_balls_show_the_player_s_own`

### TRN-069 The ally's picture stands beside the player's and leaves with it

As the reference's, for both looks: the ally's `picture`, cut in frames
as the player's (BTL-098), its feet at (118, 188), a step right of the
player's; it slides in with the player's in a wild battle, and leaves
with it, a frame of its throw at a time, each its width off the screen,
as their first are thrown. No ally, or none with a picture: none.

- **Given** Lou's picture of three frames 48 wide beside Red's of two 32
  wide, **when** the battle starts, **then** it stands at (118, 188), the
  player's at (58, 188); "Red sent out Plainmon!" said, its second frame
  0.25 s in, both halfway out 0.5 s in (x 35 and 13), gone at 1 s, at
  −48 and −32, its last frame.
- **Given** a wild battle beside Lou, **then** its picture 360 to the
  right, at its place once slid in.
- **Given** an ally with no picture, or none, **then** no picture;
  **given** a screen of its own with neither picture's node, **then** the
  same battle.

Tests: `tests/battle/recall_screen_test.gd::test_the_ally_s_picture_stands_a_step_right_of_the_player_s_and_leaves_with_it`,
`tests/battle/recall_screen_test.gd::test_in_a_wild_battle_the_ally_s_picture_slides_in_with_the_player_s`,
`tests/battle/recall_screen_test.gd::test_no_ally_or_one_with_no_picture_none_shows`,
`tests/battle/recall_screen_test.gd::test_a_screen_of_its_own_with_neither_picture_opens_and_leaves_the_same`

Why: Step 8 showed no ally on the screen; the reference shows the
trainers of the player's side together.

## Fighting three at a time

A trainer whose `triple` is on fights three at a time; `start_trainer`'s
`third`, with its `with`, brings three trainers together (the event
command's `trainer_battle` passes its `third_trainer` on), as the
reference's triple battles. The three-against-three battle itself:
[Battles](battles.md), BTL-128.

### TRN-079 Three trainers challenge together, then each sends its first to its own place

The first trainer's Pokémon stand on the left, the second's in the
middle, the third's on the right; each is said by its own trainer, one
line each, the three lines in one box, as the reference's (its third
coming up at Confirm, BTL-131).

- **Given** Amy (Flamon, Aquamon), Lou (Icemon) and Kim (Birdmon),
  **when** the battle starts, **then** "You are challenged by Twins Amy,
  Ace Lou and Kid Kim!", then Flamon, Icemon and Birdmon come, each said
  by its trainer in one box, each at its trainer's place.

Tests: `tests/battle/triple_trainers_test.gd::test_three_challenge_together_then_each_sends_its_first_to_its_place`

### TRN-080 Beaten together, each is said defeated, one line each, and the money of three places is won

- **Given** Amy (10), Lou (20) and Kim (30) whose last were levels 5, 6
  and 7, **when** all fall, **then** "You defeated Twins Amy!", "You
  defeated Ace Lou!" and "You defeated Kid Kim!" in one box, each one's
  text, and 380 is won.

Tests: `tests/battle/triple_trainers_test.gd::test_beaten_together_each_one_defeated_in_one_box_then_the_money_of_three_places`

Why: the reference says no line at all once its trainers are beaten;
the engine's line for one, said for each, keeps a Studio project's words
Studio's, as their three sent-out lines.

### TRN-081 A lone trainer of three sends its first three together, the money of each place won

Its places stay its own: its next comes to a place fallen; with two
Pokémon, its third place stays empty.

- **Given** Amy alone, of three, with four Pokémon, **when** the battle
  starts, **then** "You are challenged by Twins Amy!", then "Twins Amy
  sent out Flamon, Icemon, and Aquamon!"; once Flamon fell, the fourth
  comes to its place; won, 150 (three places at level 5).
- **Given** Amy of three with two Pokémon, **when** the battle starts,
  **then** "Twins Amy sent out Flamon and Icemon!", the third place empty;
  won, the money of two places.

Tests: `tests/battle/triple_trainers_test.gd::test_a_lone_trainer_of_three_sends_its_three_together_and_wins_the_money_of_three`,
`tests/battle/triple_trainers_test.gd::test_a_lone_trainer_of_three_with_two_leaves_its_third_place_empty`

### TRN-082 On the screen, three trainers stand at the screen's quarters, a lone one in the middle

As the reference's VS: one in the middle, three at x 80, 160 and 240. A
battle opening as the first games' places them as the reference's: three
from (160, 103), each next 60 right and 10 down; a lone trainer of three
at (242, 108).

- **Given** Amy, Lou and Kim, **when** they challenge, **then** their
  pictures stand at x 80, 160 and 240, the challenge, the sent-out lines
  and the three defeated lines heard, the money in the bag.
- **Given** Amy of three alone, **when** she challenges, **then** one
  picture in the middle; "Twins Amy sent out Flamon, Birdmon, and
  Icemon!".
- **Given** three trainers in a battle opening as the first games',
  **then** their pictures at (160, 103), (220, 113) and (280, 123).

Tests: `tests/battle/triple_trainers_screen_test.gd::test_three_trainers_come_together_each_picture_at_a_quarter_of_the_screen`,
`tests/battle/triple_trainers_screen_test.gd::test_a_lone_trainer_of_three_stands_in_the_middle_and_sends_its_three_together`,
`tests/battle/first_games_trainer_screen_test.gd::test_three_trainers_side_by_side_from_the_left`

### TRN-083 A triple comes of three trainers or a lone one of three; a trainer of three beside another fights double

`start_trainer` plays a triple when three trainers fight together, or
when its lone trainer's `triple` is on; an ally beside a lone trainer of
three stands in the middle, the player's at the ends (BTL-128).

- **Given** Amy of three with Lou, not of three, **when** the battle
  starts, **then** it is a double.
- **Given** Amy of three and Lou beside the player, **when** the battle
  starts, **then** the player's Plainmon, Lou's Aquamon and the player's
  Leafmon stand at places 0, 1 and 2.

Tests: `tests/battle/triple_trainers_screen_test.gd::test_a_trainer_of_three_beside_a_plain_one_fights_double`,
`tests/battle/triple_trainers_screen_test.gd::test_beside_an_ally_a_trainer_of_three_deals_the_player_s_at_the_ends`

Why: Better than the reference: a trainer of three first and another
second make its triple of two trainers, the second's picture half off the
screen, and the same two the other way round its double; the engine
fights them double either way.

Why: Better than the reference: beside an ally, the reference says no
line for the Pokémon in the third place; the engine says each one sent
out, the player's second as its first.

### TRN-084 In a Studio project, three trainers' challenge is Studio's line

- **Given** Studio's line 0 of file 73, **when** three trainers
  challenge, **then** "You are challenged by Gamin Léo, Fillette Mia and
  Montagnard Hugo!", in French "Gamin Léo, Fillette Mia et Montagnard
  Hugo veulent se battre !": each trainer's class at its own place.

Tests: `tests/studio/triple_words_test.gd::test_three_trainers_challenge_in_studio_s_line_each_class_at_its_place`

Why: the reference's challenge of three, its line 73 0, each class filled
at its own index where its line of two takes the first and the third.

### TRN-085 Two allies beside the player fight three at a time, each its own in its place

`start_trainer`'s `second_ally` (the command's `second_ally_trainer`)
brings a second trainer beside the player and the first, as the
reference's battles with two friends: a triple whatever the foes, the
player's, the first ally's and the second's Pokémon dealt in turn to the
three places, each said by its own in one box. Each ally is a trainer
like the first: its mind, its bag, its own Mega Evolution, its Pokémon
replaced from its own. Their pictures stand a step apart: the first
ally's at (118, 188), the second's at (178, 188), the screen's
`second_ally_sprite` node (`Ally2`), leaving with the player's.

- **Given** Lou and Kim beside the player against Amy alone, **when**
  the battle starts, **then** a triple: Plainmon, Aquamon and Leafmon at
  places 0, 1 and 2, "Red sent out Plainmon!", "Ace Lou sent out
  Aquamon!" and "Kid Kim sent out Leafmon!" in one box, Lou's picture at
  (118, 188) and Kim's at (178, 188); the battle is won.
- **Given** one ally, **then** no second picture.
- **Given** two allies, **then** each its Pokémon's trainer, its own bag
  and its own Mega Evolution.
- **Given** the player's Pokémon shifted to the middle and the ally's to
  an end, **when** the ally's falls, **then** the ally's next comes there.

Tests: `tests/battle/triple_allies_screen_test.gd::test_two_allies_beside_the_player_each_its_own_in_its_place`,
`tests/battle/triple_allies_screen_test.gd::test_beside_one_ally_the_second_s_picture_stays_hidden`,
`tests/battle/triple_battle_test.gd::test_two_allies_each_its_own_place_its_bag_its_mega`,
`tests/battle/triple_battle_test.gd::test_an_ally_s_pokemon_shifted_to_an_end_fallen_its_own_next_comes`

Why: Better than the reference: beside two friends, the reference names
only the player's Pokémon and the first friend's as they come, never the
second friend's; the engine says each one sent out by its own.

## Fighting in rotation

A trainer whose `rotation` is on fights in rotation, alone;
`start_trainer`'s `rotation` option, and the event command's `rotation`
(`trainer_battle` passes it on), fight one battle so, whatever the
trainer's flag. The reference has none, and a Studio trainer cannot ask
for one: a Studio game starts it from a script with the option. The
battle itself: [Battles](battles.md), BTL-147.

### TRN-130 A trainer whose `rotation` is on, or the option, fights in rotation; beside another trainer, unread

The battle is then neither a double nor a triple, its `triple` and
`double` unread. With `with`, `third`, `ally` or `second_ally` given,
`rotation` is unread, said once in the log.

- **Given** Amy of rotation, her `triple` on too, **when** her battle
  starts, **then** it is a rotation battle, one place a side.
- **Given** Amy without it, **when** `start_trainer` is given `rotation`,
  **then** that battle is one.
- **Given** Amy of rotation with Lou (`with`), **when** the battle starts,
  **then** it is a double.
- **Given** the event command's `rotation` on, **when** its rules are
  read, **then** they ask for rotation.

Tests: `tests/battle/rotation_start_test.gd::test_a_trainer_whose_rotation_is_on_fights_in_rotation_its_triple_unread`,
`tests/battle/rotation_start_test.gd::test_the_option_fights_one_battle_in_rotation_whatever_the_trainer_s_flag`,
`tests/battle/rotation_start_test.gd::test_beside_another_trainer_rotation_is_unread`,
`tests/battle/rotation_start_test.gd::test_the_event_command_asks_for_rotation_in_its_rules`

Why: the main games fight the same trainer in a triple in one version
and in rotation in the other, so one battle may ask for it; rotation
battles are one against one, never beside an ally (Bulbapedia, the fandom
wiki).

### TRN-131 In rotation, a trainer's AI that may switch rotates to a better move; one that may not never rotates

A level that may switch (`switch` among its `ai_levels`) weighs each
move of the two at the front's back as if that one stood at the front,
against the player's front, with its usual weights; a rotation with
that move is chosen only if it weighs more than the front's best move,
so on a tie the front stays. A lower level never rotates. A fainted
front is replaced from the bench, weighed as ever, those at the back
staying there.

- **Given** Amy at level 4, Icemon's Tackle at the front and Aquamon's
  Water Gun at its left, against Red's Flamon, **when** she chooses,
  **then** she rotates Aquamon in with Water Gun, which hits Flamon.
- **Given** three alike with Tackle, **when** she chooses, **then** the
  front stays, whatever the draw.
- **Given** Amy at level 3, **when** she chooses, **then** she never
  rotates.
- **Given** Crowmon in her bench, **when** her front faints, **then**
  Crowmon is weighed in, never one at the back.

Tests: `tests/battle/rotation_ai_test.gd::test_a_level_that_may_switch_rotates_to_a_better_move`,
`tests/battle/rotation_ai_test.gd::test_on_a_tie_the_front_stays`,
`tests/battle/rotation_ai_test.gd::test_a_level_that_may_not_switch_never_rotates`,
`tests/battle/rotation_ai_test.gd::test_a_fainted_front_is_replaced_from_the_bench_the_back_staying`

Why: no source describes the main games' AI in rotation; the owner chose
the levels that may switch, to a better move only (design 46, Q6).

## Its mind in a double

### TRN-068 From AI level 5, a move on one target aims at the foe it weighs most on

The `battle` config's `ai_levels` word `target`, as the reference's: in a
double, each foe the move may reach is weighed, the heaviest aimed at, a
tie drawn; below it, the foe is drawn first, and the move weighed on it
(TRN-093).

- **Given** Water Gun against Leafmon and Flamon beside it, **when** a
  level 5 mind chooses over twenty seeds, **then** always Flamon; at level
  4, both are aimed at.
- **Given** Tackle and Water Gun against Flamon then Leafmon, **when** a
  level 5 mind chooses, **then** Water Gun at Flamon.
- **Given** its partner weaker still to Water Gun, or the foe it would
  rather hit fallen, **when** it chooses, **then** neither is aimed at.
- **Given** two foes it weighs the same, **when** a level 5 mind chooses,
  **then** either is aimed at.

Tests: `tests/battle/double_trainers_test.gd::test_from_level_5_its_mind_aims_at_the_foe_its_move_weighs_most_on`

### TRN-092 A move on several Pokémon weighs its mean on all it reaches, a partner counted

As the reference's, a move whose kind is not one target (Earthquake,
Surf, Heal Bell, Rain Dance, Stealth Rock) is weighed on each Pokémon it
reaches now, its user's partner and itself included, and their mean is
its weight. A partner counts as a foe would.

- **Given** Earthquake against a Flying type and a Normal type, its
  partner beside it, **when** a level 2 trainer weighs it, **then** the
  mean of its weights on the three, the Flying type's 0; it beats a move
  weighing less than that mean.
- **Given** Heal Bell, its partner alone poisoned, **when** it weighs it,
  **then** half the partner's weight.

Tests: `tests/battle/ai_targets_test.gd::test_a_move_on_several_weighs_its_mean_on_all_it_reaches_a_partner_counted`,
`tests/battle/ai_targets_test.gd::test_a_move_on_its_side_weighs_its_mean_on_its_user_and_partner`

### TRN-093 Below level 5, the target is drawn before its move is weighed

In a double or a triple, below the level that weighs targets, a move on
one Pokémon is aimed at a foe drawn among those it may reach (none: its
own side's), then weighed on that foe, as the reference's: the move
chosen and its target go together. From level 5, each is weighed
(TRN-068).

- **Given** Water Gun against Flamon and Leafmon and a move weighing
  between its weights on them, **when** a level 2 trainer chooses over
  twenty seeds, **then** Water Gun only ever at Flamon, the other move
  when Leafmon is drawn.

Tests: `tests/battle/ai_targets_test.gd::test_below_level_5_the_target_is_drawn_before_its_move_is_weighed`,
`tests/battle/ai_targets_test.gd::test_level_5_still_weighs_each_foe_and_aims_at_the_heaviest`

### TRN-094 The AI weighs the type its move is played with

The type the move would be played with, as the battle plays it (Weather
Ball's weather, Hidden Power, Judgment, a skin, Liquid Voice, Electrify),
gives its effectiveness and its same type's bonus, as the reference's.
Reading it says nothing, draws nothing and changes no one (Magnitude,
Present, Protean); its power stays the move's.

- **Given** Weather Ball from a Water type in the rain, **when** a level 2
  trainer weighs it on a Fire type, **then** the bonus times 2.

Tests: `tests/battle/ai_targets_test.gd::test_the_type_and_same_type_bonus_are_the_played_move_s`,
`tests/battle/ai_targets_test.gd::test_the_played_type_is_read_with_nothing_said_drawn_or_changed`

## A Studio project's trainers

### TRN-070 In a Studio project, its trainers are the game's, as Studio describes them

The data import writes each of Studio's trainers as the game's
(`res://trainers/<dbSymbol>.tres`), its texts keyed, its class's words
once for all its trainers; a project read in place gives them to the
catalog as its source.

- **Given** Studio's Gary, a scout of AI level 3 with 30 of base money
  and two Full Heals, **when** the data is imported, **then** his
  trainer has that mind, money and bag, his name and texts keyed
  (`trainer.trainer_10.name`), his class `trainer_class.scout.name`, and
  their words in each language; a text line saying nothing is no text.
- **Given** a trainer whose `vsType` is 2, **when** it is imported,
  **then** it fights two at a time; one whose `vsType` is 3, three at a
  time.
- **Given** a Studio project read in place, **when** the catalog is
  asked for `trainer_13`, **then** Studio's John comes, his picture read
  from Studio's file.

Tests: `tests/studio/trainers_import_test.gd::test_a_trainer_becomes_the_game_s_its_texts_keyed_its_class_once`,
`tests/studio/trainers_import_test.gd::test_its_party_as_studio_s_levels_shininess_and_extra_settings`,
`tests/studio/trainers_import_test.gd::test_a_studio_project_read_in_place_gives_its_trainers_their_files_read_there`,
`tests/studio/trainers_import_test.gd::test_a_trainer_of_kind_three_fights_three_at_a_time_one_of_two_two`

Why: the reference says a won text, Studio's file 48, as its
`defeat_text`; the engine's texts are from the player's side, so file 48
is the `won_text` and file 47 the `lost_text`.

### TRN-111 A trainer's own battle script plays its battles

`WgTrainer.battle_script`, a game's script extending `WgBattleScript`: a
new one for each battle; with several trainers, the last of the foes',
then the allies', that has one, as the reference's. `start_trainer`'s
`battle_script` option goes first.

- **Given** Joey with his own script, **when** his battle is played,
  **then** a new one of it is the battle's and is begun; **when** a
  script is given to `start_trainer`, **then** that one.
- **Given** Amy and Lou both with a script, **when** they fight
  together, **then** Lou's; Amy with Max, who has none, **then** Amy's.

Tests: `tests/battle/battle_script_screen_test.gd::test_a_trainer_s_own_script_is_its_battles_unless_start_trainer_gives_one`,
`tests/battle/double_trainers_screen_test.gd::test_two_trainers_battle_script_the_last_s_that_has_one`

### TRN-112 In a Studio project, a trainer's `battleId` is its battle script once translated

Studio's `battleId` names the game's script `<number>.gd` in the
`wildgrass/studio/battle_scripts` setting's folder (`00003.gd`), as
`setup_start_battle`'s; 0, none. A script not translated yet is a
problem the import says once, the trainer fighting without.

- **Given** trainer 10 of `battleId` 3, the game having `00003.gd`,
  **when** the data is imported, **then** his battles' script is it.
- **Given** trainers 11 and 12 of `battleId` 4, which the game lacks,
  **then** neither has one, said once; trainer 13 of `battleId` 0 has
  none.

Tests: `tests/studio/trainers_import_test.gd::test_its_battle_id_gives_its_battles_the_game_s_script_once_translated`

### TRN-071 Its Pokémon are Studio's rows: a fixed level or a range, its shininess, its extra settings

- **Given** a Gallade of level 33 with its moves, item, ability, nature,
  gender, friendship, IVs, EVs, nickname, ball and original trainer,
  **when** it is imported, **then** the row gives each to the maker.
- **Given** a Beedrill of levels 30 to 32 with a shiny rate of 0, and a
  Whirlipede with a rate of 0.25, **when** they are imported, **then**
  the Beedrill's level is drawn from 30 to 32 and it is never shiny, the
  Whirlipede's code drawn as any Pokémon's, then one more draw at 0.25
  (`shiny_chance`, as a wild one's, ENC-070); an automatic one draws as
  any Pokémon.
- **Given** moves Studio leaves unset (`__undef__`), **when** imported,
  **then** those places keep the moves learned by level; four unset are
  no moves given.
- **Given** a move Studio takes away (`__remove__`), **when** imported,
  **then** an empty move: the maker takes that place away (PKM-030).

Tests: `tests/studio/trainers_import_test.gd::test_its_party_as_studio_s_levels_shininess_and_extra_settings`

Why: the reference makes a trainer's Pokémon as a wild group's: the same
extra settings read, the code drawn, then the rate once. The engine does
the same (`setup_of` of the encounters' import, shared); the rate was the
code's, drawn with the Shiny Charm's tries. Changed 2026-12-21.

### TRN-072 Its pictures and musics are Studio's files, copied into the game

Its picture and artworks from `graphics/battlers/`; its bar from
`graphics/battlebacks/vs_bar/`, `bar_dpp_<picture>` else
`bar_hgss_<picture>`, and its mugshot `mugshot_<picture>`, as the
reference finds them, the case of the names aside; its musics from
`audio/bgm/`. A file not found is none.

- **Given** Studio's sprite `Dragon-tamer-02`, an `hgss` bar and a
  mugshot, **when** the trainer is imported, **then** its picture, big
  artwork, bar and mugshot are the game's copies; no small artwork.
- **Given** a battle music and an eye music Studio has, and a victory
  music it lacks, **when** it is imported, **then** both are copied into
  the game's music folder and named, the third left out and said.
- **Given** both bars, **when** it is imported, **then** the fourth
  games' one; with no picture, no bar nor mugshot.

Tests: `tests/studio/trainers_import_test.gd::test_its_pictures_and_musics_copied_into_the_game_as_studio_finds_them`,
`tests/studio/trainers_import_test.gd::test_its_bar_of_the_fourth_games_first_and_none_with_no_picture`

### TRN-073 A trainer Studio's scripts could not name by its number is said by the import

Studio's scripts name a trainer by its number, `trainer_<number>` in the
game.

- **Given** a file that is no trainer, a trainer `trainer_5` numbered 6,
  and a class Studio lacks, **when** the data is imported, **then** each
  is a problem the import prints; the class's id stands for its words.

Tests: `tests/studio/trainers_import_test.gd::test_a_file_not_a_trainer_and_a_number_not_its_symbol_s_are_problems`
