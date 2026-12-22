# Feature 48 — Map overlays: full-screen effects an event puts on the map

Status: built (pull requests #859, #864, #869 and #881), approved by the
owner (22/12). The spec now states what the engine does: MAP-080 to
MAP-090, EVT-180 to EVT-184, SAV-085 to SAV-087, STU-360 to STU-368.

A map overlay is a purely visual effect over the whole map: a picture
drifting over it, water, a fog that thickens toward the edges, the map
swaying (nausea), a ripple spreading from the player, light rays. An
event or a script puts it on and takes it off; it stays across maps and
in the save. It does nothing to the game: the weather keeps its own
effects (the Fog weather, which lowers accuracy in battle, stays the
weather's).

With it come RPG Maker's map commands that are still kept raw: the
panorama and the fog of Change Map Settings (204, kinds 0 and 1), Change
Fog Color Tone (205), Change Fog Opacity (206) and Show Animation (207, an
RPG Maker animation on a character). Kind 2 of 204, the battle
background, is already translated.

The sample project uses none of them (only 204 kind 2); Studio's project
ships the seven overlays' shaders and their three pictures
(`graphics/fogs/fog_base.png`, `noise_texture.png`,
`water_color_gradient.png`) without calling them.

## What the reference does

### Overlays

- **One overlay at a time**, kept in the game state (so saved): a
  preset object with its settings. Starting one replaces the one before;
  stopping clears it.
- **Seven presets**, each a fragment shader that replaces the map
  viewport's own shader. The map, its characters and the fog are drawn,
  then the overlay is blended over them, then the viewport's colour and
  tone are applied on top: the overlay is under the screen tone.
- **Settings every preset has:** a blend mode (normal, add, subtract,
  multiply, overlay, screen; normal by default), an opacity (0 to 1,
  1 by default), `paused` (true for a still preset).
- **A clock** for the animated presets: it goes from 0 to 100 at half
  a unit a second of the scene's clock, then wraps to 0. It is not
  saved: a loaded overlay starts again from 0.
- **The presets and their own settings** (defaults in brackets):

  | Preset | Draws | Own settings |
  |---|---|---|
  | `static_image` | a picture over the map, see-through toward the middle of the screen | picture (`fog_base`), clear middle (1.5), fixed to the map or the screen (screen), zoom (the characters' zoom) |
  | `scroll` | the same picture, drifting | as `static_image`, picture `noise_texture`, drift (0.1, 0.1 screens a clock unit) |
  | `water` | two noise layers drifting across each other, coloured through a gradient, multiplied | noise (`noise_texture`), gradient (`water_color_gradient`), clear middle (1.5); blend multiply |
  | `fog` | the same noise, one colour, thicker toward the edges | noise, colour (204, 204, 204), clear middle (1.5) |
  | `nausea` | the map itself zooming in and out and swaying | none |
  | `ripple` | a ring spreading from a point once a clock unit, bending the map and tinted | colour (0, 26, 26, 128), point (the player, or a cell) |
  | `godrays` | rays falling from the top of the screen, waving | colour (153, 102, 26, 128); blend screen |

  "Clear middle" is the distance factor: the overlay's alpha is the
  distance to the screen's middle (in screen fractions) times it, at most
  1, so the player stays visible.
- **Words** for scripts: `start_overlay(:fog)`, `stop_overlay`,
  `current_overlay_preset` (alias `map_overlay`) to change its settings
  (`opacity=`, `blend_mode=`, `sample_color=`, `distance_factor=`,
  `extra_texture_name=`, `noise_texture_name=`,
  `color_gradient_texture_name=`, `direction1=`, `map_affix=`, `zoom=`,
  `paused=`, `position=`), and `update_overlay_position(:game_player or
  [x, y])`. An unknown preset raises an error.
- **Loading:** the preset's pictures are read when the overlay first
  draws and when a picture setting changes; one shader is made per start.

### RPG Maker's fog and panorama

- **The fog** is a picture tiled over the map, above the characters,
  moving with the map, drifting by `sx`/`sy` (an eighth of a pixel a
  tick each), at a zoom (percent), an opacity (0 to 255) and a blend
  (normal, add, subtract). Its tone (205) and opacity (206) go to a
  target over a number of ticks, in RPG Maker's straight steps.
- **Each map starts with its tileset's fog and panorama.** 204 changes
  them for the map shown; the next map, and a loaded game, start again
  from the tileset's (neither is in the save file).
- **`save_this_fog`** keeps the fog's settings aside (not in the save
  file); arriving on a map with no fog while the "can fly" switch is on
  (outside), the kept fog is put back. `clear_saved_fog` forgets it.
- **The hue** of a fog or a panorama is ignored.
- **The panorama** is a picture behind the map (already drawn by the
  engine from the tileset, `WgMap.panorama`).

### Show Animation (207)

- Sets the character's `animation_id`; the character's sprite plays that
  RPG Maker animation (`Animations.rxdata`) on itself once, at once (the
  event goes on), cells placed at the character's top, middle or bottom,
  or the screen's middle, with the animation's sounds and flashes.
  A missing character does nothing.

## What we do

### The module: `addons/wildgrass/overlays/`, `Wildgrass.overlays`

A module of its own, as the lights (feature 40): a service holding the
state (`overlays.gd`, `WgOverlaysService`), a view drawing it
(`overlays_view.gd`), a resource for one overlay (`overlay.gd`,
`WgOverlay`), a config (`overlays_config.gd`, `WgOverlaysConfig`, the
`overlays` config) and the shaders. Not in `screen/`: the screen service
is RPG Maker's screen commands and is full (516 lines); the overlays
have their own save part, config and pictures.

**One tool for the subject.** The engine has three things that look
alike: the Fog weather (a game effect, drawn by the weather), the
`static_image`/`scroll` presets, and RPG Maker's fog. The weather stays
as it is (it plays in battle). The presets and RPG Maker's fog are the
same drawing (a picture drifting over the map) and live in the same
service, the same resource and the same shader; they differ only in how
long they last, so the service has two slots:

- **the overlay** (`start()`/`stop()`): kept across maps, saved;
- **the map's fog** (`map_fog`): the map's own, changed by 204 for the
  map shown, back to the next map's own on a warp.

Both can show at once, as in the reference: the fog first, then the
overlay over the map and the fog.

### The API, for a game without Studio

```gdscript
# Put the fog preset on; the overlay returned is the one showing.
var fog := Wildgrass.overlays.start(&"fog")
fog.color = Color(0.6, 0.7, 0.8)
fog.opacity = 0.5
# Take it off.
Wildgrass.overlays.stop()
```

- **`start(preset: StringName) -> WgOverlay`**: a copy of the config's
  preset, showing now, in place of the one before. An unknown preset is
  reported and starts nothing (null).
- **`current: WgOverlay`**: the overlay showing, null for none. Its
  settings are plain properties; a change shows at the next frame.
- **`stop()`**.
- **`WgOverlay`** (a `Resource`, so a game may also save one as a
  `.tres`): `shader`, `blend` (`NORMAL`, `ADD`, `SUBTRACT`, `MULTIPLY`,
  `OVERLAY`, `SCREEN`), `opacity` (0 to 1), `paused`, `color`,
  `clear_middle` (the distance factor; 0: none, the overlay everywhere),
  `picture`, `gradient`, `drift` (in game pixels a second), `on_map`
  (fixed to the map, else to the screen), `zoom`, `point` (a cell) and
  `at_player` (the point follows the player), `tone` (RPG Maker's, as the
  screen's). Each preset's shader reads those it needs.
- **The `overlays` config** (`wildgrass/configs`, `overlays.json`):
  `presets`, each by name: the seven engine presets by default, their
  shaders the engine's and their pictures named under the graphics
  folder (`fogs/fog_base.png`, `fogs/noise_texture.png`,
  `fogs/water_color_gradient.png`), as the lights config names its
  masks. A game adds its own preset there: a `WgOverlay` `.tres` with
  its own shader, started by its name like the others. A preset whose
  picture is missing is reported once and draws nothing.
- **The map's fog**: `WgMap.fog` (a `WgOverlay`, the `scroll` shader,
  fixed to the map, no clear middle), set in the map's scene;
  `Wildgrass.overlays.map_fog` is the one showing. An event changes it
  with `set_map_fog()`, `fade_map_fog(opacity, seconds)` and
  `tone_map_fog(tone, seconds)`; `keep_map_fog()` / `forget_map_fog()`
  are `save_this_fog` / `clear_saved_fog`.
- **The panorama**: `set_panorama(texture)` changes the map's shown
  panorama (the node `map_panorama.gd` already draws) until the next map.
- **Event commands** (`events/commands/`, new files): `WgEventOverlay`
  (start a preset or stop), `WgEventMapFog` (204 kind 1),
  `WgEventFogTone` (205), `WgEventFogOpacity` (206), `WgEventPanorama`
  (204 kind 0), `WgEventCharacterAnimation` (207). A game without Studio
  places them in its event lists like the others.

### Drawing

- One canvas layer, `OVERLAY_LAYER` 5: above the map (0), under the
  screen's tone (10), the lights (15) and the pictures (20), as the
  reference's order (overlay, then colour and tone). It joins the
  `wg_in_picture` group, so a photo of the map (`picture_of_map`) shows
  it.
- Two full-screen rectangles in it: the map's fog (a picture, drawn with
  Godot's own blend: mix, add, subtract), then a back-buffer copy, then
  the overlay, whose shader reads the screen under it (the map and the
  fog) and blends its own colour over it (the six blend modes in the
  shader) or bends it (nausea, ripple).
- One `ShaderMaterial` per slot, made once and kept; starting another
  preset changes its shader, not the node. The shaders are preloaded with
  the view (seven small files); the pictures are loaded once by the
  config's path and kept while used.
- The clock: the reference's (0 to 100, half a unit a second, wrapping),
  held while the map stands still (a battle), as the screen's.
- The shaders are written for Godot from what each effect does and the
  reference's constants (drift, wobble, ring width, ray densities); none
  is translated. The rays are our own noise, not a third party's shader.

### Studio

- **Words** (`studio/studio_overlay_words.gd`, in the script context's
  chain under the screen's words): `start_overlay`, `stop_overlay`,
  `current_overlay_preset`, `map_overlay`, `update_overlay_position`,
  `save_this_fog`, `clear_saved_fog`. `current_overlay_preset` gives a
  small object with the reference's setting names, each one changing the
  `WgOverlay` underneath (`blend_mode = &"add"`, `sample_color` in 0 to
  255, `extra_texture_name` loading `graphics/fogs/<name>.png`,
  `direction1` in the reference's unit turned to pixels a second, …).
- **Commands**: 204 kinds 0 and 1, 205, 206, 207 in the commands table
  (after the "commands" batch's first pull request).
- **The tileset's fog**: the import reads it as it reads the panorama
  and writes it as the map's `fog`, its picture copied from
  `graphics/fogs/`.
- **207**: the import writes each animation a 207 names as it writes the
  moves' (`WgBattleAnimation`, feature 47); the command holds it.

### Show Animation (207)

- `WgEventCharacterAnimation`: a character (as the other commands name
  one) and a `WgBattleAnimation`. It plays once on that walker, the list
  going on at once: cells at its top, middle or bottom (the animation's
  `anchor`), or the screen's middle for a screen animation, at the
  animation's frames a second; its sounds play, its flashes flash the
  walker or the screen, its "hide" hides the walker.
- Drawn by a small map player under the overlays module (the battle's
  player is tied to the battle screen); the cells' drawing (pattern,
  zoom, angle, mirror, opacity, blend, hue) is shared with the battle's
  player, not written twice.
- Not saved, as the reference's: an animation is a moment.

### The save: part `overlays`

- The overlay: its preset's name and each setting that differs from the
  preset's (pictures by path). Its clock starts again from 0, as the
  reference's.
- The map's fog and the panorama changed by an event, and the fog kept
  by `keep_map_fog()`: see the deviations below.
- An old save without the part loads with no overlay; a preset the
  config no longer has is reported and dropped.

## Deviations from the reference

| Point | Reference | We |
|---|---|---|
| A fog or panorama set by an event, then a load | gone: the map starts again from its tileset's | **kept** with its map, better than the reference (an event that set it and will not run again would leave the map without it); else as the reference |
| The fog kept by `save_this_fog`, then quitting | forgotten (not in the save) | **kept** in the save, better than the reference |
| An unknown preset | an error stops the script | reported, nothing starts, the script goes on |
| The subtract blend | the map taken from the overlay | the overlay taken from the map, as the name says |
| The overlay and screen blends | the opacity setting ignored | the opacity setting followed, as by the other blends |
| Fog and panorama hue | ignored | ignored, as the reference: a Studio project was made looking at it |
| The overlay's clock after a load | from 0 | from 0 |

The first two change what the player sees after a load: agreed with
the coordinator. The rest is the reference's or invisible.

## Settings

| Setting | Default | Studio project | Mirage |
|---|---|---|---|
| `overlays.presets` | the seven, pictures `fogs/…` | the same (its pictures are those names) | none used: its fog stays a weather (`docs/weather.md`), its haze its own shader |
| `WgMap.fog` | none | the tileset's fog, if any (none in the sample project) | none |

## Pull requests

1. This design.
2. The module, its seven presets, the save part, the words, the wiki page
   *Put an overlay on the map*, `docs/spec/maps.md` (MAP-080…). The one
   line in the words' chain is announced to the coordinator first.
3. The engine's commands for 204 kinds 0/1, 205 and 206, the event's
   panorama, the tileset's fog in the import (EVT-180…, SAV-087,
   STU-364…).
4. Show Animation (207): the map's animation player, the cells' drawing
   shared with the battle's (EVT-184, MAP-088…).
5. Studio's command table lines for 204 kinds 0/1, 205, 206 and 207, and
   the animations 207 names in the import, after the commands batch's
   first pull request.

The shaders compile only with a renderer: the headless suite cannot see
a broken one. Each preset is checked once in a window off screen (the
sample's capture, in the shared Godot slot), and its picture attached to
the pull request.

## Not here

- Several overlays at once (the reference has one).
- A preset changing the game (the weather does that).
- Saving an animation playing (207).
