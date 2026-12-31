# Feature 44 — Input: a joypad in every game, a controls screen, the mouse everywhere

Today the keys live in Godot's Input Map only (wiki *Change the controls*).
A joypad works only in a game made from a Studio project (`studio_keys.gd`):
Godot's `ui_accept` and `ui_cancel` have no pad button. The mouse works in
the pause menu, messages and choices, the credits and a few Studio screens,
but not in battle, the bag, the party, the Pokédex, the title or the save
slots. The player cannot change a key.

This note plans the three parts: a joypad for every game, a controls screen
in the options, and the mouse on the screens that lack it. Each part is one
or more pull requests, listed in *Pull requests*.

## What the reference does

### Buttons and their defaults

- **Seventeen buttons.** A, B, X, Y, L, R, L2, R2, L3, R3, START, SELECT,
  HOME and the four directions.
- **Five slots each.** Four keyboard keys, by their place on the keyboard
  (a QWERTY W is an AZERTY Z), and one joypad button.
- **One key, one button.** A key drives only the first button of the table
  that names it. So on a pad, START and SELECT share R2's and L2's buttons
  and never fire.
- **Directions.** The pad's cross and the left stick both move, past half
  the stick's travel. The triggers feed L2 and R2. The right stick is
  unused.
- **One pad at a time.** The last pad plugged in plays.

| Button | Keyboard | Joypad |
|---|---|---|
| A | C, Space, Enter, keypad Enter | A (bottom) |
| B | X, Backspace, Escape, left Shift | B (right) |
| X | V, Menu, keypad 3 | X (left) |
| Y | B, keypad 1, right Shift | Y (top) |
| L, R | F, 1, keypad 7; G, 3, keypad 9 | the shoulders |
| L2, R2 | R; T | the triggers |
| directions | the arrows, W A S D, keypad 8 4 2 6 | the cross, the left stick |

On the map, A talks, B held runs, X opens the menu, Y the registered items.
A click on the player opens the menu too. A click elsewhere does not move
the player: that code is there but switched off.

### The controls screen

- **Opened by F1**, from any scene, unless a message shows. It is not in
  the options' list.
- **Eight rows**, in this order: A, B, X, Y, up, down, right, left. Each
  row shows its name, a description and five cells: four keys and the pad
  button. L, R, L2, R2, START, SELECT and HOME are not shown, not changed
  and not kept.
- **Navigation.**
  - Rows: up and down go round.
  - Cells: A or right enters the row at its first key; left enters it at
    the pad cell. Left and right then move between cells and stop at the
    ends; B goes back to the rows.
  - Capture: A on a cell makes it blink until a key is pressed.
- **Capture.**
  - About sixty keys can be taken: letters, digits, Space, Enter,
    Backspace, the modifiers, Escape, the arrows and the keypad. Any other
    key is ignored without a word, so some of its own defaults (keypad
    Enter, Menu) cannot be put back once replaced.
  - Escape is a key like any other: it asks "Cancel or use this key?".
  - On the pad cell, Escape cancels. With no pad plugged in, it says so and
    captures nothing.
  - There is no time limit.
- **A key another row has** is refused, with the buzzer and "This key is
  already assigned to '…'". A pad button is never checked.
- **No reset, no way to clear a cell.**
- **Saved as you leave**, by B: `input.json` beside the saves, one file for
  every save slot. It holds the eight rows' slots and the pad chosen. It is
  read once at start.
- **Mouse.** Only the four buttons of the bottom bar can be clicked.

### The mouse

- **Pattern.** A scene reads the keys first, then the mouse, only if no key
  acted that frame. A hit is a plain rectangle test.
- **Bottom bar.** Most screens show four buttons (A, X, Y, B). A button
  runs when the click is pressed and released on it.
- **Hover** moves the cursor in the battle menus and targets, the party,
  the pause menu, the title, the choices and the PC. The bag and the shops
  switch it off ("not practical").
- **Left click** confirms. In battle, a click on any button confirms the
  entry hovered; on the targets, a click anywhere. In the Pokédex, a click
  on a row selects it, a click on the selected row opens it.
- **Right click** cancels only in the battle menus and targets (anywhere on
  screen), in the message box, and on the save slots. The PC reads it as X.
  Elsewhere it does nothing.
- **Wheel** moves through the choices, the save slots, the PC's boxes, the
  bag, the shops, the Pokédex, the quests and the gifts.
- **The Pokédex's scroll bar** can be dragged: the only drag in the game.
- **A project setting** turns the mouse off. A cursor picture may replace
  the system's. There is no player option.

## What the engine does

### The joypad, in every game

The engine gives every game Studio's pad buttons (the owner's choice, 19/12): A
confirms and talks, B cancels and runs when held, X opens the menu on the
map (START too), Y the registered items. L, R, L2 and R2 drive the PC. The
cross and the left stick move.

- **The table moves into the engine.** `studio_keys.gd`'s `BUTTONS`, its
  dead zone and its "Godot's own kept once" rule (STU-091) become the
  engine's (`input/pad_defaults.gd`). Studio keeps only its keyboard keys.
- **Added at start**, to the Input Map, before the player's own bindings
  are applied. An action gets only the buttons it lacks: a game that binds
  its own pad keeps them. An action the game lacks is made: `menu`, `run`,
  `button_l`, `button_r`, `button_l2`, `button_r2`.
- **Keyboard.** `menu` gets Escape and `run` gets Shift: the keys of today.
  The four L/R actions get no key outside a Studio project. A player can
  give them one in the controls screen.
- **The map's menu moves to its own action.** The `movement` config's
  `menu` default becomes `menu`, not `ui_cancel`: B on the pad cancels and
  runs, it does not open the menu. The keyboard is unchanged (Escape). A
  game whose `ui_cancel` had other keys to open the menu names
  `ui_cancel` in its config again.
- **The PC.** The `boxes` config's defaults become Studio's: R2 the next
  view, L2 the next way of choosing, L and R the battle box before and
  after.
- **START.** It is on `menu` only. The reference loses it behind R2; the
  engine does not.
- **A setting turns it off.** `joypad` false in the `controls`
  config: no pad button is added, for a game that wants its own Input Map
  untouched.

### The controls screen

The owner's choices (19/12): every action the game reads, four keys and one
pad button each, a reset; a key another action has asks first, then moves.

#### Rows

The `controls` config lists the rows, in order. Each row names an action,
a name and a description (text keys). The engine's defaults:

| Row | Action | Studio's name |
|---|---|---|
| Confirm | `ui_accept` | A |
| Cancel | `ui_cancel` | B |
| Up, down, left, right | `ui_up`… | its directions |
| Run | `run` | none: the engine's words |
| Menu | `menu` | none |
| X, Y | `ui_focus_next`, `ui_focus_prev` | X, Y |
| L, R, L2, R2 | `button_l`… | none |

A row whose action the Input Map lacks is not shown. Studio's look takes
Studio's own names and descriptions for its eight rows (its dialog file of
the controls screen) and the engine's words for the others.

#### Cells

- **Four key cells.** They show the first four keyboard keys of the action,
  by their place on the keyboard (physical key codes), each with its side
  for Shift, Ctrl and Alt. A key with a modifier held (Ctrl+V) is not
  shown and is kept as it is.
- **One pad cell.** It shows the action's first pad event: a button, or an
  axis pushed one way (a trigger). The left stick on the directions is
  never shown and always kept: it moves as the reference's does, whatever
  the cross is bound to.
- **Names.** A key shows its name in the player's keyboard layout. A pad
  button shows its name as a pad shows it: A, B, X, Y, LB, RB, LT, RT,
  Start, Select, the cross. The `key_name` hook may change both, as it does
  for `{key:…}` in a text. Studio's look draws the reference's key icons.

#### Moving and capturing

- **The cursor is always on a cell.** Up and down change row and go round;
  the column is kept. Left and right change cell and stop at the ends.
  This is the reference's two steps made one: no "enter the row" step.
- **The last row is Reset.** Confirm asks "Put back the default
  controls?"; Yes puts back every action, No leaves them.
- **Confirm on a cell captures.** The cell blinks and the bottom line says
  "Press a key". The key that started it is not taken: capture waits for
  every key to be up first.
- **Any key can be taken.** The reference refuses some sixty keys' worth of
  the keyboard, its own defaults among them. Better than the reference:
  every physical key, keypad Enter and Menu included.
- **Escape** on a key cell asks "Cancel or use this key?", as the
  reference's. On the pad cell, Escape or a right click cancels. With no
  pad plugged in, the pad cell says "No joypad connected." and does not
  capture.
- **A key another row has** asks "This key is already assigned to '…'. Use
  it anyway?" (the owner's choice). Yes moves it: the key leaves the other action and
  takes this cell. No leaves both as they were. Pad buttons are checked the
  same way: the reference does not check them.
- **Never locked out.** Confirm, cancel and the four directions always keep
  one key or one button. A key that would leave one of them empty is
  refused with "{action} needs at least one key." Reset stays reachable
  with the keys left and with the mouse.
- **The same key twice in one action** is not kept: taken again in another
  cell, it leaves its old cell.

#### Kept, applied, put back

- **Applied at once.** A cell changed changes the Input Map at once.
- **Kept with the options**, in `options.json`, under `controls`: only the
  actions the player changed, each its four keys and its pad event. Not in
  a save: one set for every save slot, as the reference's. Written as the
  screen closes, as the options are.
- **Read at start**, after the engine's pad buttons and Studio's keys, so
  that the player's choice comes last.
- **The layers**, bottom to top:
  1. the project's Input Map;
  2. the engine's pad buttons (above);
  3. Studio's keys, in a Studio project;
  4. the player's changes.

  Reset removes layer 4 and puts back what the three others made: the
  engine keeps a copy of each shown action's events before applying the
  player's. Studio's layer, added or removed while the game runs (the
  tests' install and uninstall), takes the player's changes off first and
  puts them back after.
- **A kept key the game no longer has** (an action renamed): dropped, and
  logged on the `controls` channel.

#### Opened from

- **A row in the options**, last of the list: "Controls". Confirm opens the
  controls screen. The options screen gets a new kind of row, an entry
  that opens a screen (`"opens": &"controls"`), shown with no value.
- **Not by F1.** The reference opens it from anywhere with a raw F1. The
  engine keeps it in the options: one way in, and F1 is free for a game.

#### The two looks

- **The engine's look.** A `Tree`: a column for the names, four for the
  keys, one for the pad; the description of the row under the cursor below;
  the Reset row last. Godot's default theme, as the options'.
- **Studio's look.** The reference's frame (`key_binding/cadre`), its
  header (`key_binding/overlay_<language>`), the blue row selector and the
  red cell selector, the key icons, on 320 × 240, its numbers read from the
  reference. Its bottom bar shows the keys' meaning with Studio's words.
  The owner's choices (20/12): the frame holds eight rows and a Studio
  project has fourteen, so the list scrolls, Studio's A, B, X, Y and
  directions first in the reference's order (Studio's `controls` source);
  Reset is no row but a key at the bottom, Studio's Y, with Studio's
  ": Reset"; an input no picture shows is refused, "Invalid key", as the
  reference takes only those. Done: CTL-021 to CTL-028.

### The mouse

The owner's choice (19/12): the same everywhere. Hover moves the cursor, a
left click confirms, a right click cancels, the wheel moves up and down. On
the map, a click on the player opens the menu; a click does not move the
player.

#### One way, shared by every screen

The pause menu's way (MNU-010) becomes the engine's, in one helper
(`core/screens/pointer.gd`), and the menu moves onto it:

- **`listen(control, on_point, on_click)`** wires a control: the pointer
  moving over it calls `on_point`, a left press on it calls `on_click`.
- **Hover acts on movement only.** A list scrolled by a key brings another
  row under a still pointer; that row is not chosen. The pause menu reads
  `mouse_entered` and guards it with "no key taken this frame"; the helper
  reads the pointer's motion events instead, which only a real move sends.
- **Nothing while busy.** A screen says when the pointer is read (its
  `_pointable()`): not while it animates, closes or waits.
- **Each base screen** gets `point_at(index)` and `click_on(index)` (the
  battle screen's take the phase too). Each look only wires its own
  controls to them: the engine's look its buttons and rows, Studio's its
  pictures. The tests call `point_at` and `click_on`, headless, as
  MNU-010's do.

#### Right click and wheel

- **Turned into the screen's own keys.** On a screen that takes them, a
  right press is the `dialogue` config's `cancel`, the wheel up and down
  its `up` and `down`, one step a notch. The screen reads them in
  `_on_input()`, as if the key were pressed: no screen has a second path.
- **Read before the controls.** A `Tree` or a `Button` under the pointer
  would otherwise eat the wheel or the right click. The engine reads both
  in `_input()`, before Godot's controls, only for the top screen.
- **Opt-in per screen** (`WgScreen._takes_pointer_keys()`, false by
  default). Each pull request turns it on for its screens. The screens left
  to the interface session (debug, save, pause menu, quest banner) turn it
  on once theirs are merged.

#### Per screen

| Screen | Hover | Left click | Right click | Wheel |
|---|---|---|---|---|
| Battle menu, moves | the entry | confirms the entry under it | back | up, down |
| Battle targets | the target | confirms it | back | up, down |
| Bag | the item, the pocket | the item: what to do; a pocket: shown | closes, as cancel | the items |
| Party | the place | the Pokémon: what to do | back, as cancel | up, down |
| Pokédex list | the row | the row: its entry | closes | the rows |
| Pokédex entry | | | closes | the next species |
| Title | the choice | runs it | back | up, down |
| Save slots | the card | the card's question | back | the cards |
| Controls | the cell | captures | as cancel | the rows |
| Map | | the player: the menu | | |

- **Better than the reference.** Hover in the bag's list: the reference
  turned it off, the engine acts on movement only, which was its trouble. A
  click confirms what it is on, never what was hovered before.
- **The battle's bag and party** are the bag and party screens: they get
  the mouse with them.
- **The Pokédex's scroll bar** is not dragged: the wheel does its work.

### Texts

The engine holds keys only. Each new key gets its words in the sample, in
the seven languages, with Studio's words where Studio has them (its
controls screen's dialog file and its message "This key is already
assigned").

| Key | English |
|---|---|
| `wg.options.controls`, `…_help` | Controls; Change the keys and buttons. |
| `wg.controls.confirm` … `wg.controls.r2` | Confirm, Cancel, Up, Down, Left, Right, Run, Menu, X, Y, L, R, L2, R2 |
| `wg.controls.*_help` | a line per row |
| `wg.controls.reset`, `…_ask` | Reset; Put back the default controls? |
| `wg.controls.press` | Press a key |
| `wg.controls.no_pad` | No joypad connected. |
| `wg.controls.escape_ask`, `…_cancel`, `…_use` | Cancel or use this key?; Cancel; Use key |
| `wg.controls.taken` | This key is already assigned to '{action}'. Use it anyway? |
| `wg.controls.needed` | {action} needs at least one key. |

## How it reads and keeps its resources

- **Pad buttons and Studio's keys** are added once at start, a few dozen
  events, no file read.
- **The player's bindings** are read with the options, once, from the file
  already open for them; written once as the controls screen closes.
- **The controls screen** reads its scene and, in Studio's look, its five
  pictures and the key icon sheets as it opens, as every Studio screen.
  Nothing is kept once it closes.
- **The pointer helper** makes no node: it connects signals of controls the
  screens already have. Right click and wheel are a check in the engine's
  `_input()`.

## Settings

| Setting | Default | Studio | Mirage |
|---|---|---|---|
| `controls.rows` | the 14 rows above | its 8 names, the engine's for the rest | the default |
| `controls.joypad` | true | true | true |
| `movement.actions.menu` | `menu` (was `ui_cancel`) | `menu` | `menu`: X on the pad, Escape on the keyboard, as today |
| `boxes.actions` | Studio's L, R, L2, R2 | the same | the default |
| `options.order` | adds `controls`, last | adds it | adds it |
| a screen's `_takes_pointer_keys()` | false; true on each screen as its PR lands | the same | the same |

## Pull requests

Each brings its spec (a new page `docs/spec/controls.md`, prefix `CTL`,
and the pages of the screens touched), its tests, a mutation run, its wiki
pages and, where texts or configs change, a sample branch.

1. **This design.**
2. **The joypad in every game.** The engine's pad table, the actions made,
   the map's menu on `menu`, the PC's L and R, `studio_keys.gd` on the
   engine's table. Wiki: *Change the controls*.
3. **The controls screen, the engine's look.** The bindings kept and
   applied, the layers and the reset, the options' new row kind. The words
   in the sample.
4. **The controls screen, Studio's look.**
5. **The pointer helper, right click and wheel**, then the title and the
   Pokédex (list and entry), both looks. Done: CTL-029, CTL-030, MNU-094,
   DEX-048, SSC-189. The pause menu moved onto it after the menu styles,
   in its three looks (the engine's, Studio's sliding buttons and column):
   MNU-010, SSC-007, SSC-190.
6. **The battle**: the menu, the moves, the targets, both looks. Its code
   goes in a helper of its own (`battle_screen_pointer.gd`): the battle
   screen is at 950 lines. Done: BTL-146, SSC-192.
7. **The bag and the party**, both looks. The party screen is at 940 lines:
   its pointer code goes in a helper too. The bag first, its own pull
   request (BAG-062, SSC-193), its `Tree` read by the helper's
   `listen_rows()`. The party next, in its own (PTY-073, SSC-194):
   `party_screen_cursor.gd` holds where the cursor goes, the columns' keys
   and the pointer's places; the engine's place lets the pointer through
   its HP bar.
8. **The save slots**, after the interface session's save screen is
   merged: Studio's look shares its cards (`studio_save_cards.gd`). Done:
   SAV-072, SSC-195. The engine's cards follow the table. Studio's row
   slides under a still pointer, so hover there does nothing; a click on
   a card beside slides the row to it, on the middle one chooses it
   (`pointer_act()`, the owner's choice of 20/12). A screen's
   `_pointer_key()` turns the wheel into left and right for a row. The
   engine's save screen asks in the message box: its choices take the
   mouse with the message box's.
9. **The map**: a click on the player opens the menu. Done: MNU-096. The
   player's input (`WgPlayerInput`) reads it in `_unhandled_input()`,
   through `walking/player_pointer.gd`: the drawing's cell, the menu key's
   conditions.
10. **The controls screen's pointer**, both looks: the cell under the
    pointer, a click waits for a key there, the right button cancels, also
    a key awaited, the wheel goes through the rows. The engine's `Tree` is
    read cell by cell (`listen_cells()`). Done: CTL-031, CTL-032.

## Left to do

- **Typing without a keyboard.** The naming screen takes letters from the
  keyboard only, as the reference's, and does not open a phone's: a player with
  a joypad alone, or on a phone, cannot type a mystery gift's code (a name can
  be accepted as shown). It needs a grid of letters on
  the screen, for `naming` as a whole.

## Not here

- **A mouse switch and a cursor picture.** The reference has both as
  project settings. A game that wants no mouse sets Godot's own mouse mode;
  a cursor picture is Godot's `display/mouse_cursor/custom_image`.
- **Clearing a cell.** The reference has no way; the engine neither. A key
  moved to another action leaves its cell empty.
- **Several pads.** Godot reads every pad as one; the reference reads the
  last plugged in. No game needs two players.
