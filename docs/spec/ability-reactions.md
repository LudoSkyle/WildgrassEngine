# Abilities that react

This page states what the engine's abilities that keep something off, or
answer a blow, a status or a contact, do in battle today, and why where
they differ from the reference: the types and moves kept off, the statuses
and stat drops kept off, the other guards, what answers a blow, and the
abilities that take or keep a held item. The other abilities are on
[Abilities](abilities.md); held items themselves, on
[Held items](held-items.md). How to use them: the wiki's
[Add an ability](../wiki/Add-an-ability.md) and
[Write an ability or item effect](../wiki/Write-an-ability-or-item-effect.md).

## When they are asked

### RCT-001 After each blow of a move, the effects of its user and its target are asked, after the HP

A one-hit KO too; the target standing or fainted.

- **Given** Scratch on a Poison Point foe, **when** it poisons its user,
  **then** the HP bar first, then Poison Point's banner.

Tests: `tests/battle/abilities_after_blow_test.gd::test_a_blow_in_a_turn_asks_the_target_s_effects_after_it`,
`tests/battle/abilities_after_blow_test.gd::test_a_one_hit_ko_asks_the_effects_after_it`

### RCT-002 Each status, confusion or flinch given asks the target's effects after it; one refused asks nothing

- **Given** a poisoned Pokémon, **when** a burn, confusion and a flinch
  are given, **then** it is asked of confusion and the flinch, not the
  burn.

Tests: `tests/battle/abilities_after_blow_test.gd::test_a_status_given_asks_the_target_s_effects_after_it`,
`tests/battle/abilities_after_blow_test.gd::test_each_status_given_asks_after_it_none_refused`,
`tests/battle/abilities_after_blow_test.gd::test_can_have_says_whether_a_status_could_be_given`

### RCT-003 A change of stages is told to the effects by how much it changed; one at its bound is not

- **Given** Defense at −5, **when** it is lowered by 2, **then** told −1;
  lowered again, nothing told.

Tests: `tests/battle/abilities_stages_test.gd::test_a_change_of_stages_is_told_by_how_much_it_changed`

## Types and moves kept off

### RCT-004 Water Absorb and Volt Absorb take their type's moves, status ones too, and heal a quarter of the max HP

At full HP: "…'s HP is full!". Not its own move, nor a mold breaker's.
Under Heal Block, full HP or not: its banner, then "…was prevented from
healing due to Heal Block!", the move taken all the same (BTL-135).

- **Given** Volt Absorb at 10 HP, **when** Thunder Wave is aimed at it,
  **then** its banner, a quarter healed, and no paralysis.
- **Given** Water Absorb under Heal Block, **when** Water Gun is aimed at
  it, **then** its banner, "The wild …was prevented from healing due to
  Heal Block!", and no damage.

Tests: `tests/battle/abilities_first_test.gd::test_water_and_volt_absorb_take_their_type_and_heal_a_quarter`,
`tests/battle/heal_block_test.gd::test_water_absorb_volt_absorb_dry_skin_under_heal_block_take_the_move_heal_nothing`

Why: Better than the reference: under Heal Block, its Water Absorb and
Volt Absorb lose their immunity and the move hits, while its Dry Skin
keeps it; the engine's three keep it alike.

### RCT-005 Sap Sipper takes Grass moves, but Aromatherapy, for a stage of Attack

- **Given** Sap Sipper, **when** Vine Whip is aimed at it, **then** no
  damage, its banner and "The wild …'s Attack rose!".

Tests: `tests/battle/abilities_first_test.gd::test_sap_sipper_takes_grass_moves_but_aromatherapy_for_a_stage_of_attack`

### RCT-006 Storm Drain takes Water moves, status ones too, for a stage of Special Attack

- **Given** Storm Drain, **when** Water Gun then Soak are aimed at it,
  **then** no damage, and Special Attack +2.

It draws Water moves aimed at another as Lightning Rod (ABL-152).

Tests: `tests/battle/abilities_hooks_test.gd::test_storm_drain_takes_water_moves_status_ones_too`

Why: Better than the reference: it takes only damaging moves, its Lightning
Rod too, while its Sap Sipper takes status ones; Poképédia has Lightning
Rod and Motor Drive take them, Thunder Wave named.

### RCT-007 Dry Skin heals a quarter from a Water move, and takes Fire moves a quarter harder

Not against a mold breaker.

- **Given** Dry Skin at 1 HP, **when** Water Gun is aimed at it, **then**
  its banner and a quarter of its max HP back.

Tests: `tests/battle/abilities_hooks_test.gd::test_dry_skin_heals_from_water_and_takes_more_from_fire`

Why: the reference lets a mold breaker pass only Sturdy's survival; the
engine lets it pass all of Dry Skin, as the main games.

### RCT-008 Dry Skin gives back an eighth of the max HP at the end of turn in the rain, and costs an eighth in the sun

Said in the rain, silent at full HP.

- **Given** Dry Skin at 10 HP in the rain, **when** the turn ends,
  **then** its banner, the HP and "…'s HP was restored.".

Tests: `tests/battle/abilities_hooks_test.gd::test_dry_skin_heals_in_the_rain_and_hurts_in_the_sun_at_the_end_of_turn`

### RCT-009 Flash Fire takes another's Fire moves in and strengthens its own by half until it leaves

The first: its banner, its Pokémon thawed, "The power of …'s Fire-type
moves rose!"; then "But it failed to affect …!". Not a mold breaker's.

- **Given** Flash Fire, **when** Ember is aimed at it twice, **then** no
  damage; its own Ember then ×1.5.

Tests: `tests/battle/abilities_damage_test.gd::test_flash_fire_takes_a_fire_move_in_and_strengthens_its_own`,
`tests/battle/abilities_damage_test.gd::test_flash_fire_thaws_its_holder_and_ends_as_it_leaves`

Why: the reference keeps the Fire move off after its accuracy, and keeps
every burn off too.

### RCT-010 Levitate keeps Ground moves off, but not status ones, with no banner

Not against a mold breaker, nor once its holder is held on the ground
(WTR-035).

- **Given** Levitate, **when** Earthquake is used, **then** "It doesn't
  affect the wild …"; Sand Attack lowers its accuracy.
- **Given** Levitate under Gravity, or holding an Iron Ball, **when**
  Earthquake is used, **then** it is hit.

Tests: `tests/battle/abilities_hooks_test.gd::test_levitate_keeps_ground_moves_off_but_status_ones`,
`tests/battle/terrain_at_work_test.gd::test_levitate_held_on_the_ground_is_hit_by_ground_moves`

### RCT-011 Bulletproof keeps another's ballistic moves off, Soundproof its sound moves, status ones too

Its banner and "It doesn't affect …"; not against a mold breaker.

- **Given** Soundproof, **when** a sound status move is aimed at it,
  **then** its banner and "It doesn't affect the wild …".

Tests: `tests/battle/abilities_guards_test.gd::test_bulletproof_and_soundproof_keep_their_moves_off`

Why: the reference draws the accuracy before it.

### RCT-012 An ability's immunity is not asked of a move its user aims at itself

- **Given** Oblivious, **when** it uses Taunt on itself, **then** it is
  not kept off; the foe's Taunt is.

Tests: `tests/battle/abilities_hooks_test.gd::test_an_ability_s_immunity_isn_t_asked_of_a_move_on_its_user`

## Statuses kept off

### RCT-013 Immunity keeps poison off, Insomnia and Vital Spirit sleep, with no launcher too

"… cannot be poisoned!", "… stays awake!".

- **Given** Immunity, **when** a poison with no launcher is given,
  **then** its banner and "The wild … cannot be poisoned!".

Tests: `tests/battle/abilities_guards_test.gd::test_immunity_keeps_poison_off_and_insomnia_sleep`

Why: the reference lets one with no launcher (Toxic Spikes) through,
then cures it as its Pokémon comes in.

### RCT-014 A status kept off but given by a mold breaker is cured after the action, and as its Pokémon comes in

- **Given** a mold breaker's Hypnosis on Insomnia, **when** it lands,
  **then** "fell asleep!", then Insomnia's banner and "woke up!".

Tests: `tests/battle/abilities_guards_test.gd::test_a_mold_breaker_gives_the_status_then_it_is_cured_after_the_action`,
`tests/battle/abilities_guards_test.gd::test_immunity_cures_its_poison_on_entering`

### RCT-015 Water Veil keeps burns off with or without a launcher; burnt all the same, cured after the action and on coming in

- **Given** Water Veil, **when** Will-O-Wisp is aimed at it, **then** its
  banner and "The wild … cannot be burned!".

Tests: `tests/battle/abilities_hooks_test.gd::test_water_veil_keeps_burns_off_with_or_without_a_launcher`,
`tests/battle/abilities_hooks_test.gd::test_water_veil_burnt_all_the_same_is_cured_after_the_action_and_on_entering`

### RCT-016 Leaf Guard keeps every major status off in the sun, its own Rest and no launcher too

Each with its words; not under Cloud Nine, not against a mold breaker;
confusion is let through.

- **Given** Leaf Guard in the sun, **when** sleep is given, **then** its
  banner and "The wild … stays awake!".

Tests: `tests/battle/abilities_first_test.gd::test_leaf_guard_keeps_every_major_status_off_in_the_sun_felt`

Why: the reference lets an effect with no launcher through.

### RCT-017 Sweet Veil keeps sleep off its side, given by a launcher

- **Given** Sweet Veil, **when** a foe puts it to sleep, **then** its
  banner and "… surrounded itself with a veil of sweetness!".
- **Given** an ally with Sweet Veil, **when** a foe puts the Pokémon to
  sleep, **then** the ally's banner and the same words.

Tests: `tests/battle/abilities_first_test.gd::test_sweet_veil_keeps_its_side_awake_with_a_launcher`,
`tests/battle/yawn_test.gd::test_an_ally_s_sweet_veil_keeps_sleep_off_its_side`

### RCT-018 Own Tempo keeps confusion off, even with no launcher; Inner Focus keeps flinching off, given by another

Own Tempo: "… doesn't become confused!"; Inner Focus: its banner only.

- **Given** Inner Focus, **when** Bite makes it flinch, **then** its
  banner, and no flinch.

Tests: `tests/battle/abilities_first_test.gd::test_own_tempo_keeps_confusion_off_even_with_no_launcher`,
`tests/battle/abilities_first_test.gd::test_inner_focus_keeps_flinching_off_with_a_launcher`

### RCT-019 Oblivious keeps Attract, Captivate and Taunt off, not Encore

Its banner and "It doesn't affect …"; not against a mold breaker.

- **Given** Oblivious, **when** Encore is aimed at it, **then** it is not
  kept off.

Tests: `tests/battle/abilities_hooks_test.gd::test_oblivious_keeps_attract_captivate_and_taunt_off_not_encore`

Why: the reference gives Oblivious another ability's list (Encore,
Torment, Heal Block and Disable, not Captivate).

### RCT-066 Oblivious cures a love or a taunt it has after each action

One it has anyway (a mold breaker's Attract, or the ability gained
after): after each action, its banner, then each one's words as it ends
("… got over its infatuation.", "…'s taunt wore off!"), at once. Not
Disable, Heal Block, Encore nor Torment, which it doesn't keep off
(RCT-019). The mental list (Attract's love, Encore, Taunt, Torment, Heal
Block, Disable) ends any of its effects at once, each saying so.

- **Given** Oblivious, **when** a mold breaker's Attract makes it fall in
  love, **then** after that action its banner and "The wild … got over
  its infatuation.".
- **Given** Oblivious and Disable, **when** an action ends, **then** it
  keeps Disable, no banner.

Tests: `tests/battle/oblivious_cure_test.gd::test_a_mold_breaker_s_attract_is_cured_after_its_action_its_banner_then_its_words`,
`tests/battle/oblivious_cure_test.gd::test_a_taunt_it_has_is_cured_after_the_next_action`,
`tests/battle/oblivious_cure_test.gd::test_it_cures_neither_disable_nor_heal_block_as_the_main_games`,
`tests/battle/oblivious_cure_test.gd::test_nothing_to_cure_no_banner`,
`tests/battle/oblivious_cure_test.gd::test_the_mental_list_ends_each_one_named_at_once_saying_so`

Why: Better than the reference: it cures what it keeps off, a love and a
taunt, as the main games; the reference's cures the whole mental list,
Aroma Veil's, so it would end a Disable at once that RCT-019 lets
through. Bulbapedia says it cures a love and a taunt.

### RCT-067 Aroma Veil keeps a mental effect's move off its holder and its allies

Attract, Encore, Taunt, Torment (Studio's mental moves), Disable and Heal
Block, aimed at the holder or one of its allies: the holder's banner and
"It doesn't affect …"; not against a mold breaker. Not a move giving
nothing mental, nor a foe's Pokémon beside a veil on the other side.

- **Given** a foe with Aroma Veil, **when** Taunt, Disable, Encore or
  Attract is aimed at it, **then** its banner, "It doesn't affect …", no
  effect.
- **Given** a foe with Aroma Veil and its ally, **when** Taunt is aimed at
  the ally and Heal Block at both, **then** three banners, none taunted
  nor blocked.
- **Given** Aroma Veil, **when** Growl, or a mold breaker's Taunt, is
  aimed at it, **then** it works.

Tests: `tests/battle/aroma_veil_test.gd::test_a_taunt_doesn_t_affect_its_holder_its_banner_then_no_effect`,
`tests/battle/aroma_veil_test.gd::test_disable_doesn_t_affect_its_holder_as_the_main_games`,
`tests/battle/aroma_veil_test.gd::test_encore_studio_s_mental_flag_doesn_t_affect_its_holder`,
`tests/battle/aroma_veil_test.gd::test_attract_doesn_t_affect_its_holder`,
`tests/battle/aroma_veil_test.gd::test_its_allies_are_kept_off_too_heal_block_as_well_as_the_main_games`,
`tests/battle/aroma_veil_test.gd::test_a_foe_s_ally_without_it_is_not_kept_off`,
`tests/battle/aroma_veil_test.gd::test_a_move_giving_nothing_mental_still_affects_it`,
`tests/battle/aroma_veil_test.gd::test_a_mold_breaker_s_taunt_goes_through`

Why: Better than the reference: it keeps them off its allies too, and
Disable and Heal Block as well, as the main games; the reference's keeps
off its holder only, and only the moves Studio flags as mental. All three
wikis say its allies; Bulbapedia and Poképédia say Disable and Heal Block.

### RCT-068 Cursed Body disables nothing on a Pokémon under an Aroma Veil

Its own or an ally's: nothing said, nothing drawn. Beside another
ability, it disables as before.

- **Given** a user with Aroma Veil, or beside one, **when** its move hits
  a Cursed Body, **then** nothing, however many times.

Tests: `tests/battle/aroma_veil_test.gd::test_cursed_body_disables_nothing_under_a_veil_its_own_or_an_ally_s`,
`tests/battle/aroma_veil_test.gd::test_cursed_body_still_disables_beside_another_ability`

Why: Better than the reference: Bulbapedia and Poképédia say Aroma Veil
keeps Cursed Body off; the reference's lets it disable.

### RCT-069 Cheek Pouch gives a third of its holder's HP back once it has eaten a berry, after the berry's effect

Held (Leppa Berry, Persim Berry) or eaten through Pluck: its banner, then
"{pokemon} had its HP restored.", once. At full HP, its banner, then
"{pokemon}'s HP is full!", as the reference's.

- **Given** Cheek Pouch holding Leppa Berry, Growl at 0 PP, **when** a
  turn ends, **then** the berry's words, its banner, "had its HP
  restored.", a third of its HP back.
- **Given** Cheek Pouch holding Persim Berry, **when** Confuse Ray hits
  it, **then** "snapped out of its confusion.", then its banner and its
  HP.
- **Given** Cheek Pouch using Pluck on an Oran Berry, **when** it eats
  it, **then** the berry's 10 HP, then its banner once and a third of
  its HP.
- **Given** the same at full HP, **when** a turn ends, **then** its
  banner, then "HP is full!".

Tests: `tests/battle/cheek_pouch_test.gd::test_after_a_held_berry_s_effect_its_banner_then_a_third_of_its_hp`,
`tests/battle/cheek_pouch_test.gd::test_after_persim_berry_s_cure_not_before`,
`tests/battle/cheek_pouch_test.gd::test_through_pluck_it_heals_once_after_the_berry`,
`tests/battle/cheek_pouch_test.gd::test_at_full_hp_its_banner_then_its_hp_is_full`

Why: Better than the reference: it heals once through Pluck and after
the berry's effect, as the main games; the reference's heals twice
through Pluck (as its berry is eaten, then again), and before Persim
Berry's cure. All three wikis give one third once per berry; Bulbapedia
and fandom say after the berry's effect.

### RCT-070 Cheek Pouch does nothing under Heal Block, for a berry with no use, or for the bag's

As the reference: under Heal Block, no banner and no words; a berry with
no use isn't eaten for an effect; a berry from the bag isn't eaten by
the holder. Another ability, nothing.

- **Given** Cheek Pouch under Heal Block holding Leppa Berry, **when** the
  berry is eaten, **then** neither its banner nor "prevented from
  healing", its HP as before.
- **Given** Cheek Pouch using Pluck on a berry with no use, **when** it
  eats it, **then** nothing more.
- **Given** Cheek Pouch, **when** the player gives it an Oran Berry from
  the bag, **then** the berry's 10 HP only.

Tests: `tests/battle/cheek_pouch_test.gd::test_under_heal_block_nothing_not_even_its_banner`,
`tests/battle/cheek_pouch_test.gd::test_a_berry_with_no_use_is_not_eaten_for_it`,
`tests/battle/cheek_pouch_test.gd::test_another_ability_or_the_bag_s_berry_heals_nothing_more`

### RCT-071 Liquid Ooze hurts the drainer instead, as much as it would have got back, full or not

A draining move's user, as the reference's: its banner, the user's HP,
then "{pokemon} sucked up the liquid ooze!", before it may faint; as much
as it would have got back, Big Root's × 1.3 too; at full HP or under
Heal Block too, unsaid; its holder knocked out by the blow too. The
blow's own damage stays.

- **Given** a Plainmon at full HP using Giga Drain on Liquid Ooze,
  **when** it hits, **then** the holder's HP, the banner, the user's HP,
  "sucked up the liquid ooze!", half the damage lost, no "energy
  drained".
- **Given** the same holding Big Root, **when** it hits, **then** 1.3
  times as much lost.
- **Given** the user at 1 HP, **when** it hits, **then** the words, then
  it faints.
- **Given** the holder at 2 HP, **when** the blow knocks it out, **then**
  the user still loses 1 HP.
- **Given** Liquid Ooze's holder using Giga Drain, **when** it hits,
  **then** it gets its HP back as any other.

Tests: `tests/battle/liquid_ooze_test.gd::test_a_drain_hurts_its_user_instead_full_or_not`,
`tests/battle/liquid_ooze_test.gd::test_big_root_makes_it_hurt_more`,
`tests/battle/liquid_ooze_test.gd::test_it_may_knock_the_drainer_out_its_words_first`,
`tests/battle/liquid_ooze_test.gd::test_a_holder_knocked_out_by_the_blow_still_hurts_the_drainer`,
`tests/battle/liquid_ooze_test.gd::test_its_holder_draining_another_gets_its_hp_back`

### RCT-072 Liquid Ooze hurts Leech Seed's drainer too, even under Heal Block

- **Given** Liquid Ooze seeded by a Plainmon, **when** the turn ends,
  **then** "health is sapped by Leech Seed!", the holder's HP, the
  banner, the drainer's HP, "sucked up the liquid ooze!".
- **Given** the drainer under Heal Block, **when** the turn ends,
  **then** it loses as much, nothing said of Heal Block.

Tests: `tests/battle/liquid_ooze_test.gd::test_leech_seed_s_drain_hurts_its_drainer_too`,
`tests/battle/liquid_ooze_test.gd::test_under_heal_block_it_still_hurts_unsaid`

Why: Better than the reference: Leech Seed's drain is soured too, as the
main games; the reference's needs a move, so the seed's drainer gets its
HP. Bulbapedia and Poképédia list Leech Seed.

### RCT-073 Liquid Ooze spares a drainer with Magic Guard, which gets nothing back either

- **Given** a Plainmon with Magic Guard at 1 HP using Giga Drain on
  Liquid Ooze, **when** it hits, **then** no banner, no words, its HP as
  before.

Tests: `tests/battle/liquid_ooze_test.gd::test_a_drainer_with_magic_guard_neither_loses_nor_gets_hp`

Why: Better than the reference: all three wikis say Magic Guard takes
damage only from attacks; the reference's hurts it.

### RCT-074 Rough Skin and Iron Barbs take 1/8 of its HP from a contact move's user, after the blow

As the reference's: each blow of a contact move on the holder: the
banner, the user's HP, then "{pokemon} was hurt!", at least 1 HP, before
it may faint; a holder knocked out by the blow too.
Not a move making no contact.

- **Given** Rough Skin, or Iron Barbs, **when** a Plainmon's Jab hits it,
  **then** the holder's HP, the banner, the user's HP, "was hurt!", 1/8
  of its HP lost.
- **Given** a wild Plainmon of 7 HP, **when** its Jab hits Rough Skin,
  **then** the wild line, 1 HP lost.
- **Given** the user at 1 HP, **when** its Jab hits, **then** the words,
  then it faints; the holder knocked out by the Jab, still 1/8 lost.
- **Given** Tackle, or the holder's own Jab, **when** it hits, **then**
  nothing.

Tests: `tests/battle/rough_skin_test.gd::test_a_contact_move_s_user_loses_an_eighth_after_the_banner`,
`tests/battle/rough_skin_test.gd::test_a_wild_user_s_line_is_the_wild_one_at_least_one_hp`,
`tests/battle/rough_skin_test.gd::test_it_may_knock_the_user_out_and_works_from_a_holder_knocked_out`,
`tests/battle/rough_skin_test.gd::test_no_contact_its_holder_s_own_blow_or_a_user_with_magic_guard_nothing`

### RCT-075 Rough Skin and Iron Barbs spare a user with Magic Guard

As Rocky Helmet.

- **Given** a Plainmon with Magic Guard, **when** its Jab hits Rough
  Skin, **then** no banner, no words, its HP as before.

Tests: `tests/battle/rough_skin_test.gd::test_no_contact_its_holder_s_own_blow_or_a_user_with_magic_guard_nothing`

Why: Better than the reference: all three wikis say Magic Guard takes
damage only from attacks; the reference's hurts it.

### RCT-076 Emergency Exit and Wimp Out make a trainer's holder leave once a move brought it to half its HP

As the reference: once the action is over, its banner, then it leaves,
its trainer choosing who comes (the player asked); its move still to
come is lost. The blows of one move count together, the ability asked
after the last. Once in a battle. Not when it has no one to come or
rampages.

Damage that is no move's counts too (RCT-080, RCT-081).

- **Given** a trainer's holder just above half its HP, **when** Tackle
  brings it to half or less, **then** its HP, its banner, another of the
  trainer's comes, its Growl not used.
- **Given** the player's holder, **when** the same, **then** the player
  is asked who comes, the holder's move not used.
- **Given** Double Kick, **when** its blows bring it there, **then** one
  banner, after "Hit 2 times!".
- **Given** the trainer's last, or the holder in its rampage, **when** it
  is brought to half, **then** nothing.
- **Given** the holder knocked out by Double Kick's second blow after a
  first leaving it above half, **when** it comes back at half, **then**
  nothing; **when** it comes back whole, **then** brought to half by
  the next turn's Double Kick, it leaves.
- **Given** the holder back on the field after leaving, **when** it is
  brought to half again, **then** nothing.

Tests: `tests/battle/emergency_exit_test.gd::test_a_trainer_s_holder_brought_to_half_leaves_its_move_lost`,
`tests/battle/emergency_exit_test.gd::test_the_player_s_holder_brought_to_half_leaves_the_player_choosing`,
`tests/battle/emergency_exit_test.gd::test_a_multi_hit_move_counts_its_blows_together_asked_after_the_last`,
`tests/battle/emergency_exit_test.gd::test_no_one_to_come_or_a_rampage_keeps_it_in`,
`tests/battle/emergency_exit_test.gd::test_once_in_a_battle`,
`tests/battle/emergency_exit_test.gd::test_knocked_out_by_a_later_blow_brought_back_at_half_it_stays`,
`tests/battle/emergency_exit_test.gd::test_knocked_out_by_a_later_blow_brought_back_whole_it_leaves_once_brought_to_half`

### RCT-077 Emergency Exit's wild holder flees, the battle over; the player's own too

As the reference: in a wild battle, its banner, "{pokemon} fled from
battle!", the battle over: `foe_fled` for a wild holder, `fled` for the
player's own. Not once the battle is already over.

- **Given** a wild holder brought to half, **when** the action is over,
  **then** its banner, "The wild … fled from battle!", `foe_fled`.
- **Given** the player's holder in a wild battle, **then** "fled from
  battle!", `fled`.
- **Given** the player's last knocked out by its own recoil as it brings
  the holder to half, **then** no banner, the battle `lost`.

Tests: `tests/battle/emergency_exit_test.gd::test_a_wild_holder_flees_and_the_battle_is_over`,
`tests/battle/emergency_exit_test.gd::test_a_battle_already_over_is_not_fled`

### RCT-078 Emergency Exit is not asked out of reach, with an Eject Button, for Dragon Tail, or against Sheer Force

As the reference: not for a blow on a holder out of reach (Dig), nor on a
holder with an Eject Button (it leaves by the button, if it does), nor
for Dragon Tail's blow, even one that drags no one out (Ingrain), nor
Sky Drop's (MOV-195), nor when the user's Sheer Force took its move's
added effects off.

- **Given** the holder in Dig, **when** Earthquake brings it to half,
  **then** nothing.
- **Given** an Eject Button, **when** it is brought to half, **then** the
  button's banner only; a wild holder alone does not flee.
- **Given** Dragon Tail, **when** it brings the holder to half, **then**
  dragged out, no banner; rooted, **then** nothing.
- **Given** Sheer Force and Ember, **then** nothing; Sheer Force and
  Tackle, or Ember alone, **then** it leaves.

Tests: `tests/battle/emergency_exit_test.gd::test_out_of_reach_it_stays`,
`tests/battle/emergency_exit_test.gd::test_an_eject_button_or_dragon_tail_makes_it_leave_their_way_only`,
`tests/battle/emergency_exit_test.gd::test_a_wild_holder_with_an_eject_button_does_not_flee`,
`tests/battle/emergency_exit_test.gd::test_dragon_tail_s_blow_on_a_rooted_holder_keeps_it_in`,
`tests/battle/emergency_exit_test.gd::test_sheer_force_taking_off_an_added_effect_keeps_it_in`

### RCT-079 Emergency Exit asks for a fall from above half to half or less

A holder already at half or less before the move stays; the blows of
one move are counted from its HP before the first.

- **Given** a holder at half, **when** Tackle hits it, **then** nothing;
  **when** its own Tackle lands, **then** nothing.
- **Given** a holder hit once and still above half, then set at half,
  **when** Tackle hits it, **then** nothing.
- **Given** a holder at full HP, **when** Tackle leaves it above half,
  **then** nothing.

Tests: `tests/battle/emergency_exit_test.gd::test_only_a_blow_bringing_it_from_above_half_counts`,
`tests/battle/emergency_exit_test.gd::test_not_the_holder_s_own_blow_nor_a_blow_from_half_after_an_earlier_one`

Why: Better than the reference: its test of the HP before falls through,
so any blow leaving the holder at half or less makes it leave;
Poképédia (Emergency Exit: not when already below half) and
pokemon.fandom.com (Emergency Exit, Wimp Out: when its HP "becomes" half
or less) say it takes the fall.

### RCT-080 Damage that is no move's brings Emergency Exit's holder to half too

As the reference: the weather, a status, Black Sludge, its own recoil,
its doll's cost, confusion. In the middle of an action (its own recoil,
its doll), once the action is over; at the end of the turn, once all of
its effects are done, its trainer choosing who comes with the fainted's
replacements, the turn not played again; a wild holder flees. Not from
half or less, nor out of reach (RCT-078, RCT-079).

- **Given** a trainer's holder poisoned just above half, **when** the
  poison brings it to half, **then** its banner after the poison's
  words, another of the trainer's comes, the battle goes on.
- **Given** the player's holder, **when** the same, **then** the poison's
  words once, the player asked who comes, then asked for the next turn's
  choice, the turn's count unchanged.
- **Given** a wild holder, **when** the same, **then** it flees,
  `foe_fled`.
- **Given** a poisoned holder at half, or in Dig (a wild battle: it
  does not flee), **when** the poison hurts it, **then** nothing.
- **Given** a trainer's holder of 3 HP at 2, poisoned, in a sandstorm,
  **when** the poison brings it to half and the sandstorm knocks it out,
  **then** its banner, it faints, one other of the trainer's comes.
- **Given** the holder's Double Kick on Rough Skin, **when** the first
  blow's Rough Skin brings it to half, **then** its banner after "Hit 2
  times!".
- **Given** Black Sludge on a holder that is not Poison type, **when** it
  brings it to half, **then** it leaves.
- **Given** Double-Edge's recoil or Substitute's doll, **when** it brings
  the holder to half, **then** its banner after its move, it leaves.

Tests: `tests/battle/emergency_exit_test.gd::test_a_trainer_s_holder_brought_to_half_by_poison_leaves_at_the_end_of_the_turn`,
`tests/battle/emergency_exit_test.gd::test_the_player_s_holder_leaving_at_the_end_of_the_turn_plays_it_once`,
`tests/battle/emergency_exit_test.gd::test_a_wild_holder_brought_to_half_by_poison_flees`,
`tests/battle/emergency_exit_test.gd::test_poison_from_half_or_out_of_reach_keeps_it_in`,
`tests/battle/emergency_exit_test.gd::test_black_sludge_after_the_abilities_makes_it_leave_too`,
`tests/battle/emergency_exit_test.gd::test_its_own_recoil_or_doll_makes_it_leave_after_its_move`,
`tests/battle/emergency_exit_test.gd::test_poison_then_a_sandstorm_knocking_it_out_brings_one_other`,
`tests/battle/emergency_exit_test.gd::test_rough_skin_s_damage_on_it_waits_for_its_move_s_last_blow`

### RCT-081 Spikes bringing Emergency Exit's holder to half as it comes in make it leave at once

As the reference: its banner as it comes in, then it leaves, its trainer
choosing who comes; a turn still being played goes on after.

- **Given** the player switching to a holder just above half on three
  layers of Spikes, **when** it comes in, **then** its banner, the player
  asked who comes; another such holder chosen, its banner, the player
  asked again before the foe's move; then the foe's move used.
- **Given** the same holder coming in for a fainted one, **when** it
  comes in, **then** its banner, the player asked again, the turn not
  played again, then asked for the next turn's choice.
- **Given** a trainer's two holders on Spikes after its first is knocked
  out, **when** they come in, **then** both banners, one of them on the
  field, the battle going on; **when** the player, asked to switch
  before they come, says no, **then** the same at once.

Tests: `tests/battle/emergency_exit_test.gd::test_spikes_bringing_it_to_half_as_it_comes_in_make_it_leave_at_once`,
`tests/battle/emergency_exit_test.gd::test_a_trainer_s_holder_coming_in_on_spikes_leaves_and_another_comes`,
`tests/battle/emergency_exit_test.gd::test_a_trainer_s_holder_coming_in_on_spikes_as_the_player_says_no_leaves_at_once`

### RCT-020 Shield Dust keeps off a damaging move's added effects, a status or a stage, but confusion

Its banner only; not against a mold breaker.

- **Given** Shield Dust, **when** Bite would make it flinch, **then** its
  banner, and no flinch; Thunder Wave paralyses it.

Tests: `tests/battle/abilities_first_test.gd::test_shield_dust_keeps_off_a_damaging_move_s_added_effects_but_confusion`

### RCT-021 Corrosion poisons Poison and Steel types, but not one with a status already

- **Given** Corrosion, **when** it poisons a Steel type, **then** it is
  poisoned; a burnt one, not.

Tests: `tests/battle/abilities_guards_test.gd::test_corrosion_poisons_poison_and_steel_types_but_not_one_with_a_status`

Why: the reference replaces the status it has.

### RCT-022 Early Bird sleeps half as long

- **Given** a sleep drawn to 5 turns, **when** Early Bird falls asleep,
  **then** 2 turns.

Tests: `tests/battle/abilities_guards_test.gd::test_early_bird_sleeps_half_as_long`

## Stat drops kept off or turned

### RCT-023 Clear Body keeps its stats from being lowered by another, or by no one

Intimidate too; not its own drops, nor a mold breaker's. "… stats were
not lowered!".

- **Given** Clear Body, **when** the foe's Growl is used, **then** its
  banner and "The wild …'s stats were not lowered!".

Tests: `tests/battle/abilities_first_test.gd::test_clear_body_keeps_stats_from_being_lowered_by_another`

Why: the reference lets an effect with no launcher (Sticky Web) through.

### RCT-024 Hyper Cutter keeps its Attack, Keen Eye its accuracy, from another's drops

"…'s Attack was not lowered!", "…'s accuracy was not lowered!"; not with
no launcher, its own, nor a mold breaker's.

- **Given** Keen Eye, **when** Sand Attack is used on it, **then** its
  banner and "The wild …'s accuracy was not lowered!".

Tests: `tests/battle/abilities_guards_test.gd::test_hyper_cutter_keeps_its_attack`,
`tests/battle/abilities_hooks_test.gd::test_keen_eye_keeps_its_accuracy_and_ignores_the_target_s_evasion`

### RCT-025 Contrary turns every change of its Pokémon's stages, its own moves' too, its banner each time

Not a mold breaker's.

- **Given** Contrary, **when** its Attack is lowered by one, **then** its
  banner and "…'s Attack rose!".

Tests: `tests/battle/abilities_stages_test.gd::test_contrary_turns_every_change_of_its_stages`

### RCT-026 Contrary turns a change before its bounds and the guards

- **Given** Contrary at Attack −6, **when** it is lowered, **then** −5.
- **Given** Contrary under Mist, **when** its Speed is lowered, **then**
  +1.

Tests: `tests/battle/abilities_stages_test.gd::test_contrary_turns_before_the_bounds_and_the_preventions`

Why: the reference tests the bounds and the guards on the change as
asked, before turning it.

### RCT-027 Defiant raises the Attack by two each time a foe or no one lowers a stage

Not its own drop, an ally's, nor one kept off; at +6, its banner and
"won't go any higher!".

- **Given** Defiant, **when** a foe lowers its Defense, **then** the fall,
  its banner and "The wild …'s Attack rose sharply!".

Tests: `tests/battle/abilities_stages_test.gd::test_defiant_raises_its_attack_when_a_foe_lowers_a_stage`

## Other guards

### RCT-028 Sturdy keeps one-hit KO moves off

Its banner and "It doesn't affect …"; not against a mold breaker.

- **Given** Sturdy, **when** Guillotine is used, **then** it stands.

Tests: `tests/battle/abilities_hooks_test.gd::test_sturdy_keeps_one_hit_ko_moves_off`

### RCT-029 Sturdy leaves 1 HP to a blow that would knock it out from full HP

After the HP: its banner and "… endured the hit!". Not from below full,
nor against a mold breaker.

- **Given** a Sturdy at full HP, **when** a blow would knock it out,
  **then** 1 HP, its banner, "The wild … endured the hit!".

Tests: `tests/battle/abilities_hooks_test.gd::test_sturdy_leaves_1_hp_from_full_its_words_after_the_hp`

### RCT-030 Shell Armor and Battle Armor keep critical hits off, none drawn, the always-critical moves' too

Not against a mold breaker.

- **Given** every hit critical, **when** Tackle hits Shell Armor, **then**
  no critical hit, and nothing drawn.

Tests: `tests/battle/abilities_hooks_test.gd::test_shell_armor_keeps_critical_hits_off_and_draws_none`

### RCT-031 Damp keeps Explosion from going off while a Pokémon with it is on the field

"But it failed!", no banner; the user's own Damp too. Not a fainted one
or one off the field; a mold breaker's goes off.

- **Given** a foe with Damp, **when** Explosion is used, **then** "But it
  failed!", and no one is hurt.

Tests: `tests/battle/abilities_guards_test.gd::test_damp_keeps_explosion_from_going_off`,
`tests/battle/abilities_guards_test.gd::test_damp_of_one_off_the_field_does_nothing`

### RCT-032 Magic Guard takes no damage from poison, a burn or Wrap

Bad poison still counts on; a burn still halves its blows.

- **Given** a poisoned Magic Guard, **when** the turn ends, **then** no HP
  lost, nothing said.

Tests: `tests/battle/abilities_stages_test.gd::test_magic_guard_takes_no_damage_from_statuses_or_wrap`

### RCT-033 Magic Guard takes no recoil, no crash and no Spiky Shield

- **Given** Magic Guard's Jump Kick on a Ghost, **when** it is used,
  **then** no crash; without it, "kept going and crashed!".

Tests: `tests/battle/abilities_stages_test.gd::test_magic_guard_takes_no_recoil_crash_nor_spikes`,
`tests/battle/abilities_stages_test.gd::test_magic_guard_crashes_without_it`

Why: the reference lets the recoil, the crash and Spiky Shield through;
the engine keeps them off, as the main games.

### RCT-034 Long Reach's moves make no contact

Poison Point, Effect Spore, Gooey and Spiky Shield don't answer them.

- **Given** Long Reach's Scratch on Poison Point, **when** it hits twenty
  times, **then** never poisoned.

Tests: `tests/battle/abilities_power_test.gd::test_long_reach_makes_no_contact`,
`tests/battle/abilities_power_test.gd::test_long_reach_is_not_hurt_by_spiky_shield`,
`tests/battle/abilities_blows_test.gd::test_gooey_slows_a_contact_move_s_user`

### RCT-035 Arena Trap keeps a foe on the ground from running away or switching out, and the player chooses again

Its banner and "… can't escape!". A Flying type, a Ghost or Run Away
gets away; it holds only while its Pokémon is on the field and standing.

- **Given** a wild foe with Arena Trap, **when** the player chooses Run,
  **then** its banner and "… can't escape!", and the battle goes on.

Tests: `tests/battle/abilities_stages_test.gd::test_arena_trap_keeps_a_foe_on_the_ground_from_leaving`,
`tests/battle/abilities_stages_test.gd::test_arena_trap_lets_one_in_the_air_or_a_ghost_go`,
`tests/battle/abilities_stages_test.gd::test_arena_trap_holds_only_a_foe_while_on_the_field`

Why: the reference lets the player run away, and never says its line.

### RCT-036 A foe bound or held keeps the player free

- **Given** the foe bound by the player's Wrap, **when** the player
  chooses Run, **then** no "can't escape!".

Tests: `tests/battle/abilities_stages_test.gd::test_a_foe_bound_or_held_doesn_t_hold_the_player`

### RCT-037 Run Away always gets away from a wild battle, even held, drawing nothing

Its banner and "… fled from battle!"; the tries untouched.

- **Given** Run Away held by Mean Look, **when** the player chooses Run,
  **then** "… fled from battle!" and the battle ends `fled`.

Tests: `tests/battle/abilities_hooks_test.gd::test_run_away_always_gets_away_drawing_nothing`

### RCT-038 Run Away can't run from a trainer, nor from a battle with no running

See TRN-004.

### RCT-065 Telepathy keeps an ally's damaging move off, its banner said; not a status move, nor a mold breaker's

"{pokemon} avoids attacks by its ally Pokémon!"; a foe's move still
reaches it.

- **Given** Telepathy beside an ally using a move on every other
  Pokémon, **when** it is used, **then** the banner, the line, and no HP
  lost; the foes are hit.

Tests: `tests/battle/double_pledges_test.gd::test_telepathy_avoids_an_ally_s_damaging_move_not_a_foe_s`,
`tests/battle/double_pledges_test.gd::test_telepathy_lets_a_status_move_and_a_mold_breaker_s_through`,
`tests/studio/double_words_test.gd::test_the_pledges_and_telepathy_say_studio_s_lines`

Why: better than the reference: it kept only the damage off, its added
effect still coming.

## After a blow

### RCT-039 Stamina raises the Defense by one after each damaging move of another

After the HP; not a status move; nothing at +6.

- **Given** Stamina, **when** Tackle hits it, **then** the HP, its banner
  and "The wild …'s Defense rose!".

Tests: `tests/battle/abilities_after_blow_test.gd::test_stamina_gains_defense_after_each_blow`

### RCT-040 Weak Armor trades a stage of Defense for one of Speed after another's physical move

- **Given** Weak Armor, **when** Tackle hits it, **then** Defense −1, then
  Speed +1; Swift, nothing.

Tests: `tests/battle/abilities_after_blow_test.gd::test_weak_armor_trades_defense_for_speed_after_a_physical_blow`

### RCT-041 Rattled raises the Speed by one after a Ghost, Dark or Bug move, and when Intimidate lowers its Attack

Not when its Attack doesn't fall.

- **Given** Rattled against Intimidate, **when** the battle starts,
  **then** its Attack fell, its banner, its Speed rose.

Tests: `tests/battle/abilities_after_blow_test.gd::test_rattled_gains_speed_from_ghost_dark_and_bug_blows`,
`tests/battle/abilities_after_blow_test.gd::test_rattled_gains_speed_when_intimidate_lowers_its_attack`

### RCT-042 Static paralyses and Flame Body burns a contact move's user three times in ten

Drawn only when it could have that status.

- **Given** Static, **when** Scratch hits it on a draw of 29 of 100,
  **then** its user is paralysed; a Fire type is never drawn for a burn.

Tests: `tests/battle/abilities_blows_test.gd::test_static_and_flame_body_give_their_status_three_times_in_ten`

### RCT-043 Poison Point poisons a contact move's user three times in ten, drawn only when it could be poisoned

- **Given** Poison Point, **when** Scratch hits it on a draw under 30,
  **then** its banner and "… was poisoned!"; Tackle, nothing drawn.

Tests: `tests/battle/abilities_after_blow_test.gd::test_poison_point_poisons_a_contact_blow_s_user_three_times_in_ten`

### RCT-044 Effect Spore gives a contact move's user poison, sleep or paralysis, on 0, 1 or 2 of ten

Not drawn against a Grass type, Overcoat or Safety Goggles; drawn but
not had, nothing said.

- **Given** Effect Spore, **when** Scratch hits it on a 1, **then** its
  user falls asleep.

Tests: `tests/battle/abilities_after_blow_test.gd::test_effect_spore_gives_a_contact_blow_s_user_a_status_three_times_in_ten`,
`tests/battle/abilities_after_blow_test.gd::test_effect_spore_spares_some_and_draws_nothing_then`

### RCT-045 Poison Touch poisons its contact move's target three times in ten, and says so only when it did

Its banner, the poison, then "It poisoned the wild …!"; refused by the
target's Immunity, the refusal only.

- **Given** Poison Touch's Scratch against Immunity, **when** the draw
  works, **then** both banners and "… cannot be poisoned!".

Tests: `tests/battle/abilities_blows_test.gd::test_poison_touch_poisons_the_target_of_its_contact_moves`

Why: the reference says "It poisoned …!" after a refusal too.

### RCT-046 Synchronize gives poison, bad poison, paralysis or a burn back to the one that gave it

"It is completely synchronized with …!", then the status or its refusal.
Not sleep, nor one given by no one or by itself.

- **Given** a foe badly poisoned by the player's Pokémon, **when** it
  has Synchronize, **then** the player's Pokémon is badly poisoned.

Tests: `tests/battle/abilities_blows_test.gd::test_synchronize_gives_its_status_back`

### RCT-047 Gooey lowers a contact move's user's Speed by one

Nothing, unsaid, when that Speed couldn't fall (ABL-148).

- **Given** Gooey, **when** Scratch hits it, **then** its banner and
  "…'s Speed fell!".

Tests: `tests/battle/abilities_blows_test.gd::test_gooey_slows_a_contact_move_s_user`

### RCT-048 Water Compaction raises the Defense by two after a Water move

- **Given** Water Compaction, **when** Water Gun hits it, **then** its
  banner and "The wild …'s Defense rose sharply!".

Tests: `tests/battle/abilities_blows_test.gd::test_water_compaction_hardens_after_a_water_move`

### RCT-049 Anger Point raises the Attack to +6 after a critical hit

From −6 too; nothing at +6.

- **Given** Anger Point, **when** a critical hit lands on it, **then** its
  banner and "The wild …'s Attack rose drastically!".

Tests: `tests/battle/abilities_blows_test.gd::test_anger_point_maxes_its_attack_on_a_critical_hit`,
`tests/battle/abilities_blows_test.gd::test_a_critical_hit_in_a_turn_angers_it`

### RCT-050 Steadfast raises the Speed by one as its Pokémon flinches

- **Given** Steadfast, **when** Astonish makes it flinch, **then** its
  banner and its Speed rose, then "flinched and couldn't move!".

Tests: `tests/battle/abilities_after_blow_test.gd::test_steadfast_gains_speed_as_it_flinches`

### RCT-051 Moxie raises the Attack, Grim Neigh the Special Attack, when its move knocks a foe out and the battle goes on

After the faint; not on the last blow, at +6, or for another's. An egg
left is no reason to go on. A faint by Fell Stinger waits for its
Attack +3 (MOV-233), as the reference's.

- **Given** Moxie against a trainer's two Pokémon, **when** it knocks the
  first out, **then** its banner and Attack +1.

Tests: `tests/battle/abilities_after_blow_test.gd::test_moxie_gains_attack_making_a_foe_faint_while_the_battle_goes_on`,
`tests/battle/abilities_after_blow_test.gd::test_moxie_gains_nothing_on_the_last_blow_at_6_or_for_another`,
`tests/battle/abilities_after_blow_test.gd::test_an_egg_doesn_t_let_a_battle_go_on`,
`tests/battle/stat_and_type_quirks_test.gd::test_fell_stinger_raises_attack_before_moxie_does`

### RCT-052 Cursed Body disables the move that hit its Pokémon three times in ten

Its banner and "…'s Tackle was disabled!". Any move that hit, whether it
made contact or not. Nothing drawn when it can't disable: its own move,
Struggle, a move already disabled, a user knocked out.

- **Given** Cursed Body, **when** Tackle hits it on a draw under 30,
  **then** Tackle is disabled.
- **Given** Cursed Body, **when** Water Gun, no contact, hits it,
  **then** Water Gun can be disabled.

Tests: `tests/battle/held_items_choice_test.gd::test_cursed_body_disables_the_move_that_hit_three_times_in_ten`,
`tests/battle/held_items_choice_test.gd::test_cursed_body_draws_nothing_when_it_cannot_disable`,
`tests/battle/held_items_choice_test.gd::test_cursed_body_disables_a_move_that_made_no_contact_as_the_main_games`

Why: Better than the reference: it disables a move that made no contact
too, as the main games; the reference's acts only on a move that made
contact. Bulbapedia, Poképédia and the Pokémon fandom wiki all say any
damaging move.

## Items taken or kept

### RCT-053 An item changed in battle is told to its holder's effects and to its launcher's once

- **Given** a foe giving the player's Pokémon Leftovers, **when** it
  changes, **then** both are told once.

Tests: `tests/battle/abilities_item_change_test.gd::test_change_item_tells_the_holder_s_effects_and_the_launcher_s_once`

### RCT-054 An item the player's Pokémon takes from a wild one is kept; any other goes back after the battle

- **Given** the player's Pokémon taking a trainer's Leftovers, **when**
  the battle ends, **then** they go back.

Tests: `tests/battle/abilities_item_change_test.gd::test_steal_keeps_the_player_s_take_from_a_wild_one_only`

### RCT-055 Sticky Hold keeps its item from any other, unless a mold breaker's

Thief and Pluck take nothing; another's Trick fails; its own Trick gives
it away.

- **Given** Sticky Hold holding Leftovers, **when** Thief hits it,
  **then** nothing stolen; a mold breaker's Thief steals it.

Tests: `tests/battle/abilities_item_change_test.gd::test_sticky_hold_keeps_its_item_from_another_unless_it_breaks_the_mold`,
`tests/battle/abilities_item_change_test.gd::test_thief_and_pluck_take_nothing_from_sticky_hold`,
`tests/battle/abilities_item_change_test.gd::test_a_sticky_hold_user_tricks_its_own_item_away_not_a_holder_s`

### RCT-056 Pickpocket takes the item of a contact move's user, holding nothing

Its banner and "It stole the wild …'s Leftovers!" by the user's side; a
foe's Pickpocket gives the player's item back after the battle.

- **Given** the player's Pickpocket hit by a wild foe's Jab, **when** the
  foe holds Leftovers, **then** the player's Pokémon keeps them.

Tests: `tests/battle/abilities_item_change_test.gd::test_pickpocket_takes_the_item_of_a_contact_move_s_user`,
`tests/battle/abilities_item_change_test.gd::test_a_foe_s_pickpocket_takes_the_player_s_item_back_after`

### RCT-057 Pickpocket takes nothing but after contact, from a user standing, once a move

Not holding an item, nor from Sticky Hold, nor when the user's Sheer
Force took the move's added effect off; a multi-hit move once.

- **Given** Pickpocket, **when** Tackle hits it, **then** nothing taken.

Tests: `tests/battle/abilities_item_change_test.gd::test_pickpocket_takes_nothing_but_after_contact_and_holding_nothing`,
`tests/battle/abilities_item_change_test.gd::test_pickpocket_takes_nothing_from_a_user_knocked_out`,
`tests/battle/abilities_item_change_test.gd::test_pickpocket_takes_once_from_a_move_hitting_many_times`,
`tests/battle/abilities_item_change_test.gd::test_only_the_holder_s_own_blows_count`

### RCT-058 Magician takes the item of the one its move hit, holding nothing, once a move

Its banner and Thief's words.

- **Given** Magician's Tackle on a foe holding Leftovers, **when** it
  hits, **then** its banner and "… stole the wild …'s Leftovers!".

Tests: `tests/battle/abilities_item_change_test.gd::test_magician_takes_the_item_of_the_one_its_move_hit`,
`tests/battle/abilities_item_change_test.gd::test_magician_takes_once_from_a_move_hitting_many_times`

### RCT-059 Magician takes nothing holding an item, from Sticky Hold, knocked out, or from a blow not its own

- **Given** Magician holding a Rocky Helmet, **when** its Tackle hits a
  Leftovers holder, **then** nothing taken.

Tests: `tests/battle/abilities_item_change_test.gd::test_magician_takes_nothing_holding_one_or_from_sticky_hold`,
`tests/battle/abilities_item_change_test.gd::test_magician_takes_nothing_knocked_out`,
`tests/battle/abilities_item_change_test.gd::test_only_the_holder_s_own_blows_count`

### RCT-060 Magician takes nothing its recoil would knock it out for, nor a Sticky Barb by contact, nor a Rocky Helmet that would knock it out

- **Given** Magician at 13 HP, **when** its Double-Edge deals 39, **then**
  nothing taken; at 14, taken.

Tests: `tests/battle/abilities_item_change_test.gd::test_magician_takes_nothing_its_recoil_would_cost_it_everything_for`,
`tests/battle/abilities_item_change_test.gd::test_magician_s_contact_spares_a_sticky_barb_and_a_rocky_helmet_that_would_knock_it_out`

### RCT-061 A faster Magician takes the item, then the Pickpocket it hit takes it back

The effects by raw Speed; a faster Pickpocket, still holding its item,
does nothing.

- **Given** a faster Magician's Jab on a Pickpocket holding Leftovers,
  **when** it hits, **then** taken, then "It stole …!" back.

Tests: `tests/battle/abilities_item_change_test.gd::test_magician_then_pickpocket_take_the_item_back_and_forth_by_speed`

### RCT-062 Unburden doubles the Speed once its own item is taken or used up

Its banner after the theft, or after a Focus Sash's words; the turn's
order reads it.

- **Given** Unburden's Leftovers stolen by Thief, **when** the next turn
  is played, **then** it acts first.

Tests: `tests/battle/abilities_item_change_test.gd::test_unburden_doubles_speed_once_its_item_is_taken`,
`tests/battle/held_items_blow_test.gd::test_unburden_tells_the_sash_used_up_after_its_words`

### RCT-063 Unburden acts after Trick, or Pluck, and no more once given an item

A swap leaves it holding one: nothing. Taking another's item is no
reason.

- **Given** Unburden tricking its Leftovers away, **when** it gets them
  back, **then** its Speed as before.

Tests: `tests/battle/abilities_item_change_test.gd::test_unburden_after_trick_or_pluck_and_no_more_given_an_item`,
`tests/battle/abilities_item_change_test.gd::test_unburden_holder_taking_another_s_item_is_not_boosted`

### RCT-064 Unburden ends as its Pokémon leaves the field

- **Given** Unburden boosted, **when** its Pokémon is switched out,
  **then** no more.

Tests: `tests/battle/abilities_item_change_test.gd::test_unburden_ends_as_its_holder_leaves_the_field`
