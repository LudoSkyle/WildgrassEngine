# Held items

This page states what the items a Pokémon holds do in battle today, and why
where they differ from the reference: how an item is found and used up, the
items of a blow, the moves an item refuses, and the items of the turn. The
moves that move an item (Thief, Trick, Pluck) and the weather's rocks are
the moves page's; the abilities that read an item, the abilities page's.
How to use them: the wiki's [Add an item](../wiki/Add-an-item.md),
[Make an item work in battle](../wiki/Make-an-item-work-in-battle.md) and
[Write an ability or item effect](../wiki/Write-an-ability-or-item-effect.md).

## An item in battle

### HLD-001 A held item acts through its own effect, asked after the field's and its holder's ability

Made once, and made again when the held item changes; holding nothing,
none.

- **Given** a Pokémon with Intimidate holding Leftovers, in the rain,
  **when** its effects are asked, **then** the rain's, then Intimidate's,
  then the Leftovers'.
- **Given** the same Pokémon, **when** its item is taken, **then** only
  its ability is asked.

Tests: `tests/battle/abilities_items_test.gd::test_an_ability_and_an_item_are_their_battler_s_effects_after_the_field_s`,
`tests/battle/abilities_items_test.gd::test_one_made_once_then_again_when_its_symbol_changes`

### HLD-002 An item the engine has no effect for does nothing in battle; a game's own effect replaces the engine's

- **Given** a Pokémon holding a Potion, **when** its effects are asked,
  **then** none.
- **Given** a game that gives Leftovers an effect of its own, **when** the
  holder's item is asked, **then** the game's effect.

Tests: `tests/battle/abilities_items_test.gd::test_one_the_engine_has_no_effect_for_does_nothing`,
`tests/battle/abilities_items_test.gd::test_a_game_s_effect_wins_over_the_engine_s_an_unknown_kind_ignored`

### HLD-003 An item's banner shows the item's name over its holder

- **Given** Leftovers held by the player's Pokémon, **when** their banner
  is shown, **then** an item event for that Pokémon, naming Leftovers.

Tests: `tests/battle/abilities_items_test.gd::test_an_item_s_banner_is_an_item_event_with_its_name`

### HLD-004 Leftovers give back a sixteenth of the max HP at the end of each turn, at least 1, and say so

Not at full HP, nor to a holder fainted or off the field, nor under Heal
Block, unsaid (BTL-135). A foe's are said with the wild line.

- **Given** the player's Pokémon below full HP holding Leftovers, **when**
  the turn ends, **then** it gets back a sixteenth of its max HP, then
  "{pokemon} restored its health using its Leftovers!".
- **Given** a holder of 15 max HP, **when** the turn ends, **then** 1 HP.

Tests: `tests/battle/abilities_items_test.gd::test_leftovers_give_back_a_16th_at_the_end_of_turn_said`,
`tests/battle/abilities_items_test.gd::test_leftovers_at_full_hp_do_nothing_and_give_at_least_1`,
`tests/battle/abilities_items_test.gd::test_a_foe_s_leftovers_are_said_as_the_wild_one_s`,
`tests/battle/abilities_items_test.gd::test_leftovers_of_a_fainted_holder_do_nothing`,
`tests/battle/heal_block_test.gd::test_leftovers_under_heal_block_give_nothing_unsaid`

### HLD-005 An item used up is gone after the battle too; one given in the battle leaves the holder's own to come back

- **Given** a Pokémon holding Leftovers, **when** they are used up,
  **then** it holds nothing, now and after the battle.
- **Given** a Pokémon of its own holding Leftovers, given a gem in the
  battle, **when** the gem is used up, **then** it holds nothing, and
  Leftovers after the battle.

Tests: `tests/battle/held_items_blow_test.gd::test_use_up_empties_the_item_and_its_own_kept_one`,
`tests/battle/held_items_blow_test.gd::test_use_up_of_an_item_given_in_battle_keeps_its_own`

### HLD-006 A change of held item is told once to its holder's effects and to those of the Pokémon that made it

- **Given** the foe giving the player's Pokémon Leftovers, **when** the
  item changes, **then** both Pokémon's effects are told once.

Tests: `tests/battle/abilities_item_change_test.gd::test_change_item_tells_the_holder_s_effects_and_the_launcher_s_once`

## The items of a blow

### HLD-007 Life Orb strengthens its holder's moves by 1.3, a critical hit too

The foe's moves on the holder are left as they are.

- **Given** a Pokémon holding Life Orb, **when** its Tackle's damage is
  counted, **then** 1.3 times the damage without it, critical or not.

Tests: `tests/battle/held_items_blow_test.gd::test_life_orb_strengthens_the_holder_s_moves_after_the_critical_hit`

### HLD-008 After an action that dealt a blow, a Life Orb costs its holder a tenth of its max HP, once

Said before the next action: "{pokemon} is hurt by its Life Orb!". A
multi-hit move costs it once. Only a blow dealt to another by one of the
holder's moves counts, standing or knocked out, or taken by its doll
(Substitute).

- **Given** a faster holder of Life Orb using Tackle, **when** the turn is
  played, **then** "used", the blow, a tenth of its max HP lost and its
  line, then the foe's move.

Tests: `tests/battle/held_items_blow_test.gd::test_life_orb_hurts_its_holder_a_tenth_once_its_action_is_over`,
`tests/battle/held_items_blow_test.gd::test_life_orb_hurts_once_for_a_multi_hit_move`,
`tests/battle/held_items_blow_test.gd::test_life_orb_marks_only_another_s_blow_by_the_holder_s_move`,
`tests/battle/procedure_substitute_test.gd::test_life_orb_hurts_its_holder_after_a_blow_a_doll_took_as_the_main_games`

Why: Better than the reference: a blow on a doll costs nothing, so Life
Orb's strength comes free against one, as the main games have not given
it since the fifth generation.

### HLD-009 Life Orb costs nothing with no blow dealt, with Magic Guard, or for a move Sheer Force strengthened

A plain move under Sheer Force, or a move with an added effect without
it, still costs.

- **Given** a holder using Tackle on a Ghost, **when** it is used,
  **then** no HP lost.
- **Given** a holder with Sheer Force using Ember, **when** it hits,
  **then** no HP lost; Tackle, a tenth.

Tests: `tests/battle/held_items_blow_test.gd::test_life_orb_hurts_nothing_without_a_blow_dealt`,
`tests/battle/held_items_blow_test.gd::test_life_orb_spares_magic_guard_and_a_sheer_force_boost`

### HLD-010 Life Orb can knock its holder out, but says nothing once its blow won the battle

- **Given** a holder at 1 HP, **when** its blow lands, **then** its Life
  Orb line, then it faints.
- **Given** a blow knocking out the last foe, **when** it lands, **then**
  the holder loses nothing.

Tests: `tests/battle/held_items_blow_test.gd::test_life_orb_can_knock_its_holder_out`,
`tests/battle/held_items_blow_test.gd::test_life_orb_says_nothing_once_its_blow_won_the_battle`

### HLD-011 A Life Orb's blow is forgotten as its holder leaves the field; a holder off the field or fainted loses nothing

- **Given** a holder that dealt a blow and is switched out, **when** the
  action ends, **then** it loses nothing.

Tests: `tests/battle/held_items_blow_test.gd::test_life_orb_s_mark_ends_as_its_holder_leaves`

### HLD-012 The Choice items raise one stat by half: Choice Band the Attack, Choice Specs the Special Attack, Choice Scarf the Speed; Assault Vest the Special Defense

Only the holder's, and only that stat.

- **Given** a Pokémon of Attack 120 holding Choice Band, **when** its
  Attack is read in battle, **then** 180; its other stats as they are.

Tests: `tests/battle/held_items_blow_test.gd::test_the_choice_items_and_assault_vest_raise_one_stat_by_half`

### HLD-013 Wide Lens raises its holder's chance to hit by a tenth

- **Given** a holder of Wide Lens using Tackle, **when** its chance is
  counted, **then** 110 %; the foe's Tackle, 100 %.

Tests: `tests/battle/held_items_blow_test.gd::test_wide_lens_raises_the_holder_s_chance_to_hit`

### HLD-014 Sea Incense and Sharp Beak strengthen their holder's Water and Flying moves by 1.2, by the type the move is played with

- **Given** a holder of Sea Incense, **when** it uses a move played as
  Water, **then** its power × 1.2; Tackle, as it is.

Tests: `tests/battle/held_items_blow_test.gd::test_sea_incense_and_sharp_beak_strengthen_their_type_as_played`

Why: the reference reads the move's type from its data, not the type it
is played with. The engine follows the main games.

### HLD-015 A gem strengthens its holder's first damaging move of its type by 1.3, shows its banner and is used up

The next blow finds no gem.

- **Given** a holder of Electric Gem, **when** its Thunder Shock's damage
  is counted, **then** the gem's banner, 1.3 times the damage, the gem
  gone; the next blow, the plain damage.

Tests: `tests/battle/held_items_blow_test.gd::test_the_gem_strengthens_its_first_move_of_its_type_and_is_used_up`

### HLD-016 A gem is kept, and shows nothing, for a move of another type, another's move, or a target its type cannot touch

- **Given** a holder of Electric Gem using Thunder Shock on a Ground type,
  **when** it is used, **then** no banner, and the gem still held.

Tests: `tests/battle/held_items_blow_test.gd::test_the_gem_is_kept_on_another_type_another_s_move_or_an_immunity`

Why: the reference shows the gem's banner on a miss or a status move,
without using it up.

### HLD-017 Focus Sash leaves its holder 1 HP against a move's blow that would knock it out from full HP, then is used up

After the HP fall: the item's banner, then "{pokemon} endured the hit!".
At 1 max HP too.

- **Given** a foe at full HP holding Focus Sash, **when** a blow far
  stronger than its HP lands, **then** 1 HP left, its banner, "The wild
  {pokemon} endured the hit!", and the sash gone after the battle.

Tests: `tests/battle/held_items_blow_test.gd::test_focus_sash_leaves_its_holder_1_hp_then_its_banner_words_and_is_used_up`,
`tests/battle/held_items_blow_test.gd::test_focus_sash_at_1_max_hp_is_used_up_as_it_holds`

### HLD-018 Focus Sash does nothing below full HP, against a blow its holder survives, or against damage that is not a move's

- **Given** a holder of Focus Sash 1 HP below its max, **when** a lethal
  blow lands, **then** it faints, the sash still held.

Tests: `tests/battle/held_items_blow_test.gd::test_focus_sash_does_nothing_below_full_hp_or_for_a_blow_it_survives`

### HLD-019 Sturdy holds a blow back before Focus Sash, which is kept

- **Given** a holder of Focus Sash with Sturdy, **when** a lethal blow
  lands, **then** Sturdy's banner, 1 HP, and the sash still held.

Tests: `tests/battle/held_items_blow_test.gd::test_focus_sash_is_kept_when_sturdy_held_the_blow_back`

### HLD-020 Focus Sash holds back only the first lethal blow of a multi-hit move

- **Given** a holder of Focus Sash, **when** a strong multi-hit move hits
  it, **then** it holds the first blow, faints at the second, and the sash
  is gone.

Tests: `tests/battle/held_items_blow_test.gd::test_focus_sash_holds_the_first_lethal_blow_of_many_only`

### HLD-021 Focus Sash is used up as it holds: a Magician finds nothing to take, Unburden is told after its words

- **Given** a Magician's lethal blow on a holder of Focus Sash, **when**
  it lands, **then** 1 HP left, and the Magician takes nothing.
- **Given** a holder with Unburden, **when** its sash holds, **then** the
  sash's banner, its words, then Unburden's banner, once.

Tests: `tests/battle/held_items_blow_test.gd::test_a_magician_finds_no_sash_once_it_held_the_blow_back`,
`tests/battle/held_items_blow_test.gd::test_unburden_tells_the_sash_used_up_after_its_words`

### HLD-022 Rocky Helmet costs the user of a contact move a sixth of its max HP, at least 1, and says so

Its banner, the HP lost, then "{pokemon} was hurt by the Rocky Helmet!".
The helmet stays on its holder.

- **Given** a foe holding Rocky Helmet, **when** the player's Scratch hits
  it, **then** the helmet's banner, a sixth of the user's max HP lost, its
  line.

Tests: `tests/battle/held_items_blow_test.gd::test_rocky_helmet_hurts_a_contact_move_s_user_its_banner_then_its_words`,
`tests/battle/held_items_blow_test.gd::test_the_helmet_takes_a_sixth_of_the_max_hp_at_least_1`

Why: the reference never says the helmet's line, and hurts a Magic Guard
user too.

### HLD-023 Rocky Helmet spares a move without contact, a Magic Guard user and a Long Reach user

- **Given** a foe holding Rocky Helmet, **when** the player's Swift hits
  it, **then** no banner, no HP lost.

Tests: `tests/battle/held_items_blow_test.gd::test_rocky_helmet_spares_a_move_without_contact_and_magic_guard`

### HLD-024 Rocky Helmet hurts at each blow, until the user faints, and even as its holder faints

- **Given** a user with a little more than a sixth of its HP, **when** its
  multi-hit move hits the holder, **then** two helmet banners, and the
  user faints.
- **Given** a holder at 1 HP, **when** a contact blow knocks it out,
  **then** the helmet still hurts the user.

Tests: `tests/battle/held_items_blow_test.gd::test_rocky_helmet_hurts_at_each_blow_and_stops_a_fainted_user`,
`tests/battle/held_items_blow_test.gd::test_rocky_helmet_hurts_even_as_its_holder_faints`

### HLD-025 Rocky Helmet never hurts its own holder, nor a user already fainted

- **Given** a holder hurting itself, **when** the helmet is told, **then**
  nothing.

Tests: `tests/battle/held_items_blow_test.gd::test_rocky_helmet_hurts_its_own_holder_nothing`

### HLD-026 A Magician taking a Rocky Helmet is still hurt by it

- **Given** a Magician's Scratch on a holder of Rocky Helmet, **when** it
  hits, **then** Magician's banner, then the helmet's, a sixth of the
  Magician's HP lost, and it holds the helmet.

Tests: `tests/battle/held_items_blow_test.gd::test_a_magician_taking_the_helmet_is_still_hurt_by_it`

## The moves an item refuses

### HLD-027 Once its holder used a move, a Choice item refuses every other

The menu leaves them out; choosing one shows the item's banner and
"{pokemon} cannot use {move}!", and the choice is asked again.

- **Given** a holder of Choice Scarf that used Tackle, **when** the
  player chooses Scratch, **then** the scarf's banner, "… cannot use
  Scratch!", and no choice taken; Tackle is taken.

Tests: `tests/battle/held_items_choice_test.gd::test_a_choice_item_refuses_any_other_move_once_one_was_used`,
`tests/battle/held_items_choice_test.gd::test_the_refusal_names_the_move`

### HLD-028 A Choice item locks on its holder's last move but Struggle, a move tried counted

- **Given** a holder that tried Scratch, then struggled, **when** its
  usable moves are read, **then** Scratch alone.

Tests: `tests/battle/held_items_choice_test.gd::test_the_lock_skips_struggle_and_counts_a_move_tried`

Why: the reference reads the last move, Struggle too, and can fail on a
history of Struggle alone.

### HLD-029 The lock ends as its holder leaves the field; a move used on the turn it came does not lock it

- **Given** a locked holder switched out and back, **when** its moves are
  read, **then** all are usable.

Tests: `tests/battle/held_items_choice_test.gd::test_the_lock_ends_as_the_holder_leaves_and_a_move_of_its_entry_turn_counts_not`

### HLD-030 A holder with no move left to use struggles

Its locked move out of PP, or every move refused.

- **Given** a holder of Choice Band locked on Tackle with no PP left,
  **when** the turn is played, **then** it uses Struggle, a success.
- **Given** a holder of Assault Vest knowing only Growl, **when** the turn
  is played, **then** it uses Struggle.

Tests: `tests/battle/held_items_choice_test.gd::test_a_locked_holder_with_no_pp_left_struggles`,
`tests/battle/held_items_choice_test.gd::test_with_every_move_refused_the_holder_struggles`

### HLD-031 An item refuses moves to its holder only, and draws nothing

- **Given** a foe holding Choice Band, **when** the player's moves are
  read, **then** all are usable.

Tests: `tests/battle/held_items_choice_test.gd::test_a_choice_item_refuses_only_its_holder`,
`tests/battle/held_items_choice_test.gd::test_the_refusal_draws_nothing_on_a_speed_tie`

### HLD-032 A wild Pokémon locked by its Choice item keeps to its move

- **Given** a wild foe holding Choice Band that used Scratch, **when**
  three turns are played, **then** it uses Scratch each time.

Tests: `tests/battle/held_items_choice_test.gd::test_the_wild_ai_keeps_to_its_locked_move`

### HLD-033 A move chosen before the item came, then refused, is said and fails, its PP kept

- **Given** a wild foe that used Tackle, given a Choice Scarf by Trick
  before its own Scratch, **when** it moves, **then** "used Scratch!",
  "But it failed!", no PP spent.

Tests: `tests/battle/held_items_choice_test.gd::test_a_move_used_anyway_fails_after_its_words`

### HLD-034 Assault Vest refuses its holder's status moves

- **Given** a holder of Assault Vest knowing Growl and Tackle, **when**
  the player chooses Growl, **then** the vest's banner and "… cannot use
  Growl!"; Tackle stays usable after.

Tests: `tests/battle/held_items_choice_test.gd::test_assault_vest_refuses_its_holder_s_status_moves`

### HLD-035 A disabled move is refused for 4 turns, then its end is said

When chosen: "{pokemon}'s {move} is disabled!". As it ends:
"{pokemon}'s move is no longer disabled!".

- **Given** Tackle disabled, **when** the player chooses it, **then** "…'s
  Tackle is disabled!" and no choice taken; four turns later, the end
  said and Tackle usable.

Tests: `tests/battle/held_items_choice_test.gd::test_disable_refuses_its_move_four_turns_then_says_it_ended`

### HLD-036 A disabled move used anyway says so and fails, and a rampage stops

- **Given** a Pokémon in Outrage's rampage whose Outrage is disabled,
  **when** the turn is played, **then** "… is disabled!", a failure, and
  a choice asked next turn.

Tests: `tests/battle/held_items_choice_test.gd::test_a_disabled_move_used_anyway_says_so_and_fails`

### HLD-037 A disable is its holder's alone, and ends as it leaves the field

- **Given** the player's Tackle disabled, **when** the foe's moves are
  read, **then** its Tackle is usable; the player's Pokémon switched out,
  its disable is gone.

Tests: `tests/battle/held_items_choice_test.gd::test_disable_refuses_only_its_holder`,
`tests/battle/held_items_choice_test.gd::test_disable_ends_as_its_holder_leaves`

## The items of the turn

### HLD-038 Quick Claw lets its holder move first in its priority two times in ten, said just before its action

Drawn for its holder only; "{pokemon}'s {item} let it move first!".

- **Given** a slower holder of Quick Claw, **when** its claw works,
  **then** its line, then its move, before the foe's; else, after.

Tests: `tests/battle/held_items_turn_test.gd::test_quick_claw_lets_its_holder_go_first_two_times_in_ten`,
`tests/battle/held_items_turn_test.gd::test_quick_claw_s_holder_acts_first_in_its_priority_its_words_just_before`

Why: the reference draws for one battler at most, never the first in
order, and says it as the turn starts. Every holder can get it here.

### HLD-039 Quick Claw never goes above a move of higher priority

- **Given** a holder of Quick Claw using Splash, **when** the foe uses
  Quick Attack, **then** the foe moves first, every turn.

Tests: `tests/battle/held_items_turn_test.gd::test_quick_claw_goes_not_above_a_higher_priority`

### HLD-040 Big Root gives back 1.3 times as much of its holder's draining moves, the damage the same

Only its holder's moves, and a seed's drain (Leech Seed, MOV-089) to its
holder; nothing drawn.

- **Given** a holder of Big Root at 1 HP using Giga Drain, **when** it
  hits, **then** the same damage, and 1.3 times the HP drained without
  it, rounded down.
- **Given** a holder of Big Root at 1 HP that seeded the foe, **when** the
  turn ends, **then** the foe loses 1/8 of its max HP, the holder gets
  1.3 times that, rounded down.

Tests: `tests/battle/held_items_turn_test.gd::test_big_root_gives_back_more_of_its_holder_s_drain`,
`tests/battle/held_items_turn_test.gd::test_big_root_strengthens_only_its_holder_s_move`,
`tests/battle/held_items_turn_test.gd::test_a_drain_draws_nothing_on_a_speed_tie`,
`tests/battle/leech_seed_test.gd::test_big_root_gives_the_seeder_1_3_times_the_part_the_seeded_losing_the_same`

Why: Better than the reference: its seed drains with no move, so Big
Root leaves it as it is, where the main games give 1.3 times as much.

### HLD-041 White Herb brings its holder's lowered stages back to 0 after an action, then is used up

Its banner, then "{pokemon} returned its status to normal using its
White Herb!"; the raised stages are kept.

- **Given** a holder of White Herb at defense +2, **when** the foe's
  Growl lowers its Attack, **then** after that action the herb's banner,
  its line, Attack at 0, Defense +2, the herb gone.

Tests: `tests/battle/held_items_turn_test.gd::test_white_herb_restores_the_lowered_stages_after_the_action`

### HLD-042 White Herb also brings back an Intimidate's drop as its holder enters

Faster or slower than the foe.

- **Given** a holder of White Herb facing an Intimidate, **when** the
  battle starts, **then** Intimidate's banner, then the herb's, Attack at
  0.

Tests: `tests/battle/held_items_turn_test.gd::test_white_herb_restores_an_intimidate_s_drop_as_it_enters`

Why: the reference waits for the end of an action, so a drop at the
entry stays until then.

### HLD-043 White Herb is kept until a stage is lowered with its holder standing on the field

- **Given** a holder with only raised stages, or fainted, or off the
  field, **when** an action ends, **then** nothing, the herb still held.

Tests: `tests/battle/held_items_turn_test.gd::test_white_herb_waits_for_a_lowered_stage_and_its_holder_standing`

### HLD-044 Persim Berry cures its holder's confusion as it comes, and is used up

Right after the confusion: "{pokemon} snapped out of its confusion.", no
banner.

- **Given** a holder of Persim Berry, **when** the foe's Confuse Ray hits
  it, **then** "became confused", then "snapped out of its confusion.",
  the berry gone after the battle too.

Tests: `tests/battle/held_items_turn_test.gd::test_persim_berry_cures_its_holder_s_confusion_as_it_comes`

### HLD-045 Persim Berry is kept for another status, another Pokémon's confusion, or a holder fainted

- **Given** a holder of Persim Berry, **when** it is poisoned, **then**
  the berry stays.

Tests: `tests/battle/held_items_turn_test.gd::test_persim_berry_keeps_for_another_status_or_another_battler`

### HLD-046 A Mega Stone never leaves a Pokémon whose form Mega Evolves with it

Another evolution held by an item does not keep it.

- **Given** a foe holding the stone its form Mega Evolves with, **when**
  Thief would take it, **then** it cannot.

Tests: `tests/battle/held_items_turn_test.gd::test_a_mega_stone_never_leaves_its_own_species`

### HLD-047 In a Studio project, a held item's lines are said for one item, its wild line too

See STU-026.

### HLD-048 Mental Herb ends every mental effect on its holder after an action, then is used up

A love, Encore, Taunt, Torment, Heal Block or Disable: after that action
its banner, the herb gone, then each one's own words as it ends, at once.
No line of the herb's own.

- **Given** a holder of Mental Herb under Taunt, Disable, Heal Block and
  a love, **when** an action ends, **then** the herb's banner, then
  "…'s taunt wore off!", the Disable's, the Heal Block's and "… got over
  its infatuation.", none left, the herb gone.

Tests: `tests/battle/mental_herb_test.gd::test_it_ends_every_mental_effect_after_the_action_its_banner_then_each_one_s_words`

Why: Better than the reference: it ends them all, as the main games;
the reference's ends only the first it finds. Bulbapedia and Poképédia
say it cures all of them.

### HLD-049 Mental Herb is kept with nothing mental on its holder; Oblivious cures first

Oblivious's cure (RCT-066) comes before the herb after an action, as the
reference's: a love or a taunt Oblivious ends leaves the herb held, but
a Disable left with them still uses it.

- **Given** a holder of Mental Herb with nothing mental, **when** an
  action ends, **then** nothing, the herb still held.
- **Given** a holder of Mental Herb with Oblivious and a love, **when** an
  action ends, **then** Oblivious's banner, "… got over its
  infatuation.", the herb still held.
- **Given** the same with a Taunt and a Disable, **when** an action ends,
  **then** Oblivious's banner, "…'s taunt wore off!", then the herb's
  banner and the Disable's end.

Tests: `tests/battle/mental_herb_test.gd::test_nothing_mental_the_herb_kept`,
`tests/battle/mental_herb_test.gd::test_a_love_oblivious_cured_leaves_the_herb_held`,
`tests/battle/mental_herb_test.gd::test_oblivious_cures_first_the_herb_then_what_is_left_as_the_reference`

### HLD-050 Leppa Berry gives 10 PP back to a move at 0 PP at the end of a turn, then is used up

As the reference's: at the end of a turn, a holder with a move at 0 PP
eats it, "{pokemon} restored PP to its {move} move using {item}!", no
banner, the berry gone after the battle too. A move gets back 10 PP, at
most its most. Eaten through Pluck, it restores its eater's move
(MOV-077).

- **Given** a holder of Leppa Berry with Growl at 0 PP of 40, **when** a
  turn ends, **then** "restored PP to its Growl move using Leppa Berry!",
  Growl at 10 PP, the berry gone.
- **Given** the same with Growl at 1 PP, **when** a turn ends, **then**
  nothing, the berry held; **when** Growl is used and the turn ends,
  **then** Growl at 10 PP, the berry gone.
- **Given** Growl at 0 PP of 5, **when** a turn ends, **then** Growl at
  5 PP.
- **Given** a wild holder, **when** a turn ends, **then** the wild line.
- **Given** a game whose items do not list Leppa Berry, **when** a turn
  ends, **then** nothing, the berry held.

Tests: `tests/battle/leppa_berry_test.gd::test_at_the_end_of_a_turn_a_move_at_0_pp_gets_10_back_then_the_berry_is_gone`,
`tests/battle/leppa_berry_test.gd::test_it_waits_for_a_move_to_drop_to_0_pp`,
`tests/battle/leppa_berry_test.gd::test_a_move_s_pp_come_back_at_most_to_its_most`,
`tests/battle/leppa_berry_test.gd::test_a_wild_holder_s_line_is_the_wild_one`,
`tests/battle/leppa_berry_test.gd::test_a_berry_the_game_does_not_list_stays_held`

Why: Better than the reference: it keeps the PP at the move's most,
where the reference computes that cap then drops it; the bag's Leppa
Berry already stops there (`pp_restored()`).

### HLD-051 Leppa Berry's move is the first at 0 PP, else the one with the fewest PP of those missing some, else the one with the fewest

As the reference, a tie to the first; only Bulbapedia gives another for
a berry eaten by force (the first move missing some PP). Eaten through
Pluck, the user's move it just used may be one missing some.

- **Given** moves at 3/5, 2/10, 0/5 and 0/5 PP, **when** the berry picks
  one, **then** the third.
- **Given** moves at 5/5, 4/10, 4/8 and 1/1 PP, **when** the berry picks
  one, **then** the second.
- **Given** moves at 5/5, 3/3 and 3/3 PP, **when** the berry picks one,
  **then** the second.
- **Given** no move, **when** the berry is eaten, **then** nothing said.

Tests: `tests/battle/leppa_berry_test.gd::test_the_first_at_0_pp_else_the_fewest_of_those_missing_some_else_the_fewest`,
`tests/battle/leppa_berry_test.gd::test_eaten_by_one_with_no_move_it_says_nothing`

### HLD-052 Black Sludge gives a Poison type 1/16 of its HP back at the end of a turn, its banner first

As the reference: its banner, then "{pokemon} had its HP restored.", at
least 1 HP. At full HP or under Heal Block, nothing.

- **Given** a Poison type at 1 HP holding Black Sludge, **when** a turn
  ends, **then** its banner, its HP, then "had its HP restored.", 1/16
  of its HP back.
- **Given** the same at full HP, or under Heal Block, **when** a turn
  ends, **then** nothing, not even "prevented from healing".

Tests: `tests/battle/black_sludge_test.gd::test_a_poison_holder_gets_a_sixteenth_back_its_banner_then_its_words`,
`tests/battle/black_sludge_test.gd::test_a_poison_holder_at_full_hp_or_under_heal_block_nothing`,
`tests/battle/black_sludge_test.gd::test_at_least_one_hp_either_way`

### HLD-053 Black Sludge takes 1/8 of its HP from any other holder at the end of a turn, unless Magic Guard

As the reference: its HP, then "{pokemon} is hurt by its {item}!", at
least 1 HP, before it may faint; no banner. The holder's types as they
are now (a Poison type no more is hurt).

- **Given** a Normal type holding Black Sludge, **when** a turn ends,
  **then** 1/8 of its HP lost, then "is hurt by its Black Sludge!".
- **Given** the same at 1 HP, **when** a turn ends, **then** it faints.
- **Given** Magic Guard, **when** a turn ends, **then** nothing.

Tests: `tests/battle/black_sludge_test.gd::test_another_holder_loses_an_eighth_its_words_no_banner`,
`tests/battle/black_sludge_test.gd::test_its_words_name_the_item_and_may_knock_the_holder_out`,
`tests/battle/black_sludge_test.gd::test_magic_guard_keeps_its_damage_off`,
`tests/battle/black_sludge_test.gd::test_a_poison_type_no_more_is_hurt`,
`tests/battle/black_sludge_test.gd::test_at_least_one_hp_either_way`

### HLD-054 Red Card drags the user of a blow on its standing holder out, then is used up

As the reference: after the blow, its banner, the card gone after the
battle too; once the action is over, one of the user's trainer's drawn
to come, "{pokemon} was dragged out!", the player not asked, then the
turn goes on. No words of its own. Not on a holder the blow knocked out,
nor for a status move, nor the holder's own blow; once for a move that
hits more than once. A user knocked out by the blow's effects (recoil,
Rough Skin) is still replaced by the one drawn. U-turn into it: MOV-146.

- **Given** a wild Red Card holder, **when** the player's Pokémon hits
  it with Tackle, **then** its HP, its banner, then the player's second
  Pokémon "was dragged out!", the wild one acts, the card gone.
- **Given** a trainer's Pokémon hitting the player's holder, **when** the
  blow lands, **then** "The opposing … was dragged out!".
- **Given** the holder at 1 HP, **when** Tackle knocks it out, **then**
  nothing; **given** Growl, **then** nothing; **given** the holder's own
  Tackle, **then** nothing, the card held.
- **Given** Double Kick, **when** it hits twice, **then** one banner, one
  dragged out.
- **Given** the user at 1 HP using Double-Edge, **when** its recoil knocks
  it out, **then** the banner, its faint, then the one drawn "was dragged
  out!", the player not asked.
- **Given** the user at 1 HP using Jab on a holder with Rough Skin,
  **when** Rough Skin knocks it out, **then** the card's banner after its
  faint, then the one drawn "was dragged out!".
- **Given** a trainer's Pokémon at 1 HP using Double-Edge on the player's
  holder, **when** its recoil knocks it out, **then** its experience
  given, the one drawn "was dragged out!", the battle goes on.
- **Given** Outrage's first turn on a holder, **when** it hits, **then**
  its user dragged out, its rampage gone with it.

Tests: `tests/battle/red_card_test.gd::test_a_blow_on_the_holder_drags_its_user_out_then_the_turn_goes_on`,
`tests/battle/red_card_test.gd::test_a_trainer_s_pokemon_is_dragged_out_too_its_words_the_foe_s`,
`tests/battle/red_card_test.gd::test_not_a_status_move_nor_a_holder_knocked_out`,
`tests/battle/red_card_test.gd::test_the_holder_s_own_blow_nothing`,
`tests/battle/red_card_test.gd::test_a_multi_hit_move_drags_once`,
`tests/battle/red_card_test.gd::test_a_user_knocked_out_by_its_recoil_is_still_replaced_by_the_one_drawn`,
`tests/battle/red_card_test.gd::test_a_user_knocked_out_by_rough_skin_first_is_still_replaced`,
`tests/battle/red_card_test.gd::test_a_trainer_s_user_knocked_out_by_its_recoil_still_gives_its_experience`,
`tests/battle/red_card_test.gd::test_outrage_s_first_turn_drags_its_user_out_unlocked`

### HLD-055 Red Card stays held when its user has no one to come, rampages, already leaves or takes added effects off with Sheer Force

As the reference: no banner, the card kept, when the user is a wild
Pokémon alone or a trainer's last, is in the middle of its rampage
(Outrage), already leaves (a second card hit by the same move), or used
a move whose added effects its Sheer Force took off. A user with Guard
Dog stays, after the banner, the card used up all the same.

- **Given** a lone wild Pokémon hitting the player's holder, or the
  player's last hitting a wild one, **when** the blow lands, **then**
  nothing, the card held.
- **Given** Outrage's second turn on a holder, **when** it hits, **then**
  nothing, the user stays.
- **Given** two wild holders hit by one move, **when** it lands, **then**
  one banner, one dragged out, one card kept.
- **Given** Sheer Force and Ember, **when** it hits, **then** nothing;
  **given** Sheer Force and Tackle, or Ember without it, **then**
  dragged out.
- **Given** Guard Dog, **when** Tackle hits, **then** the banner, the
  card gone, the user stays.

Tests: `tests/battle/red_card_test.gd::test_with_no_one_to_come_nothing_the_card_kept`,
`tests/battle/red_card_test.gd::test_a_user_in_the_middle_of_its_rampage_stays_the_card_kept`,
`tests/battle/red_card_test.gd::test_a_user_already_leaving_meets_a_second_card_that_stays`,
`tests/battle/red_card_test.gd::test_sheer_force_taking_off_an_added_effect_keeps_it_from_acting`,
`tests/battle/red_card_test.gd::test_a_user_with_guard_dog_stays_the_card_used_up`

### HLD-056 Red Card does not drag out a user with Suction Cups; the card is used up all the same

After the blow, its banner, the card gone; the user stays, as one with
Guard Dog (HLD-055). As the reference, the card is used up.

- **Given** a user with Suction Cups, **when** Tackle hits the holder,
  **then** the banner, the card gone, the user stays.

Tests: `tests/battle/red_card_test.gd::test_a_user_with_suction_cups_stays_the_card_used_up`

Why: Better than the reference: it drags a user with Suction Cups out;
Poképédia (Suction Cups) and pokemon.fandom.com (Suction Cups, the
games' own description) say Suction Cups negates the items that force a
switch.

### HLD-057 Eject Button makes its holder leave after a blow on it, its trainer choosing who comes, then is used up

As the reference: after the blow, its banner, the button gone after the
battle too; once the action is over, the holder leaves, the player asked
who comes, a trainer's choosing as for U-turn; its own move this turn,
still to come, is lost. No words of its own. Not on a holder the blow
knocked out, nor for a status move. A holder knocked out by a later hit
of the same move is replaced once. In a double, two of the player's
holders hit by one move both leave, the player asked for each in turn.

- **Given** the player's slower holder, **when** a wild foe's Tackle hits
  it, **then** its HP, its banner, the player asked who comes; once
  chosen, the holder's Growl is not used, the button gone.
- **Given** a trainer's slower holder, **when** the player's Tackle hits
  it, **then** its banner, another of the trainer's comes, its Growl not
  used.
- **Given** the holder at 1 HP, **when** Tackle knocks it out, **then**
  nothing; **given** Growl, **then** nothing.
- **Given** Double Kick, **when** its second hit knocks the holder out,
  **then** one banner, the player asked once.
- **Given** a double, the player's two holders, **when** a foe's move on
  both hits them, **then** two banners; the player asked who comes in the
  first's place, then in the second's.

Tests: `tests/battle/eject_button_test.gd::test_the_player_s_holder_hit_leaves_the_player_choosing_its_move_lost`,
`tests/battle/eject_button_test.gd::test_a_trainer_s_holder_hit_leaves_its_trainer_choosing_its_move_lost`,
`tests/battle/eject_button_test.gd::test_not_a_status_move_nor_a_holder_knocked_out`,
`tests/battle/eject_button_test.gd::test_a_holder_knocked_out_by_a_later_hit_is_replaced_once`,
`tests/battle/eject_button_test.gd::test_in_a_double_both_of_the_player_s_holders_hit_by_one_move_leave_in_turn`

### HLD-058 Eject Button stays held when its holder has no one to come or rampages; Sheer Force keeps it off

As the reference: no banner, the button kept, when the holder is a wild
Pokémon alone or its trainer's last, is in the middle of its rampage
(Outrage), or the user's move had its added effects taken off by its
Sheer Force.

- **Given** a lone wild holder, or the player's last, **when** Tackle
  hits it, **then** nothing, the button held.
- **Given** the holder in its rampage, **when** it is hit, **then**
  nothing, it stays.
- **Given** Sheer Force and Ember, **when** it hits, **then** nothing;
  **given** Ember without it, or Sheer Force and Tackle, **then** the
  holder leaves.

Tests: `tests/battle/eject_button_test.gd::test_with_no_one_to_come_nothing_the_button_kept`,
`tests/battle/eject_button_test.gd::test_a_holder_in_the_middle_of_its_rampage_stays_the_button_kept`,
`tests/battle/eject_button_test.gd::test_sheer_force_taking_off_an_added_effect_keeps_it_from_acting`

### HLD-059 A healing berry gives its HP back once its holder is low after a blow or at a turn's end, then is used up

As the reference's: Oran Berry gives 10 HP, Berry Juice 20, Sitrus Berry
a quarter of the max HP, Figy, Wiki, Mago, Aguav and Iapapa Berry a
third. It is eaten once its holder, standing, is at half its max HP or
less (a quarter for the five that confuse) right after a blow of
another's move, or at a turn's end: "{pokemon} restored its health using
its {item}!", no banner, then the berry is used up. Its holder's own
blow leaves it to the turn's end; Pluck's blow leaves it to Pluck. A
berry the game does not list stays held.

- **Given** a holder of each at a quarter of its max HP, **when** a turn
  ends, **then** its HP back, its words, the berry gone.
- **Given** Oran Berry at half the max HP, **when** a turn ends, **then**
  it is eaten; **given** one HP more, **then** it is kept.
- **Given** a Tackle leaving its holder at half its max HP, **when** it
  hits, **then** the berry is eaten before the holder moves.
- **Given** a low holder using Tackle, **when** it hits, **then** the
  berry is eaten at the turn's end.
- **Given** Pluck hitting the holder, **when** it hits, **then** Pluck
  eats the berry.
- **Given** a game whose items do not list Oran Berry, **when** a turn
  ends with its holder low, **then** nothing, the berry held.

Tests: `tests/battle/healing_berry_test.gd::test_each_gives_its_hp_at_a_turn_s_end_once_low_with_its_words_used_up`,
`tests/battle/healing_berry_test.gd::test_it_is_eaten_at_half_its_hp_a_confusing_one_at_a_quarter_or_half_with_gluttony`,
`tests/battle/healing_berry_test.gd::test_a_blow_leaving_its_holder_low_makes_it_eat_at_once`,
`tests/battle/healing_berry_test.gd::test_its_holder_s_own_blow_leaves_it_to_the_turn_s_end`,
`tests/battle/healing_berry_test.gd::test_pluck_s_blow_leaves_it_for_pluck`,
`tests/battle/healing_berry_test.gd::test_a_berry_the_game_does_not_list_stays_held`

### HLD-060 Figy, Wiki, Mago, Aguav and Iapapa Berry confuse a holder that dislikes their flavor; Gluttony and Ripen change them

As the reference's: after its heal, a berry whose flavor (spicy, dry,
sweet, bitter, sour) its eater's nature dislikes confuses it. Gluttony
makes these five eaten at half the max HP. Ripen doubles what a healing
berry gives, Berry Juice's too, as the reference's; Enigma Berry's as
well, as the main games. Cheek Pouch heals its eater too.

- **Given** a Modest holder of Figy Berry, **when** it eats it, **then**
  its HP back, then it is confused; **given** a Hardy one, or a Modest one
  holding Wiki Berry, **then** not confused.
- **Given** Gluttony and Figy Berry at half the max HP, **when** a turn
  ends, **then** it is eaten.
- **Given** Ripen and Oran Berry, **when** it is eaten, **then** 20 HP
  back; Sitrus Berry, half the max HP; Enigma Berry, half the max HP.
- **Given** Cheek Pouch and Oran Berry, **when** it is eaten, **then**
  10 HP, then Cheek Pouch's banner and a third of the max HP.

Tests: `tests/battle/healing_berry_test.gd::test_a_disliked_flavor_confuses_its_holder_after_the_heal`,
`tests/battle/healing_berry_test.gd::test_it_is_eaten_at_half_its_hp_a_confusing_one_at_a_quarter_or_half_with_gluttony`,
`tests/battle/healing_berry_test.gd::test_ripen_doubles_it_enigma_berry_s_too`,
`tests/battle/healing_berry_test.gd::test_cheek_pouch_heals_its_eater_too`

Why: Better than the reference: Ripen doubles Enigma Berry's quarter as
any healing berry's, as Poképédia (every berry but those curing a status)
and fandom (a berry's effect doubled) say; the reference leaves it out.

### HLD-061 Enigma Berry is eaten after a super effective blow; Heal Block lets a berry be eaten for nothing; Unnerve keeps it

As the reference's: Enigma Berry gives a quarter of the max HP once a
super effective blow of another's move hurts its holder, standing, whatever
its HP; never at a turn's end, nor after a one-hit knockout held back.
Under Heal Block, a healing berry is eaten, "{pokemon} was prevented from
healing due to Heal Block!", no HP. A foe with Unnerve or As One on the
field keeps it uneaten.

- **Given** a Fire holder of Enigma Berry, **when** Tackle hits it, or a
  turn ends with it low, **then** it is kept; **when** Water Gun hits it,
  **then** it is eaten.
- **Given** a holder of Enigma Berry using Water Gun on a Fire foe,
  **when** it hits, **then** the berry is kept.
- **Given** a holder of Enigma Berry enduring Guillotine, **when** it
  hits, **then** the berry is kept.
- **Given** a low holder of Oran Berry under Heal Block, **when** a turn
  ends, **then** the Heal Block line, no HP, the berry gone.
- **Given** a foe with Unnerve or As One, **when** a turn ends with the
  holder low, **then** the berry is kept.

Tests: `tests/battle/healing_berry_test.gd::test_enigma_berry_is_eaten_after_a_super_effective_blow_only`,
`tests/battle/healing_berry_test.gd::test_a_one_hit_knockout_held_back_leaves_enigma_berry_uneaten`,
`tests/battle/healing_berry_test.gd::test_under_heal_block_it_is_eaten_its_hp_not_given_as_the_reference`,
`tests/battle/healing_berry_test.gd::test_a_foe_with_unnerve_or_as_one_keeps_it_uneaten`

### HLD-062 A healing berry eaten through Pluck or Bug Bite acts by its own rule on its eater

As the reference's: the user gets the berry's HP whatever its own HP
(none at full HP), "{pokemon} restored its health using its {item}!",
its Ripen doubling it, its nature's dislike confusing it; a foe's Unnerve
does not keep it, nor does Enigma Berry wait for a super effective blow.
The user keeps an item of its own, but loses the same berry if it holds
one, as the reference's.

- **Given** a Modest user of Pluck on a Figy Berry, **when** it hits,
  **then** "stole and ate", a third of its max HP, then it is confused.
- **Given** a user with Ripen on an Oran Berry held by a foe with
  Unnerve, **when** it hits, **then** 20 HP; **given** a user at full HP
  on a Sitrus Berry, **then** no HP, the berry gone.
- **Given** a user low on an Enigma Berry, **when** Pluck hits, **then**
  a quarter of its max HP.
- **Given** a user holding Sitrus Berry, **when** it plucks an Oran
  Berry, **then** it still holds its own; holding an Oran Berry, **then**
  it holds nothing.

Tests: `tests/battle/healing_berry_test.gd::test_a_plucked_healing_berry_heals_its_user_by_its_own_rule`,
`tests/battle/healing_berry_test.gd::test_a_plucked_berry_heals_whatever_the_hp_unnerve_or_not_with_ripen`,
`tests/battle/healing_berry_test.gd::test_a_plucked_enigma_berry_heals_with_no_super_effective_blow`,
`tests/battle/healing_berry_test.gd::test_the_plucker_s_own_item_stays_but_the_same_berry_as_the_reference`

## The berries curing a status

### HLD-063 Cheri, Chesto, Pecha, Rawst, Aspear and Lum Berry cure their status as it comes, then are used up

As the reference's, through Persim Berry's rule: as its holder, standing,
is given a status its berry cures (the item's `statuses`), the berry is
used up, then its use cures it. Cheri cures paralysis, Chesto sleep, Pecha
poison and bad poison, Rawst a burn, Aspear a freeze, Lum every status and
confusion. No banner. A status it does not cure leaves it held.

- **Given** a holder of each, **when** a foe's move gives it a status the
  berry cures, **then** the status is gone, the berry used up and lost
  after the battle, its holder counted as having eaten a berry.
- **Given** a holder of Cheri Berry, **when** it is burned, **then** it
  stays burned, the berry held.

Tests: `tests/battle/status_berry_test.gd::test_each_berry_cures_its_status_as_it_comes_then_is_used_up`,
`tests/battle/status_berry_test.gd::test_a_berry_is_kept_for_a_status_it_does_not_cure`

### HLD-064 Lum Berry cures a status and confusion at once; given one by no move, it is used up and cures nothing

As the reference's: given a status by a foe's move while confused, the
holder is cured of both, "{pokemon} snapped out of its confusion.". A
status given with no move or no launcher (Toxic Spikes, Synchronize)
makes Lum Berry eaten for nothing: the berry is used up, its holder has
eaten a berry (Cheek Pouch heals), the status stays. The other berries
cure it.

- **Given** a confused holder of Lum Berry, **when** Thunder Wave
  paralyzes it, **then** neither paralyzed nor confused.
- **Given** a holder of Lum Berry, **when** it is badly poisoned by no
  move, **then** still badly poisoned, the berry gone; **given** Pecha
  Berry, **then** cured.

Tests: `tests/battle/status_berry_test.gd::test_lum_berry_cures_a_status_and_confusion_together`,
`tests/battle/status_berry_test.gd::test_lum_berry_given_a_status_by_no_move_is_eaten_for_nothing_as_the_reference`

### HLD-065 A foe with Unnerve or As One on the field keeps every berry uneaten

As the reference's: the berries curing a status, Persim Berry and Leppa
Berry stay held while a foe standing on the field has Unnerve or As One,
as the healing berries do. Pluck, Bug Bite and Fling eat them all the
same.

- **Given** a foe with Unnerve or As One, **when** a holder of Cheri, Lum
  or Persim Berry is given what it cures, **then** the berry stays held;
  **when** a holder of Leppa Berry ends a turn with a move at 0 PP,
  **then** no PP back, the berry held.
- **Given** that foe fainted, **when** the holder is paralyzed, **then**
  Cheri Berry is eaten.

Tests: `tests/battle/status_berry_test.gd::test_a_foe_with_unnerve_or_as_one_keeps_each_berry_uneaten`,
`tests/battle/status_berry_test.gd::test_an_unnerving_foe_fainted_lets_it_be_eaten`

### HLD-066 Rest makes its user eat Chesto Berry and wake up; Lum Berry stays held

As the reference's: asleep and healed by Rest, a user holding Chesto
Berry eats it at once and wakes up. No other berry hears of that sleep:
Lum Berry stays held and its holder asleep.

- **Given** a hurt holder of Chesto Berry, **when** it uses Rest,
  **then** all its HP back, awake, the berry gone.
- **Given** a hurt holder of Lum Berry, **when** it uses Rest, **then**
  asleep, the berry held.

Tests: `tests/battle/status_berry_test.gd::test_rest_makes_a_holder_of_chesto_berry_eat_it_and_wake_up`,
`tests/battle/status_berry_test.gd::test_rest_leaves_lum_berry_held_and_its_holder_asleep_as_the_reference`

### HLD-067 A berry curing a status grown back by Harvest is eaten only for what it cures

Its holder confused and with a status, the berry is eaten for whichever
of the two it cures; with neither, it stays held.

- **Given** a confused and paralyzed holder, **when** Harvest brings back
  its Cheri Berry, **then** no longer paralyzed, still confused, the
  berry gone.
- **Given** a holder with nothing, or only confused, **when** Harvest
  brings back its Cheri Berry, **then** it stays held.

Tests: `tests/battle/status_berry_test.gd::test_harvest_brings_cheri_berry_back_on_a_confused_and_paralyzed_holder`,
`tests/battle/status_berry_test.gd::test_harvest_keeps_a_berry_with_nothing_it_cures`

Why: Better than the reference: its Harvest eats the berry at once,
whatever its holder has, a slip; the berry waits for what it cures.

## The pinch berries and the berries of a blow

### HLD-068 Liechi, Ganlon, Salac, Petaya and Apicot Berry raise a stat a stage once their holder is at a quarter of its HP

As the reference's: once a blow of another's move (not Pluck's) or a
turn's end leaves its holder, standing, at a quarter of its max HP or
less (a half with Gluttony), it eats its berry: used up, then Attack
(Liechi), Defense (Ganlon), Speed (Salac), Special Attack (Petaya) or
Special Defense (Apicot) a stage up, two with Ripen. No banner. A foe
with Unnerve or As One on the field keeps it uneaten.

- **Given** a holder of each at a quarter of its max HP, **when** a turn
  ends, **then** the stat a stage up, its words, the berry gone.
- **Given** one HP more, **then** it is kept; **given** exactly a
  quarter, or Gluttony at half its max HP, **then** it is eaten.
- **Given** Super Fang leaving its holder at a quarter, **when** it hits,
  **then** the stat rises before the turn goes on.
- **Given** Ripen, **then** two stages; **given** a foe with Unnerve or As
  One, **then** the berry is kept.
- **Given** a low holder, **when** a foe's Pluck hits it, or a blow hits
  another Pokémon, **then** the berry is kept (Pluck eats it); **when** a
  foe's Tackle hits it, **then** it is eaten.

Tests: `tests/battle/pinch_berry_test.gd::test_each_stat_berry_raises_its_stat_once_at_a_quarter_at_a_turn_s_end`,
`tests/battle/pinch_berry_test.gd::test_it_is_kept_above_a_quarter_eaten_at_half_with_gluttony`,
`tests/battle/pinch_berry_test.gd::test_a_blow_leaving_its_holder_low_makes_it_eat_at_once`,
`tests/battle/pinch_berry_test.gd::test_pluck_s_blow_leaves_it_for_pluck_and_another_s_blow_for_its_holder`,
`tests/battle/pinch_berry_test.gd::test_ripen_doubles_it_and_a_foe_with_unnerve_keeps_it`

### HLD-069 Starf Berry raises one stat drawn of seven a stage, as the reference

As the reference's, at the same HP as the other pinch berries: one of
Attack, Defense, Speed, Special Defense, Special Attack, evasion and
accuracy, drawn, a stage up (two with Ripen).

- **Given** a holder at a quarter of its max HP, **when** a turn ends,
  **then** one stat a stage up, the others as they were; over twelve
  draws, more than two stats are drawn.

Tests: `tests/battle/pinch_berry_test.gd::test_starf_berry_raises_one_stat_of_seven_a_stage_as_the_reference`

### HLD-070 Lansat Berry gives its holder a critical stage +2 while it stays out, Focus Energy's added to it

As the reference's, at the pinch berries' HP: used up, then "{pokemon}
used the {item} to get pumped!", its holder's critical stage +2 while it
stays out (not passed by Baton Pass), added to Focus Energy's. A holder
that has it already keeps the berry.

- **Given** a holder under Focus Energy at a quarter of its max HP,
  **when** a turn ends, **then** pumped, its critical stage +4, the
  berry gone; **given** a second Lansat Berry, **then** it is kept.

Tests: `tests/battle/pinch_berry_test.gd::test_lansat_berry_pumps_its_holder_once_focus_energy_added`

### HLD-071 Micle Berry makes its holder's next move 1.2 times as sure

As the reference's, at the pinch berries' HP: "{pokemon} boosted the
accuracy of its next move using its {item}!", then the berry is used up;
its holder's moves are 1.2 times as sure until it has used one, the move
of the action it ate it in not counted.

- **Given** a holder at a quarter of its max HP, **when** a turn ends,
  **then** its words, the berry gone, its moves 1.2 times as sure, a
  foe's not; **when** it uses Tackle next turn, **then** that ends.
- **Given** a foe's blow making it eat the berry, **when** that action
  ends, **then** its moves are still surer.

Tests: `tests/battle/pinch_berry_test.gd::test_micle_berry_makes_its_holder_s_next_move_surer_then_ends`,
`tests/battle/pinch_berry_test.gd::test_micle_berry_eaten_from_a_blow_lasts_past_the_foe_s_action`

### HLD-072 Custap Berry lets a low holder move first in its priority, used up as the turn's actions are sorted

As the reference's: as a turn's actions are sorted, a holder about to use
a move at a quarter of its max HP or less (a half with Gluttony) eats
it, used up there; its move goes first in its priority, "{pokemon}'s
{item} let it move first!" (Quick Claw's words) said just before its
action. Above that HP, with a foe's Unnerve, or for another action, it
waits.

- **Given** a slower holder at a quarter of its max HP, **when** both use
  Tackle, **then** the berry gone, its words then its Tackle first.
- **Given** a holder above a quarter, or a foe with Unnerve, **then** the
  berry is kept, no words.

Tests: `tests/battle/pinch_berry_test.gd::test_custap_berry_lets_a_low_holder_move_first_used_up_its_words_before_its_action`,
`tests/battle/pinch_berry_test.gd::test_custap_berry_waits_above_a_quarter_and_under_unnerve`

### HLD-073 Jaboca and Rowap Berry hurt the user of a blow by an eighth of its HP, used up by any blow

As the reference's: a blow of another's move on its standing holder makes
it eat the berry, whatever the move; then, for a physical move (Jaboca)
or a special one (Rowap), the user loses 1/8 of its max HP, at least 1,
"{pokemon} is hurt!", before it may faint. A move of the other category
eats it for nothing. Not a user with Magic Guard, as Rocky Helmet.

- **Given** a holder of Jaboca Berry, **when** a foe's Tackle hits it,
  **then** the foe loses an eighth of its max HP, the words, the berry
  gone.
- **Given** Rowap Berry, **when** Water Gun hits, **then** the foe is
  hurt; **given** Jaboca Berry, **then** the berry gone, the foe not hurt.
- **Given** a foe with Magic Guard, **when** its Tackle hits, **then** the
  berry gone, the foe not hurt.

Tests: `tests/battle/pinch_berry_test.gd::test_jaboca_berry_hurts_the_user_of_a_physical_blow_by_an_eighth`,
`tests/battle/pinch_berry_test.gd::test_rowap_berry_answers_a_special_blow_the_wrong_one_eats_it_for_nothing`,
`tests/battle/pinch_berry_test.gd::test_a_user_with_magic_guard_is_not_hurt_by_jaboca_berry`

### HLD-074 Kee and Maranga Berry raise Defense or Special Defense after a blow, used up by any blow unless Sheer Force acts

As the reference's: a blow of a move on its standing holder makes it eat
the berry, whatever the move, unless the user's Sheer Force takes the
move's added effect off; then, for a physical move (Kee) or a special
one (Maranga), Defense or Special Defense a stage up, two with Ripen.

- **Given** a holder of Kee Berry, **when** Tackle hits it, **then**
  Defense a stage up, the berry gone; **given** Maranga Berry and Ripen,
  **when** Water Gun hits, **then** Special Defense two stages up.
- **Given** Kee Berry, **when** Water Gun hits, **then** the berry gone,
  no stage.
- **Given** a foe with Sheer Force, **when** its Ember hits a holder of
  Maranga Berry, **then** the berry is kept; **when** its Water Gun hits,
  **then** it is eaten.

Tests: `tests/battle/pinch_berry_test.gd::test_kee_berry_raises_defense_after_a_physical_blow_twice_with_ripen`,
`tests/battle/pinch_berry_test.gd::test_kee_berry_is_eaten_for_nothing_by_a_special_blow_kept_under_sheer_force`

### HLD-075 These berries eaten through Pluck, Bug Bite or Fling act on their eater whatever its HP; Custap, Jaboca and Kee do nothing

As the reference's: a pinch berry eaten another way acts on its eater
by its own rule, its HP and Unnerve not tested (Micle Berry's aim, not
the item's use as an X item); Custap, Jaboca, Rowap, Kee and Maranga
Berry do nothing. Each counts as eaten (Belch, Cheek Pouch). An eater
holding the same berry loses it.

- **Given** Liechi Berry eaten by a Pokémon at full HP, **then** Attack
  a stage up; Micle Berry, **then** its aim, no accuracy stage.
- **Given** Custap, Jaboca or Kee Berry eaten, **then** nothing but the
  berry counted as eaten.
- **Given** an eater holding Ganlon Berry, **when** it eats another,
  **then** it holds nothing.

Tests: `tests/battle/pinch_berry_test.gd::test_eaten_by_force_a_stat_berry_acts_whatever_the_hp_the_others_do_nothing`,
`tests/battle/pinch_berry_test.gd::test_plucked_its_eater_holding_the_same_berry_loses_it`

### HLD-076 Harvest brings a pinch berry back eaten once its holder is low; the berries of a blow and Custap Berry wait

- **Given** a holder at full HP, **when** Harvest brings back Apicot
  Berry, **then** it is kept; at a quarter, **then** eaten.
- **Given** Jaboca, Kee or Custap Berry brought back, **then** each stays
  held.

Tests: `tests/battle/pinch_berry_test.gd::test_harvest_eats_a_pinch_berry_once_low_the_berries_of_a_blow_wait`

Why: Better than the reference: its Harvest eats a Jaboca, Rowap, Kee or
Maranga Berry at once, for nothing, a slip; the berry waits for a blow.

## The items strengthening their holder's moves

### HLD-077 The type items, the incenses and Poison Barb strengthen their holder's moves of their type by 1.2

As the reference's, by the type the move is played with: Silk Scarf
(Normal), Charcoal (Fire), Mystic Water (Water), Magnet (Electric),
Miracle Seed (Grass), Never-Melt Ice (Ice), Black Belt (Fighting), Sharp
Beak (Flying), Poison Barb (Poison), Soft Sand (Ground), Twisted Spoon
(Psychic), Silver Powder (Bug), Hard Stone (Rock), Spell Tag (Ghost),
Dragon Fang (Dragon), Black Glasses (Dark), Metal Coat (Steel); Sea and
Wave Incense (Water), Odd Incense (Psychic), Rock Incense (Rock), Rose
Incense (Grass).

- **Given** a holder of each, **when** it uses a move of the item's type,
  **then** its power × 1.2; a move of another type, or the foe's move of
  that type, as it is.

Tests: `tests/battle/power_item_test.gd::test_each_type_item_strengthens_its_holder_s_moves_of_its_type_by_1_2`

### HLD-078 A plate strengthens its holder's moves of the type the config gives it by 1.2

The 17 plates, by the battle config's `plate_types`, the type each gives
Judgment and Multitype. A plate the config leaves out strengthens
nothing.

- **Given** a holder of Flame Plate, **when** it uses Ember, **then** more
  damage than without it; a Water move, as it is.
- **Given** Flame Plate taken out of `plate_types`, **when** its holder
  uses a Fire move, **then** its power as it is.

Tests: `tests/battle/power_item_test.gd::test_each_plate_strengthens_the_type_the_config_gives_it`,
`tests/battle/power_item_test.gd::test_a_plate_strengthens_the_damage_dealt`

### HLD-079 Muscle Band strengthens its holder's physical moves, Wise Glasses its special ones, by 1.1

- **Given** a holder of Muscle Band, **when** it uses a physical move,
  **then** its power × 1.1; a special one, as it is. Wise Glasses the
  other way round.

Tests: `tests/battle/power_item_test.gd::test_muscle_band_and_wise_glasses_strengthen_their_category_by_1_1`

### HLD-080 Adamant, Lustrous and Griseous Orb and Soul Dew strengthen two types by 1.2 for one species

Adamant Orb, Dialga's Dragon and Steel moves; Lustrous Orb, Palkia's
Dragon and Water; Griseous Orb, Giratina's Dragon and Ghost; Soul Dew,
Latios's Dragon and Psychic; the later games' Adamant Crystal, Lustrous
Globe and Griseous Core as the orb of the same species. Soul Dew leaves
Latias out, as the
reference's, which registers it for Latias, then again for Latios.

- **Given** a Dialga holding Adamant Orb, **when** it uses a Dragon or a
  Steel move, **then** its power × 1.2; a Fire move, or another species
  holding it, as it is.
- **Given** a Latias holding Soul Dew, **when** it uses a Psychic move,
  **then** its power as it is.

Tests: `tests/battle/power_item_test.gd::test_an_orb_strengthens_its_two_types_for_its_one_species`,
`tests/battle/power_item_test.gd::test_soul_dew_strengthens_latios_only_as_the_reference`


### HLD-081 Each of the 18 gems strengthens its holder's first move of its type, as HLD-015; a pledge keeps it

Fire Gem to Fairy Gem and Normal Gem, the type their id starts with. A
pledge (Fire, Grass, Water Pledge), another's move, a typeless move: the
gem kept, nothing shown. Acrobatics doubles its power for a holder of a
gem of its type.

- **Given** a holder of each gem, **when** its move of the gem's type is
  counted, **then** × 1.3 and the gem used up; of another type, kept.
- **Given** a holder of Fire Gem, **when** its Fire Pledge is counted,
  **then** × 1 and the gem kept.
- **Given** a holder of Flying Gem, **when** Acrobatics' power is counted,
  **then** 110; of Fire Gem, 55.

Tests: `tests/battle/power_item_test.gd::test_each_gem_strengthens_its_type_by_1_3_and_is_used_up`,
`tests/battle/power_item_test.gd::test_a_gem_is_kept_by_a_pledge_another_s_move_or_a_typeless_move`,
`tests/battle/power_item_test.gd::test_acrobatics_doubles_with_a_gem_of_its_type_only`

### HLD-082 Expert Belt strengthens its holder's super effective blows by 1.2

The damage's last modifier, silently; the belt is kept.

- **Given** a holder of Expert Belt, **when** its blow hits 2 or 4 times as
  hard, **then** × 1.2; as hard or less, or the foe's blow, × 1.

Tests: `tests/battle/power_item_test.gd::test_expert_belt_strengthens_a_super_effective_blow_by_1_2`

### HLD-083 The item Metronome adds 0.1 for each success of the move in a row before it, 2 at most

After the critical hit: × 1 on the first use, × 1.1 after one success of
the same move, × 2 from the tenth. Only its holder's successes count: a
miss or a failure in between keeps the row, another move's success breaks
it. Every blow and target of one use are strengthened alike.

- **Given** a holder whose last successes were Tackle twice, a miss
  between them, **when** its Tackle is counted, **then** × 1.2; after a
  successful Growl, × 1.
- **Given** a holder using Bullet Seed two turns running, **when** its
  second turn's three blows land, **then** each × 1.1 alike.

Tests: `tests/battle/power_item_test.gd::test_metronome_adds_0_1_for_each_success_of_the_move_in_a_row_2_at_most`,
`tests/battle/power_item_test.gd::test_metronome_s_row_holds_over_a_failure_and_breaks_on_another_success`,
`tests/battle/power_item_test.gd::test_metronome_strengthens_every_blow_of_one_use_alike`

Why: Better than the reference: it adds 1 to the row at each blow's
damage, so a multi-hit move's blows grow × 1.1, × 1.2, × 1.3 within one
use, a slip already reported; the row grows by use here.

## The berries weakening a blow

### HLD-084 Occa to Babiri and Roseli Berry halve a super effective blow of their type on their holder, then are used up

As the reference's: Occa (Fire), Passho (Water), Wacan (Electric), Rindo
(Grass), Yache (Ice), Chople (Fighting), Kebia (Poison), Shuca (Ground),
Coba (Flying), Payapa (Psychic), Tanga (Bug), Charti (Rock), Kasib
(Ghost), Haban (Dragon), Colbur (Dark), Babiri (Steel), Roseli (Fairy).
The berry is used up, then "The {item} weakened the damage to
{pokemon}!" (19:219), before the HP fall; the damage × 0.5, the damage's
last modifier. Its holder counts as having eaten a berry.

- **Given** a Fire holder of Passho Berry, **when** a Water Gun hits it,
  **then** the berry's words, then half the damage it would take, the
  berry gone.
- **Given** a holder of Occa Berry, **when** a Fire blow hits it as hard
  or less, a Water blow super effectively, or its own Fire blow hits a
  foe, **then** the berry kept, nothing said.

Tests: `tests/battle/resist_berry_test.gd::test_each_berry_halves_a_super_effective_blow_of_its_type_then_is_used_up`,
`tests/battle/resist_berry_test.gd::test_a_berry_is_kept_for_a_blow_not_super_effective_another_type_or_another_target`,
`tests/battle/resist_berry_test.gd::test_the_berry_s_words_come_before_the_hp_fall_of_half_the_damage`

### HLD-085 Chilan Berry halves any Normal blow on its holder

However hard it hits, as the reference's.

- **Given** a holder of Chilan Berry, **when** a Normal blow hits it as
  hard, **then** × 0.5 and the berry used up; a Fire blow, kept.

Tests: `tests/battle/resist_berry_test.gd::test_chilan_berry_halves_any_normal_blow`

### HLD-086 With Ripen the blow is quartered; a foe with Unnerve or As One keeps the berry; a substitute does not

- **Given** a holder with Ripen, **when** the blow comes, **then** × 0.25.
- **Given** a foe with Unnerve or As One, **then** × 1 and the berry kept.
- **Given** a holder behind a substitute, **when** the blow hits the
  substitute, **then** the berry is eaten and said all the same, as the
  reference's.

Tests: `tests/battle/resist_berry_test.gd::test_ripen_quarters_the_blow_and_a_foe_with_unnerve_keeps_the_berry`,
`tests/battle/resist_berry_test.gd::test_a_substitute_taking_the_blow_eats_the_berry_all_the_same`

### HLD-087 Eaten through Pluck, Bug Bite or Fling, the berry does nothing; brought back by Harvest, it waits for a blow

- **Given** a holder of Occa Berry, **when** it is eaten another way,
  **then** nothing said, its eater counted as having eaten a berry.
- **Given** Occa Berry brought back by Harvest, **then** it stays held.

Tests: `tests/battle/resist_berry_test.gd::test_eaten_through_pluck_or_brought_back_by_harvest_it_does_nothing`

Why: Better than the reference: its Harvest eats the berry at once, for
nothing, a slip; the berry waits for a blow.

## The held items a blow sets off

### HLD-088 Air Balloon is said as its holder comes out, keeps Ground moves off it, and pops at the first blow

As the reference's: its holder coming out off the ground, "{pokemon}
floats in the air with its Air Balloon!" (19:408). Ground moves but
status moves and Thousand Arrows don't affect it while nothing holds it
on the ground (Gravity, an Iron Ball, Smack Down), whatever its user's
ability. The first blow of a move it takes: after the HP fall,
"{pokemon}'s Air Balloon popped!" (19:411), the balloon gone for good;
on a blow knocking it out too, unless that blow ends the battle.

- **Given** a holder sent out, **then** its words; held on the ground,
  none.
- **Given** a holder, **when** a foe's Mud-Slap aims at it, **then** it
  keeps its HP and its balloon; a Ground status move or Thousand Arrows
  is not kept off, nor any Ground move once it is held on the ground.
- **Given** a holder, **when** Tackle hits it, **then** its HP fall, the
  balloon's words, no balloon left.

Tests: `tests/battle/hit_item_test.gd::test_air_balloon_is_said_as_its_holder_comes_out_off_the_ground`,
`tests/battle/hit_item_test.gd::test_air_balloon_keeps_ground_moves_off_but_status_ones_and_on_the_ground`,
`tests/battle/hit_item_test.gd::test_a_mud_slap_does_not_touch_the_holder_of_an_air_balloon`,
`tests/battle/hit_item_test.gd::test_the_first_blow_pops_the_air_balloon_after_the_hp_fall`,
`tests/battle/hit_item_test.gd::test_the_air_balloon_pops_on_a_knock_out_unless_the_battle_ends`,
`tests/battle/hit_item_test.gd::test_the_air_balloon_stays_on_a_blow_of_no_move_or_of_its_own`

### HLD-089 Weakness Policy raises Attack and Special Attack two stages after a super effective blow, then is used up

As the reference's: the item's banner, the two stats' changes with their
words, then the policy gone; even with both already at their highest.

- **Given** a Fire holder, **when** a Water Gun hits it, **then** after
  its HP fall the banner, Attack and Special Attack +2, no policy left.
- **Given** a holder, **when** Tackle hits it as hard, **then** the
  policy kept.

Tests: `tests/battle/hit_item_test.gd::test_weakness_policy_raises_both_attacks_two_stages_on_a_super_effective_blow`,
`tests/battle/hit_item_test.gd::test_weakness_policy_is_kept_on_a_blow_not_super_effective`

### HLD-090 Luminous Moss, Snowball, Absorb Bulb and Cell Battery raise a stat a stage after a blow of their type, if it can change

As the reference's: Luminous Moss, a Water blow, Special Defense;
Snowball, Ice, Attack; Absorb Bulb, Water, Special Attack; Cell Battery,
Electric, Attack. The banner, the stat's change, the item used up; kept
if the stat cannot change that way (Contrary turning it).

- **Given** a holder of each, **when** a blow of its type hits it,
  **then** its stat +1 and the item gone; of another type, kept.
- **Given** a holder of Snowball at Attack +6, **then** it is kept; with
  Contrary at −6, kept; with Contrary at +6, Attack −1 and gone.

Tests: `tests/battle/hit_item_test.gd::test_each_absorbing_item_raises_its_stat_on_a_blow_of_its_type_then_is_used_up`,
`tests/battle/hit_item_test.gd::test_an_absorbing_item_is_kept_when_its_stat_cannot_change`

### HLD-091 Focus Band holds a move's knocking out blow one time in ten, at 1 HP, silently, and is kept

As the reference's, whatever its holder's HP; not on what is not a
move's blow, nor on a blow it survives anyway.

- **Given** a holder at 50 HP, **when** blows of 80 come, **then** about
  one in ten leaves it 1 HP, nothing said, the band kept.

Tests: `tests/battle/hit_item_test.gd::test_focus_band_holds_a_knocking_out_blow_one_time_in_ten_and_is_kept`,
`tests/battle/hit_item_test.gd::test_focus_band_lets_through_a_blow_that_does_not_knock_out_or_is_no_move_s`

### HLD-092 Shell Bell gives its holder back an eighth of the HP each of its blows takes

As the reference's: the banner, then HP back (at least 1) after each
blow of its move on another, the target's fainting included; not at full
HP, nor when its Sheer Force took the move's added effect off.

- **Given** a holder at 10 HP, **when** its blow takes 40 HP, **then** the
  banner and 5 HP back; 4 taken, 1 back.
- **Given** a holder at full HP, or with Sheer Force using Ember, **then**
  nothing.

Tests: `tests/battle/hit_item_test.gd::test_shell_bell_gives_back_an_eighth_of_the_hp_taken_at_least_1`,
`tests/battle/hit_item_test.gd::test_shell_bell_gives_nothing_at_full_hp_on_itself_or_under_sheer_force`,
`tests/battle/hit_item_test.gd::test_shell_bell_heals_its_holder_after_its_blow_in_a_turn`

## The held items of the turn's end, of a flinch, of running away and of a blow's reach

### HLD-093 Flame Orb and Toxic Orb burn or badly poison their holder at the turn's end

As the reference's: a standing holder without Magic Guard that the
status can reach: "{pokemon} was burned by the {item}!" (19:258) or
"{pokemon} was badly poisoned by the {item}!" (19:240), then the status
given with its own words too. Never used up.

- **Given** a holder of each, **when** a turn ends, **then** the orb's
  words, the status' words, the status; the orb still held.
- **Given** a Fire holder of Flame Orb, a holder with Magic Guard, or a
  paralysed holder, **then** nothing.

Tests: `tests/battle/turn_item_test.gd::test_each_orb_gives_its_holder_its_status_at_the_turn_s_end_said_twice`,
`tests/battle/turn_item_test.gd::test_an_orb_gives_nothing_to_a_holder_it_cannot_reach_or_with_magic_guard`

### HLD-094 Sticky Barb hurts its holder by an eighth at the turn's end and goes to the user of a contact blow holding nothing

As the reference's: at each end of turn, a standing holder without Magic
Guard loses an eighth of its max HP (at least 1), then "{pokemon} is
hurt by its {item}!" (19:1044). A blow of a move making contact with it
(Long Reach or Protective Pads: none) moves the barb, silently, to its
user holding nothing; on a blow knocking the holder out too, unless the
battle ends.

- **Given** a holder, **when** a turn ends, **then** its HP fall by an
  eighth, then the words; with Magic Guard, nothing.
- **Given** a holder, **when** a contact blow of a foe holding nothing
  hits it, **then** the foe holds the barb, the holder nothing; a blow
  without contact, or a foe holding an item, the barb stays.

Tests: `tests/battle/turn_item_test.gd::test_sticky_barb_hurts_its_holder_by_an_eighth_at_the_turn_s_end`,
`tests/battle/turn_item_test.gd::test_sticky_barb_goes_to_the_user_of_a_contact_blow_holding_nothing`,
`tests/battle/turn_item_test.gd::test_sticky_barb_stays_on_a_blow_that_ends_the_battle`

### HLD-095 King's Rock and Razor Fang make the target of a flagged blow flinch one time in ten

As the reference's: a blow of its holder's move flagged `flinch_item` on
another, one time in ten (one in five with Serene Grace): the item's
banner, then the target flinches if it has not acted yet.

- **Given** a holder, **when** its flagged blows land, **then** about one
  in ten makes the target flinch; with Serene Grace, one in five; an
  unflagged move, never.

Tests: `tests/battle/turn_item_test.gd::test_king_s_rock_and_razor_fang_make_the_target_flinch_one_time_in_ten`,
`tests/battle/turn_item_test.gd::test_serene_grace_makes_it_one_time_in_five_and_the_flag_is_needed`

### HLD-096 Smoke Ball always runs away from a wild battle

As the reference's: "{pokemon} fled using its {item}!" (19:1010), no
draw, no banner; a trainer's battle still refuses it.

- **Given** a slower holder, **when** it runs from a wild battle, **then**
  the words and the battle over.
- **Given** a trainer's battle, **then** no running.

Tests: `tests/battle/turn_item_test.gd::test_smoke_ball_always_runs_away_from_a_wild_battle_with_its_words`,
`tests/battle/turn_item_test.gd::test_smoke_ball_does_not_run_from_a_trainer`

### HLD-097 Protective Pads keep their holder's moves from making contact

As the reference's, as Long Reach: no Rocky Helmet, Static or Sticky
Barb from its contact moves. Under Klutz the pads do nothing.

- **Given** a holder of Protective Pads, **when** it uses a contact move,
  **then** it makes no contact; with Klutz, it does.

Tests: `tests/battle/turn_item_test.gd::test_protective_pads_keep_its_holder_s_moves_from_making_contact`

### HLD-098 Ring Target lets a type touch its holder's type that is immune to it

As the reference's: a type that would not touch one of its holder's
types hits it as a neutral one (Ground a Flying type, Normal a Ghost
type); other factors as they are.

- **Given** a Flying holder, **when** Ground's factor on it is counted,
  **then** 1; Electric's, as on any Flying type; without the item, 0.
- **Given** a Ghost and Rock holder, **when** Normal's factor is counted,
  **then** 0.5: the Ghost type touched, the Rock one still resisting.

Tests: `tests/battle/turn_item_test.gd::test_ring_target_lets_a_type_touch_its_holder_s_immune_type`

### HLD-099 The species' items double a stat of their species

As the reference's, silently, never used up: Light Ball, Pikachu's
Attack and Special Attack; Thick Club, Cubone's and Marowak's Attack;
Deep Sea Tooth, Clamperl's Special Attack; Deep Sea Scale, its Special
Defense; Metal Powder, Ditto's Defense while it is not transformed;
Quick Powder, Ditto's Speed, transformed or not. The species is the
holder's own, not the one it transformed into.

- **Given** each item on its species, **when** its stats are counted,
  **then** its stats doubled, the others as they are; on another species,
  none.
- **Given** a transformed Ditto, **then** Metal Powder does nothing and
  Quick Powder still doubles its Speed.

Tests: `tests/battle/stat_item_test.gd::test_each_species_item_doubles_its_stats_for_its_species_only`,
`tests/battle/stat_item_test.gd::test_thick_club_doubles_marowak_s_attack_too`,
`tests/battle/stat_item_test.gd::test_metal_powder_stops_on_a_transformed_ditto_and_quick_powder_does_not`

### HLD-100 Eviolite strengthens both defenses of a form that can still evolve

As the reference's: Defense and Special Defense × 1.5 while the holder's
form (the one it transformed into, if any) has an evolution that is not
a Mega Evolution; silently, never used up.

- **Given** a holder whose form has no evolution, or Mega Evolutions
  only, **when** its stats are counted, **then** as they are; with another
  evolution, **then** both defenses × 1.5, the other stats as they are.

Tests: `tests/battle/stat_item_test.gd::test_eviolite_strengthens_both_defenses_while_the_form_can_evolve_but_by_mega`

### HLD-101 The Power items, Macho Brace and Iron Ball halve their holder's Speed

As the reference's: Power Band, Belt, Bracer, Lens and Weight, Macho
Brace and Iron Ball, the Speed × 0.5. The reference leaves Power Anklet
out, and so does the engine: its holder keeps its Speed.

- **Given** a holder of each, **when** its stats are counted, **then** the
  Speed halved, the others as they are; Power Anklet, the Speed as it is.

Tests: `tests/battle/stat_item_test.gd::test_the_power_items_macho_brace_and_iron_ball_halve_speed_but_power_anklet`

### HLD-102 Lax Incense, Bright Powder and Zoom Lens change the chance to hit

As the reference's, silently: Lax Incense and Bright Powder, the moves
aimed at their holder × 0.9; Zoom Lens, its holder's moves × 1.2 on a
target that has already moved this turn, before it (`attack_order`).

- **Given** a holder of Lax Incense or Bright Powder, **when** a move is
  aimed at it, **then** its chance × 0.9; its own moves, as they are.
- **Given** a holder of Zoom Lens moving after its target, **then** × 1.2;
  moving before it, or its target yet to move, **then** as it is.

Tests: `tests/battle/stat_item_test.gd::test_lax_incense_and_bright_powder_make_the_moves_aimed_at_their_holder_miss_more`,
`tests/battle/stat_item_test.gd::test_zoom_lens_makes_its_holder_surer_on_a_target_that_moved_before_it`

### HLD-103 The critical items raise their holder's critical hit stage

As the reference's, silently: Razor Claw and Scope Lens by 1; Leek by 2
for Farfetch'd and Sirfetch'd; Lucky Punch by 2 for Chansey. The moves
aimed at the holder, none.

- **Given** each item on its species, **when** its holder's critical hit
  stage is counted, **then** its stages; on another species, Leek and
  Lucky Punch none; aimed at the holder, none.

Tests: `tests/battle/stat_item_test.gd::test_the_critical_items_raise_their_holder_s_stage`,
`tests/battle/stat_item_test.gd::test_leek_works_for_sirfetch_d_and_not_another_species`

### HLD-104 Lagging Tail and Full Incense make their holder's move last in its priority

As the reference's: after the moves of its priority an effect lets go
first (Quick Claw), the holder's move after those of Pokémon holding
neither item, whatever its speed; two holders, by speed. Its priority
still counts first.

- **Given** a faster holder and a slower foe, **when** the turn is played,
  **then** the foe first.
- **Given** a holder using a move of higher priority, **when** the turn is
  played, **then** it first; two holders, the faster first.

Tests: `tests/battle/stat_item_test.gd::test_a_lagging_tail_or_full_incense_holder_moves_after_a_slower_foe`,
`tests/battle/stat_item_test.gd::test_lagging_keeps_the_priority_and_two_holders_go_by_speed`

### HLD-105 Against Stall, the item lags behind

As the reference's: a Stall holder's move goes after one's holding
neither Stall nor either item; against a holder of the item, the item's
holder goes last instead. The item held but not working (Klutz) still
keeps Stall from lagging behind it, and lags no more: by speed.

- **Given** a slower Stall holder and a faster Lagging Tail holder,
  **when** their moves are ordered, **then** the Stall holder first.
- **Given** both on one Pokémon against a holder of the item, **when**
  ordered, **then** by speed; the item's holder with Klutz, by speed.
- **Given** a Stall holder and another holding something else, **when**
  ordered, **then** the Stall holder last.

Tests: `tests/battle/stat_item_test.gd::test_a_lagging_holder_moves_after_a_stall_holder_and_a_working_one_only`,
`tests/battle/stat_item_test.gd::test_a_stall_holder_moves_after_a_holder_of_no_lagging_item`

### HLD-106 Power Herb makes a charged two-turn move hit at once

As the reference's: once its holder's two-turn move has charged (its
words, its stages), "{pokemon} became fully charged due to its {item}!"
(19:1028), the herb used up, and the move hits this turn. Solar Beam in
harsh sunlight hits at once without it, the herb kept; Sky Drop charges
its own way and never asks it. The effects of the user are asked
(`on_two_turn_shortcut`), the base of every two-turn move's `shortcut()`.

- **Given** a holder using Skull Bash, **when** it charges, **then** its
  words, the herb's, the blow this turn, nothing held, no move forced.
- **Given** no herb, or the foe holding it, **then** the move charges and
  the foe's herb stays.
- **Given** Solar Beam in harsh sunlight, **then** the blow, the herb
  kept; out of the sun, **then** the herb's words and the blow.

Tests: `tests/battle/herb_seed_test.gd::test_power_herb_makes_a_charged_move_hit_at_once_and_is_used_up`,
`tests/battle/herb_seed_test.gd::test_without_the_herb_the_move_charges_and_a_foe_s_herb_does_nothing`,
`tests/battle/herb_seed_test.gd::test_solar_beam_in_the_sun_keeps_the_herb`,
`tests/battle/herb_seed_test.gd::test_power_herb_shortens_solar_beam_out_of_the_sun`

### HLD-107 A terrain seed raises a defense under its terrain, then is used up

As the reference's: Electric and Grassy Seed raise their holder's
Defense by 1, Misty and Psychic Seed its Special Defense, as their
terrain starts or as their holder comes in with it on: the banner, the
stage (its words), the seed used up. Another terrain, or none, keeps it.

- **Given** each seed on the foe, **when** its terrain starts, **then**
  the terrain's words, the banner, its stat +1 (the other none), nothing
  held.
- **Given** another terrain starting, **then** the seed kept.
- **Given** a holder switched in on its terrain, **then** the seed used;
  on another terrain or none, kept; another coming in, kept.

Tests: `tests/battle/herb_seed_test.gd::test_each_seed_raises_its_stat_as_its_terrain_starts_and_is_used_up`,
`tests/battle/herb_seed_test.gd::test_a_seed_waits_for_its_own_terrain`,
`tests/battle/herb_seed_test.gd::test_a_seed_holder_coming_in_on_its_terrain_uses_it`,
`tests/battle/herb_seed_test.gd::test_a_seed_is_used_by_its_holder_coming_in_not_by_another`,
`tests/battle/herb_seed_test.gd::test_a_seed_holder_coming_in_on_another_terrain_keeps_it`,
`tests/battle/herb_seed_test.gd::test_a_seed_holder_coming_in_with_no_terrain_keeps_it`

### HLD-108 The field is told each terrain change

As the reference's `on_post_fterrain_change`: after a terrain's words,
every effect on the field is told the terrain and the one before it
(`on_terrain_change`, through `tell_terrain()` of `battle_field.gd`):
one starting, one replacing another (told once), one ending (none).

- **Given** an effect on the field, **when** Electric Terrain starts,
  then Grassy Terrain replaces it, then Grassy Terrain runs out, **then**
  it is told each, three times in all.

Tests: `tests/battle/herb_seed_test.gd::test_the_terrain_s_end_and_its_replacement_are_told_to_the_field`

### HLD-109 Groudon and Kyogre with their orb revert as they come in, before any ability

As the reference's: Groudon holding Red Orb, Kyogre holding Blue Orb
(the item working), coming in alive and not primal yet, take their
primal form (form 1) and its first ability, kept as they leave the
field; the screen told, "{pokemon}'s Primal Reversion! It reverted to
its primal form!" (19:1241), before any ability comes in, so Drought and
Drizzle never speak: Desolate Land and Primordial Sea bring their
weather. `enter()` of `battle_field.gd` asks `primal_reversion()` of
`battle_forms.gd` first. The Pokémon keeps its own form.

- **Given** Groudon holding Red Orb at the battle's start, **when** it
  comes in, **then** the form change, the words, then Desolate Land's
  banner and its harsh sunlight; no Drought; its Pokémon still form 0.
- **Given** a wild Kyogre holding Blue Orb, **then** the wild line and
  heavy rain.
- **Given** the other orb, another species, or Klutz, **then** nothing.

Tests: `tests/battle/primal_orb_test.gd::test_groudon_with_the_red_orb_reverts_before_any_ability`,
`tests/battle/primal_orb_test.gd::test_kyogre_with_the_blue_orb_reverts_too_as_a_foe`,
`tests/battle/primal_orb_test.gd::test_the_wrong_orb_another_species_or_a_klutz_holder_does_not_revert`

### HLD-110 A primal Pokémon stays primal switched out, and is itself again once fainted

As the reference's: switched out and back in, it stays primal, unsaid;
fainted, it takes its own form and ability back as it leaves the field
(`left_field()` of `battle_forms.gd`).

- **Given** a primal Groudon, **when** it is switched out then back in,
  **then** still form 1 with Desolate Land, no words.
- **Given** a primal Groudon, **when** it leaves alive, **then** form 1;
  fainted, **then** form 0 and Drought.

Tests: `tests/battle/primal_orb_test.gd::test_a_primal_switched_out_stays_primal_and_comes_back_unsaid`,
`tests/battle/primal_orb_test.gd::test_a_fainted_primal_takes_its_own_form_and_ability_back_as_it_leaves`

### HLD-111 Out of battle, Dialga, Palkia, Giratina, Genesect, Arceus, Silvally, Zacian, Zamazenta and Ogerpon take the form their item gives

As the reference's, whenever the item is given or taken, and as the
Pokémon is made: Giratina is form 1 (Origin) holding Griseous Orb or
Griseous Core, Dialga holding Adamant Crystal, Palkia holding Lustrous
Globe, else form 0 (a Dialga holding Adamant Orb too); Genesect, Arceus, Silvally, Zacian, Zamazenta and Ogerpon take
the form at their drive's, plate's, memory's, rusted sword's or shield's,
or mask's place (`ITEM_FORMS` of `WgPokemonService`), form 0
for any other item, none, or a form their species has not. Only what the
main games change follows: the form, its ability (by its place) and its
stats; the HP stays as it is (each of these species' forms has the same
base HP). The table is `item_form_rules`, beside `move_form_rules`; the
held item's setter asks `follow_item()` of `WgPokemon`. A Pokémon read
from a save, unbound, keeps the form it was saved with.

- **Given** a Giratina, **when** it is given Griseous Orb, **then** form
  1, Levitate, a higher Attack, the same HP; given another item or none,
  form 0 and Pressure.
- **Given** a Giratina made holding Griseous Orb, **then** form 1.
- **Given** Dialga, Palkia and Giratina, **when** each is given Adamant
  Crystal, Lustrous Globe and Griseous Core, **then** form 1 for its own,
  form 0 for the others' and for none; no move takes or gives its own
  (`held_by_species`).
- **Given** Arceus, Silvally, Genesect, Zacian, Zamazenta or Ogerpon
  given each item, **then** the form at its place (Zacian Crowned with the
  Rusted Sword, Ogerpon form 3 with the Cornerstone Mask); another item
  or none, form 0; a form the species has not, form 0.
- **Given** another species, or an unbound Pokémon, **then** its form
  kept.

Tests: `tests/party/item_form_test.gd::test_giratina_is_origin_holding_griseous_orb_given_or_taken`,
`tests/party/item_form_test.gd::test_giratina_made_holding_its_orb_is_origin`,
`tests/party/item_form_test.gd::test_dialga_palkia_and_giratina_are_origin_holding_their_hisui_orb`,
`tests/party/item_form_test.gd::test_arceus_silvally_genesect_zacian_zamazenta_and_ogerpon_take_their_item_s_form`,
`tests/party/item_form_test.gd::test_a_form_its_species_has_not_is_form_0`,
`tests/party/item_form_test.gd::test_another_species_or_an_unbound_pokemon_keeps_its_form`

### HLD-112 An item given, taken or moved on the party screen that changes a form says so after

As the reference's: after "is now holding", "Took… and gave it…" or
"Received…", "{pokemon} changed Forme!" (`changed_form_text`) when its
form is no longer the one it had; items moved between two, the picked
one's first, then the other's; nothing more when no form changed. The HP
stays as HLD-111 says.

- **Given** Giratina, **when** it is given Griseous Orb in place of an Oran
  Berry, **then** the swap's words, then "Giratina changed Forme!"; taken,
  the same after "Received…".
- **Given** two Giratina, the picked one holding Griseous Orb, **when**
  their items are moved, **then** the picked one's words first, then the
  other's.

Tests: `tests/party/form_items_test.gd::test_an_item_given_or_taken_that_changes_the_form_says_so_after`,
`tests/party/form_items_test.gd::test_items_moved_between_two_that_change_forms_say_the_picked_one_s_first`

### HLD-113 Frozen in a battle, a Sky Shaymin is Land again and says so

As the reference's, once frozen and its effects told: the battler shows
Land, its types and stats Land's, "{pokemon} changed Forme!" (22:157)
said after the freeze's words; its Pokémon is Land too, the player's or
the foe's. A Land Shaymin, another species or another status: nothing.

- **Given** a Sky Shaymin, **when** it is frozen, **then** "is frozen
  solid", then the form shown and "Shaymin changed Forme!"; it is Land,
  grass only, and stays frozen.
- **Given** a Land Shaymin or a Hoopa Unbound frozen, or a Sky Shaymin
  burnt, **then** its form stays.

Tests: `tests/battle/temporary_forms_battle_test.gd::test_a_sky_shaymin_frozen_in_battle_is_land_again_and_says_so`,
`tests/battle/temporary_forms_battle_test.gd::test_frozen_a_land_shaymin_or_another_species_changes_nothing`,
`tests/battle/temporary_forms_battle_test.gd::test_a_frozen_foe_shaymin_is_land_again_too`

### HLD-114 As a battle ends, the player's own fainted or frozen Sky Shaymin is Land again

After their HP and statuses are written back, whatever the result; a
night battle's is Land at the next minute (PKM-142). The foe's and an
ally's are not touched.

- **Given** the player's fainted Sky Shaymin, another standing, and a
  fainted foe Sky Shaymin, **when** the battle is won, **then** the
  fainted one is Land; the others stay Sky.

Tests: `tests/battle/temporary_forms_battle_test.gd::test_as_a_battle_ends_the_player_s_fainted_sky_shaymin_is_land_again`

Why: the reference brings it back frozen, or out of morning and day, as a
battle ends; fainted, never. Chosen by Ludovic, 2026-12-22.

### HLD-115 Fairy Feather strengthens the Fairy moves by 1.2

As the other type items (HLD-077), as the reference's.

- **Given** a holder of Fairy Feather, **when** its Fairy move is counted,
  **then** its power × 1.2; another type's, as it is.

Tests: `tests/battle/power_item_test.gd::test_each_type_item_strengthens_its_holder_s_moves_of_its_type_by_1_2`

### HLD-116 A mask strengthens every move of Ogerpon by 1.2

Wellspring, Hearthflame and Cornerstone Mask, whatever the move's type,
beside the form they give (HLD-111); nothing for another species.

- **Given** an Ogerpon holding a mask, **when** any of its moves is
  counted, **then** its power × 1.2; a foe's, or another species holding
  the mask, as it is.

Tests: `tests/battle/power_item_test.gd::test_a_mask_strengthens_every_move_of_ogerpon_only_by_1_2`

Why: the main games; the reference only gives the form.

### HLD-117 Punching Glove strengthens the punches by 1.1 and keeps them from making contact

As the reference's: the moves flagged `punch`. Its holder's other contact
moves still touch. Under Klutz the glove does nothing.

- **Given** a holder of Punching Glove, **when** it uses a punch, **then**
  its power × 1.1 and no contact; another contact move, its power as it
  is and contact made; with Klutz, the punch touches.

Tests: `tests/battle/power_item_test.gd::test_punching_glove_strengthens_the_punches_by_1_1_and_they_touch_nothing`

### HLD-118 Covert Cloak keeps the added effects of another's damaging move off its holder

As the reference's: a status, a flinch, a confusion or a stat lowered by
a damaging move of another is kept off, the item's banner shown, no
words; Anchor Shot does not hold it, Sappy Seed does not seed it, Eerie
Spell takes none of its PP. As the main games, Psychic Noise
does not block its healing either. Gone through: a status move's effect,
its own move's, an ability's or no one's, a stat raised.

- **Given** a holder of Covert Cloak, **when** another's damaging move
  would burn it, make it flinch, confuse it or lower a stat, **then**
  nothing but the banner; the damage is dealt.
- **Given** the same, **when** it is hit by Psychic Noise or Anchor Shot,
  **then** it is hurt, neither blocked nor held; Mean Look holds it.
- **Given** the same with Klutz, **then** the cloak does nothing.

Tests: `tests/battle/later_items_test.gd::test_covert_cloak_keeps_a_damaging_move_s_added_effects_off_its_holder`,
`tests/battle/later_items_test.gd::test_covert_cloak_lets_status_moves_its_own_and_no_move_s_through`,
`tests/battle/later_items_test.gd::test_covert_cloak_keeps_psychic_noise_and_anchor_shot_from_acting`,
`tests/battle/later_items_test.gd::test_covert_cloak_keeps_sappy_seed_and_eerie_spell_from_acting`

Why: the reference lets Psychic Noise through; two of the three wikis say
the cloak stops it. Left as they are, told by one wiki only: Poison
Touch, Throat Chop and Sparkling Aria against a holder.

### HLD-119 Clear Amulet keeps its holder's stats from being lowered by others

A move's, an ability's (Intimidate) or no one's (Sticky Web): the item's
banner, "{pokemon}'s stats were not lowered!", nothing changed. Its own
drops (Overheat) and every rise go through. A mold breaker does not pass
it: an item is no ability.

- **Given** a holder of Clear Amulet, **when** another's Growl, an
  Intimidate or a Sticky Web would lower a stat, **then** the banner, the
  words and the stat kept, a Mold Breaker's Growl too.
- **Given** the same, **when** it lowers its own stat, or one rises,
  **then** it changes.

Tests: `tests/battle/later_items_test.gd::test_clear_amulet_keeps_its_holder_s_stats_from_another_s_drops`,
`tests/battle/later_items_test.gd::test_clear_amulet_lets_its_holder_s_own_drops_rises_and_the_others_through`,
`tests/battle/later_items_test.gd::test_clear_amulet_keeps_an_intimidate_off`

Why: the main games; the reference has it not.

### HLD-120 Room Service lowers its holder's Speed a stage under Trick Room, then is used up

Once the move that brought Trick Room is over, or as its holder comes in
under it: the banner, the Speed's words, the item used up. Kept while the
Speed can't fall (−6), and by one not on the field.

- **Given** a foe holding Room Service, **when** Trick Room starts,
  **then** its Speed at −1 after Trick Room's words, the item used up.
- **Given** Trick Room on, **when** a holder comes in, **then** the same.
- **Given** a holder at −6, **then** the item kept.

Tests: `tests/battle/later_items_test.gd::test_room_service_lowers_the_speed_once_trick_room_starts_then_is_used_up`,
`tests/battle/later_items_test.gd::test_room_service_acts_as_its_holder_comes_in_under_trick_room`,
`tests/battle/later_items_test.gd::test_room_service_is_kept_while_the_speed_can_t_fall_or_its_holder_is_out`

Why: the main games; the reference has it not. Kept at −6: told by one
wiki only.

### HLD-121 Eject Pack makes its holder leave once one of its stats is lowered

By another or by itself: once the action is over, the banner, the pack
used up, and its trainer chooses who comes in (as Eject Button, HLD-094).
Outside an action, at once; on an Intimidate as the battle starts, the
player chooses before the first turn (BTL-290). Kept with no one to come
in, in the middle of a rampage, on a rise, and when another already
leaves by the same action (Parting Shot's user, a faster holder).

- **Given** a foe holding Eject Pack with one on its bench, **when** a
  Growl lowers its Attack, **then** its words, then the banner, the pack
  used up and the other one in.
- **Given** the player's holder, **when** its Overheat lowers its Special
  Attack, **then** the player is asked who comes in.
- **Given** a holder with no bench, in a rampage, or whose stat rose,
  **then** the pack kept, the drop then forgotten.
- **Given** a Parting Shot's user that leaves, **then** the target's pack
  kept.

Tests: `tests/battle/later_items_test.gd::test_eject_pack_makes_its_holder_leave_once_a_foe_lowered_a_stat`,
`tests/battle/later_items_test.gd::test_eject_pack_asks_the_player_after_its_own_drop`,
`tests/battle/later_items_test.gd::test_eject_pack_answers_an_intimidate_as_the_battle_starts`,
`tests/battle/later_items_test.gd::test_eject_pack_answers_an_intimidate_that_comes_in_during_the_battle`,
`tests/battle/later_items_test.gd::test_eject_pack_answers_a_sticky_web_as_its_holder_comes_in`,
`tests/battle/later_items_test.gd::test_eject_pack_is_kept_with_no_one_to_come_in_a_rampage_or_on_a_rise`,
`tests/battle/later_items_test.gd::test_eject_pack_is_kept_when_parting_shot_s_user_already_leaves`

Why: the main games; the reference has it not. Kept on a Parting Shot, or
by the slower of two holders: told by one wiki only.

### HLD-122 Throat Spray raises its holder's Special Attack after a sound move, then is used up

As the reference's: once its holder's action is over, a move flagged
`sound` having worked, a status move too: the banner, Special Attack +1,
"The {item} raised {pokemon}'s Special Attack!" in place of the stage's
words, the spray used up. With Contrary the stage falls, said by its own
words. Kept when the move failed, is not a sound, was used before the
spray was held, once the battle is won, or at +6.

- **Given** a holder of Throat Spray, **when** its Hyper Voice or Sing
  worked, **then** Special Attack +1, those words, the spray used up.
- **Given** the same, **when** its Hyper Voice does nothing to a Ghost
  type, wins the battle, or its Special Attack is at +6, **then** the
  spray kept.
- **Given** the same with Contrary, **then** Special Attack −1.

Tests: `tests/battle/later_items_test.gd::test_throat_spray_raises_the_special_attack_after_a_sound_move_then_is_used_up`,
`tests/battle/later_items_test.gd::test_throat_spray_is_kept_after_another_move_a_failure_or_a_foe_s_sound`,
`tests/battle/later_items_test.gd::test_throat_spray_is_kept_once_the_battle_is_won_or_at_the_highest_stage`,
`tests/battle/later_items_test.gd::test_throat_spray_got_after_the_sound_move_waits_for_the_next`,
`tests/battle/later_items_test.gd::test_throat_spray_turned_by_contrary_says_the_stage_that_fell`

Why: the reference uses it up after a failed move or at +6 all the same;
the main games keep it.

### HLD-123 Mirror Herb gives its holder a foe's stat rises, then is used up

As the reference's: every stage a foe's stats rose in an action, or as it
came in, seen; once the action is over, the banner, "{pokemon} used its
Mirror Herb to mirror its opponent's stat changes!", each rise taken in
order with its words, the herb used up. Outside an action (the end of the
turn), at once. What truly rose is taken: one stage of a Swords Dance at
+5. A drop, a rise of its own side, or one a foe took by its own Mirror
Herb: nothing.

- **Given** a foe holding Mirror Herb, **when** the player's Swords Dance
  raises its Attack, **then** after it the banner, the words, the foe's
  Attack +2, the herb used up.
- **Given** a holder on each side, **when** one's Speed rises, **then**
  the other's rises too, its herb used up; the first keeps its own.

Tests: `tests/battle/later_items_more_test.gd::test_mirror_herb_takes_a_foe_s_rises_once_its_action_is_over`,
`tests/battle/later_items_more_test.gd::test_mirror_herb_takes_only_what_rose`,
`tests/battle/later_items_more_test.gd::test_mirror_herb_acts_at_once_outside_an_action`,
`tests/battle/later_items_more_test.gd::test_mirror_herb_is_kept_on_a_drop_or_its_own_side_s_rise`,
`tests/battle/later_items_more_test.gd::test_two_mirror_herbs_do_not_copy_each_other`

### HLD-124 Blunder Policy raises its holder's Speed by two after a miss, then is used up

When its move misses a target on its accuracy, even one of several: after
"avoided the attack!", the banner, Speed +2, the item used up. Kept after
a hit, an immunity, a Protect, a target that could not be hit, a one-hit
KO move, a foe's miss, a kick of Triple Kick after the first, or while the
Speed can't change.

- **Given** a holder of Blunder Policy, **when** its move misses, **then**
  Speed +2 and the item used up.
- **Given** the same, **when** its Fissure misses, its move does nothing to
  a Ghost type, or its Speed is at +6, **then** the item kept.

Tests: `tests/battle/later_items_more_test.gd::test_blunder_policy_raises_the_speed_by_two_after_a_miss_then_is_used_up`,
`tests/battle/later_items_more_test.gd::test_blunder_policy_is_kept_after_a_hit_a_ko_move_a_foe_s_miss_or_at_the_top`,
`tests/battle/later_items_more_test.gd::test_blunder_policy_is_kept_when_the_target_could_not_be_hit`

Why: the main games; the reference has it not. Kept for Triple Kick's
later kicks and at +6: told by one wiki only.

### HLD-125 Ability Shield keeps its holder's ability from being changed, suppressed or ignored

Mold Breaker and the moves that ignore abilities do not ignore it, without
a banner; Gastro Acid has no effect, Core Enforcer only hurts; Worry Seed,
Simple Beam, Entrainment, Skill Swap, Role Play, Mummy and Receiver leave
it its own, its holder's own Role Play or Trace too. Its ability can still
be copied. One suppressed before the shield is held stays so.

- **Given** a holder with Clear Body, **when** a Mold Breaker's Growl
  reaches it, **then** its Attack kept; without the shield, lowered.
- **Given** a holder, **when** Gastro Acid, Worry Seed or Core Enforcer
  reaches it, **then** its ability kept; without the shield, not.
- **Given** a holder with Trace, **when** it comes in, **then** nothing is
  copied.

Tests: `tests/battle/later_items_more_test.gd::test_ability_shield_keeps_its_holder_s_ability_from_being_ignored`,
`tests/battle/later_items_more_test.gd::test_ability_shield_keeps_damp_and_unaware_against_a_mold_breaker`,
`tests/battle/later_items_more_test.gd::test_ability_shield_keeps_an_explosion_a_weight_and_a_veil_from_a_mold_breaker`,
`tests/battle/later_items_more_test.gd::test_ability_shield_keeps_its_holder_s_ability_from_being_changed`,
`tests/battle/later_items_more_test.gd::test_ability_shield_keeps_a_trace_from_copying`

Why: the main games; the reference has it not. Under Klutz it does
nothing, as any item here; in-game tests say it still works, no wiki does.

### HLD-126 Utility Umbrella keeps the sun and the rain off its holder

The primal ones too; a sandstorm, hail and snow are felt. Hit by a Fire or Water
move, no weather factor; Thunder and the storms at their own accuracy. Its own Weather Ball
stays Normal, its Solar Beam charges and is not halved in the rain, its
Growth raises one stage, its Synthesis heals as in no weather. Its
abilities of the sun and the rain (Chlorophyll, Swift Swim, Rain Dish, Dry
Skin, Hydration, Solar Power, Leaf Guard) do nothing, and Cherrim and
Castform keep their form, changed at once when the umbrella is got or
lost. Its own Fire and Water moves are strengthened by the target's
weather, an ally's Flower Gift still reaches it, and Orichalcum Pulse keeps
its strength.

- **Given** the sun or the rain and a holder, **when** a Fire or a Water
  move hits it, **then** no weather factor; a holder's on another, × 1.5.
- **Given** the sun, **when** a holder uses Weather Ball, Solar Beam,
  Growth or Synthesis, **then** each as in no weather.
- **Given** a holder with Leaf Guard in the sun, **then** Yawn and Rest put
  it to sleep.

Tests: `tests/battle/later_items_more_test.gd::test_utility_umbrella_keeps_the_sun_and_the_rain_off_its_holder`,
`tests/battle/later_items_more_test.gd::test_utility_umbrella_holds_back_its_holder_s_weather_moves`,
`tests/battle/later_items_more_test.gd::test_utility_umbrella_holds_back_its_holder_s_weather_abilities`,
`tests/battle/later_items_more_test.gd::test_utility_umbrella_leaves_orichalcum_pulse_its_strength`,
`tests/battle/later_items_more_test.gd::test_utility_umbrella_changes_the_form_of_a_cherrim_that_gets_or_loses_it`,
`tests/battle/later_items_more_test.gd::test_utility_umbrella_lets_leaf_guard_s_holder_fall_asleep_in_the_sun`

Why: the main games; the reference has it not. Castform, Hydration, Rain
Dish, Dry Skin, Solar Power and Leaf Guard: no wiki read lists them all;
done as Chlorophyll.

### HLD-127 Loaded Dice makes a move of two to five blows strike four or five times

One as likely as the other: the two highest of the `battle` config's
`multi_hit_counts`. Skill Link still gives five; a move of two blows keeps
them; Triple Kick draws its accuracy once, as the reference's.

- **Given** a holder of Loaded Dice, **when** its Bullet Seed is drawn 200
  times, **then** 4 or 5 blows, each about half the time; with Skill Link,
  5; Double Kick, 2.

Tests: `tests/battle/later_items_more_test.gd::test_loaded_dice_makes_a_multi_hit_move_strike_four_or_five_times`

Why: the main games; the reference's Loaded Dice only counts for Triple
Kick and the AI.

### HLD-128 No move nor ability takes Booster Energy from a Paradox Pokémon, nor gives it one

Sixteen species in the `battle` config's `held_by_species`. As Giratina's
orb, theirs is not taken; it is not given to them either (Trick, Bestow,
Thief, Magician, Pickpocket, Symbiosis), which fails or does nothing.
Koraidon and Miraidon are not concerned. What the item does is Protosynthesis' and Quark
Drive's.

- **Given** a Paradox Pokémon holding Booster Energy, **when** a Trick or a
  Thief reaches it, **then** it keeps it.
- **Given** one holding nothing, **when** it is given one by Trick or
  Bestow, or its Thief hits a holder, **then** each keeps its own.

Tests: `tests/battle/later_items_more_test.gd::test_booster_energy_can_neither_be_taken_from_nor_given_to_a_paradox_pokemon`,
`tests/battle/later_items_more_test.gd::test_a_move_or_an_ability_does_not_give_a_paradox_pokemon_booster_energy`,
`tests/battle/later_items_more_test.gd::test_an_ability_does_not_give_a_paradox_pokemon_booster_energy`,
`tests/battle/later_items_more_test.gd::test_the_paradox_pokemon_keep_booster_energy_for_good`

Why: the main games. Gouging Fire, Raging Bolt, Iron Boulder and Iron
Crown are left out: the wikis disagree on them.

### HLD-129 Berserk Gene raises its holder's Attack two stages as it comes in, is used up, and confuses it for 256 turns

As the reference's: the banner, Attack +2, the gene used up, then, unless
it is confused already, the animation `berserk_gene` of the battle
animations' `effects` on it and "{pokemon} became confused!". Nothing
prevents that confusion (Own Tempo, Safeguard, Misty Terrain). It ends as
any other, once its turns are over or the holder leaves.

- **Given** a holder of Berserk Gene, **when** it comes in, at the start
  of the battle too, **then** in this order the banner, Attack +2, the
  animation, the words; the gene used up, the confusion's counter 256.
- **Given** the same with Own Tempo, **then** confused.
- **Given** a holder confused already, **then** Attack +2, the gene used
  up, its confusion as it was, nothing more said nor played.

Tests: `tests/battle/older_items_test.gd::test_berserk_gene_raises_the_attack_and_confuses_its_holder_as_it_comes_in`,
`tests/battle/older_items_test.gd::test_berserk_gene_confuses_for_256_turns_without_a_draw`,
`tests/battle/older_items_test.gd::test_berserk_gene_confuses_a_holder_with_own_tempo_at_the_battle_s_start`,
`tests/battle/older_items_test.gd::test_berserk_gene_leaves_a_confusion_already_there`

Why: the reference has it; the main games only in generation 2.

### HLD-130 Adrenaline Orb raises its holder's Speed when a foe's Intimidate lowers its Attack, then is used up

The banner, Speed +1 with its words, the orb used up, after Rattled. With
Contrary, Attack rises and Speed falls. Kept when Intimidate changes no
Attack (Clear Body, Own Tempo, a doll, Attack at −6), when something else
lowers it, and while Speed can't change: at +6, at −6 with Contrary.

- **Given** a holder of Adrenaline Orb, **when** a foe with Intimidate
  comes in, **then** Attack −1, the banner, Speed +1, the orb used up.
- **Given** the same with Clear Body, or hit by Growl, or its Speed at +6,
  **then** the orb kept.

Tests: `tests/battle/older_items_test.gd::test_adrenaline_orb_raises_the_speed_after_intimidate_then_is_used_up`,
`tests/battle/older_items_test.gd::test_adrenaline_orb_is_kept_when_intimidate_does_not_reach_the_attack`,
`tests/battle/older_items_test.gd::test_adrenaline_orb_is_kept_when_another_thing_lowers_the_attack`,
`tests/battle/older_items_test.gd::test_adrenaline_orb_is_kept_while_its_holder_s_speed_can_t_change`,
`tests/battle/older_items_test.gd::test_adrenaline_orb_comes_after_rattled_and_contrary_turns_it`

Why: the main games; the reference has it not. Kept at the Speed's bound:
a single wiki. Kept when Intimidate changes no Attack: no wiki read says
it; done as Rattled.

### HLD-131 Float Stone halves its holder's weight

What Low Kick, Heavy Slam and Sky Drop read, as target and as user; 0.1 kg
at least. After Autotomize, whose 100 kg are taken from the weight without
the stone, and with the abilities: a quarter with Light Metal, its own
weight with Heavy Metal. A mold breaker ignores the ability, not the
stone. Nothing while its item does nothing (Klutz, Embargo, Magic Room).

- **Given** a Pokémon of 200 kg, **when** it holds a Float Stone, **then**
  Low Kick on it has 100 of power, not 120, and Sky Drop lifts it.
- **Given** a user of 300 kg and a target of 100 kg, **when** the user
  holds the stone, **then** Heavy Slam has 40 of power, not 80.
- **Given** a holder of 300 kg, **when** it uses Autotomize, **then**
  100 kg.

Tests: `tests/battle/older_items_test.gd::test_float_stone_halves_the_weight_the_moves_read`,
`tests/battle/older_items_test.gd::test_float_stone_as_its_user_s_item_weakens_its_heavy_slam`,
`tests/battle/older_items_test.gd::test_float_stone_counts_with_the_weight_abilities_but_not_under_klutz`,
`tests/battle/older_items_test.gd::test_float_stone_leaves_at_least_0_1_kg_and_autotomize_does_not_count_it`

Why: the main games; the reference has it not.
