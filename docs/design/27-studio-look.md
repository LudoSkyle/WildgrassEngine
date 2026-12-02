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

### Read once

The reference reads its fonts as the game starts and keeps each
windowskin once first drawn. The look does as much: each font and each
picture is read once, the text's theme and the box's built once, then kept
on the `look` config for the game (`built`) and shared by every box and
menu opened. A field of the look changed builds anew. The box and the menu
build it as the game starts (their `_prepare()`, foundation: Screens), so
even the first message opens at once. Before, each opening read the fonts
again and the 19 windowskins of the sample: 14 ms, and up to 127 ms on a
busy machine.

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

## Step 3: the bag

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

`WgStudioBagScreen` (`studio/look/studio_bag_screen.tscn`), the engine's
bag screen drawn as the reference draws it, on 320 × 240, its pictures from
the look's `interface_folder` (copied at import: `bag/*`, `team/fond`,
`tcard/button_background`, `pokedex/buttons`, `pokedex/key_short`).
Every number below is read from the reference's code, and checked
against pictures of Studio's own bag (each text's rows and columns, pixel
by pixel). A text is given by its box, as the reference gives it (its
corner, then its height), and placed in it as step 4 says, with Studio's
shadow; font 0 unless said.

- **Background**: `team/fond` (336 × 256), drifting 16 pixels right and
  down in 0.5 s, then back to its start, for ever; z −10.
- **Pockets**: a 20 × 23 cell each, at x 20 × i, y 198, from
  `bag/pockets_inactive` (8 cells: items, balls, medicine, TMs, key items,
  berries, letters, favourites); the shown one from `bag/pockets_active`,
  at y 192.
- **Pocket name**: `bag/win_pocket` at (15, 4); the name centred in a box
  87 wide at (20, 10), 13 high, color 10; "Searching..." while searching.
- **Bag**: `bag/bag` (8 drawings of 56 × 58, a girl's `bag/bag_girl`, 64
  wide), centred at (71, 103), the drawing of the pocket's cell; hidden in
  the wide info. Turning a pocket shakes it, a frame each: x 71, 70, 69,
  70, 70, 72, 73, 71, the list and name turning on the 4th frame, the
  drawing on the 5th.
- **List**: 9 buttons `bag/button_list` (114 × 24) at x 191, y 18 + 25 i,
  the 3rd (the line under the cursor) at x 183; each its line's name in a box
  at +7, +4, 13 high, color 10, the Cancel line as an item's; slots before the first
  line or past the last hidden. No counts in the list.
- **Arrow**: `bag/arrow` at (166, 72), at x 165 every other half second.
- **Scroll bar**: `bag/scroll` at (309, 36); its thumb `bag/button_scroll`
  at x 308, y 36 + 160 × line ÷ lines (the Cancel line's index, 1 at least).
- **Compact info** (the bag's `info`, feature 8): `bag/win_info_compact`
  at (9, 145); the icon at (10, 148); `bag/num_x` at (44, 152) and the
  count at (50, 146), color 10, for a consumed item only; the name at
  (45, 161), color 24 (boxes 13 high).
- **Wide info**: `bag/win_info_wide` at (0, 33); the icon at (0, 36);
  `num_x` at (34, 40) and the count at (41, 34); `bag/icon_fav` at
  (147, 39) for an item registered; the name at (34, 50), color 24 (boxes
  13 high); the description at (3, 70), wrapped in 151 pixels, a line
  every 16.
- **The Cancel line** shows `icons/return` in the info windows, nothing
  else.
- **Top**: `bag/overlay_<language>` (`overlay_en` else) over it all.
- **Bottom**: `tcard/button_background` at (0, 214); four key buttons at
  x 3, 83, 163, 243, y 219, from `pokedex/buttons` (74 × 19 cells, the
  last one's column 2), each its key's picture (`pokedex/key_short`, 16 ×
  16 cells) and its word in a box at +17, +3, 13 high, in font 20, color 20 (the last 21):
  `: action`, `: info`, `: sort`, `: quit` (the `hold` mode: `: give`,
  `: cancel`).
- **While asking** (an item's choices, the sort's), the screen is shaded
  but the line and the info window: `bag/selec_compact_shadow` or
  `bag/selec_wide_shadow`, as the info is.
- **Searching**: `bag/search_bar` at (3, 220), the letters at (32, 221), 13 high,
  over the bottom bar.
- **Asking** (an item's choices, where to register it, the sort's): the
  question on the bottom line, `team/win_txt` at (0, 217), its text in a box at
  (5, 222), 15 high, in color 9, over the first three key buttons; the choices in a
  `team/select_button` frame (cut 11, 3, 100, 16; contents 12, 3) against
  x 306, its rows' bottom at y 200, 16 a row and 6 more, as wide as the
  widest choice and 36; each in a box at +24, +3 + 16 i, 16 high, in color 0, the
  windowskins' `cursor` at +8, +3 + 16 i; up and down go round; cancel
  answers as the question says (the last choice, or nothing for where to
  register). The engine's bag screen asks through `_choose()`, which a look
  replaces; what follows (how many to toss, sorted) is said in the message
  box, as the reference's.
- **Sounds**: moving and turning `cursor`, closing `cancel` (the engine's
  screens' own).

### What we do better (besides the table above)

- The bag rests at x 71 after a shake (the reference's drifts to 72).
- The pocket and the bag's drawing change on the same frame.
- A line's slide covers its 25 pixels both ways evenly, in 3 frames, the
  chosen button moving with it (the reference slides 18 up and 16 down,
  then jumps, and moves the button only one way).
- The list, the scroll bar and the info change on the same frame (the
  reference's info leads its list by a slide).
- The scroll bar follows the list after an item is used or tossed.
- A search ends with the pocket's name and list back (feature 8).
- Its look is built as the game starts (`_prepare()`, foundation:
  Screens): its fonts, its pictures (`PICTURES`, and the overlay of the
  language shown), the cursor and the colours' palette, kept on the look
  (`studio_look.image()` for the palette's pixels, read once instead of at
  each opening). The reference reads its pictures at the bag's first
  opening; ours opened first in 19-25 ms (232 ms from a cold disk), now
  6-10 ms, as the next ones.

### Not yet (the bag)

- The reference's choices wait a quarter of a second before taking a key,
  and a sixth after each move: ours take keys at once.
- The mouse; the shop's price and the `berry` mode.

## Step 4: the party

`WgStudioPartyScreen` (`studio/look/studio_party_screen.tscn`) and its
places, `WgStudioPartyPlace`: the engine's party screen (feature 25), drawn
as the reference draws it, on 320 × 240, through the screen's hooks
(`place_scene`, `_made`, `_choose`). What the bag and the party share, the
drifting background, the key buttons, the bottom line and the choices'
windows, is drawn once, by `studio/look/studio_frame.gd`, for both. Its
pictures are copied at import with the others (`team/*`, `statuts<en|fr>`,
`battlebar_gender`). Every number is read from the reference's code, and
checked against pictures of Studio's own party screen, pixel by pixel.

Its fonts and pictures are read as the game starts (`_prepare`, as the
bag's), each picture as the frame finds it: its first opening reads none.

### Pictures and texts, as the reference finds and writes them

For every Studio screen (the bag's too), measured on Studio's pictures:

- **A picture** of the interface is looked for as `<name><language>`,
  then `<name>en`, then `<name>` (the game's language: `fr`, `en`…).
  The places ask `team/but_party`: in French, `but_partyen`, since there
  is no `but_partyfr`; the French `but_party.png`, laid out otherwise,
  never shows. Each picture is looked for once per screen.
- **A text** in a box at `y`, `height` high (a line of its font if not
  given), its font `size` high: its line's top at `y − 2 + ⌊(height −
  size) / 2⌋ + size − ascent`, the ascent Godot's (font 0: 13 and 10,
  font 20: 11 and 9). The menu's texts (boxes 23 high) stand 8 below
  their box, the places' names 4, the HP and the keys' words 3.
- **Centred**, a text stands a pixel further right than Godot centres it:
  the reference measures it without its last letter's spacing.
- **A long text** wraps a line every box's height (16 for the bag's
  description), not every font's line (13).

- **Background**: `team/fond`, drifting as the bag's.
- **Places**: 131 × 52, at (15, 7), (175, 31), (15, 71), (175, 95),
  (15, 135), (175, 159), the party's order; under the header.
- **A place's background**: a 56-high cell of `team/but_party` (found
  as above): normal, picked, fainted, picked, egg,
  picked.
- **In a place** (texts in boxes 16 high unless said): the icon at
  (1, 1); the name at (35, 10), color 9;
  the gender's mark, a third of `battlebar_gender` (none, male, female),
  at (117, 13); `team/item` at (108, 24) when it holds an item; the level
  at (23, 31) in the font's own figures, the "Lv" the background's; the
  status, a row of `statuts` (poison 1, paralysis 2, burn 3,
  sleep 4, freeze 5, toxic 8), at (104, 39); the HP bar, `team/hpbars`
  at (49, 27), its fill the row of its state (green, yellow, red) cut to
  53 × the HP left, rounded up, a pixel at least; `hp / max` in font 20,
  centred in a box 56 wide at (47, 32), 13 high. An egg: its icon and name only.
- **Item or note**: `team/but_object` (120 × 17, its second cell on a
  picked place) at (9, 32), the held item's name or a note (`ABLE!`, a
  rank…) at (12, 33): color 1 for able and a rank, 2 for unable and
  banned, 0 else; 9 on a picked place.
- **Header**: `team/frame` (found as above: `framefr`, `frameen`) at
  (0, 0).
- **Cursor**: `team/cursors`, its drawing (0, 0, 132, 52) and (0, 64,
  132, 52) a second each, at the place + (3, 3).
- **Keys**: as the bag's, `: infos`, `: sw. Pkmn`, `: sw. item`,
  `: cancel` (choosing a team: `: confirm`).
- **A mode's question** (`Choose a Pokémon.`…): on the bottom line, as the
  bag asks.
- **Asking** (what to do with a Pokémon, which move…): the screen
  darkened but the place, `team/dark<place + 1>` (its top 214 pixels: the
  key bar stays), fading in 8 frames and out in 8; the question on the
  bottom line; the choices in the bag's windows, their corner at the
  place + (53, 32), moved up all their rows but one when they would cover
  the bar, as the reference.

### What we do better

- The right column's choices stay on the screen: the reference lets a
  wide window go past its right edge; ours moves left. Nor do they go
  above the screen's top.
- The bag and the party draw their keys, line and choices with the same
  code: a fix to one is a fix to both.

### Not yet (the party)

- As the bag's, the choices take keys at once (the reference waits a
  quarter of a second).
- Studio's summary: a later step; the game's own summary screen, if it
  has one, opens meanwhile.
- The mouse; the battle's party.

## Not yet

- Studio's number input (`numin_bg.png`, a digit at a time): the engine's
  asks the number a whole value at a time.
- The text's speed in Studio's letters a frame, the fades of the box
  (contents in ~11 frames, the whole box out in ~5), the gold window,
  faces, city images: later steps.
- The other screens: the summary, the Pokédex,
  saving and loading, the options, the naming screen.
- The menu's trainer card entry: with the trainer card.
- The crossfades between screens (Studio's 16 frames into a screen, 8
  back to the menu): a step of their own, for every screen.

## Checked

The bag and the party against Studio's own pictures of them (French, 4
times as large): each text's rows and columns, the places' backgrounds,
the key buttons, pixel by pixel; the same but for the words the sample
writes otherwise.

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
The party: the places' corners and order, a place's drawing (its
background cell, gender, held mark, level figures, status row, HP bar
cut and row, HP), the fainted and egg cells, the cursor and its two
drawings, the darkening and its fade, the choices by the place, moved up
and kept within the screen, a mode's question and the key words, the
notes' frame and colors, picked or not.
