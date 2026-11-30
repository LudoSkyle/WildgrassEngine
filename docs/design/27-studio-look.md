# Feature 27 — Studio's look

Status: step 1 implemented (fonts and the message box).

A Studio project's screens drawn as Studio draws them: its fonts, its
windowskins, its interface pictures, its layouts. The engine's own screens
stay plain and replaceable (Godot's theme); the Studio layer brings
Studio's, one screen at a time, each a scene that inherits the engine's
and is pointed to by `wildgrass/screens/<name>`. A Godot project made from
a Studio project gets them from the importers, reading no Studio file at
run time.

## Step 1: fonts and the message box

### Fonts

Studio's `texts_config.json` (`fonts.ttfFiles`, `fonts.altSizes`) gives
fonts by id: a file of `Fonts/`, a size, a line height. Id 0 (PokemonDS,
13 pixels, lines of 16) writes messages, choices and names.

- Drawn as Studio draws them: the size in game pixels, no antialiasing, a
  pixel font scaled to the window by whole steps (Godot's fixed size), so a
  letter is the same pixels as Studio's at any window size.
- A text's color is a color of Studio's palette (`graphics/windowskins/
  _colors.png`: row 1 the fill, row 2 the shadow; the dialogue config's
  `colors` already hold the fills); the message's is 0 (`#101821`), its
  shadow `#D0D0C8`, one pixel right and down.

### Windowskins

A Studio windowskin is not RPG Maker's: a picture cut in nine by a builder
of `window.json` (`[x, y, width, height, left, top(, right, bottom)]`):
`message_box` for a skin whose name starts with `m_`, `generic` for any
other. The corners are copied as they are, the edges and the middle
repeated (tiled, the last tile cut, never stretched); the text sits
`left`, `top`, `right`, `bottom` inside. Godot's `StyleBoxTexture`, its
margins the builder's and its axes tiled, draws exactly this.

The frames the player picks in the options (`message_frame`) are
`window.json`'s `message_frames` (`message` "X/Y", `m_1` "Gold"…), each a
style of the dialogue: the Studio theme defines `MessageFrame_<skin>`.
The first, `message`, is the default.

### The message box

As Studio's, on 320 × 240:

- 316 × 48 (2 lines of 16 inside its builder's margins), 2 pixels from the
  screen's edges (`borderSpacing`), at the bottom, top or middle;
- the text 284 pixels wide, two lines; a full box scrolls a line up by 16
  pixels in 16 frames (the dialogue's `scroll` advance at 60 pixels a
  second);
- the waiting arrow, `pause2.png`'s four drawings of 10 × 12 in turn, each
  16 frames, at 13 pixels from the frame's right and 16 from its bottom;
- the speaker's name in a `generic` window `message`, its text's width +
  32 by 32, above the frame's left corner, 2 pixels apart (below when the
  box is at the top);
- the choices in a window of the same skin, against the frame's right
  edge, above it (below at the top), 2 pixels apart: as wide as the widest
  choice + 44 (+ 10 for an `m_` skin), 16 a choice + 16; each choice 12
  pixels in, `cursor.png` at its left, pulsing from opaque to half and
  back every 128 frames.

### Where it comes from

- **A Studio project**: the Studio layer gives the `look` config from
  `texts_config.json`, `window.json` and the fonts and pictures where
  Studio keeps them; the project points `wildgrass/screens/message_box` to
  the Studio layer's scene (`studio/look/studio_message_box.tscn`), and
  lists its frames in the dialogue config.
- **A Godot project made from one**: the maps importer copies `Fonts/`
  into `fonts/`, `graphics/windowskins/` and the interface pictures used
  into `graphics/`, and writes `config/look.json` (the fonts, the builders,
  the frames, the box's lines and spacing); the project's settings point
  `wildgrass/screens/message_box` to the Studio layer's scene.

The box (`WgStudioMessageBox`) is the engine's, dressed when the dialogue
opens it: the theme (`studio_look.gd`), its places as above, each choice
written by a `Label` over its button (a `Button` draws no shadow). With
no frame picked, Studio's first. The options' `message_frame` defaults to
the first frame listed (Studio lists no plain one).

## Not yet

- Studio's number input (`numin_bg.png`, a digit at a time): the engine's
  asks the number a whole value at a time.
- The text's speed in Studio's letters a frame, the fades of the box
  (contents in ~11 frames, the whole box out in ~5), the gold window,
  faces, city images: later steps.
- The other screens: the pause menu, the bag, the party and the summary,
  the Pokédex, saving and loading, the options, the naming screen.

## Checked

Pictures of the real window, taken off screen (`tools/capture.sh` of the
sample: a window that never takes the focus), zoomed and compared with
Studio's rules: the frame's corners and tiles, the text's pixels and
shadow, the arrow, the name and choice windows, in each frame.

## Tests

The skins cut by each builder (corners, tiled edges, margins), the
frames and their names, the theme's variations, the fonts by id, the
config written by the importer, the box's places with a name and choices.
