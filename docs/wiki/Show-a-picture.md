This page covers pictures over the map: showing, moving, turning, toning and erasing pictures 1 to 50, and animated pictures from GIF files.

> **Example:** in the introduction, the professor's portrait slides in from the left over a background picture, then three animated Poké Balls open one after another before the player chooses a starter.

## Principle

`Wildgrass.screen` (a `WgScreenService`) holds up to fifty pictures, numbered 1 to 50; the engine draws them.

- A picture is drawn above the map, under the messages and screens; picture `n` over picture `n − 1`. The screen's tone does not reach it; a flash does.
- Its `position` is in game pixels from the screen's top-left, of its top-left corner or of its centre (`origin`).
- Moving, zooming, fading and toning go a share of the way left each tick (1/60 second) over the seconds given; turning goes on until stopped.
- **An animated picture** is a `WgAnimatedPicture`: its frames and how long each shows. The engine imports every `.gif` file as one. It plays from its first frame and loops, unless held on its last frame.
- Pictures are saved with the game, by their file's path, with the frame an animation was on. A picture made in code, with no file, is not restored.

## Where things go

| What | Where | Format |
|---|---|---|
| A still picture | e.g. `res://graphics/pictures/` | PNG, any size |
| An animated picture | e.g. `res://graphics/pictures/` | GIF, imported as *Animated picture* (`WgAnimatedPicture`) |

## Steps

1. **Drop the files** in `res://graphics/pictures/`. A GIF is imported by the engine's editor plugin (enabled with the addon): its Import dock says *Animated picture*. A GIF frame with no time shows for a second; its loop count is not read.
2. **Show it from an event:** add a `WgEventPicture` command (see [Event commands](Event-commands)) with `action` `SHOW`, a `number`, the `picture`, and `origin`, `position`, `zoom` (percent, `(100, 100)`), `opacity` (0 to 255), `blend` (`NORMAL`, `ADD`, `SUBTRACT`). The same command with `MOVE` (and `seconds`), `ROTATE` (`speed`), `TONE` (`tone`, `seconds`) or `ERASE` changes it.
3. **Or from code:**

   ```gdscript
   var center := WgScreenService.Origin.CENTER
   Wildgrass.screen.show_picture(1, load("res://graphics/pictures/lab.png"))
   Wildgrass.screen.show_picture(2, load("res://graphics/pictures/professor.png"), {"origin": center, "position": Vector2(-40, 80), "opacity": 0})
   Wildgrass.screen.move_picture(2, 1.0, {"position": Vector2(120, 80), "opacity": 255})
   ```

4. **Play an animation once and wait for its end:**

   ```gdscript
   Wildgrass.screen.set_picture_looping(3, false)
   Wildgrass.screen.show_picture(3, load("res://graphics/pictures/ball_open.gif"))
   while not Wildgrass.screen.picture_done(3):
       await get_tree().process_frame
   Wildgrass.screen.erase_picture(3)
   ```

   Looping off is kept for that number, whatever it shows, until turned on again.
5. **Erase them** when the scene ends: `Wildgrass.screen.erase_picture(1)`.

## The options of a picture

`show_picture(number, picture, options)` and `move_picture(number, seconds, options)` take:

| Key | Default | Meaning |
|---|---|---|
| `origin` | `WgScreenService.Origin.TOP_LEFT` | `TOP_LEFT` or `CENTER`: which point `position` places |
| `position` | `Vector2.ZERO` | game pixels from the screen's top-left |
| `zoom` | `Vector2(100, 100)` | percent, across and down |
| `opacity` | `255` | 0 to 255 |
| `blend` | `WgScreenService.Blend.NORMAL` | `NORMAL`, `ADD` or `SUBTRACT` |

`move_picture` keeps what it is not given.

## The pictures in code

| Call on `Wildgrass.screen` | Does |
|---|---|
| `show_picture(number, picture, options)` | shows a `Texture2D` or a `WgAnimatedPicture` as picture `number` |
| `move_picture(number, seconds, options)` | moves, zooms, fades it over `seconds` |
| `rotate_picture(number, speed)` | turns it `speed / 2` degrees a tick; `0` stops |
| `tone_picture(number, target, seconds)` | tones it toward `Vector4(red, green, blue, gray)` |
| `erase_picture(number)` | removes it |
| `picture(number)` | how it shows now: `texture` or `animation`, `frame`, `origin`, `position`, `zoom`, `opacity`, `blend`, `tone`, `angle`; empty if none |
| `picture_numbers()` | the numbers shown |
| `picture_done(number)` | true on an animation's last frame; true for a still picture or none |
| `set_picture_looping(number, looping)`, `is_picture_looping(number)` | `false`: it stays on its last frame |
| `step_picture(number)` | moves its animation one tick at once |

A number outside 1 to 50 is logged and does nothing.

## An animation made in code

`WgAnimatedPicture.from_frames(frames, seconds)` makes one from images of one size and the seconds each shows; `null` if they differ in size or count:

```gdscript
var open_eyes := (load("res://graphics/pictures/blink_1.png") as Texture2D).get_image()
var shut_eyes := (load("res://graphics/pictures/blink_2.png") as Texture2D).get_image()
var frames: Array[Image] = [open_eyes, shut_eyes]
var blink := WgAnimatedPicture.from_frames(frames, PackedFloat64Array([2.0, 0.1]))
Wildgrass.screen.show_picture(4, blink)
```

Shown so, it is not restored with a saved game: save it as a resource file in the editor (`ResourceSaver.save()`) and show that file. Its fields: `size`, `rects`, `parts`, `overlays`, `seconds`; `frame_count()`, `milliseconds(index)`, `lay(canvas, index)`.

## See also

- [Control the screen](Control-the-screen): tone, flash, shake, freeze.
- [Event commands](Event-commands): `WgEventPicture`.
- [Studio: import a project](Studio-Import-a-project): a Studio project's pictures and GIFs are copied into `res://graphics/pictures/`.
