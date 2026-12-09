# Feature 27 — Studio's look

Status: steps 1 to 13 (fonts and the message box, the pause menu, the
bag, the party, the summary, the options, the Pokédex, saving and
loading, the naming screen, the number asked, the box's fades, the
money beside the box, the faces) implemented.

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
  speaker's name, the choices, the menu's buttons. The copies take no fade
  of their own, only their text's: made as the message box fades in, they
  were kept unseen until 09/12 (measured on Studio's picture of the money
  NPC's message: now the same, pixel by pixel).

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
- a line's words placed in it as any text in its box (step 4), the
  reference writing them so: two pixels lower than Godot's line with
  Studio's font, the text as high (Studio's pictures of the options, step
  6);
- the waiting arrow, `pause2.png`'s four drawings of 10 × 12 in turn, each
  16 frames, at 13 pixels from the frame's right and 16 from its bottom;
- the speaker's name in a `generic` window `message`, its text's width +
  32 by 32, above the frame's left corner, 2 pixels apart (below when the
  box is at the top);
- the choices in a window of the same skin, against the frame's right
  edge, above it (below at the top), 2 pixels apart: as wide as the widest
  choice + 44 (+ 10 for an `m_` skin), 16 a choice + 16; each choice 12
  pixels in, `cursor.png` at its left, pulsing from opaque to half and
  back every 128 frames;
- up and down resting 0.15 s after each move, confirm and cancel taken
  meanwhile: the reference's window of choices, the bag's and the party's
  own (`studio/look/studio_choice_pace.gd`, shared with them); no first
  wait, which the reference keeps for a screen's choices.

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
| **Use on a Pokémon** (done for healing, PP, EVs and mints, features 8 and 25; TMs, stones and the Rare Candy, feature 29) | opens the party when the item needs one | the same |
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
  register). As the reference, no key is taken in the first quarter of a
  second the choices show (`CHOICE_WAIT`, its `display_choice`), and up
  and down rest 0.15 s after each move (`CHOICE_REST`, its choice window's
  `cool_down`), confirm and cancel taken meanwhile; a key held goes again
  as the engine repeats it. The engine's bag screen asks through `_choose()`, which a look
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
- **Centred**, a text stands where the reference centres it: by its ink,
  from its first letter's to its last's, half the room left rounded down
  (`ink_width()` of `studio_text.gd`), again at each new word. Godot's
  centre a pixel right was right for most words, not all: "Objets",
  "Médicaments", "Poké Balls", "Route Bordemer", "Seaside Route", "Tour"
  stood a pixel too far right. These follow the reference's rule (no Studio picture
  shows them); the party's HP, which a picture shows, do not move.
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
  `: cancel` (choosing a team: `: confirm`; `: cancel` hidden when the
  screen can't be left, a fainted Pokémon replaced in a battle).
- **A mode's question** (`Choose a Pokémon.`…): on the bottom line, as the
  bag asks.
- **Asking** (what to do with a Pokémon, which move…): the screen
  darkened but the place, `team/dark<place + 1>` (its top 214 pixels: the
  key bar stays), fading in 8 frames and out in 8; the question on the
  bottom line; the choices in the bag's windows, their corner at the
  place + (53, 32), moved up all their rows but one when they would cover
  the bar, as the reference; waiting and resting as the bag's.

### What we do better

- The right column's choices stay on the screen: the reference lets a
  wide window go past its right edge; ours moves left. Nor do they go
  above the screen's top.
- The bag and the party draw their keys, line and choices with the same
  code: a fix to one is a fix to both.
- A Pokémon replaced in a battle can't be left: the reference still shows
  `: cancel`, which does nothing; ours hides it.
- The menu's choices hide what can't be taken: the reference greys Take
  for a Pokémon holding nothing (four rows), ours shows three.

The battle's party (the `battle` and `battle_item` modes) is this same
screen: checked against Studio's pictures of it (opening, the cursor on a
Pokémon, its Switch and Summary, a Potion's Possible and Impossible),
the same but the egg's note (Studio shows none; ours, `Impossible`).

### Not yet (the party)

- The mouse.

## Step 5: the summary

`WgStudioSummaryScreen` (`studio/look/studio_summary_screen.tscn`): the
engine's summary screen (feature 26) drawn as the reference draws it, on
320 × 240. What it shows, its keys and its values stay the engine's; the
look replaces only how a page is drawn (`_show_pokemon()`, `_show_page()`,
`_show_keys()`, feature 26: For a look). Every number is read from the
reference's code and checked against pictures of Studio's own summary,
pixel by pixel. Its pictures are copied at import with the others
(`summary/*`, `exp_bar`, `bar_exp`, `menu_pokemon_hp`, `types*`,
`skill_categories`, `shiny`, `icon_pokerus_*`, `contest/star`,
`contest/hearts`, `conditions*`; the ribbons' with the ribbons).

A text is given by its box and placed in it as step 4 says, with Studio's
shadow; font 0 unless said, its color the font's (0) unless said. The
reference's grid: two columns at x 114 and 211, 95 wide, a line every 16
from y 19 (line `n`'s box at y 19 + 16 n, 16 high). Right-aligned values
end at their column's right edge.

**A text's width**, as the reference measures it, runs from its first
letter's ink to its last letter's (a space at either end counts whole):
Godot's width less the last letter's spacing after its ink, less the
first's before it. A text right-aligned stands at its box's right edge less
that width; a text centred, half the room left, rounded down; a mark after
a text (the gender's, the ability's name) that width on. A figure 1, inked
a pixel in, so moves "17473" a pixel right of where Godot's width puts it,
as on Studio's pictures.

- **Background**: `team/fond`, drifting as the bag's; the page's picture
  over it, 320 × 214 at (0, 0): `summary/memo`, `summary/stats`,
  `summary/moves`, half of `summary/contest` or `summary/ribbons`.
- **Top, on every page**: the name at (11, 8), 100 wide, color 9; the
  gender's mark, a third of `battlebar_gender`, at (13 + the name's width,
  10), none for an egg or Nidoran; the ball's icon (its item's) at (81, 0);
  `shiny` at (11, 27) for a shiny; `icon_pokerus_affected` (or `_cured`) at
  (90, 27); the held item's icon at (78, 90); the status, a row of
  `statuts` as the party's, at (10, 108); the front picture, its bottom
  centre at (55, 119 − the form's `front_offset_y`; an egg 33).
- **Memo**: line 0 `Name`, the species' name right in column 1, color 1;
  line 1 `Dex No.` and its number (three digits) right in column 0, color 1
  (2 for a shiny), the level right in column 1, color 1, its word `Lv.` 2
  pixels left of it; line 2 `Type`, each type a row of `types_<language>`
  (else `types`), 32 × 14, at (241, 53) and (275, 53); line 3 `OT`, the
  trainer's name right in a box 92 wide at x 114, color 1, `ID No.` in
  column 1 and the ID right, color 1; lines 4 to 6 `Exp. Points`, `To Next
  Lv.`, `Item` and their values right in column 1, color 1; `EXP` in font
  20 (color 20) at (11, 125); `exp_bar` at (30, 129), its fill `bar_exp` at
  (31, 130), 73 × 2, cut to the level's progress (rounded up, a pixel at
  least); the memo at (13, 138), wrapped in 320, a line every 16. An egg:
  its name and its memo only.
- **Stats**: line 0 the nature's sentence; lines 1 to 6 `HP`, `Attack`…
  `Speed`, the values right in column 0, color 1 (`hp / max` for HP), each
  stat's name in color 3 when the nature raises it, 2 when it lowers it;
  `EV: n` at x 216 and `IV: n` at x 260 (`wg.summary.evs`, `ivs`); the
  arrow `summary/arrow_up` (`arrow_down`) 2 pixels right of the widest
  stat's name, 4 (3) below its line's box top, moved 1 pixel up (down)
  from 0.55 s to 0.95 s of every second; `menu_pokemon_hp` (67 × 6) at
  (11, 128), the HP bar `team/hpbars` at (25, 129), its fill 52 wide, the
  party's rows; `Ability: ` at (13, 138), the ability's name right after it,
  color 1, its description at (13, 154), wrapped in 294.
- **Moves**: lines 0 and 1 `Type`, `Category` in column 0, `Power`,
  `Accuracy` in column 1 and their values right, color 1; the move's type
  at (175, 21), its category, a row of `skill_categories` (32 × 14:
  physical, special, status), at (175, 37); its description at (114, 51),
  wrapped in 195, color 1. The four moves at (28, 138), (174, 138),
  (28, 170), (174, 170): its type at +0, +2; its name at +34, +0, 110 wide;
  `PP` at +34, +16 and `pp / max` centred in a box 100 wide there, color 1;
  `summary/move_selector` at −8, +0 on the move under the cursor, green
  (`#00C800`, every pixel's colour replaced) on the move held.
- **Contest**: the top half of `summary/contest` (320 × 214), the bottom
  half while moves are picked. Not picking: the conditions' labels, rows 1
  to 5 (cool to tough) of `conditions_<language>` (else `conditions`),
  32 × 14, at (194, 21), (243, 44), (232, 99), (157, 99), (146, 44); the
  shape of the conditions, each corner from its point at nothing ((210.5,
  67.5), (213.5, 69.5), (212.5, 72.5), (208.5, 72.5), (207.5, 69.5)) to its
  point at the most ((210.5, 39.5), (240.5, 61.5), (229.5, 95.5), (192.5,
  95.5), (180.5, 61.5)) as far as the condition goes to `max_condition`,
  filled `#7FE9D2` at 150 of 255, its outline `#418EC0` a pixel outside its
  edges, each edge kept parallel; `Sheen` right-aligned at x 154 on y 116,
  color 10; a `contest/star` for every 16 of sheen (a part counting whole),
  from (162, 120), 9 apart, 16 at most. Picking: `Condition`, `Appeal`,
  `Jamming` on lines 0 to 2 of column 0; the move's condition at (275,
  21); a heart of `contest/hearts` (7 × 7: appeal its second row, jamming
  its third) a point, right to left from x 300, 10 apart, at y 40 and 57,
  8 at most; its contest text at (114, 67), wrapped in 195, color 1. The
  moves as on Moves, each its condition's label in place of its type.
- **Ribbons**: `summary/ribbons`; twelve ribbons a view at (120 + 45 c,
  17 + 39 r) for column c and row r, each its picture,
  `summary/ribbon_selector` over the cursor's, `summary/title_ribbon_selector`
  over the title's; the picked one's name at (13, 138), 100 wide, its
  description at (13, 154), wrapped in 294, and its title line at (13,
  186); no ribbon: `No ribbons to display.` centred in a box 200 wide at
  (110, 60).
- **Keys**: as the bag's, a picture and a word each, the reference's for
  each state: Memo `next`, the pages' words (`memo`, `stats`, `moves`,
  `contest`, `ribbons`) for the pages left and right, `quit` (the down
  key, left, right, X); Stats the same; Moves, Contest and Ribbons
  `select` (C) instead of `next`; picking moves `switch`, then `confirm`
  with a move held, and `cancel`, the middle two hidden; picking a ribbon
  `title` and `cancel`; choosing a move for an item, `cancel` alone, the
  question on the bottom line over the other three (`team/win_txt` at (0,
  217), its text at (5, 222), 238 wide, color 9, as the party's line;
  made only then). `next` is hidden with a
  single Pokémon, the pages' with an egg (the reference shows them).
  Their words are `wg.summary.button_*` (9000:112 to 119, 169 to 171 and
  13), not the plain line's `key_*`, which name their keys.
- **Wrapping**: the reference breaks a long text where its next word
  would pass the width, each space a pixel wider than the font's; there it
  measures a word, and the space, a pixel wider than its width as above:
  a word its width and 1, a space 3 and 2. Studio's pictures break the
  ribbon's description, three moves' (Fury Swipes, Bide, Bubble Beam) and
  the ability's so, line by line; the width as above keeps "Sinnoh" on the
  ribbon's first line, and the advances alone "durant" on Bide's. The look
  breaks it the same way before writing it, with `wrapped()` of
  `studio/look/studio_text.gd`, the one count of every Studio screen
  (the options' and the Pokédex's descriptions too). The options once
  counted each word whole (its advances): of the sample's 1580 words, 26
  have another width so (those starting with "I", "1", a quote or a
  sign), moving 11 breaks in the sample's texts, none in an option's or a
  Pokédex description; the one a Studio screen shows, an English egg's
  memo, the summary already broke this way. No picture changes.

### Built once

Its fonts and pictures are read as the game starts (`_prepare`), the
types' sheet and the green selector among them. A page's nodes are made
the first time it shows in an opening and only filled after: a page turned
again, a Pokémon switched or the move cursor moved writes texts and cuts,
it makes no node. The reference builds its five pages at each opening; ours
builds only Memo then, the others when first turned to. On the sample: an
opening in 7-12 ms instead of 18-21 with every page built (the party
screen's 4.6, the bag's 6-10), a page first shown in 7-10 ms, then a page
in 1 ms and a Pokémon switched in 1 ms. Contest and Ribbons are built the
same way: on the sample (a fresh process, a full party), each first shown
in 4-8 ms, then in 0.2-0.4 ms; a ribbon's picture is read when it first
shows. The 107 ribbons read as the game starts leave its start as it was
(450-560 ms either way).

### What we do better

- The key bar's words come from one place for each state; the reference
  shows `next` with a single Pokémon and the pages' words on an egg, keys
  that do nothing.
- The nature's arrows keep a 1-second period (the reference restarts its
  loop late by a frame's overshoot).
- Ribbons: `select` is not shown without ribbons (the reference shows it
  and buzzes), nor `title` for a ribbon that gives none; a ribbon cursor
  that cannot move is silent (the reference sounds the cursor).
- Contest and Moves share the move cursor (the reference keeps one a
  page): a move looked at on one is the one shown on the other.
- A ribbon's picture is read the first time it shows, not the 107 of the
  list at each opening.

### Not yet (the summary)

- The mouse.
- Zones in the sample: it imports none yet, so its memo says where a
  Pokémon was met with no place's name (the pictures below give the zone
  by hand).
- An egg's memo: Studio's picture breaks its last text a word early
  ("… qui va en" / "sortir ? Ça va mettre du temps.", where 285 of 320
  pixels are used), which no width of the reference's rule explains; the
  look breaks it at the width.

## Step 6: the options

`WgStudioOptionsScreen` (`studio/look/studio_options_screen.tscn`): the
engine's options screen (feature 10) drawn as the reference draws it, on
320 × 240. The options, their values, what they do and when they are kept
stay the engine's; the look replaces how the rows, a value and the cursor
are drawn (`_show_rows()`, `_show_value()`, `_show_cursor()`, feature 10).
Every number is read from the reference's code. Its pictures are copied at
import with the others (`options/description`, `options/option`,
`options/arrow`, `options/frame`).

A text is given by its box and placed in it as step 4 says, with Studio's
shadow, in font 0; its width is measured as step 5 says
(`studio/look/studio_text.gd`, shared by the Studio screens that place a
text by its width).

- **Background**: `team/fond`, drifting as the bag's.
- **Header**: `options/frame` (320 × 28, its word drawn in the picture) at
  (0, 0).
- **Description**: `options/description` at (0, 45); the option's name at
  (3, 19) in a box 13 high, color 25; its description at (3, 37), broken
  in 151, a line every 16, color 0, as step 5 breaks (`wrapped()`): each
  word its ink and a pixel, each space two pixels wider than the font's;
  only this fits all of Studio's breaks ("trois" sent to the next line,
  "des" and a closing "!" kept at a line's end).
- **Buttons**: a window at (160, 45), 156 × 156, cutting what passes it
  (the fourth button's last 2 pixels); in it a button per option shown,
  `options/option` (135 × 38) at (19, 40 × its row); its option's name at
  (8, 3), color 10; its value centred in a box 96 wide at (14, 19), color
  0. All 16 high.
- **Scrolling**: with more than four options, the list scrolls by whole
  buttons once the cursor is on the third: the first button shown is the
  cursor's row less one, never past the last four.
- **Arrow**: `options/arrow` (16 × 14) at x 0 in the window, its top 12
  below its button's (their middles level); a pixel to the right in the
  second half of every second.
- **Keys**: the quit key alone, `: quit` (`wg.options.key_quit`, 9000:115).
- **Sounds**: as the engine's screen (feature 10): moving `cursor`, nothing
  at an end, `buzzer` when a value cannot change; cancel closes without a
  sound, as the reference's.
- **Confirm on the message frame** says the frame's name in it, as the
  reference (`frame_sample_text` empty in the look's scene).

### Built once

Its fonts and pictures are read as the game starts (`_prepare`), as the
other screens'. A button is made once per opening and only written again
after: a value changed writes its button's value, a language changed every
button's words, a cursor moved the arrow, the scroll and the description.
The reference makes its buttons at each opening too, and rewrites one
button at a change.

### What we do better

- The arrow keeps a 1-second period (the reference counts frames).

### Against Studio's pictures

Studio's pictures of the screen (opening, the cursor on each row, values
changed, the volume at 0, 50 and 100, the frame tried, the list
scrolled), compared at 1× with the same rows and values: the same pixels
but for the drifting background (another phase, seen through the
pictures' soft edges too), the arrow's and the waiting arrow's phase, the
window's rounded corners of the machine that took them, and colors a
level apart at letters' edges. They set the two rules above: the breaking
and the message's lines.

### Studio's order and speeds

The rows are Studio's, in its order, with the engine's three volumes for
its one, no row for its screen's scale, and the language last when the
game offers more than one (Ludovic's choice); its text writes 1, 2 or 3 letters a frame (60, 120, 180 a
second), the third at first. The Studio layer gives them and the map
importer writes them (feature 10). Running without the key (`auto_run`,
Studio's words) is an engine option a game shows by naming it in its
order; Studio's order does not.

### Not yet (the options)

- The mouse: the reference's quit key takes a click.
- The battles' option `battle_animation`: hidden while the engine has
  nothing it sets (feature 10). `battle_style` is shown since feature 33's
  step 7c (Studio's words 42:12 to 15).

## Step 7: the Pokédex

`WgStudioPokedexScreen` and `WgStudioPokedexEntryScreen`
(`studio/look/studio_pokedex_screen.tscn`,
`studio/look/studio_pokedex_entry_screen.tscn`): the engine's Pokédex and
its entry (feature 13) drawn as the reference draws them, on 320 × 240,
pointed to by `wildgrass/screens/pokedex` and `pokedex_entry`. What is
listed, seen, caught, the forms and the cry stay the engine's (feature
13 gives it all the reference does: the list of the species seen, the
full list at a key, the forms, the cry key, two decimals); the look
replaces how a row, the selected one and the species are drawn
(`_make_card()`, `_show_row()`, `_show_selected()`, `_show_species()`,
`_show_entry()`, feature 13). Every number is read from the reference's
code. Its pictures come from Studio's `graphics/pokedex/` and are copied
at import with the others (`pokedex/arrow`, `but_list`,
`but_listshadow`, `but_scroll`, `catch`, `frame`, `frameinfos`, `scroll`,
`wininfos`, `winnum`, `winsprite`, `types`, `types_<language>`).

A text is given by its box and placed in it as step 4 says, with Studio's
shadow, in font 0, measured as step 5 says (`studio/look/studio_text.gd`).
Some words are in the reference's bold: each letter's ink drawn again a
pixel right, a pixel up and both, each letter (a space too) a pixel
wider, the shadow right of and under all that ink; its width is the
plain text's from ink to ink plus a pixel a letter
(`studio/look/studio_pokedex_parts.gd`, which the two screens share with
the face panel).

**The list**

- **Background**: `team/fond`, drifting as the bag's; the entry goes on
  from the list's phase.
- **Buttons**: six `pokedex/but_list`, 40 apart from y 22; the selected
  one at x 147, the others at 163 behind `pokedex/but_listshadow`. On a
  button: the catch mark at (119, 9) once caught; the icon's first
  drawing centred on (17, 15) once seen; the number at (35, 1) in the
  font's small figures, always; the name at (35, 16) once seen; both
  color 10, in boxes 116 × 16. Nothing on a button past the list's ends.
- **Scrolling**: the first button empty while the list has fewer than
  five rows or the cursor is on its first two; further, the cursor on the
  third button (`_first_in_view()`, feature 13).
- **Arrow**: `pokedex/arrow` at x 127, 11 below the selected button's
  top, on top of everything; two pixels right in a quarter second and
  back, at the whole pixel reached.
- **Scroll bar**: `pokedex/scroll` at (309, 36), shown with more than one
  row; its button (`pokedex/but_scroll`) a pixel left of it, its top from
  41 to 191 as the cursor goes from the first row to the last.
- **Counts**: `pokedex/winnum` at (0, 152); the seen and caught words in
  bold at (2, 152) and (2, 180), boxes 79 × 26; each count 4 pixels after
  its word's ink.
- **Face panel**: `pokedex/winsprite` at (3, 9); the front picture's
  bottom middle at (63, 133), raised by the form's front offset; the name
  in bold, upper case, centred in a box 116 × 19 at (6, 15). Empty for a
  species not seen.
- **Frame**: `pokedex/frame` over the buttons, under the face panel.
- **Keys**: `: infos` (9000:6), `: alt. list` (9000:8), `: cancel`
  (9000:9); `: infos` greyed on a species not seen, `: alt. list` hidden
  when no key turns the list.

**The entry**

- **Frame**: `pokedex/frameinfos`; the face panel as the list's.
- **Info panel**: `pokedex/wininfos` at (131, 35); on it, once seen: the
  number (`wg.pokedex.number`, Studio's 100050:6, "No. 389") at (29, 4),
  color 10, the form's name 5 pixels after its ink, upper case in every
  language; the genus at (9, 27), color 0. Once caught, also: the catch
  mark at (8, 4); the weight at (9, 67), the height at (9, 87), color 0;
  the types' cells (48 × 16, a type's row as the summary's) from
  `pokedex/types_<language>`, else `pokedex/types`, at (25, 47) and
  (112, 47).
- **Description**: at (11, 151), color 10, broken in 298 as step 5 breaks
  (`wrapped()`), a line every 16; once caught.
- **Keys**: `: habitat` (9000:10), `: forms` (9000:11), `: cry`
  (9000:12), `: cancel` (9000:13); greyed: the habitat (no world map yet),
  the forms with a single one to show, the cry for a form without one.
- **A greyed key**: its button drawn as the reference's pressed one (the
  second row of `pokedex/buttons`, a pixel lower), its key and word at
  half opacity (`set_keys()`'s `greyed`, `studio_frame.gd`).
- **As the reference**: no cry as it opens, up and down go round the
  list, no sound at a move, two decimals.

### Built once

Its fonts, the bold font and pictures are read as the game starts
(`_prepare`). The six buttons are made at the opening and only written
again as the list moves, as feature 13's cards.

### What we do better

- The weight and height with the language's decimal point
  (`wg.decimal_point`, feature 13): "310,00 kg" in French, where the
  reference writes "310.00 kg".
- A key that does nothing is greyed: the habitat (no world map yet), the
  forms with a single one to show, the cry for a form without one, the
  entry on a species not seen. The reference shows them as the others and
  buzzes or does nothing (Ludovic's choice, 07/12).
- A species seen only shows its number, name and genus on the entry; the
  reference's panel stays empty (Ludovic's choice, 07/12).
- The form's name in upper case in every language; the reference keeps
  its letters in French only (Ludovic's choice, 07/12).

### Against Studio's pictures

Studio's pictures of the list (two phases, the cursor on a species seen
only) and of the entry (a species caught, a species seen), compared at
1× with the same species seen and caught, the background and the arrow
set to each picture's phase: the same pixels but for colors a few levels
apart at the letters' edges (the reference's font smoothing), the
window's rounded corners of the machine that took them, the decimal
comma; since, the choices above (keys greyed, the number, the seen
entry's details, the name in upper case) differ from them by design.

### Not yet (the Pokédex)

- The habitat and the world map, the reference's first key on the entry.
- The mouse: the reference's buttons take a click.
- Imperial units, which the reference writes when the weight's text does
  not end in kilograms.

## Step 8: saving and loading

`WgStudioSaveScreen` and `WgStudioSaveSlotsScreen`
(`studio/look/studio_save_screen.tscn`,
`studio/look/studio_save_slots_screen.tscn`): the engine's save screen and
choice of a game (feature 9) drawn as the reference draws them, on 320 ×
240, pointed to by `wildgrass/screens/save` and `save_slots`. Which files
there are, writing, loading and a new game stay the engine's; the look
replaces how a game is shown and chosen (`_choose_file()`, `_card_slots()`,
`_move()`, `_show_cursor()`, `_ask_new_game()`, `_ask_action()`, feature
9). Every number is read from the reference's code. Its pictures are
copied at import with the others (`load/box_main`, `box_new`,
`box_corrupted`, `cursor_main`, `cursor_corrupted_new`, `frame_load`,
`frame_save`).

First, in the engine, for every game (feature 9): a game's summary holds
all a card draws (the zone's name, the player's name and sheet, the
badges, the party's icons); the save screen's questions and saved text
are switches of its scene; its choice of a file and the slots screen's
questions are a game's to replace, `new_game` among the answers.

A card (`studio/look/studio_save_cards.gd`, shared by both screens) is
written as step 4 says, with Studio's shadow, in font 0, measured as step
5 says.

- **Background**: `team/fond`, drifting as the bag's. **Header**:
  `load/frame_load` or `load/frame_save` at (0, 0).
- **Cards**: five, the chosen game's in the middle at (47, 51), the others
  240 apart (the one left of it shows its edge); a place past either end
  of the row shows none.
- **A game's card**: `load/box_main`; "Save 1" (`wg.slots.card_title`,
  `{slot}`) centred in 226 at y 1; the first cell of the player's walking
  sheet, its bottom middle at (44, 62); the player's name centred on x 45
  at y 63, color 9; the zone's name at (91, 19), color 0; the badges', the
  Pokédex's and the play time's words (`wg.slots.badges`, `pokedex`,
  `time`; Studio's 100025:1, 3, 5) at x 91 from y 35, a line every 16,
  color 26, their values right-aligned to x 216, the time as `hh:mm`; the
  party's six icons, their middles 35 apart from (24, 99), each moving as
  on the party screen (step 4: slower with less HP or a status, still
  asleep or fainted, an egg still).
- **A free slot's card**: `load/box_new`, "New game" (`wg.slots.new_game`,
  Studio's 9000:0) centred at y 4, color 10. **A damaged file's**:
  `load/box_corrupted`, "Corrupted Save File" (`wg.slots.damaged_title`)
  the same.
- **Cursor**: `load/cursor_main` round a game's card,
  `load/cursor_corrupted_new` round the others, at (-4, -4); its first
  drawing half a second, then its second as long, from each stop; on the
  middle card only, hidden while the cards slide.
- **Moving**: left and right slide every card a card along in 0.1 s,
  going round at the ends; keys wait meanwhile, as the reference's.
- **Which cards**: each file up to the last game written, then a free one,
  within the `save` config's maximum (`card_slots()`).
- **Loading**: confirm plays the game at once, or starts a new one on a
  free slot or a damaged file, asking nothing; cancel goes back to the
  title. The quit key alone, `: quit` (`wg.slots.key_quit`, 9000:115).
- **Saving**: the game's file in the middle (a new game's, the first free
  one); confirm writes it at once, saying nothing but a failure; cancel
  closes. Left and right move only when the game may be written in any
  file (`save_anywhere`, Studio's `isCanSaveOnAnySave`), else the
  `buzzer`. Keys `SAVE` (`wg.save.key_save`, 100014:4) and `: quit`.

### Built once

Its fonts and pictures are read as the game starts (`_prepare`); a game's
player sheet and party icons depend on its file, read when its card
shows. Only the five cards shown read their summaries, each kept until
its file changes (feature 9). First opening of the load screen in a fresh
process: 29 to 37 ms with 2 games, 31 to 33 ms with 50 (building the five
cards, their labels and shadows, about 20 ms of it); the save screen's
the same; the pause menu's is about 40.

### What we do better

- A card's title and a damaged file's text are words a game translates;
  the reference writes "Save 1" and "Corrupted Save File" in English in
  every language.
- With a maximum reached, left from the first card goes round to the
  last one shown; the reference lands on a hidden card, and right on the
  last game does nothing.
- A free file between two games is a "New game" card; the reference shows
  it damaged.
- The zone's name read in the language the card shows in.
- As the reference, and Ludovic's to say otherwise: saving asks nothing
  and writes over a game without a question; loading has no erase; a
  damaged file starts a new game.

### Against Studio's pictures

Studio's pictures of the load screen (two games, a free slot) and of the
save screen, compared at 1× with the same games: a game's card the same
game pixel by game pixel but for the drifting background, the icons'
drawing and the cursor's blink (another phase each), the badges' words a
couple of levels apart (253 against 255); the free slot's card the same
but the background; the save screen's cards, header and keys at the same
places. A damaged file's card (the third slot): its card, its words and
its frame the same pixel by pixel, the header and the keys too; what
differs is the drifting background alone, seen as is or through the
cards' shadows.

### Not yet (saving and loading)

- The mouse: the reference's cards and keys take a click.

## Step 9: the naming screen

`WgStudioNamingScreen` (`studio/look/studio_naming_screen.tscn`): the
engine's naming screen (feature 24) drawn as the reference draws it, on
320 × 240, pointed to by `wildgrass/screens/naming`. What is typed, the
blink, pasting and confirming stay the engine's; the look replaces the
windows, how a slot is made (`_make_slot()`) and written. Every number is
read from the reference's code; no picture but Studio's `message` skin.

First, in the engine, for every game (feature 24): a Pokémon named
(`pokemon`) shows its icon's first drawing, the next one as on the party
screen (feature 25), where the whole sheet showed, both drawings side by
side; a game's scene may make its own slots.

- **Behind**: the map, blurred as the pause menu's (step 2).
- **The name's window**: the `message` skin (whatever frame the player
  picked, as the reference) at (2, 2), 316 × 64, its contents inside the
  skin's builder (16 right, 8 down). In them: the character's sheet's
  first cell or the Pokémon's icon, its foot's middle at (16, 40); the
  phrase at (40, 8); a slot every 8 pixels from (40, 24), 16 high, each
  letter centred in it as the reference centres a text; color 0, Studio's
  shadow, font 0.
- **The hint's window**: the same skin at (2, 190), 316 × 48; the hint
  (`wg.naming.hint`, 9000:162) at (0, 0) of its contents, broken in 284 as
  step 5 breaks (`wrapped()`), a line every 16.

### Built once

Its font and skin are read as the game starts (`_prepare`). First opening
in a fresh process: 7 to 8 ms, again 4 to 5; a Pokémon whose icon was
never read yet reads it then (about 40 ms, the picture's own reading,
already done for one in the party).

### What we do better

- A Pokémon's icon moves as on the party screen; the engine showed its
  whole sheet (feature 24).

### Against Studio's pictures

Studio's pictures of a Pokémon's nickname (opening with its name, the name
erased, three letters typed), compared at 1× with the same Pokémon and
letters: both windows, the icon, the phrase, the letters and the hint the
same game pixel by game pixel (3 levels of 255 at most), but the windows'
outer edge, which shows the map behind (another map), and the blinking
slot (another phase). The player's name (opening, three letters typed):
its sheet's first cell in the icon's place, the phrase, the letters and
the hint the same pixel by pixel, but the same outer edge and blinking
slot; the reference too shows a slot more than letters typed, the
blinking one.

## Step 10: the number asked

The box asks a number as the reference does (`ask_number()`, feature 4):
a digit at a time, Studio's box scene setting `number_by_digit`. First,
in the engine, for every game (feature 4): a number entered a digit at a
time, the place chosen by left and right, changed by up and down, held
within the range; the engine's box writes it plainly, a game's box draws
it its own way. Every number is read from the reference's code. Its
picture is copied at import with the others (`numin_bg`).

- **The window**: `numin_bg` (162 × 44) cut as the reference cuts it:
  its left end (0, 0, 33, 44), then a place (33, 0, 24, 44) per figure
  with the separator (57, 0, 6, 44) between two, then its right end
  (83, 0, 10, 44): 97 wide for two places, 127 for three.
- **Where**: against the screen's right edge (the frame's stops 2 pixels
  before it), its bottom 2 pixels above the frame; below it, 2 pixels
  apart, when the box is at the top.
- **A place's figure**: centred in its place by its ink, from its first
  letter's to its last's, half the room left rounded down, as the
  reference centres a text (step 4), its line in a box
  24 × 44 as step 4 places a text; font 0, Studio's shadow; color 1 for the place chosen,
  color 0 the others; nothing before the number's first figure, as the
  reference writes it (a place chosen there shows no colour).
- **Keys**: the units chosen first; left and right move to the next place
  and stop at either end, once a press; up and down add or take away one
  of the place chosen, repeating while held, the number held within its
  range; confirm answers. Cancel puts the default back when the question
  cannot be cancelled (an event's), as the reference; else it cancels.
- **Places**: as many as the highest number allowed has figures.

### Built once

`numin_bg` is read as the game starts (`_prepare`), with the box's other
pictures. A question's window is made when it opens, its places only
written again as the keys move them, and kept for the next question of
as many places; the reference makes its window at each question too.

### Against Studio's pictures

Studio's pictures of a Rare Candy's count (1×, 320 × 240), the box at the
bottom and at the top, against ours of the same moments (3, the tens
chosen, 13): every pixel of the window the same, its figures and their
colours included, in both places; only its rounded corners differ, where
the screen behind shows (the party's in Studio's, a map in ours). Godot's
centring put a "3" a pixel too far right and a "1" right: the reference
centres by the ink, not by the letters' advance. The opening is not
compared: Studio's starts from 0, ours from 1 (below).

### What we do better

- An item used a number of times (a Rare Candy, an EV item) asks from 1,
  its places the highest number allowed has; the reference asks from 0
  (0 may be confirmed) and gives as many places as the bag has figures of
  that item, places that can never hold one.
- An item's count can be cancelled; the reference's cancel puts 0 back
  and only confirm leaves.

## Step 11: the box's fades

The box's fades (feature 4's `fade_in` and `fade_out`), as the reference's
time-based animations give them, Studio's box scene setting both:

- **In**: as a conversation opens the box, the frame is drawn at once and
  its text, the speaker's window and the portrait go from clear to drawn
  at 1440 levels of 255 a second: 255 / 1440 s, 0.177 s (10.6 frames at
  60 a second). The next messages of the conversation show at once, as
  the reference's, whose contents are already drawn. The choices, the
  number and the waiting arrow are not faded: the reference draws them
  apart from the window's contents.
- **Out**: as the conversation ends, the whole box and the windows beside
  it go at 2880 levels a second: 255 / 2880 s, 0.089 s (5.3 frames), then
  the box closes; the player waits meanwhile, as the reference holds the
  map until its window is gone. A message said meanwhile brings the box
  back at once, as the reference's. A jingle asked meanwhile (an item
  given between two messages) holds nothing, as when the box closed at
  once: fading changes what is drawn, not how a conversation goes.

### Against Studio's pictures

Two bursts of Studio's screen, about 62 pictures a second, timed by the
clock (not by the game's frames):

- **Opening** (a message with a name and a face): the frame drawn whole
  in the first picture after the key; the name's window and the face go
  from clear to drawn in 180 ms, against 177 ms here.
- **Closing** (the last message read): the whole box at 84 % 35 ms after
  the key, 5 % at 103 ms, gone at 117 ms: 11.7 levels of 100 a second,
  against 11.3 here (0.089 s), within the bursts' own steps.

### Not yet (the fades)

- An event goes on as the box goes (`say()` has returned); the
  reference's waits the 5 frames: a character the next command moves
  starts 5 frames sooner. Waiting there is the events' to do.

## Step 12: the money beside the box

A message's `\g` or `\G` shows the player's money beside the box, as the
reference's gold window (a shop's greeting, a gift's price). The engine
gives it to every game (feature 4's `money` option, `[money]` in a
message's own words); the importer turns Studio's code into `[money]`
instead of counting it.

- **Its window**: the `message` skin's, as the speaker's (`StudioName`),
  its contents 48 × 32, against the screen's top right 2 px from its
  edges, wherever the box stands, as the reference's.
- **Its two lines**, 44 wide, font 0 with Studio's shadow, color 0: the
  title (`100011:6`, "Money") at the top, the amount (`100011:9`,
  "$300") 16 px below, right-aligned as the reference aligns a text: its
  last letter's ink at the line's right edge (`width_of()`); Godot's own
  right alignment put "8000 ₽" a pixel left of Studio's picture. Each
  language its own line: the French writes "300 $".
- **Shown with the message** that asks it, fading in with its text;
  the next message without it hides it, as the reference's, which
  clears its codes after each message.

## Step 13: the faces

A message's `:[face=x,name,opacity,mirror]:` shows a character's picture
from Studio's `graphics/battlers/` standing on the screen's bottom behind
the box, as the reference's faces. The engine gives several portraits to
every game, each its x, opacity and mirror (feature 4's `portrait`,
`[portrait=name,x,opacity,mirror]`); the importer writes Studio's face as
`[portrait=battlers/name,x,opacity]` and copies its picture into the
game's graphics folder.

- **Where**: its origin the middle of its bottom (half its width, rounded
  down), at x across the screen (from the right edge if negative) and the
  screen's bottom, whether the box is at the bottom or the top.
- **Behind** the frame and the speaker's window: the portrait node comes
  first in Studio's box; several stand in the order written.
- **Opacity** multiplies the fade in, as the reference's.
- **Fades in** with the text and the windows beside the frame (step 11).
- A portrait without x (a game's own, `{"portrait": texture}`): beside
  the frame, as the engine's.

Against Studio's picture (`visage-1-a`, `[face=160,steven_sma]`): the
picture's 169 × 231 at (76, 9), standing on the screen's bottom behind
the box and the name's window, as here.

### What we do better

- **The mirror**: the reference compares the word it reads with `true`,
  never equal, so a face is never turned; the importer turns a face
  marked `true`.

## Step 14: a script's window

Studio's scripts dress the next message alone: `$scene.message_window`'s
`windowskin_overwrite` (a frame's skin, `m_18` for a gift's "reçu !"),
`nameskin_overwrite` (the name's window), `auto_skip` (going on once
written, no key), all three dropped once that message ends, as the
reference's. The engine gives every game the same: the event command
`WgEventMessageWindow` and the dialogue's `next_message()` (feature 4:
`style`, `speaker_style`, `skip`). Studio's look gives each frame's skin
a speaker's window, `MessageSpeaker_<skin>`, cut by that skin's builder
as the reference cuts the name's window; without one, the name's window
stays `StudioName`, in the `message` skin.

The scripts' words: `scene.message_window` (Studio's scene, its window
built each time it is read). Its `windowskin_overwrite`,
`nameskin_overwrite` and `auto_skip` give the next message the event
command's options, by the same rule (`WgEventMessageWindow.options_for()`:
no frame where messages show without theirs, `skip` only when true).
`position_overwrite` gives its place, the box's: `&"top"`, `&"middle"`,
`&"bottom"`, and `&"left"` at the bottom as the reference's. The
reference's right and its `[x, y]` are said, not followed. All of them are
taken when the next message is asked for, as the dialogue takes them: a
message already under way keeps its own (the reference's interpreter runs
a script once its message has gone). Studio's scripts only write them:
read back, each is what that window was given.

## Step 15: city images

A message's `:[city=name]:` shows a picture of Studio's
`graphics/pictures/` inside the box, at its left, the text beside it, as
the reference's city images (the library's sign). The engine gives every
game the same (feature 4: `inset`, `[inset=name]`); the importer writes
`[inset=pictures/name]` and copies the picture into the game's graphics
folder, once.

- **Where**: at the frame's top left, inside its builder's margins (16, 8
  for the message box's), wherever the box stands; Studio's text, raised
  to its line (step 4), does not move it.
- **The text** beside it, `border` (2) further: 60 + 2 pixels right for
  the library's 60-pixel picture. Its lines are counted at that width, its
  shadows moved with it.
- **Fades in** with the text (step 11); the next message without one hides
  it.

**A skin no frame names** (a script's `m_21`, `m_22`, the cities'
windows): the box's frame, its speaker's window and its choices are cut in
it as the frames' are (its builder, an `m_` skin's choices 10 pixels
wider), made once for the look; the next message in a frame's skin takes
the theme's again.

### Against Studio's picture

`ville-a` (the library, `m_21`): the picture's 60 × 32 at (18, 198), the
text's first letter at x 80, as here. `ville-suivant-a`: the next message
in the plain frame, its text back at x 18. The Sample shows `m_21`
through its script's words (`scene.message_window`, step 14).

### What we do better

- **Centred or right-aligned beside a picture**: the reference takes the
  picture's width away twice when it centres (the text half of it too far
  left) and not at all when it aligns right (the text stops that far from
  the edge); here both keep to the room left.

## Step 16: crossfades between screens

Studio's screens come and go as the reference's do, through the engine's
crossfades (feature 0): the picture shown before held still and mixed
into the next, tick by tick. The reference holds the screen it leaves
(`Graphics.freeze`) and mixes it into the new one over 16 ticks
(`Graphics.transition(16)`, its screens' default), but its menu, which
slides instead and holds nothing.

| From → to | The reference, here the same |
|---|---|
| The map → a screen (an event's party, bag, naming…) | the map mixed into the screen, 16 ticks |
| A screen → the map | 16 ticks |
| A screen → another (party → summary, bag → party) and back | 16 ticks |
| The map → the menu → the map | none: the menu slides |
| The menu → an entry's screen | the menu slides out, then the screen at once: nothing held to mix |
| An entry's screen → the menu | 8 ticks into the map, then the menu slides in |

The screens: the party, the bag, the summary, the Pokédex's list, the
options, saving, loading, naming and choosing the move to forget, 16
ticks each (`crossfade`); the menu takes them back in 8
(`crossfade_back`). Not the level-up window (a window there, not a
screen), nor the Pokédex's entry (a page of the list's screen there).

### Against Studio's pictures

`rafale-options-vers-menu`: each frame between the options and the map
is their mix, linear, 0.28 to 0.99 from 147 to 245 ms: 8 ticks (139 ms
measured); the menu's slide starts some 60 ms later. `rafale-menu-vers-
options`: the menu's slide, then the options at once, no frame mixed.
The 16 ticks into and out of a screen over the map are read from the
reference's code; no burst of them taken yet.

## Step 17: the frame until changed

Studio's scripts change the frame of every message after them,
`$game_system.windowskin_name = 'm_22'`, until `= nil`: the reference's
system skin, which its messages and their choices show in unless a
message gives its own (`windowskin_overwrite`, step 14). The engine gives
every game the same: the events' `message_style` (feature 21), a lists'
messages' frame over the player's, put in `message_options()`. A message
without its frame (the text options) stays bare; a script's window for one
message wins; a new game starts without it, a game loaded with its own
(the save's `messages` part, step 23). The word:
`game_system.windowskin_name` (`studio_game_system.gd`), `null` or empty
giving the player's frame back; read, that skin, else the player's.

The Sample: the stone's puzzle (map014) and the battle arena (map017) show
their messages and choices in `m_22`, then give the player's frame back;
from the reference's code and the Sample's events, not captured.

### What we do better

- **`nil` gives the player's frame back.** The reference's getter answers
  `'message'` for `nil`, and its options write the player's frame into
  that same skin: after a script's `nil`, the frame the player chose is
  lost until the options are set again. Here the player's frame stays its
  own (the dialogue's `style`), and `nil` drops only the script's.

## Step 18: pictures in the text

Studio's `\img[name,cache]` writes a picture in a message's line, where
writing has got to: the bag's pocket before its name (map014's "Key
Items Pocket", the Fresh Water put in the "Medicine pocket"), a Bike's
32-pixel icon before a line the text leaves room under. The reference
draws it from the top of its line, moved by the marker's `dx`, `dy`, and
writes on after its width; its line keeps its height, a taller picture
over the next line. The engine gives every game the same (feature 4,
`[picture=name]`); the importer writes `[picture=pictures/pocket-keys]`
(`icon` → `icons/`, every cache of the reference a folder of the graphics)
and copies the picture as a face's.

- **Writing** reaches it as one letter, as the reference shows its sprite
  when its marker comes.
- **Not a marker**: `\\img[...]` (map014's next line, which names it)
  stays text.

From the reference's code and the Sample's dialogs: no picture of them
taken yet.

## Step 19: the writing speed

Studio's `\spd[n]` writes the rest of a message at the reference's speed
`n`, whatever the player chose in the options: 60 letters a second times
`n` (the player's own speeds are the same 1 to 3, the third at first), so
a tongue twister reads slowly (map014's `\spd[1]`, 60 a second, against
180 by default). `\spd[0]` gives the player's speed back; the next message
starts at it. The engine gives every game the same (feature 4,
`[speed=60/s]`); the importer writes `[speed=60/s]` for `\spd[1]`.

From the reference's code and the Sample's dialogs.

## Step 20: big text

Studio's `\^` writes the rest of a message big: the reference's font 1
(`texts_config.json`, PokemonDS at 26, the text's own font at 13), the
styles and colour going on in it (map014's "AAAAH!!!", centred). Godot's
BBCode says it: the importer writes `[font_size=26]` there, closed at the
end, around the colour and styles already open; the engine adds nothing.
Its line is as high as the text's (step 24), within the box's two lines.

- **Its 4 pixels lower**, from the reference's code: it writes big text in
  a box a line high (16), 4 pixels down, at its size (26). Placed as any
  text in its box (step 4's rule, here for a text taller than its box), its
  baseline is 23 below the line's top; Godot's line puts it at the box's
  rise and the big font's ascent, 2 + 20 (2 + 10 since step 24). The
  Studio box marks the text in font 1's size (`[studio_big]`, an effect of
  its own, the importer's `[font_size=26]` left as it is for any box) and
  draws its letters the difference lower (11 pixels since step 24), worked
  out for the text's font each message.
- **A big line's height**: followed since step 24.
- **Another font file** for font 1 than the text's would not be taken:
  the size only. The Sample's are the same file.

From the reference's code and the Sample's dialogs; seen in a window.

## Step 21: a message's font

Studio's scripts write the next messages in another font,
`apply_message_font(5)`, until `reset_message_font`: the reference's
message window then writes its text in font 5's file (Unown in the
Sample) at its text's size, font 0's 13, its lines 16 apart as before.
The engine gives every game a message's `font` (feature 4), its text's
variation `MessageText_<font>`, and the events' `message_font` (feature
21), the lists' messages' font until changed, as `message_style`; not
saved, none on a new game or a game loaded. Studio's look gives a
variation for each of its fonts: the font's file at font 0's size, bold
and italics too, the line separation making up for the font's own height
so that the lines stay 16 apart; the box places its lines for the text's
font each message (step 4) and its shadow takes the same font. The words:
`apply_message_font(id)`, `reset_message_font()` and the window's
`scene.message_window.apply_font(id)`, `.reset_font()`. A font the look
has not: the text's own.

The Sample: map014's girl explaining it, 14.135 in Unown, 14.136 back.
From the reference's code; seen in a window.

## Step 22: a party Pokémon's name

Studio's `\p[1]` writes the name of the party's first Pokémon, the
reference's `$actors[0].name`: its nickname, else its species', nothing
without one there. The engine gives every game `{party:n}` (feature 23,
the party's placeholder, its name translated); the importer writes it for
`\p[n]`, counted no more. The Sample: 14.9, the first Pokémon named in
blue.

From the reference's code.

## Step 23: the messages kept by the save

The reference keeps its system in a saved game, and with it the text
options' place and frame and the skin until changed
(`$game_system.windowskin_name`). The engine gives every game the same:
the save's `messages` part (feature 21, `events.messages`) keeps the
events' `message_place`, `message_frame` and `message_style`, restored
after the `lists` part; a save without it, and a new game, give the
bottom, the frame and the player's. The font until changed
(`apply_message_font`, step 21) is not kept: the reference keeps it on its
window, not in its save.

From the reference's code.

## Step 24: a message's lines a line apart

The reference writes each line of a message a line height below the last
(`@text_y += default_line_height`), font 0's, 16 in the Sample, whatever
the font (`apply_font` changes the file only) and whatever the size (big
text, `\^`, too). Godot puts a RichTextLabel's lines their font's height
plus `line_separation` apart; PokemonDS's line at 13 is 10 high there (its
file's descent is read as 0), so the 3 written for a 13-high line put
them 13 apart: a message's second line 3 pixels too high, measured on
Studio's own picture of the money's NPC (baselines 209 and 225) against
ours (209 and 222). Studio's look now writes the RichTextLabel's
separation from font 0's own height (`line_gap`, the one the screens' long
texts already took): 6, the lines 16 apart. Each font's variation the
same from its own height. Labels keep theirs.

Big text's line is brought back to the text's height: the Studio box
writes it in a `[font top_spacing bottom_spacing]` taking off what it is
taller by, at the message's font, and draws its letters as much lower
(`[studio_big]`), where step 20 puts them; the line after a big line 16
lower, as the reference's. Bold and italics inside it change the font,
so the spacing is written again inside each.

From the reference's code; Studio's picture and ours, game pixel by game
pixel.

## Step 25: Change Windowskin

RPG Maker's command 131 sets the skin of every message until changed: the
reference's `$game_system.windowskin_name = name`, what Studio's scripts
write by hand (step 17). The engine gives every game the command
`WgEventMessageStyle` (feature 21): the events' `message_style`, the one
step 17 sets, so both say the same; empty gives the player's frame back.
Like the reference, it does not wait for a message under way: the next
message takes it. The importer writes it for 131. The Sample's events
have none.

From the reference's code.

## Step 26: a message's texts between its markers

The reference cuts a message at its markers (a color, a style, big text,
a pause, a speed, a picture) and writes each text between two as one,
moving on by that text's whole width, `text_width()`: to the end of its
last letter's ink, or past its last space, and a pixel for its shadow.
Godot runs on letter by letter, by each letter's advance. A text ending in
a space ends a pixel further there: the next text, after a color, is
written a pixel further right than ours was, a pixel more at each such
change (the money's NPC, `"\g" ` in color: 1 then 2 pixels; the faces'
NPC, `"[name=…]"` and `"[face]"`). A text ending in a letter inked to the
last pixel of its advance, as most of the font's, ends where Godot's does.

The Studio box writes each text but the last as wide as the reference
makes it (`spaced_as_marked()` of `studio_text.gd`): its last letter
spaced by the difference (`[font glyph_spacing]`), measured in the
message's font, at its size in big text, where its spacing above and below
is written again (a font in a font forgets the outer one's). Each tag
stands for one of the reference's markers; `[lb]` and `[rb]` are letters,
an image's path no text.

Against Studio's pictures of the money's NPC and of the faces' NPC (both
pages): the letters' ink identical, game pixel by game pixel. A letter
inked short of its advance moves the next text back as much (in the
Sample's font, `1` and `I`, a pixel): from the reference's code, no
picture shows it. So does big text's: its letters' ink and advance twice
as wide, the shadow's pixel once, a text ending in a letter there moves
the next a pixel back; big text waits for Studio's picture of it. A non-breaking space, blank as a space, is taken as one;
no message of the Sample ends a text with one.

## Not yet

- The money a shop's count costs, beside it (`numin_bg`'s last part):
  with the shops.
- The menu's trainer card entry: with the trainer card.
- The menu ended by its entry (saved, the language changed, a move used
  on the map): the reference's bare `Graphics.transition` there has a
  length its native code sets, not read; here the 8 ticks of coming back.
- The evolution's crossfades (after a battle, the reference keeps the
  battle from fading back between two evolutions) and the Pokédex's entry
  opened by an event (a screen of its own there, 16 ticks): at once here.

## Checked

Saving and loading against Studio's own pictures of them, as step 8 says;
the naming screen, as step 9 says.

The Pokédex against Studio's own pictures of it (French): the list and
the entry, game pixel by game pixel, as step 7 says.

The summary against Studio's own pictures of it (French, 4 times as
large; the sample's Piplup made as Studio's: level 30, Impish, its IVs,
moves, trainer and date): Memo, Stats and Moves identical, game pixel by
game pixel and colour by colour, in every region (the top, each line, the
bars, the arrows, the moves, the key buttons), the background's drift and
the arrows' second set as on each picture; but for the key buttons'
words that lead to the contest and ribbons pages, added since. Contest
(the conditions' half, every condition at 0) and Ribbons (none) the same,
game pixel by game pixel in every region but the drifting background
(the letters' edges a shade apart, 4 of 255 at most, as the other
pages'), the shape of the conditions window pixel by window pixel (Studio
draws it at the window's size, as Godot does: 0 apart); but for Ribbons'
`select` key, which ours hides without ribbons. Then against Studio's
pictures at the window's own size (French, Monferno with a ribbon, Piplup
with its moves' PP lowered): Contest with the moves' conditions and PP,
Ribbons with a ribbon worn, and that ribbon picked (its name, description,
title line and the `title` and `cancel` keys) identical game pixel by
game pixel but the drifting background; the description broke its lines
otherwise until a word and a space were counted as the reference counts
them (see Wrapping). Then Moves (the move's description broken as Studio
breaks it) the same, and Stats' ability text (its values are the sample
Monferno's own). The
shape at 0 there is a dot drawn at that small window's size, ours at the
large one's. Picking a move on Contest is checked against the reference's
coordinates, by the tests and on pictures of the sample.

Choosing a move for an item against Studio's pictures of an Ether
(Piplup, Bubble Beam 12/20, Bide 4/10), on opening and with the cursor on
Bide: identical game pixel by game pixel, the bottom line and its key
too, but the drifting background.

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

Crossfades: Studio's screens 16 ticks, the menu taking them back in 8, the
level-up window, the Pokédex's entry and the evolution none; an entry's
screen opening over the menu gone at once, going back in 8 ticks, the
menu sliding in once it has gone.

City images: the picture at the frame's corner inside its builder's
margins, at the bottom and the top, the text and its shadow 62 pixels
right, gone with the next message; a skin no frame names on the frame, the
speaker's window and the choices (10 wider), the theme's again after;
`city` read as an inset, its picture kept to copy, one without a name
counted.
A script's window: each frame's skin a speaker's window cut by its
builder, without the choices' width; the speaker's window in a skin for
one message, then `StudioName` again. Its words: `scene.message_window`'s
frame, speaker's window and place for the next message alone, `auto_skip`
going on without the key, a message under way keeping its own; the left
at the bottom, the right and a point said; the frame dropped where
messages show without theirs; nothing kept with no dialogue.
Big text: font 1's size to the end of the message, the colour and styles
open closed and opened again inside it, a second `\^` nothing more,
counted without the font; drawn where the reference draws it, its line
brought back to the text's (PokemonDS's ascents 10 and 20), in a font
standing higher too, a tag after it in place, nothing marked without
font 1.
A message's texts: each between two tags as wide as the reference makes
it, a space at its end a pixel wider, a letter to its ink and a pixel;
two tags side by side one break, the last text, a line break, `[lb]` and an
image's path none; in the message's font, twice as wide in big text, its
spacing kept.
A message's lines: each a line height below the last, big or not, in
font 0 and in font 5, a line big from its middle too, bold or italic
big text too.
The messages kept by the save: their place, frame and skin until changed
back as saved, a place not known the bottom, an old save's and a new
game's at the bottom with the frame and the player's, the font until
changed not kept.
A party Pokémon's name: `\p[1]` as `{party:1}`, nothing counted; the
engine's `{party:n}` a nickname, else the species' name, empty past the
party, at 0 or for a word.
A message's font: each font of the look a text variation, its file at
font 0's size, bold and italics too, its lines as far apart as font 0's,
none for a font without its file; a message in it placed for its ascent,
its shadow in it and aligned as it, the next message in the text's own;
`apply_message_font(5)` for the next messages and questions until
`reset_message_font()`, the window's `apply_font()` given again the last,
nothing kept with no events, none after a new game or a load; the engine's
`font` option its text's variation, the scene's own given back.
The writing speed: letters a second whatever the player's pace, the
player's again after `[speed]`, none a second the player's; Studio's
`\spd[n]` as n × 60 a second, `\spd[0]` the player's.
Pictures in the text: a 32-pixel picture leaving its line's height and the
next lines' places as they are, one letter more; the label finding each
picture while its message shows, its shift kept, then letting it go; drawn
whole from its place, moved by its shift; writing's tags after it in
place; one not found left out, reported once; the tag no game's. Studio's
`\img` read with its cache's folder, `picture` by default, its shift kept,
its picture kept to copy, `\\img` left as text, an unknown cache counted.
The frame until changed: the skin for every next message and question,
the player's back with `null`, a script's window winning for one message,
a message without its frame bare, none after a new game.
The faces: a face and another from the right standing on the screen's
bottom by the middle of their bottom, behind the frame; one without x
beside the frame. Studio's face read as a portrait, its name first, the
mirror for `true`, the opacity held in 0 to 255, its picture kept and
copied once into the game's graphics folder, a face without a picture
counted.
The money: its window's skin, size and place at the top right, its two
lines' words, places, widths, alignments and shadows.
The box's fades: Studio's scene's durations.
The number: `numin_bg`'s parts and places for two and three figures, its
place against the screen's edge, above the frame or below it at the top,
each figure's place (centred by its ink) and colour, no figure before the first, the chosen
place moved and its colour, its shadow written again, its parts made
again for a number of another length.
The naming screen: its two windows in the `message` skin and the blur, the
sheet's cell, the phrase and each letter where the reference writes them,
a letter's shadow following it, the hint broken in 284.
Saving and loading: a game's card as the reference draws it (its title,
sheet, name, place, words and values, icons), the cursor's blink and an
icon's drawing by its HP, the slide and its going round, keys waiting,
confirm playing a game or starting one on a free slot or a damaged file,
the cards shown up to the last game and within the maximum, an old
summary, a lost species and a lost sheet, saving asking nothing and
cancel writing nothing, moving only when any file may be written.
The Pokédex: the pictures' order, the buttons' places and contents in a
short list, a long one and through every species, the number in the
font's figures, the counts after their bold words, the face panel, the
keys greyed or hidden, the arrow's steps, the entry of a species caught
(its number and name, details, places, the types' cells, the decimal
point and the name in upper case in French) and seen only (its number,
name and genus), the forms and cry keys, a female form, the description
broken in 298, the background going on from the list, the bold text's
copies, colors and centring; the menu's switch written by the importer.
The options: the pictures' places, the buttons' window and its cut, a
button's name and value centred by its ink, the description's name and
words broken, the arrow before the chosen button and its step, the scroll
past four options, none with four, a value changed writing its button
only and keeping every node, a language changed, cancel quiet, the frame's
name on confirm, a first opening reading nothing.
The skins cut by each builder (corners, tiled edges, margins), the
frames and their names, the theme's variations, the fonts by id, the
config written by the importer, the box's places with a name and choices,
its choices resting after each move and not waiting first.
The menu: the buttons' places, rows and texts (the player's name, a
girl's bag, an entry without an icon), the chosen one moved and its icon
in colour, the rocking angle over time, the slides' positions over time
(truncated) and the blur's opacity, keys and the mouse waiting for them,
cancel without a sound, an entry's screen opened after the leave and the
menu back after it, an entry that ends the menu closing at once, the
mouse choosing and running, the config's defaults and the importer
copying the pictures.
The summary: the pages' pictures and order, the top block (gender after
the name's ink, ball, held item, front picture raised by its offset, an
egg's lower, shiny, Pokérus and its cure, status row), an egg and Nidoran,
the memo's grid and right edges, the shiny's number colour, the types'
rows and the language's sheet, the experience and HP bars' cuts and rows,
the stats' colours and arrows and their second, EVs, IVs and the ability,
the moves' corners, selectors and the held one's green, the move's type,
category and words, the keys of each page and state, a text's width from
ink to ink and its line breaks at each box's width (the memo's, the
ability's, the move's), a page's nodes made when it first shows,
a first opening reading nothing.
The party: the places' corners and order, a place's drawing (its
background cell, gender, held mark, level figures, status row, HP bar
cut and row, HP), the fainted and egg cells, the cursor and its two
drawings, the darkening and its fade, the choices by the place, moved up
and kept within the screen, a mode's question and the key words, the
notes' frame and colors, picked or not.
