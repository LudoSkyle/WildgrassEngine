# Interface screens

Five interface items, one pull request each: the item received, the save
confirmation in Studio's look, a menu style setting, the debug screen in
Studio's look, and new quest banners. All five are built.

## The item received

A key item given shows on the `item_reveal` screen while its message is
written (BAG-015). Two things were missing: Studio's words for giving an
item never opened it, and Studio's look had no reveal of its own.

Built: BAG-061, SCR-096, SSC-186.

### Studio's words skipped the reveal

Only the message tag `[give=id]` opened the reveal. Studio's `give_item`
and `add_item` put the item in the bag themselves (`bag.receive`), then
queue Studio's message once the script ends (`say_after`): a message with
no `[give]`, so nothing showed. A game made in Studio gives its key items
that way (`give_item(&"explorer_kit")`).

- A new tag, `[reveal=id]`, shows an item without giving it, through
  `WgBagService.reveal(id)`, the same path a gift in a message takes:
  the screen over the message under way, the message then held
  `reveal_seconds` once written, both closed together.
- `WgBagService.reveals(id)` says whether the item's pocket reveals.
- `add_item` puts `[reveal=id]` in front of its queued message when the
  item reveals. The reveal opens with its own message, not when the
  script gives the item, so it never shows over another message.
- A script or a message may also ask to show any item with the tag.

### The look

The reference shows nothing when an item is received. The window comes
from the game the look serves, approved from a mockup:

- a 48 × 48 window in the skin of the message frame the player picked
  (`WgDialogueService.style`, else the look's first frame);
- the 32 × 32 icon at (8, 8);
- across the middle of the screen, 2 pixels above the message box's
  frame; below it when the frame stands in the top half; in the middle
  of the screen with no frame shown;
- 0.2 s fades in and out.

`WgStudioItemReveal` extends `WgItemReveal`; its scene is
`studio/look/studio_item_reveal.tscn`, pointed by
`wildgrass/screens/item_reveal`.

### Fades in the engine's reveal

`WgItemReveal` gains `fade_seconds` (0: none, as before) and `fading`
(the node faded, the screen if empty). Closed, it finishes at once, so
the screens and the message go on, and its picture fades out after,
then it is freed.

## The save confirmation

Built: SSC-070 (rewritten), SAV-061.

Studio's save screen wrote the game at once, asking nothing, as the
reference does. The owner chose to ask, the engine's own screen's way,
drawn in the frame's way of asking:

- Confirm on a card asks "Would you like to save the game?" on the
  frame's bottom line (`team/win_txt`), Yes and No in `team/select_button`
  windows against the right above it, as the bag and the party ask
  (`studio_frame.gd`'s `ask`).
- A file holding a game asks again before writing over it.
- Written, the bottom line says "The game was saved." for a second and
  the screen closes; a failure stays until a key.
- The engine's switches choose each step: `ask_to_save`,
  `ask_to_overwrite`, `say_saved`, now on in Studio's scene.
- The engine's questions are too long for the line in some languages
  (its overwrite question in every one, the Japanese and Korean save
  question too): Studio's scene asks with two keys of its own,
  `wg.save.line_question` and `wg.save.line_overwrite`, measured to fit.
- `WgSaveScreen` gains two hooks, `_confirm(text)` and
  `_tell(text, written)`, the message box's by default, for a game's
  screen to ask and say its own way.

## The debug screen

The debug tools (`WgDebugScreen`) opened in Godot's default look in a
Studio game. The owner picked, from two mockups, the full Studio screen.

Built: DBG-043, SSC-188.

### The look

- the drifting background of Studio's screens;
- a 320 × 24 band across the top, `#383840`, the page's title at
  (10, 4) in colour 9 of Studio's palette;
- the lines in a window from (40, 34) to (280, 210), in the skin of the
  message frame the player picked, else the look's first;
- 16 pixels a line, ten at a time, the window following the cursor,
  which goes round as before;
- Studio's `cursor` skin beside the chosen line;
- the keys at the bottom: confirm, cancel.

`WgStudioDebugScreen` extends `WgDebugScreen`; its scene is
`studio/look/studio_debug_screen.tscn`, pointed by `wildgrass/screens/debug`.
The species view stays as it is.

### A hook in the engine's screen

`WgDebugScreen.refresh()` made its buttons inline. It now calls
`_draw_lines()`, which a game's screen overrides to draw its own lines:
Studio's are labels. `_buttons` holds any control; `labels()` reads each
button's or label's text, and `_show_cursor()` presses only the buttons.

## The menu style

Studio's sliding menu is the look's pause menu. The owner wanted the older
one too, a column in a window, with Studio's as the default. The way to an
entry's screen stays as it is: the menu slides out, then the screen.

Built: MNU-093, SSC-190.

### The option

- The `options` config gains `menu_styles`: the pause menus a player picks
  from, each `{"name": its words, "scene": the menu's scene}`, the first
  the one a player starts with. A style without a scene is logged and
  skipped.
- `options/menu_style_option.gd` adds `menu_style` when there
  are two or more: picking one points the `menu` screen to its scene
  (`screens.set_scene`). The engine adds it after the battle style, and
  the default order lists it there.
- Its words: `wg.options.menu_style` and its help; each style's name is
  the game's key (the Sample's: Modern, Classic).

### The column

`WgStudioColumnMenuScreen` extends `WgMenuScreen`; its scene is
`studio/look/studio_column_menu_screen.tscn`:

- a 96-pixel window of the player's message frame, flush with the top
  right corner, fitting the entries shown, 16 pixels a line with 8 above
  and below;
- the entries at 18 in the window, Studio's cursor at 6 beside the
  chosen one;
- each opening starts on the first entry; up and down go round.

Approved from a picture of the Sample.

## The quest banner

The banner over the map (SCR-031) is the reference's: a line per quest
sliding in from the left. The owner picked, from mockups, a window at the
top; the lines stay as a style.

Built: SCR-097, SSC-191.

### The window style

- The `quest_banner` config gains `style`: `lines` (the default) or
  `window`.
- In the window style each quest shows in a window of its own, centred
  across the top:
  - its words on the first row, the quest's name on the second, each
    centred;
  - 16 pixels a row, margins of 16 across and 4 down, 160 wide at least;
  - it slides down in 30 ticks, stays 120 and slides up in 30: 3 s, as
    the lines.
- Quests told together: one window after another, the sound for each
  (the owner's choice).
- The place's banner showing: the window stops 2 pixels below it (the
  owner's choice). `WgLocationBanner.rest_bottom()` gives its panel's
  bottom once down.
- Its words have keys of their own, `wg.quests.window_started`,
  `_finished`, `_failed` (*New quest*, *Quest completed*, *Quest failed*):
  the lines' words are written to stand before the name.
- The banner is given the dialogue and the zones by the quests' informer,
  for a game's window in the player's frame and below the place's banner.
- The engine's window is a panel of Godot's theme; `_make_window()` is a
  game's to draw its own.

### Studio's window

`WgStudioQuestBanner` extends `WgQuestBanner`; its scene is
`studio/look/studio_quest_banner.tscn`, pointed by
`wildgrass/screens/quest_banner`:

- the window in the skin of the message frame the player picked, else the
  look's first;
- the words in Studio's colour 13 for a quest started or finished, 12 for
  one failed. A quest finished is green as one started, not red as the
  lines draw it: the owner's choice;
- the name in colour 0;
- in the lines style, the reference's banner.

A Studio game's `quest_banner` config, from its source and the import,
is the window style.
