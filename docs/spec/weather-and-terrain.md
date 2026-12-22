# Weather and terrain

This page states what the weather and the terrains do in battle today, and
why where they differ from the reference: the weather a battle starts in,
rain and sun on damage, a sandstorm and hail, snow, Air Lock, the abilities that
bring a weather, the primal weathers, the moves that read it, who is on the ground, the four
terrains and Aurora Veil. The moves that start a weather or a terrain are
on [Moves](moves.md); the weather shown on the map is on
[Time and weather](time-and-weather.md). How to use them: the wiki's
[Add weather](../wiki/Add-weather.md),
[Write an ability or item effect](../wiki/Write-an-ability-or-item-effect.md)
and [Tune battles](../wiki/Tune-battles.md).

## The weather a battle starts in

### WTR-001 A battle on a map outside starts in the weather shown there, unsaid, for the whole battle

Rain, harsh sunlight, a sandstorm, hail, snow (WTR-044) or fog
(WTR-036), by the
weather's category; none, no weather; a map inside, none, unless the
weather is drawn inside too (the `weather` config's `outside_only` off,
TIM-034). A weather already set on the battle stays. Whatever the battle's weather becomes, the map's is
the same after.

- **Given** a map outside in the rain, **when** a wild battle is played,
  **then** it starts in the rain, "It started to rain!" is never said,
  and the rain never ends.
- **Given** a map in the rain, **when** Sunny Day is used in its battle,
  **then** the map is still in the rain after.
- **Given** a map inside in the rain, **when** a battle is played,
  **then** it starts in no weather; with `outside_only` off, in the rain.

Tests: `tests/battle/weather_at_work_test.gd::test_play_takes_the_weather_shown_on_a_map_outside_or_inside_if_drawn_there`,
`tests/battle/weather_at_work_test.gd::test_the_setup_s_weather_is_on_for_the_whole_battle_unsaid`,
`tests/battle/battle_banner_test.gd::test_a_battle_played_on_a_map_in_the_rain_starts_in_the_rain_unsaid`

Why: the reference sets the map back to its zone's forced weather, or
none, once a battle is over, so a rain the map was in may stop. The
engine leaves the map's weather alone. The reference's battles take the
map's weather inside too, as its maps draw it there; the engine's battle
weather follows where its weather is drawn.

## Rain and sun

### WTR-002 Rain strengthens Water moves by half and halves Fire ones; harsh sunlight the other way round

Other moves keep their damage; hail changes none.

- **Given** rain, **when** Water Gun, Ember and Tackle hit, **then** Water
  Gun deals more, Ember less, Tackle the same.

Tests: `tests/battle/abilities_items_test.gd::test_rain_strengthens_water_and_weakens_fire_the_sun_the_other_way_round`

## Sandstorm and hail

### WTR-003 A sandstorm or hail rages at the end of the turn, then hurts each Pokémon it can a sixteenth of its max HP, each said

At least 1; a Pokémon it knocks out can end the battle. By place, the
player's side first, as the reference's.

- **Given** a sandstorm, **when** the turn ends, **then** "The sandstorm
  is raging.", then "… is buffeted by the sandstorm!" and its HP for each
  side.
- **Given** the foe at 1 HP in a sandstorm, **when** the turn ends,
  **then** it faints and the battle is over.

Tests: `tests/battle/weather_at_work_test.gd::test_a_sandstorm_rages_then_hurts_each_it_can_a_16th_with_its_words`,
`tests/battle/weather_at_work_test.gd::test_a_sandstorm_hurts_at_least_1_and_can_end_the_battle`,
`tests/battle/weather_at_work_test.gd::test_hail_spares_ice_types_and_its_abilities_but_not_rock`,
`tests/battle/move_mechanics_test.gd::test_a_sandstorm_hurts_by_place_the_player_s_side_first`

Why: the reference has the "buffeted" lines and never says them. Its order
by place is kept: Bulbapedia's and Poképédia's pages on the weather give
no order for these blows.

### WTR-004 A sandstorm spares Rock, Ground and Steel types, five abilities, the Safety Goggles and a Pokémon out of reach

Magic Guard, Sand Veil, Sand Rush, Sand Force and Overcoat.

- **Given** a Steel type, or a Pokémon holding the Safety Goggles, in a
  sandstorm, **when** the turn ends, **then** its HP stays full.

Tests: `tests/battle/weather_at_work_test.gd::test_a_sandstorm_spares_rock_ground_steel_its_abilities_goggles_and_out_of_reach`

### WTR-005 Hail spares Ice types, four abilities and the Safety Goggles, not a Rock type

Magic Guard, Ice Body, Snow Cloak and Overcoat. A Pokémon out of reach
(Dig, Dive) is spared too.

- **Given** a Rock type in hail, **when** the turn ends, **then** it is
  hurt; an Ice type, not; one out of reach, not.

Tests: `tests/battle/weather_at_work_test.gd::test_hail_spares_ice_types_and_its_abilities_but_not_rock`

### WTR-006 A sandstorm or hail rages at each end of turn but its last, which says only its end; rain and sun never do

Nothing rages once the battle is over.

- **Given** a sandstorm at its last turn, **when** the turn ends, **then**
  "The sandstorm subsided.", no raging, no one hurt.

Tests: `tests/battle/weather_at_work_test.gd::test_rain_and_sun_hurt_no_one_and_the_last_turn_says_only_its_end`,
`tests/battle/procedure_weather_test.gd::test_a_sandstorm_or_hail_rages_at_each_end_of_turn_but_its_last`,
`tests/battle/procedure_weather_test.gd::test_the_rain_or_the_sun_never_rages`,
`tests/battle/procedure_weather_test.gd::test_nothing_rages_once_the_battle_is_over`

### WTR-007 In a sandstorm, a Rock type's Special Defense is raised by half against special moves

A physical move deals as much; hail raises nothing.

- **Given** a Rock foe, **when** a sandstorm starts, **then** Water Gun
  deals less to it, Tackle as much.

Tests: `tests/battle/weather_at_work_test.gd::test_a_sandstorm_makes_a_rock_type_s_special_defense_1_5`

## Snow

### WTR-044 Snow is a weather apart from hail, on the map and in battle

A map's weather of the `snow` category gives its battles snow; one of the
`hail` category, hail, however it is drawn. In battle, one takes the
other's place as any two weathers.

- **Given** a map outside in a weather of the `snow` category, **when** its
  battle's weather is read, **then** `snow`; of the `hail` category,
  `hail`.
- **Given** hail, **when** Snowscape is used, **then** "It started to
  snow!"; then Hail, "It started to hail!".

Tests: `tests/battle/snow_test.gd::test_a_map_of_the_snow_category_gives_snow_one_of_hail_still_hail`,
`tests/battle/snow_test.gd::test_snow_and_hail_take_each_other_s_place`

Why: a Studio project's snow is the reference's hail, and stays so: a
game wanting snow gives its weather the `snow` category.

### WTR-045 Snow hurts no one and raises an Ice type's Defense by half

The defense the blow meets counts, not the move's category; its Special
Defense is left as it is. Each turn's end plays the `snow` row of the
`effects` animations on the first Pokémon fighting, unsaid; its last, "The
snow stopped.".

- **Given** an Ice foe, **when** it snows, **then** Tackle deals less to
  it, Water Gun as much; under Air Lock, Tackle deals as much too.
- **Given** 2 turns of snow, **when** two turns end, **then** no one is
  hurt, nothing said but its end.

Tests: `tests/battle/snow_test.gd::test_snow_raises_an_ice_type_s_defense_by_half_not_its_special_defense`,
`tests/battle/snow_test.gd::test_snow_hurts_no_one_and_says_only_its_end`

Why: the reference reads the move's category, so a special move that hits
the Defense passes the snow; the main games raise the stat (Bulbapedia
and Poképédia saying "the Defense"). It says a line at each turn's end
that its texts don't have; Bulbapedia lists words for its start and its
end alone.

### WTR-046 What reads hail reads snow too

Blizzard never misses, Aurora Veil can be raised, Weather Ball is an Ice
move of 100, Solar Beam and Solar Blade have half their power, Moonlight
heals a quarter; Slush Rush, Snow Cloak, Ice Body and Forecast are at
work; the AI raises Aurora Veil. What reads snow does not read hail
(`feels()` of `battle_field.gd`).

- **Given** snow, **when** Blizzard is aimed, **then** it cannot miss;
  Slush Rush's Speed is doubled.

Tests: `tests/battle/snow_test.gd::test_snow_is_felt_as_hail_too_hail_not_as_snow`,
`tests/battle/snow_test.gd::test_the_moves_that_read_hail_read_snow`,
`tests/battle/snow_test.gd::test_the_abilities_that_read_hail_read_snow`,
`tests/battle/snow_test.gd::test_the_ai_raises_aurora_veil_in_snow`,
`tests/battle/hp_weather_forms_test.gd::test_forecast_takes_the_weather_s_form`

## Fog

### WTR-036 Fog, the map's, lasts the battle and changes nothing but what reads any weather

As the reference: a battle on a map outside in the fog starts in it,
unsaid ("Fog crept up as thick as soup!" only when a game starts it
itself), and it never ends but by Defog (MOV-182). It hurts no one and
changes no move's accuracy. What reads any weather reads it: Moonlight,
Morning Sun and Synthesis heal a quarter, Weather Ball hits at 100, its
type still Normal.

- **Given** a battle started in the fog, **when** three turns pass,
  **then** nothing said of it, no one hurt, Thunder's chance still 70,
  and the fog still on.
- **Given** the fog, **when** Moonlight is used, **then** a quarter of
  its user's HP back; Weather Ball, Normal at 100.

Tests: `tests/battle/weather_at_work_test.gd::test_fog_lasts_the_battle_unsaid_hurting_no_one_nor_changing_accuracy`,
`tests/battle/weather_at_work_test.gd::test_in_fog_moonlight_heals_a_quarter_and_weather_ball_hits_at_100_normal`

## Air Lock and Cloud Nine

### WTR-008 Air Lock and Cloud Nine say the weather is gone as they enter, even with no weather

- **Given** a Pokémon with Air Lock, **when** the battle starts, **then**
  its banner, then "The effects of the weather disappeared.".

Tests: `tests/battle/weather_at_work_test.gd::test_air_lock_says_the_weather_is_gone_even_with_none`

### WTR-009 While Air Lock or Cloud Nine is on the field, the weather counts its turns and does nothing else

No raging, no damage, no factor on moves; Moonlight heals and Thunder
aims as with no weather. Its holder fainted, the weather is felt again.

- **Given** a sandstorm of 2 turns and a foe with Cloud Nine, **when** the
  turns are played, **then** no one is hurt and the sandstorm's end is
  said.

Tests: `tests/battle/weather_at_work_test.gd::test_under_air_lock_the_weather_counts_its_turns_and_does_nothing_else`,
`tests/battle/weather_at_work_test.gd::test_moonlight_under_air_lock_heals_as_with_no_weather`,
`tests/battle/weather_at_work_test.gd::test_thunder_and_hurricane_never_miss_in_rain_50_in_the_sun`

## The abilities that bring a weather

### WTR-010 Drizzle, Drought, Sand Stream and Snow Warning show their banner and bring their weather for 5 turns

Snow Warning brings hail, as the reference's (snow in the main games since
Generation IX).

- **Given** a foe with Drought, **when** the battle starts, **then** its
  banner, "The sunlight turned harsh!", and 5 turns of sun.

Tests: `tests/battle/weather_at_work_test.gd::test_each_weather_ability_shows_its_banner_and_brings_its_weather_5_turns`

### WTR-011 With its weather's rock, the ability's weather lasts 8 turns

- **Given** Drought and a Heat Rock held, **when** the battle starts,
  **then** 8 turns of sun.

Tests: `tests/battle/weather_at_work_test.gd::test_a_weather_ability_with_its_rock_8_turns_the_same_weather_nothing_said`

### WTR-012 On its own weather, the ability says nothing; on another, it replaces it with only the new one's words

- **Given** a battle starting in the map's rain, **when** a Pokémon with
  Drizzle enters, **then** no banner, no words, and the rain never ends.
- **Given** a battle starting in the sun, **when** it enters, **then** its
  banner and "It started to rain!", no end of the sun said.

Tests: `tests/battle/weather_at_work_test.gd::test_a_weather_ability_with_its_rock_8_turns_the_same_weather_nothing_said`

### WTR-013 Two weather abilities at the start: the slower one's weather stays

- **Given** a slower Drizzle against a faster Drought, **when** the battle
  starts, **then** it is raining.

Tests: `tests/battle/weather_at_work_test.gd::test_two_weather_abilities_the_slower_s_weather_stays`

### WTR-014 A weather ability brings its weather as its holder is switched in, and leaves it as its holder leaves

- **Given** a Pokémon with Sand Stream switched in, **when** it enters,
  **then** "A sandstorm kicked up!".
- **Given** Drizzle's holder switched out in the sun, **when** it leaves,
  **then** nothing is said and the sun stays.

Tests: `tests/battle/weather_at_work_test.gd::test_a_weather_ability_entering_after_a_switch_brings_it_too`,
`tests/battle/weather_at_work_test.gd::test_a_weather_ability_leaving_the_field_says_nothing`

## The primal weathers

Extremely harsh sunlight, heavy rain and strong winds, each brought by
its ability (Desolate Land, Primordial Sea, Delta Stream: see
[Abilities](abilities.md)), never end by turns.

### WTR-038 A primal weather refuses every other weather but another primal one

- **Given** extremely harsh sunlight, **when** Rain Dance is used,
  **then** "The extremely harsh sunlight was not lessened at all!" and
  the weather stays; the move does not fail. Heavy rain says "There is no
  relief from this heavy rain!", strong winds "The mysterious air current
  blows on regardless!".
- **Given** heavy rain, **when** a Pokémon with Drought comes in,
  **then** nothing is shown or said and the rain stays.
- **Given** extremely harsh sunlight, **when** Delta Stream comes in,
  **then** strong winds take its place, with its banner and words.
- **Given** a primal weather, **when** the AI weighs Rain Dance, **then**
  it weighs it as low as on its own weather.

Tests: `tests/battle/primal_weather_test.gd::test_a_weather_move_under_a_primal_weather_says_its_words_and_starts_nothing`,
`tests/battle/primal_weather_test.gd::test_a_weather_ability_under_a_primal_weather_does_nothing_unsaid`,
`tests/battle/primal_weather_test.gd::test_another_primal_weather_takes_its_place`,
`tests/battle/primal_weather_test.gd::test_the_ai_weighs_a_weather_move_low_under_a_primal_weather`

### WTR-039 Extremely harsh sunlight keeps Water moves off and strengthens Fire by half; heavy rain the other way round

A Water move evaporates on each target, "The Water-type attack
evaporated in the harsh sunlight!", whatever its category; in heavy rain
a Fire move "fizzled out". The weather's factor is the sun's or the
rain's for the other type.

- **Given** extremely harsh sunlight, **when** Ember hits, **then** it
  deals what it deals in harsh sunlight; Water Gun deals nothing, with
  the words; a Water status move changes no stage.

Why: Poképédia says only damaging Water moves evaporate; Bulbapedia and
the fandom are unreachable, so no two wikis settle it and the reference's
rule stays.

Tests: `tests/battle/primal_weather_test.gd::test_extremely_harsh_sunlight_keeps_water_moves_off_and_strengthens_fire`,
`tests/battle/primal_weather_test.gd::test_heavy_rain_keeps_fire_moves_off_and_strengthens_water`

### WTR-040 Strong winds take a Flying type's weaknesses off, with their words, and end with no Delta Stream on the field

A type super effective on Flying hits a Flying type's Flying normally;
once such a move (not a status one) reached a Flying target, "The
mysterious air current weakened the attack!". At an end of turn with no
Pokémon with Delta Stream on the field, they end with their words.
Extremely harsh sunlight and heavy rain have no such end.

- **Given** strong winds and an Ice move super effective on Flying,
  **when** it hits a Flying type, **then** half its damage without the
  winds, and the words; Tackle, or a target of another type, no words.

Tests: `tests/battle/primal_weather_test.gd::test_strong_winds_take_a_flying_type_s_weakness_off_with_their_words`,
`tests/battle/primal_weather_test.gd::test_strong_winds_change_only_a_super_effective_type_on_flying`,
`tests/battle/primal_weather_test.gd::test_strong_winds_end_at_an_end_of_turn_with_no_delta_stream_on_the_field`

### WTR-041 Air Lock stops a primal weather at work, not its refusal

- **Given** extremely harsh sunlight and a foe with Air Lock, **when**
  Water Gun hits, **then** it deals its damage with no weather; Rain
  Dance is still refused. Strong winds under Air Lock leave a Flying
  type's weaknesses, unsaid.

Tests: `tests/battle/primal_weather_test.gd::test_air_lock_stops_the_primal_weathers_at_work_not_their_refusal`

### WTR-042 What reads the weather counts extremely harsh sunlight as sun and heavy rain as rain

Solar Beam, Thunder, Growth, Weather Ball, Moonlight, Chlorophyll, Swift
Swim, Leaf Guard, Hydration, Rain Dish, Solar Power, Dry Skin. Strong
winds count as their own weather: Weather Ball stays Normal at power 100,
and Moonlight heals as with no weather.

- **Given** extremely harsh sunlight, **when** Chlorophyll's speed and
  Weather Ball's type are read, **then** doubled and Fire; in heavy rain,
  Swift Swim's doubled and Water.
- **Given** strong winds, **when** Moonlight heals, **then** half the
  max HP; in heavy rain a quarter, in extremely harsh sunlight two thirds.

Tests: `tests/battle/primal_weather_test.gd::test_its_readers_count_harsh_sunlight_as_sun_and_heavy_rain_as_rain`,
`tests/battle/primal_weather_test.gd::test_strong_winds_leave_weather_ball_normal_at_100_and_heal_as_no_weather`

### WTR-043 Each effect on the field is told each change of the weather felt

A weather started, ended or cleared (Defog), Air Lock or Cloud Nine
coming in, fainting or taken (Trace): every effect on the field is told
the weather now felt and the one before (`on_weather_change`), the primal
ones as what they count as; nothing when the weather felt is the same.

- **Given** a Pokémon whose ability listens, **when** extremely harsh
  sunlight starts, starts again, ends, then rain starts, **then** it is
  told sun, none, rain; then Air Lock coming in, fainting, then Cloud Nine
  taken by a foe, none, rain, none.

Tests: `tests/battle/primal_weather_test.gd::test_the_effects_on_the_field_are_told_each_change_of_the_weather_felt`

## The moves that read the weather

### WTR-015 Solar Beam and Solar Blade hit at once in harsh sunlight; in any other weather or none they charge first

- **Given** harsh sunlight, **when** Solar Beam is used, **then** the foe
  is hit the same turn.
- **Given** rain, **when** Solar Blade is used, **then** it charges first.

Tests: `tests/battle/weather_at_work_test.gd::test_solar_beam_hits_at_once_in_the_sun_and_with_half_power_in_rain_sand_hail`,
`tests/battle/weather_at_work_test.gd::test_solar_blade_charges_and_is_halved_as_solar_beam_its_half_rounded_down`

### WTR-016 Solar Beam's and Solar Blade's power is halved in rain, a sandstorm or hail, rounded down

- **Given** hail, **when** Solar Beam's power is counted, **then** 60; with
  no weather, 120.
- **Given** Solar Blade of 125, **when** its power is counted in rain, a
  sandstorm or hail, **then** 62.

Tests: `tests/battle/weather_at_work_test.gd::test_solar_beam_hits_at_once_in_the_sun_and_with_half_power_in_rain_sand_hail`,
`tests/battle/weather_at_work_test.gd::test_solar_blade_charges_and_is_halved_as_solar_beam_its_half_rounded_down`

### WTR-017 Thunder and Hurricane never miss in rain, and aim at 50 in harsh sunlight

The target's evasion still counts in the sun.

- **Given** rain, **when** Thunder is aimed, **then** it cannot miss; in
  the sun, 50 %.

Tests: `tests/battle/weather_at_work_test.gd::test_thunder_and_hurricane_never_miss_in_rain_50_in_the_sun`

### WTR-018 Blizzard never misses in hail

Rain changes nothing; another move keeps its own accuracy.

- **Given** hail, **when** Blizzard is aimed, **then** it cannot miss.

Tests: `tests/battle/weather_at_work_test.gd::test_blizzard_never_misses_in_hail`

### WTR-019 Weather Ball takes the weather's type and power 100, and the weather's factors read the type a move is played with

With no weather, it is a Normal move of 50 that does nothing to a Ghost.
The move itself is left as it is. Any move whose type changes as it is
played is counted so: a sound move of a Liquid Voice holder is Water,
strengthened by the rain.

- **Given** harsh sunlight, **when** Weather Ball hits a Grass foe,
  **then** a Fire move of 100, strengthened by the sun.
- **Given** rain, **when** Weather Ball is used, **then** it is played as
  Water, and the move stays Normal of 50 after.
- **Given** a Liquid Voice holder, **when** it uses a sound move in the
  rain, **then** about 1.5 times the damage it does with no weather.

Tests: `tests/battle/weather_at_work_test.gd::test_weather_ball_takes_the_weather_s_type_and_power_100`,
`tests/battle/abilities_traced_test.gd::test_weather_ball_is_played_with_the_weather_s_type_and_the_move_left_alone`,
`tests/battle/abilities_traced_test.gd::test_the_rain_strengthens_a_sound_move_liquid_voice_makes_water`

Why: the reference reads the move's own type for the weather's factors,
so a move played as Water by an ability is not strengthened by the rain.
The engine counts the type it is played with, as for its effectiveness.

### WTR-020 Growth raises the Attack and the Special Attack one stage, two in harsh sunlight

- **Given** harsh sunlight, **when** Growth is used, **then** both stats
  +2.

Tests: `tests/battle/weather_at_work_test.gd::test_growth_raises_two_stages_in_the_sun_one_otherwise`

## On the ground

### WTR-021 A Pokémon is on the ground unless it flies, levitates or is lifted; an Iron Ball, Ingrain, Smack Down or Gravity bring it down again

Lifted: a Flying type, Levitate, an Air Balloon, Magnet Rise,
Telekinesis. Gravity ended holds nothing.

- **Given** a Pokémon holding an Air Balloon, **when** Gravity is on the
  field, **then** it is on the ground.

Tests: `tests/battle/terrain_at_work_test.gd::test_grounded_unless_flying_levitating_or_lifted_held_down_by_what_holds_it`

### WTR-035 Ground moves hit a Flying type held on the ground

Gravity, an Iron Ball, Ingrain or Smack Down: a Ground move hits its
Flying type as a neutral one; its other type, and other moves, as the
types say.

- **Given** a Flying foe under Gravity, holding an Iron Ball, rooted or
  smacked down, **when** a Ground move's factors are counted, **then**
  its Flying type ×1, an Electric move's as before; Electric and Flying,
  ×2 then ×1.

Tests: `tests/battle/terrain_at_work_test.gd::test_ground_moves_hit_a_flying_type_held_on_the_ground_other_types_as_they_are`,
`tests/battle/terrain_at_work_test.gd::test_levitate_held_on_the_ground_is_hit_by_ground_moves`

Why: Better than the reference: as the main games; the reference also
hits a grounded Flying type ×1 with every move (its check reads "on the
ground or a Ground move"), so a Grass move hits it ×1, not ×0.5.

### WTR-022 A terrain reaches only a Pokémon on the ground and in reach

- **Given** a Pokémon that used Dig, **when** a terrain is on, **then** it
  does not reach it.

Tests: `tests/battle/terrain_at_work_test.gd::test_a_terrain_reaches_the_grounded_not_those_out_of_reach`

## The terrains

### WTR-023 Electric, Grassy and Psychic Terrain strengthen their type's moves by 30 % for a user on the ground

The factor is the `battle` config's `terrain_boost`, 1.3 (the reference's:
1.5). Other moves, or a user off the ground, unchanged.

- **Given** Electric Terrain, **when** Thunder Shock hits, **then** more
  damage; Tackle, the same.

Tests: `tests/battle/terrain_at_work_test.gd::test_each_terrain_strengthens_its_type_for_a_grounded_user_by_the_config`

Why: Better than the reference: its terrains strengthen their moves by
half; the main games, by 30 % from Generation VIII on (Bulbapedia and
Poképédia saying so with the generation; the fandom wiki silent for
Psychic Terrain, giving the earlier half with no generation for Electric
and Grassy Terrain).

### WTR-024 Misty Terrain halves Dragon moves, and Grassy Terrain Earthquake, against a target on the ground

- **Given** Grassy Terrain, **when** Earthquake hits a target on the
  ground, **then** half the damage; one with Levitate is not halved.

Tests: `tests/battle/terrain_at_work_test.gd::test_misty_halves_dragon_moves_and_grassy_earthquake_against_the_grounded`

Why: the reference reads the user, not the target, and never halves
Earthquake.

### WTR-025 Grassy Terrain heals each Pokémon on the ground a sixteenth of its max HP at each end of turn but its last

- **Given** Grassy Terrain, **when** the turn ends, **then** the
  Pokémon on the ground gets back a sixteenth of its HP, said; a flying
  one, nothing; on its last turn, only its end.

Tests: `tests/battle/terrain_at_work_test.gd::test_grassy_heals_the_grounded_a_16th_at_each_end_of_turn_but_its_last`

### WTR-026 Electric Terrain keeps a Pokémon on the ground from falling asleep, said for a status move only

An added effect's sleep is kept off unsaid; other statuses are given.

- **Given** Electric Terrain, **when** Hypnosis is aimed at a foe on the
  ground, **then** "The wild … surrounds itself with electrified
  terrain!", and it stays awake.

Tests: `tests/battle/terrain_at_work_test.gd::test_electric_keeps_the_grounded_awake_with_its_words`

### WTR-027 Misty Terrain keeps every status and confusion from a Pokémon on the ground, with the mist's words

Not a flinch.

- **Given** Misty Terrain, **when** Confuse Ray is aimed at a foe on the
  ground, **then** "The wild … is protected by the mist!".

Tests: `tests/battle/terrain_at_work_test.gd::test_misty_keeps_every_status_and_confusion_from_the_grounded`

### WTR-028 Psychic Terrain keeps a raised-priority move off a Pokémon on the ground, said

A Gale Wings move too, while it has its priority; a foe's only (MOV-131).

- **Given** Psychic Terrain, **when** Aqua Jet is aimed at a foe on the
  ground, **then** "The wild … is protected by the Psychic Terrain!" and no
  damage; at a flying foe, it hits.

Tests: `tests/battle/terrain_at_work_test.gd::test_psychic_keeps_priority_moves_off_the_grounded`,
`tests/battle/abilities_hooks_test.gd::test_psychic_terrain_keeps_a_gale_wings_move_off_the_grounded`

### WTR-029 A terrain guards only a target on the ground other than the move's user

A Pokémon off the ground falls asleep or gets a status as with no
terrain.

- **Given** Misty Terrain and a flying foe, **when** a status is given to
  it, **then** it takes it.

Tests: `tests/battle/terrain_at_work_test.gd::test_each_terrain_keeps_its_moves_off_the_grounded_target_before_they_hit`,
`tests/battle/terrain_at_work_test.gd::test_a_terrain_gives_its_statuses_to_those_off_the_ground`,
`tests/battle/terrain_at_work_test.gd::test_electric_keeps_the_grounded_awake_with_its_words`

## Aurora Veil

### WTR-030 Aurora Veil, raised in hail, halves physical and special damage on its side for 5 turns, counting its own

A critical hit goes through; raised already, it fails; its words when
raised and when it wears off, by side.

- **Given** hail, **when** Aurora Veil is used, **then** "Aurora Veil made
  your team stronger against physical and special moves!"; Tackle and
  Ember deal less to its side; on its fifth turn, "Your team's Aurora
  Veil wore off!".

Tests: `tests/battle/aurora_veil_test.gd::test_aurora_veil_halves_physical_and_special_moves_in_hail_for_5_turns`,
`tests/battle/aurora_veil_test.gd::test_a_veil_outliving_its_battle_still_halves`

Why: the game's lines have no words for Aurora Veil, and the reference
shows an error in their place; the engine has its own keys, in the main
games' words. Chosen by Ludovic, 2026-12-07.

### WTR-031 Aurora Veil lasts 8 turns with a Light Clay, and the foe's has the foe's words

- **Given** a foe holding a Light Clay, **when** it raises Aurora Veil,
  **then** "Aurora Veil made the opposing team stronger…" and 8 turns.

Tests: `tests/battle/aurora_veil_test.gd::test_aurora_veil_lasts_8_turns_with_a_light_clay_and_says_the_foe_s`

### WTR-032 Aurora Veil fails out of hail, and in hail not felt

- **Given** hail and a foe with Air Lock, **when** Aurora Veil is used,
  **then** "But it failed!".

Tests: `tests/battle/aurora_veil_test.gd::test_aurora_veil_fails_without_hail`,
`tests/battle/aurora_veil_test.gd::test_aurora_veil_fails_in_hail_not_felt`

### WTR-033 Aurora Veil does not add up with Reflect or Light Screen

A physical move under Reflect and the veil deals as much as under
Reflect alone; the other side's Reflect is not its own.

- **Given** Reflect and Aurora Veil on the player's side, **when** Tackle
  hits, **then** the damage under Reflect alone.

Tests: `tests/battle/aurora_veil_test.gd::test_aurora_veil_doesn_t_add_up_with_reflect_nor_light_screen`

Why: the reference adds them up, quartering a physical move under both.
The engine follows the main games. Chosen by Ludovic, 2026-12-07.

### WTR-034 A move of effect `brick_break` breaks an Aurora Veil

Brick Break, and Psychic Fangs, which has the same effect in Studio's
data.

- **Given** the foe's Aurora Veil, **when** Brick Break is used, **then**
  "The opposing team's Aurora Veil wore off!".

Tests: `tests/battle/aurora_veil_test.gd::test_brick_break_breaks_an_aurora_veil`

## The battle's place

### WTR-037 The battle's place is the terrain's, else the setup's, else the tile's under the player

Where a battle is fought (Secret Power reads it), as the reference's
location: a terrain on names it (`electric_terrain`…); else the setup's
`place`; else, set as the battle is played, the `battle_place` data of
the tile under the player; none, regular ground. A Studio import names
the places of the reference's system tags (grass, snow, shallow water,
desert, cave, icy cave, water); a tag naming none leaves it to the tile
below.

- **Given** a setup in a cave and Electric Terrain on, **when** the place
  is read, **then** `electric_terrain`; the terrain gone, `cave`.
- **Given** the player on grass, **when** a battle is played, **then** its
  place is `grass`; one given `cave` stays `cave`.

Tests: `tests/battle/place_moves_test.gd::test_the_place_is_the_terrain_s_then_the_setup_s_then_regular_ground`,
`tests/battle/place_moves_test.gd::test_the_place_under_the_player_is_its_tile_s_else_none`,
`tests/battle/battle_banner_test.gd::test_a_battle_played_takes_the_place_under_the_player_unless_one_is_given`,
`tests/studio/maps_data_test.gd::test_the_tags_name_the_battle_s_place_as_the_reference_s_locations`

Why: of two place tags stacked on a cell, the topmost decides, as every
tile data; the reference takes the first of its table found on any
layer.
