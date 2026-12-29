This page covers what a scene does to the whole screen: tone the map, flash, shake, scroll the view away from the player, and freeze the screen then show it again through a transition.

> **Example:** a cutscene darkens the map to night blue, the ground shakes as a legendary Pokémon roars, a white flash hides it leaving, and the view scrolls four cells up to show the empty cave mouth before coming back.

## Principle

`Wildgrass.screen` (a `WgScreenService`) holds the screen's state; the engine draws it each frame. It counts time in ticks of 1/60 second, and its effects move a share of the way left each tick.

- **Tone:** red, green and blue added to the map (-255 to 255) and gray (0 to 255), as a `Vector4(red, green, blue, gray)`. It tones the map and its characters, not the pictures nor the screens. While a tone is set, the day's tint gives way to it; back to `Vector4.ZERO`, the day's tint returns (see [Set up day and night](Set-up-day-and-night)). While the day and night are on, a tone goes at once when the player reaches a map, the same map included: tone back after a move only with them off. For a tone a map keeps, see [Put an overlay on the map](Put-an-overlay-on-the-map#a-tone-a-map-keeps).
- **Flash:** a colour over the map and pictures, its alpha fading to 0.
- **Shake:** the map and its characters swing sideways; `power` and `speed` from 1 to 9.
- **Scroll:** the view moves cells away from the player, kept inside the map, and stays there until scrolled back or the player is warped (a door, a transfer).
- **Freeze, then transition:** the screen holds still until a transition shows the new one, by a dissolve or through a transition picture. A freeze with no transition comes back by itself after 10 ticks.
- The tone, the scroll and the pictures are saved with the game (part `screen`); a new game starts with none.

## Where things go

| What | Where | Format |
|---|---|---|
| A transition picture | e.g. `res://graphics/transitions/` | a grayscale PNG, stretched to the screen: dark parts go first |
| A cell's size, for scrolling | `res://config/map.json` | `tile_size` (see [Add a map](Add-a-map)) |

## Steps

1. **In an event**, add the commands of the screen (see [Event commands](Event-commands)): `WgEventScreenTone` (`tone`, `seconds`), `WgEventScreenFlash` (`color`, `seconds`), `WgEventScreenShake` (`power`, `speed`, `seconds`), `WgEventScrollMap` (`direction`, `cells`, `speed`), `WgEventFreezeScreen`, `WgEventScreenTransition` (`texture`, `seconds`).
2. **In code**, the same calls:

   ```gdscript
   Wildgrass.screen.tone_to(Vector4(-68, -51, 0, 0), 1.0)        # night blue, over a second
   Wildgrass.screen.shake_screen(5, 5, 2.0)                      # power, speed, seconds
   Wildgrass.screen.flash(Color.WHITE, 0.5)
   Wildgrass.screen.scroll(Vector2i.UP, 4, 4)                    # direction, cells, speed
   ```

3. **Wait for an effect** when the scene must: a scroll with `is_scrolling()`, a transition with `is_transitioning()`; a tone or flash by waiting its seconds.
4. **Bring things back.** `tone_to(Vector4.ZERO, 1.0)` returns to the day's tint; `scroll(Vector2i.DOWN, 4, 4)` brings the view back.
5. **Change the scene behind a still screen:**

   ```gdscript
   Wildgrass.screen.freeze()
   # move characters, show pictures: nothing shows yet
   Wildgrass.screen.transition(load("res://graphics/transitions/spiral.png"), 1.0)
   ```

   `transition()` does nothing unless the screen is frozen. Without a picture it dissolves in 20 ticks; with one, 60 ticks; `seconds` above 0 sets the length.

## The screen in code

| Call on `Wildgrass.screen` | Does |
|---|---|
| `tone_to(target, seconds)` | tones the map toward `target` (`Vector4`); `0` seconds: at once |
| `flash(color, seconds)` | flashes `color`, fading over `seconds` |
| `shake_screen(power, speed, seconds)` | shakes sideways, `power` and `speed` 1 to 9 |
| `scroll(direction, cells, speed)` | scrolls `cells` cells toward `direction`, `speed` 1 to 6 (2^speed / 128 cells a tick) |
| `scroll_by(pixels)` | moves the view at once, kept inside the map |
| `is_scrolling()`, `reset_scroll()` | |
| `freeze()`, `transition(texture, seconds)`, `is_transitioning()` | |
| `tone`, `flash_color`, `shake`, `scroll_offset`, `frozen`, `transition_progress` | the state shown now |
| `day_share` | how much of the day's tint shows: 0 under a tone, 1 without |
| `reset()` | no tone, flash, shake, scroll, picture; not frozen |
| `await picture_of_map(scale)` | the map as it shows now, drawn once off screen without the message box or the screens over it (they stay shown), with its tone, pictures and flash (a `CanvasLayer` in the group `wg_in_picture` is in the map's picture: add a layer of your own over the map to it), in game pixels, `scale` times as large (below 1: 1): an `Image` to save; null headless |

Pictures over the map are the same service's: see [Show a picture](Show-a-picture). A door's fade between maps is the map's transition (see [Connect maps with doors](Connect-maps-with-doors)).

## See also

- [Event commands](Event-commands): the screen's commands.
- [Show a picture](Show-a-picture): pictures 1 to 50.
- [Set up day and night](Set-up-day-and-night): the day's tint under the tone.
- [Add weather](Add-weather): rain, snow and fog over the map.
