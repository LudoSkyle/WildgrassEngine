# Sound

This page states what the engine does for sound and music today, and why
where it differs from the reference. How to use them: the wiki's
[Play music and sounds](../wiki/Play-music-and-sounds.md). A trainer's eye
music, played over the map's: [trainers](trainers.md), TRN-049 and TRN-051.

## A sound and its file

### SND-001 A sound is its file's name in its kind's folder, a path inside it, or a full path

The folders are the `audio` config's, inside paths `audio`. A name with
no extension is looked for as `.ogg`, then `.mp3`, then `.wav`, as the
reference does.

- **Given** the effect `a`, `sub/b.wav` and `res://sounds/x.ogg`, **when**
  each is looked for, **then** it is `audio/effects/a.wav`,
  `audio/effects/sub/b.wav` and `res://sounds/x.ogg`; the effects' folder
  set to `se`, `a` is looked for in `audio/se/`.
- **Given** `x.ogg` and `x.wav`, `y.wav` and `y.mp3`, **when** `x` and `y`
  are looked for, **then** `x.ogg` and `y.mp3`.

Tests: `tests/audio/audio_test.gd::test_a_sound_is_its_file_s_name_a_path_inside_its_folder_or_a_full_path`,
`tests/audio/audio_test.gd::test_a_sound_s_file_is_looked_for_as_ogg_then_mp3_then_wav`

### SND-002 A missing sound is silence, reported once; a MIDI file is never played

- **Given** no effect `gone`, **when** it is played twice, **then**
  nothing sounds and it is reported once.
- **Given** a music `old.mid`, **when** it is asked twice, **then** it is
  not played, and "Godot does not play MIDI" is logged once.

Tests: `tests/audio/audio_test.gd::test_a_missing_sound_is_reported_once_and_midi_is_not_played`

### SND-003 A WAV in Microsoft ADPCM plays, decoded as it is loaded

Mono or stereo, up to the length its `fact` chunk gives, a last block cut
short included; a cry's too. A WAV Godot reads loads as it is; a broken
one is not decoded.

- **Given** an effect in MS ADPCM, stereo, **when** it is loaded, **then**
  it is 16-bit PCM, sample for sample what another decoder gives.
- **Given** a cry in MS ADPCM, **when** it is loaded, **then** it is its
  16-bit PCM.

Tests: `tests/audio/wav_decoder_test.gd::test_a_stream_loaded_from_an_ms_adpcm_file_plays_its_pcm`,
`tests/audio/wav_decoder_test.gd::test_a_cry_in_ms_adpcm_plays_its_pcm`,
`tests/audio/wav_decoder_test.gd::test_a_mono_wav_decodes_to_the_pcm_another_decoder_gives_up_to_its_fact_length`,
`tests/audio/wav_decoder_test.gd::test_a_stereo_wav_cut_short_padded_and_followed_by_a_chunk_decodes_its_last_block_too`,
`tests/audio/wav_decoder_test.gd::test_a_wav_godot_reads_or_a_broken_one_is_not_decoded`,
`tests/audio/wav_decoder_test.gd::test_a_wav_godot_reads_loads_as_it_is`

Why: Godot reads PCM and float WAVs only; the reference plays MS ADPCM
through its sound library, and a Studio project has such files, played
where they are.

### SND-046 A file is read as what its bytes hold; a name in another format finds the file of that name

A file not imported is read by its first bytes, as the reference's sound
library reads it: an Ogg page, a RIFF `WAVE`, an ID3 tag or an MPEG audio
frame of layer I to III (an MP3; an ADTS frame, AAC, is not), FLAC and
MIDI (not played); its extension when they say none. A name given with an
extension whose file is not there is looked for as its other formats, as
a name without one.

- **Given** an Ogg named `.mp3`, a WAV named `.ogg`, an MP3 with or
  without its tag named `.ogg` or `.wav`, an AAC frame, a RIFF of another
  kind, a file of one byte or none, **when** each is read, **then** ogg,
  wav, mp3; then its extension for the last four.
- **Given** a WAV named `.ogg` and an MP3 named `.ogg`, **when** each is
  loaded, **then** a WAV stream and an MP3 stream.
- **Given** only `pickaxe.mp3`, **when** `pickaxe.ogg` is looked for,
  **then** `pickaxe.mp3`; `both.wav` beside `both.ogg`, `both.wav`; a name
  with no file, itself.

Tests: `tests/audio/audio_test.gd::test_a_file_s_format_is_what_its_bytes_hold_else_its_extension`,
`tests/audio/audio_test.gd::test_a_file_not_imported_is_read_by_what_its_bytes_hold`,
`tests/audio/audio_test.gd::test_a_sound_named_in_another_format_than_its_file_s_is_found_by_its_name`

Why: Better than the reference: a script naming a sound by its file still
finds it once the import has named that file by what it holds.

### SND-004 Each kind of sound plays on its own bus, added when the game lacks it

- **Given** a game whose bus layout has `Master` only, **when** the sound
  starts, **then** `Music`, `Effects` and `Cries` exist, sending to
  `Master`; the music and the jingles play on `Music`, the ambience and
  the effects on `Effects`, the cries on `Cries`.

Tests: `tests/audio/audio_test.gd::test_it_adds_the_buses_a_game_lacks_and_plays_on_them`

Why: as the reference: a player who turns the music down expects the
fanfares to go down with it, and wind or rain are sound effects. Chosen by
Ludovic, 2026-12-11.

## Music and ambience

### SND-005 A new music crossfades with the one playing; the same one asked again goes on

Asked again, the music, or the ambience, takes the volume and pitch
asked, as the reference does; so does the one leaving, asked back
(SND-006).

- **Given** music `a` half faded in, **when** `a` is asked again, **then**
  it goes on, not restarted; **when** `b` is asked, **then** `b` fades in
  as `a` fades out.
- **Given** music `a` playing, **when** `a` is asked at volume 0.5 and
  pitch 1.5, **then** it goes on, not restarted, at 0.5 and 1.5.

Tests: `tests/audio/audio_test.gd::test_music_crossfades_comes_back_where_it_was_and_a_third_cuts_the_leaving`,
`tests/audio/audio_test.gd::test_a_music_asked_again_goes_on_at_the_volume_and_pitch_asked`

### SND-006 The music leaving, asked again, comes back up from where it was; a third one cuts it

- **Given** `b` crossfading over `a`, **when** `a` is asked, **then** `a`
  comes back up from its level and `b` leaves; **when** `c` is then
  asked, **then** `c` fades in over `a`, and `b` stops.

Tests: `tests/audio/audio_test.gd::test_music_crossfades_comes_back_where_it_was_and_a_third_cuts_the_leaving`

### SND-007 Music and ambience loop

- **Given** a music file, or an ambience file, with no loop of its own,
  **when** it plays, **then** it loops.

Tests: `tests/audio/audio_test.gd::test_music_crossfades_comes_back_where_it_was_and_a_third_cuts_the_leaving`,
`tests/audio/audio_test.gd::test_ambience_crossfades_apart_from_the_music`

### SND-048 A music or an ambience tagged with its loop plays to its loop's end and goes back to its start

An Ogg Vorbis file whose tags give `LOOPSTART` and `LOOPLENGTH` (in
samples, the names in any case) plays from its start to `LOOPSTART +
LOOPLENGTH`, then from `LOOPSTART`, over and over: the stream played is a
copy of the file's, its packets cut after the one holding the loop's end,
the last page's granule set there (the decoder trims that packet to it), and
Godot's `loop_offset` at `LOOPSTART`. A loop ending at the file's end keeps
the file whole. Tags missing, not whole numbers, a length of 0 or a loop
past the file's end, or headers that cannot be read: the file loops whole
(SND-007). A jingle or an effect is never cut. A WAV keeps its own loop
points (Godot's import), an MP3 loops whole.

- **Given** a stream whose first audio page ends at 2624 and whose next
  blocks are short, tagged with its loop from 1600 for 1250, **when** it is
  played as a music, **then** it ends with the second short block, its
  granule 2850, and loops back to 1600 (0.05 s at 32 kHz); the file's own
  stream untouched.
- **Given** a loop ending on a block, a page or the stream, **then** that
  block ends it, that page whole, or the stream whole.
- **Given** a setup header with one mode, clear bits before its count, a
  packet of no mode or no audio, **then** the blocks are read as Vorbis
  says: no mode bit, the count written, no sample.
- **Given** no tags, half of them, a length of 0, a negative or non-integer
  start, a loop past the end, a WAV, or headers that cannot be read,
  **then** nothing is cut.
- **Given** the same tagged file as the music, the ambience and a jingle,
  **then** the music and the ambience play the loop, the jingle the file.

Why: many game musics, Studio's among them, hold their loop in these tags,
and the reference plays them so; Godot's Ogg stream has a loop start but no
loop end, and its decoder trims the last packet to the stream's last
granule: a cut there ends the stream on the loop's sample. Measured on the
Sample's 30 tagged musics: the samples before the seam are the file's, those
after are its loop start's, to the sample at the mix rate (44.1 kHz); a file
at another rate is resampled, its seam within a millisecond.

Tests: `tests/audio/loop_points_test.gd::test_a_tagged_stream_ends_with_the_packet_of_its_loop_s_end_and_loops_to_its_start`,
`tests/audio/loop_points_test.gd::test_a_loop_ending_a_block_keeps_it_and_one_ending_the_stream_keeps_it_whole`,
`tests/audio/loop_points_test.gd::test_with_one_mode_no_mode_bit_is_read`,
`tests/audio/loop_points_test.gd::test_the_modes_are_counted_by_the_count_before_them`,
`tests/audio/loop_points_test.gd::test_a_packet_of_no_mode_or_no_audio_gives_no_sample`,
`tests/audio/loop_points_test.gd::test_no_loop_tags_a_loop_past_the_end_or_another_stream_give_none`,
`tests/audio/loop_points_test.gd::test_a_stream_whose_headers_cannot_be_read_gives_none`,
`tests/audio/loop_points_test.gd::test_the_music_and_the_ambience_play_their_loop_and_a_jingle_none`

### SND-008 The music and the ambience fade out over the time asked, or at once

`stop_music()` fades the music out over the config's `fade_seconds`.

- **Given** a music playing, **when** it is faded over 4 seconds, **then**
  one second in it is at three quarters, and at 4 seconds it stops.
- **Given** a music and an ambience, **when** each is faded over 0
  seconds, **then** both stop at once.

Tests: `tests/audio/audio_test.gd::test_music_and_ambience_fade_out_over_their_own_time_or_at_once`,
`tests/audio/audio_test.gd::test_music_crossfades_comes_back_where_it_was_and_a_third_cuts_the_leaving`

### SND-009 The ambience plays under the music, crossfaded apart from it

- **Given** music `a`, **when** ambience `b` is asked, **then** `b` fades
  in and `a` goes on.

Tests: `tests/audio/audio_test.gd::test_ambience_crossfades_apart_from_the_music`

### SND-010 The music and ambience memorized come back with their volume and pitch

- **Given** music `a` at volume 0.5 and pitch 1.5, ambience `b`,
  memorized, **when** another music plays, the ambience stops, then they
  are restored, **then** `a` plays at 0.5 and 1.5, and `b`.

Tests: `tests/audio/audio_test.gd::test_the_music_and_ambience_memorized_come_back_and_effects_stop`

### SND-011 A music played over another lets it come back after, until another music is asked

Played over twice, the first one under stays; another music asked, or
the music faded, leaves none under. Played over by a role, its sound's
volume and pitch; a role with no sound changes nothing.

- **Given** the map's music at 0.5, **when** a trainer's eye music plays
  over it, then the music is memorized, a battle's plays, and it is
  restored, **then** the map's comes back at 0.5.
- **Given** an eye music over the map's, **when** a town's music is asked,
  **then** restoring brings the town's.

Tests: `tests/audio/audio_test.gd::test_a_music_over_another_lets_it_come_back_after_until_another_is_asked`

## Jingles

### SND-012 A jingle pauses the music, which goes on where it was once the jingle ends

`jingle()` returns when it ends, and `jingle_finished` says it.

- **Given** music `a` playing, **when** a jingle plays, **then** `a` is
  paused; the jingle over, the music plays again.
- **Given** music `a` faded in, **when** a jingle plays and ends with no
  music asked meanwhile, **then** `a` goes on where it was, on the same
  player, at its level, not faded in again.

Tests: `tests/audio/audio_test.gd::test_a_jingle_pauses_the_music_which_goes_on_after_it_and_the_music_asked_meanwhile_starts`,
`tests/audio/audio_test.gd::test_a_jingle_with_no_music_asked_lets_the_same_music_go_on_where_it_was`

### SND-013 A music asked during a jingle starts once it ends

- **Given** a jingle over music `a`, **when** `b` is asked, **then**
  `music_name()` is `b` at once, `a` stays until the jingle ends, then
  `b` plays.

Tests: `tests/audio/audio_test.gd::test_a_jingle_pauses_the_music_which_goes_on_after_it_and_the_music_asked_meanwhile_starts`

### SND-014 A jingle cuts a crossfade short: the music leaving stops

- **Given** `b` crossfading over `a`, **when** a jingle plays, **then** `a`
  stops, and `b` waits, paused, at its level.

Tests: `tests/audio/audio_test.gd::test_a_jingle_cuts_a_crossfade_short_the_music_leaving_stops`

### SND-015 A jingle cut by another is said to have ended

- **Given** jingle `a` playing, **when** jingle `b` plays, **then**
  `jingle_finished` says `a`, and `b` plays.

Tests: `tests/audio/audio_test.gd::test_a_jingle_cut_by_another_says_so`

## Effects and cries

### SND-016 Four effects play at once; a fifth takes the first voice

`stop_effects()` stops them all.

- **Given** four effects playing, **when** a fifth plays, at volume 0.5
  and pitch 1.5, **then** it replaces the first.

Tests: `tests/audio/audio_test.gd::test_effects_take_a_free_voice_else_the_first`,
`tests/audio/audio_test.gd::test_the_music_and_ambience_memorized_come_back_and_effects_stop`

### SND-017 A cry is its form's, one at a time unless forced; a species with none is silent

- **Given** Pikachu's cry playing, **when** it is asked again, **then** it
  is refused; forced, it plays.
- **Given** a species with no cry, **when** its cry is asked, **then**
  nothing plays.

Tests: `tests/audio/audio_test.gd::test_a_cry_is_its_form_s_one_at_a_time_unless_forced`

### SND-057 A sound asked once the game's tree is freed is silent

- **Given** a music, an ambience, an effect and a cry playing, **when** the
  game's tree is freed and any sound is asked, faded, stopped or kept,
  **then** nothing plays, a cry says false, and no error is raised.

Tests: `tests/audio/audio_test.gd::test_a_sound_asked_once_the_players_are_freed_is_silent`

## Named sounds

### SND-018 A role plays its sound as its kind, with its volume and pitch

An empty name is silence; so is a role the config lacks, unreported.

- **Given** `bump`, an effect at volume 50 and pitch 120, and `theme`, a
  music, **when** each is played, **then** the effect sounds at pitch 1.2
  and `theme`'s music plays.
- **Given** `confirm` silent and no role `nothing`, **when** both are
  played, **then** nothing sounds and nothing is reported.

Tests: `tests/audio/audio_test.gd::test_a_named_sound_plays_as_its_kind_with_its_volume_and_pitch`

### SND-019 The engine's roles are always in the config, silent until given

A role of a kind other than music, ambience, jingle or effect is left
out, and said.

- **Given** an `audio.json` giving only `door` and a role of kind `noise`,
  **when** it is read, **then** `door` is given, `save` is there as a
  silent jingle, and the `noise` one is left out with a message.

Tests: `tests/audio/audio_test.gd::test_the_config_keeps_the_engine_s_roles_and_refuses_a_wrong_kind`

### SND-020 A screen's keys sound confirm, cancel and cursor; the pause menu sounds as it opens

- **Given** a screen open, **when** confirm, cancel, down and left are
  pressed, **then** `confirm`, `cancel`, `cursor` and `cursor` sound.
- **Given** the map, **when** the pause menu opens, **then** `menu`
  sounds.

Tests: `tests/audio/roles_test.gd::test_a_screen_s_keys_and_the_menu_opening_sound`

### SND-021 A key a screen takes quietly makes no sound

- **Given** a screen taking cancel quietly, **when** cancel is pressed,
  **then** the screen gets it and nothing sounds; the next one, taken as
  any other, sounds.

Tests: `tests/audio/roles_test.gd::test_a_key_a_screen_takes_quietly_makes_no_sound`

### SND-022 A screen refusing what was asked plays the buzzer

- **Given** the party screen with an egg alone, **when** confirm is
  pressed, **then** `buzzer` sounds and nothing is asked.
- **Given** the bag with no item, **when** sorting is asked, **then**
  `buzzer` sounds.

Tests: `tests/party/party_screen_test.gd::test_without_a_cancel_choice_the_cancel_key_answers_and_nothing_to_offer_buzzes`,
`tests/bag/bag_screen_sort_test.gd::test_one_item_offers_the_search_only_and_nothing_at_all_the_buzzer`,
`tests/options/options_screen_test.gd::test_a_key_that_changes_nothing_makes_no_sound_and_a_value_at_its_end_buzzes`

### SND-023 A door used and a game saved each sound

- **Given** a door, **when** it is used, **then** `door` sounds.
- **Given** a door drawn opening (MVE-148), **when** it opens, **then** its
  `open_sound`, else `door`, sounds; **when** it shuts, its `close_sound`,
  if any; **when** it is used, nothing.
- **Given** a game, **when** it is written, **then** the `save` jingle
  plays.

Tests: `tests/audio/roles_test.gd::test_a_door_and_a_save_sound`,
`tests/audio/roles_test.gd::test_a_door_drawn_opening_sounds_as_it_opens_and_shuts_not_as_it_is_used`

### SND-024 Walking into something sounds, again at its pace while it goes on; a jump sounds

The pace is the config's `bump_seconds`.

- **Given** the player held against a wall, **when** it bumps, **then**
  `bump` sounds, again `bump_seconds` (0.3 s) later and not before; let
  go, no more.
- **Given** a ledge below the player, **when** it steps down, **then**
  `jump` sounds.

Tests: `tests/audio/roles_test.gd::test_bumping_sounds_again_at_its_pace_while_it_goes_on_and_a_jump_sounds`

### SND-025 An item given plays its jingle, and the message waits for it

`key_item` for a pocket that reveals (the key items), else `tm` for an
item of kind `tech`, else `berry` for a berry, else `item`; a role
with no sound named plays `item`.

- **Given** "Here.[give=potion]", **when** the message is written and
  confirm pressed, **then** `item` plays and the message stays until the
  jingle ends.
- **Given** a bell of the key items, **when** it is received, **then**
  `key_item` plays.

Tests: `tests/audio/roles_test.gd::test_an_item_given_plays_its_jingle_and_the_message_waits_for_it`,
`tests/audio/roles_test.gd::test_a_tm_and_a_berry_given_play_their_own_jingle_else_the_item_s`

## In messages

### SND-026 A message's jingle and sound tags play, and the message waits for the jingle

- **Given** "Ding![sound=bell] Fanfare![jingle=fanfare]", **when** it is
  written, **then** `bell` and `fanfare` play; confirm does not close it
  before the jingle ends.

Tests: `tests/audio/roles_test.gd::test_the_jingle_and_sound_tags_of_a_message`

### SND-027 A message's cry tag plays the cry

- **Given** Pikachu's cry playing, **when** "Goélise ![cry=wingull]" is
  written, **then** Wingull's cry plays over it.

Tests: `tests/audio/audio_test.gd::test_a_message_s_cry_tag_plays_the_cry`

## Places

### SND-028 Each map plays its music and ambience; two maps with the same music keep it going

A map with no music, and nothing to keep, is silent.

- **Given** the town (music `town`, ambience `wind`) half faded in, **when**
  the player goes to the square (music `town`, no ambience), **then** the
  same music goes on at its level, and no ambience is asked.
- **Given** the house (music `house`), **when** the player goes to a quiet
  map, **then** no music.

Tests: `tests/audio/places_test.gd::test_each_map_plays_its_music_and_ambience_and_two_maps_keep_the_same_one`

### SND-029 A map with no music of its own may keep the one playing

`keep_music`: the music goes on, not restarted; `keep_ambience` the same
for the ambience, apart.

- **Given** the town's music half faded in, **when** the player goes to a
  porch with no music and `keep_music`, **then** the town's goes on at its
  level, and its ambience, not kept, is no longer asked.
- **Given** the town's wind, **when** the player goes to a hall with
  music `house` and `keep_ambience`, **then** `house` plays over the wind.

Tests: `tests/audio/places_test.gd::test_a_map_without_music_of_its_own_may_keep_the_one_playing`,
`tests/audio/places_test.gd::test_the_ambience_is_kept_apart_from_the_music`

### SND-049 A map plays its music and its ambience at its own volume and pitch

`music_volume`, `music_pitch`, `ambience_volume`, `ambience_pitch`, 1 the
file's own; on arrival, crossing, and when the map's sounds play again. The
same music on the next map goes on, at that map's. The music under a ride
comes back at the volume and pitch it played at, a game loaded too.

- **Given** a map playing `town` at 0.5 and pitch 1.5 and `wind` at 0.25
  and pitch 0.75, **when** the player arrives, **then** both play so; on
  the square (`town`, 1), the same music goes on at 1.
- **Given** those sounds played otherwise, **when** the map's sounds play
  again, **then** at the map's volume and pitch.
- **Given** a ride started in the town, then that map passed, **when** it
  ends on a porch keeping the music, **then** `town` plays at 0.5 and 1.5; over a music at 0.25 and
  0.75, saved and loaded, that music at 0.25 and 0.75; a save naming the
  music under the ride alone gives it at 1.

Why: Studio, and the reference, play a map's music and ambience at the
volume and pitch the map gives; the import read them and played them at
100 (SND-041).

Tests: `tests/audio/places_test.gd::test_a_map_plays_its_music_and_ambience_at_its_own_volume_and_pitch`,
`tests/audio/places_test.gd::test_the_music_under_a_ride_comes_back_at_its_volume_and_pitch`

### SND-030 A map's own music wins over keeping; the first map keeping nothing is silent

The first map of a new game; a game loaded plays what it was saved with
(SND-043).

- **Given** a game just started, **when** the player arrives on a porch
  keeping the music, **then** nothing plays; on a map with music `house`
  and `keep_music`, `house` plays.

Tests: `tests/audio/places_test.gd::test_a_map_s_own_music_wins_over_keeping_and_keeping_nothing_plays_nothing`

### SND-031 The title's music crossfades into the first map's

- **Given** the title playing the `title` config's music, **when** the
  first map shows, **then** its music fades in as the title's leaves.

Tests: `tests/audio/places_test.gd::test_the_title_plays_its_music_crossfaded_into_the_first_map_s`

### SND-032 Crossing into a linked map plays its music

- **Given** the west map (music `town`) linked to the east (music `house`),
  **when** the player crosses, **then** `house` plays.

Tests: `tests/audio/places_test.gd::test_crossing_into_a_linked_map_plays_its_music`

### SND-043 A game loaded plays the music and the ambience it was saved with

Over its map's: those playing when it was saved, at their volume and
pitch, silence too; the music under a music played over, or asked during a
jingle, as `memorize()` keeps it; the music under the ride's, given back
when the ride ends. A save that kept none leaves the map's.

- **Given** a game saved on a porch keeping the town's music, **when** it
  is loaded from the title, **then** the town's music plays, not the
  title's.
- **Given** a game saved in the house with an event's music at 0.5 and
  pitch 1.5, and the wind at 0.25, **when** it is loaded, **then** that
  music plays at 0.5 and 1.5, not the house's, and the wind at 0.25.
- **Given** a game saved surfing on the porch, the town's music under the
  ride's, **when** it is loaded from the title and the ride ends, **then**
  the town's music plays.

Tests: `tests/audio/places_test.gd::test_a_game_loaded_plays_the_music_and_ambience_it_was_saved_with`,
`tests/audio/places_test.gd::test_a_save_that_kept_no_music_leaves_the_map_s`,
`tests/audio/places_test.gd::test_a_game_saved_on_a_ride_gives_back_the_music_under_it_once_loaded`

### SND-044 What `memorize()` kept is saved with the game; a new game keeps none

A game loaded gives back what it had memorized, whatever was memorized
since; a save that memorized nothing, or a new game, keeps nothing, and
`restore()` then plays silence.

- **Given** an event's music at 0.5 and pitch 1.5 and the wind at 0.25
  memorized, then the town's music, **when** saved, another memorized,
  and loaded, **then** the town's plays, and `restore()` gives back that
  music and the wind.
- **Given** something memorized, **when** a save that kept nothing is
  loaded, or a new game starts, **then** `restore()` plays nothing.

Tests: `tests/audio/places_test.gd::test_what_memorize_kept_is_saved_and_a_new_game_keeps_none`

Why: the reference keeps its memorized music and ambience in the game's
system state, which it saves.

### SND-042 The map's sounds play again as on arrival; a map naming none keeps them

`play_map_sounds()`, the reference's `autoplay`: the music of the map's
role if the engine plays it, else the map's own, and its ambience. A map
naming no music, or no ambience, leaves the one playing.

- **Given** an event's music and no ambience on a map with both, **when**
  its sounds play again, **then** the map's music and ambience play; with
  the surf role, the surf's music.
- **Given** a map naming no music, **when** its sounds play again,
  **then** the music playing goes on; a role with no music the engine
  plays gives the map's own.

Tests: `tests/audio/places_test.gd::test_the_map_s_sounds_play_again_its_role_s_music_and_a_map_naming_none_keeps_them`

## Volumes

### SND-033 The music, effects and cries volumes are each their bus's, 0 muting it

The options' default order: `message_speed`, `message_frame`,
`battle_style`, `menu_style`, `music_volume`, `effects_volume`,
`cries_volume`, `language`, `autosave`, `controls`.

- **Given** the three volumes, **when** the music is set to 50 and the
  cries to 0, **then** the `Music` bus is at half, `Cries` is muted, and
  `Effects` is untouched.

Tests: `tests/audio/audio_test.gd::test_three_volumes_each_their_bus_s_and_the_default_order`

### SND-034 The single volume is the `Master` bus's

- **Given** the `volume` option, **when** it is set to 50, then 0,
  **then** `Master` is at half, then muted.

Tests: `tests/options/options_test.gd::test_the_engine_s_options_apply_to_the_dialogue_the_sound_and_the_language`

## Under a video

### SND-050 A video pauses the music, which goes on where it was once it ends

- **Given** a music playing, **when** a video plays, **then** the music
  is paused and the ambience is not; once the video ends, the music goes
  on, the same.
- **Given** a video skipped, missing or that cannot play, **then** the
  music is not left paused.

Tests: `tests/video/video_screen_test.gd::test_a_video_plays_to_its_end_the_music_paused_meanwhile_then_going_on`,
`tests/video/video_screen_test.gd::test_a_key_stops_it_only_after_its_delay`,
`tests/video/video_screen_test.gd::test_a_video_missing_or_not_a_video_is_logged_and_closes_at_once`,
`tests/video/video_screen_test.gd::test_a_video_that_cannot_play_is_logged_and_closes`

Why: the reference stops the music as a video starts and never plays it
again; the map stays silent until the next map's music.

### SND-051 The first message the action key starts sounds `talk`

Whatever answers the key: a character, a sign, an event, a tile's words.
A bump or a step before that message lets it go.

- **Given** the player talking to a character, **when** its first message
  opens, **then** `talk` sounds, not for the next one; nor for a message
  opening by itself, after a bump or a step.

Tests: `tests/audio/roles_test.gd::test_the_first_message_the_action_key_starts_sounds_not_one_after_a_bump_or_a_step`

Why: the reference sounds only as a message goes on, its first one
opening in silence. Chosen 2026-12-22.

### SND-055 A shiny Pokémon coming into battle sounds `shiny`

An effect, silent until the game names it, as its sparkles start
(BTL-241), whether or not it has any. Studio's sound design names it
`shiny` too (SND-035).

- **Given** a wild shiny Flamon, **when** it has slid in, **then** `shiny`
  right after its cry; none for one not shiny.

Tests: `tests/battle/shiny_screen_test.gd::test_nothing_named_the_sound_alone`,
`tests/battle/shiny_screen_test.gd::test_one_not_shiny_neither_sparkles_nor_sounds`

### SND-056 A critical capture sounds `critical_capture` as its ball is thrown

An effect, silent until the game names it, with `send_out`; the rest is
any throw's (BTL-096), its one shake (CAT-022). The Studio import names
none.

- **Given** a ball that catches critically, **when** thrown, **then**
  `send_out` and `critical_capture` at once, then the ball's own sounds,
  one shake; a throw that is not critical, none.

Tests: `tests/battle/ball_screen_test.gd::test_a_critical_capture_sounds_as_it_is_thrown_the_rest_as_any_other`,
`tests/battle/ball_screen_test.gd::test_a_ball_caught_its_way_and_timings_are_the_reference_s`

Why: the main games whistle as such a ball is thrown; the reference plays
nothing of its own, and its project has no sound for it. A game names one
if it has one. Chosen 2026-12-22.

## A Studio project

### SND-035 Studio's sound design becomes the engine's named sounds

Its folders `bgm`, `bgs`, `me`, `se`; `decision` → `confirm`, `menu`
and `talk` unless the project names them; `receiveKeyItem` → `key_item`,
`receiveBerry` → `berry`; `tm`, not in the sound design, the reference's
own file `audio/me/rosa_tmobtained.ogg`; `dowsing`, the dowsing machine's
item found, the reference's `audio/se/nintendo` (STU-150); every other
one under its own name in snake case, the background musics as music;
one with no name left out.

- **Given** Studio's `decision`, `receiveKeyItem`, `receiveBerry`,
  `battleStart`, `acroBike` and an empty `gameOver`, **when** the project
  is read,
  **then** `confirm`, `menu` and `talk` are `decision`'s, `key_item` a jingle,
  `berry` is `receiveBerry`'s, `tm` the reference's file,
  `battle_start` plays `battleStart`'s file, `acro_bike` is a music, and
  there is no `game_over`.
- **Given** Studio's `machBike` and `surf` musics, **then** they are the
  rides' `bike` and `surf` (feature 36), and there is no `mach_bike`.
- **Given** Studio's `megaEvolve`, **then** it is the battle's
  `mega_evolve` (feature 33).
- **Given** Studio's `eggMove`, **then** it is the hatching's `egg_move`
  effect (feature 26).
- **Given** no sound design, **then** `dowsing` plays the reference's
  `audio/se/nintendo`; left out when that file is not found.

Tests: `tests/studio/layer_test.gd::test_studio_s_sound_design_becomes_the_engine_s_named_sounds`,
`tests/studio/layer_test.gd::test_a_menu_sound_the_project_names_is_kept`,
`tests/studio/surfing_test.gd::test_studio_s_ride_musics_are_the_rides_roles_the_mach_bike_s_the_bike_s`,
`tests/studio/sounds_test.gd::test_a_berry_s_jingle_is_receive_berry_s_and_a_tm_s_the_reference_s_own_file`,
`tests/studio/sounds_test.gd::test_the_mega_evolution_s_sound_is_the_mega_evolve_role`,
`tests/studio/hatching_look_test.gd::test_studio_s_egg_sound_is_the_egg_move_role`,
`tests/studio/sounds_test.gd::test_the_dowsing_machine_s_sound_is_the_reference_s_own_file`

### SND-036 A Studio sound is found whatever the case of its name

- **Given** Studio's cursor named `audio/se/Choose.wav` and the file
  `choose.wav`, **when** the project is read, **then** the cursor plays
  `choose.wav`.

Tests: `tests/studio/layer_test.gd::test_studio_s_sound_design_becomes_the_engine_s_named_sounds`,
`tests/studio/data_import_test.gd::test_the_sound_design_s_files_copied_into_the_game_unless_it_has_its_own`,
`tests/studio/particles_test.gd::test_a_sound_named_in_another_case_is_found_and_copied_under_its_file_name`

Why: Studio's sample names files in another case than theirs, which works
only where the case does not matter; a game exported tells case apart.

### SND-037 Studio's title music is the title's

- **Given** Studio's title scene with `bgmName` `audio/bgm/title.ogg`,
  **when** the project is read, **then** the title plays it.

Tests: `tests/studio/layer_test.gd::test_studio_s_sound_design_becomes_the_engine_s_named_sounds`

### SND-038 Studio's one volume option is shown as the three

- **Given** Studio's options in the order message speed, volume, battle
  style, **when** the project is read, **then** the order is
  `message_speed`, `music_volume`, `effects_volume`, `cries_volume`,
  `battle_style`, `menu_style`, `language`.

Tests: `tests/studio/layer_test.gd::test_studio_s_configs_become_the_engine_s`,
`tests/studio/options_order_test.gd::test_studio_s_order_keeps_a_language_it_names_once_and_none_given_leaves_the_engine_s`

Why: Studio has one volume; the three volumes apart were kept, in
Studio's order. Chosen by Ludovic, 2026-12-07.

### SND-039 The import copies the sound design's files into the game, unless the game has its own config

A sound with no file, or one Godot does not play, is left out and said. A
game with its own `audio` config keeps it; only the roles it lacks are
added. No sound design writes no config.

- **Given** Studio's cursor, decision, key item, a missing buzzer and a
  MIDI shop sound, **when** the sound design is imported, **then** the
  game's `audio.json` holds `cursor`, `confirm`, `menu` and `key_item`,
  their files copied, and the other two are said, left out.
- **Given** a game whose `audio.json` sets `cursor`, **when** it is
  imported again, **then** its cursor and `fade_seconds` stay, and a role
  it lacks is added.

Tests: `tests/studio/data_import_test.gd::test_the_sound_design_s_files_copied_into_the_game_unless_it_has_its_own`,
`tests/studio/data_import_test.gd::test_no_sound_design_writes_no_audio_config`

### SND-040 Each sound the import copies is written decoded when it is in MS ADPCM, plain when its header is extensible

Copied once; written again when an older import left it as it was. A WAV
whose extensible header holds PCM or float is written with a plain
header, its samples the same. A broken one is not written; another codec
Godot does not read (IMA ADPCM, µ-law, A-law, an extensible header holding
another) is left out and said. The sound design's, the cries, the maps',
their events' and routes', and the particles' sounds alike.

- **Given** a Studio effect in MS ADPCM, **when** it is imported, **then**
  the game's copy is 16-bit PCM; imported again, it is not written again;
  an undecoded copy left by an older import, it is written decoded.
- **Given** Studio's buzzer in IMA ADPCM, **when** the sound design is
  imported, **then** it is not copied, and said once; a WAV in µ-law,
  A-law, or with an extensible header holding µ-law or too short to say,
  is not played either.
- **Given** a WAV whose extensible header holds PCM, a `fact` chunk before
  its samples, **when** it is written, **then** a plain PCM header, the
  same rate and size, its samples, which Godot reads; written again, not;
  a copy an older import left as it was, written again plain. Float stays
  float.

Tests: `tests/studio/sounds_test.gd::test_a_wav_in_ms_adpcm_is_written_decoded_once_and_a_copy_left_undecoded_written_again`,
`tests/studio/sounds_test.gd::test_godot_plays_oggs_mp3s_and_the_wavs_it_reads_or_the_import_decodes`,
`tests/studio/sounds_test.gd::test_a_wav_with_an_extensible_header_is_written_plain_once_and_a_copy_left_written_again`,
`tests/studio/sounds_test.gd::test_another_sound_is_copied_as_it_is_once`,
`tests/studio/sounds_test.gd::test_a_broken_wav_in_ms_adpcm_is_not_written`,
`tests/studio/sounds_test.gd::test_the_sound_design_and_cries_are_written_decoded_and_decoded_again_on_a_new_import`,
`tests/studio/sounds_test.gd::test_a_cry_in_ms_adpcm_is_written_decoded`,
`tests/studio/sounds_test.gd::test_the_maps_music_and_their_events_sounds_are_written_decoded`,
`tests/studio/sounds_test.gd::test_a_particle_s_sound_in_ms_adpcm_is_written_decoded`

### SND-041 A Studio map's music and ambience are the files Studio finds, copied into the game

A map naming no music keeps the one playing; one missing, or a MIDI, is
silent and said. Each plays at Studio's volume and pitch, its 100 the
engine's 1 (SND-049).

- **Given** a map with music `Town Theme.ogg` and ambience `Wind`, **when**
  it is imported, **then** both files are copied, and the map plays
  `Town Theme.ogg` and `wind.ogg`; the music at volume 70 and pitch 120
  plays at 0.7 and 1.2.
- **Given** a map with no music and a missing ambience, **when** it is
  imported, **then** it keeps the music playing, and has no ambience.

Tests: `tests/studio/maps_data_test.gd::test_a_map_s_music_and_ambience_are_the_files_studio_finds_copied_into_the_game`,
`tests/studio/maps_data_test.gd::test_a_map_naming_no_sound_keeps_the_one_playing_one_missing_or_unplayed_is_silent`

### SND-047 The import names each sound by what its bytes hold

Studio's file holding another format than its extension says (an MP3
named `.ogg`) is written with its bytes' extension, and named so wherever
the game names it: the sound design, the cries, the trainers' musics, the
maps' music and ambience, their events' and routes' sounds, the
particles'. Its format, not its extension, says whether Godot plays it. A
game imported before: a role it named as Studio's file is named by its
bytes, its volume and pitch kept; the copy left under Studio's name, the
same bytes, is removed with its `.import`; a file of the game's own, of
other bytes or another name, is kept.

- **Given** Studio's `pickaxe.ogg` holding an MP3 and `dynamite.ogg` an
  Ogg, **when** the sound design is imported, **then** `pickaxe.mp3` and
  `dynamite.ogg`.
- **Given** a game whose `audio.json` names `pickaxe.ogg`, its copy left,
  **when** it is imported again, **then** it names `pickaxe.mp3` at its own
  volume, and `pickaxe.ogg` and its `.import` are gone; its `mine.ogg`
  stays.
- **Given** a map's music, an event's sound, a route's, a battle music, a
  cry, a trainer's music and a particle's, each an MP3 named `.ogg`,
  **when** they are imported, **then** each `.mp3`, and named so.

Tests: `tests/studio/sounds_test.gd::test_a_sound_is_named_and_played_by_what_its_bytes_hold`,
`tests/studio/sounds_test.gd::test_an_mp3_named_ogg_is_written_mp3_an_earlier_copy_of_it_removed_not_another`,
`tests/studio/sounds_test.gd::test_the_sound_design_s_mp3_named_ogg_is_written_mp3_and_a_game_imported_before_renamed`,
`tests/studio/sounds_test.gd::test_an_event_s_sound_music_and_route_s_sound_named_by_their_bytes`,
`tests/studio/sounds_test.gd::test_a_map_s_events_sounds_and_a_cry_and_a_particle_s_are_written_by_their_bytes`,
`tests/studio/sounds_test.gd::test_a_particle_s_sound_is_taken_and_written_by_its_bytes`,
`tests/studio/maps_data_test.gd::test_a_map_s_music_holding_an_mp3_named_ogg_is_named_mp3`,
`tests/studio/trainers_import_test.gd::test_a_music_holding_an_mp3_named_ogg_is_copied_and_named_mp3`

Why: Godot imports a file by its extension and refuses an MP3 named
`.ogg`, which the reference plays by what it holds (the mining game's
sounds).

### SND-045 A role prepared is read then, and played as read

`prepare(role)` reads the role's sound into the kept streams, as its kind
does (music and ambience looping); a role without a sound does nothing.

- **Given** the roles door, save, a music and an ambience, a role erased
  and one unknown, **when** each is prepared, **then** the four are read,
  the music and the ambience looping; door played after plays the stream
  read, nothing read again.

Tests: `tests/audio/roles_test.gd::test_a_role_prepared_is_read_then_played_as_read`
