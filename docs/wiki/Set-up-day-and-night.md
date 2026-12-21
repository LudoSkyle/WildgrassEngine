This page covers day and night: the hour of the game, the moments of the day, the tint and tone they give the maps outside, lights that come on at night, and the conditions and shaders that follow them.

> **Example:** at 20:30 by the player's clock, the town turns dark blue and the street lamps light up; entering the town at night, the player finds an old man by the fountain who is never there by day. Inside the houses, nothing changes.

## Principle

`Wildgrass.daytime` (a `WgDaytimeService`) gives the hour and the **moment** it falls in (`night`, `dawn`, `day`, `dusk` by default). The `daytime` config's `keys` mark the day: between two marks, the tint and the light glide from one moment's to the next.

- **The hour** is the player's clock (`source` `real`: it is night in the game when it is night at home), or the game's own (`source` `game`): it starts at `start_hour` and moves `minutes_per_second` game minutes each second of play, paused with the game, saved with it.
- **Only maps marked `outside` are tinted** ([Add a map](Add-a-map)), by the moment's tint times the map's `shade`. Maps inside and screens never are.
- **A set of tones** may tone the screen over the day instead of (or with) the tint: red, green and blue added, gray taken, as the screen's tone ([Control the screen](Control-the-screen)).
- **`WgNightLight`**, a `PointLight2D`, shines as much as the moment's light: on at night, off by day.
- In a story condition, `time:night` holds during the night ([Set story flags](Set-story-flags)).

## Where things go

| What | Where | Format |
|---|---|---|
| The daytime config | `res://config/daytime.json` or `.tres` | `WgDaytimeConfig` |
| A lamp | a scene of your own, placed on a map | a `WgNightLight` inside it |
| A shader reading the time | your shaders | the globals `day_tint`, `night_light` |

## Steps

1. **Mark the maps outside.** On each map under the sky, select the root and turn `outside` on. For a dark wood, set its `shade` to a gray: the tint is multiplied by it, day and night.
2. **Choose the hour.** For the game's own hour, starting at 8 in the morning, an hour of play lasting 30 game hours:

   ```json
   { "source": "game", "start_hour": 8, "minutes_per_second": 30 }
   ```

3. **Light a lamp.** In a street lamp scene, add a `WgNightLight` where the light shines. With no texture, the engine gives it a soft round glow of `radius` pixels. Place the lamp on a map outside.
4. **Make the story follow the moment.** In a condition, `time:night` or `!time:day`. For an NPC there only at night, add a `WgShowIf` child with `time:night`: it is read as the map is built ([Set story flags](Set-story-flags)).

## The `daytime` config

| Field | Default | Meaning |
|---|---|---|
| `source` | `real` | `real`: the player's clock; `game`: the game's own hour |
| `start_hour` | `12` | a new game's own hour (`game`) |
| `minutes_per_second` | `1` | game minutes for each second of play (`game`) |
| `moments` | below | moment → `{"tint": …, "light": …}`: a colour (`"#rrggbb"`), and the lights' strength, 0 to 1 |
| `keys` | below | the day as marks `[hour, moment]`, in order; two marks of one moment make a plateau |
| `on_flag` | empty | a story flag that turns the day and night on: while it is off, no tint, no tone, no light, and the moments' flags and values stay as they are; empty: always on |
| `moment_flags` | none | moment → the story flags on during it; the other moments' flags are cleared |
| `moment_values` | none | moment → the story values set as it starts (`{"night": {"light_level": 0}}`) |
| `tone_sets` | none | name → a set of tones (below) |
| `tone_set` | empty | the set of a new game; empty: none, the tints alone |

| Moment | Tint | Light | Fully |
|---|---|---|---|
| `night` | dark blue `(0.38, 0.44, 0.78)` | 1 | 20:30 to 5:30 |
| `dawn` | rosy `(0.96, 0.86, 0.92)` | 0 | 6:30 |
| `day` | white | 0 | 7:30 to 17:30 |
| `dusk` | orange `(1, 0.76, 0.58)` | 0 | 19:00 |

The default `keys`: `[[0, "night"], [5.5, "night"], [6.5, "dawn"], [7.5, "day"], [17.5, "day"], [19, "dusk"], [20.5, "night"], [24, "night"]]`. Given, `moments` and `keys` replace the defaults whole. A mark out of order, or of a moment `moments` lacks, is logged and left out.

### Sets of tones

A set is `{"tones": […], "glide": …, "keys": […]}`:

- `tones`: marks `[hour, [red, green, blue, gray]]` in order, red, green and blue from -255 to 255, gray from 0 to 255;
- `glide`: true, the tone glides minute by minute from a mark to the next; false, each mark's tone holds until the next, reached over a third of a second;
- `keys`: the moments' own marks while this set is chosen; none: the config's `keys`.

```json
{
	"tone_sets": {
		"evening": {
			"glide": true,
			"tones": [[0, [-68, -68, 0, 68]], [6, [0, 0, 0, 0]], [18, [17, -17, -34, 0]], [20, [-68, -68, 0, 68]]]
		}
	},
	"tone_set": "evening"
}
```

The set chosen is `Wildgrass.daytime.tone_set`, saved with the game; a set the config lacks is refused, logged. Shown over the maps outside only. A scene's screen tone takes its place while it lasts.

## The hour in code

| Call or field | Does |
|---|---|
| `hour()` | the hour, 0 to 24: `18.5` at half past six |
| `minutes()` | the game's time in minutes, never going back (counts what grows, as berries) |
| `day()`, `weekday()` | days since the game started (`game`) or the day of the year (`real`); 0 for Monday to 6 |
| `days()` | the midnights gone by: the game clock's since day 0 (`game`), else the player's calendar's since 1970 (`real`); unlike `day()`, on over a year's end (the Pokérus counts them) |
| `moon_day()` | the day of the moon's cycle, 0 to 29, as the reference reckons it (the player's date, `real`; the days gone by, `game`); its phase, `WgMoon.phase(day)`: `new_moon`, `waxing_crescent`, `first_quarter`, `waxing_gibbous`, `full_moon`, `waning_gibbous`, `last_quarter`, `waning_crescent` (`WgMoon.day_of(date)` for a date) |
| `moon_day_source` | a callable giving the moon's day instead, -1 to leave it to the engine (a Studio project's: its day of the month off the player's clock) |
| `moment(at)`, `tint(at)`, `light(at)`, `tone(at)` | at hour `at`, now if not given |
| `map_tint()`, `map_light()`, `map_tone()` | what the current map shows now: white, 0 and no tone inside |
| `forced_hour`, `forced_minutes` | win over the hour and the minutes; `-1`: none. Not saved |
| `source` | where the hour comes from now, `real` or `game`; set while the game runs, saved. `minutes()` never goes back, and the game's own clock goes on from the hour the player's clock showed |
| `set_clock(at)` | the game's own clock shows hour `at` from now (the next time it shows it); `minutes()` goes on as it was |
| `paused` | the game's own time stands still while true; saved |
| `clock_minute` | the clock's minute of the day, 0 to 1439 (read only) |
| `tone_at_once` | set to `true`, the next tone of the screen shows at once: after the clock was set |
| `tone_set` | the set of tones chosen |
| `canvas_modulate`, `tint_share` | the `CanvasModulate` under the maps' host that tints them; how much of the day's tint and light a scene's tone leaves, 0 to 1 (set by the engine) |

Signal `moment_changed(old, new)` as the hour crosses into another moment; `clock_minute_changed(minute)` each minute of the clock. The game's own hour, its clock set, the source set, the pause and the set of tones are saved (the part `daytime`); a new game starts at `start_hour` with the config's `source` and `tone_set`.

## Lights at night

| `WgNightLight` field | Default | Meaning |
|---|---|---|
| `brightness` | `1` | its energy at full night |
| `flicker` | `0.08` | how much its energy wavers, a flame; 0: steady |
| `reach` | `0.04` | how much its size wavers with it |
| `radius` | `64` | the glow's radius in pixels, when it has no texture |

Its energy is `brightness` times the moment's light on a map outside, 0 inside. `WgNightLight.glow(radius)` returns the engine's round glow, for a light of your own.

## In shaders

Two global shader uniforms follow the day each frame: `day_tint` (a colour: the tint of the maps now, white inside) and `night_light` (a float, 0 to 1). The engine declares them unless your project does (*Project Settings → Shader Globals*). A window lit at night:

```glsl
shader_type canvas_item;

global uniform float night_light;

void fragment() {
	COLOR = texture(TEXTURE, UV);
	COLOR.rgb += vec3(0.4, 0.3, 0.1) * night_light * COLOR.a;
}
```

The game's time is the global `game_time` ([Configure the engine](Configure-the-engine)).

## Check it

In a debug build, the pause menu's **Debug** page has a tool that steps through the hours of the `debug` config's `hours` ([Add a debug option](Add-a-debug-option)). In code:

```gdscript
Wildgrass.daytime.forced_hour = 23.0   # -1: the real hour again
print(Wildgrass.daytime.moment())      # &"night"
```

## See also

- [Add weather](Add-weather): the weather's tone is added over the day's.
- [Control the screen](Control-the-screen): a scene's tone, and how the day's comes back.
- [Studio: import a project](Studio-Import-a-project): a Studio project's moments, switches and tone sets are written into this config.
