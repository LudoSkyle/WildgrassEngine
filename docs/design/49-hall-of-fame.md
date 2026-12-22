# Feature 49 — The Hall of Fame

The owner chose to build the Hall of Fame (2026-12-22), as the reference
has it: a record of each victory, and the scene that shows it.

## What the reference does

- **The record.** Each opening of its scene first registers a victory: a
  copy of every Pokémon of the party (eggs too), the play time as text
  (`HH:MM`), the date, and a mode (`league`, or `title_defense` for a
  champion who keeps the title). The list only grows, and is saved with
  the game. Nothing reads it back: no screen lists the past entries.
- **The word.** An event's script calls `open_hall_of_fame(bgm, mode)`
  (alias `hall_of_fame`), both optional: the music
  `audio/bgm/Hall-of-Fame` and `league` by default; an empty name keeps
  the music playing. The script waits until the scene closes, then 2
  frames.
- **The scene**, on a black background, in three phases:
  1. *Each Pokémon, one after the other.* 2 seconds of music first. Then
     its back picture crosses the screen from the right; a window "Hall of
     Fame" (32:109) slides in at the top, one with its name and level
     ("Lv." 27:29) at the bottom, both in its first type's row of
     `type_window`; its first type's picture (`hall_of_fame/<type>`, 320 ×
     240) fades in, a copy of it behind at half its opacity drifting left
     (not for Flying); its front picture slides in, a sound plays
     (`hall_of_fame_sound`), then its cry, while a silhouette of it in its
     type's colour slides in behind it and six stars twinkle in turn; then
     everything leaves. About 5.85 seconds a Pokémon.
  2. *The graveyard*, if the Nuzlocke mode is on and someone is buried:
     each buried Pokémon in grey, "In memory of: {name}".
  3. *The team and the champion.* A great ball fades in, centred on the
     top-left corner, and turns a degree a frame; the trainer's picture
     (`hall_of_fame/male` or `female`) drops in; a window "Congratulations
     on becoming Pokémon League Champion!" (32:111) drops from the top,
     one with the trainer's name, "ID No.:" (34:2) and five digits, and
     the play time rises from the bottom; their words fade in one by one;
     then each Pokémon flies in from a side to its place in three rows of
     two. Twenty stars then twinkle at random places, forever.
  A or B, once all is shown, stops the music and closes it.
- **How it is built.** Every sprite of the three phases is made at the
  opening, for every Pokémon at once (pictures, windows, texts), then
  moved by tweens chained in code, each phase blocking its own loop.

## What the engine does

### The record: `Wildgrass.hall_of_fame` (`WgHallOfFameService`)

- `register(mode := &"league") -> WgHallOfFameEntry`: adds an entry
  and returns it. A `WgHallOfFameEntry` holds `mode`, `team` (a copy of
  each Pokémon of the party, eggs too, the party's order), `seconds` (the
  play time, whole), `date` (the computer's time, Unix seconds), and the
  trainer as shown then: `trainer_name`, `trainer_id` (the five digits),
  `girl`. The reference keeps no trainer; the engine does, so that an
  entry shows who won even after a change of protagonist.
- `entries` (the first first), `last()`, `count(mode := &"")`.
- `enter(mode := &"league", music := &"", keep_music := false)`, awaited:
  registers, then opens the screen `hall_of_fame` on that entry and waits
  until it closes. `music` "": the audio role `hall_of_fame`.
- Saved as the part `hall_of_fame`: each entry with its team's
  `to_data()`. A new game has none. A Pokémon whose species left the game
  is kept and logged, as the graveyard's.

### The scene: the screen `hall_of_fame` (`WgHallOfFameScreen`)

Opened with `{entry, music, keep_music}`; no entry: the last one; none:
it closes at once. The three phases as the reference's, with its places
and its times (each an export, as the graveyard's), drawn by one function
of the time (`draw_at(seconds)`), so that a test reads any instant:

1. The entry's team, as above. Each Pokémon's cry is its own
   (`WgAudioService.cry`); an egg has none.
2. The graveyard **is the engine's own screen**, `graveyard` (feature 33,
   BTL-134), opened over this one: it closes by itself, at once with the
   mode off or nobody buried. No second graveyard. The clock of this
   screen stops while it is open and the next phase starts at its
   closing; this screen hides meanwhile and fades back in no time
   (`crossfade_back` 0), so that Studio's graveyard, which crossfades
   when alone, opens and closes at once here, as the reference's phase.
3. The entry's trainer and team.

Keys wait until all is shown; then confirm or cancel stops the music and
closes it. The map stands still meanwhile.

- **Pictures.** The engine's scene draws no picture of its own: the type's
  colour (`WgType.color`) fills the type's background, plain panels are
  the windows, and the stars, the ball and the trainer are exports left
  empty (the trainer: the look's `card` picture, as the trainer card's).
  Studio's look (`studio_hall_of_fame_screen`) draws the reference's
  `hall_of_fame/*` pictures, the type's by its row (`type_rows`), and
  the silhouette in the reference's own table of 19 colours (not the
  types' colours of Studio's data, which differ).
- **Sounds.** Audio roles `hall_of_fame` (music) and `hall_of_fame_sound`
  (effect), silent by default; Studio's sounds set them to the
  reference's files.
- **Texts.** New keys `wg.hall_of_fame.welcome` (32:109) and
  `wg.hall_of_fame.champion` (32:111), `wg.hall_of_fame.champion_girl` (32:112) when the girl was played, better than the reference's 111 for all (HOF-021); the level and the id reuse
  `wg.summary.level` and `wg.card.id_word`, the play time `HH:MM`.

### Studio: the word

`studio/studio_hall_of_fame_words.gd`, in the chain of Studio's words:
`open_hall_of_fame(music := "audio/bgm/Hall-of-Fame", mode := &"league")`
and `hall_of_fame`: the default music is the role, another name that
music, "" the music kept; then `enter()` and 2 frames' wait.

### How it loads

The screen's scene is read as the game starts, its look's pictures with
it (`_prepare`); an opening makes a picture, a silhouette and two windows
for each of the six at most, and the trainer's: no file read then. The
stars are 6 and 20 nodes, moved, not made again.

## Settings

| Setting | Default | Studio | Mirage |
|---|---|---|---|
| music | role `hall_of_fame`, silent | `audio/bgm/Hall-of-Fame` | its own, by the role |
| sound of each Pokémon | role `hall_of_fame_sound`, silent | `audio/se/hall_of_fame_sound` | its own |
| places and times | the reference's, on 320 × 240 | the same | the same |
| pictures | none (colours, panels) | `hall_of_fame/*` | its own scene |

## Gaps (written in the spec's Why)

- No screen lists the past entries (the main games' PC has one; the
  reference neither). The record is there for a game that adds one.
- No Champion Ribbon given on entering (the reference gives none).
- Studio's trainer card line "First entered Hall of Fame on:" is not
  shown (the reference's card does not show it).

## Questions

- 32:112 is the champion's line for a girl (only Italian differs:
  "Campionessa"); the reference always says 32:111. Proposed: 32:112 when
  the girl is played.
- Eggs: the reference enters them; Poképédia is silent, the other wikis
  could not be read. Kept as the reference.
