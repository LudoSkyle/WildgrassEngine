# Hall of Fame

This page states what the engine does for the Hall of Fame today (the
victories registered and saved, the scene that shows one, Studio's words
and look for it), and why where it differs from the reference. How to use
it: the wiki's [Enter the Hall of Fame](../wiki/Enter-the-Hall-of-Fame.md).

## The record

### HOF-001 A victory registered keeps a copy of the team, eggs too, the play time, the day and the trainer

`Wildgrass.hall_of_fame.register(mode)` adds an entry: `mode` (`league` by
default, `title_defense` for a title kept), a copy of each Pokémon of the
party in its order, eggs too, the play time in whole seconds, the
computer's time, and the trainer's name, five-digit id and whether the
girl is played. The party changing later leaves it as it was. Its
`registered` signal tells each one.

- **Given** a party of a Flamon called Blaze at level 50, an egg and an
  Aquamon, 3,930.7 seconds played, **when** a victory is registered,
  **then** its team is Blaze, the egg and the Aquamon, its play time
  3,930, its trainer Red; Blaze levelled up afterwards stays at 50 in it.
- **Given** an empty party, **when** a victory is registered, **then** its
  team is empty.

Tests: `tests/hall_of_fame/hall_of_fame_test.gd::test_a_victory_keeps_a_copy_of_the_team_eggs_too_the_play_time_the_day_and_the_trainer`,
`tests/hall_of_fame/hall_of_fame_test.gd::test_an_empty_party_registers_an_empty_team`

Why: the reference keeps the team, the play time as text and the date;
the engine keeps the trainer too, so that an entry still shows who won
after a change of protagonist.

### HOF-002 The victories are kept in order, counted by how they were won

`entries` holds them, the first first; `last()` the last, null before any;
`count(mode)` those won so, `count()` all.

- **Given** a League victory, then two title defenses, **when** counted,
  **then** 3 in all, 1 `league`, 2 `title_defense`, the last the third.

Tests: `tests/hall_of_fame/hall_of_fame_test.gd::test_each_victory_is_kept_after_the_others_and_counted_by_how_it_was_won`

Why: the record is kept for a game that reads it; not built yet, as the
reference has none of them, while the main games do: a screen listing the
past victories, the Champion Ribbon given on entering, and the trainer
card's line "First entered Hall of Fame on:" (Studio has its words).

### HOF-003 The victories are saved; a new game has none

The save part `hall_of_fame` keeps each entry, its team as each
Pokémon's own data. A Pokémon whose species is no longer in the game is
kept and logged; what is not an entry is left out.

- **Given** two victories, **when** saved through JSON, reset and
  restored, **then** the reset game has none and the restored one both,
  with their teams, play time, day and trainer.
- **Given** a saved entry whose Pokémon's species left the game, **when**
  restored, **then** the Pokémon is kept and the log names its species.

Tests: `tests/hall_of_fame/hall_of_fame_test.gd::test_its_victories_are_saved_a_new_game_has_none`,
`tests/hall_of_fame/hall_of_fame_test.gd::test_a_saved_pokemon_whose_species_left_the_game_is_kept_and_logged`,
`tests/hall_of_fame/hall_of_fame_test.gd::test_the_engine_holds_it_saves_it_and_knows_its_screen`

### HOF-004 Entering the Hall of Fame registers the victory, then shows it until the scene closes

`enter(mode, music, keep_music)`, awaited, registers a victory, then opens
the screen `hall_of_fame` on it and waits until it closes. Without
screens, the victory is registered all the same, and the log says so.

- **Given** a party, **when** `await enter(&"title_defense")` runs,
  **then** the screen shows the new entry and the call returns once it
  closes.
- **Given** no screens, **when** entered, **then** one victory is counted
  and the log says "no screens".

Tests: `tests/hall_of_fame/hall_of_fame_test.gd::test_entering_registers_then_shows_it_until_it_closes`,
`tests/hall_of_fame/hall_of_fame_test.gd::test_without_screens_entering_registers_all_the_same_logged`

## The scene

### HOF-010 The scene shows the entry given, else the last; with none, it closes at once

- **Given** no victory, **when** the screen opens, **then** it closes at
  once, silent.
- **Given** two victories, **when** it opens with none given, **then** it
  shows the second; given the first, the first.

Tests: `tests/hall_of_fame/hall_of_fame_screen_test.gd::test_with_no_victory_it_closes_at_once`,
`tests/hall_of_fame/hall_of_fame_screen_test.gd::test_it_shows_the_last_victory_unless_given_one`

### HOF-011 Its music is the sound `hall_of_fame`, a music given, or the one playing kept

- **Given** a victory, **when** the screen opens, **then** the audio role
  `hall_of_fame` plays; given `music`, that music; with `keep_music`,
  nothing changes.

Tests: `tests/hall_of_fame/hall_of_fame_screen_test.gd::test_its_music_is_the_role_a_name_given_or_the_one_playing_kept`

### HOF-012 Each Pokémon comes on after two seconds of music, one after the other, and leaves

As the reference's, on a black background, 5.85 seconds a Pokémon after 2
seconds of music alone: its back picture crosses from the right (x 368 to
-48, its feet at y 220, in 0.5 s); the window of welcome slides its width
in from the left at y 20 (0.2 s), the window of its name and level its
width in from the right at y 200 (0.2 s), as its type's background fades
to half; its front slides in (x -48 to 78, 0.2 s) as the background comes
full (0.5 s); its silhouette slides in behind it (x -96 to 88, 1 s) while
an echo of the background drifts 15 px left (1.5 s), then fades as it
drifts 5 more (0.5 s); a second; the background fades (0.5 s), the front
and silhouette leave left (0.2 s and 0.25 s), then the name's window and
the welcome's slide out (0.2 s each), and 0.3 s pass. Windows move by
whole pixels.

- **Given** a team of two, **when** drawn 2.25 s in, **then** the back
  picture is at x 160; 2.61 s in, the welcome's window at x -82; 3 s in,
  the front at x 15; 7.86 s in, the second Pokémon is shown.

Tests: `tests/hall_of_fame/hall_of_fame_screen_test.gd::test_each_pokemon_comes_on_after_two_seconds_of_music_and_leaves`

### HOF-013 A Pokémon's background and silhouette are its first type's colour; a Flying one's background has no echo

The engine's scene fills the background with the first type's colour
(`WgType.color`) and gives the silhouette that colour. The types of
`no_echo` (Flying by default) show no echo.

- **Given** a Fire type coloured (0.9, 0.2, 0.1), **when** a Fire
  Pokémon is shown, **then** its silhouette and its background have that
  colour.
- **Given** a Flying Pokémon, **when** its background fades in, **then**
  its echo stays hidden.

Tests: `tests/hall_of_fame/hall_of_fame_screen_test.gd::test_each_one_s_silhouette_is_its_first_type_s_colour_its_background_tinted`,
`tests/hall_of_fame/hall_of_fame_screen_test.gd::test_a_flying_one_s_background_has_no_echo`

Why: Better than the reference: the reference hides a Flying one's echo
while it fades in, then shows it at half at once to fade it out; the
engine keeps it hidden.

### HOF-014 Each Pokémon's sound, then its cry; an egg has none

The audio role `hall_of_fame_sound` plays as its front slides in, its cry
half a second later.

- **Given** a Flamon, an Aquamon and an egg, **when** the team's phase
  plays, **then** the sound and the Flamon's cry, the sound and the
  Aquamon's cry, then the sound alone.

Tests: `tests/hall_of_fame/hall_of_fame_screen_test.gd::test_each_one_s_sound_then_its_cry_an_egg_has_none`

### HOF-015 Six stars twinkle one after the other from the cry

From the cry, each of six stars starts a sixth of a second after the one
before, shows its sheet's frames 1 to 5 and back to 1, each 1/30 s, then
hides.

- **Given** a Pokémon, **when** drawn 0.05 s after its cry, **then** the
  first star shows its frame 2 and the second none; 0.34 s after, the
  first is gone.

Tests: `tests/hall_of_fame/hall_of_fame_screen_test.gd::test_its_stars_twinkle_one_after_the_other_from_the_cry`

### HOF-016 The graveyard comes between the team and the champion, the scene waiting for it

At the end of the team's phase the scene opens the screen `graveyard`
over itself (BTL-134) and hides; its clock stops until the graveyard
closes, then the champion's phase starts. With the Nuzlocke mode off or
nobody buried the graveyard closes at once, and the champion follows. A
graveyard that crossfades when alone opens and closes here at once.

- **Given** the mode on and a Leafmon buried, **when** the team's phase
  ends, **then** the graveyard shows, the scene hidden and still; once it
  closes, the champion's phase starts.
- **Given** nobody buried, **when** the team's phase ends, **then** the
  champion's phase starts at once.
- **Given** Studio's looks, **when** the graveyard opens in the scene and
  closes, **then** no crossfade runs.

Tests: `tests/hall_of_fame/hall_of_fame_screen_test.gd::test_the_graveyard_comes_between_and_the_scene_waits_for_it`,
`tests/hall_of_fame/hall_of_fame_screen_test.gd::test_with_nobody_buried_the_champion_follows_the_team_at_once`,
`tests/studio/hall_of_fame_look_test.gd::test_the_graveyard_opens_and_closes_in_it_without_a_crossfade`

Why: the reference draws its graveyard inside its Hall of Fame; the
engine's graveyard is a screen of its own (BTL-134), which the scene
opens, so that there is one graveyard.

### HOF-017 The champion's phase drops the trainer and the windows in, fades their words, then flies the team to its places

As the reference's: a ball, centred on the top left corner, fades in
(0.1 s) and turns a degree a frame; the trainer drops from y -96 to 102
(0.5 s); the champion's window from y -28 to 10 (0.5 s); 0.1 s; the
trainer's window from y 240 to 202 (0.5 s); 0.5 s; then the champion's
words, the trainer's name, the id and the play time fade in, each in 0.1
s, 0.4 s apart. Then each Pokémon flies to its place, in three rows of
two (x 99, 221, 69, 251, 38, 282; y 180, 150, 120), from the left or the
right in turn, the last made first; in 0.4, 0.4, 0.35, 0.35, 0.3 and 0.3
s, each followed by 0.5 s.

- **Given** a team of two, **when** drawn 0.35 s in, **then** the trainer
  is at y 3; 2.25 s in, the champion's words at half; 4 s in, the first
  Pokémon halfway from x 368 to 99; its phase lasts 5.6 s.

Tests: `tests/hall_of_fame/hall_of_fame_screen_test.gd::test_the_champion_drops_in_then_the_words_then_the_team_flies_to_its_places`

### HOF-018 Keys wait until all is shown; then confirm or cancel stops the music and closes it

- **Given** the scene, **when** confirm or cancel is pressed before the
  last Pokémon has rested, **then** it stays; after, the music stops and
  it closes.

Tests: `tests/hall_of_fame/hall_of_fame_screen_test.gd::test_keys_wait_until_all_is_shown_then_close_it_and_stop_the_music`

### HOF-019 Then twenty stars twinkle again and again, each somewhere else each time

Once all is shown, twenty stars start a sixth of a second apart, each
showing frames 1 to 5 and back to 1, a twelfth of a second each, then
coming back at another place drawn over 320 × 240.

- **Given** the end, **when** drawn just after, **then** the first star
  shows its frame 1 and the second none; after its twinkle, the first
  shows at another place.

Tests: `tests/hall_of_fame/hall_of_fame_screen_test.gd::test_then_twenty_stars_twinkle_again_and_again_each_somewhere_else`

### HOF-020 Its words: the welcome, each Pokémon's name and level, the champion's, the trainer's name, id and play time

Keys `wg.hall_of_fame.welcome` and `wg.hall_of_fame.champion`; the level
after `wg.summary.level`; the id as the trainer card's `wg.card.id`, five
digits; the play time `HH:MM`.

- **Given** Blaze at level 50 and the trainer Red, id 56789, 1 h 5 min
  played, **when** the scene opens, **then** "Blaze", "Lv. 50", "Red",
  "ID No. 56789" and "01:05".

Tests: `tests/hall_of_fame/hall_of_fame_screen_test.gd::test_its_words_say_each_pokemon_and_the_trainer`

### HOF-021 When the girl was played, the champion's words are hers

The champion's window says `champion_girl_text` (`wg.hall_of_fame.champion_girl`,
Studio's line 32:112) when the entry's trainer is the girl, else
`champion_text`.

- **Given** a victory won by the girl, **when** the scene opens, **then**
  its champion's words are `wg.hall_of_fame.champion_girl`'s; won by the
  boy, `wg.hall_of_fame.champion`'s.

Why: Better than the reference: it always says line 111, the champion as
a man, though Studio's texts give line 112 for a woman, which differs in
the languages that mark it (Italian "Campionessa", Spanish "Campeona").

Tests: `tests/hall_of_fame/hall_of_fame_screen_test.gd::test_the_champion_s_words_are_the_girl_s_when_she_was_played`

## In a Studio project

### HOF-030 Studio's `hall_of_fame` and `open_hall_of_fame` enter the Hall of Fame, then wait two frames

`open_hall_of_fame(music, mode)` and its other name `hall_of_fame`, both
optional: the music `audio/bgm/Hall-of-Fame` (the sound `hall_of_fame`)
and `league` by default; another file, that music; "" keeps the music
playing. The script waits until the scene closes, then two frames.

- **Given** a script `await hall_of_fame()`, **when** it runs, **then** a
  League victory is registered and shown to the sound `hall_of_fame`; the
  script goes on once the scene closes, two frames later.
- **Given** `open_hall_of_fame("audio/bgm/Victory-Road", &"title_defense")`,
  **when** it runs, **then** a title defense to the music `Victory-Road`;
  with "", the music is kept.

Tests: `tests/studio/hall_of_fame_words_test.gd::test_hall_of_fame_registers_a_league_victory_shows_it_then_waits_two_frames`,
`tests/studio/hall_of_fame_words_test.gd::test_open_hall_of_fame_takes_its_music_and_how_it_was_won`

### HOF-031 Studio's look draws the reference's pictures of `hall_of_fame/`

`studio_hall_of_fame_screen`: the black background; each type's
background `hall_of_fame/<n>` and its row `n` of `type_window` for both
windows (the name's mirrored), `n` the type's number in Studio's data;
the silhouette in the reference's colour for `n`; the stars, the ball,
`male` or `female` for the trainer; `text_window_congrats` and
`text_window` for the champion's and the trainer's windows; the words in
font 0, white with no shadow, the id after "ID No.:" (`wg.card.id_word`).

- **Given** a Fire Pokémon (number 2) and the boy, **when** the scene
  opens, **then** it shows `hall_of_fame/2`, the windows' row 2 (y 56),
  the silhouette (224, 56, 24), `male`, and "ID No.: 56789".
- **Given** the girl and a Flying Pokémon (number 10), **when** it
  opens, **then** `female`, `hall_of_fame/10` and row 10.

Tests: `tests/studio/hall_of_fame_look_test.gd::test_studio_s_hall_of_fame_draws_the_reference_s_pictures`,
`tests/studio/hall_of_fame_look_test.gd::test_a_girl_shows_the_female_picture_and_a_flying_one_its_own_number`

Why: the reference's own table of silhouette colours, which differs from
the types' colours of Studio's data.
