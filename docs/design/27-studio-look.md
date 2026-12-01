# Feature 27 — Studio's look

Status: steps 1 (fonts and the message box) and 2 (the pause menu)
implemented.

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
  shadow `#D0D0C8`: the text drawn again one pixel right, one down and one
  both (measured on a picture of Studio's menu). Godot draws one shadow,
  the diagonal, and grows it by a pixel unless told not to; the Studio
  layer's texts keep it ungrown and put two copies behind, in the shadow's
  color whatever the text's own (`add_shadow()`): the message, the
  speaker's name, the choices, the menu's buttons.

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

## Step 2: the pause menu

### What Studio shows

On 320 × 240, measured in the reference and on a picture of Studio's menu:

- **The background**: the map, blurred. Each game pixel is itself × 0.30
  plus its four neighbours, one game pixel away, × 0.175 each. The map
  stands still beneath it.
- **A button per entry shown**: `menu_button.png` (126 × 23), the first at
  (192, 16), each 24 pixels below the one before. Exit is always last.
- **Its icon**: a cell of `menu_icons.png` (2 columns × 8 rows of 23 × 22)
  at (12, 0) in the button, turned about its centre (11, 11), on the
  window's pixels, the nearest texel each (a picture of Studio's menu is
  matched exactly so). Column 0 is grey (not chosen), column 1 in colour
  (chosen). The row is the entry's:
  Pokédex 0, Pokémon 1, Bag 2 (7 when a girl is played), trainer card 3,
  Options 4, Save 5, Exit 6.
- **Its text**: font 0, color 0 (`#101821`), 40 pixels in, a capital's top
  7 pixels below the button's top. Studio's shadow (`#D0D0C8`) is the text
  drawn one pixel right, one down and one both; Godot draws one, so two
  copies stand behind it, and its shadow is not grown. The trainer card's
  text is the player's name.
- **The chosen button** sits 6 pixels to the left, its icon in colour and
  rocking: from 15° to −15° in 0.5 s, then back in 0.5 s, for ever. Left
  again, it takes back its place, its icon grey and upright.
- **Opening**: the buttons start 150 pixels to the right and slide to
  their place in 0.25 s, on whole pixels (truncated), while the blur fades
  in from nothing. Only once they are in place is the chosen one marked.
  Keys and the mouse wait for the end. A slide starts on the first frame
  that shows it, as Studio's: the time spent opening the screen does not
  count.
- **Closing** (cancel, or Exit): the chosen mark taken off, the buttons
  slide 150 pixels to the right in 0.25 s while the blur fades out; then
  the menu closes. Cancel plays no sound.
- **An entry's screen**: the menu first leaves as when closing, then the
  screen opens. Once it closes, the chosen button is marked at once and
  the buttons slide back in with the blur.
- **An entry that ends the menu** (a game saved, a move used on the map):
  the menu closes at once, without sliding.
- **Keys**: up and down move round, repeating while held; confirm runs the
  entry (`confirm` sound), moving plays `cursor`. Opening plays Studio's
  decision sound. The chosen entry is kept from one opening to the next.
- **The mouse**: the pointer over a button chooses it (`cursor` sound); a
  left click on a button chooses and runs it (`confirm` sound). The mouse
  is read only in a frame where no key was.

### What we do better

- A language changed in the options: Studio closes the menu to write it
  again; ours stays open, its words rewritten (feature 10).
- The rocking: the reference restarts each loop late by however much the
  last frame overshot, so the swing drifts; ours keeps a 1-second period.
- Godot draws at the window's size, not the game's (`canvas_items`). The
  map is blurred on game pixels all the same, as Studio blurs it; the icon
  turns on the window's pixels, as Studio's does.

### The screen

`WgStudioMenuScreen` (`studio/look/studio_menu_screen.tscn`) inherits the
engine's menu screen. It draws the buttons and the blur, and plays the
moves through the menu screen's hooks (feature 10): appear, leave, hide for
an entry, show after one. The entries, their conditions, the cursor and
what each entry does stay the engine's.

The `look` config (`WgStudioLookConfig`) gains:

| Setting | Default | What |
|---|---|---|
| `interface_folder` | `res://graphics/interface/` | where `menu_button.png` and `menu_icons.png` are |
| `menu_icons` | `{pokedex: 0, pokemon: 1, bag: 2, trainer_card: 3, options: 4, save: 5, exit: 6}` | an entry's row of icons; an entry without one shows no icon |
| `menu_girl_bag` | 7 | the Bag's row when a girl is played (`Wildgrass.trainer.girl`) |

A game's entry (the sample's Debug) is a button like the others, without
an icon unless the game gives its row. Nine buttons fit (16 + 9 × 24 =
232); a game with more makes its own scene.

### Where it comes from

- **A Studio project**: the Studio layer gives the look config, its
  `interface_folder` Studio's `graphics/interface/`; the project points
  `wildgrass/screens/menu` to the Studio layer's scene. The `menu` sound
  is Studio's `decision`, which the Studio layer gives when the project
  names no `menu` sound.
- **A Godot project made from one**: the maps importer copies
  `menu_button.png` and `menu_icons.png` into `graphics/interface/` and
  has Godot import them; the project's settings point
  `wildgrass/screens/menu` to the Studio layer's scene. Studio's sound
  design is not imported yet: such a game names its sounds in its `audio`
  config.

### Setting by setting

| Setting | Engine (plain) | Studio | Mirage |
|---|---|---|---|
| `wildgrass/screens/menu` | `menu/menu_screen.tscn`, Godot's theme | `studio/look/studio_menu_screen.tscn` | its own scene: a framed column, a cursor |
| opening and closing | at once | slide and blur, 0.25 s | at once |
| icons | none | `menu_icons` | none |
| the cursor kept | yes | yes | no: back on the first entry (`keep_cursor`, feature 10) |
| sound on opening, on cancel | `menu`, `cancel` | decision, none | Mirage's |
| the mouse | yes | yes | yes |

## Step 3: the bag (designed, not built)

Studio's bag does more than the engine's: it sorts, registers items to
keys and keeps favourites, searches, gives an item to a Pokémon, shows its
items two ways, remembers where it was. Each of those is the engine's to
do first, plain (feature 8), one at a time; Studio's look comes after, in
`studio/look/`, as the menu's did.

### First, in the engine (feature 8)

| Evolution | What the reference does | What we do |
|---|---|---|
| **Remembered place** (done, feature 8) | the pocket and the line, per mode; the info mode, globally | the same, saved with the game (the info mode with the look); a mode never opened starts on its first pocket, not on another mode's place nor on the second pocket (the reference's first opening does) |
| **Sort** (done, feature 8) | by name, by number (the data's order), favourites first; the bag's order changed and saved | the same, `Wildgrass.bag.sort(pocket, by)`, names as shown, accents and case aside; in a battle's filtered list too (the reference's favourites sort is lost there) |
| **Registered items** (done, feature 8, with the shortcuts screen) | four keys (up, left, down, right) and favourites after them; a Favourites pocket lists them | the same, saved; the Favourites pocket lists the items registered, never an empty slot (the reference shows "None" lines that open the full action menu) |
| **Search** (done, feature 8) | every item held, a pattern on its name, a letter matching nothing becoming a wildcard; left by Enter only | the items the mode shows; cancel leaves it too, the list and the pocket's name back as they were (the reference keeps "Searching..." and the filtered list) |
| **Give** (done, features 8 and 25) | opens the party to give the item to a Pokémon | the same, through the party screen (feature 25) |
| **Use on a Pokémon** (done for healing, PP, EVs and mints, features 8 and 25; Rare Candy, stones and TMs next) | opens the party when the item needs one | the same |
| **Locked bag** | its counts read 0, the menu hides the Bag | the menu's part is done (`bag_locked`, feature 10) |

### Then, Studio's look

On 320 × 240, the pictures of `graphics/interface/bag/` (and
`team/Fond.png`, `tcard/button_background.png`, `pokedex/buttons.png`,
`pokedex/key_short.png`, `team/Win_Txt.png`, `team/select_button.png`):

- **Background**: `team/Fond.png` (336 × 256), its pattern sliding down and
  right 16 pixels every 0.5 s, for ever.
- **Pockets**: a 20 × 23 cell each of `pockets_inactive.png` at x 20 × i,
  y 198; the shown one from `pockets_active.png` at y 192. Menu order:
  items, balls, medicine, TMs, key items, berries, favourites.
- **Pocket name**: `win_pocket.png` at (15, 4), the name centred in 87 at
  (20, 8), color 10.
- **Bag**: `bag.png` (`bag_girl.png` for a girl), 8 drawings of 58 high,
  centred at (71, 103), its drawing the pocket's; turning a pocket shakes
  it 8 frames (x 71, 70, 69, 70, 70, 72, 73, 71).
- **List**: `button_list.png` (114 × 24) per line, every 25 pixels from
  y 18, x 191, the chosen line at x 183 in the third slot; names at +7, +2
  in color 10; the last line is Cancel. A move by one line slides in
  3 frames, then settles; a jump (wrapping round) does not slide.
- **Arrow**: `arrow.png` at (166, 72), one pixel left every other half
  second.
- **Scroll bar**: `scroll.png` at (309, 36), its thumb `button_scroll.png`
  at x 308, y 36 + 160 × line ÷ lines.
- **Info, compact** (default): `win_info_compact.png` at (9, 145), the icon
  at (10, 148), `num_x.png` and the count, the name in color 24. **Info,
  wide** (key X): `win_info_wide.png` at (0, 33), the icon, count, name,
  favourite mark, the description wrapped in 151 pixels; the bag hidden.
- **Top**: `overlay_<language>.png` (320 × 28) over all of it.
- **Bottom**: `tcard/button_background.png` at (0, 214), four key buttons
  from (3, 219) every 80 pixels, each its key's picture and its word in
  font 20 (`: action`, `: info`, `: sort`, `: quit`), color 20, 21 for
  quit.
- **An item chosen**: the screen shaded but the line and the info
  (`selec_*_shadow.png`), "<item> selected." in the bottom window, the
  choices in `team/select_button.png` windows against (306, 200): Use,
  Give, Register or Deselect, Discard, Cancel, each greyed when it cannot.
- **Sort** (key Y): the same windows: By Name, By Number, Favourites,
  Search, Cancel.
- **Sounds**: moving and turning `cursor`, X and Y `confirm`, closing
  `cancel`, a greyed choice `buzzer`.
- **Opening from the menu**: at once once the menu has left (the
  reference asks for a fade the menu never freezes for); **closing**: an
  8-frame crossfade back to the menu (with the crossfades' own step).

### What we do better (besides the table above)

- The bag rests at x 71 after a shake (the reference's drifts to 72).
- The pocket and the bag's drawing change on the same frame.
- A line's slide covers its 25 pixels both ways evenly (the reference
  slides 18 down and 16 up, then jumps the rest).
- Cancelling a choice window plays `cancel` (the reference plays the
  decision sound).
- The scroll bar follows the list after an item is used or tossed.

### Questions

- Build the engine's evolutions first, each its own PR (proposed), or the
  look first on what the engine has, the missing keys hidden?
- Selling (the shop's mode) waits for shops.

## Not yet

- Studio's number input (`numin_bg.png`, a digit at a time): the engine's
  asks the number a whole value at a time.
- The text's speed in Studio's letters a frame, the fades of the box
  (contents in ~11 frames, the whole box out in ~5), the gold window,
  faces, city images: later steps.
- The other screens: the bag, the party and the summary, the Pokédex,
  saving and loading, the options, the naming screen.
- The menu's trainer card entry: with the trainer card.
- The crossfades between screens (Studio's 16 frames into a screen, 8
  back to the menu): a step of their own, for every screen.

## Checked

Pictures of the real window, taken off screen (`tools/capture.sh` of the
sample: a window that never takes the focus), zoomed and compared with
Studio's rules: the frame's corners and tiles, the text's pixels and
shadow, the arrow, the name and choice windows, in each frame. The menu,
against a picture of Studio's own: a button and the chosen one, pixel by
pixel (the same but for 3 pixels of the font's edge, a shade apart), the
chosen icon turned to its angle there (the same but for single window
pixels at its edge); the blur against Studio's sum on every game pixel;
pictures taken during the slides.

## Tests

The skins cut by each builder (corners, tiled edges, margins), the
frames and their names, the theme's variations, the fonts by id, the
config written by the importer, the box's places with a name and choices.
The menu: the buttons' places, rows and texts (the player's name, a
girl's bag, an entry without an icon), the chosen one moved and its icon
in colour, the rocking angle over time, the slides' positions over time
(truncated) and the blur's opacity, keys and the mouse waiting for them,
cancel without a sound, an entry's screen opened after the leave and the
menu back after it, an entry that ends the menu closing at once, the
mouse choosing and running, the config's defaults and the importer
copying the pictures.
