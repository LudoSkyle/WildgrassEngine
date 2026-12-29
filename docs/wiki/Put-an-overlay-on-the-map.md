This page covers map overlays: a full-screen effect an event puts over the map (a fog thicker toward the edges, water, a picture drifting, the map swaying, a ripple, light rays), and a map's own fog, RPG Maker's.

> **Example:** as the player walks into a haunted forest, a grey fog thickens at the edges of the screen; leaving it, the fog lifts.

## Principle

`Wildgrass.overlays` (a `WgOverlaysService`) holds them; the engine draws them. As the reference:

- **One overlay at a time**, started from a preset of the `overlays` config and kept across maps until it is stopped. It is saved; a loaded overlay starts its clock again from 0.
- **Purely visual:** nothing of the game changes under it. A weather that changes battles is a weather ([Add weather](Add-weather)).
- **The map's fog** is another slot: a picture over the map, moving with it, each map's own (`WgMap.fog`) as the player arrives. An event changes it for the map shown; the next map shows its own again.
- **Drawn** over the map and its characters, the map's fog first, then the overlay over both, all under the screen's tone, the lights and the pictures ([Control the screen](Control-the-screen)). Both are in a photo of the map.
- **A clock** moves the animated presets: half a unit a second, from 0 to 100, then again. It waits while the map stands still (a battle, a screen of its own).

## Where things go

| What | Where | Format |
|---|---|---|
| The presets | `res://config/overlays.json` | the `overlays` config (`WgOverlaysConfig`), below |
| Their pictures | `res://graphics/fogs/` (any path under the graphics folder) | pictures |
| A map's fog | the map's scene, its `fog` | a `WgOverlay` |

## Steps

1. **Add the pictures.** The engine's presets read the reference's three: `fogs/fog_base.png` (the still picture), `fogs/noise_texture.png` (a grey noise, for the drifting picture, the water and the fog) and `fogs/water_color_gradient.png` (the water's colours, dark to light, left to right). A preset whose picture is missing draws nothing, said in the log once.
2. **Start an overlay from an event's script**, and change it if you wish:

   ```gdscript
   var fog := Wildgrass.overlays.start(&"fog")
   fog.color = Color(0.6, 0.7, 0.8)
   fog.opacity = 0.5
   ```

   `start()` shows a copy of the preset, in place of the overlay before, and gives it: its settings are plain properties, a change shows at the next frame and is saved.
3. **Stop it** as the player leaves: `Wildgrass.overlays.stop()`.

## The presets

| Preset | Draws | Its settings |
|---|---|---|
| `static_image` | a picture stretched over the screen, clear toward its middle | picture `fog_base`, clear middle 1.5 |
| `scroll` | the same, drifting up and left | picture `noise_texture`, clear middle 1.5, drift (-16, -12) |
| `water` | two layers of the noise across each other, coloured through the gradient, multiplied with the map | blend `multiply`, clear middle 1.5, drift (16, 12) |
| `fog` | the noise in one colour, thicker toward the edges | colour (204, 204, 204), clear middle 1.5, drift (16, 12) |
| `nausea` | the map zooming in and out a little and swaying | none |
| `ripple` | a ring spreading from the player once a clock unit, bending the map, tinted | colour (0, 26, 26, 128), at the player |
| `godrays` | rays of light falling from above the screen, waving | colour (153, 102, 26, 128), blend `screen` |

## `WgOverlay`

| Field | Meaning |
|---|---|
| `shader` | draws it: a `canvas_item` shader reading the screen under it |
| `blend` | `NORMAL`, `ADD`, `SUBTRACT`, `MULTIPLY`, `OVERLAY` or `SCREEN`; with the last two, `opacity` alone says how much shows |
| `opacity` | 0 to 1 |
| `paused` | its clock holds: nothing moves |
| `color` | the fog's colour, the ripple's tint, the rays' |
| `clear_middle` | how clear the middle of the screen stays: the overlay's share is the distance to the middle (in screen fractions) times this, at most 1; 0, none |
| `picture`, `gradient` | its picture (or noise), and the water's gradient |
| `drift` | how far its picture drifts each second, in game pixels |
| `on_map`, `zoom`, `map_speed` | true: its picture lies on the map at `zoom`, moving `map_speed` as far as the map (0.5: half as far); false: stretched over the screen |
| `point`, `at_player` | where a ripple starts: a cell of the map, or the player |
| `tone` | RPG Maker's tone on its colour, as the screen's |
| `preset` | the preset it was started from |

## The service

| `WgOverlaysService` | Does |
|---|---|
| `start(preset)` | shows a copy of `preset` and gives it; null for a preset the config lacks, said in the log |
| `stop()` | takes the overlay off |
| `current` | the overlay showing, or null |
| `make(preset)` | a copy of `preset`, not shown |
| `picture(path)` | a picture under the graphics folder, read once |
| `map_fog` | the map's fog showing, or null |
| `set_map_fog(fog)` | shows `fog` (null: none) until the player leaves the map |
| `fade_map_fog(opacity, seconds)`, `tone_map_fog(tone, seconds)` | take the map's fog's opacity (0 to 1) or tone to a target, in RPG Maker's steps (each tick a share of the way left) |
| `keep_map_fog()`, `forget_map_fog()`, `kept_map_fog()` | put the map's fog aside: a map outside with no fog of its own shows it as the player arrives |
| `new_map_fog(picture)` | a blank map's fog: `picture` on the map, no clear middle |
| `panorama`, `set_panorama(picture)` | the map's panorama showing; shows `picture` (null: none) in its place until the player leaves the map |
| `time` | the overlay's clock |

## The `overlays` config

| Field | Default | Meaning |
|---|---|---|
| `presets` | the reference's seven | each preset by its name: its `shader` (`image`, `water`, `fog`, `nausea`, `ripple`, `rays`, or the `res://` path of a game's own), then any setting of `WgOverlay`: pictures under the graphics folder, `blend` by its name in lower case, `color` as 0 to 255 numbers (alpha optional), `drift`, `point` and `tone` as lists |

A preset without a shader is left out; an unknown setting or a wrong value is said in the log. A game adds its own preset:

```json
{
  "presets": {
    "haze": {"shader": "res://shaders/haze.gdshader", "color": [255, 200, 120, 80], "blend": "add"}
  }
}
```

```gdscript
Wildgrass.overlays.start(&"haze")
```

A game's shader includes the engine's helpers (`res://addons/wildgrass/overlays/overlay_common.gdshaderinc`): the screen under it, the settings as uniforms, `blended()`, `toned()`, `middle_share()`, `picture_uv()`.

## A map's fog

```gdscript
# In the map's scene, or from an event for the map shown:
var fog := WgOverlaysService.new_map_fog(load("res://graphics/fogs/001-fog01.png"))
fog.opacity = 0.25
fog.drift = Vector2(8, 0)
Wildgrass.overlays.set_map_fog(fog)
Wildgrass.overlays.fade_map_fog(0.6, 2.0)
```

## A tone a map keeps

A map always dark or tinted (a night scene, a cave, the depths) needs no code at each arrival: its own fog can tone the screen. `Wildgrass.screen.tone_to()` would not hold there: with the day and night on, a tone goes as the player reaches a map ([Control the screen](Control-the-screen)).

1. Create `res://shaders/map_tone.gdshader`:

   ```glsl
   shader_type canvas_item;
   #include "res://addons/wildgrass/overlays/overlay_common.gdshaderinc"

   void fragment() {
       COLOR = vec4(toned(under_at(SCREEN_UV).rgb), 1.0);
   }
   ```

2. In the map's scene, select the root (the `WgMap`); in its `fog`, *New WgOverlay*. Give it this `shader`, and the `tone` you want: `Vector4(-110, -100, -50, 60)` is a dark blue.

The map and its characters show exactly as under the same tone of the screen; the next map has its own fog, or none. Two differences: the day's tint adds to it instead of giving way, and a map has one fog, so a map toned this way shows no fog picture.

For a tone only while a story flag is on, leave the scene's `fog` empty and give it as the map is built:

```gdscript
# An autoload, listed after Wildgrass.
extends Node

const NIGHT := preload("res://overlays/night.tres")  # the WgOverlay above, saved


func _ready() -> void:
	Wildgrass.hooks.add(&"map_built", &"my_night", _on_map_built)


func _on_map_built(map: WgMap, id: StringName) -> void:
	if id == &"home_town" and not Wildgrass.story.has(&"first_morning"):
		map.fog = NIGHT
```

## In an event's list

| Command | Does |
|---|---|
| `WgEventOverlay` | starts its `preset`; none: takes the overlay off |
| `WgEventMapFog` | shows a copy of its `fog` (a `WgOverlay`; null: none) until the next map |
| `WgEventFogTone` | takes the map's fog's tone to `tone` over `seconds` |
| `WgEventFogOpacity` | takes the map's fog's opacity to `opacity` (0 to 1) over `seconds` |
| `WgEventPanorama` | shows its `picture` as the map's panorama (null: none) until the next map |
| `WgEventCharacterAnimation` | plays its `animation` (a `WgBattleAnimation`) once on its `character`: -1 the player, 0 this event, a number an event of its map |

Each lets the list go on at once.

## An animation on a character

```gdscript
# RPG Maker's Show Animation: once, over the map, the event going on.
Wildgrass.overlays.animate(player, load("res://graphics/animations/001_hit.tres"))
```

The animation is a battle animation (see [Animate moves in battle](Animate-moves-in-battle)): its cells stand on the middle of the character's picture (`anchor`: an eighth of its height up or down), or, for its screen's cells, at the screen's middle 104 pixels over its bottom. Its timings play their sounds, flash the screen, flash the character's picture or hide it. It waits while the map stands still; another on the same character replaces it; a load stops it.

## Notes

- **Saved:** the overlay (its preset and the settings changed since), the map's fog and the panorama an event showed, each with its map, and the fog put aside. A loaded game shows the fog only on the map it was saved on; a preset the config no longer has is left out, said in the log.
- **Better than the reference:** an unknown preset is said in the log and starts nothing; the reference stops the script with an error.
- **Better than the reference:** with the `OVERLAY` and `SCREEN` blends, `opacity` lowers the overlay; the reference's ignores it.
- **From Studio:** scripts call `start_overlay(:fog)`, `stop_overlay`, `current_overlay_preset` (or `map_overlay`) and its settings by the reference's names, `update_overlay_position`, `save_this_fog` and `clear_saved_fog` ([Studio: write scripts by hand](Studio-Write-scripts-by-hand)). The project's `graphics/fogs/` holds the pictures. A map's tileset's fog comes with the map's import, copied into `fogs/` beside the tiles, at the tileset's opacity, blend, zoom and drift; its hue is ignored, as the reference's. The events' Change Map Settings (its panorama and fog), Change Fog Color Tone, Change Fog Opacity and Show Animation are imported as the commands above ([Studio: what runs](Studio-What-runs)); the animation an event shows is written as the moves'.
