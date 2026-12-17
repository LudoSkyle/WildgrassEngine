# Feature 40 — Dynamic lights: a dark map, lights that follow characters

Status: approved. Piece 1, the engine's service, is built: see
`docs/spec/lights.md` and the wiki page *Light a dark map*. Piece 2 and
the sample's scripts are not built yet.

The sample project's dark cave (its maps 19 and 21) needs this feature.
The map goes dark, and lights follow the player, a follower or events. A
lamp flickers, a light grows as the player walks.

## What the reference does

It is one module (`DynamicLight`) with four short files. Studio's
scripts call it as `<module>::DynamicLight` or `dynamic_light`.

### The service

- **`start`** starts it at once.
  - It clears what was running, makes the mask and listens to the map's
    updates.
- **`start { |dl| … }`** starts it at the end of the next warp, then runs
  the block.
  - The block is where the lights are added.
  - `started?` is true from the call on.
- **`stop`** removes the lights and the mask.
  - It also clears the saved state.
- **`stop_delay`** freezes the lights where they are (they stop
  following), then stops at the end of the next warp.
- **`add(character, kind, animation = 0, zoom_tick = 0, opacity_tick = 0, *args, type:)`** adds a light and gives back its number.
  - The number is its place in the list, from 0.
  - The character: 0 is the player, `-n` the n-th follower, `+n` the
    event of that id on the map.
  - It gives -1 for a kind, an animation or a character that does not
    exist, and -2 when the service is not started.
  - `type: ScalableDLS` makes a light that can grow; its first scale is
    the first of `args`.
- **`switch_on(n)` / `switch_off(n)`** show or hide a light, and save it.
- **`light_sprite(n)`** gives the light, or nil.
  - `.on` says whether it is shown.
  - `.update` steps it once.
  - `.scale_to(scale, ticks)` grows it to `scale` over `ticks`, in
    straight steps; with `ticks` < 1 it is at once. The target is saved.

### A light

- **Kinds** (`LIGHTS`): each kind is a mode, a mask picture and an
  optional colour picture.
  - The reference has three kinds:
    0. `normal`, `circle_320`;
    1. `direction`, `flash_light_mask` with `flash_light_color`;
    2. `normal`, `circle_96`.
  - The sample project adds two more in its own Ruby: 3, `wall_light_48`,
    and 4, `circle_32_purple`.
- **Animations** (`ANIMATIONS`): each is a list of zooms and a list of
  opacities.
  - The reference has three:
    0. steady (zoom 1, opacity 255);
    1. a flame: zoom `0.70 + 0.05 cos(2πi/120)` and opacity
       `240 + int(15 cos(2πi/120))`, over 120 ticks;
    2. breathing: zoom `0.95 + 0.05 cos(2πi/120)`, opacity 255.
- **Each tick** (60 a second), both counters step on, even while the
  light is hidden. While shown, the light takes that tick's zoom and
  opacity.
  - A light that can grow multiplies the zoom by its scale.
  - Its scale moves one step a tick while shown.
- **Where it is drawn:** the character's screen point, which is the
  bottom middle of its cell and follows a jump, then raised 8 pixels.
  - A `direction` light is raised 12 pixels instead. It is turned
    the way the character faces (up 0°, down 180°, left 90° and right
    −90°, counter-clockwise), and drawn from its bottom middle.
  - A `normal` light is drawn from its centre.

### The mask

- The lights are drawn on a black screen, as pictures over each other,
  each with its opacity.
- That screen is put over the map with the reference's blend:
  `result = map × src − map × (1 − src)`, with `src` the lights' colour.
  - This is the map times `2·src − 1`, kept above 0.
  - White leaves the map as it is; mid-grey and below is black.
  - Where there is no light, the map is black.
- The colour picture of a `direction` light is drawn in the map, not on
  the mask, with the light's zoom and turn, at full opacity.
  - Facing up, it is just under the character; otherwise it is over
    everything on the map.

### The state saved

- Each light added is kept in the game state:
  - its `add` arguments;
  - whether it is on;
  - its type;
  - for a growing light, its target scale (`args[0]`).
- When the map scene is made again (a load, or back from a battle or a
  menu), a state that is not empty starts the service and adds the lights
  again, those off switched off.
- `stop` clears it. The sample project reads one entry of it in a
  condition: "is light 14 saved?"

### The stop on a map change

- Nothing stops by itself on a warp. The sample project calls
  `stop_delay` before leaving the cave and `start { … }` before going
  in.
- A light whose event is gone after a warp keeps pointing at the old
  event's object.

## What we do

### Piece 1: the engine's service, `Wildgrass.lights` (`WgLightsService`)

Built; see `docs/spec/lights.md`.

### Piece 2: Studio

- **Words**, in their own file `studio_light_words.gd`, since
  `studio_script_context.gd` is full. They are what the sample's scripts
  call:
  - `dynamic_light`, for both `dynamic_light` and `<module>::DynamicLight`;
  - `.start(func(dl))`, `.stop()`, `.stop_delay()` and `.started()`;
  - `.add(character, kind, animation, zoom, opacity, scale)`;
  - `.switch_on(n)` and `.switch_off(n)`;
  - `.light_sprite(n)`, with `.on`, `.update()` and `.scale_to()`;
  - `.saved(n)`, the game state's entry `n` or null.
- **The pictures:** the importer copies Studio's
  `graphics/particles/dynamic_light/` whole into
  `res://graphics/particles/dynamic_light/`.
  - It goes in the folders `write_look()` copies (`studio_map_configs.gd`).
  - The particle importer copies only the pictures a particle names,
    and no particle names these.
  - The default kinds name them as `particles/dynamic_light/circle_320`
    and so on.
- **The sample's two extra kinds** (3 and 4) are its own Ruby, which the
  import does not read.
  - The sample writes them in its `config/lights.json`, as it writes its
    other configs.

### Then the sample's scripts

- The 16 light scripts and the 3 flicker scripts, in one Sample batch.
  - The flicker scripts' `@flickering` goes in the script's `memory`.
- The script `6b1dc0df0455.gd` quotes the game state's field by its
  reference name. It is rewritten to quote `<module>::` and to call `dynamic_light.saved(14)`.

## Not here

- Lights that are not on a character (the reference has none).
- Godot's own `Light2D` (`WgNightLight`) stays as it is; this feature
  does not use it.

## Tests

Studio:
- each word against the sample's scripts;
- the pictures copied.

Mutations on all of it.

## Docs

- The Studio wiki's table of words.
