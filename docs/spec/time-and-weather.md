# Time and weather

This page states what the engine does for the hour, day and night, and the
weather on the maps today, and why where it differs from the reference. How
to use them: the wiki's
[Set up day and night](../wiki/Set-up-day-and-night.md) and
[Add weather](../wiki/Add-weather.md). The weather in battles is the
battles' page's.

## The hour

### TIM-001 By default, the hour is the player's clock

It is night in the game when it is night at home; the day is the day of
the year, the weekday 0 for Monday.

- **Given** the `daytime` config's `source` left `real`, **when** the hour
  is asked, **then** it is the system's hour, the weekday today's, the
  day one of the year.

Tests: `tests/daytime/daytime_test.gd::test_the_real_hour_is_the_player_s_clock`

### TIM-002 A game may keep an hour of its own, moving with the game clock

It starts at `start_hour`, moves `minutes_per_second` game minutes each
second of the game clock, counts the days, and never goes back.

- **Given** `source` `game`, `start_hour` 22 and one minute a second,
  **when** 150 seconds pass, **then** it is 0:30 on day 1, a Tuesday; time
  going back changes nothing.

Tests: `tests/daytime/daytime_test.gd::test_the_game_s_own_hour_moves_with_the_game_clock_and_counts_days`

### TIM-003 The game's own hour is saved, and a new game starts at its start hour

- **Given** a game's own hour at 10:00, saved, **when** a new game starts
  then the save is loaded, **then** the new game is at 8:00 and the loaded
  one at 10:00.

Tests: `tests/daytime/daytime_test.gd::test_the_game_s_own_hour_is_saved_and_a_new_game_starts_at_the_start_hour`

### TIM-004 A forced hour wins over both

- **Given** `forced_hour` 23, **when** the hour is asked, with either
  source, **then** it is 23 and the moment `night`; set back to -1, the
  hour is the source's again.

Tests: `tests/daytime/daytime_test.gd::test_a_forced_hour_wins`

### TIM-053 The source may change while the game runs, its minutes never going back

`source = "real"` or `source = "game"` takes the hour from there,
saved with the game; the game's own clock goes on from the hour the
player's clock showed. `minutes()` goes on from where it was, so what
grows on it never stops nor jumps. Another source is refused, logged.

- **Given** the player's clock, **when** the source becomes `game` and
  30 game minutes pass, **then** the hour is still the player's clock's
  and the minutes 30 more; back to `real`, they go on from there.
- **Given** `sundial`, **then** refused, logged, the source unchanged.

Tests: `tests/daytime/daytime_test.gd::test_the_source_set_while_running_keeps_the_minutes_going_on`

### TIM-054 The game's own clock may be set; its minutes go on as they were

`set_clock(at)` shows hour `at` from now, the next time it shows it; with
the player's clock it does nothing, logged. `tone_at_once = true` then
shows the new hour's tone at once.

- **Given** the game's own hour at noon, **when** the clock is set to 7,
  **then** it shows 7:00 on day 1, the minutes still 720; 90 minutes
  later, 8:30; set to 31, 7:00.
- **Given** the tone of 6:00 shown outside, **when** 7:00's is asked at
  once, **then** it shows on the next frame.

Tests: `tests/daytime/daytime_test.gd::test_the_game_s_clock_set_goes_on_from_there_its_minutes_untouched`,
`tests/daytime/tone_sets_test.gd::test_a_tone_asked_at_once_shows_without_changing_over_time`

### TIM-055 Paused, the game's own time stands still

- **Given** the game's own hour at noon, paused, **when** 90 seconds pass,
  **then** still noon; unpaused, 13:30 after 90 more.

Tests: `tests/daytime/daytime_test.gd::test_paused_the_game_s_own_time_stands_still`

### TIM-056 Each minute of the clock is told once

`clock_minute_changed(minute)` as the clock's minute of the day changes,
time going on or the clock set; not for the first minute read.

- **Given** noon, **when** the game's time goes on by 0.5, 0.6 and 0.2
  minutes, then the clock is set to 23:59, **then** 721, then 1439.
- **Given** a tenth of a minute a second, **when** ten seconds pass,
  **then** the next minute is told, the floats' error no matter.

Tests: `tests/daytime/daytime_test.gd::test_each_minute_of_the_clock_is_told_once`

### TIM-057 The source, the clock set and the pause are saved; a new game forgets them

- **Given** the source set to `game`, the clock to 19:30 and paused,
  **when** saved, a new game started then the save loaded, **then** the
  new game takes the config's source, unpaused, and the loaded one is as
  saved; a saved source unknown is the config's.

Tests: `tests/daytime/daytime_test.gd::test_the_source_clock_and_pause_are_saved_a_new_game_forgets_them`

### TIM-065 The moon's phase follows the day of its cycle, as the reference reckons it

The day of the moon's cycle, 0 to 29: with the player's clock, the
reference's Julian day of the player's date from a new moon, modulo its
lunar cycle of 29.530588853 days; with the game's own, the days gone by
modulo that cycle. A game may give the day instead (`moon_day_source`).
The phase by the day (`WgMoon.phase()`): new moon on 0 and 29, waxing
crescent 1 to 6,
first quarter 7 to 9, waxing gibbous 10 to 12, full moon 13 to 16, waning
gibbous 17 to 20, last quarter 21 to 24, waning crescent 25 to 28.

- **Given** 25 January 2024, **when** its moon's day is reckoned,
  **then** its Julian day is 2460335, the moon's day 14, a full moon; on
  10 February 2024, day 0.
- **Given** the game's own clock from day 0, **when** 14 days go by,
  **then** a full moon; 30 days, day 0.
- **Given** a game giving day 9, **when** the phase is asked, **then**
  the first quarter; giving 0 on the engine's day 14, a new moon; giving
  -1, the engine's day.

Tests: `tests/daytime/daytime_test.gd::test_the_moon_s_day_is_the_reference_s_from_the_julian_day`,
`tests/daytime/daytime_test.gd::test_the_moon_s_phase_is_named_by_its_day_as_the_reference_s`,
`tests/daytime/daytime_test.gd::test_the_game_s_own_moon_goes_by_its_days_unless_a_source_gives_the_day`

## Moments

### TIM-005 Between two marks the tint and the light glide; two marks of one moment hold

- **Given** the default day, **when** the tint is asked at 3:00, 6:00 and
  noon, **then** the night's dark blue, halfway to the dawn's rose, and
  none; the light is 1 at 23:00, a half at 19:45, 0 at noon.

Tests: `tests/daytime/daytime_test.gd::test_the_tint_glides_between_marks_and_holds_on_a_plateau`

### TIM-006 The moment is that of the last mark reached, and the day goes round

Before the first mark, it is still the last mark's moment; the light
glides from the last mark to the first across midnight.

- **Given** the marks day at 6:00 and night at 18:00, **when** the moment
  is asked at 3:00 and 20:00, **then** night both times, and the light at
  midnight is halfway.

Tests: `tests/daytime/daytime_test.gd::test_the_tint_glides_between_marks_and_holds_on_a_plateau`,
`tests/daytime/daytime_test.gd::test_the_day_goes_round_past_the_last_mark`

### TIM-007 A change of moment is told once

- **Given** noon, **when** the hour goes to 19:00, twice, then to 23:00,
  **then** `moment_changed` is told `day>dusk` once, then `dusk>night`.

Tests: `tests/daytime/daytime_test.gd::test_a_moment_change_is_told_once`

### TIM-008 A story condition reads the moment

- **Given** 23:00, **when** `time:night`, `!time:day` and `time:day` are
  checked, **then** true, true, false, nothing logged.

Tests: `tests/daytime/daytime_test.gd::test_a_story_condition_reads_the_moment`

### TIM-009 Each moment turns its story flags on and the others' off, and sets its values

A story restored, by a new game or a load, gets them again.

- **Given** `moment_flags` day `switch_10`, `switch_11` and night
  `switch_10`, `switch_12`, **when** it goes from noon to 23:00, **then**
  `switch_11` goes off and `switch_12` on; at the dawn, which has none,
  all three are off.
- **Given** `moment_values` night `variable_17` 0 and day 3, **when** the
  night then the day come, **then** the variable is 0, then 3.

Tests: `tests/daytime/daytime_test.gd::test_each_moment_sets_its_story_flags_and_clears_the_others`,
`tests/daytime/tone_sets_test.gd::test_a_set_s_own_marks_give_the_moments_and_each_moment_its_values`

### TIM-052 A story flag may turn the day and night on and off

The config's `on_flag`: while it is off, the maps are neither tinted nor
toned, the lights are off, and the moments' flags and values are left as
they are; on again, the moment's are set at once. Empty, the default:
always on.

- **Given** `on_flag` `lit` off and a map outside at night, **when** the
  day goes on, **then** no tint, no light, the night's flag not set;
  `lit` on, **then** the night's tint, its light and its flag.

Tests: `tests/daytime/outside_test.gd::test_with_its_on_flag_off_the_day_and_night_tint_nothing_and_set_no_flag`,
`tests/studio/daytime_test.gd::test_the_switches_and_variable_17_follow_the_moment_while_switch_10_is_on`

### TIM-010 A wrong daytime config is corrected, each fault named

A tint may be written `"#rrggbb"` or as numbers. A mark out of order, or
of a moment the config lacks, is left out; an hour out of the day or a
negative pace is reset; a tone beyond ±255 is cut there.

- **Given** `start_hour` 30 and a mark of `noon`, **when** the config is
  read, **then** the start hour is 12, the mark left out, and each fault
  reported with its field.

Tests: `tests/daytime/daytime_test.gd::test_a_wrong_config_is_corrected`,
`tests/daytime/daytime_test.gd::test_moments_tints_may_be_written_as_text_or_numbers`,
`tests/daytime/tone_sets_test.gd::test_a_wrong_set_is_corrected`

## The maps outside

### TIM-011 Only a map outside is tinted, by the moment's tint times its shade

A map inside, or no map, is never tinted.

- **Given** a map outside at 23:00, **when** its shade is half gray,
  **then** the maps are tinted half the night's blue; at noon, half gray.
- **Given** a map inside at 23:00, **when** it is drawn, **then** no tint.

Tests: `tests/daytime/outside_test.gd::test_a_map_outside_is_tinted_by_the_moment_and_its_shade`,
`tests/daytime/outside_test.gd::test_a_map_inside_or_no_map_is_never_tinted`

### TIM-012 The shader globals `day_tint` and `night_light` follow the map shown

- **Given** them enabled, **when** a map outside at 23:00 becomes inside,
  **then** they go from the night's blue and 1 to white and 0.

Tests: `tests/daytime/outside_test.gd::test_the_shader_globals_follow_once_enabled`

### TIM-013 A night light comes on as night falls, wavers, and goes out by day

With no texture, it is given a soft round glow, made with no asset.

- **Given** a `WgNightLight` of brightness 2 on a map outside at 23:00,
  **when** it runs, **then** its energy wavers around 2; steady at 2 with
  no flicker; 0 and off at noon; 1, half, at 19:45, between dusk and
  night.

Tests: `tests/daytime/outside_test.gd::test_a_night_light_comes_on_with_the_night_and_wavers`

## Sets of tones

### TIM-014 Without a set of tones, no tone: the tint alone

- **Given** no set chosen, **when** a map outside is shown at 3:00,
  **then** its tone is none and its tint the night's.

Tests: `tests/daytime/tone_sets_test.gd::test_without_a_set_there_is_no_tone_and_the_tint_alone`

### TIM-015 A gliding set glides minute by minute, and round the day

- **Given** a gliding set, **when** its tone is asked at 7:30 and half a
  minute later, **then** the same, halfway between the marks; past its
  last mark, it glides towards the first.

Tests: `tests/daytime/tone_sets_test.gd::test_a_gliding_set_glides_minute_by_minute_and_goes_round_the_day`

### TIM-016 A set that does not glide holds each mark's tone until the next

- **Given** marks at 0:00, 7:00 and 11:00, **when** the tone is asked at
  6:59, 7:00 and 10:59, **then** the first mark's, then the second's twice.

Tests: `tests/daytime/tone_sets_test.gd::test_a_set_that_does_not_glide_holds_each_mark_s_tone`

### TIM-017 Outside, the set's tone changes over a third of a second; inside, there is none

- **Given** a map outside at 6:00, **when** the hour reaches the 7:00
  mark, **then** the tone is halfway after a sixth of a second, there
  after a third.
- **Given** a map inside, **when** it is shown, **then** no tone.

Tests: `tests/daytime/tone_sets_test.gd::test_outside_the_tone_shows_at_once_then_changes_over_a_third_of_a_second`,
`tests/daytime/tone_sets_test.gd::test_inside_there_is_no_tone_and_another_map_shows_its_own_at_once`

### TIM-018 On another map, a new game or a game loaded, the tone shows at once

- **Given** an inside map, **when** the player enters a map outside,
  **then** its tone is the hour's at once, not glided to.
- **Given** a tone shown at 6:00, **when** a new game starts at noon,
  **then** none at once; a game loaded at 6:00 shows its tone at once.

Tests: `tests/daytime/tone_sets_test.gd::test_inside_there_is_no_tone_and_another_map_shows_its_own_at_once`,
`tests/daytime/tone_sets_test.gd::test_a_new_game_and_a_game_loaded_show_the_tone_at_once`

### TIM-019 A set may give its own moments' marks

Its moments' flags, values and `time:` then follow them.

- **Given** a set whose night starts at 20:00, **when** it is chosen at
  20:00, **then** the moment is `night`, not the config's `dusk`.

Tests: `tests/daytime/tone_sets_test.gd::test_a_set_s_own_marks_give_the_moments_and_each_moment_its_values`

### TIM-020 The set chosen is saved; a new game takes the config's; an unknown one is refused

- **Given** the config's set `steps`, **when** `autumn`, unknown, is
  chosen, **then** it is refused and logged; `glide` chosen is saved and
  loaded back; a new game has `steps`.

Tests: `tests/daytime/tone_sets_test.gd::test_the_set_is_chosen_saved_and_a_new_game_takes_the_config_s`

### TIM-021 The screen draws the day's tone each frame, under a scene's

- **Given** the day's tone `(-48, -46, -12, 90)`, **when** a scene's tone
  `(10, 0, 0, 200)` comes, **then** the screen shows both added,
  `(-38, -46, -12, 255)`.

Tests: `tests/core/wildgrass_test.gd::test_the_screen_draws_the_day_s_tone_each_frame`,
`tests/screen/screen_test.gd::test_the_view_draws_the_day_s_tone_under_a_scene_s`

### TIM-022 A scene's tone takes the day's place as it comes, and gives it back as it goes

The day's tint, light and tone go by the share the scene's tone leaves
them (`screen.day_share`, given to the day each frame), and come back as
it goes neutral.

- **Given** a scene's tone a quarter of its way, **when** the screen is
  drawn, **then** the day keeps three quarters; at a half, its tint, its
  light and its tone are halved; at its end, none; neutral again, all.

Tests: `tests/screen/screen_test.gd::test_a_tone_goes_a_share_of_the_way_left_each_tick_the_day_s_tint_giving_way`,
`tests/daytime/outside_test.gd::test_a_screen_tone_takes_the_tint_s_place_by_its_share`,
`tests/core/wildgrass_test.gd::test_the_screen_draws_the_day_s_tone_each_frame`,
`tests/daytime/tone_sets_test.gd::test_outside_the_tone_shows_at_once_then_changes_over_a_third_of_a_second`

Why: the reference writes the day's tone and a scene's into the same tone,
so the clock wipes a scene's tone at its next change (each minute with a
set of a tone each hour); here it lasts until the scene takes it back.

### TIM-067 While the day and night are on, a scene's tone goes at once when the player reaches a map

The same map included: a scene that darkens the screen, then moves the
player, finds it shown again, as the reference redraws the map with the
day's tone. With the day and night off, the scene's tone stays.

- **Given** a scene's tone toward black, under way, **when** the player
  reaches a map, **then** the tone is neutral and the day has its whole
  share back; with `on_flag` off, a black tone stays black.

Tests: `tests/core/services_test.gd::test_a_scene_s_tone_goes_at_once_when_the_player_reaches_a_map_while_the_day_is_on`

## A Studio project's day

### TIM-023 A Studio project's day is the reference's: its hours, its moments untinted, its default set

The import writes them into the game's `daytime` config, unless the game
has its own.

- **Given** Studio's day, **when** a new game starts, **then** its set is
  `default`, its five tones change at 7, 11, 19 and 22 o'clock and at
  midnight, and its tint stays white; without a set, the moments keep
  those hours.

Tests: `tests/studio/daytime_test.gd::test_a_new_game_takes_the_default_set_its_five_tones_at_the_reference_s_hours`,
`tests/studio/data_import_test.gd::test_the_moments_switches_as_the_reference_s_unless_the_game_has_its_own`

### TIM-024 While its switch 10 is on, its switches and its variable 17 follow the moment

Switch 10 is the game's own: off, no tone, and switches 11 to 14 and
variable 17 stay as they are (TIM-052).

- **Given** Studio's day and switch 10 off, **when** it is 3:00, **then**
  no tone and nothing set.
- **Given** switch 10 on, **when** it is 3:00, 8:00, noon and 20:00,
  **then** variable 17 is 0, 2, 3 and 1, and only switch 12, 13, 11 and
  14 of the moments' four on; switch 10 stays on.
- **Given** switch 10 turned off at dusk, **when** the night comes,
  **then** the tone goes, switch 14 and variable 17's 1 stay; on again,
  the night's at once.

Tests: `tests/studio/daytime_test.gd::test_the_switches_and_variable_17_follow_the_moment_while_switch_10_is_on`,
`tests/studio/data_import_test.gd::test_the_moments_switches_as_the_reference_s_unless_the_game_has_its_own`

Why: as the reference's, whose switch 10 turns its day and night on: a
game turns it off in a cave or a scene, and turns it on at its start.

### TIM-025 Its seasons' sets have their own hours; winter a tone each hour

- **Given** the set `fall`, **when** the moment is asked at 9:00, 17:00
  and 19:00, **then** dawn, dusk, night; `winter` changes at 10, 16 and
  17, its tone gliding each hour.

Tests: `tests/studio/daytime_test.gd::test_the_seasons_hours_and_the_winter_s_hourly_tones`

### TIM-026 The platinum set, chosen by a script, has moments that follow its tones

- **Given** a script setting `pokemon_party.tint_time_set` to
  `platinum_daynight`, **when** the moment is asked at 5:00, 8:00, 17:00
  and 20:00, **then** dawn, day, dusk, night, as its tones show them.

Tests: `tests/studio/daytime_test.gd::test_the_platinum_set_glides_each_hour_its_night_falling_with_its_tones`

Why: the reference gives this set no hours of its own: its moments keep
the default ones, and its night switch comes two hours after its tones
show the night. Ours follow its tones. Chosen 2026-12-08.

### TIM-058 Its switch 7 takes the player's clock; off, the game's own clock runs at the reference's pace

A new game, switch 7 off, starts at midnight on day 1 of the game's
calendar (variables 13, 15 and 16 at 1); the game's own clock goes a
minute each ten seconds (`minutes_per_second` 0.1). Switch 7 on, the
hour is the player's clock; off again, the game's clock goes on from its
hour. A new game or a game loaded takes the switch's.

- **Given** a new game, **then** the game's own clock at 0:00 and day 1;
  61 minutes later, variables 10 and 11 say 1 and 1.
- **Given** switch 7 on, **then** variables 10, 13, 16 and 15 are the
  player's clock's hour, day of the week (0 for Sunday), day and month;
  off, the game's clock goes on from that hour.
- **Given** switch 7 on, **when** the player's clock's minute changes,
  **then** the variables are written again.
- **Given** a save older than the clock's source, switch 7 off, **when**
  loaded, **then** the game's own clock; with switches 7 and 8 on, the
  player's clock, the game's own time paused.

Tests: `tests/studio/studio_clock_test.gd::test_a_new_game_runs_the_game_s_clock_from_midnight_on_day_1`,
`tests/studio/studio_clock_test.gd::test_switch_7_takes_the_player_s_clock_and_back`,
`tests/studio/studio_clock_test.gd::test_with_the_player_s_clock_each_minute_writes_it_again`,
`tests/studio/studio_clock_test.gd::test_a_new_game_or_a_game_loaded_takes_its_switches_clock`

### TIM-059 A script writing variable 10 or 11 sets the game's own clock

- **Given** the game's own clock, **when** a script sets variable 10 to
  12 and 11 to 30, **then** it is 12:30, and two minutes later variable
  11 says 32; set back to 7:00, the calendar stays on its day.
- **Given** a minute and a half gone, **when** the clock writes its
  minute, **then** the half goes on: half a minute later, 0:02.

Tests: `tests/studio/studio_clock_test.gd::test_a_script_writing_the_hour_sets_the_game_s_clock`,
`tests/studio/studio_clock_test.gd::test_a_part_of_a_minute_goes_on_once_its_minute_is_written`

### TIM-060 Past midnight, the game's calendar goes a day on as the reference's

Variable 13 counts the days of the week 1 to 7, then 14 the weeks to
0xFFFF; 16 the days of the month 1 to 28, then 15 the months 1 to 13.

- **Given** 23:59, **when** a minute passes, **then** 0:00, day of the
  week 2, day of the month 2; from the 7th day, the 28th and the 13th
  month, the first of each and a week more; past week 0xFFFE, week 0;
  from the 6th day and the 27th, the 7th and the 28th.

Tests: `tests/studio/studio_clock_test.gd::test_past_midnight_the_game_s_calendar_goes_a_day_on`

### TIM-061 Its switch 8 stops the time

- **Given** 9:00 and switch 8 on, **when** five minutes pass, **then**
  still 9:00; off, 9:05 five minutes later.
- **Given** switch 8 on with the player's clock, **when** its minute
  changes, **then** no variable written, no timed event turned on.

Tests: `tests/studio/studio_clock_test.gd::test_switch_8_stops_the_time`,
`tests/studio/studio_clock_test.gd::test_time_stopped_no_timed_event_turns_on`

### TIM-062 A timed event due turns its local switch on, each minute and as the player arrives

An event's timed event (`trigger_event_in`) is a time in the reference's
`current_time` minutes and a letter. Each minute, and as the player
arrives on a map, those of the map shown that are due turn their local
switch on and are forgotten. `current_time` counts minute + hour × 60 +
((day of the month − 1) mod 7) × 1440 + week × 10080, or the player's
clock's minutes in its time zone with switch 7.

- **Given** event 20 due now and event 19 in three minutes, **when** the
  player arrives, **then** event 20's local switch C is on and its timed
  event forgotten; event 19's B is on three minutes later, not before.

Tests: `tests/studio/studio_clock_test.gd::test_a_timed_event_due_turns_its_local_switch_on_each_minute_or_on_arrival`,
`tests/studio/studio_clock_test.gd::test_current_time_counts_as_the_reference`

### TIM-063 `TJN.force_update_tone` shows the hour's tone at once, the player's clock read again

- **Given** the game's own clock, **when** a script forces the tone,
  **then** the next tone shows at once.
- **Given** switch 7 on and variable 10 set to 99, **when** a script
  forces the tone, **then** variable 10 is the player's clock's hour.

Tests: `tests/studio/studio_clock_test.gd::test_force_update_tone_shows_the_tone_at_once_the_player_s_clock_read_again`

### TIM-066 Off the player's clock, a Studio project's moon's day is its day of the month

As the reference: variable 16, so a full moon from the 13th to the 16th
of its months of 28 days. With switch 7, the engine's reckoning
(TIM-065).

- **Given** variable 16 at 14, **when** the moon's phase is asked,
  **then** a full moon; at 28, a waning crescent.
- **Given** switch 7 on, **when** the moon's day is asked, **then** it is
  reckoned from the player's date, whatever variable 16 holds.

Tests: `tests/studio/studio_clock_test.gd::test_off_the_player_s_clock_the_moon_s_day_is_the_day_of_the_month`

### TIM-068 Released, Studio's clock lets go of the day and night, the story and the save

The layer stopping takes it back: the clock, the story and the save no
longer tell it anything, and the moon's day is the engine's reckoning.

- **Given** the clock released, **when** variable 10 is written, a minute
  passes or a game is loaded, **then** nothing of Studio's listens; the
  moon's day is reckoned.

Tests: `tests/studio/studio_clock_test.gd::test_released_it_lets_go_of_the_day_and_night_the_story_and_the_save`

### TIM-027 A Studio map is outside when its zone lets the player fly from it and does not keep warps out

- **Given** a zone allowing flight and one also keeping warps out,
  **when** their maps are imported, **then** the first's are outside, the
  second's inside; a map in no zone is inside.

Tests: `tests/studio/maps_test.gd::test_a_map_is_outside_as_its_zone_lets_the_player_fly_and_warp_out`

## Which weather

### TIM-064 A weather cleared shows none until the map changes, or a new weather is set

`current` is kept: the next map shows it again.

- **Given** fog, **when** it is cleared, **then** none shows, fog stays
  current; after a map change, fog shows; cleared then set again, fog
  shows at once.

Tests: `tests/party/field_moves_test.gd::test_defog_blows_the_fog_away_until_the_map_changes_and_only_the_fog`

### TIM-028 `none` is the engine's own and the weather at the start

Nothing falls, nothing tints; a game may register its own `none`. A new
game starts with it, at power 9 (TIM-049).

- **Given** a new engine, **when** the weather is asked, **then** it is
  `none`, with no particle.

Tests: `tests/weather/weather_test.gd::test_none_is_the_engine_s_and_the_weather_on_at_the_start`

### TIM-029 A weather is found registered, else in the weather folder, else from a source

- **Given** `snow` registered, `rain` in the folder, `fog` from a source,
  **when** each and `hail` are asked, **then** the three are found, and
  `hail`, unknown, is logged.

Tests: `tests/weather/weather_test.gd::test_weathers_are_registered_else_in_the_folder_else_a_source_s`

### TIM-030 The weather on changes and is told once; an unknown one shows none

- **Given** `rain` set twice then `gone`, unknown, **when** they are set,
  **then** `none>rain` and `rain>gone` are told, and `none` is shown.

Tests: `tests/weather/weather_test.gd::test_the_weather_on_changes_and_says_so_an_unknown_one_shows_none`

### TIM-031 A map's own weather wins while the player is on it

- **Given** the rain on and a desert in a sandstorm, **when** the player
  is in the desert, **then** the sandstorm shows, even once the weather on
  is `none`; once the map has no weather of its own, the weather on
  shows again.

Tests: `tests/weather/weather_test.gd::test_a_map_s_own_weather_wins_while_it_is_current`

### TIM-032 `cycle()` goes through every weather, then `none`

- **Given** `rain` and `snow`, **when** `cycle()` runs three times,
  **then** rain, snow, none.

Tests: `tests/weather/weather_test.gd::test_cycle_goes_through_every_weather_then_none`

### TIM-033 An event sets the weather and its power

- **Given** an event's weather command of `rain` at power 7, **when** it
  runs, **then** the weather on is the rain, at power 7.

Tests: `tests/events/screen_commands_test.gd::test_the_weather_is_set`

### TIM-049 The weather on and its power are saved; a new game has `none` at 9

- **Given** the rain on at power 3, **when** the game is saved, a new game
  started, then the save loaded, **then** the new game has `none` at 9,
  and the save the rain at 3.

Tests: `tests/weather/weather_test.gd::test_the_weather_on_and_its_power_are_saved_and_a_new_game_has_none_at_9`

Why: as the reference, which keeps the weather in the game saved: a rain
an event sets is there again after a load, and a new game never shows the
last game's. Chosen by Ludovic, 2026-12-11.

### TIM-050 Entering a zone with a weather of its own puts it on, at full power, kept after it

The zone's `weather`, as the reference's forced weather: `none` takes the
weather on off; a zone with none leaves it.

- **Given** the rain asked by a zone, **when** the player enters it at
  power 2, **then** the rain is on at 9; it stays in a zone asking none,
  and goes in one asking `none`.

Tests: `tests/weather/weather_test.gd::test_entering_a_zone_with_a_weather_puts_it_on_at_full_power_kept_after_it`

### TIM-051 A Studio zone's forced weather is the engine's by its number

0 `none`, 1 `rain`, 2 `sunny`, 3 `sandstorm`, 4 `snow`, 5 `fog`; the
game's weathers of those ids. Another number is said, and forces none.

- **Given** Studio zones forcing 0 to 6, and one forcing none, **when**
  they are read, **then** their weathers are `none` to `fog`, then none,
  6 said; the last, none.

Tests: `tests/studio/zones_test.gd::test_a_studio_zone_s_forced_weather_is_the_engine_s_by_its_number`

## The weather on the map

### TIM-034 The weather shows on maps outside only, unless the config says every map

Above the maps, and above a walker always on top, as the reference draws
it; under the screens.

- **Given** the rain on, **when** the player is on a map outside, then
  inside, **then** sixty particles fall, then none; the layer is drawn
  above a walker always on top.
- **Given** the `weather` config's `outside_only` false, **when** the
  player is inside, **then** the rain falls there too.

Tests: `tests/weather/layer_test.gd::test_the_weather_shows_on_maps_outside_only`,
`tests/weather/layer_test.gd::test_the_weather_shows_on_every_map_as_the_config_says`

Why: the reference draws its weather on every map; the engine's default
is outside only, and the Studio import asks for every map (TIM-035). Chosen 2026-12-08.

### TIM-035 A Studio project's weather is drawn on every map, a zone's coming over 40 sixtieths, unless the game says otherwise

- **Given** no `weather` config, **when** a Studio project is imported,
  **then** it writes `outside_only` false and `zone_fade_seconds` 40/60
  (TIM-069), and its switches of the weather (STU-354); a game's own
  `true` and 0 are kept, the switches added.

Tests: `tests/studio/data_import_test.gd::test_the_weather_drawn_on_every_map_as_studio_s_unless_the_game_says_otherwise`

### TIM-036 Sixty particles fall, a rain's half splashes, each picture by its rank

- **Given** a rain with three drops and a splash, **when** it is shown,
  **then** sixty particles, thirty of them drops, each drop's picture
  chosen by its rank.

Tests: `tests/weather/layer_test.gd::test_sixty_particles_half_of_them_splashes_by_rank`,
`tests/weather/weather_test.gd::test_a_particle_s_picture_follows_its_rank_and_splashes_take_their_share`

### TIM-037 Each particle lives on its own: it falls along its slope and is born again elsewhere

Nothing scrolls as a block.

- **Given** a rain falling a quarter sideways, **when** time passes,
  **then** most drops move along that slope, and a drop jumps elsewhere
  after a random distance.

Tests: `tests/weather/layer_test.gd::test_a_drop_falls_along_its_slope_and_is_born_again_after_its_distance`

### TIM-038 The weather is anchored to the map, born around the view

Walking, the rain stays where it falls.

- **Given** still drops, **when** the view moves, **then** they keep
  their places on the map.
- **Given** a view far from the origin, **when** drops are born, **then**
  they are born around it.

Tests: `tests/weather/layer_test.gd::test_particles_stay_anchored_to_the_map_when_the_view_moves`,
`tests/weather/layer_test.gd::test_drops_are_born_around_the_view_and_splashes_show_only_their_last_moment`

### TIM-039 A splash is hidden most of its life and shows at its end

It lives 0.3 to 0.5 seconds, and shows its last 0.2.

- **Given** a rain, **when** it falls a while, **then** splashes are seen,
  but hidden more often than shown.
- **Given** a splash followed for 15 seconds, **when** it is born again
  each time, **then** each life lasts 0.3 to 0.5 seconds, its last 0.2
  shown.

Tests: `tests/weather/layer_test.gd::test_drops_are_born_around_the_view_and_splashes_show_only_their_last_moment`,
`tests/weather/layer_test.gd::test_a_splash_lives_0_3_to_0_5_s_and_shows_its_last_0_2`

### TIM-040 Snow floats off its line

- **Given** a snow, **when** it is made `floating`, **then** its flakes
  leave the straight line they fell along.

Tests: `tests/weather/layer_test.gd::test_snow_floats_off_its_line`

### TIM-041 A fading particle is born in the view, at any moment of its fade, and again once a quarter shown

- **Given** Studio's snow, fading 8 / 255 a tick, **when** it is shown,
  **then** every flake is in the view, at many different stages; a flake
  is shown 24 steps, the last at 71 / 255, then born again whole.

Tests: `tests/weather/layer_test.gd::test_a_fading_particle_is_born_in_the_view_and_again_once_a_quarter_shown`

### TIM-042 A layer tiles the view plus a row and a column, and drifts

- **Given** a fog of 64-pixel tiles drifting left, **when** it is shown,
  **then** 6 × 5 tiles; after a second, 16 pixels on; still covering the
  view as it drifts.

Tests: `tests/weather/layer_test.gd::test_the_layer_tiles_the_view_plus_one_and_drifts`

### TIM-043 A layer held to the view follows it

- **Given** a fog held to the view, **when** the view moves, **then** the
  fog moves with it, drifting from there.

Tests: `tests/weather/layer_test.gd::test_a_layer_held_to_the_view_follows_it`

Why: the reference holds its fog to the screen, not to the map; a layer
held to the view does the same. Chosen 2026-12-08.

### TIM-044 The power, 0 to 9, shows its tenths of the particles, and of a layer by power

A layer not by power (a sandstorm) stays opaque; the power is kept
between 0 and 9.

- **Given** a snow of 61 particles, **when** its power is 7, then 0,
  **then** 49 fall, then 7; a fog by power is 0.8, then 0.1 opaque.
- **Given** power -2 set on the service, **when** it is shown, **then**
  it is kept at 0.

Tests: `tests/weather/layer_test.gd::test_the_power_shows_its_tenths_of_the_particles_and_of_the_layer`

Why: the reference counts its power in sprites, so a sandstorm under power
8 shows none of its grains and, under 7, leaves part of its picture still
while the rest drifts; here the power sets how many particles fall and how
opaque a layer by power is, the whole layer always drifting. Chosen 2026-12-08.

### TIM-045 A weather's own particle scene is drawn on the view's corner, given the power's share

Shown again (a new map, a new power), the same scene goes on falling;
another weather frees it; a root that is not drawn is left out.

- **Given** a rain with its own scene of `GPUParticles2D`, **when** the
  view moves and the power goes to 3, **then** the scene follows the
  view's corner, is kept, and its emitters show 0.4 of their particles.

Tests: `tests/weather/layer_test.gd::test_a_weather_s_own_particle_scene_follows_the_view_and_the_power`,
`tests/weather/layer_test.gd::test_an_emitter_alone_is_a_scene_and_a_root_not_drawn_is_left_out`

Why: a drop ending in its splash, as the reference's rain, is a
sub-emitter of Godot's particles; the game's own scene gives it. Chosen 2026-12-08.

### TIM-046 A weather's tone is added to the screen; none without one

The tone works on the world as it is by day: the day's tint is taken off
first and put back after, so rain darkens the night as much as the day.

- **Given** a rain of tone -30 / 255 and gray 10 / 255, **when** it is
  shown, **then** its tone covers the view; a weather with none, or no
  weather, shows no tone.

Tests: `tests/weather/layer_test.gd::test_the_tone_is_set_shown_and_hidden_without_one`

### TIM-047 The sun's tone beats, and fades as night falls

- **Given** a sunny weather at noon on a map outside, **when** time
  passes, **then** its tone rises and falls; at 23:00, it is gone.
- **Given** a set of tones at 9:00 and the sun, **when** the sun shows,
  **then** the set's tone stays, and the sun's is drawn over it.

Tests: `tests/weather/layer_test.gd::test_the_sun_beats_and_fades_as_night_falls`,
`tests/weather/layer_test.gd::test_the_sun_s_tone_is_drawn_over_a_set_of_tones_which_stays`

Why: the reference's sun puts its tone in place of the day's at every
hour, so a sunny map is as bright at midnight as at noon; ours fades with
the night, the day's kept. Chosen 2026-12-08.

### TIM-048 The beat goes to each channel as the weather says

- **Given** a sun beating on blue only, **when** it beats, **then** its
  red and green stay, its blue rises.

Tests: `tests/weather/layer_test.gd::test_the_beat_goes_to_each_channel_as_the_weather_says`

### TIM-070 A weather or a power comes over time: its share eases from what shows, a weather going for none falls on until gone

`WgWeatherService.change(id, power, seconds)` puts the weather and its
power on at once (saved, told), and the layer draws the change over
`seconds`: the share of particles and of a layer by power eases, at an
even pace, from the share shown to the one the power asks. Another weather
takes over at once from the share shown; `none` leaves the weather shown
falling, thinning, until its share is 0. Particles kept fall on; those
added are born. The weather command's `seconds` are its fade; 0 or less:
at once, as the next change after a fade. Shown again at once while it
fades, the same weather at the same share it is going to lets the fade go
on (the map is told it changed after its zone); another weather or share
is shown at once.

- **Given** a snow of 60 at power 9, **when** it changes to power 4 over
  1 s, **then** 60 at first, 57 after 0.1 s, 45 and the layer three
  quarters after 0.5 s, the first particle fallen on; 30 at the end, then
  no more fading; the next change, at once.
- **Given** the snow, **when** it goes for none over 2 s, **then** it is
  still drawn with 30 after 1 s, gone after 2.
- **Given** none, **when** the snow comes over 1 s, **then** it is drawn
  with no particle at first, 30 after 0.5 s.
- **Given** the snow at power 4, **when** a rain comes over 1 s, **then**
  the rain is drawn with 60 at once, 30 after 1 s.
- **Given** the service, **when** it changes to snow at 4 over 1 s,
  **then** the weather on and its power are those at once, the layer
  fading; a power set after it, at once; with no length, at once.
- **Given** the weather command with 2 s, **when** it runs, **then** the
  snow is on, coming.
- **Given** the snow going to power 4, **when** it is shown again with
  0.25 s, **then** it reaches its share in them; at once at another share,
  or as a rain, **then** shown at once.

Tests: `tests/weather/weather_fade_test.gd::test_a_power_eases_to_the_new_one_its_particles_kept_or_added`,
`tests/weather/weather_fade_test.gd::test_a_weather_going_for_none_falls_on_thinning_until_gone`,
`tests/weather/weather_fade_test.gd::test_a_weather_coming_from_none_shows_at_once_its_share_growing`,
`tests/weather/weather_fade_test.gd::test_another_weather_takes_over_at_once_from_the_share_shown`,
`tests/weather/weather_fade_test.gd::test_the_service_changes_the_weather_over_time_its_state_at_once`,
`tests/weather/weather_fade_test.gd::test_the_weather_command_s_seconds_are_its_fade`,
`tests/weather/weather_fade_test.gd::test_during_a_fade_only_the_same_end_shown_at_once_lets_it_go_on`

### TIM-069 A zone's weather comes over the `weather` config's `zone_fade_seconds`; none, only on a map one flies out of

Entering a zone with a weather of its own changes to it at power 9 over the
config's `zone_fade_seconds` (0: at once, the default). A zone asking for
`none` takes it off over them only on a map outside one may warp out of
(`outside`, `warp_out`); elsewhere at once. Studio's import gives 40
sixtieths of a second (TIM-035).

- **Given** `zone_fade_seconds` 0.5 on a map outside, **when** the player
  enters a snowy zone, **then** the snow comes; then a zone asking none,
  the snow goes over 0.5 s; on a map not warped out of, at once.
- **Given** two maps outside, a clear one and a snowy one, **when** the
  player goes to the snowy one by a warp or walks into it, **then** the
  snow is still coming once the map is told it changed; walking back, it
  still goes over time.

Tests: `tests/weather/weather_fade_test.gd::test_a_zone_s_weather_comes_over_the_config_s_length_none_only_where_one_flies_out`,
`tests/weather/weather_fade_test.gd::test_a_zone_s_weather_still_comes_over_time_once_the_map_is_told_it_changed`,
`tests/weather/weather_fade_test.gd::test_a_zone_s_weather_comes_over_time_when_one_walks_into_its_map`
