# Feature 45 — The mouse on the screens left: choices, the PC, shops, quests and the rest

Feature 44 gave the mouse to the battle, the bag, the party, the Pokédex,
the title, the pause menu, the save slots, the controls screen and the map.
The reference reads the mouse on more screens than these. This note goes
through each of them, screen by screen, and plans their pull requests.

## The rule

The owner's choice of 19/12 (feature 44, *The mouse*) holds here too: the
same everywhere. Hover moves the cursor, a left click confirms what is
under the pointer, a right click cancels, the wheel moves up and down.
Feature 44's helper (`core/screens/pointer.gd`), its pointer keys
(`WgScreen._takes_pointer_keys()`) and its sounds are used as they are.

Each row below says what the reference does and what the engine will do,
and marks each of the engine's gestures:

- **ref**: as the reference;
- **19/12**: the reference has nothing there, the owner's rule gives it;
- **ask**: the reference does something else, or nothing and the rule says
  nothing either; *Questions* holds these, with a recommendation.

Where the reference reads the wheel with a meaning of its own, the engine
takes it, as feature 44 did for the save slots' cards.

## What the reference does

- **Choices.**
  - Hovering a line moves the cursor to it. Only a move of the pointer
    counts, or the wheel.
  - The wheel moves the cursor, from anywhere on the screen.
  - A left click inside the window confirms the line under the cursor.
  - A right click inside the message's window cancels, when the question
    has a cancel answer.
  - The window's pause before a key repeats also drops wheel notches.
- **The message box.** A left click inside it does what the confirm key
  does: it finishes the writing, goes on, and confirms a number. A right
  click inside it is the cancel key. Neither does anything for a number
  but confirm.
- **The PC.**
  - The wheel shows the box before or after, going round.
  - A left click on a box's arrow shows the next box. On the box's name,
    it opens the box's options. On a Pokémon, it does what the confirm key
    does; hover has already moved the cursor there.
  - In the battle view, a left click on the party's arrows shows the
    battle box before or after.
  - A left click on the view's mark shows the next view, and on the way of
    choosing's mark the next way.
  - A right click moves the Pokémon marked to the cursor, the X key's
    work. Where nothing is marked, it gives the buzzer.
  - The bottom bar's buttons are clicked. There is no drag.
- **Shops.** The wheel moves through the list. Hover is turned off ("not
  practical"). Neither a line nor the bottom bar can be clicked.
- **The shortcuts (Y).** A click on a shortcut uses it. The bar's return
  button closes them.
- **The quest book.** Folded, the wheel moves through the list. Unfolded,
  the wheel does nothing. The bottom bar's buttons are clicked.
- **Mystery gifts.** The menu's buttons take hover and a click. The list
  takes the wheel. Every screen's bottom bar is clicked.
- **The options.** Only the bar's return button: it saves and leaves. No
  row, no value and no wheel.
- **The summary.**
  - The bottom bar holds the pages before and after, the next Pokémon and
    quit.
  - On the moves page, while a move is chosen, hover moves the cursor and
    a click confirms the move.
  - Otherwise, a click on a move's small arrows swaps two moves.
- **Learning a move** (which to forget). Hover moves the cursor to a move
  and a click confirms it.
- **The move reminder.** Only the bottom bar's buttons.
- **The trainer card.** A click on its cancel button closes it.
- **The credits.** A click ends them.
- **The mining game.**
  - A click on a cell strikes there.
  - A click on a tool's button takes that tool.
  - The cursor of the keys hides until a key is pressed again.
- **Voltorb Flip.** A click on a card turns it, and the cursor goes there.
  A click on a memo takes it, on the memo's off button turns memos off,
  and on the quit button quits.
- **The slot machine.** While a bet is taken, every bar button quits.

No other screen reads the mouse in the reference: not the naming screen,
the world map, the evolution, the hatching, the level up or the field
moves.

## What the engine does

### Choices and the message box

| Gesture | Choosing | A number | Writing, waiting |
|---|---|---|---|
| Hover | the choice under it (ref) | | |
| Left click | the choice under it, as today (MSG-049) | confirms (ref) | as the confirm key, as today (MSG-010) |
| Right click | the cancel answer, if there is one (ref) | cancels (19/12) | nothing, as the cancel key |
| Wheel | up and down round the choices (ref) | up and down, the number's own keys (19/12) | nothing |

- **One click path per choice.** The choices are `Button`s whose `pressed`
  already picks (MSG-049). Hover is added through the helper's motion
  only, with no second click.
- **Right click and wheel from anywhere**, as feature 44 reads them for the
  top screen. The reference's "inside the window" is dropped, as for the
  battle and the save slots.
- **Studio's pace** (`studio_choice_pace.gd`) drops a key pressed again
  sooner. A wheel notch is such a key, so it is dropped too (ref).
- **Walking away.** A message that ends when the player walks away
  (`walk_away`) reads the directions. A wheel notch is a pointer key, not
  a direction, so it never ends the message.
- **Held.** A message held lets the keys through to the screen beneath. The
  pointer keys go through too: the screen under it takes them, if it takes
  pointer keys.
- **Size.** `message_box.gd` is at 995 lines, so the pointer code goes in a
  helper of its own (`dialogue/message_pointer.gd`).

### The PC

| Gesture | What it does | Mark |
|---|---|---|
| Hover a place (box, party, battle box) | the cursor there | ref |
| Hover the box's name | the cursor on the name | 19/12 |
| Click a Pokémon or an empty place | the cursor there, then confirm | ref |
| Click the box's name | its options, as confirm on it | ref |
| Click a box's arrow (Studio's look) | the box before or after | ref |
| Click the view's or the way's mark | the next view or way, as their keys | ref |
| Wheel | the box before or after, going round | Q1, the owner's |
| Right click | cancel: stops a move, clears the marks, or closes | Q2, the owner's |

- **The battle view's arrows.** The engine's look draws no arrows by the
  battle box. Studio's look draws its own, if any, and a click on them
  shows the battle box before or after (ref).
- **Not while busy.** Nothing is read while the hand glides, an arrow is
  nudged, the panel slides or a question is open: the screen's `_busy`,
  and Studio's `is_moving()`.
- **The wallpaper's choice** turns the box's own wallpaper with left and
  right. The wheel turns it too, a notch a wallpaper, as the save slots
  turn their cards. A left click keeps it, as confirm, and a right click
  puts the old one back, as cancel (19/12).

### Shops

| Gesture | What it does | Mark |
|---|---|---|
| Wheel | up and down the list | ref |
| Hover a line | the cursor on it, on movement only | 19/12 |
| Left click a line | the cursor there, then buy, as confirm | 19/12 |
| Right click | closes, as cancel | 19/12 |

Hover follows the bag. The reference turned it off because it acted on
every frame. The engine acts on movement only, which was the trouble
(feature 44, *Better than the reference*). The questions a purchase asks
(how many, sure) are the message box's: they take the mouse with it.

### The shortcuts

- **The engine's look**: a left click on a key's row uses its item (ref).
  A right click closes, as cancel (19/12).
- **Studio's look** already takes the click on a row and on the quit key
  (SSC-115). It gains the right click (19/12).
- There is no cursor, so there is no hover and no wheel.

### The quest book

| Gesture | Folded | Unfolded |
|---|---|---|
| Wheel | up and down the list (ref) | the goals up and down (19/12) |
| Hover a quest | the cursor on it (19/12) | |
| Left click a quest | the cursor there, then unfold (19/12) | |
| Click a category's tab | that category shown (19/12, as the bag's pockets) | |
| Right click | closes, as cancel (19/12) | folds, as cancel (19/12) |

### The options

| Gesture | What it does | Mark |
|---|---|---|
| Hover a row | the cursor on it | 19/12 |
| Left click a row | the cursor there, then confirm: Controls opens, the message frame shows its sample, the other rows do nothing, as the key | 19/12 |
| Right click | leaves, as cancel, saving as cancel does | ref |
| Wheel | up and down the rows | 19/12 |

A value changes with left and right only. The reference clicks no value,
and the rule has no gesture for left and right.

### The summary

- **The moves page, a move chosen**: hover moves the cursor to a move and
  a click confirms it (ref).
- **Right click**: back, as cancel (19/12, the reference's quit button).
- **Wheel**: up and down, the Pokémon before and after, as the keys
  (19/12).
- `summary_screen.gd` is at 975 lines, so its pointer code goes in a
  helper (`party/summary_pointer.gd`).

### Learning a move, the move reminder

- **Learning a move**: hover moves the cursor to a move and a click
  confirms it (ref). Right click cancels and the wheel moves (19/12).
- **The move reminder**: hover, click, right click and wheel on its list,
  as the bag's (19/12).

### The trainer card, the credits

- **The trainer card**: a right click closes it (19/12). Studio's look
  already closes at a click on its quit key (ref).
- **The credits** already end at a click (ref). Nothing changes.

### The games

- **Mining.**
  - Hovering a cell moves the cursor there (19/12).
  - A click on a cell strikes there (ref).
  - A click on a tool's button takes that tool (ref).
  - The keys' cursor stays drawn, as the engine's mining always draws it
    (MIN's Why): hover moves it, so it is never somewhere else.
- **Voltorb Flip.**
  - Hovering a card, a memo, the memos' off button or quit moves the
    cursor there (19/12).
  - A click there does what confirm does there (ref).
  - A right click quits, as cancel (19/12).
- **The slot machine** already quits at a click on its quit button. A right
  click quits too, while it may (19/12).

## Questions

These belong to the owner: the reference and the 19/12 rule disagree, or
neither says. Chosen by the owner, 20/12: each recommendation.

- **Q1. The PC's wheel.** The reference changes box. The rule says up and
  down, which would move the cursor one row a notch in a box of 5 rows.
  *Recommended: the box before or after, as the reference, as the save
  slots took the reference's wheel.* Chosen by the owner, 20/12: the box
  before or after.
- **Q2. The PC's right click.** The reference moves the marked Pokémon (X)
  or buzzes. The rule says cancel: stop a move, clear the marks, close.
  The engine gives `move_marked` no key by default. *Recommended: cancel,
  the same everywhere.* Chosen by the owner, 20/12: cancel.
- **Q3. The bottom bar's buttons in Studio's looks.** The reference clicks
  them on almost every screen. Studio's looks draw them on most screens
  (the bag, the party, the Pokédex, the PC, the summary, the options…),
  but only the trainer card's and the shortcuts' quit keys take a click.
  *Recommended: yes, a click on a key's picture does that key, in Studio's
  looks only (the engine's looks draw no buttons), in one later pull
  request for every screen.* Chosen by the owner, 20/12: yes, in Studio's
  looks, in one pull request after the others.
- **Q4. The screens the reference gives no mouse to**: the world map, the
  language choice, the picture puzzle, the evolution, the hatching, the
  level up, the field moves and the item revealed. *Recommended: the rule
  too, last: hover and click where there is a cursor (the world map, the
  language choice, the puzzle); a click to go on and a right click to
  cancel where the screen waits for a key.* Chosen by the owner, 20/12:
  the rule, last.

## Not here

- **Mystery gifts.** The engine has no such screen.
- **Swapping moves by their arrows in the summary.** The engine's summary
  does not reorder moves. The party's move order is the move reminder's
  and the battle's business.
- **The naming screen.** The reference reads no mouse there, and the
  engine's takes typed letters.
- **The debug screens.** They are tools, not the game's.
- **Drag and drop**, in the PC or anywhere: the reference has none.

## How it reads and keeps its resources

As feature 44: the helper makes no node and keeps nothing. It connects
signals of controls the screens already have. Hover reads motion events
only. No screen polls the pointer.

## Settings

None. A game that wants no mouse sets Godot's mouse mode (feature 44,
*Not here*).

## Pull requests

Each brings its specs, its tests with real mouse events, a mutation run
and its wiki lines (*Change the controls*, *Mouse*). They start from
develop, apart from feature 44's save slots (#759).

1. **This design.**
2. **Choices and the message box**, both looks (`message_pointer.gd`).
   Done: MSG-086, MSG-087, MSG-088, SLK-033. The pointer's keys carry the
   meta `pointer` (`WgScreenRegistry.handle_pointer_key()`): the box
   tells a wheel notch from a direction key.
3. **The shops and the shortcuts**, both looks. Done: SHP-038, BAG-063,
   SSC-196. The shortcuts' rows are wired once, in the engine's screen,
   for both looks; the wheel's keys, marked, use no shortcut.
4. **The quest book**, both looks. Done: SCR-098, SSC-197. Studio's
   list slides one step only: the pointer's jump further lays it at rest.
5. **The PC**, both looks, the wheel and the right click as Q1 and Q2
   chose. Done: PCS-045, STU-208 (`boxes_pointer.gd`, the wheel and the
   right button each in its own function).
6. **The options, learning a move, the move reminder and the trainer
   card**, both looks. Done: MNU-097, MNU-098, PKM-126, PKM-127, SSC-198,
   SSC-199, SSC-200.
7. **The summary**, both looks (`summary_pointer.gd`). Done: PTY-074,
   SSC-201.
8. **Mining, Voltorb Flip and the slot machine.** Done: MIN-022, GAM-030,
   GAM-031, SSC-202, SSC-203, CTL-033. The mining wall is one control read
   at the pointer's place (`listen_at()`); Voltorb Flip's click is read
   with the keys, its hover placing the cursor without a glide so the
   click after it is not lost; a screen maps the wheel to "" to leave it.
9. **The bottom bar's buttons** in Studio's looks (Q3). Done: SSC-204,
   SSC-205. The frame wires its four buttons for every screen, each
   pressing the key its picture shows (the controls', the actions they
   show); the trainer card, the shortcuts, the slot machine and the move
   reminder keep their own clicks.
10. **The screens of Q4**, last. Done: MVE-135, GAM-032, GAM-033,
    MNU-099, PKM-128, PKM-129, BAG-064, SSC-206, SSC-207, CTL-034. The
    world map, the language choice and the picture puzzle take hover and
    click; the world map's pointer never moves the map. The stats of a
    level grown and an item revealed take a click anywhere as confirm
    (`confirm_anywhere()`), the evolution the right button as cancel. The
    hatching and a field move wait for no key: their messages already take
    the mouse.
