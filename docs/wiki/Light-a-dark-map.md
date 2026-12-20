This page covers dynamic lights: a map gone dark, where lights follow the player, a follower or the map's characters, a lamp flickers and a light grows as the player walks.

> **Example:** in a cave, the screen is black but around the player, who carries a lantern; a torch on the wall flickers, and the player's light grows as they find the exit.

## Principle

`Wildgrass.lights` (a `WgLightsService`) holds the lights; the engine draws them. As the reference:

- **Started, the map goes dark.** Each light is a picture drawn on a black screen of its own; that screen is laid on the map so that white leaves the map as it is and mid-grey and darker is black. Where no light shines, the map is black. The dark is drawn over the screen's tone, under the pictures, and is in a photo of the map.
- **A light follows a character:** `0` the player, `-n` the n-th follower in line, `n` the event of id `n` on the map now. A light whose character is not on the map (an event of a map left, a follower not shown) is hidden until it is back.
- **A kind** is a centred light, or a flash light drawn before its character, turned the way it faces. A kind may have a colour picture, drawn in the map at full opacity.
- **An animation** is a list of zooms and a list of opacities, a value a tick (60 a second), each looping on its own.
- **Every light can grow:** its scale (1 by default) multiplies its zoom.
- The lights wait while the map stands still (a battle, a menu of its own). They are saved, and come back on a load.
- **Nothing stops by itself on a warp:** a game stops the lights as it leaves its dark map and starts them as it comes in.

## Where things go

| What | Where | Format |
|---|---|---|
| Kinds and animations | `res://config/lights.json` | the `lights` config (`WgLightsConfig`), below |
| The pictures | `res://graphics/particles/dynamic_light/` (any path under the graphics folder) | pictures, white where the light shines |

## Steps

1. **Draw the lights.** A white disc fading to black at its edge, saved as `res://graphics/particles/dynamic_light/circle_320.png`. The engine's three kinds use the reference's pictures: `circle_320`, `flash_light_mask` with `flash_light_color`, and `circle_96`.
2. **Start them as the player comes in.** On the door's event, before the warp:

   ```gdscript
   Wildgrass.lights.start_after_warp(func() -> void:
       Wildgrass.lights.add(0, 0)  # a large light on the player
       Wildgrass.lights.add(4, 2, 1)  # a small flame on event 4
   )
   ```

   `start_after_warp` waits for the end of the warp (not of a crossing to a neighbour map), starts the lights, then calls the function, which adds them. `start()` starts them at once.
3. **Stop them as the player leaves.** On the way out, before the warp: `Wildgrass.lights.stop_after_warp()`. The lights hold still where they are, then stop at the end of the warp. `stop()` stops them at once.
4. **Change a light.** `add()` gives the light's number, from 0 in the order added:

   ```gdscript
   var number := Wildgrass.lights.add(0, 0)
   Wildgrass.lights.switch(number, false)  # hidden
   Wildgrass.lights.light(number).scale_to(2.0, 60)  # twice as large in a second
   ```

## The service

| `WgLightsService` | Does |
|---|---|
| `start()` | darkens the map now; what ran is cleared |
| `start_after_warp(then)` | the same at the end of the next warp, then calls `then` |
| `stop()` | clears the lights and lifts the dark |
| `stop_after_warp()` | holds the lights still, then stops them at the end of the next warp |
| `is_started()` | true from a start on, until a stop |
| `is_shown()` | true while the dark shows |
| `add(character, kind, animation, zoom_tick, opacity_tick, scale)` | adds a light, gives its number; `NOT_FOUND` (-1) for a kind, an animation or a character that is not there, `NOT_STARTED` (-2) while the dark does not show |
| `switch(number, shown)` | shows or hides a light |
| `is_flashing()` | true while the config's `flash_flag` holds |
| `light(number)` | the `WgLight`, or null |

`zoom_tick` and `opacity_tick` are where the animation starts: two flames of different ticks do not flicker together.

| `WgLight` | Meaning |
|---|---|
| `on` | shown; hidden, its ticks still move on |
| `scale` | its scale now |
| `scale_to(scale, ticks)` | grows to `scale` in `ticks` even steps, one each tick it shows; at once below 1 |
| `flash`, `flash_to(flash, ticks)` | Flash's growth, the zoom multiplied by it too (1 without), and its steps, as `scale_to()` |

## The `lights` config

| Field | Default | Meaning |
|---|---|---|
| `kinds` | the reference's three | each kind by its number: `mode` (`normal`, centred, or `direction`, before its character and turned its way), `mask` (the picture of the light) and `color` (a picture drawn in the map, or empty), paths under the graphics folder |
| `animations` | the reference's three | each animation by its number: its `zoom` list and its `opacity` list (0 to 255) |
| `flash_flag` | empty | the story flag Flash sets: while it holds, the player's lights grow `flash_scale` times in `flash_ticks` ticks; a warp onto another map clears it, the lights back at once (a crossing, a transfer onto the same map and a load keep it). Empty: Flash grows nothing |
| `flash_scale`, `flash_ticks` | `2.0`, `30` | how much the player's lights grow under Flash, and in how many ticks |

The reference's animations: 0 steady; 1 a flame, its zoom and opacity waving over 120 ticks; 2 a light breathing, its zoom waving. A kind without a mode or a mask, or an animation without its two lists, gives the defaults back, said in the log.

```json
{
  "kinds": [
    {"mode": "normal", "mask": "particles/dynamic_light/circle_320.png", "color": ""},
    {"mode": "direction", "mask": "particles/dynamic_light/flash_light_mask.png", "color": "particles/dynamic_light/flash_light_color.png"},
    {"mode": "normal", "mask": "particles/dynamic_light/circle_96.png", "color": ""},
    {"mode": "normal", "mask": "particles/dynamic_light/wall_light_48.png", "color": ""}
  ]
}
```

## Where it is drawn

- **A centred light** is drawn from its centre, 8 pixels above the bottom middle of its character's cell, lifted with the character (a jump, a bob).
- **A flash light** is drawn from its bottom middle, 12 pixels above, turned the way its character faces.
- **A colour picture** is drawn in the map: a flash light's over everything on the map, but just under its character as it faces up; a centred light's 8 pixels lower, under its character.

## Notes

- **Better than the reference:** a light grows all the way to its target, as a load puts it; the reference's stops one step short.
- **Better than the reference:** a light whose character has left the map is hidden; the reference keeps drawing it where the old event was.
- **From Studio:** the import copies Studio's `graphics/particles/dynamic_light/` whole, and Studio's scripts call the lights as `dynamic_light` ([Studio: write scripts by hand](Studio-Write-scripts-by-hand)). A project's own kinds, written in its Ruby, go in its `config/lights.json`.
- The engine's own night light (`WgNightLight`, [Set up day and night](Set-up-day-and-night)) is another thing: a light that shows at night only.
