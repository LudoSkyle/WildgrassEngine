This page covers weather: making a weather (what falls, what drifts, the tone it gives), turning it on, a map's own weather, and its strength.

> **Example:** when the player leaves the lab, rain starts falling over every map outside, drops splashing on the ground and the screen a little darker. The desert route is always in a sandstorm, whatever the weather elsewhere.

## Principle

A weather is a `WgWeather` resource, with your game's pictures: the engine ships none. `Wildgrass.weather` (a `WgWeatherService`) says which one is on; a `WgWeatherLayer`, made by the engine above the maps, draws it.

- **The weather on** is `Wildgrass.weather.current`, `none` at the start of a game. It is saved with the game, its `power` too. A zone's `weather` puts it on as the player enters the zone, and it stays after ([Name places](Name-places)).
- **A map's own `weather`** wins over it while that map shows ([Add a map](Add-a-map)).
- **Drawn only on maps `outside`**, unless the `weather` config's `outside_only` is false. Above the maps and the walkers always on top; never on screens. A battle starts in the weather drawn where it is fought: none inside while `outside_only` is on.
- **Each particle lives on its own**, anchored to the map: born at a random place in the view, it falls along its velocity, dies after a random distance and is born again elsewhere. Walking, the rain stays where it falls.
- **The strength**, `power` from 0 to 9 (9 at the start): (power + 1) tenths of the particles fall.
- **The tone** darkens or tints the world as it is by day: rain darkens night as much as day ([Set up day and night](Set-up-day-and-night)).

## Where things go

| What | Where | Format |
|---|---|---|
| A weather | `res://weather/<id>.tres` | `WgWeather` resource |
| Its pictures | `res://graphics/weather/` (any path) | one small picture per drop, splash, flake; a tileable picture for a layer |
| Its own particle scene | anywhere | scene, root `Node2D` |
| The weather config | `res://config/weather.json` or `.tres` | `WgWeatherConfig` |

The folder is the project setting *wildgrass/paths/weather*. A Studio project's weathers are named by Studio's numbers (`none`, `rain`, `sun`, `sandstorm`, `snow`, `fog`): see [Studio: import a project](Studio-Import-a-project).

## Steps

1. **Create the weather.** In the FileSystem dock, right-click `res://weather/`, *New Resource…*, choose `WgWeather`, save it as `rain.tres`. Set `id` `rain`, `name` a text key (`weather.rain`), `category` `rain`.
2. **Give it what falls.** In *Particles*: `particles`, three drop pictures of different lengths (a particle's picture follows its rank); `particle_velocity` `(-60, 240)`, the slope the drops are drawn along; `splashes`, a splash picture; `splash_share` `0.5`, every second particle a splash.
3. **Give it a tone.** In *Tone*: `tone` `(-0.12, -0.12, -0.12)` and `gray` `0.04`.
4. **Turn it on.**

   ```gdscript
   Wildgrass.weather.current = &"rain"
   Wildgrass.weather.power = 4       # half of the drops
   ```

   An event does it with `WgEventWeather` ([Event commands](Event-commands)).
5. **Give a map its own.** On the desert route's root, `weather` `sandstorm`: there it is always on.
6. **Mark the maps outside** (`outside` on their root), or draw the weather everywhere:

   ```json
   { "outside_only": false }
   ```

   The same config's `zone_fade_seconds` (0, at once) is how long a zone's own weather takes to come as the player enters it; a zone asking `none` takes it off over that time only on a map outside one may warp out of, elsewhere at once.
7. **Let events read the weather.** The config's `weather_flags` names the story flags on while a weather shows; those of the others are cleared as it changes (a zone, a map, an event, Defog):

   ```json
   { "weather_flags": { "rain": ["switch_56"], "snow": ["switch_59"] } }
   ```

   A Studio project gets the reference's switches 56 to 60.

## The `WgWeather` fields

| Field | Default | Meaning |
|---|---|---|
| `id`, `name` | empty | its id; `name`, a text key |
| `category` | `none` | `none`, `rain`, `hail`, `snow`, `sandstorm`, `sun`, `fog`: what battles read, whatever its `id` and its pictures (hail hurts all but Ice types; snow hurts no one and raises an Ice type's Defense by half; fog: Defog lifts it, nothing else in battle but what reads any weather), or [a weather of your own](Write-an-ability-or-item-effect#a-weather-of-your-own) |
| **Particles** | | |
| `particles` | none | the pictures that fall; a particle's picture follows its rank |
| `particle_velocity` | `(0, 0)` | pixels a second, the way they fall |
| `particle_count` | `60` | at full power |
| `splashes`, `splash_share` | none, `0.5` | a splash's pictures, and the share of particles that are splashes; a splash is placed at random and shows for the last 0.2 s of a life of 0.3 to 0.5 s |
| `floating` | off | snow: each flake wavers, a step aside |
| `fade_seconds` | `0` | seconds a particle takes to fade out; 0: it does not |
| `particles_scene` | none | a scene of your own particles (a `GPUParticles2D` whose drops end in a splash), kept on the view's corner; its emitters' *Local Coords* off; each `GPUParticles2D`'s `amount_ratio` follows the power |
| **Layer** | | |
| `layer` | none | a picture tiled over the map, drifting: fog, a blizzard, sand |
| `layer_velocity` | `(0, 0)` | its drift, pixels a second |
| `layer_fixed` | off | held to the view, not to the map |
| `layer_by_power` | off | as opaque as the power says (a fog); off: fully opaque |
| **Tone** | | |
| `tone` | `(0, 0, 0)` | added to the screen, each channel -1 to 1 |
| `gray` | `0` | the colour taken from the screen first, 0 to 1 |
| `pulse`, `pulse_seconds` | `0`, `0.8` | how far the tone's strength beats, and in how long (a sun) |
| `pulse_channels` | `(1, 1, 0.5)` | how much of the beat red, green and blue take |
| `sunlight` | off | the tone fades as night falls: the sun's |

## The weather in code

| Call or field | Does |
|---|---|
| `current` | the weather on, by id; set it to change it |
| `power` | 0 to 9: how many particles fall, how opaque a layer by power is |
| `change(id, power, seconds)` | puts both on at once, and draws the change over `seconds`: the share of particles (and of a layer by power) eases from what shows to what the power asks; another weather takes over at once from the share shown; `none` lets the weather shown fall on, thinning, until it is gone. The weather event command's `seconds` |
| `shown()`, `weather()` | the id shown now (the map's own, else `current`); its `WgWeather`, `none` if unknown |
| `find(id)`, `ids()` | a weather by id (null, logged once, if unknown); every id, `none` first |
| `register(weather)`, `add_source(read, ids)` | weathers made in code, or from elsewhere; they win over the folder |
| `cycle()` | the next weather known, then `none` |
| `layer` | the `WgWeatherLayer` drawing it |

`none` is the engine's own weather (nothing falls, nothing tints) unless your game has a `none.tres`. Signal `changed(old, new)` when the weather shown changes. `WgWeatherLayer` draws under the maps' host at `z_index` 101, above the maps and the walkers always on top (`WgWalker.ON_TOP_Z`); it reads its `view` from the camera, and `seed(value)` fixes its chance (for a test).

## Check it

In a debug build, the pause menu's **Debug** page has a tool that cycles through every weather ([Add a debug option](Add-a-debug-option)).

## See also

- [Set up day and night](Set-up-day-and-night): the maps outside, and the day's tint under the weather's tone.
- [Tune battles](Tune-battles): what a weather's `category` does in battle.
- [Add wild Pokémon](Add-wild-Pokemon): tables that depend on the weather.
