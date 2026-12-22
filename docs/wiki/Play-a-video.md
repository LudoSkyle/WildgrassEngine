This page covers videos: an opening, a cut scene, played over everything from an event or from code, the music paused meanwhile.

> **Example:** a new game opens on a short film of your region. An event on the first map plays `intro.ogv`; after two seconds, the player may skip it with A, B or a click. The town's music stops while it plays and goes on where it was once it ends.

## Principle

A video plays on the `video` screen (`WgVideoScreen`), which Godot's `VideoStreamPlayer` draws.

- **Ogg Theora only.** Godot plays `.ogv` files with nothing added: put them in your project and the editor imports them as videos. MP4, WebM and the others need an addon that reads them, added to your own project; the engine depends on none and converts nothing.
- Drawn over everything, on black, as large as the screen allows with its proportions kept, centred.
- **The music is paused** as it starts and goes on where it was as it ends, as under a jingle. The ambience goes on. The map stands still under it.
- It ends by itself at its last frame. After `skip_after` seconds, the confirm key, the cancel key or a left click stops it; by default, nothing does.
- A video missing, or a file Godot cannot play, is logged and the screen closes at once: the list goes on.

## Where things go

| What | Where | Format |
|---|---|---|
| The videos | `res://videos/` (the `videos` folder, *wildgrass/paths/videos*) | `.ogv` |
| Played from an event | the event's list | the command `WgEventVideo` |
| Played from code | any script | `Wildgrass.screens.open(&"video", {...})` |

## Steps

1. **Convert your video to Ogg Theora** if it is not one. With ffmpeg, for one:

   ```bash
   ffmpeg -i intro.mp4 -c:v libtheora -q:v 7 -c:a libvorbis -q:a 5 intro.ogv
   ```

2. **Put it in** `res://videos/intro.ogv`.
3. **Play it from an event:** give its list the command `WgEventVideo`, its `video` field the file, `skip_after` 2. The list waits until it ends or is skipped (see [Event commands](Event-commands)).
4. **Or from code**, and wait for it:

   ```gdscript
   var screen := Wildgrass.screens.open(&"video", {"video": "intro.ogv", "skip_after": 2.0})
   await screen.closed
   ```

## The screen's arguments

| Argument | Default | Meaning |
|---|---|---|
| `video` | | a `VideoStream`, or a path: `res://…` or `user://…` as it is, else inside the folder of kind `folder` |
| `folder` | `videos` | the kind of folder a short path is read in (see [Configure the engine](Configure-the-engine#the-folders)) |
| `skip_after` | -1 | seconds before a key stops it; below 0, never |
| `pixelated` | false | drawn without smoothing, for pixel art |

The command `WgEventVideo` has the same `video` (a `VideoStream` resource, chosen in the inspector), `skip_after` and `pixelated`.

## Another format

The screen plays any `VideoStream`. An addon that reads MP4 or WebM gives its own `VideoStream` resource: give that resource, or its file's path, as `video`, and it plays the same, music paused and skip included. Without such an addon, a `.mp4` or `.webm` file is not a video to Godot: the screen logs `'…' is not a video` (or `no video at '…'` when nothing was imported) and closes.

## Replace it

The scene is `res://addons/wildgrass/video/video_screen.tscn`: a `Frame` (`AspectRatioContainer`) holding a `Player` (`VideoStreamPlayer`), on a black background. Give your own through *wildgrass/screens/video* (see [Replace a screen](Replace-a-screen)); a script extending `WgVideoScreen` keeps the music, the skip and the end.

## In a Studio project

Studio's scripts play a video with `play_movie(filename, aliased, skip_delay)`: the path from the Studio project's folder, `aliased` drawn without smoothing, `skip_delay` the seconds before it may be skipped (never by default). A Studio project's videos are often WebM: convert them to `.ogv` (step 1), keeping their names but the extension, and change the path in the script, or add an addon that reads them (see [Studio: write scripts by hand](Studio-Write-scripts-by-hand)).

## Check it

- The video shows, centred, its proportions kept; the music stops, and comes back where it was once it ends.
- Before `skip_after`, A does nothing; after, A, B or a left click ends it.
- A wrong path logs `no video at '…'` in the output, and the list goes on.

## See also

- [Play music and sounds](Play-music-and-sounds): the music a video pauses.
- [Event commands](Event-commands): `WgEventVideo`.
- [Replace a screen](Replace-a-screen): your own `video` screen.
