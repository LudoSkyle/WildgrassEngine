# Feature 51 — Videos

An event plays a video: an opening, a cut scene. The owner approved it on
22/12 in Ogg Theora only, the format Godot plays with nothing added; no
conversion at the import.

## What the reference does

- A scene of its own plays a video file, given by its path from the
  game's folder, with two options: `aliased` (drawn without smoothing)
  and `skip_delay`, the seconds the player waits before the video may be
  skipped; infinite by default: not skippable.
- It stops the music as it starts, and hides the map behind it.
- The video is stretched to the screen's width, its height kept in
  proportion, centred vertically.
- After the delay, A, B or a left click stops it. It ends by itself at
  its last frame.
- Its fault: the music it stops never comes back. The map stays silent
  until the next map's music.
- It plays the formats of the library it carries (WebM and others).

## What the engine does

A screen, `video` (`WgVideoScreen`, a new folder `video/`), opened from an
event's list by a new command or from code:

```gdscript
# From code: the list or the script waits until it closes.
var screen := Wildgrass.screens.open(&"video", {"video": "intro.ogv", "skip_after": 2.0})
await screen.closed
```

```text
# In an event's list (the inspector): a WgEventVideo command.
video = "intro.ogv", skip_after = 2.0
```

- **`video`**: a `VideoStream` resource, or a path: `res://…` or
  `user://…` as it is, else inside the `wildgrass/paths/videos` folder
  (`res://videos/` by default, a new kind of folder). Godot reads `.ogv`
  files as `VideoStreamTheora` with nothing added. The screen takes any
  `VideoStream`: a game that adds an addon reading another format (MP4,
  WebM…) gives its stream or its path, and it plays the same. The engine
  depends on no such addon.
- **`skip_after`**: seconds before the confirm key, the cancel key or a
  left click stops it; below 0 (the default), never: the reference's
  infinite delay. Counted in the engine's time, frame by frame.
- **`pixelated`**: drawn without smoothing (the reference's `aliased`).
- **Drawn** over everything, on black, as large as the screen allows with
  its proportions kept, centred: the reference fits the width only, which
  crops a video taller than the screen.
- **The music** is paused as it opens and goes on where it was as it
  closes, as under a jingle; the ambience goes on. Better than the
  reference, whose music never comes back. Not through `memorize()`: that
  one place is the event's own (`memorize_sound`), a video in between
  would overwrite it.
- **The map** stands still under it (`stills_map`), as under every scene.
- A path with no file, or a file Godot cannot play, is logged and the
  screen closes at once: the list goes on.
- The command `WgEventVideo` opens the screen and holds the list until it
  closes, as `WgEventBoxes` does.

## Studio

The word `play_movie(filename, aliased := false, skip_delay := INF)`, in
the Studio words' own file (`studio/studio_movie_words.gd`, below the
protagonists' words in the chain): the path from the Studio project's
folder (`wildgrass/paths/studio`), as the reference's. A Studio project
keeping WebM videos plays nothing until they are converted to `.ogv` or an
addon is added: the wiki says so.

## Resources and objects

The stream is loaded when the screen opens (one `load()`), its player is
one `VideoStreamPlayer` in the screen's scene; both are freed as it
closes. Nothing is kept between two videos.

| Setting | Default | Studio | Mirage |
|---|---|---|---|
| `wildgrass/paths/videos` | `res://videos/` | the project's folder | not used |
| `skip_after` | never | `skip_delay`, infinite by default | not used |

## Spec ids

EVT-190 to EVT-199 (the command), SND-050 to SND-059 (the music paused and
resumed), STU-390 to STU-399 (the word).

## Wiki

A page "Play a video": the command, the code, `skip_after`, the folder,
and that Godot plays Ogg Theora only: for MP4 or WebM, add an addon that
reads them to your own project, or convert the file to `.ogv` (with
ffmpeg, for one).
