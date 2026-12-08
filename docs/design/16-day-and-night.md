# Feature 16 — Day and night

Status: implemented.

The hour of the game, the moments of the day it falls in, the tint they
give the maps outside, the tone of the screen of a set of tones, the
lights that come on at night, and the story conditions that follow them.

## The hour

```gdscript
Wildgrass.daytime.hour()          # 18.5 at half past six
Wildgrass.daytime.moment()        # &"dusk"
Wildgrass.daytime.forced_hour = 23.0   # debug and tests; -1: the hour again
```

- The `daytime` config's `source`: `real`, the player's clock (it is night
  in the game when it is night at home); or `game`, an hour of its own that
  starts at `start_hour` and moves `minutes_per_second` game minutes each
  second of the game clock (feature 0: paused with the game, sped up with
  it), saved with the game (a part, `daytime`), a new game at
  `start_hour`. `day()`: the days gone by since the game started (`game`), or
  the day of the year (`real`); `weekday()`: 0 for Monday to 6.
- `forced_hour`, not saved, wins over both.

## Moments

The config's `moments`, each `{tint, light}`, and `keys`, the day as marks
`[hour, moment]` in order: between two marks the tint and the light glide
from one to the other; two marks of the same moment make a plateau. By
default, Pokémon Mirage's day:

| Moment | Tint | Light | Fully |
|---|---|---|---|
| `night` | dark blue `(0.38, 0.44, 0.78)` | 1 | 20:30 to 5:30 |
| `dawn` | rosy `(0.96, 0.86, 0.92)` | 0 | 6:30 |
| `day` | none | 0 | 7:30 to 17:30 |
| `dusk` | orange `(1, 0.76, 0.58)` | 0 | 19:00 |

- `tint(hour)`, `light(hour)`: the glide at that hour (now by default);
  `moment(hour)`: the moment of the last mark reached. A tint is a colour,
  `"#rrggbb"` or `[r, g, b]`. Marks out of order, or of a moment the config
  lacks, are logged and left out.
- Signal `moment_changed(old, new)` as the hour crosses a mark of another
  moment.
- A story condition reads it: `time:night`, `!time:day` (feature 7).

## The maps outside

`WgMap` gains `outside` (false) and `shade` (white). While the current map
is outside, everything the maps draw (the maps, the player, the
characters) is tinted by the moment's tint times the map's shade: a wood in
half-light darkens day and night alike. A map inside is never tinted;
screens never are.

Two shader globals follow each frame, for a game's shaders (windows lit at
night, a haze that fades): `day_tint` (the tint, white inside) and
`night_light` (the light, 0 inside). The engine declares them unless the
project does. `map_tint()` and `map_light()` give them; the tint is a
`CanvasModulate` under the maps' host (`canvas_modulate`).

## Sets of tones

A game may tone the screen over the day as the reference does, with the
screen's tone (feature 21: red, green and blue added, -255 to 255, gray 0
to 255) rather than a tint multiplied: a gray dusk, a warm sunrise a
multiplication cannot give. The config's `tone_sets`, name -> a set:

- `tones`: marks `[hour, [red, green, blue, gray]]` in order;
- `glide`: true, the tone glides minute by minute from a mark to the next
  (the day going round); else each mark's tone holds until the next;
- `keys`: the moments' own marks while the set is chosen (their flags,
  values and `time:` following), else the config's `keys`.

```gdscript
Wildgrass.daytime.tone_set = &"platinum_daynight"   # kept in the save
Wildgrass.daytime.tone(7.5)    # the set's tone at half past seven
Wildgrass.daytime.map_tone()   # the tone shown now
```

- `tone_set`: the set chosen, saved with the game (the part `daytime`); a
  new game takes the config's `tone_set` (empty: none, the tints alone, as
  Pokémon Mirage). A set the config lacks is refused, logged.
- Shown over the maps outside only, none inside. When the set's tone
  changes it goes there over a third of a second (20 ticks, as the
  reference); on another map, a new game or a game loaded it shows at once.
- A scene's tone (command 223) is added to it and takes its place as it
  comes (`screen.day_share`): the day's tone goes, and comes back as the
  scene's goes neutral. The reference writes both into the same tone, so
  the clock wipes a scene's tone at its next change; here it lasts.
- The weather's tone is the weather's own (feature 17): a sunny day adds
  the sun's over the set's, as it does over a tint.

## Lights at night

`WgNightLight`, a `PointLight2D` the engine fills with a soft round glow
of `radius` pixels (made in code, no asset) when it has no texture: its
energy is `brightness` times the moment's light outside (0 inside), so it comes on as night falls and goes out as it leaves; `flicker`
and `reach` make a flame waver (0: steady). A street lamp, a window's glow
are scenes of the game with one inside.

## The `daytime` config

`config/daytime.json`:

| Field | Default |
|---|---|
| `source` | `real` |
| `start_hour` | 12 |
| `minutes_per_second` | 1 |
| `moments`, `keys` | above |
| `moment_flags` | none: moment -> the story flags on during it, the other moments' cleared (feature 31) |
| `moment_values` | none: moment -> the story values set as it starts (`{"variable_17": 0}`) |
| `tone_sets`, `tone_set` | none: above |

## A Studio project

Studio keeps its day and night in its RPG Maker switches and variables and
its tone sets in code, not in its data. The Studio layer gives them as the
reference's (`studio_daytime.gd`), and the import writes them into the
game's `daytime` config:

- its switches of the moments, read by its events and its wild groups:
  `moment_flags` (feature 31), switch 10 on and 11 day, 12 night, 13 dawn,
  14 dusk; its variable 17 (`moment_values`): 0 night, 1 dusk, 2 dawn, 3
  day;
- its moments untinted (white), its tones doing the work, and its hours:
  the night from 22, the dusk from 19, the day from 11, the dawn from 7;
- its six sets: `default` (a new game's) and `summer`, its five tones (the
  night, the dusk, the night after midnight, the day, the dawn) changing at
  those hours; `fall` and `spring`, the same tones at 19, 17, 11 and 9;
  `winter`, a tone each hour gliding, at 17, 16, 12 and 10 (the reference
  calls its tones a trial); `platinum_daynight`, a tone each hour gliding.
- The reference gives `platinum_daynight` no hours of its own: its moments
  keep the default ones, and its night switch comes two hours after its
  tones show the night. Ours follow its tones: the night from 20, the dusk
  from 17, the day from 8, the dawn from 5.
- The word `pokemon_party.tint_time_set` (`$pokemon_party.tint_time_set =
  :platinum_daynight`) reads and sets `Wildgrass.daytime.tone_set`.
- The real hour, as Studio uses by default.
- A map is outside, its tone shown, as the reference's switch 20 says:
  its zone lets the player fly from it and does not keep warps out
  (`isFlyAllowed`, not `isWarpDisallowed`); written by the map importer.

## Pokémon Mirage, step by step

| In Pokémon Mirage | In the engine |
|---|---|
| the machine's hour | `source` `real` |
| night, dawn, day, dusk; the marks `KEYS`, gliding, plateaus | the default `moments` and `keys` |
| `metadata/daylight` on a map outside, a `CanvasModulate` added | `WgMap.outside` |
| `metadata/shade` multiplying the tint | `WgMap.shade` |
| interiors and the interface never tinted | the same |
| `night_light`, `day_tint` shader globals, set each frame | the same |
| street lamps and window glows: `light()`, flicker, reach, a glow without asset | `WgNightLight` in the game's scenes |
| windows lit by a shader on the house tiles, the haze over the outside | the game's shaders, reading the globals |
| Debug → Hour, `set_hour()`, not saved | `forced_hour` (the debug tools, feature 20) |
| tests at noon | the tests set `forced_hour` |

## Later

- Seasons, a calendar of months: when a game needs them.

## Tests

Maps, configs and lights are built by the tests; the hour is forced or the
game's own advanced by hand; the shader globals are recorded, the rendering
server keeping no value headless.
Covered: the player's clock and weekday, a forced hour winning, the game's
own hour moving with the game clock and counting days, never going back;
the tint and the light gliding and holding, the moment of the last mark,
the day going round before the first mark and after the last; tints as
text and numbers; a moment change told once; `time:` in a story
condition; the game's own hour saved and a new game at its start; a wrong
config corrected. A set of tones gliding minute by minute and round the
day, one holding each mark; none without a set, the tint alone; the tone
outside shown at once then changing over a third of a second, halved by a
scene's share, none inside, at once on another map, a new game and a game
loaded; a set's own moments and each moment's values; the set chosen,
refused when unknown, saved, a new game's from the config; a wrong set
corrected; the Studio layer's six sets, hours, switches and variable 17,
its platinum set's night with its tones, the word `tint_time_set`, a
Studio map outside by its zone (`tests/studio/maps_test.gd`). A map
outside tinted by the moment and its shade, inside
or no map never; the shader globals once enabled; a night light coming on
with the night, wavering, steady at 0, out by day, half at dusk's end.
